extends Control

## Le combat tactique : champ de bataille vu de dessus (fond du lieu, grille de cases, créatures, ordre
## du tour, déplacement, attaque). L'écran classique (`Scenes/Battle/combat.tscn`) garde le journal, les
## capacités, les états, l'identification et le butin.
##
## Il n'invente aucune règle, il les appelle : `PlateauTactique`, `TerrainsDeCombat`,
## `DeploiementTactique`, `ReglesTactiques.ordre_initiative`, `ReglesCombat.resoudre_attaque` et
## `IaTactique`. Rien ici ne calcule un dé.
##
## Capacités, équipement et jet d'un objet s'y jouent ; ni butin, ni fuite, ni surprise, ni retour au
## donjon, et aucun ÉTAT n'y est nommé : tout passe par `ApplicationEffets`.

## ==============================================================================
## LE CLIC QUI SÉPARE LES ACTIONS D'UN MONSTRE
## ==============================================================================
##
## Même contrat que l'écran classique (voir `Scenes/Battle/combat.gd`, même signal, même drapeau, même
## indicateur) : le tour d'un monstre s'arrête après chacune de ses actions, l'étiquette dit qu'il
## attend, et le clic du joueur rend la main. Un signal plutôt qu'une boucle d'attente, pour que les
## deux écrans se pilotent de la même façon.
signal validation_log_recue

## Vrai tant qu'une action de monstre attend le clic du joueur. Seul ce drapeau décide si un clic ferme
## l'attente : l'état du combat ne le dit pas (un tour de monstre peut finir sur une victoire).
var en_attente_validation: bool = false

## L'étiquette « ▼ clic pour continuer », bâtie avec le panneau (voir `_construire_le_panneau_de_droite`)
## et clignotante comme celle de l'écran classique : sans elle, l'attente serait muette.
var indicateur_attente: Label = null

## ==============================================================================
## LA DISPOSITION DE L'ÉCRAN
## ==============================================================================
##
## Trois zones, dont ces nombres seuls décrivent les contacts : une barre d'initiative EN HAUT sur toute
## la largeur, un panneau ÉTROIT collé à DROITE (une colonne à droite comme l'InterfaceActions de
## `Scenes/Battle/combat.tscn`), et le plateau dans tout ce qui reste.
##
## La hauteur de la barre d'initiative : UNE ligne de noms, elle ne doit rien voler au plateau.
const HAUTEUR_BARRE_INITIATIVE: float = 44.0
## La largeur du panneau de droite ; le plateau lit la MÊME valeur (voir `_placer_la_carte`).
const LARGEUR_PANNEAU: float = 340.0
## La hauteur MINIMALE du journal : son plancher. Il grandit ensuite jusqu'à remplir ce qui reste du
## panneau (voir `_construire_le_panneau_de_droite`) mais ne prend jamais sa hauteur de son contenu, ce
## qui le rend défilant au lieu de pousser les boutons hors de l'écran (voir `_ajouter_etiquette_riche`).
const HAUTEUR_JOURNAL: float = 240.0
## La hauteur d'un bouton d'action : la COMMANDE DE LA TAILLE DE L'ICÔNE (voir `_ajouter_un_bouton_d_action`).
## Les fichiers d'icônes portent eux-mêmes des marges transparentes autour du motif : c'est le seul nombre
## à tourner pour agrandir ou rétrécir les icônes.
const HAUTEUR_BOUTON_D_ACTION: float = 72.0
## Le mot de la cachette, écrit une seule fois et servi aux deux endroits qui en ont besoin : l'infobulle
## du bouton qui porte l'action (voir `_poser_les_icones_des_actions`) et l'entrée du menu qui l'appelle
## (voir `_libelle_du_pouvoir`).
const LIBELLE_CACHER: String = "COMMON_SE_CACHER_TEXT"
## L'échelle des effets sur ce plateau. Elle est ici et non dans les scènes d'effet : le plateau pose des
## sprites sur des cases de 64 px, le crawler des portraits, donc un `scale` figé dans une scène
## mentirait à l'un des deux. Seul nombre à tourner pour tous les effets du plateau à la fois.
const ECHELLE_DES_EFFETS: float = 2.0

## Croissance de l'impact d'une zone : une zone d'une ou deux cases garde l'échelle normale du plateau,
## chaque case de plus élargit l'impact d'un demi-cran, jamais en dessous de la normale (un impact de
## contact ne doit pas rapetisser). Second nombre à tourner, avec ECHELLE_DES_EFFETS.
const CROISSANCE_DE_L_IMPACT_PAR_CASE: float = 0.5

## Décalage entre les effets d'un même lancer (plusieurs projectiles par cible, un impact par créature
## touchée) : trois projectiles superposés se lisent comme UN seul, trois décalés de quelques centièmes
## de seconde comme une salve. 0 = tout part ensemble.
const DECALAGE_ENTRE_LES_EFFETS: float = 0.15

## Souffle entre un coup et la contre-attaque qu'il ouvre (règle du mode stratégique) : seul réglage de
## cette règle, à tourner à l'œil — sans lui la riposte part dans la foulée du coup reçu et les deux se
## lisent comme un échange confus ; trop long, le duel s'endort.
##
## Ce n'est pas `PAUSE_ENTRE_LES_ACTIONS`, qui remplace un clic quand les clics sont éteints (voir
## `_attendre_le_clic`) : ici il n'y a aucun clic à remplacer, la contre-attaque se joue dans la même
## passe que le coup qu'elle répond et le joueur ne clique qu'une fois, à la fin de l'échange.
const SOUFFLE_AVANT_LA_CONTRE_ATTAQUE: float = 2.0

## Plafond d'effets d'un même lancer : au-delà de ce nombre, les effets suivants ne sont plus POSÉS.
## Seuls les effets sont écoutés : victimes, jets, dégâts et états de toutes les créatures restent
## entiers — c'est une limite d'images, jamais de règles (voir `_poser_les_effets`).
const EFFETS_SIMULTANES_MAX: int = 12

## Telegraph d'une zone : il se déduit de sa forme (`forme_de_zone`, la seule règle), un CONE, une LIGNE,
## un CERCLE, un ANNEAU — comme les cases de portée. Pour qu'un pouvoir précis ait son propre telegraph,
## le poser dans `effet_visuel` (voir plus bas).
const TELEGRAPH_DU_CONE := "res://Assets/VFX/telegraphs/aoe-cone-warn/aoe-cone-warn.tscn"
const TELEGRAPH_DE_LA_LIGNE := "res://Assets/VFX/telegraphs/aoe-line-warn/aoe-line-warn.tscn"
const TELEGRAPH_DU_CERCLE := "res://Assets/VFX/telegraphs/aoe-circle-warn/aoe-circle-warn.tscn"
const TELEGRAPH_DE_L_ANNEAU := "res://Assets/VFX/telegraphs/aoe-ring-donut/aoe-ring-donut.tscn"
## Une zone CARRÉE n'est pas un cercle. Le pack n'a pas de telegraph carré (sa famille « telegraphs » ne
## contient que cercles, cône, ligne, anneau et croix) : la CROIX est retenue, elle ne ment pas sur la forme
## autant qu'un cercle. C'est la seule ligne à changer pour avoir un vrai carré.
const TELEGRAPH_DU_CARRE := "res://Assets/VFX/telegraphs/aoe-cross-warn/aoe-cross-warn.tscn"
## Nombre maximum de lignes gardées dans le journal (même esprit que `combat.gd::LOG_LIGNES_MAX`).
const LIGNES_JOURNAL_MAX: int = 200
## Hauteur du panneau de fin de combat, au bas de l'écran (voir `_annoncer_la_fin`).
const HAUTEUR_PANNEAU_DE_FIN: float = 180.0
## Le rythme du tour d'un monstre vit dans GameConstants : le battement avant qu'il commence à jouer
## (`GameConstants.PAUSE_DE_L_IA`) et la vitesse de ses animations
## (`GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE`).
##
## Le clic qui sépare ses actions n'est pas un réglage : c'est la règle, et elle vit ici (voir
## `_attendre_le_clic`).
## Largeur d'une étiquette de créature, centrée sur le corps : large à dessein, une étiquette étroite
## coupait un nom à moitié et faisait chevaucher deux noms voisins.
const LARGEUR_ETIQUETTE: float = 180.0

## Graine du déploiement : 0 veut dire « au hasard », comme partout dans ce projet. Pour un plateau
## REPRODUCTIBLE, la poser entre l'instantiate() et l'add_child(), donc avant le `_ready` qui déploie
## (`DeploiementTactique.placer` accepte une graine).
var graine_du_deploiement: int = 0
## Deux étiquettes voisines ne peuvent pas coexister sur la même ligne : chacune fait LARGEUR_ETIQUETTE
## (180 px) et se pose centrée sur son pion, alors qu'une case ne fait que GameConstants.PIXELS_PAR_CASE
## (64). Elles sont donc DÉCALÉES VERTICALEMENT sur TROIS niveaux (voir `_place_de_l_etiquette_sur`) ; avec
## deux niveaux, deux créatures séparées de deux colonnes tombaient au même cran.
## La valeur est mesurée : une étiquette fait 180 de large et 25 de haut en vrai (taille demandée 22, la
## police de 17 et son contour la font grandir), 30 laisse un vrai jour entre deux noms.
const CRAN_DES_ETIQUETTES_VOISINES: float = 30.0
## Durée d'une case pour l'image qui marche : le déplacement se fait case par case le long du trajet calculé
## par le plateau, ce qui rend le mouvement lisible. À monter pour un pas lourd, à baisser pour un pas vif ;
## zéro fait sauter l'image à sa case.
const DUREE_PAR_CASE: float = 0.20


## ==============================================================================
## CE QUE L'ÉCRAN LIT DE LA PARTIE
## ==============================================================================

var regles: ReglesCombat = null
var terrain: FicheTerrainCombat = null
## La mission que cette partie joue, ou nulle : elle apporte sa carte, ses unités et son objectif (voir
## `FicheMission`).
var mission: FicheMission = null
var plateau: PlateauTactique = null
var equipe: Array[FicheEntite] = []
## Mémoire du combat pour les effets de terrain : quelles cases ont déjà déclenché leur ÉVÉNEMENT, et quelle
## source chaque unité porte. Un fait du combat, pas du terrain : la même case jouée deux fois doit pouvoir
## déclencher deux fois. Voir `EffetsDuTerrain`.
var effets_du_terrain := EffetsDuTerrain.new()
## La question de la place : les objets qu'on peut jeter quand il n'y a plus de place pour un objet trouvé, et
## celui que le joueur vient de choisir. La fenêtre écrit son choix ici, la fonction qui attend le lit (voir
## `_proposer_de_jeter`).
var _objets_jetables: Array[FicheItem] = []
var _objet_a_jeter: FicheItem = null
## L'unité À QUI LA QUESTION EST POSÉE, et non `unite_active` : un monstre peut marcher sur une case pendant
## son tour, et c'est lui qu'on délesterait.
var _unite_qui_prend: FicheEntite = null
var groupes: Array[GroupeEnnemis] = []
## Les alliés invoqués par la troupe : ni dans `equipe` (la troupe de la partie, où l'invoqué serait soigné,
## identifié et reparti dans la sauvegarde), ni dans `groupes` (les bandes d'EN FACE, où il compterait comme un
## ennemi à tuer).
##
## Leur camp se lit sur le PLATEAU : posée au camp des héros, la créature est de leur côté pour les règles qui ne
## connaissent que des CAMPS, et les créatures d'en face le voient comme une cible. La naissance passe par
## `GroupeEnnemis.instance_de` (duplicata, ses PV à elle).
var allies: Array[FicheEntite] = []
## ==============================================================================
## LE COMBAT D'ARMÉE (mode TACTIQUE) : UN PION = PLUSIEURS CRÉATURES
## ==============================================================================
##
## Vrai quand la bataille se joue dans le mode TACTIQUE : les unités sont GROUPÉES — plusieurs créatures
## du même modèle sous un seul sprite, avec leur nombre sur l'étiquette — et le tour appartient au pion,
## plus à chaque créature. C'est le style « Heroes of Might and Magic » : un combat d'armées. Les autres
## modes gardent leurs unités individuelles (le STRATÉGIQUE sur ce plateau, le CLASSIQUE dans le couloir).
##
## Le pion que le plateau voit est le membre ACTIF de son unité (voir `UniteGroupee`) : c'est lui qui
## occupe les cases, porte le sprite et joue le tour. Les autres membres attendent en réserve et prennent
## le relais quand il tombe (voir `_remplacer_le_membre_tombe`).
var _mode_armee: bool = false
## Les unités groupées de la bataille, une par pion : la troupe d'abord, puis les groupes d'en face.
var _unites_armee: Array[UniteGroupee] = []
## Index inverse membre → unité groupée : `_unite_de` le consulte en O(1) au lieu de parcourir
## les 1000 membres d'un groupe à chaque appel (nom coloré, ciblage, IA, promotions).
var _unite_par_membre: Dictionary = {}
## L'ordre du tour : la file de `ReglesTactiques`, la même que celle de l'écran de combat.
var ordre: Array[FicheEntite] = []
var index_du_tour: int = 0
var unite_active: FicheEntite = null
## Ce que l'unité active peut atteindre ce tour-ci, et qui elle peut frapper.
var positions_atteignables: Dictionary = {}
var cibles_possibles: Array[FicheEntite] = []
var combat_fini: bool = false

## Ce que la PRÉSENTATION est en train de montrer : tant qu'une image marche, on ne prend aucun clic et le tour
## attend. Les RÈGLES, elles, ont déjà eu lieu : le plateau est à jour avant le premier pas.
var mouvement_en_cours: bool = false
## L'action standard du tour est-elle épuisée ? Lecture de la réserve de l'unité active
## (`FicheEntite.actions_restantes`, dépensée par `ActionsDeCombat.payer_l_action`) : avec le défaut
## `actions = 1`, vrai dès qu'une action standard est prise ; avec deux actions ou plus, il ne s'allume qu'à la
## DERNIÈRE, les boutons restent donc vivants tant qu'il en reste une.
##
## Un combattant BOUGE (une fois) et AGIT (une fois : attaque, posture défensive ou cachette) : plus rien n'est
## cliquable et « Fin du tour » est la sortie. Le setter sert les anciens appels : `action_prise = false` rend une
## action standard à l'unité active, `action_prise = true` la lui retire.
var action_prise: bool:
	get:
		if unite_active == null:
			return false
		return not ActionsDeCombat.peut_payer_l_action(
			unite_active, GameConstants.TypeAction.STANDARD, true
		)
	set(valeur):
		if unite_active == null:
			return
		if valeur:
			unite_active.actions_restantes = 0
		else:
			unite_active.actions_restantes = maxi(1, unite_active.get_actions_max_totales())
			unite_active.minor_actions_restantes = maxi(1, unite_active.get_actions_mineures_max_totales())
## Le trajet que la dernière image a suivi (départ compris), tel que le plateau l'a calculé.
var dernier_chemin: Array[Vector2i] = []

## --- LES IMAGES DE L'ÉCRAN ---
var fond: TextureRect = null
var carte: Node2D = null
var etiquettes_tour: VBoxContainer = null
## La barre d'initiative, tout en haut sur toute la largeur, et le panneau de droite resserré (voir les
## constantes de disposition en tête de fichier).
var barre_initiative: PanelContainer = null
var panneau_du_tour: PanelContainer = null
var label_tour: Label = null
var label_ordre: RichTextLabel = null
var label_aide: Label = null
## Le journal est un RichTextLabel borné qui défile : `scroll_active` le rend défilant, `scroll_following` le fait
## descendre sur la dernière ligne quand le texte grandit, et `HAUTEUR_JOURNAL` borne sa hauteur, jamais son
## contenu.
var label_journal: RichTextLabel = null
## Les boutons du tour, mis à jour à chaque changement d'unité active (voir _mettre_les_boutons_a_jour).
var bouton_defense: Button = null
## Le bouton de la cachette : l'action est devenue une option du menu « Compétences & Aptitudes », mais ce bouton
## porte le mot de l'action et son icône, et son gestionnaire (`_on_cacher`) est celui qu'appelle l'entrée du
## menu.
var bouton_cacher: Button = null
## Le bouton d'attaque, gardé pour pouvoir s'éteindre comme les autres dans `_mettre_les_boutons_a_jour`.
var bouton_attaquer: Button = null
## Le nœud du telegraph qui suit la visée, et la rotation naturelle de sa scène, retenue à la création pour être
## réappliquée à chaque déplacement (voir `_suivre_la_zone_du_regard`).
var telegraph_survole: Node = null
var telegraph_rotation_naturelle: float = 0.0

## La fiche d'un adversaire, bâtie à la première demande puis réutilisée. `PopupFicheAdversaire` est une classe
## qui se bâtit elle-même (`.new()`), sans scène, contrairement à PopupFichePerso dont le `_ready` a besoin des
## nœuds de la sienne.
var _fiche_adversaire: PopupFicheAdversaire = null

var sprites: Dictionary = {}
var etiquettes: Dictionary = {}
## L'état d'animation de chaque créature animée : `walk`, `attack`, `hurt`, `die`… Il décide si un clip PASSAGER
## doit retomber au repos quand il se termine (voir `_sur_animation_terminee`). Une créature sans série n'y
## figure pas : elle est dessinée par un `Sprite2D`, qui ne sait pas animer.
var etats_animes: Dictionary = {}
## Le sens de la dernière action de chaque créature : la MARCHE et l'ATTAQUE demandent leur direction
## (`_animer(…, &"walk", …)`), le RETOUR AU REPOS non — ce carnet s'en souvient (voir `_animer`).
##
## `Direction.AUCUNE` n'y est jamais écrit : demander un état sans direction ne dit rien du regard, ça ne l'efface
## pas. Un combat neuf repart d'un carnet vide.
var directions_animees: Dictionary = {}
## La créature dont l'image marche (voir `_deplacer_l_image`) : c'est elle qu'on remet au repos à la fin du trajet.
var _creature_en_mouvement: FicheEntite = null

## Le pouvoir choisi pour ce tour : une entrée d'`ActionsDeCombat.actions_possibles` (un sort, une capacité, un
## objet qui en porte un), vide tant qu'aucun n'est choisi. Tant qu'il l'est, un clic sur une créature LANCE ce
## pouvoir au lieu de frapper à l'arme. Le ciblage reste ici : la couche reçoit ses cibles.
var pouvoir_choisi: Dictionary = {}
## L'attaque de base est-elle armée ? C'est le seul état qu'ajoute le bouton « Attaquer » : la liste des créatures
## à portée de l'arme est déjà remplie à chaque début de tour (voir `_cibles_a_portee`) et allume déjà le rouge
## dans le dessin. Sans ce drapeau, un clic ne frappe plus, il explique.
var attaque_armee := false
## Le déplacement déjà parcouru, en points : remis à zéro à chaque tour neuf, il s'ajoute à chaque pas. Le coût est
## celui du terrain (voir `PlateauTactique.cout_de`), jamais un simple nombre de cases.
##
## C'est un FLOTTANT : un terrain peut coûter 1,5 case, et un `int` qui reçoit `+= 1.5` vaut 3 sans échouer — la
## demi-case disparaîtrait en silence.
var deplacement_depense := 0.0
## La case que la souris survole, pour montrer la FORME d'un pouvoir de zone. Hors du plateau elle vaut une case
## impossible, ce qui fait disparaître l'aperçu quand la souris sort de la carte.
##
## Ce n'est qu'une position : l'aperçu se DÉDUIT de cette case et du pouvoir choisi à chaque dessin, il ne peut
## donc pas rester affiché après coup.
var case_survolee := Vector2i(-1, -1)
## Le tour du mur, en huitièmes : 0 veut dire « je ne dis rien » et le mur suit le clic ; les sept valeurs suivantes
## le font tourner d'un clic droit (voir ReglesTactiques.PAS_DES_HUIT_DIRECTIONS). Il se remet à zéro quand le
## pouvoir s'oublie (voir `_depenser_l_action` et `_on_attaquer`), sinon le mur suivant hériterait de la rotation du
## précédent.
var rotation_du_mur := 0
## Le bouton qui ouvre la liste des pouvoirs de l'unité active, et cette liste elle-même.
var bouton_pouvoirs: Button = null
## Le bouton « Objet », à part de « Pouvoirs » : les sorts d'un côté, les objets utilisables de l'autre. Ce qui les
## sépare est le TYPE lu dans `actions_possibles` (voir `_remplir_le_menu_des_pouvoirs`), l'écran ne tient aucune
## liste d'objets à lui.
var bouton_objet: Button = null
## Le bouton « Équiper » : il paie l'action standard sans toucher au déplacement, les deux ressources étant séparées
## (`_depenser_l_action()`).
var bouton_equiper: Button = null
## Le bouton « Compétences & Aptitudes », posé juste après « Sorts & Capacités » : les deux écrans offrent les mêmes
## actions DANS LE MÊME ORDRE. Il n'a pas d'icône (voir IconesDesActionsDeCombat) et garde donc son mot.
var bouton_aptitudes: Button = null
## « Se déplacer » : il ne calcule rien, la zone bleue était déjà connue (`positions_atteignables`, posée à
## l'ouverture du tour). Il lui DONNE LA PAROLE : sans lui, elle s'allumait toute seule et le premier clic venu
## faisait avancer le personnage.
var bouton_se_deplacer: Button = null
## Le bouton « Fin du tour », tenu ici pour pouvoir s'éteindre quand c'est le tour d'un adversaire.
var bouton_fin_de_tour: Button = null
## Le déplacement est-il armé ? Vrai après « Se déplacer », faux à chaque tour neuf (voir `_ouvrir_la_main`) ; seul
## lui autorise un clic à faire avancer l'unité (voir `_unhandled_input`).
var deplacement_arme: bool = false
## Le placement manuel des unités du joueur : vrai du début d'une bataille À MISSION jusqu'à ce que le joueur ait
## cliqué « Commencer le combat », pendant lequel il place ses héros DANS LEUR ZONE DE DÉPLOIEMENT, sans dépenser un
## point de mouvement et sans qu'aucun tour ne commence.
##
## Même geste que le déplacement : on remplit `positions_atteignables`, on allume `deplacement_arme`, le clic passe
## par `_deplacer`. Ce qui change : la zone est celle du déploiement (voir `_cellules_du_placement`), elle ne se
## réduit pas quand on avance, et rien ne commence avant le mot de la fin.
var placement_en_cours: bool = false
## Le héros que le joueur est en train de placer — celui dont les cases bleues sont peintes (voir `_rafraichir_les_cellules_du_placement`).
var heros_en_placement: FicheEntite = null
## Le bouton qui referme le placement, « Commencer le combat » (voir `_construire_le_panneau_de_droite`).
var bouton_commencer: Button = null
## Le joueur choisit-il qui agit ? Vrai dans un mode SANS INITIATIVE — le stratégique — tant qu'une autre unité de
## son camp attend son tour : le clic qui désigne l'unité passe avant tout le reste (voir `_choisir_l_unite_qui_agit`).
var en_attente_du_choix: bool = false
## Le tour est-il ouvert ? Notion à part de la fenêtre de choix : tant que rien n'est fait, le tour est ouvert (cases
## bleues, boutons vivants) ET la fenêtre reste ouverte, donc un clic sur un autre allié lui passe la main. Dès
## qu'une action est prise ou qu'un pas est fait, la fenêtre se referme, le tour reste ouvert.
var unite_ouverte: bool = false
## Les tuiles de la carte de la mission, sous le plateau. Voir `_peindre_les_tuiles`.
var tuiles_de_la_carte: Node2D = null
## La fiche de personnage, montée dans cet écran (Scenes/Hub/popup_fiche_perso.gd) et ouverte en mode « équipement
## seul » : on paie son tour pour changer son matériel, jamais pour monter de niveau.
var popup_fiche_perso: PopupFichePerso = null
## Vrai pendant que la fiche est ouverte (mêmes drapeaux que le combat classique) : distingue « on referme après
## avoir regardé » de « on referme sans être passé par le bouton ».
var _equipement_en_cours: bool = false
## Vrai si la fiche a MODIFIÉ quelque chose, ce qui fait payer l'action (voir `_sur_equipement_ferme`) ; regarder son
## sac ne coûte rien.
var _equipement_modifie: bool = false
var menu_pouvoirs: PopupMenu = null
## Ce que le menu propose, dans l'ordre : `id_pressed` rend un index et l'on retrouve ainsi l'entrée exacte — un sort
## ou un objet — que le joueur a cliquée.
var entrees_du_menu: Array = []


func _ready() -> void:
	# LA MUSIQUE DU COMBAT : celle de la rencontre d'où il est tiré, sinon la réserve du dossier des musiques de
	# combat (voir `MusiquesDeCombat`) — la même règle que l'écran classique.
	Son.jouer_musique(MusiquesDeCombat.pour_le_combat_en_cours())
	regles = GameState.get_regles()
	# La mission, si la partie en joue une : sa fiche de terrain contient tout le champ de bataille (mode, plateau,
	# dessin), sa scène peinte porte ses camps, et la mission ajoute ce qu'elle a écrit — identité, objectif,
	# événements — par-dessus (`Cartes.mission_complete`, voir `CarteStrategique.mission_complete`).
	mission = Cartes.mission_complete(GameState.mission_en_cours)
	terrain = _le_terrain_du_combat()
	# Le MODE tranche AVANT le plateau : le TACTIQUE est le combat d'armée (unités groupées sous un
	# même pion) et joue sur une GRILLE HEXAGONALE ; le STRATÉGIQUE et le CLASSIQUE gardent les
	# unités individuelles et la grille carrée. Une fiche de terrain TACTIQUE impose sa grille hexagonale,
	# même quand la configuration de la partie dit stratégique.
	_mode_armee = GameState.mode_de_combat() == GameConstants.ModeDeCombat.TACTIQUE \
			or (terrain != null and terrain.mode == FicheTerrainCombat.Mode.TACTIQUE)
	plateau = terrain.creer_plateau(
		PlateauTactique.Geometrie.HEXAGONALE if _mode_armee else PlateauTactique.Geometrie.CARREE
	)
	equipe = _la_troupe()
	groupes = _les_groupes_d_en_face()
	# Les unités se forment AVANT le déploiement, qui ne pose que le membre actif de chacune.
	if _mode_armee:
		_former_les_unites_armee()

	var restes := _deployer_les_deux_camps()
	ordre = ReglesTactiques.ordre_initiative(_les_combattants_pour_l_initiative(), regles)

	_construire_l_ecran()
	# Les icônes des boutons d'action, posées après la construction en code du panneau (voir
	# `_construire_le_panneau`) : mêmes quatre icônes que l'écran classique, et `IconesDesActionsDeCombat` comme
	# seul endroit pour leurs chemins.
	_poser_les_icones_des_actions()
	# Le « ▼ clic pour continuer » clignote doucement, comme celui de l'écran classique (voir combat.gd::_ready).
	# Un tween qui boucle, posé une seule fois : le montrer et le cacher ne fait que basculer sa visibilité (voir
	# `_attendre_le_clic`).
	if indicateur_attente != null:
		var tween_attente := create_tween().set_loops()
		tween_attente.tween_property(indicateur_attente, "modulate:a", 0.35, 0.6)
		tween_attente.tween_property(indicateur_attente, "modulate:a", 1.0, 0.6)
	_poser_le_decor()
	_creer_les_images()

	# L'IDENTIFICATION DES CRÉATURES EST RÉSERVÉE AU COMBAT CLASSIQUE (demande de l'auteur) : cet écran-ci (tactique
	# et stratégique) ne lance AUCUN jet de connaissance et n'écrit aucune phrase au journal. Le bestiaire reste
	# celui que la partie a appris dans le couloir. En ÉCHANGE, pas d'identification = pas de secret : la fiche
	# d'une créature s'ouvre ENTIÈRE (voir `_ouvrir_la_fiche_sous_la_souris`, qui passe le rang maximal).

	if restes.size() > 0:
		_dire(Traduction.texte("COMBAT_TACTIQUE_READY_TEXT_CREATURE_ONT") % restes.size())
	if ordre.is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_READY_TEXT_EMPTY"))
		return
	# Le placement manuel passe avant le premier tour : sur une MISSION jouée dans un mode à zones, la bataille attend
	# que le joueur ait placé ses unités (`_ouvrir_le_placement`). Partout ailleurs, elle rend faux.
	if _ouvrir_le_placement():
		return
	_commencer_le_tour()


## Le terrain que le LIEU déclare : un étage de donjon comme une région référencent directement leur
## `FicheTerrainCombat` (`DonjonEtage.terrain_combat`, `FicheRegion.terrain_combat`). L'étage passe avant la
## région ; sans rien de déclaré, c'est l'arène par défaut.
func _terrain_declare_par_le_lieu() -> FicheTerrainCombat:
	if GameState.etage_combat != null:
		if GameState.etage_combat.terrain_combat != null:
			return GameState.etage_combat.terrain_combat
		return TerrainsDeCombat.arene_par_defaut()
	if GameState.region != null and GameState.region.terrain_combat != null:
		return GameState.region.terrain_combat
	return TerrainsDeCombat.arene_par_defaut()


## La troupe du joueur : ceux qui se tiennent debout (l'écran actuel écarte les morts de la même façon).
func _la_troupe() -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	if GameState.equipe_active == null:
		return membres
	for membre in GameState.equipe_active.membres:
		if membre != null and membre.est_vivant():
			membres.append(membre)
	return membres


## La rencontre en cours, telle que le jeu la prépare : `{ fiche, quantite, distance }` par groupe — la même
## lecture que l'écran de combat (voir `combat.gd::initialiser_combat`, qui en fait des `GroupeEnnemis`).
func _la_rencontre() -> Array[GroupeEnnemis]:
	# Le plafond de cinq emplacements suit le mode : en tactique une rencontre de donjon tient dans l'écran, en
	# stratégique elle s'étale sur la carte. Seul le NOMBRE de groupes lus change, la lecture des données est la même.
	var plafond := GameConstants.PLAFOND_DE_MONSTRES
	if GameConstants.les_plafonds_tombent(GameState.mode_de_combat()):
		plafond = GameState.rencontre_en_cours.size()
	var faits: Array[GroupeEnnemis] = []
	for i in range(mini(GameState.rencontre_en_cours.size(), plafond)):
		var donnees: Dictionary = GameState.rencontre_en_cours[i]
		faits.append(GroupeEnnemis.new(i, donnees.fiche, donnees.quantite, donnees.distance))
	return faits


## ==============================================================================
## LA MISSION — ce qu'une `FicheMission` change à cette préparation, et RIEN de plus
## ==============================================================================
##
## Quand la mission est nulle, la préparation reste celle du jeu sans mission. Ce que la mission apporte — sa carte,
## ses deux camps, ses points de pose, ses unités — ne touche aucune règle : le plateau, les jets, le journal et
## l'initiative restent les mêmes objets, appelés de la même façon.

## La carte de ce combat : celle de la MISSION quand elle en apporte une, celle du LIEU sinon (un étage de donjon qui
## déclare son terrain, ou l'arène par défaut).
func _le_terrain_du_combat() -> FicheTerrainCombat:
	if mission != null and mission.terrain != null:
		return mission.terrain
	return _terrain_declare_par_le_lieu()


## Les groupes d'en face : ceux de la MISSION quand elle en aligne, ceux de la rencontre du donjon sinon. La
## rencontre de donjon garde son plafond de cinq emplacements, une mission n'a pas cette limite.
func _les_groupes_d_en_face() -> Array[GroupeEnnemis]:
	if mission != null:
		return des_groupes(mission.ennemis)
	return _la_rencontre()


## Des `GroupeEnnemis` à partir de données de rencontre — `{ fiche, quantite, distance }` par groupe, la forme que
## `FicheRencontre.tirer_rencontre()` rend et que les deux écrans lisent.
##
## Sans plafond (une mission en aligne autant qu'elle veut), et un groupe sans fiche est ignoré plutôt que de faire
## tomber le combat. Statique parce qu'elle ne lit rien de l'écran.
static func des_groupes(donnees: Array) -> Array[GroupeEnnemis]:
	var faits: Array[GroupeEnnemis] = []
	for i in range(donnees.size()):
		var groupe: Dictionary = donnees[i]
		var modele: FicheEntite = groupe.get("fiche", null)
		if modele == null:
			continue
		faits.append(GroupeEnnemis.new(
			faits.size(),
			modele,
			maxi(0, int(groupe.get("quantite", 1))),
			int(groupe.get("distance", GameConstants.Distance.CLOSE))
		))
	return faits


## La zone du camp d'en face, quand le mode s'en sert : les cases que la carte dessine pour lui, et RIEN quand le
## mode se déploie par bandes (tactique, classique).
##
## C'est le MODE qui décide, jamais le système : la zone n'est pas une règle de jeu mais une façon de poser ses
## troupes. La porte est celle du reste de l'écran : `GameState.mode_de_combat()`. Une mission se joue sur une
## configuration stratégique, donc les deux disent la même chose.
func _la_zone_du_camp_d_en_face() -> Array[Vector2i]:
	if mission == null or not _deploiement_en_zone():
		return [] as Array[Vector2i]
	return mission.cases_des_ennemis


## Le déploiement se fait-il par zones, ou par bandes ? C'est le MODE qui tranche, jamais le système : un jeu d20
## joué sur le plateau se déploie en bandes, un jeu SRPG en tactique aussi.
##
## Écrit une seule fois : deux choses le demandent — la zone du camp d'en face et le placement manuel de la troupe
## (voir `_ouvrir_le_placement`).
func _deploiement_en_zone() -> bool:
	return GameState.mode_de_combat() == GameConstants.ModeDeCombat.STRATEGIQUE


## Les deux camps sur le plateau. Sans mission, c'est le déploiement d'hier (`DeploiementTactique.placer`).
##
## Avec une mission : la troupe de la partie si elle participe (sa zone), les unités de la mission (leur plan
## d'abord), et les groupes d'en face (chacun dans la bande de sa distance, à son plan quand la mission en donne un).
## Rend les créatures restées dehors — l'écran les ANNONCE, jamais ne les cache.
func _deployer_les_deux_camps() -> Array[FicheEntite]:
	if mission == null:
		if _mode_armee:
			return _deployer_les_unites_groupees()
		return DeploiementTactique.placer(plateau, equipe, groupes, graine_du_deploiement)

	var restes: Array[FicheEntite] = []
	if mission.la_troupe_participe and not equipe.is_empty():
		# En combat d'armée, seul le membre ACTIF de chaque pion se pose : les réserves ne bloquent
		# aucune case et ne prennent aucun tour.
		var troupe_a_poser: Array[FicheEntite] = equipe
		if _mode_armee:
			troupe_a_poser = _actifs_des_unites(true)
		# La zone du joueur est le repli de sa propre troupe : `placer_un_camp` enchaîne les places peintes, la zone du
		# camp puis la bande du mode, et l'appel sans zone posait le surplus dans la bande de repli, qui recouvre la
		# zone d'en face.
		restes.append_array(DeploiementTactique.placer_un_camp(
			plateau, troupe_a_poser, mission.cases_de_la_troupe, GameConstants.CampTactique.HEROS,
			0, graine_du_deploiement, mission.zone_de_la_troupe
		))
	restes.append_array(_deployer_les_unites_de_mission())

	var plans_des_ennemis := FicheMission.positions_des_groupes(mission.ennemis)
	for i in range(groupes.size()):
		var points: Array[Vector2i] = (
			plans_des_ennemis[i] if i < plans_des_ennemis.size() else [] as Array[Vector2i]
		)
		var membres_a_poser: Array[FicheEntite] = groupes[i].membres
		if _mode_armee:
			var actif := groupes[i].get_premier_vivant()
			membres_a_poser = [] as Array[FicheEntite]
			if actif != null:
				membres_a_poser.append(actif)
		# La BANDE suit la distance du groupe, exactement comme le déploiement par zone (voir `placer`).
		# La zone ennemie de la carte passe avant elle, mais seulement en mode stratégique : c'est le MODE qui tranche,
		# jamais le système (voir `_deploiement_en_zone`).
		restes.append_array(DeploiementTactique.placer_un_camp(
			plateau, membres_a_poser, points, GameConstants.CampTactique.ENNEMIS,
			groupes[i].distance, graine_du_deploiement, _la_zone_du_camp_d_en_face()
		))
	return restes


## ==============================================================================
## LE COMBAT D'ARMÉE : LES UNITÉS GROUPÉES
## ==============================================================================

## Bâtit les unités groupées du mode TACTIQUE : chaque héros de la troupe devient un pion de
## `FicheEntite.nombre_dans_l_unite` créatures (les autres sont ses copies, créées ici pour ce combat),
## et chaque groupe d'en face devient un pion de ses membres. Un allié né en cours de route n'est pas
## ici : `_unite_de` le traite comme un pion à lui seul.
func _former_les_unites_armee() -> void:
	_unites_armee.clear()
	_unite_par_membre.clear()
	for heros in equipe:
		if heros == null:
			continue
		var unite := UniteGroupee.new()
		unite.membres.append(heros)
		unite.nom = heros.nom
		unite.camp = GameConstants.CampTactique.HEROS
		unite.est_de_la_troupe = true
		unite.distance = GameConstants.Distance.CLOSE
		for _i in range(maxi(0, heros.nombre_dans_l_unite - 1)):
			# Une copie PROFONDE : la créature du groupe a ses propres PV, ses propres usages, son
			# propre équipement — c'est la règle d'un groupe du couloir (voir `GroupeEnnemis`).
			var copie: FicheEntite = heros.duplicate(true) as FicheEntite
			if copie == null:
				continue
			copie.nombre_dans_l_unite = 1
			unite.membres.append(copie)
		_unites_armee.append(unite)
		for membre in unite.membres:
			if membre != null:
				_unite_par_membre[membre] = unite
	for groupe in groupes:
		if groupe == null:
			continue
		var unite := UniteGroupee.new()
		# LA MÊME TABLE que le groupe, pas une copie : `accueillir` et `remplacer` d'un patron
		# modifient `groupe.membres`, et l'unité doit voir les mêmes membres.
		unite.membres = groupe.membres
		unite.nom = groupe.nom_groupe
		unite.camp = GameConstants.CampTactique.ENNEMIS
		unite.est_de_la_troupe = false
		unite.distance = groupe.distance
		_unites_armee.append(unite)
		for membre in unite.membres:
			if membre != null:
				_unite_par_membre[membre] = unite


## L'unité groupée de ce combattant, ou null quand le mode n'est pas l'armée (ou pour un allié né en
## cours de route, qui est un pion à lui seul).
func _unite_de(combattant: FicheEntite) -> UniteGroupee:
	if not _mode_armee or combattant == null:
		return null
	if _unite_par_membre.has(combattant):
		return _unite_par_membre[combattant] as UniteGroupee
	# Rattrapage : un membre ajouté après la formation (renfort d'un patron) n'est pas encore
	# dans l'index. On le cherche une fois, puis on l'y range pour tous les appels suivants.
	for unite in _unites_armee:
		if unite.contient(combattant):
			_unite_par_membre[combattant] = unite
			return unite
	return null


## Combien de créatures vivantes porte le pion de ce combattant : 1 hors mode armée, ou pour une
## créature qui n'appartient à aucune unité groupée (un allié invoqué).
func _nombre_de_l_unite(combattant: FicheEntite) -> int:
	var unite := _unite_de(combattant)
	if unite == null:
		return 1
	return unite.nombre_de_vivants()


## Les membres ACTIFS des unités groupées d'un camp : ce sont eux, et eux seuls, que le déploiement
## pose. `de_la_troupe` à vrai pour les héros, faux pour les groupes d'en face.
func _actifs_des_unites(de_la_troupe: bool) -> Array[FicheEntite]:
	var actifs: Array[FicheEntite] = []
	for unite in _unites_armee:
		if unite.est_de_la_troupe != de_la_troupe:
			continue
		var actif := unite.get_actif()
		if actif != null:
			actifs.append(actif)
	return actifs


## Le déploiement du mode armée, sans mission : UN corps par pion (son membre actif), posé par le
## MÊME déploiement par bandes que les unités individuelles (`DeploiementTactique.placer`) — un
## gobelin « CLOSE » arrive donc au contact, un archer « LONG » à l'autre bout. Les réserves ne
## sont pas posées : elles ne bloquent aucune case et ne prennent aucun tour.
func _deployer_les_unites_groupees() -> Array[FicheEntite]:
	var heros: Array[FicheEntite] = _actifs_des_unites(true)
	var groupes_a_placer: Array[GroupeEnnemis] = []
	for unite in _unites_armee:
		if unite.est_de_la_troupe:
			continue
		var actif := unite.get_actif()
		if actif == null:
			continue
		var enveloppe := GroupeEnnemis.new(groupes_a_placer.size(), null, 0, unite.distance)
		enveloppe.membres.append(actif)
		groupes_a_placer.append(enveloppe)
	return DeploiementTactique.placer(plateau, heros, groupes_a_placer, graine_du_deploiement)


## Qui tire son initiative : en combat d'armée, UNE entrée par pion (le membre actif de chaque unité
## posée), pour que le tour soit partagé par le groupe ; partout ailleurs, tous les combattants.
func _les_combattants_pour_l_initiative() -> Array[FicheEntite]:
	if not _mode_armee:
		return _tous_les_combattants()
	# UN membre actif par unité posée, plus les alliés invoqués posés : on ne parcourt jamais les
	# réserves d'un groupe (1000 membres) pour savoir qui joue.
	var poses: Array[FicheEntite] = []
	for unite in _unites_armee:
		var actif := unite.get_actif()
		if actif != null and plateau.est_posee(actif) and not poses.has(actif):
			poses.append(actif)
	for allie in allies:
		if allie != null and plateau.est_posee(allie) and not poses.has(allie):
			poses.append(allie)
	return poses


## Les unités du joueur pour cette mission : elles naissent dupliquées (`GroupeEnnemis.instance_de`, la seule façon
## d'entrer en jeu) et entrent dans `allies`, qui ne touche NI `equipe` (la partie, donc la sauvegarde) NI les bandes
## d'en face.
##
## `allies` porte déjà la naissance, le camp, la file d'initiative (`_tous_les_combattants`), les soins, les cibles
## et l'affichage. Seules les unités posées sur le plateau entrent dans le camp : une créature non posée serait un
## fantôme dans la file d'initiative.
func _deployer_les_unites_de_mission() -> Array[FicheEntite]:
	var restes: Array[FicheEntite] = []
	var plans := FicheMission.positions_des_groupes(mission.unites)
	for i in range(mission.unites.size()):
		var donnees: Dictionary = mission.unites[i]
		var modele: FicheEntite = donnees.get("fiche", null)
		if modele == null:
			continue
		var nees: Array[FicheEntite] = []
		for _copie in range(maxi(0, int(donnees.get("quantite", 1)))):
			var bete := GroupeEnnemis.instance_de(modele)
			if bete != null:
				nees.append(bete)
		var points: Array[Vector2i] = plans[i] if i < plans.size() else [] as Array[Vector2i]
		var restees_du_groupe := DeploiementTactique.placer_un_camp(
			plateau, nees, points, GameConstants.CampTactique.HEROS, 0, graine_du_deploiement
		)
		for bete in nees:
			if not restees_du_groupe.has(bete):
				allies.append(bete)
		restes.append_array(restees_du_groupe)
	return restes


func _tous_les_combattants() -> Array[FicheEntite]:
	# Un dictionnaire de déjà-vus : `tous.has(membre)` était linéaire, donc la boucle des réserves
	# d'un groupe de 1000 coûtait un million de comparaisons À CHAQUE APPEL (et l'IA en fait des
	# dizaines par décision). L'ordre de la liste reste exactement le même.
	var tous: Array[FicheEntite] = []
	var vus: Dictionary = {}
	for membre in equipe:
		if membre != null and not vus.has(membre):
			vus[membre] = true
			tous.append(membre)
	# Les alliés invoqués en font partie : c'est par cette porte qu'ils sont visibles de tout le reste — cibles,
	# zones, déplacements et images.
	for allie in allies:
		if allie != null and not vus.has(allie):
			vus[allie] = true
			tous.append(allie)
	for groupe in groupes:
		for membre in groupe.membres:
			if membre != null and not vus.has(membre):
				vus[membre] = true
				tous.append(membre)
	if _mode_armee:
		# Les RÉSERVES de la troupe (les copies d'un pion groupé) n'appartiennent à aucune des listes
		# ci-dessus : sans elles, la promotion d'un membre tombé ne trouverait pas sa fiche pour lui
		# faire une image, et les patrons ne les verraient pas. Elles restent invisibles du plateau
		# tant qu'elles ne sont pas posées (`plateau.est_posee` fait le tri).
		for unite in _unites_armee:
			for membre in unite.membres:
				if membre != null and not vus.has(membre):
					vus[membre] = true
					tous.append(membre)
	return tous


func _vivants() -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for combattant in ordre:
		if combattant != null and combattant.est_vivant():
			vivants.append(combattant)
	return vivants


## « HÉROS » veut dire « membre de la troupe », et rien d'autre : c'est ce que les gains, l'équipement et la fiche de
## personnage lisent. Un allié INVOQUÉ n'en est pas un (voir le champ `allies`).
func _est_un_heros(combattant: FicheEntite) -> bool:
	if equipe.has(combattant):
		return true
	# En combat d'armée, une RÉSERVE de la troupe qui prend le relais d'un membre tombé est un héros
	# comme celui qu'elle remplace : même camp, même main du joueur, même couleur.
	if _mode_armee:
		var unite := _unite_de(combattant)
		return unite != null and unite.est_de_la_troupe
	return false


## Un allié invoqué par la troupe (voir le champ `allies`).
func _est_un_allie_invoque(combattant: FicheEntite) -> bool:
	return combattant != null and allies.has(combattant)


## De quel côté se bat ce combattant : la troupe, ou ses invoqués. C'est ce que le JOURNAL lit pour choisir sa
## teinte — un allié invoqué se lit comme un allié, qu'il soit joué par le joueur ou par l'IA. Le plateau répond déjà
## à cette question par le CAMP (`plateau.camp_de`).
func _est_du_cote_des_heros(combattant: FicheEntite) -> bool:
	return _est_un_heros(combattant) or _est_un_allie_invoque(combattant)


## Qui commande ce combattant ? Un héros de la troupe : toujours le joueur. Un allié INVOQUÉ : l'IA par défaut
## (`GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA`) — elle prend pour cibles le camp d'en face et considère les héros
## comme ses alliés — ou le JOUEUR quand la constante est fausse, auquel cas il ouvre sa main comme un héros.
##
## Seule question que se pose l'écran pour ouvrir la main (voir `_ouvrir_la_main`) et allumer ses boutons
## (`_mettre_les_boutons_a_jour`) ; les gains, l'équipement et la fiche lisent `_est_un_heros`.
func _est_commande_par_le_joueur(combattant: FicheEntite) -> bool:
	if _est_un_heros(combattant):
		return true
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		return false
	return _est_un_allie_invoque(combattant)


## Le nom d'un combattant, coloré par le vocabulaire du journal partagé (voir JournalDeCombat.nom_de).
##
## L'écran dit au journal la seule chose que celui-ci ne peut pas deviner : de quel côté il a mis la créature.
## « Pas du côté des héros » veut dire « une créature du camp d'en face ». Un allié invoqué se lit comme un allié
## (`_est_du_cote_des_heros`), qu'il soit joué par le joueur ou par l'IA. Pendant de `combat.gd::_nom_colore`.
func _nom_colore(entite: FicheEntite) -> String:
	if entite == null:
		return Traduction.texte("COMMON_QUELQU_UN_TEXT")
	return JournalDeCombat.nom_de(entite.nom, _est_du_cote_des_heros(entite))


## La portée de l'attaque : c'est l'ARME TENUE qui décide de l'allonge, la portée naturelle de la créature ne sert
## qu'à défaut — un archer sans arc frappe au contact, un porteur de pique à deux cases. Même lecture que
## `combat.gd`.
##
## On lit l'arme TENUE (`get_arme_equipee()`), pas `attaquer_avec_arme()` : cette dernière lance les dés de dégâts,
## et demander une portée ne doit pas faire rouler un dé.
func _portee_de(combattant: FicheEntite) -> int:
	var portee: int = combattant.portee
	var arme := combattant.get_arme_equipee()
	if arme != null:
		# En cases d'abord : `FicheItem.range_squares` est la portée de l'objet en cases (allonge d'une arme, distance
		# d'un objet qu'on jette), 0 voulant dire « je ne dis rien ». La bande `portee` (mêlée, proche, long…) est une
		# notion du combat classique où les créatures sont alignées : elle ne parle qu'À DÉFAUT.
		portee = arme.range_squares if arme.range_squares > 0 else arme.portee
	# Son attaque de base compte aussi : une créature sans arme équipée dont la fiche déclare une attaque de base voit
	# sa portée — c'est la PLUS GRANDE de ce qu'elle peut faire. Elle est lue par la règle des zones
	# (`ReglesTactiques.portee_effective_d_une_capacite`, où un cône porte à sa `taille_de_zone`), comme pour les
	# pouvoirs (`_portee_d_un_pouvoir`), et vaut pour tout le monde.
	for attaque in combattant.get_attaques_de_base():
		var taille_effective := _taille_de_zone(attaque) if _mode_armee else -1
		portee = maxi(portee, ReglesTactiques.portee_effective_d_une_capacite(attaque, taille_effective))
	return maxi(1, portee)


## La portée qui a cours : celle du POUVOIR choisi s'il y en a un, celle de l'ARME sinon. Même question que
## `_cibles_a_portee`, la réponse ne doit venir que d'un endroit.
func _portee_en_cours() -> int:
	if not pouvoir_choisi.is_empty():
		# Par la fonction partagée : un pouvoir servi par un objet se lance à la portée DE CET OBJET (voir
		# `_portee_du_pouvoir_choisi`).
		return _portee_du_pouvoir_choisi()
	if unite_active == null:
		return 1
	return _portee_de(unite_active)


## La même question pour le BAS de l'intervalle (mode stratégique) : à quelle distance la plus COURTE l'attaque en
## cours passe-t-elle ? Jumelle de `_portee_en_cours` : la nappe des cases et le rouge des cibles doivent dire la
## même chose (voir `_cases_a_portee`), sans quoi un arc afficherait en jaune la case de son voisin.
##
## Pour un pouvoir, le minimum vient de l'OBJET qui le sert quand celui-ci en écrit un, de la capacité sinon : une
## donnée muette ne dit rien (voir `_portee_du_pouvoir_choisi`).
func _portee_minimale_en_cours() -> int:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null:
		return 1 if unite_active == null else ReglesStrategiques.portee_minimale_de(unite_active)
	return _le_minimum_du_pouvoir(cap, pouvoir_choisi.get("objet", null))


## Le minimum d'un pouvoir — et celui de l'OBJET qui le sert quand il en écrit un. Voir `_portee_minimale_en_cours`.
func _le_minimum_du_pouvoir(cap: FicheCapacite, objet: FicheItem = null) -> int:
	if objet != null and objet.range_squares_min > 0:
		return objet.range_squares_min
	if cap == null:
		return 1
	return maxi(1, cap.range_squares_min)


## Les cases à portée de l'unité, pour la nappe jaune/orangé.
##
## La règle n'est pas recopiée ici : la distance est demandée à `plateau.distance_des_corps`, comme
## `_cibles_a_portee` décide qui est frappable, donc la nappe et le rouge disent forcément la même chose. Les murs
## sont écartés : ils occupent une case, mais on ne les vise pas. Le bas de l'intervalle compte autant que le haut,
## voir `_portee_minimale_en_cours`.
func _cases_a_portee() -> Array[Vector2i]:
	return _cases_a_portee_de(unite_active, _portee_en_cours(), _portee_minimale_en_cours())


## La nappe des cases à portée, pour n'importe qui : la zone de menace d'un adversaire qu'on survole allume la même
## couronne, à la même distance — une seule formule pour les deux.
func _cases_a_portee_de(combattant: FicheEntite, portee: int, minimum: int = 1) -> Array[Vector2i]:
	if combattant == null or plateau == null or not plateau.est_posee(combattant):
		return [] as Array[Vector2i]
	return _cases_a_portee_depuis(
		plateau.origine_de(combattant), plateau.taille_de(combattant), portee, minimum
	)


## La même couronne, depuis n'importe quelle case : la zone de menace d'un adversaire survolé est ce qu'il peut
## atteindre APRÈS AVOIR MARCHÉ, donc la couronne est tracée autour de chacune des cases où il peut s'arrêter (voir
## `_la_menace_survolee`).
func _cases_a_portee_depuis(ou: Vector2i, taille: Vector2i, portee: int, minimum: int = 1) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if plateau == null or portee <= 0:
		return cases
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var case_visee := Vector2i(x, y)
			if plateau.obstacles.has(case_visee):
				continue
			var ecart := plateau.distance_des_corps(ou, taille, case_visee, Vector2i(1, 1))
			if ecart >= maxi(1, minimum) and ecart <= portee:
				cases.append(case_visee)
	return cases


## La plus grande attaque ou capacité : la question que pose une zone de menace est « jusqu'où peut-il me toucher »,
## et une arme longue OU un sort long menace jusqu'à la PLUS LONGUE DES DEUX.
##
## On demande à la règle, pas à une seconde formule : `_portee_de` pour l'arme, `_portee_d_un_pouvoir` pour chaque
## capacité.
func _la_plus_grande_portee_de(combattant: FicheEntite) -> int:
	var plus_grande := _portee_de(combattant)
	if combattant == null:
		return plus_grande
	# On mesure la portée ZONE COMPRISE : un cône de 4 menace à 4, même si on ne le vise qu'à une case. La règle vit
	# dans `ReglesTactiques.portee_effective_d_une_capacite`, et c'est elle seule qu'on interroge.
	# Seulement les capacités utilisables : `get_capacites_a_proposer_en_combat` écarte déjà celles qu'on ne peut pas
	# lancer (épuisées, sans mana, hors règles).
	for capacite in combattant.get_capacites_a_proposer_en_combat():
		plus_grande = maxi(plus_grande, ReglesTactiques.portee_effective_d_une_capacite(capacite))
	return plus_grande


## La zone de menace de l'adversaire survolé : vert pour son déplacement, jaune pour la portée de sa plus grande
## attaque ou capacité, seulement quand aucune option n'est armée.
##
## Rien n'est stocké, donc rien n'est à éteindre : elle se DÉDUIT à chaque dessin de la case survolée et de ce qui est
## armé. Elle se tait dès qu'une option est armée (attaque ou pouvoir) : la question n'est alors plus « que peut-il me
## faire » mais « où est-ce que je frappe », et deux nappes concurrentes se brouilleraient.
##
## Elle ne parle que d'un vivant autre que l'unité active — la menace d'un mort n'existe pas — et elle parle aussi
## d'un ALLIÉ : seule l'unité active reste exclue, elle a déjà sa nappe et son bleu.
func _la_menace_survolee() -> Dictionary:
	if attaque_armee or not pouvoir_choisi.is_empty():
		return {}
	if unite_active == null or plateau == null or not plateau.est_dans_la_carte(case_survolee):
		return {}
	var menace := _le_combattant_sur(case_survolee)
	if menace == null or not menace.est_vivant() or menace == unite_active:
		return {}
	# `cases_accessibles` rend un DICTIONNAIRE (case d'arrêt -> chemin) : une nappe n'a que faire du chemin, on prend
	# les cases.
	var vert: Dictionary = plateau.cases_accessibles(
		plateau.origine_de(menace), ReglesTactiques.points_de_mouvement(menace),
		[] as Array[Vector2i], menace
	)
	# La nappe jaune est sa zone de menace, calculée dans `_la_zone_de_menace_depuis` — la MÊME fonction que celle de
	# l'unité active.
	var jaune := _la_zone_de_menace_depuis(menace, vert.keys())
	# L'info du survol se pose ailleurs (voir `_suivre_la_souris`), là où la CASE sous la souris se lit : cette fonction
	# n'est appelée que sur une créature, l'info ne s'éteindrait jamais en quittant la proie.
	return {
		"deplacement": vert.keys(),
		"portee": jaune,
		# Qui elle décrit : le dessin en a besoin pour peindre LE CORPS et non son coin (voir
		# `_les_cases_du_ployage`).
		"qui": menace,
	}


## L'info du survol : les chances de toucher, qui complètent les nappes au lieu de les doubler — le dessin dit OÙ une
## créature peut frapper, elle dit CE QU'ELLE A COMME CHANCES. C'est l'unité ACTIVE qui vise.
##
## Le chiffre vient de la porte unique (`ChancesDeToucher.pour`), donc des règles du combat en cours : un système qui
## ne saurait pas répondre (-1) n'écrit RIEN. Le POUVOIR choisi est passé quand il y en a un. On se tait sur les
## siens : survoler un allié ne demande pas de le frapper.
func _accorder_l_info_de_survol(menace: FicheEntite) -> void:
	var etiquette := _le_label_de_survol()
	if menace == null or unite_active == null \
			or _est_du_cote_des_heros(menace) == _est_du_cote_des_heros(unite_active):
		etiquette.visible = false
		return
	var choisie: FicheCapacite = null
	if pouvoir_choisi is Dictionary and pouvoir_choisi.get("capacite", null) is FicheCapacite:
		choisie = pouvoir_choisi["capacite"]
	var pourcentage: int = Chances.pour(regles, unite_active, menace, choisie)
	if pourcentage < 0:
		etiquette.visible = false
		return
	# Le chiffre seul : au-dessus de deux créatures déjà nommées, « 77 % » suffit et ne cache plus le champ de bataille.
	etiquette.text = "%d %%" % pourcentage
	etiquette.visible = true


## L'info-bulle du survol, la nôtre et non celle de Godot : cet écran IGNORE la souris (`_construire_l_ecran` pose
## `MOUSE_FILTER_IGNORE` pour que ses clics lui parviennent par `_input`), et Godot ne montre l'info-bulle d'un
## contrôle que s'il REÇOIT la souris — aucun `tooltip_text` n'aurait été lu.
##
## Elle se crée à la première demande, se pose en dernier enfant (donc dessinée par-dessus), ne prend jamais le clic
## et porte la couleur des SIENS : c'est la question du joueur, pas une parole de l'adversaire.
func _le_label_de_survol() -> Label:
	if label_survol == null:
		label_survol = Label.new()
		label_survol.name = "InfoSurvol"
		label_survol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_survol.add_theme_font_size_override("font_size", 18)
		label_survol.add_theme_color_override("font_color", GameConstants.COULEUR_ETIQUETTE_HEROS)
		label_survol.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label_survol.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
		label_survol.visible = false
		add_child(label_survol)
	return label_survol


## La zone de menace de n'importe quelle créature, depuis ses cases d'ARRÊT : la couronne de sa plus grande attaque
## tirée de chaque arrêt possible, plus les arrêts eux-mêmes. Elle sert aux deux nappes — celle de l'adversaire
## survolé (`_la_menace_survolee`) et celle de l'unité active (`_la_menace_de_l_unite_active`).
##
## Les arrêts font partie du résultat, donc le jaune CONTIENT toujours le vert. Seule la fenêtre autour de chaque arrêt
## est parcourue, jamais toute la grille : chaque dessin se paierait en saccades au survol.
func _la_zone_de_menace_depuis(qui: FicheEntite, arrets: Array) -> Array[Vector2i]:
	var jaune: Array[Vector2i] = []
	if qui == null or plateau == null or arrets.is_empty():
		return jaune
	var portee := _la_plus_grande_portee_de(qui)
	# Sa case la plus proche compte aussi (mode stratégique) : un archer ne touche pas collé à lui. Le minimum se lit
	# UNE FOIS, hors des deux boucles : il ne dépend que de la créature.
	var minimum := ReglesStrategiques.portee_minimale_de(qui)
	var taille := plateau.taille_de(qui)
	var marge := portee + maxi(0, taille.x - 1)
	var marge_y := portee + maxi(0, taille.y - 1)
	var vu: Dictionary = {}
	for arret: Vector2i in arrets:
		if not vu.has(arret):
			vu[arret] = true
			jaune.append(arret)
		for y in range(maxi(0, arret.y - marge_y), mini(plateau.hauteur - 1, arret.y + marge_y) + 1):
			for x in range(maxi(0, arret.x - marge), mini(plateau.largeur - 1, arret.x + marge) + 1):
				var case_visee := Vector2i(x, y)
				if vu.has(case_visee) or plateau.obstacles.has(case_visee):
					continue
				var ecart := plateau.distance_des_corps(arret, taille, case_visee, Vector2i(1, 1))
				if ecart >= minimum and ecart <= portee:
					vu[case_visee] = true
					jaune.append(case_visee)
	return jaune


## La menace de l'unité active, pour choisir où se mettre : elle se tait comme l'autre dès qu'une option est armée,
## où c'est la nappe jaune du JOUEUR qui parle. Elle ne parle que d'un héros dont le déplacement est ouvert : sans
## cases bleues il n'y a pas de « où se mettre », et un monstre n'a pas de déplacement à préparer.
##
## On ne rend que le jaune : son vert est déjà son déplacement bleu (`positions_atteignables`).
func _la_menace_de_l_unite_active() -> Array[Vector2i]:
	if attaque_armee or not pouvoir_choisi.is_empty():
		return [] as Array[Vector2i]
	if unite_active == null or plateau == null or not _est_un_heros(unite_active):
		return [] as Array[Vector2i]
	if positions_atteignables.is_empty():
		return [] as Array[Vector2i]
	return _la_zone_de_menace_depuis(unite_active, positions_atteignables.keys())


## Les cases qu'un corps peut occuper depuis ses arrêts : sa carcasse entière, moins ce qu'elle occupe DÉJÀ.
##
## On peint TOUTES les cases que sa carcasse recouvrirait, puis on retire celles qu'elle occupe déjà : le vert dit
## l'espace qu'il peut GAGNER, et ses propres pieds n'en sont pas. Un dictionnaire évite de repeindre deux fois la
## même case (les carcasses voisines se recouvrent).
func _les_cases_du_ployage(arrets: Array, qui: FicheEntite) -> Array[Vector2i]:
	var peintes: Array[Vector2i] = []
	if qui == null or arrets.is_empty() or plateau == null:
		return peintes
	var taille := plateau.taille_de(qui)
	var ses_pieds := {}
	for cellule in plateau.cellules_du_corps(plateau.origine_de(qui), taille):
		ses_pieds[cellule] = true
	var deja: Dictionary = {}
	for arret: Vector2i in arrets:
		for cellule in plateau.cellules_du_corps(arret, taille):
			if ses_pieds.has(cellule) or deja.has(cellule):
				continue
			deja[cellule] = true
			peintes.append(cellule)
	return peintes


## Qui est posé sur cette case, ou null. Les occupants se lisent par `plateaux_occupants` et l'appartenance d'une case
## se demande au plateau : un 2×2 occupe ses quatre cases.
func _le_combattant_sur(case_visee: Vector2i) -> FicheEntite:
	for combattant in plateaux_occupants():
		if plateau.est_posee(combattant) and plateau.cellules_de(combattant).has(case_visee):
			return combattant
	return null


## ==============================================================================
## L'ÉCRAN
## ==============================================================================

func _construire_l_ecran() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Un Control plein écran avale les clics par défaut (`MOUSE_FILTER_STOP`) : ils n'arrivent alors jamais à
	# `_unhandled_input`. L'écran lui-même ne prend donc aucun clic ; ses enfants qui ont besoin de la souris (le
	# panneau, ses boutons) gardent le leur.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	fond = TextureRect.new()
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Le décor passe derrière tout : à `z_index` zéro il recouvrait les TUILES de la carte de mission, posées sous le
	# plateau à `-1`. Avec le décor à `-1`, les tuiles passent devant lui et le dessin du plateau devant les tuiles.
	fond.z_index = -1
	add_child(fond)

	# La carte est un nœud à elle, qui se dessine par son propre signal : le plateau reste un objet de règles (aucun
	# nœud, aucun dessin) et l'écran seul sait à quoi il ressemble.
	carte = Node2D.new()
	carte.name = "Carte"
	carte.draw.connect(_dessiner_la_carte)
	# Le dessin de la carte de la mission se pose avant que le plateau n'entre dans l'arbre, ce qui le rend SYNCHRONE :
	# Godot refuse un `add_child` sur un nœud en train de se mettre en place, et tout ce qui se bâtit ici se bâtit HORS
	# de l'arbre — la carte et ses tuiles descendent d'un coup.
	_peindre_les_tuiles()
	add_child(carte)

	_construire_le_panneau()

	# La fiche de personnage est montée ici : la même que la taverne et le combat classique, en mode « équipement
	# seul ». Elle passe par-dessus le plateau et son panneau (rang 100 posé par son `_ready`), en plein écran pour se
	# centrer elle-même, invisible jusqu'à l'ouverture.
	# Ses deux signaux sont branchés une seule fois, ici, jamais dans `_on_equiper` : rebrancher le même appelable lève
	# une erreur en Godot.
	# On instancie SA scène (`Scenes/Hub/popup_fiche_perso.tscn`), pas son script : c'est là que la fiche trouve les
	# nœuds dont son `_ready` a besoin (ses deux listes, son cadre, ses dialogues).
	popup_fiche_perso = (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	popup_fiche_perso.name = "PopupFichePerso"
	popup_fiche_perso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Le rang 100 n'est PAS réécrit ici : la fiche le pose elle-même à l'entrée en scène (`z_index = 100`, voir son
	# `_ready`).
	popup_fiche_perso.visible = false
	popup_fiche_perso.fiche_modifiee.connect(_sur_equipement_modifie)
	popup_fiche_perso.visibility_changed.connect(_sur_equipement_ferme)
	add_child(popup_fiche_perso)


func _construire_le_panneau() -> void:
	# Deux zones, deux fonctions : la barre d'initiative en haut sur toute la largeur, et le panneau de droite
	# resserré, vertical, avec le journal.
	_construire_la_barre_d_initiative()
	_construire_le_panneau_de_droite()

	# La liste des pouvoirs est un menu déroulant : le nombre de sorts d'un héros varie et une rangée de boutons
	# déborderait du panneau dès le troisième. Il s'ouvre par-dessus le jeu, s'allonge seul et grise ce qui n'est pas
	# lançable. On ne le remplit pas ici : un menu vide à la construction, rempli à chaque ouverture.
	menu_pouvoirs = PopupMenu.new()
	menu_pouvoirs.name = "MenuPouvoirs"
	menu_pouvoirs.id_pressed.connect(_on_pouvoir_selectionne)
	add_child(menu_pouvoirs)


## La barre d'initiative, tout en haut sur toute la largeur : les noms s'y lisent d'un bout à l'autre, de celui qui
## joue au suivant.
func _construire_la_barre_d_initiative() -> void:
	var barre := PanelContainer.new()
	barre.name = "BarreInitiative"
	# Toute la largeur, collée au bord haut de l'écran : PRESET_TOP_WIDE.
	barre.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	barre.offset_bottom = HAUTEUR_BARRE_INITIATIVE
	add_child(barre)
	barre_initiative = barre

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.1, 0.92)
	style.border_color = Color(0.5, 0.5, 0.65, 0.8)
	# UNE SEULE BORDURE, EN BAS : la barre touche le bord haut de l'écran, un cadre de ce côté serait coupé.
	style.border_width_bottom = 1
	barre.add_theme_stylebox_override("panel", style)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 12)
	marge.add_theme_constant_override("margin_right", 12)
	marge.add_theme_constant_override("margin_top", 4)
	marge.add_theme_constant_override("margin_bottom", 4)
	barre.add_child(marge)

	# Le riche reste ici : la liste colore l'actif en rouge et grise les morts (voir `_l_ordre_en_rich`).
	label_ordre = _ajouter_etiquette_riche(marge, 16, Color(0.75, 0.78, 0.9, 1))


## Le panneau de droite, resserré et vertical : il n'est collé qu'à DROITE, sous la barre d'initiative, et
## LARGEUR_PANNEAU décide de sa largeur — la même valeur que le plateau lit (voir `_placer_la_carte`).
func _construire_le_panneau_de_droite() -> void:
	var cadre := PanelContainer.new()
	cadre.name = "Panneau"
	# Collé à droite, sous la barre : le panneau descend jusqu'en bas et c'est le JOURNAL qui prend la place qui
	# reste (voir plus bas).
	cadre.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	cadre.offset_left = -LARGEUR_PANNEAU
	cadre.offset_top = HAUTEUR_BARRE_INITIATIVE
	add_child(cadre)
	panneau_du_tour = cadre

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.1, 0.92)
	style.border_color = Color(0.5, 0.5, 0.65, 0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	cadre.add_theme_stylebox_override("panel", style)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 12)
	marge.add_theme_constant_override("margin_right", 12)
	marge.add_theme_constant_override("margin_top", 10)
	marge.add_theme_constant_override("margin_bottom", 10)
	cadre.add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.name = "Colonne"
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)
	etiquettes_tour = colonne

	# Le tour et le conseil répondent à « à qui le tour » et « que faire », au-dessus des boutons.
	label_tour = _ajouter_etiquette(colonne, 26, Color(1, 0.9, 0.6, 1))
	label_aide = _ajouter_etiquette(colonne, 17, Color(0.85, 0.97, 0.85, 1))

	# Les actions du tour, en colonne : le panneau est étroit, donc les boutons s'empilent au lieu de s'aligner. Le
	# vocabulaire et la règle viennent d'ActionsDeCombat, les mêmes que l'écran classique.
	var ligne_actions := VBoxContainer.new()
	ligne_actions.name = "Actions"
	ligne_actions.add_theme_constant_override("separation", 8)
	colonne.add_child(ligne_actions)

	# « Se déplacer » est le premier bouton de la colonne : « Défense » engage l'action du tour, et un bouton qui coûte
	# cher juste à côté d'un bouton qu'on presse souvent finit par se payer d'un clic de travers.
	bouton_se_deplacer = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMBAT_TACTIQUE_PANNEAU_DE_DROITE_TEXT_DEPLACER"), _on_se_deplacer)

	bouton_attaquer = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_ATTAQUE_TEXT"), _on_attaquer)
	bouton_pouvoirs = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_SORTS_CAPACITES_TEXT"), _on_pouvoirs)
	# « Compétences & Aptitudes » se pose entre les sorts et les objets : la même place que dans le combat classique,
	# les deux écrans offrant les mêmes actions DANS LE MÊME ORDRE.
	bouton_aptitudes = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_COMPETENCES_APTITUDES_TEXT"), _on_aptitudes)
	# « Objet » suit « Pouvoirs », comme dans le combat classique (Attaque, Sorts & Capacités, Compétences & Aptitudes,
	# Objets, Équiper, Défense).
	bouton_objet = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_OBJETS_TEXT"), _on_objet)
	# « Équiper » garde sa place du combat classique, dans le même ordre.
	bouton_equiper = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_EQUIPER_TEXT"), _on_equiper)
	bouton_defense = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte("COMMON_DEFENSE_TEXT"), _on_defense)
	# Le bouton de la cachette est toujours construit (il porte le mot et l'icône de l'action) mais n'occupe plus la
	# colonne : un enfant invisible est ignoré par le conteneur.
	bouton_cacher = _ajouter_un_bouton_d_action(ligne_actions, Traduction.texte(LIBELLE_CACHER), _on_cacher)
	bouton_cacher.visible = false

	# « Fin du tour » garde son texte : il n'y a pas d'icône pour cette action (voir `_poser_les_icones_des_actions`).
	# Tenu dans une variable de l'écran pour pouvoir être grisé quand la main n'est pas au joueur (voir
	# `_mettre_les_boutons_a_jour`).
	bouton_fin_de_tour = Button.new()
	bouton_fin_de_tour.name = "BtnFinDeTour"
	bouton_fin_de_tour.text = Traduction.texte("COMMON_FIN_DU_TOUR_TEXT")
	bouton_fin_de_tour.custom_minimum_size = Vector2(0, 44)
	bouton_fin_de_tour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_fin_de_tour.pressed.connect(_on_fin_de_tour)
	ligne_actions.add_child(bouton_fin_de_tour)

	# « Commencer le combat », la porte du placement manuel : il n'existe que pendant le placement (voir
	# `_mettre_les_boutons_a_jour`, qui le montre et l'éteint). Sans icône, comme « Fin du tour ».
	bouton_commencer = Button.new()
	bouton_commencer.name = "BtnCommencerLeCombat"
	bouton_commencer.text = Traduction.texte("COMBAT_TACTIQUE_PANNEAU_DE_DROITE_TEXT_COMMENCER_COMBAT")
	bouton_commencer.custom_minimum_size = Vector2(0, 44)
	bouton_commencer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_commencer.pressed.connect(_on_commencer_le_combat)
	bouton_commencer.visible = false
	ligne_actions.add_child(bouton_commencer)

	# Le journal, dans un cadre à hauteur fixe qui défile. Piège inverse de `_ajouter_etiquette_riche` : un journal qui
	# prendrait la hauteur de son contenu pousserait les boutons hors du panneau. On le BORNE (HAUTEUR_JOURNAL au
	# minimum, le reste du panneau au maximum), `scroll_following` le fait descendre sur la dernière ligne.
	label_journal = RichTextLabel.new()
	label_journal.name = "Journal"
	# Le journal interprète ses couleurs : les messages des règles arrivent déjà balisés
	# (« [color=#6be673]Rune[/color] récupère 19 PV »), comme les écrit `combat.gd::_log`.
	label_journal.bbcode_enabled = true
	label_journal.scroll_active = true
	label_journal.scroll_following = true
	label_journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_journal.custom_minimum_size = Vector2(0, HAUTEUR_JOURNAL)
	label_journal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_journal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label_journal.add_theme_font_size_override("normal_font_size", 18)
	label_journal.add_theme_color_override("default_color", Color(0.95, 0.95, 0.95, 1))
	colonne.add_child(label_journal)

	# « ▼ clic pour continuer », sous le journal et au même mot que l'écran classique (voir combat.tscn,
	# IndicateurAttente) : c'est sous le journal que le joueur regarde. Caché par défaut, il n'apparaît que pendant
	# l'attente (voir `_attendre_le_clic`, seul endroit qui le montre et le cache). Il ne prend pas la place du
	# journal, qui est en EXPAND_FILL.
	indicateur_attente = Label.new()
	indicateur_attente.name = "IndicateurAttente"
	indicateur_attente.visible = false
	indicateur_attente.text = Traduction.texte("COMMON_CLIC_POUR_CONTINUER_TEXT")
	indicateur_attente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indicateur_attente.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	indicateur_attente.add_theme_font_size_override("font_size", 16)
	indicateur_attente.add_theme_color_override("font_color", Color(0.85, 0.97, 0.85, 1))
	colonne.add_child(indicateur_attente)


## Un bouton d'action du panneau de droite : large comme le panneau et assez haut pour que son icône se lise, car
## c'est elle qui portera l'action (voir `_poser_les_icones_des_actions`). Le texte est posé ici, puis reculé en
## infobulle le temps de l'habillage.
##
## La hauteur est la seule commande de la taille de l'icône : `expand_icon` borne l'image sur la hauteur du bouton,
## HAUTEUR_BOUTON_D_ACTION est donc le seul endroit à tourner.
func _ajouter_un_bouton_d_action(parent: Node, texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(0, HAUTEUR_BOUTON_D_ACTION)
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.pressed.connect(action)
	parent.add_child(bouton)
	return bouton


## Les icônes des boutons d'action : les mêmes quatre icônes que l'écran classique, posées sur les mêmes actions.
## Les chemins vivent dans `IconesDesActionsDeCombat`, une seule fois pour les deux écrans ; « Fin du tour » n'a pas
## d'icône, il n'y en a que quatre (Attaquer, Défense, Se cacher, Pouvoirs).
##
## S'équiper en combat tactique : le même geste que dans le combat classique, sur la même fiche
## (`PopupFichePerso.ouvrir`, mode « équipement seul »). Le tour ne se paie que si quelque chose a changé
## (`fiche_modifiee`), et l'action prise ne ferme pas le déplacement (voir `_depenser_l_action`).
func _on_equiper() -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if not _peut_payer_action(GameConstants.TypeAction.STANDARD):
		_dire(Traduction.texte("COMBAT_ACTION_STANDARD_DU_PLANIFICATEUR_TEXT") % _nom_colore(unite_active))
		return
	if popup_fiche_perso == null:
		return
	_equipement_en_cours = true
	_equipement_modifie = false
	_dire(
		Traduction.texte("COMBAT_TACTIQUE_EQUIPER_TEXT_EQUIPEMENT_CHAQUE")
		% _nom_colore(unite_active)
	)
	popup_fiche_perso.ouvrir(unite_active, false, true)


## La fiche a modifié quelque chose (équiper, retirer…) : c'est ce qui fera payer l'action, à la fermeture.
func _sur_equipement_modifie() -> void:
	_equipement_modifie = true


## La fiche s'est refermée : si l'on y a changé quelque chose, l'ACTION est dépensée et le déplacement reste ouvert
## (voir `_depenser_l_action`). Le drapeau s'éteint avant de payer, sinon une première ouverture soldée ferait payer
## la seconde. Le garde sur `visible` est celui du classique : le signal se déclenche aussi à l'OUVERTURE.
func _sur_equipement_ferme() -> void:
	if not _equipement_en_cours:
		return
	if popup_fiche_perso != null and popup_fiche_perso.visible:
		return
	_equipement_en_cours = false
	if _equipement_modifie:
		# L'arme vient peut-être de changer, et le pion doit suivre. C'est ici et pas à chaque fermeture de fiche :
		# `_equipement_modifie` est le drapeau que la fiche lève quand quelque chose a changé. L'unité est relue,
		# elle n'est pas supposée vivante : entre l'ouverture et la fermeture, un tour a pu passer.
		if unite_active != null:
			_rafraichir_l_image_de(unite_active)
		_depenser_l_action()


func _poser_les_icones_des_actions() -> void:
	_habiller_une_action(bouton_attaquer, "attaquer", Traduction.texte("COMBAT_TACTIQUE_ACTION_ATTAQUER_TEXT"))
	_habiller_une_action(bouton_pouvoirs, "pouvoirs", Traduction.texte("COMBAT_TACTIQUE_ACTION_POUVOIRS_TEXT"))
	_habiller_une_action(bouton_objet, "objet", Traduction.texte("COMBAT_TACTIQUE_ACTION_OBJET_TEXT"))
	_habiller_une_action(bouton_equiper, "equiper", Traduction.texte("COMMON_EQUIPER_TEXT"))
	_habiller_une_action(bouton_defense, "defense", Traduction.texte("COMMON_DEFENSE_TEXT"))
	# La catégorie porte l'icône, pas l'action : l'image de la cachette, renommée `icon-skills.png`, habille le bouton
	# qui ouvre le menu, pendant exact du combat classique. Le bouton caché de la cachette garde son mot en infobulle.
	_habiller_une_action(bouton_aptitudes, "skills", Traduction.texte("COMMON_COMPETENCES_APTITUDES_TEXT"))
	# Le déplacement a son image aussi, demandée par le NOM DE L'ACTION (`deplacement`) et jamais par un chemin de
	# fichier : la table des icônes reste le seul endroit qui sait où sont les images (voir IconesDesActionsDeCombat).
	_habiller_une_action(bouton_se_deplacer, "deplacement", Traduction.texte("COMBAT_TACTIQUE_PANNEAU_DE_DROITE_TEXT_DEPLACER"))
	_habiller_une_action(bouton_cacher, "cacher", Traduction.texte(LIBELLE_CACHER))


## Une action en icône seule, et son libellé en infobulle : une icône seule sans infobulle ne dit plus ce que fait le
## bouton, le libellé recule donc d'un cran au lieu de disparaître.
##
## Le texte ne tombe que si l'icône est là : si le fichier de l'image manquait (voir `IconesDesActionsDeCombat`),
## vider le texte ferait une case blanche. On garde le mot comme filet de sécurité.
func _habiller_une_action(bouton: Button, action: String, libelle: String) -> void:
	if bouton == null:
		return
	IconesDesActionsDeCombat.poser_sur(bouton, action)
	bouton.tooltip_text = libelle
	if bouton.icon != null:
		bouton.text = ""
		# L'icône seule se centre et prend la taille du bouton : sans ces trois lignes, un bouton large laissait son
		# icône collée au bord gauche et minuscule. `expand_icon` agrandit l'image en gardant ses proportions, et les
		# deux alignements la centrent dans les deux sens. Ces lignes ne vivent que dans ce panneau : l'écran classique
		# garde ses mots à côté de l'icône (voir `_poser_les_icones_des_actions` de `combat.gd`).
		bouton.expand_icon = true
		bouton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bouton.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER


## Une étiquette de ce panneau est seule sur sa ligne, donc elle peut s'enrouler : une étiquette de LIGNE, elle, ne
## s'enroule jamais.
func _ajouter_etiquette(parent: Node, taille: int, couleur: Color) -> Label:
	var etiquette := Label.new()
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)
	parent.add_child(etiquette)
	return etiquette


## La même chose, mais en texte riche : une étiquette qui comprend le BBCode et peut colorer UN MOT parmi d'autres —
## ce qu'un Label ne sait pas faire. `fit_content` est obligatoire dans une colonne : sans lui, un RichTextLabel
## réclame toute la hauteur disponible et pousse les autres lignes hors du panneau.
func _ajouter_etiquette_riche(parent: Node, taille: int, couleur: Color) -> RichTextLabel:
	var etiquette := RichTextLabel.new()
	etiquette.bbcode_enabled = true
	etiquette.fit_content = true
	etiquette.scroll_active = false
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.add_theme_font_size_override("normal_font_size", taille)
	etiquette.add_theme_color_override("default_color", couleur)
	parent.add_child(etiquette)
	return etiquette


## La fenêtre d'un coup : le coup se résout et s'écrit comme toujours (clips, texte flottant, journal), la fenêtre se
## pose par-dessus et attend UN CLIC — c'est elle qu'on referme, et le tour continue. Un coup par fenêtre.
##
## Éteinte, `_frapper` reste une fonction SYNCHRONE, ce qui permet de lire le journal juste après l'appel. Elle ne
## s'ouvre qu'au SYSTÈME SRPG et au MODE STRATÉGIQUE : ses vignettes sont les sprites du SRPG, pas ceux des autres
## systèmes, et les animations de combat sont le déblocage du mode stratégique.
var fenetre_du_coup: bool = true
var _fenetre_du_coup: PopupDuCoup = null

## La porte des chances de toucher, chargée par son chemin : elle sert l'info du survol, et le chemin marche sans
## dépendre du balayage de l'éditeur (voir la même précaution pour la vignette du popup).
const Chances := preload("res://Engine/regles/chances_de_toucher.gd")
## La porte des cartes de niveau : elle sait lire une carte peinte et en faire une mission complète (terrain, zones,
## places, ennemis). Voir `CarteStrategique.mission_complete`.
const Cartes := preload("res://Engine/tactique/carte_strategique.gd")

## L'info-bulle du survol, la nôtre : créée à la première demande (voir `_le_label_de_survol`), c'est
## `_suivre_la_souris` qui la fait voyager avec le curseur.
var label_survol: Label = null


## Le fond du combat : celui du terrain s'il en déclare un, sinon celui du lieu, sinon la réserve générale. On
## n'emploie pas la capture de la scène d'où l'on vient (`FondsDeCombat.choisir`) : c'est une vue à la première
## personne, prise dans un couloir, dont un plateau vu de dessus ne veut pas.
func _poser_le_decor() -> void:
	fond.texture = _l_image_du_decor()

	_placer_la_carte()


## L'image du décor, en un seul endroit : le plateau la pose derrière sa grille, et la FENÊTRE D'UN COUP la met derrière
## son duel — les deux montrent donc le même champ de bataille.
##
## Le fond d'un combat se choisit dans cet ordre : celui de la CASE (`FicheTypeDeTerrain.fond`), celui du TERRAIN
## (`FicheTerrainCombat.fond`, seulement quand il n'a pas de scène peinte), les fonds du LIEU (une ville, un donjon),
## puis la RÉSERVE GÉNÉRALE, un tirage au sort parmi les captures de couloir de l'écran classique. Un combat qui ne
## déclare aucun fond se joue toujours.
##
## La chaîne des fonds, en un seul endroit (voir `_l_image_du_decor` et `_l_image_du_popup`) : ce que la CASE, le
## TERRAIN et le LIEU déclarent, dans cet ordre — puis la RÉSERVE proposée par l'appelant, puis la réserve générale du
## jeu, qui répond toujours. Un fond déclaré habille le plateau ET la fenêtre ; quand rien n'est déclaré, chacun a sa
## réserve.
func _la_chaine_des_fonds(reserve: Texture2D, case_du_combat: Vector2i = Vector2i(-1, -1)) -> Texture2D:
	# Le terrain de la CASE passe en premier : un type de terrain peut déclarer le décor de l'ANIMATION qui s'y joue,
	# ce qui donne plusieurs fonds à une même carte.
	#
	# Il est le plus précis des cinq, donc le premier. Une case inconnue (`Vector2i(-1, -1)`, le défaut du paramètre) ne
	# dit rien : la chaîne reste la même pour tout ce qui n'est pas un duel — le fond du PLATEAU, par exemple, est un
	# décor pour tout le champ de bataille.
	var image := _le_fond_de_la_case(case_du_combat)
	# L'image du TERRAIN passe après sa scène peinte : quand `scene_peinte` est déclarée, elle remplace l'image
	# (comme `FicheRegion.carte_peinte` masque `fond_carte`) — l'image n'est alors pas le décor de ce champ.
	if image == null and terrain != null and terrain.scene_peinte == null:
		image = terrain.fond
	if image == null:
		image = FondsDeCombat.du_niveau()
	if image == null:
		image = reserve
	if image == null:
		image = FondsDeCombat.de_reserve()
	return image


func _l_image_du_decor() -> Texture2D:
	return _la_chaine_des_fonds(null)


## Le fond de la fenêtre d'un coup : la même chaîne, mais sa dernière marche est SA réserve — le dossier
## `GameConstants.DOSSIER_FONDS_DU_POPUP` (les fonds de rencontre, `Assets/Backgrounds/Battle/FE/`) au lieu des vues
## de couloir.
##
## Elle passe après les décisions de l'auteur, pas avant : c'est seulement quand personne n'a rien dit que la fenêtre
## prend son propre défaut. La case du combat est transmise ici, ce qui permet à un type de terrain de choisir le
## décor ; une case impossible ne dit rien.
func _l_image_du_popup(case_du_combat: Vector2i = Vector2i(-1, -1)) -> Texture2D:
	return _la_chaine_des_fonds(FondsDeCombat.de_reserve_du_popup(), case_du_combat)


## Le décor qu'une case de terrain déclare, ou nul quand elle n'en déclare aucun — ou quand elle n'est pas sur le
## plateau (une case impossible n'est pas une erreur, c'est le silence). Ce fond n'habille que la fenêtre d'animation,
## jamais le plateau (voir `_l_image_du_decor`).
func _le_fond_de_la_case(case_du_combat: Vector2i) -> Texture2D:
	if plateau == null or not plateau.est_dans_la_carte(case_du_combat):
		return null
	var type_du_sol := plateau.terrain_de(case_du_combat)
	if type_du_sol == null:
		return null
	return type_du_sol.fond


## La case où le coup se joue : celle de la CIBLE — c'est là que le coup tombe —, et à défaut celle de qui frappe.
##
## L'attaquant est un repli, pour le cas où la cible n'est pas sur le plateau (une invocation, une cible hors carte) ;
## deux cases impossibles rendent (-1, -1), qui ne dit rien.
func _la_case_du_combat(attaquant: FicheEntite, defenseur: FicheEntite) -> Vector2i:
	if plateau == null:
		return Vector2i(-1, -1)
	var chez_la_cible := plateau.origine_de(defenseur)
	if chez_la_cible != Vector2i(-1, -1):
		return chez_la_cible
	return plateau.origine_de(attaquant)


## Ouvrir la fenêtre sur ce coup : les deux fiches, le fond du champ de bataille, et de quel côté chacune se bat (voir
## `PopupDuCoup.ouvrir`). Elle rend vrai quand elle s'est vraiment ouverte, et `_frapper` s'en sert pour savoir s'il
## doit attendre un clic : une fenêtre qui ne s'ouvre pas ne doit pas suspendre le coup. Créée à la première fois puis
## réutilisée.
##
## `pv_avant_la_touche` est la vie de la cible d'avant ce coup : les règles appliquent les dégâts AVANT l'ouverture
## (voir `resoudre_un_coup`), donc l'écran la photographie et la fenêtre la montre jusqu'à l'instant du coup, puis
## relit la fiche. `distance` est la distance entre les deux corps en cases, transmise par l'écran car la fenêtre ne
## voit pas le plateau ; `-1` = non transmise (la fenêtre retombe sur la portée).
func _ouvrir_la_fenetre_du_coup(attaquant: FicheEntite, defenseur: FicheEntite, pv_avant_la_touche: int = -1,
		distance: int = -1) -> bool:
	var regles_du_d100 := regles as ReglesD100
	if regles_du_d100 == null:
		return false
	# ⚠️ La fenêtre n'est adaptée qu'aux sprites du SRPG, et les animations de combat n'appartiennent qu'au mode
	# stratégique : hors de ces deux conditions, le coup se raconte sans elle (journal et effets sur le plateau).
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.SRPG:
		return false
	if GameState.mode_de_combat() != GameConstants.ModeDeCombat.STRATEGIQUE:
		return false
	if _fenetre_du_coup == null:
		var scene: PackedScene = load("res://Scenes/Battle/popup_du_coup.tscn") as PackedScene
		_fenetre_du_coup = scene.instantiate() as PopupDuCoup
		add_child(_fenetre_du_coup)
	_fenetre_du_coup.ouvrir(
		regles_du_d100, attaquant, defenseur, _l_image_du_popup(_la_case_du_combat(attaquant, defenseur)),
		_est_du_cote_des_heros(attaquant), _est_du_cote_des_heros(defenseur), null, pv_avant_la_touche,
		distance
	)
	return true


## ==============================================================================
## LA VUE QUI DÉFILE
## ==============================================================================

## La place du plateau dans la zone utile, défilement compris : le plateau déborde de l'écran — 24 x 14 cases font
## 1536 x 896 px pour une zone d'environ 1868 x 581 — et on le fait glisser.
##
## La correspondance clic -> case est déjà relative à la carte (voir `_unhandled_input`), et les images comme les
## étiquettes sont ENFANTS de la carte : déplacer la carte déplace tout d'un coup.
##
## Le défilement est borné par axe entre zéro et ce qui dépasse, et vaut ZÉRO au départ.
var defilement := Vector2.ZERO


func _placer_la_carte() -> void:
	var taille_grille: Vector2 = plateau.taille_en_pixels()
	var zone := get_viewport_rect().size - Vector2(LARGEUR_PANNEAU, HAUTEUR_BARRE_INITIATIVE)
	var debordement := Vector2(
		maxf(0.0, taille_grille.x - zone.x),
		maxf(0.0, taille_grille.y - zone.y)
	)
	defilement = Vector2(
		clampf(defilement.x, 0.0, debordement.x),
		clampf(defilement.y, 0.0, debordement.y)
	)
	# La grille se centre sous la barre, dans la largeur restée libre à gauche du panneau, MOINS le défilement. Le
	# décalage du haut est celui de la barre : la zone commence sous elle.
	carte.position = Vector2(
		maxf(0.0, (zone.x - taille_grille.x) * 0.5),
		HAUTEUR_BARRE_INITIATIVE + maxf(0.0, (zone.y - taille_grille.y) * 0.5)
	) - defilement


## Une image par créature, à la taille de son corps, et son étiquette au-dessus.
##
## Elle s'anime quand la créature apporte sa série : une fiche qui déclare `animations_tactiques` fait naître un
## `AnimatedSprite2D`. Sans série, rien ne change : le `Sprite2D` d'aujourd'hui, et aucun `.tres` existant n'a à être
## touché.
func _creer_les_images() -> void:
	# Les seuls corps qui ont une image sont ceux que le plateau porte : les lire directement évite
	# de parcourir les réserves d'un groupe de 1000 membres à chaque promotion.
	for corps in plateau.unites_posees():
		if not (corps is FicheEntite):
			continue
		var combattant: FicheEntite = corps as FicheEntite
		# On ne redessine pas ceux qui sont déjà là : cette fonction est rappelée quand une créature NAÎT ou CHANGE DE
		# FORME (voir `faire_naitre_pres_de` / `remplacer_par`), et sans ce garde elle reposerait une image et une
		# étiquette par-dessus les anciennes, restées orphelines dans l'arbre.
		if sprites.has(combattant):
			continue
		# Le pion se monte par la fabrique unique (`_monter_le_sprite_de`) : la création et le rafraîchissement après un
		# changement d'arme passent par le même code, sans quoi les deux divergeraient.
		var sprite := _monter_le_sprite_de(combattant)
		carte.add_child(sprite)
		sprites[combattant] = sprite
		_ajuster_l_echelle(combattant)

		var etiquette := Label.new()
		etiquette.name = "Etiquette%s" % str(plateau.origine_de(combattant))
		etiquette.add_theme_font_size_override("font_size", 17)
		# Les couleurs viennent de GameConstants : la vignette d'un personnage les lit aussi. Ce sont celles des
		# ÉTIQUETTES POSÉES SUR LE DÉCOR, pas celles du journal (COULEUR_NOM_JOUEUR / COULEUR_NOM_ENNEMI).
		etiquette.add_theme_color_override(
			"font_color",
			GameConstants.COULEUR_ETIQUETTE_HEROS if _est_un_heros(combattant) else GameConstants.COULEUR_ETIQUETTE_ENNEMI
		)
		# Le contour rend un nom lisible sur un décor chargé : un texte vert sur du métal vert ne se lit pas.
		etiquette.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		etiquette.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
		# L'étiquette est un Control posé au-dessus de la créature : sans cela, elle avalerait le clic destiné à la case
		# (voir le filtre de souris dans `_construire_l_ecran`).
		etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.size = Vector2(LARGEUR_ETIQUETTE, 22)
		etiquette.position = _place_de_l_etiquette(combattant)
		carte.add_child(etiquette)
		etiquettes[combattant] = etiquette

	_rafraichir_les_etiquettes()


## Le sprite d'une créature, monté depuis la série que lui donne son arme.
##
## C'est la seule fabrique de pion du plateau : la création des images l'appelle, et le changement d'arme la rappelle
## (voir `_rafraichir_l_image_de`). Elle ne pose pas le nœud dans l'arbre et ne le range pas dans `sprites` : c'est
## l'affaire de l'appelant, ce qui permet de jeter l'ancien pion avant de poser le nouveau.
func _monter_le_sprite_de(combattant: FicheEntite) -> Node2D:
	var serie := AnimationsDeCreature.serie_de(combattant, true)
	var sprite: Node2D = null
	if serie != null:
		var anime := AnimatedSprite2D.new()
		anime.sprite_frames = serie
		# L'état avant l'échelle : c'est le clip en cours qui donne la taille de l'image à poser.
		AnimationsDeCreature.jouer_sur(anime, AnimationsDeCreature.REPOS)
		etats_animes[combattant] = AnimationsDeCreature.REPOS
		anime.animation_finished.connect(_sur_animation_terminee.bind(combattant))
		sprite = anime
	else:
		var fixe := Sprite2D.new()
		fixe.texture = ReglesTactiques.image_de(combattant)
		sprite = fixe
	sprite.name = "Creature%s" % str(plateau.origine_de(combattant))
	sprite.position = plateau.centre_du_corps_en_pixels(
		plateau.origine_de(combattant), plateau.taille_de(combattant)
	)
	# Sa couleur de tissu, posée ici au montage : c'est la fabrique unique du pion, donc ce réglage couvre la naissance
	# et le changement d'arme (voir `_rafraichir_l_image_de`). Un pion neuf repart SANS matériau : sans cet appel, une
	# unité rouge redeviendrait bleue au premier rafraîchissement.
	AnimationsDeCreature.appliquer_la_palette(sprite, combattant)
	return sprite


## Redonner à une créature le dessin de l'arme qu'elle vient de prendre.
##
## Le nœud est refabriqué, et pas seulement réglé : la série d'une arme peut faire passer une créature d'une image FIXE
## à une série, ou l'inverse. Rien ne bouge quand rien ne change : la série est relue par la même porte que la
## création, et si c'est la même (une armure, un objet sans catégorie), le pion garde son nœud, sa place et son état.
##
## Le sens de la dernière action est repris (`directions_animees`) : un personnage qui regardait à droite continue de
## regarder à droite.
func _rafraichir_l_image_de(combattant: FicheEntite) -> void:
	if not sprites.has(combattant) or not is_instance_valid(sprites[combattant]):
		return
	var ancien := sprites[combattant] as Node2D
	if ancien is AnimatedSprite2D:
		if (ancien as AnimatedSprite2D).sprite_frames == AnimationsDeCreature.serie_de(combattant, true):
			return
	var sens: int = directions_animees.get(combattant, AnimationsDeCreature.Direction.AUCUNE)
	# L'ancien quitte l'arbre tout de suite : le nœud neuf porte le MÊME nom que lui, et Godot renommerait le nouveau
	# (« @Creature…@2 ») tant que l'ancien est encore là.
	var parent := ancien.get_parent()
	if parent != null:
		parent.remove_child(ancien)
	ancien.queue_free()
	sprites.erase(combattant)
	etats_animes.erase(combattant)
	var neuf := _monter_le_sprite_de(combattant)
	carte.add_child(neuf)
	sprites[combattant] = neuf
	_ajuster_l_echelle(combattant)
	_animer(combattant, AnimationsDeCreature.REPOS, sens)


## Mettre une créature dans un état d'animation : LA porte du plateau, et la seule — marcher, frapper, encaisser,
## tomber, lancer passent tous par ici. Une créature sans série est dessinée par un `Sprite2D`, qui ne sait pas animer
## (`AnimationsDeCreature.jouer_sur` rend alors faux).
##
## Changer de clip recalcule l'échelle : deux clips d'une même série n'ont pas forcément la même taille d'image. Même
## état déjà en cours : on le NOTE quand même (c'est lui qui décide de la retombée au repos, voir
## `_sur_animation_terminee`), mais on ne relance pas le clip.
## `direction` est en fin de liste exprès, pour que les appels sans sens restent valables. Le MIROIR est posé par la
## règle (`AnimationsDeCreature.orienter`), pas ici.
func _animer(
	combattant: FicheEntite, etat: StringName,
	direction: int = AnimationsDeCreature.Direction.AUCUNE
) -> void:
	if not sprites.has(combattant) or not (sprites[combattant] is AnimatedSprite2D):
		return
	var anime := sprites[combattant] as AnimatedSprite2D
	# Le sens de la dernière action se retient ici (voir `directions_animees`) : cette porte est la SEULE par laquelle
	# une créature du plateau se tourne (la marche, l'attaque).
	var sens := direction
	if sens != AnimationsDeCreature.Direction.AUCUNE:
		directions_animees[combattant] = sens
	elif etat == AnimationsDeCreature.REPOS:
		# Le repos se demande avec ce sens-là : la marche finie et le geste achevé, la créature retombe au repos sans
		# qu'on lui redise où elle regarde (voir `_sur_animation_terminee`, `_on_mouvement_termine`).
		sens = directions_animees.get(combattant, AnimationsDeCreature.Direction.AUCUNE)
	var changee := AnimationsDeCreature.jouer_sur(anime, etat, null, sens)
	etats_animes[combattant] = etat
	if changee:
		_ajuster_l_echelle(combattant)


## La taille à laquelle poser l'image d'une créature : elle tient ENTIÈRE dans son corps, sans jamais le dépasser (un
## monstre de 114×162 se pose donc entièrement dans sa case — ou dans ses quatre, s'il est grand).
##
## L'image lue est celle qui se montre en ce moment (voir `AnimationsDeCreature.image_courante`). Rien à montrer :
## l'échelle reste celle d'avant.
func _ajuster_l_echelle(combattant: FicheEntite) -> void:
	if not sprites.has(combattant):
		return
	var image := AnimationsDeCreature.image_courante(sprites[combattant])
	if image == null:
		return
	var rectangle := Vector2(plateau.taille_de(combattant)) * GameConstants.PIXELS_PAR_CASE
	var sienne := image.get_size()
	var echelle := minf(rectangle.x / maxf(1.0, sienne.x), rectangle.y / maxf(1.0, sienne.y))
	(sprites[combattant] as Node2D).scale = Vector2.ONE * echelle


## Une créature ne reste pas figée dans sa posture : quand un clip PASSAGER s'achève — un coup porté, un coup encaissé,
## un sort lancé — elle revient d'elle-même au repos (`AnimationsDeCreature.est_passager`). Rien ne remonte ici pour
## une MARCHE (la fin du trajet la ramène) ni pour une MORT (un mort reste sur la dernière image de son clip).
func _sur_animation_terminee(combattant: FicheEntite) -> void:
	if not etats_animes.has(combattant):
		return
	if not AnimationsDeCreature.est_passager(etats_animes[combattant]):
		return
	_animer(combattant, AnimationsDeCreature.REPOS)


## Où se pose l'étiquette d'une créature : centrée au-dessus de son corps. Une seule formule, parce que trois
## endroits la placent — la création des images, le déplacement et chaque pas de l'animation.
func _place_de_l_etiquette(combattant: FicheEntite) -> Vector2:
	return _place_de_l_etiquette_sur(plateau.origine_de(combattant), plateau.taille_de(combattant))


## Où se pose l'étiquette d'un corps posé SUR cette case — la même formule, mais pour une case qu'on n'occupe
## pas encore : c'est ce que l'animation demande à chaque pas.
func _place_de_l_etiquette_sur(origine: Vector2i, taille: Vector2i) -> Vector2:
	var centre := plateau.centre_du_corps_en_pixels(origine, taille)
	# Le cran : TROIS niveaux, un par colonne, pour que deux noms voisins ne se collent pas (voir
	# CRAN_DES_ETIQUETTES_VOISINES). Avec deux niveaux, deux créatures séparées de deux colonnes tombaient sur le même
	# cran et se recouvraient encore de 52 px ; trois les séparent de deux crans, soit 60 px, pour des étiquettes qui en
	# font 25 de haut. Au-delà de trois colonnes (192 px), le jour horizontal suffit.
	# posmod ET NON % : sur une colonne NÉGATIVE, le reste en Godot suit le signe du dividende et donnerait un niveau
	# négatif, donc un nom posé PLUS BAS que celui de sa voisine — l'inverse du but.
	var x := centre.x - LARGEUR_ETIQUETTE * 0.5
	# Le cran vient de la colonne de l'ÉTIQUETTE, et non de celle de l'origine du corps : un corps de 2×2 est centré un
	# DEMI-pas plus loin que son origine, donc son étiquette se décale de 32 px vers la droite, ce qui ramenait deux
	# noms trop près l'un de l'autre.
	# Deux étiquettes dont l'écart horizontal tombe entre 160 et 180 px peuvent encore partager un cran si l'arrondi
	# les y amène (2,5 colonnes) : aucune formule modulo ne garantit l'absence de recouvrement.
	var colonne := int(round(x / GameConstants.PIXELS_PAR_CASE))
	# Le cran se partage autour de la ligne naturelle : le premier monte de 30, le deuxième DESCEND de 30, le troisième
	# ne bouge pas. Trois niveaux restent nécessaires (voir CRAN_DES_ETIQUETTES_VOISINES) et les hauteurs restent
	# distantes d'au moins 30 px, mais aucune étiquette ne s'éloigne de plus de 30 px de sa créature, au lieu de 60.
	# Celle qui descend mord de quelques pixels sur le haut de son pion (voir le plancher plus bas).
	var niveaux: Array[float] = [CRAN_DES_ETIQUETTES_VOISINES, -CRAN_DES_ETIQUETTES_VOISINES, 0.0]
	var cran: float = niveaux[posmod(colonne, 3)]
	# Jamais au-dessus du bord : une créature de la première ligne verrait son nom coupé par l'écran. Écraser le
	# résultat à zéro recollerait les deux noms de la ligne du haut, donc le plancher est le cran, pas zéro.
	# Le plancher suit le cran, mais pas quand il descend : un cran NÉGATIF laisserait un nom de la première ligne
	# monter au-dessus du bord. On ne monte jamais plus haut que zéro.
	var plancher := maxf(0.0, cran)
	var hauteur := centre.y - GameConstants.PIXELS_PAR_CASE * taille.y * 0.5 - 22.0 - cran
	return Vector2(x, maxf(plancher, hauteur))


func _rafraichir_les_etiquettes() -> void:
	for combattant in etiquettes:
		var etiquette: Label = etiquettes[combattant]
		etiquette.text = _texte_de_l_etiquette(combattant)
		# Le gris d'une créature tombée dit qu'elle n'est plus une cible : elle ne quitte pas le plateau, mais elle ne
		# bloque plus rien.
		if not combattant.est_vivant():
			etiquette.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6, 1))


## Le texte posé sur le pion : son nom et ses PV. En combat d'armée, le NOMBRE de créatures vivantes
## du pion s'ajoute entre parenthèses, comme sur l'emplacement d'un groupe du couloir
## (`GroupeEnnemis.get_texte_affichage`) : « Gobelin (3) 12/12 ». Un pion d'une seule créature garde
## exactement le texte d'hier.
func _texte_de_l_etiquette(combattant: FicheEntite) -> String:
	var nombre := _nombre_de_l_unite(combattant)
	if nombre > 1:
		return "%s (%d) %d/%d" % [
			_nom_affiche(combattant), nombre, combattant.pv_actuels, combattant.get_pv_max_totale()
		]
	return "%s %d/%d" % [
		_nom_affiche(combattant), combattant.pv_actuels, combattant.get_pv_max_totale()
	]


## Le nom d'un pion pour ce qui se montre à l'écran (le tour en cours, la liste d'ordre) : le nombre
## de créatures vivantes s'ajoute en combat d'armée, comme sur son étiquette.
func _nom_du_pion(combattant: FicheEntite) -> String:
	var nombre := _nombre_de_l_unite(combattant)
	if nombre > 1:
		return "%s (%d)" % [_nom_affiche(combattant), nombre]
	return _nom_affiche(combattant)


## Le nom d'un pion, coloré comme un nom du journal (voir `_nom_colore`), nombre compris : c'est lui
## que le récit du combat d'armée nomme — « Chevalier (4) attaque Abjurer (5) ».
func _nom_colore_du_pion(combattant: FicheEntite) -> String:
	if combattant == null:
		return Traduction.texte("COMMON_QUELQU_UN_TEXT")
	var unite := _unite_de(combattant)
	if unite == null or unite.nom.is_empty():
		return _nom_colore(combattant)
	return JournalDeCombat.nom_de(_nom_du_pion(combattant), _est_du_cote_des_heros(combattant))


## Le nom que porte un pion à l'écran : celui de son UNITÉ en combat d'armée (le nom du modèle
## pour un groupe d'en face, sans la lettre « A »/« B » qui range ses membres — c'est le nom que
## l'emplacement du couloir affiche déjà, voir `GroupeEnnemis.get_texte_affichage`). Hors mode
## armée, ou pour un allié né en cours de route, c'est le nom de la créature elle-même.
func _nom_affiche(combattant: FicheEntite) -> String:
	var unite := _unite_de(combattant)
	if unite != null and not unite.nom.is_empty():
		return unite.nom
	return combattant.nom


## La créature tombée ne bloque plus les vivants et ne se vise plus : une image grisée reste à sa place, pour que le
## joueur voie ce qu'il a abattu.
##
## Le corps reste où il est tombé, sinon plus aucune case ne le porte, aucun clic ne peut le désigner et un sort de
## résurrection n'a aucune cible possible (le drapeau `cible_les_morts` de la fiche est lu par les deux systèmes, voir
## `LancementsDeCamp.peut_viser_un_mort`). `est_vivant()` dit la mort partout ailleurs : l'IA ne le vise plus
## (`_cible_la_plus_proche` écarte les morts), la nappe de menace non plus, et la liste d'ordre le grise.
##
## Un corps OCCUPE donc ses cases, mais il ne les FERME plus : voir `PlateauTactique.laisser_le_corps`, appelé
## ci-dessous.
func _laisser_le_corps(combattant: FicheEntite) -> void:
	# En combat d'armée, le pion d'un groupe survit à la chute de l'un des siens : le membre suivant
	# prend sa place sur la même case, et il n'y a pas de cadavre à poser (voir la fonction).
	if _mode_armee and _remplacer_le_membre_tombe(combattant):
		return
	if sprites.has(combattant):
		var sprite: Node2D = sprites[combattant]
		sprite.modulate = Color(0.45, 0.45, 0.5, 0.75)
	# Et son clip de mort, quand elle en a un : le corps reste sur sa case, grisé, et s'arrête sur la dernière image de
	# son clip — un mort ne remonte jamais au repos (voir `_sur_animation_terminee`).
	_animer(combattant, &"die")
	# Le plateau l'apprend : un corps ENNEMI fermait le passage d'un couloir d'une case (la règle 1 du plateau ne fait
	# franchir que la case d'un ALLIÉ), un corps allié se franchissait déjà. La règle est maintenant la même pour les
	# deux camps et vit dans `PlateauTactique.laisser_le_corps` : ON FRANCHIT UN GISANT, ON NE S'Y ARRÊTE PAS. Le corps
	# ne disparaît pas : il reste posé, lisible et visable par un pouvoir qui relève les morts.
	plateau.laisser_le_corps(combattant)
	_rafraichir_les_etiquettes()
	_rafraichir_l_entete_du_tour()


## Combat d'armée : un membre du groupe vient de tomber. Si l'unité a encore quelqu'un debout, le
## SUIVANT prend le pion — à la même case, avec sa propre image et son étiquette au nombre décrémenté.
## Le mort quitte le plateau, comme le membre abattu d'un groupe du couloir : c'est le pion du groupe
## qui reste, pas les cadavres de ses membres.
##
## Rend faux quand il n'y a pas de relais (hors mode armée, créature seule, ou unité anéantie) : le
## corps reste alors grisé sur sa case, comme pour toute créature.
func _remplacer_le_membre_tombe(combattant: FicheEntite) -> bool:
	var unite := _unite_de(combattant)
	if unite == null or combattant == null or combattant.est_vivant():
		return false
	var suivant := unite.get_actif()
	if suivant == null or suivant == combattant:
		return false
	if not plateau.est_posee(combattant):
		return false
	var ou := plateau.origine_de(combattant)
	var taille := plateau.taille_de(combattant)
	var camp := plateau.camp_de(combattant)
	# Le pion a UNE réserve partagée (actions du tour, emplacements, MP/SP, usages, charges d'objets) :
	# le successeur reprend celle du tombé, sinon chaque relève rendrait des réserves pleines. Ses PV
	# restent les SIENS (voir FicheEntite.reprendre_les_reserves_partagees_de).
	suivant.reprendre_les_reserves_partagees_de(combattant)
	# L'ancien corps quitte le terrain AVANT que le nouveau s'y pose : poser d'abord verrait la case
	# occupée par son propre prédécesseur, et retirer après coup effacerait les cases du nouveau.
	_effacer_le_corps(combattant)
	var pose := _poser_sur_le_plateau(suivant, ou, camp, taille)
	if not pose:
		push_warning("Combat d'armée : « %s » ne tient pas là où « %s » est tombé." % [
			suivant.nom, combattant.nom
		])
		return false
	# Le tour reste au PION : la place de l'ancien dans l'ordre d'initiative passe au nouveau, et
	# l'unité active (si c'était elle) regarde désormais son nouveau membre. Changer l'entrée de
	# `ordre` ne change pas `index_du_tour`, donc le rang du groupe dans la manche est conservé.
	var rang := ordre.find(combattant)
	if rang >= 0:
		ordre[rang] = suivant
	else:
		ordre.append(suivant)
	if unite_active == combattant:
		unite_active = suivant
	var cible := cibles_possibles.find(combattant)
	if cible >= 0:
		cibles_possibles[cible] = suivant
	_creer_les_images()
	_rafraichir_les_etiquettes()
	_rafraichir_l_entete_du_tour()
	return true


## Le pendant de `_laisser_le_corps` : un corps RELEVÉ reprend son image, sinon un héros remis debout resterait gris
## et affaissé sur sa dernière image.
##
## On le dit (la phrase est celle du camp, voir `LancementsDeCamp.lancer`) : sans elle, le pion se relèverait tout
## seul, et le joueur n'aurait que la ligne des PV pour comprendre.
func _reprendre_le_corps(combattant: FicheEntite) -> void:
	if sprites.has(combattant):
		(sprites[combattant] as Node2D).modulate = Color.WHITE
	_animer(combattant, AnimationsDeCreature.REPOS)
	# Et son corps se relève aussi sur le plateau : un revenant reprend sa place de VIVANT, donc sa case redevient un
	# obstacle. `_laisser_le_corps` le couche, celui-ci le relève.
	plateau.reprendre_le_corps(combattant)
	_rafraichir_les_etiquettes()


## ==============================================================================
## LE TOUR
## ==============================================================================

## ==============================================================================
## LE PLACEMENT MANUEL DES UNITÉS DU JOUEUR
## ==============================================================================
##
## Le joueur place lui-même ses unités avant que la bataille ne commence. La zone est celle du déploiement, et rien
## d'autre (voir `FicheMission.cases_de_la_troupe` et `DeploiementTactique`) : les cases que la mission a dessinées
## pour la troupe, ou sa BANDE quand elle n'en donne aucune. Le placement n'a lieu que sur une mission ET un mode à
## zones, et s'arrête exactement là où le déploiement automatique s'arrêtait.

## Ce que l'écran dit au joueur pendant le placement — UNE PHRASE, DEUX ENDROITS (l'ouverture, et chaque fois que la
## zone se repose) : deux textes différents pour le même moment se liraient comme deux règles différentes.
const AIDE_DU_PLACEMENT: String = "COMBAT_TACTIQUE_AIDE_DU_PLACEMENT"

## L'échange au clic est désarmé : cliquer un frère voulait dire DEUX choses — « je prends celui-là » et « mets-le à la
## place de l'autre » — et le joueur perdait le placement qu'il venait de faire en changeant simplement d'unité.
##
## Le code de l'échange reste ici (`_echanger_deux_heros`), au cas où le geste reviendrait sous un autre déclencheur
## — une touche maintenue — plutôt que sur le clic qui sert à choisir.
const ECHANGE_AU_CLIC: bool = false
## La taille du mot « Déploiement », tout en haut de l'écran pendant la phase (voir `_ouvrir_le_placement`).
const TAILLE_DU_MOT_DEPLOIEMENT: int = 36


## Ouvre le placement, quand il a lieu. Rend vrai si la bataille attend le joueur — c'est alors à lui de dire quand
## elle commence (voir `_on_commencer_le_combat`).
func _ouvrir_le_placement() -> bool:
	# C'est le MODE qui décide, comme pour la zone du camp d'en face (`_deploiement_en_zone`) : sans mission, la zone du
	# joueur est sa BANDE de déploiement, celle que le jeu lui donne déjà.
	if not _deploiement_en_zone():
		return false
	if mission != null and not mission.la_troupe_participe:
		return false
	if equipe.is_empty():
		return false

	placement_en_cours = true
	deplacement_arme = true
	# Un héros est désigné d'office : le joueur voit tout de suite une zone bleue. Il en change ensuite d'un clic sur un
	# autre, comme dans un mode sans initiative.
	heros_en_placement = equipe[0]
	unite_active = heros_en_placement
	unite_ouverte = false
	en_attente_du_choix = false
	label_tour.text = Traduction.texte("COMBAT_TACTIQUE_PLACEMENT_TEXT_PLACEMENT")
	# « Déploiement », en rouge et en grand, tout en haut : la barre d'initiative est libre pendant cette phase, et c'est
	# la seule ligne de cet écran qui se lise d'un bout à l'autre du plateau. Le rouge est celui de la palette du projet
	# (DescriptionObjet.COULEUR_MALUS).
	label_ordre.text = Traduction.texte("COMBAT_TACTIQUE_PLACEMENT_TEXT_CENTER_COLOR") % [
		DescriptionObjet.COULEUR_MALUS.to_html(false), TAILLE_DU_MOT_DEPLOIEMENT
	]
	label_aide.text = Traduction.texte(AIDE_DU_PLACEMENT)
	_dire(Traduction.texte("COMBAT_TACTIQUE_PLACEMENT_TEXT_PLACEZ_VOS"))
	_rafraichir_les_cellules_du_placement()
	return true


## La fin du placement, et le début de la bataille : on rend la main au tour, et c'est `_commencer_le_tour` qui décide
## du reste (l'ordre, la première unité, le choix de l'unité dans un mode sans initiative).
func _on_commencer_le_combat() -> void:
	if not placement_en_cours:
		return
	placement_en_cours = false
	heros_en_placement = null
	deplacement_arme = false
	positions_atteignables = {}
	cibles_possibles = []
	unite_active = null
	# Le mot « Déploiement » s'efface avec la phase (voir `_ouvrir_le_placement`) : c'est `_commencer_le_tour` qui écrira
	# l'ordre du tour dans la barre du haut — ou rien, s'il demande au joueur de choisir.
	label_ordre.text = ""
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()
	_dire(Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_COMBAT_TEXT"))
	_commencer_le_tour()


## Les cases où la troupe peut se tenir : la zone que la mission dessine pour elle, ou sa BANDE de déploiement (les
## mêmes deux sources que `_deployer_les_deux_camps`, dans le même ordre).
##
## On écarte ce qui n'est pas tenable avec la porte du plateau (`est_libre_pour`), pas avec une règle réécrite ici : un
## écran qui la referait finirait par autoriser une place que le jeu refuse (un mur, un corps déjà posé).
func _cellules_du_placement() -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	# La zone peinte passe avant les places : une mission peut dire les deux — la zone où le joueur a le droit de poser sa
	# troupe, et les places d'où elle part. C'est la ZONE que ce guichet-ci montre et laisse cliquer ; les places ne
	# concernent que le DÉPART, lues par `DeploiementTactique.placer_un_camp`.
	#
	# Une mission qui n'en peint aucune retombe sur ses places, puis sur la bande du mode.
	if mission != null and not mission.zone_de_la_troupe.is_empty():
		candidates = mission.zone_de_la_troupe.duplicate()
	elif mission != null and not mission.cases_de_la_troupe.is_empty():
		candidates = mission.cases_de_la_troupe.duplicate()
	else:
		var bandes := DeploiementTactique.bandes(plateau)
		if bandes.is_empty():
			return candidates
		var bande := bandes[0]
		for x in range(bande.x, bande.y + 1):
			for y in range(plateau.hauteur):
				candidates.append(Vector2i(x, y))

	var retenues: Array[Vector2i] = []
	for case_visee in candidates:
		if _la_case_est_prise_par_la_troupe(case_visee):
			# La case d'un des siens est une case de la zone, et elle se prend par échange : sur une carte qui peint
			# autant de cases que de héros, `est_libre_pour` refusait toutes les cases et le joueur ne pouvait plus
			# bouger personne.
			retenues.append(case_visee)
		elif plateau.est_libre_pour(case_visee, Vector2i.ONE, heros_en_placement, [] as Array[Vector2i]):
			retenues.append(case_visee)
	return retenues


## Un des siens se tient-il sur cette case ? Pendant le placement, c'est la seule occupation qu'on accepte : la
## créature du camp d'en face n'est jamais une place, et un mur reste tranché par `est_libre_pour`.
##
## La porte est celle du jeu — `_est_commande_par_le_joueur` — : un allié que l'IA mène ne se place pas par le joueur,
## ici comme ailleurs (même règle que `_le_heros_clique`).
func _la_case_est_prise_par_la_troupe(case_visee: Vector2i) -> bool:
	if not plateau.est_occupee(case_visee):
		return false
	var dessus: Variant = plateau.unite_sur(case_visee)
	if not (dessus is FicheEntite):
		return false
	return _est_commande_par_le_joueur(dessus as FicheEntite)


## Peint la zone du héros en cours : on remplit `positions_atteignables`, et le reste suit — le dessin lit cette liste
## pour le bleu (voir `_dessiner_la_carte`), et le clic sur une case bleue passe par `_deplacer`.
## Les valeurs sont des prix en cases, et zéro est le bon prix ici : placer ne coûte rien. C'est aussi ce que lit
## `arrivee_pour_case`, qui compare ces nombres — une liste de chemins vides ne serait pas lue du tout.
func _rafraichir_les_cellules_du_placement() -> void:
	positions_atteignables = {}
	for case_visee in _cellules_du_placement():
		positions_atteignables[case_visee] = 0
	cibles_possibles = []
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()


## Le héros sous le clic, quand c'en est un des nôtres. On demande à `_est_commande_par_le_joueur` plutôt que de compter
## les camps : un allié que l'IA mène n'est pas à placer par le joueur.
func _le_heros_clique(position_ecran: Vector2) -> FicheEntite:
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		return null
	var heros := vise as FicheEntite
	if not heros.est_vivant() or not _est_commande_par_le_joueur(heros):
		return null
	return heros


## Échanger deux héros sur le plateau : le premier va où le second se tient, le second où le premier se tenait.
##
## C'est une pose, pas un déplacement : `plateau.poser` refuse une case occupée, donc les DEUX corps doivent être
## retirés avant d'être reposés — deux `_deplacer` donneraient un premier pas refusé et un échange à moitié fait.
##
## L'image saute, elle ne marche pas : un échange n'a pas de trajet, et `_deplacer_l_image` retombe sur sa pose directe
## quand `dernier_chemin` ne porte pas au moins deux cases — le vider est la façon de le lui dire.
func _echanger_deux_heros(premier: FicheEntite, second: FicheEntite) -> void:
	if premier == null or second == null or premier == second:
		return
	var ou_premier := plateau.origine_de(premier)
	var ou_second := plateau.origine_de(second)
	if ou_premier == Vector2i(-1, -1) or ou_second == Vector2i(-1, -1):
		return
	var camp := plateau.camp_de(premier)
	plateau.retirer(premier)
	plateau.retirer(second)
	dernier_chemin = [] as Array[Vector2i]
	# On repose les deux avec tout leur profil de traversée (classe, race, vol, nage) : `poser` le range sur le
	# corps, et c'est ce qu'un terrain regarde pour décider qui passe.
	if _poser_sur_le_plateau(premier, ou_second, camp, Vector2i.ONE) \
			and _poser_sur_le_plateau(second, ou_premier, camp, Vector2i.ONE):
		_deplacer_l_image(premier)
		_deplacer_l_image(second)
		return
	# Un échange qui n'aboutit pas remet tout le monde debout : deux corps restés hors du plateau seraient pires qu'un
	# clic sans effet.
	plateau.retirer(premier)
	plateau.retirer(second)
	_poser_sur_le_plateau(premier, ou_premier, camp, Vector2i.ONE)
	_poser_sur_le_plateau(second, ou_second, camp, Vector2i.ONE)
	_deplacer_l_image(premier)
	_deplacer_l_image(second)


func _commencer_le_tour() -> void:
	if combat_fini:
		return
	if _verifier_la_fin():
		return
	var vivants := _vivants()
	if vivants.is_empty():
		return
	if index_du_tour >= ordre.size():
		index_du_tour = 0
	unite_active = ordre[index_du_tour]
	if unite_active == null or not unite_active.est_vivant() or not plateau.est_posee(unite_active):
		_tour_suivant()
		return

	label_tour.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_TOUR") % _nom_du_pion(unite_active)
	label_ordre.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_ORDRE") % _l_ordre_en_rich()

	# Dans un mode sans initiative, c'est le joueur qui désigne : on n'ouvre donc RIEN, la main reste fermée, les boutons
	# s'éteignent, et le clic sur une unité de son camp décidera qui joue. Les effets de début de tour partent avec
	# l'ouverture (voir `_ouvrir_le_tour`), donc personne n'a encore rien subi : désigner une autre unité ne rejoue rien.
	#
	# La question ne se pose pas pour un ennemi : l'IA joue ses tours à son rang dans l'ordre.
	en_attente_du_choix = false
	if _le_joueur_choisit_son_unite() and _est_commande_par_le_joueur(unite_active) \
			and _une_autre_unite_attend():
		en_attente_du_choix = true
		unite_ouverte = false
		label_tour.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_QUELLE_UNITE")
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_CLIQUEZ_VOS")
		positions_atteignables = {}
		cibles_possibles = []
		_mettre_les_boutons_a_jour()
		carte.queue_redraw()
		return

	_ouvrir_le_tour_de(unite_active)


## Ouvrir le tour d'une unité, en un seul endroit : c'est ce que font `_commencer_le_tour` pour celle que l'ordre
## propose, et `_choisir_l_unite_qui_agit` pour celle que le JOUEUR désigne dans un mode sans initiative.
##
## Le joueur désigne son unité là où il n'y a PAS D'INITIATIVE — le mode stratégique aujourd'hui, où
## `ReglesStrategiques.a_une_initiative` rend faux. La question est posée aux règles, jamais à une constante de mode.
func _le_joueur_choisit_son_unite() -> bool:
	return regles != null and not regles.a_une_initiative()


## Y a-t-il encore quelqu'un à qui passer la main, dans ce camp ? C'est ce qui décide si l'on demande au joueur de
## choisir : avec une seule unité en vie, le choix n'en serait pas un. On regarde DEVANT soi dans l'ordre : ce qui est
## derrière a déjà joué ce tour-ci.
func _une_autre_unite_attend() -> bool:
	if unite_active == null:
		return false
	for i in range(index_du_tour + 1, ordre.size()):
		var autre: FicheEntite = ordre[i]
		if autre == null or not autre.est_vivant() or not plateau.est_posee(autre):
			continue
		if _est_commande_par_le_joueur(autre) \
				and plateau.camp_de(autre) == plateau.camp_de(unite_active):
			return true
	return false


## Le joueur désigne l'unité qui agit : on échange les deux places, on ne réordonne rien — l'unité choisie prend la
## place d'où l'on parle, et celle qui attendait prend la sienne. Chacune jouera donc bien UNE fois ce tour-ci.
##
## Tout refus s'explique, sans exception : un clic dans le vide, un allié qui a déjà joué, une unité d'en face — chacun
## dit pourquoi.
func _choisir_l_unite_qui_agit(position_ecran: Vector2) -> void:
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		_dire(Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_CLIQUEZ_VOS"))
		return
	var choisie := vise as FicheEntite
	if not choisie.est_vivant():
		_dire(Traduction.texte("COMBAT_TACTIQUE_UNITE_QUI_AGIT_TEXT_VIVANT") % _nom_colore(choisie))
		return
	if not _est_commande_par_le_joueur(choisie) or plateau.camp_de(choisie) != plateau.camp_de(unite_active):
		_dire(Traduction.texte("COMBAT_TACTIQUE_UNITE_QUI_AGIT_TEXT_CAMP_DE") % _nom_colore(choisie))
		return
	var rang := ordre.find(choisie)
	# Son tour est derrière nous dans l'ordre : elle a déjà joué ce tour-ci, et la faire revenir la ferait jouer deux
	# fois.
	if rang < index_du_tour:
		_dire(Traduction.texte("COMBAT_TACTIQUE_UNITE_QUI_AGIT_TEXT_RANG") % _nom_colore(choisie))
		return
	ordre[rang] = ordre[index_du_tour]
	ordre[index_du_tour] = choisie
	# La fenêtre reste ouverte : le tour s'ouvre — cases bleues, boutons — et l'on peut ENCORE passer la main à un autre.
	# C'est `_un_allie_a_qui_passer_la_main` qui referme la porte, dès qu'une action est prise ou qu'un pas est fait.
	_ouvrir_le_tour_de(choisie)


## Ce clic désigne-t-il quelqu'un à qui passer la main ? Il faut un clic sur un allié vivant du même camp, différent de
## l'actif, dont le tour n'est pas encore passé — et rien de fait dans le tour en cours.
##
## C'est elle qui garde le reste du plateau vivant : tout ce qui n'est pas un allié à qui passer la main (une case bleue,
## une cible rouge, une case vide) continue sa route normale.
func _un_allie_a_qui_passer_la_main(position_ecran: Vector2) -> bool:
	# « Rien de fait » ne vaut que pour CHANGER D'AVIS, pas pour désigner qui agira ensuite : dans un mode SANS
	# INITIATIVE, la fin d'un tour remet l'écran en « À vous : quelle unité agit ? » (`en_attente_du_choix`, voir
	# `_commencer_le_tour`), donc après une action l'action est prise PAR DÉFINITION, et la garde refusait TOUS les clics.
	#
	# Quand l'écran attend une désignation, `unite_active` est l'unité qui vient d'agir, et le candidat qui serait l'actif
	# est refusé juste en dessous : le joueur ne peut désigner que quelqu'un d'autre, et un allié qui a déjà joué est
	# refusé par son rang dans l'ordre. La garde reste entière pour la fenêtre ouverte au début d'un tour.
	if not en_attente_du_choix and (action_prise or _des_ressources_du_tour_depensees() or deplacement_depense > 0):
		return false
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		return false
	var candidat := vise as FicheEntite
	# Cliquer l'unité proposée, c'est l'accepter : le début d'un tour PRÉ-DÉSIGNE la première unité qui peut agir, et
	# refuser ce clic obligeait à désigner quelqu'un d'autre puis à revenir dessus — avec une seule unité dans son camp,
	# la question n'aurait jamais pu recevoir de réponse.
	#
	# Ce n'est pas une exception à la règle, c'est son cas le plus simple : accepter l'unité proposée fait exactement ce
	# qu'une désignation fait (`_choisir_l_unite_qui_agit`), et le reste de la porte continue de refuser les morts,
	# l'autre camp et un allié dont le tour est déjà passé.
	if candidat == unite_active:
		# Uniquement quand l'écran ATTEND une désignation : ailleurs, un clic sur l'actif n'a rien à désigner.
		return en_attente_du_choix
	if not candidat.est_vivant():
		return false
	if not _est_commande_par_le_joueur(candidat):
		return false
	if unite_active != null and plateau.camp_de(candidat) != plateau.camp_de(unite_active):
		return false
	# Son tour doit être DEVANT nous dans l'ordre : ce qui est derrière a déjà joué ce tour-ci.
	return ordre.find(candidat) >= index_du_tour


## Ouvrir le tour d'une unité, en un seul endroit : c'est ce que font `_commencer_le_tour` pour celle que l'ordre
## propose, et `_choisir_l_unite_qui_agit` pour celle que le JOUEUR désigne dans un mode sans initiative.
func _ouvrir_le_tour_de(unite: FicheEntite) -> void:
	unite_active = unite
	# Le tour est ouvert à partir d'ici, et c'est ce que les boutons lisent (voir `unite_ouverte`).
	unite_ouverte = true
	label_tour.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_TOUR") % _nom_du_pion(unite)
	label_ordre.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_ORDRE") % _l_ordre_en_rich()
	# Ce qui se passe avant que la main s'ouvre : les états du combattant, puis sa main (voir `_ouvrir_le_tour`, qui
	# porte toute la règle).
	_ouvrir_le_tour()


## Les états d'un combattant, au début de son tour : la séquence de l'écran classique (voir
## Scenes/Battle/combat.gd::executer_tour_complet, points 1 et 2) — DÉGÂTS PAR TOUR, RECHARGES, JET QUI LIBÈRE UN ÉTAT,
## TOUR PERDU si un état bloque l'action. C'est vrai des héros COMME des monstres.
##
## Les portes sont celles de la fiche : `traiter_debut_tour`, `tenter_recharges`, `tenter_sauvegardes_d_etats` et
## `est_incapable_d_agir`, dans le même ordre ; `bloque_action` du catalogue décide du tour perdu (Sommeil, Paralysie,
## Étourdissement). Chaque phrase attend son clic. La fonction reste SYNCHRONE pour un combattant sans aucun état : aucun
## `await` n'est atteint et la main s'ouvre dans la même trame.
func _ouvrir_le_tour() -> void:
	# 1. LES DÉGÂTS PAR TOUR, les régénérations et les expirations : la phrase vient de la fiche, comme dans l'autre
	#    écran. On s'arrête si le combattant y succombe — un mort ne joue pas.
	for phrase in unite_active.traiter_debut_tour():
		_dire(phrase)
		await _attendre_le_repos()
	if combat_fini or not is_instance_valid(self):
		return
	if not unite_active.est_vivant():
		_verifier_la_fin()
		_tour_suivant()
		return

	# 1 bis. PUIS LE SOL DE LA CASE OÙ IL SE TIENT : l'effet STATIQUE de la case est d'abord REMIS EN PLACE — ce passage
	#    rattrape le DÉPLOIEMENT, où personne n'a « marché » sur sa case d'origine —, puis la case fait ce qu'elle a à
	#    faire à qui y commence son tour. Les deux peuvent tuer : le garde-fou du point 1 est recopié juste après.
	_rafraichir_le_sol(unite_active)
	for phrase in effets_du_terrain.effets_du_tour(unite_active, plateau, regles):
		_dire(phrase)
		await _attendre_le_repos()
	if combat_fini or not is_instance_valid(self):
		return
	if not unite_active.est_vivant():
		_verifier_la_fin()
		_tour_suivant()
		return

	# 2. LES RECHARGES : une capacité qui s'use se regagne au fil des tours — le joueur doit le savoir quand il revient.
	for capacite: FicheCapacite in unite_active.tenter_recharges():
		_dire(Traduction.texte("COMBAT_EXECUTER_TOUR_COMPLET_TEXT_NOUVEAU_PRET") % [
			_nom_colore(unite_active), JournalDeCombat.nom_de_capacite(capacite.nom)
		])
		await _attendre_le_repos()

	# 3. LE JET QUI LIBÈRE : le catalogue donne un seuil aux états qui se dissipent au début du tour de leur victime —
	#    c'est ce qui réveille un sommeil (« Mental contre 70 ») ou délie une paralysie.
	for phrase in unite_active.tenter_sauvegardes_d_etats(regles):
		_dire(phrase)
		await _attendre_le_repos()
	if combat_fini or not is_instance_valid(self):
		return

	# 4. LE TOUR PERDU : un état qui bloque l'action fait passer la main, et on le DIT (un tour qui disparaît sans un mot
	#    ferait croire à un jeu bloqué).
	if unite_active.est_incapable_d_agir():
		_dire(Traduction.texte("COMBAT_EXECUTER_TOUR_COMPLET_TEXT_INCAPABLE_D_AGIR") % [_nom_colore(unite_active), unite_active.get_raison_blocage()])
		await _attendre_le_repos()
		if combat_fini or not is_instance_valid(self):
			return
		_tour_suivant()
		return

	# 5. ET ALORS SEULEMENT, LA MAIN S'OUVRE : les boutons pour un héros, l'IA pour une créature.
	_ouvrir_la_main()


## La main du combattant actif : ce que `_commencer_le_tour` faisait d'un bloc, déplacé ici pour que le tour ne s'ouvre
## qu'APRÈS la séquence des états.
##
## C'est ici, et nulle part ailleurs, que se tranche qui joue : la main du joueur pour ce qu'il COMMANDE (un héros, et un
## allié invoqué quand `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA` le dit), l'IA pour tout le reste. Un allié invoqué
## mené par l'IA joue par `_jouer_le_monstre`, qui prend pour cible le camp d'en face.
func _ouvrir_la_main() -> void:
	# Les réserves du tour se remettent à zéro avant tout le reste : le héros comme l'IA lisent `actions_restantes` /
	# `minor_actions_restantes` / `mouvement_utilise` dès la première ligne de leur main.
	ActionsDeCombat.reinitialiser_le_tour(unite_active)
	# Combat d'armée : le début du tour du pion lui rend aussi toutes ses RIPOSTES (voir ReglesArmee).
	if _mode_armee:
		var unite_du_tour := _unite_de(unite_active)
		if unite_du_tour != null:
			unite_du_tour.reinitialiser_les_ripostes()
	deplacement_depense = 0.0
	deplacement_arme = false
	if _est_commande_par_le_joueur(unite_active):
		_montrer_ce_qu_il_peut_faire()
		label_aide.text = (
			Traduction.texte("COMBAT_TACTIQUE_MAIN_TEXT_DEPLACER_ALLUME")
		)
	else:
		positions_atteignables = {}
		cibles_possibles = []
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_MAIN_TEXT_SINON")
		# NE JAMAIS RETIRER CET APPEL : c'est LUI qui joue le tour du monstre. Sans lui, le jeu gèle pour toujours —
		# « La créature joue… » à l'écran, aucun message dans la console, aucun monstre qui agit.
		_jouer_le_monstre(unite_active)
	# La fenêtre de choix survit à l'ouverture du tour : c'est ce qui permet de CHANGER D'AVIS tant que rien n'est fait
	# — elle ne se ferme que sur une action ou un pas (voir `_un_allie_a_qui_passer_la_main`).
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()


## Les deux couleurs de la liste d'ordre : l'actif en rouge, les morts en gris. Couleurs d'ÉCRAN, donc elles vivent
## ici comme celles des étiquettes, et pas dans les règles.
const COULEUR_DE_L_ACTIF := Color(1.0, 0.35, 0.35)
const COULEUR_D_UN_MORT := Color(0.45, 0.45, 0.45)


## Remet l'en-tête du tour à jour quand un pion change de nombre ou de membre actif (promotion
## d'un groupe, mort d'un dernier membre) : le texte de tour et la liste d'ordre lisent `_nom_du_pion`,
## qui compte les vivants. Sans cela, ils affichaient encore le nombre d'avant la perte.
func _rafraichir_l_entete_du_tour() -> void:
	if label_tour == null or label_ordre == null:
		return
	if en_attente_du_choix:
		return
	if unite_active != null:
		label_tour.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_TOUR") % _nom_du_pion(unite_active)
	label_ordre.text = Traduction.texte("COMBAT_TACTIQUE_COMMENCER_LE_TOUR_TEXT_ORDRE") % _l_ordre_en_rich()


## La liste d'ordre, avec ses couleurs : le combattant QUI JOUE en rouge, les MORTS en gris sombre (marqués d'une
## dague), les autres dans la couleur de la ligne.
##
## Les morts restent dans la liste, leur gris dit qu'ils ne joueront plus. La fonction rend déjà du BBCode : c'est ici
## que viendront les états le jour où on les ajoutera.
func _l_ordre_en_rich() -> String:
	var morceaux := PackedStringArray()
	for combattant in ordre:
		if combattant == null:
			continue
		var nom := _nom_du_pion(combattant)
		if not combattant.est_vivant():
			morceaux.append(_en_couleur(nom + " †", COULEUR_D_UN_MORT))
		elif combattant == unite_active:
			morceaux.append(_en_couleur(nom, COULEUR_DE_L_ACTIF))
		else:
			morceaux.append(nom)
	return " → ".join(morceaux)


## Un mot coloré, en BBCode. `to_html(false)` rend « rrggbb », exactement ce que [color=#…] attend.
func _en_couleur(texte: String, couleur: Color) -> String:
	return "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]


func _tour_suivant() -> void:
	index_du_tour += 1
	_commencer_le_tour()


func _on_fin_de_tour() -> void:
	# On ne passe pas la main tant qu'aucun tour n'est ouvert : dans un mode sans initiative, la main attend que le
	# joueur ait désigné son unité. C'est `unite_ouverte` qui répond, et NON la fenêtre de choix — une fois l'unité
	# désignée, la fenêtre reste ouverte pour laisser changer d'avis.
	if not unite_ouverte:
		return
	# « Fin du tour » n'appartient qu'à qui commande : un allié invoqué joué par l'IA n'a pas de bouton, et l'IA rend la
	# main d'elle-même (`_est_commande_par_le_joueur`, comme pour la main).
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# On ne passe pas la main pendant qu'une image marche : le joueur verrait le combattant suivant jouer
	# avant que le précédent ait fini d'arriver.
	if mouvement_en_cours:
		return
	_tour_suivant()


## Ouvrir son déplacement, et rien d'autre : la zone bleue existe déjà — calculée à l'ouverture du tour — mais elle ne
## se dessine plus et aucun clic ne la suit tant que ce bouton n'a pas été pressé. C'est ce qui rend le déplacement
## EXPLICITE. Un refus s'explique : sans cases, on le dit au lieu de ne rien faire.
func _on_se_deplacer() -> void:
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if positions_atteignables.is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_SE_DEPLACER_TEXT_EMPTY"))
		return
	deplacement_arme = true
	carte.queue_redraw()
	label_aide.text = Traduction.texte("COMBAT_TACTIQUE_SE_DEPLACER_TEXT_CLIQUEZ_CASE")


## Ce que dépenser une action veut dire, en un seul endroit : l'action du tour est prise, les boutons du tour
## s'éteignent, et le conseil dit par où sortir. L'attaque, la défense, la cachette et l'équipement passent par ici.
##
## Elle NE TOUCHE PAS AU DÉPLACEMENT : le mouvement et l'action sont DEUX RESSOURCES INDÉPENDANTES — `action_prise`
## éteint les boutons et rien d'autre, les cases bleues de `positions_atteignables` restent cliquables jusqu'à
## épuisement ou à la fin du tour (voir `_on_fin_de_tour`). Les seuls autres endroits qui vident cette liste sont le
## tour d'un MONSTRE (voir `_montrer_ce_qu_il_peut_faire`) et la FIN DU COMBAT (voir `_verifier_la_fin`).
func _depenser_l_action(type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD) -> void:
	# Le paiement passe par la règle unique (`ActionsDeCombat.payer_l_action`) : une action standard entame
	# `actions_restantes`, une mineure `minor_actions_restantes`, une action de mouvement consomme le déplacement du
	# tour, et une action GRATUITE (`AUCUNE`) n'entame rien.
	if unite_active != null:
		var mouvement_disponible := _mouvement_du_tour_disponible()
		ActionsDeCombat.payer_l_action(unite_active, type_action, mouvement_disponible)
		if type_action == GameConstants.TypeAction.MOUVEMENT:
			_consommer_le_deplacement_du_tour()
	# L'action ferme la fenêtre de choix : c'est le moment où « l'action a commencé », on ne passe plus la main à un
	# autre. Le tour, lui, RESTE ouvert : c'est ce qui laisse finir son déplacement après avoir agi.
	en_attente_du_choix = false
	cibles_possibles = []
	# Le pouvoir choisi s'oublie avec l'action : il a servi, ou il n'a plus rien à faire de ce tour.
	pouvoir_choisi = {}
	# Et la rotation du mur avec lui : sans cela, le mur du tour suivant hériterait de l'orientation du précédent.
	rotation_du_mur = 0
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()
	label_aide.text = _texte_d_apres_depense(type_action)


## Ce que le panneau dit à la fin d'une action : le message d'avant quand l'action standard est épuisée, et sinon celui
## qui annonce ce qu'il RESTE. Les mots restent ceux de l'écran, la règle n'en dicte aucun.
func _texte_d_apres_depense(type_action: GameConstants.TypeAction) -> String:
	if type_action == GameConstants.TypeAction.AUCUNE:
		return Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_AUCUNE")
	if type_action == GameConstants.TypeAction.MOUVEMENT:
		return Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_MOUVEMENT")
	if unite_active != null and not action_prise:
		var restes := PackedStringArray()
		if unite_active.actions_restantes > 0:
			restes.append(Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_ACTION_STANDARD") % unite_active.actions_restantes)
		if unite_active.minor_actions_restantes > 0:
			restes.append(Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_ACTION_MINEURE") % unite_active.minor_actions_restantes)
		if not restes.is_empty():
			return Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_EMPTY") % ", ".join(restes)
	return Traduction.texte("COMBAT_TACTIQUE_TEXTE_D_APRES_DEPENSE_TEXT_ACTION_PRISE")


## La réserve de mouvement du tour, vue par l'écran : le plateau la tient en demi-cases (`deplacement_depense`), et une
## action de type MOUVEMENT la consomme. Rend vrai tant qu'il reste quelque chose à parcourir — un déplacement déjà
## consommé par une capacité, ou une vitesse nulle, la ferment.
func _mouvement_du_tour_disponible() -> bool:
	if unite_active == null or mouvement_en_cours:
		return false
	if unite_active.mouvement_utilise:
		return false
	var budget := ReglesTactiques.points_de_mouvement(unite_active) * 2.0
	return budget - deplacement_depense > 0.0


## Une action de type MOUVEMENT consomme TOUT le déplacement du tour : la zone bleue se ferme, et le bouton
## « Se déplacer » avec elle.
func _consommer_le_deplacement_du_tour() -> void:
	if unite_active == null:
		return
	deplacement_depense = ReglesTactiques.points_de_mouvement(unite_active) * 2.0
	deplacement_arme = false
	if plateau != null and plateau.est_posee(unite_active):
		positions_atteignables = plateau.cases_accessibles(
			plateau.origine_de(unite_active), 0, [] as Array[Vector2i], unite_active
		)
	else:
		positions_atteignables = {}


## Ce combattant peut-il encore payer une action de ce type ? L'écran passe par cette porte unique, qui consulte
## `ActionsDeCombat.peut_payer_l_action` avec la disponibilité de déplacement que LUI connaît.
func _peut_payer_action(type_action: GameConstants.TypeAction) -> bool:
	if unite_active == null:
		return false
	return ActionsDeCombat.peut_payer_l_action(
		unite_active, type_action, _mouvement_du_tour_disponible()
	)


## Une ressource du tour a-t-elle été entamée ? Sert à la fenêtre « à qui passer la main » : tant que RIEN n'est
## dépensé, elle laisse changer d'avis ; dès qu'une action standard, mineure ou gratuite, ou le mouvement, a été
## utilisé, elle se referme et le tour appartient à l'unité qui vient d'agir.
func _des_ressources_du_tour_depensees() -> bool:
	if unite_active == null:
		return false
	return (
		unite_active.actions_restantes < unite_active.get_actions_max_totales()
		or unite_active.minor_actions_restantes < unite_active.get_actions_mineures_max_totales()
		or unite_active.mouvement_utilise
	)


## Y a-t-il encore où aller ?
##
## La question n'est pas « la liste est-elle vide » : `PlateauTactique.cases_accessibles` rend TOUJOURS la case de départ,
## même avec zéro point de mouvement, donc le bouton restait allumé alors que le héros ne pouvait plus avancer d'une case.
## Le PRIX fait foi : chaque case atteignable porte son prix en demi-cases (voir `PlateauTactique._cout_d_un_pas` : droit
## 2, diagonale 3), la case de départ valant zéro — « il reste du chemin » veut dire une case à un prix strictement
## positif. Pendant le placement, tous les prix sont à zéro (placer ne coûte rien).
func _il_reste_du_chemin() -> bool:
	for prix: int in positions_atteignables.values():
		if prix > 0:
			return true
	return false


## Les boutons suivent le tour : ils n'agissent que sur l'unité active, donc ils ne sont vivants que pendant le tour de
## qui le JOUEUR commande — un monstre qui joue ne doit pas pouvoir cliquer « Défense » à sa place. Un allié invoqué
## compte quand la constante le lui donne : sans cela, sa main s'ouvrirait sans un seul bouton allumé.
func _mettre_les_boutons_a_jour() -> void:
	# Pendant le placement, le panneau n'a qu'une chose à dire : « Commencer le combat ». Tout le reste s'éteint tout
	# seul (aucun tour n'est ouvert, `unite_ouverte` est faux) : celui-ci est le seul qui n'ait rien à demander au tour.
	if bouton_commencer != null:
		bouton_commencer.visible = placement_en_cours
		bouton_commencer.disabled = not placement_en_cours

	# La main du tour se lit sur les réserves de l'unité active : `peut_jouer` dit que c'est le tour du joueur et que rien
	# ne bloque la main (fin du combat, image en route, tour non désigné) ; `peut_agir` ajoute la seule question qui décide
	# des actions STANDARD — en reste-t-il une ? Les boutons de pouvoirs, d'objets et d'aptitudes n'utilisent PAS
	# `peut_agir` : leur menu peut contenir une action mineure, gratuite ou de mouvement (voir `_entree_est_payable`).
	var peut_jouer := (
		not combat_fini
		and not mouvement_en_cours
		# Et rien ne s'allume tant que le tour n'est pas ouvert : dans un mode sans initiative, le tour attend que le
		# joueur ait désigné son unité — un bouton vivant pendant « qui agit ? » inviterait à agir avec quelqu'un qui
		# n'a pas été désigné.
		and unite_ouverte
		and unite_active != null
		and _est_commande_par_le_joueur(unite_active)
	)
	var peut_agir := peut_jouer and _peut_payer_action(GameConstants.TypeAction.STANDARD)
	# Les deux portes du tour suivent la même main, mais pas les mêmes règles :
	#   • « Se déplacer » demande des cases — la seule chose qui puisse manquer au déplacement ;
	#   • « Fin du tour » ne demande QUE d'être le tour du joueur, et pas que l'action soit libre : après une action,
	#     c'est lui la sortie (voir `_depenser_l_action`). C'est ce bouton qui se grise dès que ce n'est pas le tour du joueur, et jamais pour une autre raison.
	var peut_passer := peut_jouer
	if bouton_fin_de_tour != null:
		bouton_fin_de_tour.disabled = not peut_passer
	if bouton_se_deplacer != null:
		# Ce n'est pas `positions_atteignables.is_empty()` : cette liste porte TOUJOURS la case de départ (voir
		# `_il_reste_du_chemin`), donc un héros qui a tout dépensé gardait un bouton allumé et cliquable.
		bouton_se_deplacer.disabled = not peut_passer or not _il_reste_du_chemin()
	# Le bouton d'attaque s'éteint comme les autres : il suit la même règle que la défense et la cachette — allumé tant
	# que l'unité peut agir, éteint dès que l'action est prise.
	if bouton_attaquer != null:
		# Et deux boucliers l'éteignent (règle du classeur : en d100 on peut équiper deux boucliers, en contrepartie
		# l'attaque de base devient indisponible). La question vit sur la fiche (`porte_deux_boucliers`).
		bouton_attaquer.disabled = not peut_agir \
			or (unite_active != null and unite_active.porte_deux_boucliers())
	if bouton_defense != null:
		bouton_defense.disabled = not peut_agir
	if bouton_cacher != null:
		bouton_cacher.disabled = not peut_agir
	# Le bouton des pouvoirs s'éteint aussi quand l'unité n'a rien de lançable : un bouton qui n'ouvrirait qu'un menu
	# vide serait une promesse en l'air. Il ne compte que les CAPACITÉS : les objets se comptent là où ils se cliquent.
	if bouton_pouvoirs != null:
		bouton_pouvoirs.disabled = (
			not peut_jouer or not _a_une_entree_utilisable(unite_active, ActionsDeCombat.CAPACITE)
		)
	# Et le bouton des objets, qui avait été oublié ici : il restait illuminé après une action. Il suit la même promesse
	# que les pouvoirs — pas d'objet utilisable, pas de bouton allumé.
	if bouton_objet != null:
		bouton_objet.disabled = (
			not peut_jouer or not _a_une_entree_utilisable(unite_active, ActionsDeCombat.OBJET)
		)
	# Le bouton des équipements suit la même règle que la défense et la cachette. AUCUNE condition de ressource,
	# contrairement aux pouvoirs et aux objets : tout le monde porte du matériel, et la fiche s'ouvre même sur un sac vide.
	if bouton_equiper != null:
		bouton_equiper.disabled = not peut_agir
	# Le bouton des compétences & aptitudes suit la même promesse : allumé tant que l'unité peut agir, et seulement s'il y
	# a quelque chose dedans. Il interroge la même porte que son menu (`ActionsDeCombat.aptitudes_possibles`) au lieu du
	# filtre par type, qui écarte les actions sans capacité (se cacher).
	if bouton_aptitudes != null:
		bouton_aptitudes.disabled = not peut_jouer or not _a_une_aptitude_utilisable(unite_active)


## La posture défensive par la couche partagée (ActionsDeCombat) : on ne calcule rien ici, on pose l'état et on raconte
## les phrases que la fiche a rendues. Les règles liront cet état à leur tour.
func _on_defense() -> void:
	# La défense est l'un des trois boutons d'un allié invoqué, avec l'attaque et le pouvoir.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if not _peut_payer_action(GameConstants.TypeAction.STANDARD):
		_dire(Traduction.texte("COMBAT_ACTION_STANDARD_DU_PLANIFICATEUR_TEXT") % _nom_colore(unite_active))
		return
	for phrase in ActionsDeCombat.poser_la_defense(unite_active):
		_dire(phrase)
	_depenser_l_action(GameConstants.TypeAction.STANDARD)


## Se cacher par la couche partagée : le jet se fait contre le meilleur des adversaires POSÉS SUR LE PLATEAU — seul
## ajout de l'écran à la règle, et c'est du ciblage, donc sa place est ici.
func _on_cacher(type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD) -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if not _peut_payer_action(type_action):
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_CACHER_TEXT_TOUR_CI")
			% [_nom_colore(unite_active), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
		)
		return
	if Discretion.est_cache(unite_active):
		_dire(Traduction.texte("COMBAT_APTITUDE_SELECTIONNEE_TEXT_CACHE") % _nom_colore(unite_active))
		return
	var adversaires: Array = []
	for combattant in plateaux_occupants():
		if plateau.camp_de(combattant) != plateau.camp_de(unite_active):
			adversaires.append(combattant)
	var tentative := ActionsDeCombat.tenter_de_se_cacher(unite_active, adversaires, regles)
	_dire(str(tentative["texte"]))
	_depenser_l_action(type_action)


## Ce que l'unité active peut faire : ses cases atteignables (le plateau les calcule) et les créatures du camp
## d'en face qu'elle peut frapper, à la portée de son attaque.
func _montrer_ce_qu_il_peut_faire() -> void:
	# Un tour neuf part sans pouvoir choisi : c'est le héros qui commence son tour, pas la fin du précédent.
	pouvoir_choisi = {}
	var points := ReglesTactiques.points_de_mouvement(unite_active)
	positions_atteignables = plateau.cases_accessibles(
		plateau.origine_de(unite_active), points, [] as Array[Vector2i], unite_active
	)
	cibles_possibles = _cibles_a_portee(unite_active)


## Qui cette créature peut-elle frapper — la SEULE décision de « cible valide » du plateau : le rouge du survol, la liste
## des cibles du tour, le clic du joueur et l'IA la lisent tous (les pouvoirs ont la leur :
## `_cibles_a_portee_par_le_pouvoir`).
##
## Elle porte les deux bouts de l'intervalle (règle du mode STRATÉGIQUE) : un arc qui frappe jusqu'à trois cases mais
## PAS au contact ne doit voir personne à une case — ni en rouge sous la souris, ni dans la liste de l'IA. Ça ne change
## rien aujourd'hui : `range_squares_min` vaut 0 partout (0 = muet = contact permis, voir ReglesStrategiques).
func _cibles_a_portee(attaquant: FicheEntite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	var portee := _portee_de(attaquant)
	var mon_camp := plateau.camp_de(attaquant)
	for combattant in plateaux_occupants():
		if combattant == attaquant or not combattant.est_vivant():
			continue
		if plateau.camp_de(combattant) == mon_camp:
			continue
		var ecart := plateau.distance_des_corps(
			plateau.origine_de(attaquant), plateau.taille_de(attaquant),
			plateau.origine_de(combattant), plateau.taille_de(combattant)
		)
		if ecart >= 1 and ecart <= portee and ReglesStrategiques.peut_frapper_a_distance(attaquant, ecart):
			cibles.append(combattant)
	return cibles


## ==============================================================================
## LES POUVOIRS DU TOUR (les sorts, les capacités, les objets qui en portent un)
## ==============================================================================

## La portée d'un pouvoir, en cases — la seule conversion de cet écran, et elle est LUE, jamais inventée :
##   • `range_squares` parle quand elle est écrite (« 0 » veut dire « je ne dis rien ») ;
##   • sinon c'est la BANDE (`portee`) qui parle, en cases : CLOSE = 1, MEDIUM = 2, LONG = 3, et « portée >= » pour
##     chacune ;
##   • et jamais moins d'une case : un pouvoir de contact atteint ce qui le touche.
## Aucune capacité du projet n'écrit `range_squares` aujourd'hui : tout le monde passe par la bande.
##
## La portée du pouvoir qu'on a choisi, objet compris : c'est l'OBJET qu'on jette, donc c'est lui qui porte la distance
## (`FicheItem.portee`, « l'allonge d'une arme, la distance d'un objet qu'on jette »). La question se pose à plusieurs
## endroits — l'aperçu, la pose, la liste des cibles, le journal — et un seul décide de ce qu'est « la portée en cours ».
##
## La règle du zéro s'applique : un objet dont la portée vaut 1 (le défaut, « mêlée ») ne dit rien de plus que la
## capacité elle-même ; seule une portée d'objet SUPÉRIEURE à 1 l'emporte.
func _portee_du_pouvoir_choisi() -> int:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null:
		return 1
	var objet: FicheItem = pouvoir_choisi.get("objet", null)
	if objet != null:
		# Les cases d'abord, la bande à défaut — même règle que `_portee_de` et pour la même raison : c'est
		# `range_squares` qui est écrit « en cases », la bande `portee` appartenant au combat classique.
		var en_cases := objet.range_squares if objet.range_squares > 0 else objet.portee
		# La règle du zéro tient : un objet à 1 (le défaut, « mêlée ») ne dit rien de plus que la capacité.
		if en_cases > 1:
			return en_cases
	return _portee_d_un_pouvoir(cap)


## La SURFACE EN CASES de la zone EFFECTIVE d'une capacité (taille réduite appliquée en TACTIQUE),
## pour le plafond de créatures affectées (X lanceurs × Y' cases). `cases` est la forme réellement
## posée par `_poser_la_zone` : on garde les cellules de la carte, comptées une seule fois. Sans
## `cases` (appel direct ou essai), on reconstruit la forme réduite autour du lanceur.
func _surface_de_la_zone(cap: FicheCapacite, cases: Array[Vector2i] = []) -> int:
	var cellules := {}
	if not cases.is_empty():
		for cellule in cases:
			if plateau.est_dans_la_carte(cellule):
				cellules[cellule] = true
	else:
		if cap == null or not _le_pouvoir_vise_une_zone(cap):
			return 1
		var centre := plateau.origine_de(unite_active) if unite_active != null else Vector2i.ZERO
		for cellule in ReglesTactiques.cases_d_une_forme(
				cap.forme_de_zone, _taille_de_zone(cap), centre, centre, Vector2i.ZERO, plateau, _largeur_de_zone(cap)):
			if plateau.est_dans_la_carte(cellule):
				cellules[cellule] = true
	return maxi(1, cellules.size())


## La TAILLE EFFECTIVE d'une zone : en mode TACTIQUE (armée), une capacité de DÉGÂTS DE ZONE
## voit la sienne réduite de moitié (voir ReglesArmee.taille_de_zone_armee). Hors de ce mode,
## ou pour une capacité qui ne vise pas de zone, c'est la taille écrite sur la fiche.
func _taille_de_zone(cap: FicheCapacite) -> int:
	if cap == null:
		return 0
	if _mode_armee and ReglesArmee.famille_de_la_capacite(cap) == ReglesArmee.FamilleDeCapacite.DEGATS_ZONE:
		return ReglesArmee.taille_de_zone_armee(cap)
	return cap.taille_de_zone


## La LARGEUR EFFECTIVE d'une zone : même règle de réduction que la taille en mode TACTIQUE pour
## une capacité de DÉGÂTS DE ZONE (voir ReglesArmee.largeur_de_zone_armee). Hors de ce mode, ou
## pour une capacité qui ne vise pas de zone, c'est la largeur écrite sur la fiche (0 = automatique).
func _largeur_de_zone(cap: FicheCapacite) -> int:
	if cap == null:
		return 0
	if _mode_armee and ReglesArmee.famille_de_la_capacite(cap) == ReglesArmee.FamilleDeCapacite.DEGATS_ZONE:
		return ReglesArmee.largeur_de_zone_armee(cap)
	return cap.largeur_de_zone


func _portee_d_un_pouvoir(cap: FicheCapacite) -> int:
	if cap == null:
		return 1
	# Une zone se lance à la portée qu'elle déclare, et 0 veut dire « sur le lanceur » : le repli sur la bande `portee`
	# transformait ce 0 en 1, et la zone se posait une case plus loin que ce que la fiche avait écrit.
	# Ça ne concerne que les FORMES : une attaque (SINGLE) garde sa bande de portée, donc l'allonge de l'arme tenue.
	if cap.forme_de_zone != GameConstants.FormeDeZone.SINGLE:
		return maxi(0, cap.range_squares)
	if cap.range_squares > 0:
		return cap.range_squares
	return maxi(1, int(cap.portee))


## À quelle distance se vise une zone — et ce n'est pas toujours ce que la fiche déclare.
##
## Une forme DIRECTIONNELLE (cône, ligne, blast) part du LANCEUR : sa case visée ne donne que la DIRECTION, et sa
## longueur vient de `taille_de_zone` (voir ReglesTactiques.cases_d_une_forme). Lire `range_squares` pour elles
## réduisait la visée à sa propre case, où aucune direction n'existe. On laisse donc deux cases de visée aux formes
## directionnelles, de quoi donner les HUIT directions. Le MUR n'est pas dans le lot : il se POSE à distance
## (`range_squares`) et il est le seul à écouter une direction imposée, sa rotation.
func _portee_de_visee_d_une_zone(cap: FicheCapacite) -> int:
	var portee := _portee_d_un_pouvoir(cap)
	if cap == null or not _le_pouvoir_vise_une_zone(cap):
		return portee
	# Les trois formes directionnelles vivent dans la règle (voir `ReglesTactiques.est_directionnelle`).
	return maxi(2, portee) if ReglesTactiques.est_directionnelle(cap.forme_de_zone) else portee


## Qui ce pouvoir peut prendre : c'est le CIBLAGE de la capacité, et c'est ici — et nulle part ailleurs — que l'écran
## lui donne un sens sur une grille : les deux camps du plateau. ALL et ANY prennent tout ce qui vit
## (`ApplicationEffets.get_cibles`).
func _le_pouvoir_peut_viser(cap: FicheCapacite, lanceur: FicheEntite, vise: FicheEntite) -> bool:
	if cap == null or lanceur == null or vise == null:
		return false
	# Le TYPE D'ENTITÉ de la capacité : un pouvoir dont le `targettype` vise un type précis ne peut désigner que les
	# créatures de ce type — même porte que le ciblage du couloir et du camp.
	if not cap.accepte_l_entite(vise):
		return false
	# RÈGLE DE PAQUET (mode TACTIQUE) : un RENFORT (BOOST) ne vise plus que son lanceur.
	if _mode_armee and ReglesArmee.famille_de_la_capacite(cap) == ReglesArmee.FamilleDeCapacite.BOOST:
		return vise == lanceur
	var meme_camp := plateau.camp_de(vise) == plateau.camp_de(lanceur)
	# Ce que le plateau peut prendre se lit sur `cible_plateau`, et surtout pas sur `cible` : le classeur visait un
	# GROUPE, le plateau prend des créatures CASE PAR CASE. Les deux champs vivent donc côte à côte.
	match cap.cible_plateau:
		GameConstants.Target.ENEMY, GameConstants.Target.ENEMY_GROUP, GameConstants.Target.ALL_ENEMY:
			return not meme_camp
		GameConstants.Target.ALLY, GameConstants.Target.ALL_ALLY:
			return meme_camp
		GameConstants.Target.SELF:
			return vise == lanceur
		_:
			return true


## Les créatures que le pouvoir choisi peut prendre MAINTENANT : celles que son ciblage accepte et qui sont à sa portée.
## Celui qui se prend LUI-MÊME ne franchit aucune distance : sans cette exception, un sort de soin sur soi serait
## toujours hors de portée.
func _cibles_du_pouvoir(cap: FicheCapacite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	if cap == null or unite_active == null:
		return cibles
	# RÈGLE DE PAQUET : un RENFORT (BOOST) ne prend que le lanceur lui-même.
	if _mode_armee and ReglesArmee.famille_de_la_capacite(cap) == ReglesArmee.FamilleDeCapacite.BOOST:
		if unite_active.est_vivant() and _le_pouvoir_peut_viser(cap, unite_active, unite_active):
			cibles.append(unite_active)
		return cibles
	var portee := _portee_d_un_pouvoir(cap)
	# Le mort se laisse viser quand sa capacité le dit : `LancementsDeCamp.peut_viser_un_mort` lit le drapeau
	# `cible_les_morts` de la fiche (le P_DEAD du classeur), que les deux systèmes interrogent déjà pour accepter
	# un cadavre. Le corps reste sur sa case, c'est ce qui le rend cliquable (voir `_laisser_le_corps`).
	for combattant in plateaux_occupants():
		if not combattant.est_vivant() and not LancementsDeCamp.peut_viser_un_mort(cap, combattant):
			continue
		if not _le_pouvoir_peut_viser(cap, unite_active, combattant):
			continue
		if combattant != unite_active:
			var ecart := plateau.distance_des_corps(
				plateau.origine_de(unite_active), plateau.taille_de(unite_active),
				plateau.origine_de(combattant), plateau.taille_de(combattant)
			)
			if ecart < 1 or ecart > portee:
				continue
		cibles.append(combattant)
	return cibles


## Ce que l'unité active a de LANÇABLE : un sort, une capacité, un objet qui en porte un. On ne juge ici que
## ce que la couche dit (`utilisable`) : l'écran ne calcule aucun coût, il ne fait que proposer.
func _a_un_pouvoir(acteur: FicheEntite) -> bool:
	if acteur == null:
		return false
	for action in ActionsDeCombat.actions_possibles(acteur):
		var type := str(action["type"])
		if type == ActionsDeCombat.CAPACITE or type == ActionsDeCombat.OBJET:
			if bool(action["utilisable"]):
				return true
	return false


## Y a-t-il quelque chose d'utilisable de ce type ? C'est la question que pose un bouton avant de s'allumer
## (voir `_mettre_les_boutons_a_jour`) ; elle est plus étroite que `_a_un_pouvoir`, qui compte les sorts ET les
## objets pour le conseil du tour, chaque bouton ne comptant que ce que SON menu montrerait.
##
## On ne juge que ce que la couche dit (`utilisable`) : l'écran ne calcule aucun coût ni aucune réserve.
func _a_une_entree_utilisable(acteur: FicheEntite, type_voulu: String) -> bool:
	for entree in _les_entrees_du_type(ActionsDeCombat.actions_possibles(acteur), type_voulu):
		if _entree_est_payable(acteur, entree):
			return true
	return false


## Une entrée d'action est-elle payable maintenant ? Deux conditions : la capacité doit être lançable
## (`utilisable` : réserves, emplacements, usages), ET son type d'action doit encore avoir de la place dans les
## réserves du tour (standard, mineure, mouvement ou gratuite). Consulté par les boutons de menus et les entrées
## grisées.
func _entree_est_payable(acteur: FicheEntite, entree: Dictionary) -> bool:
	if not bool(entree.get("utilisable", true)):
		return false
	return ActionsDeCombat.peut_payer_l_action(
		acteur, ActionsDeCombat.type_action_de_l_entree(entree), _mouvement_du_tour_disponible()
	)


## La même question pour les compétences & aptitudes ; elle ne peut pas emprunter la fonction ci-dessus :
## `_les_entrees_du_type` écarte les entrées sans pouvoir, alors que « se cacher » EST une action sans pouvoir.
## La question se pose à la porte du menu, pour que le bouton et sa liste ne se contredisent pas.
func _a_une_aptitude_utilisable(acteur: FicheEntite) -> bool:
	for entree in ActionsDeCombat.aptitudes_possibles(acteur):
		if _entree_est_payable(acteur, entree):
			return true
	return false


## Ce qu'on lit dans la liste : le nom, et la provenance quand c'est un OBJET — un parchemin qui porte une boule
## de feu se lit mieux avec le nom du parchemin. Aucun chiffre de coût n'est recopié ici : c'est la fiche qui parle.
func _libelle_du_pouvoir(action: Dictionary) -> String:
	var cap: FicheCapacite = action["capacite"]
	var texte: String = cap.nom if cap != null else Traduction.texte("COMBAT_TACTIQUE_LIBELLE_DU_POUVOIR_TEXT_POUVOIR_NOM")
	# Le coût, comme dans l'écran classique : `FicheEntite.get_cout_texte` est la règle partagée du projet et
	# écrit « 5 TP », « slot n2 », « à volonté », « 1/jour », « recharge 15 % », ou « hors règles ». L'écran
	# classique l'appelle pour ses boutons (« Nom (coût) », voir combat.gd::_remplir_liste_sorts) ; le plateau
	# habille ses entrées du même mot. Sans unité active, aucun coût n'est inventé.
	if cap != null and unite_active != null:
		var cout := unite_active.get_cout_texte(cap)
		if not cout.is_empty():
			texte = "%s (%s)" % [texte, cout]
	var objet: FicheItem = action["objet"]
	if objet != null:
		texte = "%s (%s)" % [texte, objet.nom]
	if not bool(action["utilisable"]):
		texte += Traduction.texte("COMBAT_TACTIQUE_LIBELLE_DU_POUVOIR_TEXT_NOTE")
	return texte


## Ce qu'on lit en passant la souris sur une entrée : la description de la capacité, puis ce qu'il RESTE de sa
## réserve — « 12/15 TP », « 1 slot n1 restant(s) », « 1/2 ce combat » — lu sur la même porte
## (`get_reserve_texte`) que l'infobulle de l'écran classique (voir combat.gd::_remplir_liste_sorts).
##
## Le COÛT est dans le libellé (on le compare d'un coup d'œil entre deux sorts), la RÉSERVE au survol (elle change
## à chaque lancement) : un libellé portant les deux serait illisible sur un menu de dix entrées.
func _infobulle_du_pouvoir(action: Dictionary) -> String:
	var cap: FicheCapacite = action["capacite"]
	var objet: FicheItem = action["objet"]
	if cap == null and objet == null:
		return ""
	if unite_active == null:
		return ""
	if cap == null:
		return objet.nom
	return "%s\n%s" % [cap.description, unite_active.get_reserve_texte(cap)]


## Remplit la liste à chaque ouverture, jamais à la construction : elle dit ainsi la vérité du tour en cours.
## Rend les entrées proposées, dans l'ordre du menu.
##
## Elle sert deux boutons, comme les boutons Magie et Objet de l'écran classique : les CAPACITÉS d'un côté, les
## OBJETS utilisables de l'autre. Le partage est la seule chose que l'écran ajoute : il lit `actions_possibles`
## et garde le type demandé, si bien que les objets ne sont plus listés sous « Pouvoirs ».
## `type_voulu` vient EN FIN de signature avec une valeur par défaut, ce qui garde valable l'appel sans argument.
func _remplir_le_menu_des_pouvoirs(
	type_voulu: String = ActionsDeCombat.CAPACITE
) -> Array:
	if unite_active == null:
		entrees_du_menu.clear()
		if menu_pouvoirs != null:
			menu_pouvoirs.clear()
		return entrees_du_menu
	return _poser_dans_le_menu(
		_les_entrees_du_type(ActionsDeCombat.actions_possibles(unite_active), type_voulu)
	)


## Le menu des compétences & aptitudes : la même fenêtre, une autre famille. Elle passe par
## `ActionsDeCombat.aptitudes_possibles`, la porte que l'écran classique interroge aussi.
func _remplir_le_menu_des_aptitudes() -> Array:
	if unite_active == null:
		entrees_du_menu.clear()
		if menu_pouvoirs != null:
			menu_pouvoirs.clear()
		return entrees_du_menu
	return _poser_dans_le_menu(ActionsDeCombat.aptitudes_possibles(unite_active))


## Ce que la fenêtre affiche, écrit une seule fois pour ses trois boutons : les entrées reçues, dans l'ordre, avec
## leur libellé, ce qu'il reste en infobulle, et l'état que la règle leur a donné (`utilisable`). L'écran ne juge
## rien lui-même, ce qui lui permet de servir un sort, un parchemin ou un « se cacher ».
func _poser_dans_le_menu(actions: Array) -> Array:
	entrees_du_menu.clear()
	if menu_pouvoirs != null:
		menu_pouvoirs.clear()
	for action in actions:
		var index := entrees_du_menu.size()
		if menu_pouvoirs != null:
			menu_pouvoirs.add_item(_libelle_du_pouvoir(action), index)
			# L'icône de l'entrée quand la fiche en porte une (champ `icon`, comme pour `FicheItem`) : l'écran
			# lit le champ et le pose s'il existe ; vide, l'entrée reste un mot.
			var icone: Texture2D = ActionsDeCombat.icone_de(action)
			if icone != null:
				menu_pouvoirs.set_item_icon(index, icone)
			# Une entrée dont l'action n'est plus payable est grisée, comme une entrée non lançable : un pouvoir
			# mineur reste cliquable après une action standard, un pouvoir standard s'éteint avec sa réserve.
			menu_pouvoirs.set_item_disabled(
				index, unite_active == null or not _entree_est_payable(unite_active, action)
			)
			# L'infobulle porte ce qu'il reste (voir `_infobulle_du_pouvoir`).
			menu_pouvoirs.set_item_tooltip(index, _infobulle_du_pouvoir(action))
		entrees_du_menu.append(action)
	return entrees_du_menu


## Le partage lui-même, séparé de l'écran pour pouvoir être éprouvé : on lui donne ce que la règle propose et le
## type voulu, il rend ce que le menu doit lister.
##
## Une entrée sans pouvoir (`capacite` nulle) est ÉCARTÉE : ce sont les actions de base (ATTAQUE, DEFENSE,
## CACHETTE), que la règle propose à tout le monde mais qui n'ont rien à lancer.
func _les_entrees_du_type(actions: Array, type_voulu: String) -> Array:
	# Un pouvoir porté par un objet équipé remonte par deux chemins (voir ActionsDeCombat.actions_possibles) : la
	# créature le PROPOSE comme capacité, et son objet comme utilisation. Sous « Pouvoirs », il ferait donc doublon
	# avec le menu des objets. On ne garde sous CAPACITÉ que les pouvoirs qu'AUCUN objet ne sert : l'objet reste
	# proposé par son propre menu. La comparaison se fait sur le NOM : dans les données venues du classeur, un
	# pouvoir qui porte le nom d'un objet EST ce pouvoir-là.
	var servies_par_un_objet: Array[String] = []
	if type_voulu == ActionsDeCombat.CAPACITE:
		for action in actions:
			if str(action["type"]) != ActionsDeCombat.OBJET or action["objet"] == null:
				continue
			var cap: FicheCapacite = action["capacite"]
			if cap != null:
				servies_par_un_objet.append(cap.nom)
	var gardees: Array = []
	for action in actions:
		if str(action["type"]) != type_voulu:
			continue
		if action["capacite"] == null:
			continue
		var capacite: FicheCapacite = action["capacite"]
		if servies_par_un_objet.has(capacite.nom):
			continue
		gardees.append(action)
	return gardees


## Le bouton n'a rien à recalculer : la liste des créatures à portée de l'arme est déjà remplie à chaque début de
## tour (voir _cibles_a_portee), et c'est cette même liste qui allume le rouge sur les cibles dans le dessin (voir
## _dessiner_la_carte). Il ne fait qu'ARMER le coup ; le clic qui suit porte.
##
## La touche R fait pivoter le mur d'un huitième de tour (le clic droit annule la sélection, voir
## `_annuler_la_selection`). Le mur est la seule forme dont l'orientation ne découle pas de la souris : pour toute
## autre forme, la touche R reste muette.
func _faire_pivoter_le_mur() -> void:
	if unite_active == null or pouvoir_choisi.is_empty():
		return
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or cap.forme_de_zone != GameConstants.FormeDeZone.WALL:
		return
	rotation_du_mur = (rotation_du_mur + 1) % ReglesTactiques.PAS_DES_HUIT_DIRECTIONS.size()
	# Au huitième clic il revient à zéro, donc à la direction du clic.
	if rotation_du_mur == 0:
		_dire(Traduction.texte("COMBAT_TACTIQUE_PIVOTER_LE_MUR_TEXT_MUR_REPREND"))
	else:
		_dire(Traduction.texte("COMBAT_TACTIQUE_PIVOTER_LE_MUR_TEXT_SINON") % rotation_du_mur)
	carte.queue_redraw()


## Le clic droit annule la sélection : il défait le dernier choix, le POUVOIR choisi ou le COUP armé par
## « Attaquer ».
##
## Rien à annuler, rien à dire : quand aucune sélection n'est active, le clic droit reste MUET.
##
## Elle revient à l'état « rien de choisi » : les cibles proposées redeviennent celles de l'ARME, la rotation du
## mur s'oublie, et le conseil dit par où continuer (voir _on_attaquer, _choisir_un_pouvoir, _depenser_l_action).
func _annuler_la_selection() -> void:
	# Elle ne vaut que pendant le tour d'un héros ou d'un allié invoqué que le joueur commande (celui-ci doit
	# pouvoir annuler son choix, sans quoi un clic de travers lui ferait perdre son tour) : la branche du clic droit
	# est posée AVANT la garde de tour de _unhandled_input — elle doit l'être, sinon la touche R serait rejetée
	# avec tout ce qui n'est pas une souris. Sans cette garde-ci, un clic droit pendant le tour d'un monstre
	# effacerait un `attaque_armee` résiduel et repeindrait les cibles de LA CRÉATURE ACTIVE (voir cibles_possibles).
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# Rien à annuler, rien à dire (voir la note du haut).
	if pouvoir_choisi.is_empty() and not attaque_armee:
		return
	pouvoir_choisi = {}
	attaque_armee = false
	rotation_du_mur = 0
	cibles_possibles = _cibles_a_portee(unite_active)
	carte.queue_redraw()
	label_aide.text = _le_conseil_du_tour()


## Le conseil du tour, dit d'après ce qui reste vraiment à faire : un conseil faux envoie le joueur cliquer là où
## rien ne se passera.
##
## Elle lit ce que l'écran sait déjà : `positions_atteignables` (la liste que le plateau a calculée, celle que le
## dessin lit pour le bleu) et `cibles_possibles` (le rouge). Elle ne recalcule rien.
func _le_conseil_du_tour() -> String:
	var peut_avancer := not positions_atteignables.is_empty()
	var peut_frapper := not cibles_possibles.is_empty()
	if peut_avancer and peut_frapper:
		return Traduction.texte("COMBAT_TACTIQUE_CONSEIL_DU_TOUR_TEXT")
	if peut_avancer:
		return Traduction.texte("COMBAT_TACTIQUE_CONSEIL_DU_TOUR_TEXT_PEUT_AVANCER")
	if peut_frapper:
		return Traduction.texte("COMBAT_TACTIQUE_CONSEIL_DU_TOUR_TEXT_PEUT_FRAPPER")
	return Traduction.texte("COMBAT_TACTIQUE_CONSEIL_DU_TOUR_TEXT_2")


## La direction à IMPOSER au mur, ou le vecteur ZÉRO quand on n'en impose aucune — la règle déduit alors du clic,
## comme toujours. C'est le SEUL endroit qui traduit un tour en direction, et l'aperçu comme la pose s'y tiennent.
func _direction_du_mur() -> Vector2i:
	if rotation_du_mur <= 0:
		return Vector2i.ZERO
	return ReglesTactiques.PAS_DES_HUIT_DIRECTIONS[
		rotation_du_mur % ReglesTactiques.PAS_DES_HUIT_DIRECTIONS.size()
	]


func _on_attaquer() -> void:
	# Un allié invoqué que le joueur commande a le droit d'attaquer, comme de lancer un pouvoir ou de se défendre.
	# Un monstre n'arrive jamais ici : la souris ne commande que ce que le joueur commande (voir le garde de
	# `_unhandled_input`).
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	var type_action: GameConstants.TypeAction = _type_action_du_coup_de_base(unite_active)
	if not _peut_payer_action(type_action):
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_CACHER_TEXT_TOUR_CI")
			% [_nom_colore(unite_active), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
		)
		return
	# Armer le coup efface le pouvoir choisi, et choisir un pouvoir désarme l'attaque (voir _choisir_un_pouvoir) :
	# les deux ne peuvent jamais être armés ensemble. L'aperçu de zone s'efface avec le pouvoir choisi, dont il se
	# déduit.
	pouvoir_choisi = {}
	rotation_du_mur = 0
	# Quand l'unité a une ATTAQUE DE BASE DE ZONE — le tir en cône des armes « pulse », dont le pouvoir est marqué
	# `basic_attack` —, « Attaquer » l'ARME comme une ZONE et non comme une créature : même chemin que les pouvoirs
	# de zone (aperçu de la forme, clic sur une case, cibles, dépense de l'action). Une créature qui déclare une
	# attaque de base frappe AVEC ELLE (voir FicheEntite.get_attaques_de_base). On prend l'entrée d'actions_possibles
	# qui PORTE L'OBJET quand il y en a une, c'est elle qui passe l'objet à la résolution. Sans attaque de base de
	# zone, le coup reste celui d'avant, sur une créature.
	var attaque_de_zone: Dictionary = _attaque_de_base_de_zone(unite_active)
	if not attaque_de_zone.is_empty():
		_choisir_un_pouvoir(attaque_de_zone)
		return
	attaque_armee = true
	cibles_possibles = _cibles_a_portee(unite_active)
	_dire(Traduction.texte("COMBAT_TACTIQUE_ATTAQUER_TEXT_PREPARE_FRAPPER") % _nom_colore(unite_active))
	carte.queue_redraw()


## L'attaque de base de ZONE de cette unité, prête à être CHOISIE — vide quand elle n'en a pas (cas ordinaire).
##
## Elle cherche dans `ActionsDeCombat.actions_possibles()`, la seule liste qui sache qu'un pouvoir peut être servi
## PAR UN OBJET (`objet` renseigné, voir get_utilisations_disponibles), que la résolution reçoit. Deux conditions :
## la capacité doit être UNE ATTAQUE DE BASE DE CETTE UNITÉ (voir FicheEntite.est_attaque_de_base), et sa forme
## doit être autre chose que SINGLE. Une entrée portant un objet est préférée à une attaque de base de la fiche.
func _attaque_de_base_de_zone(qui: FicheEntite) -> Dictionary:
	var repli: Dictionary = {}
	for action in ActionsDeCombat.actions_possibles(qui):
		var cap: FicheCapacite = action.get("capacite", null)
		if cap == null or cap.forme_de_zone == GameConstants.FormeDeZone.SINGLE:
			continue
		if not qui.est_attaque_de_base(cap):
			continue
		if action.get("objet", null) != null:
			return action
		if repli.is_empty():
			repli = action
	return repli


func _on_pouvoirs() -> void:
	# Le pouvoir est l'un des trois boutons d'un allié invoqué. Ne demande pas l'action standard : le menu peut
	# contenir un pouvoir mineur, gratuit ou de mouvement, encore payable après elle. C'est son entrée qui sera
	# grisée s'il n'est plus payable, et `_choisir_un_pouvoir` qui refusera de l'armer.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if _remplir_le_menu_des_pouvoirs().is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_POUVOIRS_TEXT") % _nom_colore(unite_active))
		return
	if menu_pouvoirs != null:
		menu_pouvoirs.position = (
			Vector2i(bouton_pouvoirs.global_position) + Vector2i(0, int(bouton_pouvoirs.size.y) + 4)
		)
		menu_pouvoirs.popup()


## Les compétences & aptitudes : le MÊME geste que « Sorts & Capacités » — la même fenêtre, le même choix, la même
## résolution — à une chose près, on demande les APTITUDES au lieu des CAPACITÉS. « Se cacher » n'est pas réécrit
## ici : l'entrée porte son type d'origine (CACHETTE) et le gestionnaire d'origine répond (voir
## `_on_pouvoir_selectionne`).
func _on_aptitudes() -> void:
	# Les compétences et aptitudes sont de la famille des pouvoirs : le bouton reste vivant pour un allié invoqué
	# commandé, comme pour un héros.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if _remplir_le_menu_des_aptitudes().is_empty():
		_dire(Traduction.texte("COMBAT_BTN_APTITUDES_TEXT") % _nom_colore(unite_active))
		return
	if menu_pouvoirs != null:
		menu_pouvoirs.position = (
			Vector2i(bouton_aptitudes.global_position) + Vector2i(0, int(bouton_aptitudes.size.y) + 4)
		)
		menu_pouvoirs.popup()


## Utiliser un objet : le même geste que « Pouvoirs », à une chose près, on demande les entrées OBJET au lieu des
## CAPACITÉS (voir `_remplir_le_menu_des_pouvoirs`). Le pouvoir choisi par ce chemin se résout comme les autres :
## le parchemin est CONSOMMÉ et voyage dans le pouvoir choisi (voir `objet_servi`), on ne consomme rien ici.
func _on_objet() -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if _remplir_le_menu_des_pouvoirs(ActionsDeCombat.OBJET).is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_OBJET_TEXT") % _nom_colore(unite_active))
		return
	if menu_pouvoirs != null:
		menu_pouvoirs.position = (
			Vector2i(bouton_objet.global_position) + Vector2i(0, int(bouton_objet.size.y) + 4)
		)
		menu_pouvoirs.popup()


## Ce que le joueur a désigné dans la liste : `id_pressed` rend l'INDEX qu'on a posé en la remplissant.
func _on_pouvoir_selectionne(index: int) -> void:
	if index < 0 or index >= entrees_du_menu.size():
		return
	var action: Dictionary = entrees_du_menu[index]
	# Une aptitude n'est pas un pouvoir à lancer : elle a son propre menu, et ce qui la met en œuvre est le
	# GESTIONNAIRE DE L'ÉCRAN pour le type d'ordre que son patron produit (voir `PatronsDeCapacite`). Le plateau
	# joue tout de suite et paie l'action ; le couloir, lui, enregistre un ordre. Si le patron n'est pas écrit, on
	# le dit : un clic qui ne produit rien se lit comme un jeu bloqué.
	if str(action["type"]) == ActionsDeCombat.APTITUDES:
		var aptitude: FicheCapacite = action["capacite"]
		if PatronsDeCapacite.type_d_ordre(aptitude) == ActionsDeCombat.CACHETTE:
			_on_cacher(ActionsDeCombat.type_action_de_l_entree(action))
			return
		_dire(
			Traduction.texte("COMBAT_APTITUDE_SELECTIONNEE_TEXT_RESTE_EFFET")
			% (aptitude.nom if aptitude != null else Traduction.texte("COMBAT_TACTIQUE_POUVOIR_SELECTIONNE_TEXT_APTITUDE"))
		)
		return
	_choisir_un_pouvoir(action)


## Choisir un pouvoir, c'est choisir ce qu'on fait de son tour : l'écran montre les créatures que ce pouvoir peut
## prendre (en rouge, comme pour une attaque) et le conseil dit quoi cliquer. Le déplacement reste disponible : la
## case bleue n'est pas l'action du tour.
func _choisir_un_pouvoir(action: Dictionary) -> void:
	# Armer un pouvoir n'est pas réservé aux héros : c'est le chemin de tout ce que le joueur COMMANDE — un héros,
	# et un allié invoqué quand la constante le lui donne.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	var cap: FicheCapacite = action["capacite"]
	if cap == null:
		return
	# Le type d'action de la capacité décide si elle s'arme : un pouvoir mineur, gratuit ou de mouvement reste
	# armable même après l'action standard ; un pouvoir dont la réserve est épuisée ne s'arme pas, et le refus se
	# dit (un clic qui ne produit rien se lit comme un jeu bloqué).
	var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(action)
	if not _peut_payer_action(type_action):
		_dire(
			Traduction.texte("COMBAT_APTITUDE_SELECTIONNEE_TEXT_TOUR_CI")
			% [
				_nom_colore(unite_active),
				ActionsDeCombat.nom_du_type_action(type_action).to_lower(),
				cap.nom
			]
		)
		return
	pouvoir_choisi = action
	carte.queue_redraw()
	# Un pouvoir de zone se pose sur une CASE (voir _poser_la_zone) : l'écran ne surligne aucune créature, ses
	# cibles dépendant de l'endroit visé. L'invocation aussi : c'est la case VIDE de la naissance qu'on vise, jamais
	# une case occupée (voir `_le_pouvoir_se_vise_sur_une_case`).
	if _le_pouvoir_se_vise_sur_une_case(cap):
		cibles_possibles = [] as Array[FicheEntite]
		attaque_armee = false
		if _la_capacite_invoque(cap) and not _le_pouvoir_vise_une_zone(cap):
			label_aide.text = (
				Traduction.texte("COMBAT_TACTIQUE_POUVOIR_TEXT_2")
				% [cap.nom, _portee_de_visee_d_une_zone(cap)]
			)
			return
		# Le mur se pivote à la touche R, le clic droit annulant la sélection (voir _annuler_la_selection) : le mur
		# est la seule forme dont l'orientation ne suit pas la souris. Les autres zones gardent leur phrase courte.
		if cap.forme_de_zone == GameConstants.FormeDeZone.WALL:
			label_aide.text = (
				Traduction.texte("COMBAT_TACTIQUE_POUVOIR_TEXT_3")
				% [cap.nom, _portee_d_un_pouvoir(cap)]
			)
		else:
			label_aide.text = (
				Traduction.texte("COMBAT_TACTIQUE_POUVOIR_TEXT_4")
				% [cap.nom, _portee_d_un_pouvoir(cap)]
			)
		return
	cibles_possibles = _cibles_du_pouvoir(cap)
	if cibles_possibles.is_empty():
		label_aide.text = (
			Traduction.texte("COMBAT_TACTIQUE_POUVOIR_TEXT_RIEN_PORTEE") % cap.nom
		)
	else:
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_POUVOIR_TEXT_SINON") % cap.nom


## Lancer le pouvoir choisi sur cette créature. La RÈGLE est entièrement dans la couche partagée (coût,
## résistances, jet de touche, effets, état) : l'écran ne fait que RACONTER ce qu'elle rend et retirer du plateau
## ce qui tombe.
func _lancer_le_pouvoir(vise: FicheEntite) -> void:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return
	# Un pouvoir de camp prend tout le camp, pas seulement la créature cliquée (voir
	# ActionsDeCombat.la_cible_prend_tout_le_camp) : un sort qui prend « tous les ennemis » les prend tous, et le
	# clic dit seulement OÙ il tombe.
	var sur: Array[FicheEntite] = []
	# RÈGLE DE PAQUET : une MALÉDICTION ou un ÉTAT ne prend qu'UN paquet, même quand la fiche dit
	# « tous les ennemis » ; le clic désigne le paquet visé, et lui seul.
	var famille := ReglesArmee.famille_de_la_capacite(cap) if _mode_armee else ReglesArmee.FamilleDeCapacite.AUTRE
	var un_seul_paquet := famille == ReglesArmee.FamilleDeCapacite.CURSE \
		or famille == ReglesArmee.FamilleDeCapacite.STATUT
	if ActionsDeCombat.la_cible_prend_tout_le_camp(cap.cible) and not (_mode_armee and un_seul_paquet):
		sur = _cibles_du_pouvoir(cap)
	if sur.is_empty():
		sur.append(vise)
	_lancer_sur(sur)


## Lancer le pouvoir choisi sur ces créatures-là, et sur elles seules : une créature cliquée et une zone passent
## par ici, c'est la même chose au nombre près. `cases` est optionnel et arrive en dernier : une ZONE le passe (la
## forme qu'elle a réellement couverte, dont se déduit la taille d'un impact global).
##
## Rend VRAI quand l'action a été dépensée : `_depenser_l_action` vide `pouvoir_choisi`, si bien que
## `pouvoir_choisi.is_empty()` ne distingue pas un lancement d'un refus. La question « ai-je agi ? » a sa réponse
## ici.
func _lancer_sur(
	prises: Array[FicheEntite],
	cases: Array[Vector2i] = [],
	depenser: bool = true
) -> bool:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return false
	# Un pouvoir ne part pas si son type d'action n'est plus payable : rien n'est dépensé, la sélection reste
	# ouverte, et le refus s'explique. La souris arme déjà par `_choisir_un_pouvoir` ; ce garde couvre le lancement
	# direct (IA, salve, appel programmé).
	var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(pouvoir_choisi)
	if depenser and not _peut_payer_action(type_action):
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_TOUR_CI")
			% [
				_nom_colore(unite_active),
				ActionsDeCombat.nom_du_type_action(type_action).to_lower(),
				cap.nom
			]
		)
		pouvoir_choisi = {}
		cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_3")
		return false
	var objet: FicheItem = pouvoir_choisi.get("objet", null)
	# RÈGLES DE PAQUET (mode TACTIQUE) : les capacités de dégâts, malédiction ou état passent par
	# le paquet entier (plusieurs lancers, seuil de 25 %, zone réduite…) ; un RENFORT ne vise que
	# son lanceur. Les autres familles (soin, invocation…) gardent leur chemin d'origine.
	if _mode_armee:
		var famille := ReglesArmee.famille_de_la_capacite(cap)
		if famille == ReglesArmee.FamilleDeCapacite.BOOST:
			var pour_soi: Array[FicheEntite] = [unite_active] as Array[FicheEntite]
			prises = pour_soi
		elif _est_une_capacite_de_paquet(cap):
			return _lancer_en_groupe(cap, prises, cases, depenser, type_action, objet)
	# Qui était vivant AVANT l'action : le corps reste sur sa case et un pouvoir peut le viser, donc une cible peut
	# être morte avant même que le pouvoir parte. On note l'état d'avant pour ne parler que de ceux qui viennent de
	# tomber.
	var vivaient_avant := {}
	for prise in prises:
		if prise != null and prise.est_vivant():
			vivaient_avant[prise] = true
	var rapport := ActionsDeCombat.lancer_une_capacite(regles, unite_active, cap, prises, 0, objet, equipe)

	if not bool(rapport["valide"]):
		# Un refus doit s'expliquer : on le dit, on oublie le pouvoir choisi, et le joueur GARDE son tour — il n'a
		# rien dépensé.
		_dire(Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_PEUT_LANCER") % [
			_nom_colore(unite_active), JournalDeCombat.nom_de_capacite(cap.nom), str(rapport["raison"])
		])
		pouvoir_choisi = {}
		cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_3")
		return false

	# Les effets se posent ici, et nulle part ailleurs : seul endroit qui en décide — un impact par créature touchée
	# (le défaut), ou un seul sur la zone si la fiche le demande (voir `_poser_les_effets`, qui porte la règle).
	# Après le garde, jamais avant : un pouvoir refusé ne paie rien et ne joue donc rien. La zone passe ses CASES
	# (`cases`), dont se déduit la taille d'un impact global.
	# Le lanceur et ses prises s'animent aussi, avec `vivaient_avant` noté avant le pouvoir : un pouvoir qui RELÈVE
	# un mort lui rend la vie, lui jouer une mort serait un mensonge.
	_animer(unite_active, &"cast")
	for prise in prises:
		if prise == null:
			continue
		if prise.est_vivant():
			_animer(prise, &"hurt")
		elif vivaient_avant.has(prise):
			_animer(prise, &"die")
	# LE SON DE L'EFFET, CALÉ SUR L'IMPACT : il ne part pas maintenant mais au moment où l'impact se pose (à
	# l'arrivée du projectile, ou tout de suite s'il n'y en a pas — voir `EffetsVisuels.lancer`), et SEULEMENT si
	# le sort a porté (voir `ActionsDeCombat.le_sort_a_porte`) : un sort raté ou résisté par tout le monde ne sonne
	# pas son effet. C'est `Son` qui choisit entre le `son_effet` de la fiche et le générique selon la nature.
	_poser_les_effets(cap, prises, cases, unite_active,
		(func() -> void: Son.jouer_le_son_d_effet(cap)) if ActionsDeCombat.le_sort_a_porte(rapport) else Callable())

	# Les invocations naissent après les effets (effet `INVOCATION` et son dictionnaire « formule → fiche »). Sur la
	# grille, aucune condition de terrain : `faire_naitre_pres_de` cherche une case libre à 2 ou 3 cases de
	# l'invocateur, pour un monstre COMME pour un héros.
	for element in cap.effets:
		var invocation: EffetCapacite = element
		if invocation == null or invocation.type != GameConstants.Effect.INVOCATION:
			continue
		# La capacité part avec l'appel : c'est elle qui porte la PORTÉE de l'invocation, et les cases visées sont
		# celles du pouvoir qu'on vient de lancer.
		for phrase in IaSpecifiques.resoudre_une_invocation(self, unite_active, invocation, cap, cases):
			_dire(phrase)
	carte.queue_redraw()

	# Le jet n'est pas écrit à part : il rejoint la PARENTHÈSE de la ligne du pouvoir, fusionné avec la phrase de son
	# coup par `JournalDeCombat.detail_du_coup_de_pouvoir`, appelé par `bilans_du_rapport` (voir
	# `_les_bilans_du_rapport`, qui lui descend le seuil du classeur et la valeur d'attaque). Les deux écrans disent
	# ainsi le même coup ; le mot « toucher auto » s'y ajoute pour un pouvoir qui n'a tiré aucun dé.

	# La ligne du pouvoir est celle du journal partagé (voir JournalDeCombat.ligne_de_capacite) : les deux noms
	# colorés, le nom du sort dans sa couleur, « sur … », puis les bilans après la flèche.
	#
	# On ne lui passe que ce qu'il est seul à savoir : la fonction qui colore un nom (`_nom_colore`), le VERBE (un
	# héros utilise, une créature lance — c'est `_est_un_heros` qui le dit) et les prises, qui nomment la victime.
	_dire(JournalDeCombat.ligne_de_capacite(
		unite_active,
		cap,
		JournalDeCombat.bilans_de_capacite(_les_bilans_du_rapport(rapport, cap)),
		JournalDeCombat.verbe_de_capacite(_est_un_heros(unite_active)),
		prises,
		_nom_colore
	))

	# La sauvegarde de l'effet secondaire est elle aussi écrite par le journal, à l'intérieur de la parenthèse du
	# pouvoir juste après les dégâts (voir JournalDeCombat.detail_de_l_effet_secondaire, appelé par
	# `bilans_du_rapport`), avec un vrai jet (`ReglesD100.details_effet_secondaire`).
	#
	# L'écran ne juge toujours rien : la couche a résolu ce jet une fois et l'a mis dans le rapport
	# (`detail["effet_secondaire"]`), le journal le recopie — relancer le dé ici donnerait à la cible une seconde
	# chance de résister.

	# Chaque créature qui tombe change de visage, et on le dit pour chacune : le bilan du journal dit « (mort) »,
	# c'est le plateau qui change ensuite — l'image se grise, et le corps RESTE sur sa case (voir
	# `_laisser_le_corps`). Seulement celles qui viennent de tomber (voir `vivaient_avant`).
	for prise in prises:
		if prise == null:
			continue
		if not prise.est_vivant() and vivaient_avant.has(prise):
			_dire(Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_EFFONDRE") % _nom_colore(prise))
			_laisser_le_corps(prise)
		elif prise.est_vivant() and not vivaient_avant.has(prise):
			# Un corps relevé reprend son image, le pendant de `_laisser_le_corps`. La phrase est celle du camp
			# (« revient à lui ! », voir LancementsDeCamp.lancer) ; la condition est celle des chutes à l'envers, ce
			# qui n'est pas dans `vivaient_avant` et vit maintenant est un corps qui vient de se relever.
			_dire(Traduction.texte("LANCEMENT_CAMP_LANCER_TEXT_VIVANT") % _nom_colore(prise))
			_reprendre_le_corps(prise)
	_rafraichir_les_etiquettes()
	if depenser:
		_depenser_l_action(type_action)
	_verifier_la_fin()
	return true


## Une capacité soumise aux règles de PAQUET du mode armée : dégâts (cible unique ou zone),
## malédiction ou état. Les autres (soin, invocation, délivrance…) gardent le chemin ordinaire.
func _est_une_capacite_de_paquet(cap: FicheCapacite) -> bool:
	var famille := ReglesArmee.famille_de_la_capacite(cap)
	return famille == ReglesArmee.FamilleDeCapacite.DEGATS_CIBLE_UNIQUE \
		or famille == ReglesArmee.FamilleDeCapacite.DEGATS_ZONE \
		or famille == ReglesArmee.FamilleDeCapacite.CURSE \
		or famille == ReglesArmee.FamilleDeCapacite.STATUT


## Les membres vivants du paquet de ce combattant (ou lui seul s'il n'est pas groupé).
func _membres_vivants_de_l_unite(combattant: FicheEntite) -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	if combattant == null or not combattant.est_vivant():
		return liste
	var unite := _unite_de(combattant)
	if unite != null:
		return unite.get_vivants()
	liste.append(combattant)
	return liste


## Répartit les dégâts d'une capacité sur le paquet visé : c'est la MÊME porte que les attaques
## de groupe (voir `_repartir_les_degats_sur_l_unite`), et le cumul de l'essai garde le total et les
## pertes pour la ligne de journal du paquet. Rend les dégâts appliqués (pour `ResultatEffets`).
func _repartir_degats_du_paquet(
		unite_cible: UniteGroupee, cible_entite: FicheEntite, degats: int, cumul: Dictionary
) -> int:
	var unite_locale := _unite_de(cible_entite)
	if unite_locale != unite_cible:
		unite_locale = null
	var pertes := _repartir_les_degats_sur_l_unite(unite_locale, cible_entite, degats)
	cumul["degats"] = int(cumul.get("degats", 0)) + degats
	cumul["pertes"] = int(cumul.get("pertes", 0)) + pertes
	return degats


## Blesse UN membre précis d'un paquet (zone de dégâts : chaque créature encaisse sa part).
## Si c'était le pion posé, le relais ou le corps grisé suivent les portes ordinaires ; un membre en
## réserve meurt sans cadavre. Rend le nombre de pertes (0 ou 1).
func _blesser_un_membre_du_paquet(membre: FicheEntite, degats: int) -> int:
	if membre == null or not membre.est_vivant() or degats <= 0:
		return 0
	var etait_pose := plateau.est_posee(membre)
	membre.subir_degats(degats)
	if membre.est_vivant():
		return 0
	if etait_pose and not _remplacer_le_membre_tombe(membre):
		_laisser_le_corps(membre)
	return 1


## Une capacité lancée par un PAQUET (mode TACTIQUE) : la règle de famille décide du nombre de
## lancers, de la cible et des sauvegardes, et le coût n'est payé qu'UNE fois pour tout le paquet.
##
##   • A — dégâts sur cible unique : chaque vivant lance (jet d'attaque et dégâts à lui), les dégâts
##     se répartissent sur le paquet visé comme une attaque de groupe ;
##   • B — dégâts de zone : zone réduite de moitié (voir `_taille_de_zone` et `_largeur_de_zone`), dégâts standards, X lancers
##     pour X lanceurs, UN SEUL jet de sauvegarde par créature affectée (tous les lancers partagent
##     le résultat de ce jet) et au plus X × Y' créatures affectées (Y' = surface en cases de la
##     zone réduite) ;
##   • D/E — malédiction ou état : un seul paquet, au moins 25 % de ses effectifs en lanceurs ET en
##     sauvegardes ratées ; quand le seuil est atteint, tout le paquet est affecté.
func _lancer_en_groupe(
	cap: FicheCapacite, prises: Array[FicheEntite], cases: Array[Vector2i],
	depenser: bool, type_action: GameConstants.TypeAction, objet: FicheItem
) -> bool:
	if cap == null or unite_active == null or regles == null:
		return false
	var famille := ReglesArmee.famille_de_la_capacite(cap)
	var cibles0: Array[FicheEntite] = []
	for prise in prises:
		if prise != null and not cibles0.has(prise):
			cibles0.append(prise)
	if cibles0.is_empty():
		return false
	var paiement := ActionsDeCombat.payer_le_cout_de_la_capacite(unite_active, cap, 0, objet)
	if not bool(paiement.get("ok", false)):
		_dire(Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_PEUT_LANCER") % [
			_nom_colore(unite_active), JournalDeCombat.nom_de_capacite(cap.nom), str(paiement.get("raison", ""))
		])
		pouvoir_choisi = {}
		cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_3")
		return false
	var niveau_paye := int(paiement.get("niveau_slot", 0))
	var lanceurs := _membres_vivants_de_l_unite(unite_active)
	if lanceurs.is_empty():
		lanceurs = [unite_active] as Array[FicheEntite]
	# LE NOMBRE DE LANCERS EST CELUI DES LANCEURS DU PAQUET au moment du lancer : même si la zone
	# achève toutes ses cibles avant le dernier lanceur, le paquet a bien lancé X fois (le journal ne
	# doit pas annoncer « 7 lancers » pour un paquet de 9 mages).
	var nombre_de_lancers := 0
	for lanceur_compte in lanceurs:
		if lanceur_compte != null and lanceur_compte.est_vivant():
			nombre_de_lancers += 1
	if nombre_de_lancers <= 0:
		nombre_de_lancers = 1
	var verbe := JournalDeCombat.verbe_de_capacite(_est_un_heros(unite_active))
	var nom_lanceur := _nom_colore_du_pion(unite_active)

	# LE SORT A-T-IL PORTÉ ? Le paquet n'a son son d'effet qu'à cette condition, et il ne sonne qu'à l'impact (voir
	# la pose des animations en fin de fonction). Les branches ci-dessous le lèvent quand une résolution a produit
	# quelque chose (`a_porte[0]`, une case pour que les lambdas le lisent).
	var a_porte := [false]

	if famille == ReglesArmee.FamilleDeCapacite.DEGATS_CIBLE_UNIQUE:
		var cible0 := cibles0[0]
		var unite_cible := _unite_de(cible0)
		var cumul := {"degats": 0, "pertes": 0}
		var repartiteur := func(cible_entite: FicheEntite, degats: int) -> int:
			return _repartir_degats_du_paquet(unite_cible, cible_entite, degats, cumul)
		var contexte := {
			"payer_le_cout": false,
			"niveau_slot_paye": niveau_paye,
			"repartiteur_degats": repartiteur,
		}
		for lanceur in lanceurs:
			if lanceur == null or not lanceur.est_vivant():
				continue
			var cible_active := _actif_de_l_unite_ou_repli(unite_cible, cible0)
			if cible_active == null or not cible_active.est_vivant():
				break
			var rapport := ActionsDeCombat.lancer_une_capacite(
				regles, lanceur, cap, [cible_active] as Array[FicheEntite], niveau_paye, null, equipe, contexte
			)
			if not bool(rapport.get("valide", false)):
				break
		if int(cumul["degats"]) > 0:
			a_porte[0] = true
		_dire(JournalDeCombat.ligne_capacite_de_paquet(
			nom_lanceur, cap.nom, _nom_colore_du_pion(cible0), verbe,
			JournalDeCombat.bilan_du_groupe(int(cumul["degats"]), int(cumul["pertes"])),
			nombre_de_lancers, _l_unite_est_encore_debout(unite_cible, cible0)
		))

	elif famille == ReglesArmee.FamilleDeCapacite.DEGATS_ZONE:
		var juge := ReglesArmee.effet_juge(cap)
		var effet_avec_sauvegarde := juge != null
		var sauvegarde_annule := juge != null \
			and juge.si_reussite == GameConstants.EffetSauvegarde.ANNULE
		var sauvegarde_demi := juge != null \
			and juge.si_reussite == GameConstants.EffetSauvegarde.DEMI_DEGATS
		# LE PLAFOND DE LA ZONE (ratio attaquant / défenseur) : X lanceurs × Y' CASES de la surface
		# effective de la zone (la forme RÉDUITE réellement couverte, pas son rayon) de créatures
		# affectées au TOTAL, tous paquets confondus. Il est réparti proportionnellement entre les
		# paquets cibles ; chaque paquet non vide reçoit au moins une créature quand le plafond le permet.
		var plafond_zone := ReglesArmee.creatures_maximales_affectees(
			nombre_de_lancers, _surface_de_la_zone(cap, cases))
		var tailles_des_paquets: Array[int] = []
		for cible_pour_taille in cibles0:
			var unite_pour_taille := _unite_de(cible_pour_taille)
			if unite_pour_taille != null:
				tailles_des_paquets.append(unite_pour_taille.get_vivants().size())
			elif cible_pour_taille != null and cible_pour_taille.est_vivant():
				tailles_des_paquets.append(1)
			else:
				tailles_des_paquets.append(0)
		var repartition := ReglesArmee.repartir_les_creatures_affectees(
			tailles_des_paquets, plafond_zone)
		for index_cible in range(cibles0.size()):
			var cible0: FicheEntite = cibles0[index_cible]
			var unite_cible := _unite_de(cible0)
			var membres_cibles: Array[FicheEntite] = []
			if unite_cible != null:
				membres_cibles = unite_cible.get_vivants()
			elif cible0 != null and cible0.est_vivant():
				membres_cibles.append(cible0)
			if membres_cibles.is_empty():
				continue
			var nb_affectees := 0
			if index_cible < repartition.size():
				nb_affectees = clampi(repartition[index_cible], 0, membres_cibles.size())
			if nb_affectees <= 0:
				continue
			var affectes: Array[FicheEntite] = []
			for i in range(nb_affectees):
				affectes.append(membres_cibles[i])
			# UN SEUL jet de sauvegarde par créature AFFECTÉE, quel que soit le nombre de lancers.
			var sauvegardes: Dictionary = {}
			var sauvegardes_reussies := 0
			for membre in affectes:
				var reussi := false
				if effet_avec_sauvegarde:
					reussi = ReglesArmee.jet_de_sauvegarde_contre_capacite(
						regles, membre, cap, unite_active)
				sauvegardes[membre] = reussi
				if reussi:
					sauvegardes_reussies += 1
			var jets_de_sauvegarde := affectes.size() if effet_avec_sauvegarde else 0
			var degats_totaux := 0
			var pertes := 0
			for lanceur in lanceurs:
				if lanceur == null or not lanceur.est_vivant():
					continue
				var vivants: Array[FicheEntite] = []
				for membre in affectes:
					if membre != null and membre.est_vivant():
						vivants.append(membre)
				if vivants.is_empty():
					break
				# Le représentant porte le jet de dégâts du lancer : on préfère un membre qui a RATÉ sa
				# sauvegarde, pour mesurer les dégâts ENTIERS (les autres reçoivent moitié ou entier).
				var representant: FicheEntite = vivants[0]
				for candidat in vivants:
					if not bool(sauvegardes.get(candidat, false)):
						representant = candidat
						break
				var a_rate := not bool(sauvegardes.get(representant, false))
				var capture := {"degats": 0}
				var capteur := func(_cible: FicheEntite, degats: int) -> int:
					capture["degats"] = int(capture["degats"]) + degats
					return 0
				# La VALEUR TIRÉE de chaque effet de dégâts sur les PV : un seul tirage par lancer,
				# partagé par les créatures affectées du paquet, chacune avec SA sauvegarde. On la relit
				# par la règle unique (`ApplicationEffets.degats_finaux_sur_les_pv`) : moitié, bonus du
				# lanceur et résistance restent dans le même ordre que dans un combat normal.
				var valeurs_des_effets := {"entrees": []}
				var capteur_valeurs := func(effet_du_lancer: EffetCapacite, valeur: int) -> void:
					if effet_du_lancer != null and effet_du_lancer.type == GameConstants.Effect.DAMAGE \
							and effet_du_lancer.cible_stat == GameConstants.EffectTarget.HP:
						valeurs_des_effets["entrees"].append(
							{"effet": effet_du_lancer, "valeur": valeur})
				var contexte := {
					"payer_le_cout": false,
					"niveau_slot_paye": niveau_paye,
					"sauvegarde_imposee": 0 if a_rate else 1,
					"repartiteur_degats": capteur,
					"sur_valeur_effet": capteur_valeurs,
				}
				var rapport := ActionsDeCombat.lancer_une_capacite(
					regles, lanceur, cap, [representant] as Array[FicheEntite], niveau_paye, null, equipe, contexte
				)
				if not bool(rapport.get("valide", false)):
					break
				var degats_du_lancer := int(capture["degats"])
				var entrees: Array = valeurs_des_effets.get("entrees", [])
				for membre in vivants:
					if membre == null or not membre.est_vivant():
						continue
					var sauvegarde_reussie := bool(sauvegardes.get(membre, false))
					var degats_membre := 0
					if not entrees.is_empty():
						if not (sauvegarde_reussie and sauvegarde_annule):
							var demi_membre := sauvegarde_reussie and sauvegarde_demi
							for entree in entrees:
								var effet_capture: EffetCapacite = entree.get("effet")
								if effet_capture == null:
									continue
								var defenses := ApplicationEffets.degats_finaux_sur_les_pv(
									effet_capture, membre, regles, lanceur, cap,
									int(entree.get("valeur", 0)), demi_membre)
								degats_membre += int(defenses.get("degats", 0))
					else:
						# Repli pour ce qui n'est pas un DAMAGE sur les PV (arme, réserve) : la même
						# règle de sauvegarde que le chemin d'origine.
						if sauvegarde_reussie and sauvegarde_annule:
							degats_membre = 0
						elif a_rate and sauvegarde_reussie and sauvegarde_demi:
							degats_membre = int(float(degats_du_lancer) / 2.0)
						else:
							degats_membre = degats_du_lancer
					if degats_membre <= 0:
						continue
					degats_totaux += degats_membre
					pertes += _blesser_un_membre_du_paquet(membre, degats_membre)
			if degats_totaux > 0:
				a_porte[0] = true
			var detail := JournalDeCombat.bilan_du_groupe(degats_totaux, pertes)
			detail += JournalDeCombat.mention_des_sauvegardes_et_des_affectees(
				sauvegardes_reussies, jets_de_sauvegarde, affectes.size())
			_dire(JournalDeCombat.ligne_capacite_de_paquet(
				nom_lanceur, cap.nom, _nom_colore_du_pion(cible0), verbe, detail, nombre_de_lancers,
				_l_unite_est_encore_debout(unite_cible, cible0)
			))

	elif famille == ReglesArmee.FamilleDeCapacite.CURSE \
			or famille == ReglesArmee.FamilleDeCapacite.STATUT:
		var cible0 := cibles0[0]
		var unite_cible := _unite_de(cible0)
		var membres_cibles: Array[FicheEntite] = []
		if unite_cible != null:
			membres_cibles = unite_cible.get_vivants()
		elif cible0 != null and cible0.est_vivant():
			membres_cibles.append(cible0)
		var nb_cibles := membres_cibles.size()
		var nb_lanceurs := lanceurs.size()
		var seuil := ReglesArmee.seuil_du_paquet(nb_cibles)
		var jets := 0
		var echecs := 0
		if nb_cibles > 0 and ReglesArmee.paquet_assez_nombreux(nb_lanceurs, nb_cibles):
			for lanceur in lanceurs:
				if lanceur == null or not lanceur.est_vivant():
					continue
				var cible_active := _actif_de_l_unite_ou_repli(unite_cible, cible0)
				if cible_active == null or not cible_active.est_vivant():
					break
				jets += 1
				if not ReglesArmee.jet_de_sauvegarde_contre_capacite(regles, cible_active, cap, lanceur):
					echecs += 1
		var paquet_affecte := nb_cibles > 0 and nb_lanceurs >= seuil and echecs >= seuil
		var detail := ""
		if paquet_affecte:
			for membre in membres_cibles:
				if membre == null or not membre.est_vivant():
					continue
				var contexte := {
					"payer_le_cout": false,
					"niveau_slot_paye": niveau_paye,
					"ignorer_sauvegardes": true,
				}
				var rapport := ActionsDeCombat.lancer_une_capacite(
					regles, unite_active, cap, [membre] as Array[FicheEntite], niveau_paye, null, equipe, contexte
				)
				if ActionsDeCombat.le_sort_a_porte(rapport):
					a_porte[0] = true
			detail = Traduction.texte_formate(
				"COMBAT_TACTIQUE_EN_GROUPE_TEXT_ECHEC_SAUVEGARDE", [echecs, jets]
			)
		elif nb_lanceurs < seuil:
			detail = Traduction.texte_formate(
				"COMBAT_TACTIQUE_EN_GROUPE_TEXT_4", [nb_lanceurs, seuil]
			)
		else:
			detail = Traduction.texte_formate(
				"COMBAT_TACTIQUE_EN_GROUPE_TEXT_5", [echecs, seuil]
			)
		var reussites_statut := maxi(0, jets - echecs)
		var affectees_statut := membres_cibles.size() if paquet_affecte else 0
		detail += JournalDeCombat.mention_des_sauvegardes_et_des_affectees(
			reussites_statut, jets, affectees_statut)
		_dire(JournalDeCombat.ligne_capacite_de_paquet(
			nom_lanceur, cap.nom, _nom_colore_du_pion(cible0), verbe, detail, nb_lanceurs,
			_l_unite_est_encore_debout(unite_cible, cible0)
		))

	# LES ANIMATIONS DU PAQUET, APRÈS la résolution (comme `_lancer_sur`) : le lanceur et ses prises s'animent, le
	# projectile et l'impact se posent, et le son d'effet est calé sur l'impact — seulement si le sort a porté.
	_animer(unite_active, &"cast")
	for prise in cibles0:
		_animer(prise, &"hurt")
	_poser_les_effets(cap, cibles0, cases, unite_active,
		(func() -> void: Son.jouer_le_son_d_effet(cap)) if a_porte[0] else Callable())

	_rafraichir_les_etiquettes()
	_rafraichir_l_entete_du_tour()
	carte.queue_redraw()
	if depenser:
		_depenser_l_action(type_action)
	_verifier_la_fin()
	return true


## Le seuil de touche que le classeur demande : le « DD » du d100, écrit à côté de la valeur d'attaque.
##
## Il n'est pas calculé ici : `parametres_de(cap)` rend ce que le classeur a écrit (la colonne du seuil de touche du
## pouvoir). Vide pour tout autre système et pour un pouvoir sans colonnes : le d20 écrit sa défense dans la ligne
## du jet (« CA 14 ») et n'a pas de seuil à côté.
func _seuil_de_touche(cap: FicheCapacite) -> String:
	if cap == null or not (regles is ReglesD100):
		return ""
	var params: ParametresD100 = (regles as ReglesD100).parametres_de(cap)
	if params == null:
		return ""
	return params.seuil_touche


## Ce pouvoir se pose-t-il sur une CASE ? Oui quand il déclare une FORME et qu'elle a une TAILLE (les formes vivent
## dans GameConstants.FormeDeZone). Un SINGLE, ou une taille de 0, veut dire « une créature, celle qu'on clique ».
func _le_pouvoir_vise_une_zone(cap: FicheCapacite) -> bool:
	if cap == null or cap.taille_de_zone <= 0:
		return false
	return cap.forme_de_zone != GameConstants.FormeDeZone.SINGLE


## Cette capacité invoque-t-elle ? Oui dès qu'un de ses effets est une INVOCATION : c'est ce qu'il faut pour viser
## la CASE où la créature naîtra, comme on vise une zone.
func _la_capacite_invoque(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	for element in cap.effets:
		var effet: EffetCapacite = element
		if effet != null and effet.type == GameConstants.Effect.INVOCATION:
			return true
	return false


## Ce pouvoir se vise-t-il sur une CASE ? La question que pose le clic du joueur réunit deux familles : les ZONES
## (une forme et une taille, voir `_le_pouvoir_vise_une_zone`) et les INVOCATIONS (une case vide où faire naître
## quelqu'un).
##
## Elle est séparée de `_le_pouvoir_vise_une_zone` à dessein : celle-là dit « ce pouvoir a une FORME qui TOUCHE »,
## et c'est elle que l'IA interroge pour poser son sort (voir `_placement_de_zone`). Une invocation ne touche
## personne : la règle des zones cherche à COUVRIR des ennemis et REFUSE une zone qui ne prend personne.
func _le_pouvoir_se_vise_sur_une_case(cap: FicheCapacite) -> bool:
	return _le_pouvoir_vise_une_zone(cap) or _la_capacite_invoque(cap)


## Les cases de la zone visée, telles qu'elles s'afficheraient maintenant. Rend une liste VIDE quand rien n'est visé
## — pas de pouvoir de zone choisi, ou pas de case survolée.
##
## La forme est demandée à la règle, celle-là même que _poser_la_zone utilise (ReglesTactiques.cases_d_une_forme,
## écrite une fois pour tous les écrans) : l'aperçu et le coup sont le même calcul et ne peuvent pas diverger.
func _la_forme_visee() -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if unite_active == null or not plateau.est_dans_la_carte(case_survolee):
		return cases
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if not _le_pouvoir_se_vise_sur_une_case(cap):
		return cases
	var mienne := plateau.origine_de(unite_active)
	# La VISÉE d'une zone, pas la portée de l'action (voir `_portee_de_visee_d_une_zone`) : une forme directionnelle
	# se vise à deux cases même quand sa fiche dit 0, sinon on ne pourrait lui donner aucune direction.
	if plateau.distance(mienne, case_survolee) > _portee_de_visee_d_une_zone(cap):
		return cases
	for cellule in ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, _taille_de_zone(cap), case_survolee, mienne, _direction_du_mur(), plateau, _largeur_de_zone(cap)
	):
		# La règle rend la forme ENTIÈRE, même ce qui déborde : c'est l'écran, qui connaît la carte, qui garde ce qui
		# s'y trouve — le même partage que _poser_la_zone.
		if plateau.est_dans_la_carte(cellule):
			cases.append(cellule)
	return cases


## Poser la zone d'un pouvoir sur une case : les cases sont calculées par les règles
## (ReglesTactiques.cases_d_une_forme), l'écran garde celles qui tiennent sur le plateau, et le pouvoir prend les
## créatures qui s'y trouvent — celles que son ciblage accepte.
##
## Une zone qui ne prend personne n'est pas lancée : le joueur garde son tour ET son coût, et l'écran le dit — comme
## pour une créature hors d'atteinte, un pouvoir refusé ne doit jamais rien coûter.
func _poser_la_zone(origine: Vector2i, depenser: bool = true) -> bool:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return false
	var portee := _portee_de_visee_d_une_zone(cap)
	var mienne := plateau.origine_de(unite_active)
	var ecart := plateau.distance(mienne, origine)
	if ecart > portee:
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_ZONE_TEXT_CASE_PORTE")
			% [ecart, JournalDeCombat.nom_de_capacite(cap.nom), portee]
		)
		return false

	# Une invocation se pose sur une case VIDE, pas sur une forme : elle ne touche personne, donc ni le calcul d'une
	# forme ni le refus « la zone ne prend personne » ne la concernent. Occupée, la case est refusée et rien n'est
	# dépensé.
	# La case visée passe telle quelle à `_lancer_sur`, et c'est la porte de naissance qui s'en sert (voir
	# `faire_naitre_pres_de` → `_la_case_d_une_invocation`), qui revérifie que la case est libre et à portée.
	# Le lanceur est sa propre cible : une invocation ne vise personne (c'est un renfort, voir
	# `ReglesCombat.est_renfort`), mais la couche a besoin d'une prise pour payer le coût et poser ses effets.
	if _la_capacite_invoque(cap) and not _le_pouvoir_vise_une_zone(cap):
		if not plateau.est_libre_pour(origine, Vector2i.ONE, null, [] as Array[Vector2i]):
			_dire(Traduction.texte("COMBAT_TACTIQUE_ZONE_TEXT_LIBRE_POUR"))
			return false
		var case_visee: Array[Vector2i] = [origine]
		return _lancer_sur([unite_active] as Array[FicheEntite], case_visee, depenser)

	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, _taille_de_zone(cap), origine, mienne, _direction_du_mur(), plateau, _largeur_de_zone(cap)
	)

	# Une zone directionnelle part du lanceur : le cône et la ligne ont leur POINTE pour pivot, on les pose donc sur
	# le lanceur et on les TOURNE vers la case visée. Le mur se tourne avec sa propre direction (la touche R). Une
	# zone CENTRÉE (cercle, anneau) se pose au milieu de ses cases et ne se tourne jamais.
	# Le telegraph de visée vit dans _suivre_la_zone_du_regard. On ne joue rien à la pose : l'écran ramasse les
	# créatures que la zone prend, et c'est `_lancer_sur` — le même chemin qu'un clic sur une créature — qui pose les
	# effets (voir `_poser_les_effets`, seul endroit qui en décide).
	var prises: Array[FicheEntite] = []
	for cellule in cases:
		# La règle rend la forme ENTIÈRE, même ce qui déborde : c'est l'écran, qui connaît la carte, qui garde ce qui
		# s'y trouve.
		if not plateau.est_dans_la_carte(cellule):
			continue
		var occupe: Variant = plateau.unite_sur(cellule)
		if occupe == null or not (occupe is FicheEntite):
			continue
		var vise: FicheEntite = occupe
		# Un corps de plusieurs cases est trouvé plusieurs fois : on ne le prend qu'une, et jamais un mort.
		if prises.has(vise) or not vise.est_vivant():
			continue
		if not _le_pouvoir_peut_viser(cap, unite_active, vise):
			continue
		prises.append(vise)

	if prises.is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_ZONE_TEXT_EMPTY"))
		return false
	return _lancer_sur(prises, cases, depenser)


## Ce que la couche a réellement fait, remis dans la forme que le journal partagé attend : une phrase, et la cible
## qu'elle concerne. Tout est déjà là (voir ActionsDeCombat.lancer_une_capacite, qui documente champ par champ) :
## on relit, on ne recalcule rien.
##
## La fonction ne compose rien elle-même : la composition vit dans le module partagé, à l'ordre près de l'autre
## écran (voir JournalDeCombat.bilans_du_rapport) — jet, résistance et refus d'un état par sa sauvegarde compris.
func _les_bilans_du_rapport(rapport: Dictionary, cap: FicheCapacite) -> Array[Dictionary]:
	# Le seuil du classeur et la valeur d'attaque descendent ici, parce que le JET fait partie du bilan du coup
	# (voir JournalDeCombat.detail_du_coup_de_pouvoir) : le plateau n'écrit plus de ligne de jet séparée.
	# `_seuil_de_touche` rend une chaîne vide hors d100, et le journal saute alors le seuil de lui-même.
	# Les colonnes du classeur (`cap.parametres_d100`) donnent « toucher auto », le nom des stats (« magie »,
	# « mdf ») et la formule des dégâts ; `null` pour tout autre système, et le texte ne bouge pas.
	return JournalDeCombat.bilans_du_rapport(
		rapport, cap, _nom_colore, _seuil_de_touche(cap), regles.texte_attaque(unite_active, cap),
		cap.parametres_d100
	)


## Quand on clique une créature que le pouvoir choisi ne peut pas prendre, on le dit : le ciblage et la portée
## sont LUS (jamais supposés), et le message dit quoi faire.
func _expliquer_le_refus_du_pouvoir(vise: FicheEntite) -> void:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return
	if not vise.est_vivant():
		_dire(Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_DU_POUVOIR_INVALID_VIVANT") % _nom_colore(vise))
		return
	if not _le_pouvoir_peut_viser(cap, unite_active, vise):
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_DU_POUVOIR_INVALID_PEUT_PRENDRE")
			% [JournalDeCombat.nom_de_capacite(cap.nom), _nom_colore(vise)]
		)
		return
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(unite_active), plateau.taille_de(unite_active),
		plateau.origine_de(vise), plateau.taille_de(vise)
	)
	_dire(
		Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_DU_POUVOIR_INVALID_CASE_PORTE")
		% [_nom_colore(vise), ecart, JournalDeCombat.nom_de_capacite(cap.nom), _portee_d_un_pouvoir(cap)]
	)


## Toutes les créatures encore posées sur le plateau (les morts en sont retirées).
func plateaux_occupants() -> Array[FicheEntite]:
	var poses: Array[FicheEntite] = []
	if _mode_armee:
		# UN PION = UN PERSONNAGE POUR L'IA ET LE CIBLAGE : le plateau ne pose que le membre actif
		# de chaque unité (les réserves ne sont jamais posées). On lit donc directement les corps
		# posés au lieu de balayer les 1000 membres du groupe à chaque appel.
		for corps in plateau.unites_posees():
			if corps is FicheEntite:
				poses.append(corps as FicheEntite)
		return poses
	for combattant in _tous_les_combattants():
		if plateau.est_posee(combattant):
			poses.append(combattant)
	return poses


## ==============================================================================
## LES PORTES DES IA SPÉCIFIQUES
## ==============================================================================
##
## Ce que les patrons de `Engine/patrons/ia_specifiques.gd` ont le droit d'appeler sur CET écran : les trois mêmes
## portes que le couloir (`dire`, `lancer_et_annoncer`, `rafraichir_l_affichage`), les deux yeux qu'un patron lit,
## et le tir de cible au poids. Sans elles, un monstre à patron joue sur le plateau l'IA de tout le monde (voir
## `_jouer_le_monstre`).

## Une phrase dans le journal, qu'on attend d'avoir lue : le clic du joueur, comme partout sur le plateau.
## `_dire` n'attend rien (il écrit la ligne) : c'est `_attendre_le_clic` qui donne à un patron le même rythme
## qu'au couloir.
func dire(texte: String) -> void:
	_dire(texte)
	await _attendre_le_repos()


## Lancer une capacité ET l'annoncer : c'est le geste d'un patron, et il passe par le chemin du joueur
## (`pouvoir_choisi` puis `_lancer_sur`) — donc par la même garde, les mêmes phrases, la même dépense d'action.
## `unite_active` est déjà le monstre pendant son tour ; on le pose quand même, parce qu'un patron peut être appelé
## hors d'un tour.
func lancer_et_annoncer(monstre: FicheEntite, capacite: FicheCapacite, cibles: Array,
		_verbe: String = "lance") -> Array[String]:
	var bilans: Array[String] = [] as Array[String]
	if monstre == null or capacite == null or cibles.is_empty():
		return bilans
	var visees: Array[FicheEntite] = [] as Array[FicheEntite]
	visees.assign(cibles)
	var avant := unite_active
	unite_active = monstre
	pouvoir_choisi = { "capacite": capacite }
	_lancer_sur(visees)
	pouvoir_choisi = {}
	unite_active = avant if avant != null else monstre
	return bilans


## Les PV, les réserves et les morts, tout de suite : un patron qui tue, transforme ou fait naître doit se voir sans
## attendre la fin de son tour.
func rafraichir_l_affichage() -> void:
	_rafraichir_les_etiquettes()
	if carte != null:
		carte.queue_redraw()


## Les groupes de la rencontre — le « champ de bataille » qu'un patron lit (`les_monstres_vivants`,
## `le_vivant_apres`, `_est_en_tete`, `_la_bande_est_commande`). Le nom diffère de celui du couloir
## (`groupes_ennemis`), c'est pourquoi `IaSpecifiques` passe par cette porte.
func les_groupes_ennemis() -> Array[GroupeEnnemis]:
	return groupes


## La troupe du joueur, sous le nom que les patrons attendent (`IaSpecifiques.les_joueurs`, `cible_du_groupe`).
func les_joueurs_du_combat() -> Array[FicheEntite]:
	return equipe


## La cible tirée au poids dans l'équipe — la règle partagée par les deux écrans (voir
## `IaDeMonstre.cible_ponderee_dans`).
func choisir_cible_equipe_ponderee(equipe_visee: Array[FicheEntite],
		type_degat: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT,
		categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
		matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE) -> FicheEntite:
	return IaDeMonstre.cible_ponderee_dans(equipe_visee, type_degat, categorie_source, matiere_source)


## Les portes de placement des patrons d'IA, en version grille : une case LIBRE à 2 ou 3 cases de l'invocateur, et
## une fusion exécutée si les deux créatures sont dans un rayon de déplacement (6 cases) l'une de l'autre.
##
## Les dix-neuf patrons du classeur jouent donc leur tour ici comme dans le couloir (voir `Combat`, qui a les mêmes
## portes écrites pour la ligne de cinq emplacements).

## LA CASE OÙ L'ON N'A RIEN TROUVÉ : hors de toute carte, la grille commençant à zéro (voir `la_case_d_invocation`).
const AUCUNE_CASE := Vector2i(-1, -1)


## Où poser une créature invoquée : une case LIBRE à 2 ou 3 cases de l'invocateur.
##
## On cherche au plus près d'abord — distance 2, puis 3 — et l'on prend la PREMIÈRE case libre dans l'ordre de
## lecture : l'invocation tombe toujours au même endroit pour la même situation. « Case libre » veut dire libre pour
## un corps d'une case. La distance se mesure du corps, pas du coin : `distance_des_corps` compte les cases entre les
## deux carcasses. La fenêtre est bornée autour de l'invocateur, le plateau n'est pas balayé entier.
func la_case_d_invocation(monstre: FicheEntite) -> Vector2i:
	if monstre == null or not plateau.est_posee(monstre):
		return AUCUNE_CASE
	var origine := plateau.origine_de(monstre)
	var taille := plateau.taille_de(monstre)
	for distance in [2, 3]:
		var marge := Vector2i(distance + taille.x - 1, distance + taille.y - 1)
		for y in range(origine.y - marge.y, origine.y + marge.y + 1):
			for x in range(origine.x - marge.x, origine.x + marge.x + 1):
				var case := Vector2i(x, y)
				if plateau.distance_des_corps(origine, taille, case, Vector2i.ONE) != distance:
					continue
				if plateau.est_libre_pour(case, Vector2i.ONE, null, [] as Array[Vector2i]):
					return case
	return AUCUNE_CASE


## Faire naître une créature près de son invocateur (voir `la_case_d_invocation`). Rend null — et ne pose rien —
## quand il n'y a aucune case libre.
##
## Deux naissances, et la capacité dit laquelle :
##   • `capacite == null` — un PATRON D'IA appelle (`_invoquer_par_hasard`) : sa règle est celle du classeur, une
##     case libre à 2-3 cases de l'invocateur, et la créature entre dans SA bande (voir `la_case_d_invocation`) ;
##   • `capacite != null` — un POUVOIR d'invocation s'exécute : c'est sa PORTÉE qui parle (voir
##     `_la_case_d_une_invocation`), et une case VISÉE peut être proposée.
##
## C'est le lanceur qui décide de la bande : un monstre invoque dans la sienne, un HÉROS invoque pour la TROUPE — sa
## créature entre alors dans `allies`, au camp des héros (voir le champ `allies`).
func faire_naitre_pres_de(monstre: FicheEntite, modele: FicheEntite, capacite: FicheCapacite = null,
		cases_visees: Array[Vector2i] = [] as Array[Vector2i]) -> FicheEntite:
	if modele == null or monstre == null:
		return null
	if capacite != null:
		return _faire_naitre_d_une_invocation(monstre, modele, capacite, cases_visees)
	var case := la_case_d_invocation(monstre)
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	if case == AUCUNE_CASE or groupe == null:
		return null
	# La créature entre en scène dupliquée, avec ses PV à elle (voir `GroupeEnnemis.accueillir`) : elle est ajoutée à
	# la FIN du groupe de son invocateur, et c'est cet ordre que les patrons relisent (`_la_bande_est_commande`).
	var bete := groupe.accueillir(modele)
	if bete == null:
		return null
	if _mode_armee:
		# Combat d'armée : le renfort rejoint la RÉSERVE du pion de son groupe — la même table, donc
		# le nombre affiché monte aussitôt — sans ajouter de corps sur le plateau ni de tour.
		_rafraichir_les_etiquettes()
		return bete
	if not _poser_sur_le_plateau(bete, case, plateau.camp_de(monstre), ReglesTactiques.taille(bete)):
		# Un corps qui ne tient pas là où on croyait : on la sort du groupe plutôt que de la laisser membre d'une
		# bande sans être sur le plateau.
		groupe.membres.erase(bete)
		return null
	# Elle joue son tour, elle aussi : une créature née en plein combat ne peut pas être dans la file d'initiative
	# (elle n'a pas été déployée), on l'y ajoute donc À LA FIN — les mines du Commandball ont besoin de leur tour
	# pour exploser.
	ordre.append(bete)
	_creer_les_images()
	_rafraichir_les_etiquettes()
	return bete


## Faire naître la créature d'un pouvoir d'invocation (voir `faire_naitre_pres_de`). Elle naît dans la bande de qui
## l'appelle : celle de son invocateur pour un MONSTRE (la règle du classeur), et `allies` pour un HÉROS — au camp
## des héros, duplicata compris (`GroupeEnnemis.instance_de`).
##
## Une case visée qui ne convient pas ne fait pas échouer l'invocation : on n'invoque pas sur une case occupée, la
## porte cherche alors ailleurs dans la portée. Le seul faux est « il n'y a plus de place ».
func _faire_naitre_d_une_invocation(monstre: FicheEntite, modele: FicheEntite, capacite: FicheCapacite,
		cases_visees: Array[Vector2i]) -> FicheEntite:
	var case := _la_case_d_une_invocation(monstre, capacite, cases_visees)
	if case == AUCUNE_CASE:
		return null
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	# La créature entre en scène dupliquée, avec ses PV à elle : par `accueillir` dans une bande (voir
	# `GroupeEnnemis`), par `instance_de` pour un allié de la troupe, qui n'appartient à aucune bande.
	var bete: FicheEntite = null
	if groupe != null:
		bete = groupe.accueillir(modele)
	else:
		bete = GroupeEnnemis.instance_de(modele)
	if bete == null:
		return null
	if _mode_armee and groupe != null:
		# Combat d'armée : l'invoqué d'un groupe rejoint la RÉSERVE du pion de ce groupe (même table),
		# sans nouveau corps ni nouveau tour. Un invoqué de héros (`groupe == null`) reste un pion à lui.
		_rafraichir_les_etiquettes()
		return bete
	if not _poser_sur_le_plateau(bete, case, plateau.camp_de(monstre), ReglesTactiques.taille(bete)):
		# Un corps qui ne tient pas là où on croyait : on le défait plutôt que de laisser un combattant membre
		# d'une bande sans être sur le plateau.
		if groupe != null:
			groupe.membres.erase(bete)
		return null
	if groupe == null:
		allies.append(bete)
	# Elle joue son tour, elle aussi : une créature née en plein combat n'était pas dans la file d'initiative (elle
	# n'a pas été déployée), on l'y ajoute donc À LA FIN — et c'est `_ouvrir_la_main` qui décide QUI la joue.
	ordre.append(bete)
	_creer_les_images()
	_rafraichir_les_etiquettes()
	return bete


## Où poser la créature d'un pouvoir d'invocation (voir `faire_naitre_pres_de`).
##
## La portée est celle de la capacité, lue par `ReglesTactiques.portee_effective_d_une_capacite` (`range_squares` quand
## la fiche la chiffre, la bande `portee` à défaut). Les patrons d'IA ont leur règle à eux — 2-3 cases — portée par
## `la_case_d_invocation`.
##
## Les cases visées passent d'abord : une case libre, dans la carte et à portée, est prise telle quelle ; les créatures
## suivantes se serrent AUTOUR de la case visée. La portée a jugé la case visée, pas ses voisines : les suivantes
## restent seulement dans la carte et sur des cases libres. Sans case visée (l'IA), on cherche autour du LANCEUR, dans
## la portée de la capacité.
func _la_case_d_une_invocation(monstre: FicheEntite, capacite: FicheCapacite,
		cases_visees: Array[Vector2i]) -> Vector2i:
	if monstre == null or not plateau.est_posee(monstre):
		return AUCUNE_CASE
	var portee := maxi(1, ReglesTactiques.portee_effective_d_une_capacite(capacite))
	var origine := plateau.origine_de(monstre)
	var taille := plateau.taille_de(monstre)
	# Une visée hors de portée n'est pas une visée : la portée a le dernier mot sur la case cliquée, et une visée
	# écartée ne fait pas chercher ailleurs.
	var visees: Array[Vector2i] = []
	for visee in cases_visees:
		if plateau.est_dans_la_carte(visee) \
				and plateau.distance_des_corps(origine, taille, visee, Vector2i.ONE) <= portee:
			visees.append(visee)
	# 1. LA CASE VISÉE ELLE-MÊME, quand elle est libre.
	for visee in visees:
		if _une_case_libre_pour_une_naissance(visee):
			return visee
	# 2. PUIS AUTOUR DE LA CASE VISÉE, au plus près (distance 1, puis 2…).
	for visee in visees:
		for distance in range(1, portee + 2):
			var marge := Vector2i(distance, distance)
			for y in range(visee.y - marge.y, visee.y + marge.y + 1):
				for x in range(visee.x - marge.x, visee.x + marge.x + 1):
					var case := Vector2i(x, y)
					if plateau.distance_des_corps(visee, Vector2i.ONE, case, Vector2i.ONE) != distance:
						continue
					if _une_case_libre_pour_une_naissance(case):
						return case
	# Rien autour de la visée : on ne se rabat PAS sur le lanceur. L'invocation fait naître une créature DE MOINS, et
	# le journal dit qu'il n'y avait plus de place (voir IaSpecifiques.resoudre_une_invocation).
	if not cases_visees.is_empty():
		return AUCUNE_CASE
	# 3. SANS VISÉE : autour du lanceur, du plus près au plus loin, et dans sa portée.
	for distance in range(1, portee + 1):
		var marge := Vector2i(distance + taille.x - 1, distance + taille.y - 1)
		for y in range(origine.y - marge.y, origine.y + marge.y + 1):
			for x in range(origine.x - marge.x, origine.x + marge.x + 1):
				var case := Vector2i(x, y)
				if plateau.distance_des_corps(origine, taille, case, Vector2i.ONE) != distance:
					continue
				if _une_case_libre_pour_une_naissance(case):
					return case
	return AUCUNE_CASE


## Une case prête à accueillir une créature naissante : dans la carte, et libre pour un corps d'UNE case — la seule
## taille que cette naissance sache poser (voir `_faire_naitre_d_une_invocation`).
func _une_case_libre_pour_une_naissance(case: Vector2i) -> bool:
	if not plateau.est_dans_la_carte(case):
		return false
	return plateau.est_libre_pour(case, Vector2i.ONE, null, [] as Array[Vector2i])


## La métamorphose et la fusion : la nouvelle forme prend les cases de l'ancienne (elle ne se téléporte pas au bout
## du plateau en changeant de forme), et l'ancienne quitte le terrain, image et étiquette comprises.
##
## On retire l'ancienne AVANT de poser la nouvelle : `plateau.retirer` efface toutes ses cases, le faire après coup
## effacerait celles de la forme obtenue. Si la nouvelle forme ne tient pas là, on essaie de la centrer sur la
## carcasse d'avant ; sinon on remet tout en place et l'on rend null (le patron laisse tomber sa métamorphose).
func remplacer_par(monstre: FicheEntite, modele: FicheEntite) -> FicheEntite:
	if modele == null:
		return null
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	if groupe == null:
		return null
	var index := groupe.membres.find(monstre)
	if index < 0:
		return null
	var posee := plateau.est_posee(monstre)
	var avant := plateau.origine_de(monstre) if posee else AUCUNE_CASE
	var taille_avant := plateau.taille_de(monstre)
	var camp := plateau.camp_de(monstre)
	var nouvelle := groupe.remplacer(index, modele)
	if nouvelle == null:
		return null
	var taille := ReglesTactiques.taille(nouvelle)
	if posee:
		plateau.retirer(monstre)
		var centre := avant + (taille_avant - taille) / 2
		if not _poser_sur_le_plateau(nouvelle, avant, camp, taille) \
				and not _poser_sur_le_plateau(nouvelle, centre, camp, taille):
			_poser_sur_le_plateau(monstre, avant, camp, taille_avant)
			groupe.membres[index] = monstre
			push_warning("Métamorphose impossible : « %s » ne tient pas là où « %s » se trouvait." % [
				nouvelle.nom, monstre.nom
			])
			return null
	_effacer_le_corps(monstre)
	var place := ordre.find(monstre)
	if place >= 0:
		ordre[place] = nouvelle
	else:
		ordre.append(nouvelle)
	_creer_les_images()
	_rafraichir_les_etiquettes()
	return nouvelle


## Deux pendants peuvent-ils se rejoindre pour fusionner ? Oui s'ils sont dans un rayon de déplacement l'un de l'autre.
##
## Le rayon se lit sur la fiche (`ReglesTactiques.points_de_mouvement`), sur le PREMIER des deux — c'est son tour qui
## se joue. La distance est celle des carcasses (`distance_des_corps`) : deux créatures de 3×3 qui se touchent sont à
## 1, pas à 3.
func les_deux_peuvent_fusionner(premier: FicheEntite, second: FicheEntite) -> bool:
	if premier == null or second == null:
		return false
	if not plateau.est_posee(premier) or not plateau.est_posee(second):
		return false
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(premier), plateau.taille_de(premier),
		plateau.origine_de(second), plateau.taille_de(second)
	)
	return ecart <= ReglesTactiques.points_de_mouvement(premier)


## Une créature consommée quitte le terrain (une mine qui explose, un pendant absorbé par une fusion) : ses cases se
## rouvrent, son image et son étiquette s'en vont.
##
## À ne pas confondre avec une créature qui tombe au combat (voir `_laisser_le_corps`) : celle-là RESTE sur ses cases,
## grisée, parce qu'un sort doit pouvoir la viser. Ici la créature a été consommée, elle libère la place.
func enlever_du_champ(monstre: FicheEntite) -> void:
	if monstre == null:
		return
	_effacer_le_corps(monstre)


## Effacer le corps et l'image d'une créature : ses cases se libèrent, son image et son étiquette s'en vont.
##
## On retire le corps et l'image ensemble, jamais l'un sans l'autre. `remove_child` avant `queue_free` : c'est la
## règle du projet, et elle évite qu'un nœud encore dans l'arbre soit retrouvé par le dessin ou par une boucle.
func _effacer_le_corps(monstre: FicheEntite) -> void:
	plateau.retirer(monstre)
	if sprites.has(monstre):
		var sprite: Node2D = sprites[monstre]
		sprites.erase(monstre)
		if sprite.get_parent() != null:
			sprite.get_parent().remove_child(sprite)
		sprite.queue_free()
	if etiquettes.has(monstre):
		var etiquette: Label = etiquettes[monstre]
		etiquettes.erase(monstre)
		if etiquette.get_parent() != null:
			etiquette.get_parent().remove_child(etiquette)
		etiquette.queue_free()
	etats_animes.erase(monstre)
	# Et son sens avec : le carnet ne garde pas la mémoire d'une créature qui a quitté le plateau.
	directions_animees.erase(monstre)


## Le tour d'un monstre : il joue comme un héros. Deux décisions, prises ailleurs et seulement appliquées ici :
##   • OÙ SE PLACER — `PosturesDeCombat` lit le KIT de la créature (le poids de ses pouvoirs, leur portée) et dit si
##     elle est À DISTANCE (elle tient alors 2 cases au moins), MÉLANGÉE ou AU CORPS À CORPS ; c'est
##     `IaTactique.case_pour_attaquer` qui trouve la case, avec cette portée voulue pour minimum ;
##   • CE QU'ELLE LANCE — `_choix_du_pouvoir`, qui lit `IaDeMonstre.pouvoir_du_tour` (soin d'abord, puis renfort, puis
##     offensif, avec leurs seuils et le tirage au POIDS) et n'ajoute que ce qui touche au plateau : l'atteinte en
##     cases et la zone à poser.
##
## On passe par le chemin du joueur (`pouvoir_choisi` puis `_lancer_sur`) : la garde, les phrases, l'effet visuel, la
## dépense de l'action et la fin du combat sont celles d'un héros qui lance ce pouvoir. `unite_active` est la créature
## pendant son tour : c'est le contrat de `_lancer_sur`, qui lance POUR elle.
func _jouer_le_monstre(monstre: FicheEntite) -> void:
	# Le seul temps qui reste écrit dans son tour : le battement avant qu'il se mette à jouer, pour qu'on ait le
	# temps de lire « Au tour de X ». Tout le reste attend le clic du joueur (voir `_attendre_le_clic`).
	await get_tree().create_timer(GameConstants.PAUSE_DE_L_IA).timeout
	if combat_fini or not is_instance_valid(self):
		return
	unite_active = monstre

	# L'IA spécifique d'abord, comme dans le couloir : un monstre à patron — Lashiec, Profound Darkness, les
	# Xe-A-Thoul… — joue son script, au lieu de l'IA par défaut du plateau.
	# Le `await` est voulu : un patron est une COROUTINE, il parle au journal et cette porte attend le joueur.
	# Vrai = le tour est CONSOMMÉ par le patron, même contrat que `Combat._resoudre_action_monstre` ; faux = l'IA
	# normale joue — le cas de tout monstre sans script.
	if await IaSpecifiques.a_joue(self, monstre):
		# Le patron aussi finit son tour sur un clic, et sur un seul : ses lignes passent par `_attendre_le_repos`,
		# et c'est ici que le joueur reprend la main, comme pour un monstre ordinaire.
		if is_instance_valid(self) and not combat_fini:
			await _attendre_le_clic()
		if is_instance_valid(self) and not combat_fini:
			_tour_suivant()
		return

	if _cible_la_plus_proche(monstre) == null:
		_tour_suivant()
		return

	# Plusieurs actions standard si la fiche en donne : la créature rejoue sa décision tant qu'il lui reste une
	# action payable (`actions = 1` par défaut redonne un seul passage). La boucle est BORNÉE par les réserves de
	# la fiche : une action gratuite qui ne consomme rien ne peut pas la faire tourner indéfiniment.
	var essais_max: int = maxi(1, monstre.get_actions_max_totales()) \
		+ maxi(0, monstre.get_actions_mineures_max_totales()) + 1
	var essais := 0
	while essais < essais_max and not combat_fini and is_instance_valid(self) and monstre.est_vivant():
		if essais > 0 and not _l_ia_peut_encore_agir(monstre):
			break
		var a_joue: bool = await _jouer_une_action_de_monstre(monstre)
		essais += 1
		if not a_joue:
			break

	# La fin de son tour attend aussi : c'est ce clic-là qui SÉPARE les monstres les uns des autres.
	if is_instance_valid(self) and not combat_fini:
		await _attendre_le_clic()
	if is_instance_valid(self) and not combat_fini:
		_tour_suivant()


## L'IA peut-elle encore payer quelque chose ce tour-ci ? C'est la question de la boucle du tour d'un monstre : une
## action standard disponible, OU une capacité d'un autre type (mineure, mouvement, gratuite) encore lançable.
func _l_ia_peut_encore_agir(monstre: FicheEntite) -> bool:
	if monstre == null:
		return false
	var mouvement_disponible := not monstre.mouvement_utilise
	if ActionsDeCombat.peut_payer_l_action(monstre, GameConstants.TypeAction.STANDARD, mouvement_disponible):
		return true
	# Sans action standard, reste-t-il un pouvoir que l'IA SAIT choisir et qu'elle peut encore payer ? Les trois
	# familles de `IaDeMonstre` (soin, renfort, offensif) — pas n'importe quelle capacité de la fiche : une capacité
	# utilitaire que le planificateur ne choisit jamais relançait la boucle pour rien, et le second passage
	# choisissait un pouvoir standard déjà impayable (journal : « n'a plus d'action standard pour X »).
	if regles == null:
		return false
	for capacite in monstre.get_capacites_utilisables():
		if capacite == null:
			continue
		if not ActionsDeCombat.peut_payer_l_action(monstre, capacite.type_action, mouvement_disponible):
			continue
		if (regles.est_soin(capacite) and regles.est_bienveillant(capacite)) \
				or (regles.est_renfort(capacite) and regles.est_bienveillant(capacite)) \
				or regles.est_hostile(capacite):
			return true
	return false


## Les cibles que l'IA a déjà tirées (`choix["cibles"]`, voir IaDeMonstre) dans une liste TYPÉE :
## `IaDeMonstre` rend un `Array` nu, et GDScript refuse de l'affecter tel quel à un `Array[FicheEntite]`
## (crash « Trying to assign an array of type Array… »). On filtre aussi ce qui n'est pas une fiche.
func _cibles_du_choix(choix: Dictionary) -> Array[FicheEntite]:
	var vise: Array[FicheEntite] = []
	for element in choix.get("cibles", []):
		if element is FicheEntite:
			vise.append(element as FicheEntite)
	return vise


## Une action du monstre : le corps de l'ancien tour, rejoué une fois par action disponible. Rend VRAI quand quelque
## chose a été joué (la boucle continue s'il reste une action), FAUX quand il n'y avait rien à faire.
func _jouer_une_action_de_monstre(monstre: FicheEntite) -> bool:
	var cible := _cible_la_plus_proche(monstre)
	if cible == null:
		return false

	# Le pouvoir se choisit AVANT de se placer : c'est sa portée qui dit jusqu'où la créature a le droit de
	# s'éloigner. Sinon la portée voulue passée en minimum peut dépasser l'allonge de contact passée en maximum :
	# aucune case n'est « à portée », la créature fonce au contact et ne lance jamais rien.
	var choix := _choix_du_pouvoir(monstre)
	var portee_utilisable := _portee_de(monstre)
	if not choix.is_empty():
		portee_utilisable = maxi(portee_utilisable, _portee_d_un_pouvoir(choix["capacite"]))

	var points := ReglesTactiques.points_de_mouvement(monstre)
	var voulue := PosturesDeCombat.portee_voulue(monstre)
	# La posture HYBRIDE se place pour COUVRIR, pas pour s'éloigner : elle seule cherche la case qui inclut le
	# maximum d'adversaires dans ses attaques de zone (un corps à corps se rapproche, un ranged reste loin, et
	# `case_pour_attaquer` les sert). Si elle ne couvre rien de mieux, `case_qui_couvre_le_plus` rend `(-1, -1)` et
	# le placement ordinaire reprend la main. Un monstre qui a déjà dépensé son déplacement ne se déplace plus à sa
	# seconde action.
	var ou := Vector2i(-1, -1)
	if not monstre.mouvement_utilise:
		if PosturesDeCombat.posture_de(monstre) == PosturesDeCombat.Posture.HYBRIDE:
			var ses_zones := _les_zones_d_attaque_de(monstre, choix)
			ou = IaTactique.case_qui_couvre_le_plus(
				plateau, monstre, points, Callable(self, "_couverture_depuis").bind(monstre, ses_zones)
			)
			# On le dit : un choix silencieux fait croire à un jeu bloqué. La ligne donne la case de départ, la case
			# d'arrivée et ce que chacune couvre.
			if ou != Vector2i(-1, -1) and ou != plateau.origine_de(monstre):
				print(
					"[IA] %s (HYBRIDE) : se place de %s en %s pour couvrir %d adversaire(s) au lieu de %d."
					% [
						monstre.nom,
						str(plateau.origine_de(monstre)),
						str(ou),
						_couverture_depuis(ou, monstre, ses_zones),
						_couverture_depuis(plateau.origine_de(monstre), monstre, ses_zones),
					]
				)
		if ou == Vector2i(-1, -1):
			ou = IaTactique.case_pour_attaquer(plateau, monstre, cible, portee_utilisable, voulue, points)
	if ou != Vector2i(-1, -1) and ou != plateau.origine_de(monstre):
		_deplacer(monstre, ou)
		monstre.mouvement_utilise = true
		carte.queue_redraw()
		# On n'attend pas la fin de l'animation pour jouer : une pause fixe suffit à laisser voir le déplacement, et
		# elle ne peut pas se bloquer — c'est le tour qui commande, jamais l'image.
		# Se déplacer est une action comme une autre, et pour un adversaire elle ne demande plus rien à elle seule :
		# c'est la fin de son tour qui s'arrête, une fois, pour qu'on voie où la créature s'est posée ET ce qu'elle
		# a fait.
		await _attendre_le_repos()
		if combat_fini or not is_instance_valid(self):
			return true

	# Après le déplacement, on redemande : une position plus proche peut ouvrir une capacité plus forte, et une
	# position choisie pour un pouvoir à longue portée peut en fermer une. Le choix appartient au lieu où l'on est.
	choix = _choix_du_pouvoir(monstre)
	var pouvoir: FicheCapacite = choix.get("capacite")
	_tracer_la_decision(monstre, cible, choix, voulue)

	# Son pouvoir avant son coup : `_lancer_sur` fait le reste (garde, phrases, effet visuel, dépense de l'action,
	# fin du combat) et ne fait PAS passer le tour.
	if pouvoir != null:
		pouvoir_choisi = {"capacite": pouvoir}
		# « Est-ce que j'ai agi ? » — la seule question qui décide si le tour s'arrête là — se lit sur ce que l'écran
		# répond, jamais sur `pouvoir_choisi` : celui-ci est vidé par la dépense de l'action, donc il est aussi vide
		# après un pouvoir LANCÉ qu'après un pouvoir REFUSÉ. Sans cela, la créature retombait sur ses coups APRÈS son
		# pouvoir : deux actions dans le même tour.
		var parti := false
		var ancre := Vector2i(-1, -1)
		var sur_allie := bool(choix.get("sur_allie", false))
		if _le_pouvoir_vise_une_zone(pouvoir):
			# Une zone se pose sur une case, et c'est `_poser_la_zone` — donc `_lancer_sur` — qui fait tout le reste.
			# L'ancre vient de la règle qui rentabilise (le plus d'ennemis, sans sacrifier les siens).
			ancre = _placement_de_zone(monstre, pouvoir)
			if ancre == Vector2i(-1, -1):
				# On le dit : le pouvoir a été choisi AVANT le déplacement (c'est sa portée qui dit jusqu'où aller), et
				# depuis la nouvelle case sa zone ne se pose plus nulle part — un allié dedans, le relief, ou la fin
				# de sa course. La phrase est celle du refus voisin, mot pour mot.
				_dire(
					Traduction.texte("COMBAT_TACTIQUE_ACTION_DE_MONSTRE_TEXT")
					% [_nom_colore(monstre), JournalDeCombat.nom_de_capacite(pouvoir.nom)]
				)
				pouvoir_choisi = {}
			else:
				parti = _poser_la_zone(ancre)
		elif sur_allie:
			# Un SOIN ou un RENFORT (invocation comprise) se pose sur SOI ou sur un allié : les cibles sont celles que
			# IaDeMonstre a déjà choisies (`sur_allie`, priorités 1 et 2). ⚠️ `_cibles_a_portee_par_le_pouvoir` ne
			# regarde QUE le camp adverse : la lui demander refusait TOUT soin et TOUT renfort sur soi (« garde
			# [sort] pour plus tard : aucune cible à 1 cases ou moins »), et la créature perdait son tour même avec
			# des adversaires à portée de ses autres pouvoirs. On vérifie seulement que la cible choisie est encore
			# vivante et joignable DEPUIS ICI (soi-même l'est toujours).
			var vise := _cibles_de_soutien_valides(monstre, pouvoir, _cibles_du_choix(choix))
			if vise.is_empty():
				_dire(
					Traduction.texte("COMBAT_TACTIQUE_ACTION_DE_MONSTRE_TEXT_2")
					% [
						_nom_colore(monstre),
						JournalDeCombat.nom_de_capacite(pouvoir.nom),
						_portee_d_un_pouvoir(pouvoir)
					]
				)
				pouvoir_choisi = {}
			else:
				parti = _lancer_sur(vise)
		elif _cibles_a_portee_par_le_pouvoir(monstre, pouvoir).is_empty():
			# Aucune cible à sa portée depuis ici : on le dit, et on ne dépense rien — la créature frappera si elle
			# est au contact.
			_dire(
				Traduction.texte("COMBAT_TACTIQUE_ACTION_DE_MONSTRE_TEXT_2")
				% [
					_nom_colore(monstre),
					JournalDeCombat.nom_de_capacite(pouvoir.nom),
					_portee_d_un_pouvoir(pouvoir)
				]
			)
			pouvoir_choisi = {}
		else:
			# Un pouvoir hostile : c'est le CHOIX qui dit qui il prend (voir IaDeMonstre.pouvoir_du_tour, priorité 3).
			# `_cibles_a_portee_par_le_pouvoir` écarte déjà ce qui ne répond pas au pouvoir
			# (`ReglesCombat.la_cible_repond_au_pouvoir`, règle du classeur sur l'élément de touche). La règle de
			# rechange ne sert plus que si le choix n'a rien donné du tout (une cible morte entre le choix et le tir),
			# comme l'écran classique qui applique `choix["cibles"]` tel quel (voir combat.gd, `calculer_action_ia`).
			var vise := _cibles_du_choix(choix)
			parti = _lancer_sur(vise if not vise.is_empty() else ([cible] as Array[FicheEntite]))
		pouvoir_choisi = {}
		if parti:
			return true
		pouvoir_choisi = {}
	elif not _cibles_a_portee(monstre).has(cible):
		_dire(Traduction.texte("COMBAT_TACTIQUE_ACTION_DE_MONSTRE_TEXT_AVANCE_VERS") % [_nom_colore(monstre), _nom_colore(cible)])

	if _cibles_a_portee(monstre).has(cible):
		return await _porter_ses_coups(monstre, cible)
	return false


## Pourquoi la créature fait ce qu'elle fait : un refus silencieux fait croire à un jeu bloqué, et un monstre qui
## avance sans rien lancer est ce silence-là. La ligne part dans le journal ET dans la console, avec tout ce qui a
## servi à décider.
func _tracer_la_decision(
	monstre: FicheEntite, cible: FicheEntite, choix: Dictionary, portee_voulue: int
) -> void:
	var posture := str(PosturesDeCombat.Posture.keys()[PosturesDeCombat.posture_de(monstre)])
	var pouvoir: FicheCapacite = choix.get("capacite")
	if pouvoir == null:
		print(
			"[IA] %s (%s, portée voulue %d) : aucun pouvoir lançable d'ici — il avancera et frappera s'il peut."
			% [monstre.nom, posture, portee_voulue]
		)
		return
	# Un soin ou un renfort (« sur_allie ») se compte sur les cibles CHOISIES — soi-même, le plus souvent — et non
	# sur le camp adverse : la ligne annonçait « 0 cible(s) à portée » pour un buff sur soi, ce qui se lisait comme
	# un refus du jeu.
	if bool(choix.get("sur_allie", false)):
		var soutenues := _cibles_de_soutien_valides(monstre, pouvoir, _cibles_du_choix(choix))
		print(
			"[IA] %s (%s) : « %s » (poids %d, portée %d), soutien — %d cible(s) à portée."
			% [
				monstre.nom,
				posture,
				pouvoir.nom,
				monstre.get_poids_ia(pouvoir),
				_portee_d_un_pouvoir(pouvoir),
				soutenues.size(),
			]
		)
		return
	# La même mesure que la décision : ce relevé se lisait de coin à coin et annonçait une distance plus grande que
	# celle que l'IA venait de juger.
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(monstre), plateau.taille_de(monstre),
		plateau.origine_de(cible), plateau.taille_de(cible)
	)
	var prises := _cibles_a_portee_par_le_pouvoir(monstre, pouvoir)
	print(
		"[IA] %s (%s) : « %s » (poids %d, portée %d), cible %s à %d cases, %d cible(s) à portée."
		% [
			monstre.nom,
			posture,
			pouvoir.nom,
			monstre.get_poids_ia(pouvoir),
			_portee_d_un_pouvoir(pouvoir),
			cible.nom,
			ecart,
			prises.size(),
		]
	)


## Les cibles d'un SOIN ou d'un RENFORT qui restent joignables DEPUIS ICI : IaDeMonstre les a choisies avant le
## déplacement, et une créature qui s'est éloignée peut les avoir laissées derrière elle. Soi-même est toujours à
## portée (distance 0) ; un allié l'est dans l'intervalle du pouvoir (`_le_minimum_du_pouvoir` ..
## `_portee_d_un_pouvoir`). C'est le pendant de `_cibles_a_portee_par_le_pouvoir`, qui ne voit que les adversaires.
func _cibles_de_soutien_valides(
	monstre: FicheEntite, pouvoir: FicheCapacite, vise: Array[FicheEntite]
) -> Array[FicheEntite]:
	var valides: Array[FicheEntite] = []
	if monstre == null or pouvoir == null:
		return valides
	var portee := _portee_d_un_pouvoir(pouvoir)
	var minimum := _le_minimum_du_pouvoir(pouvoir)
	for element in vise:
		var cible := element
		if cible == null or not cible.est_vivant():
			continue
		if not pouvoir.accepte_l_entite(cible):
			continue
		if cible == monstre:
			valides.append(cible)
			continue
		if not plateau.est_posee(cible) or plateau.camp_de(cible) != plateau.camp_de(monstre):
			continue
		var ecart := plateau.distance_des_corps(
			plateau.origine_de(monstre), plateau.taille_de(monstre),
			plateau.origine_de(cible), plateau.taille_de(cible)
		)
		if ecart >= minimum and ecart <= portee:
			valides.append(cible)
	return valides


## Qui ce pouvoir peut prendre depuis là où la créature se trouve : le pendant exact de ce que l'écran fait pour le
## joueur, sans sélection à la souris — les occupants du plateau du camp adverse, vivants, à portée du pouvoir.
func _cibles_a_portee_par_le_pouvoir(monstre: FicheEntite, cap: FicheCapacite) -> Array[FicheEntite]:
	var prises: Array[FicheEntite] = []
	if cap == null:
		return prises
	var mienne := plateau.origine_de(monstre)
	var portee := _portee_d_un_pouvoir(cap)
	for autre in plateaux_occupants():
		if autre == null or autre == monstre or not autre.est_vivant():
			continue
		if plateau.camp_de(autre) == plateau.camp_de(monstre):
			continue
		# Le type d'entité de la capacité : une créature d'un autre type n'est pas une cible de ce pouvoir, même du
		# camp adverse et à portée.
		if not cap.accepte_l_entite(autre):
			continue
		# La distance des corps, pas celle des origines (voir la même correction dans `_le_pouvoir_part_d_ici`) : de
		# coin à coin, un grand corps croyait sa cible plus loin qu'elle ne l'est.
		var ecart := plateau.distance_des_corps(
			mienne, plateau.taille_de(monstre), plateau.origine_de(autre), plateau.taille_de(autre)
		)
		# Un pouvoir a son minimum aussi : une capacité peut déclarer `range_squares_min` comme une arme, et l'IA ne
		# doit pas la viser de trop près — même porte que pour l'arme (`_le_minimum_du_pouvoir`).
		if ecart < _le_minimum_du_pouvoir(cap) or ecart > portee:
			continue
		# On n'y met pas ce qui ne répond pas au pouvoir : la règle est celle du classeur, demandée à la couche
		# partagée (`ReglesCombat.la_cible_repond_au_pouvoir` interroge l'ÉLÉMENT DE TOUCHE du pouvoir, celui du jet,
		# jamais celui de ses dégâts — DeathSpell touche par le Bio alors que son effet est une mort). Une créature
		# insensible ne compte donc pas comme une cible.
		if not regles.la_cible_repond_au_pouvoir(monstre, cap, autre):
			continue
		prises.append(autre)
	return prises


## Le pouvoir qu'elle lance : la décision est celle du couloir, écrite une seule fois dans
## `Engine/combat/ia_de_monstre.gd` et lue par les deux écrans (priorités du classeur, seuils, tirage AU POIDS,
## `ai_bit`, mémoire d'un renfort déjà posé).
##
## Ce qui reste ici est ce qui touche au PLATEAU seul : l'atteinte (`_le_pouvoir_part_d_ici`), les cibles d'un
## pouvoir (`_cibles_a_portee_par_le_pouvoir`) et un blessé du même camp (`IaDeMonstre.allie_le_plus_blesse`). Les
## zones CENTRÉES (`BURST`, `EXPLOSION`) sont du lot, leur case visée étant tout le choix (voir
## `_placement_de_zone`) ; les formes directionnelles (cône, ligne, mur, blast) demandent une orientation que le
## joueur donne à la souris et à la touche R, et sont donc écartées.
##
## Rend le choix de `IaDeMonstre.pouvoir_du_tour` — `{ "capacite", "cibles", "sur_allie" }` — ou un dictionnaire vide :
## la créature avance et frappe (voir `_porter_ses_coups`).
func _choix_du_pouvoir(monstre: FicheEntite) -> Dictionary:
	# La liste de l'IA, et non celle du menu : `get_capacites_utilisables` écarte une capacité que la créature ne
	# peut pas PAYER (réserves de la fiche), là où `get_capacites_a_proposer_en_combat` suit
	# GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES.
	# ⚠️ ET L'ÉCONOMIE D'ACTIONS DU TOUR (auteur, journal du mode stratégique) : `get_capacites_utilisables` ne
	# regarde PAS les actions restantes. Après une action standard, le second passage de la boucle du tour
	# choisissait donc un pouvoir standard déjà impayable et le journal disait « n'a plus d'action standard pour
	# « Guiding Bolt » ce tour-ci » alors que la créature avait déjà agi. On ne propose que ce qui est payable
	# MAINTENANT.
	var mouvement_disponible := not monstre.mouvement_utilise
	var payables: Array[FicheCapacite] = []
	for capacite in monstre.get_capacites_utilisables():
		if capacite == null:
			continue
		if ActionsDeCombat.peut_payer_l_action(monstre, capacite.type_action, mouvement_disponible):
			payables.append(capacite)
	return IaDeMonstre.pouvoir_du_tour(
		regles,
		monstre,
		payables,
		func(c: FicheCapacite) -> bool: return _le_pouvoir_part_d_ici(monstre, c),
		func() -> FicheEntite: return IaDeMonstre.allie_le_plus_blesse(_vivants_du_camp_de(monstre), 0.40),
		func(c: FicheCapacite) -> Array: return _cibles_a_portee_par_le_pouvoir(monstre, c)
	)


## Ce pouvoir peut-il partir d'où la créature se trouve ? C'est la porte de l'atteinte, et tout ce que le plateau
## ajoute à la décision commune.
##
## La distance est celle des corps, pas celle des origines (`plateau.distance` compte de coin à coin, si bien qu'une
## cible collée au flanc d'un grand corps était comptée une ou deux cases plus loin) : c'est la mesure que prennent
## déjà la mêlée, le ciblage du joueur et le refus expliqué.
func _le_pouvoir_part_d_ici(monstre: FicheEntite, capacite: FicheCapacite) -> bool:
	if capacite == null:
		return false
	if _le_pouvoir_vise_une_zone(capacite):
		# Toutes les formes, directionnelles comprises (voir `_placement_de_zone`) : un cône, une ligne ou un blast
		# se placent aussi, puisque leur case visée donne leur orientation.
		return _placement_de_zone(monstre, capacite) != Vector2i(-1, -1)
	var mienne := plateau.origine_de(monstre)
	var portee := _portee_d_un_pouvoir(capacite)
	for autre in plateaux_occupants():
		if autre == null or autre == monstre or not autre.est_vivant():
			continue
		if plateau.camp_de(autre) == plateau.camp_de(monstre):
			continue
		if not capacite.accepte_l_entite(autre):
			continue
		var ecart := plateau.distance_des_corps(
			mienne, plateau.taille_de(monstre), plateau.origine_de(autre), plateau.taille_de(autre)
		)
		if ecart >= 1 and ecart <= portee:
			return true
	return false


## Les vivants du camp de cette créature — ses alliés, elle comprise. C'est ce camp que `IaDeMonstre` fouille pour
## trouver un blessé à soigner (le couloir, lui, lit ses groupes : `_trouver_monstre_blesse`).
func _vivants_du_camp_de(monstre: FicheEntite) -> Array[FicheEntite]:
	var camp: Array[FicheEntite] = []
	if monstre == null:
		return camp
	var le_mien := plateau.camp_de(monstre)
	for autre in plateaux_occupants():
		if autre != null and autre.est_vivant() and plateau.camp_de(autre) == le_mien:
			camp.append(autre)
	return camp


## Où poser la zone : la case qui rentabilise le plus, tranchée par `ChoixDesPouvoirs.meilleure_zone` (le plus
## d'ennemis, puis le moins d'alliers ; un allié résistant au type de dégâts ne pèse pas contre, voir
## `ChoixDesPouvoirs.resiste_un_allie`). Rend Vector2i(-1, -1) si aucun placement ne vaut le coup. Le type de dégâts
## se lit sur la fiche (`FicheCapacite.get_element_declare`), et non par les règles du d100, qui LANCENT LES DÉS.
##
## La case visée ne dit pas la même chose selon la famille (voir ReglesTactiques.cases_d_une_forme) :
##   • zone CENTRÉE (burst, explosion) — se pose autour de la case visée, qui est son centre ;
##   • zone DIRECTIONNELLE (cône, ligne, blast) — part du lanceur : la case visée ne donne que la DIRECTION. Le MUR
##     est le seul à écouter la direction imposée (voir `_direction_du_mur`), parce qu'il se POSE.
## Toutes les formes sont placées, directionnelles comprises.
##
## Les attaques de zone de ce tour : celle que le choix a donnée ET les attaques de base (même source que
## `_portee_de`).
func _les_zones_d_attaque_de(monstre: FicheEntite, choix: Dictionary) -> Array:
	var zones: Array = []
	var choisie: FicheCapacite = choix.get("capacite")
	if choisie != null and _le_pouvoir_vise_une_zone(choisie):
		zones.append(choisie)
	for attaque in monstre.get_attaques_de_base():
		if attaque != null and _le_pouvoir_vise_une_zone(attaque) and not zones.has(attaque):
			zones.append(attaque)
	return zones


## Combien d'adversaires cette case permettrait de couvrir — la note que demande la posture hybride. C'est l'écran
## qui répond, parce que lui seul sait ce qu'une attaque touche : `IaTactique` ne connaît que la géométrie.
##
## La case est le PREMIER paramètre : cette porte est passée à `IaTactique` en `Callable.bind(monstre, zones)`, et
## `bind` ajoute ses arguments après ceux de l'appel (`note.call(cellule)`). Chaque ennemi est visé à sa case, avec
## la même forme que celle que le lanceur poserait (`ReglesTactiques.cases_d_une_forme`).
func _couverture_depuis(cellule: Vector2i, monstre: FicheEntite, zones: Array) -> int:
	var couverts := 0
	for brut in zones:
		var cap: FicheCapacite = brut
		if cap == null:
			continue
		var portee := _portee_de_visee_d_une_zone(cap)
		for autre in plateaux_occupants():
			if autre == null or autre == monstre or not autre.est_vivant():
				continue
			if plateau.camp_de(autre) == plateau.camp_de(monstre):
				continue
			if not cap.accepte_l_entite(autre):
				continue
			var ancre := plateau.origine_de(autre)
			if ancre == Vector2i(-1, -1) or plateau.distance(cellule, ancre) > portee:
				continue
			couverts = maxi(couverts, _ennemis_touches_par(cap, monstre, cellule, ancre))
	return couverts


## Combien d'adversaires une zone visant `ancre` toucherait-elle si la créature se tenait sur `cellule` ?
## On compte par CASE D'ORIGINE du corps, comme `_placement_de_zone` : la même mesure sert au choix du placement et
## à celui de la zone.
func _ennemis_touches_par(
	cap: FicheCapacite, monstre: FicheEntite, cellule: Vector2i, ancre: Vector2i
) -> int:
	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, _taille_de_zone(cap), ancre, cellule, _direction_du_mur(), plateau, _largeur_de_zone(cap)
	)
	var touches := 0
	for case_visee in cases:
		if not plateau.est_dans_la_carte(case_visee):
			continue
		for autre in plateaux_occupants():
			if autre == null or autre == monstre or not autre.est_vivant():
				continue
			if plateau.camp_de(autre) == plateau.camp_de(monstre):
				continue
			if not cap.accepte_l_entite(autre):
				continue
			if plateau.origine_de(autre) == case_visee:
				touches += 1
	return touches


func _placement_de_zone(monstre: FicheEntite, cap: FicheCapacite) -> Vector2i:
	if cap == null or not _le_pouvoir_vise_une_zone(cap):
		return Vector2i(-1, -1)
	var mienne := plateau.origine_de(monstre)
	if mienne == Vector2i(-1, -1):
		return Vector2i(-1, -1)
	# Lu une seule fois, avant les boucles : c'est le même élément pour toutes les cases et tous les alliés.
	var element: GameConstants.TypeDegats = cap.get_element_declare(monstre)
	# La visée d'une zone, et non sa portée d'action (voir `_portee_de_visee_d_une_zone`) : c'est ce qui permet à un
	# cône ou une ligne de recevoir une DIRECTION même quand la fiche déclare 0.
	var portee := _portee_de_visee_d_une_zone(cap)
	var candidats: Array = []
	for x in range(plateau.largeur):
		for y in range(plateau.hauteur):
			var ancre := Vector2i(x, y)
			if plateau.distance(mienne, ancre) > portee:
				continue
			var cases := ReglesTactiques.cases_d_une_forme(
				cap.forme_de_zone, _taille_de_zone(cap), ancre, mienne, _direction_du_mur(), plateau, _largeur_de_zone(cap)
			)
			var ennemis := 0
			var allies := 0
			var allies_resistants := 0
			for cellule in cases:
				if not plateau.est_dans_la_carte(cellule):
					continue
				for autre in plateaux_occupants():
					if autre == null or not autre.est_vivant() or plateau.origine_de(autre) != cellule:
						continue
					# Le type d'entité de la capacité : ce que le pouvoir ne peut pas prendre ne compte ni comme
					# ennemi ni comme allié dans le choix de la case.
					if not cap.accepte_l_entite(autre):
						continue
					if autre == monstre or plateau.camp_de(autre) == plateau.camp_de(monstre):
						allies += 1
						# Un allié qui résiste au type de dégâts du pouvoir ne pèse pas contre. La résistance
						# vit dans le dictionnaire de la fiche — voir FicheEntite.
						if ChoixDesPouvoirs.resiste_un_allie(autre, element):
							allies_resistants += 1
					else:
						ennemis += 1
			candidats.append(
				{
					"origine": ancre,
					"ennemis": ennemis,
					"allies": allies,
					"allies_resistants": allies_resistants,
				}
			)
	var choisi := ChoixDesPouvoirs.meilleure_zone(candidats)
	if choisi < 0:
		return Vector2i(-1, -1)
	return candidats[choisi]["origine"]


func _cible_la_plus_proche(attaquant: FicheEntite) -> FicheEntite:
	var meilleure: FicheEntite = null
	var meilleur_ecart: int = -1
	for combattant in plateaux_occupants():
		if not combattant.est_vivant() or plateau.camp_de(combattant) == plateau.camp_de(attaquant):
			continue
		var ecart := plateau.distance_des_corps(
			plateau.origine_de(attaquant), plateau.taille_de(attaquant),
			plateau.origine_de(combattant), plateau.taille_de(combattant)
		)
		if meilleur_ecart < 0 or ecart < meilleur_ecart:
			meilleur_ecart = ecart
			meilleure = combattant
	return meilleure


## ==============================================================================
## LES EFFETS DE LA CASE OÙ L'ON SE TIENT
## ==============================================================================
## Le sol porte ses effets, et les reprend. Le branchement tient en deux appels : ce que la case déclare est lu par
## `EffetsDuTerrain` (qui ne connaît ni écran ni combattant), les effets sont jugés par `ApplicationEffets` (le
## chemin du piège, du sort et de l'autel), et l'écran ne fait que dire les phrases.
##
## Appelé à chaque pas ET au début de chaque tour : c'est idempotent (voir `EffetsDuTerrain.rafraichir_le_sol`), et
## c'est le début de tour qui rattrape le déploiement — là, personne ne « marche » sur sa case.
func _rafraichir_le_sol(unite: FicheEntite) -> void:
	if unite == null or plateau == null:
		return
	for phrase in effets_du_terrain.rafraichir_le_sol(unite, plateau, regles):
		_dire(phrase)


## L'événement d'une case, une seule fois par combat — et dans cet ordre : LE SCRIPT D'ABORD, LES EFFETS ENSUITE.
##
## C'est l'écran qui tient l'ordre et la mémoire, et c'est voulu : lui seul peut jouer un script (attendre des
## phrases, faire naître des unités, parler au joueur) et poser une question au joueur. La règle, elle, ne sait que
## ce que la case déclare.
##
## La case est marquée avant que quoi que ce soit soit joué : un événement qui fait arriver des renforts ne doit pas
## se rejouer parce qu'un effet a échoué derrière.
func _declencher_l_evenement_du_sol(unite: FicheEntite) -> void:
	if unite == null or plateau == null:
		return
	var case_visee := plateau.origine_de(unite)
	if not EffetsDuTerrain.a_quelque_chose_a_declencher(plateau, case_visee):
		return
	if effets_du_terrain.a_deja_declenche(case_visee):
		return
	effets_du_terrain.marquer_declenchee(case_visee)

	# 1. LE SCRIPT — un texte, des renforts, une porte qui s'ouvre : c'est le patron que la fiche de la case nomme.
	await _jouer_le_script_du_sol(unite, case_visee)

	# 2. PUIS LES EFFETS DE LA CASE. Pour un OBJET, on demande AVANT : la place se libère avant que l'objet soit
	#    donné.
	await _faire_de_la_place_pour_les_objets(unite, case_visee)
	for phrase in effets_du_terrain.appliquer_l_evenement(unite, plateau, regles):
		_dire(phrase)


## Le script d'événement d'une case : son NOM est écrit sur la fiche du TYPE DE TERRAIN, et c'est le carrefour des
## patrons qui le joue (`Engine/patrons/patrons_de_mission.gd`, le même que les événements d'une mission, avec le
## déclencheur `UNE_CREATURE_ARRIVE`).
##
## On l'attend (`await`) : ce sont des COROUTINES — un script écrit au journal, attend le clic du joueur, ou fait
## naître des unités. Un nom que le moteur ne connaît pas ne fait rien, mais le dit.
##
## Le contexte est un dictionnaire : l'unité, la case, le plateau, l'écran — par qui un patron écrit au journal et
## fait naître ce qu'il veut — et le type de terrain, qui porte le décor et la couleur de la case.
func _jouer_le_script_du_sol(unite: FicheEntite, case_visee: Vector2i) -> void:
	var nom_du_script := EffetsDuTerrain.script_de(plateau, case_visee)
	if nom_du_script.is_empty():
		return
	if not PatronsDeMission.est_connu(nom_du_script):
		_dire(Traduction.texte("COMBAT_TACTIQUE_SCRIPT_DU_SOL_TEXT") % [
			str(case_visee), nom_du_script])
		return
	var contexte := {
		"unite": unite,
		"case": case_visee,
		"plateau": plateau,
		"ecran": self,
		"type_de_terrain": EffetsDuTerrain.type_de(plateau, case_visee),
		"declencheur": GameConstants.DeclencheurDeMission.UNE_CREATURE_ARRIVE,
	}
	await PatronsDeMission.jouer(GameConstants.DeclencheurDeMission.UNE_CREATURE_ARRIVE, nom_du_script, contexte)


## ==============================================================================
## LA QUESTION DE LA PLACE — « QUE JETTE-T-ON ? »
## ==============================================================================
## La question se pose avant que l'objet soit donné : jeter un objet APRÈS serait un remords. La règle
## (`Charge.peut_recevoir`) ne fait ensuite que constater la place libérée.
##
## Ce qu'on peut jeter : les objets du sac qui l'acceptent (`FicheItem.droppable` — un objet de quête ne se jette
## pas), et l'objet offert lui-même, qui est la réponse « non merci ». Un objet ÉQUIPÉ n'est pas dans le sac et n'est
## jamais proposé.
##
## La fonction reste SYNCHRONE quand elle n'a rien à demander, ce qui garde les essais du tour synchrones (même
## contrat que `_ouvrir_le_tour`).

## Les objets qu'on peut jeter dans ce sac, dans l'ordre où le sac les porte. Pure : c'est ce que la fenêtre
## affiche, et ce qu'un essai peut lire sans ouvrir quoi que ce soit.
func _les_objets_jetables(unite: FicheEntite) -> Array[FicheItem]:
	var jetables: Array[FicheItem] = []
	if unite == null:
		return jetables
	for objet_du_sac in unite.inventaire:
		var item: FicheItem = objet_du_sac
		if item != null and item.droppable:
			jetables.append(item)
	return jetables


## La question elle-même, pour chaque objet que la case offre : on ne demande que s'il n'y a pas la place, et on
## laisse tomber sans un mot dans le cas contraire.
func _faire_de_la_place_pour_les_objets(unite: FicheEntite, case_visee: Vector2i) -> void:
	for element in EffetsDuTerrain.evenement_de(plateau, case_visee):
		var effet: EffetCapacite = element
		if effet == null or effet.objet == null:
			continue
		if effet.type != GameConstants.Effect.OBJET:
			continue
		if Charge.peut_recevoir(unite, effet.objet):
			continue
		await _proposer_de_jeter(unite, effet.objet)


## Ouvre la fenêtre, et rend la main quand le joueur a répondu — ou quand il l'a refermée : renoncer est une réponse,
## et une partie ne se bloque jamais sur une question.
##
## On attend la fermeture et non le choix : la fenêtre se referme aussi quand on clique à côté. Le choix, lui,
## s'écrit dans `_objet_a_jeter` avant que la fenêtre se referme.
func _proposer_de_jeter(unite: FicheEntite, objet_offert: FicheItem) -> void:
	_objets_jetables = _les_objets_jetables(unite)
	_objet_a_jeter = null
	_unite_qui_prend = unite
	var fenetre := PopupMenu.new()
	fenetre.name = "QueJetteTOn"
	for i in _objets_jetables.size():
		fenetre.add_item(Traduction.texte("COMBAT_TACTIQUE_PROPOSER_DE_JETER_TEXT_JETER") % _objets_jetables[i].get_nom_affiche(), i)
	# L'objet offert est la dernière réponse : la refuser, c'est laisser la case telle quelle (l'effet le dira
	# lui-même au journal).
	fenetre.add_separator()
	fenetre.add_item(Traduction.texte("COMBAT_TACTIQUE_PROPOSER_DE_JETER_TEXT_RENONCER") % objet_offert.get_nom_affiche(), -1)
	fenetre.id_pressed.connect(_on_objet_a_jeter)
	add_child(fenetre)
	fenetre.popup_centered()
	await fenetre.popup_hide


## La réponse du joueur : l'identifiant est l'indice dans `_objets_jetables`, et -1 veut dire « je renonce ». On ne
## fait que jeter ici : le don de l'objet suit son cours, et c'est `ApplicationEffets` qui constatera la place.
func _on_objet_a_jeter(identifiant: int) -> void:
	if identifiant < 0 or identifiant >= _objets_jetables.size():
		_objet_a_jeter = null
		return
	var item: FicheItem = _objets_jetables[identifiant]
	_objet_a_jeter = item
	if _unite_qui_prend != null and item != null and _unite_qui_prend.retirer_item(item):
		_dire(Traduction.texte("COMBAT_TACTIQUE_OBJET_A_JETER_TEXT") % [_nom_colore(_unite_qui_prend), item.get_nom_affiche()])


## Pose une créature sur le plateau avec TOUT son profil de traversée : sa classe, sa race, son vol et sa nage.
## Seul chemin de pose de l'écran, pour qu'aucun appel n'oublie un des quatre traits que les terrains lisent.
func _poser_sur_le_plateau(combattant: FicheEntite, place: Vector2i, camp: int, taille: Vector2i) -> bool:
	return plateau.poser(
		combattant, place, camp, taille,
		ReglesTactiques.classe(combattant), ReglesTactiques.race(combattant),
		ReglesTactiques.can_fly(combattant), ReglesTactiques.can_swim(combattant)
	)


func _deplacer(combattant: FicheEntite, ou: Vector2i) -> void:
	var camp := plateau.camp_de(combattant)
	var taille := plateau.taille_de(combattant)
	var avant := plateau.origine_de(combattant)
	# Le trajet est demandé au plateau avant le déplacement, pendant que la créature est encore à sa place : c'est lui
	# qui décide de ce que l'image montrera — le chemin le plus court, qui contourne les murs et traverse les alliés
	# sans s'y arrêter.
	dernier_chemin = plateau.chemin_vers(
		avant, ou, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], combattant
	)
	# Le profil de traversée suit le corps : sans lui, la créature redevenait un monstre anonyme et piéton dès son
	# premier pas. Le plateau ne le connaît que parce qu'on le lui REPOSE avec le corps, et `ReglesTactiques` le traduit.
	plateau.retirer(combattant)
	if not _poser_sur_le_plateau(combattant, ou, camp, taille):
		# Un corps qui ne tient pas là où on le croyait : on le remet d'où il vient plutôt que de le perdre.
		_poser_sur_le_plateau(combattant, avant, camp, taille)
		return
	_deplacer_l_image(combattant)
	# Et le sol l'accueille : la case d'arrivée pose son effet STATIQUE — après avoir REPRIS celui de la case d'où
	# l'on vient —, puis son ÉVÉNEMENT se déclenche s'il n'a jamais eu lieu.
	_rafraichir_le_sol(combattant)
	_declencher_l_evenement_du_sol(combattant)


## Les règles d'abord, l'image ensuite : le plateau est déjà à jour quand le premier pas part, donc deux créatures
## ne peuvent jamais se croiser et la position réelle n'attend aucune animation. Ici on ne fait que MONTRER le
## trajet, une case à la fois.
func _deplacer_l_image(combattant: FicheEntite) -> void:
	if not sprites.has(combattant):
		return
	var sprite: Node2D = sprites[combattant]
	var etiquette: Label = null
	if etiquettes.has(combattant):
		etiquette = etiquettes[combattant]
	var taille := plateau.taille_de(combattant)

	# Aucun tween sans arbre (c'est une erreur du moteur), et aucun tween sans trajet : l'image saute alors à sa
	# place, ce qui est toujours mieux qu'une créature restée en arrière.
	if dernier_chemin.size() < 2 or not is_inside_tree():
		sprite.position = plateau.centre_du_corps_en_pixels(plateau.origine_de(combattant), taille)
		if etiquette != null:
			etiquette.position = _place_de_l_etiquette(combattant)
		return

	mouvement_en_cours = true
	# La marche se voit : la créature joue son clip de marche pendant le trajet, et c'est la fin du trajet — pas la
	# fin du clip — qui la ramène au repos (voir `_on_mouvement_termine`).
	_creature_en_mouvement = combattant
	# Elle connaît sa direction : c'est le PREMIER PAS du trajet qui la donne, et la règle choisit alors `walk_haut`,
	# `walk_bas` ou `walk_droite` — la gauche étant la droite retournée (voir `AnimationsDeCreature.orienter`). On ne
	# recoupe pas l'animation à chaque virage : un trajet en L garde sa démarche.
	var premier := AnimationsDeCreature.direction_du_pas(dernier_chemin[0], dernier_chemin[1])
	_animer(combattant, &"walk", premier)
	# Mais le regard, lui, suit le DERNIER pas : la démarche jouée pendant le trajet reste celle du premier pas,
	# tandis que le carnet garde le dernier, que le retour au repos relit (voir `_animer`, `_on_mouvement_termine`).
	# Sans cette ligne, un trajet en L se terminait sur le profil du premier pas. `AUCUNE` n'entre jamais dans le
	# carnet : un dernier pas sur place laisserait la valeur du premier.
	var dernier := AnimationsDeCreature.direction_du_pas(
		dernier_chemin[dernier_chemin.size() - 2], dernier_chemin[dernier_chemin.size() - 1]
	)
	if dernier != AnimationsDeCreature.Direction.AUCUNE:
		directions_animees[combattant] = dernier
	var tween := create_tween()
	for i in range(1, dernier_chemin.size()):
		var etape: Vector2i = dernier_chemin[i]
		tween.tween_property(
			sprite, "position", plateau.centre_du_corps_en_pixels(etape, taille), DUREE_PAR_CASE
		)
		if etiquette != null:
			# L'étiquette suit le même pas, sinon le nom resterait en arrière pendant que la créature avance.
			tween.parallel().tween_property(
				etiquette, "position", _place_de_l_etiquette_sur(etape, taille), DUREE_PAR_CASE
			)
	tween.finished.connect(_on_mouvement_termine)


func _on_mouvement_termine() -> void:
	mouvement_en_cours = false
	# Le trajet fini, la créature retombe au repos : une marche n'est pas un état où l'on reste, et c'est le mouvement
	# qui décide — un clip de marche qui s'achève au milieu du trajet laisserait la créature figée en pleine foulée
	# (voir `AnimationsDeCreature.est_passager`, qui exclut `walk`).
	if _creature_en_mouvement != null:
		_animer(_creature_en_mouvement, AnimationsDeCreature.REPOS)
		_creature_en_mouvement = null
	# La marche terminée, les boutons du tour redeviennent vivants (voir _mettre_les_boutons_a_jour).
	_mettre_les_boutons_a_jour()


## On attend le mouvement, pas une durée fixe : un tween n'est pas awaitable en lui-même, c'est son signal `finished`
## qui l'est — et le drapeau retombe à la fin de ce signal.
func _attendre_la_fin_du_mouvement() -> void:
	while mouvement_en_cours:
		await get_tree().process_frame


## ==============================================================================
## FRAPPER : NOS RÈGLES, RIEN QUE NOS RÈGLES
## ==============================================================================

## L'écran fait comme `combat.gd::executer_attaque_arme` : il interroge les règles (couche partagée `ActionsDeCombat`),
## applique les dégâts, rend l'absorption et annonce — rien n'est recalculé ici, pas un dé, pas une défense.
##
## Le centre d'un combattant, en pixels d'écran : origine de la carte + le côté d'une case. Un gros corps occupe
## plusieurs cases, on prend le centre de son EMPRISE, pas son coin.
func _centre_en_pixels(combattant: FicheEntite) -> Vector2:
	if plateau == null or combattant == null or not plateau.est_posee(combattant):
		return carte.position
	var origine: Vector2i = plateau.origine_de(combattant)
	var taille: Vector2i = plateau.taille_de(combattant)
	return carte.position + plateau.centre_du_corps_en_pixels(origine, taille)


## Quelle animation pour un coup : l'arme tenue l'emporte, la créature parle à défaut (voir FicheEntite.anim_tactical,
## et FicheItem.anim_tactical pour l'arme), comme pour `portee` et `_portee_de`.
## Les deux champs sont facultatifs : une fiche libre ou une arme sans animation rend `null`, et rien ne se joue.
func _l_animation_d_un_coup(attaquant: FicheEntite) -> PackedScene:
	if attaquant == null:
		return null
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme != null and arme.anim_tactical != null:
		return arme.anim_tactical
	return attaquant.anim_tactical


## L'animation d'un pouvoir sur le plateau : la lecture de la fiche se fait en deux temps — l'animation TACTIQUE
## (`anim_tactical`) d'abord, celle de l'autre écran (`effet_visuel`) ensuite, comme « l'arme tenue l'emporte, la
## créature parle à défaut » (voir `_l_animation_d_un_coup`). Un pouvoir qui ne déclare que la scène standard se voit
## donc dans les deux écrans. L'échelle est de toute façon celle du plateau (`ECHELLE_DES_EFFETS`), pas celle de la
## scène. L'écran classique, lui, continue de lire `effet_visuel` seul.
func _l_effet_d_un_pouvoir(cap: FicheCapacite) -> PackedScene:
	if cap == null:
		return null
	if cap.anim_tactical != null:
		return cap.anim_tactical
	return cap.effet_visuel


## Où se posent les effets d'un lancer, et combien. Deux façons de voir une zone (`FicheCapacite.impact_global`) :
##   • FAUX (le défaut) : UN IMPACT PAR CRÉATURE TOUCHÉE, posé SUR ELLE, et un projectile par créature visée, partant
##     du lanceur jusqu'à elle ;
##   • VRAI : UN SEUL impact, au CENTRE DE LA ZONE, grossi par sa taille (`CROISSANCE_DE_L_IMPACT_PAR_CASE`), et les
##     projectiles viennent jusqu'à ce centre.
##
## Aucun projectile ne part vers soi-même, ni quand la zone ne prend personne : seul l'impact se joue, et rien du
## tout s'il n'y a personne. Les victimes, jets, dégâts et états sont déjà résolus : `EFFETS_SIMULTANES_MAX` ne coupe
## que des images.
##
## `a_l_impact` (optionnel) : passé au PREMIER impact seulement, pour que le son d'effet d'une capacité sonne une
## fois et à l'impact (voir `EffetsVisuels.lancer`).
func _poser_les_effets(cap: FicheCapacite, prises: Array[FicheEntite], cases: Array[Vector2i],
		lanceur: FicheEntite, a_l_impact: Callable = Callable()) -> void:
	if cap == null or lanceur == null or prises.is_empty():
		return
	var impact := _l_effet_d_un_pouvoir(cap)
	var depuis := _centre_en_pixels(lanceur)
	var vitesse := _vitesse_des_effets()
	var par_cible := maxi(cap.projectiles_par_cible, 1)
	var echelle := ECHELLE_DES_EFFETS
	var cibles: Array[Vector2] = []

	if cap.impact_global:
		# Un seul point de chute : le centre de la zone (ou celui de la victime quand un clic n'a couvert aucune
		# case), et l'impact grandit avec le côté de ce qui a été couvert.
		cibles.append(_centre_des_cases(cases) if not cases.is_empty() else _centre_en_pixels(prises[0]))
		echelle = ECHELLE_DES_EFFETS * maxf(
			1.0, CROISSANCE_DE_L_IMPACT_PAR_CASE * float(_cote_des_cases(cases))
		)
	else:
		for prise in prises:
			if prise != null:
				cibles.append(_centre_en_pixels(prise))

	var poses := 0
	var delai := 0.0
	for ou in cibles:
		# Sur soi, rien ne vole : un projectile du lanceur vers lui-même ne veut rien dire.
		var projectile: PackedScene = null
		if cap.effet_de_projectile != null and not ou.is_equal_approx(depuis):
			projectile = cap.effet_de_projectile
		# Combien de fois on pose : le nombre de projectiles par cible quand quelque chose VOLE, une seule fois
		# sinon — répéter un impact sans projectile empilerait la même image au même endroit.
		var repetitions := par_cible if projectile != null else 1
		for _i in range(repetitions):
			if poses >= EFFETS_SIMULTANES_MAX:
				return
			# L'impact d'un pouvoir ne se tourne pas : c'est le projectile qui porte le geste, il part du lanceur tourné
			# vers sa cible, et l'impact se pose tel qu'il a été dessiné. Le coup d'arme, lui, garde son orientation
			# (voir `_frapper`) — la distinction est celle du GESTE (un coup) contre l'ATTERRISSAGE (un sort).
			# Le rappel d'impact ne va qu'au PREMIER : une salve de projectiles ne sonne son effet qu'une fois.
			_poser_un_effet(depuis, ou, projectile, impact, echelle, vitesse, delai, false,
				a_l_impact if poses == 0 else Callable())
			delai += DECALAGE_ENTRE_LES_EFFETS
			poses += 1


## Poser un effet, tout de suite ou après le décalage de la salve.
## Le tween est lié à l'écran (`bind_node`) : si le combat se termine pendant l'attente, le tween meurt avec lui et le
## rappel n'est jamais appelé. Un minuteur d'arbre finirait sa course et rappellerait la porte sur une scène libérée
## (voir EffetsVisuels.lancer, qui attache son tween à son projectile pour la même raison).
func _poser_un_effet(depuis: Vector2, jusqu_a: Vector2, projectile: PackedScene, impact: PackedScene,
		echelle: float, vitesse: float, delai: float, orienter_l_impact: bool,
		a_l_impact: Callable = Callable()) -> void:
	if delai <= 0.0:
		EffetsVisuels.lancer(self, projectile, impact, depuis, jusqu_a, echelle, vitesse, orienter_l_impact, a_l_impact)
		return
	var attente := create_tween()
	attente.bind_node(self)
	attente.tween_interval(delai)
	attente.tween_callback(func() -> void:
		EffetsVisuels.lancer(self, projectile, impact, depuis, jusqu_a, echelle, vitesse, orienter_l_impact, a_l_impact)
	)


## Le côté d'une zone, en cases, lu sur ses cases réelles — jamais sur `taille_de_zone` : c'est la règle
## (`ReglesTactiques.cases_d_une_forme`) qui décide de la forme rendue, et un MUR peut en couvrir plus long.
func _cote_des_cases(cases: Array[Vector2i]) -> int:
	if cases.is_empty():
		return 1
	var coin_min: Vector2i = cases[0]
	var coin_max: Vector2i = cases[0]
	for cellule in cases:
		coin_min.x = coin_min.x if coin_min.x < cellule.x else cellule.x
		coin_min.y = coin_min.y if coin_min.y < cellule.y else cellule.y
		coin_max.x = coin_max.x if coin_max.x > cellule.x else cellule.x
		coin_max.y = coin_max.y if coin_max.y > cellule.y else cellule.y
	return maxi(coin_max.x - coin_min.x, coin_max.y - coin_min.y) + 1


## La vitesse des animations de la grille — effets, projectiles et coups portés, pour tout le monde.
##
## Un seul endroit, lu par les deux portes qui posent un effet : le pouvoir (avec ou sans zone, projectile compris) et
## le coup porté, donc par les trois chemins que les deux camps partagent (`_lancer_sur`, `_poser_la_zone`,
## `_frapper`).
##
## Elle ne touche que les VFX : la marche d'un sprite se paie en `DUREE_PAR_CASE` (voir `_deplacer_l_image`), et la
## vitesse d'une créature en cases (`FicheEntite.get_pixels_par_seconde`) est une statistique de fiche.
func _vitesse_des_effets() -> float:
	return GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE


## Le clic droit sur un combattant ouvre sa fiche, comme dans le combat classique.
##
## La règle n'est pas recopiée, elle est reprise : un héros ouvre la même fiche que la taverne, en LECTURE SEULE
## (`PopupFichePerso.ouvrir(perso, true)`) ; une créature ouvre `PopupFicheAdversaire`, avec TOUT ouvert.
##
## ⭐⭐⭐ PAS D'IDENTIFICATION SUR LES PLATEAUX (demande de l'auteur) : ni le tactique ni le stratégique ne lancent
## de jet de connaissance, donc aucune fiche n'y est voilée — on passe le RANG MAXIMAL. Sans lui, la fiche lirait
## le bestiaire (`Identification.get_rang_connu`), que ces modes ne garnissent jamais eux-mêmes : une créature
## jamais combattue en classique montrerait « ??? » alors qu'aucun jet n'a eu lieu. Le combat classique, lui,
## ne passe aucun rang et laisse l'identification décider (voir combat.gd).
##
## Rien sous la souris, une case vide ou un décor : on rend `false`, et l'appelant annule la sélection.
func _ouvrir_la_fiche_sous_la_souris(position_pixels: Vector2) -> bool:
	if plateau == null:
		return false
	var cellule := plateau.case_de_pixels(position_pixels - carte.position)
	# `case_de_pixels` peut rendre n'importe quoi hors du plateau : on ne garde que du vrai.
	if not plateau.est_dans_la_carte(cellule):
		return false
	var occupe: Variant = plateau.unite_sur(cellule)
	if not (occupe is FicheEntite):
		return false
	var vise: FicheEntite = occupe

	# Être de mon camp se lit sur l'équipe, comme partout ailleurs dans cet écran.
	if equipe.has(vise):
		if popup_fiche_perso == null:
			return false
		# `true` = LECTURE SEULE : on lit la fiche d'un héros, on ne l'équipe pas en plein combat.
		popup_fiche_perso.ouvrir(vise, true)
		return true

	if _fiche_adversaire == null:
		_fiche_adversaire = PopupFicheAdversaire.new()
		add_child(_fiche_adversaire)
		_fiche_adversaire.z_index = 100
	# On l'ajoute avant de l'ouvrir : son `ouvrir` se recentre sur la taille de son hôte, et un panneau qui n'est pas
	# encore dans l'arbre n'a pas d'hôte à mesurer.
	# LE RANG MAXIMAL : les plateaux n'ont pas d'identification, la fiche est donc entière (voir le commentaire de
	# cette fonction).
	_fiche_adversaire.ouvrir(vise, DescriptionAdversaire.get_rang_maximal())
	return true


## Le telegraph d'une zone suit la visée : il apparaît pendant qu'on survole, et non au moment où la zone tombe.
##
## On déplace le même nœud au lieu d'en poser un neuf à chaque case, et l'orientation est AJOUTÉE à celle que la scène
## porte déjà (la rotation naturelle est retenue à la première pose).
##
## Comme à la pose : la FORME vient du pouvoir (`forme_de_zone`), l'ORIENTATION vient du geste — au PIED DU LANCEUR
## pour un cône, une ligne ou un mur, dont le pivot est la pointe —, et AU MILIEU DES CASES pour un carré ou un
## anneau, qui n'ont pas de direction.
func _suivre_la_zone_du_regard(cap: FicheCapacite) -> void:
	if cap == null or plateau == null or unite_active == null or case_survolee.x < 0:
		return
	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, _taille_de_zone(cap), case_survolee, plateau.origine_de(unite_active),
		_direction_du_mur(), plateau, _largeur_de_zone(cap)
	)
	var au_pied := (
		cap.forme_de_zone == GameConstants.FormeDeZone.CONE
		or cap.forme_de_zone == GameConstants.FormeDeZone.LINE
		or cap.forme_de_zone == GameConstants.FormeDeZone.WALL
	)
	var ou := _centre_en_pixels(unite_active) if au_pied else _centre_des_cases(cases)
	var direction := Vector2.ZERO
	if au_pied:
		var mur: Variant = _direction_du_mur()
		direction = (
			Vector2(mur.x, mur.y) if cap.forme_de_zone == GameConstants.FormeDeZone.WALL
			else _centre_des_cases(cases) - _centre_en_pixels(unite_active)
		)
	if is_instance_valid(telegraph_survole):
		var corps := telegraph_survole as Node2D
		corps.global_position = ou
		corps.rotation = telegraph_rotation_naturelle + direction.angle()
		return
	var telegraph := _le_telegraph_d_une_forme(cap.forme_de_zone)
	if telegraph == null:
		return
	# `jouer` AJOUTE l'angle à la rotation de la scène : on défait cette addition une fois pour la retenir.
	var premier := EffetsVisuels.jouer(self, telegraph, ou, direction, ECHELLE_DES_EFFETS)
	if premier is Node2D:
		telegraph_rotation_naturelle = (premier as Node2D).rotation - direction.angle()
	telegraph_survole = premier


## Le telegraph d'une forme de zone : la forme est LUE (GameConstants.FormeDeZone), jamais recopiée dans une donnée.
## Rend `null` pour une forme qui ne se joue pas au sol (une cible unique n'est pas une zone). Un `load` de scène
## absente rend `null` sans casser : ce n'est pas parce qu'un telegraph manque que le tour doit s'arrêter.
func _le_telegraph_d_une_forme(forme: GameConstants.FormeDeZone) -> PackedScene:
	var chemin := ""
	match forme:
		GameConstants.FormeDeZone.CONE:
			chemin = TELEGRAPH_DU_CONE
		GameConstants.FormeDeZone.LINE, GameConstants.FormeDeZone.WALL:
			chemin = TELEGRAPH_DE_LA_LIGNE
		# BLAST ET BURST SONT DES CARRÉS, PAS DES CERCLES : ils n'ont donc pas le telegraph du cercle — voir
		# TELEGRAPH_DU_CARRE, où vit tout ce qu'il y a à savoir.
		GameConstants.FormeDeZone.BLAST, GameConstants.FormeDeZone.BURST:
			chemin = TELEGRAPH_DU_CARRE
		GameConstants.FormeDeZone.EXPLOSION:
			chemin = TELEGRAPH_DE_L_ANNEAU
		_:
			return null
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as PackedScene


## Le centre d'un ensemble de cases, en pixels d'écran : le milieu de la zone, pas son coin. C'est ce qui pose un
## cercle au bon endroit même quand la forme est décalée par un mur ou par la carte.
func _centre_des_cases(cases: Array[Vector2i]) -> Vector2:
	if cases.is_empty():
		return carte.position
	var somme := Vector2.ZERO
	for cellule in cases:
		somme += plateau.centre_en_pixels(cellule)
	return carte.position + somme / float(cases.size())


## Ses coups, ceux de sa fiche : la règle est celle du couloir (voir Combat.calculer_action_ia, point 4 « Repli ») :
##   • l'ARME TENUE l'emporte : un combattant qui a un objet en main s'en sert, ses attaques naturelles restent à sa
##     fiche sans servir ;
##   • sinon la salve prend UNE attaque de base par coup, À TOUR DE RÔLE (`FicheEntite.get_attaque_de_base`) ;
##   • sans attaque déclarée — ou si celle du coup n'est pas payable — l'attaque par défaut de sa fiche
##     (`FicheCapacite.basic_attack` marque les attaques de base, colonne du classeur).
##
## On passe par le chemin du joueur (`pouvoir_choisi` puis `_lancer_sur`) : la garde, les phrases, l'effet visuel, la
## dépense de l'action et la fin du combat sont les mêmes.
func _porter_ses_coups(monstre: FicheEntite, cible: FicheEntite) -> bool:
	# La salve paie son action une fois, et une seule : chaque coup d'une attaque à plusieurs dés est le MÊME geste.
	# On vérifie le type de la première attaque — une arme ou l'attaque par défaut coûtent l'action STANDARD, une
	# attaque de base peut déclarer un autre type —, on paie une fois avant de commencer, et les coups à l'intérieur
	# ne repaient rien (`depenser = false`).
	var type_action: GameConstants.TypeAction = _type_action_du_coup_de_base(monstre)
	if not ActionsDeCombat.peut_payer_l_action(monstre, type_action, true):
		if monstre == unite_active:
			_dire(
				Traduction.texte("COMBAT_TACTIQUE_CACHER_TEXT_TOUR_CI")
				% [_nom_colore(monstre), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
			)
		return false
	if monstre == unite_active:
		_depenser_l_action(type_action)
	else:
		ActionsDeCombat.payer_l_action(monstre, type_action, true)
	# COMBAT D'ARMÉE : une créature qui attaque, c'est son GROUPE qui attaque — chaque vivant porte
	# l'attaque de base de la créature, et le journal donne le total et les pertes (voir
	# `_frapper_en_groupe`). Les sorts et capacités gardent leur chemin d'ici (traitement à part).
	if _mode_armee:
		# Le nombre de coups est celui du couloir (Combat.executer_et_annoncer_salve) : la formule
		# du système quand elle en a une (ReglesStrategiques.nombre_de_coups), sinon la table de
		# la créature et ses bonus conditionnels. Les coups de la main secondaire sont ajoutés par
		# `_frapper_en_groupe` (derniers coups, marqués `main_secondaire`).
		var coups_du_monstre: int = regles.nombre_de_coups(monstre, cible) if regles != null else 0
		if coups_du_monstre <= 0:
			coups_du_monstre = BonusConditionnels.nb_attaques_de_coup(monstre, cible)
		await _frapper_en_groupe(monstre, cible, maxi(1, coups_du_monstre))
		if not combat_fini and is_instance_valid(self):
			await _attendre_le_repos()
		return true
	var arme: FicheItem = monstre.equipement.get(GameConstants.SlotType.MAIN_D)
	var attaques: Array[FicheCapacite] = []
	if arme == null:
		attaques = monstre.get_attaques_de_base()
	if attaques.is_empty():
		_frapper(monstre, cible)
		if not combat_fini and is_instance_valid(self):
			await _attendre_le_repos()
		return true
	# Le nombre de coups est celui du couloir (Combat.executer_et_annoncer_salve) : les coups de la fiche, plus ceux
	# de la main secondaire (d20 seulement, et zéro partout ailleurs).
	# Le nombre peut venir du système : le mode stratégique le calcule par une formule sur les deux Vitesses (voir
	# ReglesStrategiques.nombre_de_coups), qui demande la cible — d'où l'appel ici. Il rend 0 quand il n'a pas
	# d'avis, et la table de la CLASSE reprend alors la main.
	var coups: int = regles.nombre_de_coups(monstre, cible) if regles != null else 0
	if coups <= 0:
		# Le nombre d'attaques a aussi sa cible conditionnelle : la porte du coup reçoit la créature qu'on frappe,
		# donc un « +1 coup contre les lances » devient vrai ici et seulement ici (voir
		# `BonusConditionnels.nb_attaques_de_coup`).
		coups = BonusConditionnels.nb_attaques_de_coup(monstre, cible) \
			+ monstre.get_attaques_de_la_main_secondaire()
	for coup in range(coups):
		if combat_fini or not is_instance_valid(self) or not monstre.est_vivant() or not cible.est_vivant():
			return true
		var attaque: FicheCapacite = attaques[posmod(coup, attaques.size())]
		if not monstre.peut_lancer(attaque):
			# Une attaque épuisée rend la main à l'attaque par défaut de la fiche : le coup part quand même.
			_frapper(monstre, cible)
			continue
		# Sur le plateau, le ciblage est la ZONE, pas le groupe du classique :
		# `ActionsDeCombat.le_coup_prend_le_groupe` est une règle du classeur (ENEMY_GROUP, ALL_ENEMY : des groupes de
		# joueurs, pas des cases) et n'a rien à faire ici. La règle est la forme du pouvoir (voir `_placement_de_zone`),
		# le filtre du plateau (self, ally, enemy, all — `cible_plateau`) et le chemin du joueur (`_poser_la_zone`,
		# donc `_lancer_sur`) : un cône prend ce qu'il couvre, une case unique ne prend qu'une créature.
		if _le_pouvoir_vise_une_zone(attaque):
			var ancre := _placement_de_zone(monstre, attaque)
			if ancre == Vector2i(-1, -1):
				# La zone ne se pose nulle part d'ici (ou ne prendrait personne) : la créature frappe plutôt que de
				# perdre son tour en silence, comme le pouvoir de zone (voir _jouer_le_monstre).
				await _frapper(monstre, cible)
				continue
			pouvoir_choisi = { "capacite": attaque }
			var posee := _poser_la_zone(ancre, false)
			pouvoir_choisi = {}
			if not posee:
				await _frapper(monstre, cible)
			continue
		pouvoir_choisi = { "capacite": attaque }
		_lancer_sur([cible] as Array[FicheEntite], [] as Array[Vector2i], false)
		pouvoir_choisi = {}
	# On laisse lire la salve, mais rien de plus pour un adversaire : sa salve s'enchaîne, et c'est la fin de son tour
	# qui s'arrête — un seul clic (voir `_jouer_le_monstre`, qui porte l'attente séparant deux monstres).
	if not combat_fini and is_instance_valid(self):
		await _attendre_le_repos()
	return true


## Le type d'action que coûte un coup de base : celui de l'attaque de base de la fiche quand elle frappe sans arme —
## une capacité peut donc coûter une action mineure ou être gratuite, comme un pouvoir —, et l'action STANDARD sinon
## (une arme tenue, ou une créature sans attaque déclarée). L'écran demande la valeur à la fiche.
func _type_action_du_coup_de_base(acteur: FicheEntite) -> GameConstants.TypeAction:
	if acteur == null:
		return GameConstants.TypeAction.STANDARD
	if acteur.equipement.get(GameConstants.SlotType.MAIN_D) == null:
		var attaques: Array[FicheCapacite] = acteur.get_attaques_de_base()
		if not attaques.is_empty() and attaques[0] != null:
			return attaques[0].type_action
	return GameConstants.TypeAction.STANDARD


## Les coups d'une action, quand le SYSTÈME en décide le nombre : un système qui a une formule
## (`ReglesCombat.nombre_de_coups`, qui rend 0 quand il n'a pas d'avis) en donne davantage, et chaque coup repasse par
## `_frapper`. Si `coups` vaut 1, c'est exactement un seul coup.
##
## On s'arrête dès que la cible tombe : `_frapper` interrogerait la règle pour frapper un corps, qui répondrait « ne
## peut rien faire ».
func _porter_les_coups_de_l_arme(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	# COMBAT D'ARMÉE : le pion entier frappe l'unité visée — une attaque de base par vivant, un
	# total de dégâts et un nombre de pertes au journal (voir `_frapper_en_groupe`). Hors de ce
	# mode, rien ne change : la salve de toujours.
	if _mode_armee:
		# Chaque membre du pion porte TOUS les coups de la créature : la formule du système quand
		# elle en a une, sinon `get_nb_attaques()` + ses bonus conditionnels (la table de la
		# classe : 4 attaques au niveau 20 pour un guerrier, par exemple). C'est la même règle
		# que la salve du couloir (`combat.gd::executer_et_annoncer_salve`).
		var coups_par_membre: int = regles.nombre_de_coups(attaquant, defenseur) if regles != null else 0
		if coups_par_membre <= 0:
			coups_par_membre = BonusConditionnels.nb_attaques_de_coup(attaquant, defenseur)
		await _frapper_en_groupe(attaquant, defenseur, maxi(1, coups_par_membre))
		return
	var coups: int = regles.nombre_de_coups(attaquant, defenseur) if regles != null else 0
	if coups <= 1:
		# `await` est obligatoire depuis la fenêtre d'un coup : chaque coup ouvre sa fenêtre et attend qu'on la
		# referme. Éteinte, `_frapper` n'attend rien.
		await _frapper(attaquant, defenseur)
		return
	for coup in coups:
		if combat_fini or not is_instance_valid(self) or not attaquant.est_vivant() or not defenseur.est_vivant():
			return
		await _frapper(attaquant, defenseur)


## ==============================================================================
## LE COMBAT D'ARMÉE : L'ATTAQUE DU GROUPE, LA RIPOSTE, LA PÉNALITÉ DU TIR AU CONTACT
## ==============================================================================
##
## Tout ce qui suit ne travaille qu'en mode TACTIQUE (`_mode_armee`) : le reste du plateau garde
## ses règles et son journal d'un coup par créature.

## Une attaque de GROUPE — chaque membre vivant de l'unité qui attaque porte ses attaques de base
## sur l'unité visée : `coups_par_membre` coups principaux (le nombre d'attaques de la créature,
## table de classe et bonus conditionnels compris), PLUS ses coups de la main secondaire (d20).
## Une riposte reste une seule attaque de base par membre. Le total des dégâts est réparti sur
## les membres de l'unité visée dans l'ordre, le surplus d'un coup achevant le suivant : quand le
## membre actif tombe, son remplaçant est promu par `_remplacer_le_membre_tombe` (même case,
## même rang dans l'ordre), et le nombre de pertes est compté. Le journal annonce le total, les
## pertes et le nombre d'attaques jetées.
##
## Ce que l'unité visée encaisse est courbé par la pénalité du tir au contact : voir
## `ReglesArmee.facteur_des_degats`. Une arme à distance maniée au contact fait la moitié des
## dégâts, sauf capacité spéciale (`FicheCapacite.ignore_la_penalite_de_contact`).
##
## Le journal n'est PAS celui d'un coup ordinaire : une seule ligne dit le total des dégâts et le
## nombre de pertes (voir `JournalDeCombat.ligne_attaque_en_groupe`). Après le coup, et sauf si
## c'est déjà une riposte, l'unité visée riposte si elle en a le droit
## (`_tenter_la_riposte_en_groupe`).
##
## Rend vrai quand l'attaque a été portée (même si elle n'a rien touché), faux si les convives
## ont quitté le combat avant.
func _frapper_en_groupe(
	attaquant: FicheEntite, defenseur: FicheEntite, coups_par_membre: int = 1,
	est_une_riposte: bool = false
) -> bool:
	if not _mode_armee or attaquant == null or defenseur == null or regles == null:
		return false
	if not attaquant.est_vivant() or not defenseur.est_vivant():
		return false
	var unite_attaquante := _unite_de(attaquant)
	var unite_defensee := _unite_de(defenseur)
	var attaquants: Array[FicheEntite] = [] as Array[FicheEntite]
	if unite_attaquante != null:
		attaquants = unite_attaquante.get_vivants()
	else:
		attaquants.append(attaquant)
	if attaquants.is_empty():
		return false

	# Les noms sont lus AVANT la résolution : la ligne dit le nombre qu'avait l'unité au moment
	# où elle a été frappée, pas celui qui reste après les pertes.
	var nom_attaquant := _nom_colore_du_pion(attaquant)
	var nom_defenseur := _nom_colore_du_pion(defenseur)
	var distance := plateau.distance_des_corps(
		plateau.origine_de(attaquant), plateau.taille_de(attaquant),
		plateau.origine_de(defenseur), plateau.taille_de(defenseur)
	)

	_animer(attaquant, &"attack", AnimationsDeCreature.direction_du_pas(
		plateau.origine_de(attaquant), plateau.origine_de(defenseur)))
	while mouvement_en_cours and is_instance_valid(self):
		await get_tree().process_frame
	if not is_instance_valid(self):
		return false

	var degats_totaux := 0
	var pertes := 0
	var coups_portes := 0
	var un_coup_a_touche := false
	var dernier_resultat: ResultatAttaque = null
	var dernier_membre: FicheEntite = null
	var coups_a_porter := maxi(1, coups_par_membre)

	for membre in attaquants:
		if combat_fini or not is_instance_valid(self):
			break
		if membre == null or not membre.est_vivant():
			continue
		# Les coups de la main secondaire viennent APRÈS les autres (d20 seulement, voir
		# FicheEntite.get_attaques_de_la_main_secondaire), comme dans la salve du couloir.
		# Une RIPOSTE reste une seule attaque de base au corps à corps : pas de main gauche.
		var secondaires := 0 if est_une_riposte else membre.get_attaques_de_la_main_secondaire()
		var coups_du_membre := coups_a_porter + maxi(0, secondaires)
		for coup in range(coups_du_membre):
			if combat_fini or not is_instance_valid(self):
				break
			var main_secondaire := coup >= coups_a_porter
			var cible_active: FicheEntite = _actif_de_l_unite_ou_repli(unite_defensee, defenseur)
			if cible_active == null or not cible_active.est_vivant():
				break
			# Le facteur est celui du MEMBRE qui frappe : les copies d'un groupe partagent tout,
			# mais un membre né en cours de route pourrait porter une autre arme.
			var facteur := ReglesArmee.facteur_des_degats(membre, distance)
			coups_portes += 1
			var resultat: ResultatAttaque = regles.resoudre_attaque(membre, cible_active, main_secondaire)
			if resultat == null or not resultat.valide:
				continue
			if not resultat.a_touche():
				continue
			un_coup_a_touche = true
			dernier_resultat = resultat
			dernier_membre = membre
			var degats_du_coup := ReglesArmee.appliquer_le_facteur(resultat.degats, facteur)
			if degats_du_coup > 0:
				degats_totaux += degats_du_coup
				pertes += _repartir_les_degats_sur_l_unite(unite_defensee, cible_active, degats_du_coup)
			if resultat.soins > 0:
				cible_active.rendre_pv(resultat.soins)
			if not _l_unite_est_encore_debout(unite_defensee, defenseur):
				break
		if not _l_unite_est_encore_debout(unite_defensee, defenseur):
			break

	# L'ÉTAT qu'une arme ou une morsure inflige : une seule fois, sur le membre qui tient encore
	# debout en face, comme un coup ordinaire l'aurait fait.
	if un_coup_a_touche and dernier_resultat != null and dernier_membre != null:
		var cible_encore := _actif_de_l_unite_ou_repli(unite_defensee, defenseur)
		if cible_encore != null and cible_encore.est_vivant():
			var phrase_etat := ActionsDeCombat.appliquer_l_etat_de_l_attaque(
				dernier_membre, cible_encore, dernier_resultat)
			if not phrase_etat.is_empty():
				_dire(phrase_etat)
			_animer(cible_encore, &"hurt")

	var cible_vivante := _l_unite_est_encore_debout(unite_defensee, defenseur)
	if est_une_riposte:
		var restantes := -1
		if unite_attaquante != null:
			restantes = unite_attaquante.ripostes_restantes
		_dire(JournalDeCombat.ligne_riposte_en_groupe(
			nom_attaquant, nom_defenseur, degats_totaux, pertes, cible_vivante, restantes,
			coups_portes
		))
	else:
		_dire(JournalDeCombat.ligne_attaque_en_groupe(
			nom_attaquant, nom_defenseur, degats_totaux, pertes, cible_vivante, coups_portes
		))
	_rafraichir_les_etiquettes()

	# La RIPOSTE de l'unité attaquée : une seule par attaque reçue, dans le contact seulement,
	# et jamais une riposte sur une riposte.
	if not est_une_riposte:
		await _tenter_la_riposte_en_groupe(unite_attaquante, unite_defensee, distance)
	return true


## L'unité attaquée a-t-elle le droit de répondre ? Trois conditions, et rien d'autre :
## elle est encore là (des vivants et au moins une riposte en réserve — voir `UniteGroupee`),
## l'attaque est venue AU CONTACT (`GameConstants.CASES_DU_CONTACT`), et l'attaquant est encore
## là pour recevoir la réponse. Une riposte ne se riposte pas : c'est toujours une attaque de base
## au corps à corps, une par membre vivant (`coups_par_membre` = 1).
func _tenter_la_riposte_en_groupe(
	unite_attaquante: UniteGroupee, unite_defensee: UniteGroupee, distance: int
) -> void:
	if not _mode_armee or unite_attaquante == null or unite_defensee == null:
		return
	if distance > GameConstants.CASES_DU_CONTACT:
		return
	if unite_attaquante.est_eliminee() or unite_defensee.est_eliminee():
		return
	if not unite_defensee.consommer_une_riposte():
		return
	var riposteur := unite_defensee.get_actif()
	var victime := unite_attaquante.get_actif()
	if riposteur == null or victime == null:
		return
	await _frapper_en_groupe(riposteur, victime, 1, true)


## Répartit des dégâts sur une unité groupée, du membre actif vers les suivants : le surplus
## d'un coup qui acheve un membre passe au suivant (le style « un groupe, une réserve de PV par
## tête » du combat d'armée). Rend le nombre de pertes causées, et met le pion à jour par les
## mêmes portes que tous les morts du plateau (`_remplacer_le_membre_tombe` pour un relais,
## `_laisser_le_corps` pour le dernier tombé, qui reste alors en cadavre).
##
## `cible` est le membre visé quand il n'y a PAS d'unité groupée (un allié invoqué seul) : il
## encaisse tout, comme un coup ordinaire.
func _repartir_les_degats_sur_l_unite(
	unite: UniteGroupee, cible: FicheEntite, degats: int
) -> int:
	var restant := maxi(0, degats)
	if restant <= 0:
		return 0
	if unite == null:
		if cible == null or not cible.est_vivant():
			return 0
		cible.subir_degats(restant)
		if not cible.est_vivant():
			_laisser_le_corps(cible)
			return 1
		return 0
	var pertes := 0
	while restant > 0 and not unite.est_eliminee():
		var actif := unite.get_actif()
		if actif == null:
			break
		var pv_avant := actif.pv_actuels
		actif.subir_degats(restant)
		if not actif.est_vivant():
			# Le surplus du coup ne se perd pas : il tombe sur le membre suivant.
			restant = maxi(0, restant - maxi(0, pv_avant))
			pertes += 1
			if not _remplacer_le_membre_tombe(actif):
				# Dernier membre : le corps reste, grisé, comme pour toute créature tombée.
				_laisser_le_corps(actif)
		else:
			restant = 0
	_rafraichir_les_etiquettes()
	return pertes


## Le membre qui tient encore le pion d'une unité — ou la fiche elle-même quand il n'y a pas
## d'unité groupée (hors mode armée, allié né seul). Null quand plus personne ne tient.
func _actif_de_l_unite_ou_repli(unite: UniteGroupee, repli: FicheEntite) -> FicheEntite:
	if unite != null:
		return unite.get_actif()
	if repli != null and repli.est_vivant():
		return repli
	return null


## L'unité est-elle encore debout ? Toujours la même question, avec ou sans unité groupée.
func _l_unite_est_encore_debout(unite: UniteGroupee, repli: FicheEntite) -> bool:
	if unite != null:
		return not unite.est_eliminee()
	return repli != null and repli.est_vivant()


## La donnée qui a porté ce coup — l'arme tenue, ou l'attaque de base sinon. C'est elle qui peut annoncer une
## contre-attaque (voir `ReglesStrategiques.la_source_ouvre_une_riposte`).
##
## L'arme passe en premier, et c'est l'ordre du coup lui-même : `ActionsDeCombat.resoudre_un_coup` frappe avec l'arme
## équipée dès qu'il y en a une, et ne retombe sur une attaque de base que sans arme.
func _la_source_du_coup(attaquant: FicheEntite) -> Variant:
	if attaquant == null:
		return null
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme != null:
		return arme
	for attaque in attaquant.get_attaques_de_base():
		if ReglesStrategiques.la_source_ouvre_une_riposte(attaque):
			return attaque
	return null


## La contre-attaque (voir `ReglesStrategiques.ouvre_une_contre_attaque` pour ce qui la déclenche, et
## `FicheItem.riposte_active` / `FicheCapacite.riposte_active` pour le drapeau qui la demande).
##
## Elle se joue dans la passe du coup reçu : le défenseur devient l'attaquant et frappe avec son geste et son verdict,
## sa ligne s'ajoutant sous celle du coup reçu — le joueur ne clique qu'une fois, à la fin de l'échange. L'ordre est
## celui de tout coup dans ce fichier (voir `_frapper`) : souffle, vérification que les deux sont vivants, résolution
## (rôles inversés), gestes, impact, fenêtre qui joue le geste inversé, puis la ligne au journal.
##
## Elle n'ouvre aucune seconde contre-attaque : elle appelle `resoudre_un_coup` directement, jamais `_frapper`. Et
## elle ne dit rien quand elle n'a pas lieu d'être : c'est la règle qui juge, sans délai, ligne ni animation.
func _jouer_la_contre_attaque(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	var distance := plateau.distance_des_corps(
		plateau.origine_de(attaquant), plateau.taille_de(attaquant),
		plateau.origine_de(defenseur), plateau.taille_de(defenseur)
	)
	if not ReglesStrategiques.ouvre_une_contre_attaque(
			attaquant, defenseur, _la_source_du_coup(attaquant), distance, false):
		return

	# Le souffle (voir SOUFFLE_AVANT_LA_CONTRE_ATTAQUE) : c'est lui qui sépare les deux coups à l'œil.
	if SOUFFLE_AVANT_LA_CONTRE_ATTAQUE > 0.0:
		await get_tree().create_timer(SOUFFLE_AVANT_LA_CONTRE_ATTAQUE).timeout
	# Et on revérifie après le souffle, comme les salves : le premier coup a pu tuer l'un des deux, ou le combat
	# s'arrêter pendant l'attente (voir `_porter_ses_coups`).
	if combat_fini or not is_instance_valid(self) or not attaquant.est_vivant() or not defenseur.est_vivant():
		return

	# Le second jet, rôles inversés. `resoudre_un_coup` APPLIQUE les dégâts : cette ligne est la dernière occasion de
	# savoir ce que l'attaquant valait, et c'est cette valeur que la fenêtre montre jusqu'à l'impact.
	var riposte := ActionsDeCombat.resoudre_un_coup(regles, defenseur, attaquant)
	var resultat: Variant = riposte["resultat"]
	if not bool(riposte["valide"]):
		return

	# Et la ligne se compose comme tout coup, avec les deux noms échangés : c'est le défenseur qui attaque, le lecteur
	# du journal voit la RÉPONSE du camp d'en face.
	var params_du_classeur: ParametresD100 = null
	if regles is ReglesD100:
		params_du_classeur = (regles as ReglesD100).parametres_de(null)
	var ligne := JournalDeCombat.ligne_attaque(
		_nom_colore(defenseur),
		_nom_colore(attaquant),
		resultat,
		regles.texte_attaque(defenseur),
		attaquant.est_vivant(),
		false,
		"",
		params_du_classeur
	)

	# Les deux gestes se voient avant de se lire, comme au coup ordinaire : le défenseur joue son attaque, l'attaquant
	# encaisse — et s'il vient de tomber, c'est son clip de mort (`riposte["tombe"]`, relu après la résolution).
	_animer(defenseur, &"attack", AnimationsDeCreature.direction_du_pas(
		plateau.origine_de(defenseur), plateau.origine_de(attaquant)))
	# Un mort par contre-attaque passe par la même porte que tous les autres : `_laisser_le_corps` grise l'image (le
	# mort reste sur sa case en témoignage), joue son clip de mort et l'APPREND au plateau — un gisant se franchit mais
	# ne se ferme plus (`PlateauTactique.laisser_le_corps`). Sans elle, le tué par riposte restait en couleurs, debout,
	# et bloquait son passage comme un vivant.
	if bool(riposte["tombe"]):
		_laisser_le_corps(attaquant)
	else:
		_animer(attaquant, &"hurt")
	# Et le projectile part de l'arme du défenseur, vers l'attaquant : un archer qui riposte tire, il ne touche pas.
	var arme: FicheItem = defenseur.get_arme_equipee()
	var projectile: PackedScene = null if arme == null else arme.effet_de_projectile
	var par_coup := 1 if arme == null else maxi(arme.projectiles_par_cible, 1)
	var repetitions := par_coup if projectile != null else 1
	var delai := 0.0
	for _i in range(mini(repetitions, EFFETS_SIMULTANES_MAX)):
		_poser_un_effet(
			_centre_en_pixels(defenseur),
			_centre_en_pixels(attaquant),
			projectile,
			_l_animation_d_un_coup(defenseur),
			ECHELLE_DES_EFFETS,
			_vitesse_des_effets(),
			delai,
			true
		)
		delai += DECALAGE_ENTRE_LES_EFFETS

	# Et le duel montre la RIPOSTE, pas le coup reçu : la fenêtre reçoit le verdict de la contre-attaque et joue les
	# gestes rôles inversés (le booléen de `jouer_les_gestes`, voir PopupDuCoup). Le verdict précédent est déjà écrit
	# au journal, juste au-dessus.
	# `fenetre_du_coup` est le RÉGLAGE et `_fenetre_du_coup` la FENÊTRE : la contre-attaque ne se montre que si
	# l'écran se sert du duel. La ligne de journal, elle, part dans tous les cas.
	if fenetre_du_coup and _fenetre_du_coup != null:
		_fenetre_du_coup.montrer_le_resultat(ligne)
		_fenetre_du_coup.jouer_les_gestes(
			bool(riposte["touche"]), bool(riposte["tombe"]), bool(riposte["critique"]), distance, true
		)
		await _fenetre_du_coup.attendre_l_instant_du_coup()
	_dire(ligne)


func _frapper(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	# La vie de la cible est photographiée avant le coup, seul moment où elle existe encore. `resoudre_un_coup`
	# APPLIQUE les dégâts : la ligne suivante est la dernière occasion de savoir ce que la cible valait, et c'est
	# cette valeur que la fenêtre montre jusqu'à l'instant de l'impact.
	var pv_avant_la_touche := defenseur.pv_actuels
	var coup := ActionsDeCombat.resoudre_un_coup(regles, attaquant, defenseur)
	var resultat: Variant = coup["resultat"]

	if not bool(coup["valide"]):
		_dire(Traduction.texte("COMBAT_TACTIQUE_FRAPPER_TEXT_PEUT_RIEN") % [_nom_colore(attaquant), _nom_colore(defenseur)])
		return

	# La ligne du coup est composée ici, une seule fois, pour deux destinations : la fenêtre l'affiche entre les deux
	# infocards, le journal l'écrit à sa place — la même chaîne, donc le même coup aux deux endroits. Elle se compose
	# maintenant, pas plus bas : la fenêtre s'ouvre avant que le coup soit joué et a besoin du verdict dès ce moment ;
	# `resoudre_un_coup` a déjà appliqué les dégâts, et `defenseur.est_vivant()` est relu après eux, sans quoi la marque
	# « (mort) » n'arriverait jamais à temps.
	#
	# L'écran ne lui passe que ce qu'il est seul à savoir : les noms déjà colorés (voir `_nom_colore`) et l'état de la
	# cible. Le détail des dégâts suit quand le combat est celui du classeur : une attaque d'arme n'a pas de pouvoir à
	# elle, sa formule est celle du classeur.
	var params_du_classeur: ParametresD100 = null
	if regles is ReglesD100:
		params_du_classeur = (regles as ReglesD100).parametres_de(null)
	var ligne := JournalDeCombat.ligne_attaque(
		_nom_colore(attaquant),
		_nom_colore(defenseur),
		resultat,
		regles.texte_attaque(attaquant),
		defenseur.est_vivant(),
		false,
		"",
		params_du_classeur
	)

	# On attend d'abord ce que la carte montre : la CARTE joue son action (le trajet, puis le coup), PUIS le duel
	# s'ouvre, PUIS le journal raconte — la fenêtre ne peut pas se poser tant qu'une image marche.
	#
	# On attend le mouvement, pas une durée fixe (voir `mouvement_en_cours`, que `_on_mouvement_termine` fait
	# retomber) : une créature dont l'image saute à sa case (aucun tween, voir `_deplacer_l_image`) ne fait rien
	# attendre.
	while mouvement_en_cours and is_instance_valid(self):
		await get_tree().process_frame
	if not is_instance_valid(self):
		return

	# La fenêtre s'ouvre plus bas, après l'action de la carte : la carte frappe d'abord, et c'est seulement ensuite
	# que le duel se pose, avant le journal.

	# Les deux gestes se voient avant de se lire : l'attaquant joue son clip d'attaque, la cible encaisse le sien — et
	# si elle vient de tomber, c'est son clip de mort. Après la résolution, jamais avant : c'est elle qui dit qui tombe
	# (`coup["tombe"]`), et un coup refusé ne joue rien.
	_animer(attaquant, &"attack", AnimationsDeCreature.direction_du_pas(
		plateau.origine_de(attaquant), plateau.origine_de(defenseur)))
	_animer(defenseur, &"die" if bool(coup["tombe"]) else &"hurt")

	# Le coup se voit avant de se lire. L'effet se pose SUR le défenseur — c'est là qu'un coup porte — et il est
	# ORIENTÉ vers lui, de l'attaquant au défenseur. L'orientation n'est demandée que pour un geste directionnel : une
	# aura d'état n'en a pas (voir EffetsVisuels, dont le défaut ne tourne rien du tout).
	# Sans projectile, la porte pose l'impact sur place, même position, même échelle, même orientation (elle calcule
	# elle-même la direction). Le nombre de projectiles est purement visuel (voir `FicheItem.projectiles_par_cible`) :
	# le coup n'est porté qu'UNE fois.
	var arme: FicheItem = attaquant.get_arme_equipee()
	var projectile: PackedScene = null if arme == null else arme.effet_de_projectile
	var par_coup := 1 if arme == null else maxi(arme.projectiles_par_cible, 1)
	var repetitions := par_coup if projectile != null else 1
	var delai := 0.0
	for _i in range(mini(repetitions, EFFETS_SIMULTANES_MAX)):
		_poser_un_effet(
			_centre_en_pixels(attaquant),
			_centre_en_pixels(defenseur),
			projectile,
			_l_animation_d_un_coup(attaquant),
			ECHELLE_DES_EFFETS,
			_vitesse_des_effets(),
			delai,
			# Le coup garde son orientation (une entaille part du bon côté). C'est le seul endroit qui la demande :
			# un IMPACT DE POUVOIR se pose sans orientation, le projectile portant le geste (voir `_poser_les_effets`,
			# et EffetsVisuels.lancer::orienter_l_impact).
			true
		)
		delai += DECALAGE_ENTRE_LES_EFFETS

	# La fenêtre s'ouvre après l'action de la carte, et elle attend son clic. L'ordre est celui du jeu d'où vient cette
	# fenêtre : la CARTE a déjà joué (le trajet, le geste d'attaque, la touche encaissée, l'effet du coup) ; la
	# FENÊTRE se pose alors et montre ce que le combat a jugé (esquive d'en face et arme tenue compris, calculés sur
	# l'état d'AVANT le coup), le duel se joue dans la foulée ; le joueur lit, clique, et le tour reprend ; et le
	# JOURNAL raconte à l'instant du coup, quand la hache descend.
	#
	# Et l'attente du clic ne vaut que pour les coups des SIENS : pendant la phase des monstres, le joueur n'a plus la
	# main, et s'il ne clique pas, leur tour ne se terminerait jamais. Un coup de monstre MONTRE donc sa fenêtre et
	# continue ; c'est le clic qui suit (`_attendre_le_clic`) qui la referme aussi.
	#
	# La distance du coup se mesure ici, avant d'ouvrir : elle sert deux fois — elle dit à la fenêtre si les deux corps
	# se rapprochent (`PopupDuCoup.ouvrir`) et quel geste se joue (`jouer_les_gestes`, voir
	# GameConstants.CASES_DU_CONTACT). C'est la distance entre les deux corps, et non la portée de l'arme : la même
	# hache frappe à une case et se jette à deux, et c'est le plateau qui sait où sont les deux corps.
	var distance_du_coup := plateau.distance_des_corps(
		plateau.origine_de(attaquant), plateau.taille_de(attaquant),
		plateau.origine_de(defenseur), plateau.taille_de(defenseur)
	)
	if fenetre_du_coup and _ouvrir_la_fenetre_du_coup(attaquant, defenseur, pv_avant_la_touche, distance_du_coup):
		# La fenêtre reçoit le verdict à son ouverture, mais ne l'écrit qu'à l'instant du coup : le coup est résolu
		# depuis le début de cette fonction, il ne s'annonce pas avant d'avoir porté (voir
		# `PopupDuCoup.montrer_le_resultat`, qui le garde, et `_ecrire_le_verdict`).
		_fenetre_du_coup.montrer_le_resultat(ligne)
		# Le duel se joue fenêtre ouverte, avant l'attente du clic, donc dans la même foulée que l'ouverture : c'est la
		# fenêtre qui décide quand sa réaction tombe (voir `attendre_l_instant_du_coup`), et sans série à regarder elle
		# rend la main sans suspendre — `_frapper` reste synchrone pour les essais.
		#
		# Le verdict est passé en entier (`tombe` compris, et le CRITIQUE par `coup["critique"]`, voir
		# `ActionsDeCombat.resoudre_un_coup`) : c'est l'écran, seul à le connaître, qui le transmet, et le repli sur
		# `idle` vit dans `AnimationsDeCreature`.
		#
		# La même distance décide du geste : au contact l'arme frappe, au-delà elle est LANCÉE (voir
		# GameConstants.CASES_DU_CONTACT). Elle est mesurée plus haut, avant l'ouverture, parce que la fenêtre s'en sert
		# aussi pour sa mise en place.
		_fenetre_du_coup.jouer_les_gestes(
			bool(coup["touche"]), bool(coup["tombe"]), bool(coup["critique"]), distance_du_coup
		)
		# Le journal raconte le coup à l'instant où il porte, et non après le clic. L'attente est celle de la fenêtre
		# (`attendre_l_instant_du_coup`) et pas un signal : l'écran des héros attend aussi le clic juste après, et un
		# clic pendant l'animation rendrait le second signal impossible à attendre. Sans geste à regarder, elle ne
		# suspend rien.
		await _fenetre_du_coup.attendre_l_instant_du_coup()
		_dire(ligne)
		# Et le défenseur répond, fenêtre encore ouverte : c'est ici, et nulle part ailleurs, que la contre-attaque se
		# joue — après le récit du coup reçu, avant l'attente du clic. Il n'y a toujours qu'un seul clic, celui du bas,
		# qui referme la fenêtre une fois l'échange entier raconté.
		await _jouer_la_contre_attaque(attaquant, defenseur)
		if _est_du_cote_des_heros(attaquant):
			await _fenetre_du_coup.ferme
	else:
		# Sans fenêtre (un système de combat sans pourcentages, une fenêtre désactivée), il n'y a aucun instant à
		# attendre : la ligne part tout de suite.
		_dire(ligne)
		# Et la contre-attaque a lieu même ici : elle ne doit rien à la fenêtre, c'est une règle du mode (elle n'y perd
		# que ses gestes).
		await _jouer_la_contre_attaque(attaquant, defenseur)

	if bool(coup["touche"]):
		# L'état qu'une arme inflige — l'épée empoisonnée, les crocs venimeux, la morsure glaciale : la même règle que
		# l'écran de combat d'origine, appelée par la couche partagée.
		var phrase_etat := ActionsDeCombat.appliquer_l_etat_de_l_attaque(attaquant, defenseur, resultat)
		if not phrase_etat.is_empty():
			_dire(phrase_etat)

	# Cette ligne reste, et n'est pas un doublon du journal : le journal dit « (mort) » dans la ligne du coup, mais
	# c'est le plateau qui change ensuite — l'image se grise et le corps reste sur sa case (voir `_laisser_le_corps`).
	if bool(coup["tombe"]):
		_dire(Traduction.texte("COMBAT_TACTIQUE_SUR_TEXT_EFFONDRE") % _nom_colore(defenseur))
		_laisser_le_corps(defenseur)
	_rafraichir_les_etiquettes()


## Ce que l'écran répond quand on clique quelqu'un qu'on ne peut pas frapper : l'écart et l'allonge sont lus sur le
## plateau et sur l'arme tenue, et le message dit quoi faire (approcher par une case bleue).
func _expliquer_le_refus(vise: FicheEntite) -> void:
	if not vise.est_vivant():
		_dire(Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_DU_POUVOIR_INVALID_VIVANT") % _nom_colore(vise))
		return
	if plateau.camp_de(vise) == plateau.camp_de(unite_active):
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_INVALID_VOTRES_CREATURE")
			% _nom_colore(vise)
		)
		return
	var portee := _portee_de(unite_active)
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(unite_active), plateau.taille_de(unite_active),
		plateau.origine_de(vise), plateau.taille_de(vise)
	)
	# Trop près se dit aussi : depuis que l'intervalle a un BAS, cliquer un voisin de trop ne peut plus répondre
	# « approchez-vous ». Le silence serait pire encore : le joueur cliquerait une cible que rien n'explique.
	var minimum := ReglesStrategiques.portee_minimale_de(unite_active)
	if ecart < minimum:
		_dire(
			Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_INVALID_2")
			% [_nom_colore(vise), ecart, minimum]
		)
		return
	_dire(
		Traduction.texte("COMBAT_TACTIQUE_EXPLIQUER_LE_REFUS_INVALID_3")
		% [_nom_colore(vise), ecart, portee]
	)


## Le journal garde un historique : chaque phrase s'AJOUTE au lieu de remplacer la précédente (voir
## `_construire_le_panneau_de_droite`), et la mémoire est plafonnée à LIGNES_JOURNAL_MAX, coupée par le DÉBUT
## (combat.gd::_log fait de même).
##
## Le tour d'un monstre s'arrête ici et attend le clic du joueur, comme l'écran classique (voir
## Scenes/Battle/combat.gd::_log_et_attendre). La trame de sécurité est nécessaire : `await validation_log_recue`
## reprend dans l'émission du signal, donc sans elle le clic qui vient de fermer une attente en fermerait une seconde.
##
## Les lignes d'un adversaire ne demandent pas de clic : cette porte sert les lignes d'une ACTION (ce qui défile
## pendant qu'un adversaire joue), `_attendre_le_clic` sert ce que le joueur doit voir s'arrêter. Appelants : les
## quatre lignes d'ouverture d'un tour (`_ouvrir_le_tour`), `dire`, la ligne du placement hybride et
## `_porter_ses_coups` ; le déplacement n'attend rien.
func _attendre_le_repos() -> void:
	if unite_active != null and not _est_un_heros(unite_active):
		return
	await _attendre_le_clic()


## La porte du clic, et le seul endroit qui demande quelque chose au joueur sur la grille.
##
## Elle s'ouvre après le dernier mot : tant que les dernières lignes ont défilé, l'attente suivante passerait sans que
## personne ne l'ait lue. Et un combat qui se termine pendant l'attente ne l'ouvre pas : on ne fait pas attendre un
## clic sur un combat fini.
func _attendre_le_clic() -> void:
	if combat_fini or not is_instance_valid(self):
		return
	# Le clic entre les lignes est un réglage (`GameConstants.CLIC_A_CHAQUE_ACTION`), la règle de l'écran classique (voir
	# combat.gd::_log_et_attendre). Éteint, on ne demande rien : ni clic, ni indicateur — un battement de
	# `PAUSE_ENTRE_LES_ACTIONS` sépare alors les lignes. Les CHOIX du joueur sur la grille (déplacer, viser, lancer)
	# restent des clics : ce réglage ne porte que sur l'attente entre deux lignes de journal.
	if not GameConstants.CLIC_A_CHAQUE_ACTION:
		await get_tree().create_timer(GameConstants.PAUSE_ENTRE_LES_ACTIONS).timeout
		return
	await get_tree().process_frame
	if combat_fini or not is_instance_valid(self):
		return
	en_attente_validation = true
	if indicateur_attente != null:
		indicateur_attente.visible = true
	await validation_log_recue
	if not is_instance_valid(self):
		return
	en_attente_validation = false
	if indicateur_attente != null:
		indicateur_attente.visible = false


func _dire(phrase: String) -> void:
	print(phrase)
	if label_journal == null:
		return
	label_journal.text = phrase if label_journal.text.is_empty() else label_journal.text + "\n" + phrase
	_tronquer_le_journal()


## Le journal ne garde que ses LIGNES_JOURNAL_MAX dernières lignes : au-delà, on laisse tomber les plus anciennes.
func _tronquer_le_journal() -> void:
	var lignes := label_journal.text.split("\n")
	if lignes.size() <= LIGNES_JOURNAL_MAX:
		return
	label_journal.text = "\n".join(lignes.slice(lignes.size() - LIGNES_JOURNAL_MAX))


## ==============================================================================
## LA FIN
## ==============================================================================

## Cette première version s'arrête ici : elle annonce qui a gagné, et rien d'autre — ni butin, ni retour au donjon.
##
## Le camp du joueur se lit par `_le_camp_du_joueur()`, et non sur `equipe` seul : une partie sans troupe mais avec
## des unités de mission (`allies`) s'annonçait « DÉFAITE » au premier tour.
func _verifier_la_fin() -> bool:
	var heros_debout := false
	for membre in _le_camp_du_joueur():
		if membre != null and membre.est_vivant():
			heros_debout = true
			break
	var ennemis_debout := false
	for groupe in groupes:
		for monstre in groupe.membres:
			if monstre != null and monstre.est_vivant():
				ennemis_debout = true
				break
		if ennemis_debout:
			break

	# L'objectif d'une mission n'a pas besoin d'une porte à lui : le seul que le jeu sache juger, « balayer », dit ce
	# que cette règle dit déjà — plus un ennemi debout, c'est gagné.
	if heros_debout and ennemis_debout:
		return false
	combat_fini = true
	positions_atteignables = {}
	cibles_possibles = []
	label_tour.text = Traduction.texte("COMBAT_TACTIQUE_FIN_TEXT_VICTOIRE") if heros_debout else Traduction.texte("COMBAT_TACTIQUE_FIN_TEXT_DEFAITE")
	label_ordre.text = ""
	label_aide.text = Traduction.texte("COMBAT_TACTIQUE_FIN_TEXT_COMBAT_ARRETE")
	carte.queue_redraw()
	_annoncer_la_fin(heros_debout)
	return true


## Le camp du joueur, tel qu'il se juge quand la fin arrive : la troupe de la partie ET les alliés. Elle répond à une
## seule question — y a-t-il encore quelqu'un de mon côté debout ?
##
## Les alliés invoqués sont toujours du camp des héros (`CampTactique.HEROS`), et une mission range ses unités au même
## endroit. Sans invocation ni mission, `allies` est vide et cette liste est `equipe` au membre près ;
## `_annoncer_la_fin` continue de partager l'expérience entre les membres de la partie (une unité de mission est un
## duplicata, elle ne monte pas de niveau).
func _le_camp_du_joueur() -> Array[FicheEntite]:
	var camp: Array[FicheEntite] = []
	camp.append_array(equipe)
	camp.append_array(allies)
	# Combat d'armée : les RÉSERVES de la troupe sont des héros comme les autres — un pion encore
	# debout tant qu'il lui reste une créature ne doit pas annoncer la défaite.
	if _mode_armee:
		var vus: Dictionary = {}
		for membre in camp:
			vus[membre] = true
		for unite in _unites_armee:
			if not unite.est_de_la_troupe:
				continue
			for membre in unite.membres:
				if membre != null and not vus.has(membre):
					vus[membre] = true
					camp.append(membre)
	return camp


## ==============================================================================
## LA FIN DU COMBAT : LES GAINS, PUIS LE RETOUR
## ==============================================================================

## Le verrou est ici, et il est indispensable : `_verifier_la_fin` ne se protège pas lui-même (il ne regarde pas
## `combat_fini` en entrant), et la couche APPLIQUE les gains — or le butin et l'expérience ne se donnent qu'une fois.
var rapport_de_fin: RapportDeFin = null
var fin_annoncee: bool = false


## La fin du combat : son savoir n'est plus dans cet écran. Le calcul des gains vit dans FinDeCombat, une seule fois
## pour tout le jeu ; l'écran ne garde que ce qui est de l'écran — la fenêtre, les couleurs, la sauvegarde et le
## changement de scène.
##
## `heros_debout` dit à la fois la victoire et qui se partage l'expérience.
func _annoncer_la_fin(heros_debout: bool) -> void:
	if fin_annoncee:
		return
	fin_annoncee = true
	# LA MUSIQUE DE COMBAT S'ÉTEINT ET LE SON DE L'ISSUE JOUE (victoire ou défaite ; le plateau tactique ne
	# connaît pas la fuite), par le même passage que l'écran classique : voir `Son.terminer_le_combat`.
	Son.terminer_le_combat(heros_debout)

	# La couche attend des listes à plat : les adversaires d'un côté (morts compris — c'est leur expérience et
	# leurs dépouilles qu'on ramasse), les héros encore debout de l'autre.
	var ennemis: Array[FicheEntite] = []
	for groupe in groupes:
		for monstre in groupe.membres:
			if monstre != null:
				ennemis.append(monstre)
	var survivants: Array[FicheEntite] = []
	for membre in equipe:
		if membre != null and membre.est_vivant():
			survivants.append(membre)

	rapport_de_fin = FinDeCombat.terminer(ennemis, survivants, heros_debout)
	# La montée de niveau a son son générique (configuration du jeu, voir `ConfigurationPartie.son_montee_niveau`),
	# qu'elle soit accordée ou seulement possible (repos / entraînement).
	if rapport_de_fin != null \
			and (not rapport_de_fin.montees.is_empty() or not rapport_de_fin.montees_possibles.is_empty()):
		Son.jouer_son(ConfigurationPartie.get_active().son_montee_niveau)

	# Et la rencontre se clôt pour de vrai, comme à l'écran standard : les états et effets TEMPORAIRES levés, les
	# rounds restants passés à l'horloge de la partie, et les MINUTES_COMBAT ajoutées au temps de jeu.
	FinDeCombat.clore_la_rencontre(equipe)

	# Le panneau prend la souris, et lui seul : l'écran est en MOUSE_FILTER_IGNORE pour laisser jouer le plateau (voir
	# _construire_l_ecran), et il n'y a plus rien à cliquer quand c'est fini. Il ne couvre que le bas de l'écran.
	var panneau := PanelContainer.new()
	panneau.name = "FinDeCombat"
	panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panneau.offset_top = -HAUTEUR_PANNEAU_DE_FIN
	add_child(panneau)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 16)
	marge.add_theme_constant_override("margin_right", 16)
	marge.add_theme_constant_override("margin_top", 8)
	marge.add_theme_constant_override("margin_bottom", 8)
	panneau.add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 6)
	marge.add_child(colonne)

	var titre := Label.new()
	titre.name = "Titre"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 24)
	titre.text = Traduction.texte("COMMON_VICTOIRE_TEXT") if heros_debout else Traduction.texte("COMBAT_TACTIQUE_ANNONCER_LA_FIN_TITLE_EQUIPE_ETE")
	titre.add_theme_color_override("font_color", Color.GOLD if heros_debout else Color.CRIMSON)
	colonne.add_child(titre)

	var details := Label.new()
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if heros_debout:
		# Les phrases viennent du rapport, jamais d'un calcul d'écran : une victoire n'a rien à annoncer quand les
		# monstres ne laissent rien.
		details.text = "\n".join(rapport_de_fin.lignes) if rapport_de_fin.a_quelque_chose_a_dire() \
			else Traduction.texte("COMBAT_TACTIQUE_ANNONCER_LA_FIN_TEXT_ADVERSAIRES_LAISSENT")
	else:
		details.text = Traduction.texte("COMBAT_ECRAN_FIN_COMBAT_TEXT_EQUIPE_ETE")
	colonne.add_child(details)

	var retour := GameState.scene_retour_combat if heros_debout \
		else FinDeCombat.scene_de_retour_apres_defaite()
	var bouton := Button.new()
	bouton.name = "Continuer"
	bouton.custom_minimum_size = Vector2(0, 40)
	bouton.text = Traduction.texte("COMMON_RETOURNER_A_L_ARENE_TEXT") if retour == GameConstants.DEBUG_COMBAT else \
		(Traduction.texte("COMMON_CONTINUER_L_EXPLORATION_TEXT") if heros_debout else Traduction.texte("COMMON_RETOURNER_EN_VILLE_TEXT"))
	bouton.pressed.connect(func():
		# Le rappel à l'auberge n'a de sens que pour une vraie partie, après une défaite en ville — jamais dans
		# un essai de l'arène, dont l'équipe n'est pas celle de la partie en cours.
		if not heros_debout and retour == GameConstants.TOWN_HUB and GameState.equipe_active != null:
			GameState.equipe_active.position_donjon = Vector2i.ZERO
			GameState.rappeler_a_auberge(GameState.equipe_active)
		GameState.fond_combat_texture = null
		# Un essai ne s'enregistre jamais, sur cet écran comme sur l'autre (voir FinDeCombat.faut_enregistrer).
		if FinDeCombat.faut_enregistrer(retour):
			GameState.sauvegarder_partie()
		get_tree().change_scene_to_file(retour)
	)
	colonne.add_child(bouton)

	label_aide.text = Traduction.texte("COMBAT_TACTIQUE_ANNONCER_LA_FIN_TEXT_COMBAT_TERMINE")


## ==============================================================================
## LE DESSIN
## ==============================================================================

## La SCÈNE DE TUILES à peindre sous le plateau : celle du TERRAIN (`FicheTerrainCombat.scene_peinte`) quand il en
## déclare une, sinon rien. La fiche de terrain contient tout désormais : il n'y a plus de carte de mission séparée
## à charger. C'est la règle des cartes régionales (`carte_peinte` passe devant `fond_carte`), transposée au combat.
func _la_scene_de_tuiles() -> PackedScene:
	if terrain != null and terrain.scene_peinte != null:
		return terrain.scene_peinte
	return null


## Les tuiles de la scène peinte du terrain, peintes sous le plateau. La scène est dépouillée de ses CALQUES DE
## TUILES et libérée : on ne prend que les calques, jamais les autres nœuds d'édition de la scène.
##
## L'ORIGINE du dessin : la scène peinte est dessinée aux coordonnées de sa couche et ramenée à l'origine du plateau
## par le décalage de sa carte (`mission.origine_de_la_carte`, que `CarteStrategique.mission_de` lit sur sa couche de
## tuiles) — nul quand la scène commence à la case (0, 0).
##
## Elle se bâtit hors de l'arbre, et c'est la condition de son succès : elle est appelée AVANT `add_child(carte)`
## (voir `_construire_l_ecran`), car Godot refuse un `add_child` sur un nœud qui se met en place.
func _peindre_les_tuiles() -> void:
	# Des tuiles CARRÉES : sur la grille hexagonale du combat d'armée, elles ne correspondraient plus aux cases. Le
	# décor d'image reste, la grille hexagonale se dessine.
	if plateau != null and plateau.est_hexagonale():
		return
	if carte == null:
		return
	var scene := _la_scene_de_tuiles()
	if scene == null:
		return
	var modele := scene.instantiate()
	if modele == null:
		return
	tuiles_de_la_carte = Node2D.new()
	tuiles_de_la_carte.name = "TuilesDeLaCarte"
	# Derrière le dessin du plateau, pas devant : un enfant est peint APRÈS son parent, donc des tuiles posées sous
	# `carte` recouvriraient le bleu du déplacement et le rouge des cibles. Un `z_index` négatif les fait passer SOUS
	# le dessin de `carte`, et elles suivent sa position et son défilement.
	tuiles_de_la_carte.z_index = -1
	carte.add_child(tuiles_de_la_carte)
	for couche in _les_couches_de_tuiles(modele):
		# On détache par le vrai parent, et non par le modèle : un calque IMBRIQUÉ (sous un nœud de décor) n'est pas un
		# enfant direct de la scène, et `modele.remove_child` le laissait attaché. On demande donc à chaque calque QUI
		# EST SON PARENT. `reparent()` exige une scène déjà dans l'arbre, et la carte d'ici est montée hors de l'arbre.
		var ancien := couche.get_parent()
		if ancien != null:
			ancien.remove_child(couche)
		# Et on lâche le propriétaire : un calque d'une scène appartient à sa RACINE (`owner`), et Godot avertit alors
		# que ce propriétaire devient incohérent.
		couche.owner = null
		tuiles_de_la_carte.add_child(couche)
	var cote_de_la_carte := _la_taille_de_case_des_tuiles()
	modele.free()
	if cote_de_la_carte <= 0.0:
		return
	var cote := float(GameConstants.PIXELS_PAR_CASE)
	tuiles_de_la_carte.scale = Vector2.ONE * (cote / cote_de_la_carte)
	var decalage_du_dessin := Vector2.ZERO
	if mission != null:
		decalage_du_dessin = -Vector2(mission.origine_de_la_carte) * cote
	tuiles_de_la_carte.position = decalage_du_dessin


## Les calques de tuiles d'un nœud, par le TYPE et dans l'ordre de l'arbre (sous-dossiers compris). Un `TileMap`
## (l'ancien type) n'est pas un `TileMapLayer` et n'est pas ramassé ici : ce projet peint en `TileMapLayer`.
func _les_couches_de_tuiles(racine: Node) -> Array[TileMapLayer]:
	var couches: Array[TileMapLayer] = []
	for noeud in racine.get_children():
		if noeud is TileMapLayer:
			couches.append(noeud)
		couches.append_array(_les_couches_de_tuiles(noeud))
	return couches


## La taille d'une case de la carte, lue sur le premier calque qui déclare un TileSet. Zéro quand il n'y en a aucun :
## l'appelant s'arrête là plutôt que de diviser par zéro.
func _la_taille_de_case_des_tuiles() -> float:
	if tuiles_de_la_carte == null:
		return 0.0
	for couche in _les_couches_de_tuiles(tuiles_de_la_carte):
		if couche.tile_set != null and couche.tile_set.tile_size.x > 0:
			return float(couche.tile_set.tile_size.x)
	return 0.0


func _dessiner_la_carte() -> void:
	var cote := GameConstants.PIXELS_PAR_CASE
	var limite: Vector2 = plateau.taille_en_pixels()

	# Les cases de terrain, peintes par leur propre type : une case qui porte un type de terrain se dessine de SA
	# couleur (celle de la fiche), et une case qui coûte cher SANS type garde `COULEUR_DU_TERRAIN_DIFFICILE`.
	#
	# On ne parcourt plus `plateau.couts` : une case peinte par son TYPE n'y est pas, et le marais serait resté
	# INVISIBLE pendant que le joueur y paie son déplacement. C'est le plateau qui dit quelles cases montrer
	# (`cases_de_terrain`, qui lit les deux dictionnaires). Les murs se lisent toujours sous les créatures.
	for case_du_terrain in plateau.cases_de_terrain():
		var type_du_sol := plateau.terrain_de(case_du_terrain)
		var teinte: Color = (
			type_du_sol.couleur if type_du_sol != null else GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
		)
		_peindre_une_case(case_du_terrain, teinte)
	# Et les murs ne se peignent plus quand la carte les montre déjà : sur un plateau SANS dessin (l'arène, une salle
	# sans tuiles), c'est ce noir qui fait exister un mur ; sur une carte PEINTE, il masquerait le travail de l'auteur.
	# La règle se lit sur le DESSIN, jamais sur un mode : c'est la présence des tuiles qui décide (voir
	# `tuiles_de_la_carte`).
	if tuiles_de_la_carte == null:
		for mur in plateau.obstacles:
			_peindre_une_case(mur, Color(0.08, 0.08, 0.1, 0.9))

	# La nappe des cases à portée, en jaune/orangé clair : le rouge dit QUI l'unité peut frapper, la nappe dit OÙ elle
	# peut agir.
	# Elle ne se montre que quand un coup est armé ou qu'un pouvoir est choisi : une aide qui s'affiche toujours ne se
	# lit plus. Elle se pose AVANT le bleu du déplacement, qui l'emporte là où les deux se recouvrent.
	if attaque_armee or not pouvoir_choisi.is_empty():
		for case_a_portee in _cases_a_portee():
			_peindre_une_case(
				case_a_portee, Color(1.0, 0.72, 0.25, 0.28), Color(0.4, 0.25, 0.0, 0.6), 1.0
			)

	# Ce que l'unité active peut atteindre, puis qui elle peut frapper.
	#
	# Le bleu doit se lire sur n'importe quel fond, image claire comprise : le remplissage est franc, et chaque case
	# porte son liseré sombre. On peint le CORPS, pas son coin (voir `_les_cases_du_ployage`, qui rend toutes les cases
	# qu'une carcasse peut occuper, MOINS celles de ses pieds). Et la zone bleue ne s'allume plus que par
	# « Se déplacer » : le bouton est la porte du déplacement, et cette ligne la garde côté DESSIN.
	if deplacement_arme:
		for case_atteignable in _les_cases_du_ployage(positions_atteignables.keys(), unite_active):
			_peindre_une_case(
				case_atteignable, Color(0.15, 0.4, 1.0, 0.42), Color(0.05, 0.12, 0.35, 0.85), 2.0
			)

	# La menace de l'unité active : elle se peint APRÈS son bleu et AVANT celle de l'adversaire survolé, avec les
	# MÊMES COULEURS que la nappe d'un adversaire — c'est la même information. Seulement le jaune : son vert est déjà
	# son bleu.
	# On ne peint pas ses propres cases bleues : la menace ne se peint que là où elle déborde du déplacement, sinon le
	# bleu virerait à l'olive et l'on ne verrait plus où l'on peut se poser.
	for case_de_sa_menace in _la_menace_de_l_unite_active():
		# Le trou n'a de sens que si le bleu est là : ce `continue` empêche la nappe de peindre par-dessus le
		# déplacement du héros ; quand le déplacement n'est pas armé, laisser le trou rendrait la menace illisible.
		if deplacement_arme and positions_atteignables.has(case_de_sa_menace):
			continue
		_peindre_une_case(
			case_de_sa_menace, Color(1.0, 0.88, 0.2, 0.30), Color(0.4, 0.32, 0.0, 0.65), 1.0
		)

	# La zone de menace de l'adversaire survolé : VERTE pour son déplacement, JAUNE pour sa zone de menace (voir
	# `_la_menace_survolee`, qui décide seule et se tait dès qu'une option est armée).
	#
	# Elle passe au-dessus du bleu du déplacement (les deux sont translucides, le bleu reste lisible sous elle), mais
	# reste sous la forme visée (magenta) et sous le rouge des cibles, qui disent ce que le JOUEUR est en train de faire.
	# Le jaune passe avant le vert : il s'étend au-delà du déplacement, le vert le COMPLÈTE, et là où les deux se
	# croisent c'est le déplacement qui compte.
	var menace := _la_menace_survolee()
	if not menace.is_empty():
		for case_menacee: Vector2i in menace["portee"]:
			_peindre_une_case(
				case_menacee, Color(1.0, 0.88, 0.2, 0.30), Color(0.4, 0.32, 0.0, 0.65), 1.0
			)
		for case_de_menace: Vector2i in _les_cases_du_ployage(
			menace["deplacement"], menace.get("qui", null)
		):
			_peindre_une_case(
				case_de_menace, Color(0.25, 0.85, 0.35, 0.30), Color(0.02, 0.25, 0.08, 0.75), 1.0
			)

	# La forme de la zone visée, en rouge/magenta clair. Elle se montre pendant qu'on VISE — un pouvoir de zone choisi,
	# et une case survolée — et passe APRÈS le bleu. Les cases viennent de `_la_forme_visee`, qui demande la forme à la
	# RÈGLE : ici on ne fait que peindre ce qu'elle rend.
	for cellule in _la_forme_visee():
		_peindre_une_case(cellule, Color(1.0, 0.35, 0.6, 0.38), Color(0.45, 0.0, 0.2, 0.9), 2.0)

	# Qui l'unité active peut frapper : même traitement que le bleu, pour la même raison.
	for cible in cibles_possibles:
		for cellule in plateau.cellules_de(cible):
			_peindre_une_case(cellule, Color(1.0, 0.2, 0.15, 0.42), Color(0.3, 0.02, 0.0, 0.85), 2.0)

	# La grille, par-dessus tout : c'est elle qui fait lire des cases.
	if plateau.est_hexagonale():
		for y in range(plateau.hauteur):
			for x in range(plateau.largeur):
				_peindre_une_case(Vector2i(x, y), Color.TRANSPARENT, Color(1, 1, 1, 0.12), 1.0)
	else:
		for x in range(plateau.largeur + 1):
			carte.draw_line(Vector2(x * cote, 0), Vector2(x * cote, limite.y), Color(1, 1, 1, 0.12), 1.0)
		for y in range(plateau.hauteur + 1):
			carte.draw_line(Vector2(0, y * cote), Vector2(limite.x, y * cote), Color(1, 1, 1, 0.12), 1.0)

	if unite_active != null and plateau.est_posee(unite_active):
		for cellule in plateau.cellules_de(unite_active):
			_peindre_une_case(cellule, Color.TRANSPARENT, Color(1.0, 0.85, 0.3, 0.9), 3.0)


## Peint UNE case du plateau : un rectangle en grille carrée, un hexagone en grille hexagonale.
## `remplissage` transparent ne peint rien ; `epaisseur` à 0 ne trace pas de bordure.
func _peindre_une_case(
	case_visee: Vector2i, remplissage: Color, bord: Color = Color.TRANSPARENT, epaisseur: float = 0.0
) -> void:
	if plateau != null and plateau.est_hexagonale():
		var polygone: PackedVector2Array = plateau.polygone_de_case(case_visee)
		if remplissage.a > 0.0:
			carte.draw_colored_polygon(polygone, remplissage)
		if epaisseur > 0.0 and polygone.size() > 0:
			var contour: PackedVector2Array = polygone.duplicate()
			contour.append(polygone[0])
			carte.draw_polyline(contour, bord, epaisseur)
		return
	var cote := GameConstants.PIXELS_PAR_CASE
	var boite := Rect2(Vector2(case_visee) * cote, Vector2(cote, cote))
	if remplissage.a > 0.0:
		carte.draw_rect(boite, remplissage)
	if epaisseur > 0.0:
		carte.draw_rect(boite, bord, false, epaisseur)


## ==============================================================================
## LES CLICS
## ==============================================================================

## ==============================================================================
## LA SOURIS — CE QU'ELLE ATTEND, ET CE QU'ELLE TOUCHE
## ==============================================================================

## Deux choses se passent ici, et les deux doivent arriver avant les Controls : `_input` passe avant
## `_unhandled_input`, et avant qu'un Control ne consomme l'événement.
##
## 1. Le clic qui ferme l'attente d'un tour de monstre (voir `_attendre_le_clic`). Il est ici et non dans
## `_unhandled_input` : un clic sur un BOUTON du panneau est avalé par ce bouton (`MOUSE_FILTER_STOP`) et n'atteint
## jamais `_unhandled_input`, le joueur cliquerait dans le panneau et l'écran aurait l'air figé (voir
## combat.gd::_input). Rien n'est marqué comme traité : le bouton reçoit son clic, et le refus éventuel aussi.
##
## 2. Le survol du plateau, dont la case est retenue pour tout le dessin (voir `_suivre_la_souris`).
func _input(event: InputEvent) -> void:
	if en_attente_validation:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			en_attente_validation = false
			validation_log_recue.emit()
			return
	# Le survol est suivi ici : la case survolée n'était retenue que PENDANT une visée de zone, donc la nappe de
	# menace d'un adversaire ne s'affichait pas au survol ordinaire et restait figée sur la dernière case visée.
	# Et `_input` plutôt que `_unhandled_input` : le panneau du bas avale les mouvements qui le traversent, donc
	# sortir de la carte par le bas laisserait la nappe allumée derrière le joueur.
	if event is InputEventMouseMotion:
		_suivre_la_souris((event as InputEventMouseMotion).position)


## La case sous la souris, retenue pour tout le dessin : la nappe de menace d'un adversaire (voir
## `_la_menace_survolee`) et l'aperçu de la forme d'une zone visée (voir `_suivre_la_zone_du_regard`).
##
## C'est le seul endroit qui écrit `case_survolee` : un état écrit de plusieurs côtés est un état qu'on oublie
## d'éteindre quelque part.
##
## On ne redessine que quand la case change : un mouvement de souris arrive des dizaines de fois par seconde, et les
## trois quarts du temps il ne fait que passer à l'intérieur d'une case.
func _suivre_la_souris(position_ecran: Vector2) -> void:
	if plateau == null or carte == null:
		return
	var survolee := plateau.case_de_pixels(position_ecran - carte.position)
	# Hors du plateau, `case_de_pixels` peut rendre n'importe quoi : on ne garde que du vrai, et la case impossible
	# éteint tout le reste — c'est ce qui fait disparaître la nappe quand la souris sort de la carte.
	# L'info-bulle se suit, et elle s'éteint quand la souris quitte une proie : elle se remet à jour ici, à chaque
	# mouvement, et avant le retour anticipé — accrochée au DESSIN de la nappe, elle ne changeait que sur une case qui
	# change et restait allumée au-dessus d'un sol vide.
	_accorder_l_info_de_survol(_le_combattant_sur(survolee) if plateau.est_dans_la_carte(survolee) else null)
	if label_survol != null and label_survol.visible:
		label_survol.position = position_ecran + Vector2(18.0, 16.0)
	if not plateau.est_dans_la_carte(survolee):
		survolee = Vector2i(-1, -1)
	if survolee == case_survolee:
		return
	case_survolee = survolee
	# L'aperçu d'une zone visée suit la case : il ne se pose que si un pouvoir de zone est armé, et c'est
	# `_le_pouvoir_se_vise_sur_une_case` qui le dit. La nappe de menace, elle, se tait dès qu'une option est armée —
	# c'est `_la_menace_survolee` qui décide.
	var cap_survole: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if _le_pouvoir_se_vise_sur_une_case(cap_survole):
		_suivre_la_zone_du_regard(cap_survole)
	carte.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# La molette fait défiler la vue, et elle passe la première : un événement de molette EST un
	# InputEventMouseButton, donc le garde du clic gauche plus bas le refuserait. Défiler est une affaire de VUE :
	# cela reste permis même quand le combat est fini, quand une image est en cours, ou après une action.
	#
	# Le suivi de la souris n'est pas ici : il vit dans `_input` (voir `_suivre_la_souris`), qui voit aussi les
	# mouvements que le panneau du bas avale en les traversant.
	#
	# Le clic droit annule la sélection, et la touche R fait pivoter le mur : ils passent avant tout le reste, car
	# plus bas le garde du clic GAUCHE refuse tout ce qui n'est pas le bouton gauche. La branche des touches doit
	# rester avant `not (event is InputEventMouseButton)`, sinon une touche serait refusée sans rien faire.
	if event is InputEventKey:
		var touche := event as InputEventKey
		if touche.pressed and not touche.echo and touche.keycode == KEY_R:
			_faire_pivoter_le_mur()
			return
	if event is InputEventMouseButton:
		var droit := event as InputEventMouseButton
		if droit.pressed and droit.button_index == MOUSE_BUTTON_RIGHT:
			# Le clic droit sur un combattant ouvre sa fiche (voir `_ouvrir_la_fiche_sous_la_souris`) : fiche du héros
			# en LECTURE SEULE, fiche de la créature avec ses « ??? ».
			# L'annulation garde la priorité quand un pouvoir est en cours, comme dans le classique : le clic droit y
			# annule dès qu'un sous-menu est ouvert et n'ouvre une fiche qu'au menu principal.
			if pouvoir_choisi.is_empty() and _ouvrir_la_fiche_sous_la_souris(droit.position):
				return
			_annuler_la_selection()
			return

	# Le suivi de la souris n'est plus dans ce guichet-ci : il est dans `_input`, où il voit aussi les mouvements que
	# celui-ci ne reçoit jamais (voir `_suivre_la_souris`).
	if event is InputEventMouseButton:
		var molette := event as InputEventMouseButton
		if molette.pressed and molette.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			# La molette déplace la vue ; vers le haut, on remonte. Le bornage se fait dans _placer_la_carte, qui ramène
			# le défilement dans ses limites axe par axe.
			# MAJ + molette défile horizontalement : toutes les souris n'ont pas de molette latérale, alors que toute
			# souris a une touche MAJ. Le pas reste UNE CASE, exactement comme la verticale.
			var pas := -GameConstants.PIXELS_PAR_CASE if molette.button_index == MOUSE_BUTTON_WHEEL_UP \
				else GameConstants.PIXELS_PAR_CASE
			if molette.shift_pressed:
				defilement.x += pas
			else:
				defilement.y += pas
			_placer_la_carte()
			return
	# Le clic qui désigne une autre unité passe avant le reste de la main quand il tombe SUR un allié à qui l'on peut
	# passer la main : une case bleue ou une cible rouge continue sa route normale.
	# Et rien pendant qu'un message attend : l'attente est prise dans `_input`, qui ne marque rien comme traité, donc
	# ce clic-là ferait passer la main au lieu de fermer la phrase.
	if en_attente_du_choix and not en_attente_validation and event is InputEventMouseButton:
		var choix := event as InputEventMouseButton
		if choix.pressed and choix.button_index == MOUSE_BUTTON_LEFT \
				and _un_allie_a_qui_passer_la_main(choix.position):
			_choisir_l_unite_qui_agit(choix.position)
			return
	# La souris ne commande que ce que le joueur commande : un héros, et un allié invoqué quand la constante du projet
	# le lui donne (voir `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA` et `_est_commande_par_le_joueur`). Un monstre ne
	# se clique pas : son tour se joue tout seul.
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# Tant qu'une image marche, aucun clic n'est pris : les règles sont déjà à jour, un second clic agirait depuis la
	# case d'arrivée pendant que le combattant y glisse encore.
	if mouvement_en_cours:
		return
	# Ce garde est plus bas, après la lecture de la case cliquée : placé ici, il refusait tout clic une fois l'action
	# prise, y compris une case bleue.
	if not (event is InputEventMouseButton):
		return
	var clic := event as InputEventMouseButton
	if not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	# Pendant le placement, le clic sur un héros le prend : c'est le geste de « cliquez l'une de vos unités » d'un mode
	# sans initiative, et il ne peut pas passer par `en_attente_du_choix` — aucun tour n'est ouvert. La zone bleue suit
	# le héros choisi.
	if placement_en_cours:
		var choisi := _le_heros_clique(clic.position)
		# Si ce clic tombe sur une case de la zone tenue par un des siens, les deux échangent leur place : la zone est
		# souvent PLEINE, et sans échange aucun déplacement n'y serait possible.
		#
		# On ne l'échange que si la case est bleue — donc si le corps de l'autre peut vraiment s'y tenir —, et pour
		# deux corps d'une case. Partout ailleurs le clic change le héros qu'on place, sans rien bouger.
		var case_du_clic := plateau.case_de_pixels(clic.position - carte.position)
		# Désarmé : voir ECHANGE_AU_CLIC. Le clic qui choisit un autre héros ne fait plus que le prendre.
		if ECHANGE_AU_CLIC and choisi != null and choisi != unite_active \
				and positions_atteignables.has(case_du_clic) \
				and plateau.taille_de(unite_active) == Vector2i.ONE \
				and plateau.taille_de(choisi) == Vector2i.ONE:
			var autre := unite_active
			_echanger_deux_heros(autre, choisi)
			heros_en_placement = choisi
			unite_active = choisi
			_rafraichir_les_cellules_du_placement()
			label_aide.text = Traduction.texte(AIDE_DU_PLACEMENT)
			_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_ONT_ECHANGE") % [_nom_colore(autre), _nom_colore(choisi)])
			return
		if choisi != null and choisi != unite_active:
			heros_en_placement = choisi
			unite_active = choisi
			_rafraichir_les_cellules_du_placement()
			label_aide.text = Traduction.texte(AIDE_DU_PLACEMENT)
			return
	# Et rien ne se joue pendant qu'un message attend : l'attente d'un clic est prise dans `_input`, qui ne marque rien
	# comme traité, donc le même clic arrivait jusqu'ici et faisait avancer le personnage. Le garde est posé ici, après
	# la molette, la touche R et le clic droit : eux restent permis pendant une attente.
	if en_attente_validation:
		return

	var case_visee := plateau.case_de_pixels(clic.position - carte.position)
	if not plateau.est_dans_la_carte(case_visee):
		return

	var vise: Variant = plateau.unite_sur(case_visee)
	# Où ce clic déplacerait le corps : un corps de PLUSIEURS cases se clique n'importe où dans la zone que sa carcasse
	# peut occuper, pas seulement sur le coin haut-gauche (voir `PlateauTactique.arrivee_pour_case`). Un corps d'UNE
	# case rend la case cliquée.
	var arrivee := plateau.arrivee_pour_case(case_visee, positions_atteignables, unite_active)
	# Après une action, le déplacement reste ouvert — et lui seul. Le refus s'explique au lieu de laisser cliquer dans
	# le vide : dans cet écran, un refus muet est un défaut d'écran.
	if action_prise and arrivee == Vector2i(-1, -1):
		if vise == null:
			_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_ACTION_PRISE"))
		else:
			_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_SINON") % _nom_colore(vise))
		return
	# Un pouvoir de zone se pose sur une case, et avant toute autre chose : c'est l'endroit cliqué qui décide de qui la
	# zone prend (voir _poser_la_zone). Ce contrôle passe avant le déplacement : viser une case ne doit pas avancer.
	if not pouvoir_choisi.is_empty() and _le_pouvoir_se_vise_sur_une_case(pouvoir_choisi.get("capacite", null)):
		_poser_la_zone(case_visee)
		return
	# Un pouvoir choisi passe avant l'arme : `cibles_possibles` ne contient alors que ce que CE pouvoir peut prendre.
	# Un refus s'explique.
	if vise != null and vise is FicheEntite and not pouvoir_choisi.is_empty():
		if cibles_possibles.has(vise):
			_lancer_le_pouvoir(vise)
		else:
			_expliquer_le_refus_du_pouvoir(vise)
		return
	if vise != null and cibles_possibles.has(vise):
		# Le verrou est ici, et nulle part ailleurs : posé dans la branche de frappe, pour qu'un clic sur un ennemi HORS
		# D'ALLONGE reçoive son explication habituelle (voir plus bas).
		if not attaque_armee:
			_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_CHOISISSEZ_ATTAQUER"))
			return
		# Une seule attaque par tour : c'est la règle du crawler, où un combattant agit une fois. Après le coup, plus
		# rien n'est cliquable et « Fin du tour » est la seule sortie.
		# Mais le système peut en donner plusieurs par action : on lui demande, et la règle du crawler reste seule juge
		# quand il n'a pas d'avis (voir _porter_les_coups_de_l_arme).
		await _porter_les_coups_de_l_arme(unite_active, vise)
		attaque_armee = false
		# Une attaque DÉPENSE l'action, comme une posture ou une cachette : une seule voie pour le dire.
		_depenser_l_action(_type_action_du_coup_de_base(unite_active))
		if not unite_active.est_vivant() or _verifier_la_fin():
			return
		return

	# Pourquoi ça ne marche pas : le refus s'explique. Un clic sur un adversaire hors d'allonge ne disait rien, ni coup
	# ni raison, et l'écran semblait bloqué alors que la règle avait raison de refuser.
	if vise != null and vise is FicheEntite:
		_expliquer_le_refus(vise)
		return

	if arrivee != Vector2i(-1, -1) and (vise == null or vise == unite_active):
		# On ne bouge que si le déplacement a été ouvert. Un refus s'explique : le joueur doit savoir quel bouton ouvrir.
		if not deplacement_arme:
			_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_CLIQUEZ_DEPLACER"))
			return
		_deplacer(unite_active, arrivee)
		# Pendant le placement, la zone ne se réduit pas : le joueur ne dépense aucun point de mouvement, il choisit une
		# place dans celle qu'on lui a donnée. On repose donc la MÊME zone, recalculée sur le plateau — sans cette
		# branche, placer un héros le laisserait avec une zone de déplacement ordinaire.
		if placement_en_cours:
			_rafraichir_les_cellules_du_placement()
			label_aide.text = Traduction.texte(AIDE_DU_PLACEMENT)
			return
		# Le reste du déplacement reste disponible : on recalcule la zone depuis la case d'arrivée avec ce qui n'a pas
		# été dépensé, et la zone bleue rétrécit toute seule.
		# Le coût est celui du CHEMIN RÉELLEMENT PARCOURU (dernier_chemin, établi par _deplacer juste avant), lu avec
		# la règle du plateau (`prix_du_chemin`) et non en additionnant des cases : la demi-case des diagonales et la
		# case de DÉPART ne se paient pas comme un pas droit.
		#
		# Deux unités cohabitent dans le déplacement :
		#   • le BUDGET et la ZONE comptent en CASES, avec l'alternance 1-2-1-2 des diagonales ;
		#   • le PRIX d'un chemin se compte en DEMI-CASES (voir PlateauTactique._cout_d_un_pas : droit 2, diagonale 3).
		# On divise donc par deux en flottant, avec un arrondi vers le bas : depuis qu'un terrain peut coûter une case
		# et demie, `deplacement_depense` n'est plus toujours pair, et le budget est une affaire de CASES ENTIÈRES.
		# Le type est écrit, et pas seulement inféré : `floor()` est une fonction GÉNÉRIQUE de Godot — un `:=` devant
		# elle déclarerait un Variant, et ce projet refuse cet avertissement.
		deplacement_depense += plateau.prix_du_chemin(dernier_chemin, unite_active)
		var reste: float = floor(maxf(
			0.0, ReglesTactiques.points_de_mouvement(unite_active) * 2.0 - deplacement_depense
		) / 2.0)
		positions_atteignables = plateau.cases_accessibles(
			plateau.origine_de(unite_active), reste, [] as Array[Vector2i], unite_active
		)
		# Et le premier pas ferme la fenêtre de choix : se déplacer est un commencement, au même titre qu'une action. Le
		# tour, lui, ne se ferme pas : il reste du déplacement à faire.
		en_attente_du_choix = false
		# Les boutons suivent : quand la dernière case vient d'être parcourue, « Se déplacer » doit s'éteindre tout seul.
		_mettre_les_boutons_a_jour()
		carte.queue_redraw()
		# On recalcule avec le pouvoir choisi, quand il y en a un : sinon un pas rendrait au héros ses cibles d'ARME.
		if not pouvoir_choisi.is_empty():
			cibles_possibles = _cibles_du_pouvoir(pouvoir_choisi["capacite"])
		else:
			cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_VOILA_FRAPPEZ")
		return

	# Une case sans personne et hors d'atteinte ne reste pas muette : un refus muet fait croire à un jeu bloqué.
	if not pouvoir_choisi.is_empty():
		_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_EMPTY"))
		return
	_dire(Traduction.texte("COMBAT_TACTIQUE_UNHANDLED_INPUT_TEXT_CASE_PORTEE"))
