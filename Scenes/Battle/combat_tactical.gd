extends Control

## ⭐⭐⭐ LE COMBAT TACTIQUE (13 déc. 2026) — la première scène du plateau, écrite pour ce projet.
##
## L'auteur a rapporté une démo de RPG tactique trouvée en accès libre et a demandé d'en reprendre LE
## PLATEAU, « uniquement avec nos règles actuelles », comme une SECONDE scène à côté de l'écran de combat
## actuel (`Scenes/Battle/combat.tscn`), pour pouvoir appeler l'un ou l'autre. La démo (et ses fichiers) n'a
## servi que de référence : tout ce qu'on lit ici est à nous.
##
## ⭐ CE QUE CET ÉCRAN APPORTE : un champ de bataille vu de dessus — le fond du lieu, une grille de cases, des
## créatures posées dessus, l'ordre du tour, le déplacement et l'attaque. L'écran actuel, lui, garde tout ce
## qui fait un combat de ce jeu : le journal, les capacités, les états, l'identification, le butin.
##
## ⭐⭐⭐ IL N'INVENTE AUCUNE RÈGLE, il les appelle : le plateau (`PlateauTactique`), le terrain du lieu
## (`TerrainsDeCombat`), le déploiement par distance (`DeploiementTactique`), la file d'initiative (celle du
## crawler, `ReglesTactiques.ordre_initiative`), les jets (`ReglesCombat.resoudre_attaque`) et le déplacement
## de l'IA (`IaTactique`). Rien ici ne calcule un dé ; c'est la seule façon d'être sûr que les deux écrans
## jouent le même jeu.
##
## ⚠️ CE QUE CET ÉCRAN NE FAIT TOUJOURS PAS, ET QU'IL NE FAUT PAS LUI PRÊTER : ni butin (voir la fin du fichier —
## il annonce qui a gagné, et rien de plus), ni fuite, ni surprise, ni retour au donjon ou à la carte. Il ne nomme
## pas non plus un seul ÉTAT : ce qui s'en pose y passe par le chemin commun (`ApplicationEffets`), jamais par une
## règle écrite ici.
##
## ⭐⭐ CE QUI A BOUGÉ DEPUIS LA PREMIÈRE VERSION DE CE COMMENTAIRE (13 déc. 2026) : LES CAPACITÉS S'Y JOUENT —
## sorts, pouvoirs, listes d'IA, « Compétences & Aptitudes », formes de zone, projectiles et telegraphs (16 déc.
## 2026) — ainsi que l'ÉQUIPEMENT (le bouton « Équiper » et la fiche du personnage) et le JET D'UN OBJET. De la
## première liste, il ne reste donc que ce qui appartient à l'APRÈS-combat.
##
## Elle se bat, elle annonce ses coups, et elle s'arrête là où les autres règles de l'écran actuel commencent.

## ==============================================================================
## LE CLIC QUI SÉPARE LES ACTIONS D'UN MONSTRE (16 déc. 2026, demande de l'auteur)
## ==============================================================================
##
## ⭐⭐⭐ CE QU'IL A DEMANDÉ, MOT POUR MOT : « j'aimerais qu'on ait besoin de cliquer entre chaque action (quand le
## log affiche le texte de l'action) comme en mode classique, pour le moment les ennemis enchaînent leurs actions
## sans repos ».
##
## ⭐ C'EST LE MÊME CONTRAT QUE L'ÉCRAN CLASSIQUE, AU MOT PRÈS (voir Scenes/Battle/combat.gd, qui porte le même
## signal, le même drapeau et le même indicateur) : le tour d'un monstre s'arrête après chacune de ses actions,
## l'étiquette dit qu'il attend, et c'est le clic du joueur qui rend la main.
##
## ⚠️⚠️ POURQUOI UN SIGNAL PLUTÔT QU'UNE BOUCLE QUI ATTEND UN CLIC : c'est la forme de l'autre écran, donc les deux
## suites se pilotent de la même façon — elles émettent `validation_log_recue` à la place du joueur (voir
## test_tour_de_combat._valider_les_journaux et test_combat_tactical) — et un essai n'a pas à connaître le nombre
## d'attentes d'un tour pour le dérouler.
signal validation_log_recue

## Vrai tant qu'une action de monstre attend le clic du joueur.
## ⚠️ C'EST LUI, ET LUI SEUL, QUI DÉCIDE SI UN CLIC FERME L'ATTENTE : l'état du combat ne dit rien de cela — un
## tour de monstre peut se terminer sur une victoire, et une ligne qui attend doit pouvoir se fermer partout.
var en_attente_validation: bool = false

## L'étiquette « ▼ clic pour continuer », bâtie avec le panneau (voir `_construire_le_panneau_de_droite`) et
## clignotante comme celle de l'écran classique : sans elle, l'attente serait muette, et une attente muette fait
## croire à un jeu bloqué (la leçon du 13 déc. 2026).
var indicateur_attente: Label = null

## ==============================================================================
## LA DISPOSITION DE L'ÉCRAN (16 déc. 2026, demande de l'auteur)
## ==============================================================================
##
## ⭐⭐⭐ L'AUTEUR A DEMANDÉ DEUX CHOSES QUI VONT ENSEMBLE : « resserrer le menu sur la droite avec le journal,
## le tout en vertical comme dans le combat classique », et « pour la barre d'initiative placée tout en haut de
## l'écran ». L'écran a donc maintenant TROIS zones, et ces nombres sont les seuls à décrire où elles se
## touchent : une barre d'initiative EN HAUT sur toute la largeur, un panneau ÉTROIT collé à DROITE, et le
## plateau dans tout ce qui reste. ⭐ Le panneau du combat classique est déjà, lui aussi, une colonne à droite
## (voir `Scenes/Battle/combat.tscn`, InterfaceActions) : c'est exactement ce que l'auteur veut retrouver ici.
##
## La hauteur de la barre d'initiative : courte, car c'est UNE ligne de noms — elle ne doit rien voler au plateau.
const HAUTEUR_BARRE_INITIATIVE: float = 44.0
## La largeur du panneau de droite : c'est LÀ que se resserre le menu. Le plateau lit la MÊME valeur (voir
## `_placer_la_carte`) pour ne jamais passer dessous.
const LARGEUR_PANNEAU: float = 340.0
## La hauteur MINIMALE du journal : son plancher. Il grandit ensuite jusqu'à remplir ce qui reste du panneau
## (voir `_construire_le_panneau_de_droite`), mais il ne prend JAMAIS sa hauteur de son contenu — c'est ce qui le
## rend défilant au lieu de pousser les boutons hors de l'écran (voir la note du RichTextLabel dans
## `_ajouter_etiquette_riche`).
const HAUTEUR_JOURNAL: float = 240.0
## ⭐⭐⭐ LA HAUTEUR D'UN BOUTON D'ACTION : c'est la COMMANDE DE LA TAILLE DE L'ICÔNE, et elle n'existe que pour
## ça (voir `_ajouter_un_bouton_d_action`). Mesuré à l'écran le 16 déc. 2026 : à 56 px, le dessin utile restait
## petit — les fichiers d'icônes portent eux-mêmes des marges transparentes autour du motif — et les quatre
## actions ressemblaient à des bandeaux. ⭐ C'est LE SEUL nombre à tourner pour agrandir ou rétrécir les icônes.
const HAUTEUR_BOUTON_D_ACTION: float = 72.0
## ⭐⭐⭐ LE MOT DE LA CACHETTE (demande de l'auteur, 18 déc. 2026 : « Compétences & Aptitudes », « Se cacher » dedans).
## ⚠️ ÉCRIT UNE SEULE FOIS, ET SERVI AUX DEUX ENDROITS QUI EN ONT BESOIN : l'infobulle du bouton qui porte l'action
## (voir `_poser_les_icones_des_actions`) et l'entrée du menu qui l'appelle (voir `_libelle_du_pouvoir`). L'écran
## classique fait le même partage, avec le mot de SON bouton.
const LIBELLE_CACHER: String = "Se cacher"
## ⭐⭐⭐ L'ÉCHELLE DES EFFETS SUR CE PLATEAU (16 déc. 2026, retour de l'auteur : « l'animation part bien mais est
## un poil petite, x2 je pense qu'on y serait »). ⚠️ ELLE EST ICI, ET PAS DANS LES SCÈNES D'EFFET : c'est la règle
## que les fiches écrivent elles-mêmes — « une même morsure ne se pose ni au même endroit, ni à la même échelle »
## selon l'écran (le plateau pose des sprites sur des cases de 64 px, le crawler des portraits). Un `scale` figé
## dans une scène mentirait donc à l'un des deux écrans. ⭐⭐ LE SEUL NOMBRE À TOURNER, si un effet paraît trop
## grand ou trop petit : c'est celui-ci, et il vaut pour tous les effets du plateau à la fois.
const ECHELLE_DES_EFFETS: float = 2.0

## ⭐⭐ L'IMPACT D'UNE ZONE GRANDIT AVEC ELLE (16 déc. 2026, réponse de l'auteur à « l'impact doit-il s'adapter à
## la taille de la zone ? » : oui). ⚠️ UNE ZONE D'UNE OU DEUX CASES GARDE L'ÉCHELLE NORMALE DU PLATEAU ; ensuite
## chaque case de plus élargit l'impact d'un demi-cran, et jamais en dessous de la normale — un impact de contact
## ne doit pas rapetisser. Un cran ENTIER par case ferait des explosions de six fois la taille au rayon 5 :
## illisible, et ça sortirait de l'écran. ⭐⭐ LE DEUXIÈME NOMBRE À TOURNER, avec ECHELLE_DES_EFFETS.
const CROISSANCE_DE_L_IMPACT_PAR_CASE: float = 0.5

## ⭐⭐⭐ LE DÉCALAGE ENTRE LES EFFETS D'UN MÊME LANCER (16 déc. 2026, demande de l'auteur : plusieurs projectiles
## par cible, un impact par créature touchée). ⚠️ Trois projectiles strictement superposés se lisent comme UN seul ;
## trois qui partent à quelques centièmes de seconde d'intervalle se lisent comme une salve. ⭐ 0 = tout part
## ensemble, comme avant ce réglage.
const DECALAGE_ENTRE_LES_EFFETS: float = 0.15

## ⭐⭐⭐⭐⭐ LE SOUFFLE ENTRE UN COUP ET LA CONTRE-ATTAQUE QU'IL OUVRE (24 déc. 2026, règle du mode stratégique).
##
## ⚠️⚠️ C'EST LE SEUL RÉGLAGE DE CETTE RÈGLE, ET IL EST LÀ POUR ÊTRE TOURNÉ À L'ŒIL : sans lui, la riposte part dans la
## foulée du coup reçu et les deux se lisent comme un seul échange confus ; trop long, le duel s'endort.
##
## ⚠️ ET CE N'EST PAS `PAUSE_ENTRE_LES_ACTIONS`, qui a un tout autre métier : celle-là REMPLACE un clic quand les clics
## sont éteints (voir `_attendre_le_clic`). Ici il n'y a AUCUN clic à remplacer — la contre-attaque se joue dans la même
## passe que le coup qu'elle répond, et le joueur ne clique qu'une fois, à la fin de l'échange.
const SOUFFLE_AVANT_LA_CONTRE_ATTAQUE: float = 2.0

## ⭐⭐⭐ LE PLAFOND D'EFFETS D'UN MÊME LANCER (16 déc. 2026). Un pouvoir de zone à trois projectiles par cible sur
## six créatures en demanderait dix-huit d'un seul coup : l'écran clignoterait. Au-delà de ce nombre, les effets
## suivants ne sont plus POSÉS.
## ⚠️⚠️ SEULS LES EFFETS SONT ÉCOUTÉS : les victimes, les jets, les dégâts et les états de TOUTES les créatures
## restent entiers — c'est une limite d'images, jamais de règles (voir `_poser_les_effets`).
const EFFETS_SIMULTANES_MAX: int = 12

## ⭐⭐⭐ LE TELEGRAPH D'UNE ZONE SE DÉDUIT DE SA FORME, ET C'EST LA FORME QUI PARLE (16 déc. 2026). Une zone
## n'est pas « une animation » : c'est un CONE, une LIGNE, un CERCLE, un ANNEAU. Le pouvoir dit sa forme
## (`forme_de_zone`, la seule règle), et l'écran choisit l'avertissement au sol qui va avec — exactement comme il
## déduit ses cases de portée de la même forme. ⚠️ Aucune donnée de l'auteur n'est touchée : le jour où il voudra
## qu'un pouvoir précis ait SON telegraph, il lui suffira de le poser dans `effet_visuel` (voir plus bas).
const TELEGRAPH_DU_CONE := "res://Assets/VFX/telegraphs/aoe-cone-warn/aoe-cone-warn.tscn"
const TELEGRAPH_DE_LA_LIGNE := "res://Assets/VFX/telegraphs/aoe-line-warn/aoe-line-warn.tscn"
const TELEGRAPH_DU_CERCLE := "res://Assets/VFX/telegraphs/aoe-circle-warn/aoe-circle-warn.tscn"
const TELEGRAPH_DE_L_ANNEAU := "res://Assets/VFX/telegraphs/aoe-ring-donut/aoe-ring-donut.tscn"
## ⭐⭐⭐ UNE ZONE CARRÉE N'EST PAS UN CERCLE (16 déc. 2026, correction de l'auteur : « mes zones blast et burst
## sont de formes CARRÉ, vs explosion ou cône »). ⚠️⚠️ LE PACK N'A PAS DE TELEGRAPH CARRÉ : sa famille « telegraphs »
## ne contient que des cercles, un cône, une ligne, un anneau et une croix — vérifié à l'image sur les candidats (le
## rune-trap d'arcane, qui semblait pouvoir l'être, est un rune circulaire). La CROIX est donc retenue : elle ne
## dessine pas un carré, mais elle ne ment pas sur la forme autant qu'un cercle le ferait. ⭐⭐ LE JOUR OÙ L'AUTEUR A
## UN CARRÉ — le sien, ou un que je génère — C'EST CETTE SEULE LIGNE QUI CHANGE, et rien d'autre.
const TELEGRAPH_DU_CARRE := "res://Assets/VFX/telegraphs/aoe-cross-warn/aoe-cross-warn.tscn"
## Le nombre maximum de lignes gardées dans le journal — le même esprit que le journal du combat classique
## (`combat.gd::LOG_LIGNES_MAX`) : sans ce plafond, un long combat ferait grossir le texte sans fin.
const LIGNES_JOURNAL_MAX: int = 200
## La hauteur du panneau de FIN de combat, qui reste au bas de l'écran (voir `_annoncer_la_fin`) : c'est un
## panneau d'un autre genre que celui du tour, et il n'a rien à voir avec les trois zones ci-dessus.
const HAUTEUR_PANNEAU_DE_FIN: float = 180.0
## ⭐⭐⭐ LE RYTHME DU TOUR D'UN MONSTRE A DÉMÉNAGÉ DANS GameConstants (16 déc. 2026, demande de l'auteur : « quand
## un ennemi agit, j'aimerais qu'on ralentisse un peu la vitesse des animations (projectiles) et j'aimerais qu'on
## ait besoin de cliquer entre chaque action […] pour le moment les ennemis enchaînent leurs actions sans repos »).
## Ce sont des nombres qu'on tourne entre deux essais — le battement qui reste avant qu'un monstre commence à jouer
## (GameConstants.PAUSE_DE_L_IA) et la vitesse de ses animations (GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE) — et
## la convention de ce projet les range au même endroit, avec les autres réglages du jeu. Les deux s'y lisent
## ensemble, avec leurs raisons.
##
## ⚠️⚠️ LE CLIC QUI SÉPARE SES ACTIONS N'EST PAS UN RÉGLAGE : c'est la règle, et elle vit ici (voir
## `_attendre_le_clic`).
## La largeur d'une étiquette de créature. ⚠️ LARGE À DESSEIN : une étiquette étroite coupait « Aarakocra B »
## à moitié et faisait chevaucher deux noms voisins. Elle est centrée sur le corps, donc elle déborde des
## deux côtés sans rien déplacer.
const LARGEUR_ETIQUETTE: float = 180.0

## ⭐⚠️ LA GRAINE DU DÉPLOIEMENT (16 déc. 2026) : 0 veut dire « au hasard », comme partout dans ce projet — c'est
## ce que voit le joueur, et RIEN ne change pour lui. Un essai qui veut un plateau REPRODUCTIBLE la pose entre
## l'instantiate() et l'add_child(), donc AVANT le _ready qui déploie : `DeploiementTactique.placer` acceptait déjà
## une graine, il ne manquait que le chemin pour la lui donner.
## ⚠️ POURQUOI ELLE EXISTE : sans elle, trois essais du combat tactique rougissaient ou verdissaient SUR UN CODE
## IDENTIQUE — les étiquettes qui se chevauchent, l'aperçu du mur rogné autrement, et le clic qui tombe une case à
## côté — parce que la troupe et les monstres ne sont jamais aux mêmes cases d'un montage à l'autre.
var graine_du_deploiement: int = 0
## ⚠️⚠️ DEUX ÉTIQUETTES VOISINES NE PEUVENT PAS COEXISTER SUR LA MÊME LIGNE (14 déc. 2026) : chacune fait
## LARGEUR_ETIQUETTE (180 px) et se pose CENTRÉE sur son pion, alors qu'une case ne fait que
## GameConstants.PIXELS_PAR_CASE (64). Deux créatures côte à côte se lisaient donc « HÉROS D HÉROS C » —
## un chevauchement de 116 px, inscrit dans les nombres et non dans un accident de placement.
## La seule issue qui ne touche NI à la police NI à la taille des cases est de les DÉCALER VERTICALEMENT :
## chaque colonne pose son nom un cran plus haut que la précédente, sur TROIS niveaux (voir
## _place_de_l_etiquette_sur).
## ⚠️⚠️ TROIS, ET NON DEUX (15 déc. 2026) : avec deux niveaux, deux créatures séparées de DEUX colonnes —
## donc de même parité — tombaient au même cran et se recouvraient encore de 52 px. C'est un essai qui l'a
## montré, pas l'œil : le défaut datait du premier jour et personne ne l'avait vu à l'écran.
## ⚠️ LA VALEUR EST MESURÉE, PAS DEVINÉE : une étiquette fait 180 de large et **25 de haut** en vrai (sa
## taille demandée est 22, mais la police de 17 et son contour la font grandir) — 30 laisse donc un vrai jour
## entre deux noms, au lieu des 4 px qu'un 26 calculé de tête aurait laissés.
## ⭐ ET TROIS NIVEAUX SUFFISENT, par arithmétique : à quatre colonnes (256 px) le jour horizontal dépasse
## déjà la largeur d'un nom.
const CRAN_DES_ETIQUETTES_VOISINES: float = 30.0
## ⭐ LE TEMPS D'UNE CASE POUR L'IMAGE QUI MARCHE : le déplacement se fait CASE PAR CASE, le long du trajet que
## le plateau a calculé. C'est ce qui rend le mouvement lisible — on voit la créature contourner un pilier au
## lieu de le traverser, et l'on voit par où elle passe — et c'est un réglage d'auteur : à monter pour un pas
## lourd, à baisser pour un pas vif. Zéro fait sauter l'image à sa case.
const DUREE_PAR_CASE: float = 0.20


## ==============================================================================
## CE QUE L'ÉCRAN LIT DE LA PARTIE
## ==============================================================================

var regles: ReglesCombat = null
var terrain: FicheTerrainCombat = null
## ⭐⭐⭐ LA MISSION QUE CETTE PARTIE JOUE (21 déc. 2026), ou nulle : elle apporte sa carte, ses unités et son
## objectif (voir `FicheMission`). ⚠️ NULLE EST LE CAS DE TOUT LE JEU D'AUJOURD'HUI — et c'est ce qui garantit que
## rien n'a bougé : chaque fois que ce champ est nul, la préparation du combat est celle d'hier, mot pour mot.
var mission: FicheMission = null
var plateau: PlateauTactique = null
var equipe: Array[FicheEntite] = []
## ⭐⭐⭐⭐⭐ LA MÉMOIRE DU COMBAT POUR LES EFFETS DE TERRAIN (23 déc. 2026) : quelles cases ont déjà déclenché leur
## ÉVÉNEMENT, et quelle source chaque unité porte. ⚠️ ELLE VIT ICI, À CÔTÉ DU PLATEAU, PARCE QUE C'EST UN FAIT DU
## COMBAT ET NON DU TERRAIN : la même case jouée deux fois doit pouvoir déclencher deux fois. Voir `EffetsDuTerrain`.
var effets_du_terrain := EffetsDuTerrain.new()
## ⭐⭐⭐⭐⭐ LA QUESTION DE LA PLACE (23 déc. 2026) : les objets qu'on peut jeter quand il n'y a plus de place
## pour un objet trouvé, et celui que le joueur vient de choisir. ⚠️ Deux membres plutôt qu'un dictionnaire : la
## fenêtre écrit son choix ici, et c'est ce que lit la fonction qui attend (voir `_proposer_de_jeter`).
var _objets_jetables: Array[FicheItem] = []
var _objet_a_jeter: FicheItem = null
## ⚠️ L'unité À QUI LA QUESTION EST POSÉE, et non `unite_active` : ce n'est pas forcément la même (un monstre
## peut marcher sur une case pendant son tour, et c'est LUI qu'on délesterait). La réponse se lit ici.
var _unite_qui_prend: FicheEntite = null
var groupes: Array[GroupeEnnemis] = []
## ⭐⭐⭐ LES ALLIÉS INVOQUÉS PAR LA TROUPE (21 déc. 2026) : une créature appelée par un HÉROS ne peut pas entrer
## dans `equipe` — ce tableau EST la troupe de la partie, et l'invoqué y serait soigné, identifié, et reparti dans
## la sauvegarde. Elle ne peut pas non plus entrer dans `groupes`, qui sont les bandes d'EN FACE : l'y mettre
## ferait compter un allié comme un ennemi à tuer, et la victoire changerait de sens.
##
## Elle vit donc ici, seule — et ce qu'elle EST se lit sur le PLATEAU : posée au camp des héros, elle est de leur
## côté pour tout le monde, parce que « la cible la plus proche » et « les cibles à portée » ne connaissent que des
## CAMPS et sautent les mêmes. C'est ce qui fait qu'un allié se bat pour la troupe sans une ligne de plus, et que
## les créatures d'en face le voient comme une cible.
##
## ⚠️ La naissance passe par `GroupeEnnemis.instance_de` (duplicata, ses PV à elle) : jamais la fiche du catalogue.
var allies: Array[FicheEntite] = []
## L'ordre du tour : la file de `ReglesTactiques`, la même que celle de l'écran de combat.
var ordre: Array[FicheEntite] = []
var index_du_tour: int = 0
var unite_active: FicheEntite = null
## Ce que l'unité active peut atteindre ce tour-ci, et qui elle peut frapper.
var positions_atteignables: Dictionary = {}
var cibles_possibles: Array[FicheEntite] = []
var combat_fini: bool = false

## Ce que la PRÉSENTATION est en train de montrer : tant qu'une image marche, on ne prend aucun clic et le tour
## attend. ⚠️ Les RÈGLES, elles, ont déjà eu lieu — le plateau est à jour avant le premier pas.
var mouvement_en_cours: bool = false
## ⭐ L'ACTION DU TOUR EST-ELLE DÉPENSÉE ? Un combattant BOUGE (une fois) et AGIT (une fois) : après une
## attaque, une posture défensive ou une cachette, plus rien n'est cliquable et « Fin du tour » est la sortie.
## ⭐⭐⭐⭐⭐ L'ACTION STANDARD DU TOUR EST-ELLE ÉPUISÉE ? (11 janv. 2027)
##
## ⚠️ CE N'EST PLUS UN DRAPEAU À PART : c'est la lecture de la réserve de l'unité active
## (`FicheEntite.actions_restantes`, dépensée par `ActionsDeCombat.payer_l_action`). Avec le défaut `actions = 1`,
## il dit exactement ce que disait l'ancien booléen : vrai dès qu'une action standard est prise. Avec deux actions
## ou plus, il ne s'allume qu'à la DERNIÈRE — les boutons restent donc vivants tant qu'il en reste une.
## ⚠️ LE SETTER EXISTE POUR LES ESSAIS ET LES ANCIENS APPELS : `action_prise = false` rend une action standard à
## l'unité active (comme l'ancien drapeau qu'on remettait à faux), `action_prise = true` la lui retire.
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
## Le trajet que la dernière image a suivi (départ compris), tel que le plateau l'a calculé. ⭐ ÉPROUVABLE SANS
## ATTENDRE UNE SEULE IMAGE : voir le test qui vérifie que ce trajet contourne les murs.
var dernier_chemin: Array[Vector2i] = []

## --- LES IMAGES DE L'ÉCRAN ---
var fond: TextureRect = null
var carte: Node2D = null
var etiquettes_tour: VBoxContainer = null
## La barre d'initiative, TOUT EN HAUT sur toute la largeur, et le panneau de droite resserré : les deux zones
## que l'auteur a demandées (voir les constantes de disposition en tête de fichier).
var barre_initiative: PanelContainer = null
var panneau_du_tour: PanelContainer = null
var label_tour: Label = null
var label_ordre: RichTextLabel = null
var label_aide: Label = null
## ⭐⭐⭐ LE JOURNAL EST UN RichTextLabel BORNÉ QUI DÉFILE (16 déc. 2026, décision de l'auteur : « journal longueur
## fixe avec défilement ») : `scroll_active` le rend défilant, `scroll_following` le fait DESCENDRE tout seul sur
## la dernière ligne quand le texte grandit, et c'est `HAUTEUR_JOURNAL` qui borne sa hauteur — jamais son contenu.
var label_journal: RichTextLabel = null
## Les boutons du tour, mis à jour à chaque changement d'unité active (voir _mettre_les_boutons_a_jour).
var bouton_defense: Button = null
## ⚠️⚠️ LE BOUTON DE LA CACHETTE A QUITTÉ LA COLONNE LE 18 DÉC. 2026 (demande de l'auteur : « Se cacher » devient
## une option du menu « Compétences & Aptitudes ») — IL N'EST PAS SUPPRIMÉ POUR AUTANT : c'est lui qui porte le mot de
## l'action et son icône, et c'est son gestionnaire (`_on_cacher`) que l'entrée du menu appelle. Rien d'autre n'a
## bougé : ni ses conditions, ni son jet, ni la façon dont les essais le lisent.
var bouton_cacher: Button = null
## ⭐⭐ LE BOUTON D'ATTAQUE, gardé pour pouvoir S'ÉTEINDRE comme les autres (15 déc. 2026 : « le bouton attaque
## ne se grise jamais même après avoir attaqué »). Il était le SEUL des quatre sans membre, donc le seul que
## _mettre_les_boutons_a_jour ne connaissait pas : il restait allumé après la frappe. Un bouton allumé qui ne fait
## plus rien est un mensonge à l'écran, même s'il ne permet pas une seconde frappe.
var bouton_attaquer: Button = null
## ⭐⭐ LE MÊME NŒUD POUR LE TELEGRAPH QUI SUIT LA VISÉE, et la rotation naturelle de sa scène, retenue à la
## création pour pouvoir la réappliquer à chaque déplacement (voir _suivre_la_zone_du_regard).
var telegraph_survole: Node = null
var telegraph_rotation_naturelle: float = 0.0

## ⭐⭐ LA FICHE D'UN ADVERSAIRE, bâtie à la première demande puis RÉUTILISÉE — la règle de tous les panneaux de ce
## jeu (voir l'écran classique). ⚠️ `PopupFicheAdversaire` est une CLASSE QUI SE BÂTIT ELLE-MÊME (`.new()`) : elle
## n'a pas de scène, contrairement à PopupFichePerso dont le `_ready` a besoin des nœuds de la sienne.
var _fiche_adversaire: PopupFicheAdversaire = null

var sprites: Dictionary = {}
var etiquettes: Dictionary = {}
## ⭐⭐ L'ÉTAT D'ANIMATION DE CHAQUE CRÉATURE ANIMÉE (17 déc. 2026) : `walk`, `attack`, `hurt`, `die`… C'est lui qui
## décide si un clip PASSAGER doit retomber au repos quand il se termine (voir `_sur_animation_terminee`). Une
## créature sans série n'y figure pas — elle est dessinée par un `Sprite2D`, qui ne sait pas animer.
var etats_animes: Dictionary = {}
## ⭐⭐⭐ LE SENS DE LA DERNIÈRE ACTION DE CHAQUE CRÉATURE (22 déc. 2026, demande de l'auteur : « nos sprites devraient
## avoir 3 idle orientés sur la map afin de diriger leur regard dans le sens de leur dernière action (sinon tout le
## monde regarde dans la même direction, ennemis inclus) »).
##
## ⚠️⚠️ SANS CE CARNET, TOUT LE MONDE REGARDE DU MÊME CÔTÉ : la MARCHE et l'ATTAQUE demandent bien leur direction
## (`_animer(…, &"walk", …)`), mais le RETOUR AU REPOS ne la demande pas — et une créature qui retombe au repos sans
## direction prend le même clip que toutes les autres. C'est ce carnet qui s'en souvient (voir `_animer`).
## ⚠️ `Direction.AUCUNE` n'y est JAMAIS écrit : demander un état sans direction ne dit rien du regard, ça ne l'efface
## pas. Et un combat neuf repart d'un carnet vide — au premier geste, chacun se tourne.
var directions_animees: Dictionary = {}
## LA CRÉATURE DONT L'IMAGE EST EN TRAIN DE MARCHER (voir `_deplacer_l_image`) : c'est elle qu'on remet au repos à
## la fin du trajet — les autres n'ont pas bougé et n'ont rien à y faire.
var _creature_en_mouvement: FicheEntite = null

## ⭐⭐⭐ LE POUVOIR CHOISI POUR CE TOUR : une entrée d'`ActionsDeCombat.actions_possibles` (un sort une
## capacité, un objet qui en porte un), vide tant qu'aucun n'est choisi. Tant qu'il l'est, un clic sur une
## créature LANCE ce pouvoir au lieu de frapper à l'arme — c'est le joueur qui a désigné ce qu'il fait, et
## c'est donc lui qui décide. Le ciblage, lui, reste ici : la couche reçoit ses cibles.
var pouvoir_choisi: Dictionary = {}
## ⭐⭐ L'ATTAQUE DE BASE EST ARMÉE OU NON (14 déc. 2026, demande de l'auteur : « je veux que ce soit un choix,
## pas quelque chose qui peut arriver sur une erreur de clic »). C'est le SEUL état qu'ajoute le bouton
## « Attaquer » : la liste des créatures à portée de l'arme est déjà remplie à chaque début de tour (voir
## _cibles_a_portee) et allume déjà le rouge dans le dessin. Sans ce drapeau, un clic ne frappe plus — il
## explique.
var attaque_armee := false
## ⭐⭐ LE DÉPLACEMENT DÉJÀ PARCOURU, en points (14 déc. 2026, demande de l'auteur : « si on utilise pas tout son
## déplacement d'un coup laisse ce qu'il reste en possibilité — permettre de se déplacer en plusieurs fois,
## réduire la zone bleue au fur et à mesure »). Il se remet à zéro à chaque tour neuf, et s'ajoute à chaque pas.
## ⚠️⚠️ LE COÛT EST CELUI DU TERRAIN : le plateau facture plus cher une case difficile (voir PlateauTactique,
## cout_de), et c'est ce prix-là qu'on additionne — jamais un simple nombre de cases.
## ⭐⭐⭐⭐⭐ ET C'EST UN FLOTTANT DEPUIS LE 23 DÉC. 2026 (demande de l'auteur : un terrain peut coûter 1,5 case).
## ⚠️⚠️ LE TYPE COMPTE AUTANT QUE LA VALEUR, ET C'EST MESURÉ : `var x: int = 0` qui reçoit `x += 1.5` vaut 3 et
## n'échoue pas — la demi-case disparaîtrait EN SILENCE, à chaque pas, sans qu'aucune erreur ne le dise.
var deplacement_depense := 0.0
## ⭐⭐ LA CASE QUE LA SOURIS SURVOLE, pour montrer la FORME d'un pouvoir de zone (14 déc. 2026, quatrième
## demande de l'auteur : « quand on sélectionne attaquer ou une capacité, afficher sa zone d'action/effet en
## surbrillance »). Hors du plateau, elle vaut une case impossible : ainsi l'aperçu disparaît tout seul quand la
## souris sort de la carte, sans qu'aucun code n'ait à le lui dire.
## ⚠️⚠️ ELLE N'EST QU'UNE POSITION : rien n'est dessiné ni décidé ici. L'aperçu se DÉDUIT de cette case et du
## pouvoir choisi, à chaque dessin — il ne peut donc jamais rester affiché après coup, contrairement à un état
## qu'il faudrait penser à éteindre partout.
var case_survolee := Vector2i(-1, -1)
## ⭐⭐⭐ LE TOUR DU MUR, EN HUITIÈMES (15 déc. 2026, demande de l'auteur : « pour le mur, il serait possible
## d'activer le clic bouton droit afin de l'orienter dans les 8 directions, en le faisant pivoter à chaque
## clic ? »). 0 veut dire « je ne dis rien » : le mur suit alors le clic, comme il l'a toujours fait. Les sept
## valeurs suivantes le font tourner, une par clic droit, en passant par ReglesTactiques.PAS_DES_HUIT_DIRECTIONS.
## ⚠️ IL SE REMET À ZÉRO QUAND LE POUVOIR S'OUBLIE (voir _depenser_l_action et _on_attaquer) : sans cela, le mur
## suivant hériterait de la rotation du précédent, ce qui n'aurait aucun sens.
var rotation_du_mur := 0
## Le bouton qui ouvre la liste des pouvoirs de l'unité active, et cette liste elle-même.
var bouton_pouvoirs: Button = null
## ⭐⭐⭐ LE BOUTON « OBJET », À PART DE « POUVOIRS » (demande de l'auteur, 16 déc. 2026 : « un bouton Objet à
## part »). C'est le pendant exact du bouton « Objet » du combat classique : les sorts d'un côté, les objets
## utilisables de l'autre. ⚠️ Ce qui les sépare est le TYPE lu dans `actions_possibles` (voir
## `_remplir_le_menu_des_pouvoirs`) — l'écran ne tient aucune liste d'objets à lui, il partage celle de la règle.
var bouton_objet: Button = null
## ⭐⭐⭐ LE BOUTON « ÉQUIPER » (demande de l'auteur, 16 déc. 2026 : « equiper consomme l'action principale mais
## laisse le déplacement disponible »). ⚠️ SA NUANCE N'A DEMANDÉ AUCUN CODE SPÉCIAL : depuis que les actions et le
## déplacement sont deux ressources séparées, `_depenser_l_action()` paie l'action SANS toucher aux cases bleues.
## Équiper en profite comme les autres actions — c'est exactement ce qu'on veut d'une règle bien placée.
var bouton_equiper: Button = null
## ⭐⭐⭐ LE BOUTON « COMPÉTENCES & APTITUDES » (demande de l'auteur, 18 déc. 2026), posé juste après « Sorts &
## Capacités » — c'est la place que la même action tient dans le combat classique, et les deux écrans doivent offrir
## les mêmes actions DANS LE MÊME ORDRE. ⚠️ Il n'a PAS d'icône : l'auteur n'en a fourni aucune pour cette action-là,
## et on n'en invente pas (voir IconesDesActionsDeCombat) — il garde donc son mot, comme « Fin du tour ».
var bouton_aptitudes: Button = null
## ⭐⭐⭐ « SE DÉPLACER » (demande de l'auteur, 21 déc. 2026) : « en mode tactique ou stratégique, mettre le choix de se
## déplacer dans un bouton plutôt que direct par défaut sur un clic (ça m'est arrivé plusieurs fois de cliquer pour un
## message et en même temps de déplacer mon prochain personnage) ».
##
## ⚠️⚠️ IL NE CALCULE RIEN : la zone bleue était déjà connue (`positions_atteignables`, posée à l'ouverture du tour).
## Ce bouton ne fait que lui DONNER LA PAROLE — sans lui, elle s'allumait toute seule, et le premier clic venu faisait
## avancer le personnage. C'est un bouton de PORTE, pas de règle.
var bouton_se_deplacer: Button = null
## ⭐⭐ LE BOUTON « FIN DU TOUR », TENU ICI (21 déc. 2026) : il demande à s'ÉTEINDRE « quand c'est le tour d'un
## adversaire » — et un bouton local à la construction du panneau ne se grise pas.
var bouton_fin_de_tour: Button = null
## ⭐⭐⭐ LE DÉPLACEMENT EST-IL ARMÉ ? Vrai après « Se déplacer », faux à chaque tour neuf (voir `_ouvrir_la_main`), et
## c'est LUI SEUL qui autorise un clic à faire avancer l'unité (voir `_unhandled_input`) — le bouton l'allume, le
## dessin s'y fie, et le clic s'y soumet.
var deplacement_arme: bool = false
## ⭐⭐⭐ LE PLACEMENT MANUEL DES UNITÉS DU JOUEUR (21 déc. 2026, chantier demandé par l'auteur : « placement manuel
## des unités »). Vrai du début d'une bataille À MISSION jusqu'à ce que le joueur ait cliqué « Commencer le combat » :
## pendant ce temps il place ses héros DANS LEUR ZONE DE DÉPLOIEMENT, sans dépenser un point de mouvement et sans
## qu'aucun tour ne commence.
##
## ⚠️⚠️ C'EST LE MÊME GESTE QUE LE DÉPLACEMENT, ET C'EST VOULU : on remplit `positions_atteignables` (le dessin peint
## ces cases), on allume `deplacement_arme` (il en fait des cases cliquables), et le clic passe par `_deplacer` — la
## seule porte qui pose un corps sur le plateau. Ce qui change tient en trois points : la zone est celle du
## déploiement (voir `_cellules_du_placement`), elle ne se réduit pas quand on avance, et rien ne commence avant le
## mot de la fin.
var placement_en_cours: bool = false
## Le héros que le joueur est en train de placer — celui dont les cases bleues sont peintes (voir `_rafraichir_les_cellules_du_placement`).
var heros_en_placement: FicheEntite = null
## Le bouton qui referme le placement, « Commencer le combat » (voir `_construire_le_panneau_de_droite`).
var bouton_commencer: Button = null
## ⭐⭐⭐ LE JOUEUR CHOISIT-IL QUI AGIT, EN CE MOMENT ? (21 déc. 2026, demande de l'auteur : « on doit pouvoir choisir
## l'ordre qu'on veut ».) Vrai dans un mode SANS INITIATIVE — le stratégique, et lui seul aujourd'hui — tant qu'une
## autre unité de son camp attend son tour : le clic qui désigne l'unité passe alors avant tout le reste, et rien de
## la main habituelle ne s'ouvre (voir `_choisir_l_unite_qui_agit`).
var en_attente_du_choix: bool = false
## ⭐⭐⭐ LE TOUR EST-IL OUVERT ? (21 déc. 2026.) ⚠️⚠️ C'EST UNE NOTION À PART DE LA FENÊTRE DE CHOIX, et c'est ce qui
## permet à l'auteur de CHANGER D'AVIS : tant que rien n'est fait, le tour est ouvert (cases bleues, boutons vivants)
## ET la fenêtre reste ouverte, donc un clic sur un autre allié lui passe la main. Dès qu'une action est prise ou
## qu'un pas est fait, la fenêtre se referme — mais le tour, lui, reste ouvert.
##
## ⚠️ Sans cette distinction, les boutons auraient été éteints pendant tout le tour, ou allumés avant que quiconque
## soit désigné. Deux questions, donc deux drapeaux.
var unite_ouverte: bool = false
## ⭐⭐⭐ LES TUILES DE LA CARTE DE LA MISSION, SOUS LE PLATEAU (21 déc. 2026, demande de l'auteur : « comme tu as dit
## les tuiles ne se dessinent pas sur la carte de combat tu peux faire »). Voir `_peindre_les_tuiles`.
var tuiles_de_la_carte: Node2D = null
## ⭐⭐⭐ LA FICHE DE PERSONNAGE, MONTÉE DANS CET ÉCRAN (décision de l'auteur : « on réutilise toujours le même
## écran d'inventaire »). C'est LA fiche de la taverne et du combat classique (Scenes/Hub/popup_fiche_perso.gd),
## ouverte en mode « équipement seul » : on paie son tour pour changer son matériel, jamais pour monter de niveau
## au milieu d'une mêlée. ⚠️ L'écran tactique ne l'avait jamais instanciée : c'est cet ajout qui rend Équiper
## possible, et rien d'autre.
var popup_fiche_perso: PopupFichePerso = null
## Vrai pendant que la fiche est ouverte (mêmes drapeaux que le combat classique, et pour la même raison) : c'est
## ce qui distingue « on referme après avoir regardé » de « on referme sans être passé par le bouton ».
var _equipement_en_cours: bool = false
## ⭐ Vrai si la fiche a MODIFIÉ quelque chose : c'est ce qui fera payer l'action (voir _sur_equipement_ferme).
## ⚠️ Regarder son sac ne coûte rien — c'est la règle du combat classique, et elle vaut ici mot pour mot.
var _equipement_modifie: bool = false
var menu_pouvoirs: PopupMenu = null
## Ce que le menu propose, dans l'ordre : c'est `id_pressed` qui rend un index, et l'on retrouve ainsi l'entrée
## exacte — un sort ou un objet — que le joueur a cliquée.
var entrees_du_menu: Array = []


func _ready() -> void:
	regles = GameState.get_regles()
	# ⭐⭐⭐ LA MISSION, SI LA PARTIE EN JOUE UNE (21 déc. 2026) : elle apporte sa carte, ses unités et son objectif
	# (voir `FicheMission`). ⚠️ NULLE EST LE CAS DE TOUT LE JEU D'AUJOURD'HUI, et la préparation qui suit est alors
	# mot pour mot celle d'hier — c'est la promesse de ce chantier.
	# ⭐⭐⭐ LA MISSION JOUÉE SE COMPLÈTE PAR SA CARTE (21 déc. 2026, retour de l'auteur : « quand je lance la mission
	# depuis le fichier mission et pas depuis la map, les unités ne démarrent pas là où elles doivent être et leur zone
	# ressemble à une bande »). ⚠️⚠️ LES DEUX DÉFAUTS VENAIENT DE LÀ : sa mission ne porte QUE le chemin de sa carte,
	# donc son terrain était NUL — l'écran prenait le plateau d'arène par défaut, dont les maisons ne sont pas des murs,
	# et la bande du mode, faute de zone peinte. La carte est la base, la mission recouvre ce qu'elle a vraiment écrit
	# (voir `CarteStrategique.mission_complete`). ⚠️ Sans carte, ou sans mission, rien ne change : la même porte rend la
	# mission telle quelle, mot pour mot.
	mission = Cartes.mission_complete(GameState.mission_en_cours)
	terrain = _le_terrain_du_combat()
	plateau = terrain.creer_plateau()
	equipe = _la_troupe()
	groupes = _les_groupes_d_en_face()

	var restes := _deployer_les_deux_camps()
	ordre = ReglesTactiques.ordre_initiative(_tous_les_combattants(), regles)

	_construire_l_ecran()
	# ⭐⭐⭐ LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026). Le panneau et ses boutons
	# viennent d'être bâtis en code (voir `_construire_le_panneau`) : c'est le seul moment où l'on peut les
	# habiller. Mêmes quatre icônes que l'écran de combat classique, et le même unique endroit pour leurs
	# chemins : `IconesDesActionsDeCombat`.
	_poser_les_icones_des_actions()
	# ⭐⭐⭐ LE « ▼ CLIC POUR CONTINUER » CLIGNOTE DOUCEMENT, comme celui de l'écran classique (voir combat.gd::_ready,
	# qui monte le même tween) : il ne se voit que pendant l'attente d'un tour de monstre, et c'est son clignotement
	# qui le fait lire comme une invitation plutôt que comme un reste d'interface.
	#
	# ⚠️ UN TWEEN QUI BOUCLE, POSÉ UNE SEULE FOIS ICI : le montrer et le cacher ne fait que basculer sa visibilité
	# (voir `_attendre_le_clic`) — sans cela, chaque attente d'un long combat empilerait un tween de plus.
	if indicateur_attente != null:
		var tween_attente := create_tween().set_loops()
		tween_attente.tween_property(indicateur_attente, "modulate:a", 0.35, 0.6)
		tween_attente.tween_property(indicateur_attente, "modulate:a", 1.0, 0.6)
	_poser_le_decor()
	_creer_les_images()

	# ⭐⭐⭐⭐ CE QUE LA TROUPE SAIT DES CRÉATURES EN FACE (24 déc. 2026, demande de l'auteur : « dans le système
	# SRPG il faudrait que ce soit comme le d100 stp (pour le moment je n'ai que des ??? quand je regarde la fiche
	# d'un ennemi) »).
	# ⚠️⚠️ CE N'EST PAS SEULEMENT LA RÈGLE DU JET QUI MANQUAIT, C'EST L'IDENTIFICATION ELLE-MÊME : cet écran
	# n'hérite PAS de `combat.gd` (il étend `Control`), il ne passait donc jamais par
	# `Identification.identifier_pour_le_combat` et la mémoire de la partie restait vide — d'où des fiches
	# couvertes de « ??? » quelle que soit la connaissance de l'équipe.
	# ⭐ Le savoir est celui de la PARTIE (GameState.bestiaire) : identifié ici, un ennemi reste connu du couloir
	# comme de la carte, et un adversaire déjà reconnu ne redescend jamais.
	# ⚠️ ET ON NE PASSE QUE LES GROUPES D'EN FACE : `allies` (les invocations de la troupe) n'est pas une bande à
	# identifier — il ne ferait qu'inscrire au bestiaire le nom d'un ami.
	# ⚠️ Les membres d'un groupe sont LES MÊMES OBJETS que ceux posés sur le plateau (voir `_tous_les_combattants`) :
	# identifier le groupe identifie bien ce que le joueur a sous la souris.
	# ⭐⭐⭐ ON L'IDENTIFIE ICI ET NON PLUS HAUT PARCE QUE SA PHRASE VA AU JOURNAL : `_dire` écrit dans un libellé
	# que `_construire_l_ecran` vient de bâtir, et la première version de ce chantier parlait avant que l'écran
	# n'existe.
	var en_face: Array[FicheEntite] = []
	for groupe in groupes:
		en_face.append_array(groupe.membres)
	var connaissances := Identification.identifier_pour_le_combat(en_face, equipe)
	# ⭐⭐⭐⭐ LA PHRASE DU JOURNAL SUIT LA MÊME RÈGLE QUE L'ÉCRAN CLASSIQUE (demande de l'auteur, 24 déc. 2026 :
	# « comme c'est automatique dans ces modes là tu peux retirer la phrase XXX identifie YYY (seulement quand
	# l'identification est auto) du journal ») : en SRPG et en d100 elle est VIDE et il n'y a rien à écrire ; en
	# d20, où la troupe tente vraiment sa chance, elle parle comme dans le couloir.
	for cle in connaissances:
		var phrase := str(connaissances[cle]["texte"])
		if not phrase.is_empty():
			_dire(phrase)

	if restes.size() > 0:
		_dire("%d créature(s) n'ont pas pu être posées : le plateau est trop petit." % restes.size())
	if ordre.is_empty():
		_dire("Personne à faire combattre : ni troupe, ni rencontre.")
		return
	# ⭐⭐⭐ LE PLACEMENT MANUEL PASSE AVANT LE PREMIER TOUR (21 déc. 2026, chantier demandé par l'auteur) : sur une
	# MISSION jouée dans un mode à zones, la bataille attend que le joueur ait placé ses unités — c'est
	# `_ouvrir_le_placement` qui le dit. Partout ailleurs (le jeu d'aujourd'hui : sans mission, en classique ou en
	# tactique), elle rend faux et le combat commence exactement comme avant.
	if _ouvrir_le_placement():
		return
	_commencer_le_tour()


## L'identifiant du terrain que le LIEU déclare — un étage de donjon aujourd'hui, une région le jour où cet
## écran saura laquelle (voir `FicheRegion.terrain_combat`). Vide = « je ne dis rien », et c'est l'arène par
## défaut qui répond.
func _terrain_declare_par_le_lieu() -> String:
	if GameState.etage_combat != null:
		return GameState.etage_combat.terrain_combat
	return ""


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
	# ⭐⭐⭐ LE PLAFOND DE CINQ EMPLACEMENTS SUIT LE MODE (21 déc. 2026, décision de l'auteur : « le mode stratégique
	# vient en supplément juste débloquer les limitations du nombre d'unités et ajouter le système d'animations ») :
	# en tactique, une rencontre de donjon tient dans l'écran ; en stratégique, elle s'étale sur la carte, et c'est
	# tout l'intérêt du mode.
	# ⚠️ LA LECTURE DES DONNÉES, ELLE, N'A PAS BOUGÉ D'UN CARACTÈRE (accès direct aux clés, comme hier) : seul le
	# NOMBRE de groupes lus change, et il ne change que si le mode le dit.
	var plafond := GameConstants.PLAFOND_DE_MONSTRES
	if GameConstants.les_plafonds_tombent(GameState.mode_de_combat()):
		plafond = GameState.rencontre_en_cours.size()
	var faits: Array[GroupeEnnemis] = []
	for i in range(mini(GameState.rencontre_en_cours.size(), plafond)):
		var donnees: Dictionary = GameState.rencontre_en_cours[i]
		faits.append(GroupeEnnemis.new(i, donnees.fiche, donnees.quantite, donnees.distance))
	return faits


## ==============================================================================
## LA MISSION (21 déc. 2026) — ce qu'une `FicheMission` change à cette préparation, et RIEN de plus
## ==============================================================================
##
## ⚠️⚠️ TOUT CE QUI SUIT EST DERRIÈRE « LA MISSION EST NULLE » : le jeu d'aujourd'hui prend la branche d'hier, mot
## pour mot, et c'est ce qu'un essai doit garder (voir Tests/test_missions.gd, « la préparation d'hier »). Ce que la
## mission apporte — sa carte, ses deux camps, ses points de pose, ses unités — ne touche aucune règle : le plateau,
## les jets, le journal et l'initiative restent les mêmes objets, appelés de la même façon.

## LA CARTE DE CE COMBAT : celle de la MISSION quand elle en apporte une, celle du LIEU sinon — et c'est alors la
## porte d'hier, au mot près (un étage de donjon qui déclare son terrain, ou l'arène par défaut).
func _le_terrain_du_combat() -> FicheTerrainCombat:
	if mission != null and mission.terrain != null:
		return mission.terrain
	return TerrainsDeCombat.pour_le_lieu(_terrain_declare_par_le_lieu())


## LES GROUPES D'EN FACE : ceux de la MISSION quand elle en aligne, ceux de la rencontre du donjon sinon.
##
## ⚠️⚠️ ET C'EST LÀ QUE TOMBE LE PLAFOND DE CINQ EMPLACEMENTS : une rencontre de donjon tient dans l'écran de combat
## classique, une mission n'a pas cette limite — c'est tout l'intérêt du mode (« pas de limites au nombre d'unités
## par camp »). La rencontre d'hier, elle, garde SON plafond : sa porte n'a pas changé d'un caractère.
func _les_groupes_d_en_face() -> Array[GroupeEnnemis]:
	if mission != null:
		return des_groupes(mission.ennemis)
	return _la_rencontre()


## DES `GroupeEnnemis` À PARTIR DE DONNÉES DE RENCONTRE — `{ fiche, quantite, distance }` par groupe, la forme que
## `TableDonjon.tirer_rencontre()` rend et que les deux écrans lisent. C'est la lecture des DEUX camps d'une mission.
##
## ⚠️ AUCUN PLAFOND (une mission en aligne autant qu'elle veut), et un groupe sans fiche est IGNORÉ plutôt que de
## faire tomber le combat : un fichier de mission à moitié écrit doit se voir dans le journal, pas planter l'écran.
## ⚠️ ELLE EST STATIQUE PARCE QU'ELLE NE LIT RIEN DE L'ÉCRAN : c'est de la fabrication de bandes, et un essai peut
## l'appeler sans monter une scène.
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


## ⭐⭐⭐ LA ZONE DU CAMP D'EN FACE, QUAND LE MODE S'EN SERT (21 déc. 2026) : les cases que la carte dessine pour lui, et
## RIEN quand le mode se déploie par bandes (tactique, classique).
##
## ⚠️⚠️ LE MODE DÉCIDE, JAMAIS LE SYSTÈME (mots de l'auteur : « ce qui dépend du plateau, c'est le mode de déploiement,
## en zone plutôt qu'en bandes comme on a fait dans les autres modes »). La zone n'est pas une règle de jeu, c'est une
## façon de poser ses troupes — un jeu d20 qui joue sur le plateau se déploie donc en bandes, comme hier.
##
## ⚠️ Et c'est la MÊME porte que le reste de l'écran : `GameState.mode_de_combat()`. Une mission, elle, se joue sur une
## configuration stratégique (l'arène comme la ville la lancent ainsi), donc les deux disent la même chose.
func _la_zone_du_camp_d_en_face() -> Array[Vector2i]:
	if mission == null or not _deploiement_en_zone():
		return [] as Array[Vector2i]
	return mission.cases_des_ennemis


## ⭐⭐⭐ LE DÉPLOIEMENT SE FAIT-IL PAR ZONES, OU PAR BANDES ? (21 déc. 2026) — c'est le MODE qui tranche (« ce qui
## dépend du plateau, c'est le mode de déploiement, en zone plutôt qu'en bandes comme on a fait dans les autres
## modes »), jamais le système : un jeu d20 joué sur le plateau se déploie en bandes, et un jeu SRPG qui se bat en
## tactique aussi.
##
## ⚠️⚠️ ÉCRIT UNE SEULE FOIS, PARCE QUE DEUX CHOSES LE DEMANDENT MAINTENANT : la zone du camp d'en face, et le
## placement manuel de la troupe (voir `_ouvrir_le_placement`). Deux copies de ce test finiraient par se contredire —
## l'une ouvrant une zone que l'autre refuse.
func _deploiement_en_zone() -> bool:
	return GameState.mode_de_combat() == GameConstants.ModeDeCombat.STRATEGIQUE


## LES DEUX CAMPS SUR LE PLATEAU. ⚠️ SANS MISSION, C'EST LE DÉPLOIEMENT D'HIER, appelé tel quel — la branche du
## jeu d'aujourd'hui est une seule ligne, et c'est elle qui porte la garantie « rien n'a bougé ».
##
## Avec une mission : la troupe de la partie si elle participe (la zone de la troupe, comme toujours), les unités de
## la mission (leur plan d'abord), et les groupes d'en face (chacun dans la bande de sa distance, à son plan quand
## la mission en donne un). Rend les créatures restées dehors — l'écran les ANNONCE, jamais ne les cache.
func _deployer_les_deux_camps() -> Array[FicheEntite]:
	if mission == null:
		return DeploiementTactique.placer(plateau, equipe, groupes, graine_du_deploiement)

	var restes: Array[FicheEntite] = []
	if mission.la_troupe_participe and not equipe.is_empty():
		# ⭐⭐⭐ LA ZONE DU JOUEUR EST LE REPLI DE SA PROPRE TROUPE (21 déc. 2026 ; retour de l'auteur : « le 4ème membre
		# de l'équipe apparaît lui aussi dans la zone ennemie »). `placer_un_camp` enchaîne DÉJÀ les places peintes, puis
		# la zone du camp, puis la bande du mode — mais l'appel de la troupe ne lui donnait PAS sa zone : le surplus
		# tombait donc dans la bande de repli (celle de la troupe, colonnes 0 à 7 sur la carte de l'auteur), qui recouvre
		# la zone d'en face. L'appel des groupes adverses, lui, passait bien la sienne — et c'est pour ça qu'une unité
		# ajoutée en face se posait correctement dans la zone ennemie.
		restes.append_array(DeploiementTactique.placer_un_camp(
			plateau, equipe, mission.cases_de_la_troupe, GameConstants.CampTactique.HEROS,
			0, graine_du_deploiement, mission.zone_de_la_troupe
		))
	restes.append_array(_deployer_les_unites_de_mission())

	var plans_des_ennemis := FicheMission.positions_des_groupes(mission.ennemis)
	for i in range(groupes.size()):
		var points: Array[Vector2i] = (
			plans_des_ennemis[i] if i < plans_des_ennemis.size() else [] as Array[Vector2i]
		)
		# ⚠️ La BANDE suit la distance du groupe, exactement comme le déploiement par zone (voir `placer`).
		# ⭐⭐⭐ ET LA ZONE ENNEMIE DE LA CARTE PASSE AVANT ELLE — MAIS SEULEMENT EN STRATÉGIQUE (21 déc. 2026, décision
		# de l'auteur : « ce qui dépend du plateau, c'est le mode de déploiement, en zone plutôt qu'en bandes comme on a
		# fait dans les autres modes »).
		#
		# ⚠️⚠️ LA ZONE N'EST PAS UNE RÈGLE DE SYSTÈME, C'EST UNE FAÇON DE SE DÉPLOYER : c'est donc le MODE qui tranche,
		# jamais le système. Un jeu d20 qui joue sur le plateau se déploie en bandes, exactement comme hier ; un jeu SRPG
		# qui se bat en tactique aussi.
		restes.append_array(DeploiementTactique.placer_un_camp(
			plateau, groupes[i].membres, points, GameConstants.CampTactique.ENNEMIS,
			groupes[i].distance, graine_du_deploiement, _la_zone_du_camp_d_en_face()
		))
	return restes


## ⭐⭐⭐ LES UNITÉS DU JOUEUR POUR CETTE MISSION (21 déc. 2026) : elles naissent DUPLIQUÉES
## (`GroupeEnnemis.instance_de` — la seule façon d'entrer en jeu) et entrent dans **`allies`**, le conteneur du camp
## des héros qui ne touche NI `equipe_joueurs` (la partie, donc la sauvegarde) NI les bandes d'en face.
##
## ⚠️⚠️ C'EST TOUT CE QU'IL Y A À FAIRE, ET C'EST VOULU : `allies` porte déjà la naissance, le camp, la file
## d'initiative (`_tous_les_combattants`), les soins, les cibles et l'affichage. Une unité de mission est un allié
## invoqué qui était là dès le premier tour — aucune ligne de plus ailleurs, donc aucune règle recopiée.
##
## ⚠️ SEULES CELLES QUI SONT SUR LE PLATEAU ENTRENT DANS LE CAMP : une créature qu'on n'a pas pu poser serait un
## fantôme — dans la file d'initiative sans jamais être nulle part (l'écran, lui, annonce les restes).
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
	var tous: Array[FicheEntite] = []
	tous.append_array(equipe)
	# ⭐⭐⭐ LES ALLIÉS INVOQUÉS EN FONT PARTIE (21 déc. 2026) : c'est par cette porte qu'ils sont visibles de TOUT
	# le reste — les cibles, les zones, les déplacements et les images passent tous par ici, et un allié oublié ici
	# serait une créature qu'on ne pourrait ni voir, ni viser, ni soigner.
	tous.append_array(allies)
	for groupe in groupes:
		tous.append_array(groupe.membres)
	return tous


func _vivants() -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for combattant in ordre:
		if combattant != null and combattant.est_vivant():
			vivants.append(combattant)
	return vivants


## ⚠️ « HÉROS » VEUT DIRE « MEMBRE DE LA TROUPE », et rien d'autre : c'est ce que les gains, l'équipement et la
## fiche de personnage lisent. Un allié INVOQUÉ n'en est pas un (voir le champ `allies`).
func _est_un_heros(combattant: FicheEntite) -> bool:
	return equipe.has(combattant)


## Un allié invoqué par la troupe (voir le champ `allies`).
func _est_un_allie_invoque(combattant: FicheEntite) -> bool:
	return combattant != null and allies.has(combattant)


## ⭐⭐⭐ DE QUEL CÔTÉ SE BAT CE COMBATTANT (21 déc. 2026) : la troupe, ou ses invoqués. C'est ce que le JOURNAL lit
## pour choisir sa teinte — un allié invoqué se lit comme un allié, qu'il soit joué par le joueur ou par l'IA.
## ⚠️ Le plateau, lui, répond déjà à cette question par le CAMP (`plateau.camp_de`) : ces deux portes disent la
## même chose, l'une pour l'écran et le journal, l'autre pour la grille.
func _est_du_cote_des_heros(combattant: FicheEntite) -> bool:
	return _est_un_heros(combattant) or _est_un_allie_invoque(combattant)


## ⭐⭐⭐ QUI COMMANDE CE COMBATTANT ? (21 déc. 2026 — les deux voies de l'auteur, et la constante qui les sépare :
## `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA`).
##
## Un héros de la troupe : toujours le joueur. Un allié INVOQUÉ : l'IA par défaut — elle prend pour cibles le camp
## d'en face et considère les héros comme ses alliés, sans rien de plus à écrire — ou le JOUEUR quand la constante
## est mise à FAUX, auquel cas il ouvre sa main exactement comme celle d'un héros.
##
## ⚠️⚠️ C'EST LA SEULE QUESTION QUE SE POSE L'ÉCRAN POUR OUVRIR LA MAIN (voir `_ouvrir_la_main`) ET POUR ALLUMER
## SES BOUTONS (`_mettre_les_boutons_a_jour`) : héros et allié commandé passent par là, et tout le reste — les
## gains, l'équipement, la fiche de personnage — continue de lire `_est_un_heros`.
func _est_commande_par_le_joueur(combattant: FicheEntite) -> bool:
	if _est_un_heros(combattant):
		return true
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		return false
	return _est_un_allie_invoque(combattant)


## ⭐⭐⭐ LE NOM D'UN COMBATTANT, COLORÉ PAR LE VOCABULAIRE DU JOURNAL PARTAGÉ (voir JournalDeCombat.nom_de).
##
## ⚠️ C'EST ICI QUE VIT LA SEULE CHOSE QUE LE JOURNAL NE PEUT PAS DEVINER (décision de l'auteur : « les écrans ne
## passent au journal que ce qu'il ne peut pas savoir lui-même ») : QUI cet écran a mis d'un côté ou de l'autre. Le
## plateau ne reçoit que la troupe, ses invoqués et les membres de ses groupes, donc « pas du côté des héros » veut
## dire « une créature du camp d'en face » — et c'est tout ce que le journal a besoin de savoir pour la teinte.
## ⭐⭐⭐ UN ALLIÉ INVOQUÉ SE LIT COMME UN ALLIÉ (21 déc. 2026), qu'il soit joué par le joueur ou par l'IA : c'est
## `_est_du_cote_des_heros` qui répond, et non l'appartenance à la troupe.
##
## ⚠️ C'est le pendant exact de `combat.gd::_nom_colore` : même partage, même couleur, une seule palette.
func _nom_colore(entite: FicheEntite) -> String:
	if entite == null:
		return "quelqu'un"
	return JournalDeCombat.nom_de(entite.nom, _est_du_cote_des_heros(entite))


## ⭐⭐⭐ LA PORTÉE DE L'ATTAQUE, C'EST NOTRE RÈGLE : c'est L'ARME TENUE qui décide de l'allonge, et la portée
## naturelle de la créature ne sert qu'à défaut — un archer sans arc frappe au contact, un porteur de pique
## frappe à deux cases. L'écran de combat fait exactement ceci (combat.gd : la portée du monstre, puis celle de
## son arme si elle existe), et c'est la même lecture ici.
##
## ⚠️ On lit l'arme TENUE (`get_arme_equipee()`), pas `attaquer_avec_arme()` : cette dernière lance les dés de
## dégâts pour composer son résultat, et demander une portée ne doit pas faire rouler un dé.
func _portee_de(combattant: FicheEntite) -> int:
	var portee: int = combattant.portee
	var arme := combattant.get_arme_equipee()
	if arme != null:
		# ⭐⭐⭐ EN CASES D'ABORD (16 déc. 2026, retour de l'auteur : « le boomerang équipé par Alys a une portée de
		# 6 en mode tactique mais prend toujours la valeur du combat classique (long = 3) »). Il a raison, et le champ
		# le dit lui-même : `FicheItem.range_squares` est écrit « LA PORTÉE DE L'OBJET, EN CASES : l'allonge d'une
		# arme, la distance d'un objet qu'on jette » — et « 0 veut dire je ne dis rien ».
		# ⚠️⚠️ LA BANDE `portee` (mêlée, proche, long…) EST UNE NOTION DU COMBAT CLASSIQUE, où les créatures sont
		# ALIGNÉES ; sur une grille, la seule unité qui ait un sens est la CASE. La bande ne parle donc qu'À DÉFAUT,
		# quand l'objet ne dit rien en cases.
		portee = arme.range_squares if arme.range_squares > 0 else arme.portee
	# ⭐⭐⭐ SON ATTAQUE DE BASE COMPTE AUSSI (17 déc. 2026, retour de l'auteur : « son attaque de base est thunder
	# halbert qui porte à 7 cases, il n'utilise jamais une simple attaque, et il faisait comme ça avant »).
	#
	# ⚠️⚠️ MESURÉ, ET C'ÉTAIT LE DÉFAUT : Lashiec n'a AUCUNE arme équipée — sa fiche déclare son Thunder halbert comme
	# une ATTAQUE DE BASE. Cette porte ne lisait donc que `portee` (1) et l'écran le croyait au corps à corps : il
	# fonçait au contact avant de lancer un CÔNE QUI PORTE À 7, et il le faisait à chaque fois que le tirage du tour ne
	# lui donnait pas de pouvoir (55 % des tours). Sa portée, c'est la PLUS GRANDE de ce qu'il peut faire : son arme,
	# ET ses attaques de base — lues par la règle des zones (`ReglesTactiques.portee_effective_d_une_capacite`, où un
	# cône porte à sa `taille_de_zone`, donc 7 ici).
	#
	# ⚠️ Ce n'est PAS une règle inventée : c'est la même que celle des pouvoirs (`_portee_d_un_pouvoir`), et elle vaut
	# pour tout le monde — un héros dont la fiche déclare une attaque de base plus longue que son arme la voit aussi.
	for attaque in combattant.get_attaques_de_base():
		portee = maxi(portee, ReglesTactiques.portee_effective_d_une_capacite(attaque))
	return maxi(1, portee)


## ⭐⭐ LA PORTÉE QUI A COURS : celle du POUVOIR choisi s'il y en a un, celle de l'ARME sinon (14 déc. 2026).
## C'est la même question que se pose _cibles_a_portee, et la réponse ne doit venir que d'un endroit.
func _portee_en_cours() -> int:
	if not pouvoir_choisi.is_empty():
		# ⚠️ PAR LA FONCTION PARTAGÉE, ET NON PLUS PAR LA CAPACITÉ SEULE : c'est elle qui sait qu'un pouvoir servi
		# par un objet se lance à la portée DE CET OBJET (voir _portee_du_pouvoir_choisi).
		return _portee_du_pouvoir_choisi()
	if unite_active == null:
		return 1
	return _portee_de(unite_active)


## ⭐⭐⭐ LA MÊME QUESTION, POUR LE BAS DE L'INTERVALLE (24 déc. 2026, règle du mode stratégique) : à quelle distance la
## plus COURTE l'attaque en cours passe-t-elle ? C'est la jumelle de `_portee_en_cours`, et elle existe pour la même
## raison qu'elle : la nappe des cases et le rouge des cibles doivent dire LA MÊME CHOSE (voir `_cases_a_portee`, qui
## l'écrit en toutes lettres). ⚠️ Sans elle, un arc afficherait en jaune la case de son voisin — que `_cibles_a_portee`
## refuse désormais —, et l'aide visuelle mentirait exactement là où le joueur la croit.
##
## ⚠️ POUR UN POUVOIR, LE MINIMUM VIENT DE L'OBJET QUI LE SERT quand celui-ci en écrit un, de la capacité sinon : c'est
## la même règle du zéro que `_portee_du_pouvoir_choisi`, une donnée muette ne disant rien.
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


## ⭐⭐ LES CASES À PORTÉE DE L'UNITÉ, pour la nappe jaune/orangé (demande de l'auteur : « afficher les cases à
## portée (couleur claire jaune/orangée) »).
##
## ⚠️⚠️ LA RÈGLE N'EST PAS RECOPIÉE ICI : la distance est demandée à plateau.distance_des_corps, exactement comme
## le fait _cibles_a_portee pour décider qui est frappable. La nappe et le rouge disent donc forcément la même
## chose — et c'est ce qu'on veut d'une aide visuelle : si l'un se trompait, l'autre se tromperait pareil, et le
## joueur ne pourrait pas se fier à l'un plutôt qu'à l'autre.
## ⚠️ Les murs sont écartés : ils occupent une case, mais on ne les vise pas.
## ⭐⭐ LE BAS DE L'INTERVALLE COMPTE AUTANT QUE LE HAUT (24 déc. 2026, mode stratégique) : un arc ne frappe pas au
## contact, donc sa couronne ne doit pas couvrir la case de son voisin — voir `_portee_minimale_en_cours`.
func _cases_a_portee() -> Array[Vector2i]:
	return _cases_a_portee_de(unite_active, _portee_en_cours(), _portee_minimale_en_cours())


## ⭐⭐⭐ LA NAPPE DES CASES À PORTÉE, POUR N'IMPORTE QUI (16 déc. 2026). Elle est extraite de _cases_a_portee le jour
## où une SECONDE unité a eu besoin de la même couronne : la zone de menace d'un adversaire qu'on survole allume la
## même, à la même distance. Deux formules auraient fini par diverger, et une aide visuelle qui se trompe d'un côté
## et pas de l'autre est pire que pas d'aide du tout.
func _cases_a_portee_de(combattant: FicheEntite, portee: int, minimum: int = 1) -> Array[Vector2i]:
	if combattant == null or plateau == null or not plateau.est_posee(combattant):
		return [] as Array[Vector2i]
	return _cases_a_portee_depuis(
		plateau.origine_de(combattant), plateau.taille_de(combattant), portee, minimum
	)


## ⭐⭐⭐ LA MÊME COURONNE, DEPUIS N'IMPORTE QUELLE CASE (17 déc. 2026) : la zone de menace d'un adversaire survolé
## n'est pas sa portée DEPUIS SA CASE, c'est celle qu'il peut atteindre APRÈS AVOIR MARCHÉ — il faut donc tracer la
## couronne autour de chacune des cases où il peut s'arrêter (voir `_la_menace_survolee`).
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


## ⭐⭐⭐ SA PLUS GRANDE ATTAQUE OU CAPACITÉ (16 déc. 2026, troisième demande de l'auteur). La question que pose une
## zone de menace est « jusqu'où peut-il me toucher », et un adversaire qui a une arme longue OU un sort long menace
## jusqu'à LA PLUS LONGUE DES DEUX — jamais la moyenne, jamais la dernière lue.
##
## ⚠️⚠️ ON DEMANDE À LA RÈGLE, PAS À UNE SECONDE FORMULE : _portee_de pour l'arme, _portee_d_un_pouvoir pour chaque
## capacité — celle qui sait déjà qu'un pouvoir de forme se lance à sa range_squares, et qu'un pouvoir servi par un
## objet se lance à la portée de cet objet. Une formule recopiée ici aurait pu dire 12 là où le menu dit 0.
func _la_plus_grande_portee_de(combattant: FicheEntite) -> int:
	var plus_grande := _portee_de(combattant)
	if combattant == null:
		return plus_grande
	# ⚠️⚠️ ON MESURE LA PORTÉE **ZONE COMPRISE** (17 déc. 2026, règle de l'auteur : « on prend le range + 0.5*zone
	# pour une attaque de zone en général sauf pour un cone/blast où on prend la zone et range = 0 ») : un cône de 4
	# menace donc à 4, même si on ne le vise qu'à une case. La règle vit dans
	# `ReglesTactiques.portee_effective_d_une_capacite`, et c'est elle seule qu'on interroge.
	# ⭐ ET SEULEMENT LES CAPACITÉS UTILISABLES : `get_capacites_a_proposer_en_combat` écarte déjà celles qu'on ne
	# peut pas lancer (épuisées, sans mana, hors règles) — demande de l'auteur du 17 déc. 2026.
	for capacite in combattant.get_capacites_a_proposer_en_combat():
		plus_grande = maxi(plus_grande, ReglesTactiques.portee_effective_d_une_capacite(capacite))
	return plus_grande


## ⭐⭐⭐ LA ZONE DE MENACE DE L'ADVERSAIRE SURVOLÉ (16 déc. 2026, troisième demande de l'auteur : « ajouter la zone
## de menace d'un ennemi au survol — vert pour son déplacement, jaune pour la portée de sa plus grande
## attaque/capacité — seulement quand on survole sans avoir armé d'option »).
##
## ⚠️⚠️ RIEN N'EST STOCKÉ, DONC RIEN N'EST À ÉTEINDRE : comme l'aperçu de forme, elle se DÉDUIT à chaque dessin de
## la case survolée et de ce qui est armé. C'est un état qu'il faudrait penser à éteindre partout qui laisserait un
## vert fantôme après un clic — et il y a quatre endroits où une option s'arme ou s'oublie.
##
## ⚠️ ELLE SE TAIT DÈS QU'UNE OPTION EST ARMÉE, attaque ou pouvoir. C'est la demande de l'auteur, et c'est aussi ce
## qui est juste : une fois qu'on a choisi ce qu'on fait, la question n'est plus « que peut-il me faire » mais « où
## est-ce que je frappe », et deux nappes concurrentes se brouilleraient l'une l'autre.
##
## ⚠️⚠️ ET ELLE NE PARLE QUE D'UN VIVANT AUTRE QUE L'UNITÉ ACTIVE : survoler un cadavre, le sol ou le hors-carte ne
## montre rien — la menace d'un mort n'existe pas.
## ⭐⭐⭐ ELLE PARLE AUSSI D'UN ALLIÉ (17 déc. 2026, retour de l'auteur : « mes héros n'ont pas de zone de menace
## dessinée (mineur) »). Elle se taisait sur tout ce qui était du même camp que l'unité active : au tour d'un héros,
## survoler un autre héros ne disait donc rien, alors que c'est justement là qu'on se demande « jusqu'où celui-là
## peut-il aller frapper ce tour-ci ». ⚠️ SEULE L'UNITÉ ACTIVE RESTE EXCLUE : elle a déjà sa nappe à elle et son bleu
## sous la souris, et sa propre menace doublerait les deux.
func _la_menace_survolee() -> Dictionary:
	if attaque_armee or not pouvoir_choisi.is_empty():
		return {}
	if unite_active == null or plateau == null or not plateau.est_dans_la_carte(case_survolee):
		return {}
	var menace := _le_combattant_sur(case_survolee)
	if menace == null or not menace.est_vivant() or menace == unite_active:
		return {}
	# ⚠️ cases_accessibles rend un DICTIONNAIRE — la case où l'on peut s'arrêter, et le chemin qui y mène. Une nappe
	# n'a que faire du chemin, et l'ordre n'a aucune importance pour un dessin : on prend les cases.
	var vert: Dictionary = plateau.cases_accessibles(
		plateau.origine_de(menace), ReglesTactiques.points_de_mouvement(menace),
		[] as Array[Vector2i], menace
	)
	# ⭐⭐⭐ LA NAPPE JAUNE EST SA ZONE DE MENACE, et elle se calcule dans `_la_zone_de_menace_depuis` — la MÊME
	# fonction que celle de l'unité active, pour qu'il n'existe qu'une règle de menace dans cet écran.
	var jaune := _la_zone_de_menace_depuis(menace, vert.keys())
	# ⭐⭐⭐ L'INFO DU SURVOL SE POSE AILLEURS (voir `_suivre_la_souris`) : elle a besoin de la CASE sous la souris, et
	# c'est là qu'elle se lit. ⚠️⚠️ ELLE A VÉCU ICI UN MOMENT, ET C'ÉTAIT LE DÉFAUT : cette fonction n'est appelée que
	# quand une créature est survolée, donc l'info ne s'éteignait JAMAIS en quittant la proie (retour de l'auteur).
	return {
		"deplacement": vert.keys(),
		"portee": jaune,
		# ⭐⭐⭐ QUI ELLE DÉCRIT (17 déc. 2026) : le dessin en a besoin pour peindre LE CORPS et non son coin (voir
		# `_les_cases_du_ployage`). Un dictionnaire qui dit « voilà une zone » sans dire de QUI est une zone
		# incomplète — et c'est cette clé qui distinguera les nappes le jour où deux cohabiteront.
		"qui": menace,
	}


## ⭐⭐⭐ L'INFO DU SURVOL (21 déc. 2026, demande de l'auteur : « en mode tactique ou stratégique, afficher une courte
## info sur les chances de toucher — on a déjà le survol de la souris analysé sur les ennemis, un tooltip serait
## suffisant, juste un calcul de to hit »).
##
## ⚠️⚠️ ELLE COMPLÈTE LES NAPPES AU LIEU DE LES DOUBLER : le dessin dit OÙ une créature peut frapper, elle dit CE
## QUELLE A COMME CHANCES — et c'est l'unité ACTIVE qui vise, puisque c'est elle qui va frapper ce tour-ci.
##
## ⚠️ LE CHIFFRE VIENT DE LA PORTE UNIQUE (`ChancesDeToucher.pour`), donc des règles du combat en cours : les trois
## systèmes répondent chacun à leur façon, et un système qui ne saurait pas répondre (-1) n'écrit RIEN — jamais un
## pourcentage inventé. Le POUVOIR choisi est passé quand il y en a un : un sort ne se juge pas comme une épée.
##
## ⚠️ ON SE TAIT SUR LES SIENS : survoler un allié ne demande pas de le frapper, et une info-bulle qui le proposerait
## serait au mieux du bruit.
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
	# ⭐⭐⭐ LE CHIFFRE SEUL (21 déc. 2026, retour de l'auteur : « il est beaucoup trop long ! Affiche uniquement le %
	# quand on survole un ennemi, pas besoin de faire une phrase »). On est au-dessus de deux créatures déjà nommées,
	# en train de viser : « 77 % » suffit, et il ne cache plus le champ de bataille.
	etiquette.text = "%d %%" % pourcentage
	etiquette.visible = true


## ⭐⭐ LA NÔTRE, PAS CELLE DE GODOT (21 déc. 2026, retour de l'auteur : « le tooltip n'apparaît pas quand je survole
## un adversaire »).
##
## ⚠️⚠️ LA RAISON EST STRUCTURELLE, ET ELLE EXPLIQUE POURQUOI AUCUN `tooltip_text` N'AURAIT MARCHÉ ICI : cet écran
## IGNORE la souris (`_construire_l_ecran` pose `MOUSE_FILTER_IGNORE`, exprès, pour que ses clics lui parviennent par
## le chemin du clavier et de `_input`) — et Godot ne montre l'info-bulle d'un contrôle que s'il REÇOIT la souris. Le
## texte serait juste, personne ne l'aurait jamais lu.
##
## ⚠️ ELLE SE CRÉE À LA PREMIÈRE DEMANDE et se pose en dernier enfant (donc dessinée par-dessus), elle ne prend jamais
## le clic, et elle porte la couleur des SIENS : c'est la question du joueur (« qu'est-ce que je peux lui faire ? »),
## pas une parole de l'adversaire.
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


## ⭐⭐⭐ LA ZONE DE MENACE DE N'IMPORTE QUELLE CRÉATURE, DEPUIS SES CASES D'ARRÊT : la couronne de sa plus grande
## attaque tirée de CHAQUE arrêt possible, PLUS les arrêts eux-mêmes.
##
## Demande de l'auteur (17 déc. 2026) : « à quelle distance ce monstre peut-il attaquer au maximum ce tour-ci s'il se
## déplace à fond et utilise son attaque ayant le plus d'allonge ». ⭐ ELLE SERT AUX DEUX NAPPES — celle de l'adversaire
## survolé (`_la_menace_survolee`) et celle de l'unité active (`_la_menace_de_l_unite_active`) : une seule fonction,
## donc une seule règle, et le jour où l'une change, l'autre suit.
##
## ⚠️⚠️ ON S'ARRÊTE POUR ATTAQUER : chaque couronne part d'une case d'ARRÊT (celles que `cases_accessibles` accorde),
## jamais d'un point du trajet — et les arrêts font eux-mêmes partie du résultat, ce qui garantit que le jaune CONTIENT
## toujours le vert.
## ⚠️⚠️ ET ON NE PARCOURT QUE LA FENÊTRE AUTOUR DE CHAQUE ARRÊT, jamais toute la grille : plus de cent arrêts × la
## grille entière, à CHAQUE dessin, se paieraient en saccades au survol.
func _la_zone_de_menace_depuis(qui: FicheEntite, arrets: Array) -> Array[Vector2i]:
	var jaune: Array[Vector2i] = []
	if qui == null or plateau == null or arrets.is_empty():
		return jaune
	var portee := _la_plus_grande_portee_de(qui)
	# ⭐⭐⭐ SA CASE LA PLUS PROCHE COMPTE AUSSI (24 déc. 2026, mode stratégique) : la menace répond à « où peut-il me
	# toucher », et un archer ne me touche pas collé à lui. ⚠️ Le minimum se lit UNE FOIS, hors des deux boucles : il ne
	# dépend que de la créature, et le relire à chaque case balaierait ses données des milliers de fois par dessin.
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


## ⭐⭐⭐ LA MENACE DE L'UNITÉ ACTIVE, POUR CHOISIR OÙ SE METTRE (17 déc. 2026, demande de l'auteur : « pour le héros
## ACTIF en cours on peut afficher en plus de son déplacement ses cases potentielles de menaces ? Ca peut aider à
## juger lors de son déplacement où on se met »).
##
## ⚠️ ELLE SE TAIT COMME L'AUTRE dès qu'une option est armée : c'est alors la nappe jaune du JOUEUR qui parle, et elle
## dit déjà où il peut frapper depuis sa case.
## ⚠️⚠️ ELLE NE PARLE QUE D'UN HÉROS, ET SEULEMENT QUAND SON DÉPLACEMENT EST OUVERT : sans cases bleues il n'y a pas
## de « où se mettre », et un monstre n'a pas de déplacement à préparer — son tour se joue tout seul.
## ⚠️ ON NE REND QUE LE JAUNE : son vert est déjà son déplacement bleu (`positions_atteignables`), le repeindre
## n'apprendrait rien.
func _la_menace_de_l_unite_active() -> Array[Vector2i]:
	if attaque_armee or not pouvoir_choisi.is_empty():
		return [] as Array[Vector2i]
	if unite_active == null or plateau == null or not _est_un_heros(unite_active):
		return [] as Array[Vector2i]
	if positions_atteignables.is_empty():
		return [] as Array[Vector2i]
	return _la_zone_de_menace_depuis(unite_active, positions_atteignables.keys())


## ⭐⭐⭐ LES CASES QU'UN CORPS PEUT OCCUPER DEPUIS SES ARRÊTS — SA CARCASSE ENTIÈRE, MOINS CE QU'ELLE OCCUPE DÉJÀ
## (17 déc. 2026, retour de l'auteur : « de même sa zone de déplacement est buggée (mais ça à mon avis toutes les
## créatures qui font plus d'une case doivent être dans le même cas) -> on dirait qu'elle ne part pas bien de sa
## base (normalement les cases sous ses pieds 3x3 aucune ne devrait être en vert) »). L'auteur a raison sur les deux
## points.
##
## ⚠️⚠️ ON PEIGNAIT LE COIN, PAS LE CORPS : la zone bleue du joueur et la nappe verte d'un ennemi se dessinaient sur
## la CASE D'ORIGINE de chaque arrêt — le coin haut-gauche d'un 3×3. Un combattant d'une case ne voyait donc aucune
## différence (sa zone EST son origine), mais un patron de 3×3 montrait un bloc de coins qui ne ressemblait ni à lui
## ni à l'espace qu'il peut gagner. On peint maintenant TOUTES les cases que sa carcasse recouvrirait, et l'on
## retire celles qu'elle occupe DÉJÀ : le vert dit l'espace qu'il peut GAGNER, et ses propres pieds n'en sont pas.
##
## ⚠️ Le dictionnaire de retour évite de repeindre deux fois la même case (les carcasses voisines se recouvrent).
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


## Qui est posé sur cette case, ou null. Les occupants se lisent par la même porte que partout ailleurs
## (plateaux_occupants), et l'appartenance d'une case se demande au plateau : rien n'est deviné sur la taille d'un
## corps, un 2×2 occupe ses quatre cases et se trouve donc sous la souris sur chacune d'elles.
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
	# ⚠️⚠️ UN CONTROL PLEIN ÉCRAN AVALE LES CLICS PAR DÉFAUT (`MOUSE_FILTER_STOP`) : ils n'arrivent alors JAMAIS
	# à `_unhandled_input`, et le joueur ne peut pas bouger ses héros. C'est le défaut que l'auteur a rencontré
	# le 13 déc. 2026 — et que les tests ne voyaient pas, parce qu'ils appelaient `_unhandled_input` en direct.
	# L'écran lui-même ne prend donc aucun clic ; ses enfants qui ont besoin de la souris (le panneau, son
	# bouton) gardent le leur.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	fond = TextureRect.new()
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ⚠️⚠️ LE DÉCOR PASSE DERRIÈRE TOUT (correctif du 21 déc. 2026, et c'est une capture qui l'a dit) : il était un
	# frère comme les autres, donc à `z_index` ZÉRO — exactement comme les TUILES de la carte de mission, qui vivent
	# sous le plateau à `-1`. Résultat mesuré : les tuiles étaient bien posées, bien à l'échelle, et **parfaitement
	# invisibles**, recouvertes par l'image de fond (le plateau montrait la montagne, pas le sable de la carte).
	# ⭐ Avec le décor à `-1`, les tuiles passent devant lui, et le dessin du plateau (bleu, rouge, grille) passe devant
	# les tuiles : chacun à sa place, dans cet ordre-là.
	fond.z_index = -1
	add_child(fond)

	# ⭐ LA CARTE EST UN NŒUD À ELLE, et elle se dessine par son propre signal : c'est ce qui permet au plateau
	# de rester un objet de règles (aucun nœud, aucun dessin) et à l'écran seul de savoir à quoi il ressemble.
	carte = Node2D.new()
	carte.name = "Carte"
	carte.draw.connect(_dessiner_la_carte)
	# ⭐⭐⭐ LE DESSIN DE LA CARTE DE LA MISSION SE POSE AVANT QUE LE PLATEAU N'ENTRE DANS L'ARBRE (21 déc. 2026, et
	# c'est ce qui le rend SYNCHRONE) : Godot refuse un `add_child` sur un nœud en train de se mettre en place, et tout
	# ce qui se bâtit ici se bâtit HORS de l'arbre — la carte et ses tuiles descendent d'un coup, en une seule fois.
	# ⚠️ Mesuré deux fois dans l'autre sens : en différé, le premier calque passait et les suivants non.
	_peindre_les_tuiles()
	add_child(carte)

	_construire_le_panneau()

	# ⭐⭐⭐ LA FICHE DE PERSONNAGE EST MONTÉE ICI, ET ELLE SERT L'ÉQUIPEMENT (décision de l'auteur, 16 déc. 2026 :
	# « on réutilise toujours le même écran d'inventaire »). C'est EXACTEMENT la fiche de la taverne et du combat
	# classique, ouverte en mode « équipement seul ».
	# ⚠️⚠️ SES DEUX SIGNAUX SONT BRANCHÉS UNE SEULE FOIS, ICI — jamais dans `_on_equiper` : en Godot, rebrancher
	# le même appelable lève une erreur, et le bouton peut être cliqué autant de fois qu'on veut.
	# ⚠️ Elle prend RANG 100, comme la fiche du combat classique : elle doit passer par-dessus le plateau et son
	# panneau. Elle est en plein écran pour pouvoir se centrer elle-même, et reste invisible jusqu'à l'ouverture.
	# ⚠️⚠️ ON INSTANCIE SA SCÈNE, PAS SON SCRIPT (`Scenes/Hub/popup_fiche_perso.tscn`, la même que le combat
	# classique monte dans son propre .tscn). Et ce n'est pas un détail de style : ce n'est que dans SA scène que
	# la fiche trouve les nœuds dont son `_ready` a besoin (ses deux listes, son cadre, ses dialogues). Montée nue
	# avec `PopupFichePerso.new()`, elle laisse tous ces nœuds à `null` et tombe à la première ouverture — constaté
	# le 16 déc. 2026 par l'essai d'Équiper, avant que l'auteur ne le voie en jeu.
	popup_fiche_perso = (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	popup_fiche_perso.name = "PopupFichePerso"
	popup_fiche_perso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# ⚠️ Le rang 100 n'est PAS réécrit ici : la fiche le pose elle-même à l'entrée en scène (`z_index = 100`,
	# voir son `_ready`) — c'est elle qui sait qu'elle doit être le dernier mot de l'écran, partout où elle s'ouvre.
	popup_fiche_perso.visible = false
	popup_fiche_perso.fiche_modifiee.connect(_sur_equipement_modifie)
	popup_fiche_perso.visibility_changed.connect(_sur_equipement_ferme)
	add_child(popup_fiche_perso)


func _construire_le_panneau() -> void:
	# ⭐⭐⭐ DEUX ZONES, DEUX FONCTIONS (16 déc. 2026, demande de l'auteur) : la barre d'initiative TOUT EN HAUT
	# sur toute la largeur, et le panneau de droite RESSERRÉ, vertical, avec le journal.
	_construire_la_barre_d_initiative()
	_construire_le_panneau_de_droite()

	# ⭐⭐⭐ LA LISTE DES POUVOIRS EST UN MENU DÉROULANT, ET C'EST UN CHOIX : le nombre de sorts d'un héros
	# varie, et une rangée de boutons déborderait du panneau dès le troisième. Le menu, lui, s'ouvre par-dessus
	# le jeu, s'allonge tout seul, et sait griser ce qui n'est pas lançable aujourd'hui.
	# ⚠️ On ne le remplit PAS ici : un menu vide à la construction, rempli à chaque ouverture — c'est ce qui
	# garantit qu'il dit toujours la vérité du tour en cours.
	menu_pouvoirs = PopupMenu.new()
	menu_pouvoirs.name = "MenuPouvoirs"
	menu_pouvoirs.id_pressed.connect(_on_pouvoir_selectionne)
	add_child(menu_pouvoirs)


## LA BARRE D'INITIATIVE, TOUT EN HAUT SUR TOUTE LA LARGEUR (décision de l'auteur : « pour la barre d'initiative
## placée tout en haut de l'écran »). ⭐ C'est le SEUL élément que l'auteur a voulu garder EN LONGUEUR : les noms
## s'y lisent d'un bout à l'autre, de celui qui joue au suivant.
func _construire_la_barre_d_initiative() -> void:
	var barre := PanelContainer.new()
	barre.name = "BarreInitiative"
	# ⭐ TOUTE LA LARGEUR, COLLÉE AU BORD HAUT : « tout en haut de l'écran », c'est PRESET_TOP_WIDE.
	barre.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	barre.offset_bottom = HAUTEUR_BARRE_INITIATIVE
	add_child(barre)
	barre_initiative = barre

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.06, 0.1, 0.92)
	style.border_color = Color(0.5, 0.5, 0.65, 0.8)
	# ⚠️ UNE SEULE BORDURE, EN BAS : la barre touche le bord haut de l'écran, un cadre de ce côté serait coupé.
	style.border_width_bottom = 1
	barre.add_theme_stylebox_override("panel", style)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 12)
	marge.add_theme_constant_override("margin_right", 12)
	marge.add_theme_constant_override("margin_top", 4)
	marge.add_theme_constant_override("margin_bottom", 4)
	barre.add_child(marge)

	# ⭐ LE RICHE RESTE ICI, ET IL LE FAUT : la liste colore l'actif en rouge et grise les morts (voir
	# `_l_ordre_en_rich`), ce qu'une étiquette ordinaire ne saurait pas faire.
	label_ordre = _ajouter_etiquette_riche(marge, 16, Color(0.75, 0.78, 0.9, 1))


## LE PANNEAU DE DROITE, RESSERRÉ ET VERTICAL (demande de l'auteur : « resserrer le menu sur la droite avec le
## journal, le tout en vertical comme dans le combat classique »). Il ne reste collé qu'à DROITE, sous la barre
## d'initiative, et c'est LARGEUR_PANNEAU qui décide de sa largeur — cette même valeur que le plateau lit pour ne
## jamais passer dessous (voir `_placer_la_carte`).
func _construire_le_panneau_de_droite() -> void:
	var cadre := PanelContainer.new()
	cadre.name = "Panneau"
	# ⭐ COLLÉ À DROITE, sous la barre : le panneau descend jusqu'en bas, et c'est le JOURNAL qui prend la place
	# qui reste (voir plus bas), donc il n'y a jamais de grand vide au bas de la colonne.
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

	# ⭐ LE TOUR ET LE CONSEIL RESTENT DANS LE PANNEAU DE DROITE : ce sont les deux phrases qui répondent à
	# « à qui le tour » et « que faire », et elles se lisent au-dessus des boutons.
	label_tour = _ajouter_etiquette(colonne, 26, Color(1, 0.9, 0.6, 1))
	label_aide = _ajouter_etiquette(colonne, 17, Color(0.85, 0.97, 0.85, 1))

	# ⭐⭐⭐ LES ACTIONS DU TOUR, EN COLONNE : le panneau est étroit, donc les boutons s'empilent au lieu de
	# s'aligner — c'est la demande de l'auteur (« le tout en vertical »). Le VOCABULAIRE et la RÈGLE viennent
	# d'ActionsDeCombat — les mêmes que ceux de l'écran de combat d'origine : ce ne sont pas deux menus, c'est
	# une règle servie par deux écrans.
	var ligne_actions := VBoxContainer.new()
	ligne_actions.name = "Actions"
	ligne_actions.add_theme_constant_override("separation", 8)
	colonne.add_child(ligne_actions)

	# ⭐⭐⭐ « SE DÉPLACER » EST LE PREMIER BOUTON DE LA COLONNE (21 déc. 2026, demande de l'auteur : « déplacer le
	# bouton de déplacement en premier (là il est juste après "défense" et un clic de travers fait perdre le tour !) »).
	# ⚠️⚠️ CE N'EST PAS UNE QUESTION DE GOÛT : « Défense » engage l'action du tour, et un bouton qui coûte cher juste à
	# côté d'un bouton qu'on presse souvent finit par se payer d'un clic de travers. Le geste le plus fréquent passe donc
	# en tête — et il ouvre la colonne, là où le regard arrive.
	bouton_se_deplacer = _ajouter_un_bouton_d_action(ligne_actions, "Se déplacer", _on_se_deplacer)

	bouton_attaquer = _ajouter_un_bouton_d_action(ligne_actions, "Attaque", _on_attaquer)
	bouton_pouvoirs = _ajouter_un_bouton_d_action(ligne_actions, "Sorts & Capacités", _on_pouvoirs)
	# ⭐⭐⭐ « COMPÉTENCES & APTITUDES » SE POSE ICI (demande de l'auteur, 18 déc. 2026), ENTRE les sorts et les objets :
	# c'est la place que la même action tient dans le combat classique, et les deux écrans doivent offrir les mêmes
	# actions DANS LE MÊME ORDRE — deux écrans qui listent la même chose dans deux ordres différents se lisent comme
	# deux jeux différents.
	bouton_aptitudes = _ajouter_un_bouton_d_action(ligne_actions, "Compétences & Aptitudes", _on_aptitudes)
	# ⭐⭐⭐ « OBJET » SUIT « POUVOIRS », COMME DANS LE COMBAT CLASSIQUE (Attaque, Sorts & Capacités, Compétences &
	# Aptitudes, Objets, Équiper, Défense) : harmoniser les options, c'est aussi les proposer DANS LE MÊME ORDRE.
	bouton_objet = _ajouter_un_bouton_d_action(ligne_actions, "Objets", _on_objet)
	# ⭐⭐⭐ « ÉQUIPER » GARDE SA PLACE DU COMBAT CLASSIQUE : harmoniser les options, c'est aussi les proposer dans le
	# même ordre — deux écrans qui listent la même chose dans deux ordres différents se lisent comme deux jeux
	# différents.
	bouton_equiper = _ajouter_un_bouton_d_action(ligne_actions, "Équiper", _on_equiper)
	bouton_defense = _ajouter_un_bouton_d_action(ligne_actions, "Défense", _on_defense)
	# ⚠️ LA CACHETTE A DÉMÉNAGÉ DANS « COMPÉTENCES & APTITUDES » (18 déc. 2026) : son bouton est toujours construit —
	# c'est lui qui porte le mot et l'icône de l'action (voir sa déclaration) —, mais il n'occupe plus la colonne. Un
	# enfant invisible est ignoré par le conteneur : la colonne ne bouge pas d'un pixel pour autant.
	bouton_cacher = _ajouter_un_bouton_d_action(ligne_actions, LIBELLE_CACHER, _on_cacher)
	bouton_cacher.visible = false

	# ⭐⭐ « FIN DU TOUR » GARDE SON TEXTE : l'auteur n'a fourni que QUATRE icônes (voir
	# `_poser_les_icones_des_actions`), il n'y en a pas pour cette action-là — on n'en invente pas une, et on ne
	# va pas en chercher une ailleurs. C'est donc la seule porte écrite en mots du panneau.
	# ⚠️ ET IL EST TENU DANS UNE VARIABLE DE L'ÉCRAN, plus dans une locale : c'est ce qui permet de le GRISER quand la
	# main n'est pas au joueur (voir `_mettre_les_boutons_a_jour`), comme l'auteur le demande.
	bouton_fin_de_tour = Button.new()
	bouton_fin_de_tour.name = "BtnFinDeTour"
	bouton_fin_de_tour.text = "Fin du tour"
	bouton_fin_de_tour.custom_minimum_size = Vector2(0, 44)
	bouton_fin_de_tour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_fin_de_tour.pressed.connect(_on_fin_de_tour)
	ligne_actions.add_child(bouton_fin_de_tour)

	# ⭐⭐⭐ « COMMENCER LE COMBAT » — LA PORTE DU PLACEMENT MANUEL (21 déc. 2026). ⚠️ IL N'EXISTE QUE PENDANT LE
	# PLACEMENT (voir `_mettre_les_boutons_a_jour`, qui le montre et l'éteint) : dans une bataille sans mission, aucun
	# tour ne l'attend, et un bouton de plus dans le panneau promettrait quelque chose qui n'arrivera jamais.
	# ⚠️ SANS ICÔNE, COMME « FIN DU TOUR » : l'auteur n'en a fourni que quatre, on n'en invente pas.
	bouton_commencer = Button.new()
	bouton_commencer.name = "BtnCommencerLeCombat"
	bouton_commencer.text = "Commencer le combat"
	bouton_commencer.custom_minimum_size = Vector2(0, 44)
	bouton_commencer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_commencer.pressed.connect(_on_commencer_le_combat)
	bouton_commencer.visible = false
	ligne_actions.add_child(bouton_commencer)

	# ⭐⭐⭐ LE JOURNAL, DANS UN CADRE À HAUTEUR FIXE QUI DÉFILE (décision de l'auteur : « journal longueur fixe
	# avec défilement »).
	# ⚠️⚠️ C'EST LE PIÈGE INVERSE DE `_ajouter_etiquette_riche` : là, il fallait `fit_content` pour qu'une ligne
	# ne réclame pas toute la hauteur ; ICI, il faut exactement le contraire — un journal qui prendrait la hauteur
	# de son contenu pousserait les boutons hors du panneau. On le BORNE donc (HAUTEUR_JOURNAL au minimum, tout ce
	# qui reste du panneau au maximum) et on le rend DÉFILANT. `scroll_following` le fait descendre tout seul sur
	# la dernière ligne, sinon on ne verrait jamais les messages récents.
	label_journal = RichTextLabel.new()
	label_journal.name = "Journal"
	# ⭐⭐⭐ LE JOURNAL INTERPRÈTE SES COULEURS (16 déc. 2026, retour de l'auteur : « pas de coloration des noms
	# dans le journal, on n'est pas comme en mode classique pour les infos affichées »). Les messages des règles
	# arrivent DÉJÀ balisés — « [color=#6be673]Rune[/color] récupère 19 PV » — parce que le classique les écrit
	# ainsi (voir combat.gd::_log, qui enrobe toute la ligne). Ici on se contentait de les AFFICHER en clair :
	# les balises se voyaient à l'écran. C'est la même source, donc la même couleur, il ne manquait que cela.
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

	# ⭐⭐⭐ « ▼ clic pour continuer », SOUS LE JOURNAL ET AU MÊME MOT QUE L'ÉCRAN CLASSIQUE (voir combat.tscn,
	# IndicateurAttente) : c'est sous le journal que le joueur regarde quand il vient de lire une ligne, et donc là
	# qu'il doit apprendre qu'on l'attend. ⚠️⚠️ IL EST CACHÉ PAR DÉFAUT ET N'APPARAÎT QUE PENDANT L'ATTENTE : une
	# étiquette affichée en permanence ne dirait plus rien du tout (voir `_attendre_le_clic`, seul endroit qui la
	# montre et la cache).
	# ⚠️ Elle ne prend PAS la place du journal : le journal, lui, est en EXPAND_FILL et les deux se partagent ce qui
	# reste du panneau (voir sa note de hauteur plus haut).
	indicateur_attente = Label.new()
	indicateur_attente.name = "IndicateurAttente"
	indicateur_attente.visible = false
	indicateur_attente.text = "▼ clic pour continuer"
	indicateur_attente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indicateur_attente.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	indicateur_attente.add_theme_font_size_override("font_size", 16)
	indicateur_attente.add_theme_color_override("font_color", Color(0.85, 0.97, 0.85, 1))
	colonne.add_child(indicateur_attente)


## ⭐⭐⭐ UN BOUTON D'ACTION DU PANNEAU DE DROITE : large comme le panneau, et assez haut pour que son icône se
## lise — car c'est ELLE qui portera l'action (voir `_poser_les_icones_des_actions`). Le texte est posé ici, puis
## reculé en infobulle le temps de l'habillage : c'est le même bouton qui sert les deux moments.
##
## ⚠️⚠️ LA HAUTEUR EST LA SEULE COMMANDE DE LA TAILLE DE L'ICÔNE (mesuré à l'écran le 16 déc. 2026 : à 56 px,
## le dessin utile restait petit, parce que les fichiers eux-mêmes portent des marges transparentes autour du
## motif). `expand_icon` borne l'image sur la hauteur du bouton : HAUTEUR_BOUTON_D_ACTION est donc le SEUL
## endroit à tourner si l'auteur veut ses icônes plus grandes ou plus petites.
func _ajouter_un_bouton_d_action(parent: Node, texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.custom_minimum_size = Vector2(0, HAUTEUR_BOUTON_D_ACTION)
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.pressed.connect(action)
	parent.add_child(bouton)
	return bouton


## ⭐⭐⭐ LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026) : les MÊMES quatre icônes que
## l'écran de combat classique, posées sur les MÊMES quatre actions. L'écran dit seulement QUEL bouton porte
## QUELLE action — il ne connaît aucun chemin de fichier, c'est `IconesDesActionsDeCombat` qui les porte une
## seule fois pour les deux écrans (⭐ une valeur n'a qu'un seul endroit).
##
## ⚠️⚠️ LE BOUTON « FIN DU TOUR » N'A PAS D'ICÔNE, ET C'EST VOULU : l'auteur n'en a fourni que quatre
## (`Assets/Icons/UI/Battle/`), pour Attaquer, Défense, Se cacher et Pouvoirs. On n'en invente pas, et on ne va
## pas en chercher une ailleurs.
##
## ⚠️ LES QUATRE BOUTONS SONT BÂTIS EN CODE (`_construire_le_panneau`) et ne sont donc JAMAIS nuls ici — mais
## `poser_sur` teste quand même leur nullité, comme pour l'écran classique : c'est la même porte pour les deux,
## et un écran n'a pas à savoir lequel des deux appelle.
## ⭐⭐⭐ S'ÉQUIPER EN COMBAT TACTIQUE (demande de l'auteur, 16 déc. 2026 : « règle équiper »). C'est le MÊME geste
## que dans le combat classique, sur la MÊME fiche : le joueur ouvre son inventaire, change ce qu'il veut, et la
## fiche applique les objets au clic (voir PopupFichePerso.ouvrir, mode « équipement seul »).
##
## ⭐⭐⭐ LA RÈGLE DU CLASSIQUE VAUT MOT POUR MOT : le tour ne se paie QUE SI quelque chose a changé. Ouvrir sa
## fiche pour regarder son sac ne coûte donc RIEN — on a seulement regardé. C'est `fiche_modifiee` qui le dit.
##
## ⚠️⚠️ ET L'ACTION PRISE NE FERME PAS LE DÉPLACEMENT, sans une ligne de plus ici : depuis que les deux sont
## séparés, `_depenser_l_action()` éteint les boutons et ne touche pas aux cases bleues. La nuance que l'auteur a
## demandée pour Équiper (« laisse le déplacement disponible ») est donc celle de TOUTES les actions — ce qui est
## exactement ce qu'on attend d'une règle bien placée.
func _on_equiper() -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if not _peut_payer_action(GameConstants.TypeAction.STANDARD):
		_dire("%s n'a plus d'action standard ce tour-ci." % _nom_colore(unite_active))
		return
	if popup_fiche_perso == null:
		return
	_equipement_en_cours = true
	_equipement_modifie = false
	_dire(
		"Équipement de %s : chaque objet changé coûtera l'action du tour, le déplacement reste ouvert."
		% _nom_colore(unite_active)
	)
	popup_fiche_perso.ouvrir(unite_active, false, true)


## La fiche a modifié quelque chose (équiper, retirer…) : c'est ce qui fera payer l'action, à la fermeture.
func _sur_equipement_modifie() -> void:
	_equipement_modifie = true


## ⭐⭐ LA FICHE S'EST REFERMÉE : si l'on y a changé quelque chose, l'ACTION est dépensée — et le déplacement, lui,
## reste ouvert (voir `_depenser_l_action`). ⚠️⚠️ LE DRAPEAU S'ÉTEINT AVANT DE PAYER : sans cela, une première
## ouverture soldée ferait payer la seconde, et le joueur perdrait un tour pour avoir simplement regardé.
## ⚠️ Le garde sur `visible` est celui du classique : le signal se déclenche aussi à l'OUVERTURE.
func _sur_equipement_ferme() -> void:
	if not _equipement_en_cours:
		return
	if popup_fiche_perso != null and popup_fiche_perso.visible:
		return
	_equipement_en_cours = false
	if _equipement_modifie:
		# ⭐⭐⭐⭐ L'ARME VIENT PEUT-ÊTRE DE CHANGER, ET LE PION DOIT SUIVRE (22 déc. 2026, demande de l'auteur : « sur
		# l'animation de la carte il faudra ajouter une entrée qui peut "modifier" le sprite (l'animation en fait)
		# utilisé quand on utilise le menu équipement et qu'on change d'arme »).
		#
		# ⚠️⚠️ C'EST ICI, ET PAS À CHAQUE FERMETURE DE FICHE : `_equipement_modifie` est le drapeau que la fiche lève
		# elle-même quand quelque chose a changé, et c'est donc le seul moment où un autre dessin peut être nécessaire.
		# Ouvrir sa fiche pour regarder ne redessine rien — et ne paie rien non plus (voir la règle du dessus).
		#
		# ⚠️ L'UNITÉ EST RELUE, ELLE N'EST PAS SUPPOSÉE VIVANTE : entre l'ouverture et la fermeture, un tour a pu
		# passer. Changer d'arme ne ressuscite personne.
		if unite_active != null:
			_rafraichir_l_image_de(unite_active)
		_depenser_l_action()


func _poser_les_icones_des_actions() -> void:
	_habiller_une_action(bouton_attaquer, "attaquer", "Attaquer")
	_habiller_une_action(bouton_pouvoirs, "pouvoirs", "Pouvoirs")
	_habiller_une_action(bouton_objet, "objet", "Objet")
	_habiller_une_action(bouton_equiper, "equiper", "Équiper")
	_habiller_une_action(bouton_defense, "defense", "Défense")
	# ⭐⭐⭐ LA CATÉGORIE PORTE L'ICÔNE, PAS L'ACTION (18 déc. 2026, décision de l'auteur) : l'image de la cachette,
	# renommée `icon-skills.png`, habille le bouton qui ouvre le menu — c'est lui la porte de « Se cacher », et le
	# pendant exact du combat classique. ⚠️ Le bouton caché de la cachette, lui, garde seulement son mot (en infobulle).
	_habiller_une_action(bouton_aptitudes, "skills", "Compétences & Aptitudes")
	# ⭐⭐ LE DÉPLACEMENT A SON IMAGE, LUI AUSSI (21 déc. 2026, demande de l'auteur : « ajouter icon-move au
	# déplacement »). ⚠️ Elle se demande par le NOM DE L'ACTION — `deplacement` — et jamais par un chemin de fichier :
	# la table des icônes reste le seul endroit du projet qui sait où sont les images (voir IconesDesActionsDeCombat).
	_habiller_une_action(bouton_se_deplacer, "deplacement", "Se déplacer")
	_habiller_une_action(bouton_cacher, "cacher", LIBELLE_CACHER)


## ⭐⭐⭐ UNE ACTION EN ICÔNE SEULE, ET SON LIBELLÉ EN INFOBULLE (décision de l'auteur : « juste les icônes pour
## les boutons »). ⚠️⚠️ LES DEUX VONT ENSEMBLE, ET C'EST INDISPENSABLE : une icône seule sans infobulle ne dit
## plus ce que fait le bouton, et l'auteur aurait échangé une étiquette claire contre une image muette. Le libellé
## recule donc d'un cran — dans l'infobulle — au lieu de disparaître.
##
## ⚠️⚠️ LE TEXTE NE TOMBE QUE SI L'ICÔNE EST LÀ : si le fichier de l'image manquait (voir
## `IconesDesActionsDeCombat`, qui laisse alors le bouton sans icône), vider le texte ferait une case BLANCHE, un
## bouton muet. On garde donc le mot comme filet de sécurité, et le bouton reste toujours utilisable.
func _habiller_une_action(bouton: Button, action: String, libelle: String) -> void:
	if bouton == null:
		return
	IconesDesActionsDeCombat.poser_sur(bouton, action)
	bouton.tooltip_text = libelle
	if bouton.icon != null:
		bouton.text = ""
		# ⭐⭐⭐ L'ICÔNE SEULE SE CENTRE ET PREND LA TAILLE DU BOUTON (vu à l'écran le 16 déc. 2026, capture à
		# l'appui : sans ces trois lignes, un bouton large et vide laissait son icône COLLÉE AU BORD GAUCHE et
		# minuscule, si bien que les quatre actions ressemblaient à des bandeaux vides). `expand_icon` agrandit
		# l'image EN GARDANT SES PROPORTIONS — elle est donc bornée par la hauteur du bouton, jamais déformée —
		# et les deux alignements la centrent dans les deux sens. ⚠️ Ces lignes ne vivent QUE dans ce panneau :
		# l'écran de combat classique, lui, garde ses mots à côté de l'icône (voir `_poser_les_icones_des_actions`
		# de `combat.gd`), et un `expand_icon` y ferait une image énorme à côté d'un texte.
		bouton.expand_icon = true
		bouton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bouton.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER


## ⚠️ UNE ÉTIQUETTE DE CE PANNEAU EST SEULE SUR SA LIGNE, DONC ELLE PEUT S'ENROULER : c'est la règle des
## écrans construits en code de ce projet (une étiquette de LIGNE, elle, ne s'enroule jamais).
func _ajouter_etiquette(parent: Node, taille: int, couleur: Color) -> Label:
	var etiquette := Label.new()
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)
	parent.add_child(etiquette)
	return etiquette


## ⭐ LA MÊME CHOSE, MAIS EN TEXTE RICHE (14 déc. 2026) : une étiquette qui comprend le BBCode, donc qui peut
## colorer UN MOT parmi d'autres — ce qu'un Label ne sait pas faire, il afficherait les balises en clair. C'est
## ce qu'il fallait pour surligner le combattant actif dans la liste d'ordre.
## ⚠️ `fit_content` est obligatoire dans une colonne : sans lui, un RichTextLabel réclame toute la hauteur
## disponible et pousse les autres lignes hors du panneau.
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


## ⭐⭐⭐ LA FENÊTRE D'UN COUP (21 déc. 2026, décision de l'auteur : « (a) à chaque coup — l'animation démarre quand on
## confirme l'attaque/sort »).
##
## ⚠️⚠️ ELLE REMPLACE L'ANIMATION SUR LA CASE SANS RIEN LUI RETIRER : le coup se résout et s'écrit comme toujours
## (les clips, le texte flottant, le journal), la fenêtre se pose par-dessus et attend UN CLIC — c'est elle qu'on
## referme, et le tour continue. Un coup par fenêtre, comme dans le jeu dont elle vient.
##
## ⚠️⚠️ ÉTEINTE, `_frapper` RESTE UNE FONCTION SYNCHRONE : c'est ce qui permet aux essais qui frappent directement
## (voir Tests/test_combat_tactical.gd) de continuer à lire le journal juste après l'appel. ⭐ Et elle ne s'ouvre que
## sous les règles du d100 : le d20 se raconte avec un dé et une classe d'armure, il n'a rien à montrer ici (sa
## fenêtre aurait ses chiffres à lui, le jour où l'auteur la voudra).
var fenetre_du_coup: bool = true
var _fenetre_du_coup: PopupDuCoup = null

## ⚠️ LA PORTE DES CHANCES DE TOUCHER, CHARGÉE PAR SON CHEMIN (21 déc. 2026) : elle sert l'info du survol, et le
## chemin marche sans dépendre du balayage de l'éditeur (voir la même précaution pour la vignette du popup).
const Chances := preload("res://Engine/regles/chances_de_toucher.gd")
## ⭐⭐⭐ LA PORTE DES CARTES DE NIVEAU (21 déc. 2026) : c'est elle qui sait lire une carte peinte et en faire une mission
## complète — terrain, zones, places, ennemis. L'écran s'en sert pour COMPLÉTER la mission qu'on lui donne (voir
## `CarteStrategique.mission_complete`) : la carte est la base, la mission se pose par-dessus.
const Cartes := preload("res://Engine/tactique/carte_strategique.gd")

## ⭐⭐ L'INFO-BULLE DU SURVOL, LA NÔTRE (21 déc. 2026) : elle est créée à la première demande (voir
## `_le_label_de_survol`) et c'est `_suivre_la_souris` qui la fait voyager avec le curseur.
var label_survol: Label = null


## LE FOND DU COMBAT : celui du terrain s'il en déclare un, sinon celui du lieu, sinon la réserve générale.
## ⚠️ ON N'EMPLOIE PAS LA CAPTURE DE LA SCÈNE D'OÙ L'ON VIENT (`FondsDeCombat.choisir`) : c'est une vue à la
## PREMIÈRE PERSONNE, prise dans un couloir — un plateau vu de dessus n'en veut pas.
func _poser_le_decor() -> void:
	fond.texture = _l_image_du_decor()

	_placer_la_carte()


## ⭐⭐⭐ L'IMAGE DU DÉCOR, EN UN SEUL ENDROIT (21 déc. 2026) : le plateau la pose derrière sa grille, et la FENÊTRE
## D'UN COUP la met derrière son duel — les deux montrent donc le même champ de bataille, par construction.
##
## ⭐⭐⭐ C'EST ICI QUE SE RÉPOND LA QUESTION DU FOND D'UNE MISSION, ET DANS CET ORDRE (21 déc. 2026, après trois
## demandes de l'auteur — « comment je fais pour assigner un fond spécifique à l'animation de combat qui se joue en
## mode stratégique, car là il charge aléatoirement un des fonds de défaut de l'écran classique (couloir) ») :
##   1. LE FOND DE LA MISSION (`FicheMission.fond`) — le réglage direct, celui qu'il remplit en un clic ;
##   2. le fond de SON TERRAIN (`FicheTerrainCombat.fond`) — l'ancienne réponse, et elle vaut toujours ;
##   3. les fonds du LIEU (une ville, un donjon) ;
##   4. la RÉSERVE GÉNÉRALE, qui est un TIRAGE AU SORT parmi les captures de couloir de l'écran classique.
##
## ⚠️⚠️ LE COULOIR VENAIT DE LA MARCHE 4 : une mission sans terrain, ou dont le terrain ne déclarait aucun fond,
## traversait les deux premières marches sans rien trouver et tombait dans la réserve — donc sur un couloir, et tiré
## au hasard. Ce n'était pas un fond « de défaut de l'écran classique » choisi pour le stratégique : c'était le
## dernier recours de la chaîne.
##
## ⚠️ UNE MISSION QUI NE DÉCLARE AUCUN FOND SE JOUE TOUJOURS — le zéro du projet, intact.
## LA CHAÎNE DES FONDS, EN UN SEUL ENDROIT (voir `_l_image_du_decor` et `_l_image_du_popup`) : ce que la MISSION, son
## TERRAIN et le LIEU déclarent, dans cet ordre — puis la RÉSERVE que l'appelant propose, puis la réserve générale du
## jeu, qui répond toujours.
##
## ⭐⭐ LES DEUX ÉCRANS PARTAGENT LES DÉCISIONS DE L'AUTEUR, PAS LEURS DÉFAUTS : un fond déclaré habille le plateau ET la
## fenêtre, parce que c'est le champ de bataille. En revanche, quand rien n'est déclaré, chacun a sa réserve — c'est ce
## que l'auteur a demandé le 21 déc. 2026 (« une autre liste par défaut uniquement pour le popup d'animation »).
func _la_chaine_des_fonds(reserve: Texture2D, case_du_combat: Vector2i = Vector2i(-1, -1)) -> Texture2D:
	# ⭐⭐⭐⭐⭐ LE TERRAIN DE LA CASE PASSE EN PREMIER (23 déc. 2026, idée de l'auteur : « 1 carte peut ainsi avoir
	# plusieurs fonds ^^ ») : un type de terrain peut déclarer le décor de l'ANIMATION qui s'y joue, et c'est ce qui
	# donne plusieurs fonds à une même carte — un marais montre son marais, une eau son eau, et le reste du champ de
	# bataille garde le fond général.
	#
	# ⚠️⚠️ IL EST LE PLUS PRÉCIS DES CINQ, DONC LE PREMIER : une mission qui déclare UN fond ne dit pas mieux qu'un
	# type qui déclare le sien, c'est le contraire. ⭐ Et une case inconnue (`Vector2i(-1, -1)`, le défaut de ce
	# paramètre) ne dit rien : la chaîne d'hier reste intacte, dans le même ordre, pour tout ce qui n'est pas un
	# duel — le fond du PLATEAU, par exemple, qui est un décor pour tout le champ de bataille et non pour une case.
	var image := _le_fond_de_la_case(case_du_combat)
	if image == null and mission != null:
		image = mission.fond
	if image == null:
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


## ⭐⭐⭐ LE FOND DE LA FENÊTRE D'UN COUP (21 déc. 2026) : la même chaîne, mais sa dernière marche est SA réserve — le
## dossier `GameConstants.DOSSIER_FONDS_DU_POPUP` (les fonds de rencontre, `Assets/Backgrounds/Battle/FE/`) au lieu des
## vues de couloir des autres écrans de combat.
##
## ⚠️ ELLE PASSE APRÈS LES DÉCISIONS DE L'AUTEUR, PAS AVANT : une mission qui déclare son `fond` le montre dans la
## fenêtre comme sur le plateau ; c'est seulement quand personne n'a rien dit que la fenêtre prend son propre défaut.
## ⚠️⚠️ LA CASE DU COMBAT SE PASSE ICI, ET C'EST CE QUI PERMET À UN TYPE DE TERRAIN DE CHOISIR LE DÉCOR (23 déc.
## 2026) : sans elle, la chaîne ne saurait pas sur quoi le coup tombe, et tous les duels d'une carte se
## ressembleraient. Une case impossible ne dit rien — le duel prend alors le fond général, comme avant.
func _l_image_du_popup(case_du_combat: Vector2i = Vector2i(-1, -1)) -> Texture2D:
	return _la_chaine_des_fonds(FondsDeCombat.de_reserve_du_popup(), case_du_combat)


## LE DÉCOR QU'UNE CASE DE TERRAIN DÉCLARE, ou nul quand elle n'en déclare aucun — ou quand elle n'est pas sur le
## plateau (une case impossible n'est pas une erreur, c'est le silence).
##
## ⚠️⚠️ ET CE FOND-LÀ N'HABILLE QUE LA FENÊTRE D'ANIMATION, jamais le plateau : voir `_l_image_du_decor`, qui est un
## décor pour TOUT le champ de bataille et n'a donc aucune case à interroger.
func _le_fond_de_la_case(case_du_combat: Vector2i) -> Texture2D:
	if plateau == null or not plateau.est_dans_la_carte(case_du_combat):
		return null
	var type_du_sol := plateau.terrain_de(case_du_combat)
	if type_du_sol == null:
		return null
	return type_du_sol.fond


## ⭐⭐⭐ LA CASE OÙ LE COUP SE JOUE : celle de la CIBLE — c'est là que le coup tombe, donc là que se joue
## l'animation —, et à défaut celle de qui frappe.
##
## ⚠️ L'ORDRE EST UNE DÉCISION, ET ELLE SE CHANGE ICI : c'est la seule ligne du projet qui dise « le décor d'un
## duel, c'est le terrain de la victime ». L'attaquant est un repli, pour le jour où la cible n'est pas sur le
## plateau (une invocation, une cible hors carte) — et deux cases impossibles rendent (-1, -1), qui ne dit rien.
func _la_case_du_combat(attaquant: FicheEntite, defenseur: FicheEntite) -> Vector2i:
	if plateau == null:
		return Vector2i(-1, -1)
	var chez_la_cible := plateau.origine_de(defenseur)
	if chez_la_cible != Vector2i(-1, -1):
		return chez_la_cible
	return plateau.origine_de(attaquant)


## OUVRIR LA FENÊTRE SUR CE COUP : les deux fiches, le fond du champ de bataille, et de quel côté chacune se bat —
## c'est l'écran qui le sait, personne d'autre (voir `PopupDuCoup.ouvrir`).
##
## ⭐⭐ ELLE REND VRAI QUAND ELLE S'EST VRAIMENT OUVERTE, et c'est `_frapper` qui s'en sert pour savoir s'il doit
## attendre un clic : ⚠️⚠️ une fenêtre qui ne s'ouvre pas ne doit pas suspendre le coup. C'est mesuré, pas supposé —
## la première version attendait le signal d'une fenêtre inexistante, et un combat en d20 (où les pourcentages
## n'existent pas, voir `fenetre_du_coup`) tombait sur « Invalid access to property or key 'ferme' ».
##
## ⚠️ ELLE SE CRÉE À LA PREMIÈRE FOIS et se réutilise ensuite : une fenêtre par coup, c'est une fenêtre de trop à
## chaque frappe.
##
## ⭐⭐⭐ `pv_avant_la_touche` EST LA VIE DE LA CIBLE D'AVANT CE COUP (22 déc. 2026, demande de l'auteur : « on synchronise
## également l'affichage du journal et de la barre de vie avec cet instant »). ⚠️⚠️ C'EST L'ÉCRAN QUI LA PHOTOGRAPHIE,
## ET IL LE DOIT : les règles appliquent les dégâts AVANT que la fenêtre s'ouvre (voir `resoudre_un_coup`), donc plus
## personne ne sait ce que la cible valait quand la fenêtre s'ouvre. La fenêtre la montre jusqu'à l'instant du coup, puis
## relit la fiche — la barre tombe à ce moment-là, et pas à l'ouverture (voir `PopupDuCoup.ouvrir`).
## ⭐⭐ `distance` = LA DISTANCE ENTRE LES DEUX CORPS, EN CASES (24 déc. 2026) : c'est elle qui dit à la fenêtre si ses deux
## combattants se rapprochent ou se tiennent aux extrémités (voir `PopupDuCoup.ouvrir`). ⚠️⚠️ ELLE VIENT DE L'ÉCRAN POUR
## LA MÊME RAISON QUE LE VERDICT : la fenêtre ne voit pas le plateau, et une fenêtre qui l'ignorerait se resserrerait sur
## la portée de l'arme pendant que le geste part en lancer. ⚠️ `-1` = non transmise (la fenêtre retombe sur la portée).
func _ouvrir_la_fenetre_du_coup(attaquant: FicheEntite, defenseur: FicheEntite, pv_avant_la_touche: int = -1,
		distance: int = -1) -> bool:
	var regles_du_d100 := regles as ReglesD100
	if regles_du_d100 == null:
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

## LA PLACE DU PLATEAU DANS LA ZONE UTILE, DÉFILEMENT COMPRIS.
##
## ⭐⭐ LA VUE QUI DÉFILE (14 déc. 2026, décision de l'auteur : « vue qui défile »). Le plateau déborde de
## l'écran — 24 x 14 cases font 1536 x 896 px pour une zone d'environ 1868 x 581 — et on le fait glisser.
##
## ⚠️⚠️ CE QUI REND LA CHOSE PRESQUE GRATUITE, et c'est ce qui a décidé de la méthode : la correspondance
## clic -> case est DÉJÀ relative à la carte (voir _unhandled_input : clic.position - carte.position), et les
## images comme les étiquettes sont ENFANTS de la carte. Déplacer la carte déplace donc tout d'un coup — le
## dessin, les clics, les noms, et le cran des étiquettes.
##
## ⚠️ Le défilement est borné PAR AXE entre zéro et ce qui dépasse : on ne peut ni tirer le plateau vers le
## vide, ni le pousser hors de l'écran. Et il vaut ZÉRO au départ — tant qu'on n'y touche pas, la place est
## exactement celle d'avant, au pixel près.
var defilement := Vector2.ZERO


func _placer_la_carte() -> void:
	var taille_grille := Vector2(plateau.largeur, plateau.hauteur) * GameConstants.PIXELS_PAR_CASE
	var zone := get_viewport_rect().size - Vector2(LARGEUR_PANNEAU, HAUTEUR_BARRE_INITIATIVE)
	var debordement := Vector2(
		maxf(0.0, taille_grille.x - zone.x),
		maxf(0.0, taille_grille.y - zone.y)
	)
	defilement = Vector2(
		clampf(defilement.x, 0.0, debordement.x),
		clampf(defilement.y, 0.0, debordement.y)
	)
	# ⭐ LA GRILLE SE CENTRE SOUS LA BARRE, dans la largeur restée libre à gauche du panneau, MOINS le défilement.
	# ⚠️ Le décalage du haut est celui de la barre : la zone commence SOUS elle, sinon la première rangée de cases
	# passerait dessous.
	carte.position = Vector2(
		maxf(0.0, (zone.x - taille_grille.x) * 0.5),
		HAUTEUR_BARRE_INITIATIVE + maxf(0.0, (zone.y - taille_grille.y) * 0.5)
	) - defilement


## UNE IMAGE PAR CRÉATURE, à la taille de son corps, et son étiquette au-dessus.
##
## ⭐⭐⭐ ET ELLE S'ANIME QUAND LA CRÉATURE APPORTE SA SÉRIE (17 déc. 2026) : une fiche qui déclare
## `animations_tactiques` fait naître un `AnimatedSprite2D` — c'est ce que l'auteur attendait du champ depuis le 16
## (« on a aucun moyen d'assigner potentiellement une série d'animations au sprite2D »), et rien ne le lisait.
## ⚠️⚠️ SANS SÉRIE, RIEN NE CHANGE : le `Sprite2D` d'aujourd'hui, exactement comme avant — aucun `.tres` existant
## n'a à être touché, et une créature sans animations ne perd rien.
func _creer_les_images() -> void:
	for combattant in _tous_les_combattants():
		if not plateau.est_posee(combattant):
			continue
		# ⭐⭐⭐ ON NE REDESSINE PAS CEUX QUI SONT DÉJÀ LÀ (17 déc. 2026) : cette fonction est rappelée quand une créature
		# NAÎT ou CHANGE DE FORME (voir `faire_naitre_pres_de` / `remplacer_par`), et sans ce garde elle reposerait une
		# image ET une étiquette par-dessus les anciennes — les vieilles restant dans l'arbre, visibles, orphelines.
		if sprites.has(combattant):
			continue
		# ⭐⭐⭐⭐ LE PION SE MONTE PAR LA FABRIQUE UNIQUE (`_monter_le_sprite_de`) : la création et le RAFRAÎCHISSEMENT
		# après un changement d'arme passent par le même code — sans quoi les deux finiraient par diverger, et le défaut
		# ne se verrait qu'après un changement d'arme (voir là-bas).
		var sprite := _monter_le_sprite_de(combattant)
		carte.add_child(sprite)
		sprites[combattant] = sprite
		_ajuster_l_echelle(combattant)

		var etiquette := Label.new()
		etiquette.name = "Etiquette%s" % str(plateau.origine_de(combattant))
		etiquette.add_theme_font_size_override("font_size", 17)
		# ⭐ LES COULEURS VIENNENT DE GameConstants (17 déc. 2026) : la vignette d'un personnage les lit aussi, et
		# c'est la même ligne qui règle les deux écrans. ⚠️ Ce sont celles des ÉTIQUETTES POSÉES SUR LE DÉCOR, pas
		# celles du journal (COULEUR_NOM_JOUEUR / COULEUR_NOM_ENNEMI).
		etiquette.add_theme_color_override(
			"font_color",
			GameConstants.COULEUR_ETIQUETTE_HEROS if _est_un_heros(combattant) else GameConstants.COULEUR_ETIQUETTE_ENNEMI
		)
		# ⭐ LE CONTOUR EST CE QUI REND UN NOM LISIBLE SUR UN DÉCOR : les fonds de combat sont des images
		# chargées, et un texte vert sur du métal vert ne se lit pas.
		etiquette.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		etiquette.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)
		# ⚠️ Une étiquette de créature est un Control posé juste au-dessus d'elle : sans cela, elle avalerait le
		# clic destiné à la case (voir le commentaire du filtre de souris dans _construire_l_ecran).
		etiquette.mouse_filter = Control.MOUSE_FILTER_IGNORE
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiquette.size = Vector2(LARGEUR_ETIQUETTE, 22)
		etiquette.position = _place_de_l_etiquette(combattant)
		carte.add_child(etiquette)
		etiquettes[combattant] = etiquette

	_rafraichir_les_etiquettes()


## ⭐⭐⭐⭐ LE SPRITE D'UNE CRÉATURE, MONTÉ DEPUIS LA SÉRIE QUE LUI DONNE SON ARME (22 déc. 2026, demande de l'auteur :
## « sur l'animation de la carte il faudra ajouter une entrée qui peut "modifier" le sprite (l'animation en fait)
## utilisé quand on utilise le menu équipement et qu'on change d'arme »).
##
## ⚠️⚠️ C'EST LA SEULE FABRIQUE DE PION DU PLATEAU : la création des images l'appelle, et le changement d'arme la
## rappelle (voir `_rafraichir_l_image_de`). Deux fabriques finiraient par donner deux dessins différents à la même
## créature, et le défaut ne se verrait qu'après un changement d'arme — c'est-à-dire presque jamais en essai.
##
## ⚠️ ELLE NE POSE PAS LE NŒUD DANS L'ARBRE, et ne le range pas non plus dans `sprites` : c'est l'affaire de l'appelant.
## C'est ce qui permet au rafraîchissement de JETER l'ancien pion avant de poser le nouveau, sans laisser un orphelin
## visible sur le plateau.
func _monter_le_sprite_de(combattant: FicheEntite) -> Node2D:
	var serie := AnimationsDeCreature.serie_de(combattant, true)
	var sprite: Node2D = null
	if serie != null:
		var anime := AnimatedSprite2D.new()
		anime.sprite_frames = serie
		# ⚠️ L'ÉTAT AVANT L'ÉCHELLE : c'est le clip en cours qui donne la taille de l'image à poser.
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
	# ⭐⭐⭐⭐⭐ ET SA COULEUR DE TISSU (22 déc. 2026, demande de l'auteur : avoir de la variété dans les couleurs par
	# unité). ⚠️⚠️ C'EST ICI, AU MONTAGE, ET PAS AILLEURS : c'est la FABRIQUE UNIQUE du pion, donc ce réglage couvre
	# la naissance ET le changement d'arme (le rafraîchissement remonte par ici, voir `_rafraichir_l_image_de`). Un pion
	# neuf repart SANS matériau : sans cet appel, une unité rouge redeviendrait bleue au premier rafraîchissement.
	AnimationsDeCreature.appliquer_la_palette(sprite, combattant)
	return sprite


## ⭐⭐⭐⭐ REDONNER À UNE CRÉATURE LE DESSIN DE L'ARME QU'ELLE VIENT DE PRENDRE (22 déc. 2026, demande de l'auteur).
##
## ⚠️⚠️ LE NŒUD EST REFABRIQUÉ, ET PAS SEULEMENT RÉGLÉ : la série d'une arme peut faire passer une créature d'une image
## FIXE à une série — ou l'inverse —, et un `sprite_frames` posé sur un `Sprite2D` ne lui dit rien. Un pion est un objet
## de quelques lignes, et le refaire couvre les deux cas d'un coup.
##
## ⚠️ RIEN NE BOUGE QUAND RIEN NE CHANGE : la série est relue par la même porte que la création, et si c'est la même
## (le cas courant — une armure, un objet sans catégorie), le pion garde son nœud, sa place et son état.
##
## ⚠️⚠️ ET LE SENS DE LA DERNIÈRE ACTION EST REPRIS (`directions_animees`) : un personnage qui regardait à droite avant
## de changer d'arme continue de regarder à droite. Sans cela il se retournerait devant le joueur, et rien dans
## l'équipement ne justifie ça.
func _rafraichir_l_image_de(combattant: FicheEntite) -> void:
	if not sprites.has(combattant) or not is_instance_valid(sprites[combattant]):
		return
	var ancien := sprites[combattant] as Node2D
	if ancien is AnimatedSprite2D:
		if (ancien as AnimatedSprite2D).sprite_frames == AnimationsDeCreature.serie_de(combattant, true):
			return
	var sens: int = directions_animees.get(combattant, AnimationsDeCreature.Direction.AUCUNE)
	# ⚠️⚠️ L'ANCIEN QUITTE L'ARBRE TOUT DE SUITE (et pas seulement à la fin de la frame) : le nœud neuf porte le MÊME
	# nom que lui, et Godot renommerait le nouveau (« @Creature…@2 ») tant que l'ancien est encore là — c'est le piège
	# déjà payé par la vignette pour son image.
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


## ⭐⭐⭐ METTRE UNE CRÉATURE DANS UN ÉTAT D'ANIMATION (17 déc. 2026) : LA porte du plateau, et la seule — marcher,
## frapper, encaisser, tomber, lancer passent tous par ici. Une créature sans série n'a rien à y faire : elle est
## dessinée par un `Sprite2D`, qui ne sait pas animer, et `AnimationsDeCreature.jouer_sur` rend alors faux.
##
## ⚠️⚠️ CHANGER DE CLIP RECALCULE L'ÉCHELLE, et c'est nécessaire : deux clips d'une même série n'ont pas forcément
## la même taille d'image, et un clip d'attaque plus large que le repos déborderait de la case sans ce réglage.
## ⚠️ Même état déjà en cours : on le NOTE quand même (c'est lui qui décide de la retombée au repos, voir
## `_sur_animation_terminee`), mais on ne relance pas le clip — deux coups encaissés coup sur coup ne font pas
## repartir la douleur de zéro.
## ⭐⭐ `direction` EST EN FIN DE LISTE EXPRÈS (21 déc. 2026) : tout ce qui animait un état sans se soucier du sens
## continue de l'appeler de la même façon. ⭐⭐ Le MIROIR est posé par la règle (`AnimationsDeCreature.orienter`),
## pas ici : la gauche est la droite retournée, et les deux écrans le doivent pareil.
func _animer(
	combattant: FicheEntite, etat: StringName,
	direction: int = AnimationsDeCreature.Direction.AUCUNE
) -> void:
	if not sprites.has(combattant) or not (sprites[combattant] is AnimatedSprite2D):
		return
	var anime := sprites[combattant] as AnimatedSprite2D
	# ⭐⭐⭐ LE SENS DE LA DERNIÈRE ACTION SE RETIENT ICI (22 déc. 2026, voir `directions_animees`) : cette porte est la
	# SEULE par laquelle une créature du plateau se tourne (la marche, l'attaque), et donc le seul endroit où le noter.
	var sens := direction
	if sens != AnimationsDeCreature.Direction.AUCUNE:
		directions_animees[combattant] = sens
	elif etat == AnimationsDeCreature.REPOS:
		# ⚠️⚠️ ET LE REPOS SE DEMANDE AVEC CE SENS-LÀ : la marche finie et le geste achevé, la créature retombe au repos
		# sans qu'on lui redise où elle regarde (voir `_sur_animation_terminee`, `_on_mouvement_termine`) — c'est donc à
		# cette porte de s'en souvenir, sinon elle reprendrait la pose de tout le monde.
		sens = directions_animees.get(combattant, AnimationsDeCreature.Direction.AUCUNE)
	var changee := AnimationsDeCreature.jouer_sur(anime, etat, null, sens)
	etats_animes[combattant] = etat
	if changee:
		_ajuster_l_echelle(combattant)


## ⭐⭐ LA TAILLE À LAQUELLE POSER L'IMAGE D'UNE CRÉATURE : elle tient ENTIÈRE dans son corps, sans jamais le
## dépasser (un monstre de 114×162 se pose donc entièrement dans sa case — ou dans ses quatre, s'il est grand,
## sans recouvrir ses voisins).
##
## ⚠️ L'IMAGE LUE EST CELLE QUI SE MONTRE EN CE MOMENT (voir `AnimationsDeCreature.image_courante`) : la texture
## d'un `Sprite2D`, la première image du clip en cours d'un `AnimatedSprite2D`. Rien à montrer : l'échelle reste
## celle d'avant, exactement comme le faisait la création des images.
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


## ⚠️⚠️ UNE CRÉATURE NE RESTE PAS FIGÉE DANS SA POSTURE : quand un clip PASSAGER s'achève — un coup porté, un coup
## encaissé, un sort lancé — elle revient d'elle-même au repos. C'est `AnimationsDeCreature.est_passager` qui le dit,
## et rien ne remonte ici pour une MARCHE (c'est la fin du trajet qui la ramène au repos) ni pour une MORT (un mort
## reste tombé, sur la dernière image de son clip).
func _sur_animation_terminee(combattant: FicheEntite) -> void:
	if not etats_animes.has(combattant):
		return
	if not AnimationsDeCreature.est_passager(etats_animes[combattant]):
		return
	_animer(combattant, AnimationsDeCreature.REPOS)


## OÙ SE POSE L'ÉTIQUETTE D'UNE CRÉATURE : centrée au-dessus de son corps. ⚠️ UNE SEULE FORMULE, parce que
## trois endroits la placent — la création des images, le déplacement, et chaque pas de l'animation.
func _place_de_l_etiquette(combattant: FicheEntite) -> Vector2:
	return _place_de_l_etiquette_sur(plateau.origine_de(combattant), plateau.taille_de(combattant))


## Où se pose l'étiquette d'un corps posé SUR cette case — la même formule, mais pour une case qu'on n'occupe
## pas encore : c'est ce que l'animation demande à chaque pas.
func _place_de_l_etiquette_sur(origine: Vector2i, taille: Vector2i) -> Vector2:
	var centre := plateau.centre_du_corps_en_pixels(origine, taille)
	# ⭐⚠️ LE CRAN : TROIS niveaux, un par colonne, pour que deux noms voisins ne se collent pas (voir
	# CRAN_DES_ETIQUETTES_VOISINES).
	# ⚠️⚠️ POURQUOI TROIS ET NON DEUX (15 déc. 2026, trouvé par la mesure de la distance en diagonale) : avec deux
	# niveaux, deux créatures séparées de DEUX colonnes tombaient sur le même cran. À 128 px l'une de l'autre, elles
	# se recouvraient encore de 52 px — un essai l'a montré (« Alpha » et « Griffu », haut : 362 contre 362), et le
	# défaut existait depuis le premier jour. Trois niveaux les séparent de deux crans, soit 60 px, pour des
	# étiquettes qui en font 25 de haut. Au-delà de trois colonnes (192 px), le jour horizontal suffit.
	# ⚠️ posmod ET NON % : sur une colonne NÉGATIVE, le reste en Godot suit le signe du dividende et donnerait un
	# niveau négatif, donc un nom posé PLUS BAS que celui de sa voisine — l'inverse du but.
	var x := centre.x - LARGEUR_ETIQUETTE * 0.5
	# ⚠️⚠️⚠️ LE CRAN VIENT DE LA COLONNE DE L'ÉTIQUETTE, ET NON DE CELLE DE L'ORIGINE DU CORPS (15 déc. 2026) : un
	# corps de 2×2 est centré un DEMI-pas plus loin que son origine, donc son étiquette se décale de 32 px vers la
	# droite. Sur deux corps dont les origines sont séparées de 3 colonnes (192 px — même cran, donc MÊME hauteur),
	# cette demi-case ramenait les deux noms à 160 px l'un de l'autre, soit MOINS que la largeur d'une étiquette
	# (180) : ils se recouvraient de 20 px. C'est ce qui faisait rougir par intermittence l'essai des étiquettes —
	# il faut un GROS corps pour que le défaut apparaisse, donc tout dépendait de la position des camps, et l'essai
	# passait ou rougissait sur un code identique. La colonne est maintenant lue sur l'étiquette elle-même.
	# ⚠️ CE QUE CETTE FORMULE NE FERME PAS, ET QU'IL FAUT SAVOIR : deux étiquettes dont l'écart horizontal tombe
	# entre 160 et 180 px peuvent encore partager un cran si l'arrondi les y amène (2,5 colonnes). AUCUNE formule
	# modulo ne peut garantir l'absence de recouvrement : il faudrait un pas plus court qu'une hauteur de nom (25 px),
	# ce qui ferait sauter les étiquettes. Le jour où ça mord vraiment, la vraie réponse est un PETIT MÉNAGE — poser
	# les étiquettes, puis décaler vers le bas celles qui se recouvrent. Ce n'est pas la même taille de travaux.
	var colonne := int(round(x / GameConstants.PIXELS_PAR_CASE))
	# ⭐⭐⭐ LE CRAN SE PARTAGE AUTOUR DE LA LIGNE NATURELLE (21 déc. 2026, retour de l'auteur : « sur mes unités leur
	# nom + PV est affiché juste au-dessus ; pour les ennemis cet affichage est bien plus haut »).
	# ⚠️⚠️ TROIS NIVEAUX RESTENT NÉCESSAIRES, et c'est mesuré (voir CRAN_DES_ETIQUETTES_VOISINES : à deux, deux
	# créatures séparées de deux pas partagent un cran et leurs noms se recouvrent de 52 px). ⚠️ MAIS ILS ÉTAIENT TOUS
	# DU MÊME CÔTÉ : le premier restait à sa place, le deuxième montait de 30, le troisième de 60 — une case entière
	# au-dessus de sa créature. C'est ce que l'auteur voyait : ses unités tombaient sur les crans bas, les créatures d'en
	# face sur les hauts, et l'écart d'un camp à l'autre sautait aux yeux.
	# ⭐ DÉSORMAIS LE CRAN SE PARTAGE : le premier monte de 30, le deuxième DESCEND de 30, le troisième ne bouge pas.
	# Les trois hauteurs restent distantes d'au moins 30 px (l'essai des trois premières colonnes le vérifie toujours),
	# mais aucune étiquette ne s'éloigne de plus de 30 px de sa créature, au lieu de 60.
	# ⚠️ Le prix est connu et déjà accepté ici : celle qui descend mord de quelques pixels sur le haut de son pion —
	# « un nom qui chevauche un peu sa créature vaut mieux qu'un nom qu'on ne lit pas » (voir le plancher plus bas).
	var niveaux: Array[float] = [CRAN_DES_ETIQUETTES_VOISINES, -CRAN_DES_ETIQUETTES_VOISINES, 0.0]
	var cran: float = niveaux[posmod(colonne, 3)]
	# ⚠️ Jamais au-dessus du bord : une créature de la première ligne verrait son nom coupé par l'écran, et un
	# nom qui chevauche un peu sa créature vaut mieux qu'un nom qu'on ne lit pas.
	# ⚠️⚠️ MAIS LE CRAN SURVIT AU BORD (14 déc. 2026) : écraser le résultat à zéro recollait les deux noms de la
	# ligne du haut, exactement le défaut qu'on répare. Le plancher est donc le cran, pas zéro — un nom qui
	# mord un peu sur sa créature reste préférable à deux noms illisibles.
	# ⚠️ LE PLANCHER SUIT LE CRAN, MAIS PAS QUAND IL DESCEND (21 déc. 2026) : il valait le cran lui-même, pour qu'un
	# nom de la première ligne garde son décalage au lieu de se recoller à ses voisins. ⚠️⚠️ Un cran NÉGATIF ne peut
	# donc PLUS servir de plancher : il laisserait un nom de la première ligne monter au-dessus du bord de l'écran,
	# c'est-à-dire coupé — exactement ce que ce plancher existe pour empêcher. On ne monte jamais plus haut que zéro.
	var plancher := maxf(0.0, cran)
	var hauteur := centre.y - GameConstants.PIXELS_PAR_CASE * taille.y * 0.5 - 22.0 - cran
	return Vector2(x, maxf(plancher, hauteur))


func _rafraichir_les_etiquettes() -> void:
	for combattant in etiquettes:
		var etiquette: Label = etiquettes[combattant]
		etiquette.text = "%s %d/%d" % [
			combattant.nom, combattant.pv_actuels, combattant.get_pv_max_totale()
		]
		# ⚠️ Le gris d'une créature tombée dit qu'elle n'est plus une cible : elle ne quitte pas le plateau
		# (l'écran actuel laisse aussi les siens sur la ligne), mais elle ne bloque plus rien.
		if not combattant.est_vivant():
			etiquette.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6, 1))


## ⚠️ LA CRÉATURE TOMBÉE QUITTE LE PLATEAU : elle ne bloque plus les vivants et ne se vise plus. Une image
## grisée reste à sa place, pour que le joueur voie ce qu'il a abattu.
## ⭐⭐⭐ LE CORPS RESTE OÙ IL EST TOMBÉ (16 déc. 2026, demande de l'auteur : « les sorts permettant de cibler un
## mort ne fonctionnent pas »).
##
## ⚠️⚠️ C'EST ICI QUE TOUT SE JOUAIT, ET LE DÉFAUT N'ÉTAIT PAS DANS LES RÈGLES : `plateau.retirer()` effaçait la
## créature de la GRILLE — plus aucune case ne la portait, donc plus aucun clic ne pouvait la désigner, et un sort
## de résurrection n'avait littéralement aucune cible possible. Les règles, elles, savaient déjà tout : le drapeau
## `cible_les_morts` de la fiche (le P_DEAD du classeur) est lu par les DEUX systèmes depuis toujours (voir
## LancementsDeCamp.peut_viser_un_mort).
##
## ⭐ ON GARDE DONC LE CORPS, ET ON SE CONTENTE DE GRISER SON IMAGE : c'est `est_vivant()` qui dit la mort, partout
## ailleurs — l'IA ne le visera plus (`_cible_la_plus_proche` écarte les morts), la nappe de menace non plus, et la
## liste d'ordre le grise depuis toujours.
##
## ⚠️ CONSÉQUENCE VOULUE, ET À DIRE : un corps OCCUPE ses cases — on ne marche pas sur un mort. C'est le prix de le
## pouvoir viser.
##
## ⚠️⚠️ LA SUITE DE CETTE PHRASE A ÉTÉ TRANCHÉE PAR L'AUTEUR LE 22 DÉC. 2026 (« peux tu vérifier qu'un ennemi grisé ne
## bloque pas le passage d'une autre unité dans les modes tactique et strategique ? Sinon on devra trouver une solution
## (cela pourrait bloquer un passage étroit), faire disparaître un ennemi mort n'est pas trop gênant, mais un allié mort
## qui disparaît pour "faire de la place", on ne pourrait plus le ressuciter en combat… »). Le corps occupe toujours sa
## case, mais il ne la FERME plus : voir `PlateauTactique.laisser_le_corps`, appelé ci-dessous.
func _laisser_le_corps(combattant: FicheEntite) -> void:
	if sprites.has(combattant):
		var sprite: Node2D = sprites[combattant]
		sprite.modulate = Color(0.45, 0.45, 0.5, 0.75)
	# ⭐⭐ ET SON CLIP DE MORT, QUAND ELLE EN A UN (17 déc. 2026) : le corps reste sur sa case, grisé, et s'arrête sur
	# la dernière image de son clip — un mort ne remonte jamais au repos (voir `_sur_animation_terminee`).
	_animer(combattant, &"die")
	# ⭐⭐⭐⭐ ET LE PLATEAU L'APPREND (22 déc. 2026, question de l'auteur : « peux tu vérifier qu'un ennemi grisé ne
	# bloque pas le passage d'une autre unité dans les modes tactique et strategique ? Sinon on devra trouver une
	# solution (cela pourrait bloquer un passage étroit) »).
	# ⚠️⚠️ MESURÉ AVANT DE TOUCHER À QUOI QUE CE SOIT, et sa crainte était fondée : dans un couloir d'UNE case, un corps
	# ENNEMI FERMAIT le passage (chemin vers l'autre côté VIDE, 5 cases atteignables au lieu de 10), parce que la règle
	# 1 du plateau ne fait franchir que la case d'un ALLIÉ ; un corps allié, lui, se franchissait déjà.
	# ⭐⭐ LA RÈGLE EST MAINTENANT LA MÊME POUR LES DEUX CAMPS, et elle est écrite là où elle se décide
	# (`PlateauTactique.laisser_le_corps`) : ON FRANCHIT UN GISANT, ON NE S'Y ARRÊTE PAS.
	# ⚠️ LE CORPS NE DISPARAÎT PAS — c'est la contrainte de l'auteur (« un allié mort qui disparaît pour "faire de la
	# place", on ne pourrait plus le ressusciter en combat ») : il reste posé, lisible et visable par un pouvoir qui
	# relève les morts. On lui retire son mur, pas sa place.
	plateau.laisser_le_corps(combattant)
	_rafraichir_les_etiquettes()


## ⭐⭐⭐ LE PENDANT DE `_laisser_le_corps`, ET IL MANQUAIT (17 déc. 2026) : un corps RELEVÉ reprend son image.
##
## ⚠️⚠️ TANT QU'UN POUVOIR NE POUVAIT PAS VISER UN MORT, CE CAS N'EXISTAIT PAS : aucune créature ne revenait à la
## vie dans une grille, et rien n'avait donc à défaire le gris posé par `_laisser_le_corps`. Depuis que « Regen »,
## « Rever » et les autres relèvent un cadavre, un héros remis debout restait GRIS et affaissé sur sa dernière
## image, à terre — il se battait de nouveau, mais le pion racontait toujours sa mort.
##
## ⚠️ ET ON LE DIT (la phrase est celle du camp, voir `LancementsDeCamp.lancer`) : sans elle, le pion se relèverait
## tout seul, et le joueur n'aurait que la ligne des PV pour comprendre.
func _reprendre_le_corps(combattant: FicheEntite) -> void:
	if sprites.has(combattant):
		(sprites[combattant] as Node2D).modulate = Color.WHITE
	_animer(combattant, AnimationsDeCreature.REPOS)
	# ⭐⭐⭐ ET SON CORPS SE RELÈVE AUSSI SUR LE PLATEAU (22 déc. 2026) : un revenant reprend sa place de VIVANT, donc sa
	# case redevient un obstacle pour les autres — sinon un héros relevé resterait traversable par ses adversaires
	# jusqu'à la fin du combat, ce que rien ne raconterait au joueur. Les deux moitiés de « gisant » vont ensemble, et
	# c'est ici qu'on les tient : `_laisser_le_corps` le couche, celui-ci le relève.
	plateau.reprendre_le_corps(combattant)
	_rafraichir_les_etiquettes()


## ==============================================================================
## LE TOUR
## ==============================================================================

## ==============================================================================
## LE PLACEMENT MANUEL DES UNITÉS DU JOUEUR (21 déc. 2026)
## ==============================================================================
## ⭐⭐⭐ DEMANDE DE L'AUTEUR, chantier annoncé juste après la zone ennemie : que le JOUEUR place lui-même ses unités
## avant que la bataille ne commence, au lieu de les recevoir posées.
##
## ⚠️⚠️ LA ZONE EST CELLE DU DÉPLOIEMENT, ET RIEN D'AUTRE (voir `FicheMission.cases_de_la_troupe` et
## `DeploiementTactique`) : les cases que la mission a dessinées pour la troupe, ou sa BANDE quand elle n'en donne
## aucune. Le joueur ne fait donc que RÉPARTIR la place que le jeu lui donnait déjà — aucune donnée nouvelle n'est
## nécessaire, et le placement s'arrête exactement là où le déploiement automatique s'arrêtait.
##
## ⚠️ ET IL NE SE PRODUIT QUE LÀ OÙ IL Y A UNE ZONE À MONTRER : une mission ET un mode à zones. Le jeu d'aujourd'hui
## ne remplit ni l'une ni l'autre, prend donc le chemin d'hier, et « rien n'a bougé » se vérifie là où ça compte.

## Ce que l'écran dit au joueur pendant le placement — UNE PHRASE, DEUX ENDROITS (l'ouverture, et chaque fois que la
## zone se repose) : deux textes différents pour le même moment se liraient comme deux règles différentes.
const AIDE_DU_PLACEMENT: String = "Placez vos unités : cliquez un héros, puis une case bleue. Cliquer un autre héros change celui que vous déplacez, sans rien bouger. « Commencer le combat » lance la bataille."

## ⭐⭐⭐ L'ÉCHANGE AU CLIC EST DÉSARMÉ (21 déc. 2026, demande de l'auteur : « en déploiement cliquer sur une autre unité
## échange sa place avec celle actuelle c'est bien mais au final c'est super galère pour placer tes unités où tu veux vu
## que dès que tu en sélectionnes une autre, elle inverse sa place avec celle que tu venais de placer au bon endroit
## justement… il faut enlever ça ! »).
##
## ⚠️⚠️ LE GESTE ÉTAIT AMBIGU PAR CONSTRUCTION : cliquer un frère voulait dire DEUX choses — « je prends celui-là » et
## « mets-le à la place de l'autre ». Comme le clic sert d'abord à CHOISIR, le joueur perdait le placement qu'il venait
## de faire en changeant simplement d'unité, et rien ne l'en prévenait : le pion avait déjà bougé.
##
## ⚠️ POURQUOI UNE CONSTANTE, ET NON DU CODE ARRACHÉ : l'échange tient compte de choses vraies — deux corps d'UNE case,
## une case bleue sous le clic, et le soin de retirer les DEUX corps avant de les reposer (voir `_echanger_deux_heros`).
## Ce travail n'est pas perdu : il reste lisible ici, et si le geste doit revenir un jour, ce sera sous un autre
## déclencheur — une touche maintenue — plutôt que sur le clic qui sert à choisir.
const ECHANGE_AU_CLIC: bool = false
## La taille du mot « Déploiement », tout en haut de l'écran pendant la phase (voir `_ouvrir_le_placement`).
const TAILLE_DU_MOT_DEPLOIEMENT: int = 36


## OUVRE LE PLACEMENT, QUAND IL A LIEU. Rend vrai si la bataille attend le joueur — c'est alors à lui de dire quand
## elle commence (voir `_on_commencer_le_combat`).
func _ouvrir_le_placement() -> bool:
	# ⚠️⚠️ LA MISSION N'EST PLUS OBLIGATOIRE (corrigé le 21 déc. 2026, défaut signalé par l'auteur : « aucune zone
	# bleue n'apparaît en début de combat » — son projet n'a AUCUNE FicheMission dans Resources/Missions, donc mes
	# premières batailles n'ouvraient jamais la phase). ⭐ C'EST LE MODE QUI DÉCIDE, exactement comme pour la zone du
	# camp d'en face : « ce qui dépend du plateau, c'est le mode de déploiement, en zone plutôt qu'en bandes ».
	# Sans mission, la zone du joueur est sa BANDE de déploiement — celle que le jeu lui donne déjà.
	if not _deploiement_en_zone():
		return false
	if mission != null and not mission.la_troupe_participe:
		return false
	if equipe.is_empty():
		return false

	placement_en_cours = true
	deplacement_arme = true
	# ⚠️ UN HÉROS EST DÉSIGNÉ D'OFFICE : le joueur voit tout de suite une zone bleue, au lieu d'un écran qui attend un
	# clic sans rien dire. Il en change ensuite d'un clic sur un autre, comme dans un mode sans initiative.
	heros_en_placement = equipe[0]
	unite_active = heros_en_placement
	unite_ouverte = false
	en_attente_du_choix = false
	label_tour.text = "Placement"
	# ⭐⭐⭐ « DÉPLOIEMENT », EN ROUGE ET EN GRAND, TOUT EN HAUT (demande de l'auteur, 21 déc. 2026) : la barre
	# d'initiative est libre pendant cette phase — personne n'a d'ordre à annoncer — et c'est la seule ligne de cet
	# écran qui se lise d'un bout à l'autre du plateau. ⚠️ Le rouge est celui de la palette du projet
	# (DescriptionObjet.COULEUR_MALUS), jamais une teinte choisie ici.
	label_ordre.text = "[center][color=#%s][font_size=%d][b]Déploiement[/b][/font_size][/color][/center]" % [
		DescriptionObjet.COULEUR_MALUS.to_html(false), TAILLE_DU_MOT_DEPLOIEMENT
	]
	label_aide.text = AIDE_DU_PLACEMENT
	_dire("Placez vos unités dans leur zone de déploiement, puis cliquez « Commencer le combat ».")
	_rafraichir_les_cellules_du_placement()
	return true


## LA FIN DU PLACEMENT — et le début de la bataille. ⚠️ ON REND LA MAIN AU TOUR, et c'est `_commencer_le_tour` qui
## décide de tout le reste : l'ordre, la première unité, le choix de l'unité dans un mode sans initiative. Le
## placement n'a donc AUCUNE règle de tour à lui, et ne peut pas en inventer une.
func _on_commencer_le_combat() -> void:
	if not placement_en_cours:
		return
	placement_en_cours = false
	heros_en_placement = null
	deplacement_arme = false
	positions_atteignables = {}
	cibles_possibles = []
	unite_active = null
	# ⚠️ LE MOT « DÉPLOIEMENT » S'EFFACE AVEC LA PHASE (voir `_ouvrir_le_placement`) : la barre du haut reprend sa
	# place, et c'est `_commencer_le_tour` qui y écrira l'ordre du tour — ou rien, s'il demande au joueur de choisir.
	label_ordre.text = ""
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()
	_dire("Le combat commence.")
	_commencer_le_tour()


## LES CASES OÙ LA TROUPE PEUT SE TENIR : la zone que la mission dessine pour elle, ou sa BANDE de déploiement (les
## mêmes deux sources que `_deployer_les_deux_camps`, dans le même ordre).
##
## ⚠️⚠️ ON ÉCARTE CE QUI N'EST PAS TENABLE AVEC LA QUESTION DU PLATEAU — `est_libre_pour` —, PAS AVEC UNE RÈGLE
## RÉÉCRITE ICI : c'est la porte que le déploiement automatique pose déjà, et un écran qui la referait finirait par
## autoriser une place que le jeu refuse (un mur, un corps déjà posé).
func _cellules_du_placement() -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []
	# ⭐⭐⭐ LA ZONE PEINTE PASSE AVANT LES PLACES (21 déc. 2026) : une mission peut dire LES DEUX — la zone où le joueur a
	# le droit de poser sa troupe, et les places d'où elle part. ⚠️⚠️ C'est la ZONE que ce guichet-ci montre et laisse
	# cliquer ; les places ne concernent que le DÉPART, et c'est `DeploiementTactique.placer_un_camp` qui les lit.
	#
	# ⚠️ UNE MISSION QUI N'EN PEINT AUCUNE retombe sur ses places, puis sur la bande du mode (la règle d'hier, intacte) :
	# aucun jeu n'écrit `zone_de_la_troupe` aujourd'hui, donc rien ne change pour lui.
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
			# ⭐⭐⭐ LA CASE D'UN DES SIENS EST UNE CASE DE LA ZONE, ET ELLE SE PREND PAR ÉCHANGE (21 déc. 2026, défaut
			# MESURÉ chez l'auteur : sa carte peint TROIS cases pour TROIS héros — l'arène offre autant d'emplacements
			# que de cases peintes —, donc les trois étaient occupées par la troupe et `est_libre_pour` les refusait
			# toutes : sa zone n'avait plus une seule case, il ne pouvait plus bouger personne).
			retenues.append(case_visee)
		elif plateau.est_libre_pour(case_visee, Vector2i.ONE, heros_en_placement, [] as Array[Vector2i]):
			retenues.append(case_visee)
	return retenues


## UN DES SIENS SE TIENT-IL SUR CETTE CASE ? Pendant le placement, c'est la seule occupation qu'on accepte : la
## créature du camp d'en face n'est jamais une place — on ne pose pas ses héros sur les monstres —, et un mur n'a
## personne, donc la question du mur reste tranchée par `est_libre_pour` (voir `_cellules_du_placement`).
##
## ⚠️ ET LA PORTE EST CELLE DU JEU — `_est_commande_par_le_joueur` —, jamais un compte de camps refait ici : un allié
## que l'IA mène ne se place pas par le joueur, ici comme ailleurs (même règle que `_le_heros_clique`).
func _la_case_est_prise_par_la_troupe(case_visee: Vector2i) -> bool:
	if not plateau.est_occupee(case_visee):
		return false
	var dessus: Variant = plateau.unite_sur(case_visee)
	if not (dessus is FicheEntite):
		return false
	return _est_commande_par_le_joueur(dessus as FicheEntite)


## PEINT LA ZONE DU HÉROS EN COURS : on remplit `positions_atteignables`, et le reste suit tout seul — le dessin lit
## cette liste pour le bleu (voir `_dessiner_la_carte`), et le clic sur une case bleue passe par `_deplacer` comme
## n'importe quel déplacement.
## ⚠️⚠️ LES VALEURS SONT DES PRIX EN CASES, ET ZÉRO EST LE BON PRIX ICI : placer ne coûte rien. C'est aussi ce que lit
## `arrivee_pour_case`, qui compare ces nombres — une liste de chemins vides ne serait pas lue du tout.
func _rafraichir_les_cellules_du_placement() -> void:
	positions_atteignables = {}
	for case_visee in _cellules_du_placement():
		positions_atteignables[case_visee] = 0
	cibles_possibles = []
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()


## LE HÉROS SOUS LE CLIC, quand c'en est un des nôtres. ⚠️ On demande à `_est_commande_par_le_joueur` plutôt que de
## compter les camps : un allié que l'IA mène n'est pas à placer par le joueur, ici comme ailleurs.
func _le_heros_clique(position_ecran: Vector2) -> FicheEntite:
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		return null
	var heros := vise as FicheEntite
	if not heros.est_vivant() or not _est_commande_par_le_joueur(heros):
		return null
	return heros


## ⭐⭐⭐ ÉCHANGER DEUX HÉROS SUR LE PLATEAU (21 déc. 2026, geste du placement) : le premier va où le second se tient,
## le second va où le premier se tenait.
##
## ⚠️⚠️ C'EST UNE POSE, PAS UN DÉPLACEMENT, et c'est toute la raison d'écrire ce geste à part : `_deplacer` demande au
## plateau de poser un corps sur une case LIBRE (`plateau.poser` refuse une case occupée) — ici chaque corps va sur une
## case que l'autre vient de libérer, donc les DEUX doivent être retirés avant d'être reposés. Passer par deux
## `_deplacer` donnerait un premier pas refusé, et un échange à moitié fait.
##
## ⚠️ ET L'IMAGE SAUTE, ELLE NE MARCHE PAS : un échange n'a pas de trajet. `_deplacer_l_image` retombe sur sa pose
## directe quand `dernier_chemin` ne porte pas au moins deux cases — le vider est donc la façon de le lui dire.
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
	# ⭐⭐⭐ ON REPOSE LES DEUX AVEC LEUR CLASSE ET LEUR RACE (23 déc. 2026) : `poser` les range sur le corps, et
	# c'est ce qu'un terrain regarde pour décider qui passe. Un échange qui les perdrait rendrait à ses héros un
	# accès qu'ils venaient de perdre — ou l'inverse, selon le terrain.
	if plateau.poser(
			premier, ou_second, camp, Vector2i.ONE,
			ReglesTactiques.classe(premier), ReglesTactiques.race(premier)
		) and plateau.poser(
			second, ou_premier, camp, Vector2i.ONE,
			ReglesTactiques.classe(second), ReglesTactiques.race(second)
		):
		_deplacer_l_image(premier)
		_deplacer_l_image(second)
		return
	# ⚠️ UN ÉCHANGE QUI N'ABOUTIT PAS REMET TOUT LE MONDE DEBOUT : deux corps restés hors du plateau seraient bien
	# pires qu'un clic sans effet.
	plateau.retirer(premier)
	plateau.retirer(second)
	plateau.poser(
		premier, ou_premier, camp, Vector2i.ONE,
		ReglesTactiques.classe(premier), ReglesTactiques.race(premier)
	)
	plateau.poser(
		second, ou_second, camp, Vector2i.ONE,
		ReglesTactiques.classe(second), ReglesTactiques.race(second)
	)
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

	label_tour.text = "Au tour de %s" % unite_active.nom
	label_ordre.text = "Ordre : %s" % _l_ordre_en_rich()

	# ⭐⭐⭐ MAIS DANS UN MODE SANS INITIATIVE, C'EST LE JOUEUR QUI DÉSIGNE (21 déc. 2026, demande de l'auteur : « là le
	# tour est imposé (unité 1, unité 2 puis unité 3) on doit pouvoir choisir l'ordre qu'on veut […] on clique sur le
	# personnage qu'on veut pour l'activer »). On n'ouvre donc RIEN : la main reste fermée, les boutons s'éteignent, et
	# le clic sur une unité de son camp décidera qui joue. ⚠️⚠️ LES EFFETS DE DÉBUT DE TOUR PARTENT AVEC L'OUVERTURE
	# (voir `_ouvrir_le_tour`) — et c'est justement ce qui rend ce moment propre : personne n'a encore rien subi, donc
	# désigner une autre unité ne rejoue RIEN et ne fait rien perdre à celle qui attendait.
	#
	# ⚠️ La question ne se pose pas pour un ennemi (son camp n'est pas le camp du joueur) : l'IA joue ses tours comme
	# avant, à son rang dans l'ordre.
	en_attente_du_choix = false
	if _le_joueur_choisit_son_unite() and _est_commande_par_le_joueur(unite_active) \
			and _une_autre_unite_attend():
		en_attente_du_choix = true
		unite_ouverte = false
		label_tour.text = "À vous : quelle unité agit ?"
		label_aide.text = "Cliquez l'une de vos unités sur le plateau : c'est elle qui jouera ce tour."
		positions_atteignables = {}
		cibles_possibles = []
		_mettre_les_boutons_a_jour()
		carte.queue_redraw()
		return

	_ouvrir_le_tour_de(unite_active)


## ⭐⭐⭐ OUVRIR LE TOUR D'UNE UNITÉ, EN UN SEUL ENDROIT (21 déc. 2026) : c'est ce que font `_commencer_le_tour` pour
## celle que l'ordre propose, et `_choisir_l_unite_qui_agit` pour celle que le JOUEUR désigne dans un mode sans
## initiative. ⚠️ Deux portes qui ouvriraient un tour chacune à leur façon finiraient par en ouvrir un différemment — et
## c'est justement le tour, la chose qui ne doit pas diverger entre deux chemins.
## ⭐⭐⭐ DANS QUEL MODE LE JOUEUR DÉSIGNE-T-IL SON UNITÉ ? Là où il n'y a PAS D'INITIATIVE — le mode stratégique, et
## lui seul aujourd'hui : `ReglesStrategiques` rend faux, et le dit (« pas d'initiative, le joueur joue ses unités,
## ensuite l'adversaire joue ses unités »).
##
## ⚠️⚠️ LA QUESTION EST POSÉE AUX RÈGLES, jamais à une constante de mode : une autre façon de jouer sans initiative
## héritera de ce choix sans une ligne de plus — et deux écrans qui décideraient chacun dans leur coin finiraient par
## ne plus jouer le même jeu.
func _le_joueur_choisit_son_unite() -> bool:
	return regles != null and not regles.a_une_initiative()


## ⭐⭐ Y A-T-IL ENCORE QUELQU'UN À QUI PASSER LA MAIN, DANS CE CAMP ? C'est ce qui décide si l'on demande au joueur de
## choisir : avec une seule unité en vie — ou une seule qui n'ait pas encore joué —, le choix n'en serait pas un, et la
## question serait du bruit. ⚠️ On regarde DEVANT soi dans l'ordre : ce qui est derrière a déjà joué ce tour-ci.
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


## ⭐⭐⭐ LE JOUEUR DÉSIGNE L'UNITÉ QUI AGIT (21 déc. 2026, demande de l'auteur) : « on doit pouvoir choisir l'ordre
## qu'on veut […] on clique sur le personnage qu'on veut pour l'activer, tant que l'action n'a pas encore commencé, on
## peut en choisir un autre ».
##
## ⚠️⚠️ ON ÉCHANGE LES DEUX PLACES, ON NE RÉORDONNE RIEN : l'unité choisie prend la place d'où l'on parle, et celle qui
## attendait prend la sienne. Chacune jouera donc bien UNE fois ce tour-ci — et l'attente n'aura rien perdu, ce qui
## aurait été le cas si l'on avait simplement sauté par-dessus elle. ⭐ Et « tant que l'action n'a pas commencé » est
## vrai par construction : le tour n'est ouvert QU'ICI, donc rien n'a encore été ni subi ni dépensé.
##
## ⚠️ TOUT REFUS S'EXPLIQUE, sans exception (règle de cet écran depuis le 13 déc. 2026) : un clic dans le vide, un
## allié qui a déjà joué, une unité d'en face — chacun dit pourquoi.
func _choisir_l_unite_qui_agit(position_ecran: Vector2) -> void:
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		_dire("Cliquez l'une de vos unités sur le plateau : c'est elle qui jouera ce tour.")
		return
	var choisie := vise as FicheEntite
	if not choisie.est_vivant():
		_dire("%s n'est plus en état d'agir." % _nom_colore(choisie))
		return
	if not _est_commande_par_le_joueur(choisie) or plateau.camp_de(choisie) != plateau.camp_de(unite_active):
		_dire("%s n'est pas de votre camp : c'est à lui d'agir maintenant." % _nom_colore(choisie))
		return
	var rang := ordre.find(choisie)
	# ⚠️ SON TOUR EST DERRIÈRE NOUS DANS L'ORDRE : elle a déjà joué ce tour-ci, et la faire revenir la ferait jouer deux
	# fois — c'est la seule vraie erreur possible ici, et elle se dit au lieu de se taire.
	if rang < index_du_tour:
		_dire("%s a déjà agi ce tour-ci." % _nom_colore(choisie))
		return
	ordre[rang] = ordre[index_du_tour]
	ordre[index_du_tour] = choisie
	# ⚠️⚠️ LA FENÊTRE RESTE OUVERTE (21 déc. 2026, retour de l'auteur : « quand je sélectionne un joueur, je ne peux pas
	# en sélectionner un autre si je n'ai réalisé aucune action ») : le tour s'ouvre — cases bleues, boutons — et l'on
	# peut ENCORE passer la main à un autre. C'est `_un_allie_a_qui_passer_la_main` qui referme la porte, dès qu'une
	# action est prise ou qu'un pas est fait.
	_ouvrir_le_tour_de(choisie)


## ⭐⭐ CE CLIC DÉSIGNE-T-IL QUELQU'UN À QUI PASSER LA MAIN ? C'est la porte de la fenêtre de choix, et elle est
## volontairement stricte : il faut un clic SUR un allié vivant du même camp, différent de l'actif, dont le tour n'est
## pas encore passé — et RIEN de fait dans le tour en cours (aucune action, aucun pas).
##
## ⚠️⚠️ C'EST ELLE QUI GARDE LE RESTE DU PLATEAU VIVANT : tout ce qui n'est pas un allié à qui passer la main
## (une case bleue, une cible rouge, une case vide) continue donc sa route normale, et le joueur peut jouer son tour
## normalement pendant que la fenêtre est ouverte.
func _un_allie_a_qui_passer_la_main(position_ecran: Vector2) -> bool:
	# ⚠️⚠️⚠️ « RIEN DE FAIT » NE VAUT QUE POUR CHANGER D'AVIS, PAS POUR DÉSIGNER QUI AGIRA ENSUITE (21 déc. 2026 — LE
	# DÉFAUT TROUVÉ PAR LE JOURNAL DE L'AUTEUR). ⚠️ DEUX RÈGLES SE CONTREDISAIENT, et voici laquelle devait gagner : dans
	# un mode SANS INITIATIVE, la fin d'un tour remet l'écran en « À vous : quelle unité agit ? » (`en_attente_du_choix`,
	# voir `_commencer_le_tour`) — donc APRÈS une action, l'action est prise PAR DÉFINITION. La garde ci-dessous refusait
	# alors TOUS les clics : l'écran posait une question dont il refusait la réponse, le panneau restait éteint et le
	# joueur ne pouvait plus désigner le personnage suivant. C'est exactement ce qui a été mesuré — tour ouvert = faux,
	# EN ATTENTE DU CHOIX = vrai, et aucune ligne au clic suivant, sur aucun de ses personnages.
	#
	# ⭐ CE QUI REND LA CORRECTION SÛRE, ET POURQUOI ELLE N'OUVRE RIEN DE TROP : quand l'écran attend une désignation,
	# `unite_active` EST l'unité qui vient d'agir — et le candidat qui serait l'actif est refusé juste en dessous. Le
	# joueur ne peut donc désigner QUE quelqu'un d'autre, et un allié qui a déjà joué est refusé par son rang dans
	# l'ordre. La garde « rien de fait » reste entière pour son VRAI cas : la fenêtre de choix ouverte au début d'un tour,
	# où l'on change d'avis sans avoir rien dépensé — c'est pour celui-là qu'elle avait été écrite.
	if not en_attente_du_choix and (action_prise or _des_ressources_du_tour_depensees() or deplacement_depense > 0):
		return false
	var vise: Variant = plateau.unite_sur(plateau.case_de_pixels(position_ecran - carte.position))
	if not (vise is FicheEntite):
		return false
	var candidat := vise as FicheEntite
	# ⭐⭐⭐ CLIQUER L'UNITÉ PROPOSÉE, C'EST L'ACCEPTER (21 déc. 2026 — retour de l'auteur : « par défaut le curseur
	# sélectionne mon premier personnage au début d'un tour, si je clique dessus tout reste grisé, je suis obligé de
	# sélectionner un autre personnage puis de le resélectionner […] s'il n'y avait qu'un seul personnage de mon côté je
	# serais bloqué aussi en début de tour »).
	#
	# ⚠️⚠️ ET C'ÉTAIT PLUS QU'UN DÉTAIL : le début d'un tour PRÉ-DÉSIGNE la première unité qui peut agir (l'écran le dit
	# — « À vous : quelle unité agit ? » —, et le curseur la montre). Refuser ce clic-là obligeait à désigner quelqu'un
	# d'autre puis à revenir dessus, et avec UNE SEULE unité dans son camp, la question n'aurait JAMAIS pu recevoir de
	# réponse : un blocage à chaque tour, pour une partie parfaitement légitime.
	#
	# ⭐ CE N'EST PAS UNE EXCEPTION À LA RÈGLE, C'EST SON CAS LE PLUS SIMPLE : accepter l'unité que l'écran propose fait
	# exactement ce qu'une désignation fait (`_choisir_l_unite_qui_agit`, qui la prend sans broncher — son rang est bien
	# celui du tour), et le reste de la porte continue de refuser tout ce qui doit l'être : les morts, l'autre camp, et
	# un allié dont le tour est déjà passé.
	if candidat == unite_active:
		# ⚠️ Uniquement quand l'écran ATTEND une désignation : ailleurs, un clic sur l'actif n'a rien à désigner.
		return en_attente_du_choix
	if not candidat.est_vivant():
		return false
	if not _est_commande_par_le_joueur(candidat):
		return false
	if unite_active != null and plateau.camp_de(candidat) != plateau.camp_de(unite_active):
		return false
	# ⚠️ Son tour doit être DEVANT nous dans l'ordre : ce qui est derrière a déjà joué ce tour-ci.
	return ordre.find(candidat) >= index_du_tour


## ⭐⭐⭐ OUVRIR LE TOUR D'UNE UNITÉ, EN UN SEUL ENDROIT (21 déc. 2026) : c'est ce que font `_commencer_le_tour` pour
## celle que l'ordre propose, et `_choisir_l_unite_qui_agit` pour celle que le JOUEUR désigne dans un mode sans
## initiative. ⚠️ Deux portes qui ouvriraient un tour chacune à leur façon finiraient par en ouvrir un différemment — et
## c'est justement le tour, la chose qui ne doit pas diverger entre deux chemins.
func _ouvrir_le_tour_de(unite: FicheEntite) -> void:
	unite_active = unite
	# ⚠️ LE TOUR EST OUVERT À PARTIR D'ICI, et c'est ça que les boutons lisent (voir `unite_ouverte`).
	unite_ouverte = true
	label_tour.text = "Au tour de %s" % unite.nom
	label_ordre.text = "Ordre : %s" % _l_ordre_en_rich()
	# ⭐⭐⭐ CE QUI SE PASSE AVANT QUE LA MAIN S'OUVRE (16 déc. 2026) : les états du combattant, puis sa main.
	# Voir `_ouvrir_le_tour`, qui porte toute la règle — et qui reste synchrone pour un combattant sans état.
	_ouvrir_le_tour()


## ⭐⭐⭐ LES ÉTATS D'UN COMBATTANT, AU DÉBUT DE SON TOUR (16 déc. 2026 — retour de l'auteur : « Rune a
## apparemment été endormi par possession […] et cela m'a aussi permis de voir que les status n'affectent pas les
## actions comme en classique (il y a donc un gros problème sur la gestion du tour en global) »).
##
## ⚠️⚠️ LE PLATEAU NE FAISAIT RIEN DE TOUT CECI, ET C'ÉTAIT LE DÉFAUT — pas le sommeil. L'écran classique, lui,
## ouvre chaque tour par cette séquence (voir Scenes/Battle/combat.gd::executer_tour_complet, points 1 et 2) :
## LES DÉGÂTS PAR TOUR, LES RECHARGES, LE JET QUI LIBÈRE UN ÉTAT, ET LE TOUR PERDU si un état bloque l'action. Le
## plateau sautait les quatre : un personnage endormi ou paralysé jouait normalement, un poison ne mordait
## personne, et rien ne se réveillait jamais. C'est vrai des héros COMME des monstres.
##
## ⚠️⚠️ LES PORTES SONT CELLES DE LA FICHE, PAS DES RÈGLES RECOPIÉES : `traiter_debut_tour`, `tenter_recharges`,
## `tenter_sauvegardes_d_etats` et `est_incapable_d_agir` sont exactement ce que l'autre écran appelle, dans le même
## ordre, et c'est `bloque_action` du catalogue des états qui décide du tour perdu (Sommeil, Paralysie,
## Étourdissement). Une seule règle, deux écrans — et l'état vit dans les données, pas ici.
##
## ⚠️ CHAQUE PHRASE ATTEND SON CLIC, comme les actions d'un monstre : c'est ce qui laisse LIRE ce qui vient
## d'arriver au personnage avant que la main passe.
##
## ⚠️⚠️ ET LA FONCTION RESTE SYNCHRONE POUR UN COMBATTANT SANS AUCUN ÉTAT — le cas ordinaire, et ce qui garde les
## essais du tour synchrones : sans phrase à écrire, aucun `await` n'est atteint, et la main s'ouvre dans la même
## trame.
func _ouvrir_le_tour() -> void:
	# 1. LES DÉGÂTS PAR TOUR, les régénérations et les expirations : ils parlent d'eux-mêmes (la phrase vient de
	#    la fiche, comme dans l'autre écran). ⚠️ On s'arrête si le combattant y succombe — un mort ne joue pas.
	for phrase in unite_active.traiter_debut_tour():
		_dire(phrase)
		await _attendre_le_repos()
	if combat_fini or not is_instance_valid(self):
		return
	if not unite_active.est_vivant():
		_verifier_la_fin()
		_tour_suivant()
		return

	# 1 bis. ⭐⭐⭐⭐⭐ PUIS LE SOL DE LA CASE OÙ IL SE TIENT (23 déc. 2026, ses mots : « à chaque tour : effet qui
	# prend effet au début de chaque tour (dégâts, soins) »). L'effet STATIQUE de la case est d'abord REMIS EN
	# PLACE — c'est ce passage qui rattrape le DÉPLOIEMENT, où personne n'a « marché » sur sa case d'origine —,
	# puis la case fait ce qu'elle a à faire à qui y commence son tour.
	# ⚠️ Les deux peuvent tuer : le garde-fou du point 1 est donc recopié juste après, mot pour mot.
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

	# 2. LES RECHARGES : une capacité qui s'use se regagne au fil des tours — le souffle du dragon ne sort pas deux
	#    tours de suite, et le joueur doit le savoir quand il revient.
	for capacite: FicheCapacite in unite_active.tenter_recharges():
		_dire("%s : %s est de nouveau prêt." % [
			_nom_colore(unite_active), JournalDeCombat.nom_de_capacite(capacite.nom)
		])
		await _attendre_le_repos()

	# 3. LE JET QUI LIBÈRE : le catalogue donne un seuil aux états qui se dissipent au début du tour de leur
	#    victime — c'est ce qui RÉVEILLE un sommeil (« Mental contre 70 » dans le classeur) ou délie une paralysie.
	#    ⚠️ C'est la phrase qui manquait le plus : sans elle, un état ne se terminait jamais.
	for phrase in unite_active.tenter_sauvegardes_d_etats(regles):
		_dire(phrase)
		await _attendre_le_repos()
	if combat_fini or not is_instance_valid(self):
		return

	# 4. LE TOUR PERDU : un état qui bloque l'action fait passer la main, et on le DIT (un tour qui disparaît sans
	#    un mot ferait croire à un jeu bloqué — c'est la leçon du 13 déc., et elle vaut pour un héros endormi).
	if unite_active.est_incapable_d_agir():
		_dire("%s ne peut pas agir : %s." % [_nom_colore(unite_active), unite_active.get_raison_blocage()])
		await _attendre_le_repos()
		if combat_fini or not is_instance_valid(self):
			return
		_tour_suivant()
		return

	# 5. ET ALORS SEULEMENT, LA MAIN S'OUVRE : les boutons pour un héros, l'IA pour une créature.
	_ouvrir_la_main()


## ⭐⭐ LA MAIN DU COMBATTANT ACTIF : tout ce que `_commencer_le_tour` faisait d'un bloc avant le 16 déc. 2026,
## déplacé ici pour que le tour ne s'ouvre qu'APRÈS la séquence des états.
##
## ⭐⭐⭐ ET C'EST ICI, ET NULLE PART AILLEURS, QUE SE TRANCHE QUI JOUE (21 déc. 2026) : la main du joueur pour tout
## ce qu'il COMMANDE (un héros, et un allié invoqué quand la constante le dit — voir
## `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA`), l'IA pour tout le reste. Un allié invoqué mené par l'IA joue donc
## par `_jouer_le_monstre`, qui prend pour cible le camp d'en face : il se bat pour la troupe sans une ligne de plus.
func _ouvrir_la_main() -> void:
	# ⭐⭐⭐⭐⭐ LES RÉSERVES DU TOUR SE REMETTENT À ZÉRO AVANT TOUT LE RESTE (11 janv. 2027) : le héros comme l'IA
	# lisent `actions_restantes` / `minor_actions_restantes` / `mouvement_utilise` dès la première ligne de leur
	# main. Les remettre ici, une seule fois et pour tout le monde, évite qu'un « conseil du tour » ou un bouton
	# regarde encore les restes du tour précédent.
	ActionsDeCombat.reinitialiser_le_tour(unite_active)
	deplacement_depense = 0.0
	deplacement_arme = false
	if _est_commande_par_le_joueur(unite_active):
		_montrer_ce_qu_il_peut_faire()
		label_aide.text = (
			"« Se déplacer » allume les cases bleues, une créature rouge à portée se frappe, "
			+ "et « Fin du tour » passe la main."
		)
	else:
		positions_atteignables = {}
		cibles_possibles = []
		label_aide.text = "La créature joue…"
		# ⚠️⚠️⚠️ NE JAMAIS RETIRER CET APPEL : c'est LUI qui joue le tour du monstre. Sans lui, le jeu gèle pour
		# toujours — « La créature joue… » à l'écran, rien ne se passe, aucun message dans la console, aucun
		# monstre qui agit. C'est arrivé le 14 déc. 2026 : une édition qui ajoutait les boutons du menu a
		# emporté cette ligne avec elle, parce que le texte remplacé la contenait sans la remettre.
		_jouer_le_monstre(unite_active)
	# ⚠️⚠️ LA FENÊTRE DE CHOIX SURVIT À L'OUVERTURE DU TOUR (21 déc. 2026) : c'est ce qui permet de CHANGER D'AVIS tant
	# que rien n'est fait — elle ne se ferme que sur une action ou un pas (voir `_un_allie_a_qui_passer_la_main`).
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()


## ⭐⭐ LES DEUX COULEURS DE LA LISTE D'ORDRE (14 déc. 2026, demande de l'auteur : « surligner le nom du
## personnage/monstre actif en rouge et mettre les morts en sombre/grisé pour les faire ressortir »). Ce sont
## des couleurs d'ÉCRAN, donc elles vivent ici, comme celles des étiquettes — et pas dans les règles.
const COULEUR_DE_L_ACTIF := Color(1.0, 0.35, 0.35)
const COULEUR_D_UN_MORT := Color(0.45, 0.45, 0.45)


## LA LISTE D'ORDRE, AVEC SES COULEURS.
##
## ⭐ Le combattant QUI JOUE est en rouge, les MORTS en gris sombre, et tous les autres restent dans la couleur de
## la ligne — c'est ce qui les fait ressortir les uns des autres sans avoir à lire les noms.
## ⚠️ Les morts RESTENT dans la liste (ils y étaient déjà, marqués d'une dague) : c'est en les gardant qu'on voit
## la bataille avancer, et leur gris dit qu'ils ne joueront plus.
## ⚠️⚠️ ET C'EST ICI QUE VENDRONT LES ÉTATS, quand on les ajoutera : la fonction rend déjà du BBCode, il n'y
## aura qu'à colorer autre chose à la suite du nom.
func _l_ordre_en_rich() -> String:
	var morceaux := PackedStringArray()
	for combattant in ordre:
		if combattant == null:
			continue
		var nom := combattant.nom
		if not combattant.est_vivant():
			morceaux.append(_en_couleur(nom + " †", COULEUR_D_UN_MORT))
		elif combattant == unite_active:
			morceaux.append(_en_couleur(nom, COULEUR_DE_L_ACTIF))
		else:
			morceaux.append(nom)
	return " → ".join(morceaux)


## Un mot coloré, en BBCode. ⚠️ to_html(false) rend « rrggbb », exactement ce que [color=#…] attend.
func _en_couleur(texte: String, couleur: Color) -> String:
	return "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]


func _tour_suivant() -> void:
	index_du_tour += 1
	_commencer_le_tour()


func _on_fin_de_tour() -> void:
	# ⚠️⚠️ ET ON NE PASSE PAS LA MAIN TANT QU'AUCUN TOUR N'EST OUVERT (21 déc. 2026) : dans un mode sans initiative, la
	# main attend que le joueur ait désigné son unité — il n'y a donc rien à terminer. Le bouton est déjà éteint, et ce
	# garde tient la règle même si on l'appelle autrement (un essai, un raccourci ajouté demain).
	# ⚠️ C'est `unite_ouverte` qui répond, et NON la fenêtre de choix : une fois l'unité désignée, la fenêtre reste
	# ouverte pour laisser changer d'avis, et « Fin du tour » doit évidemment marcher à ce moment-là.
	if not unite_ouverte:
		return
	# ⚠️ « FIN DU TOUR » N'APPARTIENT QU'À QUI COMMANDE (21 déc. 2026) : un allié invoqué joué par l'IA n'a pas de
	# bouton, et l'IA rend la main d'elle-même — c'est `_est_commande_par_le_joueur` qui répond, comme pour la main.
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# ⚠️ On ne passe pas la main pendant qu'une image marche : le joueur verrait le combattant suivant jouer
	# avant que le précédent ait fini d'arriver.
	if mouvement_en_cours:
		return
	_tour_suivant()


## ⭐⭐⭐ OUVRIR SON DÉPLACEMENT, ET RIEN D'AUTRE (21 déc. 2026, demande de l'auteur : « mettre le choix de se déplacer
## dans un bouton plutôt que direct par défaut sur un clic »). La zone bleue existe déjà — elle est calculée à
## l'ouverture du tour — mais elle ne se dessine plus et aucun clic ne la suit tant que ce bouton n'a pas été pressé.
## C'est tout ce qu'il fait, et c'est ce qui rend le déplacement EXPLICITE.
##
## ⚠️ UN REFUS S'EXPLIQUE (règle de cet écran depuis le 13 déc. 2026) : sans cases, on le dit au lieu de ne rien faire.
func _on_se_deplacer() -> void:
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if positions_atteignables.is_empty():
		_dire("Il ne reste plus rien à parcourir ce tour-ci.")
		return
	deplacement_arme = true
	carte.queue_redraw()
	label_aide.text = "Cliquez une case bleue : le déplacement reste ouvert, et « Fin du tour » passe la main."


## ⭐⭐⭐ CE QUE DÉPENSER UNE ACTION VEUT DIRE, en un seul endroit : l'action du tour est prise, les boutons du tour
## s'éteignent, et le conseil dit par où sortir. L'attaque, la défense, la cachette et l'équipement passent toutes
## par ici.
##
## ⚠️⚠️⚠️ ELLE NE TOUCHE PAS AU DÉPLACEMENT, ET C'EST UNE DÉCISION DE L'AUTEUR (16 déc. 2026) : « déplacements et
## actions doivent être bien séparés dans le code (on peut agir et se déplacer ensuite, ou encore se déplacer en
## partie, agir et terminer son déplacement) ». Le mouvement et l'action sont donc DEUX RESSOURCES INDÉPENDANTES :
## `action_prise` éteint les boutons, et RIEN D'AUTRE — les cases bleues de `positions_atteignables` restent
## cliquables jusqu'à ce qu'elles soient épuisées, ou que le tour se termine (voir `_on_fin_de_tour`).
##
## ⚠️ LA LIGNE `positions_atteignables = {}` VIVAIT ICI jusqu'au 16 déc. 2026 : une action tirait donc le rideau
## sur le déplacement qui lui restait, et l'ordre « se déplacer en partie, agir, finir de se déplacer » était
## impossible. ⭐ Les DEUX autres endroits qui vident cette liste sont légitimes et n'ont pas bougé : le tour d'un
## MONSTRE (voir `_montrer_ce_qu_il_peut_faire`) et la FIN DU COMBAT (voir `_verifier_la_fin`).
func _depenser_l_action(type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD) -> void:
	# ⭐⭐⭐⭐⭐ LE PAIEMENT PASSE PAR LA RÈGLE UNIQUE (`ActionsDeCombat.payer_l_action`), 11 janv. 2027 : une action
	# standard entame `actions_restantes`, une mineure `minor_actions_restantes`, une action de mouvement consomme le
	# déplacement du tour, et une action GRATUITE (`AUCUNE`) n'entame rien du tout. L'ancien appel sans argument
	# reste une action standard — donc un écran non modifié garde exactement son comportement.
	if unite_active != null:
		var mouvement_disponible := _mouvement_du_tour_disponible()
		ActionsDeCombat.payer_l_action(unite_active, type_action, mouvement_disponible)
		if type_action == GameConstants.TypeAction.MOUVEMENT:
			_consommer_le_deplacement_du_tour()
	# ⭐⭐⭐ L'ACTION FERME LA FENÊTRE DE CHOIX (21 déc. 2026) : c'est le moment où « l'action a commencé », les mots de
	# l'auteur — on ne passe donc plus la main à un autre, et le tour appartient à celle qui vient d'agir.
	# ⚠️ Le tour, lui, RESTE ouvert : c'est ce qui laisse finir son déplacement après avoir agi.
	en_attente_du_choix = false
	cibles_possibles = []
	# ⭐ Le pouvoir choisi s'oublie avec l'action : il a servi, ou il n'a plus rien à faire de ce tour.
	pouvoir_choisi = {}
	# ⚠️ ET LA ROTATION DU MUR AVEC LUI : sans cela, le mur du tour suivant hériterait de l'orientation du
	# précédent, et le joueur verrait un mur penché sans avoir rien demandé.
	rotation_du_mur = 0
	_mettre_les_boutons_a_jour()
	carte.queue_redraw()
	label_aide.text = _texte_d_apres_depense(type_action)


## Ce que le panneau dit à la fin d'une action : le message d'avant quand l'action standard est épuisée, et sinon
## celui qui annonce ce qu'il RESTE (une action mineure, une action standard, ou une action gratuite qui n'a rien
## entamé). ⚠️ Les mots restent ceux de l'écran, la règle n'en dicte aucun.
func _texte_d_apres_depense(type_action: GameConstants.TypeAction) -> String:
	if type_action == GameConstants.TypeAction.AUCUNE:
		return "Action gratuite : rien n'est dépensé, le tour reste ouvert."
	if type_action == GameConstants.TypeAction.MOUVEMENT:
		return "Le déplacement du tour est consommé. « Fin du tour » pour passer la main."
	if unite_active != null and not action_prise:
		var restes := PackedStringArray()
		if unite_active.actions_restantes > 0:
			restes.append("%d action(s) standard" % unite_active.actions_restantes)
		if unite_active.minor_actions_restantes > 0:
			restes.append("%d action(s) mineure(s)" % unite_active.minor_actions_restantes)
		if not restes.is_empty():
			return "Il reste %s. « Fin du tour » pour passer la main." % ", ".join(restes)
	return "Action prise. Vous pouvez encore vous déplacer, ou « Fin du tour » pour passer la main."


## ⭐⭐⭐⭐⭐ LA RÉSERVE DE MOUVEMENT DU TOUR, VUE PAR L'ÉCRAN (11 janv. 2027) : le plateau la tient en demi-cases
## (`deplacement_depense`), et une action de type MOUVEMENT la consomme. Rend vrai tant qu'il reste quelque chose
## à parcourir — un déplacement déjà consommé par une capacité, ou une vitesse nulle, la ferment.
func _mouvement_du_tour_disponible() -> bool:
	if unite_active == null or mouvement_en_cours:
		return false
	if unite_active.mouvement_utilise:
		return false
	var budget := ReglesTactiques.points_de_mouvement(unite_active) * 2.0
	return budget - deplacement_depense > 0.0


## Une action de type MOUVEMENT consomme TOUT le déplacement du tour : la zone bleue se ferme, et le bouton
## « Se déplacer » avec elle. ⚠️ C'est la contrepartie d'un pouvoir qui coûte le mouvement — il ne laisse pas
## marcher une seconde fois.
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


## ⭐⭐⭐ Y A-T-IL ENCORE OÙ ALLER ? (21 déc. 2026, demande de l'auteur : « griser le bouton déplacement quand une unité a
## dépensé toutes ses cases ».)
##
## ⚠️⚠️ LA QUESTION N'EST PAS « LA LISTE EST-ELLE VIDE » : `PlateauTactique.cases_accessibles` rend TOUJOURS la case de
## départ, même avec zéro point de mouvement — c'est écrit dans sa règle (« 0 — on ne bouge pas : seule la position de
## départ est rendue ») —, donc `positions_atteignables.is_empty()` ne se produit jamais dans un tour ordinaire, et le
## bouton restait allumé alors que le héros ne pouvait plus avancer d'une case. C'est ce que l'auteur a vu.
##
## ⭐ LE PRIX FAIT FOI, ET IL EST DÉJÀ LÀ : chaque case atteignable porte son prix en demi-cases (voir
## `PlateauTactique._cout_d_un_pas` : droit 2, diagonale 3), et la case de départ — comme les autres cases d'un corps
## de plusieurs cases — vaut zéro. « Il reste du chemin » veut donc dire : une case à un prix strictement positif.
##
## ⚠️ PENDANT LE PLACEMENT, TOUS LES PRIX SONT À ZÉRO (placer ne coûte rien) : cette porte répond donc non, et le
## bouton reste éteint — ce qui est juste, puisque c'est « Commencer le combat » qui a la parole à ce moment-là.
func _il_reste_du_chemin() -> bool:
	for prix: int in positions_atteignables.values():
		if prix > 0:
			return true
	return false


## ⭐⭐ LES BOUTONS SUIVENT LE TOUR : ils n'agissent que sur l'unité active, donc ils ne sont vivants que pendant
## le tour de qui le JOUEUR commande — un monstre qui joue ne doit pas pouvoir cliquer « Défense » à sa place.
## ⚠️ ET UN ALLIÉ INVOQUÉ COMPTE (21 déc. 2026) quand la constante le lui donne : sans cela, sa main s'ouvrirait
## sans un seul bouton allumé, et le joueur croirait le jeu bloqué.
func _mettre_les_boutons_a_jour() -> void:
	# ⭐⭐⭐ PENDANT LE PLACEMENT, LE PANNEAU N'A QU'UNE CHOSE À DIRE (21 déc. 2026) : « Commencer le combat ». Tout le
	# reste s'éteint TOUT SEUL, par les règles déjà écrites plus bas — aucun tour n'est ouvert (`unite_ouverte` est
	# faux), donc chaque bouton suit sa promesse habituelle. Celui-ci est le seul qui n'ait rien à demander au tour.
	if bouton_commencer != null:
		bouton_commencer.visible = placement_en_cours
		bouton_commencer.disabled = not placement_en_cours

	# ⭐⭐⭐⭐⭐ LA MAIN DU TOUR SE LIT SUR LES RÉSERVES DE L'UNITÉ ACTIVE (11 janv. 2027) : `peut_jouer` dit que
	# c'est le tour du joueur et que rien ne bloque la main (fin du combat, image en route, tour non désigné) ;
	# `peut_agir` ajoute la seule question qui décide des actions STANDARD — en reste-t-il une ? Avec le défaut
	# `actions = 1`, il se comporte exactement comme l'ancien `not action_prise`. Les boutons de pouvoirs, d'objets
	# et d'aptitudes n'utilisent PAS `peut_agir` : leur menu peut contenir une action mineure, gratuite ou de
	# mouvement, qui reste payable même quand l'action standard est épuisée (voir `_entree_est_payable`).
	var peut_jouer := (
		not combat_fini
		and not mouvement_en_cours
		# ⚠️⚠️ ET RIEN NE S'ALLUME TANT QUE LE TOUR N'EST PAS OUVERT (21 déc. 2026) : dans un mode sans initiative, le
		# tour attend que le joueur ait DÉSIGNÉ son unité — et un bouton vivant pendant qu'on demande « qui agit ? » se
		# lirait comme une invitation à agir avec quelqu'un qui n'a pas été désigné.
		and unite_ouverte
		and unite_active != null
		and _est_commande_par_le_joueur(unite_active)
	)
	var peut_agir := peut_jouer and _peut_payer_action(GameConstants.TypeAction.STANDARD)
	# ⭐⭐⭐ LES DEUX PORTES DU TOUR SUIVENT LA MÊME MAIN, MAIS PAS LES MÊMES RÈGLES (21 déc. 2026) :
	#   • « Se déplacer » demande des cases — c'est la seule chose qui puisse manquer au déplacement ;
	#   • « Fin du tour » ne demande QUE d'être le tour du joueur, et surtout PAS que l'action soit libre : après une
	#     action, c'est justement lui la sortie (voir `_depenser_l_action`). ⚠️⚠️ C'est ce bouton-là que l'auteur
	#     demande de GRISER « quand c'est le tour d'un adversaire » : il ne se grise donc jamais pour une autre raison.
	var peut_passer := peut_jouer
	if bouton_fin_de_tour != null:
		bouton_fin_de_tour.disabled = not peut_passer
	if bouton_se_deplacer != null:
		# ⚠️⚠️ ÇA N'EST PAS `positions_atteignables.is_empty()` : cette liste porte TOUJOURS la case de départ (voir
		# `_il_reste_du_chemin`), donc un héros qui a tout dépensé gardait un bouton allumé et cliquable — une promesse
		# en l'air, le défaut que cet écran ne pardonne pas.
		bouton_se_deplacer.disabled = not peut_passer or not _il_reste_du_chemin()
	# ⭐⭐ LE BOUTON D'ATTAQUE S'ÉTEINT COMME LES AUTRES (15 déc. 2026) : il suit exactement la même règle que la
	# défense et la cachette — allumé tant que l'unité peut agir, éteint dès que l'action est prise.
	if bouton_attaquer != null:
		# ⭐⭐⭐ ET DEUX BOUCLIERS L'ÉTEIGNENT (16 déc. 2026, règle du classeur : « en d100 on est capable
		# normalement d'équiper deux boucliers (un dans chaque main) [...] en contrepartie l'attaque de base devient
		# indisponible (bouton grisé) »). ⚠️ La question vit sur la fiche (`porte_deux_boucliers`) : le plateau
		# l'appelle comme l'écran classique, il ne recompte pas ce que les mains portent.
		bouton_attaquer.disabled = not peut_agir \
			or (unite_active != null and unite_active.porte_deux_boucliers())
	if bouton_defense != null:
		bouton_defense.disabled = not peut_agir
	if bouton_cacher != null:
		bouton_cacher.disabled = not peut_agir
	# ⚠️ Le bouton des pouvoirs s'éteint AUSSI quand l'unité n'a rien de lançable : un bouton qui n'ouvrirait
	# qu'un menu vide serait une promesse en l'air.
	# ⚠️⭐ IL NE COMPTE PLUS QUE LES CAPACITÉS (16 déc. 2026) : depuis que les objets ont leur propre bouton, un
	# héros qui ne porte qu'un parchemin voyait « Pouvoirs » allumé pour un menu VIDE — le défaut même que cette
	# ligne combat. Les objets se comptent là où ils se cliquent.
	if bouton_pouvoirs != null:
		bouton_pouvoirs.disabled = (
			not peut_jouer or not _a_une_entree_utilisable(unite_active, ActionsDeCombat.CAPACITE)
		)
	# ⚠️⚠️ ET LE BOUTON DES OBJETS, QUI AVAIT ÉTÉ OUBLIÉ ICI (16 déc. 2026) : il restait ILLUMINÉ après une action,
	# sous les yeux de l'auteur. ⭐ C'est le défaut que cette fonction ne pardonne pas — un bouton oublié ici ne se
	# voit pas dans le code, il se voit à l'écran. Il suit la même promesse que les pouvoirs : pas d'objet
	# utilisable, pas de bouton allumé.
	if bouton_objet != null:
		bouton_objet.disabled = (
			not peut_jouer or not _a_une_entree_utilisable(unite_active, ActionsDeCombat.OBJET)
		)
	# ⭐⭐⭐ ET LE BOUTON DES ÉQUIPEMENTS : il suit la même règle que la défense et la cachette — allumé tant que
	# l'unité peut agir, éteint dès que l'action est prise. ⚠️ AUCUNE condition de ressource, contrairement aux
	# pouvoirs et aux objets : tout le monde porte du matériel, et la seule chose qui puisse manquer serait un sac
	# vide — auquel cas la fiche s'ouvre quand même et montre le sac vide, ce qui n'est pas une promesse en l'air.
	if bouton_equiper != null:
		bouton_equiper.disabled = not peut_agir
	# ⭐⭐⭐ ET LE BOUTON DES COMPÉTENCES & APTITUDES (18 déc. 2026) : il suit EXACTEMENT la promesse des autres — allumé
	# tant que l'unité peut agir, et seulement s'il y a quelque chose dedans. ⚠️ Il ne se compte PAS comme les pouvoirs :
	# ses entrées existent même quand elles ne portent aucune capacité (se cacher), donc il interroge la même porte que
	# son menu (`ActionsDeCombat.aptitudes_possibles`) au lieu du filtre par type — qui, lui, écarte justement les
	# actions sans pouvoir.
	if bouton_aptitudes != null:
		bouton_aptitudes.disabled = not peut_jouer or not _a_une_aptitude_utilisable(unite_active)


## ⭐⭐⭐ LA POSTURE DÉFENSIVE PAR LA COUCHE PARTAGÉE (ActionsDeCombat) : on ne calcule rien ici, on pose l'état
## et on raconte les phrases que la fiche a rendues. Les règles liront cet état à leur tour.
func _on_defense() -> void:
	# ⭐ LA DÉFENSE EST L'UN DES TROIS BOUTONS D'UN ALLIÉ INVOQUÉ (21 déc. 2026, avec l'attaque et le pouvoir).
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if not _peut_payer_action(GameConstants.TypeAction.STANDARD):
		_dire("%s n'a plus d'action standard ce tour-ci." % _nom_colore(unite_active))
		return
	for phrase in ActionsDeCombat.poser_la_defense(unite_active):
		_dire(phrase)
	_depenser_l_action(GameConstants.TypeAction.STANDARD)


## ⭐⭐⭐ SE CACHER PAR LA COUCHE PARTAGÉE : le jet se fait contre le meilleur des adversaires POSÉS SUR LE
## PLATEAU — voilà la seule chose que l'écran ajoute à la règle, et c'est du ciblage, donc sa place est ici.
func _on_cacher(type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD) -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if not _peut_payer_action(type_action):
		_dire(
			"%s n'a plus d'%s ce tour-ci."
			% [_nom_colore(unite_active), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
		)
		return
	if Discretion.est_cache(unite_active):
		_dire("%s est déjà dans l'ombre." % _nom_colore(unite_active))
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
	# ⭐ UN TOUR NEUF PART SANS POUVOIR CHOISI : c'est le héros qui commence son tour, pas la fin du précédent.
	pouvoir_choisi = {}
	var points := ReglesTactiques.points_de_mouvement(unite_active)
	positions_atteignables = plateau.cases_accessibles(
		plateau.origine_de(unite_active), points, [] as Array[Vector2i], unite_active
	)
	cibles_possibles = _cibles_a_portee(unite_active)


## ⭐⭐⭐⭐⭐ QUI CETTE CRÉATURE PEUT-ELLE FRAPPER — la SEULE décision de « cible valide » du plateau, et c'est pour ça
## qu'elle est ici : le rouge du survol, la liste des cibles du tour, le clic du joueur ET l'IA la lisent tous, donc une
## règle écrite ici vaut partout du même coup (les pouvoirs ont la leur : `_cibles_a_portee_par_le_pouvoir`).
##
## ⭐⭐⭐ ELLE PORTE LES DEUX BOUTS DE L'INTERVALLE (24 déc. 2026, règle du mode STRATÉGIQUE : la portée minimale d'une
## arme). ⚠️⚠️ LE MINIMUM COMPTE AUTANT QUE LE MAXIMUM, et il se lit par la même porte que lui : un arc qui frappe
## jusqu'à trois cases mais PAS au contact ne doit donc voir personne à une case — ni en rouge sous la souris, ni dans
## la liste de l'IA, qui viendrait sinon coller un archer à sa cible pour ne plus rien pouvoir lui faire du tout.
## ⚠️ ET ÇA NE CHANGE RIEN POUR PERSONNE AUJOURD'HUI : `range_squares_min` vaut 0 partout (0 = muet = contact permis),
## donc cette seconde condition est vraie pour toutes les armes du projet (voir ReglesStrategiques).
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

## ⭐⭐⭐ LA PORTÉE D'UN POUVOIR, EN CASES — la seule conversion de cet écran, et elle est LUE, jamais inventée :
##   • `range_squares` (la portée chiffrée du projet) parle quand elle est écrite — « 0 » veut dire « je ne dis
##     rien », la convention de tout le projet ;
##   • sinon c'est la BANDE (`portee`) qui parle, et elle se lit en cases : l'énuméré du projet le dit lui-même
##     (« CLOSE = 1, MEDIUM = 2, LONG = 3 », et « portée >= » pour chacune) ;
##   • et jamais moins d'une case : un pouvoir de contact atteint ce qui le touche.
## ⚠️ Aujourd'hui AUCUNE capacité du projet n'écrit `range_squares` : tout le monde passe donc par la bande, et
## c'est exactement ce que le jeu faisait déjà. Le jour où l'auteur la chiffre, c'est elle qui commande.
## ⭐⭐⭐ LA PORTÉE DU POUVOIR QU'ON A CHOISI, OBJET COMPRIS (16 déc. 2026, demande de l'auteur : « prendre en
## compte le range également dans les items pour la distance d'attaque »). C'est l'OBJET qu'on jette, donc c'est LUI
## qui porte la distance — et `FicheItem.portee` est écrit exactement pour ça : « l'allonge d'une arme, la distance
## d'un objet qu'on jette ».
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE LA QUESTION SE POSE À PLUSIEURS ENDROITS — l'aperçu, la pose, la liste des cibles, les
## phrases du journal — et qu'un pouvoir servi par un objet doit être jugé PARTOUT à la même distance. Un seul
## endroit décide donc de ce qu'est « la portée en cours », et les autres la lui demandent.
##
## ⚠️ LA RÈGLE DU ZÉRO S'APPLIQUE : un objet dont la portée vaut 1 (le défaut, « mêlée ») ne dit rien de plus que
## la capacité elle-même — c'est la capacité qui parle alors, comme avant. Seule une portée d'objet SUPÉRIEURE à 1
## l'emporte, parce qu'elle seule affirme quelque chose.
func _portee_du_pouvoir_choisi() -> int:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null:
		return 1
	var objet: FicheItem = pouvoir_choisi.get("objet", null)
	if objet != null:
		# ⚠️⚠️ LES CASES D'ABORD, LA BANDE À DÉFAUT — même règle que `_portee_de`, et pour la même raison : c'est le
		# champ `range_squares` qui est écrit « en cases », la bande `portee` appartenant au combat classique.
		var en_cases := objet.range_squares if objet.range_squares > 0 else objet.portee
		# ⚠️ La règle du zéro tient : un objet à 1 (le défaut, « mêlée ») ne dit rien de plus que la capacité.
		if en_cases > 1:
			return en_cases
	return _portee_d_un_pouvoir(cap)


func _portee_d_un_pouvoir(cap: FicheCapacite) -> int:
	if cap == null:
		return 1
	# ⭐⭐⭐ UNE ZONE SE LANCE À LA PORTÉE QU'ELLE DÉCLARE, ET 0 VEUT DIRE « SUR LE LANCEUR » (16 déc. 2026, retour
	# de l'auteur : « même avec une portée de 0 le pouvoir me permet de sélectionner une zone dans la portée de
	# l'arme portée »). Sa propre fiche de capacité le dit noir sur blanc : « la portée de lancement est
	# range_squares […] et 0 de portée veut dire la zone se pose SUR LE LANCEUR ». Or le repli sur la bande `portee`
	# transformait ce 0 en 1 — et la zone se posait donc une case plus loin que ce qu'il avait écrit.
	# ⚠️⚠️ ÇA NE CONCERNE QUE LES FORMES : une attaque (SINGLE) garde sa bande de portée, et donc l'allonge de l'arme
	# tenue, exactement comme avant — c'est la règle de l'écran, et elle n'a pas bougé. Et les pouvoirs de zone qui
	# DÉCLARENT une portée ne changent pas non plus : ils passaient déjà par la première ligne.
	# ⚠️ Le jour où ça compte : au 16 déc. 2026, le catalogue ne contient QU'UN pouvoir de zone sur 201 fiches, et
	# c'est celui-là (mesuré, pas supposé) — le changement n'a donc rien d'autre à casser.
	if cap.forme_de_zone != GameConstants.FormeDeZone.SINGLE:
		return maxi(0, cap.range_squares)
	if cap.range_squares > 0:
		return cap.range_squares
	return maxi(1, int(cap.portee))


## ⭐⭐⭐ À QUELLE DISTANCE SE VISE UNE ZONE — et ce n'est PAS toujours ce que la fiche déclare (16 déc. 2026).
##
## ⚠️⚠️ UNE FORME DIRECTIONNELLE (cône, ligne, blast) PART DU LANCEUR : sa case visée ne donne que la DIRECTION, et
## sa longueur vient de `taille_de_zone` — la règle des formes le dit noir sur blanc (« seuls single, burst, wall et
## explosion s'en servent », voir ReglesTactiques.cases_d_une_forme). Lire `range_squares` pour elles était donc
## doublement faux, et le cas de l'auteur le montre : Thunder halbert déclare « Range Squares 0, Forme De Zone Cone,
## Taille De Zone 7 » — la visée se réduisait donc à SA PROPRE CASE, où aucune direction n'existe. Le pouvoir était
## inutilisable, par l'IA comme par le joueur.
## ⭐ On laisse donc deux cases de visée aux formes directionnelles : de quoi donner les HUIT directions.
## ⚠️ Le MUR n'est pas dans le lot : il se POSE à distance (c'est `range_squares` qui le place) et il est le seul à
## écouter une direction imposée — sa rotation.
func _portee_de_visee_d_une_zone(cap: FicheCapacite) -> int:
	var portee := _portee_d_un_pouvoir(cap)
	if cap == null or not _le_pouvoir_vise_une_zone(cap):
		return portee
	# ⚠️ LES TROIS FORMES DIRECTIONNELLES VIVENT MAINTENANT DANS LA RÈGLE (17 déc. 2026, voir
	# `ReglesTactiques.est_directionnelle`) : la même liste servait ici et manquait à la zone de menace.
	return maxi(2, portee) if ReglesTactiques.est_directionnelle(cap.forme_de_zone) else portee


## ⭐⭐⭐ QUI CE POUVOIR PEUT PRENDRE : c'est le CIBLAGE de la capacité, et c'est ici — et nulle part ailleurs —
## que l'écran lui donne un sens sur une grille : les deux camps du plateau.
## ⚠️ ALL et ANY prennent tout ce qui vit : c'est ce que le projet en dit (« ALL = tout le monde », voir
## ApplicationEffets.get_cibles), et l'écran ne s'invente pas une autre règle.
func _le_pouvoir_peut_viser(cap: FicheCapacite, lanceur: FicheEntite, vise: FicheEntite) -> bool:
	if cap == null or lanceur == null or vise == null:
		return false
	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : un pouvoir dont le `targettype` vise un type précis
	# ne peut désigner que les créatures de ce type — c'est la même porte que le ciblage du couloir et du camp.
	if not cap.accepte_l_entite(vise):
		return false
	var meme_camp := plateau.camp_de(vise) == plateau.camp_de(lanceur)
	# ⭐⭐⭐ CE QUE LE PLATEAU PEUT PRENDRE SE LIT SUR `cible_plateau` (15 déc. 2026, décision de l'auteur), ET
	# SURTOUT PAS SUR `cible` : le classeur visait un GROUPE, le plateau prend des créatures CASE PAR CASE. La
	# boule de feu est le cas d'école — un groupe de monstres d'un côté, tout le monde dans le cercle de l'autre —
	# et l'auteur ne veut pas que les deux puissent se marcher dessus : les deux champs vivent donc côte à côte.
	match cap.cible_plateau:
		GameConstants.Target.ENEMY, GameConstants.Target.ENEMY_GROUP, GameConstants.Target.ALL_ENEMY:
			return not meme_camp
		GameConstants.Target.ALLY, GameConstants.Target.ALL_ALLY:
			return meme_camp
		GameConstants.Target.SELF:
			return vise == lanceur
		_:
			return true


## Les créatures que le pouvoir choisi peut prendre MAINTENANT : celles que son ciblage accepte et qui sont à sa
## portée. ⚠️ Celui qui se prend LUI-MÊME ne franchit aucune distance : c'est le seul cas où le contact ne
## compte pas, et sans cette exception un sort de soin sur soi serait toujours hors de portée.
func _cibles_du_pouvoir(cap: FicheCapacite) -> Array[FicheEntite]:
	var cibles: Array[FicheEntite] = []
	if cap == null or unite_active == null:
		return cibles
	var portee := _portee_d_un_pouvoir(cap)
	# ⭐⭐⭐ LE MORT SE LAISSE VISER QUAND SA CAPACITÉ LE DIT (16 déc. 2026, demande de l'auteur : « les sorts
	# permettant de cibler un mort ne fonctionnent pas »). ⚠️⚠️ LA QUESTION EST DE LA COUCHE, PAS DE L'ÉCRAN :
	# `LancementsDeCamp.peut_viser_un_mort` lit le drapeau `cible_les_morts` de la fiche (le P_DEAD du classeur), et
	# c'est LUI que les deux systèmes interrogent déjà pour accepter un cadavre. Le plateau, lui, écartait TOUT mort
	# sans rien demander à personne — une résurrection, une parole sur un corps, un rappel des morts n'avaient donc
	# aucune cible possible, même avec un cadavre sous la souris (voir `_laisser_le_corps`).
	# ⭐ ET LE CORPS EST TOUJOURS SUR SA CASE : c'est ce qui rend la chose cliquable du tout.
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


## Ce que l'unité active a de LANÇABLE : un sort, une capacité, un objet qui en porte un. ⚠️ On ne juge ici que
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


## ⭐⭐ Y A-T-IL QUELQUE CHOSE D'UTILISABLE DE CE TYPE ? C'est la question que pose un BOUTON avant de s'allumer
## (voir `_mettre_les_boutons_a_jour`), et elle est plus étroite que `_a_un_pouvoir` : celle-là compte les sorts
## ET les objets, parce qu'elle répond au CONSEIL du tour (« il vous reste quelque chose à faire »), tandis que
## chaque bouton ne compte que ce que SON menu montrerait. ⚠️ Sans cette distinction, « Pouvoirs » s'allumait pour
## un héros qui n'avait qu'un parchemin, et ouvrait un menu vide.
##
## ⚠️ ON NE JUGE QUE CE QUE LA COUCHE DIT (`utilisable`) : l'écran ne calcule aucun coût ni aucune réserve, il ne
## fait que proposer — c'est le même contrat que partout ailleurs dans ce fichier.
func _a_une_entree_utilisable(acteur: FicheEntite, type_voulu: String) -> bool:
	for entree in _les_entrees_du_type(ActionsDeCombat.actions_possibles(acteur), type_voulu):
		if _entree_est_payable(acteur, entree):
			return true
	return false


## ⭐⭐⭐⭐⭐ UNE ENTRÉE D'ACTION EST-ELLE PAYABLE MAINTENANT ? (11 janv. 2027) Elle demande DEUX choses, et il en
## faut deux : la capacité doit être lançable (`utilisable`, comme avant — réserves, emplacements, usages), ET son
## type d'action doit encore avoir de la place dans les réserves du tour (standard, mineure, mouvement ou gratuite).
## C'est ce que les boutons de menus et les entrées grisées consultent, pour qu'un pouvoir mineur reste proposé quand
## l'action standard est prise, et qu'un pouvoir standard s'éteigne quand sa réserve est vide.
func _entree_est_payable(acteur: FicheEntite, entree: Dictionary) -> bool:
	if not bool(entree.get("utilisable", true)):
		return false
	return ActionsDeCombat.peut_payer_l_action(
		acteur, ActionsDeCombat.type_action_de_l_entree(entree), _mouvement_du_tour_disponible()
	)


## ⭐⭐⭐ LA MÊME QUESTION POUR LES COMPÉTENCES & APTITUDES (18 déc. 2026), et elle ne peut PAS emprunter la fonction
## ci-dessus : `_les_entrees_du_type` écarte les entrées sans pouvoir — c'est ce qui la rend juste pour les sorts et
## les objets —, alors que « se cacher » EST une action sans pouvoir. La question se pose donc à la porte du menu
## lui-même, pour que le bouton et sa liste ne puissent pas se contredire.
func _a_une_aptitude_utilisable(acteur: FicheEntite) -> bool:
	for entree in ActionsDeCombat.aptitudes_possibles(acteur):
		if _entree_est_payable(acteur, entree):
			return true
	return false


## ⭐⭐ CE QU'ON LIT DANS LA LISTE : le nom, et la provenance quand c'est un OBJET — un parchemin qui porte une
## boule de feu se lit mieux avec le nom du parchemin.
## ⚠️ AUCUN CHIFFRE DE COÛT N'EST RECOPIÉ ICI : l'écran ne refait pas les règles, et le jour où l'auteur écrit
## ses coûts, c'est la fiche qui parle.
func _libelle_du_pouvoir(action: Dictionary) -> String:
	var cap: FicheCapacite = action["capacite"]
	var texte: String = cap.nom if cap != null else "Pouvoir sans nom"
	# ⭐⭐⭐ LE COÛT, COMME L'ÉCRAN CLASSIQUE (16 déc. 2026, demande de l'auteur : « la liste de sélection des sorts
	# ne donne pas les coûts ou usages restants comme en classique »).
	#
	# ⚠️⚠️ C'EST LA MÊME PORTE QUI RÉPOND, ET C'EST TOUT L'INTÉRÊT : `FicheEntite.get_cout_texte` est la règle
	# partagée du projet — elle écrit « 5 TP », « slot n2 », « à volonté », « 1/jour », « recharge 15 % », et
	# « hors règles » pour une capacité qui n'en suit aucune. L'écran classique l'appelle pour habiller ses boutons
	# (« Nom (coût) », voir combat.gd::_remplir_liste_sorts) ; le plateau habille donc ses entrées du même mot,
	# sans recopier une seule de ces phrases.
	# ⚠️ Sans unité active, il n'y a personne pour payer : on n'invente pas un coût (l'écran ne s'ouvre de toute
	# façon que pour l'unité active).
	if cap != null and unite_active != null:
		var cout := unite_active.get_cout_texte(cap)
		if not cout.is_empty():
			texte = "%s (%s)" % [texte, cout]
	var objet: FicheItem = action["objet"]
	if objet != null:
		texte = "%s (%s)" % [texte, objet.nom]
	if not bool(action["utilisable"]):
		texte += " — indisponible"
	return texte


## ⭐⭐ CE QU'ON LIT EN PASSANT LA SOURIS SUR UNE ENTRÉE : la description de la capacité, puis ce qu'il RESTE de
## sa réserve — « 12/15 TP », « 1 slot n1 restant(s) », « 1/2 ce combat ». C'est exactement l'infobulle de l'écran
## classique (voir combat.gd::_remplir_liste_sorts), lue sur la même porte (`get_reserve_texte`) : la question
## « combien il m'en reste » a la même réponse des deux côtés.
##
## ⚠️ POURQUOI LÀ ET PAS DANS LE TEXTE DE L'ENTRÉE : c'est le partage de l'écran d'origine — le COÛT dans le libellé
## (on le compare d'un coup d'œil entre deux sorts), la RÉSERVE au survol (elle change à chaque lancement). Un
## libellé qui porterait les deux deviendrait illisible sur un menu de dix entrées.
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


## ⭐⭐ LA LISTE SE REMPLIT À CHAQUE OUVERTURE, jamais à la construction : c'est ce qui garantit qu'elle dit la
## vérité du tour en cours. Rend les entrées proposées, dans l'ordre du menu — c'est ce que le test lit, sans
## ouvrir la moindre fenêtre.
##
## ⭐⭐⭐ ELLE SERT MAINTENANT DEUX BOUTONS (demande de l'auteur, 16 déc. 2026 : « objet, equiper, fuir à ajouter
## côté tactique », puis « un bouton Objet à part ») : les CAPACITÉS d'un côté, les OBJETS utilisables de
## l'autre. C'est exactement le partage que l'écran de combat d'origine propose depuis toujours avec ses deux
## boutons Magie et Objet — et c'est ce que veut dire « harmoniser les options » : les deux écrans offrent les
## MÊMES actions, pas seulement les mêmes mots.
## ⭐ LE PARTAGE EST LA SEULE CHOSE QUE L'ÉCRAN AJOUTE : il ne juge rien, il ne calcule aucun coût, il lit
## `actions_possibles` et garde le type demandé. Les objets ne sont donc PLUS listés sous « Pouvoirs » — sinon
## le même parchemin apparaîtrait aux deux endroits, et l'auteur verrait deux fois la même action.
## ⚠️ `type_voulu` vient EN FIN de signature et porte une valeur par défaut : c'est ce qui garde valable l'appel
## d'avant (`_remplir_le_menu_des_pouvoirs()`, un menu de pouvoirs comme autrefois).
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


## ⭐⭐⭐ LE MENU DES COMPÉTENCES & APTITUDES (18 déc. 2026) : la même fenêtre, une autre famille. ⚠️ ELLE PASSE PAR
## `ActionsDeCombat.aptitudes_possibles` — la porte que l'écran classique interroge aussi —, donc les deux écrans ne
## se poseront jamais deux fois la question « qu'y a-t-il dans ce menu ».
func _remplir_le_menu_des_aptitudes() -> Array:
	if unite_active == null:
		entrees_du_menu.clear()
		if menu_pouvoirs != null:
			menu_pouvoirs.clear()
		return entrees_du_menu
	return _poser_dans_le_menu(ActionsDeCombat.aptitudes_possibles(unite_active))


## ⭐⭐ CE QUE LA FENÊTRE AFFICHE, ÉCRIT UNE SEULE FOIS POUR SES TROIS BOUTONS : les entrées reçues, dans l'ordre, avec
## leur libellé, ce qu'il reste en infobulle, et l'état que la RÈGLE leur a donné (`utilisable`). L'écran ne juge
## rien lui-même — c'est ce qui lui permet de servir aussi bien un sort, un parchemin qu'un « se cacher ».
func _poser_dans_le_menu(actions: Array) -> Array:
	entrees_du_menu.clear()
	if menu_pouvoirs != null:
		menu_pouvoirs.clear()
	for action in actions:
		var index := entrees_du_menu.size()
		if menu_pouvoirs != null:
			menu_pouvoirs.add_item(_libelle_du_pouvoir(action), index)
			# ⭐⭐⭐ L'ICÔNE DE L'ENTRÉE, QUAND LA FICHE EN PORTE UNE (demande de l'auteur, 18 déc. 2026 : « si on veut
			# attribuer une icône dans les sous-menus on ajoute un champ icon dans la ficheCapacite exactement comme
			# pour la ficheItem »). ⚠️ L'écran ne décide rien : il lit le champ et le pose s'il existe — vide (le cas
			# de TOUT le catalogue aujourd'hui, « Se cacher » compris), l'entrée reste un mot, comme les sorts.
			var icone: Texture2D = ActionsDeCombat.icone_de(action)
			if icone != null:
				menu_pouvoirs.set_item_icon(index, icone)
			# ⭐⭐⭐ UNE ENTRÉE DONT L'ACTION N'EST PLUS PAYABLE EST GRISÉE, comme une entrée non lançable (11 janv. 2027) :
			# un pouvoir mineur reste donc cliquable après une action standard, et un pouvoir standard s'éteint avec sa
			# réserve. Le menu montre ainsi exactement ce que le tour permet encore.
			menu_pouvoirs.set_item_disabled(
				index, unite_active == null or not _entree_est_payable(unite_active, action)
			)
			# ⚠️ L'INFOBULLE PORTE CE QU'IL RESTE (voir `_infobulle_du_pouvoir`) : c'est le second mot de l'écran
			# classique, et sans lui le joueur ne sait pas s'il lui reste un lancer ou dix.
			menu_pouvoirs.set_item_tooltip(index, _infobulle_du_pouvoir(action))
		entrees_du_menu.append(action)
	return entrees_du_menu


## ⭐⭐⭐ LE PARTAGE LUI-MÊME, SÉPARÉ DE L'ÉCRAN POUR POUVOIR ÊTRE ÉPROUVÉ (16 déc. 2026). On lui donne ce que la
## règle propose et le type voulu ; il rend ce que le menu doit lister.
##
## ⚠️⚠️ POURQUOI CETTE FONCTION EXISTE, alors que la boucle d'au-dessus pourrait filtrer sur place : un essai qui
## n'interroge que `_remplir_le_menu_des_pouvoirs` ne juge que ce que l'unité active PORTE ce jour-là — et dans la
## partie que les essais montent, elle ne porte RIEN. Les deux listes étaient donc vides, tout se vérifiait sur du
## vide, et l'essai restait VERT même le filtre arraché : constaté le 16 déc. 2026, en retirant le filtre exprès.
## Ici, l'essai monte ses propres entrées et éprouve le partage lui-même — ⭐ c'est la règle du projet : un essai
## monte ses objets, il ne lit pas ceux du catalogue de l'auteur.
##
## ⚠️ Une entrée sans pouvoir (`capacite` nulle) est ÉCARTÉE : ce sont les actions de base (ATTAQUE, DEFENSE,
## CACHETTE), que la règle propose à tout le monde mais qui n'ont rien à lancer — le menu ne les a jamais listées.
func _les_entrees_du_type(actions: Array, type_voulu: String) -> Array:
	# ⚠️⚠️ UN POUVOIR PORTÉ PAR UN OBJET ÉQUIPÉ REMONTE PAR DEUX CHEMINS (voir ActionsDeCombat.actions_possibles) :
	# la créature le PROPOSE comme capacité, et son objet le propose comme utilisation — deux actions distinctes
	# pour le même pouvoir. Sous « Pouvoirs », il ferait donc doublon avec le menu des objets, ce que l'auteur a
	# vu (« les objets utilisables apparaissent dans la liste des pouvoirs et des objets » — son bâton WoodCane,
	# qui soigne par un pouvoir ET s'utilise comme objet).
	# ⭐ On ne garde donc, sous CAPACITÉ, que les pouvoirs qu'AUCUN objet ne sert : l'objet reste proposé par son
	# propre menu, et rien n'est perdu. La comparaison se fait sur le NOM : dans les données de l'auteur (venues du
	# classeur), un pouvoir qui porte le nom d'un objet EST ce pouvoir-là.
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


## ⭐⭐ « ATTAQUER » EST UN CHOIX, PAS UN ACCIDENT (14 déc. 2026, demande de l'auteur).
##
## Le bouton n'a RIEN à recalculer : la liste des créatures à portée de l'arme est déjà remplie à chaque début de
## tour (voir _cibles_a_portee, appelée quand le tour commence), et c'est cette même liste qui allume déjà le
## rouge sur les cibles dans le dessin (voir _dessiner_la_carte). Il ne fait donc qu'ARMER le coup — et le clic
## qui suit porte. C'est aussi ce qui rend la surbrillance visible pour l'attaque de base, qui n'en avait aucune
## puisqu'elle ne passait par aucune liste.
## ⭐⭐⭐ LA TOUCHE R FAIT PIVOTER LE MUR D'UN HUITIÈME DE TOUR (15 déc. 2026, demande de l'auteur ; passée du clic
## droit à la touche R le 16 déc. 2026, quand le clic droit est devenu l'ANNULATION de la sélection : voir
## _annuler_la_selection). Le mur est la SEULE forme dont l'orientation ne découle pas de la souris — c'est donc la
## seule qui a besoin d'une commande pour tourner, et « R » pour « rotate » est libre : aucune touche n'était
## écoutée dans cet écran avant ce jour, et la molette, elle, reste au défilement.
##
## ⚠️ RIEN NE SE PASSE SI CE N'EST PAS UN MUR QU'ON POSE : la rotation ne veut dire quelque chose que pour la seule
## forme qu'on POSE et dont l'orientation ne découle pas de la souris — le mur. Ailleurs, la touche R reste muette,
## ce qui est exactement ce qu'on veut d'une commande qui n'annonce rien à l'écran.
func _faire_pivoter_le_mur() -> void:
	if unite_active == null or pouvoir_choisi.is_empty():
		return
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or cap.forme_de_zone != GameConstants.FormeDeZone.WALL:
		return
	rotation_du_mur = (rotation_du_mur + 1) % ReglesTactiques.PAS_DES_HUIT_DIRECTIONS.size()
	# ⭐ AU HUITIÈME CLIC IL REVIENT À ZÉRO, donc à la direction du clic : sans ce retour, on ne pourrait plus
	# jamais lui rendre son orientation d'origine, et le bouton droit deviendrait un piège à sens unique.
	if rotation_du_mur == 0:
		_dire("Le mur reprend la direction du clic.")
	else:
		_dire("Le mur pivote : %d sur 8." % rotation_du_mur)
	carte.queue_redraw()


## ⭐⭐⭐ LE CLIC DROIT ANNULE LA SÉLECTION (16 déc. 2026, demande de l'auteur : « un clic droit annule la dernière
## sélection » — cliquer un pouvoir et se raviser, par exemple pour finalement déplacer le personnage). Un clic droit
## défait donc le dernier choix : le POUVOIR choisi, ou le COUP armé par « Attaquer ».
##
## ⚠️⚠️ RIEN À ANNULER, RIEN À DIRE : quand aucune sélection n'est active (ni pouvoir choisi, ni attaque armée), un
## clic droit reste MUET. Un message d'annulation là où il n'y avait rien à effacer ferait croire au joueur qu'il
## vient de perdre quelque chose — le projet refuse le message trompeur autant que le silence.
##
## ⭐ ELLE REVIENT À L'ÉTAT « RIEN DE CHOISI » : les cibles proposées redeviennent celles de l'ARME, la rotation du
## mur s'oublie, et le conseil dit par où continuer. C'est le pendant exact des fonctions qui, déjà, remettent ces
## champs à zéro (voir _on_attaquer, _choisir_un_pouvoir, _depenser_l_action).
func _annuler_la_selection() -> void:
	# ⚠️⚠️ ELLE NE VAUT QUE PENDANT LE TOUR D'UN HÉROS, ET C'EST ICI QUE LA GARDE MANQUE : la branche du clic
	# droit est posée AVANT la garde de tour de _unhandled_input — elle DOIT l'être, sinon la touche R serait
	# rejetée avec tout ce qui n'est pas une souris. Sans cette garde-ci, un clic droit pendant le tour d'un
	# monstre effacerait un `attaque_armee` résiduel et repeindrait les cibles de LA CRÉATURE ACTIVE (voir
	# cibles_possibles), pendant qu'elle joue.
	# ⭐ ET UN ALLIÉ INVOQUÉ QUE LE JOUEUR COMMANDE AUSSI (21 déc. 2026) : il doit pouvoir ANNULER son choix, comme un
	# héros — sans quoi un clic de travers lui ferait perdre son tour.
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# ⚠️⚠️ RIEN À ANNULER, RIEN À DIRE (voir la note du haut) : sans ce garde, un clic droit au repos effacerait
	# l'état d'un pouvoir qu'on n'avait pas choisi et repeindrait les cibles pour rien.
	if pouvoir_choisi.is_empty() and not attaque_armee:
		return
	pouvoir_choisi = {}
	attaque_armee = false
	rotation_du_mur = 0
	cibles_possibles = _cibles_a_portee(unite_active)
	carte.queue_redraw()
	label_aide.text = _le_conseil_du_tour()


## ⭐⭐⭐ LE CONSEIL DU TOUR, DIT D'APRÈS CE QUI RESTE VRAIMENT À FAIRE (16 déc. 2026, signalé par un agent et
## corrigé : le message d'annulation parlait d'avancer ou de frapper même quand le héros n'avait plus ni l'un ni
## l'autre).
##
## ⚠️⚠️ UN CONSEIL FAUX EST PIRE QUE PAS DE CONSEIL : il envoie le joueur cliquer là où rien ne se passera. Le projet
## refuse le message trompeur autant que le silence — c'est écrit juste au-dessus —, et un même texte pour quatre
## situations finissait par mentir dans trois d'entre elles.
##
## ⚠️ ELLE LIT CE QUE L'ÉCRAN SAIT DÉJÀ : `positions_atteignables` (la liste que le plateau a calculée, celle que le
## dessin lit pour le bleu) et `cibles_possibles` (le rouge). Elle ne recalcule RIEN — sinon elle pourrait conseiller
## autre chose que ce qui est peint.
func _le_conseil_du_tour() -> String:
	var peut_avancer := not positions_atteignables.is_empty()
	var peut_frapper := not cibles_possibles.is_empty()
	if peut_avancer and peut_frapper:
		return "Sélection annulée : cliquez une case bleue pour avancer, ou « Attaquer » pour frapper."
	if peut_avancer:
		return "Sélection annulée : cliquez une case bleue pour avancer."
	if peut_frapper:
		return "Sélection annulée : choisissez « Attaquer » pour frapper une créature rouge."
	return "Sélection annulée : plus rien à faire ce tour — « Fin du tour » pour passer la main."


## La direction à IMPOSER au mur, ou le vecteur ZÉRO quand on n'en impose aucune — la règle déduit alors du clic,
## comme toujours. C'est le SEUL endroit qui traduit un tour en direction, et l'aperçu comme la pose s'y tiennent.
func _direction_du_mur() -> Vector2i:
	if rotation_du_mur <= 0:
		return Vector2i.ZERO
	return ReglesTactiques.PAS_DES_HUIT_DIRECTIONS[
		rotation_du_mur % ReglesTactiques.PAS_DES_HUIT_DIRECTIONS.size()
	]


func _on_attaquer() -> void:
	# ⭐ UN ALLIÉ INVOQUÉ QUE LE JOUEUR COMMANDE A LE DROIT D'ATTAQUER (21 déc. 2026) : c'est l'un des trois boutons
	# que l'auteur lui donne, avec le pouvoir et la défense. Un monstre, lui, n'arrive jamais ici : la souris ne
	# commande que ce que le joueur commande (voir le garde de `_unhandled_input`).
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	var type_action: GameConstants.TypeAction = _type_action_du_coup_de_base(unite_active)
	if not _peut_payer_action(type_action):
		_dire(
			"%s n'a plus d'%s ce tour-ci."
			% [_nom_colore(unite_active), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
		)
		return
	# ⚠️⚠️ ARMER LE COUP EFFACE LE POUVOIR CHOISI (15 déc. 2026 : « si je choisis une capacité puis que je clique
	# sur Attaquer ensuite, il reste sur le choix de la capacité »). C'est le MIROIR EXACT de ce qui se passe dans
	# l'autre sens — choisir un pouvoir désarme l'attaque (voir _choisir_un_pouvoir). Les deux ne peuvent donc
	# jamais être armés ensemble : sans cela, on ne saurait plus ce que le prochain clic déclenche, et c'est
	# précisément ce que l'auteur ne veut pas (frapper doit rester « un choix, pas une erreur de clic »).
	# ⭐ L'aperçu de zone s'efface tout seul avec lui : il se DÉDUIT du pouvoir choisi, rien à éteindre ici.
	pouvoir_choisi = {}
	rotation_du_mur = 0
	# ⭐⭐⭐ L'ATTAQUE À CÔNE DE L'ARME TENUE (19 déc. 2026, retour de l'auteur : « en mode tactique si j'utilise
	# attaque cela touche une seule cible, en revanche si je l'utilise en mode objet j'ai bien un beau cône …
	# juste dommage que l'attaque normale se trouve sans cône »). Quand l'unité a une ATTAQUE DE BASE DE ZONE —
	# le tir en cône des armes « pulse », dont le pouvoir est marqué `basic_attack` —, « Attaquer » l'ARME comme
	# une ZONE et non comme une créature : on passe par le MÊME chemin que les pouvoirs de zone (l'aperçu de la
	# forme, le clic sur une case, les cibles, la dépense de l'action), et il n'y a rien de plus à écrire.
	# ⚠️ C'est la règle du moteur, pas une invention : une créature qui déclare une attaque de base frappe AVEC
	# ELLE (voir FicheEntite.get_attaques_de_base), l'épée ne passant plus que par défaut.
	# ⚠️ On prend l'entrée d'actions_possibles qui PORTE L'OBJET quand il y en a une : c'est celle du menu objets,
	# celle que l'auteur a essayée, et c'est elle qui passe l'objet à la résolution.
	# ⚠️ Sans attaque de base de zone, RIEN ne change : le coup reste celui d'avant, sur une créature.
	var attaque_de_zone: Dictionary = _attaque_de_base_de_zone(unite_active)
	if not attaque_de_zone.is_empty():
		_choisir_un_pouvoir(attaque_de_zone)
		return
	attaque_armee = true
	cibles_possibles = _cibles_a_portee(unite_active)
	_dire("%s se prépare à frapper : cliquez une créature à portée." % _nom_colore(unite_active))
	carte.queue_redraw()


## ⭐⭐⭐ L'ATTAQUE DE BASE DE ZONE de cette unité, prête à être CHOISIE — vide quand elle n'en a pas, ce qui est
## le cas ordinaire (une épée frappe une créature, et rien ne change).
##
## Elle cherche dans `ActionsDeCombat.actions_possibles()` — la liste que l'écran met en boutons — parce que
## c'est la SEULE qui sache qu'un pouvoir peut être servi PAR UN OBJET (`objet` renseigné, voir
## get_utilisations_disponibles) : le même tir part donc avec l'objet qu'il a été essayé avec, et la résolution
## le reçoit. Une attaque de base que l'unité tient de sa propre fiche passe aussi, mais seulement si aucune
## entrée portant un objet ne répond.
##
## ⚠️ DEUX CONDITIONS, ET LES DEUX COMPTENT : la capacité doit être UNE ATTAQUE DE BASE DE CETTE UNITÉ (voir
## FicheEntite.est_attaque_de_base — un sort de zone lancé depuis la même fiche n'a rien à faire ici) et sa
## forme doit être autre chose que SINGLE (une attaque à une seule cible n'est pas une zone).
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
	# ⭐ LE POUVOIR EST L'UN DES TROIS BOUTONS D'UN ALLIÉ INVOQUÉ (21 déc. 2026).
	# ⚠️ NE DEMANDE PAS L'ACTION STANDARD : le menu peut contenir un pouvoir mineur, gratuit ou de mouvement, qui
	# reste payable après qu'elle a été dépensée (11 janv. 2027). C'est son entrée qui sera grisée s'il n'est plus
	# payable, et `_choisir_un_pouvoir` qui refusera de l'armer.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if _remplir_le_menu_des_pouvoirs().is_empty():
		_dire("%s n'a aucun sort à lancer." % _nom_colore(unite_active))
		return
	if menu_pouvoirs != null:
		menu_pouvoirs.position = (
			Vector2i(bouton_pouvoirs.global_position) + Vector2i(0, int(bouton_pouvoirs.size.y) + 4)
		)
		menu_pouvoirs.popup()


## ⭐⭐⭐ LES COMPÉTENCES & APTITUDES (demande de l'auteur, 18 déc. 2026) : le MÊME geste que « Sorts & Capacités » — la
## même fenêtre, le même choix, la même résolution — à une chose près : on demande à la liste les APTITUDES au lieu des
## CAPACITÉS. L'écran ne tient donc aucune liste d'aptitudes à lui : il n'a pas deux façons de se cacher, il en a une,
## servie par deux portes.
## ⚠️ « Se cacher » n'est PAS réécrit ici : l'entrée porte son type d'origine (CACHETTE) et c'est le gestionnaire
## d'origine qui répond (voir `_on_pouvoir_selectionne`).
func _on_aptitudes() -> void:
	# ⭐ LES COMPÉTENCES ET APTITUDES SONT DE LA FAMILLE DES POUVOIRS (21 déc. 2026) : le bouton reste vivant pour un
	# allié invoqué commandé, comme il l'est pour un héros.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	if _remplir_le_menu_des_aptitudes().is_empty():
		_dire("%s n'a aucune compétence à mettre en œuvre." % _nom_colore(unite_active))
		return
	if menu_pouvoirs != null:
		menu_pouvoirs.position = (
			Vector2i(bouton_aptitudes.global_position) + Vector2i(0, int(bouton_aptitudes.size.y) + 4)
		)
		menu_pouvoirs.popup()


## ⭐⭐⭐ UTILISER UN OBJET (demande de l'auteur : « un bouton Objet à part »). C'est le MÊME geste que « Pouvoirs » —
## la même fenêtre, le même choix, la même résolution — à UNE chose près : on demande à la liste les entrées
## OBJET au lieu des CAPACITÉS (voir `_remplir_le_menu_des_pouvoirs`). L'écran ne tient donc aucune liste d'objets
## à lui : il n'a pas deux façons d'utiliser un parchemin, il en a une, servie par deux boutons.
## ⚠️ Le pouvoir choisi par ce chemin se résout comme les autres : le parchemin est CONSOMMÉ et voyage dans le
## pouvoir choisi (voir `objet_servi`), c'est pourquoi on ne consomme rien ici.
func _on_objet() -> void:
	if unite_active == null or not _est_un_heros(unite_active):
		return
	if _remplir_le_menu_des_pouvoirs(ActionsDeCombat.OBJET).is_empty():
		_dire("%s n'a aucun objet utilisable." % _nom_colore(unite_active))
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
	# ⭐⭐⭐ UNE APTITUDE N'EST PAS UN POUVOIR À LANCER (18 déc. 2026) : elle a son propre menu, et ce qui la met en
	# œuvre est le GESTIONNAIRE DE L'ÉCRAN pour le type d'ordre que son patron produit (voir `PatronsDeCapacite`).
	# ⭐ Le plateau garde donc sa façon de faire — jouer tout de suite, et payer l'action —, c'est le couloir qui
	# enregistre un ordre : la différence appartient aux écrans, pas à la règle.
	# ⚠️⚠️ ET SI LE PATRON N'EST PAS ÉCRIT, ON LE DIT : un clic qui ne produit rien se lit comme un jeu bloqué.
	if str(action["type"]) == ActionsDeCombat.APTITUDES:
		var aptitude: FicheCapacite = action["capacite"]
		if PatronsDeCapacite.type_d_ordre(aptitude) == ActionsDeCombat.CACHETTE:
			_on_cacher(ActionsDeCombat.type_action_de_l_entree(action))
			return
		_dire(
			"« %s » reste sans effet : son patron n'est pas encore écrit."
			% (aptitude.nom if aptitude != null else "cette aptitude")
		)
		return
	_choisir_un_pouvoir(action)


## ⭐⭐⭐ CHOISIR UN POUVOIR, C'EST CHOISIR CE QU'ON FAIT DE SON TOUR : l'écran montre alors les créatures que CE
## pouvoir peut prendre (en rouge, comme pour une attaque) et le conseil dit quoi cliquer.
## ⚠️ ON NE BOUGE PAS POUR AUTANT : le déplacement n'est pas l'action du tour sur ce plateau — la case bleue
## reste disponible, exactement comme avant de choisir un pouvoir.
func _choisir_un_pouvoir(action: Dictionary) -> void:
	# ⭐⭐⭐ ARMER UN POUVOIR N'EST PAS RÉSERVÉ AUX HÉROS (21 déc. 2026) : c'est le chemin de tout ce que le joueur
	# COMMANDE — un héros, et un allié invoqué quand la constante le lui donne. ⚠️ Sans ce garde-ci, l'allié
	# ouvrait bien son menu mais aucun de ses pouvoirs ne s'armait : un bouton vivant qui ne fait rien.
	if unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	var cap: FicheCapacite = action["capacite"]
	if cap == null:
		return
	# ⭐⭐⭐⭐⭐ LE TYPE D'ACTION DE LA CAPACITÉ DÉCIDE SI ELLE S'ARME (11 janv. 2027) : un pouvoir mineur, gratuit ou de
	# mouvement reste armer même après l'action standard ; un pouvoir dont la réserve est épuisée ne s'arme pas, et
	# le refus se dit (un clic qui ne produit rien se lit comme un jeu bloqué).
	var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(action)
	if not _peut_payer_action(type_action):
		_dire(
			"%s n'a plus d'%s pour « %s » ce tour-ci."
			% [
				_nom_colore(unite_active),
				ActionsDeCombat.nom_du_type_action(type_action).to_lower(),
				cap.nom
			]
		)
		return
	pouvoir_choisi = action
	carte.queue_redraw()
	# ⭐⭐ UN POUVOIR DE ZONE SE POSE SUR UNE CASE (voir _poser_la_zone) : l'écran ne surligne donc aucune créature
	# — ses cibles dépendent de l'endroit visé. C'est le CLIC sur une case qui décide, et lui seul.
	# ⭐⭐⭐ ET UNE INVOCATION AUSSI (21 déc. 2026) : c'est la CASE VIDE de la naissance qu'on vise, et l'auteur l'a
	# demandée telle quelle — « il faut juste que la case visée soit vide évidemment on n'invoque pas sur une case
	# occupée » (voir `_le_pouvoir_se_vise_sur_une_case`).
	if _le_pouvoir_se_vise_sur_une_case(cap):
		cibles_possibles = [] as Array[FicheEntite]
		attaque_armee = false
		if _la_capacite_invoque(cap) and not _le_pouvoir_vise_une_zone(cap):
			label_aide.text = (
				"Cliquez une CASE VIDE où faire naître l'invocation de « %s » (à %d cases ou moins), ou « Fin du tour »."
				% [cap.nom, _portee_de_visee_d_une_zone(cap)]
			)
			return
		# ⭐⭐⭐ LE MUR SE PIVOTE À LA TOUCHE R (16 déc. 2026) : le clic droit n'est plus la rotation — il ANNULE la
		# sélection (voir _annuler_la_selection) —, donc la SEULE forme dont l'orientation ne suit pas la souris dit
		# où est sa touche. Les autres zones gardent leur phrase courte : rien à leur annoncer de plus.
		if cap.forme_de_zone == GameConstants.FormeDeZone.WALL:
			label_aide.text = (
				"Cliquez une CASE où poser la zone de « %s » (à %d cases ou moins) — la touche R fait pivoter le mur —, « Fin du tour »."
				% [cap.nom, _portee_d_un_pouvoir(cap)]
			)
		else:
			label_aide.text = (
				"Cliquez une CASE où poser la zone de « %s » (à %d cases ou moins), ou « Fin du tour »."
				% [cap.nom, _portee_d_un_pouvoir(cap)]
			)
		return
	cibles_possibles = _cibles_du_pouvoir(cap)
	if cibles_possibles.is_empty():
		label_aide.text = (
			"Rien à portée de « %s » : approchez-vous par une case bleue, ou choisissez autre chose." % cap.nom
		)
	else:
		label_aide.text = "Cliquez la créature à prendre avec « %s », ou « Fin du tour »." % cap.nom


## ⭐⭐⭐ LANCER LE POUVOIR CHOISI SUR CETTE CRÉATURE. La RÈGLE est entièrement dans la couche partagée (le coût,
## les résistances, le jet de touche, les effets, l'état) : l'écran ne fait que RACONTER ce qu'elle rend, et
## retirer du plateau ce qui tombe — exactement comme pour une attaque.
func _lancer_le_pouvoir(vise: FicheEntite) -> void:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return
	# ⭐⭐⭐ UN POUVOIR DE CAMP PREND TOUT LE CAMP, PAS SEULEMENT LA CRÉATURE CLIQUÉE : c'est la règle de l'écran
	# d'origine, lue dans la couche et non réécrite ici (voir ActionsDeCombat.la_cible_prend_tout_le_camp).
	# Un sort qui prend « tous les ennemis » les prend donc TOUS, et le clic dit seulement OÙ il tombe.
	var sur: Array[FicheEntite] = []
	if ActionsDeCombat.la_cible_prend_tout_le_camp(cap.cible):
		sur = _cibles_du_pouvoir(cap)
	if sur.is_empty():
		sur.append(vise)
	_lancer_sur(sur)


## ⭐⭐⭐ LANCER LE POUVOIR CHOISI SUR CES CRÉATURES-LÀ, et sur elles seules : la RÈGLE est entièrement dans la
## couche (le coût, les résistances, le jet de touche, les effets, l'état), et l'écran ne fait que RACONTER ce
## qu'elle rend et retirer du plateau ceux qui tombent.
##
## ⚠️ UNE CRÉATURE CLIQUÉE ET UNE ZONE PASSENT PAR ICI : c'est la même chose au nombre près. Sans cette voie
## unique, la zone aurait sa propre façon de payer, de raconter et de retirer les morts — et les deux auraient
## fini par diverger.
## ⚠️ `cases` EST OPTIONNEL ET ARRIVE EN DERNIER (convention du projet) : une ZONE le passe — c'est la forme
## qu'elle a réellement couverte, et c'est d'elle que se déduit la taille d'un impact global. Un clic sur une
## créature n'en passe pas, et rien ne change pour lui.
##
## ⭐⭐⭐ ELLE REND VRAI QUAND L'ACTION A ÉTÉ DÉPENSÉE (16 déc. 2026, et ce n'est pas du confort : c'est un DÉFAUT
## CORRIGÉ). Elle vide `pouvoir_choisi` par `_depenser_l_action`, comme tout pouvoir lancé — si bien que l'appelant
## qui guettait `pouvoir_choisi.is_empty()` pour savoir si un pouvoir était « parti » lisait VRAI dans les deux cas,
## lancé comme refusé. Le tour d'un monstre retombait alors sur ses coups, APRÈS son pouvoir : DEUX ACTIONS DANS LE
## MÊME TOUR (vu par l'auteur le 16 déc. 2026 — « Legeon sur le groupe » suivi de « Thunder halbert sur Chaz »).
## La question « ai-je agi ? » a donc UNE réponse, et elle vient d'ici.
func _lancer_sur(
	prises: Array[FicheEntite],
	cases: Array[Vector2i] = [],
	depenser: bool = true
) -> bool:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return false
	# ⭐⭐⭐⭐⭐ UN POUVOIR NE PART PAS SI SON TYPE D'ACTION N'EST PLUS PAYABLE (11 janv. 2027) : rien n'est dépensé, la
	# sélection reste ouverte, et le refus s'explique. C'est la même règle avant chaque lancement — la souris arme
	# déjà par `_choisir_un_pouvoir`, ce garde couvre le lancement direct (IA, salve, essais).
	var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(pouvoir_choisi)
	if depenser and not _peut_payer_action(type_action):
		_dire(
			"%s n'a plus d'%s pour « %s » ce tour-ci : rien n'est dépensé."
			% [
				_nom_colore(unite_active),
				ActionsDeCombat.nom_du_type_action(type_action).to_lower(),
				cap.nom
			]
		)
		pouvoir_choisi = {}
		cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = "Rien n'a été dépensé : choisissez autre chose, ou « Fin du tour »."
		return false
	var objet: FicheItem = pouvoir_choisi.get("objet", null)
	# ⚠️⚠️ QUI ÉTAIT VIVANT AVANT L'ACTION (16 déc. 2026, retour de l'auteur : « j'ai pu cibler un mort avec regen
	# mais ça n'a rien fait ») : depuis que le corps RESTE sur sa case et qu'un pouvoir peut le viser, une cible peut
	# être morte AVANT même que le pouvoir parte — et la boucle qui annonce les chutes annonçait alors « s'effondre »
	# pour un corps déjà à terre. On note l'état d'avant, et on ne parle que de ceux qui viennent de tomber.
	var vivaient_avant := {}
	for prise in prises:
		if prise != null and prise.est_vivant():
			vivaient_avant[prise] = true
	var rapport := ActionsDeCombat.lancer_une_capacite(regles, unite_active, cap, prises, 0, objet, equipe)

	if not bool(rapport["valide"]):
		# ⭐⚠️⚠️ UN REFUS DOIT S'EXPLIQUER (la leçon du 13 déc. : le silence fait croire à un jeu bloqué). On le
		# dit, on oublie le pouvoir choisi, et le joueur GARDE son tour : il n'a rien dépensé.
		_dire("%s ne peut pas lancer %s : %s." % [
			_nom_colore(unite_active), JournalDeCombat.nom_de_capacite(cap.nom), str(rapport["raison"])
		])
		pouvoir_choisi = {}
		cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = "Rien n'a été dépensé : choisissez autre chose, ou « Fin du tour »."
		return false

	# ⭐⭐⭐ LES EFFETS SE POSENT ICI, ET NULLE PART AILLEURS (16 déc. 2026, demande de l'auteur : « les impacts
	# devraient se jouer sur les cibles touchées, pas sur la zone entière »). ⚠️ SEUL ENDROIT QUI EN DÉCIDE : un
	# impact par créature touchée (le défaut), ou un seul sur la zone si la fiche le demande — voir
	# `_poser_les_effets`, qui porte la règle et le pourquoi.
	# ⚠️⚠️ APRÈS LE GARDE, JAMAIS AVANT : un pouvoir refusé ne paie rien et ne doit donc rien jouer.
	# ⚠️ Et la zone lui passe ses CASES (`cases`) : c'est d'elles que se déduit la taille d'un impact global.
	# ⭐⭐ LE LANCEUR ET SES PRISES S'ANIMENT AUSSI (17 déc. 2026) : une incantation se voit, et chaque créature
	# touchée encaisse la sienne. ⚠️⚠️ ON SE SERT DE `vivaient_avant`, noté AVANT le pouvoir : un pouvoir qui
	# RELÈVE un mort lui rend la vie, et lui jouer une mort serait un mensonge (c'est la même lecture que la boucle
	# qui annonce les chutes, un peu plus bas).
	# ⚠️ APRÈS LE GARDE, comme les effets : un pouvoir refusé ne paie rien et ne joue donc rien.
	_animer(unite_active, &"cast")
	for prise in prises:
		if prise == null:
			continue
		if prise.est_vivant():
			_animer(prise, &"hurt")
		elif vivaient_avant.has(prise):
			_animer(prise, &"die")
	_poser_les_effets(cap, prises, cases, unite_active)

	# ⭐⭐⭐ LES INVOCATIONS NAISSENT APRÈS LES EFFETS (21 déc. 2026 — l'effet `INVOCATION` et son dictionnaire
	# « formule → fiche »). ⚠️ SUR LA GRILLE, AUCUNE CONDITION DE TERRAIN : `faire_naitre_pres_de` cherche une case
	# libre à 2 ou 3 cases de l'invocateur, et une grille en offre tant qu'il y en a — la règle de l'auteur pour le
	# plateau, qui vaut pour un monstre COMME pour un héros (c'est l'écran où les deux invoquent).
	for element in cap.effets:
		var invocation: EffetCapacite = element
		if invocation == null or invocation.type != GameConstants.Effect.INVOCATION:
			continue
		# ⭐⭐⭐ LA CAPACITÉ PART AVEC L'APPEL (21 déc. 2026) : c'est ELLE qui porte la PORTÉE de l'invocation, et
		# les cases visées sont celles du pouvoir qu'on vient de lancer — le clic du joueur, ou le choix de l'IA.
		for phrase in IaSpecifiques.resoudre_une_invocation(self, unite_active, invocation, cap, cases):
			_dire(phrase)
	carte.queue_redraw()

	# ⭐⭐⭐ LE JET N'EST PLUS ÉCRIT À PART (16 déc. 2026, demande de l'auteur : « les détails de l'attaque entre
	# parenthèses après celle-ci, sans une ligne XXXX attaque en plus »). ⚠️⚠️ Le plateau l'écrivait ici, cible par
	# cible, puis la ligne du pouvoir ENCORE avec les dégâts — le joueur lisait deux fois le même coup.
	# ⭐ Il rejoint maintenant la PARENTHÈSE de la ligne du pouvoir, fusionné avec la phrase de son coup : c'est
	# `JournalDeCombat.detail_du_coup_de_pouvoir` qui les rejoint, appelé par `bilans_du_rapport` (voir
	# `_les_bilans_du_rapport`, qui lui descend le seuil du classeur et la valeur d'attaque). Un seul endroit, donc
	# les deux écrans disent le même coup de la même façon — et le mot « toucher auto » s'y ajoute tout seul pour un
	# pouvoir qui n'a tiré aucun dé.

	# ⭐⭐⭐ LA LIGNE DU POUVOIR EST CELLE DU JOURNAL PARTAGÉ (voir JournalDeCombat.ligne_de_capacite) : les deux noms
	# colorés, le nom du sort dans sa couleur, « sur … », puis les bilans après la flèche — la ligne que le combat
	# classique écrit depuis toujours. Le plateau avait la sienne (« Aarakocra A lance « Talon » sur Héros B. ») et
	# poussait ensuite une phrase par ligne : deux vérités, et une correction à faire deux fois.
	#
	# ⚠️ ON NE LUI PASSE QUE CE QU'IL EST SEUL À SAVOIR : la fonction qui colore un nom (`_nom_colore`), le VERBE
	# (un héros utilise, une créature lance — c'est `_est_un_heros` qui le dit) et les prises, qui nomment la victime.
	_dire(JournalDeCombat.ligne_de_capacite(
		unite_active,
		cap,
		JournalDeCombat.bilans_de_capacite(_les_bilans_du_rapport(rapport, cap)),
		JournalDeCombat.verbe_de_capacite(_est_un_heros(unite_active)),
		prises,
		_nom_colore
	))

	# ⭐⭐⭐ ET LA SAUVEGARDE DE L'EFFET SECONDAIRE EST PASSÉE DANS LA PARENTHÈSE (16 déc. 2026, dernière clause de la
	# demande de l'auteur : « et si effet secondaire : jet vs seuil comme pour l'attaque avec les détails »).
	#
	# ⚠️⚠️ ELLE ÉTAIT ICI, SUR SA PROPRE LIGNE (« Sauvegarde de X : mdf 12 contre 30 : raté »), et elle est
	# maintenant écrite par le journal, À L'INTÉRIEUR de la parenthèse du pouvoir, juste après les dégâts — la même
	# ligne sur les deux écrans, comme tout le reste (voir JournalDeCombat.detail_de_l_effet_secondaire, appelé par
	# `bilans_du_rapport`). ⭐ Et avec un vrai JET : le dé existait depuis toujours dans la règle
	# (ReglesD100.details_effet_secondaire), il n'était simplement pas remonté jusqu'ici.
	#
	# ⚠️ L'ÉCRAN NE JUGE TOUJOURS RIEN : la couche a résolu ce jet une fois et l'a mis dans le rapport
	# (`detail["effet_secondaire"]`), le journal le recopie. Relancer le dé ici donnerait à la cible une seconde
	# chance de résister, et décalerait toute la suite du combat.

	# ⚠️ CHAQUE CRÉATURE QUI TOMBE CHANGE DE VISAGE, ET ON LE DIT POUR CHACUNE : le bilan du journal dit « (mort) »,
	# mais c'est LE PLATEAU qui change ensuite — l'image se grise, et le corps RESTE sur sa case (voir
	# `_laisser_le_corps`, qui explique pourquoi il ne la quitte plus). Rien dans la mise en scène partagée ne
	# parle des pions.
	# ⚠️⚠️ ET SEULEMENT CELLES QUI VIENNENT DE TOMBER (voir `vivaient_avant`) : un pouvoir peut viser un corps déjà à
	# terre, et le plateau annonçait alors « s'effondre » pour un cadavre.
	for prise in prises:
		if prise == null:
			continue
		if not prise.est_vivant() and vivaient_avant.has(prise):
			_dire("%s s'effondre." % _nom_colore(prise))
			_laisser_le_corps(prise)
		elif prise.est_vivant() and not vivaient_avant.has(prise):
			# ⭐⭐⭐ UN CORPS RELEVÉ REPREND SON IMAGE (17 déc. 2026, le pendant de `_laisser_le_corps`) : tant qu'un
			# pouvoir ne pouvait pas viser un mort, ce cas n'existait pas — un corps relevé restait donc GRIS et
			# affaissé sur sa dernière image, à terre, alors qu'il se battait de nouveau.
			# ⚠️ LA PHRASE EST CELLE DU CAMP (« revient à lui ! », voir LancementsDeCamp.lancer) : un réveil se dit
			# pareil partout, et sans elle le pion se relèverait tout seul, sans que le joueur comprenne pourquoi.
			# ⚠️ LA CONDITION EST CELLE DES CHUTES, À L'ENVERS : `vivaient_avant` a été noté AVANT le pouvoir, donc
			# ce qui n'y figure pas et qui vit maintenant est bien un corps qui vient de se relever.
			_dire("%s revient à lui !" % _nom_colore(prise))
			_reprendre_le_corps(prise)
	_rafraichir_les_etiquettes()
	if depenser:
		_depenser_l_action(type_action)
	_verifier_la_fin()
	return true


## LE SEUIL DE TOUCHE QUE LE CLASSEUR DEMANDE — le « DD » du d100, écrit à côté de la valeur d'attaque : c'est ce
## que l'auteur réclame (« pas de jets de dés ou de sauvegarde affichés ni de seuil/DD », 16 déc. 2026).
##
## ⚠️⚠️ ON NE LE CALCULE PAS : `parametres_de(cap)` rend ce que le classeur a écrit (la colonne du seuil de touche du
## pouvoir). Vide pour tout autre système, et pour un pouvoir sans colonnes : le d20 écrit sa défense dans la ligne
## du jet (« CA 14 ») et n'a pas de seuil à côté.
func _seuil_de_touche(cap: FicheCapacite) -> String:
	if cap == null or not (regles is ReglesD100):
		return ""
	var params: ParametresD100 = (regles as ReglesD100).parametres_de(cap)
	if params == null:
		return ""
	return params.seuil_touche


## ⭐⭐⭐ CE POUVOIR SE POSE-T-IL SUR UNE CASE ? Oui quand il déclare une FORME et qu'elle a une TAILLE : c'est la
## demande de l'auteur (14 déc. 2026), et les quatre formes vivent dans GameConstants.FormeDeZone. Un single, ou
## une taille de 0 (« je ne dis rien »), veut dire « une créature, celle qu'on clique » — la règle du zéro.
func _le_pouvoir_vise_une_zone(cap: FicheCapacite) -> bool:
	if cap == null or cap.taille_de_zone <= 0:
		return false
	return cap.forme_de_zone != GameConstants.FormeDeZone.SINGLE


## ⭐⭐⭐ CETTE CAPACITÉ INVOQUE-T-ELLE ? (21 déc. 2026) : OUI dès qu'un de ses effets est une INVOCATION. C'est ce
## qu'il faut au joueur pour VISER LA CASE où la créature naîtra, comme il vise une zone.
func _la_capacite_invoque(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	for element in cap.effets:
		var effet: EffetCapacite = element
		if effet != null and effet.type == GameConstants.Effect.INVOCATION:
			return true
	return false


## ⭐⭐⭐ CE POUVOIR SE VISE-T-IL SUR UNE CASE ? (21 déc. 2026) — la question que pose LE CLIC DU JOUEUR, et elle
## réunit deux familles : les ZONES (une forme et une taille, voir `_le_pouvoir_vise_une_zone`) et les INVOCATIONS
## (une case vide où faire naître quelqu'un).
##
## ⚠️⚠️ ELLE EST SÉPARÉE DE `_le_pouvoir_vise_une_zone` À DESSEIN : celle-là dit « ce pouvoir a une FORME qui
## TOUCHE », et c'est elle que l'IA interroge pour poser son sort (voir `_placement_de_zone`). Une invocation ne
## touche PERSONNE : lui donner une forme pour la visée ferait placer celles des monstres par la règle des zones,
## qui cherche à COUVRIR des ennemis et REFUSE une zone qui ne prend personne — le monstre ne pourrait plus invoquer
## du tout.
func _le_pouvoir_se_vise_sur_une_case(cap: FicheCapacite) -> bool:
	return _le_pouvoir_vise_une_zone(cap) or _la_capacite_invoque(cap)


## ⭐⭐⭐ LES CASES DE LA ZONE VISÉE, telles qu'elles s'afficheraient MAINTENANT (14 déc. 2026, quatrième demande
## de l'auteur : « afficher sa zone d'action/effet en surbrillance »). Rend une liste VIDE quand rien n'est visé —
## pas de pouvoir de zone choisi, ou pas de case survolée : c'est la règle du zéro, et elle évite tout état qu'il
## faudrait penser à éteindre ailleurs.
## ⚠️⚠️⚠️ LA FORME EST DEMANDÉE À LA RÈGLE, celle-là même que _poser_la_zone utilise : ReglesTactiques.
## cases_d_une_forme, écrite une fois pour tous les écrans. L'aperçu et le coup sont donc LE MÊME CALCUL et ne
## peuvent pas diverger — c'est tout ce qu'on demande à un aperçu, car un aperçu qui se trompe est pire que rien :
## le joueur viserait de bonne foi une zone qui n'arriverait pas là où on la lui montre.
## ⭐ ELLE VIT SÉPARÉMENT DU DESSIN POUR POUVOIR ÊTRE JUGÉE : un essai compare ce que l'écran montre à ce que la
## règle rend, plutôt que de croire une couleur sur une image.
func _la_forme_visee() -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if unite_active == null or not plateau.est_dans_la_carte(case_survolee):
		return cases
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if not _le_pouvoir_se_vise_sur_une_case(cap):
		return cases
	var mienne := plateau.origine_de(unite_active)
	# ⚠️ LA VISÉE D'UNE ZONE, PAS LA PORTÉE DE L'ACTION (voir `_portee_de_visee_d_une_zone`) : une forme
	# directionnelle se vise à deux cases même quand sa fiche dit 0, sinon on ne pourrait lui donner aucune direction.
	if plateau.distance(mienne, case_survolee) > _portee_de_visee_d_une_zone(cap):
		return cases
	for cellule in ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, cap.taille_de_zone, case_survolee, mienne, _direction_du_mur()
	):
		# ⚠️ La règle rend la forme ENTIÈRE, même ce qui déborde : c'est l'écran, qui connaît la carte, qui garde
		# ce qui s'y trouve — le même partage que _poser_la_zone.
		if plateau.est_dans_la_carte(cellule):
			cases.append(cellule)
	return cases


## ⭐⭐⭐ POSER LA ZONE D'UN POUVOIR SUR UNE CASE : les cases sont calculées par les RÈGLES
## (ReglesTactiques.cases_d_une_forme, écrites une fois pour tous les écrans), l'écran garde celles qui tiennent
## sur le plateau, et le pouvoir prend les créatures qui s'y trouvent — celles que son ciblage accepte.
##
## ⚠️⚠️ UNE ZONE QUI NE PREND PERSONNE N'EST PAS LANCÉE : le joueur garde son tour ET son coût, et l'écran le dit.
## C'est la même règle que pour une créature hors d'atteinte — un pouvoir refusé ne doit jamais rien coûter.
func _poser_la_zone(origine: Vector2i, depenser: bool = true) -> bool:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return false
	var portee := _portee_de_visee_d_une_zone(cap)
	var mienne := plateau.origine_de(unite_active)
	var ecart := plateau.distance(mienne, origine)
	if ecart > portee:
		_dire(
			"Cette case est à %d et %s ne porte qu'à %d : rien n'est dépensé."
			% [ecart, JournalDeCombat.nom_de_capacite(cap.nom), portee]
		)
		return false

	# ⭐⭐⭐ UNE INVOCATION SE POSE SUR UNE CASE VIDE, PAS SUR UNE FORME (21 déc. 2026) : elle ne touche personne,
	# donc les deux règles des zones ne la concernent pas — ni le calcul d'une forme, ni le refus « la zone ne prend
	# personne ». Ce qui la concerne, c'est LA CASE : occupée, elle est refusée et rien n'est dépensé (les mots de
	# l'auteur : « on n'invoque pas sur une case occupée »).
	# ⚠️ LA CASE VISÉE PASSE TELLE QUELLE À `_lancer_sur`, et c'est la porte de naissance qui s'en sert (voir
	# `faire_naitre_pres_de` → `_la_case_d_une_invocation`) : elle vérifie encore une fois que la case est libre et à
	# portée, parce que la portée de la CAPACITÉ est la seule qui compte.
	# ⚠️⚠️ LE LANCEUR EST SA PROPRE CIBLE : une invocation ne vise personne (c'est un renfort, voir
	# `ReglesCombat.est_renfort`), mais la couche a besoin d'une prise pour payer le coût et poser ses effets —
	# exactement ce que fait l'IA quand elle invoque.
	if _la_capacite_invoque(cap) and not _le_pouvoir_vise_une_zone(cap):
		if not plateau.est_libre_pour(origine, Vector2i.ONE, null, [] as Array[Vector2i]):
			_dire("Cette case est occupée : on n'invoque pas sur une case occupée. Visez une case vide.")
			return false
		var case_visee: Array[Vector2i] = [origine]
		return _lancer_sur([unite_active] as Array[FicheEntite], case_visee, depenser)

	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, cap.taille_de_zone, origine, mienne, _direction_du_mur()
	)

	# ⭐⭐⭐ LA ZONE SE VOIT AU SOL (16 déc. 2026). ⚠️⚠️ UNE ZONE DIRECTIONNELLE PART DU LANCEUR : le cône et la
	# ligne ont leur POINTE pour pivot (c'est tout l'intérêt du travail sur les pivots à l'import) — on les pose
	# donc sur le lanceur et on les TOURNE vers la case visée, sinon elles partent vers la droite en travers du
	# plateau. Le mur se tourne avec sa propre direction (la touche R). Une zone CENTRÉE (cercle, anneau) se pose
	# au milieu de ses cases et ne se tourne JAMAIS : elle n'a pas de direction.
	# ⭐⭐⭐ LE TELEGRAPH N'EST PLUS ICI (16 déc. 2026) : l'auteur a choisi « le telegraph PENDANT la visée, l'impact
	# quand ça tombe ». Il vit désormais dans _suivre_la_zone_du_regard, qui le fait suivre la case survolée. C'est
	# d'ailleurs plus juste ainsi : l'avertissement d'une zone se donne quand on vise, pas quand on frappe. Ce qui
	# reste ici, c'est ce qui TOMBE.
	# ⭐⭐⭐ CE QUI TOMBE N'EST PLUS ICI (16 déc. 2026, demande de l'auteur : « les impacts devraient se jouer sur les
	# cibles touchées, pas sur la zone entière »). L'écran ne joue plus rien à la pose : il ramasse les créatures que
	# la zone prend, et c'est `_lancer_sur` — donc le MÊME chemin qu'un clic sur une créature — qui pose les effets,
	# au bon endroit et au bon nombre. Voir `_poser_les_effets`, seul endroit qui en décide.
	var prises: Array[FicheEntite] = []
	for cellule in cases:
		# ⚠️ LA RÈGLE REND LA FORME ENTIÈRE, MÊME CE QUI DÉBORDE : c'est l'écran, qui connaît la carte, qui garde
		# ce qui s'y trouve. Une règle de grille n'a pas à savoir où la grille s'arrête.
		if not plateau.est_dans_la_carte(cellule):
			continue
		var occupe: Variant = plateau.unite_sur(cellule)
		if occupe == null or not (occupe is FicheEntite):
			continue
		var vise: FicheEntite = occupe
		# ⚠️ UN CORPS DE PLUSIEURS CASES EST TROUVÉ PLUSIEURS FOIS : on ne le prend qu'une, et jamais un mort.
		if prises.has(vise) or not vise.est_vivant():
			continue
		if not _le_pouvoir_peut_viser(cap, unite_active, vise):
			continue
		prises.append(vise)

	if prises.is_empty():
		_dire("La zone ne prend personne : rien n'est dépensé, visez ailleurs ou choisissez autre chose.")
		return false
	return _lancer_sur(prises, cases, depenser)


## ⭐⭐⭐ CE QUE LA COUCHE A RÉELLEMENT FAIT, remis dans la forme que le journal partagé attend : une phrase, et la
## cible qu'elle concerne. Tout est DÉJÀ là (voir ActionsDeCombat.lancer_une_capacite, qui documente champ par
## champ) — on relit, on ne recalcule rien, et on ne dit rien deux fois.
##
## ⚠️ C'est ce qui remplace les phrases brutes que l'écran poussait une par une : le journal, lui, les rassemble en
## UNE ligne — « Aarakocra A lance Talon sur Héros B !  →  Héros B subit 6 dégâts (1d4+2) · … ».
## ⭐⭐⭐ CE QU'UNE CAPACITÉ A FAIT, POUR LA LIGNE DU JOURNAL (16 déc. 2026, demande de l'auteur : « pareil sur les
## capacités j'aimerais avoir des détails dans le journal (on n'a aucun jet, sauvegarde, etc...) »).
##
## ⚠️⚠️ LA FONCTION NE COMPOSE PLUS RIEN ELLE-MÊME, ET C'EST TOUT LE POINT : elle lisait `detail["phrases"]` en bloc,
## donc elle ratait LE JET (c'est le COUP qui porte « 12 dégâts de feu », « CRITIQUE », « raté »), la RÉSISTANCE, et
## le refus d'un état par sa sauvegarde — et elle annonçait « X subit 12 dégâts » là où l'écran classique écrit
## « 12 dégâts de feu ». La composition vit maintenant dans le module partagé, à l'ordre près de l'autre écran
## (voir JournalDeCombat.bilans_du_rapport) : les deux disent les mêmes mots des mêmes faits.
func _les_bilans_du_rapport(rapport: Dictionary, cap: FicheCapacite) -> Array[Dictionary]:
	# ⭐⭐⭐ LE SEUIL DU CLASSEUR ET LA VALEUR D'ATTAQUE DESCENDENT ICI, parce que le JET fait maintenant partie du
	# BILAN DU COUP (voir JournalDeCombat.detail_du_coup_de_pouvoir) : le plateau n'écrit plus de ligne de jet
	# séparée, et le journal a besoin de ces deux mots pour composer la même parenthèse que l'écran classique.
	# ⚠️ `_seuil_de_touche` rend une chaîne vide hors d100, et le journal saute alors le seuil de lui-même.
	# ⭐⭐⭐ ET LES COLONNES DU CLASSEUR AVEC, pour la forme d100 que l'auteur a dictée le 16 déc. 2026 (« si option
	# touche toujours -> toucher auto sinon Jet|stat attaque|stat defense [seuil], XXX dégâts de "Element" [stats
	# dégats|effet pouvoir|stat defense degats] ») : c'est d'elles que viennent « toucher auto », le nom des stats
	# (« magie », « mdf ») et la formule des dégâts. `null` pour tout autre système, et le texte ne bouge pas.
	return JournalDeCombat.bilans_du_rapport(
		rapport, cap, _nom_colore, _seuil_de_touche(cap), regles.texte_attaque(unite_active),
		cap.parametres_d100
	)


## ⭐⭐⭐ QUAND ON CLIQUE UNE CRÉATURE QUE LE POUVOIR CHOISI NE PEUT PAS PRENDRE, on le DIT. Le ciblage et la
## portée sont LUS (jamais supposés), et le message dit quoi faire — un refus muet est un défaut d'écran, même
## quand la règle a raison de refuser.
func _expliquer_le_refus_du_pouvoir(vise: FicheEntite) -> void:
	var cap: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if cap == null or unite_active == null:
		return
	if not vise.est_vivant():
		_dire("%s ne bouge plus." % _nom_colore(vise))
		return
	if not _le_pouvoir_peut_viser(cap, unite_active, vise):
		_dire(
			"%s ne peut pas prendre %s : ce n'est pas une cible de ce pouvoir."
			% [JournalDeCombat.nom_de_capacite(cap.nom), _nom_colore(vise)]
		)
		return
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(unite_active), plateau.taille_de(unite_active),
		plateau.origine_de(vise), plateau.taille_de(vise)
	)
	_dire(
		"%s est à %d case(s) et %s ne porte qu'à %d : approchez-vous par une case bleue."
		% [_nom_colore(vise), ecart, JournalDeCombat.nom_de_capacite(cap.nom), _portee_d_un_pouvoir(cap)]
	)


## Toutes les créatures encore posées sur le plateau (les morts en sont retirées).
func plateaux_occupants() -> Array[FicheEntite]:
	var poses: Array[FicheEntite] = []
	for combattant in _tous_les_combattants():
		if plateau.est_posee(combattant):
			poses.append(combattant)
	return poses


## ==============================================================================
## LES PORTES DES IA SPÉCIFIQUES (17 déc. 2026)
## ==============================================================================
##
## Ce que les patrons de `Engine/patrons/ia_specifiques.gd` ont le droit d'appeler sur CET écran : les trois mêmes portes que
## le couloir (`dire`, `lancer_et_annoncer`, `rafraichir_l_affichage`), les deux yeux qu'un patron lit, et le tir de
## cible au poids. C'est le pendant de la section « 1bis » de `Scenes/Battle/combat.gd` : deux écrans, deux tables
## de portes, et une seule liste de patrons.
##
## ⚠️⚠️ SANS ELLES, UN MONSTRE À PATRON JOUE SUR LE PLATEAU L'IA DE TOUT LE MONDE — c'est le bug que l'auteur a vu
## (« l'IA de Lashiec est vraiment buggée ! en classique hier il fonctionnait nickel ») : le carrefour de l'IA
## spécifique n'était appelé NULLE PART ici (voir `_jouer_le_monstre`).

## Une phrase dans le journal, qu'on attend d'avoir lue : le clic du joueur, comme partout sur le plateau.
## ⚠️ `_dire` n'attend rien (il écrit la ligne) : c'est `_attendre_le_clic` qui donne à un patron le même rythme
## qu'au couloir, où `dire` attend la validation ligne par ligne.
func dire(texte: String) -> void:
	_dire(texte)
	await _attendre_le_repos()


## Lancer une capacité ET l'annoncer : c'est le geste d'un patron, et il passe par LE CHEMIN DU JOUEUR
## (`pouvoir_choisi` puis `_lancer_sur`) — donc par la même garde, les mêmes phrases, la même dépense d'action.
## ⚠️ `unite_active` est déjà le monstre pendant son tour (c'est le contrat de `_lancer_sur`, qui lance POUR lui) ;
## on le pose quand même, parce qu'un patron peut aussi être appelé hors d'un tour (un essai, un futur écran).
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
## `le_vivant_apres`, `_est_en_tete`, `_la_bande_est_commande`). ⚠️ Le nom diffère de celui du couloir
## (`groupes_ennemis`) : c'est pourquoi `IaSpecifiques` passe par cette porte au lieu de lire un champ.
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


## ⭐⭐⭐ LES PORTES DE PLACEMENT DES PATRONS D'IA, EN VERSION GRILLE (17 déc. 2026) — et les règles sont de l'auteur :
## « une case LIBRE à une distance de 2-3 cases de l'invocateur », « pour les fusions de créatures, on l'exécute si
## elles sont dans un rayon de déplacement (6 cases) l'une de l'autre ? ».
##
## Les dix-neuf patrons du classeur jouent donc leur tour ICI comme dans le couloir, chacun à la façon de son terrain
## (voir `Combat`, qui a les mêmes portes écrites pour la ligne de cinq emplacements).

## LA CASE OÙ L'ON N'A RIEN TROUVÉ : hors de toute carte, la grille commençant à zéro (voir `la_case_d_invocation`).
const AUCUNE_CASE := Vector2i(-1, -1)


## OÙ POSER UNE CRÉATURE INVOQUÉE : une case LIBRE à 2 ou 3 cases de l'invocateur.
##
## ⚠️ ON CHERCHE AU PLUS PRÈS D'ABORD — distance 2, puis 3 — et l'on prend la PREMIÈRE case libre rencontrée dans
## l'ordre de lecture : l'invocation tombe donc toujours au même endroit pour la même situation. Un patron qui poserait
## au hasard rendrait l'écran imprévisible, et son essai impossible à écrire.
## ⚠️ « CASE LIBRE » VEUT DIRE LIBRE POUR UN CORPS D'UNE CASE : les créatures qu'un patron fait naître sont petites
## (une algue, une mine, un satminion), et c'est la seule taille que cette porte sache poser.
## ⚠️ LA DISTANCE SE MESURE DU CORPS, PAS DU COIN : `distance_des_corps` compte les cases entre les deux CARCASSES,
## donc un invocateur de 3×3 pose bien à 2-3 cases de son corps.
## ⚠️ ET LA FENÊTRE EST BORNÉE AUTOUR DE L'INVOCATEUR : on ne balaie pas le plateau entier pour poser une algue.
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


## FAIRE NAÎTRE UNE CRÉATURE PRÈS DE SON INVOCATEUR (voir `la_case_d_invocation`). Rend null — et ne pose rien —
## quand il n'y a aucune case libre : le patron dit alors son faux, comme le classeur quand ses deux places étaient
## prises (c'est le « j'ai mes deux mines » du Commandball).
##
## ⭐⭐⭐ DEUX NAISSANCES, ET LA CAPACITÉ DIT LAQUELLE (21 déc. 2026, demande de l'auteur : « il faut inclure le range
## de la capacité qui invoque, à la différence des scripts IA spécifiques — ici on peut donner un range à la
## capacité ») :
##   • `capacite == null` — un PATRON D'IA appelle (`_invoquer_par_hasard`) : sa règle est celle du classeur, une
##     case libre à 2-3 cases de l'invocateur, et la créature entre dans SA bande (voir `la_case_d_invocation`) ;
##   • `capacite != null` — un POUVOIR d'invocation s'exécute : c'est sa PORTÉE qui parle (voir
##     `_la_case_d_une_invocation`), et une case VISÉE peut être proposée — le clic du joueur, ou le choix de l'IA.
##
## ⭐⭐⭐ ET C'EST LE LANCEUR QUI DÉCIDE DE LA BANDE (21 déc. 2026) : un monstre invoque dans la sienne, un HÉROS
## invoque pour la TROUPE — sa créature entre alors dans `allies`, au camp des héros, parce que `equipe` est la
## troupe de la partie elle-même (voir le champ `allies`).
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
	# ⭐ LA CRÉATURE ENTRE EN SCÈNE DUPLIQUÉE, avec ses PV à elle (voir `GroupeEnnemis.accueillir`) : elle est ajoutée à
	# la FIN du groupe de son invocateur, et c'est cet ordre que les patrons relisent (`_la_bande_est_commande`).
	var bete := groupe.accueillir(modele)
	if bete == null:
		return null
	if not plateau.poser(bete, case, plateau.camp_de(monstre), ReglesTactiques.taille(bete)):
		# ⚠️ Un corps qui ne tient pas là où on croyait : on la sort du groupe plutôt que de la laisser membre d'une
		# bande sans être sur le plateau — les deux écrans ne diraient plus la même chose.
		groupe.membres.erase(bete)
		return null
	# ⭐ ELLE JOUE SON TOUR, ELLE AUSSI : une créature née en plein combat ne peut pas être dans la file d'initiative
	# (elle n'a pas été déployée), on l'y ajoute donc À LA FIN. Un renfort qui regarderait le combat sans jamais agir ne
	# serait qu'un décor — et les mines du Commandball ont justement besoin de leur tour pour exploser.
	ordre.append(bete)
	_creer_les_images()
	_rafraichir_les_etiquettes()
	return bete


## ⭐⭐⭐ FAIRE NAÎTRE LA CRÉATURE D'UN POUVOIR D'INVOCATION (21 déc. 2026 — voir `faire_naitre_pres_de`).
##
## Elle naît dans la bande de qui l'appelle : celle de son invocateur pour un MONSTRE (la règle du classeur, la même
## que les patrons), et `allies` pour un HÉROS — au camp des héros, duplicata compris (`GroupeEnnemis.instance_de`,
## la seule façon d'entrer en jeu sans toucher au catalogue).
##
## ⚠️ UNE CASE VISÉE QUI NE CONVIENT PAS NE FAIT PAS ÉCHOUER L'INVOCATION : « on n'invoque pas sur une case
## occupée » (l'auteur) — la porte cherche alors ailleurs dans la portée. Le seul faux est « il n'y a plus de place ».
func _faire_naitre_d_une_invocation(monstre: FicheEntite, modele: FicheEntite, capacite: FicheCapacite,
		cases_visees: Array[Vector2i]) -> FicheEntite:
	var case := _la_case_d_une_invocation(monstre, capacite, cases_visees)
	if case == AUCUNE_CASE:
		return null
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	# ⭐ LA CRÉATURE ENTRE EN SCÈNE DUPLIQUÉE, avec ses PV à elle : par `accueillir` dans une bande (voir
	# `GroupeEnnemis`), par `instance_de` pour un allié de la troupe, qui n'appartient à aucune bande.
	var bete: FicheEntite = null
	if groupe != null:
		bete = groupe.accueillir(modele)
	else:
		bete = GroupeEnnemis.instance_de(modele)
	if bete == null:
		return null
	if not plateau.poser(bete, case, plateau.camp_de(monstre), ReglesTactiques.taille(bete)):
		# ⚠️ Un corps qui ne tient pas là où on croyait : on le défait plutôt que de laisser un combattant membre
		# d'une bande sans être sur le plateau — les deux écrans ne diraient plus la même chose.
		if groupe != null:
			groupe.membres.erase(bete)
		return null
	if groupe == null:
		allies.append(bete)
	# ⭐ ELLE JOUE SON TOUR, ELLE AUSSI : une créature née en plein combat n'était pas dans la file d'initiative (elle
	# n'a pas été déployée), on l'y ajoute donc À LA FIN — et c'est `_ouvrir_la_main` qui décide QUI la joue.
	ordre.append(bete)
	_creer_les_images()
	_rafraichir_les_etiquettes()
	return bete


## OÙ POSER LA CRÉATURE D'UN POUVOIR D'INVOCATION (voir `faire_naitre_pres_de`).
##
## ⭐⭐⭐ LA PORTÉE, C'EST CELLE DE LA CAPACITÉ (demande de l'auteur, 21 déc. 2026), lue par la règle partagée que
## tout l'écran emploie déjà (`ReglesTactiques.portee_effective_d_une_capacite` : `range_squares` quand la fiche la
## chiffre, la bande `portee` à défaut). Les patrons d'IA, eux, ont leur règle à eux — 2-3 cases, écrite pour le
## classeur — et c'est `la_case_d_invocation` qui la porte.
##
## ⭐⭐ LES CASES VISÉES PASSENT D'ABORD : une case libre, dans la carte et à portée est prise telle quelle.
##
## ⭐⭐⭐ PUIS ON CHERCHE AUTOUR DE LA CASE VISÉE (correctif du 21 déc. 2026 — l'auteur avait vu « seul le premier
## apparaît au point ciblé, les suivants apparaissent à côté du lanceur »). C'est la VRAIE règle d'une invocation qui
## fait naître plusieurs créatures : la première prend la case cliquée, et les suivantes se serrent AUTOUR D'ELLE.
##
## ⚠️⚠️ LA PORTÉE A JUGÉ LA CASE VISÉE, PAS SES VOISINES : elle a dit « on peut invoquer jusqu'ici », et le clic a
## choisi où. Exiger la portée des créatures suivantes ferait qu'une invocation visée au bout de sa portée n'en ferait
## naître QU'UNE — exactement la perte de puissance que l'auteur a reprochée au classique. Elles restent donc dans la
## carte, sur des cases libres, et c'est le nombre de places autour de la visée qui décide combien arrivent.
##
## ⚠️ SANS CASE VISÉE (l'IA : `cases_visees` est vide), on cherche autour du LANCEUR — la règle d'avant, intacte, et
## c'est là que la portée de la capacité reprend tout son sens.
func _la_case_d_une_invocation(monstre: FicheEntite, capacite: FicheCapacite,
		cases_visees: Array[Vector2i]) -> Vector2i:
	if monstre == null or not plateau.est_posee(monstre):
		return AUCUNE_CASE
	var portee := maxi(1, ReglesTactiques.portee_effective_d_une_capacite(capacite))
	var origine := plateau.origine_de(monstre)
	var taille := plateau.taille_de(monstre)
	# ⚠️⚠️ UNE VISÉE HORS DE PORTÉE N'EST PAS UNE VISÉE : la portée a le dernier mot sur la case cliquée — c'est elle
	# qui autorise l'invocation —, et une visée écartée ne fait pas chercher ailleurs. Sans ce tri, une invocation
	# visée trop loin posait quand même ses créatures, collées à une case que la capacité n'atteignait pas.
	var visees: Array[Vector2i] = []
	for visee in cases_visees:
		if plateau.est_dans_la_carte(visee) \
				and plateau.distance_des_corps(origine, taille, visee, Vector2i.ONE) <= portee:
			visees.append(visee)
	# 1. LA CASE VISÉE ELLE-MÊME, quand elle est libre.
	for visee in visees:
		if _une_case_libre_pour_une_naissance(visee):
			return visee
	# 2. ⭐⭐⭐ PUIS AUTOUR DE LA CASE VISÉE, au plus près (distance 1, puis 2…).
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
	# ⚠️ RIEN AUTOUR DE LA VISÉE : on ne se rabat PAS sur le lanceur — ce serait de nouveau le défaut corrigé, et le
	# joueur verrait une créature à l'autre bout de sa portée. L'invocation fait naître une créature DE MOINS, et le
	# journal dit qu'il n'y avait plus de place (voir IaSpecifiques.resoudre_une_invocation).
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


## UNE CASE PRÊTE À ACCUEILLIR UNE CRÉATURE NAISSANTE : dans la carte, et libre pour un corps d'UNE case — la seule
## taille que cette naissance sache poser (voir `_faire_naitre_d_une_invocation`).
func _une_case_libre_pour_une_naissance(case: Vector2i) -> bool:
	if not plateau.est_dans_la_carte(case):
		return false
	return plateau.est_libre_pour(case, Vector2i.ONE, null, [] as Array[Vector2i])


## LA MÉTAMORPHOSE ET LA FUSION : la nouvelle forme prend LES CASES de l'ancienne (elle ne se téléporte pas au bout
## du plateau en changeant de forme), et l'ancienne quitte le terrain, image et étiquette comprises.
##
## ⚠️ ON RETIRE L'ANCIENNE AVANT DE POSER LA NOUVELLE : `plateau.retirer` efface TOUTES ses cases, corps entier — le
## faire après coup effacerait celles de la forme obtenue, qui sont exactement les mêmes.
## ⚠️ SI LA NOUVELLE FORME NE TIENT PAS LÀ (un ver plus gros qu'un asticot), on essaie de la CENTRER sur la carcasse
## d'avant ; si elle ne tient toujours pas, on remet tout en place et l'on rend null : le patron laisse alors tomber sa
## métamorphose, ce qui vaut mieux qu'un monstre perdu dans un mur.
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
		if not plateau.poser(nouvelle, avant, camp, taille) \
				and not plateau.poser(nouvelle, centre, camp, taille):
			plateau.poser(monstre, avant, camp, taille_avant)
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


## DEUX PENDANTS PEUVENT-ILS SE REJOINDRE POUR FUSIONNER ? Règle de l'auteur (17 déc. 2026) : « on l'exécute si elles
## sont dans un rayon de déplacement (6 cases) l'une de l'autre ».
##
## ⚠️ LE RAYON SE LIT SUR LA FICHE (`ReglesTactiques.points_de_mouvement`) et n'est donc PAS un 6 écrit ici : le jour où
## la vitesse d'un Zol Slug change, la fusion suit. On lit celle du PREMIER des deux — c'est son tour qui se joue.
## ⚠️ LA DISTANCE EST CELLE DES CARCASSES (`distance_des_corps`), comme partout sur ce plateau : deux créatures de 3×3
## qui se touchent sont à 1, pas à 3.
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


## UNE CRÉATURE CONSOMMÉE QUITTE LE TERRAIN (une mine qui explose, un pendant absorbé par une fusion) : ses CASES se
## rouvrent, son image et son étiquette s'en vont.
##
## ⚠️ À NE PAS CONFONDRE AVEC UNE CRÉATURE QUI TOMBE AU COMBAT (voir `_laisser_le_corps`) : celle-là RESTE sur ses
## cases, grisée, parce qu'un sort doit pouvoir la viser (demande de l'auteur, 16 déc. 2026). Ici la créature n'est pas
## tombée au champ d'honneur, elle a été consommée : elle libère la place.
func enlever_du_champ(monstre: FicheEntite) -> void:
	if monstre == null:
		return
	_effacer_le_corps(monstre)


## ⭐⭐⭐ EFFACER LE CORPS ET L'IMAGE D'UNE CRÉATURE : ses cases se libèrent, son image et son étiquette s'en vont.
##
## ⚠️ ON RETIRE LE CORPS ET L'IMAGE ENSEMBLE, jamais l'un sans l'autre : une image sans corps laisserait une créature
## qu'on voit sans pouvoir la toucher, et un corps sans image une case qui bloque sans qu'on sache pourquoi.
## ⚠️ `remove_child` AVANT `queue_free` : c'est la règle du projet, et elle évite qu'un nœud encore dans l'arbre soit
## retrouvé par le dessin ou par une boucle pendant la frame de sa destruction.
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
	# ⚠️ET SON SENS AVEC (22 déc. 2026) : le carnet ne garde pas la mémoire d'une créature qui a quitté le plateau.
	directions_animees.erase(monstre)


## LE TOUR D'UN MONSTRE : ⭐⭐⭐ IL JOUE COMME UN HÉROS (16 déc. 2026, demande de l'auteur : « l'ia des ennemis
## n'est pas implémentée pour leurs capacités spéciales… en classique ils les utilisent mais en tactique ils se
## contentent juste d'avancer et d'attaquer »).
##
## Deux décisions, prises AILLEURS et seulement appliquées ici :
##   • OÙ SE PLACER — `PosturesDeCombat` lit le KIT de la créature (le poids de ses pouvoirs, leur portée) et
##     dit si elle est À DISTANCE (elle tient alors 2 cases au moins), MÉLANGÉE ou AU CORPS À CORPS. C'est
##     `IaTactique.case_pour_attaquer` qui trouve la case, avec cette portée voulue pour minimum.
##   • CE QU'ELLE LANCE — `_choix_du_pouvoir`, qui lit LA RÈGLE COMMUNE AUX DEUX ÉCRANS
##     (`IaDeMonstre.pouvoir_du_tour` : soin d'abord, puis renfort, puis offensif, avec leurs seuils et le tirage
##     au POIDS), et ne lui ajoute que ce qui touche au plateau : l'atteinte en cases et la zone à poser.
##
## ⚠️⚠️ ON PASSE PAR LE CHEMIN DU JOUEUR (`pouvoir_choisi` puis `_lancer_sur`), jamais par un raccourci : la
## garde, les phrases, l'effet visuel, la dépense de l'action et la fin du combat sont donc EXACTEMENT les
## mêmes que quand un héros lance ce pouvoir. Une règle écrite deux fois finit toujours par diverger.
## ⚠️ `unite_active` est la créature pendant son tour : c'est le contrat de `_lancer_sur`, qui lance POUR elle.
func _jouer_le_monstre(monstre: FicheEntite) -> void:
	# ⚠️ LE SEUL TEMPS QUI RESTE ÉCRIT DANS SON TOUR : le battement avant qu'il se mette à jouer, pour qu'on ait le
	# temps de lire « Au tour de X ». Tout le reste attend le clic du joueur (voir `_attendre_le_clic`).
	await get_tree().create_timer(GameConstants.PAUSE_DE_L_IA).timeout
	if combat_fini or not is_instance_valid(self):
		return
	unite_active = monstre

	# ⭐⭐⭐ L'IA SPÉCIFIQUE D'ABORD, COMME DANS LE COULOIR (17 déc. 2026, retour de l'auteur : « L'IA de Lashiec est
	# vraiment buggée ! Peut être checker ia_specifique en mode tactique il doit y avoir un problème (en classique hier
	# il fonctionnait nickel) »).
	# ⚠️⚠️ ELLE N'ÉTAIT PAS APPELÉE ICI DU TOUT : un monstre à patron — Lashiec, Profound Darkness, les Xe-A-Thoul…
	# — jouait donc sur le plateau l'IA PAR DÉFAUT, celle de tout le monde, alors que le couloir lui donnait son
	# script. C'est exactement ce que l'auteur a vu : le même boss, bien vivant en classique, amorphe sur la grille.
	# ⚠️⚠️ LE `await` EST VOULU : un patron est une COROUTINE — il parle au journal, et cette porte attend le joueur.
	# Vrai = le tour est CONSOMMÉ, et c'est le patron qui l'a joué : c'est le même contrat que
	# `Combat._resoudre_action_monstre`. Faux = rien, ou rien de plus, et l'IA normale joue — le cas de tout monstre
	# sans script.
	if await IaSpecifiques.a_joue(self, monstre):
		# ⭐⭐⭐ LE PATRON AUSSI FINIT SON TOUR SUR UN CLIC, ET SUR UN SEUL (17 déc. 2026) : tout ce qu'il a raconté et
		# joué s'est déroulé d'un trait — ses lignes passent par `_attendre_le_repos`, qui laisse le champ libre à un
		# adversaire — et c'est ICI que le joueur reprend la main. C'est le même clic de fin de tour qu'un monstre
		# ordinaire, au même endroit du récit : « une action par tour » ne change pas parce qu'un script la joue.
		if is_instance_valid(self) and not combat_fini:
			await _attendre_le_clic()
		if is_instance_valid(self) and not combat_fini:
			_tour_suivant()
		return

	if _cible_la_plus_proche(monstre) == null:
		_tour_suivant()
		return

	# ⭐⭐⭐⭐⭐ PLUSIEURS ACTIONS STANDARD SI LA FICHE EN DONNE (11 janv. 2027) : la créature rejoue sa décision tant
	# qu'il lui reste une action payable — `actions = 1` par défaut redonne exactement un seul passage, comme avant.
	# ⚠️ La boucle est BORNÉE par les réserves de la fiche : une action gratuite qui ne consomme rien ne peut pas
	# faire tourner l'IA indéfiniment.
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

	# ⭐⭐⭐ LA FIN DE SON TOUR ATTEND AUSSI : c'est ce clic-là qui SÉPARE les monstres les uns des autres. Sans lui,
	# six créatures jouaient d'affilée et le joueur ne voyait qu'un feu d'artifice — le « sans repos » de l'auteur.
	if is_instance_valid(self) and not combat_fini:
		await _attendre_le_clic()
	if is_instance_valid(self) and not combat_fini:
		_tour_suivant()


## ⭐⭐⭐⭐⭐ L'IA PEUT-ELLE ENCORE PAYER QUELQUE CHOSE CE TOUR-CI ? (11 janv. 2027) C'est la question de la boucle du
## tour d'un monstre : une action standard disponible, OU une capacité d'un autre type (mineure, mouvement, gratuite)
## encore lançable. Sans ce garde, une créature à `minor_actions = 1` ferait une seconde décision pour rien.
func _l_ia_peut_encore_agir(monstre: FicheEntite) -> bool:
	if monstre == null:
		return false
	var mouvement_disponible := not monstre.mouvement_utilise
	if ActionsDeCombat.peut_payer_l_action(monstre, GameConstants.TypeAction.STANDARD, mouvement_disponible):
		return true
	for entree in ActionsDeCombat.actions_possibles(monstre):
		if not bool(entree.get("utilisable", true)):
			continue
		var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(entree)
		if type_action == GameConstants.TypeAction.STANDARD:
			continue
		if ActionsDeCombat.peut_payer_l_action(monstre, type_action, mouvement_disponible):
			return true
	return false


## ⭐⭐⭐⭐⭐ UNE ACTION DU MONSTRE (11 janv. 2027) : le corps de l'ancien tour, extrait pour être rejoué une fois par
## action disponible. Rend VRAI quand quelque chose a été joué (pour que la boucle continue si une action reste),
## FAUX quand il n'y avait rien à faire — la boucle s'arrête alors, comme l'ancien tour s'arrêtait.
func _jouer_une_action_de_monstre(monstre: FicheEntite) -> bool:
	var cible := _cible_la_plus_proche(monstre)
	if cible == null:
		return false

	# ⭐⭐⭐ LE POUVOIR SE CHOISIT AVANT DE SE PLACER : c'est SA portée qui dit jusqu'où la créature a le droit
	# de s'éloigner. L'ancien appel passait l'allonge de contact en maximum ET la portée voulue en minimum — un
	# maximum PLUS PETIT que le minimum, donc AUCUNE case « à portée » : la créature fonçait au contact et ne
	# lançait jamais rien (bug vu par l'auteur : « les tech-user ont juste avancé et utilisé aucune capacité »).
	var choix := _choix_du_pouvoir(monstre)
	var portee_utilisable := _portee_de(monstre)
	if not choix.is_empty():
		portee_utilisable = maxi(portee_utilisable, _portee_d_un_pouvoir(choix["capacite"]))

	var points := ReglesTactiques.points_de_mouvement(monstre)
	var voulue := PosturesDeCombat.portee_voulue(monstre)
	# ⭐⭐⭐ LA POSTURE HYBRIDE SE PLACE POUR COUVRIR, PAS POUR S'ÉLOIGNER (17 déc. 2026, règle de l'auteur : « comme
	# lashiec, elle ne cherche pas forcément à reculer mais cherche à se placer pour inclure le maximum d'adversaire
	# dans ses attaques de zone »). ⚠️ ELLE SEULE : un corps à corps se rapproche et un ranged reste loin, et c'est
	# `case_pour_attaquer` qui les sert, avec la portée voulue de leur posture.
	# ⚠️⚠️ ET SI ELLE NE COUVRE RIEN DE MIEUX, ELLE N'EST PAS PLACÉE DU TOUT : `case_qui_couvre_le_plus` rend
	# `(-1, -1)`, et c'est le placement ordinaire qui reprend la main — sinon un hybride au contact cesserait
	# d'avancer pour frapper, ce qui serait un autre défaut.
	# ⚠️ UN MONSTRE QUI A DÉJÀ DÉPENSÉ SON DÉPLACEMENT NE SE DÉPLACE PLUS À SA SECONDE ACTION (11 janv. 2027).
	var ou := Vector2i(-1, -1)
	if not monstre.mouvement_utilise:
		if PosturesDeCombat.posture_de(monstre) == PosturesDeCombat.Posture.HYBRIDE:
			var ses_zones := _les_zones_d_attaque_de(monstre, choix)
			ou = IaTactique.case_qui_couvre_le_plus(
				plateau, monstre, points, Callable(self, "_couverture_depuis").bind(monstre, ses_zones)
			)
			# ⭐⭐⭐ ET ON LE DIT (leçon du 13 déc., redite pour l'IA : un choix silencieux fait croire à un jeu bloqué).
			# C'est aussi la ligne qui permet de VÉRIFIER la règle en regardant jouer : elle donne la case de départ, la
			# case d'arrivée et ce que chacune couvre.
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
		# ⚠️⚠️⚠️ ON N'ATTEND PAS LA FIN DE L'ANIMATION POUR JOUER (14 déc. 2026). C'est ce qui gelait le jeu :
		# le tour attendait un signal de fin de marche, et quand il n'arrivait pas, le tour ne se terminait
		# JAMAIS — « Au tour de X », créature immobile, pour toujours. Une pause fixe suffit à laisser voir le
		# déplacement, et elle ne peut pas se bloquer : c'est le tour qui commande, jamais l'image.
		# ⭐⭐⭐ SE DÉPLACER EST UNE ACTION COMME UNE AUTRE (16 déc. 2026) — et ⚠️⚠️ DEPUIS LE 17 DÉC. ELLE NE
		# DEMANDE PLUS RIEN À ELLE SEULE POUR UN ADVERSAIRE : c'est la fin de son tour qui s'arrête, une fois, pour
		# qu'il voie OÙ la créature s'est posée ET ce qu'elle a fait. Le joueur n'a donc plus à cliquer entre la
		# marche et le coup, ce que l'auteur a réclamé (« un seul clic à la fin de son tour »).
		await _attendre_le_repos()
		if combat_fini or not is_instance_valid(self):
			return true

	# ⚠️ APRÈS LE DÉPLACEMENT, ON REDEMANDE : une position plus proche peut ouvrir une capacité plus forte, et
	# une position choisie pour un pouvoir à longue portée peut en fermer une. Le choix appartient au lieu où
	# l'on est, jamais à celui d'où l'on vient.
	choix = _choix_du_pouvoir(monstre)
	var pouvoir: FicheCapacite = choix.get("capacite")
	_tracer_la_decision(monstre, cible, pouvoir, voulue)

	# ⭐⭐⭐ SON POUVOIR AVANT SON COUP : `_lancer_sur` fait le reste (garde, phrases, effet visuel, dépense de
	# l'action, fin du combat) et ne fait PAS passer le tour : on s'en charge après.
	if pouvoir != null:
		pouvoir_choisi = {"capacite": pouvoir}
		# ⭐⭐⭐ « EST-CE QUE J'AI AGI ? » — LA SEULE QUESTION QUI DÉCIDE SI LE TOUR S'ARRÊTE LÀ (16 déc. 2026).
		# ⚠️⚠️ ELLE SE LIT SUR CE QUE L'ÉCRAN RÉPOND, jamais sur `pouvoir_choisi` : celui-ci est vidé par la DÉPENSE
		# de l'action, donc il est aussi vide après un pouvoir LANCÉ qu'après un pouvoir REFUSÉ. L'ancien garde
		# croyait donc qu'aucun pouvoir n'était parti — y compris quand un l'était — et la créature retombait sur
		# ses coups APRÈS son pouvoir : DEUX ACTIONS DANS LE MÊME TOUR, ce que l'auteur a vu (« Legeon sur le groupe »,
		# puis « Thunder halbert sur Chaz »).
		var parti := false
		var ancre := Vector2i(-1, -1)
		if _le_pouvoir_vise_une_zone(pouvoir):
			# ⭐⭐⭐ UNE ZONE SE POSE SUR UNE CASE, et c'est `_poser_la_zone` — donc `_lancer_sur` — qui fait tout
			# le reste : c'est le chemin du joueur, à la ligne près. L'ancre vient de la règle qui rentabilise
			# (le plus d'ennemis, sans sacrifier les siens).
			ancre = _placement_de_zone(monstre, pouvoir)
			if ancre == Vector2i(-1, -1):
				# ⭐⭐⭐ ON LE DIT (16 déc. 2026 — passe de l'auteur sur les choix de l'IA : « j'ai fait un test avec
				# Lashiec et il y a eu un tour où il n'a rien fait »). ⚠️⚠️ VOICI LE TOUR SILENCIEUX, ET IL EST
				# MESURÉ : le pouvoir a été choisi AVANT le déplacement (c'est sa portée qui dit jusqu'où aller),
				# et depuis la NOUVELLE case sa zone ne se pose plus nulle part — un allié dedans, le relief, ou
				# simplement la fin de sa course. Le pouvoir s'oubliait alors en silence et la créature perdait
				# son tour sans un mot, ce qui fait croire à un jeu bloqué (la leçon du 13 déc., redite ici).
				# ⭐ La phrase est celle du refus voisin, mot pour mot : les deux disent la même chose.
				_dire(
					"%s garde %s pour plus tard : aucune case ne prend sa zone d'ici."
					% [_nom_colore(monstre), JournalDeCombat.nom_de_capacite(pouvoir.nom)]
				)
				pouvoir_choisi = {}
			else:
				parti = _poser_la_zone(ancre)
		elif _cibles_a_portee_par_le_pouvoir(monstre, pouvoir).is_empty():
			# ⚠️ AUCUNE CIBLE À SA PORTÉE DEPUIS ICI : on le DIT (leçon du 13 déc. : le silence fait croire à un
			# jeu bloqué), et on ne dépense rien — la créature frappera si elle est au contact.
			_dire(
				"%s garde %s pour plus tard : aucune cible à %d cases ou moins."
				% [
					_nom_colore(monstre),
					JournalDeCombat.nom_de_capacite(pouvoir.nom),
					_portee_d_un_pouvoir(pouvoir)
				]
			)
			pouvoir_choisi = {}
		else:
			# ⭐⭐⭐ QUAND LA CAPACITÉ SE POSE SUR SOI OU SUR UN ALLIÉ — un soin, un renfort — C'EST LE CHOIX QUI DIT
			# QUI ELLE PREND, et il le sait : c'est lui qui a trouvé le blessé (voir IaDeMonstre.pouvoir_du_tour,
			# priorités 1 et 2). ⚠️⚠️ AVANT, CET ÉCRAN VISAIT TOUJOURS l'ennemi le plus proche : un soin partait donc
			# sur un adversaire, se faisait refuser par la garde du pouvoir, et la créature perdait son tour — la
			# règle du couloir (« un monstre qui ne lance rien peut quand même sauver un allié mourant ») ne pouvait
			# pas s'appliquer ici.
			# ⭐⭐⭐ ON VISE CE QUE LE CHOIX A RETENU, ET PAS « L'ENNEMI LE PLUS PROCHE » (17 déc. 2026 — retour de
			# l'auteur : « lashiec a tenté encore une fois un deathspell sur wren alors que celui-ci est immunisé
			# (l'IA est censé tester les résistances pour choisir ses cibles) »).
			# ⚠️⚠️ LE MAILLON MANQUANT ÉTAIT ICI, ET NULLE PART AILLEURS : `_cibles_a_portee_par_le_pouvoir` écarte
			# DÉJÀ ce qui ne répond pas au pouvoir (`ReglesCombat.la_cible_repond_au_pouvoir`, la règle du classeur
			# sur l'ÉLÉMENT DE TOUCHE) — le CHOIX était donc juste, et c'est l'ÉCRAN qui le défaisait en re-ciblant
			# sur le plus proche. Un pouvoir choisi pour un héros qui répond partait ainsi sur celui qui n'y répond
			# pas, dès qu'il était un peu plus près.
			# ⭐ La règle de rechange ne sert plus que si le choix n'a rien donné du tout (une cible morte entre
			# le choix et le tir) : elle garde l'écran vivant là où il n'y aurait plus rien à lancer.
			# ⚠️ Et c'est EXACTEMENT ce que fait l'écran classique : il applique `choix["cibles"]` tel quel
			# (voir combat.gd, `calculer_action_ia`). Une règle, deux écrans.
			var vise: Array[FicheEntite] = choix.get("cibles", [])
			parti = _lancer_sur(vise if not vise.is_empty() else ([cible] as Array[FicheEntite]))
		pouvoir_choisi = {}
		if parti:
			return true
		pouvoir_choisi = {}
	elif not _cibles_a_portee(monstre).has(cible):
		_dire("%s avance vers %s." % [_nom_colore(monstre), _nom_colore(cible)])

	if _cibles_a_portee(monstre).has(cible):
		return await _porter_ses_coups(monstre, cible)
	return false


## ⭐⭐⭐ POURQUOI LA CRÉATURE FAIT CE QU'ELLE FAIT (demande de l'auteur : « il n'y a eu aucun message dans la
## console »). C'est la leçon du 13 déc. appliquée à l'IA : un refus silencieux fait croire à un jeu bloqué, et
## un monstre qui avance sans rien lancer est exactement ce silence-là. La ligne part donc dans le journal ET
## dans la console, avec tout ce qui a servi à décider.
func _tracer_la_decision(
	monstre: FicheEntite, cible: FicheEntite, pouvoir: FicheCapacite, portee_voulue: int
) -> void:
	var posture := str(PosturesDeCombat.Posture.keys()[PosturesDeCombat.posture_de(monstre)])
	if pouvoir == null:
		print(
			"[IA] %s (%s, portée voulue %d) : aucun pouvoir lançable d'ici — il avancera et frappera s'il peut."
			% [monstre.nom, posture, portee_voulue]
		)
		return
	# ⚠️ LA MÊME MESURE QUE LA DÉCISION (16 déc. 2026) : ce relevé se lisait de COIN À COIN, et il annonçait donc
	# une distance plus grande que celle que l'IA venait de juger (« cible à 3 cases » alors qu'elle la touchait) —
	# un relevé qu'on croit est un relevé qui mesure comme la décision qu'il raconte.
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


## ⭐⭐⭐ QUI CE POUVOIR PEUT PRENDRE DEPUIS LÀ OÙ LA CRÉATURE SE TROUVE — le pendant exact de ce que l'écran fait
## pour le joueur, mais sans passer par une sélection à la souris : on regarde les occupants du plateau et on
## garde ceux du camp adverse, vivants, à portée du pouvoir.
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
		# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : une créature d'un autre type n'est pas une
		# cible de ce pouvoir, même si elle est du camp adverse et à portée.
		if not cap.accepte_l_entite(autre):
			continue
		# ⚠️⚠️ LA DISTANCE DES CORPS, PAS CELLE DES ORIGINES (16 déc. 2026 — voir la même correction dans
		# `_le_pouvoir_part_d_ici`, qui portait l'aberration identique) : de coin à coin, un grand corps
		# croyait sa cible plus loin qu'elle ne l'est.
		var ecart := plateau.distance_des_corps(
			mienne, plateau.taille_de(monstre), plateau.origine_de(autre), plateau.taille_de(autre)
		)
		# ⭐⭐ UN POUVOIR A SON MINIMUM AUSSI (24 déc. 2026, mode stratégique) : une capacité peut déclarer
		# `range_squares_min` comme une arme, et l'IA ne doit alors pas la viser de trop près — même porte que pour
		# l'arme (`_le_minimum_du_pouvoir`), donc une seule lecture pour les deux.
		if ecart < _le_minimum_du_pouvoir(cap) or ecart > portee:
			continue
		# ⭐⭐⭐ ON N'Y MET PAS CE QUI NE RÉPOND PAS AU POUVOIR (16 déc. 2026, bug de ciblage signalé par l'auteur :
		# « il a tenté un deathspell sur un personnage immunisé »). ⚠️ LA RÈGLE EST CELLE DU CLASSEUR, et elle se
		# DEMANDE à la couche partagée : `ReglesCombat.la_cible_repond_au_pouvoir` interroge l'ÉLÉMENT DE TOUCHE du
		# pouvoir (celui du jet), jamais celui de ses dégâts — DeathSpell touche par le Bio alors que son effet est
		# une mort.
		# ⭐ Cette fonction est celle de l'IA (voir `_choix_du_pouvoir`) : une créature insensible ne compte donc pas
		# comme une cible, et « aucune cible » veut dire ce qu'il dit.
		if not regles.la_cible_repond_au_pouvoir(monstre, cap, autre):
			continue
		prises.append(autre)
	return prises


## ⭐⭐⭐ LE POUVOIR QU'ELLE LANCE — LA DÉCISION EST CELLE DU COULOIR, ET ELLE EST ÉCRITE UNE SEULE FOIS (20 déc.
## 2026, demande de l'auteur : « la sélection des pouvoirs et les déplacements de l'IA sont les seules choses qui
## changent en mode tactique, ainsi que la zone d'application de ces pouvoirs, mais les modes de calculs/limitations
## etc n'ont aucune raison d'être différents ! »).
##
## ⭐⭐⭐ ELLE VIT MAINTENANT DANS `Engine/combat/ia_de_monstre.gd`, et LES DEUX ÉCRANS LA LISENT : les priorités du
## classeur (soin d'abord, puis renfort, puis offensif, avec leurs seuils et le tirage AU POIDS), le tirage `ai_bit`
## de la créature et la mémoire d'un renfort déjà posé n'existent qu'à cet endroit. ⚠️⚠️ AVANT, CET ÉCRAN PRENAIT LE
## PLUS FORT POIDS À CHAQUE TOUR, sans les priorités ni les seuils : le MÊME monstre ne jouait donc pas le même jeu
## selon l'écran, ce que l'auteur a vu (« en mode tactique il utilisait direct ses pouvoirs »).
##
## ⚠️⚠️ CE QUI RESTE ICI, ET QUI DOIT Y RESTER : ce qui touche au PLATEAU seul. Trois portes, pas une de plus —
## l'atteinte (`_le_pouvoir_part_d_ici`), les cibles d'un pouvoir (`_cibles_a_portee_par_le_pouvoir`) et un blessé du
## même camp (`IaDeMonstre.allie_le_plus_blesse`).
##
## ⭐⭐ LES ZONES SONT DU LOT, mais seulement les CENTRÉES (`BURST`, `EXPLOSION`) : ce sont les seules dont la case
## visée est TOUT le choix (voir `_placement_de_zone`). Les formes DIRECTIONNELLES (cône, ligne, mur, blast) demandent
## une ORIENTATION, que le joueur donne à la souris et à la touche R — l'IA n'a pas encore de viseur : elles sont donc
## écartées plutôt que tirées au hasard. C'est la « zone d'application » que l'auteur laisse au plateau.
##
## Rend le choix de `IaDeMonstre.pouvoir_du_tour` — `{ "capacite", "cibles", "sur_allie" }` — ou un dictionnaire vide :
## la créature avance et frappe (voir `_porter_ses_coups`).
func _choix_du_pouvoir(monstre: FicheEntite) -> Dictionary:
	return IaDeMonstre.pouvoir_du_tour(
		regles,
		monstre,
		# ⭐⭐⭐ LA LISTE DE L'IA, ET NON CELLE DU MENU (16 déc. 2026). `get_capacites_utilisables` écarte une capacité
		# que la créature ne peut PAS PAYER — sa documentation dit déjà « du menu de magie, de la liste des capacités
		# utilisables, des attaques de base ET DE L'IA ». L'ancienne liste d'ici était celle qu'on AFFICHE
		# (`get_capacites_a_proposer_en_combat`, qui suit GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES) : le jour
		# où ce réglage s'allume pour le joueur, l'IA choisissait sans lui un sort impayable et perdait son tour sur un
		# refus. Le refus d'affichage n'a jamais été un verrou d'IA.
		monstre.get_capacites_utilisables(),
		func(c: FicheCapacite) -> bool: return _le_pouvoir_part_d_ici(monstre, c),
		func() -> FicheEntite: return IaDeMonstre.allie_le_plus_blesse(_vivants_du_camp_de(monstre), 0.40),
		func(c: FicheCapacite) -> Array: return _cibles_a_portee_par_le_pouvoir(monstre, c)
	)


## ⭐⭐⭐ CE POUVOIR PEUT-IL PARTIR D'OÙ LA CRÉATURE SE TROUVE ? C'est la porte de l'atteinte, et c'est TOUT ce que le
## plateau ajoute à la décision commune : ici, une distance se compte en CASES, et une zone se pose sur une case.
##
## ⚠️⚠️ LA DISTANCE EST CELLE DES CORPS, PAS CELLE DES ORIGINES (16 déc. 2026 — aberration mesurée : `plateau.distance`
## compte de COIN À COIN, si bien que la cible collée au flanc d'un grand corps était comptée une ou deux cases plus
## loin qu'elle ne l'est ; la créature croyait son pouvoir hors de portée et ne lançait rien alors que son CORPS la
## touchait). C'est la mesure que prennent déjà la mêlée, le ciblage du joueur et le refus expliqué.
func _le_pouvoir_part_d_ici(monstre: FicheEntite, capacite: FicheCapacite) -> bool:
	if capacite == null:
		return false
	if _le_pouvoir_vise_une_zone(capacite):
		# ⚠️ TOUTES LES FORMES, DIRECTIONNELLES COMPRISES depuis le 16 déc. 2026 (voir `_placement_de_zone`) : un
		# cône, une ligne ou un blast se placent aussi, puisque leur case visée donne leur orientation.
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


## ⭐⭐⭐ OÙ POSER LA ZONE : LA CASE QUI RENTABILISE LE PLUS (demande de l'auteur : « on cherche à cibler le
## maximum d'ennemis pour rentabiliser »). On essaie TOUTES les cases que le pouvoir peut atteindre, on compte
## ce que chacune prendrait, et c'est `ChoixDesPouvoirs.meilleure_zone` qui tranche — le plus d'ennemis, puis le
## moins d'alliés, et le refus net si rien ne vaut le coup.
##
## ⭐⭐ LES ALLIÉS RÉSISTANTS NE PÈSENT PAS CONTRE (règle de l'auteur : « encore plus si jamais ses alliés sont
## résistants aux dégâts de ce pouvoir ») : c'est `ChoixDesPouvoirs.resiste_un_allie` qui le dit, sur le
## dictionnaire `resistances` de la fiche, et c'est la RÈGLE qui tranche avec les trois comptes (ennemis, alliés,
## alliés résistants) — voir `meilleure_zone`.
##
## ⚠️⚠️ LE TYPE DE DÉGÂTS DU POUVOIR SE LIT SUR SA FICHE (`FicheCapacite.get_element_declare`), et surtout PAS
## par les règles du d100 : `element_effectif` d'un pouvoir qui porte l'élément de l'arme passe par
## `attaquer_avec_arme()`, qui LANCE LES DÉS. Une décision de placement ne doit pas décaler la suite des tirages
## — c'est le piège de la portée, et la raison d'être de ce lecteur-là.
## Rend Vector2i(-1, -1) quand aucun placement ne vaut le coup — la créature renonce et garde son tour.
##
## ⭐⭐⭐ ELLE PLACE TOUTES LES FORMES, DIRECTIONNELLES COMPRISES (16 déc. 2026, correction de l'auteur) : « sur le
## plateau thunder halbert normalement a une zone d'action, elle cible tout ceux qui sont dans la zone pas tout le
## groupe. C'est la différence entre le tactique et le classique on n'utilise pas le même système de ciblage ».
## ⚠️⚠️ LA CASE VISÉE NE VEUT PAS DIRE LA MÊME CHOSE SELON LA FAMILLE, et c'est la règle des formes qui le dit
## (voir ReglesTactiques.cases_d_une_forme) :
##   • une zone CENTRÉE (burst, explosion) se pose AUTOUR de la case visée — c'est son centre, et le nombre de
##     créatures prises est tout le choix ;
##   • une zone DIRECTIONNELLE (cône, ligne, blast) PART DU LANCEUR : la case visée ne donne que la DIRECTION. On
##     essaie donc les cases accessibles, et chacune est une orientation possible — un cône qui vise à l'ouest ne
##     prend pas ce qui est à l'est. Le MUR est le seul à écouter la direction imposée (sa rotation au clic droit,
##     voir `_direction_du_mur`), parce qu'il se POSE.
## ⚠️ C'est pour ça que cette fonction passait avant par `_est_une_zone_centree` et écartait les formes
## directionnelles : l'IA n'avait pas de viseur pour elles. Elle en a un maintenant, et c'est cette même boucle.
## ⭐⭐⭐ LES ATTAQUES DE ZONE DONT CETTE CRÉATURE DISPOSE CE TOUR : celle que le choix du tour lui a donnée, ET ses
## attaques de base. ⚠️⚠️ LES ATTAQUES DE BASE NE SONT PAS UN DÉTAIL : Lashiec ne frappe qu'avec son Thunder halbert,
## qui est un cône — sans elles, sa posture hybride n'aurait RIEN à couvrir les tours où son tirage ne lui donne aucun
## pouvoir. C'est la même source que `_portee_de` (le maximum de l'arme et des attaques de base).
func _les_zones_d_attaque_de(monstre: FicheEntite, choix: Dictionary) -> Array:
	var zones: Array = []
	var choisie: FicheCapacite = choix.get("capacite")
	if choisie != null and _le_pouvoir_vise_une_zone(choisie):
		zones.append(choisie)
	for attaque in monstre.get_attaques_de_base():
		if attaque != null and _le_pouvoir_vise_une_zone(attaque) and not zones.has(attaque):
			zones.append(attaque)
	return zones


## ⭐⭐⭐ COMBIEN D'ADVERSAIRES CETTE CASE PERMETTRAIT DE COUVRIR — LA NOTE QUE DEMANDE LA POSTURE HYBRIDE (17 déc.
## 2026). C'est l'écran qui répond, parce que lui seul sait ce qu'une attaque touche : `IaTactique` ne connaît que
## la géométrie du déplacement.
##
## ⚠️⚠️ LA CASE EST LE PREMIER PARAMÈTRE, ET CE N'EST PAS UN HASARD : cette porte est passée à `IaTactique` en
## `Callable.bind(monstre, zones)`, et `bind` ajoute ses arguments APRÈS ceux de l'appel (`note.call(cellule)`) —
## la case doit donc être celle qui vient de l'appel, c'est-à-dire la première.
##
## ⚠️⚠️ CHAQUE ENNEMI EST VISÉ À SA CASE, avec la MÊME forme que celle que le lanceur poserait (`ReglesTactiques.
## cases_d_une_forme`) : « combien d'adversaires ma meilleure attaque de zone attrape-t-elle si je me tiens là ? ».
## C'est la question de l'auteur (« inclure le maximum d'adversaire dans ses attaques de zone »), et elle se mesure
## avec l'outil du jeu, jamais avec une formule inventée.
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
			if ancre == Vector2i(-1, -1) or PlateauTactique.distance(cellule, ancre) > portee:
				continue
			couverts = maxi(couverts, _ennemis_touches_par(cap, monstre, cellule, ancre))
	return couverts


## Combien d'adversaires une zone visant `ancre` toucherait-elle si la créature se tenait sur `cellule` ?
## ⚠️ On compte par CASE D'ORIGINE du corps, comme `_placement_de_zone` : la même mesure sert au choix du
## placement et à celui de la zone, sinon les deux se contrediraient.
func _ennemis_touches_par(
	cap: FicheCapacite, monstre: FicheEntite, cellule: Vector2i, ancre: Vector2i
) -> int:
	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, cap.taille_de_zone, ancre, cellule, _direction_du_mur()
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
	# ⚠️ LU UNE SEULE FOIS, avant les boucles : c'est le même élément pour toutes les cases et tous les alliés.
	var element: GameConstants.TypeDegats = cap.get_element_declare(monstre)
	# ⚠️ LA VISÉE d'une zone, et non sa portée d'action (voir `_portee_de_visee_d_une_zone`) : c'est ce qui permet
	# à un cône ou une ligne de recevoir une DIRECTION même quand la fiche déclare 0.
	var portee := _portee_de_visee_d_une_zone(cap)
	var candidats: Array = []
	for x in range(plateau.largeur):
		for y in range(plateau.hauteur):
			var ancre := Vector2i(x, y)
			if plateau.distance(mienne, ancre) > portee:
				continue
			var cases := ReglesTactiques.cases_d_une_forme(
				cap.forme_de_zone, cap.taille_de_zone, ancre, mienne, _direction_du_mur()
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
					# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : ce que le pouvoir ne peut pas
					# prendre ne compte ni comme ennemi ni comme allié dans le choix de la case.
					if not cap.accepte_l_entite(autre):
						continue
					if autre == monstre or plateau.camp_de(autre) == plateau.camp_de(monstre):
						allies += 1
						# ⭐⭐ UN ALLIÉ QUI RÉSISTE AU TYPE DE DÉGÂTS DU POUVOIR NE PÈSE PAS CONTRE (règle de
						# l'auteur : « encore plus si jamais ses alliés sont résistants aux dégâts de ce
						# pouvoir »). La résistance vit dans le dictionnaire de la fiche — voir FicheEntite.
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
## LES EFFETS DE LA CASE OÙ L'ON SE TIENT (23 déc. 2026)
## ==============================================================================
## ⭐⭐⭐⭐⭐ LE SOL PORTE SES EFFETS, ET LES REPREND (ses mots : « une ressource où je peux mettre un effet
## statique : effet appliqué à l'unité qui se tient sur la case »). ⚠️⚠️ C'EST ICI QUE SE JOUE TOUT LE BRANCHEMENT,
## ET IL TIENT EN DEUX APPELS : ce que la case déclare est lu par `EffetsDuTerrain` (qui ne connaît ni écran ni
## combattant), les effets sont jugés par `ApplicationEffets` (le chemin du piège, du sort et de l'autel), et
## l'écran ne fait que dire les phrases.
##
## ⚠️ APPELÉ À CHAQUE PAS **ET** AU DÉBUT DE CHAQUE TOUR : c'est idempotent (voir `EffetsDuTerrain.rafraichir_le_sol`),
## et c'est le début de tour qui rattrape le DÉPLOIEMENT — là, personne ne « marche » sur sa case.
func _rafraichir_le_sol(unite: FicheEntite) -> void:
	if unite == null or plateau == null:
		return
	for phrase in effets_du_terrain.rafraichir_le_sol(unite, plateau, regles):
		_dire(phrase)


## ⭐⭐⭐⭐⭐ L'ÉVÉNEMENT D'UNE CASE, UNE SEULE FOIS PAR COMBAT (ses mots : « un effet unique (première unité
## arrivée) ») — ET DANS CET ORDRE : **LE SCRIPT D'ABORD, LES EFFETS ENSUITE** (sa consigne, mot pour mot).
##
## ⚠️⚠️ C'EST L'ÉCRAN QUI TIENT L'ORDRE **ET** LA MÉMOIRE, et c'est voulu : lui seul peut jouer un script (il
## attend des phrases, il fait naître des unités, il parle au joueur) et poser une QUESTION au joueur. La règle,
## elle, ne sait que ce que la case déclare — le partage est le même que partout dans ce projet.
##
## ⚠️ LA CASE EST MARQUÉE AVANT QUE QUOI QUE CE SOIT SOIT JOUÉ : un événement qui fait arriver des renforts ne
## doit pas se rejouer parce qu'un effet a échoué derrière, et une dalle qui tue sa victime ne tue pas la suivante.
## C'est exactement ce que « une seule fois » veut dire.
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

	# 2. PUIS LES EFFETS DE LA CASE. ⭐⭐ Et pour un OBJET, on demande AVANT : c'est la seule façon de proposer au
	#    joueur de jeter quelque chose plutôt que de lui laisser découvrir un objet resté par terre.
	await _faire_de_la_place_pour_les_objets(unite, case_visee)
	for phrase in effets_du_terrain.appliquer_l_evenement(unite, plateau, regles):
		_dire(phrase)


## ⭐⭐⭐⭐⭐ LE SCRIPT D'ÉVÉNEMENT D'UNE CASE (23 déc. 2026) : son NOM est écrit sur la fiche du TYPE DE TERRAIN,
## et c'est le carrefour des patrons qui le joue — `Engine/patrons/patrons_de_mission.gd`, le même que les
## événements d'une mission, avec le déclencheur `UNE_CREATURE_ARRIVE` (« une créature arrive sur une case »,
## le libellé de GameConstants).
##
## ⚠️⚠️ ON L'ATTEND (`await`), comme tout patron de ce projet : ce sont des COROUTINES — un script écrit au
## journal, attend le clic du joueur, ou fait naître des unités (voir `IaSpecifiques`, dont c'est le contrat).
## C'est aussi pour cela que l'écran s'en occupe et non la règle des effets, qui n'a aucun écran sous la main.
##
## ⚠️ UN NOM QUE LE MOTEUR NE CONNAÎT PAS NE FAIT RIEN, MAIS LE DIT : un événement qu'on croit armé et qui ne se
## joue pas est exactement le silence que ce projet refuse depuis le 13 déc. 2026.
##
## ⭐⭐ LE CONTEXTE EST UN DICTIONNAIRE, ET C'EST TOUT CE QU'UN PATRON REÇOIT (sa doctrine : « chaque déclencheur
## y met ce qu'il sait ») : l'unité, la case, le plateau, l'écran — par qui un patron écrit au journal et fait
## naître ce qu'il veut — et le type de terrain, qui porte le décor et la couleur de la case.
func _jouer_le_script_du_sol(unite: FicheEntite, case_visee: Vector2i) -> void:
	var nom_du_script := EffetsDuTerrain.script_de(plateau, case_visee)
	if nom_du_script.is_empty():
		return
	if not PatronsDeMission.est_connu(nom_du_script):
		_dire("La case %s déclenche « %s », un événement que le moteur ne connaît pas encore." % [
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
## ⭐⭐⭐⭐⭐ ELLE VIENT DE L'AUTEUR, MOT POUR MOT (23 déc. 2026) : « si le sac est plein (ou personnage en surcharge
## en d20) peut-on proposer de jeter au choix un des objets du sac (ou l'objet offert) ? ». OUI — et c'est la
## fenêtre ci-dessous.
##
## ⚠️⚠️ LA QUESTION SE POSE AVANT QUE L'OBJET SOIT DONNÉ, ET C'EST TOUT L'INTÉRÊT : jeter un objet APRÈS serait un
## remords. La règle (`Charge.peut_recevoir`) ne fait ensuite que constater la place libérée.
##
## ⭐⭐ CE QU'ON PEUT JETER : les objets du sac qui l'acceptent (`FicheItem.droppable` — un objet de quête ne se
## jette pas), et **l'objet offert lui-même**, qui est la réponse « non merci ». ⚠️ Un objet ÉQUIPÉ n'est pas dans
## le sac et n'est jamais proposé : on ne se déshabille pas pour ramasser un caillou.
##
## ⚠️ ELLE RESTE SYNCHRONE QUAND ELLE N'A RIEN À DEMANDER — ce qui garde les essais du tour synchrones, comme
## `_ouvrir_le_tour` (le même contrat, et pour la même raison).

## Les objets qu'on peut jeter dans ce sac, dans l'ordre où le sac les porte. Pure : c'est ce que la fenêtre
## affiche, et c'est aussi ce qu'un essai peut lire sans ouvrir quoi que ce soit.
func _les_objets_jetables(unite: FicheEntite) -> Array[FicheItem]:
	var jetables: Array[FicheItem] = []
	if unite == null:
		return jetables
	for objet_du_sac in unite.inventaire:
		var item: FicheItem = objet_du_sac
		if item != null and item.droppable:
			jetables.append(item)
	return jetables


## LA QUESTION ELLE-MÊME, POUR CHAQUE OBJET QUE LA CASE OFFRE : on ne demande que s'il n'y a pas la place, et on
## laisse tomber sans un mot dans le cas contraire (le cas ordinaire, et celui de tout le jeu d'aujourd'hui).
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


## Ouvre la fenêtre, et rend la main quand le joueur a répondu — OU quand il l'a refermée : renoncer est une
## réponse, et une partie ne se bloque jamais sur une question.
##
## ⚠️ ON ATTEND LA FERMETURE ET NON LE CHOIX : la fenêtre se referme aussi quand on clique à côté, et c'est ce
## « non merci » qu'on veut entendre. Le choix, lui, s'écrit dans `_objet_a_jeter` avant que la fenêtre se referme.
func _proposer_de_jeter(unite: FicheEntite, objet_offert: FicheItem) -> void:
	_objets_jetables = _les_objets_jetables(unite)
	_objet_a_jeter = null
	_unite_qui_prend = unite
	var fenetre := PopupMenu.new()
	fenetre.name = "QueJetteTOn"
	for i in _objets_jetables.size():
		fenetre.add_item("Jeter %s" % _objets_jetables[i].get_nom_affiche(), i)
	# ⭐ L'OBJET OFFERT EST LA DERNIÈRE RÉPONSE : la refuser, c'est laisser la case telle quelle (l'effet le dira
	# lui-même, honnêtement, au journal).
	fenetre.add_separator()
	fenetre.add_item("Renoncer à %s" % objet_offert.get_nom_affiche(), -1)
	fenetre.id_pressed.connect(_on_objet_a_jeter)
	add_child(fenetre)
	fenetre.popup_centered()
	await fenetre.popup_hide


## LA RÉPONSE DU JOUEUR : l'identifiant est l'indice dans `_objets_jetables`, et -1 veut dire « je renonce ». Ici
## on ne fait QUE jeter : le don de l'objet suit son cours, et c'est `ApplicationEffets` qui constatera la place.
func _on_objet_a_jeter(identifiant: int) -> void:
	if identifiant < 0 or identifiant >= _objets_jetables.size():
		_objet_a_jeter = null
		return
	var item: FicheItem = _objets_jetables[identifiant]
	_objet_a_jeter = item
	if _unite_qui_prend != null and item != null and _unite_qui_prend.retirer_item(item):
		_dire("%s abandonne %s." % [_nom_colore(_unite_qui_prend), item.get_nom_affiche()])


func _deplacer(combattant: FicheEntite, ou: Vector2i) -> void:
	var camp := plateau.camp_de(combattant)
	var taille := plateau.taille_de(combattant)
	var avant := plateau.origine_de(combattant)
	# ⭐⭐ LE TRAJET EST DEMANDÉ AU PLATEAU AVANT LE DÉPLACEMENT, pendant que la créature est encore à sa place.
	# C'est LUI qui décide de ce que l'image montrera : le chemin le plus court, qui contourne les murs et
	# traverse les alliés sans s'y arrêter. Une ligne droite ferait traverser les piliers.
	dernier_chemin = plateau.chemin_vers(
		avant, ou, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], combattant
	)
	# ⚠️⚠️ LA CLASSE ET LA RACE SUIVENT LE CORPS (23 déc. 2026) : sans elles, la créature redevenait un monstre
	# anonyme dès son premier pas, et l'elfe n'aurait plus eu le droit de rentrer dans les bois qu'il venait de
	# quitter. Le plateau ne les connaît que parce qu'on les lui REPOSE avec le corps — elles se lisent sur la
	# fiche, et c'est `ReglesTactiques` qui traduit.
	var classe := ReglesTactiques.classe(combattant)
	var race := ReglesTactiques.race(combattant)
	plateau.retirer(combattant)
	if not plateau.poser(combattant, ou, camp, taille, classe, race):
		# Un corps qui ne tient pas là où on le croyait : on le remet d'où il vient plutôt que de le perdre.
		plateau.poser(combattant, avant, camp, taille, classe, race)
		return
	_deplacer_l_image(combattant)
	# ⭐⭐⭐⭐⭐ ET LE SOL L'ACCUEILLE (23 déc. 2026) : la case d'arrivée pose son effet STATIQUE — après avoir
	# REPRIS celui de la case d'où l'on vient —, puis son ÉVÉNEMENT se déclenche s'il n'a jamais eu lieu.
	_rafraichir_le_sol(combattant)
	_declencher_l_evenement_du_sol(combattant)


## ⭐⭐⭐ LES RÈGLES D'ABORD, L'IMAGE ENSUITE : le plateau est déjà à jour quand le premier pas part — deux
## créatures ne peuvent donc jamais se croiser, et un test n'a pas besoin d'attendre une animation pour savoir
## où le combattant se trouve vraiment. Ici on ne fait que MONTRER le trajet, une case à la fois.
func _deplacer_l_image(combattant: FicheEntite) -> void:
	if not sprites.has(combattant):
		return
	var sprite: Node2D = sprites[combattant]
	var etiquette: Label = null
	if etiquettes.has(combattant):
		etiquette = etiquettes[combattant]
	var taille := plateau.taille_de(combattant)

	# ⚠️ AUCUN TWEEN SANS ARBRE (c'est une erreur du moteur), et aucun tween sans trajet : l'image saute alors à
	# sa place, ce qui est toujours mieux qu'une créature restée en arrière.
	if dernier_chemin.size() < 2 or not is_inside_tree():
		sprite.position = plateau.centre_du_corps_en_pixels(plateau.origine_de(combattant), taille)
		if etiquette != null:
			etiquette.position = _place_de_l_etiquette(combattant)
		return

	mouvement_en_cours = true
	# ⭐⭐ LA MARCHE SE VOIT (17 déc. 2026) : la créature joue son clip de marche pendant le trajet, et c'est la fin
	# du trajet — pas la fin du clip — qui la ramène au repos (voir `_on_mouvement_termine`).
	_creature_en_mouvement = combattant
	# ⭐⭐⭐ ET ELLE CONNAÎT SA DIRECTION (21 déc. 2026, légende MAP de l'auteur) : c'est le PREMIER PAS du trajet qui
	# la donne, et la règle choisit alors `walk_haut`, `walk_bas` ou `walk_droite` — la gauche étant la droite
	# retournée (voir `AnimationsDeCreature.orienter`). ⚠️ On ne recoupe PAS l'animation à chaque virage : un trajet en
	# L garde sa démarche, ce qui est laid dans un jeu d'action et très bien sur une grille où l'on regarde la case.
	var premier := AnimationsDeCreature.direction_du_pas(dernier_chemin[0], dernier_chemin[1])
	_animer(combattant, &"walk", premier)
	# ⭐⭐⭐⭐⭐ MAIS LE REGARD, LUI, SUIT LE DERNIER PAS (22 déc. 2026, demande de l'auteur : « pour la marche sur la map,
	# il est possible d'afficher le idle dans l'orientation du dernier pas réalisé ou du dernier adversaire attaqué ? pour
	# le moment j'ai l'impression qu'il garde le premier pas comme orientation »).
	#
	# ⚠️⚠️ LA DÉMARCHE ET LE REGARD SONT DEUX CHOSES, ET C'EST VOULU : le clip joué pendant le trajet reste celui du
	# premier pas (le carnet du plateau ne se recoupe pas à chaque virage, voir juste au-dessus), tandis que le carnet
	# garde le DERNIER — c'est lui que le retour au repos relit (voir `_animer`, et `_on_mouvement_termine` qui repose la
	# créature sans redire de sens). Sans cette ligne, un trajet en L se terminait sur le profil du PREMIER pas : le
	# personnage regardait d'où il venait.
	#
	# ⚠️ `AUCUNE` N'ENTRE JAMAIS DANS LE CARNET (il dit « je ne dis rien du regard », il ne l'efface pas) : un dernier pas
	# sur place laisserait donc la valeur du premier pas, et non une direction inventée.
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
	# ⭐ LE TRAJET FINI, LA CRÉATURE RETOMBE AU REPOS : une marche n'est pas un état où l'on reste, et c'est le
	# mouvement qui décide — un clip de marche qui s'achève au milieu du trajet laisserait la créature figée en
	# pleine foulée (voir `AnimationsDeCreature.est_passager`, qui exclut `walk`).
	if _creature_en_mouvement != null:
		_animer(_creature_en_mouvement, AnimationsDeCreature.REPOS)
		_creature_en_mouvement = null
	# La marche terminée, les boutons du tour redeviennent vivants (voir _mettre_les_boutons_a_jour).
	_mettre_les_boutons_a_jour()


## ⚠️ ON ATTEND LE MOUVEMENT, PAS UNE DURÉE FIXE : un tween n'est pas awaitable en lui-même, c'est son signal
## `finished` qui l'est — et le drapeau retombe à la fin de ce signal.
func _attendre_la_fin_du_mouvement() -> void:
	while mouvement_en_cours:
		await get_tree().process_frame


## ==============================================================================
## FRAPPER : NOS RÈGLES, RIEN QUE NOS RÈGLES
## ==============================================================================

## ⭐⭐⭐ L'ÉCRAN ACTUEL FAIT EXACTEMENT CECI (`combat.gd::executer_attaque_arme`) : il interroge les règles,
## applique les dégâts, rend l'absorption, et annonce. Rien n'est recalculé ici — pas un dé, pas une défense.
## ⭐⭐⭐ LA RÈGLE VIENT DE LA COUCHE PARTAGÉE (ActionsDeCombat) : porter un coup se fait désormais au même
## endroit pour l'écran de combat d'origine et pour le plateau — c'est ce que l'auteur a demandé
## (« intégrer proprement l'utilisation de nos règles »). Ici on ne fait plus que RACONTER ce que la couche a
## rendu, et retirer du plateau celui qui tombe.
## ⭐⭐⭐ LE CENTRE D'UN COMBATTANT, EN PIXELS D'ÉCRAN. La conversion vivait jusqu'ici dans le calcul des
## étiquettes, case par case ; elle devient une porte nommée, et c'est la MÊME que le dessin des cases (origine de
## la carte + le côté d'une case). ⭐ Un gros corps occupe plusieurs cases : on prend le centre de son EMPRISE, pas
## son coin, sinon un effet se poserait en haut à gauche de la créature au lieu de dessus.
func _centre_en_pixels(combattant: FicheEntite) -> Vector2:
	if plateau == null or combattant == null or not plateau.est_posee(combattant):
		return carte.position
	var origine: Vector2i = plateau.origine_de(combattant)
	var taille: Vector2i = plateau.taille_de(combattant)
	return carte.position + (
		Vector2(origine) + Vector2(taille) * 0.5
	) * float(GameConstants.PIXELS_PAR_CASE)


## ⭐⭐⭐ QUELLE ANIMATION POUR UN COUP — et la RÈGLE EST DÉJÀ ÉCRITE DANS LES FICHES : « l'arme tenue l'emporte,
## la créature parle à défaut » (voir FicheEntite.anim_tactical, et FicheItem.anim_tactical pour l'arme). C'est
## exactement la lecture de `portee` et de `_portee_de` : une seule règle, et l'écran ne fait que la lire.
## ⚠️ Les deux champs sont facultatifs : une fiche libre, ou une arme sans animation, rend simplement `null`, et
## rien ne se joue — c'est le cas de tout ce qui existe aujourd'hui, et un champ vide ne doit jamais rien casser.
func _l_animation_d_un_coup(attaquant: FicheEntite) -> PackedScene:
	if attaquant == null:
		return null
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme != null and arme.anim_tactical != null:
		return arme.anim_tactical
	return attaquant.anim_tactical


## ⭐⭐⭐ L'ANIMATION D'UN POUVOIR SUR LE PLATEAU (16 déc. 2026 — CORRIGÉ, et le défaut était mesuré).
##
## Ce qu'a vu l'auteur : « les animations d'impact ne jouent pas (j'ai bien les projectiles en revanche) ».
## ⚠️⚠️ LA MESURE EXPLIQUE TOUT, ET ELLE EST SANS APPEL : sur ses 200 pouvoirs, **AUCUN** ne remplit
## `effet_visuel` — le champ que cette fonction lisait — tandis que **SIX remplissent `anim_tactical`**
## (Airslash, Deban, Foi, Gifoi, Nafoi, Saner, dont quatre portent AUSSI un projectile). Or `anim_tactical` est
## écrit noir sur blanc pour CET écran : « LA MÊME ANIMATION, POUR L'ÉCRAN TACTIQUE […] `effet_visuel` joue le rôle
## de l'animation dite « standard » — deux noms pour deux écrans » (voir FicheCapacite.anim_tactical). Le projectile
## partait donc (son champ est lu) et l'impact n'arrivait jamais (son champ ne l'était pas).
##
## ⭐⭐ LA LECTURE EST DONC CELLE DE LA FICHE, ET ELLE EN A DEUX TEMPS : l'animation TACTIQUE d'abord, celle de
## l'autre écran ensuite. ⚠️ Le repli n'est pas un caprice : c'est le même esprit que « l'arme tenue l'emporte, la
## créature parle à défaut » (voir `_l_animation_d_un_coup`) — il ne peut QUE faire jouer quelque chose là où rien
## ne se jouait, jamais l'inverse, et un pouvoir qui ne déclare que la scène standard se voit donc dans les deux
## écrans. L'ÉCHELLE est de toute façon celle du plateau (`ECHELLE_DES_EFFETS`), pas celle de la scène.
##
## ⚠️ ET ON NE TOUCHE PAS À L'ÉCRAN CLASSIQUE : c'est lui le témoin, et il continue de lire `effet_visuel` seul.
func _l_effet_d_un_pouvoir(cap: FicheCapacite) -> PackedScene:
	if cap == null:
		return null
	if cap.anim_tactical != null:
		return cap.anim_tactical
	return cap.effet_visuel


## ⭐⭐⭐ OÙ SE POSENT LES EFFETS D'UN LANCER, ET COMBIEN (16 déc. 2026, demande de l'auteur : « les impacts
## devraient se jouer sur les cibles touchées, pas sur la zone entière … et un ou plusieurs projectile par
## adversaire ciblé (ce serait bien d'avoir un nombre réglable ici) »).
##
## ⭐⭐ DEUX FAÇONS DE VOIR UNE ZONE, AU CHOIX DE LA FICHE (`FicheCapacite.impact_global`) :
##   • FAUX (le défaut) : UN IMPACT PAR CRÉATURE TOUCHÉE, posé SUR ELLE, et un projectile par créature visée —
##     chacun part du LANCEUR et vient jusqu'à elle, donc l'impact tombe exactement là où ça a frappé. Un soin de
##     groupe sur trois alliés se voit sur les trois. C'est la lecture « ça touche ici, là et là » ;
##   • VRAI : UN SEUL impact, au CENTRE DE LA ZONE, grossi par sa taille (`CROISSANCE_DE_L_IMPACT_PAR_CASE`) — et
##     les projectiles viennent jusqu'à ce centre. C'est la lecture « le sort couvre la zone ».
##
## ⚠️⚠️ AUCUN PROJECTILE NE PART VERS SOI-MÊME, ni quand la zone ne prend personne (décisions de l'auteur) : dans
## ces deux cas seul l'impact se joue — et s'il n'y a personne, rien du tout.
## ⚠️⚠️ RIEN DE TOUT CECI N'EST UNE RÈGLE : les victimes, les jets, les dégâts et les états sont DÉJÀ résolus quand
## on arrive ici. Le seul plafond (`EFFETS_SIMULTANES_MAX`) ne coupe que des images.
func _poser_les_effets(cap: FicheCapacite, prises: Array[FicheEntite], cases: Array[Vector2i],
		lanceur: FicheEntite) -> void:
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
		# ⚠️ SUR SOI, RIEN NE VOLE : un projectile du lanceur vers lui-même ne veut rien dire (décision de
		# l'auteur : « pour self où seul l'impact serait joué »).
		var projectile: PackedScene = null
		if cap.effet_de_projectile != null and not ou.is_equal_approx(depuis):
			projectile = cap.effet_de_projectile
		# ⚠️ COMBIEN DE FOIS ON POSE : le nombre de projectiles par cible quand quelque chose VOLE, une seule fois
		# sinon — répéter un impact sans projectile empilerait la même image au même endroit.
		var repetitions := par_cible if projectile != null else 1
		for _i in range(repetitions):
			if poses >= EFFETS_SIMULTANES_MAX:
				return
			# ⭐⭐⭐ L'IMPACT D'UN POUVOIR NE SE TOURNE PAS (16 déc. 2026, demande de l'auteur : « En mode tactique
			# appliquer l'animation d'impact sans orientation (laisser l'orientation sur l'animation de projectile) »).
			# C'est le PROJECTILE qui porte le geste : il part du lanceur, tourné vers sa cible. L'impact se pose tel
			# qu'il a été dessiné. ⚠️⚠️ LE COUP D'ARME, LUI, GARDE SON ORIENTATION (voir `_frapper`) : une entaille a
			# un sens, et l'auteur l'avait demandée le 16 déc. 2026 — la distinction est donc celle du GESTE (un coup)
			# contre l'ATTERRISSAGE (un sort).
			_poser_un_effet(depuis, ou, projectile, impact, echelle, vitesse, delai, false)
			delai += DECALAGE_ENTRE_LES_EFFETS
			poses += 1


## ⭐⭐ POSER UN EFFET, TOUT DE SUITE OU APRÈS LE DÉCALAGE DE LA SALVE.
## ⚠️⚠️ LE TWEEN EST LIÉ À L'ÉCRAN (`bind_node`), ET C'EST INDISPENSABLE : si le combat se termine pendant
## l'attente, l'écran s'en va, le tween meurt avec lui, et le rappel n'est JAMAIS appelé. Un minuteur d'arbre, lui,
## finirait sa course et rappellerait la porte sur une scène libérée — l'erreur « Lambda capture … was freed » que
## l'auteur lirait dans sa console. C'est exactement la leçon du projectile (voir EffetsVisuels.lancer, qui attache
## son tween à son projectile pour la même raison) : la première version de ce code a produit QUATRE de ces erreurs
## dans la console de l'essai.
func _poser_un_effet(depuis: Vector2, jusqu_a: Vector2, projectile: PackedScene, impact: PackedScene,
		echelle: float, vitesse: float, delai: float, orienter_l_impact: bool) -> void:
	if delai <= 0.0:
		EffetsVisuels.lancer(self, projectile, impact, depuis, jusqu_a, echelle, vitesse, orienter_l_impact)
		return
	var attente := create_tween()
	attente.bind_node(self)
	attente.tween_interval(delai)
	attente.tween_callback(func() -> void:
		EffetsVisuels.lancer(self, projectile, impact, depuis, jusqu_a, echelle, vitesse, orienter_l_impact)
	)


## ⭐⭐⭐ LE CÔTÉ D'UNE ZONE, EN CASES, LU SUR SES CASES RÉELLES — jamais sur `taille_de_zone` : c'est la règle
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


## ⭐⭐⭐ LA VITESSE DES ANIMATIONS DE LA GRILLE — EFFETS, PROJECTILES ET COUPS PORTÉS, POUR TOUT LE MONDE (16 déc.
## 2026, demande de l'auteur : « quand un ennemi agit, j'aimerais qu'on ralentisse un peu la vitesse des animations
## (projectiles) » ; ⚠️ ÉTENDUE AUX HÉROS LE 17 déc. 2026 : « inclus les animations des joueurs également stp je ne
## sais pas pourquoi on a séparé »).
##
## ⚠️⚠️ UN SEUL ENDROIT, LU PAR LES DEUX PORTES QUI POSENT UN EFFET : le pouvoir (avec ou sans zone, projectile
## compris) et le coup porté. Les trois chemins que les deux camps partagent (le même `_lancer_sur`, la même
## `_poser_la_zone`, le même `_frapper`) ralentissent donc sans qu'aucun n'ait à le savoir.
##
## ⚠️⚠️ ELLE NE TOUCHE QUE LES VFX : la marche d'un sprite se paie en `DUREE_PAR_CASE` (voir `_deplacer_l_image`), et
## la vitesse d'une créature en cases (`FicheEntite.get_pixels_par_seconde`) est une statistique de fiche. Aucune des
## deux ne lit cette constante — c'est `VITESSE_DES_ANIMATIONS_EN_CLASSIQUE` et elle qui ne règlent QUE des effets.
func _vitesse_des_effets() -> float:
	return GameConstants.VITESSE_DES_ANIMATIONS_EN_TACTIQUE


## ⭐⭐⭐ LE CLIC DROIT SUR UN COMBATTANT OUVRE SA FICHE, COMME DANS LE COMBAT CLASSIQUE (16 déc. 2026, demande de
## l'auteur : « pourrais-tu faire comme en mode classique quand on clique droit sur un personnage ou un ennemi ? »).
##
## ⭐⭐ LA RÈGLE N'EST PAS RECOPIÉE, ELLE EST REPRISE : un héros ouvre LA MÊME fiche que la taverne, EN LECTURE
## SEULE (`PopupFichePerso.ouvrir(perso, true)` — littéralement l'appel de l'écran classique) ; une créature ouvre
## `PopupFicheAdversaire`, qui décide LUI-MÊME de ce qu'il dit : il lit la mémoire de la partie
## (`Identification.get_rang_connu`) et couvre de « ??? » ce que le groupe n'a pas identifié. ⚠️ On ne lui passe
## donc AUCUN rang — c'est son défaut, et la règle du savoir reste à un seul endroit.
##
## ⚠️ Rien sous la souris, une case vide ou un décor : on rend `false`, et l'appelant fait alors ce qu'il faisait
## déjà — annuler la sélection. Le clic droit sur le plateau ne perd donc rien de ce qu'il savait faire.
func _ouvrir_la_fiche_sous_la_souris(position_pixels: Vector2) -> bool:
	if plateau == null:
		return false
	var cellule := plateau.case_de_pixels(position_pixels - carte.position)
	# ⚠️ `case_de_pixels` peut rendre n'importe quoi hors du plateau : on ne garde que du vrai.
	if not plateau.est_dans_la_carte(cellule):
		return false
	var occupe: Variant = plateau.unite_sur(cellule)
	if not (occupe is FicheEntite):
		return false
	var vise: FicheEntite = occupe

	# ⭐ ÊTRE DE MON CAMP SE LIT SUR L'ÉQUIPE, comme partout ailleurs dans cet écran : aucune règle nouvelle.
	if equipe.has(vise):
		if popup_fiche_perso == null:
			return false
		# ⚠️ `true` = LECTURE SEULE : on lit la fiche d'un héros, on ne l'équipe pas en plein combat.
		popup_fiche_perso.ouvrir(vise, true)
		return true

	if _fiche_adversaire == null:
		_fiche_adversaire = PopupFicheAdversaire.new()
		add_child(_fiche_adversaire)
		_fiche_adversaire.z_index = 100
	# ⚠️ ON L'AJOUTE AVANT DE L'OUVRIR : son `ouvrir` se recentre sur la taille de son hôte, et un panneau qui n'est
	# pas encore dans l'arbre n'a pas d'hôte à mesurer — il se collerait dans un coin.
	_fiche_adversaire.ouvrir(vise)
	return true


## ⭐⭐⭐ LE TELEGRAPH D'UNE ZONE SUIT LA VISÉE (16 déc. 2026, demande de l'auteur) : il apparaît PENDANT qu'on
## survole, et non plus au moment où la zone tombe — c'est exactement ce pour quoi le pack a une famille
## « telegraphs » distincte des « impacts », et c'est le choix que l'auteur a fait.
##
## ⚠️⚠️ ON DÉPLACE LE MÊME NŒUD au lieu d'en poser un neuf à chaque case : un mouvement de souris arrive des
## dizaines de fois par seconde, et viser une grande zone empilerait cinquante telegraphs. ⭐⭐ Et l'orientation est
## AJOUTÉE à celle que la scène porte déjà, comme partout ailleurs : on retient la rotation naturelle à la première
## pose, sinon un effet qui pointe à droite par sa scène se retrouverait le nez de travers dès le deuxième survol.
##
## ⭐⭐⭐ C'EST LA MÊME RÈGLE QUE LA POSE : la FORME vient du pouvoir (`forme_de_zone`), l'ORIENTATION vient du geste
## — au PIED DU LANCEUR pour un cône, une ligne ou un mur, dont le pivot est justement la pointe —, et AU MILIEU DES
## CASES pour un carré ou un anneau, qui n'ont pas de direction et ne se tournent donc jamais.
func _suivre_la_zone_du_regard(cap: FicheCapacite) -> void:
	if cap == null or plateau == null or unite_active == null or case_survolee.x < 0:
		return
	var cases := ReglesTactiques.cases_d_une_forme(
		cap.forme_de_zone, cap.taille_de_zone, case_survolee, plateau.origine_de(unite_active),
		_direction_du_mur()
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
	# ⚠️ `jouer` AJOUTE l'angle à la rotation de la scène : on défait cette addition une fois pour la retenir.
	var premier := EffetsVisuels.jouer(self, telegraph, ou, direction, ECHELLE_DES_EFFETS)
	if premier is Node2D:
		telegraph_rotation_naturelle = (premier as Node2D).rotation - direction.angle()
	telegraph_survole = premier


## ⭐⭐⭐ LE TELEGRAPH D'UNE FORME DE ZONE : la forme est LUE (GameConstants.FormeDeZone), jamais recopiée dans
## une donnée. Rend `null` pour une forme qui ne se joue pas au sol (une cible unique n'est pas une zone).
## ⚠️ Un `load` de scène absente rend `null` sans casser : ce n'est pas parce qu'un telegraph manque que le tour
## doit s'arrêter.
func _le_telegraph_d_une_forme(forme: GameConstants.FormeDeZone) -> PackedScene:
	var chemin := ""
	match forme:
		GameConstants.FormeDeZone.CONE:
			chemin = TELEGRAPH_DU_CONE
		GameConstants.FormeDeZone.LINE, GameConstants.FormeDeZone.WALL:
			chemin = TELEGRAPH_DE_LA_LIGNE
		# ⚠️⚠️ BLAST ET BURST SONT DES CARRÉS, PAS DES CERCLES (correction de l'auteur, 16 déc. 2026) : ils
		# n'ont donc pas le telegraph du cercle — voir TELEGRAPH_DU_CARRE, où vit tout ce qu'il y a à savoir.
		GameConstants.FormeDeZone.BLAST, GameConstants.FormeDeZone.BURST:
			chemin = TELEGRAPH_DU_CARRE
		GameConstants.FormeDeZone.EXPLOSION:
			chemin = TELEGRAPH_DE_L_ANNEAU
		_:
			return null
	if not ResourceLoader.exists(chemin):
		return null
	return load(chemin) as PackedScene


## ⭐⭐ LE CENTRE D'UN ENSEMBLE DE CASES, EN PIXELS D'ÉCRAN : le milieu de la zone, pas son coin. C'est ce qui
## pose un cercle au bon endroit même quand la forme est décalée par un mur ou par la carte.
func _centre_des_cases(cases: Array[Vector2i]) -> Vector2:
	if cases.is_empty():
		return carte.position
	var somme := Vector2.ZERO
	for cellule in cases:
		somme += Vector2(cellule) + Vector2(0.5, 0.5)
	return carte.position + (
		somme / float(cases.size())
	) * float(GameConstants.PIXELS_PAR_CASE)


## ⭐⭐⭐ SES COUPS, CEUX DE SA FICHE (16 déc. 2026, retour de l'auteur, ses mots : « Je t'invite à relire la façon dont
## l'IA joue en classique : en tactique on doit arriver à un résultat similaire mais avec une gestion des zones en
## plus dans la sélection des pouvoirs (la sélection des pouvoirs et les déplacements de l'IA sont les seules choses
## qui changent en mode tactique, ainsi que la zone d'application de ces pouvoirs, mais les modes de
## calculs/limitations etc n'ont aucune raison d'être différents ! »).
##
## ⚠️⚠️ CE QUI SE PASSAIT : cet écran frappait TOUJOURS par `_frapper`, qui résout l'attaque PAR DÉFAUT de la fiche
## (`resoudre_un_coup`) sans jamais lire ses ATTAQUES DE BASE (`FicheCapacite.basic_attack`, la colonne du classeur).
## Lashiec, dont l'attaque de base déclarée est « Thunder halbert », frappait donc ici d'une attaque nue que le
## couloir ne lui fait jamais jouer — « une attaque vraiment basique qu'il n'est même pas censé utiliser », ses mots.
##
## ⭐ LA RÈGLE EST CELLE DU COULOIR, À LA LETTRE (voir Combat.calculer_action_ia, point 4 « Repli ») :
##   • l'ARME TENUE l'emporte : un combattant qui a un objet en main s'en sert, ses attaques naturelles restent à sa
##     fiche sans servir ;
##   • sinon la salve prend UNE attaque de base par coup, À TOUR DE RÔLE (`FicheEntite.get_attaque_de_base`) ;
##   • et s'il n'en déclare aucune — ou si celle du coup n'est pas payable — l'attaque par défaut de sa fiche, comme
##     avant ce correctif (les monstres les plus simples ne changent donc pas d'un iota).
##
## ⚠️ On passe par LE CHEMIN DU JOUEUR (`pouvoir_choisi` puis `_lancer_sur`), exactement comme la sélection de
## pouvoir du tour : la garde, les phrases, l'effet visuel, la dépense de l'action et la fin du combat sont les
## mêmes — une règle écrite deux fois finit toujours par diverger.
func _porter_ses_coups(monstre: FicheEntite, cible: FicheEntite) -> bool:
	# ⭐⭐⭐⭐⭐ LA SALVE PAIE SON ACTION UNE FOIS, ET UNE SEULE (11 janv. 2027) : chaque coup d'une attaque à
	# plusieurs dés est le MÊME geste, pas plusieurs actions. On vérifie donc le type de la première attaque — une
	# arme ou l'attaque par défaut coûtent l'action STANDARD, une attaque de base peut déclarer un autre type —, on
	# paie une fois avant de commencer, et les coups à l'intérieur ne repaient rien (`depenser = false`).
	var type_action: GameConstants.TypeAction = _type_action_du_coup_de_base(monstre)
	if not ActionsDeCombat.peut_payer_l_action(monstre, type_action, true):
		if monstre == unite_active:
			_dire(
				"%s n'a plus d'%s ce tour-ci."
				% [_nom_colore(monstre), ActionsDeCombat.nom_du_type_action(type_action).to_lower()]
			)
		return false
	if monstre == unite_active:
		_depenser_l_action(type_action)
	else:
		ActionsDeCombat.payer_l_action(monstre, type_action, true)
	var arme: FicheItem = monstre.equipement.get(GameConstants.SlotType.MAIN_D)
	var attaques: Array[FicheCapacite] = []
	if arme == null:
		attaques = monstre.get_attaques_de_base()
	if attaques.is_empty():
		_frapper(monstre, cible)
		if not combat_fini and is_instance_valid(self):
			await _attendre_le_repos()
		return true
	# ⚠️ LE NOMBRE DE COUPS EST CELUI DU COULOIR (Combat.executer_et_annoncer_salve) : les coups de la fiche, plus
	# ceux de la main secondaire (d20 seulement, et zéro partout ailleurs).
	# ⭐⭐⭐ LE NOMBRE DE COUPS PEUT VENIR DU SYSTÈME (21 déc. 2026) : le mode stratégique le calcule par une FORMULE
	# sur les deux Vitesses (voir ReglesStrategiques.nombre_de_coups), et il demande donc la cible — d'où l'appel
	# ICI, au moment de frapper. Il rend 0 quand il n'a pas d'avis, et la table de la CLASSE reprend alors la main,
	# mot pour mot comme avant.
	var coups: int = regles.nombre_de_coups(monstre, cible) if regles != null else 0
	if coups <= 0:
		# ⭐⭐ LE NOMBRE D'ATTAQUES AUSSI A SA CIBLE CONDITIONNELLE (22 déc. 2026, demande de l'auteur : « le nombre
		# d'attaques ») : la porte du coup reçoit la créature qu'on frappe, donc un « +1 coup contre les lances »
		# devient vrai ici et seulement ici. ⚠️ La FICHE, elle, ne peut pas le savoir — voir
		# `BonusConditionnels.nb_attaques_de_coup`, qui le dit.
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
		# ⭐⭐⭐ SUR LE PLATEAU, LE CIBLAGE EST LA ZONE — PAS LE GROUPE DU CLASSIQUE (16 déc. 2026, correction de
		# l'auteur) : « sur le plateau thunder halbert normalement a une zone d'action, elle cible tout ceux qui sont
		# dans la zone pas tout le groupe. C'est la différence entre le tactique et le classique on n'utilise pas le
		# même système de ciblage ».
		# ⚠️⚠️ `ActionsDeCombat.le_coup_prend_le_groupe` est une règle DU CLASSEUR (ENEMY_GROUP, ALL_ENEMY : des
		# groupes de joueurs, pas des cases) : elle n'a rien à faire ici, et `_le_pouvoir_peut_viser` dit déjà le
		# reste — « CE QUE LE PLATEAU PEUT PRENDRE SE LIT SUR cible_plateau, ET SURTOUT PAS SUR cible : le classeur
		# visait un GROUPE, le plateau prend des créatures CASE PAR CASE ».
		# ⭐⭐ LA BONNE RÈGLE EST DONC ICI, ET ELLE EXISTE DÉJÀ : la forme du pouvoir (voir `_placement_de_zone`), le
		# filtre du plateau (self, ally, enemy, all — `cible_plateau`) et le chemin du joueur (`_poser_la_zone`, donc
		# `_lancer_sur`). Un cône prend ce qu'il couvre, une case unique ne prend qu'une créature, et personne
		# d'autre — c'est tout.
		if _le_pouvoir_vise_une_zone(attaque):
			var ancre := _placement_de_zone(monstre, attaque)
			if ancre == Vector2i(-1, -1):
				# La zone ne se pose nulle part d'ici (ou ne prendrait personne) : la créature frappe plutôt que
				# de perdre son tour en silence. C'est ce que fait le pouvoir de zone juste à côté (voir
				# _jouer_le_monstre).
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
	# ⭐ ON LAISSE LIRE LA SALVE, MAIS RIEN DE PLUS POUR UN ADVERSAIRE (17 déc. 2026) : sa salve s'enchaîne, et c'est
	# LA FIN DE SON TOUR qui s'arrête — un seul clic, celui que l'auteur a demandé (voir `_jouer_le_monstre`, qui
	# porte l'attente séparant deux monstres).
	if not combat_fini and is_instance_valid(self):
		await _attendre_le_repos()
	return true


## ⭐⭐⭐⭐⭐ LE TYPE D'ACTION QUE COÛTE UN COUP DE BASE (11 janv. 2027) : c'est celui de l'attaque de base de la fiche
## quand elle frappe sans arme — une capacité peut donc coûter une action mineure ou être gratuite, comme un
## pouvoir —, et l'action STANDARD sinon (une arme tenue, ou une créature sans attaque déclarée qui frappe à mains
## nues). L'écran ne recopie aucune valeur : il demande à la fiche.
func _type_action_du_coup_de_base(acteur: FicheEntite) -> GameConstants.TypeAction:
	if acteur == null:
		return GameConstants.TypeAction.STANDARD
	if acteur.equipement.get(GameConstants.SlotType.MAIN_D) == null:
		var attaques: Array[FicheCapacite] = acteur.get_attaques_de_base()
		if not attaques.is_empty() and attaques[0] != null:
			return attaques[0].type_action
	return GameConstants.TypeAction.STANDARD


## ⭐⭐⭐ LES COUPS D'UNE ACTION, quand le SYSTÈME en décide le nombre (21 déc. 2026, mode stratégique : l'auteur a
## demandé « 1 + 0,2 × (Vitesse attaquant − Vitesse défenseur), arrondi vers le bas, minimum 1 » — et il a confirmé
## que c'est un nombre PAR ACTION).
##
## La règle d'hier est UNE attaque par action (voir le clic du joueur, plus bas) ; un système qui a une formule
## (`ReglesCombat.nombre_de_coups`, qui rend 0 quand il n'a pas d'avis) en donne davantage — et chaque coup repasse
## par `_frapper`, donc par la même résolution, les mêmes phrases et les mêmes gestes qu'un coup ordinaire.
##
## ⚠️⚠️ ON S'ARRÊTE DÈS QUE LA CIBLE TOMBE, et ce n'est pas une politesse : `_frapper` interrogerait la règle pour
## frapper un corps, qui répondrait « ne peut rien faire ». Un mort ne prend pas les coups suivants.
## ⚠️ Et si `coups` vaut 1 (le cas de tous les modes d'aujourd'hui), c'est EXACTEMENT un seul coup, comme avant.
func _porter_les_coups_de_l_arme(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	var coups: int = regles.nombre_de_coups(attaquant, defenseur) if regles != null else 0
	if coups <= 1:
		# ⚠️ `await` EST OBLIGATOIRE DEPUIS LA FENÊTRE D'UN COUP (21 déc. 2026) : chaque coup ouvre sa fenêtre et
		# attend qu'on la referme. Éteinte, `_frapper` n'attend rien et l'appel rend la main tout de suite.
		await _frapper(attaquant, defenseur)
		return
	for coup in coups:
		if combat_fini or not is_instance_valid(self) or not attaquant.est_vivant() or not defenseur.est_vivant():
			return
		await _frapper(attaquant, defenseur)


## LA DONNÉE QUI A PORTÉ CE COUP — l'arme tenue, ou l'attaque de base sinon. C'est ELLE qui peut annoncer une
## contre-attaque (voir `ReglesStrategiques.la_source_ouvre_une_riposte`), et l'écran ne la cherche donc qu'ici.
##
## ⚠️⚠️ L'ARME PASSE EN PREMIER, ET C'EST L'ORDRE DU COUP LUI-MÊME : `ActionsDeCombat.resoudre_un_coup` frappe avec
## l'arme équipée dès qu'il y en a une, et ne retombe sur une attaque de base que sans arme. Chercher le drapeau dans
## l'autre sens ferait répondre « riposte » à une créature dont le coup, lui, ne l'a jamais ouverte.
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


## ⭐⭐⭐⭐⭐ LA CONTRE-ATTAQUE (24 déc. 2026, règle du mode stratégique — voir `ReglesStrategiques.ouvre_une_contre_attaque`
## pour ce qui la déclenche, et `FicheItem.riposte_active` / `FicheCapacite.riposte_active` pour le drapeau qui la demande).
##
## ELLE SE JOUE DANS LA PASSE DU COUP REÇU, ET C'EST TOUT SON INTÉRÊT : la fenêtre du duel est encore ouverte, le
## défenseur devient l'attaquant, il frappe À SON TOUR avec son geste et son verdict, sa ligne de journal s'ajoute SOUS
## celle du coup qu'il vient de recevoir — et le joueur ne clique QU'UNE FOIS, à la fin de l'échange.
##
## L'ORDRE EST CELUI DE TOUT COUP DANS CE FICHIER, à la lettre (voir `_frapper`) : le souffle, la vérification que les
## deux sont encore vivants, la RÉSOLUTION (rôles inversés — `resoudre_un_coup(regles, defenseur, attaquant)`), les
## gestes sur la carte, l'impact, la fenêtre qui joue le geste INVERSÉ (`jouer_les_gestes(..., true)`), et la ligne au
## journal À L'INSTANT OÙ LE COUP PORTE — ni avant, ni après le clic.
##
## ⚠️⚠️ ELLE N'OUVRE AUCUNE SECONDE CONTRE-ATTAQUE, ET CE N'EST PAS UNE PRÉCAUTION : elle appelle `resoudre_un_coup`
## DIRECTEMENT, jamais `_frapper`. Une contre-attaque sur une contre-attaque n'a donc aucun chemin pour exister, ce qui
## est exactement la règle de la riposte des effets — « une réaction répond à une ACTION, jamais à une autre réaction ».
##
## ⚠️ ELLE NE DIT RIEN QUAND ELLE N'A PAS LIEU D'ÊTRE, et son silence est le bon : c'est la règle qui juge (règle du
## mode éteinte, donnée muette, riposteur mort, attaquant hors de son intervalle), et un refus ne coûte alors ni délai,
## ni ligne de journal, ni animation.
func _jouer_la_contre_attaque(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	var distance := plateau.distance_des_corps(
		plateau.origine_de(attaquant), plateau.taille_de(attaquant),
		plateau.origine_de(defenseur), plateau.taille_de(defenseur)
	)
	if not ReglesStrategiques.ouvre_une_contre_attaque(
			attaquant, defenseur, _la_source_du_coup(attaquant), distance, false):
		return

	# ⭐ LE SOUFFLE (voir SOUFFLE_AVANT_LA_CONTRE_ATTAQUE) : c'est lui qui sépare les deux coups à l'œil.
	if SOUFFLE_AVANT_LA_CONTRE_ATTAQUE > 0.0:
		await get_tree().create_timer(SOUFFLE_AVANT_LA_CONTRE_ATTAQUE).timeout
	# ⚠️ ET ON REVÉRIFIE APRÈS LE SOUFFLE, comme les salves le font : le premier coup a pu tuer l'un des deux, ou le
	# combat s'arrêter pendant l'attente (voir `_porter_ses_coups`, qui teste exactement les quatre mêmes choses).
	if combat_fini or not is_instance_valid(self) or not attaquant.est_vivant() or not defenseur.est_vivant():
		return

	# ⭐⭐⭐ LE SECOND JET, RÔLES INVERSÉS. ⚠️ `resoudre_un_coup` APPLIQUE les dégâts : cette ligne est donc la dernière
	# occasion de savoir ce que l'attaquant valait, et c'est cette valeur que la fenêtre montre jusqu'à l'impact.
	var riposte := ActionsDeCombat.resoudre_un_coup(regles, defenseur, attaquant)
	var resultat: Variant = riposte["resultat"]
	if not bool(riposte["valide"]):
		return

	# ⭐ ET LA LIGNE SE COMPOSE COMME TOUT COUP, AVEC LES DEUX NOMS ÉCHANGÉS : c'est le défenseur qui attaque. Le
	# lecteur du journal voit donc la RÉPONSE du camp d'en face, au lieu de croire à un second assaut du même.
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

	# ⭐⭐ LES DEUX GESTES SE VOIENT AVANT DE SE LIRE, comme au coup ordinaire : le défenseur joue son attaque, l'attaquant
	# encaisse — et s'il vient de tomber, c'est son clip de mort (`riposte["tombe"]`, relu APRÈS la résolution).
	_animer(defenseur, &"attack", AnimationsDeCreature.direction_du_pas(
		plateau.origine_de(defenseur), plateau.origine_de(attaquant)))
	# ⭐⭐⭐⭐⭐ UN MORT PAR CONTRE-ATTAQUE PASSE PAR LA MÊME PORTE QUE TOUS LES AUTRES (24 déc. 2026, retour de
	# l'auteur : « lors d'une contre-attaque si l'attaquant est tué, il n'est pas grisé »).
	#
	# ⚠️⚠️ `_laisser_le_corps` FAIT TROIS CHOSES, ET C'EST POUR ÇA QUE JE NE LES REFAIS PAS ICI : elle grise l'image
	# (le mort reste sur sa case en témoignage), elle joue son clip de mort, et elle l'APPREND au plateau — un gisant se
	# franchit mais ne se ferme plus (`PlateauTactique.laisser_le_corps`). Le coup ordinaire l'appelle à sa fin, et la
	# contre-attaque doit donc l'appeler aussi : sans elle, le tué par riposte restait en couleurs, debout, et bloquait
	# son passage comme un vivant.
	if bool(riposte["tombe"]):
		_laisser_le_corps(attaquant)
	else:
		_animer(attaquant, &"hurt")
	# ⭐ ET LE PROJECTILE PART DE L'ARME DU DÉFENSEUR, vers l'attaquant : un archer qui riposte tire, il ne touche pas.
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

	# ⭐⭐⭐⭐⭐ ET LE DUEL MONTRE LA RIPOSTE, PAS LE COUP REÇU : la fenêtre reçoit le verdict de la contre-attaque et joue
	# les gestes RÔLES INVERSÉS (le booléen de `jouer_les_gestes`, voir PopupDuCoup). ⚠️ Le verdict précédent n'est pas
	# perdu pour autant : il est DÉJÀ écrit au journal, juste au-dessus de celui-ci.
	# ⚠️⚠️ `fenetre_du_coup` EST LE RÉGLAGE ET `_fenetre_du_coup` EST LA FENÊTRE (l'écran les lit d'affilée au coup
	# ordinaire) : la contre-attaque ne se MONTRE donc que si l'écran se sert du duel. ⭐ Et la ligne de journal, elle,
	# part dans TOUS les cas : sans fenêtre, c'est le récit seul qui raconte la riposte.
	if fenetre_du_coup and _fenetre_du_coup != null:
		_fenetre_du_coup.montrer_le_resultat(ligne)
		_fenetre_du_coup.jouer_les_gestes(
			bool(riposte["touche"]), bool(riposte["tombe"]), bool(riposte["critique"]), distance, true
		)
		await _fenetre_du_coup.attendre_l_instant_du_coup()
	_dire(ligne)


func _frapper(attaquant: FicheEntite, defenseur: FicheEntite) -> void:
	# ⭐⭐⭐ LA VIE DE LA CIBLE EST PHOTOGRAPHIÉE AVANT LE COUP, ET C'EST LE SEUL MOMENT OÙ ELLE EXISTE ENCORE (22 déc.
	# 2026, demande de l'auteur : « on synchronise également l'affichage du journal et de la barre de vie avec cet
	# instant »). ⚠️⚠️ `resoudre_un_coup` APPLIQUE les dégâts : la ligne suivante est donc la dernière occasion de savoir
	# ce que la cible valait, et c'est cette valeur que la fenêtre montre jusqu'à l'instant de l'impact.
	var pv_avant_la_touche := defenseur.pv_actuels
	var coup := ActionsDeCombat.resoudre_un_coup(regles, attaquant, defenseur)
	var resultat: Variant = coup["resultat"]

	if not bool(coup["valide"]):
		_dire("%s ne peut rien faire à %s." % [_nom_colore(attaquant), _nom_colore(defenseur)])
		return

	# ⭐⭐⭐ LA LIGNE DU COUP EST COMPOSÉE ICI, UNE SEULE FOIS, POUR DEUX DESTINATIONS (21 déc. 2026, décision de
	# l'auteur : « le résultat est déjà connu lorsqu'on joue la fenêtre d'animation vu que c'est le plateau qui résout
	# le combat en arrière »). La fenêtre l'affiche entre les deux infocards, le journal l'écrit à sa place — et c'est
	# LA MÊME CHAÎNE, donc le joueur lit le même coup, avec son dé et ses couleurs, aux deux endroits.
	#
	# ⚠️⚠️ ELLE SE COMPOSE MAINTENANT, ET PAS PLUS BAS : la fenêtre s'ouvre AVANT que le coup soit joué, et elle a
	# besoin du verdict dès ce moment-là. ⚠️ Rien n'est anticipé pour autant — `resoudre_un_coup` a déjà appliqué les
	# dégâts, et `defenseur.est_vivant()` est donc relu APRÈS eux, sans quoi la marque « (mort) » n'arriverait jamais à
	# temps dans la ligne.
	#
	# ⚠️ L'ÉCRAN NE LUI PASSE QUE CE QU'IL EST SEUL À SAVOIR (décision de l'auteur) : les noms DÉJÀ COLORÉS par cet
	# écran (voir `_nom_colore`), et l'état de la cible. ⭐⭐⭐ LE COUP PORTE AUSSI LE DÉTAIL DE SES DÉGÂTS QUAND LE
	# COMBAT EST CELUI DU CLASSEUR (16 déc. 2026, retour de l'auteur : « Sur une attaque je n'ai pas le détail des
	# dégâts (juste 91) »). ⚠️ Les valeurs par défaut du classeur : une attaque d'arme n'a pas de pouvoir à elle, sa
	# formule EST celle du classeur.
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

	# ⭐⭐⭐ ON ATTEND D'ABORD CE QUE LA CARTE MONTRE (22 déc. 2026, retour de l'auteur : « actuellement le popup
	# apparaît alors que l'unité est encore en déplacement avant même d'atteindre l'ennemi » ; « attendre l'action /
	# animation de déplacement sur la map (sans afficher le journal) »).
	#
	# ⚠️⚠️ L'ORDRE EST CELUI DU JEU DONT CETTE FENÊTRE VIENT — et il se lit en deux temps, tous deux plus bas : la
	# CARTE joue son action (le trajet, puis le coup), PUIS le duel s'ouvre, PUIS le journal raconte. La fenêtre ne
	# peut donc pas se poser tant qu'une image marche : elle masquerait justement ce qu'on venait de lancer.
	#
	# ⚠️ ON ATTEND LE MOUVEMENT, PAS UNE DURÉE FIXE (voir `mouvement_en_cours`, que `_on_mouvement_termine` fait
	# retomber) : un trajet de deux cases et un trajet de six ne se ressemblent pas, et une seconde en dur serait
	# trop courte pour l'un, trop longue pour l'autre. Une créature dont l'image saute à sa case (aucun tween, voir
	# `_deplacer_l_image`) ne fait rien attendre du tout : la boucle ne tourne pas une seule fois.
	while mouvement_en_cours and is_instance_valid(self):
		await get_tree().process_frame
	if not is_instance_valid(self):
		return

	# ⚠️⚠️ LA FENÊTRE S'OUVRE PLUS BAS, APRÈS L'ACTION DE LA CARTE (22 déc. 2026) : la carte frappe d'abord — ses
	# gestes et son effet sont juste en dessous —, et c'est SEULEMENT ENSUITE que le duel se pose, avant le journal.
	# L'ordre demandé par l'auteur est exactement celui-là (voir le commentaire qui porte la fenêtre, plus bas).

	# ⭐⭐ LES DEUX GESTES SE VOIENT AVANT DE SE LIRE (17 déc. 2026) : l'attaquant joue son clip d'attaque, la cible
	# encaisse le sien — et si elle vient de tomber, c'est son clip de mort. ⚠️ APRÈS LA RÉSOLUTION, jamais avant :
	# c'est elle qui dit qui tombe (`coup["tombe"]`), et un coup refusé ne joue rien du tout.
	_animer(attaquant, &"attack", AnimationsDeCreature.direction_du_pas(
		plateau.origine_de(attaquant), plateau.origine_de(defenseur)))
	_animer(defenseur, &"die" if bool(coup["tombe"]) else &"hurt")

	# ⭐⭐⭐ LE COUP SE VOIT AVANT DE SE LIRE (16 déc. 2026, demande de l'auteur : « j'ai branché une animation sur
	# le hunt knife que Chaz utilise »). L'effet se pose SUR LE DÉFENSEUR — c'est là qu'un coup porte — et il est
	# ORIENTÉ vers lui, de l'attaquant au défenseur : un coup d'épée ne balaie pas dans le vide.
	# ⭐ L'orientation n'est demandée QUE pour un geste directionnel : une aura d'état n'en a pas, et c'est
	# l'appelant qui le sait (voir EffetsVisuels, dont le défaut ne tourne rien du tout).
	# ⭐⭐⭐ UNE ARME À DISTANCE TIRE ENFIN SON PROJECTILE (16 déc. 2026, demande de l'auteur : « la seconde
	# représente le(s) projectiles en mode tactique (n'existe pas pour les items, il faut le rajouter pour les
	# armes à distance par exemple) »). ⚠️ SANS PROJECTILE, RIEN NE CHANGE : sans lui, la porte pose l'impact sur
	# place, exactement comme le `jouer` d'avant — même position, même échelle, même orientation (c'est justement
	# pour ça que la porte calcule elle-même la direction, de l'attaquant au défenseur).
	# ⚠️⚠️ LE NOMBRE DE PROJECTILES EST PUREMENT VISUEL (voir `FicheItem.projectiles_par_cible`) : le coup est DÉJÀ
	# résolu et n'est porté qu'UNE fois, ce ne sont que des images en plus.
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
			# ⭐⭐⭐ LE COUP GARDE SON ORIENTATION (16 déc. 2026 : « l'animation d'impact ne s'oriente plus dans le
			# sens de l'attaque » — une entaille part du bon côté). C'est le seul endroit qui la demande encore : un
			# IMPACT DE POUVOIR, lui, se pose sans orientation, puisque le projectile porte le geste (voir
			# `_poser_les_effets`, et EffetsVisuels.lancer::orienter_l_impact).
			true
		)
		delai += DECALAGE_ENTRE_LES_EFFETS

	# ⭐⭐⭐ LA FENÊTRE S'OUVRE APRÈS L'ACTION DE LA CARTE, ET ELLE ATTEND SON CLIC (22 déc. 2026, ordre demandé par
	# l'auteur : « attendre l'action/animation de déplacement sur la map (sans afficher le journal) → lancer le popup
	# et jouer l'animation s'il y en a une → affichage du journal »).
	#
	# ⚠️⚠️ L'ORDRE EST CELUI DU JEU DONT CETTE FENÊTRE VIENT, et il ne se lit qu'ici, en entier :
	#   1. la CARTE a déjà joué — le trajet (`mouvement_en_cours`, attendu en haut de cette fonction), le geste
	#      d'attaque, la touche encaissée et l'effet du coup, juste au-dessus ;
	#   2. la FENÊTRE se pose alors et montre ce que le combat a jugé (l'esquive d'en face et l'arme tenue compris,
	#      calculés sur l'état d'AVANT le coup), ET LE DUEL SE JOUE DANS LA FOULÉE — l'attaquant son attaque, le
	#      défenseur sa réaction (voir `jouer_les_gestes`) : c'est l'animation que le joueur regarde ;
	#   3. le joueur lit, clique, et le tour reprend ;
	#   4. et le JOURNAL raconte À L'INSTANT DU COUP (22 déc. 2026) : le récit suit l'animation au lieu de la précéder,
	#      et il part maintenant quand la hache descend — voir plus bas, où la ligne est écrite.
	#
	# ⚠️⚠️ ET L'ATTENTE DU CLIC NE VAUT QUE POUR LES COUPS DES SIENS (21 déc. 2026, BUG de l'auteur : « je n'ai pu jouer
	# qu'un seul personnage et après avoir cliqué sur fin de tour, tous les boutons grisés et je ne peux plus rien
	# faire »). ⚠️ La première version attendait le clic pour TOUT LE MONDE, monstres compris : pendant leur phase, le
	# joueur n'a plus la main — s'il ne clique pas sur la fenêtre, le tour du monstre ne se termine jamais. ⭐ Un coup
	# de monstre MONTRE donc sa fenêtre et continue ; c'est le clic qui suit (`_attendre_le_clic`) qui la referme aussi.
	# ⭐⭐⭐⭐⭐ LA DISTANCE DU COUP SE MESURE ICI, AVANT D'OUVRIR (24 déc. 2026) : elle sert DEUX FOIS — elle dit à la
	# fenêtre si les deux corps se rapprochent (`PopupDuCoup.ouvrir`) ET quel geste se joue (`jouer_les_gestes`, voir
	# GameConstants.CASES_DU_CONTACT). ⚠️⚠️ MESURÉE APRÈS L'OUVERTURE, elle arrivait trop tard pour la première des deux,
	# qui retombait alors sur la PORTÉE de l'arme : une hachette (portée 2) était resserrée comme un coup de contact
	# pendant que son geste partait en lancer, et les deux combattants se retrouvaient l'un sur l'autre.
	#
	# ⚠️⚠️ C'EST LA DISTANCE ENTRE LES DEUX CORPS, ET NON LA PORTÉE DE L'ARME : la même hache frappe à une case et
	# se jette à deux, et c'est le plateau qui sait où sont les deux corps. Une portée d'arme, elle, dirait qu'une
	# lance qui pique à deux cases est un jet — ce qu'elle n'est pas.
	var distance_du_coup := plateau.distance_des_corps(
		plateau.origine_de(attaquant), plateau.taille_de(attaquant),
		plateau.origine_de(defenseur), plateau.taille_de(defenseur)
	)
	if fenetre_du_coup and _ouvrir_la_fenetre_du_coup(attaquant, defenseur, pv_avant_la_touche, distance_du_coup):
		# ⭐⭐⭐ LA FENÊTRE REÇOIT LE VERDICT À SON OUVERTURE, MAIS NE L'ÉCRIT QU'À L'INSTANT DU COUP (22 déc. 2026) : le
		# coup est résolu depuis le début de cette fonction — « le résultat est déjà connu lorsqu'on joue la fenêtre
		# d'animation vu que c'est le plateau qui résout le combat en arrière », disait l'auteur —, mais il ne s'annonce
		# pas avant d'avoir porté. Voir `PopupDuCoup.montrer_le_resultat`, qui le garde, et `_ecrire_le_verdict`.
		_fenetre_du_coup.montrer_le_resultat(ligne)
		# ⭐⭐⭐⭐⭐ LE DUEL SE JOUE FENÊTRE OUVERTE (22 déc. 2026, défaut signalé par l'auteur : « je n'ai aucune
		# animation dans la popup — la popup donne juste les personnages en idle »).
		#
		# ⚠️⚠️ LES DEUX GESTES ÉTAIENT JOUÉS APRÈS `await ferme`, DONC APRÈS LE CLIC : la fenêtre se refermait
		# d'abord, et l'animation se déroulait ensuite devant personne — invisible, exactement comme un geste joué
		# hors de l'écran. Le défaut ne se voyait QUE sur les coups des SIENS, puisque c'est le seul cas où l'on
		# attend le clic : un monstre ne l'attend pas, et son duel se montrait donc très bien.
		#
		# ⚠️⚠️ SA PLACE N'EST PAS UN DÉTAIL, ET ELLE EST MESURÉE : il reste AVANT l'attente du clic, donc dans la
		# même foulée que l'ouverture — c'est ce que la vue de mise au point (`Tests/vue_popup_du_coup`) reproduit. Et
		# c'est la FENÊTRE qui décide quand sa réaction tombe (voir `attendre_l_instant_du_coup`) : sans série à
		# regarder, elle rend la main sans suspendre, et `_frapper` reste donc synchrone pour les essais.
		#
		# ⚠️ Le verdict est passé EN ENTIER (`tombe` compris, et le CRITIQUE depuis le 22 déc. 2026) : c'est le seul
		# instant où la fenêtre sait ce qui vient d'être jugé, et le repli sur `idle` n'est pas écrit ici — il vit dans
		# `AnimationsDeCreature`.
		#
		# ⭐⭐⭐⭐ ET LE CRITIQUE A ENFIN SON GESTE (22 déc. 2026, demande de l'auteur : « Celle-ci il faut qu'on la branche
		# sur un coup critique du coup ») : les règles le disent depuis toujours (`coup["critique"]`, cf.
		# `ActionsDeCombat.resoudre_un_coup`), la fenêtre annonce son pourcentage, et la planche du dépôt FE décrit cette
		# attaque à part entière (mode 3, 75 images) — mais personne ne la jouait. C'est donc l'écran, qui SEUL connaît le
		# verdict, qui le transmet.
		# ⭐⭐⭐⭐⭐ ET LA MÊME DISTANCE DÉCIDE DU GESTE (22 déc. 2026, règle de l'auteur : « exactement dès qu'on est à
		# plus d'une case ») : au contact l'arme frappe, au-delà elle est LANCÉE (voir GameConstants.CASES_DU_CONTACT).
		# ⚠️ ELLE EST MESURÉE PLUS HAUT, AVANT L'OUVERTURE, parce que la fenêtre s'en sert aussi pour sa mise en place —
		# et surtout parce que DEUX mesures pourraient ne pas dire la même chose le jour où le plateau bouge entre les
		# deux. Une seule valeur, une seule règle.
		_fenetre_du_coup.jouer_les_gestes(
			bool(coup["touche"]), bool(coup["tombe"]), bool(coup["critique"]), distance_du_coup
		)
		# ⭐⭐⭐⭐ LE JOURNAL RACONTE LE COUP À L'INSTANT OÙ IL PORTE (22 déc. 2026, demande de l'auteur : « on synchronise
		# également l'affichage du journal et de la barre de vie avec cet instant »).
		#
		# ⚠️⚠️ ELLE S'ÉCRIVAIT APRÈS LE CLIC — donc après tout : le joueur voyait la fenêtre se refermer, et le récit
		# arrivait ensuite, à contretemps de ce qu'il venait de regarder. C'est le même défaut que celui des gestes,
		# réglé de la même façon : ce qui raconte un coup se lit quand le coup porte.
		#
		# ⚠️ L'ATTENTE EST CELLE DE LA FENÊTRE (`attendre_l_instant_du_coup`) ET PAS UN SIGNAL : l'écran des héros
		# attend AUSSI le clic juste après, et un joueur qui clique pendant l'animation rendrait le second signal
		# impossible à attendre (l'attente ne s'abonne qu'une fois, par `await`). Un minuteur, lui, aboutit toujours.
		# ⚠️ Sans geste à regarder, elle ne suspend rien : les essais qui frappent sans animation restent synchrones.
		await _fenetre_du_coup.attendre_l_instant_du_coup()
		_dire(ligne)
		# ⭐⭐⭐⭐⭐ ET LE DÉFENSEUR RÉPOND, FENÊTRE ENCORE OUVERTE (24 déc. 2026, règle du mode stratégique) : c'est ICI,
		# et nulle part ailleurs, que la contre-attaque se joue — après le récit du coup reçu, AVANT l'attente du clic,
		# donc dans la même passe et sous les yeux du joueur. ⚠️⚠️ ET IL N'Y A TOUJOURS QU'UN SEUL CLIC : celui du bas,
		# qui referme la fenêtre (voir la ligne suivante) une fois l'échange entier raconté.
		await _jouer_la_contre_attaque(attaquant, defenseur)
		if _est_du_cote_des_heros(attaquant):
			await _fenetre_du_coup.ferme
	else:
		# ⚠️ SANS FENÊTRE (un système de combat sans pourcentages, une fenêtre désactivée, un essai qui frappe à
		# blanc), il n'y a aucun instant à attendre : la ligne part tout de suite, comme avant.
		_dire(ligne)
		# ⚠️ ET LA CONTRE-ATTAQUE A LIEU MÊME ICI : elle ne doit RIEN à la fenêtre — c'est une règle du mode, et un
		# écran sans duel n'a aucune raison de l'éteindre (elle n'y perd que ses gestes, faute de vignettes à jouer).
		await _jouer_la_contre_attaque(attaquant, defenseur)

	# ⚠️⚠️ LA LIGNE DU COUP NE S'ÉCRIT PLUS ICI (22 déc. 2026) : elle est écrite PLUS HAUT, à l'instant où le coup porte —
	# soit par l'attente de la fenêtre, soit par le repli qui vient de la dire. Elle était ici, après les gestes et après
	# le clic, et c'est justement ce décalage que l'auteur a signalé.

	if bool(coup["touche"]):
		# ⭐⭐⭐ L'ÉTAT QU'UNE ARME INFLIGE — l'épée empoisonnée, les crocs venimeux, la morsure glaciale : la même
		# règle que l'écran de combat d'origine, appelée de la même façon, par la couche partagée. Le plateau
		# l'ignorait ; il la connaît maintenant, sans qu'une ligne ait été écrite deux fois.
		var phrase_etat := ActionsDeCombat.appliquer_l_etat_de_l_attaque(attaquant, defenseur, resultat)
		if not phrase_etat.is_empty():
			_dire(phrase_etat)

	# ⚠️ CETTE LIGNE RESTE, ET ELLE N'EST PAS UN DOUBLON DU JOURNAL : le journal dit « (mort) » dans la ligne du
	# coup, mais c'est LE PLATEAU qui change ensuite — l'image se grise et le corps reste sur sa case (voir
	# `_laisser_le_corps`). Rien dans la mise en scène partagée ne parle des pions.
	if bool(coup["tombe"]):
		_dire("%s s'effondre." % _nom_colore(defenseur))
		_laisser_le_corps(defenseur)
	_rafraichir_les_etiquettes()


## ⭐⭐⭐ CE QUE L'ÉCRAN RÉPOND QUAND ON CLIQUE QUELQU'UN QU'ON NE PEUT PAS FRAPPER. Le silence était le défaut :
## le joueur croyait l'écran bloqué sur le premier ennemi qu'il avait pu toucher.
##
## ⚠️ Ici on EXPLIQUE, on ne juge pas : l'écart et l'allonge sont lus sur le plateau et sur l'arme tenue, et le
## message dit quoi faire (approcher par une case bleue).
func _expliquer_le_refus(vise: FicheEntite) -> void:
	if not vise.est_vivant():
		_dire("%s ne bouge plus." % _nom_colore(vise))
		return
	if plateau.camp_de(vise) == plateau.camp_de(unite_active):
		_dire(
			"%s est des vôtres : c'est une créature du camp d'en face qu'il faut viser."
			% _nom_colore(vise)
		)
		return
	var portee := _portee_de(unite_active)
	var ecart := plateau.distance_des_corps(
		plateau.origine_de(unite_active), plateau.taille_de(unite_active),
		plateau.origine_de(vise), plateau.taille_de(vise)
	)
	# ⭐⭐⭐ TROP PRÈS SE DIT AUSSI (24 déc. 2026, mode stratégique) : depuis que l'intervalle a un BAS, cliquer un voisin
	# de trop ne peut plus répondre « approchez-vous » — la phrase enverrait le joueur dans le mur. ⚠️⚠️ Le silence
	# serait pire encore : le joueur clique une cible que rien n'explique, et croit à un bug.
	var minimum := ReglesStrategiques.portee_minimale_de(unite_active)
	if ecart < minimum:
		_dire(
			"%s est à %d case(s) et votre allonge ne frappe qu'à partir de %d : écartez-vous d'une case bleue, puis frappez."
			% [_nom_colore(vise), ecart, minimum]
		)
		return
	_dire(
		"%s est à %d case(s) et votre allonge en fait %d : approchez-vous par une case bleue, puis frappez."
		% [_nom_colore(vise), ecart, portee]
	)


## ⭐⭐⭐ LE JOURNAL GARDE UN HISTORIQUE (16 déc. 2026, décision de l'auteur : « journal longueur fixe avec
## défilement »). Chaque phrase s'AJOUTE au lieu de remplacer la précédente : c'est ce qui permet de relire ce qui
## vient de se passer, et c'est ce qui donne au défilement une raison d'être. Le cadre du journal est borné, et
## `scroll_following` le fait descendre tout seul sur la dernière ligne (voir `_construire_le_panneau_de_droite`).
## ⚠️ LA MÉMOIRE EST PLAFONNÉE (voir LIGNES_JOURNAL_MAX) : on coupe par le DÉBUT, jamais par la fin — c'est la fin
## qu'on lit —, exactement comme le journal du combat classique retire ses vieux paragraphes (combat.gd::_log).
## ⭐⭐⭐ LE TOUR D'UN MONSTRE S'ARRÊTE ICI, ET ATTEND LE CLIC DU JOUEUR (16 déc. 2026, demande de l'auteur :
## « j'aimerais qu'on ait besoin de cliquer entre chaque action (quand le log affiche le texte de l'action) comme
## en mode classique, pour le moment les ennemis enchaînent leurs actions sans repos »).
##
## ⭐ C'EST LE MÊME GESTE QUE L'ÉCRAN CLASSIQUE, à la ligne près (voir Scenes/Battle/combat.gd::_log_et_attendre) :
## la ligne est déjà écrite, l'indicateur se montre, et on attend. L'appelant n'a rien d'autre à faire.
##
## ⚠️⚠️ LA TRAME DE SÉCURITÉ N'EST PAS UNE PRÉCAUTION DE CONFORT : `await validation_log_recue` reprend DANS l'émission
## du signal, donc sans elle le clic qui vient de fermer une attente en fermerait une seconde du même coup — et
## l'attente suivante passerait sans que personne ne l'ait lue. C'est la même ligne que dans l'autre écran.
##
## ⭐⭐⭐ LES LIGNES D'UN ADVERSAIRE NE DEMANDENT PAS DE CLIC (17 déc. 2026 — demande de l'auteur : « possible de
## mettre un seul clic à la fin de son tour »).
##
## ⚠️⚠️ LA GRILLE A DONC DEUX PORTES POUR UNE SEULE RÈGLE : celle-ci pour les lignes d'une ACTION — ce qui défile
## pendant qu'un adversaire joue —, et `_attendre_le_clic` pour ce que le joueur doit voir s'arrêter : LA FIN DU TOUR
## D'UN ADVERSAIRE, et tout ce qui appartient à un héros.
## ⚠️ ELLE NE DÉCIDE RIEN ELLE-MÊME : le cas de l'adversaire est le seul où l'on ne demande rien, et tout le reste
## part à `_attendre_le_clic`, qui porte le réglage (`GameConstants.CLIC_A_CHAQUE_ACTION`).
## ⚠️⚠️ SIX PORTES L'APPELLENT, ET PAS UNE DE PLUS : les quatre lignes d'ouverture d'un tour (`_ouvrir_le_tour` :
## les tics d'état, les recharges, les jets qui libèrent, le tour perdu), la ligne d'un PATRON (`dire`), la ligne du
## placement hybride, et la salve d'une attaque (`_porter_ses_coups`). Le déplacement, lui, n'attend rien du tout.
func _attendre_le_repos() -> void:
	if unite_active != null and not _est_un_heros(unite_active):
		return
	await _attendre_le_clic()


## ⭐⭐ LA PORTE DU CLIC — et le SEUL endroit qui demande quelque chose au joueur sur la grille.
##
## ⚠️⚠️ ELLE S'OUVRE APRÈS LE DERNIER MOT : tant que les dernières lignes ont défilé, l'attente suivante passerait
## sans que personne ne l'ait lue. C'est la même ligne que dans l'autre écran.
##
## ⚠️ ET UN COMBAT QUI SE TERMINE PENDANT L'ATTENTE (le monstre vient de tuer le dernier héros) NE L'OUVRE PAS : on
## ne fait pas attendre un clic sur un combat fini, sinon l'écran de fin resterait avec son « clic pour continuer ».
func _attendre_le_clic() -> void:
	if combat_fini or not is_instance_valid(self):
		return
	# ⭐⭐⭐ LE CLIC ENTRE LES LIGNES EST UN RÉGLAGE, PAS UNE OBLIGATION (17 déc. 2026 — demande de l'auteur : « mettre
	# une option dans constants.gd pour activer/désactiver le clic à chaque action » et « mettre une constante en
	# secondes lorsque le clic est désactivé pour séparer les actions de chacun »).
	# ⚠️⚠️ C'EST LA RÈGLE DE L'ÉCRAN CLASSIQUE, MOT POUR MOT (voir combat.gd::_log_et_attendre) : les deux écrans
	# obéissent au même réglage, et il n'en existe qu'un.
	# ⚠️⚠️ ÉTEINT, ON NE DEMANDE RIEN : ni clic, ni indicateur — une attente fantôme ferait clignoter l'écran pour un
	# clic que personne n'attend. Un battement de `PAUSE_ENTRE_LES_ACTIONS` sépare alors les lignes.
	# ⚠️ CE QUI NE CHANGE PAS : les CHOIX du joueur sur la grille (déplacer, viser, lancer) restent des clics — ce
	# réglage ne porte que sur l'attente ENTRE DEUX LIGNES de journal, comme dans le couloir.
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

## ⚠️ CETTE PREMIÈRE VERSION S'ARRÊTE ICI : elle annonce qui a gagné, et rien d'autre — ni butin, ni retour au
## donjon, ni écran de fin. C'est le travail que l'écran actuel fait déjà et que celui-ci reprendra.
##
## ⚠️⚠️ LE CAMP DU JOUEUR SE LIT PAR LA PORTE `_le_camp_du_joueur()` (21 déc. 2026), et non plus sur `equipe` seul :
## la sonde d'une mission a montré un combat qui s'annonçait « DÉFAITE » au premier tour avec son armée debout,
## simplement parce que la partie ne lui prêtait personne. Les unités d'une mission vivent dans `allies`.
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

	# ⭐⭐⭐ ET L'OBJECTIF D'UNE MISSION N'A PAS BESOIN D'UNE PORTE À LUI (21 déc. 2026) : le seul que le jeu sache
	# juger, « balayer », dit EXACTEMENT ce que cette règle-ci dit déjà — plus un ennemi debout, c'est gagné. Une
	# porte d'objectif viendra le jour où un objectif ne se lira plus dans ces deux boucles, et pas avant.
	if heros_debout and ennemis_debout:
		return false
	combat_fini = true
	positions_atteignables = {}
	cibles_possibles = []
	label_tour.text = "Victoire" if heros_debout else "Défaite"
	label_ordre.text = ""
	label_aide.text = "Le combat s'arrête ici : cet écran ne gère pas encore le retour, ni le butin."
	carte.queue_redraw()
	_annoncer_la_fin(heros_debout)
	return true


## ⭐⭐⭐ LE CAMP DU JOUEUR, TEL QU'IL SE JUGE QUAND LA FIN ARRIVE (21 déc. 2026) : la troupe de la partie ET les
## alliés. C'est la seule liste que la fin du combat a le droit de lire, et elle répond à une seule question — y
## a-t-il encore quelqu'un DE MON CÔTÉ debout ?
##
## ⚠️⚠️ ELLE N'INVENTE RIEN : les deuxièmes sont les alliés invoqués, qui ont TOUJOURS été du camp des héros
## (`CampTactique.HEROS`, ils se font soigner, on les cible comme des héros) — et une mission range ses unités au
## même endroit. Avant le 21 déc. 2026, la question se lisait sur `equipe` seul : une mission sans troupe
## s'annonçait donc VAINCUE au premier tour avec son armée intacte à l'écran (défaut vu par la sonde d'essai).
##
## ⚠️ LA PARTIE N'Y PERD RIEN : sans invocation et sans mission, `allies` est vide et cette liste est `equipe` au
## membre près — la fin se juge exactement comme hier. Et `_annoncer_la_fin` continue de partager l'expérience
## entre les membres de LA PARTIE : une unité de mission est un duplicata, elle ne monte pas de niveau.
func _le_camp_du_joueur() -> Array[FicheEntite]:
	var camp: Array[FicheEntite] = []
	camp.append_array(equipe)
	camp.append_array(allies)
	return camp


## ==============================================================================
## LA FIN DU COMBAT : LES GAINS, PUIS LE RETOUR
## ==============================================================================

## ⚠️⚠️ LE VERROU EST ICI, ET IL EST INDISPENSABLE : `_verifier_la_fin` ne se protège pas lui-même (il ne
## regarde pas `combat_fini` en entrant), et la couche APPLIQUE les gains — or, le butin et l'expérience, on
## ne les donne qu'une fois. Ces deux champs vivent à côté de la fonction qui les emploie plutôt qu'en tête de
## fichier, pour qu'on lise leurs deux raisons au même endroit.
var rapport_de_fin: RapportDeFin = null
var fin_annoncee: bool = false


## LA FIN DU COMBAT (14 déc. 2026) : son savoir n'est plus dans cet écran.
##
## ⭐⭐⭐ Le calcul des gains vit dans FinDeCombat, une seule fois pour tout le jeu — l'écran standard s'en
## servait déjà, mais le sien vivait CHEZ LUI, et le recopier ici aurait fait deux règles de butin. L'écran ne
## garde que ce qui est de l'écran : la fenêtre, les couleurs, la sauvegarde et le changement de scène.
##
## `heros_debout` dit à la fois la victoire et qui se partage l'expérience : c'est le même mot, et c'est voulu.
func _annoncer_la_fin(heros_debout: bool) -> void:
	if fin_annoncee:
		return
	fin_annoncee = true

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

	# ⭐⭐⭐ ET LA RENCONTRE SE CLÔT POUR DE VRAI (21 déc. 2026) : la même règle qu'à l'écran standard — les
	# états et les effets TEMPORAIRES levés, les rounds restants passés à l'horloge de la partie, et les
	# MINUTES_COMBAT ajoutées au temps de jeu. C'est ce qui manquait ici : un état temporaire survivait à une
	# victoire tactique, et rien n'avançait l'horloge.
	FinDeCombat.clore_la_rencontre(equipe)

	# ⚠️ LE PANNEAU PREND LA SOURIS, ET LUI SEUL : l'écran est en MOUSE_FILTER_IGNORE pour laisser jouer le
	# plateau (voir _construire_l_ecran), et il n'y a plus rien à cliquer sur le plateau quand c'est fini. Le
	# panneau ne couvre donc que le bas de l'écran, comme celui du tour.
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
	titre.text = "VICTOIRE !" if heros_debout else "L'ÉQUIPE A ÉTÉ VAINCUE..."
	titre.add_theme_color_override("font_color", Color.GOLD if heros_debout else Color.CRIMSON)
	colonne.add_child(titre)

	var details := Label.new()
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if heros_debout:
		# ⭐ LES PHRASES VIENNENT DU RAPPORT, jamais d'un calcul d'écran : c'est la règle qui les a écrites, et
		# elle dit exactement ce qu'elle a donné. Une victoire n'a rien à annoncer quand les monstres ne
		# laissent rien — c'est le cas le plus courant, leur chance de dépouille vaut souvent zéro.
		details.text = "\n".join(rapport_de_fin.lignes) if rapport_de_fin.a_quelque_chose_a_dire() \
			else "Les adversaires ne laissent rien derrière eux."
	else:
		details.text = "Votre équipe a été décimée dans les profondeurs du donjon..."
	colonne.add_child(details)

	var retour := GameState.scene_retour_combat if heros_debout \
		else FinDeCombat.scene_de_retour_apres_defaite()
	var bouton := Button.new()
	bouton.name = "Continuer"
	bouton.custom_minimum_size = Vector2(0, 40)
	bouton.text = "Retourner à l'arène" if retour == GameConstants.DEBUG_COMBAT else \
		("Continuer l'exploration" if heros_debout else "Retourner en ville")
	bouton.pressed.connect(func():
		# Le rappel à l'auberge n'a de sens que pour une vraie partie, après une défaite en ville — jamais dans
		# un essai de l'arène, dont l'équipe n'est pas celle de la partie en cours.
		if not heros_debout and retour == GameConstants.TOWN_HUB and GameState.equipe_active != null:
			GameState.equipe_active.position_donjon = Vector2i.ZERO
			GameState.rappeler_a_auberge(GameState.equipe_active)
		GameState.fond_combat_texture = null
		# ⭐⭐⭐ UN ESSAI NE S'ENREGISTRE JAMAIS, sur cet écran comme sur l'autre (voir
		# FinDeCombat.faut_enregistrer, qui porte la raison et la preuve).
		if FinDeCombat.faut_enregistrer(retour):
			GameState.sauvegarder_partie()
		get_tree().change_scene_to_file(retour)
	)
	colonne.add_child(bouton)

	label_aide.text = "Le combat est terminé."


## ==============================================================================
## LE DESSIN
## ==============================================================================

## ⭐⭐⭐ LES TUILES DE LA CARTE DE LA MISSION, PEINTES SOUS LE PLATEAU (21 déc. 2026, demande de l'auteur : « comme tu
## as dit les tuiles ne se dessinent pas sur la carte de combat tu peux faire »).
##
## ⚠️⚠️ ON RECHARGE LA SCÈNE, ET C'EST VOULU : une scène n'est pas une donnée de mission — `FicheMission` en porte le
## CHEMIN (voir `carte_de_niveau`) —, et c'est la seule façon d'avoir le dessin EXACT de l'auteur plutôt qu'une copie.
## La carte est instanciée, dépouillée de ses CALQUES DE TUILES, puis LIBÉRÉE : rien de la scène ne survit au-delà.
##
## ⚠️⚠️ ON NE PREND QUE LES CALQUES, JAMAIS LA CARTE ENTIÈRE : la scène de l'auteur porte aussi ses unités et sa zone de
## déploiement — des nœuds d'ÉDITION. Les peindre ici ferait apparaître chaque ennemi deux fois, et une zone bleue que
## personne n'a demandée. Les tuiles, elles, sont exactement ce qu'il a peint.
##
## ⚠️⚠️ ELLE SE BÂTIT HORS DE L'ARBRE, ET C'EST LA CONDITION DE SON SUCCÈS : elle est appelée AVANT `add_child(carte)`
## (voir `_construire_l_ecran`). Godot refuse un `add_child` sur un nœud qui se met en place — mesuré : le premier
## calque passait, les suivants non, et la carte se serait affichée AMPUTÉE sans rien dire. En différé, le défaut
## disparaissait mais la carte arrivait une image plus tard ; hors de l'arbre, tout descend d'un coup, sans piège.
##
## ⚠️ L'ÉCHELLE ET LE DÉCALAGE SONT CEUX DU PONT (voir `CarteStrategique`) : les cases du plateau sont plus grandes que
## celles de la carte, et les cases de la mission sont ramenées à l'origine du plateau. Le dessin suit les deux — sans
## quoi il s'afficherait à côté de la bataille qu'il représente.
func _peindre_les_tuiles() -> void:
	if carte == null or mission == null or mission.carte_de_niveau.is_empty():
		return
	var scene: PackedScene = load(mission.carte_de_niveau)
	if scene == null:
		return
	var modele := scene.instantiate()
	if modele == null:
		return
	tuiles_de_la_carte = Node2D.new()
	tuiles_de_la_carte.name = "TuilesDeLaCarte"
	# ⚠️⚠️ DERRIÈRE LE DESSIN DU PLATEAU, PAS DEVANT : un enfant est peint APRÈS son parent, donc des tuiles posées
	# sous `carte` recouvriraient le bleu du déplacement et le rouge des cibles. Un `z_index` négatif les fait passer
	# SOUS le dessin de `carte` — et elles suivent ainsi sa position et son défilement sans une ligne de plus.
	tuiles_de_la_carte.z_index = -1
	carte.add_child(tuiles_de_la_carte)
	for couche in _les_couches_de_tuiles(modele):
		# ⚠️⚠️ ON DÉTACHE PAR LE VRAI PARENT, ET NON PAR LE MODÈLE (mesuré le 21 déc. 2026) : un calque IMBRIQUÉ — sous
		# un nœud de décor, ce qu'une carte peut très bien faire — n'est pas un enfant direct de la scène.
		# `modele.remove_child` le laissait donc attaché, et l'ajout échouait dans la console (erreur d'`add_child`) :
		# le calque direct passait, l'autre non, et la carte se serait affichée AMPUTÉE sans rien dire. On demande donc
		# à chaque calque QUI EST SON PARENT. ⭐ C'est ce que `reparent()` ferait, mais lui exige une scène déjà dans
		# l'arbre, et la carte d'ici est montée hors de l'arbre — pour ne rien y laisser.
		var ancien := couche.get_parent()
		if ancien != null:
			ancien.remove_child(couche)
		# ⚠️⚠️ ET ON LÂCHE LE PROPRIÉTAIRE (mesuré le 21 déc. 2026) : un calque d'une scène appartient à sa RACINE
		# (`owner`), et Godot avertit alors que ce propriétaire devient incohérent — le calque vivrait sous un nœud qui
		# n'est plus de sa scène. Ce n'est pas une erreur, mais c'est du bruit dans la console de l'auteur, et un
		# avertissement qui n'apprend rien finit par cacher ceux qui apprennent quelque chose.
		couche.owner = null
		tuiles_de_la_carte.add_child(couche)
	var cote_de_la_carte := _la_taille_de_case_des_tuiles()
	modele.free()
	if cote_de_la_carte <= 0.0:
		return
	var cote := float(GameConstants.PIXELS_PAR_CASE)
	tuiles_de_la_carte.scale = Vector2.ONE * (cote / cote_de_la_carte)
	tuiles_de_la_carte.position = -Vector2(mission.origine_de_la_carte) * cote


## LES CALQUES DE TUILES D'UN NŒUD, par le TYPE et dans l'ordre de l'arbre (sous-dossiers compris) : c'est ce que
## l'auteur peint, et rien d'autre. ⚠️ Un `TileMap` (l'ancien type) n'est pas un `TileMapLayer` : il ne serait pas
## ramassé ici, et c'est volontaire — ce projet peint en `TileMapLayer` depuis sa conversion.
func _les_couches_de_tuiles(racine: Node) -> Array[TileMapLayer]:
	var couches: Array[TileMapLayer] = []
	for noeud in racine.get_children():
		if noeud is TileMapLayer:
			couches.append(noeud)
		couches.append_array(_les_couches_de_tuiles(noeud))
	return couches


## LA TAILLE D'UNE CASE DE LA CARTE, lue sur le premier calque qui déclare un TileSet. ⚠️ Zéro quand il n'y en a aucun :
## il n'y a alors rien à mettre à l'échelle du tout, et l'appelant s'arrête là plutôt que de diviser par zéro.
func _la_taille_de_case_des_tuiles() -> float:
	if tuiles_de_la_carte == null:
		return 0.0
	for couche in _les_couches_de_tuiles(tuiles_de_la_carte):
		if couche.tile_set != null and couche.tile_set.tile_size.x > 0:
			return float(couche.tile_set.tile_size.x)
	return 0.0


func _dessiner_la_carte() -> void:
	var cote := GameConstants.PIXELS_PAR_CASE
	var limite := Vector2(plateau.largeur, plateau.hauteur) * cote

	# ⭐⭐⭐⭐⭐ LES CASES DE TERRAIN, PEINTES PAR LEUR PROPRE TYPE (23 déc. 2026) : une case qui porte un type de
	# terrain se dessine de SA couleur — celle que l'auteur a réglée sur la fiche —, et une case qui coûte cher
	# SANS type garde le brun d'hier, devenu une constante du projet (`COULEUR_DU_TERRAIN_DIFFICILE`).
	#
	# ⚠️⚠️ ON NE PARCOURT PLUS `plateau.couts`, ET C'EST LE CŒUR DU CHANGEMENT : une case peinte par son TYPE n'y
	# est pas — le marais serait donc resté INVISIBLE pendant que le joueur y paie son déplacement. C'est le
	# plateau qui dit quelles cases montrer (`cases_de_terrain`, qui lit les deux dictionnaires), et l'écran ne
	# connaît plus qu'une liste. Les murs, eux, se lisent toujours sous les créatures, juste après.
	for case_du_terrain in plateau.cases_de_terrain():
		var type_du_sol := plateau.terrain_de(case_du_terrain)
		var teinte: Color = (
			type_du_sol.couleur if type_du_sol != null else GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
		)
		carte.draw_rect(Rect2(Vector2(case_du_terrain) * cote, Vector2(cote, cote)), teinte)
	# ⭐⭐⭐ ET LES MURS NE SE PEIGNENT PLUS QUAND LA CARTE LES MONTRE DÉJÀ (21 déc. 2026, retour de l'auteur avec sa
	# capture : « les zones avec un calque physique apparaissent sombre sur la carte »).
	#
	# ⚠️⚠️ CE NOIR VENAIT D'ICI, ET IL A DEUX MÉTIERS QUI S'EXCLUENT : sur un plateau SANS dessin (l'arène, une salle de
	# donjon sans tuiles), c'est LUI qui fait exister un mur — sans lui, un obstacle serait invisible et le joueur
	# cliquerait dans le vide. Sur une carte PEINTE, l'auteur a déjà dessiné ses murs : le noir ne fait plus que
	# masquer son travail. On ne le peint donc que quand il n'y a pas de carte à respecter.
	#
	# ⚠️ La règle se lit sur le DESSIN, jamais sur un mode : une carte de mission peut exister en tactique comme en
	# stratégique, et c'est la présence des tuiles qui décide (voir `tuiles_de_la_carte`).
	if tuiles_de_la_carte == null:
		for mur in plateau.obstacles:
			carte.draw_rect(
				Rect2(Vector2(mur) * cote, Vector2(cote, cote)),
				Color(0.08, 0.08, 0.1, 0.9)
			)

	# ⭐⭐ LA NAPPE DES CASES À PORTÉE, en jaune/orangé clair (demande de l'auteur, 14 déc. 2026) : le rouge dit
	# QUI l'unité peut frapper, la nappe dit OÙ elle peut agir — et c'est cette seconde réponse qui manquait pour
	# comprendre une arme longue, un arc ou un sort.
	# ⚠️⚠️ ELLE NE SE MONTRE QUE QUAND UN COUP EST ARMÉ OU QU'UN POUVOIR EST CHOISI : sans cela le plateau serait
	# peint en permanence, et une aide qui s'affiche toujours ne se lit plus. C'est aussi ce qui rend le bouton
	# « Attaquer » utile au-delà du clic : il allume la portée.
	# ⚠️ Elle se pose AVANT le bleu du déplacement : là où les deux se recouvrent, c'est le déplacement qui compte.
	if attaque_armee or not pouvoir_choisi.is_empty():
		for case_a_portee in _cases_a_portee():
			var boite_portee := Rect2(Vector2(case_a_portee) * cote, Vector2(cote, cote))
			carte.draw_rect(boite_portee, Color(1.0, 0.72, 0.25, 0.28))
			carte.draw_rect(boite_portee, Color(0.4, 0.25, 0.0, 0.6), false, 1.0)

	# Ce que l'unité active peut atteindre, puis qui elle peut frapper.
	#
	# ⚠️⚠️ LE BLEU DOIT SE LIRE SUR N'IMPORTE QUEL FOND : le premier essai donnait un aplat trop pâle, qui
	# disparaissait sur une image claire (une montagne enneigée) — et l'auteur veut justement des fonds
	# différents selon les combats. Le remplissage est donc franc, et chaque case porte son liseré sombre :
	# c'est ce qui fait voir la zone atteignable même par-dessus une image blanche.
	# ⭐⭐⭐ ON PEINT LE CORPS, PAS SON COIN (17 déc. 2026, retour de l'auteur : « on dirait qu'elle ne part pas bien de
	# sa base (normalement les cases sous ses pieds 3x3 aucune ne devrait être en vert) ») : voir
	# `_les_cases_du_ployage`, qui rend toutes les cases qu'une carcasse peut occuper, MOINS celles de ses pieds.
	# ⭐⭐⭐ ET LA ZONE BLEUE NE S'ALLUME PLUS QUE PAR « SE DÉPLACER » (21 déc. 2026, demande de l'auteur) : elle
	# s'affichait toute seule au début du tour, et le premier clic venu — y compris celui qui ferme un message — faisait
	# avancer le personnage. Le bouton est la porte du déplacement, et cette ligne la garde côté DESSIN.
	if deplacement_arme:
		for case_atteignable in _les_cases_du_ployage(positions_atteignables.keys(), unite_active):
			var boite := Rect2(Vector2(case_atteignable) * cote, Vector2(cote, cote))
			carte.draw_rect(boite, Color(0.15, 0.4, 1.0, 0.42))
			carte.draw_rect(boite, Color(0.05, 0.12, 0.35, 0.85), false, 2.0)

	# ⭐⭐⭐ LA MENACE DE L'UNITÉ ACTIVE (17 déc. 2026, demande de l'auteur : « pour le héros ACTIF en cours on peut
	# afficher en plus de son déplacement ses cases potentielles de menaces ? Ca peut aider à juger lors de son
	# déplacement où on se met »). Elle se peint APRÈS son bleu et AVANT celle de l'adversaire survolé : le héros qui
	# prépare son déplacement voit d'un même coup d'œil où son corps peut aller (le bleu) ET d'où il pourrait frapper
	# (le jaune). ⚠️ Ce sont les MÊMES COULEURS que la nappe d'un adversaire, et c'est voulu : c'est la même
	# information. ⚠️ Seulement le jaune — son vert est déjà son bleu.
	# ⚠️⚠️ ON NE PEINT PAS SES PROPRES CASES BLEUES (mesuré à l'écran : un héros à longue portée menaçait 150 cases,
	# dont tout son déplacement — le bleu virait à l'olive et l'on ne voyait plus où l'on pouvait se poser, c'est-à-dire
	# exactement ce que cette nappe est censée aider à choisir). La menace ne se peint donc QUE là où elle déborde du
	# déplacement : le bleu reste bleu, et la zone que l'on gagne en s'arrêtant là se voit autour.
	for case_de_sa_menace in _la_menace_de_l_unite_active():
		# ⚠️ LE TROU N'A DE SENS QUE SI LE BLEU EST LÀ (21 déc. 2026) : ce `continue` empêche la nappe de peindre
		# par-dessus le déplacement du héros — or, quand le déplacement n'est pas armé, il n'y a plus de bleu à
		# protéger, et laisser le trou rendrait la menace illisible au milieu de son propre cercle.
		if deplacement_arme and positions_atteignables.has(case_de_sa_menace):
			continue
		var boite_sienne := Rect2(Vector2(case_de_sa_menace) * cote, Vector2(cote, cote))
		carte.draw_rect(boite_sienne, Color(1.0, 0.88, 0.2, 0.30))
		carte.draw_rect(boite_sienne, Color(0.4, 0.32, 0.0, 0.65), false, 1.0)

	# ⭐⭐⭐ LA ZONE DE MENACE DE L'ADVERSAIRE SURVOLÉ (16 déc. 2026, troisième demande de l'auteur) : VERTE pour son
	# déplacement, JAUNE pour sa zone de menace — jusqu'où il peut me toucher ce tour-ci (voir `_la_menace_survolee`,
	# qui décide seule, et qui se tait dès qu'une option est armée).
	#
	# ⚠️⚠️ ELLE PASSE **AU-DESSUS DU BLEU** depuis le 17 déc. 2026 (demande de l'auteur : « Oui tu peux faire pareil
	# pour un héros actif »). Elle était tout en bas de la pile, et le bleu du déplacement du héros la recouvrait
	# largement — or c'est justement au tour d'un héros, quand son bleu est ouvert, qu'on veut savoir où l'ennemi
	# peut frapper. Les deux sont translucides : le bleu reste lisible sous elle.
	# ⚠️ ELLE RESTE SOUS la forme visée (magenta) et sous le rouge des cibles : celles-là disent ce que le JOUEUR est
	# en train de faire, et elles passent avant ce que l'adversaire pourrait faire.
	#
	# ⚠️⚠️ LE JAUNE PASSE AVANT LE VERT : le jaune n'est pas la portée depuis la case du monstre, mais sa ZONE DE
	# MENACE, qui s'étend AU-DELÀ de son déplacement — le vert ne le cache donc plus, il le COMPLÈTE. Là où les deux
	# se croisent, c'est le déplacement qui compte (« je peux m'arrêter là » avant « je peux te toucher de là »),
	# exactement comme le bleu du joueur passe devant son propre jaune.
	var menace := _la_menace_survolee()
	if not menace.is_empty():
		for case_menacee: Vector2i in menace["portee"]:
			var boite_menacee := Rect2(Vector2(case_menacee) * cote, Vector2(cote, cote))
			carte.draw_rect(boite_menacee, Color(1.0, 0.88, 0.2, 0.30))
			carte.draw_rect(boite_menacee, Color(0.4, 0.32, 0.0, 0.65), false, 1.0)
		for case_de_menace: Vector2i in _les_cases_du_ployage(
			menace["deplacement"], menace.get("qui", null)
		):
			var boite_menace := Rect2(Vector2(case_de_menace) * cote, Vector2(cote, cote))
			carte.draw_rect(boite_menace, Color(0.25, 0.85, 0.35, 0.30))
			carte.draw_rect(boite_menace, Color(0.02, 0.25, 0.08, 0.75), false, 1.0)

	# ⭐⭐⭐ LA FORME DE LA ZONE VISÉE (14 déc. 2026, quatrième demande de l'auteur), en rouge/magenta clair, comme
	# il l'a choisi. Elle se montre pendant qu'on VISE — un pouvoir de zone choisi, et une case survolée — et elle
	# passe APRÈS le bleu : c'est alors l'information la plus importante, celle qui dit qui va être pris.
	# ⚠️ QUELLES CASES, ET POURQUOI CELLES-LÀ : tout est dit dans _la_forme_visee, qui demande la forme à la RÈGLE
	# et non à une seconde formule. Ici, on ne fait que peindre ce qu'elle rend.
	for cellule in _la_forme_visee():
		var boite_forme := Rect2(Vector2(cellule) * cote, Vector2(cote, cote))
		carte.draw_rect(boite_forme, Color(1.0, 0.35, 0.6, 0.38))
		carte.draw_rect(boite_forme, Color(0.45, 0.0, 0.2, 0.9), false, 2.0)

	# Qui l'unité active peut frapper : même traitement que le bleu, pour la même raison.
	for cible in cibles_possibles:
		for cellule in plateau.cellules_de(cible):
			var boite := Rect2(Vector2(cellule) * cote, Vector2(cote, cote))
			carte.draw_rect(boite, Color(1.0, 0.2, 0.15, 0.42))
			carte.draw_rect(boite, Color(0.3, 0.02, 0.0, 0.85), false, 2.0)

	# La grille, par-dessus tout : c'est elle qui fait lire des cases.
	for x in range(plateau.largeur + 1):
		carte.draw_line(Vector2(x * cote, 0), Vector2(x * cote, limite.y), Color(1, 1, 1, 0.12), 1.0)
	for y in range(plateau.hauteur + 1):
		carte.draw_line(Vector2(0, y * cote), Vector2(limite.x, y * cote), Color(1, 1, 1, 0.12), 1.0)

	if unite_active != null and plateau.est_posee(unite_active):
		for cellule in plateau.cellules_de(unite_active):
			carte.draw_rect(
				Rect2(Vector2(cellule) * cote, Vector2(cote, cote)),
				Color(1.0, 0.85, 0.3, 0.9), false, 3.0
			)


## ==============================================================================
## LES CLICS
## ==============================================================================

## ==============================================================================
## LA SOURIS — CE QU'ELLE ATTEND, ET CE QU'ELLE TOUCHE (16 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ DEUX CHOSES SE PASSENT ICI, ET LES DEUX DOIVENT ARRIVER AVANT LE GUILLAUME-CI DES CONTROLS : `_input` passe
## AVANT `_unhandled_input`, et avant qu'un Control ne consomme l'événement.
##
## 1. LE CLIC QUI FERME L'ATTENTE D'UN TOUR DE MONSTRE (voir `_attendre_le_clic`). ⚠️⚠️ IL EST ICI ET NON DANS
## `_unhandled_input` POUR UNE RAISON DÉCISIVE : un clic sur un BOUTON du panneau est avalé par ce bouton
## (`MOUSE_FILTER_STOP`) et n'atteint JAMAIS `_unhandled_input` — le joueur cliquerait dans le panneau et l'écran
## aurait l'air figé. C'est le choix de l'écran classique, qui ferme ses lignes de journal dans `_input` pour la
## même raison (voir combat.gd::_input).
## ⚠️ RIEN N'EST MARQUÉ COMME TRAITÉ : l'événement continue sa route, le bouton reçoit son clic, et le refus
## éventuel de l'écran aussi. C'est sans danger pendant l'attente — `unite_active` est un monstre, donc tous les
## ordres de héros sont déjà refusés par `_unhandled_input`.
##
## 2. LE SURVOL DU PLATEAU, DONT LA CASE EST RETENUE POUR TOUT LE DESSIN (voir `_suivre_la_souris`).
func _input(event: InputEvent) -> void:
	if en_attente_validation:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			en_attente_validation = false
			validation_log_recue.emit()
			return
	# ⭐⭐⭐ LE SURVOL EST SUIVI ICI, ET C'EST LE CŒUR DE LA CORRECTION DU 19 DÉC. 2026. L'auteur, mot pour mot :
	# « quand je survole un ennemi avec la souris sa zone de déplacement + menace doit s'afficher en vert/jaune (et
	# disparaître si la souris quitte cet ennemi) mais ce n'est pas le cas. Cette zone s'est affichée une fois et
	# est restée. » ⚠️⚠️ LA RÈGLE N'Y ÉTAIT POUR RIEN : la case survolée n'était retenue que PENDANT une visée de
	# zone, donc rien ne s'affichait au survol ordinaire — et elle restait figée sur la dernière case visée, donc la
	# nappe apparaissait au moment où l'on annulait la visée (le « une fois » de l'auteur) et ne s'éteignait plus.
	# ⚠️ Et `_input` plutôt que `_unhandled_input` : le panneau du bas avale les mouvements qui le traversent, donc
	# sortir de la carte par le bas laisserait la nappe allumée derrière le joueur.
	if event is InputEventMouseMotion:
		_suivre_la_souris((event as InputEventMouseMotion).position)


## ⭐⭐⭐ LA CASE SOUS LA SOURIS, RETENUE POUR TOUT LE DESSIN : la nappe de menace d'un adversaire (voir
## `_la_menace_survolee`) et l'aperçu de la forme d'une zone visée (voir `_suivre_la_zone_du_regard`).
##
## ⚠️⚠️ C'EST LE SEUL ENDROIT QUI ÉCRIT `case_survolee` : un état qu'on écrit de plusieurs côtés est un état qu'on
## oublie d'éteindre quelque part — c'est exactement ce qui est arrivé jusqu'au 16 déc. 2026, où la seule écriture
## vivait dans la branche d'une visée de zone.
##
## ⚠️ ON NE REDESSINE QUE QUAND LA CASE CHANGE : un mouvement de souris arrive des dizaines de fois par seconde, et
## les trois quarts du temps il ne fait que passer à l'intérieur d'une case. Rien n'est posé, rien n'est dit — c'est
## le prochain dessin qui se sert de cette case.
func _suivre_la_souris(position_ecran: Vector2) -> void:
	if plateau == null or carte == null:
		return
	var survolee := plateau.case_de_pixels(position_ecran - carte.position)
	# ⚠️ Hors du plateau, `case_de_pixels` peut rendre n'importe quoi : on ne garde que du vrai, et la case
	# impossible éteint tout le reste — c'est déjà la convention de `case_survolee`, et c'est elle qui fait
	# disparaître la nappe quand la souris sort de la carte.
	# ⭐⭐⭐ L'INFO-BULLE SE SUIT, ET ELLE S'ÉTEINT QUAND LA SOURIS QUITTE UNE PROIE (21 déc. 2026, retour de
	# l'auteur : « le tooltip ne disparaît plus une fois affiché »).
	# ⚠️⚠️ ELLE SE REMET À JOUR ICI, À CHAQUE MOUVEMENT, ET AVANT LE RETOUR ANTICIPÉ : accrochée au DESSIN de la
	# nappe (première version), elle ne changeait que sur une case qui change — elle restait donc allumée au-dessus
	# d'un sol vide, et c'est exactement ce qu'il a vu. La source de vérité, c'est la case sous la souris, et elle est
	# ici.
	_accorder_l_info_de_survol(_le_combattant_sur(survolee) if plateau.est_dans_la_carte(survolee) else null)
	if label_survol != null and label_survol.visible:
		label_survol.position = position_ecran + Vector2(18.0, 16.0)
	if not plateau.est_dans_la_carte(survolee):
		survolee = Vector2i(-1, -1)
	if survolee == case_survolee:
		return
	case_survolee = survolee
	# ⭐⭐⭐ L'APERÇU D'UNE ZONE VISÉE SUIT LA CASE COMME AVANT (16 déc. 2026) : il ne se pose QUE si un pouvoir de
	# zone est armé, et c'est `_le_pouvoir_vise_une_zone` qui le dit. La nappe de menace, elle, se tait dès qu'une
	# option est armée — c'est `_la_menace_survolee` qui décide, et personne d'autre.
	var cap_survole: FicheCapacite = pouvoir_choisi.get("capacite", null)
	if _le_pouvoir_se_vise_sur_une_case(cap_survole):
		_suivre_la_zone_du_regard(cap_survole)
	carte.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# ⭐⭐ LA MOLETTE FAIT DÉFILER LA VUE, ET ELLE PASSE LA PREMIÈRE (14 déc. 2026) : un événement de molette EST
	# un InputEventMouseButton, donc le garde du clic gauche plus bas le refuserait et il ne se passerait rien
	# du tout. Défiler est une affaire de VUE : cela reste permis même quand le combat est fini, quand une image
	# est en cours, ou après une action — c'est pourquoi cette branche est placée avant tous les autres refus.
	# ⚠️ Les deux autres façons que l'auteur a évoquées (souris au bord, clic-glissé) demandent de surveiller la
	# position ou de suivre un bouton maintenu, et la seconde se confondrait avec le clic qui fait jouer. La
	# molette est immédiate et ne peut pas être prise pour un ordre de jeu : on commence par elle.
	# ⭐⭐⭐ LA SOURIS QUI PASSE AU-DESSUS DE LA CARTE (14 déc. 2026, quatrième demande de l'auteur) : c'est ce qui
	# permet de montrer la FORME d'une capacité de zone là où elle tomberait, avant de la poser — et la MENACE de
	# l'adversaire survolé (voir `_la_menace_survolee`).
	# ⚠️⚠️ CE SUIVI N'EST PLUS ICI, IL EST DANS `_input` (16 déc. 2026, voir `_suivre_la_souris`) : ici, il ne
	# suivait la souris QUE pendant une visée de zone. La nappe de menace ne pouvait donc pas s'afficher au survol
	# ordinaire, et la case survolée restait figée sur la dernière visée — l'auteur a vu la nappe s'afficher une fois
	# et ne plus jamais s'éteindre. ⚠️ ET `_input` VOIT TOUS LES MOUVEMENTS, y compris ceux que le panneau du bas
	# avale en les traversant : ce guichet-ci ne les verrait jamais, et la nappe resterait allumée sous le panneau.
	# ⭐⭐⭐ LE CLIC DROIT ANNULE LA SÉLECTION, ET LA TOUCHE R FAIT PIVOTER LE MUR (16 déc. 2026, demande de
	# l'auteur). ⚠️ ILS PASSENT AVANT TOUT LE RESTE, et c'est nécessaire : le survol juste en dessous ne regarde
	# que les mouvements de souris, et plus bas le garde du clic GAUCHE refuse tout ce qui n'est pas le bouton
	# gauche — un clic droit ou une touche qui tomberaient jusque-là ne feraient rien du tout, et sans le dire.
	# ⭐⭐⭐ LE CLAVIER N'ÉTAIT ÉCOUTÉ NULLE PART AVANT AUJOURD'HUI : « R » pour « rotate » est donc libre, et la
	# molette, elle, reste au défilement (voir plus bas). ⚠️⚠️ CETTE BRANCHE DOIT RESTER AVANT LE GARDE
	# `not (event is InputEventMouseButton)` : une touche n'est pas un clic, et placée après, elle serait refusée
	# sans rien faire.
	if event is InputEventKey:
		var touche := event as InputEventKey
		if touche.pressed and not touche.echo and touche.keycode == KEY_R:
			_faire_pivoter_le_mur()
			return
	if event is InputEventMouseButton:
		var droit := event as InputEventMouseButton
		if droit.pressed and droit.button_index == MOUSE_BUTTON_RIGHT:
			# ⭐⭐⭐ LE CLIC DROIT SUR UN COMBATTANT OUVRE SA FICHE (16 déc. 2026, demande de l'auteur), avant de
			# retomber sur l'annulation — voir `_ouvrir_la_fiche_sous_la_souris`, qui reprend la fiche du héros en
			# LECTURE SEULE et celle de la créature avec ses « ??? ».
			# ⚠️⚠️ L'ANNULATION GARDE LA PRIORITÉ QUAND UN POUVOIR EST EN COURS, et c'est la règle du classique :
			# là-bas, le clic droit annule dès qu'un sous-menu est ouvert et n'ouvre une fiche qu'au menu
			# principal. Interrompre une visée par une fiche, ce serait perdre un geste pour lire un portrait.
			if pouvoir_choisi.is_empty() and _ouvrir_la_fiche_sous_la_souris(droit.position):
				return
			_annuler_la_selection()
			return

	# ⚠️⚠️ LE SUIVI DE LA SOURIS N'EST PLUS DANS CE GUILLAUME-CI (16 déc. 2026) : il est dans `_input`, où il voit
	# AUSSI les mouvements que ce guichet-ci ne reçoit jamais. Voir `_suivre_la_souris`, et la note du haut de
	# `_unhandled_input` — c'est cette dispersion qui avait fait naître le défaut du survol.
	if event is InputEventMouseButton:
		var molette := event as InputEventMouseButton
		if molette.pressed and molette.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			# ⚠️ La molette déplace la vue ; vers le haut, on remonte. Le bornage se fait dans _placer_la_carte, qui
			# ramène le défilement dans ses limites AXE PAR AXE avant de reposer la carte.
			# ⭐⭐⭐ MAJ + MOLETTE DÉFILE HORIZONTALEMENT (21 déc. 2026, retour de l'auteur : « en mode déploiement on ne
			# peut pas faire défiler la carte pour voir où se situent les ennemis (on peut faire défiler haut bas avec la
			# molette mais pas droite gauche) »).
			# ⚠️ RIEN NE MANQUAIT AU DÉFILEMENT LUI-MÊME : `_placer_la_carte` borne DÉJÀ les deux axes séparément (voir
			# `defilement`), et un plateau plus large que la zone produit un débordement horizontal depuis le premier
			# jour. Il ne manquait que le GESTE, et c'est pour ça que la correction tient en trois lignes.
			# ⚠️ MAJ PLUTÔT QUE DES BOUTONS DE MOLETTE LATÉRALE : toutes les souris n'en ont pas, alors que toute souris a
			# une touche MAJ. Le pas reste UNE CASE, exactement comme la verticale — la vue ne saute pas.
			var pas := -GameConstants.PIXELS_PAR_CASE if molette.button_index == MOUSE_BUTTON_WHEEL_UP \
				else GameConstants.PIXELS_PAR_CASE
			if molette.shift_pressed:
				defilement.x += pas
			else:
				defilement.y += pas
			_placer_la_carte()
			return
	# ⭐⭐⭐ LE CLIC QUI DÉSIGNE UNE AUTRE UNITÉ (21 déc. 2026) : il passe avant le reste de la main quand il tombe SUR un
	# allié à qui l'on peut passer la main — et SEULEMENT là. Tout le reste du plateau (une case bleue, une cible rouge)
	# continue sa route normale : le joueur peut donc jouer son tour ET changer d'avis.
	#
	# ⚠️⚠️ ET RIEN PENDANT QU'UN MESSAGE ATTEND : l'attente est prise dans `_input`, qui ne marque rien comme traité —
	# ce clic-là arriverait donc ici et ferait passer la main au lieu de fermer la phrase. C'est le défaut que l'auteur
	# a rencontré avec le déplacement, et il ne revient pas par cette porte-ci.
	if en_attente_du_choix and not en_attente_validation and event is InputEventMouseButton:
		var choix := event as InputEventMouseButton
		if choix.pressed and choix.button_index == MOUSE_BUTTON_LEFT \
				and _un_allie_a_qui_passer_la_main(choix.position):
			_choisir_l_unite_qui_agit(choix.position)
			return
	# ⭐⭐⭐ LA SOURIS NE COMMANDE QUE CE QUE LE JOUEUR COMMANDE (21 déc. 2026) : un héros, et un allié invoqué quand
	# la constante du projet le lui donne (voir `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA` et
	# `_est_commande_par_le_joueur`). Un monstre — et un allié que l'IA mène — ne se clique pas : son tour se joue
	# tout seul, et un clic pendant ce temps ne doit rien faire.
	if combat_fini or unite_active == null or not _est_commande_par_le_joueur(unite_active):
		return
	# ⚠️ Tant qu'une image marche, aucun clic n'est pris : les règles sont déjà à jour, un second clic agirait
	# donc depuis la case d'arrivée pendant que le combattant y glisse encore.
	if mouvement_en_cours:
		return
	# ⚠️⚠️ CE GARDE A DÉMÉNAGÉ PLUS BAS, APRÈS LA LECTURE DE LA CASE CLIQUÉE (16 déc. 2026). Il refusait ici TOUT
	# clic une fois l'action prise, y compris une case bleue : la zone restait dessinée — la liste survit bien à
	# l'action, c'est ce que la séparation a changé — et le héros ne bougeait plus pour autant. ⭐ Un refus doit
	# distinguer ce qui reste permis ; son nouveau texte est juste après la lecture de `vise`.
	if not (event is InputEventMouseButton):
		return
	var clic := event as InputEventMouseButton
	if not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	# ⭐⭐⭐ PENDANT LE PLACEMENT, LE CLIC SUR UN HÉROS LE PREND (21 déc. 2026) : c'est le geste de « cliquez l'une de
	# vos unités » d'un mode sans initiative, mais il ne peut pas passer par `en_attente_du_choix` — à ce moment-là
	# aucun tour n'est ouvert, donc rien ne le demande. La zone bleue suit le héros choisi.
	if placement_en_cours:
		var choisi := _le_heros_clique(clic.position)
		# ⭐⭐⭐ SI CE CLIC TOMBE SUR UNE CASE DE LA ZONE TENUE PAR UN DES SIENS, LES DEUX ÉCHANGENT LEUR PLACE (21 déc.
		# 2026, mesuré : la carte de l'auteur peint TROIS cases pour TROIS héros — la zone est donc PLEINE, aucune case
		# libre n'existe, et sans échange aucun déplacement n'est possible). C'est le geste du genre : celui qu'on a dans
		# la main prend la place de celui qu'on clique, et c'est le second qui prend la main — de quoi composer n'importe
		# quelle disposition dans la zone.
		#
		# ⚠️⚠️ ON NE L'ÉCHANGE QUE SI LA CASE EST BLEUE — donc si le corps de l'autre peut vraiment s'y tenir —, ET POUR
		# DEUX CORPS D'UNE CASE. Partout ailleurs (un allié hors de la zone, un grand corps), le clic garde son sens
		# d'hier : il CHANGE le héros qu'on place, sans rien bouger sur le plateau.
		var case_du_clic := plateau.case_de_pixels(clic.position - carte.position)
		# ⚠️ DÉSARMÉ : voir ECHANGE_AU_CLIC. Le clic qui choisit un autre héros ne fait plus que le PRENDRE (le bloc
		# juste après), donc aucun pion ne bouge quand on change d'unité.
		if ECHANGE_AU_CLIC and choisi != null and choisi != unite_active \
				and positions_atteignables.has(case_du_clic) \
				and plateau.taille_de(unite_active) == Vector2i.ONE \
				and plateau.taille_de(choisi) == Vector2i.ONE:
			var autre := unite_active
			_echanger_deux_heros(autre, choisi)
			heros_en_placement = choisi
			unite_active = choisi
			_rafraichir_les_cellules_du_placement()
			label_aide.text = AIDE_DU_PLACEMENT
			_dire("%s et %s ont échangé leur place." % [_nom_colore(autre), _nom_colore(choisi)])
			return
		if choisi != null and choisi != unite_active:
			heros_en_placement = choisi
			unite_active = choisi
			_rafraichir_les_cellules_du_placement()
			label_aide.text = AIDE_DU_PLACEMENT
			return
	# ⚠️⚠️ ET RIEN NE SE JOUE PENDANT QU'UN MESSAGE ATTEND (21 déc. 2026). L'attente d'un clic est prise dans
	# `_input`, qui ne marque RIEN comme traité — c'est voulu, pour que le bouton reçoive aussi le sien — donc le
	# même clic arrivait jusqu'ici et faisait avancer le personnage. C'est exactement ce que l'auteur a rencontré :
	# « ça m'est arrivé plusieurs fois de cliquer pour un message et en même temps de déplacer mon prochain
	# personnage ». ⭐ Le garde est posé ICI, APRÈS la molette, la touche R et le clic droit : eux restent permis
	# pendant une attente (voir les notes du haut de cette fonction), seul l'ORDRE DE JEU attend la fin du message.
	if en_attente_validation:
		return

	var case_visee := plateau.case_de_pixels(clic.position - carte.position)
	if not plateau.est_dans_la_carte(case_visee):
		return

	var vise: Variant = plateau.unite_sur(case_visee)
	# ⭐⭐⭐ OÙ CE CLIC DÉPLACERAIT LE CORPS (17 déc. 2026) : un corps de PLUSIEURS cases se clique n'importe où dans la
	# zone que sa carcasse peut occuper, pas seulement sur le coin haut-gauche qui la représente (voir
	# `PlateauTactique.arrivee_pour_case`). Un corps d'UNE case rend exactement la case cliquée : rien ne change donc
	# pour les héros, qui sont tous d'une case aujourd'hui.
	var arrivee := plateau.arrivee_pour_case(case_visee, positions_atteignables, unite_active)
	# ⭐⭐⭐ APRÈS UNE ACTION, LE DÉPLACEMENT RESTE OUVERT — ET LUI SEUL (décision de l'auteur, 16 déc. 2026 : « on
	# peut agir et se déplacer ensuite, ou se déplacer en partie, agir et terminer son déplacement »).
	# ⚠️⚠️ LE REFUS VIVAIT PLUS HAUT ET NE DISTINGUAIT RIEN : il renvoyait le clic dès que l'action était prise,
	# donc une case bleue aussi. C'est ce que l'auteur a vu en jouant — « je ne peux pas me déplacer de nouveau
	# après avoir agi, mais la zone bleue m'indique bien un déplacement restant ». ⭐ Et le refus S'EXPLIQUE au lieu
	# de laisser cliquer dans le vide : dans cet écran, un refus muet est un défaut d'écran.
	if action_prise and arrivee == Vector2i(-1, -1):
		if vise == null:
			_dire("L'action est prise pour ce tour ; il vous reste le déplacement.")
		else:
			_dire("L'action est prise pour ce tour : %s ne peut plus être visé." % _nom_colore(vise))
		return
	# ⭐⭐⭐ UN POUVOIR DE ZONE SE POSE SUR UNE CASE, ET AVANT TOUTE AUTRE CHOSE : c'est l'endroit cliqué qui décide
	# de qui la zone prend, et non la créature qui s'y trouve — le pouvoir n'est donc pas lancé ici, il est POSÉ
	# (voir _poser_la_zone). ⚠️ Ce contrôle passe AVANT le déplacement : viser une case ne doit pas faire avancer.
	if not pouvoir_choisi.is_empty() and _le_pouvoir_se_vise_sur_une_case(pouvoir_choisi.get("capacite", null)):
		_poser_la_zone(case_visee)
		return
	# ⭐⭐⭐ UN POUVOIR CHOISI PASSE AVANT L'ARME : le joueur a désigné ce qu'il lance, c'est donc lui qui décide
	# — et `cibles_possibles` ne contient alors que ce que CE pouvoir peut prendre. Un refus s'explique.
	if vise != null and vise is FicheEntite and not pouvoir_choisi.is_empty():
		if cibles_possibles.has(vise):
			_lancer_le_pouvoir(vise)
		else:
			_expliquer_le_refus_du_pouvoir(vise)
		return
	if vise != null and cibles_possibles.has(vise):
		# ⚠️⚠️⚠️ LE VERROU EST ICI, ET NULLE PART AILLEURS (14 déc. 2026). Il est posé DANS la branche de frappe,
		# et pas plus haut, pour une raison précise : un clic sur un ennemi HORS D'ALLONGE doit continuer de
		# recevoir son explication habituelle (voir plus bas), qui est un vrai service au joueur. Seule la frappe
		# elle-même demande d'avoir choisi.
		if not attaque_armee:
			_dire("Choisissez « Attaquer » pour porter un coup.")
			return
		# ⚠️⚠️ UNE SEULE ATTAQUE PAR TOUR : c'est la règle du crawler, où un combattant agit une fois. Après le
		# coup, plus rien n'est cliquable — ni une case, ni une autre proie — et « Fin du tour » est la seule
		# sortie. Sans cela, la première version recalculait les cibles après la frappe et l'on pouvait frapper
		# indéfiniment tant que la cible restait debout : ce n'était plus un tour, c'était une moisson.
		# ⭐⭐⭐ MAIS LE SYSTÈME PEUT EN DONNER PLUSIEURS PAR ACTION (21 déc. 2026, mode stratégique) : on lui demande
		# donc, et la règle du crawler reste seule juge quand il n'a pas d'avis (voir _porter_les_coups_de_l_arme).
		await _porter_les_coups_de_l_arme(unite_active, vise)
		attaque_armee = false
		# ⭐ Une attaque DÉPENSE l'action, comme une posture ou une cachette : une seule voie pour le dire.
		_depenser_l_action(_type_action_du_coup_de_base(unite_active))
		if not unite_active.est_vivant() or _verifier_la_fin():
			return
		return

	# ⭐⭐⭐ POURQUOI ÇA NE MARCHE PAS — LE REFUS S'EXPLIQUE (13 déc. 2026). L'auteur : « l'action bloque sur le
	# premier adversaire ». En vérité les adversaires suivants étaient HORS D'ALLONGE, et cliquer sur eux ne
	# disait RIEN : ni coup, ni raison. L'écran semblait bloqué alors que la règle avait raison de refuser.
	# ⚠️ Un refus muet est un défaut d'écran, même quand la règle est bonne.
	if vise != null and vise is FicheEntite:
		_expliquer_le_refus(vise)
		return

	if arrivee != Vector2i(-1, -1) and (vise == null or vise == unite_active):
		# ⭐⭐⭐ ON NE BOUGE QUE SI LE DÉPLACEMENT A ÉTÉ OUVERT (21 déc. 2026, demande de l'auteur). Un refus
		# s'explique, comme partout dans cet écran : le joueur doit savoir quel bouton ouvrir, pas deviner.
		if not deplacement_arme:
			_dire("Cliquez « Se déplacer » pour ouvrir vos cases bleues.")
			return
		_deplacer(unite_active, arrivee)
		# ⭐⭐⭐ PENDANT LE PLACEMENT, LA ZONE NE SE RÉDUIT PAS (21 déc. 2026) : le joueur ne dépense aucun point de
		# mouvement, il choisit une place dans celle qu'on lui a donnée. On repose donc la MÊME zone — recalculée sur
		# le plateau, qui vient d'enregistrer le corps à sa nouvelle case — au lieu de la recalculer aux points de
		# mouvement. ⚠️ Sans cette branche, placer un héros le laisserait avec une zone de déplacement ordinaire, et le
		# reste de sa zone de déploiement disparaîtrait sous ses yeux.
		if placement_en_cours:
			_rafraichir_les_cellules_du_placement()
			label_aide.text = AIDE_DU_PLACEMENT
			return
		# ⭐⭐ LE RESTE DU DÉPLACEMENT RESTE DISPONIBLE (14 déc. 2026, demande de l'auteur). On ne vide donc plus
		# la zone : on la RECALCULE depuis la case d'arrivée avec ce qui n'a pas été dépensé. La zone bleue se
		# dessine déjà à partir de cette liste, donc elle rétrécit toute seule, sans une ligne de dessin de plus.
		# ⚠️⚠️ C'EST UNE RÈGLE QUI CHANGE, ET ELLE ÉTAIT ÉCRITE ICI : le commentaire d'origine disait « le
		# mouvement est dépensé : l'unité peut encore frapper, mais pas avancer une seconde fois ». Un combattant
		# peut désormais avancer en plusieurs fois tant qu'il lui reste des points — c'est ce que l'auteur a
		# demandé, et c'est la seule chose qui change : l'action, elle, se dépense toujours de la même façon.
		# ⚠️ Le coût est celui du CHEMIN RÉELLEMENT PARCOURU (dernier_chemin, établi par _deplacer juste avant).
		# ⚠️⚠️ ET IL SE LIT AVEC LA RÈGLE DU PLATEAU, PAS EN ADDITIONNANT DES CASES (16 déc. 2026, bug signalé par
		# l'auteur : « si je me déplace au maximum dans ma diagonale, une fois arrivé, il me reste encore une case »).
		# L'écran faisait ici `deplacement_depense += cout_de(case)` pour chaque case du chemin : 1 par case, donc la
		# demi-case des diagonales était perdue (un pas en diagonale vaut 3, pas 2) et la case de DÉPART était payée
		# alors qu'on ne la parcourt pas. Une avance de quatre diagonales coûtait 12 et n'en dépensait que 5.
		# ⭐⭐ `prix_du_chemin` est la règle du déplacement, elle vit dans le plateau et se sert de la MÊME fonction
		# de pas que le calcul de la zone bleue : le prix payé et la zone atteignable ne peuvent plus diverger.
		deplacement_depense += plateau.prix_du_chemin(dernier_chemin, unite_active)
		# ⚠️ La règle des points reste dans ReglesTactiques : l'écran ne fait que lui en passer moins.
		# ⭐⭐⭐ ON REPASSE DANS L'UNITÉ DE LA ZONE (16 déc. 2026) : DEUX unités cohabitent dans le déplacement, et
		# c'est là que l'auteur a vu le bug DEUX fois, dans les deux sens.
		#   • le BUDGET et la ZONE comptent en CASES, avec l'alternance 1-2-1-2 des diagonales (deux pas en diagonale
		#     coûtent 1 puis 2, soit une case et demie en moyenne — c'est la règle que l'auteur a demandée) ;
		#   • le PRIX d'un chemin se compte en DEMI-CASES (voir PlateauTactique._cout_d_un_pas : droit 2, diagonale 3).
		# ⚠️ Soustraire un prix en demi-cases d'un budget en cases ne donne pas seulement un reste faux : cela VOLE une
		# case à chaque pas diagonal. Mesuré sur une vraie partie : l'auteur avait 4 cases en diagonale au départ, un
		# seul pas lui en laissait 2, et le second plus aucune.
		# ⭐⭐ ET C'EST LA MÊME DIVISION ENTIÈRE QUE LE CALCUL DE LA ZONE qui ramène en cases — sinon les deux
		# redivergent, et l'invariant « parcourues + atteignables = disponibles » retombe.
		# ⚠️⚠️ EN FLOTTANT DEPUIS LE 23 DÉC. 2026, ET L'ARRONDI EST CONSERVÉ : depuis qu'un terrain peut coûter
		# une case et demie, `deplacement_depense` n'est plus toujours pair et une division entière écrirait un
		# reste faux. ⭐ L'arrondi vers le bas, lui, était déjà là — la division entière le faisait sans le dire —
		# et il compte : le budget est une affaire de CASES ENTIÈRES. La demi-case qu'on vient de payer, un chemin
		# qui vaut 1,5 la retrouve à la tolérance du demi-pas, dans `_explorer` : les deux règles se répondent.
		# ⚠️⚠️ LE TYPE EST ÉCRIT, ET PAS SEULEMENT INFÉRÉ : `floor()` est une fonction GÉNÉRIQUE de Godot — elle
		# prend et rend un Variant —, donc un `:=` devant elle déclarerait un Variant, et ce projet refuse cet
		# avertissement. C'est le seul endroit de ce fichier où la chose se présente.
		var reste: float = floor(maxf(
			0.0, ReglesTactiques.points_de_mouvement(unite_active) * 2.0 - deplacement_depense
		) / 2.0)
		positions_atteignables = plateau.cases_accessibles(
			plateau.origine_de(unite_active), reste, [] as Array[Vector2i], unite_active
		)
		# ⭐⭐⭐ ET LE PREMIER PAS FERME LA FENÊTRE DE CHOIX (21 déc. 2026) : « une fois qu'on commence, on ne choisit le
		# suivant que quand fin de tour est cliquée » — se déplacer est un commencement, au même titre qu'une action.
		# ⚠️ Le tour, lui, ne se ferme pas : il reste du déplacement à faire, et c'est la règle de cet écran.
		en_attente_du_choix = false
		# ⚠️ LES BOUTONS SUIVENT (21 déc. 2026) : quand la dernière case vient d'être parcourue, « Se déplacer » doit
		# s'éteindre tout seul — un bouton allumé qui ne trouverait plus une seule case serait une promesse en l'air.
		_mettre_les_boutons_a_jour()
		carte.queue_redraw()
		# ⚠️ ON RECALCULE AVEC LE POUVOIR CHOISI, quand il y en a un : sinon un pas rendrait au héros ses
		# cibles d'ARME, et le sort qu'il venait de choisir disparaîtrait sous ses yeux.
		if not pouvoir_choisi.is_empty():
			cibles_possibles = _cibles_du_pouvoir(pouvoir_choisi["capacite"])
		else:
			cibles_possibles = _cibles_a_portee(unite_active)
		carte.queue_redraw()
		label_aide.text = "Voilà. Frappez une créature rouge si elle est à portée, sinon « Fin du tour »."
		return

	# ⭐⚠️⚠️ UNE CASE SANS PERSONNE ET HORS D'ATTEINTE NE RESTE PLUS MUETTE (la leçon du 13 déc. : un refus muet
	# fait croire à un jeu bloqué, et l'écran semblait alors avoir perdu le clic du joueur).
	# ⚠️ C'est AUSSI la porte des sorts de ZONE : le jour où l'auteur décidera qu'un pouvoir tombe sur une CASE
	# plutôt que sur une créature — le projet n'a aujourd'hui aucune notion de rayon ni de forme —, c'est ici
	# que ça se lira, et nulle part ailleurs.
	if not pouvoir_choisi.is_empty():
		_dire("Il n'y a personne à prendre sur cette case.")
		return
	_dire("Cette case n'est pas à la portée de ce tour.")
