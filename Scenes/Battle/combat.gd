extends Control
signal validation_log_recue

enum EtatCombat { PLANIFICATION, EXECUTION, VICTOIRE, DEFAITE }
enum ModeUI { MENU_PRINCIPAL, CHOIX_SORT, CIBLE_ENNEMI, CIBLE_ALLIE, CHOIX_OBJET }

## Couleurs des textes flottants
## ⭐⭐⭐ LA PALETTE DU JOURNAL DÉMÉNAGE DANS GameConstants (14 déc. 2026, décision de l'auteur : « le module
## écrit déjà en couleur […] rendra les mêmes couleurs quel que soit l'utilisateur final »). Ces noms restent
## ici parce que l'écran s'en sert partout, mais ils ne font plus que LIRE la palette unique — il n'y a donc plus
## qu'un seul endroit où changer une couleur du journal, et c'est celui que les pièges et les autels lisent aussi.
const COULEUR_DEGATS: Color = GameConstants.COULEUR_DEGATS
const COULEUR_SOIN: Color = GameConstants.COULEUR_SOIN
const COULEUR_DEBUFF: Color = GameConstants.COULEUR_DEBUFF
const COULEUR_BUFF: Color = GameConstants.COULEUR_BUFF
const COULEUR_MISS: Color = GameConstants.COULEUR_MISS
## Couleurs des noms cités dans le journal de combat
const COULEUR_NOM_JOUEUR: Color = GameConstants.COULEUR_NOM_JOUEUR
const COULEUR_NOM_ENNEMI: Color = GameConstants.COULEUR_NOM_ENNEMI
const COULEUR_NOM_CAPACITE: Color = GameConstants.COULEUR_NOM_CAPACITE
const COULEUR_SEPARATEUR_LOG: Color = GameConstants.COULEUR_SEPARATEUR_LOG
## Nombre maximum de lignes conservées dans l'historique du journal de combat
const LOG_LIGNES_MAX: int = 200
## Hauteur réservée à l'étiquette d'un monstre, au-dessus de son sprite (police 25 du thème, plus
## les quelques pixels de respiration). La disposition la compte dans le rectangle de l'emplacement.
const HAUTEUR_ETIQUETTE := 34.0
## Durée du glissement d'un emplacement vers sa nouvelle place. C'est ce qui donne à VOIR les
## survivants avancer quand une ligne s'éclaircit : sans lui, ils sautent d'un coup.
const DUREE_GLISSEMENT := 0.35
## Durée de vie d'une animation de capacité (voir jouer_effet_visuel) : le temps que l'effet se joue
## et s'efface. Une scène qui gère elle-même sa durée (des images animées, des particules en un
## seul coup) s'en accommode — mais rien ne doit RESTER à l'écran après une action.
const DUREE_EFFET_VISUEL := 1.2

## ⭐⭐⭐ LA RÉSERVE DES FONDS A DÉMÉNAGÉ (13 déc. 2026) : elle vit dans `Engine/combat/fonds_de_combat.gd`,
## avec la règle de choix qui va avec. Elle a maintenant DEUX clients — le crawler et le combat tactique
## (`Scenes/Battle/combat_tactical.gd`) —, et une règle se lit dans `Engine`, pas dans un écran : la seconde scène
## n'a pas à dépendre de la première pour savoir quel décor se pose derrière elle.
## `BACKGROUNDS` portait ses vingt-quatre chemins : la réserve générale les lit
## désormais dans son dossier (`GameConstants.DOSSIER_FONDS_DE_COMBAT`).
## (Les décors de ville et de carte, eux, restent dans Assets/Backgrounds/Hub.)

## --- RÉFÉRENCES UI ---
@onready var background: TextureRect = get_node_or_null("Background")
@onready var menu_commandes: Control = find_child("MenuCommandes", true, false)
@onready var btn_attaquer: Button = find_child("BtnAttaquer", true, false)
@onready var btn_magie: Button = find_child("BtnMagie", true, false)
## ⭐⭐⭐ LE BOUTON « COMPÉTENCES & APTITUDES » (demande de l'auteur, 18 déc. 2026), posé ENTRE les sorts et les objets :
## c'est la même place que sur le plateau tactique. ⚠️ Il n'a PAS d'icône : l'auteur n'en a fourni aucune pour cette
## action, et on n'en invente pas (voir IconesDesActionsDeCombat) — son mot le porte, comme « Retour ».
@onready var btn_aptitudes: Button = find_child("BtnAptitudes", true, false)
@onready var btn_objet: Button = find_child("BtnObjet", true, false)
@onready var btn_equiper: Button = find_child("BtnEquiper", true, false)
@onready var btn_defense: Button = find_child("BtnDefense", true, false)
## ⭐⭐⭐ SE CACHER (voir Discretion) : l'action ajoutée à la liste des commandes du tour.
## ⚠️⚠️ IL A QUITTÉ LA COLONNE LE 18 DÉC. 2026 (demande de l'auteur : « Se cacher » devient une option du menu
## « Compétences & Aptitudes ») — IL N'EST PAS SUPPRIMÉ POUR AUTANT : la scène le cache, mais c'est lui qui porte le
## MOT de l'action et son icône, et c'est son gestionnaire que l'entrée du menu appelle. Rien d'autre n'a bougé.
@onready var btn_cacher: Button = find_child("BtnCacher", true, false)
@onready var btn_retour: Button = find_child("BtnRetour", true, false)
@onready var btn_fuir: Button = find_child("BtnFuir", true, false)
## ⭐⭐⭐ « FIN DU TOUR » (11 janv. 2027) : en classique, un héros qui a encore une action n'est PAS obligé de la
## dépenser — ce bouton passe la main au héros suivant (ou clôt la manche s'il est le dernier) sans rien consommer.
@onready var btn_fin_de_tour: Button = find_child("BtnFinDeTour", true, false)
@onready var liste_sorts: Control = find_child("ListeSorts", true, false)
@onready var vbox_sorts: VBoxContainer = find_child("VBoxSorts", true, false)
@onready var rich_log: RichTextLabel = find_child("RichLog", true, false)
@onready var indicateur_attente: Label = find_child("IndicateurAttente", true, false)
@onready var popup_fiche_perso: PopupFichePerso = find_child("PopupFichePerso", true, false)
## Le panneau des actions et son journal : leur rectangle est RÉSERVÉ. Aucune créature ne s'y pose,
## et un emplacement qui déborderait dessus est décalé vers la gauche.
@onready var panneau_actions: Control = find_child("InterfaceActions", true, false)
## Le couloir du donjon, redessiné à la taille de l'écran de combat (voir _preparer_le_decor).
@onready var decor_couloir: VueCouloir = get_node_or_null("VueCouloirDecor")

var slots_visuels: Array[Control] = []
## Où poser les monstres : le couloir du donjon, ou un plateau ouvert (voir _preparer_le_decor).
var zone_pose: ZoneDePoseCombat = null
## Le glissement en cours (voir _poser_le_slot). Il est interrompu et refait à chaque mise à jour,
## sinon cent appels empileraient cent animations concurrentes sur le même emplacement.
var _glissement: Tween = null
## Faux tant que les emplacements n'ont pas reçu leur première place : la toute première
## disposition se pose d'un coup, sans glisser depuis les coordonnées d'origine de la scène.
var _disposition_posee: bool = false
var portraits_joueurs: Array[Control] = []
var etat_actuel: EtatCombat = EtatCombat.PLANIFICATION
var mode_ui_actuel: ModeUI = ModeUI.MENU_PRINCIPAL
var en_attente_validation: bool = false
## Vrai pendant qu'un pouvoir « on hit » se résout : c'est le garde qui empêche un tel pouvoir d'en
## rappeler un autre, donc de boucler.
var _on_touche_en_cours: bool = false
## Vrai pendant qu'une RIPOSTE se résout (voir _declencher_ripostes) : c'est ce qui empêche une riposte d'en
## déclencher une autre, et donc de boucler entre deux objets. Exactement le même motif que ci-dessus, pour
## la même raison — une réaction répond à une ACTION, jamais à une autre réaction.
var _riposte_en_cours: bool = false
var monster_surprised: bool = false
var player_surprised: bool = false
var fuite_enabled: bool = GameState.fuite_enabled
var equipe_joueurs: Array[FicheEntite] = []
## ⭐⭐⭐ L'EMPLACEMENT D'ALLIÉ DE LA TROUPE (21 déc. 2026) : un `GroupeEnnemis`, LE MÊME OBJET que les emplacements
## de monstres — et c'est la règle que l'auteur a rappelée : « en classique tu peux invoquer la quantité complète dans
## un seul slot, c'est déjà comme ça qu'on gère les groupes de monstres : chaque slot contient un groupe ». Une
## invocation qui tire 1d3+1 kobolds les fait donc naître TOUS ici, comme une bande de monstres tient ses membres ;
## seuls les JOUEURS ont chacun leur emplacement individuel (`equipe_joueurs`).
##
## ⚠️⚠️ IL VIT ICI, ET NULLE PART AILLEURS : ni dans `equipe_joueurs` — qui EST la troupe de la partie, donc la
## sauvegarde —, ni dans `groupes_ennemis` — qui sont les bandes d'EN FACE, qui compteraient la créature comme l'une
## des leurs. Il naît à la PREMIÈRE invocation (voir `le_groupe_des_allies`) : vide au premier tour.
##
## ⚠️ Ses créatures naissent DUPLIQUÉES (`GroupeEnnemis.accueillir`), elles s'affichent dans la première carte libre
## de la rangée des héros (voir `_mettre_a_jour_affichage_equipe`), et elles jouent chacune leur tour — en prenant les
## MONSTRES pour cibles, parce qu'un allié invoqué par la troupe se bat POUR elle (voir `_adversaires_de`).
var groupe_des_allies: GroupeEnnemis = null


## ⭐⭐⭐ L'EMPLACEMENT D'ALLIÉ, CRÉÉ À LA PREMIÈRE INVOCATION — et il n'y en a QU'UN, c'est l'autre règle de
## l'auteur (« un seul slot allié »). Il naît VIDE et sans modèle : c'est ce qu'un emplacement qui attend quelqu'un
## est (voir `GroupeEnnemis._init`), et cela évite qu'un allié d'un combat précédent traîne dans celui-ci.
func le_groupe_des_allies() -> GroupeEnnemis:
	if groupe_des_allies == null:
		groupe_des_allies = GroupeEnnemis.new(-1, null, 0, GameConstants.Distance.CLOSE)
	return groupe_des_allies


## Toutes les créatures de cet emplacement, vivantes ou mortes — l'ordre de naissance, comme les membres d'une bande.
func les_allies_invoques() -> Array[FicheEntite]:
	var tous: Array[FicheEntite] = []
	if groupe_des_allies != null:
		tous.append_array(groupe_des_allies.membres)
	return tous


## Celles qui tiennent encore debout : c'est ce que l'IA voit, soigne, et prend pour cible.
func les_allies_vivants() -> Array[FicheEntite]:
	if groupe_des_allies == null:
		return [] as Array[FicheEntite]
	return groupe_des_allies.get_vivants()
var groupes_ennemis: Array[GroupeEnnemis] = []
var slot_vers_groupe: Array[GroupeEnnemis] = [null, null, null, null, null]
## ⭐⭐ L'ANIMATION DE CHAQUE EMPLACEMENT DE MONSTRE, et l'état où elle est (17 déc. 2026). Les deux dictionnaires
## sont indexés par le Control de l'emplacement, et un emplacement n'y entre qu'à la première créature qui apporte
## une série — un combat sans créature animée ne voit donc pas la différence (voir `_accorder_l_animation_du_slot`).
var animations_des_slots: Dictionary = {}
var etats_des_slots: Dictionary = {}
## ⭐⭐ LA CRÉATURE QUE CHAQUE EMPLACEMENT MONTRE EN CE MOMENT (le premier vivant de son groupe) : c'est à son
## CHANGEMENT qu'on repart du repos — un monstre qui remplace un mort n'a pas à garder la posture du précédent.
var creatures_des_slots: Dictionary = {}
## ⭐ LA PLACE QUE `DispositionCombat` A DONNÉE à chaque emplacement (rect de l'emplacement ET rect du sprite) :
## gardée à chaque pose, parce que l'animation s'y replace à chaque CHANGEMENT D'ÉTAT, pas seulement à la pose.
var places_des_slots: Dictionary = {}
## ⭐⭐⭐ LA PETITE FICHE D'UN ADVERSAIRE (voir PopupFicheAdversaire) : bâtie à la première demande, puis
## réutilisée — c'est la règle de tous les panneaux de ce jeu (voir popup_fiche_perso). Elle prend rang
## 100, comme la fiche de personnage : les deux restent lisibles par-dessus tout le reste.
var _fiche_adversaire: PopupFicheAdversaire = null
## ⭐⭐⭐ LE MENU « COMPÉTENCES & APTITUDES » (demande de l'auteur, 18 déc. 2026) et ce qu'il propose. ⚠️ IL EST
## CONSTRUIT EN CODE, comme celui du plateau tactique — la fenêtre n'est donc pas un nœud de la scène, et l'auteur
## peut renommer ses boutons sans la casser. Il se remplit À CHAQUE OUVERTURE : c'est ce qui garantit qu'il dit la
## vérité du tour en cours (voir `_remplir_le_menu_des_aptitudes`).
var menu_aptitudes: PopupMenu = null
var _entrees_des_aptitudes: Array = []

## Gestion de la phase de planification (Wizardry style)
var index_joueur_en_saisie: int = 0
var ordres_joueurs: Dictionary = {}
## ⭐⭐⭐⭐⭐ LES ORDRES AU-DELÀ DU PREMIER, PAR HÉROS (11 janv. 2027) : `ordres_joueurs[perso]` reste le PREMIER
## ordre — tous les essais et l'ancien code le lisent tel quel — et `ordres_supplementaires[perso]` porte les suivants
## (une créature à `actions = 2` en pose deux, une capacité gratuite ou mineure s'ajoute à l'action standard).
## ⚠️ `_pile_de_planification` garde, dans l'ordre, à QUI appartenait chaque ordre posé : c'est ce qui permet à
## « Annuler le dernier ordre » de rendre le tour au BON héros et de lui rendre ses réserves.
var ordres_supplementaires: Dictionary = {}
var _pile_de_planification: Array[Dictionary] = []

## ⭐⭐⭐ LE GÉNÉRATEUR DES DÉCALAGES D'IMPACTS (16 déc. 2026) : il ne sert qu'à écarter légèrement les impacts
## suivants d'un pouvoir qui en déclare plusieurs (voir `_decaler_un_impact`).
## ⚠️⚠️ SON PROPRE GÉNÉRATEUR, ET C'EST UNE RÈGLE : les tirages d'un combat (le d20, les jets d'un pouvoir) sont
## sacrés — un effet purement VISUEL n'a aucun droit de consommer la suite aléatoire globale, qui est celle des dés.
var _decalage_aleatoire := RandomNumberGenerator.new()

## ⭐⭐⭐ LA PLANIFICATION EST-ELLE OUVERTE ? (voir demarrer_phase_planification, executer_tour_complet et
## enregistrer_ordre_joueur.)
##
## ⚠️ Un combat NEUF a déjà `etat_actuel = PLANIFICATION` — c'est la valeur 0 de l'énuméré — et son menu
## est construit d'avance : pendant que le journal d'entrée défilait (l'identification des créatures,
## attendue ligne à ligne), le joueur pouvait donc DÉJÀ poser ses ordres. Si le dernier tombait avant la
## fin de ce journal, la manche partait toute seule, et `demarrer_phase_planification()`, arrivant juste
## après, EFFAÇAIT les ordres en pleine boucle : les combattants pas encore passés ne faisaient plus rien
## de la manche — « parfois seulement un ou deux agit, et le tour se termine ».
##
## Ce drapeau est le SEUL témoin qui distingue « le combat a commencé, on demande ses ordres » de « l'écran
## est monté, mais la manche n'existe pas encore ». `demarrer_phase_planification` l'ouvre,
## `executer_tour_complet` le referme : un tour ne part donc jamais deux fois.
var planification_ouverte: bool = false
## ⭐⭐⭐ LA MANCHE N'EST PAS ENCORE JOUÉE, ELLE N'EST PAS ENCORE FUCIE (décision de l'auteur, 16 déc. 2026) :
## « début du tour on décide si on planifie le tour ou si on tente de fuir et on résout ».
##
## ⚠️⚠️ CE QUE CE DRAPEAU DISTINGUE : « la manche vient de naître, personne n'a encore rien décidé » de « un ordre
## est posé, l'équipe a choisi de planifier ». La fuite ne s'offre donc QUE pendant la première fenêtre — le bouton
## Fuir est vivant quand la manche naît, et s'éteint au premier ordre posé (voir `_mettre_a_jour_le_bouton_de_fuite`,
## appelée aux deux seuls moments qui comptent : `demarrer_phase_planification` et `enregistrer_ordre_joueur`).
##
## ⭐ POURQUOI CE N'EST PAS UN PANNEAU DE PLUS : la question de l'auteur se répond au moment où l'équipe commence à
## parler, et le bouton qui existe déjà EST cette réponse — « on renonce à ce tour » à côté des actions du premier
## héros. Une fenêtre de plus n'aurait rien dit de mieux, et aurait volé un clic.
var decision_de_fuite_ouverte: bool = false
var capacite_en_cours_de_ciblage: FicheCapacite = null
## ⭐ L'OBJET DONT ON CHOISIT LA CIBLE (voir _on_objet_selectionne) : c'est lui qui sera CONSOMMÉ à la
## résolution de l'ordre, et il voyage donc DANS l'ordre, comme la capacité elle-même. Nul quand
## c'est un sort qui se prépare.
var objet_en_cours_d_utilisation: FicheItem = null
## ⭐ LA PARENTHÈSE « ÉQUIPER » (voir _on_btn_equiper_pressed) : la fiche du personnage actif
## s'ouvre en mode équipement, et son tour ne se paie QUE si quelque chose a changé. Ces trois
## mémoires disent où en est cette parenthèse.
var _equipement_en_cours: bool = false
var _equipement_modifie: bool = false
var _equipement_pour: FicheEntite = null
## L'emplacement choisi pour la capacité en cours de ciblage. Il voyage AVEC L'ORDRE (voir
## executer_capacite) : c'est ce niveau, et pas celui du sort, qui décide de la puissance réelle.
var niveau_slot_en_cours: int = 0
## Le sélecteur d'emplacement de chaque sort affiché (FicheCapacite → OptionButton).
var niveaux_par_sort: Dictionary = {}
var compteur_round: int = 0


## ==============================================================================
## LE FOND DU COMBAT
## ==============================================================================

## Le fond du combat en cours : la capture faite par la scène d'où l'on vient, sinon les fonds du NIVEAU,
## sinon la réserve générale.
##
## ⭐⭐⭐ CE N'EST PLUS QU'UNE DÉLÉGATION (13 déc. 2026) : l'ordre de ces trois sources est une RÈGLE, et
## elle vit maintenant dans `Engine/combat/fonds_de_combat.gd` — le combat tactique a lui aussi besoin de
## savoir quel décor se pose derrière son plateau, et il n'a pas à dépendre de cet écran-ci pour ça.
## ⚠️ Un appelant lit toujours `choisir_fond()` : le nom, le contrat et les trois marches n'ont pas bougé.
static func choisir_fond() -> Texture2D:
	return FondsDeCombat.choisir()


func _ready() -> void:
	if background != null:
		background.texture = choisir_fond()
	_preparer_le_decor()
		
	## Récupération sécurisée des slots visuels (évite les crashs si l'UI est en cours de construction)
	for i in range(5):
		var slot := get_node_or_null("ZoneMonstres/SlotMonstre%d" % i)
		if slot != null:
			slots_visuels.append(slot)
			slot.gui_input.connect(_on_slot_monstre_input.bind(i))
			
	for i in range(6):
		var portrait := get_node_or_null("ZoneEquipe/Hero%d" % i)
		if portrait != null:
			portraits_joueurs.append(portrait)
			# ⭐⭐ UN SEUL CHEMIN DE CLIC (défaut corrigé le 10 déc. 2026) : `gui_input` SEUL, et c'est bien
			# lui qu'il faut — il porte le clic GAUCHE (l'ordre de ciblage) ET le clic DROIT (la fiche du
			# héros, voir _on_hero_portrait_input). ⚠️ Avant, `pressed` était branché EN PLUS sur chaque
			# portrait (ce sont des Button) : les deux appelaient le même geste, et seule la garde de mode
			# évitait qu'un ordre soit posé deux fois dans la même manche.
			portrait.gui_input.connect(_on_hero_portrait_input.bind(i))
	# ⭐⭐⭐ ET LA SEPTIÈME (21 déc. 2026) : avec SIX héros, la rangée n'avait plus une seule carte libre, et l'allié
	# invoqué ne pouvait se montrer nulle part (les mots de l'auteur : « si on a 6 joueurs, l'invocation fonctionne
	# mais les monstres sortent de l'écran, je ne les vois pas »). La scène porte donc une carte de DÉBORDEMENT, que
	# la rangée ne montre que dans ce cas (voir `_mettre_a_jour_affichage_equipe` : cachée quand la troupe est
	# incomplète, elle n'apparaît qu'avec un allié).
	# ⚠️ ELLE EST LE DERNIER ÉLÉMENT DE LA LISTE, et c'est `equipe_joueurs.size()` qui la désigne : à six héros,
	# l'allié tombe exactement sur elle — à moins de héros, il prend la première carte libre, comme avant.
	var debordement := get_node_or_null("ZoneEquipe/Hero6")
	if debordement != null:
		portraits_joueurs.append(debordement)
				
	_connecter_boutons_ui()
	# ⭐⭐⭐ LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026). Posées ICI, une fois, juste
	# après le branchement des boutons : les images sont en place AVANT que le journal d'entrée ne défile
	# (voir `initialiser_combat`, qui attend un clic ligne à ligne), donc le premier menu que le joueur voit
	# les porte déjà. Voir `_poser_les_icones_des_actions` pour quels boutons, et `IconesDesActionsDeCombat`
	# pour l'unique endroit où vivent les chemins des fichiers.
	_poser_les_icones_des_actions()
	# ⭐⭐⭐ LA FENÊTRE DES COMPÉTENCES & APTITUDES (18 déc. 2026) : bâtie ici, une fois, comme les icônes — elle n'est
	# qu'un menu à remplir, donc il n'y a rien à lui poser avant la première ouverture.
	_preparer_le_menu_des_aptitudes()
	# ⭐⭐⭐ LA TROUPE SE CENTRE À GAUCHE DU PANNEAU (voir `_placer_la_troupe`). ⚠️ Le rectangle du panneau n'existe
	# qu'APRÈS la mise en page : c'est donc lui qui donne le signal, et l'appel différé ne sert qu'au cas où son
	# rectangle serait déjà fini avant qu'on s'abonne.
	if panneau_actions != null:
		panneau_actions.item_rect_changed.connect(_placer_la_troupe)
		_placer_la_troupe.call_deferred()
	if indicateur_attente != null:
		# Le "clic pour continuer" clignote doucement tant qu'on attend la validation du joueur
		var tween_attente := create_tween().set_loops()
		tween_attente.tween_property(indicateur_attente, "modulate:a", 0.35, 0.6)
		tween_attente.tween_property(indicateur_attente, "modulate:a", 1.0, 0.6)
	#_cacher_toute_ui_commande()
	#if not mode_overlay_donjon:
	if GameState.equipe_active != null and not GameState.rencontre_en_cours.is_empty():
		initialiser_combat(
			GameState.equipe_active.membres,
			GameState.rencontre_en_cours,
			GameState.attaque_surprise_enabled
		)
	else:
		# Sans équipe ni rencontre, il n'y a rien à jouer. C'est l'écran de mise au point
		# (GameConstants.DEBUG_COMBAT) qui prépare un essai, pas la scène de combat.
		push_error("Combat lancé sans équipe active ni rencontre : voir Scenes/Debug/combat_debug.tscn")


func _connecter_boutons_ui() -> void:
	if btn_attaquer != null: btn_attaquer.pressed.connect(_on_btn_attaquer_pressed)
	if btn_magie != null: btn_magie.pressed.connect(_on_btn_magie_pressed)
	if btn_aptitudes != null: btn_aptitudes.pressed.connect(_on_btn_aptitudes_pressed)
	if btn_objet != null: btn_objet.pressed.connect(_on_btn_objet_pressed)
	if btn_equiper != null: btn_equiper.pressed.connect(_on_btn_equiper_pressed)
	if btn_defense != null: btn_defense.pressed.connect(_on_btn_defense_pressed)
	if btn_cacher != null: btn_cacher.pressed.connect(_on_btn_cacher_pressed)
	if btn_retour != null: btn_retour.pressed.connect(_on_btn_retour_pressed)
	if btn_fuir != null: btn_fuir.pressed.connect(_on_btn_fuir_pressed)
	if btn_fin_de_tour != null: btn_fin_de_tour.pressed.connect(_on_btn_fin_de_tour_pressed)


## ⭐⭐⭐ LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026 : « tu arriverais à ajouter des
## icônes aux menus en combat ? »). L'écran dit seulement QUEL bouton porte QUELLE action ; il ne connaît
## AUCUN chemin de fichier — c'est `IconesDesActionsDeCombat` qui les porte, une seule fois pour les DEUX
## écrans de combat (⭐ une valeur n'a qu'un seul endroit).
##
## ⚠️⚠️ LES BOUTONS DONT L'AUTEUR N'A PAS (ENCORE) FOURNI D'ICÔNE RESTENT SANS IMAGE : aujourd'hui le Retour. On
## n'invente pas une icône, et on ne va pas en chercher une ailleurs — la décision de l'auteur, le 16 déc. 2026,
## est que les images qu'il dessine servent LES DEUX écrans de combat, jamais un seul.
##
## ⚠️ CHAQUE BOUTON PEUT ÊTRE `null` (cette scène en teste plusieurs, voir `_connecter_boutons_ui`) :
## `poser_sur` s'en occupe lui-même, on appelle donc sans garde ici — une ligne par bouton, lisible d'un coup
## d'œil, et c'est la fonction testée par `Tests/test_fin_du_combat_standard.gd`.
func _poser_les_icones_des_actions() -> void:
	IconesDesActionsDeCombat.poser_sur(btn_attaquer, "attaquer")
	IconesDesActionsDeCombat.poser_sur(btn_defense, "defense")
	# ⭐⭐⭐ LA CATÉGORIE PORTE L'ICÔNE, PAS L'ACTION (18 déc. 2026, décision de l'auteur : « utilise l'icône pour la
	# catégorie du coup, en renommant l'icône de façon appropriée »). C'est l'image de la cachette — renommée
	# `icon-skills.png` —, posée sur le bouton qui ouvre le menu : c'est lui, désormais, la porte de « Se cacher ».
	IconesDesActionsDeCombat.poser_sur(btn_aptitudes, "skills")
	IconesDesActionsDeCombat.poser_sur(btn_magie, "pouvoirs")
	# ⭐⭐ LA FUITE A SON IMAGE, ELLE AUSSI (21 déc. 2026, demande de l'auteur : « ajouter […] icon-flee à la fuite »).
	# ⭐ Le bouton de fuite n'était pas muet pour autant : il portait son mot jusque-là, et `poser_sur` ne le lui retire
	# que si l'image existe vraiment. C'est ce que défend l'essai du combat standard (une icône, ou à défaut son mot).
	IconesDesActionsDeCombat.poser_sur(btn_fuir, "fuite")
	# ⭐⭐⭐ LES OBJETS, COMME LE PLATEAU TACTIQUE (16 déc. 2026 : « l'image sera pour les deux boutons »).
	# ⚠️ Tant que l'auteur n'a pas posé icon-item.png, `poser_sur` ne trouve rien et laisse le bouton tel quel :
	# il garde donc son mot « Objet », et l'écran ne devient jamais muet. Le jour où le fichier arrive, l'icône
	# prend sa place sans qu'une ligne de code change — c'est `charger` qui vérifie l'existence du fichier.
	IconesDesActionsDeCombat.poser_sur(btn_objet, "objet")
	# ⭐⭐⭐ L'ÉQUIPER AUSSI (16 déc. 2026 : « en mode classique le bouton "equiper" n'a pas d'icône »).
	# ⚠️ LA TABLE CONNAISSAIT DÉJÀ L'ACTION ET LE FICHIER EXISTAIT (`icon-equip.png`, voir la classe) : c'est
	# cet écran-là qui oubliait de la POSER. Le plateau tactique, lui, l'habille par `_habiller_une_action`.
	IconesDesActionsDeCombat.poser_sur(btn_equiper, "equiper")


## ==============================================================================
## 1. INITIALISATION & ATTAQUE SURPRISE
## ==============================================================================

func initialiser_combat(joueurs: Array[FicheEntite], rencontre: Array[Dictionary], attaque_surprise_enabled: bool = true) -> void:
	equipe_joueurs = joueurs
	groupes_ennemis.clear()
	# ⭐⭐⭐ ET L'EMPLACEMENT D'ALLIÉ REPART VIDE (21 déc. 2026) : un combat neuf n'hérite d'AUCUNE créature du
	# précédent. Un groupe garde ses membres tant qu'on ne le remet pas à zéro, et une invocation d'hier se
	# battrait aujourd'hui sans que personne ne l'ait appelée.
	groupe_des_allies = null
	# ⚠️ LE MENU N'A RIEN À FAIRE LÀ PENDANT LE JOURNAL D'ENTRÉE : les commandes restaient affichées et
	# cliquables pendant que l'identification des créatures défilait. C'est _passer_au_joueur_suivant_a_
	# planifier qui les rouvre, avec la première question de la manche. Voir planification_ouverte pour ce
	# qu'un clic prématuré causait.
	planification_ouverte = false
	_cacher_toute_ui_commande()

	# Les règles de CE combat : celles de la partie. Le d20 ne change rien (c'est le défaut du
	# moteur) ; le d100 fait basculer d'un coup l'attaque, les sauvegardes, la RM, la mitigation
	# et l'initiative — c'est le seul endroit qui décide.
	regles = _regles_de_la_partie()
	# ⭐ Les diagnostics de pouvoir ne se répètent pas d'un combat à l'autre (voir _pouvoirs_signales).
	_pouvoirs_signales.clear()

	# Nouveau combat : les capacités à coût « par rencontre » redeviennent disponibles — pour
	# TOUT LE MONDE, monstres compris : voir remettre_les_usages_a_neuf.
	for i in range(mini(rencontre.size(), 5)):
		var data: Dictionary = rencontre[i]
		groupes_ennemis.append(GroupeEnnemis.new(i, data.fiche, data.quantite, data.distance))

	remettre_les_usages_a_neuf()
		
	_mettre_a_jour_affichage_monstres()
	_mettre_a_jour_affichage_equipe()

	# ⭐⭐⭐ LES ÉTATS D'ENTRÉE EN COMBAT (voir FicheEntite.statuts_au_depart) : le masque d'états du
	# classeur, dont l'Intrigue qui protège les deux premières formes du Profound Darkness. Posés APRÈS
	# `remettre_les_usages_a_neuf` (qui remet à neuf les drapeaux de script d'un combat à l'autre) et
	# AVANT le premier coup — sinon le garde-fou arriverait trop tard pour servir à quelque chose.
	for heros in equipe_joueurs:
		heros.appliquer_les_statuts_au_depart()
	for monstre in _get_tous_monstres_vivants():
		monstre.appliquer_les_statuts_au_depart()
	_mettre_a_jour_affichage_equipe()
	_mettre_a_jour_affichage_monstres()
	
	# L'EMBUSCADE : un seul jet, jugé par le SYSTÈME (1d100 nu en d20 ; 1d100 + l'écart
	# d'Agilité en d100, sur les bandes 10/90). L'écran ne connaît ni les dés ni les seuils.
	# ⭐⭐⭐ CE QUE L'ÉQUIPE SAIT DES CRÉATURES EN FACE (voir Identification) : au TOUT DÉBUT du combat, le
	# meilleur membre de l'équipe tente un jet PAR CRÉATURE (demande de l'auteur : « 1 jet autorisé par
	# créature »), et la phrase part au journal — « Sylvia identifie Gnoll de la fosse ! ».
	# ⚠️ Le savoir est mémorisé pour la PARTIE (GameState.bestiaire) : un adversaire déjà reconnu lors d'un
	# combat précédent ne redescend jamais, et le jet ne lui apprend rien de neuf.
	# ⭐⭐⭐⭐ ET DANS LES SYSTÈMES OÙ L'IDENTIFICATION EST AUTOMATIQUE (d100, SRPG — voir
	# `Identification.est_automatique`), LA PHRASE EST VIDE : aucune tentative n'a eu lieu, il n'y a donc rien à
	# raconter. ⚠️ On la lit quand même et c'est son VIDE qui décide — jamais l'absence de la clé. Le savoir,
	# lui, s'acquiert partout : c'est le journal qui se tait, pas la connaissance.
	var connaissances := Identification.identifier_pour_le_combat(_get_tous_monstres_vivants(), equipe_joueurs)
	for cle in connaissances:
		var phrase := str(connaissances[cle]["texte"])
		if not phrase.is_empty():
			await _log_et_attendre(phrase)
	# ⭐⭐ LES ÉTIQUETTES DISENT CE QU'ON VIENT D'APPRENDRE (voir GroupeEnnemis.get_texte_affichage) : elles
	# ont été posées AVANT le jet (voir _mettre_a_jour_affichage_monstres, plus haut) et resteraient sinon sur
	# « ??? (2) » pendant toute la première manche, alors que le nom est justement ce que le seuil 1 ouvre.
	_rafraichir_les_etiquettes()
	# ⭐⭐ DEUX RÈGLES DE SURPRISE, ET C'EST L'ÉCRAN QUI DIT LAQUELLE : dans un donjon, un 1d100 nu (la règle
	# d'origine) ; dehors, `1d20 + Perception du groupe − Discrétion des adversaires` (voir ReglesD20 et les
	# seuils dans GameConstants). ⚠️ Les RÈGLES ne lisent pas la partie : c'est ici qu'on sait où l'on se bat,
	# et on le leur dit — jet ET comparaisons, parce que les seuils diffèrent aussi.
	var en_donjon: bool = GameState.le_combat_se_deroule_en_donjon()
	var jet_surprise := regles.jet_de_surprise(equipe_joueurs, _get_tous_monstres_vivants(), en_donjon)
	if attaque_surprise_enabled and regles.le_groupe_est_surpris(jet_surprise, en_donjon):
		etat_actuel = EtatCombat.EXECUTION
		await _log_et_attendre("EMBUSCADE ! Les ennemis passent à l'attaque !")
		player_surprised = true
		ordres_joueurs.clear()
		# ⭐ L'EMBUSCADE EST UNE MANCHE SANS PLANIFICATION : elle ouvre donc elle-même la porte que
		# executer_tour_complet referme (voir planification_ouverte) — sans quoi les ennemis joueraient un
		# tour qui ne partirait jamais.
		planification_ouverte = true
		executer_tour_complet()
	elif attaque_surprise_enabled and regles.les_ennemis_sont_surpris(jet_surprise, en_donjon):
		etat_actuel = EtatCombat.EXECUTION
		await _log_et_attendre("Attaque surprise ! Vous avez surpris les ennemis !")
		monster_surprised = true
		demarrer_phase_planification()
	else:
		demarrer_phase_planification()


## ==============================================================================
## 2. PHASE DE PLANIFICATION (Saisie des ordres de l'équipe)
## ==============================================================================

## ⭐ UN NOUVEAU COMBAT REMET TOUT LE MONDE À NEUF : les capacités à coût « par rencontre » (et donc
## les souffles à coût RECHARGE, qui partagent ce compteur) redeviennent disponibles.
##
## ⚠️ LES MONSTRES ÉTAIENT OUBLIÉS. Seule l'équipe du joueur était remise à neuf, alors que le
## commentaire d'origine annonçait « un nouveau combat » sans distinguer les camps. Or l'arène de mise
## au point GARDE ses fiches préparées d'un essai à l'autre (c'est tout son intérêt) : un souffle de
## dragon lancé une fois y restait donc dépensé pour l'essai suivant, à charge pour le seul tirage de
## recharge de le rendre. Deux camps, une règle : c'est ici qu'elle se dit.
##
## À appeler APRÈS la construction des groupes : les instances des monstres n'existent qu'à ce
## moment-là (GroupeEnnemis duplique le modèle).
func remettre_les_usages_a_neuf() -> void:
	for membre in equipe_joueurs:
		if membre != null:
			membre.reinitialiser_usages_rencontre()
			_oublier_les_patrons(membre)
	for groupe in groupes_ennemis:
		for bete in groupe.membres:
			if bete != null:
				bete.reinitialiser_usages_rencontre()
				_oublier_les_patrons(bete)


## ⭐ LES DEUX BITS DE MÉMOIRE D'UN PATRON D'IA (`script_1` / `script_2`, les `STATE_SCRIPT_1/2` du
## classeur — voir Engine/patrons/ia_specifiques.gd) repartent à zéro. C'est la même règle que les capacités
## « par rencontre » juste au-dessus, et le classeur fait pareil dans la routine qui nettoie les état
## d'un combattant.
func _oublier_les_patrons(fiche: FicheEntite) -> void:
	fiche.script_1 = false
	fiche.script_2 = false


## ==============================================================================
## 1bis. LES PORTES DES IA SPÉCIFIQUES
## ==============================================================================
##
## Ce que les patrons de `Engine/patrons/ia_specifiques.gd` ont le droit d'appeler sur le combat : ces trois
## portes, et rien d'autre. Le classeur leur donnait la feuille de calcul entière ; ici, une surface
## étroite veut dire que l'écran de combat peut changer sans casser les patrons.

## Une phrase dans le journal, qu'on attend d'avoir lue.
func dire(texte: String) -> void:
	await _log_et_attendre(texte)


## Les sprites, les PV et les réserves, tout de suite : après une naissance, une métamorphose ou une
## mort, l'écran ne doit pas attendre la fin du tour.
##
## ⚠️ SANS ÉCRAN, il n'y a rien à rafraîchir — et un contrôle hors de l'arbre lève une erreur en
## demandant sa position. C'est justement le cas de l'IA essayée à froid (une instance détachée, voir
## Tests/test_ia_specifiques.gd) : on ne fait donc rien plutôt que d'abîmer le calcul.
func rafraichir_l_affichage() -> void:
	if not is_inside_tree():
		return
	_mettre_a_jour_affichage_monstres()
	_mettre_a_jour_affichage_equipe()


## Lancer une capacité ET l'annoncer : c'est le geste d'un patron, et c'est AUSSI celui de l'IA des
## monstres (voir _resoudre_action_monstre) — un seul chemin pour « lancer un pouvoir et le raconter ».
func lancer_et_annoncer(monstre: FicheEntite, cap: FicheCapacite, cibles: Array,
		verbe: String = "lance") -> Array[String]:
	if cap == null:
		return []
	var bilans: Array[String] = await executer_capacite(monstre, cap, cibles)
	# ⭐⭐⭐ LES INVOCATIONS SONT DÉJÀ RÉSOLUES (21 déc. 2026) : c'est `executer_capacite` qui les pose, en fin de
	# résolution — le seul passage commun au joueur et aux monstres. Cette fonction n'a donc plus à s'en occuper, et
	# s'en occuper ICI ferait naître DEUX FOIS les créatures d'un pouvoir de monstre.
	rafraichir_l_affichage()
	await dire(_ligne_de_capacite(monstre, cap, bilans, verbe, _cibles_effectives(cap, cibles, null)))
	return bilans


## Les groupes de la rencontre, sous un nom que les DEUX écrans peuvent porter (17 déc. 2026) : ici le champ
## s'appelle `groupes_ennemis`, sur le plateau `groupes`. Les patrons d'IA spécifiques lisent donc cette porte
## plutôt qu'un champ, et l'un des deux écrans peut changer de structure sans les casser.
func les_groupes_ennemis() -> Array[GroupeEnnemis]:
	return groupes_ennemis


## La troupe du joueur, même raison : `equipe_joueurs` ici, `equipe` sur le plateau.
func les_joueurs_du_combat() -> Array[FicheEntite]:
	return equipe_joueurs


func demarrer_phase_planification() -> void:
	etat_actuel = EtatCombat.PLANIFICATION
	# ⭐ C'EST ICI, ET NULLE PART AILLEURS, QUE LA MANCHE S'OUVRE AUX ORDRES (voir planification_ouverte) :
	# le journal d'entrée est derrière nous, le premier héros va être interrogé.
	planification_ouverte = true
	ordres_joueurs.clear()
	ordres_supplementaires.clear()
	_pile_de_planification.clear()
	index_joueur_en_saisie = 0
	# ⭐⭐⭐⭐⭐ LES RÉSERVES D'ACTIONS SE REMETTENT À ZÉRO POUR TOUS (11 janv. 2027) : la planification les consomme
	# au fil des ordres posés, et `executer_tour_complet` les remet à neuf une seconde fois avant de jouer (une
	# manche peut aussi partir sans planification — embuscade, fuite ratée). Une seule règle, celle de la couche.
	for combattant in _la_file_de_planification():
		ActionsDeCombat.reinitialiser_le_tour(combattant)
	for monstre in _get_tous_monstres_vivants():
		ActionsDeCombat.reinitialiser_le_tour(monstre)
	compteur_round += 1
	_log("———————— Round %d ————————" % compteur_round, COULEUR_SEPARATEUR_LOG)
	# ⭐⭐⭐ C'EST ICI QUE LA MANCHE S'OUVRE À LA FUITE, ET NULLE PART AILLEURS : la manche vient de naître, aucun
	# ordre n'est posé, le joueur peut encore renoncer à la planifier. ⚠️ L'appel vient AVANT
	# `_passer_au_joueur_suivant_a_planifier` : le bouton doit déjà dire la vérité quand la première question tombe.
	decision_de_fuite_ouverte = true
	_mettre_a_jour_le_bouton_de_fuite()
	_passer_au_joueur_suivant_a_planifier()


## Vrai si ce personnage a une action à planifier : vivant et capable d'agir. Un héros
## paralysé ou endormi est sauté — inutile de lui demander un ordre qui serait ignoré — mais
## son tour existe quand même : c'est à l'exécution que le blocage est annoncé.
func _peut_planifier(perso: FicheEntite) -> bool:
	return perso != null and perso.est_vivant() and not perso.est_incapable_d_agir()


## ⭐⭐⭐⭐⭐ LE PLANIFICATEUR QUI RÉPOND EN CE MOMENT (11 janv. 2027) : la file de planification, et non
## `equipe_joueurs` seule — un allié invoqué commandé par le joueur vient après les héros.
func _le_planificateur_actif() -> FicheEntite:
	var file := _la_file_de_planification()
	if index_joueur_en_saisie < 0 or index_joueur_en_saisie >= file.size():
		return null
	return file[index_joueur_en_saisie]


## ⭐⭐⭐⭐⭐ CE COMBATTANT PEUT-IL ENCORE PAYER UNE ACTION DE CE TYPE DANS LA MANCHE ? (11 janv. 2027) L'écran
## classique n'a pas de déplacement libre : la réserve de mouvement y est le seul booléen `mouvement_utilise`, donc
## « disponible » veut dire « pas encore consommé par une capacité de type MOUVEMENT ».
func _peut_payer_une_action_classique(perso: FicheEntite, type_action: GameConstants.TypeAction) -> bool:
	if perso == null:
		return false
	return ActionsDeCombat.peut_payer_l_action(perso, type_action, not perso.mouvement_utilise)


func _entree_est_payable_en_classique(perso: FicheEntite, entree: Dictionary) -> bool:
	if perso == null or not bool(entree.get("utilisable", true)):
		return false
	return _peut_payer_une_action_classique(perso, ActionsDeCombat.type_action_de_l_entree(entree))


func _capacite_est_payable_en_classique(perso: FicheEntite, cap: FicheCapacite) -> bool:
	if perso == null or cap == null:
		return false
	return _peut_payer_une_action_classique(perso, cap.type_action)


## ⭐⭐⭐⭐⭐ RESTE-T-IL QUELQUE CHOSE À PLANIFIER POUR CE COMBATTANT ? (11 janv. 2027) On reste sur le même héros
## tant qu'il peut payer ce qu'il lui reste — une action standard, OU une capacité/aptitude mineure, gratuite ou de
## mouvement encore utilisable. Avec les défauts (`actions = 1`, `minor_actions = 1`, tout STANDARD), un héros qui
## vient de poser son action n'a plus rien de payable : la main passe au suivant, exactement comme avant.
func _peut_encore_planifier_une_action(perso: FicheEntite) -> bool:
	if not _peut_planifier(perso):
		return false
	if ActionsDeCombat.peut_payer_l_action(
		perso, GameConstants.TypeAction.STANDARD, not perso.mouvement_utilise
	):
		return true
	for entree in ActionsDeCombat.actions_possibles(perso):
		if entree["capacite"] == null or not bool(entree.get("utilisable", true)):
			continue
		var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(entree)
		if type_action == GameConstants.TypeAction.STANDARD:
			continue
		if ActionsDeCombat.peut_payer_l_action(perso, type_action, not perso.mouvement_utilise):
			return true
	for entree in ActionsDeCombat.aptitudes_possibles(perso):
		if not bool(entree.get("utilisable", true)):
			continue
		var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_entree(entree)
		if type_action == GameConstants.TypeAction.STANDARD:
			continue
		if ActionsDeCombat.peut_payer_l_action(perso, type_action, not perso.mouvement_utilise):
			return true
	return false


## ⭐⭐⭐⭐⭐ RENDRE SES RÉSERVES À UN COMBATTANT APRÈS UNE ANNULATION (11 janv. 2027) : on repart de zéro et on
## re-paie les ordres qui restent. C'est la seule façon de ne jamais désynchroniser les réserves des ordres posés,
## en annulant un ordre standard, mineur, gratuit ou de mouvement.
func _recalculer_les_reserves_de(perso: FicheEntite) -> void:
	if perso == null:
		return
	ActionsDeCombat.reinitialiser_le_tour(perso)
	var ordres: Array[Dictionary] = []
	if ordres_joueurs.has(perso):
		ordres.append(ordres_joueurs[perso])
	if ordres_supplementaires.has(perso):
		for ordre in ordres_supplementaires[perso]:
			ordres.append(ordre)
	for ordre in ordres:
		ActionsDeCombat.payer_l_action(
			perso, ActionsDeCombat.type_action_de_l_ordre(ordre), not perso.mouvement_utilise
		)


## ⭐⭐⭐ LA FILE DE CEUX QUI PLANIFIENT LEUR MANCHE (21 déc. 2026) : la troupe, PUIS les alliés invoqués quand
## c'est le joueur qui les commande (voir `GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA`).
##
## ⚠️⚠️ C'EST LA SEULE LISTE QUE LA PLANIFICATION DOIT LIRE : elle lisait `equipe_joueurs` partout, et une créature
## invoquée n'y a pas sa place — ce tableau EST la partie elle-même. ⚠️ Un allié que l'IA mène n'y figure PAS : son
## tour se joue à l'exécution, tout seul (voir `executer_tour_complet`).
func _la_file_de_planification() -> Array[FicheEntite]:
	var file: Array[FicheEntite] = []
	file.append_array(equipe_joueurs)
	if GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA:
		return file
	for allie in les_allies_vivants():
		file.append(allie)
	return file


## ⭐⭐⭐ QUI COMMANDE CE COMBATTANT (21 déc. 2026) : un héros de la troupe, ou un allié invoqué quand la constante
## du projet le donne au joueur. Tout le reste est joué par l'IA, exactement comme avant.
##
## ⚠️⚠️ C'EST LA SEULE QUESTION QUE LA MANCHE SE POSE (voir `executer_tour_complet`) : elle décide qui reçoit un
## ordre du joueur et qui reçoit une intention d'IA — et une créature commandée ne doit PAS se voir calculer une
## intention, sinon l'IA consommerait des dés pour un tour que personne ne lui laisse jouer.
func _est_commande_par_le_joueur(combattant: FicheEntite) -> bool:
	if combattant == null:
		return false
	if combattant in equipe_joueurs:
		return true
	return _est_un_allie_invoque(combattant) and not GameConstants.L_INVOQUE_EST_MENE_PAR_L_IA


## ⭐⭐⭐ LES ACTIONS D'UN ALLIÉ INVOQUÉ : ATTAQUER, UN POUVOIR, DÉFENDRE — ET RIEN D'AUTRE (21 déc. 2026, les mots
## de l'auteur : « attaque, pouvoir, défense, les autres boutons grisés »).
##
## ⚠️ UNE CRÉATURE INVOQUÉE N'A NI SAC, NI ÉQUIPEMENT, NI FUITE QUI LUI APPARTIENNE : ces boutons s'éteignent pour
## elle — ET SE RALLUMENT POUR LE HÉROS SUIVANT. C'est le même piège que le bouton d'attaque des deux boucliers :
## sans le réglage inverse, le combattant suivant hériterait des boutons éteints du précédent.
## ⚠️ LA FUITE EST UNE DÉCISION DE LA TROUPE (prise à l'ouverture de la manche, voir decision_de_fuite_ouverte) :
## pour un héros on la lui rend telle quelle — une seule source de vérité, `_mettre_a_jour_le_bouton_de_fuite`.
func _regler_les_actions_de(perso: FicheEntite) -> void:
	var est_un_allie := _est_un_allie_invoque(perso)
	if btn_objet != null:
		btn_objet.disabled = est_un_allie
	if btn_equiper != null:
		btn_equiper.disabled = est_un_allie
	if btn_fuir != null:
		if est_un_allie:
			btn_fuir.disabled = true
		else:
			_mettre_a_jour_le_bouton_de_fuite()
	if btn_fin_de_tour != null:
		btn_fin_de_tour.disabled = false
	_regler_l_attaque_de(perso)


func _passer_au_joueur_suivant_a_planifier() -> void:
	_reinitialiser_surbrillance_cibles()
	capacite_en_cours_de_ciblage = null
	
	# ⭐⭐⭐ ON PARCOURT LA FILE DE PLANIFICATION, ET PLUS LA SEULE TROUPE (21 déc. 2026) : un allié invoqué que le
	# joueur commande vient après les héros (voir `_la_file_de_planification`), et c'est le même guichet pour tout le
	# monde — sa surbrillance est celle de sa CARTE, qui est justement celle de son rang dans cette file.
	var file := _la_file_de_planification()
	while index_joueur_en_saisie < file.size():
		var perso := file[index_joueur_en_saisie]
		if _peut_planifier(perso):
			_mettre_a_jour_surbrillance_hero_actif(index_joueur_en_saisie)
			_changer_mode_ui(ModeUI.MENU_PRINCIPAL)
			_regler_les_actions_de(perso)
			_log("Choisir l'action de %s" % _nom_colore(perso))
			return
		index_joueur_en_saisie += 1
	
	_mettre_a_jour_surbrillance_hero_actif(-1)
	_cacher_toute_ui_commande()		
	executer_tour_complet()


func _changer_mode_ui(nouveau_mode: ModeUI) -> void:
	mode_ui_actuel = nouveau_mode
	if menu_commandes != null:
		menu_commandes.visible = (nouveau_mode in [ModeUI.MENU_PRINCIPAL, ModeUI.CHOIX_SORT, ModeUI.CHOIX_OBJET])
	if liste_sorts != null:
		# ⭐ UNE SEULE LISTE POUR DEUX CHOSES : les sorts et les objets du sac (le contenant est le
		# même, c'est le bouton qui décide de ce qu'on y met — voir _remplir_liste_sorts et
		# _remplir_liste_objets). Deux listes ouvertes en même temps n'auraient aucun sens.
		liste_sorts.visible = (nouveau_mode in [ModeUI.CHOIX_SORT, ModeUI.CHOIX_OBJET])
	if btn_retour != null:
		btn_retour.disabled = (index_joueur_en_saisie <= 0 and nouveau_mode == ModeUI.MENU_PRINCIPAL)

## ⭐⭐⭐ L'ATTAQUE DE BASE EST-ELLE SEULEMENT POSSIBLE, POUR CE COMBATTANT ? (16 déc. 2026, règle du classeur :
## « en d100 on est capable normalement d'équiper deux boucliers (un dans chaque main) pour augmenter d'autant plus
## sa défense, en contrepartie l'attaque de base devient indisponible (bouton grisé) »).
##
## ⚠️⚠️ LA RÈGLE VIT SUR LA FICHE (`FicheEntite.porte_deux_boucliers`) et nulle part ailleurs : cet écran ne
## recompte pas ce que les mains portent, il pose la question. Le plateau tactique la pose aussi, pour son propre
## bouton — deux écrans, une vérité.
##
## ⚠️ ELLE SE POSE À CHAQUE FOIS QUE LE MENU S'OUVRE, et dans les DEUX SENS : sans le réglage inverse, le héros
## suivant héritait du bouton éteint du précédent.
func _regler_l_attaque_de(perso: FicheEntite) -> void:
	if btn_attaquer == null:
		return
	btn_attaquer.disabled = perso != null and perso.porte_deux_boucliers()


func _cacher_toute_ui_commande() -> void:
	if menu_commandes != null: menu_commandes.visible = false
	if liste_sorts != null: liste_sorts.visible = false

## ⭐⭐⭐⭐⭐ INSCRIRE UN ORDRE POUR CE COMBATTANT (11 janv. 2027) : le premier va dans `ordres_joueurs[perso]` (la
## forme que tout le monde lit), les suivants dans `ordres_supplementaires[perso]`, et la pile retient à qui il
## appartenait pour « Annuler le dernier ordre ». AUCUNE règle n'est recalculée ici : l'appelant a déjà vérifié que
## la réserve pouvait le payer.
func _ajouter_ordre_a(perso: FicheEntite, ordre: Dictionary) -> void:
	if ordres_joueurs.has(perso):
		if not ordres_supplementaires.has(perso):
			ordres_supplementaires[perso] = []
		(ordres_supplementaires[perso] as Array).append(ordre)
		_pile_de_planification.append({"perso": perso, "supplementaire": true})
	else:
		ordres_joueurs[perso] = ordre
		_pile_de_planification.append({"perso": perso, "supplementaire": false})


func enregistrer_ordre_joueur(ordre: Dictionary) -> void:
	# ⚠️ PAS SEULEMENT L'ÉTAT : une manche doit être OUVERTE (voir planification_ouverte). Un combat tout
	# neuf est déjà en PLANIFICATION, mais aucun ordre n'y a sa place tant que le journal d'entrée n'a pas
	# été lu.
	if etat_actuel != EtatCombat.PLANIFICATION or not planification_ouverte:
		return
	var file := _la_file_de_planification()
	if index_joueur_en_saisie < 0 or index_joueur_en_saisie >= file.size():
		return
	var perso := file[index_joueur_en_saisie]
	# ⭐⭐⭐⭐⭐ LE TYPE D'ACTION DE L'ORDRE SE PAIE ICI, AU MOMENT DE LE POSER (11 janv. 2027) : un héros qui a déjà
	# dépensé son action standard ne peut pas en poser une deuxième, mais une capacité mineure, gratuite ou de
	# mouvement reste acceptée si sa réserve est là. Un refus s'explique, et rien n'est inscrit.
	var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_ordre(ordre)
	if not _peut_payer_une_action_classique(perso, type_action):
		_log("%s n'a plus d'%s ce tour-ci : cette action est refusée." % [
			_nom_colore(perso), ActionsDeCombat.nom_du_type_action(type_action).to_lower()
		])
		return
	ActionsDeCombat.payer_l_action(perso, type_action, not perso.mouvement_utilise)
	_ajouter_ordre_a(perso, ordre)
	# ⚠️⭐ PLANIFIER, C'EST AVOIR CHOISI : le premier ordre de la manche referme la fuite (voir
	# decision_de_fuite_ouverte). Sans cette ligne, la porte resterait ouverte au milieu de la manche et un joueur
	# pourrait poser deux ordres, puis fuir — la décision de l'auteur est prise AU DÉBUT du tour, pas à la fin.
	decision_de_fuite_ouverte = false
	_mettre_a_jour_le_bouton_de_fuite()
	# ⭐⭐⭐⭐⭐ ON RESTE SUR LE MÊME HÉROS TANT QU'IL A ENCORE QUELQUE CHOSE À PAYER (11 janv. 2027) : avec les
	# défauts, il n'a plus rien après son action standard et la main passe — le déroulement d'avant est intact.
	# Une créature à deux actions, ou qui vient d'utiliser une capacité gratuite/mineure, pose donc la suite.
	if not _peut_encore_planifier_une_action(perso):
		index_joueur_en_saisie += 1
	_passer_au_joueur_suivant_a_planifier()


func annuler_dernier_ordre() -> void:
	if not planification_ouverte or etat_actuel != EtatCombat.PLANIFICATION:
		return
	if _pile_de_planification.is_empty():
		return
	var entree: Dictionary = _pile_de_planification.pop_back()
	var perso: FicheEntite = entree.get("perso", null)
	if perso == null:
		return
	if bool(entree.get("supplementaire", false)):
		# On retire le DERNIER ordre supplémentaire de ce héros.
		var liste: Array = ordres_supplementaires.get(perso, [])
		if not liste.is_empty():
			liste.pop_back()
		if liste.is_empty():
			ordres_supplementaires.erase(perso)
	else:
		ordres_joueurs.erase(perso)
		# S'il restait des ordres supplémentaires, le premier remonte à la place du premier ordre.
		if ordres_supplementaires.has(perso):
			var liste: Array = ordres_supplementaires[perso]
			if not liste.is_empty():
				ordres_joueurs[perso] = liste.pop_front()
			if liste.is_empty():
				ordres_supplementaires.erase(perso)
	_recalculer_les_reserves_de(perso)
	var file := _la_file_de_planification()
	var rang := file.find(perso)
	if rang >= 0:
		index_joueur_en_saisie = rang
	# ⭐⭐ REVENIR AU DÉBUT DE LA MANCHE ROUVRE LA DÉCISION : annuler le dernier ordre remet l'équipe au moment où
	# personne n'a encore parlé, donc devant le même choix qu'à l'ouverture (voir decision_de_fuite_ouverte).
	# ⚠️ C'est l'absence de tout ordre qui le dit, et non `index_joueur_en_saisie` : un héros incapable d'agir
	# est sauté, donc l'index peut reculer sur quelqu'un qui n'a rien posé.
	decision_de_fuite_ouverte = ordres_joueurs.is_empty() and ordres_supplementaires.is_empty()
	_mettre_a_jour_le_bouton_de_fuite()
	_passer_au_joueur_suivant_a_planifier()

## ==============================================================================
## 3. PHASE D'EXÉCUTION (Résolution complète du tour selon l'initiative)
## ==============================================================================

func executer_tour_complet() -> void:
	# ⚠️⚠️ UN TOUR NE PART QU'UNE FOIS, ET SEULEMENT SUR UNE MANCHE OUVERTE (voir planification_ouverte).
	# Sans ce refus, un ordre posé pendant le journal d'entrée faisait partir la manche avant l'heure, et
	# la planification qui arrivait ensuite la cassait en deux : un tour joué à moitié, annoncé deux fois.
	if not planification_ouverte:
		return
	planification_ouverte = false
	etat_actuel = EtatCombat.EXECUTION
	var file_initiative := _generer_ordre_initiative()
	
	for combattant in file_initiative:
		if not combattant.est_vivant():
			continue
			
		# 1. Effets de début de tour (Poison, Régén, expiration de buffs)
		var logs_etats := combattant.traiter_debut_tour()
		for msg in logs_etats:
			_mettre_a_jour_affichage_monstres()
			_mettre_a_jour_affichage_equipe()
			# Les messages des effets (poison, régén...) citent le nom : on le colore
			var msg_effet := msg
			if not combattant.nom.is_empty():
				msg_effet = msg.replace(combattant.nom, _nom_colore(combattant))
			await _log_et_attendre(msg_effet)
			
		if not combattant.est_vivant():
			if _verifier_fin_combat(): return
			continue

		# 1bis. L'INTENTION DU MONSTRE, D'ABORD : il choisit ce qu'il va faire AVANT que la
		# recharge ne soit tirée. C'est tout le principe du « minimum un tour sur deux » — un
		# pouvoir qui se regagne justement ce tour-ci ne peut pas lui servir tout de suite, puisque
		# le choix est déjà écrit. Une créature paralysée recharge quand même : c'est pourquoi le
		# choix est fait ici, avant même de savoir si elle pourra agir ; son intention sera
		# simplement jetée plus bas.
		var intention: Dictionary = {}
		# ⭐⭐ ET SEULEMENT POUR QUI L'IA JOUE (21 déc. 2026) : un allié invoqué que le JOUEUR commande reçoit son
		# ordre comme un héros, et lui calculer une intention serait double peine — le tour serait joué deux fois, et
		# l'IA consommerait des dés pour rien (l'ordre des tirages d'un tour est sacré, voir test_ai_bit).
		if not _est_commande_par_le_joueur(combattant) and not monster_surprised:
			intention = calculer_action_ia(combattant, _get_distance_monstre(combattant))

		# 1ter. RECHARGE : une capacité de ce type s'use, puis se regagne au fil des tours — c'est
		# le souffle du dragon, qui ne sort pas deux tours de suite. La fiche ne relance que ce
		# qu'elle a dépensé.
		for capacite: FicheCapacite in combattant.tenter_recharges():
			await _log_et_attendre("%s : %s est de nouveau prêt." % [
				_nom_colore(combattant), _capacite_coloree(capacite)
			])

		# 1ter. LE JET QUI LIBÈRE : un état dont le catalogue donne un seuil peut se dissiper au
		# début du tour de sa victime (« Ragnar se libère de Paralysie ! »). C'est le couple écrit
		# en dur par le classeur — Constitution contre 80 pour la paralysie, Mental contre 70 pour
		# le sommeil — et, en d20, le même jet que l'édition 5e offre à chaque tour.
		for phrase in combattant.tenter_sauvegardes_d_etats(regles):
			await _log_et_attendre(phrase)

		# 2. Un état qui bloque l'action (Paralysie, Sommeil, Étourdissement) fait perdre le
		#    tour. Les dégâts par tour et le décompte des états, juste au-dessus, ont déjà eu
		#    lieu : on est paralysé, pas à l'abri.
		if combattant.est_incapable_d_agir():
			var raison := combattant.get_raison_blocage()
			afficher_texte_flottant(combattant, raison, COULEUR_DEBUFF)
			_mettre_a_jour_affichage_monstres()
			_mettre_a_jour_affichage_equipe()
			await _log_et_attendre("%s ne peut pas agir : %s." % [_nom_colore(combattant), raison])
			continue

		# 3. Exécution de l'action (le log + attente est géré dedans) : le monstre joue
		# l'intention qu'il a choisie en 1bis, jamais une autre.
		# ⭐⭐⭐ ET UN ALLIÉ INVOQUÉ QUE LE JOUEUR COMMANDE JOUE SON ORDRE, COMME UN HÉROS (21 déc. 2026, la voie (a)
		# de l'auteur) : c'est `_est_commande_par_le_joueur` qui répond, et son ordre a été posé pendant la
		# planification — `_resoudre_action_joueur` le lit sans rien savoir de qui le lui a donné.
		if _est_commande_par_le_joueur(combattant):
			if not player_surprised:
				await _resoudre_action_joueur(combattant)
		else:
			if not monster_surprised:
				await _resoudre_action_monstre(combattant, intention)
			
		# 3. Mise à jour immédiate des sprites, PV et MP
		verifier_avancement_lignes()
		_mettre_a_jour_affichage_monstres()
		_mettre_a_jour_affichage_equipe()
		
		if _verifier_fin_combat():
			return
	# Fin du round -> On laisse une frame pour terminer l'événement de clic, puis on repasse en planification
	player_surprised = false
	monster_surprised = false
	await get_tree().process_frame
	demarrer_phase_planification()


func _resoudre_action_joueur(joueur: FicheEntite) -> void:
	# ⭐⭐⭐⭐⭐ TOUS LES ORDRES DU HÉROS, DANS L'ORDRE OÙ IL LES A POSÉS (11 janv. 2027) : le premier vit dans
	# `ordres_joueurs[joueur]` (compatibilité de tous les essais qui le posent directement), les suivants dans
	# `ordres_supplementaires[joueur]`. Chaque ordre paie son type d'action au moment d'être joué ; si une réserve
	# manque, l'ordre est ignoré avec un message au lieu d'interrompre les suivants.
	var ordres: Array[Dictionary] = []
	if ordres_joueurs.has(joueur):
		ordres.append(ordres_joueurs[joueur])
	if ordres_supplementaires.has(joueur):
		for ordre_sup in ordres_supplementaires[joueur]:
			ordres.append(ordre_sup)
	if ordres.is_empty():
		return
	ActionsDeCombat.reinitialiser_le_tour(joueur)
	for ordre in ordres:
		if not joueur.est_vivant():
			break
		var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_ordre(ordre)
		if not _peut_payer_une_action_classique(joueur, type_action):
			await _log_et_attendre("%s n'a plus d'%s ce tour-ci : action ignorée." % [
				_nom_colore(joueur), ActionsDeCombat.nom_du_type_action(type_action).to_lower()
			])
			continue
		ActionsDeCombat.payer_l_action(joueur, type_action, not joueur.mouvement_utilise)
		await _resoudre_un_ordre_joueur(joueur, ordre)


## ⭐⭐⭐⭐⭐ UN SEUL ORDRE DU HÉROS (11 janv. 2027) : le corps d'origine, extrait pour être rejoué par la boucle
## ci-dessus une fois par ordre posé.
func _resoudre_un_ordre_joueur(joueur: FicheEntite, ordre: Dictionary) -> void:
	match ordre.type:
		"ATTAQUE":
			# ⭐⭐⭐ FRAPPER SORT DE L'OMBRE (voir Discretion) : on note s'il ÉTAIT caché AVANT la salve —
			# les dégâts doublés se lisent PENDANT (dans attaquer_avec_arme) — et c'est après le coup que
			# le personnage est découvert.
			var etait_cache_attaque := Discretion.est_cache(joueur)
			var groupe: GroupeEnnemis = ordre.groupe_cible
			if groupe == null or groupe.est_elimine():
				var valides := get_groupes_ciblables(joueur.attaquer_avec_arme().portee)
				if valides.is_empty():
					await _log_et_attendre("%s n'a plus de cible à portée !" % _nom_colore(joueur))
					return
				groupe = valides[0]
				
			# Une action « attaquer avec une arme » porte TOUS les coups du personnage : les cibles
			# sont relues à chaque coup, donc un combattant qui enchaîne peut achever un ennemi et
			# frapper le suivant du même groupe. Chaque coup est RACONTÉ avant que le suivant ne soit
			# jeté (voir executer_et_annoncer_salve).
			#
			# ⭐ UNE ARME MULTITARGET (le boomerang, les « slashers », les « pulse ») tombe sur tout
			# le groupe au lieu du premier vivant : elle envoie ses coups sur tous ceux qui restent
			# debout, et c'est le classeur qui l'appelle « Multi attack ».
			var arme: FicheItem = joueur.get_arme_equipee()
			var fournir_cibles: Callable
			# ⚠️ Le paramètre reçu est l'ATTAQUE du coup (voir executer_et_annoncer_salve) : le héros joue la règle
			# de son ARME, sans le lire — c'est le monstre qui a besoin de la `cible` de son pouvoir.
			if arme != null and arme.attaque_le_groupe:
				fournir_cibles = func(_cap_du_coup: FicheCapacite = null) -> Array[FicheEntite]: return groupe.get_vivants()
			else:
				fournir_cibles = func(_cap_du_coup: FicheCapacite = null) -> Array[FicheEntite]: return [groupe.get_premier_vivant()]
			await executer_et_annoncer_salve(joueur, fournir_cibles)
			if etait_cache_attaque:
				Discretion.reveler(joueur)
				await _log_et_attendre("%s sort de l'ombre : il est découvert." % _nom_colore(joueur))
			
		"CAPACITE":
			# ⭐⭐⭐ UNE CAPACITÉ OFFENSIVE DÉCOUVRE, PAS UN SOIN : on note la cachette AVANT que la
			# capacité ne soit jouée (voir la fin de ce cas).
			var etait_cache_capacite := Discretion.est_cache(joueur)
			var cap: FicheCapacite = ordre.capacite
			# ⭐⭐⭐ UN PARCHEMIN QU'ON NE MAÎTRISE PAS SE FORCE (règle de l'auteur, 9 déc. 2026 : « si le
			# sort est dans la liste de la classe et que le personnage a le niveau requis pas besoin de jet ;
			# sinon le jet est nécessaire »). ⚠️ LE JET PASSE AVANT LA CAPACITÉ : un échec ne lance RIEN et
			# perd le parchemin — c'est `Parchemins` qui l'a déjà retiré du sac, donc on ne l'épuise pas une
			# seconde fois ici. ⚠️ C'est LA MÊME RÈGLE qu'au camp (voir LancementsDeCamp.lancer) : un
			# parchemin ne se comporte pas autrement selon l'endroit où on s'en sert.
			var parchemin_servi: FicheItem = ordre.get("objet", null)
			var tentative := Parchemins.tenter_le_lancement(joueur, parchemin_servi, cap)
			if bool(tentative["jet"]) and not bool(tentative["reussi"]):
				_mettre_a_jour_affichage_monstres()
				_mettre_a_jour_affichage_equipe()
				await _log_et_attendre(str(tentative["phrase"]))
				return
			if bool(tentative["jet"]):
				await _log_et_attendre(str(tentative["phrase"]))
			# ⭐ Ce que la capacité a RÉELLEMENT produit (voir executer_capacite) : le journal
			# l'écrit sur LA MÊME LIGNE que l'action, donc pas un clic de plus à donner pour lire
			# un chiffre. Une capacité sans effet laisse sa seule ligne.
			var bilans: Array[String] = await executer_capacite(joueur, cap, ordre.get("cibles", []),
				ordre.get("groupe_cible", null), null, false, ordre.get("niveau_slot", 0),
				ordre.get("objet", null))
			# ⭐ L'OBJET QUI A PAYÉ (voir _on_objet_selectionne) : c'est un CONSOMMABLE, il vient de
			# partir. On le retire APRÈS la résolution — le pouvoir a eu lieu, l'objet a servi — et
			# c'est le seul endroit du jeu qui consomme un objet du sac en le faisant servir.
			var objet_servi: FicheItem = ordre.get("objet", null)
			if objet_servi != null:
				joueur.epuiser_objet(objet_servi)
			_mettre_a_jour_affichage_monstres()
			_mettre_a_jour_affichage_equipe()
			await _log_et_attendre(_ligne_de_capacite(
				joueur,
				cap,
				bilans,
				"utilise",
				_cibles_effectives(cap, ordre.get("cibles", []), ordre.get("groupe_cible", null) as GroupeEnnemis, true)
			))
			# ⭐⭐⭐ UNE CAPACITÉ OFFENSIVE DÉCOUVRE, UN SOIN NON (demande de l'auteur : « soigner ne compte
			# pas ») : c'est le SYSTÈME qui juge si elle frappe (`ReglesCombat.est_offensive`), comme il
			# juge déjà si la dissimulation s'y applique. La cachette a été notée AVANT la capacité, tout
			# en haut de ce cas.
			if etait_cache_capacite and cap != null and regles.est_offensive(cap):
				Discretion.reveler(joueur)
				await _log_et_attendre("%s sort de l'ombre : il est découvert." % _nom_colore(joueur))
			
		"DEFENSE":
			# ⭐ LA POSTURE DÉFENSIVE EST UN ÉTAT : c'est le classeur qui le dit (ApplyStatus(i,
			# DEFENSE), posé par son pouvoir « Defense »), et c'est cet état que lisent les règles —
			# × 0,75 sur les dégâts de PV en d100, +2 aux défenses en d20. Il ne durait qu'un tour :
			# le classeur le retire au début de chaque round (voir Statuts, l'état « defense »).
			for phrase in joueur.appliquer_statut("defense"):
				await _log_et_attendre(phrase)
			afficher_texte_flottant(joueur, "Défense", COULEUR_BUFF)
			await _log_et_attendre("%s se met en posture défensive." % _nom_colore(joueur))

		"CACHETTE":
			# ⭐⭐⭐ SE CACHER (demande de l'auteur, 8 déc. 2026) : un JET, contre la perception du
			# MEILLEUR adversaire (voir Discretion). L'INCIBLABILITÉ N'EST PAS CODÉE ICI : elle est la
			# DISSIMULATION à 100 % que la cachette pose sur la fiche, et que les règles de combat
			# interrogent déjà avant tout jet de touche (ReglesCombat.dissimule) — un sort de masse, qui
			# n'en fait pas, passe donc outre sans qu'on ait rien écrit pour lui.
			var tentative := Discretion.se_cacher(joueur, _get_tous_monstres_vivants(), regles)
			await _log_et_attendre(str(tentative["texte"]))
			if bool(tentative["reussi"]):
				afficher_texte_flottant(joueur, "Caché", COULEUR_BUFF)

		"EQUIPER":
			# ⭐ LE TOUR S'ÉQUIPE (voir _on_btn_equiper_pressed) : le changement est DÉJÀ fait — c'est
			# la fiche qui l'a appliqué au clic — et ce que ce tour paie, c'est le temps perdu. Le
			# journal le dit à sa place, comme pour n'importe quelle autre action.
			await _log_et_attendre("%s change d'équipement et perd son tour." % _nom_colore(joueur))

		"ATTENDRE":
			# ⭐⭐⭐⭐⭐ « FIN DU TOUR » EN CLASSIQUE (11 janv. 2027) : le héros renonce à ce qu'il lui restait, sans
			# rien dépenser et sans rien raconter — le geste est une porte de sortie de la planification, pas une
			# action du récit.
			pass


## Les créatures dont on a DÉJÀ dit qu'un pouvoir ne pouvait pas partir (voir _resoudre_action_monstre) :
## une fois par bête et par combat, jamais à chaque tour — c'est un diagnostic, pas un bavardage.
## ⚠️ Vidé au début de chaque combat (voir initialiser_combat).
var _pouvoirs_signales: Dictionary = {}


func _resoudre_action_monstre(monstre: FicheEntite, intention: Dictionary = {}) -> void:
	# ⭐⭐⭐⭐⭐ LES RÉSERVES DU TOUR DU MONSTRE (11 janv. 2027) : remises à zéro ici, comme celles du héros à
	# l'exécution de son ordre. `executer_tour_complet` peut ainsi appeler la même porte pour tout le monde.
	ActionsDeCombat.reinitialiser_le_tour(monstre)
	var dist := _get_distance_monstre(monstre)

	# ⭐ L'IA SPÉCIFIQUE D'ABORD (voir Engine/ia_specifiques.gd) : une créature qui porte un patron joue
	# son tour elle-même. C'est exactement là que le classeur appelle sa fonction `SC_…` — après le
	# test de paralysie, au moment d'agir. Vrai = le tour est consommé ; faux = l'IA par défaut joue,
	# comme si de rien n'était (c'est le cas de tous les monstres sans script).
	# ⚠️⚠️ CE `await` EST VOULU, même si l'éditeur le dit « inutile » (« is unnecessary because the
	# expression isn't a coroutine nor a signal ») : `IaSpecifiques.a_joue` n'est PAS ENCORE une coroutine,
	# parce qu'AUCUN PATRON n'est écrit — sa seule branche vivante est celle des noms inconnus (voir
	# Engine/combat/ia_specifiques.gd). Le jour où le premier patron arrive (« return await _juza(...) »,
	# exactement comme le montre le gabarit de ce fichier), `a_joue` devient une coroutine et l'avertissement
	# s'efface de lui-même. ⚠️ Le retirer aujourd'hui serait le perdre de vue : sans lui, le tour d'un monstre
	# à patron repartirait AVANT que son patron ait fini de jouer ses lignes.
	if await IaSpecifiques.a_joue(self, monstre):
		return

	# `intention` est l'action choisie au DÉBUT du tour (voir executer_tour_complet, point 1bis) :
	# le choix a lieu avant la recharge, pour qu'un pouvoir regagné ce tour-ci ne puisse pas servir
	# tout de suite. Vide, on recalcule — c'est le cas des appels directs, notamment aux tests.
	var action: Dictionary = intention if not intention.is_empty() else calculer_action_ia(monstre, dist)
	# ⭐⭐⭐⭐⭐ UNE CRÉATURE QUI A PLUS D'UNE ACTION STANDARD LES JOUE TOUTES (11 janv. 2027). Avec le défaut
	# `actions = 1`, la boucle ne tourne QU'UNE FOIS et l'ordre des tirages reste identique (l'intention calculée
	# avant la recharge est consommée telle quelle, sans second `calculer_action_ia`).
	var max_actions: int = maxi(1, monstre.get_actions_max_totales())
	var faites := 0
	while faites < max_actions and monstre.est_vivant():
		if faites > 0:
			if _verifier_fin_combat():
				return
			action = calculer_action_ia(monstre, dist)
		if action.is_empty():
			break
		var type_action: GameConstants.TypeAction = ActionsDeCombat.type_action_de_l_ordre(action)
		var mouvement_disponible := not monstre.mouvement_utilise
		if not ActionsDeCombat.peut_payer_l_action(monstre, type_action, mouvement_disponible):
			_log("%s n'a plus d'%s ce tour-ci : son action est abandonnée." % [
				_nom_colore(monstre), ActionsDeCombat.nom_du_type_action(type_action).to_lower()
			], COULEUR_BUFF)
			break
		ActionsDeCombat.payer_l_action(monstre, type_action, mouvement_disponible)
		await _resoudre_un_ordre_monstre(monstre, action)
		faites += 1
		if str(action.get("type", "")) == "ATTENDRE":
			break


## ⭐⭐⭐⭐⭐ UNE ACTION DU MONSTRE (11 janv. 2027) : le corps d'origine, extrait pour être rejoué une fois par
## action disponible par la boucle de `_resoudre_action_monstre`.
func _resoudre_un_ordre_monstre(monstre: FicheEntite, action: Dictionary) -> void:
	match action.type:
		"ATTAQUE":
			# ⭐⭐⭐ ELLE FRAPPE FAUTE DE POUVOIR : on LE DIT, une fois par créature (voir la liste
			# `pouvoirs_ecartes`, construite dans calculer_action_ia).
			# ⚠️ LES DEUX RAISONS QUI SE DISENT, dans l'ordre où l'IA les applique : le pouvoir ne vise pas
			# l'ennemi (il faudrait que son système lui donne de quoi le faire — voir ReglesCombat.est_hostile),
			# ou il ne porte pas jusqu'ici. C'est ce que l'auteur cherchait le 16 déc. 2026 devant un Lashiec
			# qui ne sortait que sa hallebarde : sans cette ligne, on regarde le journal et on ne voit rien.
			# ⚠️⚠️ ET UN RENFORT LANÇABLE N'EST PAS UNE TROISIÈME RAISON (18 déc. 2026, retour de l'auteur
			# devant un « Mage Armor » annoncé comme impossible) : il part sur SOI, sans viser personne, et
			# c'est la deuxième priorité de l'IA. Quand le tirage ne le choisit pas, la liste le taît.
			var ecartes: Array = action.get("pouvoirs_ecartes", [])
			if not ecartes.is_empty() and not _pouvoirs_signales.has(monstre.get_instance_id()):
				_pouvoirs_signales[monstre.get_instance_id()] = true
				# ⚠️ LA PHRASE DOIT ÊTRE VRAIE POUR LES DEUX SORTES DE POUVOIRS (18 déc. 2026, retour de
				# l'auteur devant un Cacodaemon dont les trois sorts BÉNÉFIQUES étaient annoncés comme s'ils
				# demandaient un ennemi). Un pouvoir manque en effet pour deux raisons opposées : il vise
				# l'ennemi et n'est pas à portée, OU il soigne/renforce et personne n'en a besoin maintenant.
				# ⚠️ « Res » (un soin sur soi) est NOMMÉ par `test_ai_bit`, et il doit le rester : la liste
				# des écartés n'est pas fausse, c'est la raison annoncée qui l'était.
				_log("%s : %s ne peu%s pas partir d'ici — ni sur un ennemi à portée, ni sur un allié qui en aurait besoin. %s frappe de son attaque de base." % [
					_nom_colore(monstre), ", ".join(ecartes.map(func(n): return "« %s »" % n)),
					"t" if ecartes.size() == 1 else "vent", _nom_colore(monstre)
				], COULEUR_BUFF)
			var cible: FicheEntite = action.cibles[0]
			if cible != null and cible.est_vivant():
				# Un monstre aussi peut frapper plusieurs fois : sa fiche le dit (deux
				# morsures, trois griffes...). La salve s'arrête dès que sa cible tombe, et
				# chaque coup est raconté avant que le suivant ne soit jeté.
				#
				# ⭐ Les coups sont ceux que l'IA a retenus : ses attaques de base une par une (voir
				# FicheCapacite.basic_attack), et sinon l'attaque par défaut de sa fiche.
				# ⭐⭐⭐ LE TYPE SE CONVERTIT, IL NE S'ASSIGNE PAS (défaut corrigé le 8 déc. 2026) : lu
				# directement, `action.get("attaques_de_base", [])` rendait un `Array` NON TYPÉ quand
				# la clé manquait — et l'assigner à un `Array[FicheCapacite]` lève « Trying to assign an
				# array of type Array to a variable of type Array[FicheCapacite] ». Un monstre SANS
				# aucune capacité (mes gobelins de harnais) faisait donc échouer son tour d'IA, alors que
				# la ligne suivante prévoit exactement ce cas (« sinon l'attaque par défaut de sa fiche »).
				# `.assign()` convertit, comme partout ailleurs dans ce fichier.
				var attaques: Array[FicheCapacite] = [] as Array[FicheCapacite]
				attaques.assign(action.get("attaques_de_base", []))
				# ⭐⭐⭐ LE COUP DU MONSTRE SUIT ENFIN SA PROPRE RÈGLE (16 déc. 2026, retour de l'auteur : « à chaque
				# fois qu'il utilise thunder halbert il n'attaque qu'un seul personnage (alors que c'est une attaque
				# qui cible le groupe) »). ⚠️⚠️ ELLE ÉTAIT ÉCRITE EN DUR ICI — `return [cible]`, quel que soit le
				# pouvoir : un héros suivait la règle de son arme, le plateau tactique lisait la `cible` du pouvoir,
				# et le monstre du classique ignorait les deux.
				# ⭐ La règle vit maintenant dans la couche partagée (voir ActionsDeCombat.le_coup_prend_le_groupe :
				# la cible de la CAPACITÉ, puis celle de l'ARME), et elle est REDEMANDÉE À CHAQUE COUP — le Callable
				# reçoit l'attaque du moment, donc une salve dont les coups diffèrent reste juste.
				var arme_du_monstre: FicheItem = monstre.get_arme_equipee()
				var fournir_cibles := func(cap_du_coup: FicheCapacite = null) -> Array[FicheEntite]:
					if ActionsDeCombat.le_coup_prend_le_groupe(arme_du_monstre, cap_du_coup):
						return equipe_joueurs.filter(
							func(p: FicheEntite) -> bool: return p != null and p.est_vivant()
						)
					return [cible]
				await executer_et_annoncer_salve(monstre, fournir_cibles, attaques)
		"CAPACITE":
			# ⚠️ Le geste complet (résolution + écran + annonce) vit dans lancer_et_annoncer : les
			# patrons d'IA lancent leurs pouvoirs par ce même chemin, il ne doit donc y en avoir qu'un.
			await lancer_et_annoncer(monstre, action.capacite, action.cibles)
		"ATTENDRE":
			await _log_et_attendre("%s observe la situation à distance..." % _nom_colore(monstre))

## ==============================================================================
## 4. RÉSOLVEUR D'ATTAQUES & CAPACITÉS (D&D + Wizardry)
## ==============================================================================

## Système de règles utilisé par ce combat : celui de la PARTIE (GameState), comme partout
## ailleurs. C'est le seul point à changer pour faire tourner un autre système (d100) : le reste
## de l'écran ne connaît que ResultatAttaque. Il est choisi à l'initialisation du combat
## (voir initialiser_combat) — en d20 c'est exactement celui d'avant.
var regles: ReglesCombat = ReglesD20.new()


## Le système de règles de la PARTIE, celui avec lequel ce combat se joue. L'écran ne décide
## jamais du système : il le lit dans GameState, comme le donjon, les fiches et les rencontres.
## Le d20 est le défaut du moteur, donc une partie en d20 ne change rien du tout ; le d100 fait
## basculer d'un coup l'attaque, les sauvegardes, la RM, la mitigation et l'initiative.
##
## C'est une fonction à part pour que ce choix soit vérifiable sans monter de combat (voir
## Tests/test_regles_combat.gd).
func _regles_de_la_partie() -> ReglesCombat:
	return ReglesCombat.pour_systeme(GameState.get_systeme_de_regles())


## Interroge les règles (le calcul lui-même vit dans ReglesD20) puis applique le
## résultat : c'est le seul endroit qui modifie la cible et l'affichage.
func executer_attaque_arme(attaquant: FicheEntite, defenseur: FicheEntite, main_secondaire: bool = false) -> ResultatAttaque:
	# ⭐⭐⭐ LE COUP D'ARME SE VOIT ENFIN DANS LE COULOIR (16 déc. 2026, demande de l'auteur : « pour un objet on a
	# également l'équivalent », et plus tôt « regarder si on a des paramètres pour l'animation des items »).
	# `FicheItem.anim_standard` existait depuis le 17 déc. et AUCUN code ne le lisait : c'est le pendant exact de
	# `_l_animation_d_un_coup` côté plateau (qui, lui, lit l'arme tenue, puis la créature qui frappe).
	# ⚠️ AVANT LA RÉSOLUTION, comme l'animation d'une capacité juste à côté : le coup se VOIT, puis se LIT.
	# ⚠️⚠️ ET SUR LE DÉFENSEUR, orienté de l'attaquant vers lui — c'est là qu'un coup porte, et l'orientation est
	# ce qui distingue le geste d'une explosion posée au milieu de l'écran.
	# ⚠️ AUCUN PROJECTILE ICI (décision de l'auteur) : cet écran ne joue que l'impact.
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme != null and arme.anim_standard != null:
		jouer_une_animation(defenseur, arme.anim_standard, attaquant)
	var resultat := regles.resoudre_attaque(attaquant, defenseur, main_secondaire)
	if not resultat.valide:
		return resultat

	if resultat.a_touche():
		defenseur.subir_degats(resultat.degats)
		if resultat.degats > 0:
			var couleur := Color.GOLD if resultat.est_critique() else COULEUR_DEGATS
			afficher_texte_flottant(defenseur, "-%d" % resultat.degats, couleur)
		else:
			afficher_texte_flottant(defenseur, "Aucun dégât", COULEUR_MISS)
		# Absorption : la cible s'est nourrie de l'élément au lieu de le subir
		_appliquer_absorption(defenseur, resultat.soins)
	elif resultat.issue == ResultatAttaque.Issue.ECHEC_CRITIQUE:
		afficher_texte_flottant(defenseur, "Échec critique!", COULEUR_MISS)
	else:
		afficher_texte_flottant(defenseur, "Raté", COULEUR_MISS)

	return resultat


## ⭐ LE COUP D'UN POUVOIR DU CLASSEUR (d100) : la touche ET les dégâts d'un pouvoir d100 vivent
## dans ses PARAMÈTRES (Att contre Déf, seuils, facteur, variance, élément) et se résolvent donc
## par les RÈGLES — ses effets ne portent que ce qui vient EN PLUS (un second élément, un état,
## une mort instantanée). Sans cette résolution, un pouvoir de dégâts du classeur ne faisait RIEN :
## ni jet, ni dégâts, alors qu'il payait son mana.
##
## C'est le pendant de executer_attaque_arme pour un POUVOIR : mêmes conséquences sur la cible
## (dégâts appliqués, absorption rendue), et rien d'autre — c'est l'appelant qui annonce.
func frapper_avec_capacite(lanceur: FicheEntite, cap: FicheCapacite, cible: FicheEntite) -> ResultatAttaque:
	# ⭐⭐⭐ LA RÈGLE A DÉMÉNAGÉ DANS LA COUCHE (16 déc. 2026, voir ActionsDeCombat.frapper_par_le_classeur) : le
	# plateau tactique a eu besoin de la MÊME frappe, et la recopier ici aurait fait deux vérités qui divergent.
	# L'écran ne garde que ce qui lui appartient : les mots flottants, et l'ordre où ils apparaissent.
	var frappe := ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, cap, cible)
	var resultat: ResultatAttaque = frappe["resultat"]
	if resultat == null or not resultat.valide:
		return resultat
	if int(frappe["degats"]) > 0:
		afficher_texte_flottant(cible, "-%d" % int(frappe["degats"]), COULEUR_DEGATS)
	_appliquer_absorption(cible, int(frappe["soins"]))
	return resultat


## Le pouvoir vise-t-il des ENNEMIS ? Les trois cibles hostiles du classeur, et elles seules : un
## pouvoir bienveillant (soin, renfort) a sa propre cible, et lui faire subir un coup serait un
## crime. C'est ce test qui décide si un pouvoir d100 passe par frapper_avec_capacite.
##
## ⚠️ LA RÈGLE ELLE-MÊME VIT DANS LA COUCHE (ActionsDeCombat.le_ciblage_est_hostile) : le plateau tactique doit
## en juger PAREIL, et cette fonction n'est plus qu'un raccourci de lecture pour l'écran.
func _pouvoir_hostile(cap: FicheCapacite) -> bool:
	return cap != null and ActionsDeCombat.le_ciblage_est_hostile(cap.cible)


## Un effet à durée PERMANENTE : rien ne le décompte (voir FicheEntite.ajouter_etat), et c'est la
## seule forme durable qu'un pouvoir du classeur puisse prendre — il n'annonce JAMAIS de durée, il
## pose ses renforts sur la « Battle sheet » jusqu'à ce qu'un Dispel ou la fin du combat les efface.
func _duree_permanente(eff: EffetCapacite) -> bool:
	return eff != null and eff.duree_type == GameConstants.EffectDuration.PERMANENT


## UNE ACTION « ATTAQUER AVEC UNE ARME » PORTE AUTANT DE COUPS QUE L'ATTAQUANT EN A
## (FicheEntite.get_nb_attaques() : la table de sa classe et le niveau, plus ce que les objets y
## ajoutent). Chaque coup est RÉSOLU PUIS RACONTÉ, l'un après l'autre.
##
## ⚠️ C'est le contrat du journal de ce jeu — le log, on clique, l'action se dessine — et c'est
## AUSSI ce qui le fait dire VRAI : la marque de mort d'une ligne (_formater_log_attaque) lit l'état
## de la cible à l'instant où on l'écrit. Or une salve entièrement résolue d'abord fait tomber la
## cible dès le PREMIER log : le second coup, celui qui la tue vraiment, voyait sa mort attribuée au
## premier, et les deux lignes portaient « (mort) ».
##
## `fournir_cibles` est rappelé À CHAQUE COUP, et rend les cibles de CE coup-là : c'est ce qui permet
## à un combattant qui enchaîne d'achever un ennemi et de frapper le suivant du même groupe (voir
## _resoudre_action_joueur), et à une arme multitarget de tomber sur tout le groupe d'un coup (voir
## FicheItem.attaque_le_groupe). La salve s'arrête dès qu'il n'y a plus rien de vivant à frapper.
##
## `attaques_de_base` est la liste des coups dont l'attaquant frappe, dans l'ordre (voir
## FicheCapacite.basic_attack) : elle vient de l'IA, qui a déjà écarté celles qui ne PORTENT pas
## jusqu'à sa cible. Vide — un héros, ou un monstre qui n'en déclare aucune — chaque coup part de
## l'attaque par défaut de la fiche (attaquer_avec_arme : l'arme tenue, sinon ses dégâts naturels).
func executer_et_annoncer_salve(attaquant: FicheEntite, fournir_cibles: Callable,
		attaques_de_base: Array[FicheCapacite] = []) -> void:
	var nb_coups := attaquant.get_nb_attaques()
	# ⭐ LES COUPS DE LA MAIN SECONDAIRE VIENNENT APRÈS LES AUTRES (d20 seulement, voir
	# FicheEntite.get_attaques_de_la_main_secondaire) : un personnage qui tient une arme dans chaque
	# main frappe de la gauche une fois de plus, avec la moitié du modificateur de son arme.
	var nb_secondaires := attaquant.get_attaques_de_la_main_secondaire()
	var total_coups := nb_coups + nb_secondaires
	if total_coups > 1:
		# ⭐ ON DIT D'OÙ VIENNENT LES COUPS : les derniers partent de la main gauche (main secondaire),
		# et le journal les étiquette un par un (voir _formater_log_attaque) — l'annonce le dit
		# d'entrée, pour que « 2 attaques » ne surprenne personne.
		var mention := ""
		if nb_secondaires > 0:
			mention = " (dont %d de la %s)" % [
				nb_secondaires,
				GameConstants.get_nom_slot(GameConstants.SlotType.MAIN_G).to_lower()
			]
		await _log_et_attendre("%s enchaîne %d attaques%s !" % [_nom_colore(attaquant), total_coups, mention])
	for coup in range(total_coups):
		var main_secondaire := coup >= nb_coups
		# Les cibles sont relues ici, donc relues VIVANTES : une arme de groupe ne frappe jamais un
		# cadavre, et un ennemi tombé au coup précédent laisse la place à ceux qui restent.
		# ⭐ CHAQUE COUP PEUT ÊTRE UNE ATTAQUE DIFFÉRENTE : la créature qui déclare des attaques de
		# base les prend à tour de rôle — le pit fiend mord, griffe puis frappe à la masse — au lieu
		# de répéter trois fois l'attaque par défaut de sa fiche.
		var attaque: FicheCapacite = (
			attaques_de_base[posmod(coup, attaques_de_base.size())]
			if not attaques_de_base.is_empty() and not main_secondaire
			else null
		)
		# ⭐⭐⭐ ET LES CIBLES SONT DEMANDÉES AVEC CE COUP-LÀ (16 déc. 2026) : la règle dépend de l'attaque — la
		# `cible` de la CAPACITÉ (« Thunder halbert » vise le groupe, le classeur le dit) avant celle de l'ARME.
		# ⚠️ On les demandait AVANT de savoir quel coup partait, donc on ne pouvait pas la lire.
		var sur_ce_coup: Array[FicheEntite] = fournir_cibles.call(attaque)
		var cibles := sur_ce_coup.filter(
			func(c: FicheEntite) -> bool: return c != null and c.est_vivant()
		)
		if cibles.is_empty():
			break
		# Une attaque épuisée (recharge tombée) ou impossible à payer à cet instant rend la main à
		# l'attaque par défaut de la fiche : le coup part quand même.
		if attaque != null and attaquant.peut_lancer(attaque):
			# ⭐⭐⭐ TOUTE LA VOLÉE D'UN BLOC (retour de l'auteur, 16 déc. 2026, ses mots) : « lors d'une attaque multiple
			# (thunder halbert par exemple), il faut cliquer pour chaque cible — c'est possible de faire comme les
			# capacités là dessus ? »
			# ⚠️⚠️ LE DÉFAUT ÉTAIT ICI : la capacité était lancée UNE FOIS PAR CIBLE, chacune suivie de son
			# `_log_et_attendre` — donc cinq lignes et cinq clics pour une attaque qui prend cinq ennemis. Or le chemin
			# d'une CAPACITÉ de groupe (celui qu'il trouve bon) passe TOUTES ses cibles d'un seul appel et n'écrit qu'UNE
			# ligne, « attaque avec … sur le groupe ». C'est le même appel, avec la même mise en forme : une volée, une
			# ligne, un clic. Les cibles ont été relues VIVANTES juste au-dessus (voir `cibles`), et la couche qui résout
			# la capacité saute d'elle-même celles qui ne le sont plus.
			var bilans: Array[String] = await executer_capacite(attaquant, attaque, cibles)
			_mettre_a_jour_affichage_monstres()
			_mettre_a_jour_affichage_equipe()
			await _log_et_attendre(_ligne_de_capacite(
				attaquant, attaque, bilans, "attaque avec", _cibles_effectives(attaque, cibles, null, true)
			))
			continue
		# ⭐⭐⭐ TOUTE LA VOLÉE D'UN BLOC, ICI AUSSI (demande de l'auteur, 16 déc. 2026 : « Oui tu peux faire pareil
		# sur les attaques d'arme de groupe »).
		# ⚠️⚠️ LE MÊME DÉFAUT QUE DANS LA BRANCHE DU POUVOIR : chaque cible avait SA ligne ET SON attente de
		# validation — le boomerang d'Alys sur cinq ennemis demandait donc cinq clics. Les coups sont maintenant
		# TOUS portés d'abord, leurs lignes écrites ensemble (un seul `_log_et_attendre`, donc UN clic), et les
		# annonces de chaque coup viennent ensuite.
		# ⭐ ON GARDE UNE LIGNE PAR CIBLE, et non une phrase qui les résumerait : un coup d'arme a SON jet et SES
		# dégâts, et c'est ce que le joueur doit lire — c'est le CLIC que l'on regroupe, pas le détail.
		var lignes: PackedStringArray = PackedStringArray()
		var coups: Array[Dictionary] = []
		for cible in cibles:
			var resultat := executer_attaque_arme(attaquant, cible, main_secondaire)
			# L'ÉCRAN AVANT LE TEXTE : les PV, les sprites et le chiffre flottant du coup qu'on va lire.
			_mettre_a_jour_affichage_monstres()
			_mettre_a_jour_affichage_equipe()
			lignes.append(_formater_log_attaque(attaquant, cible, resultat, main_secondaire))
			coups.append({ "cible": cible, "resultat": resultat })
		await _log_et_attendre("\n".join(lignes))
		for tir in coups:
			var cible: FicheEntite = tir["cible"]
			var resultat: ResultatAttaque = tir["resultat"]
			await _annoncer_statut_d_attaque(attaquant, cible, resultat)
			await _declencher_pouvoirs_sur_touche(attaquant, cible, resultat)
			# ⭐ ET LA VICTIME RÉPOND : ses objets réactifs partent sur un coup qui PORTE, même sans dégâts
			# (voir _declencher_ripostes) — mais pas si c'est une riposte qui vient de la frapper.
			await _annoncer_les_ripostes(cible, attaquant, false)


## ⭐ LES POUVOIRS QUE L'ARME DÉCLENCHE QUAND ELLE TOUCHE : le classeur les écrit dans sa colonne
## « OnHit » et les lance dès que le coup porte (« If Success And Not isEmpty(onhit) Then Call
## ApplyPower(i, j, onhit, True, weapon) »). Ils ne se LANCENT donc pas : ils partent d'eux-mêmes,
## et seulement sur un coup qui touche.
##
## Chacun est résolu comme une capacité ordinaire — son propre jet, ses dégâts, ses états — donc
## exactement une fois : `_on_touche_en_cours` empêche qu'un pouvoir, s'il frappait à son tour avec
## une arme, en rappelle un autre (« pas d'itération infinie »).
func _declencher_pouvoirs_sur_touche(attaquant: FicheEntite, cible: FicheEntite,
		resultat: ResultatAttaque) -> void:
	if _on_touche_en_cours or not resultat.a_touche() or cible == null or not cible.est_vivant():
		return
	var arme: FicheItem = attaquant.get_arme_equipee()
	if arme == null or arme.capacites_sur_touche.is_empty():
		return
	_on_touche_en_cours = true
	for cap in arme.capacites_sur_touche:
		if cap == null or not cible.est_vivant():
			continue
		var bilans: Array[String] = await executer_capacite(attaquant, cap, [cible])
		await _log_et_attendre(_ligne_de_capacite(
			attaquant, cap, bilans, "déclenche", _cibles_effectives(cap, [cible], null, true)
		))
	_on_touche_en_cours = false


## ⭐⭐⭐ LES RIPOSTES D'UN PERSONNAGE ATTEINT (demande de l'auteur, 7 déc. 2026). Le pendant de
## _declencher_pouvoirs_sur_touche, mais dans l'autre sens : ici, ce sont les OBJETS DE LA VICTIME qui
## répondent à celui qui l'a atteinte.
##
##   • `par_capacite = false` : le défenseur vient d'être TOUCHÉ par une ATTAQUE — auteur : « touché veut
##     dire touché même avec 0 dégâts » ;
##   • `par_capacite = true`  : le défenseur vient d'être CIBLÉ par une CAPACITÉ ennemie — auteur : « pour une
##     capacité ciblé serait le bon terme ».
##
## ⭐⭐⭐ TROIS LOIS, toutes de l'auteur :
##   1. LA SOURCE EST LE PERSONNAGE, PAS SON OBJET (« même si c'est depuis un objet c'est lui la source de la
##      riposte ») : c'est donc son niveau, sa caractéristique d'incantation et son DD qui s'appliquent, et
##      le coût se paie sur SES réserves (executer_capacite appelle payer_cout). Il riposte comme s'il
##      lançait le pouvoir lui-même.
##   2. SANS AGRESSEUR, RIEN NE PART (« piège, déjà mort ?? ») : un piège, un effet de terrain ou un cadavre
##      ne ripostent pas — c'est pourquoi agresseur == null rend tout de suite.
##   3. ON NE RIPOSTE QUE SUR UNE ACTION (« pas sur une autre riposte ! ») : `_riposte_en_cours` est le garde.
##
## ⚠️ ON RIPOSTE EN MOURANT : aucun contrôle de vitalité ici, ni sur le défenseur ni sur l'agresseur. C'est
## ce qui permet un objet « à ma mort, je maudis celui qui m'a tué ». L'appelant, lui, prend soin de passer
## la liste des cibles TELLE QU'ELLE ÉTAIT avant la résolution, morts compris.
##
## Rend les phrases à journaliser — vide s'il n'y a rien à dire. C'est l'appelant qui les place : sur la
## même ligne que l'action (une capacité) ou sur la leur (une attaque, voir _annoncer_les_ripostes).
func _declencher_ripostes(defenseur: FicheEntite, agresseur: FicheEntite, par_capacite: bool) -> Array[String]:
	var phrases: Array[String] = []
	if _riposte_en_cours or defenseur == null or agresseur == null:
		return phrases
	if not _sont_ennemis(defenseur, agresseur):
		return phrases
	var capacites: Array[FicheCapacite] = (
		defenseur.get_capacites_quand_cible() if par_capacite else defenseur.get_capacites_quand_touche()
	)
	if capacites.is_empty():
		return phrases
	_riposte_en_cours = true
	for cap in capacites:
		# ⭐ LE RÉGIME EST CELUI DE LA CAPACITÉ (à volonté / par combat / par jour) : peut_lancer l'interroge,
		# payer_cout le consomme — le même verrou que pour un pouvoir qu'on choisit de lancer. Une riposte
		# épuisée ne part pas, et l'objet n'en dit rien : il n'y a rien à dire.
		if not defenseur.peut_lancer(cap):
			continue
		var bilans: Array[String] = await executer_capacite(defenseur, cap, [agresseur])
		_mettre_a_jour_affichage_monstres()
		_mettre_a_jour_affichage_equipe()
		phrases.append(_ligne_de_capacite(defenseur, cap, bilans, "riposte avec", [agresseur]))
	_riposte_en_cours = false
	return phrases


## Annonce les ripostes d'un défenseur, une ligne chacune. C'est la forme du combat ordinaire : là, une
## riposte n'a pas de ligne d'action où se poser, elle a donc la sienne.
func _annoncer_les_ripostes(defenseur: FicheEntite, agresseur: FicheEntite, par_capacite: bool) -> void:
	var phrases: Array[String] = await _declencher_ripostes(defenseur, agresseur, par_capacite)
	for phrase in phrases:
		await _log_et_attendre(phrase)


## Deux combattants sont-ils ENNEMIS ? L'un est de l'équipe des joueurs, l'autre non — c'est la seule
## définition, et elle se comporte bien dans les trois cas : un héros contre un monstre est vrai, deux
## monstres entre eux est faux, deux héros entre eux est faux. Un pouvoir bienveillant d'un allié ne
## déclenche donc jamais la riposte de celui qu'il soigne.
func _sont_ennemis(un: FicheEntite, autre: FicheEntite) -> bool:
	return equipe_joueurs.has(un) != equipe_joueurs.has(autre)


## Applique les PV rendus par une absorption et l'annonce. Ne fait rien s'il n'y en a pas :
## l'immense majorité des coups ne sont absorbés par personne.
func _appliquer_absorption(cible: FicheEntite, soins: int) -> int:
	if cible == null or soins <= 0:
		return 0
	var rendu := cible.rendre_pv(soins)
	if rendu > 0:
		afficher_texte_flottant(cible, "+%d" % rendu, COULEUR_SOIN)
	return rendu


## Applique à la cible l'état que la capacité inflige (voir FicheCapacite.get_etat_pose),
## et renvoie la phrase de journal — vide s'il n'y a rien à faire. Séparé de la boucle de
## résolution pour être vérifiable sans la scène, comme _formater_log_attaque().
func appliquer_statut_de_capacite(cible: FicheEntite, cap: FicheCapacite) -> String:
	if cap == null:
		return ""
	# ⭐ L'ÉTAT EMPORTE CE QUI L'A POSÉ : la durée annoncée par le pouvoir (« for 1 minute »), la
	# sauvegarde qui le refuse — son type, sa difficulté ÉCRITE, rejouée ou non à chaque tour — et la
	# FORCE de ce qu'il fait à chaque tour (« Régénération 1d6 »). C'est ce qui permet à un charme
	# d'une minute et à une paralysie du catalogue de ne pas se conduire pareil, sans que le catalogue
	# ait à le savoir. Voir FicheCapacite.get_source_de_l_etat.
	return appliquer_statut_inflige(cible, cap.get_etat_pose(), cap.nom, cap.get_source_de_l_etat(),
		cap.get_niveau_de_l_etat())


## Applique l'état que l'attaque de l'attaquant inflige quand le coup a porté : celui de son
## ARME (une épée empoisonnée, les crocs venimeux d'une araignée), ou à défaut celui de sa
## fiche pour une attaque naturelle (le venin d'un rat malade). Renvoie la phrase de journal.
##
## La source de l'état est donc une DONNÉE de la fiche, et il n'y a rien à coder pour une
## nouvelle arme ou un nouveau monstre — c'est le pendant de appliquer_statut_de_capacite().
func appliquer_statut_d_attaque(attaquant: FicheEntite, cible: FicheEntite, resultat: ResultatAttaque) -> String:
	# ⭐⭐⭐ LA RÈGLE A DÉMÉNAGÉ DANS LA COUCHE PARTAGÉE (Engine/combat/actions_de_combat.gd) : elle sert désormais
	# l'écran de combat d'origine ET le plateau. Cette fonction reste pour ses appelants et ne fait que transmettre.
	return ActionsDeCombat.appliquer_l_etat_de_l_attaque(attaquant, cible, resultat)


## ⭐ CE QUE L'ARME ANNONCE DE L'ÉTAT QU'ELLE INFLIGE : sa formule (la quantité), son élément et sa
## durée. C'est ce qui rend une « morsure glaciale 1d6 froid » possible sans une ligne de code — la
## fiche de l'état n'a plus à connaître ses clientes.
##
## ⚠️ Rien n'est construit quand l'arme annonce un effet INSTANTANÉ (le défaut) : son `effet_value`
## est alors la force de son COUP, et une dague empoisonnée doit garder le poison de son catalogue.
## C'est `duration_type` qui tranche, et c'est exactement ce qu'il veut dire : un effet instantané
## ne laisse rien derrière lui.
## ⭐⭐⭐ LA RÈGLE A DÉMÉNAGÉ DANS LA COUCHE PARTAGÉE (Engine/combat/actions_de_combat.gd) : elle sert désormais
## l'écran de combat d'origine ET le plateau. Ces fonctions restent pour leurs appelants — et parce que leurs
## noms disent ce qu'elles font — mais elles ne font plus que transmettre.
func effet_de_l_etat_de_l_arme(arme: FicheItem) -> EffetCapacite:
	return ActionsDeCombat.effet_de_l_etat_de_l_arme(arme)


## Idem pour l'ATTAQUE NATURELLE d'une fiche — le venin d'un rat, la morsure glaciale d'un loup.
func effet_de_l_etat_naturel(attaquant: FicheEntite) -> EffetCapacite:
	return ActionsDeCombat.effet_de_l_etat_naturel(attaquant)


## Le cœur commun aux deux : pose l'état d'un catalogue sur une cible vivante. Renvoie la phrase de journal,
## vide s'il n'y a rien à faire.
func appliquer_statut_inflige(cible: FicheEntite, statut_inflige: String, nom_source: String,
		source: EffetCapacite = null, niveau: int = 0) -> String:
	return ActionsDeCombat.appliquer_un_etat(cible, statut_inflige, nom_source, source, niveau)


## Met en scène l'état infligé par une arme : le mot flottant puis la ligne de journal.
## Rien à faire dans l'immense majorité des cas (les armes ordinaires n'en infligent aucun).
func _annoncer_statut_d_attaque(attaquant: FicheEntite, cible: FicheEntite, resultat: ResultatAttaque) -> void:
	var phrase := appliquer_statut_d_attaque(attaquant, cible, resultat)
	if phrase.is_empty():
		return
	var arme := attaquant.get_arme_equipee()
	var statut := arme.statut_inflige if arme != null else attaquant.statut_inflige
	# ⭐⭐⭐⭐⭐ LE SIGLE NE SE MONTRE QUE SI L'ÉTAT EST LÀ (5 janv. 2027 — défaut signalé par l'auteur : des états
	# sont affichés alors qu'ils n'ont pas été infligés, « MOR » entre autres). ⚠️⚠️ UNE PHRASE N'EST PAS UNE POSE :
	# `appliquer_un_etat` rend aussi la phrase d'un REFUS — « Ragnar : insensible à Mort », « … résiste à Poison »
	# (voir FicheEntite.appliquer_statut) —, et une phrase, elle, n'est jamais vide. L'écran MESURE donc, au lieu de
	# conclure de la phrase : la cible porte-t-elle cet état maintenant ? Non ⇒ rien à montrer, et la phrase de
	# refus part seule au journal.
	if cible.a_le_statut(statut):
		afficher_texte_flottant(cible, Statuts.get_sigle(statut), COULEUR_DEBUFF)
	await _log_et_attendre("  " + phrase)


## CE QUI ATTAQUE (« Attaque +8 », « (2 mains) »…) est fourni par le système de règles :
## voir ReglesD20.texte_attaque() et ReglesD100.texte_attaque().


## Met en forme le message de log d'une attaque à partir du résultat renvoyé par
## executer_attaque_arme() (un ResultatAttaque : jet, attaque, défense, dégâts, issue).
## La chaîne renvoyée contient du BBCode (le bilan de l'attaque est coloré) : elle
## est destinée au RichTextLabel du journal de combat.
##
## ⭐ `main_secondaire` dit que le coup part de la MAIN GAUCHE (voir
## FicheEntite.get_attaques_de_la_main_secondaire) : deux coups qui ne diffèrent que par les dégâts
## seraient sinon indiscernables dans le journal, et le lecteur ne saurait pas pourquoi son
## personnage frappe deux fois. Le nom du porteur porte alors l'emplacement (NOMS_SLOTS).
##
## La ligne suit le SYSTÈME, jusqu'aux mots : « Jet 16 | Attaque +8 | CA 14 | 7 dégâts » en d20,
## « Jet 43 | Att 42 | Déf 30 | 8 dégâts » en d100. Les deux étiquettes viennent de GameConstants
## (get_nom_attaque et get_nom_defense) : le journal parle la langue de la fiche.
## ⭐⭐⭐⭐⭐ ET DEPUIS LE 5 JANV. 2027 ELLES SUIVENT LA STATISTIQUE JOUÉE quand les règles la lui donnent
## (`ResultatAttaque.stat_attaque` / `stat_defense`) : une attaque de personnage touche sur la Dextérité contre
## l'Agilité, et la ligne le dit — « Jet 43 | Dextérité 42 | Agilité 30 | 8 dégâts ». Voir
## GameConstants.get_nom_de_la_stat_de_touche, la seule porte de ce mot.
func _formater_log_attaque(attaquant: FicheEntite, defenseur: FicheEntite, resultat: ResultatAttaque,
		main_secondaire: bool = false) -> String:
	# ⭐⭐⭐ LA MISE EN SCÈNE VIT DANS `JournalDeCombat` (voir Engine/combat/journal_de_combat.gd), PARTAGÉE
	# AVEC L'ÉCRAN TACTIQUE : c'est ce qui garantit que les deux journaux disent la même chose et qu'une
	# correction n'est à faire qu'une fois. Ici, on ne fait plus que lui passer ce qu'il ne peut pas savoir :
	# les NOMS, déjà colorés par cet écran, et l'ÉTAT de la cible.
	#
	# ⚠️ La ligne produite est IDENTIQUE à celle d'avant, au mot près : ce déplacement ne change rien pour
	# l'écran classique, il prépare seulement l'autre.
	var nom_slot := GameConstants.get_nom_slot(GameConstants.SlotType.MAIN_G) if main_secondaire else ""
	var params_du_classeur: ParametresD100 = null
	if regles is ReglesD100:
		params_du_classeur = (regles as ReglesD100).parametres_de(null)
	return JournalDeCombat.ligne_attaque(
		_nom_colore(attaquant),
		_nom_colore(defenseur),
		resultat,
		regles.texte_attaque(attaquant),
		defenseur != null and defenseur.est_vivant(),
		main_secondaire,
		nom_slot,
		# ⭐⭐⭐ LE COUP PORTE AUSSI LE DÉTAIL DE SES DÉGÂTS QUAND LE COMBAT EST CELUI DU CLASSEUR (16 déc. 2026,
		# retour de l'auteur : « Sur une attaque je n'ai pas le détail des dégâts (juste 91) »). ⚠️ Les valeurs par
		# défaut du classeur, parce qu'une attaque d'arme n'a pas de pouvoir à elle : sa formule EST celle du
		# classeur (voir ReglesD100.valeurs_degats). ⚠️ `null` en d20 — et là, la ligne ne bouge pas d'un mot.
		params_du_classeur
	)

## UNE CAPACITÉ LANCÉE SUR SES CIBLES, ET L'ÉCRAN QUI EN FAIT LE RÉCIT.
##
## ⭐⭐⭐ LA RÉSOLUTION VIT DANS LA COUCHE PARTAGÉE (voir ActionsDeCombat.lancer_une_capacite), UNE SEULE FOIS
## POUR LES DEUX ÉCRANS : le coût payé — et qui le paie, l'objet servi faisant exception, voir
## FicheEntite.payer_cout —, les résistances, le second jet du classeur, la branche du pouvoir, la frappe, les
## jets de touche, les effets et l'état. Demande de l'auteur : « les pouvoirs doivent exercer leurs effets comme
## c'était défini dans le combat original ; la seule chose que le mode de combat change, ce sont les cibles ».
## Cette fonction n'est donc plus qu'un APPEL à la couche, suivi d'un RÉCIT — cible par cible, dans l'ordre.
##
## ⚠️ `_resultat` (un coup DÉJÀ résolu qu'un appelant pourrait fournir) n'est PLUS LU : c'est la couche qui
## décide de la branche d'un pouvoir. Il reste dans la signature parce que les appelants le passent en position.
##
## ⚠️ `effets_imbriques` est le garde-fou anti-boucle : un effet ne déclenche JAMAIS de nouvel effet, donc une
## capacité appelée depuis un effet ne produit rien du tout.
##
## RENVOIE CE QUI S'EST RÉELLEMENT PASSÉ, une phrase par chose qui est arrivée : « 35 dégâts de feu », « +2
## Dextérité », « +8 PV ». C'est le journal qui les rassemble (voir _ligne_de_capacite) — et une capacité
## résistée, ratée ou qui ne fait rien rend une liste VIDE : le journal ne doit jamais inventer un chiffre.
func executer_capacite(lanceur: FicheEntite, cap: FicheCapacite, cibles_directes: Array, groupe_cible: GroupeEnnemis = null, _resultat: ResultatAttaque = null, effets_imbriques: bool = false, niveau_slot: int = 0, objet_servi: FicheItem = null) -> Array[String]:
	if effets_imbriques:
		return [] as Array[String]

	# Construction de la liste finale des cibles — ⭐ UNE SEULE DÉFINITION, et le journal la RELIT (voir
	# JournalDeCombat.sur_qui) : il ne se refait pas une idée de qui le pouvoir a pris.
	var cibles := _cibles_effectives(cap, cibles_directes, groupe_cible)

	# ⭐ L'ANIMATION DE LA CAPACITÉ (voir FicheCapacite.effet_visuel), cible par cible ET AVANT LA RÉSOLUTION :
	# c'est ce qu'on voit du sort lui-même — les flammes d'une boule de feu — donc une cible qui résiste ou un
	# coup qui rate la méritent aussi : le sort a bel et bien été lancé sur elle. Sans scène liée, rien ne se
	# passe du tout.
	for cible in cibles:
		if cible.est_vivant():
			jouer_effet_visuel(cible, cap)

	# ⭐⭐⭐ UN SEUL APPEL : la couche paie le coût, écoute les résistances, lance les jets, applique les effets et
	# pose l'état — et elle rend ce qui s'est RÉELLEMENT passé, cible par cible, pour que l'écran le raconte.
	# ⚠️ `equipe_joueurs` (la liste des héros de CET écran) part avec l'appel : c'est elle qui fait nommer chaque
	# cible comme il faut (« Le yéti », « La blessée »), voir ActionsDeCombat.lancer_une_capacite.
	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, lanceur, cap, cibles, niveau_slot, objet_servi, equipe_joueurs
	)
	# ⚠️ RIEN N'EST PARTI (le coût n'a pas pu être payé, ou aucun emplacement ne pouvait prendre le sort) : le
	# lanceur est inchangé et le journal reste muet — exactement ce que faisait l'ancien `payer_cout` d'ici.
	if not bool(rapport["valide"]):
		return [] as Array[String]

	# ⭐ CE QUI SE PASSE, pour le journal : chaque coup, chaque soin, chaque renfort y laisse sa phrase et la
	# cible qu'il a touchée. Le journal les met en forme à la fin (le nom de la cible ne s'ajoute que s'il y en a
	# plusieurs : voir _formater_bilans_de_capacite).
	var bilans: Array[Dictionary] = []

	# ⭐⭐⭐ ET MAINTENANT LE RÉCIT, cible par cible et DANS L'ORDRE : on REJOUE ce que la couche a fait, avec les
	# mots de cet écran-là — ses mots flottants, ses phrases, ses awaits. La résolution a déménagé, le journal
	# reste identique, mot pour mot. C'est l'ORDRE DE LECTURE voulu : on résout d'abord, puis on raconte.
	for entree in (rapport["par_cible"] as Array):
		var detail: Dictionary = entree
		var cible: FicheEntite = detail["cible"]

		# ⭐⭐⭐ LE JET NE FAIT PLUS UNE LIGNE À PART (16 déc. 2026, demande de l'auteur : « les détails de l'attaque
		# entre parenthèses après celle-ci, sans une ligne XXXX attaque en plus »). ⚠️⚠️ L'écran l'écrivait ici, tout
		# seul, AVANT la ligne du pouvoir — et le joueur lisait donc deux fois le même coup (« Jet 40 | Att 129 |
		# Déf 0 | 203 dégâts », puis « … → 203 dégâts de lumière »). ⭐ Il rejoint maintenant LA PARENTHÈSE de la
		# ligne du pouvoir, fusionné avec la phrase de son coup (voir JournalDeCombat.detail_du_coup_de_pouvoir) —
		# un seul endroit pour les deux écrans.
		# ⚠️ `a_partir_d_ici` sert au mot « toucher auto » : on ne le dit que si le pouvoir a réellement fait quelque
		# chose à CETTE cible (voir la fin de la boucle).
		var a_partir_d_ici := bilans.size()

		# LA RÉSISTANCE, AVANT TOUT LE RESTE et cible par cible : une cible qui résiste n'est jamais atteinte, et
		# les autres cibles de la capacité ne sont pas concernées. La couche l'a jugée (RM puis SR) et l'a dit.
		if bool(detail["resiste"]):
			afficher_texte_flottant(cible, "Résisté !", COULEUR_MISS)
			await _log_et_attendre("%s résiste à %s." % [_nom_colore(cible), _capacite_coloree(cap)])
			continue

		# LE COUP, quand il y en a un : la couche a mesuré ce qu'il a fait, et l'écran le met en mots avec le MÊME
		# texte que l'ancienne boucle (voir _phrase_du_coup). `resultat` est le jet de touche rendu par la couche,
		# et son ÉLÉMENT suit le système : l'élément effectif du classeur (d100), ou le magique (d20).
		var resultat_du_coup: ResultatAttaque = detail["resultat"]
		if resultat_du_coup != null:
			# ⭐⭐⭐ L'ÉLÉMENT EST LU DANS LE RAPPORT, PLUS TIRÉ ICI : `element_effectif` CONSOMME UN DÉ quand le
			# pouvoir porte l'élément de l'arme (voir ReglesD100.element_effectif), et ce dé doit tomber DANS LA
			# COUCHE, juste après la frappe du classeur — à la place exacte de l'écran d'origine (voir
			# ActionsDeCombat.lancer_une_capacite). Le tirer ici, APRÈS toute la résolution, décalerait la suite
			# des tirages d'un pouvoir multi-cible. Un pouvoir d20, lui, garde le magique : la couche le met
			# d'office dans `detail["element"]`, comme l'écran d'origine le passait lui-même.
			var element: GameConstants.TypeDegats = detail["element"]
			# ⭐⭐⭐ LE JET ET LES DÉGÂTS SONT UN SEUL BILAN, dans la forme exacte que l'auteur a écrite :
			# « Jet 40 | Att 129 (seuil 0) | Déf 0 | 203 dégâts de lumière ». ⚠️ C'est le JOURNAL qui les rejoint
			# (voir detail_du_coup_de_pouvoir), donc le plateau écrit mot pour mot la même chose — et l'élément des
			# dégâts (« de lumière ») ne peut pas se perdre en chemin.
			_noter_bilan(bilans, cible, JournalDeCombat.detail_du_coup_de_pouvoir(
				resultat_du_coup,
				str(cap.parametres_d100.seuil_touche) if cap.parametres_d100 != null else "",
				regles.texte_attaque(lanceur),
				element,
				# ⭐⭐⭐ LES COLONNES DU CLASSEUR, POUR LA FORME d100 SEULEMENT (16 déc. 2026) : `null` pour un pouvoir
				# du d20 (le champ n'existe que pour le classeur, voir FicheCapacite.parametres_d100), et le journal
				# écrit alors EXACTEMENT la ligne d'avant, au mot près. C'est ce que l'auteur a demandé : « pour le
				# d20 … pour l'instant tu n'y touches pas ».
				cap.parametres_d100,
				# ⚠️ ET LES DÉGÂTS NE SE DISENT QU'UNE FOIS (17 déc. 2026) : quand la couche a déjà écrit
				# « Guerrier2 subit 23 dégâts (1d24+4) » — le chiffre qui tombe vraiment —, la parenthèse ne
				# reprend pas le sien (voir JournalDeCombat.la_couche_dit_les_degats).
				not JournalDeCombat.la_couche_dit_les_degats(detail, cible)
			))

		# ⭐⭐⭐ L'EFFET SECONDAIRE, JUSTE APRÈS LE COUP, ET AVEC LES MÊMES MOTS QUE LE PLATEAU (16 déc. 2026,
		# dernière clause de la demande de l'auteur : « et si effet secondaire : jet vs seuil comme pour l'attaque
		# avec les détails »). ⚠️ C'est la COUCHE qui a lancé ce dé, une fois (voir ActionsDeCombat), et le rapport le
		# porte : l'écran ne relance RIEN — un second tirage donnerait à la cible une seconde chance de résister.
		var secondaire: Dictionary = detail.get("effet_secondaire", {})
		if not secondaire.is_empty():
			_noter_bilan(bilans, cible, JournalDeCombat.detail_de_l_effet_secondaire(secondaire))

		# LES EFFETS, un par un : leurs phrases viennent des LIGNES que le module a mesurées (champ `lignes`), et
		# leurs mots flottants se déduisent du TYPE de l'effet ou des chiffres qu'il a mesurés.
		# ⭐ `etat_montre` retient qu'un ÉTAT a déjà reçu son sigle sur cette cible : il empêche la ligne « résiste »
		# de la couche de capacités (plus bas) de contredire un effet qui, lui, a bien posé le sien.
		var etat_montre := false
		for ligne in (detail["lignes"] as Array):
			var concernee: FicheEntite = ligne["cible"]
			if concernee == null:
				continue
			# LE JOURNAL : les phrases du module, qui nomment leur cible par sa COULEUR (« La blessée », « Le
			# yéti »). L'écran ajoute ensuite l'IDENTITÉ quand plusieurs cibles prennent — les deux noms sont
			# voulus, voir _formater_bilans_de_capacite.
			for phrase in (ligne["phrases"] as Array):
				_noter_bilan(bilans, concernee, str(phrase).strip_edges())
			# ⭐ LES MOTS FLOTTANTS DES RENFORTS, MALÉDICTIONS ET DÉLIVRANCES : ils ne se déduisent d'AUCUN
			# chiffre, ils viennent du type de l'effet — exactement comme avant.
			var effet_du_rendu: EffetCapacite = ligne["effet"]
			if effet_du_rendu != null:
				match effet_du_rendu.type:
					GameConstants.Effect.BOOST:
						afficher_texte_flottant(concernee, "+%s" % cap.nom, COULEUR_BUFF)
					GameConstants.Effect.CURSE:
						afficher_texte_flottant(concernee, "-%s" % cap.nom, COULEUR_DEBUFF)
					GameConstants.Effect.DISPEL:
						afficher_texte_flottant(concernee, "Dissipé", COULEUR_BUFF)
					_:
						pass
			# ⭐⭐⭐⭐⭐ UN SIGLE PAR ÉTAT RÉELLEMENT POSÉ (5 janv. 2027) : c'est la règle de l'auteur — « un coup en
			# porte autant qu'il veut, un par effet » — et le module la dit mieux que personne : chaque LIGNE est un
			# effet, avec son verdict.
			# ⚠️⚠️ ET ELLE SE LIT SUR CE QUI A ÉTÉ POSÉ, JAMAIS SUR CE QUE L'EFFET DÉCLARE : `etats_poses` est la
			# mesure du module (voir ResultatEffets.ajouter, qui compare ses deux photographies). Avant, l'écran
			# relisait `les_etats_infliges()` dès que la ligne n'avait pas résisté — or une cible INSENSIBLE à
			# l'état, déjà porteuse ou morte n'en reçoit aucun sans que `resiste` change : c'est ce qui affichait
			# un sigle pour rien (« MOR » sur certains coups, retour de l'auteur).
			# ⚠️ La clé se lit avec son défaut (liste vide) : une ligne montée à la main n'en porte pas, et « je ne
			# dis rien » vaut « aucun état posé ». L'ÉCRAN LIT, IL NE REPOSE PAS : la phrase de l'état est écrite
			# par la couche, et elle suit son cours.
			for etat_pose in (ligne.get("etats_poses", PackedStringArray()) as PackedStringArray):
				afficher_texte_flottant(concernee, Statuts.get_sigle(str(etat_pose)), COULEUR_DEBUFF)
				etat_montre = true
			# ⭐ ET LES AUTRES, DÉDUITS DES CHIFFRES QUE LE MODULE A MESURÉS : c'est ce qu'un écran doit faire —
			# lire ce qui s'est passé, et le montrer à sa façon.
			var degats_mesures := int(ligne["degats"])
			var soins_mesures := int(ligne["soins"])
			var emprunt_mesure := int(ligne["temporaires"])
			var perdu_mesure := int(ligne["perdu"])
			if degats_mesures > 0:
				afficher_texte_flottant(concernee, "-%d" % degats_mesures, COULEUR_DEGATS)
			if soins_mesures > 0:
				afficher_texte_flottant(concernee, "+%d" % soins_mesures, COULEUR_SOIN)
			if emprunt_mesure > 0:
				afficher_texte_flottant(concernee, "+%d temp." % emprunt_mesure, COULEUR_BUFF)
			if perdu_mesure > 0:
				afficher_texte_flottant(concernee, "-%d %s" % [perdu_mesure, ligne["reserve"]], COULEUR_DEGATS)
			if bool(ligne["mort"]):
				afficher_texte_flottant(concernee, "Mort !", COULEUR_DEGATS)

		# 4. L'ÉTAT QUE LA CAPACITÉ INFLIGE (une morsure d'araignée empoisonne), posé par la COUCHE, jamais sur un
		#    mort, et pas s'il a été refusé. ⚠️ L'ÉCRAN NE LE REPOSE PAS — il en dirait la phrase DEUX FOIS : il
		#    RELIT la phrase que la couche a laissée, ou constate son refus (« X résiste à l'état de Y »).
		# ⭐⭐⭐ L'ÉCRAN LIT, IL NE DEVINE PLUS : `detail["etat_pose"]` est le FAIT que la couche a calculé LÀ OÙ LA
		#    DÉCISION SE PREND (voir ActionsDeCombat.lancer_une_capacite, le pas 4) — « l'état a-t-il vraiment été
		#    appliqué ? ». Quand il est vrai, la phrase de l'état est la DERNIÈRE que la couche a écrite : on la
		#    relit. Sinon, l'état a été REFUSÉ — par la sauvegarde qui le juge, ou par le second jet du classeur
		#    qui a échoué — et c'est ce que la phrase « résiste » dit. Plus aucun comptage de phrases.
		if bool(detail["etat_pose"]) and not etat_montre:
			var phrases_du_module: Array = detail["phrases"]
			afficher_texte_flottant(cible, Statuts.get_sigle(cap.get_etat_pose()), COULEUR_DEBUFF)
			# ⭐⭐⭐ LA PHRASE DE L'ÉTAT ENTRE DANS LA LIGNE, APRÈS LE JET (16 déc. 2026, retour de l'auteur :
			# « sur une attaque qui inflige un statut le log retourne le statut avant même les jets de l'attaque
			# du coup ça porte à confusion »). Elle était ÉCRITE ICI, tout de suite — donc AVANT la ligne que
			# l'appelant compose avec les bilans et qui porte le jet, les dégâts et la touche. Le lecteur
			# apprenait « paralysie », « Constitution tombée à zéro », « succombe » avant de savoir ce qui avait
			# frappé, et si ça avait seulement touché.
			#
			# ⚠️⚠️ ON FAIT COMME LE PLATEAU, mot pour mot : voir JournalDeCombat.bilans_du_rapport, son pas
			# « L'ÉTAT ENFIN » — la phrase est notée en BILAN, donc à sa place dans la ligne, après le coup.
			# Les deux journaux doivent dire les mêmes choses dans le même ordre ; celui-ci était le seul à
			# annoncer l'état à part.
			_noter_bilan(bilans, cible, str(phrases_du_module[phrases_du_module.size() - 1]).strip_edges())
		elif cible.est_vivant() and not etat_montre and not cap.get_etat_pose().is_empty():
			_noter_bilan(bilans, cible, "%s résiste à l'état de %s." % [
				_nom_colore(cible), _capacite_coloree(cap)
			])

		# ⭐⭐⭐ « TOUCHER AUTO » — la forme demandée par l'auteur : un pouvoir qui soigne, renforce, dissipe ou endort
		# SANS tirer un seul dé a quand même touché sa cible, et le dit à la place qu'occuperait le jet.
		# ⚠️ SEULEMENT s'il lui a fait quelque chose : un pouvoir qui ne produit rien garde sa seule ligne, sans
		# parenthèse vide (même règle que JournalDeCombat.bilans_du_rapport, pour le plateau).
		if resultat_du_coup == null and bilans.size() > a_partir_d_ici:
			bilans.insert(a_partir_d_ici, { "cible": cible, "texte": JournalDeCombat.MOT_DU_TOUCHER_AUTO })

		await get_tree().create_timer(0.25).timeout

	# ⭐⭐⭐ LES RIPOSTES DE CEUX QUE LA CAPACITÉ A CIBLÉS : leurs objets réactifs répondent (voir
	# FicheItem.capacites_quand_cible et _declencher_ripostes). Elles s'ajoutent aux bilans, donc à LA MÊME
	# ligne que l'action : on ne fait pas cliquer le joueur pour lire une riposte.
	# ⚠️ `cibles` est la liste construite AVANT la résolution (voir plus haut) : elle contient donc encore
	# ceux que la capacité vient de TUER — et c'est voulu, on riposte en mourant.
	var ripostes: Array[String] = []
	for cible in cibles:
		var lignes: Array[String] = await _declencher_ripostes(cible, lanceur, true)
		ripostes.append_array(lignes)

	# ⭐ ET CE QUE LA FICHE A À DIRE : un pouvoir d'objet qui se brise à cet usage a laissé sa phrase
	# dans la file de la fiche (voir FicheEntite.messages_a_annoncer). Elle rejoint les bilans, donc
	# la MÊME ligne de journal que l'action — le joueur ne doit pas croire à un bug.
	# ⭐⭐⭐ LES INVOCATIONS SE RÉSOLVENT ICI (21 déc. 2026, correctif : l'auteur a vu qu'« en classique il ne se passe
	# rien »). La porte de naissance est celle de CET écran, et cet appel est le passage OBLIGÉ de tout lancement :
	# le joueur (voir le cas « CAPACITE » de la manche) comme un patron ou un monstre (`lancer_et_annoncer`).
	# ⚠️⚠️ ELLE VIVAIT DANS `lancer_et_annoncer` — le chemin des MONSTRES : le sort d'un HÉROS traversait
	# `executer_capacite` sans jamais atteindre la porte, et rien ne se passait. Ici, il n'y a plus qu'une route.
	# ⚠️ ET APRÈS LES EFFETS : un pouvoir qui invoque ET fait autre chose fait les deux, dans cet ordre.
	var phrases: Array[String] = _formater_bilans_de_capacite(bilans)
	phrases.append_array(_resoudre_les_invocations(lanceur, cap))
	phrases.append_array(lanceur.vider_messages())
	phrases.append_array(ripostes)
	return phrases


## ==============================================================================
## LE BILAN D'UNE CAPACITÉ : ce que le journal en dit
## ==============================================================================
##
## Les chiffres viennent tous des RÈGLES ou de la fiche : rien n'est recalculé ici. Ces fonctions
## ne font que METTRE EN MOTS — et elles sont pures, donc vérifiables sans monter de combat (voir
## Tests/test_regles_combat.gd).

## Note une phrase pour une CIBLE : le journal les rassemble ensuite (voir _ligne_de_capacite).
## Rien n'est noté pour un texte vide — un effet qui n'a rien produit n'apprend rien au joueur.
func _noter_bilan(bilans: Array[Dictionary], cible: FicheEntite, texte: String) -> void:
	if texte.is_empty():
		return
	bilans.append({ "cible": cible, "texte": texte })


## LA LIGNE DU JOURNAL d'une capacité : « Alys utilise Foi sur Guerrier1 !  →  35 dégâts de feu ». Le VERBE
## est le seul mot qui change selon qui agit — un héros UTILISE, un monstre LANCE — et une capacité
## qui n'a rien produit garde sa seule ligne : on ne fait pas cliquer le joueur pour lire un vide.
## ⭐ `cibles` NOMME LA VICTIME (voir JournalDeCombat.sur_qui) : c'est ce qui manquait — « le kobold lance Coup de
## gourdin ! » ne disait pas sur QUI, et le joueur ne pouvait pas relire qui avait pris le coup. C'est là aussi que
## se lisent « sur le groupe » et « sur lui-même ».
##
## ⭐⭐⭐ LA MISE EN SCÈNE VIT DANS `JournalDeCombat` (voir Engine/combat/journal_de_combat.gd), PARTAGÉE AVEC
## L'ÉCRAN TACTIQUE : le plateau écrivait ses propres phrases de pouvoir (« Aarakocra A lance « Talon » sur Héros B »),
## donc les deux écrans disaient la même chose de deux façons. Ici, on ne fait plus que lui passer ce qu'il ne peut
## pas savoir : les noms, déjà colorés par cet écran (voir _nom_colore), et les cibles, qui nomment la victime.
func _ligne_de_capacite(acteur: FicheEntite, cap: FicheCapacite, bilans: Array[String], verbe: String,
		cibles: Array[FicheEntite] = [] as Array[FicheEntite]) -> String:
	return JournalDeCombat.ligne_de_capacite(acteur, cap, bilans, verbe, cibles, _nom_colore)


## LES CIBLES QU'UNE CAPACITÉ PREND VRAIMENT : celles qu'on lui donne (les vivantes), ou tout le groupe
## visé quand elle prend un groupe. ⭐ ELLE SERT DEUX FOIS — au calcul (`executer_capacite`) et au journal
## (`JournalDeCombat.sur_qui`) — et c'est voulu : le journal ne se refait pas une idée de qui a été pris, il relit la
## MÊME liste. Une seconde définition pourrait dire « sur le groupe » d'un pouvoir qui n'a touché qu'un
## monstre, ou l'inverse.
func _cibles_effectives(cap: FicheCapacite, cibles_directes: Array,
		groupe_cible: GroupeEnnemis, garder_les_morts: bool = false) -> Array[FicheEntite]:
	# ⭐⭐ `garder_les_morts` SERT AU JOURNAL, JAMAIS AU CALCUL. Une attaque doit viser des vivants —
	# c'est le défaut — mais une LIGNE DE JOURNAL doit nommer celui qu'elle vient de TUER : sans cela,
	# le dernier coup, celui qui compte le plus, ne disait pas sur qui il était tombé (« Giant Rat B
	# attaque avec Bite ! », sans « sur Thief1 »). Les deux questions se posent ici, avec ce drapeau,
	# pour qu'il n'existe qu'UNE définition de « qui cette capacité prend ».
	var cibles: Array[FicheEntite] = []
	if groupe_cible != null and not groupe_cible.est_elimine():
		var brut: Array[FicheEntite] = []
		if cap.cible == GameConstants.Target.ENEMY_GROUP:
			brut.append_array(groupe_cible.membres if garder_les_morts else groupe_cible.get_vivants())
		elif cap.targettype != GameConstants.TypeEntite.ALL:
			# ⭐⭐⭐ UN GROUPE PEUT MÊLER LES TYPES (12 janv. 2027) : quand le pouvoir vise un type précis, sa cible
			# unique est le premier vivant DE CE TYPE, et non le premier vivant qui n'est pas concerné.
			for membre in groupe_cible.membres:
				if membre != null and membre.est_vivant() and cap.accepte_l_entite(membre):
					brut.append(membre)
					break
		else:
			var premier: FicheEntite = groupe_cible.get_premier_vivant()
			if premier != null:
				brut.append(premier)
		for candidat in brut:
			if candidat != null and cap.accepte_l_entite(candidat):
				cibles.append(candidat)
	else:
		for candidat in cibles_directes:
			var entite: FicheEntite = candidat
			if entite != null and (garder_les_morts or entite.est_vivant()) \
					and cap.accepte_l_entite(entite):
				cibles.append(entite)
	return cibles


## Les phrases du bilan, prêtes pour le journal.
##
## ⭐⭐⭐ ELLE VIT DANS `JournalDeCombat.bilans_de_capacite` — le plateau tactique écrit la même ligne, donc les
## mêmes bilans, et deux noms de cible n'y sont pas dits de deux façons. La règle de l'identité ajoutée quand il y a
## plusieurs cibles est expliquée là-bas, avec celles du monde qui nomme :
## voir Engine/combat/journal_de_combat.gd, `bilans_de_capacite`.
func _formater_bilans_de_capacite(bilans: Array[Dictionary]) -> Array[String]:
	return JournalDeCombat.bilans_de_capacite(bilans)


## LE BILAN D'UN COUP DE POUVOIR : « 35 dégâts de feu », « CRITIQUE : 52 dégâts de feu », « raté »,
## « absorbe 12 ». Le chiffre est celui que les règles ont décidé, jamais un calcul refait ici.
func _phrase_du_coup(resultat: ResultatAttaque, element: GameConstants.TypeDegats) -> String:
	# ⭐⭐⭐ LES MOTS D'UN COUP ONT DÉMÉNAGÉ DANS LE MODULE PARTAGÉ (16 déc. 2026, demande de l'auteur : « pareil sur
	# les capacités j'aimerais avoir des détails dans le journal (on n'a aucun jet, sauvegarde, etc...) »). Le
	# plateau tactique raconte la MÊME résolution que cet écran, donc il doit dire les mêmes mots — « CRITIQUE »,
	# « 12 dégâts de feu », « raté », « effleuré », « absorbe 4 ». Ces phrases vivaient ici, seules ; elles vivent
	# maintenant dans JournalDeCombat, et les deux écrans les lisent. ⚠️ CET ÉCRAN GARDE SON MOT POUR MOT : la
	# délégation rend exactement ce que la fonction rendait.
	return JournalDeCombat.phrase_du_coup(resultat, element)


## LE MOT DE L'ISSUE quand le coup n'a rien donné : « raté », « effleuré », « échec critique ».
## ⚠️ La règle est dans le module partagé (voir JournalDeCombat.phrase_de_l_issue) ; ici on ne fait que la lire.
func _phrase_issue(resultat: ResultatAttaque) -> String:
	return JournalDeCombat.phrase_de_l_issue(resultat)


## LE BILAN DES DÉGÂTS : « 12 dégâts de feu ». C'est ce que la cible a RÉELLEMENT encaissé — les
## résistances et les réductions sont déjà passées — donc le même chiffre que le mot flottant.
func _phrase_degats(degats: int, type_degats: GameConstants.TypeDegats) -> String:
	# ⚠️ Même déménagement que _phrase_du_coup : la règle des mots vit dans le module partagé.
	return JournalDeCombat.phrase_de_degats(degats, type_degats)


## LE BILAN D'UN SOIN : « +8 PV », « +8 mana ». La réserve visée est nommée par la table du jeu,
## jamais par un mot recopié ici — le d100 l'appelle TP là où le moteur dit mana.
func _phrase_soin(soin: int, cible_stat: GameConstants.EffectTarget) -> String:
	return "+%d %s" % [soin, GameConstants.get_nom_cible_effet(cible_stat)]


## LE BILAN D'UN DRAIN : « 12 mana drainés » (le chiffre est celui qui a été PRIS, pas celui qui
## était visé : une réserve à sec ne se vide pas deux fois).
func _phrase_drain(pris: int, cible_stat: GameConstants.EffectTarget) -> String:
	return "%d %s drainés" % [pris, GameConstants.get_nom_cible_effet(cible_stat)]


## LE BILAN D'UN RENFORT OU D'UNE MALÉDICTION : « Dextérité +2 », « Agilité -3 ». C'est l'effet qui
## nomme sa cible (EffectTarget) et le chiffre vient de sa formule : rien à deviner.
func _phrase_modificateur(cible_stat: GameConstants.EffectTarget, valeur: int) -> String:
	return "%s %s" % [
		GameConstants.get_nom_cible_effet(cible_stat), GameConstants.formater_modificateur(valeur),
	]


## « de feu », « d'acide » : ce qui se colle APRÈS un mot — l'espace compris, et l'élision
## française devant une voyelle, sans quoi on lirait « dégâtsde feu ». Les noms de types du jeu
## sont écrits pour une LISTE (« Feu »), pas pour une phrase.
static func _avec_de(mot: String) -> String:
	# ⚠️ Déménagé aussi : l'élision française sert les deux écrans (voir JournalDeCombat.avec_de).
	return JournalDeCombat.avec_de(mot)


## La mitigation (résistance > 100 % = absorption, sinon absorption explicite puis réduction puis
## résistance) est elle aussi fournie par le système de règles : voir ReglesCombat.mitiger().


## ==============================================================================
## 5. PORTÉES, LIGNES & AFFICHAGE DES MONSTRES
## ==============================================================================

func get_groupes_ciblables(portee_attaquant: int, capacite: FicheCapacite = null) -> Array[GroupeEnnemis]:
	var cibles_valides: Array[GroupeEnnemis] = []
	for groupe in groupes_ennemis:
		if not groupe.est_elimine() and groupe.distance <= portee_attaquant \
				and _groupe_a_une_cible_du_type(groupe, capacite):
			cibles_valides.append(groupe)
	return cibles_valides


## ⭐⭐⭐ CE GROUPE CONTIENT-IL AU MOINS UN VIVANT QUE CE POUVOIR PEUT PRENDRE ? (12 janv. 2027) Le ciblage par type
## d'entité (`FicheCapacite.targettype`) se lit ICI pour les groupes du combat classique : un groupe peut mêler
## plusieurs types, et seul celui qui compte au moins une cible compatible est proposé. Sans capacité, tout passe.
func _groupe_a_une_cible_du_type(groupe: GroupeEnnemis, capacite: FicheCapacite) -> bool:
	if groupe == null:
		return false
	if capacite == null or capacite.targettype == GameConstants.TypeEntite.ALL:
		return true
	for membre in groupe.get_vivants():
		if capacite.accepte_l_entite(membre):
			return true
	return false


## Fait avancer les lignes quand le contact se dégarnit : sous deux groupes au corps à corps, les
## tireurs se rapprochent. Le journal l'annonce, et comme la disposition est recalculée juste après,
## le glissement des emplacements MONTRE l'avancée au lieu de la laisser deviner.
func verifier_avancement_lignes() -> void:
	var avances: Array[String] = []
	var nb_close := 0
	for g in groupes_ennemis:
		if not g.est_elimine() and g.distance == GameConstants.Distance.CLOSE:
			nb_close += 1
			
	# Tant qu'il reste moins de 2 groupes en CLOSE, on fait avancer les groupes de derrière !
	while nb_close < 2:
		var a_avance := false
		for g in groupes_ennemis:
			if not g.est_elimine() and g.distance == GameConstants.Distance.MEDIUM:
				g.distance = GameConstants.Distance.CLOSE
				avances.append(g.nom_groupe)
				nb_close += 1
				a_avance = true
				break
		if not a_avance:
			break
			
	# Si aucun groupe n'est plus en MEDIUM, on rapproche aussi les LONG vers MEDIUM
	var nb_medium := 0
	for g in groupes_ennemis:
		if not g.est_elimine() and g.distance == GameConstants.Distance.MEDIUM:
			nb_medium += 1
			
	if nb_medium == 0:
		for g in groupes_ennemis:
			if not g.est_elimine() and g.distance == GameConstants.Distance.LONG:
				g.distance = GameConstants.Distance.MEDIUM
				avances.append(g.nom_groupe)

	if not avances.is_empty():
		var verbe := "avancent" if avances.size() > 1 else "avance"
		_log("%s %s — la ligne de front se reforme." % [", ".join(avances), verbe], COULEUR_SEPARATEUR_LOG)

	_mettre_a_jour_affichage_monstres()


## Prépare le décor du combat, et la zone de pose qui va avec.
##
## Si la scène d'où l'on vient a laissé de quoi redessiner son décor (le donjon transmet son étage,
## la case et l'orientation de l'équipe), on instancie une VueCouloir à la taille de CET écran : le
## couloir est redessiné ici, avec les mêmes textures et le même point de vue, mais plus large que
## le panneau du donjon. Sinon on garde l'image de fond habituelle (la capture d'une autre scène,
## les fonds du niveau, ou la réserve générale).
##
## La zone de pose en découle : étroite entre les murs d'un couloir, large sur un plateau ouvert.
func _preparer_le_decor() -> void:
	if decor_couloir != null and GameState.etage_combat != null:
		decor_couloir.actualiser_vue(GameState.etage_combat, GameState.pos_combat, GameState.dir_combat)
		decor_couloir.visible = true
		if background != null:
			background.visible = false
		zone_pose = ZoneDePoseCombat.creer_couloir()
		return

	if decor_couloir != null:
		decor_couloir.visible = false
	zone_pose = ZoneDePoseCombat.creer_exterieur()


func _mettre_a_jour_affichage_monstres() -> void:
	slot_vers_groupe = [null, null, null, null, null]

	# Les groupes vivants : les morts ont disparu de la liste, donc les survivants se réorganisent
	# et avancent d'eux-mêmes à chaque mise à jour.
	var vivants: Array[GroupeEnnemis] = []
	for groupe in groupes_ennemis:
		if not groupe.est_elimine():
			vivants.append(groupe)

	# La disposition : la distance fait la ligne, la taille du sprite fait la grandeur, et le décor
	# en cours fait la zone. Elle rend les emplacements déjà triés du plus proche au plus lointain.
	var places := _calculer_les_places(vivants)
	for k in range(places.size()):
		var rang := int(places[k]["index_groupe"])
		if k < slot_vers_groupe.size() and rang < vivants.size():
			slot_vers_groupe[k] = vivants[rang]

	if _glissement != null and _glissement.is_valid():
		_glissement.kill()
	var glisse: Tween = null
	# ⭐⭐ LE GLISSEMENT NE SE CRÉE QUE S'IL Y A QUELQUE CHOSE À GLISSER : la règle est dans
	# `a_quelque_chose_a_glisser`, juste en dessous, avec sa raison — un Tween VIDE est une ERREUR du moteur.
	if a_quelque_chose_a_glisser(_disposition_posee, is_inside_tree(), places):
		glisse = create_tween()
		glisse.set_parallel(true)
		glisse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_glissement = glisse

	for i in range(slots_visuels.size()):
		var slot := slots_visuels[i]
		var groupe := slot_vers_groupe[i]
		if groupe != null and not groupe.est_elimine():
			slot.show()
			slot.modulate.a = 1.0
			# Le plus proche passe DEVANT : sans cela, un sorcier de la seconde ligne recouvre le
			# centaure qui devrait le cacher, et les deux se confondent en une seule masse.
			slot.z_index = slots_visuels.size() - i
			if i < places.size():
				_poser_le_slot(slot, places[i], glisse)
			var sprite_node := slot.get_node_or_null("SpriteMonstre")
			if sprite_node != null:
				# ⭐⭐ L'IMAGE DE L'ÉCRAN CLASSIQUE PASSE PAR LA FICHE (17 déc. 2026) : `sprite` d'abord, le
				# portrait à défaut — la chaîne est sur `FicheEntite.get_sprite_classique()`, jamais recopiée ici.
				sprite_node.texture = groupe.get_premier_vivant().get_sprite_classique()
			# ⭐⭐ ET SON ANIMATION, QUAND LA FICHE APPORTE UNE SÉRIE (17 déc. 2026) : elle se pose PAR-DESSUS la
			# vignette, qui garde sa place et sa taille (voir `_accorder_l_animation_du_slot`).
			_accorder_l_animation_du_slot(slot, groupe)
			var label_node := slot.get_node_or_null("LabelInfo")
			if label_node != null:
				label_node.text = groupe.get_texte_affichage()
			slot.tooltip_text = groupe.get_texte_distance()
		else:
			slot.hide()
	_disposition_posee = true


## ⭐⭐ Y A-T-IL QUELQUE CHOSE À GLISSER ? C'est la question que pose la mise à jour des emplacements AVANT de
## créer son Tween — et la seule réponse qui compte, parce qu'un Tween VIDE est une ERREUR du moteur :
##
##     step: Tween (bound to /root/Combat): started with no Tweeners.
##
## ⚠️⚠️ LE CAS ARRIVE VRAIMENT, et il salissait le journal à chaque fin de combat (signalé par l'auteur le
## 12 déc. 2026) : le dernier monstre tombe, `places` se vide, plus aucun emplacement n'est posé… et le Tween
## créé juste avant démarrait à vide au premier pas de l'arbre. C'est écrit en ROUGE par Godot, et les vraies
## erreurs se noient dedans.
##
## ⭐ LES TROIS CONDITIONS, et elles ne se lisent qu'ici :
##   • la PREMIÈRE disposition se pose d'un coup, sans glisser : il n'y a rien à animer depuis des
##     coordonnées d'origine ;
##   • un Tween ne se crée pas hors de l'arbre (les essais de l'arène montent la scène sans l'afficher) ;
##   • et il faut au moins UNE place à poser — c'est celle-ci que le défaut oubliait.
##
## ⚠️ ELLE EST STATIQUE POUR ÊTRE ÉPROUVABLE SEULE (voir Tests/test_slots_monstres.gd) : l'éprouver en jeu
## demanderait de monter un combat entier et de le laisser se dérouler.
static func a_quelque_chose_a_glisser(disposition_posee: bool, dans_l_arbre: bool, places: Array) -> bool:
	return disposition_posee and dans_l_arbre and not places.is_empty()


## LE TEXTE DES ÉTIQUETTES SEUL, sans reposer les emplacements : `_mettre_a_jour_affichage_monstres`
## recalcule la disposition et fait glisser les créatures — un rafraîchissement qui n'a qu'à changer ce que
## les étiquettes disent n'a rien à redessiner (c'est le cas juste après l'identification des créatures).
func _rafraichir_les_etiquettes() -> void:
	for i in range(mini(slots_visuels.size(), slot_vers_groupe.size())):
		var groupe := slot_vers_groupe[i]
		if groupe == null:
			continue
		var label_node := slots_visuels[i].get_node_or_null("LabelInfo")
		if label_node != null:
			label_node.text = groupe.get_texte_affichage()


## La place de chaque groupe vivant, dans l'ordre où ils sont donnés (voir DispositionCombat).
func _calculer_les_places(vivants: Array[GroupeEnnemis]) -> Array[Dictionary]:
	var distances: Array[GameConstants.Distance] = []
	var tailles: Array[Vector2] = []
	var gabarits: Array[GameConstants.Gabarit] = []
	for groupe in vivants:
		var premier := groupe.get_premier_vivant()
		if premier == null:
			continue
		distances.append(groupe.distance)
		gabarits.append(premier.gabarit)
		# ⚠️ LA MÊME CHAÎNE QUE L'IMAGE POSÉE (`get_sprite_classique()`) : la place se calcule sur ce qui se
		# verra, sinon un groupe sans sprite se poserait à la taille d'une image qu'il n'affiche pas.
		var image: Texture2D = premier.get_sprite_classique()
		tailles.append(image.get_size() if image != null else Vector2(114, 162))

	if zone_pose == null:
		zone_pose = ZoneDePoseCombat.creer_exterieur()
	var reserve := Rect2()
	if panneau_actions != null:
		reserve = Rect2(panneau_actions.global_position, panneau_actions.size)
	return DispositionCombat.calculer(zone_pose, distances, tailles, get_viewport_rect().size,
		DispositionCombat.ECHELLE_REFERENCE, reserve, HAUTEUR_ETIQUETTE, gabarits)


## ⭐⭐⭐ LA TROUPE SE CENTRE DANS LA PLACE QUE LE PANNEAU LAISSE (17 déc. 2026, demande de l'auteur : « redécale le
## groupe un peu vers la gauche pour que le dernier portrait ne passe pas sous le journal/menu (mieux centré dans
## l'écran de combat) »).
##
## ⚠️⚠️ C'EST LE MÊME REPÈRE QUE LA GRILLE DES MONSTRES : le panneau des actions et son journal occupent une bande
## RÉSERVÉE (voir `_rect_reserve`, que `DispositionCombat` lit pour arrêter les colonnes), et la troupe doit, elle
## aussi, tenir à gauche de cette bande. Elle était centrée sur l'ÉCRAN ENTIER — ce sont les ancres de la scène — et
## ses six vignettes finissaient donc sous le panneau. On ne touche ni à sa taille ni à ses enfants : on la DÉPLACE,
## et elle se centre dans ce qui reste à sa gauche.
##
## ⚠️⚠️ ON ÉCRIT DES OFFSETS, ET PAS UNE POSITION : des ancres en 0.5/0.5 recalculent `position` à chaque mise en
## page — c'est même ce qui la remettait au centre de l'écran — et une position écrite à la main serait effacée au
## moment même où on l'écrit. On lit donc la LARGEUR déclarée par la scène (ses deux offsets) et on repose les deux.
##
## ⚠️ ET ON ATTEND QUE LE PANNEAU AIT UN VRAI RECTANGLE : dans `_ready`, la mise en page n'a pas encore eu lieu, le
## panneau est encore en (0, 0) et la troupe irait se coller au bord gauche. C'est `item_rect_changed` qui parle
## (même piège que la vignette de héros), avec l'appel différé de `_ready` en secours.
##
## ⚠️ ON NE REGARDE PAS SI LE PANNEAU EST VISIBLE : sa bande est celle de l'ÉCRAN, pas celle de l'instant — un
## panneau caché le temps d'une action ne doit pas faire sauter la troupe d'un bord à l'autre.
func _placer_la_troupe() -> void:
	var troupe := get_node_or_null("ZoneEquipe") as Control
	if troupe == null or panneau_actions == null or panneau_actions.size.x <= 0.0:
		return
	var largeur := troupe.offset_right - troupe.offset_left
	var ecran := get_viewport_rect().size.x
	var place := minf(ecran, panneau_actions.global_position.x)
	troupe.offset_left = (place - largeur) * 0.5 - ecran * 0.5
	troupe.offset_right = troupe.offset_left + largeur


## Donne à un emplacement le rectangle calculé par DispositionCombat : l'emplacement entier (son
## étiquette en haut) puis le sprite seul, à la taille de son fichier.
##
## ⚠️ Les ancres sont remises à zéro à chaque fois : les emplacements de la scène sont pour la
## plupart ancrés au centre de leur parent, et un emplacement ancré se replace tout seul au milieu.
##
## `glisse` non nul : on rejoint la nouvelle place en une fraction de seconde au lieu d'y sauter —
## c'est ce qui rend visible l'avancée des survivants quand une ligne s'éclaircit.
func _poser_le_slot(slot: Control, place: Dictionary, glisse: Tween = null) -> void:
	slot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var rect: Rect2 = place["rect"]
	var taille_sprite := (place["rect_sprite"] as Rect2).size
	var sprite_node := slot.get_node_or_null("SpriteMonstre") as TextureRect
	if glisse == null:
		slot.position = rect.position
		slot.size = rect.size
	else:
		glisse.tween_property(slot, "position", rect.position, DUREE_GLISSEMENT)
		glisse.tween_property(slot, "size", rect.size, DUREE_GLISSEMENT)
	# ⭐ LA PLACE EST GARDÉE POUR L'ANIMATION (17 déc. 2026) : elle se pose au centre du rectangle du sprite, et il
	# faut la connaître à chaque CHANGEMENT D'ÉTAT aussi — pas seulement ici (voir `_placer_l_animation_du_slot`).
	places_des_slots[slot] = place
	if sprite_node == null:
		return
	configurer_le_sprite(sprite_node, taille_sprite, glisse)
	_placer_l_animation_du_slot(slot, glisse)


## La configuration d'un sprite de monstre, en UN seul endroit : sa taille et ses modes d'affichage.
## `_poser_le_slot` l'appelle, et le test s'en sert pour vérifier que le sprite compte bien dans sa
## boîte (voir Tests/test_slots_monstres.gd).
##
## ⚠️ Le PLAFOND est reposé à la taille VOULUE — jamais à zéro, jamais oublié. Les deux erreurs se
## paient : un plafond vestige de la scène (200×200 sur un emplacement) rognait la créature qui
## tombait dedans, et un plafond NUL ne borne pas le sprite, il le fait DISPARAÎTRE — la VBox cesse
## alors de lui réserver sa place (mesuré : elle ne demandait plus que la hauteur de l'étiquette, et
## les cinq monstres s'affichaient sans images).
static func configurer_le_sprite(sprite: TextureRect, taille: Vector2, glisse: Tween = null) -> void:
	sprite.custom_maximum_size = taille
	sprite.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if glisse == null:
		sprite.custom_minimum_size = taille
	else:
		glisse.tween_property(sprite, "custom_minimum_size", taille, DUREE_GLISSEMENT)



## ==============================================================================
## 5 bis. LES ANIMATIONS DES MONSTRES (17 déc. 2026)
## ==============================================================================
##
## ⭐⭐⭐ UNE FICHE QUI APPORTE UNE SÉRIE FAIT ANIMER SON MONSTRE (17 déc. 2026, demande de l'auteur : « je pensais
## que ça avait été branché quand les animations (le champ) avait été créé… »). C'est le champ `animations` — celui
## de CET écran, vu de profil (`FicheEntite.get_animations_classiques()`) — et c'est `AnimationsDeCreature` qui dit
## quel clip jouer pour un état (`idle`, `attack`, `hurt`, `die`).
##
## ⚠️⚠️ LA VIGNETTE DE L'EMPLACEMENT (`SpriteMonstre`, un `TextureRect`) RESTE EN PLACE, et elle garde sa taille et
## sa place dans la boîte : l'animation se pose PAR-DESSUS, et on lui RETIRE sa texture. Jamais on ne la CACHE —
## un Control invisible ne réserve plus sa place dans un conteneur, et l'emplacement perdrait sa géométrie (c'est
## exactement ce que `Tests/test_slots_monstres.gd` surveille).
##
## ⭐ LE NŒUD EST CRÉÉ À LA PREMIÈRE CRÉATURE QUI EN A BESOIN, comme le plateau crée ses images : aucun emplacement
## de `combat.tscn` n'a été touché, et un combat sans créature animée ne voit pas la différence.


## METTRE L'ANIMATION D'UN EMPLACEMENT AU POINT, à chaque rafraîchissement des emplacements.
##
## ⭐⭐ ELLE SUIT LE PREMIER VIVANT DU GROUPE (`groupe.get_premier_vivant()`) : c'est lui qu'on voit, c'est donc
## lui qui s'anime — et quand il tombe, c'est la série du suivant qui prend sa place, comme sa vignette.
func _accorder_l_animation_du_slot(slot: Control, groupe: GroupeEnnemis) -> void:
	var premier: FicheEntite = null if groupe == null else groupe.get_premier_vivant()
	var serie := AnimationsDeCreature.serie_de(premier, false)
	var anime: AnimatedSprite2D = animations_des_slots.get(slot, null)
	if serie == null:
		# Une créature sans série (ou un groupe éliminé) : la vignette se suffit à elle-même, l'animation s'efface.
		if anime != null:
			anime.sprite_frames = null
			anime.visible = false
		creatures_des_slots.erase(slot)
		return
	if anime == null:
		anime = AnimatedSprite2D.new()
		anime.name = "AnimMonstre"
		# ⭐ Un Node2D ne prend JAMAIS les clics tout seul (rien à voir avec un Control, dont le `mouse_filter`
		# décide) : la vignette d'un monstre reste donc cliquable — c'est le ciblage, et l'animation ne l'avale pas.
		anime.animation_finished.connect(_sur_animation_du_slot_terminee.bind(slot))
		slot.add_child(anime)
		animations_des_slots[slot] = anime
		etats_des_slots[slot] = AnimationsDeCreature.REPOS
	# ⚠️ L'AUTRE CRÉATURE : c'est elle qui commande la remise au repos, plus bas.
	var autre: bool = creatures_des_slots.get(slot, null) != premier
	creatures_des_slots[slot] = premier
	anime.sprite_frames = serie
	anime.visible = true
	# ⚠️ ON RETIRE SA TEXTURE À LA VIGNETTE, on ne la cache pas (voir l'en-tête de cette section) : le rectangle
	# qu'elle occupe est celui que l'animation prend, au pixel près.
	var vignette := slot.get_node_or_null("SpriteMonstre") as TextureRect
	if vignette != null:
		vignette.texture = null
	# ⚠️⚠️ ON N'INTERROMPT PAS UN GESTE EN COURS (`attack`, `hurt`…) : ce rafraîchissement suit souvent l'action de
	# très près, et un repos forcé tuerait le clip avant qu'on le voie. C'est `animation_finished` qui l'y ramène
	# (voir `_sur_animation_du_slot_terminee`) — sauf quand l'emplacement change de créature, qui repart du repos.
	var etat_du_slot: StringName = etats_des_slots.get(slot, AnimationsDeCreature.REPOS)
	if autre or not AnimationsDeCreature.est_passager(etat_du_slot):
		_animer_le_slot(slot, AnimationsDeCreature.REPOS)
	_placer_l_animation_du_slot(slot)


## ⭐⭐ METTRE UNE CRÉATURE DE CET ÉCRAN DANS UN ÉTAT D'ANIMATION : on retrouve son support comme les effets le font
## (`_trouver_control_pour_entite`) — l'emplacement d'un groupe de monstres, ou la VIGNETTE d'un héros (voir
## `HeroBattleCard.animer`). Les deux suivent la même règle, chacune avec sa propre série.
##
## ⚠️ RIEN À ANIMER NE CASSE RIEN : un support sans série ne fait rien du tout, et c'est le cas de tout le
## catalogue d'aujourd'hui.
func _animer_l_entite(entite: FicheEntite, etat: StringName) -> void:
	if entite == null:
		return
	var support := _trouver_control_pour_entite(entite)
	if support == null:
		return
	if slots_visuels.has(support):
		_animer_le_slot(support, etat)
		return
	if support.has_method("animer"):
		support.call("animer", etat)


## ⭐⭐ METTRE L'EMPLACEMENT D'UN MONSTRE DANS UN ÉTAT, et dire si on l'a fait. ⚠️ MARCHER N'EXISTE PAS ICI : les
## monstres du couloir ne se déplacent pas, ils frappent, encaissent et tombent.
##
## ⚠️ Même état déjà en cours : on le NOTE quand même (c'est lui qui décide de la retombée au repos, voir
## `_sur_animation_du_slot_terminee`), mais le clip n'est pas relancé — deux coups encaissés coup sur coup ne font
## pas repartir la douleur de zéro. `AnimationsDeCreature.jouer_sur` porte cette règle pour les deux écrans.
func _animer_le_slot(slot: Control, etat: StringName) -> bool:
	var anime: AnimatedSprite2D = animations_des_slots.get(slot, null)
	if anime == null or anime.sprite_frames == null:
		return false
	var changee := AnimationsDeCreature.jouer_sur(anime, etat)
	etats_des_slots[slot] = etat
	if changee:
		_placer_l_animation_du_slot(slot)
	return true


## ⭐⭐ OÙ SE POSE L'ANIMATION D'UN EMPLACEMENT : au CENTRE du rectangle que `DispositionCombat` a donné au sprite,
## et à l'échelle qui l'y fait tenir EN GARDANT SES PROPORTIONS — c'est-à-dire exactement ce que fait la vignette
## qu'elle remplace (`STRETCH_KEEP_ASPECT_CENTERED`).
##
## ⚠️⚠️ TOUT VIENT DE `place`, gardé à chaque pose (`places_des_slots`) : pendant un glissement, l'emplacement bouge
## encore, et c'est la place VISÉE qui doit servir — l'animation, elle, est posée DANS l'emplacement et le suit.
func _placer_l_animation_du_slot(slot: Control, glisse: Tween = null) -> void:
	var anime: AnimatedSprite2D = animations_des_slots.get(slot, null)
	if anime == null or not anime.visible:
		return
	var place: Dictionary = places_des_slots.get(slot, {})
	if place.is_empty():
		return
	var rect: Rect2 = place["rect"]
	var rect_sprite: Rect2 = place["rect_sprite"]
	anime.position = rect_sprite.get_center() - rect.position
	var image := AnimationsDeCreature.image_courante(anime)
	if image == null:
		return
	var sienne := image.get_size()
	var echelle := Vector2.ONE * minf(
		rect_sprite.size.x / maxf(1.0, sienne.x), rect_sprite.size.y / maxf(1.0, sienne.y)
	)
	if glisse == null:
		anime.scale = echelle
	else:
		glisse.tween_property(anime, "scale", echelle, DUREE_GLISSEMENT)


## ⚠️ UN MONSTRE NE RESTE PAS FIGÉ DANS SA POSTURE : le clip passager fini (un coup porté, un coup encaissé), il
## revient au repos — c'est `AnimationsDeCreature.est_passager` qui le dit. Un mort, lui, reste tombé : son clip
## s'arrête sur sa dernière image.
func _sur_animation_du_slot_terminee(slot: Control) -> void:
	if not etats_des_slots.has(slot):
		return
	if not AnimationsDeCreature.est_passager(etats_des_slots[slot]):
		return
	_animer_le_slot(slot, AnimationsDeCreature.REPOS)


## ==============================================================================
## 6. IA DES MONSTRES & CIBLAGE PONDÉRÉ
## ==============================================================================

func choisir_cible_equipe_ponderee(equipe: Array[FicheEntite], type_degat: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT, categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN, matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE) -> FicheEntite:
	# ⭐⭐⭐ LA RÈGLE ELLE-MÊME VIT DANS `Engine/combat/ia_de_monstre.gd` (17 déc. 2026) : les patrons d'IA
	# spécifiques l'appellent sur LES DEUX écrans (voir `IaSpecifiques.cible_du_groupe`), et une règle écrite deux
	# fois finit toujours par diverger. Ici, on ne fait que la porter.
	return IaDeMonstre.cible_ponderee_dans(equipe, type_degat, categorie_source, matiere_source)


## ⭐⭐⭐ LES PORTES DE PLACEMENT DES PATRONS D'IA — CE QUE CET ÉCRAN SAIT DE SON TERRAIN (17 déc. 2026)
##
## Les patrons de `Engine/patrons/ia_specifiques.gd` invoquent, fusionnent et transforment des créatures : il leur faut
## un endroit où poser le nouveau venu, et une distance à respecter entre deux pendants. Le COULOIR répond comme le
## classeur : « la place 1 ou 2 DERRIÈRE l'invocateur », une LIGNE de cinq emplacements. ⭐ La GRILLE du plateau a la
## sienne (voir `CombatTactique`), et c'est l'auteur qui l'a dictée : une case LIBRE à 2-3 cases de l'invocateur, et
## deux pendants à portée de déplacement l'un de l'autre. C'est pour cela que ces questions sont posées à l'ÉCRAN.

## OÙ LA CRÉATURE INVOCATRICE PEUT-ELLE FAIRE NAÎTRE QUELQU'UN — la place 1, puis la 2, sinon -1. C'est le
## « Cells(i + 1, k).Value2 = 0 » puis « Cells(i + 2, k).Value2 = 0 » du classeur : les deux places de DERRIÈRE elle,
## et seulement celles-là (jamais une place libre ailleurs dans la bande).
##
## ⚠️ UNE PLACE EST LIBRE QUAND ELLE N'EXISTE PAS ENCORE ou quand un CADAVRE l'occupe. Le classeur écrit par-dessus le
## mort sans hésiter, et c'est ce qui fait qu'une invocation se pose là où il la veut — y compris sur une algue qu'on
## vient de tuer, ce qui est tout l'intérêt du patron.
func place_libre_derriere(monstre: FicheEntite) -> int:
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	if groupe == null:
		return -1
	for place in [1, 2]:
		if place >= groupe.membres.size() or not groupe.membres[place].est_vivant():
			return place
	return -1


## ⭐⭐⭐ LES INVOCATIONS D'UNE CAPACITÉ, RÉSOLUES PAR CET ÉCRAN (21 déc. 2026). Rend les phrases à journaliser —
## une par invocation vraiment partie — et rien du tout quand il n'y en a pas, ou quand il n'y a plus de place.
##
## ⚠️ ON NE PREND QUE `cap.effets` : une invocation se produit QUAND LE POUVOIR PART, ce n'est pas un effet de
## touche — il n'y a personne à toucher pour faire venir quelqu'un.
func _resoudre_les_invocations(lanceur: FicheEntite, cap: FicheCapacite) -> Array[String]:
	var phrases: Array[String] = []
	if lanceur == null or cap == null:
		return phrases
	# ⭐⭐⭐ LA PLACE SE DEMANDE UNE FOIS PAR LANCEMENT, PAS PAR CRÉATURE (règle de l'auteur, 21 déc. 2026 : « il ne
	# faut pas permettre de réinvoquer tant que le slot allié n'est pas vide ; il peut contenir plusieurs créatures
	# certes, mais toutes du même type et de la même invocation — comme les slots de monstre, on ne mélange pas »).
	# ⚠️⚠️ C'EST ICI QUE LA QUESTION SE POSE, et surtout PAS dans `_faire_naitre_un_allie_invoque` : posée par
	# créature, elle refuserait les FRÈRES de la première — une invocation de quatre n'en poserait qu'une, et ce
	# serait de nouveau la perte de puissance que l'auteur a reprochée au classique.
	if not _une_invocation_peut_commencer(lanceur):
		# ⚠️⚠️ ON LE DIT : sans cette phrase, le joueur verrait « rien ne se passe » — exactement le mot qu'a employé
		# l'auteur pour un autre défaut. Un pouvoir qui n'a rien pu faire doit s'expliquer.
		return ["%s occupe déjà l'emplacement d'allié : il faut qu'il soit vide pour en invoquer un autre." % (
			_nom_colore(groupe_des_allies.get_premier_vivant())
		)]
	for element in cap.effets:
		var invocation: EffetCapacite = element
		if invocation != null and invocation.type == GameConstants.Effect.INVOCATION:
			# ⚠️ RIEN ET PERSONNE QUAND L'EMPLACEMENT EST PRIS : on ne dit rien plutôt qu'une phrase creuse — le
			# pouvoir n'a pas produit d'invocation, et le refus est annoncé par `_une_invocation_peut_commencer`.
			phrases.append_array(IaSpecifiques.resoudre_une_invocation(self, lanceur, invocation))
	return phrases


## ⭐⭐⭐ PEUT-ON INVOQUER MAINTENANT ? (règle de l'auteur, 21 déc. 2026 — « on ne mélange pas »). Pour un HÉROS, la
## réponse dépend de l'emplacement d'allié : il doit être vide, sinon la seconde invocation se mêlerait à la première.
## Un MONSTRE, lui, suit sa propre règle — les deux places derrière lui (voir `place_libre_derriere`), qui le refuse
## déjà d'elle-même.
##
## ⚠️ « VIDE » SE LIT COMME POUR UNE BANDE DE MONSTRES : un emplacement dont tous les membres sont tombés est vide.
func _une_invocation_peut_commencer(lanceur: FicheEntite) -> bool:
	if not equipe_joueurs.has(lanceur):
		return true
	return groupe_des_allies == null or groupe_des_allies.get_vivants().is_empty()


## FAIRE NAÎTRE UNE CRÉATURE DERRIÈRE SON INVOCATEUR (voir `place_libre_derriere`). Rend null — et ne pose rien —
## quand ses deux places sont prises : c'est ce faux que le Commandball et la Craytube lisent comme « j'ai déjà mes
## deux créatures ».
##
## ⚠️ La créature entre en scène DUPLIQUÉE et ses PV sont les siens : `GroupeEnnemis.accueillir` s'en charge, et c'est
## la seule façon de faire naître quelqu'un dans ce jeu.
##
## ⭐⭐⭐ ET UN HÉROS INVOQUE POUR LA TROUPE (21 déc. 2026 — demande de l'auteur : « dans le couloir tu penses qu'on
## pourrait avoir un slot "allié" pour les joueurs (1 seul slot disponible) ? »). Sa créature n'entre pas dans un
## groupe d'ennemis — ce sont les bandes d'EN FACE — mais dans l'emplacement d'allié de la troupe, qui est un
## `GroupeEnnemis` à part (voir `groupe_des_allies`) : elle s'y ajoute, TOUTE la quantité d'une invocation y tient,
## et la première carte libre de la rangée des héros la montre (voir `_mettre_a_jour_affichage_equipe`).
##
## ⚠️⚠️ LA CAPACITÉ ET LES CASES VISÉES ARRIVENT ICI POUR ÊTRE TRANSMISES (elles décident de la place sur la grille,
## voir `CombatTactical.faire_naitre_pres_de`) : dans un couloir, on se bat EN LIGNE, il n'y a donc rien à en faire —
## les deux places de derrière sont la règle de l'auteur, et un allié a la sienne. Elles restent dans la signature
## parce que c'est LA MÊME PORTE sur les deux écrans, et que `IaSpecifiques.resoudre_une_invocation` l'appelle de la
## même façon.
func faire_naitre_pres_de(monstre: FicheEntite, modele: FicheEntite, _capacite: FicheCapacite = null,
		_cases_visees: Array[Vector2i] = [] as Array[Vector2i]) -> FicheEntite:
	if modele == null or monstre == null:
		return null
	# ⭐ UN HÉROS N'A AUCUN GROUPE (voir `IaSpecifiques.le_groupe_de`) : sa créature est un ALLIÉ DE LA TROUPE.
	if IaSpecifiques.le_groupe_de(self, monstre) == null:
		return _faire_naitre_un_allie_invoque(modele)
	var place := place_libre_derriere(monstre)
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	if place < 0 or groupe == null:
		return null
	var bete := groupe.accueillir(modele, place)
	rafraichir_l_affichage()
	return bete


## ⭐⭐⭐ UN ALLIÉ INVOQUÉ PAR LA TROUPE (21 déc. 2026) : il entre dans **l'emplacement d'allié**, qui est un
## `GroupeEnnemis` comme les emplacements de monstres — donc **TOUTE la quantité d'une invocation y tient**, sans
## plafond de places. C'est la correction de l'auteur : « en classique tu peux invoquer la quantité complète dans un
## seul slot, c'est déjà comme ça qu'on gère les groupes de monstres ; sinon les invocations perdent beaucoup de
## puissance en classique vs tactique ».
##
## ⚠️ ELLE NAÎT DUPLIQUÉE (`GroupeEnnemis.accueillir`) : jamais la fiche du catalogue, et jamais une fiche de la
## troupe — `equipe_joueurs` EST la partie elle-même, on n'y touche pas (c'est tout l'intérêt de cet emplacement).
## ⚠️ ET ELLE JOUE SON TOUR : chacune des créatures de l'emplacement entre dans la file d'initiative de la manche
## suivante, comme les autres (voir `_generer_ordre_initiative`), et c'est `calculer_action_ia` qui la joue — en
## prenant les MONSTRES pour cibles.
## ⭐⭐⭐ UN ALLIÉ DE PLUS DANS L'EMPLACEMENT (21 déc. 2026). ⚠️ LA PLACE A ÉTÉ DEMANDÉE UNE FOIS POUR TOUT LE
## LANCEMENT (voir `_une_invocation_peut_commencer`) : les quatre créatures d'une invocation de quatre entrent donc
## ici l'une après l'autre, dans le groupe que la première vient d'ouvrir.
##
## ⚠️⚠️ ET UN EMPLACEMENT DONT TOUS LES MEMBRES SONT TOMBÉS EST VIDE — la même lecture que pour une bande de
## monstres, dont l'étiquette ne dit plus rien. La nouvelle invocation repart alors d'un GROUPE NEUF, sans les
## carcasses de la précédente : c'est ce qui garantit qu'un emplacement ne mêle jamais deux espèces.
func _faire_naitre_un_allie_invoque(modele: FicheEntite) -> FicheEntite:
	if modele == null:
		return null
	if groupe_des_allies != null and not groupe_des_allies.membres.is_empty() \
			and groupe_des_allies.get_vivants().is_empty():
		groupe_des_allies = null
	var groupe := le_groupe_des_allies()
	var allie := groupe.accueillir(modele)
	if allie == null:
		return null
	rafraichir_l_affichage()
	return allie


## LA MÉTAMORPHOSE ET LA FUSION : la nouvelle forme prend LA PLACE de l'ancienne — l'infant worm devenu ver des sables,
## Profound Darkness I devenue II, les deux Zol Slug devenus Meta Slug. Elle arrive avec ses PV pleins (classeur :
## « recopie la ligne du monstre neuf »), et l'ancienne QUITTE le groupe : elle ne rapportera donc rien, ce qui est
## exactement le zéro d'XP que le classeur écrit à la main.
func remplacer_par(monstre: FicheEntite, modele: FicheEntite) -> FicheEntite:
	if modele == null:
		return null
	var groupe := IaSpecifiques.le_groupe_de(self, monstre)
	if groupe == null:
		return null
	var index := groupe.membres.find(monstre)
	if index < 0:
		return null
	var nouvelle := groupe.remplacer(index, modele)
	rafraichir_l_affichage()
	return nouvelle


## DEUX PENDANTS PEUVENT-ILS SE REJOINDRE POUR FUSIONNER ? Dans le COULOIR, la question ne se pose pas : la règle du
## classeur est « le vivant qui SUIT » (voir `IaSpecifiques._fusion`), et deux voisins de la bande sont, par
## définition, côte à côte. ⭐ C'est sur une GRILLE que la distance compte — l'auteur y a mis un rayon de déplacement.
func les_deux_peuvent_fusionner(_premier: FicheEntite, _second: FicheEntite) -> bool:
	return true


## UNE CRÉATURE CONSOMMÉE QUITTE LE CHAMP (une mine qui explose, un pendant absorbé par une fusion) : elle meurt.
##
## ⚠️ DANS LE COULOIR, IL N'Y A RIEN DE PLUS À FAIRE, ET C'EST LA RÈGLE DU CLASSEUR : le cadavre garde sa place, la
## sienne est déjà libre pour la prochaine invocation (voir `place_libre_derriere`, qui accepte d'écrire par-dessus),
## et son image reste là où elle est tombée. Le plateau, lui, doit libérer ses CASES (voir `CombatTactique`).
func enlever_du_champ(_monstre: FicheEntite) -> void:
	pass

## ⭐ LE TIRAGE D'UN POUVOIR PAR SON POIDS, ET LA MÉMOIRE D'UN RENFORT DÉJÀ POSÉ, VIVENT MAINTENANT DANS
## `Engine/combat/ia_de_monstre.gd` (16 déc. 2026) : les DEUX écrans jouent la même IA, il ne peut donc plus y avoir
## deux tirages. L'écran tactique lisait une règle recopiée d'ici — il prenait le plus fort poids au lieu de tirer,
## et sans les priorités du classeur.
##
## ⚠️⚠️ CE QUI RESTE ICI, ET QUI DOIT Y RESTER : ce qui est PROPRE AU COULOIR. La distance s'y mesure en BANDES
## (`GameConstants.Distance`) là où le plateau compte des cases, et les cibles sont un groupe — c'est exactement ce
## que `IaDeMonstre` demande par ses portes (voir l'appel dans `calculer_action_ia`).


func calculer_action_ia(monstre: FicheEntite, distance_monstre: GameConstants.Distance) -> Dictionary:
	# Ce que le monstre peut réellement lancer maintenant
	# (réserves, emplacements de sorts, usages par rencontre...)
	
	var caps_dispo := monstre.get_capacites_utilisables()

	# ----------------------------------------------------------------------------------------------
	# LES PRIORITÉS DU CLASSEUR — SOIN, PUIS RENFORT, PUIS OFFENSIF — SONT ÉCRITES AILLEURS, ET UNE SEULE
	# FOIS : `Engine/combat/ia_de_monstre.gd` (16 déc. 2026, demande de l'auteur : « la sélection des pouvoirs
	# et les déplacements de l'IA sont les seules choses qui changent en mode tactique […] mais les modes de
	# calculs/limitations etc n'ont aucune raison d'être différents ! »). L'écran tactique lisait la même règle
	# recopiée, et elle avait déjà divergé (il prenait le plus fort poids au lieu de tirer, et sans les seuils).
	#
	# ⚠️⚠️ LES TROIS PORTES SONT CELLES DU COULOIR, et ce fichier est le seul à savoir les écrire :
	#   • ce qui ATTEINT le groupe du joueur — la BANDE de portée (`FicheCapacite.atteint`) ;
	#   • un blessé du même camp — ses GROUPES (`_trouver_monstre_blesse`) ;
	#   • les cibles d'un pouvoir — `_resoudre_cibles_pour_monstre`.
	# ⚠️ L'ORDRE DES TIRAGES NE BOUGE PAS D'UN POIL : ce sont ces portes qui tirent, et `IaDeMonstre` les
	# appelle à l'endroit exact où elles étaient appelées ici (le blessé après le test « je me soigne »).
	# ----------------------------------------------------------------------------------------------
	var choix := IaDeMonstre.pouvoir_du_tour(
		regles,
		monstre,
		caps_dispo,
		func(c: FicheCapacite) -> bool: return c.atteint(distance_monstre),
		# ⭐ LE PLUS BLESSÉ DES SIENS (21 déc. 2026, voir `_le_plus_blesse_de_son_cote`) : pour une créature c'est
		# exactement la porte d'avant, à la lettre — même liste, même dé — et pour un allié invoqué, la troupe.
		func() -> FicheEntite: return _le_plus_blesse_de_son_cote(monstre, 0.40),
		func(c: FicheCapacite) -> Array:
			var elem := c.effets[0].type_degats if not c.effets.is_empty() else GameConstants.TypeDegats.MAGIQUE
			var cibles := _resoudre_cibles_pour_monstre(c.cible, monstre, elem, c)
			# ⭐⭐⭐ ON ÉCARTE CE QUI NE RÉPOND PAS AU POUVOIR (16 déc. 2026, bug de ciblage signalé par l'auteur :
			# « il a tenté un deathspell sur un personnage immunisé (alors que dans mon code vba il ne tente jamais
			# une capacité sur un personnage immunisé) »).
			# ⚠️ LA RÈGLE EST CELLE DU CLASSEUR, et elle vit dans la couche partagée : voir
			# ReglesCombat.la_cible_repond_au_pouvoir, qui interroge l'ÉLÉMENT DE TOUCHE — PAS celui des dégâts.
			# ⭐ Et s'il ne reste plus personne, `IaDeMonstre` essaie un AUTRE pouvoir : c'est son
			# « GoTo PowerSelection » du classeur, qui ne se satisfait pas d'une cible vide.
			return cibles.filter(
				func(x: FicheEntite) -> bool: return regles.la_cible_repond_au_pouvoir(monstre, c, x)
			)
	)
	if not choix.is_empty():
		return { "type": "CAPACITE", "capacite": choix["capacite"], "cibles": choix["cibles"] }

	# 4. Repli : ses attaques de base, sinon l'attaque par défaut de sa fiche
	#
	# ⭐ Une créature qui déclare des ATTAQUES DE BASE (voir FicheCapacite.basic_attack) frappe avec
	# elles et n'utilise plus l'attaque par défaut de sa fiche — celle qui est là pour les monstres
	# les plus simples. La salve en prend une par coup, à tour de rôle.
	#
	# ⚠️ Deux réserves : l'ARME TENUE l'emporte (un combattant qui a un objet en main s'en sert, ses
	# attaques naturelles restent alors à sa fiche sans servir), et une attaque de base ne compte que
	# si elle PORTE jusqu'au groupe du joueur — hors de portée, la créature attend.
	var arme: FicheItem = monstre.equipement.get(GameConstants.SlotType.MAIN_D)
	# ⭐⭐⭐ CE QU'ELLE AURAIT PU LANCER ET QU'ELLE NE PEUT PAS — pour le DIRE (voir _resoudre_action_monstre).
	# ⚠️⚠️ POURQUOI CE VOYAGE JUSQU'À L'ÉCRAN : mesuré le 16 déc. 2026 sur le Lashiec de l'auteur, deux essais
	# de suite « il n'a utilisé que son pouvoir de repli », sans que RIEN ne dise pourquoi. Un pouvoir écarté
	# ici l'est pour une des trois raisons qu'on ne voit pas à l'écran — il ne vise pas l'ennemi (est_hostile,
	# qui exige que le pouvoir FASSE quelque chose sous le système de CETTE partie), il est hors de portée, ou
	# l'IA l'a jugé impropre. L'écran l'annoncera une fois par créature, et le prochain mystère durera cinq
	# secondes : c'est la leçon du plateau tactique (« aucun pouvoir lançable d'ici », combat_tactical.gd), un
	# refus silencieux fait croire à un jeu bloqué.
	var pouvoirs_ecartes: Array[String] = []
	for c: FicheCapacite in caps_dispo:
		if monstre.est_attaque_de_base(c):
			continue
		if regles.est_hostile(c) and c.atteint(distance_monstre):
			continue
		# ⭐⭐⭐ UN RENFORT LISIBLE PAR L'IA N'EST PAS « ÉCARTÉ » (18 déc. 2026, retour de l'auteur : le
		# journal annonçait « « Mage Armor », « Mirror Image », « Greater Invisibility » ne peuvent pas
		# partir d'ici — il faut viser l'ennemi et être à portée » d'un Mage Armor qui venait de partir).
		# ⚠️⚠️ CE N'EST PAS LA MÊME CHOSE QU'UN POUVOIR IMPOSSIBLE : un renfort part sur SOI, sans viser
		# personne, et c'est la DEUXIÈME PRIORITÉ de l'IA (voir IaDeMonstre.pouvoir_du_tour). Quand le
		# tirage ne le choisit pas, c'est le tirage qui a décidé — pas une portée. La règle est celle de
		# `test_ai_bit` : « on ne signale QUE ce qui ne pouvait pas partir ».
		if regles.est_renfort(c) and regles.est_bienveillant(c) \
				and not IaDeMonstre.a_deja_ce_renfort(monstre, c):
			continue
		pouvoirs_ecartes.append(c.nom)
	var attaques_de_base: Array[FicheCapacite] = []
	if arme == null:
		var qui_portent: Array[FicheCapacite] = monstre.get_attaques_de_base()
		attaques_de_base = qui_portent.filter(
			func(c: FicheCapacite) -> bool: return c.atteint(distance_monstre)
		)
	if not attaques_de_base.is_empty():
		# ⭐⭐⭐ L'IA N'ÉLIT PAS UN CACHÉ (voir Discretion) : on filtre AVANT de tirer au sort. Si plus
		# personne n'est visible (toute l'équipe dans l'ombre), la créature attend — elle ne frappe pas
		# dans le vide, et elle ne « rate » pas : elle ne le VOIT pas.
		var visibles := _les_visibles_pour(monstre)
		if visibles.is_empty():
			return { "type": "ATTENDRE", "cibles": [] }
		var cible_choisie := choisir_cible_equipe_ponderee(visibles, monstre.type_effet)
		return {
			"type": "ATTAQUE", "cibles": [cible_choisie], "attaques_de_base": attaques_de_base,
			"pouvoirs_ecartes": pouvoirs_ecartes,
		}

	var portee_arme := monstre.portee
	if arme != null:
		portee_arme = arme.portee

	if portee_arme >= distance_monstre:
		# ⭐⭐⭐ MÊME RÈGLE ICI (voir Discretion) : un caché n'est pas choisi, et s'il ne reste personne
		# à voir, la créature attend.
		var visibles_a_portee := _les_visibles_pour(monstre)
		if visibles_a_portee.is_empty():
			return { "type": "ATTENDRE", "cibles": [] }
		var cible := choisir_cible_equipe_ponderee(visibles_a_portee, monstre.type_effet)
		return { "type": "ATTAQUE", "cibles": [cible], "pouvoirs_ecartes": pouvoirs_ecartes }
	else:
		return { "type": "ATTENDRE", "cibles": [] }

## Le plus blessé des monstres sous un seuil de PV, ou null. ⭐ LA RÈGLE VIT DANS `IaDeMonstre` (`allie_le_plus_blesse`)
## depuis le 16 déc. 2026 : le plateau soigne ses alliés de la même façon, et une règle écrite deux fois finit toujours
## par diverger. Ce qui reste ICI, c'est ce qui est propre au couloir — ses GROUPES d'ennemis.
func _trouver_monstre_blesse(seuil_pct: float) -> FicheEntite:
	var vivants: Array[FicheEntite] = []
	for groupe in groupes_ennemis:
		vivants.append_array(groupe.get_vivants())
	# ⚠️ L'ORDRE EST CELUI D'AVANT (les groupes, puis leurs vivants) : le tirage au sort qui suit consomme un dé, et
	# l'ordre des tirages d'un tour est sacré (voir IaDeMonstre, et test_ai_bit.gd qui l'éprouve).
	return IaDeMonstre.allie_le_plus_blesse(vivants, seuil_pct)

## ⚠️ LA MÉMOIRE D'UN RENFORT DÉJÀ POSÉ VIT DANS `Engine/combat/ia_de_monstre.gd::a_deja_ce_renfort` depuis que
## les deux écrans doivent jouer la même IA (16 déc. 2026) : l'écran tactique posait un second renfort de la même
## statistique, qui remplaçait le premier — c'est-à-dire un tour perdu, à l'écran comme dans le couloir.

## ⭐⭐⭐ LES CIBLES D'UN POUVOIR DE MONSTRE POUR UN TYPE D'ENTITÉ DONNÉ (12 janv. 2027) : le filtre est appliqué
## AVANT le tirage au poids, pour que l'IA puisse choisir une créature compatible même si une autre — d'un autre
## type — arrive devant elle dans la liste. Sans capacité (ou avec `ALL`), aucune liste ne bouge.
func _filtrer_par_le_type(cibles: Array[FicheEntite], capacite: FicheCapacite) -> Array[FicheEntite]:
	var retenues: Array[FicheEntite] = []
	if capacite == null or capacite.targettype == GameConstants.TypeEntite.ALL:
		retenues.append_array(cibles)
		return retenues
	for cible in cibles:
		if cible != null and capacite.accepte_l_entite(cible):
			retenues.append(cible)
	return retenues


func _resoudre_cibles_pour_monstre(type_cible: GameConstants.Target, lanceur: FicheEntite = null,
		type_degat: GameConstants.TypeDegats = GameConstants.TypeDegats.MAGIQUE,
		capacite: FicheCapacite = null) -> Array[FicheEntite]:
	# ⭐⭐⭐ UN ALLIÉ INVOQUÉ VOIT LE COULOIR À L'ENVERS (21 déc. 2026) : « en face » devient les MONSTRES, et « les
	# siens » devient la troupe (voir `_adversaires_de` et `_les_siens_de`).
	# ⚠️⚠️ POUR UNE CRÉATURE, RIEN NE BOUGE : les mêmes listes, dans le même ordre, donc les mêmes dés. C'est la
	# règle des tirages du projet, et `test_ai_bit` la garde.
	var contre_moi := _adversaires_de(lanceur)
	var les_miens := _les_siens_de(lanceur)
	var les_ennemis_vivants: Array[FicheEntite] = []
	if _est_un_allie_invoque(lanceur):
		les_ennemis_vivants = contre_moi
	else:
		for joueur in equipe_joueurs:
			if joueur != null and joueur.est_vivant(): les_ennemis_vivants.append(joueur)
		# ⚠️ ET LES ALLIÉS INVOQUÉS (21 déc. 2026) : ils se battent du côté des héros, donc une créature les compte
		# comme des ennemis. Ils s'ajoutent APRÈS la troupe, et quand il n'y en a pas la liste est celle d'hier.
		les_ennemis_vivants.append_array(les_allies_vivants())
	if capacite != null and capacite.targettype != GameConstants.TypeEntite.ALL:
		contre_moi = _filtrer_par_le_type(contre_moi, capacite)
		les_miens = _filtrer_par_le_type(les_miens, capacite)
		les_ennemis_vivants = _filtrer_par_le_type(les_ennemis_vivants, capacite)
	var cibles: Array[FicheEntite] = []
	match type_cible:
		GameConstants.Target.SELF:
			if lanceur != null and lanceur.est_vivant() \
					and (capacite == null or capacite.accepte_l_entite(lanceur)):
				cibles.append(lanceur)
		GameConstants.Target.ENEMY:
			var joueur := choisir_cible_equipe_ponderee(contre_moi, type_degat)
			if joueur != null: cibles.append(joueur)
		GameConstants.Target.ALL_ENEMY, GameConstants.Target.ENEMY_GROUP:
			cibles.append_array(les_ennemis_vivants)
		GameConstants.Target.ALLY:
			if not les_miens.is_empty(): cibles.append(les_miens.pick_random())
		GameConstants.Target.ALL_ALLY:
			cibles.append_array(les_miens)
		GameConstants.Target.ALL:
			cibles.append_array(les_ennemis_vivants)
			cibles.append_array(les_miens)
	return cibles

func _get_tous_monstres_vivants() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for groupe in groupes_ennemis:
		liste.append_array(groupe.get_vivants())
	return liste

func _get_distance_monstre(monstre: FicheEntite) -> GameConstants.Distance:
	for groupe in groupes_ennemis:
		if monstre in groupe.membres:
			return groupe.distance
	return GameConstants.Distance.CLOSE


## ==============================================================================
## 7. TEXTES FLOTTANTS, INITIATIVE & FIN DE COMBAT
## ==============================================================================

func afficher_texte_flottant(cible: FicheEntite, texte: String, couleur: Color) -> void:
	var support_visuel := _trouver_control_pour_entite(cible)
	if support_visuel == null:
		return
		
	var lbl := Label.new()
	lbl.text = texte
	lbl.add_theme_color_override("font_color", couleur)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 30)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 100
	
	add_child(lbl)
	
	var centre := support_visuel.global_position + (support_visuel.size / 2.0)
	lbl.global_position = centre - Vector2(50, 20)
	
	var tween := create_tween().set_parallel(true)
	tween.tween_property(lbl, "global_position:y", lbl.global_position.y - 45.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.9).set_delay(1.0)
	tween.chain().tween_callback(lbl.queue_free)

## ==============================================================================
## L'ANIMATION D'UNE CAPACITÉ (voir FicheCapacite.effet_visuel)
## ==============================================================================

## L'ANIMATION QUE LA CAPACITÉ A LIÉE : la petite scène est posée au centre de la cible, jouée si
## elle sait se jouer toute seule, puis effacée. Même mécanique que les chiffres flottants : ce que
## le joueur voit vit le temps de l'action, et rien ne reste ensuite.
##
## ⚠️ Le moteur ne connaît AUCUNE animation : il instancie la scène liée, lui dit « joue » quand elle
## est de ceux qui savent (des images animées, des particules, un lecteur d'animations) et la retire.
## C'est la scène qui décide de ce qu'on voit — le moteur n'a rien à savoir d'une explosion.
##
## Rend le nœud posé (null si la capacité n'a pas d'animation, ou si la cible n'est pas à l'écran) :
## c'est ce qui rend la fonction vérifiable.
func jouer_effet_visuel(cible: FicheEntite, cap: FicheCapacite) -> Node:
	if cap == null:
		return null
	var premier: Node = jouer_une_animation(cible, cap.effet_visuel)
	# ⭐⭐⭐ PLUSIEURS IMPACTS POUR UN MÊME SORT (16 déc. 2026, demande de l'auteur, ses mots : « Ajout d'un champ
	# int dans animation sous effet visuel (qui concerne le mode classique) -> nombre d'impacts (j'aimerais en mode
	# classique on puisse afficher plusieurs impacts avec un court délai entre eux sur certains sorts) -> défaut à 1
	# purement visuel bien sûr (un peu comme le nombre de projectiles en tactique) »).
	# ⚠️⚠️ PUREMENT VISUEL, ET IL FAUT QUE ÇA LE RESTE : le coup est DÉJÀ résolu quand on pose l'effet (les jets,
	# les dégâts et les états sont faits) — on ne fait donc que REJOUER la même scène, sans rien recompter. C'est le
	# pendant exact de `FicheCapacite.projectiles_par_cible`, que seul le plateau lit.
	# ⭐ ON REND LE PREMIER IMPACT, comme avant ce champ : c'est lui que l'appelant tient (et ce que les essais
	# mesurent), et un pouvoir à un seul impact ne change pas d'un iota.
	if cap.nombre_d_impacts > 1:
		_rejouer_les_impacts(cible, cap.effet_visuel, cap.nombre_d_impacts)
	return premier


## ⭐⭐ LA SUITE D'UN EFFET À PLUSIEURS IMPACTS — lancée SANS être attendue : un effet visuel ne doit retarder ni la
## résolution du coup, ni le texte qui l'annonce (voir `jouer_effet_visuel`, qui vient de poser le premier).
## ⚠️ Le premier impact est déjà posé : on n'en rejoue que `nombre - 1`.
## ⚠️⚠️ ON S'ARRÊTE SI L'ÉCRAN EST PARTI (`is_inside_tree`) : la coroutine survit à sa scène, et reposerait un effet
## sur un écran libéré — c'est par l'arbre, du reste, que passe le délai.
func _rejouer_les_impacts(cible: FicheEntite, scene: PackedScene, nombre: int) -> void:
	if scene == null or cible == null or not is_inside_tree():
		return
	for i in range(nombre - 1):
		await get_tree().create_timer(GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE).timeout
		if not is_inside_tree() or cible == null:
			return
		# ⭐⭐⭐ ET CHACUN EST DÉCALÉ (demande de l'auteur : « … de leur mettre de légers offsets après le premier
		# (premier centré et après un petit offset en x/y de 5 à 15 pixels pour commencer) ? »). Le PREMIER reste au
		# centre : c'est l'impact du sort. Les suivants se répartissent autour, sinon ils tomberaient tous l'un sur
		# l'autre et la répétition ne se lirait pas.
		_decaler_un_impact(jouer_une_animation(cible, scene))


## ⭐⭐⭐ LE PETIT DÉCALAGE D'UN IMPACT SUIVANT (16 déc. 2026). Entre les bornes réglées dans GameConstants, un peu
## dans les deux axes, avec un signe tiré au sort — de quoi lire une salve sans que rien ne sorte du portrait.
##
## ⚠️⚠️ SON PROPRE GÉNÉRATEUR, JAMAIS `randf()` : les tirages d'un combat sont sacrés (le dé `d20`, les jets d'un
## pouvoir — voir les essais d'ordre des dés), et un effet VISUEL n'a aucun droit de consommer la suite globale.
## Ce générateur ne sert qu'ici, à cet écart, et n'existe nulle part ailleurs.
func _decaler_un_impact(impact: Node) -> void:
	if impact == null:
		return
	var minimum := GameConstants.OFFSET_MIN_ENTRE_LES_IMPACTS_EN_CLASSIQUE
	var maximum := GameConstants.OFFSET_MAX_ENTRE_LES_IMPACTS_EN_CLASSIQUE
	var ecart := Vector2(
		_decalage_aleatoire.randf_range(minimum, maximum) * (1.0 if _decalage_aleatoire.randf() < 0.5 else -1.0),
		_decalage_aleatoire.randf_range(minimum, maximum) * (1.0 if _decalage_aleatoire.randf() < 0.5 else -1.0)
	)
	if impact is Node2D:
		(impact as Node2D).global_position += ecart
	elif impact is Control:
		(impact as Control).global_position += ecart


## ⭐⭐⭐ POSER UNE ANIMATION SUR UNE CIBLE, QUELLE QU'ELLE SOIT (16 déc. 2026) : c'est le corps de
## `jouer_effet_visuel`, sorti pour servir AUSSI le COUP D'ARME (voir `executer_attaque_arme`, qui lit
## `FicheItem.anim_standard` — ce champ existait depuis le 17 déc. et AUCUN code ne le lisait).
##
## ⚠️ UNE SEULE PORTE, comme partout dans ce projet : la position, l'échelle du réglage, le z_index, le jeu
## automatique et la libération valent donc pour les DEUX, au mot près — un objet qui se poserait autrement qu'une
## capacité serait deux vérités qui divergent au premier changement.
##
## ⭐ `vers` (optionnel) ORIENTE l'animation DE L'UN VERS L'AUTRE, dans la convention du projet : la scène porte sa
## direction naturelle (droite = 0) et on AJOUTE l'angle du geste. ⚠️ L'animation d'une CAPACITÉ n'est pas orientée
## (`vers` reste vide) : c'est une explosion posée sur sa cible, elle n'a pas de sens — et rien ne change pour elle.
func jouer_une_animation(cible: FicheEntite, scene: PackedScene, vers: FicheEntite = null) -> Node:
	if cible == null or scene == null:
		return null
	var support_visuel := _trouver_control_pour_entite(cible)
	if support_visuel == null:
		return null
	var animation: Node = scene.instantiate()
	if animation == null:
		return null

	# Posée sur l'ÉCRAN plutôt que dans le portrait de la cible : une explosion déborde du cadre, et
	# un portrait qui découpe ses enfants la couperait. Elle passe par-dessus tout le reste.
	add_child(animation)
	if animation is CanvasItem:
		(animation as CanvasItem).z_index = 100
		# ⭐⭐⭐ L'ÉCHELLE (16 déc. 2026, demande de l'auteur : « les animations en mode classique il faut les
		# grossir … un facteur x3 me semble pertinent »). Cet écran posait ses effets à leur taille native, là où
		# le plateau multiplie les siens (`ECHELLE_DES_EFFETS`) : d'où des impacts minuscules dans le corridor.
		# Le réglage vit dans GameConstants, avec le reste.
		# ⚠️ On MULTIPLIE la scale de la scène, on ne la remplace pas — c'est la façon dont le plateau fait la
		# sienne (`EffetsVisuels` : « noeud.scale *= Vector2(echelle, echelle) »), et un effet qui se donne déjà
		# une taille garde donc la sienne, proportionnellement.
		if not is_equal_approx(GameConstants.ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE, 1.0):
			(animation as CanvasItem).scale *= Vector2.ONE * GameConstants.ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE

	# ⭐⭐⭐ LA VITESSE (17 déc. 2026, demande de l'auteur : « allonger un peu les animations (elles le sont déjà en
	# tactique je crois) »). ⚠️⚠️ ON PASSE PAR LA RÈGLE PARTAGÉE (`EffetsVisuels.regler_la_vitesse`) : c'est celle du
	# plateau, et elle sait ralentir une animation d'images, un lecteur d'animations et des particules — l'écrire ici
	# à nouveau, ce serait deux règles à faire diverger. Le réglage vit dans GameConstants.
	# ⚠️ AVANT DE JOUER (`play`, plus bas) : la vitesse se pose sur l'animation, et l'ordre inverse laisserait la
	# première trame à l'ancienne cadence.
	var vitesse := GameConstants.VITESSE_DES_ANIMATIONS_EN_CLASSIQUE
	EffetsVisuels.regler_la_vitesse(animation, vitesse)
	var centre := support_visuel.global_position + (support_visuel.size / 2.0)
	if animation is Node2D:
		(animation as Node2D).global_position = centre
	elif animation is Control:
		(animation as Control).global_position = centre

	# ⭐⭐ L'ORIENTATION, QUAND ON SAIT VERS QUOI (voir `vers` dans la documentation ci-dessus) : un coup d'arme
	# part de l'attaquant et tombe sur le défenseur, donc il se tourne — une épée qui balaie vers la droite sur une
	# cible à gauche serait un mensonge. ⚠️ La convention est celle de tout le projet : on AJOUTE l'angle, on
	# n'écrase pas la direction naturelle de la scène.
	if vers != null and animation is Node2D:
		var son_support := _trouver_control_pour_entite(vers)
		if son_support != null:
			var direction := son_support.global_position + (son_support.size / 2.0) - centre
			if not direction.is_zero_approx():
				(animation as Node2D).rotation += direction.angle()

	# Elle se joue toute seule quand elle sait le faire ; sinon elle s'affiche, c'est tout.
	if animation is AnimatedSprite2D:
		# Sans `autoplay`, un AnimatedSprite2D ne démarre pas : on joue sa première animation.
		var images := animation as AnimatedSprite2D
		if images.sprite_frames != null:
			var noms := images.sprite_frames.get_animation_names()
			if noms.size() > 0:
				images.play(noms[0])
	elif animation is CPUParticles2D:
		(animation as CPUParticles2D).restart()
	elif animation is GPUParticles2D:
		(animation as GPUParticles2D).restart()
	elif animation is AnimationPlayer:
		var lecteur := animation as AnimationPlayer
		var animations := lecteur.get_animation_list()
		if animations.size() > 0 and not lecteur.is_playing():
			lecteur.play(animations[0])

	# ⭐⭐⭐ LES GESTES SE VOIENT AUSSI CHEZ LES CRÉATURES (17 déc. 2026) : cette porte reçoit TOUTES les animations
	# posées sur une créature — le coup d'arme (`vers` = l'attaquant, voir `executer_attaque_arme`) comme le pouvoir
	# (`cible` = la victime, voir `jouer_effet_visuel`). On s'en sert donc AUSSI pour l'état : celle qui encaisse joue
	# sa douleur (ou sa mort, si l'appelant sait déjà qu'elle est tombée), et celui qui frappe joue son attaque.
	# ⚠️ UNE VIGNETTE DE HÉROS SUIT LA MÊME RÈGLE QUE LES EMPLACEMENTS : elle EST l'image de combat d'un héros
	# (voir `_animer_l_entite`), et hors combat — le bandeau du donjon — elle ne joue jamais rien.
	_animer_l_entite(cible, &"die" if not cible.est_vivant() else &"hurt")
	if vers != null:
		_animer_l_entite(vers, &"attack")

	# Un effet visuel n'est PAS un état : il ne laisse rien derrière lui.
	# ⚠️⚠️ LA CAPTURE EST RANGÉE DANS UNE BOÎTE, ET C'EST INDISPENSABLE (mesuré le 7 janv. 2027) : ce
	# `SceneTreeTimer` vit dans L'ARBRE, pas dans l'écran — il finit donc sa course même quand le combat s'en va, et
	# la lambda qu'il rappelle capture l'animation. Une capture d'objet LIBÉRÉ fait crier le moteur
	# (« Lambda capture at index 0 was freed. Passed "null" instead. ») AVANT même que le corps du rappel ne teste
	# `is_instance_valid` : c'est la CAPTURE qui est invalidée, pas le nœud qu'on lit — c'est exactement la leçon que
	# `EffetsVisuels.jouer` applique depuis le 16 déc. 2026 avec `bind_node`, et qui manquait ici (un SceneTreeTimer
	# n'a pas de `bind_node`, contrairement à un Tween).
	# ⚠️⚠️ ET LE CAS N'EST PAS THÉORIQUE : c'est CE cri qui faisait rougir l'essai du ciblage classique une fois sur
	# deux — six fois de suite dans le journal de la suite entière — quand un écran d'essai se libérait en pleine
	# volée.
	# ⚠️ Une variable ordinaire gardée dans un tableau n'est PAS une capture d'objet : l'animation libérée y devient
	# simplement non valide, ce que la garde du dessous attendait déjà. Vérifié sur une sonde : capture directe →
	# « Lambda capture at index 0 was freed » ; capture dans une boîte → rien du tout.
	var effet_suivi: Array = [animation]
	var fin := get_tree().create_timer(DUREE_EFFET_VISUEL)
	fin.timeout.connect(func() -> void:
		var effet: Variant = effet_suivi[0]
		if is_instance_valid(effet):
			effet.queue_free()
	)
	return animation

func _trouver_control_pour_entite(entite: FicheEntite) -> Control:
	var idx_joueur := equipe_joueurs.find(entite)
	if idx_joueur != -1 and idx_joueur < portraits_joueurs.size():
		return portraits_joueurs[idx_joueur]
	# ⭐⭐⭐ UN ALLIÉ INVOQUÉ N'A PAS D'EMPLACEMENT À LUI (21 déc. 2026) : il vit dans une CARTE de la rangée des
	# héros — celle que `_allie_montre` désigne —, et c'est donc là que tombent ses chiffres et ses impacts : le seul
	# endroit de l'écran qui le montre. ⚠️ Cette porte doit répondre la MÊME chose que l'affichage, sinon la créature
	# serait fantôme : ses coups partiraient d'une carte et ses dégâts tomberaient sur une autre.
	if entite != null and entite == _allie_montre():
		var carte := equipe_joueurs.size()
		if carte < portraits_joueurs.size():
			return portraits_joueurs[carte]
	for i in range(slot_vers_groupe.size()):
		if slot_vers_groupe[i] != null and entite in slot_vers_groupe[i].membres:
			return slots_visuels[i]
	return null


## ⭐⭐⭐ L'ALLIÉ QUE LA RANGÉE DES HÉROS MONTRE, s'il y en a un (21 déc. 2026 — voir
## `_mettre_a_jour_affichage_equipe` et `_trouver_control_pour_entite`, qui doivent répondre la MÊME chose : une
## créature dont les impacts ne tombent pas sur sa propre carte serait une créature fantôme).
##
## ⚠️ UN EMPLACEMENT D'ALLIÉ MONTRE TOUJOURS SON PREMIER VIVANT (21 déc. 2026) : la même règle qu'un emplacement de
## monstres (`GroupeEnnemis.get_premier_vivant`), et à défaut le DERNIER membre, dont on montre la carcasse comme
## celle d'un héros tombé. ⚠️ Avec un GROUPE d'alliés (voir `groupe_des_allies`), c'est le leader qui porte la carte :
## ses frères de bande se battent et jouent leur tour, mais la rangée des héros n'a qu'une carte à leur prêter.
func _allie_montre() -> FicheEntite:
	var tous := les_allies_invoques()
	if tous.is_empty():
		return null
	for allie in tous:
		if allie != null and allie.est_vivant():
			return allie
	return tous[tous.size() - 1]

func _generer_ordre_initiative() -> Array[FicheEntite]:
	var tous: Array[FicheEntite] = []
	tous.append_array(equipe_joueurs.filter(func(j): return j != null and j.est_vivant()))
	tous.append_array(_get_tous_monstres_vivants())
	# ⭐⭐⭐ LES ALLIÉS INVOQUÉS SONT DE LA MANCHE, EUX AUSSI (21 déc. 2026) : sans cette ligne, une créature appelée
	# en plein combat se tiendrait là, décor vivant, jusqu'à la fin — sans jamais jouer.
	# ⚠️ ILS S'AJOUTENT À LA FIN, APRÈS LES MONSTRES : c'est la même retenue que la grille, où une créature née en
	# cours de route passe après tout le monde (elle n'a pas été déployée). ⚠️ Et c'est AUSSI ce qui garde les jets
	# d'initiative des autres INTACTS : ils sont tirés avant, dans le même ordre qu'avant.
	tous.append_array(les_allies_vivants())

	# ⭐⭐⭐ LA RÈGLE A DÉMÉNAGÉ (13 déc. 2026) : le jet par système, l'Agilité maximale calculée une fois pour
	# tout le combat et le tri du plus vif au plus lent vivent maintenant dans `ReglesTactiques.ordre_initiative`,
	# parce que le combat tactique qui arrive doit jouer EXACTEMENT la même file — pas une qui y ressemble.
	# ⚠️ Ce que cet écran garde, c'est ce que lui seul sait : qui est en jeu (la troupe vivante et les monstres
	# vivants de la rencontre). Le calcul, lui, est ailleurs, en un seul endroit.
	return ReglesTactiques.ordre_initiative(tous, regles)

func _verifier_fin_combat() -> bool:
	var joueurs_vivants := equipe_joueurs.filter(func(j): return j != null and j.est_vivant())
	if joueurs_vivants.is_empty():
		etat_actuel = EtatCombat.DEFAITE
		_cacher_toute_ui_commande()
		_afficher_ecran_fin_combat(false, [])
		return true
		
	var ennemis_vivants := groupes_ennemis.any(func(g): return not g.est_elimine())
	if not ennemis_vivants:
		etat_actuel = EtatCombat.VICTOIRE
		_cacher_toute_ui_commande()
		_afficher_ecran_fin_combat(true, joueurs_vivants)
		return true
		
	return false

func _afficher_ecran_fin_combat(victoire: bool, survivants: Array[FicheEntite], has_fled: bool = false) -> void:
	# ⭐⭐⭐ LA FIN D'UNE RENCONTRE, EN UN SEUL GESTE (21 déc. 2026) : les états et les effets TEMPORAIRES
	# s'effacent (le RemoveTemporaryStatus du classeur — le sommeil, un sceau, une défense, les états de
	# script), les durées écrites EN ROUNDS passent à l'horloge de la partie, et la rencontre y ajoute ses
	# MINUTES_COMBAT. La règle vit dans FinDeCombat.clore_la_rencontre, que l'écran tactique appelle aussi.
	# Le point de passage reste unique : les trois fins (défaite, victoire, fuite) arrivent toutes ici.
	FinDeCombat.clore_la_rencontre(equipe_joueurs)
	var overlay := CenterContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 200
	add_child(overlay)

	var panneau := PanelContainer.new()
	panneau.custom_minimum_size = Vector2(480, 300)
	overlay.add_child(panneau)
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.96)
	style.border_color = Color.GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panneau.add_theme_stylebox_override("panel", style)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panneau.add_child(margin)
	
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	
	var titre := Label.new()
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 24)
	vbox.add_child(titre)
	
	var details := Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(details)
	
	var btn_continuer := Button.new()
	btn_continuer.custom_minimum_size = Vector2(0, 40)
	vbox.add_child(btn_continuer)
	
	if victoire:
		titre.text = "VICTOIRE !"
		titre.add_theme_color_override("font_color", Color.GOLD)

		# ⭐⭐⭐ LES GAINS SE CALCULENT AILLEURS, ET C'EST TOUT L'INTÉRÊT (14 déc. 2026) : la cinquantaine de lignes
		# qui vivait ici — expérience partagée entre les survivants, montées de niveau, butin du lieu, dépouilles
		# de chaque créature, or, et le drapeau qui ouvre le butin d'un point d'intérêt — vit maintenant dans
		# FinDeCombat, UNE SEULE FOIS pour tout le jeu : l'écran tactique a besoin exactement de la même chose, et
		# deux copies auraient divergé au premier réglage. Ici, on ne fait plus que LIRE le rapport et le montrer.
		var ennemis: Array[FicheEntite] = []
		for groupe in groupes_ennemis:
			for monstre in groupe.membres:
				if monstre != null:
					ennemis.append(monstre)
		var rapport := FinDeCombat.terminer(ennemis, survivants, true)

		# ⚠️ L'ÉCRAN GARDE SA RESPIRATION : une ligne vide après l'expérience, comme avant. Le rapport range
		# l'expérience EN PREMIER quand il y en a une (voir RapportDeFin.lignes) — c'est ce qui permet de la
		# retrouver sans rien savoir des autres lignes, et sans recopier ici une seule de ses phrases.
		var texte_bilan := ""
		for i in range(rapport.lignes.size()):
			texte_bilan += rapport.lignes[i]
			texte_bilan += "\n\n" if i == 0 and rapport.xp_par_survivant > 0 else "\n"

		details.text = texte_bilan
		btn_continuer.text = "Continuer l'exploration"
		btn_continuer.pressed.connect(func():
			GameState.fond_combat_texture = null # Nettoie la capture
			# ⭐⭐⭐ UN ESSAI NE S'ENREGISTRE JAMAIS (règle de l'auteur, 22 déc. 2026 — voir
			# FinDeCombat.faut_enregistrer, qui porte la raison et la preuve).
			if FinDeCombat.faut_enregistrer(GameState.scene_retour_combat):
				GameState.sauvegarder_partie()
			get_tree().change_scene_to_file(GameState.scene_retour_combat)
		)
	elif has_fled:
		titre.text = "L'EQUIPE EST PARVENUE A FUIR !"
		titre.add_theme_color_override("font_color", Color.DARK_SALMON)
		details.text = "Peu importe l'honneur, seule la survie compte..."
		btn_continuer.text = "Continuer l'exploration"
		btn_continuer.pressed.connect(func():
			GameState.fond_combat_texture = null # Nettoie la capture
			# ⭐⭐⭐ UN ESSAI NE S'ENREGISTRE JAMAIS, la fuite comprise (voir FinDeCombat.faut_enregistrer).
			if FinDeCombat.faut_enregistrer(GameState.scene_retour_combat):
				GameState.sauvegarder_partie()
			get_tree().change_scene_to_file(GameState.scene_retour_combat)
		)
	else:
		titre.text = "L'EQUIPE A ETE VAINCUE..."
		titre.add_theme_color_override("font_color", Color.CRIMSON)
		details.text = "Votre équipe a été décimée dans les profondeurs du donjon..."
		# ⭐ UN ESSAI DE L'ARÈNE SE TERMINE AUSSI DANS L'ARÈNE : comme la victoire et la fuite, la
		# défaite renvoie là d'où le combat a été lancé. Partout ailleurs la règle du jeu ne bouge
		# pas : une défaite ramène en ville, et l'équipe est rappelée à l'auberge juste en dessous.
		var retour := _scene_de_retour_apres_defaite()
		btn_continuer.text = "Retourner à l'arène" if retour == GameConstants.DEBUG_COMBAT \
			else "Retourner en ville"
		btn_continuer.pressed.connect(func():
			# Le rappel à l'auberge n'a de sens que pour une vraie partie : dans un essai, l'équipe
			# est celle de l'arène, et rien de tout cela ne doit toucher la partie en cours.
			if retour == GameConstants.TOWN_HUB and GameState.equipe_active != null:
				GameState.equipe_active.position_donjon = Vector2i.ZERO
				GameState.rappeler_a_auberge(GameState.equipe_active)
			# ⭐⭐⭐ UN ESSAI NE S'ENREGISTRE JAMAIS, la défaite comprise (voir FinDeCombat.faut_enregistrer).
			if FinDeCombat.faut_enregistrer(retour):
				GameState.sauvegarder_partie()
			get_tree().change_scene_to_file(retour)
		)


## OÙ RENVOIE UNE DÉFAITE : là d'où le combat a été lancé quand c'est un ESSAI DE L'ARÈNE (on y
## relance une manche tout de suite), et en ville autrement.
##
## ⭐⭐ LA RÈGLE A DÉMÉNAGÉ (14 déc. 2026) : elle vit maintenant dans FinDeCombat, avec le reste de ce qu'une
## fin de combat sait faire — l'écran tactique a besoin exactement de la même, et deux copies auraient divergé
## au premier changement. Cet écran garde sa porte d'entrée, parce que son propre filet l'appelle
## (test_la_defaite_renvoie_a_l_arene) : c'est lui qui prouve que le comportement n'a pas bougé d'un pouce.
func _scene_de_retour_apres_defaite() -> String:
	return FinDeCombat.scene_de_retour_apres_defaite()


## Renvoie le nom d'une entité coloré en BBCode pour le journal : vert pour les
## héros de l'équipe active, bleu/cyan pour les monstres, blanc si on ne sait pas
## de quel camp il s'agit.
func _nom_colore(entite: FicheEntite) -> String:
	if entite == null:
		return "quelqu'un"

	# ⭐⭐ LA COULEUR VIENT DE LA PALETTE UNIQUE (voir GameConstants.colorer_un_nom) : c'est ce qui fait qu'un
	# sort, un piège et un coup d'épée nomment les gens de la même façon. ⚠️ Qui n'est ni un héros ni un monstre
	# garde le blanc de toujours — le cas n'a pas changé, et la palette ne le connaît pas.
	if entite in equipe_joueurs or _est_un_allie_invoque(entite):
		return GameConstants.colorer_un_nom(entite.nom, true)
	if _est_un_monstre(entite):
		return GameConstants.colorer_un_nom(entite.nom, false)
	return GameConstants.colorer_une_ligne(entite.nom, Color.WHITE)

func _est_un_monstre(entite: FicheEntite) -> bool:
	for groupe in groupes_ennemis:
		if entite in groupe.membres:
			return true
	return false


## ⭐⭐⭐ UN ALLIÉ INVOQUÉ PAR LA TROUPE (21 déc. 2026) : ni un héros — il n'est pas dans `equipe_joueurs`, qui EST la
## partie elle-même — ni un monstre, dont il porte pourtant la fiche. C'est une créature DE NOTRE CÔTÉ, appelée par
## un sort et rangée dans l'emplacement d'allié (voir `groupe_des_allies`).
##
## ⚠️⚠️ C'EST ICI QUE LE COULOIR APPREND À AVOIR UN CAMP (21 déc. 2026) : la grille a `plateau.camp_de`, mais le
## couloir n'a jamais eu besoin d'autre chose que « la troupe d'un côté, les monstres de l'autre ». Il en faut un
## maintenant, pour la seule créature qui se bat du côté des héros sans en être une.
func _est_un_allie_invoque(entite: FicheEntite) -> bool:
	return entite != null and les_allies_invoques().has(entite)


## ⭐⭐⭐ QUI EST EN FACE DE CE COMBATTANT (21 déc. 2026) : la troupe pour une créature, les MONSTRES pour un allié
## invoqué. C'est LA porte que l'IA interroge pour savoir qui elle attaque — sans elle, un allié invoqué se
## battrait contre ceux qu'il est venu aider.
##
## ⚠️⚠️ POUR UNE CRÉATURE, C'EST `equipe_joueurs` TELLE QU'ELLE EST, LES MORTS COMPRIS, exactement comme avant le
## 21 déc. 2026 : c'est `IaDeMonstre.cible_ponderee_dans` qui écarte les morts, et l'argument ne doit pas changer
## d'un cheveu — l'ordre des tirages d'un tour est sacré (voir test_ai_bit.gd). ⚠️ Les alliés invoqués s'y AJOUTENT,
## à la fin : quand il n'y en a pas, la liste est celle d'hier, au même rang près.
func _adversaires_de(combattant: FicheEntite) -> Array[FicheEntite]:
	var vises: Array[FicheEntite] = []
	if _est_un_allie_invoque(combattant):
		return _get_tous_monstres_vivants()
	vises.append_array(equipe_joueurs)
	vises.append_array(les_allies_vivants())
	return vises


## ⭐⭐⭐ LES SIENS (21 déc. 2026) : les créatures de sa rencontre pour un monstre, la TROUPE et ses autres invoqués
## pour un allié invoqué. C'est la réponse à « qui est-ce que je soigne, qui est-ce que j'épargne » — voir
## `_resoudre_cibles_pour_monstre` et `_le_plus_blesse_de_son_cote`.
func _les_siens_de(combattant: FicheEntite) -> Array[FicheEntite]:
	if not _est_un_allie_invoque(combattant):
		return _get_tous_monstres_vivants()
	var siens: Array[FicheEntite] = []
	for membre in equipe_joueurs:
		if membre != null and membre.est_vivant():
			siens.append(membre)
	for allie in les_allies_vivants():
		if allie != combattant:
			siens.append(allie)
	return siens


## CE QU'UN COMBATTANT PEUT FRAPPER DE SES COUPONS (voir `calculer_action_ia`) : ses adversaires, moins ce qui se
## cache — mais la discrétion est l'affaire de la TROUPE, les créatures ne se cachent pas.
##
## ⚠️⚠️ LES ALLIÉS INVOQUÉS SONT ATTAQUABLES (21 déc. 2026) : sans cette ligne, une créature ne pourrait jamais
## toucher la créature qu'un héros a appelée — elle ne la verrait même pas. Ils s'ajoutent APRÈS le filtre, et quand
## il n'y en a pas, la liste est celle d'hier.
func _les_visibles_pour(monstre: FicheEntite) -> Array[FicheEntite]:
	if _est_un_allie_invoque(monstre):
		return _get_tous_monstres_vivants()
	var visibles := Discretion.filtrer_les_ciblables(equipe_joueurs)
	visibles.append_array(les_allies_vivants())
	return visibles


## LE PLUS BLESSÉ DES SIENS (voir `_les_siens_de`), sous un seuil de PV : c'est la porte de SOIN de l'IA.
##
## ⚠️ POUR UNE CRÉATURE, C'EST `_trouver_monstre_blesse` À LA LETTRE — la liste des groupes dans le même ordre, donc
## le même dé : c'est ce qui garde les tours des monstres identiques à ceux d'hier. Pour un allié invoqué, ce sont
## les héros et ses pareils : un cas neuf, donc un dé neuf, et rien à préserver.
func _le_plus_blesse_de_son_cote(lanceur: FicheEntite, seuil_pct: float) -> FicheEntite:
	if not _est_un_allie_invoque(lanceur):
		return _trouver_monstre_blesse(seuil_pct)
	return IaDeMonstre.allie_le_plus_blesse(_les_siens_de(lanceur), seuil_pct)

## Renvoie le nom d'une capacité (sort, compétence, don) coloré pour le journal.
##
## ⭐⭐⭐ LE NOM VIENT DE `JournalDeCombat.nom_de_capacite` : c'est lui qui porte la couleur de la palette et le mot
## de toujours quand la capacité n'a pas de nom (« une capacité inconnue »). Le plateau tactique nomme donc les
## pouvoirs de la même façon, sans une deuxième définition.
func _capacite_coloree(cap: FicheCapacite) -> String:
	return JournalDeCombat.nom_de_capacite("" if cap == null else cap.nom)

## Journal de combat : ajoute une ligne à l'historique (RichTextLabel).
## Le message peut déjà contenir ses propres balises BBCode, on l'enveloppe
## simplement dans une balise de couleur pour l'afficher.
##
## ⭐⭐⭐ ET LA LIGNE PART AUSSI DANS LA CONSOLE (restauré le 17 déc. 2026 — retour de l'auteur : « avant j'avais
## le log du combat qui sortait dans la console maintenant plus rien : dès que je quitte, plus aucune trace du
## coup »). ⚠️ ELLE Y ÉTAIT, et le commit 732f5aa (10 déc.) l'a retirée parce qu'elle partait à CHAQUE ligne du
## journal : l'auteur la réclame aujourd'hui, et il a raison — dans un jeu où un monstre qui ne fait rien laisse
## le joueur sans explication, la console est la seule trace qu'on puisse relire après coup.
## ⚠️ La forme est celle d'avant, au mot près (« [COMBAT] … », sans les balises BBCode) : l'écran TACTIQUE, lui,
## n'a jamais cessé d'imprimer (voir combat_tactical.gd, `_dire`) — les deux écrans se lisent donc pareil.
func _log(msg: String, couleur: Color = Color.WHITE) -> void:
	if rich_log != null:
		# On plafonne l'historique pour ne pas accumuler des milliers de lignes en mémoire
		while rich_log.get_paragraph_count() > LOG_LIGNES_MAX:
			rich_log.remove_paragraph(0)
		rich_log.append_text("[color=#%s]%s[/color]\n" % [couleur.to_html(false), msg])
	print("[COMBAT] " + _sans_bbcode(msg))


## Retire les balises BBCode : garde les print() de la console lisibles
func _sans_bbcode(texte: String) -> String:
	if _regex_bbcode == null:
		_regex_bbcode = RegEx.new()
		_regex_bbcode.compile("\\[/?[a-zA-Z][^\\]]*\\]")
	return _regex_bbcode.sub(texte, "", true)


static var _regex_bbcode: RegEx # Compilée à la première utilisation (nettoyage des balises BBCode)

# --- ÉVÉNEMENTS DES BOUTONS D'ACTION ---

func _on_btn_attaquer_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if not _verifier_l_action_standard_du_planificateur():
		return
	var perso := equipe_joueurs[index_joueur_en_saisie]
	var portee: int = perso.attaquer_avec_arme().portee
	var cibles_valides := get_groupes_ciblables(portee)
	
	if cibles_valides.is_empty():
		_log("Aucune cible à portée de l'arme de %s !" % _nom_colore(perso))
		return

	# ⭐⭐ UNE SEULE CIBLE POSSIBLE : ELLE EST CHOISIE POUR LE JOUEUR (demande de l'auteur). C'est le cas
	# le plus fréquent — une mêlée à un seul groupe — et le clic n'y apportait rien qu'une confirmation.
	#
	# ⚠️ Cela ne concerne QUE la planification du joueur : cette fonction est celle du tour d'un héros
	# (l'IA des monstres passe par _resoudre_action_monstre), donc « on contrôle la cible » est vrai par
	# construction. L'ordre part exactement comme au clic (voir _on_slot_monstre_input), et la portée
	# est déjà acquise : le groupe vient de get_groupes_ciblables, qui ne rend que le joignable.
	if cibles_valides.size() == 1:
		_log("%s attaque la seule cible à portée." % _nom_colore(perso))
		enregistrer_ordre_joueur({ "type": "ATTAQUE", "groupe_cible": cibles_valides[0] })
		return

	capacite_en_cours_de_ciblage = null
	_changer_mode_ui(ModeUI.CIBLE_ENNEMI)
	_surligner_groupes_ciblables(portee)
	_log("Choisissez un groupe ennemi à attaquer (Clic droit pour annuler).")

func _on_btn_magie_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if mode_ui_actuel == ModeUI.CHOIX_SORT:
		_changer_mode_ui(ModeUI.MENU_PRINCIPAL)
		return
	_remplir_liste_sorts(equipe_joueurs[index_joueur_en_saisie])
	_changer_mode_ui(ModeUI.CHOIX_SORT)


## ⭐⭐⭐ LE MENU « COMPÉTENCES & APTITUDES » (demande de l'auteur, 18 déc. 2026 : « Compétences & Aptitudes » entre les
## sorts et les objets, et « Se cacher » devient une option de ce menu-là).
##
## ⚠️⚠️ LE BOUTON DE LA CACHETTE N'EST PAS SUPPRIMÉ, IL A DÉMÉNAGÉ : il garde son mot, son icône et son gestionnaire
## (`_on_btn_cacher_pressed`), et c'est l'entrée du menu qui l'appelle. Rien d'autre n'a bougé dans « se cacher » — ni
## ses conditions, ni son jet, ni sa résolution en fin de manche.
##
## ⭐ LA FENÊTRE EST CONSTRUITE EN CODE, COMME CELLE DU PLATEAU TACTIQUE : elle ne vit pas dans la scène, donc l'auteur
## peut renommer ses boutons sans la casser, et il n'y a qu'une ligne à changer pour la déplacer.
func _preparer_le_menu_des_aptitudes() -> void:
	menu_aptitudes = PopupMenu.new()
	menu_aptitudes.name = "MenuAptitudes"
	menu_aptitudes.id_pressed.connect(_on_aptitude_selectionnee)
	add_child(menu_aptitudes)


## ⭐⭐⭐ CE QUE LE MENU CONTIENT : l'écran ne le décide pas, il le DEMANDE à la règle partagée
## (`ActionsDeCombat.aptitudes_possibles`), exactement comme le plateau tactique. Aujourd'hui une seule entrée — se
## cacher. ⚠️ Le jour où les aptitudes de classe arriveront, elles se rangeront là sans que cette fonction change.
func _remplir_le_menu_des_aptitudes(perso: FicheEntite) -> Array:
	_entrees_des_aptitudes.clear()
	if menu_aptitudes != null:
		menu_aptitudes.clear()
	for action in ActionsDeCombat.aptitudes_possibles(perso):
		var index := _entrees_des_aptitudes.size()
		if menu_aptitudes != null:
			menu_aptitudes.add_item(_libelle_d_une_aptitude(action, perso), index)
			# ⭐⭐⭐ L'ICÔNE DE L'ENTRÉE, QUAND LA FICHE EN PORTE UNE (demande de l'auteur, 18 déc. 2026) : la question
			# se pose à LA RÈGLE PARTAGÉE, comme sur le plateau tactique — les deux sous-menus ne peuvent donc pas
			# répondre deux choses différentes. Vide = pas d'image, et l'entrée reste un mot, comme les sorts.
			var icone: Texture2D = ActionsDeCombat.icone_de(action)
			if icone != null:
				menu_aptitudes.set_item_icon(index, icone)
			# ⚠️ « indisponible » plutôt que RIEN : c'est le partage du plateau tactique, et l'auteur voit ainsi que
			# l'action existe mais que le moment ne s'y prête pas — il ne se demande pas si le menu l'a oubliée.
			menu_aptitudes.set_item_disabled(
				index, not bool(action["utilisable"]) or not _entree_est_payable_en_classique(perso, action)
			)
		_entrees_des_aptitudes.append(action)
	return _entrees_des_aptitudes


## Le mot d'une aptitude : celui de SA FICHE (`FicheCapacite.nom`) — depuis qu'elle vient du catalogue (18 déc. 2026),
## c'est la donnée qui nomme l'action, et non plus le bouton qui la portait.
##
## ⭐⭐⭐ ET LE COÛT DANS LE LIBELLÉ, COMME PARTOUT AILLEURS DANS CE PROJET : c'est la porte partagée
## (`FicheEntite.get_cout_texte`) qui répond — la même que celle du plateau tactique et de la liste des sorts d'ici.
## Les deux écrans habillent donc une aptitude du même mot, et l'auteur lit « Se cacher (à volonté) » des deux côtés.
func _libelle_d_une_aptitude(action: Dictionary, perso: FicheEntite) -> String:
	var cap: FicheCapacite = action["capacite"]
	if cap == null:
		return ""
	var cout: String = perso.get_cout_texte(cap) if perso != null else ""
	return cap.nom if cout.is_empty() else "%s (%s)" % [cap.nom, cout]


func _on_btn_aptitudes_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if index_joueur_en_saisie >= equipe_joueurs.size(): return
	var perso := equipe_joueurs[index_joueur_en_saisie]
	if perso == null or menu_aptitudes == null:
		return
	if _remplir_le_menu_des_aptitudes(perso).is_empty():
		_log("%s n'a aucune compétence à mettre en œuvre." % _nom_colore(perso))
		return
	menu_aptitudes.position = (
		Vector2i(btn_aptitudes.global_position) + Vector2i(0, int(btn_aptitudes.size.y) + 4)
	)
	menu_aptitudes.popup()


## Ce que le joueur a désigné : `id_pressed` rend l'INDEX posé en remplissant la liste. ⚠️ ON NE REFAIT PAS ICI CE QUE
## L'ACTION SAIT FAIRE : on demande au CARREFOUR ce que le patron de l'aptitude produit (`PatronsDeCapacite`), puis
## on appelle le gestionnaire de l'écran pour ce type-là — celui-là même que son bouton appelait avant. ⭐ Le couloir
## garde donc sa façon de faire (il enregistre un ordre, résolu en fin de manche) et le plateau la sienne : c'est la
## seule chose qui appartient vraiment à un écran.
##
## ⚠️⚠️ UN PATRON QUE LE MOTEUR NE CONNAÎT PAS LE DIT, il ne fait pas semblant : le joueur lit pourquoi rien ne part.
## Un clic accepté qui ne produit rien se lit comme un jeu cassé (la leçon du 13 déc. 2026).
func _on_aptitude_selectionnee(index: int) -> void:
	if index < 0 or index >= _entrees_des_aptitudes.size(): return
	var capacite: FicheCapacite = _entrees_des_aptitudes[index]["capacite"]
	if capacite == null:
		return
	if PatronsDeCapacite.type_d_ordre(capacite) == ActionsDeCombat.CACHETTE:
		var perso := _le_planificateur_actif()
		if perso == null:
			return
		if not _entree_est_payable_en_classique(perso, _entrees_des_aptitudes[index]):
			_log("%s n'a plus d'%s pour « %s » ce tour-ci." % [
				_nom_colore(perso),
				ActionsDeCombat.nom_du_type_action(capacite.type_action).to_lower(),
				capacite.nom
			])
			return
		if Discretion.est_cache(perso):
			_log("%s est déjà dans l'ombre." % _nom_colore(perso))
			return
		# ⭐⭐⭐⭐⭐ L'APTITUDE DÉCLARE SON PROPRE TYPE D'ACTION (11 janv. 2027) : l'ordre porte donc le type de la
		# fiche (« Se cacher » reste STANDARD par défaut), et c'est lui qui sera payé et vérifié à l'exécution.
		enregistrer_ordre_joueur({
			"type": ActionsDeCombat.CACHETTE,
			"capacite": capacite,
			"type_action": capacite.type_action,
		})
		return
	_log("« %s » reste sans effet : son patron n'est pas encore écrit." % capacite.nom)


## ⭐ LES OBJETS DU SAC : ce que le personnage peut SERVIR — la potion, la dynamite, l'antidote
## (voir FicheEntite.get_utilisations_disponibles). Même liste et même ciblage que les sorts ; seul le
## paiement change, puisque c'est l'OBJET qui paie, et qu'il disparaît en servant.
func _on_btn_objet_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if mode_ui_actuel == ModeUI.CHOIX_OBJET:
		_changer_mode_ui(ModeUI.MENU_PRINCIPAL)
		return
	_remplir_liste_objets(equipe_joueurs[index_joueur_en_saisie])
	_changer_mode_ui(ModeUI.CHOIX_OBJET)

## ⭐ S'ÉQUIPER EN COMBAT, AU PRIX DU TOUR : la fiche du personnage actif s'ouvre en mode
## ÉQUIPEMENT SEUL (voir PopupFichePerso.ouvrir) — la même fiche qu'à la taverne, mais réduite au
## matériel : ni montée de niveau, ni don d'objet au milieu d'une mêlée.
##
## Le tour se paie SI QUELQUE CHOSE A CHANGÉ : la fiche applique les objets au clic et nous le dit
## par son signal `fiche_modifiee`. Refermer sans rien toucher ne coûte donc rien — on a seulement
## regardé son sac. Quand il y a bien eu changement, l'ordre « EQUIPER » est enregistré comme les
## autres, et c'est l'exécution du round qui le raconte (voir _resoudre_action_joueur).
func _on_btn_equiper_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION or _equipement_en_cours:
		return
	if popup_fiche_perso == null or index_joueur_en_saisie >= equipe_joueurs.size():
		return
	if not _verifier_l_action_standard_du_planificateur():
		return

	var perso := equipe_joueurs[index_joueur_en_saisie]
	if perso == null:
		return

	_equipement_en_cours = true
	_equipement_modifie = false
	_equipement_pour = perso
	popup_fiche_perso.fiche_modifiee.connect(_sur_equipement_modifie)
	popup_fiche_perso.visibility_changed.connect(_sur_equipement_ferme)
	# La fiche recouvre le menu : on le cache le temps qu'elle est ouverte, sinon un clic sur
	# « Défense » pendant qu'on regarde son sac enregistrerait deux ordres pour deux personnages.
	_cacher_toute_ui_commande()
	popup_fiche_perso.ouvrir(perso, false, true)
	_log("Équipement de %s : chaque objet changé coûtera son tour." % _nom_colore(perso))


## La fiche a modifié quelque chose (équiper, retirer…) : c'est ce qui fera payer le tour.
func _sur_equipement_modifie() -> void:
	_equipement_modifie = true


## La fiche s'est refermée : si l'on y a changé quelque chose, le tour est dépensé. Si le
## personnage a changé entre-temps (l'ordre a été donné autrement), on ne consomme rien de plus.
func _sur_equipement_ferme() -> void:
	if not _equipement_en_cours or popup_fiche_perso.visible:
		return

	_equipement_en_cours = false
	popup_fiche_perso.fiche_modifiee.disconnect(_sur_equipement_modifie)
	popup_fiche_perso.visibility_changed.disconnect(_sur_equipement_ferme)

	var meme_personnage := (
		etat_actuel == EtatCombat.PLANIFICATION
		and index_joueur_en_saisie < equipe_joueurs.size()
		and equipe_joueurs[index_joueur_en_saisie] == _equipement_pour
	)
	if _equipement_modifie and meme_personnage:
		enregistrer_ordre_joueur({ "type": "EQUIPER" })
		return

	var perso := _equipement_pour
	_changer_mode_ui(ModeUI.MENU_PRINCIPAL)
	if perso != null:
		_log("Rien de changé : %s garde son tour." % _nom_colore(perso))


func _on_btn_defense_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if not _verifier_l_action_standard_du_planificateur():
		return
	enregistrer_ordre_joueur({ "type": "DEFENSE" })


## ⭐⭐⭐⭐⭐ « FIN DU TOUR » (11 janv. 2027) : le héros en a terminé pour cette manche, même s'il lui reste des
## actions. On inscrit un ordre gratuit `ATTENDRE` (pour que « Annuler » retrouve ce héros et que la pile reste
## juste), puis on passe au suivant sans passer par le maintien automatique sur le même héros.
func _on_btn_fin_de_tour_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION or not planification_ouverte:
		return
	var perso := _le_planificateur_actif()
	if perso == null:
		return
	_ajouter_ordre_a(perso, { "type": ActionsDeCombat.ATTENDRE })
	decision_de_fuite_ouverte = false
	_mettre_a_jour_le_bouton_de_fuite()
	index_joueur_en_saisie += 1
	_passer_au_joueur_suivant_a_planifier()


## Le refus unique des actions STANDARD en planification (attaque, défense, cachette, équipement) : sans action
## standard payable, on le DIT et rien ne part. Une capacité mineure, gratuite ou de mouvement passe par son propre
## menu, qui vérifie son type.
func _verifier_l_action_standard_du_planificateur() -> bool:
	var perso := _le_planificateur_actif()
	if perso == null:
		return false
	if _peut_payer_une_action_classique(perso, GameConstants.TypeAction.STANDARD):
		return true
	_log("%s n'a plus d'action standard ce tour-ci." % _nom_colore(perso))
	return false

## ⭐⭐⭐ SE CACHER (voir Discretion) : le clic ne fait que COMMANDER le geste ; le jet, lui, se joue à
## la résolution du tour, comme la fuite et les autres actions. Un personnage déjà dans l'ombre n'a
## rien à refaire — il perdrait son tour pour rien.
## ⭐ ET C'EST LUI QUE L'ENTRÉE « SE CACHER » DU MENU APPELLE (18 déc. 2026) : la cachette a une seule façon de se
## commander, son bouton a seulement quitté la colonne (voir `_on_aptitude_selectionnee`).
func _on_btn_cacher_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION: return
	if not _verifier_l_action_standard_du_planificateur():
		return
	var perso := equipe_joueurs[index_joueur_en_saisie]
	if perso == null:
		return
	if Discretion.est_cache(perso):
		_log("%s est déjà dans l'ombre." % _nom_colore(perso))
		return
	enregistrer_ordre_joueur({ "type": "CACHETTE" })

func _on_btn_retour_pressed() -> void:
	if mode_ui_actuel != ModeUI.MENU_PRINCIPAL:
		_reinitialiser_surbrillance_cibles()
		# On quitte la saisie : l'objet qu'on allait servir est oublié (le sac, lui, ne bouge pas).
		objet_en_cours_d_utilisation = null
		_changer_mode_ui(ModeUI.MENU_PRINCIPAL)
		_log("Que doit faire %s ?" % _nom_colore(equipe_joueurs[index_joueur_en_saisie]))
	else:
		annuler_dernier_ordre()

## ⭐⭐⭐ LE BOUTON DE LA FUITE SUIT LA DÉCISION DE LA MANCHE (décision de l'auteur, 16 déc. 2026 : « début du tour
## on décide si on planifie le tour ou si on tente de fuir et on résout »).
##
## ⭐ LE BOUTON EST L'ENDROIT DE LA DÉCISION : allumé quand la manche vient de naître — le joueur voit alors, à
## côté des actions de son premier héros, la porte qui dit « on renonce à ce tour » — et éteint dès le PREMIER ordre
## posé, parce qu'à cet instant il a choisi de planifier. Voir `decision_de_fuite_ouverte`, qui est la seule règle.
##
## ⚠️⚠️ CE N'EST PAS `fuite_enabled` QUI DÉCIDE ICI, et les deux ne se mélangent pas : un combat où la fuite est
## interdite garde son explication dans le journal (« Impossible de fuir ce combat ! », voir ci-dessous) — c'est la
## RÈGLE de la fuite ; ce bouton-ci ne parle que du MOMENT où on la propose.
func _mettre_a_jour_le_bouton_de_fuite() -> void:
	if btn_fuir == null:
		return
	btn_fuir.disabled = not decision_de_fuite_ouverte


func _on_btn_fuir_pressed() -> void:
	if etat_actuel != EtatCombat.PLANIFICATION:
		return
	# ⭐⭐ ON NE FUIT QU'AU DÉBUT DE LA MANCHE (voir decision_de_fuite_ouverte et le bouton ci-dessus) : passé le
	# premier ordre, l'équipe a choisi de planifier. ⚠️ Le bouton est éteint à ce moment-là, donc ce garde est une
	# seconde serrure — mais il compte : `_on_btn_fuir_pressed` est aussi appelée en direct par les essais, et une
	# règle qui ne vit que dans l'état d'un bouton n'est pas une règle.
	if not decision_de_fuite_ouverte:
		return
		
	if not fuite_enabled:
		_log("Impossible de fuir ce combat !")
		return
		
	# LA FUITE : jugée par le SYSTÈME, et c'est la même règle que la surprise — le d20 jette son
	# propre dé sur l'écart de Dextérité moyenne (8 sur 1d20), le d100 réutilise son jet de
	# surprise contre 35 (le GetAgiDiff du VBA). L'écran ne sait plus quelle caractéristique
	# compte, ni quel dé se jette.
	if monster_surprised or regles.fuite_reussie(equipe_joueurs, _get_tous_monstres_vivants()):
		var joueurs_vivants: Array[FicheEntite] = []
		joueurs_vivants.assign(equipe_joueurs.filter(func(j): return j != null and j.est_vivant()))
		etat_actuel = EtatCombat.VICTOIRE
		_cacher_toute_ui_commande()
		_afficher_ecran_fin_combat(false, joueurs_vivants, true)
	else:
		etat_actuel = EtatCombat.EXECUTION
		_cacher_toute_ui_commande()
		await _log_et_attendre("L'équipe n'est pas parvenue à fuir !")
		player_surprised = true
		ordres_joueurs.clear()
		# ⭐ MÊME CHOSE QUE L'EMBUSCADE : une fuite ratée offre une manche aux ennemis sans qu'aucune
		# planification ne soit ouverte, elle l'ouvre donc pour la jouer (voir planification_ouverte).
		planification_ouverte = true
		executer_tour_complet()

func _unhandled_input(event: InputEvent) -> void:
	if etat_actuel != EtatCombat.PLANIFICATION:
		return
		
	if event is InputEventMouseButton and event.pressed:
		# Clic droit : annuler l'action en cours
		if event.button_index == MOUSE_BUTTON_RIGHT and mode_ui_actuel != ModeUI.MENU_PRINCIPAL:
			_on_btn_retour_pressed()
			
		# Clic gauche en mode CIBLE_ALLIE : vérifie directement si la souris est sur un portrait de héros
		elif event.button_index == MOUSE_BUTTON_LEFT and mode_ui_actuel == ModeUI.CIBLE_ALLIE:
			var pos_souris := get_global_mouse_position()
			for i in range(portraits_joueurs.size()):
				var card := portraits_joueurs[i]
				if card != null and card.visible and card.get_global_rect().has_point(pos_souris):
					_on_hero_portrait_pressed(i)
					get_viewport().set_input_as_handled()
					return

func _input(event: InputEvent) -> void:
	if popup_fiche_perso != null and popup_fiche_perso.visible: return
	if _fiche_adversaire != null and _fiche_adversaire.visible: return
	# ⭐⭐⭐ UNE LIGNE DE JOURNAL QUI ATTEND SON CLIC LE REÇOIT QUEL QUE SOIT L'ÉTAT DU COMBAT (défaut
	# signalé par l'auteur, 10 déc. 2026 : « le combat bloque au démarrage juste après la tentative
	# d'identification d'un monstre »). L'attente naît AVANT la première manche — l'identification des
	# créatures, puis la surprise — où l'état est encore PLANIFICATION ; le verrou portait sur EXECUTION,
	# donc cette toute première phrase ne se fermait jamais et le combat restait figé dessus.
	# ⚠️ C'est `en_attente_validation` qui dit qu'une ligne attend, et c'est LUI la condition. L'état, lui,
	# ne décide que de ce que le clic veut dire D'AUTRE (cibler un portrait, annuler un sous-menu…) : les
	# ordres, eux, sont déjà refusés par `planification_ouverte` (voir enregistrer_ordre_joueur), qui est
	# le vrai verrou de la manche.
	if en_attente_validation:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
			en_attente_validation = false
			validation_log_recue.emit()
			return

	if etat_actuel == EtatCombat.PLANIFICATION and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# Si la souris est sur un portrait de héros -> Ouvre sa fiche !
		var pos_souris := get_global_mouse_position()
		for i in range(portraits_joueurs.size()):
			var card := portraits_joueurs[i]
			if card != null and card.visible and card.get_global_rect().has_point(pos_souris):
				_ouvrir_fiche_hero_combat(i)
				get_viewport().set_input_as_handled()
				return

		# ⭐⭐⭐ LE MÊME GESTE SUR UN ADVERSAIRE OUVRE LA SIENNE (voir PopupFicheAdversaire) : le pendant
		# exact du clic sur un portrait de héros, à la ligne du dessus. On montre la créature de TÊTE du
		# groupe — celle qu'on voit à l'écran (voir GroupeEnnemis.get_premier_vivant) —, et c'est la fiche
		# qui décide quoi en dire : elle lit la mémoire de la partie (Identification.get_rang_connu).
		for i in range(slots_visuels.size()):
			var slot := slots_visuels[i]
			if slot != null and slot.visible and slot.get_global_rect().has_point(pos_souris):
				var groupe := slot_vers_groupe[i] if i < slot_vers_groupe.size() else null
				if groupe != null:
					# ⭐ LE NOM D'ORIGINE (« Acolyte ») et non celui de l'instance (« Acolyte A ») : c'est
					# `nom_groupe` qui le garde, la lettre n'étant ajoutée que pour distinguer les frères
					# en combat (voir GroupeEnnemis).
					_ouvrir_la_fiche_d_un_adversaire(groupe.get_premier_vivant(), groupe.nom_groupe)
					get_viewport().set_input_as_handled()
					return


		# Sinon, si on était en sous-menu -> Annule l'action en cours
		if mode_ui_actuel != ModeUI.MENU_PRINCIPAL:
			_on_btn_retour_pressed()

## ⭐⭐⭐ OUVRIR LA FICHE D'UN ADVERSAIRE (demande de l'auteur, 8 déc. 2026) : le panneau est bâti une
## seule fois, puis on le rouvre sur la créature voulue. C'est `PopupFicheAdversaire` qui tient la règle de
## ce qui se montre — ici on ne fait que l'appeler, comme partout ailleurs dans ce projet.
##
## ⚠️ Sans créature (un groupe vide, un slot qui vient d'être libéré), il ne se passe RIEN : une fiche
## vide vaudrait moins qu'aucune fiche.
func _ouvrir_la_fiche_d_un_adversaire(monstre: FicheEntite, nom_origine: String = "") -> void:
	if monstre == null:
		return
	if _fiche_adversaire == null:
		_fiche_adversaire = PopupFicheAdversaire.new()
		_fiche_adversaire.z_index = 100
		add_child(_fiche_adversaire)
	_fiche_adversaire.ouvrir(monstre, -1, nom_origine)


# --- GÉNÉRATION DE LA LISTE DES SORTS / COMPÉTENCES ---

func _remplir_liste_sorts(perso: FicheEntite) -> void:
	if vbox_sorts == null: return
	for child in vbox_sorts.get_children():
		child.queue_free()
	niveaux_par_sort.clear()
		
	# ⭐⭐ CE QUI EST MONTRE EST UNE RÈGLE DE LA FICHE (voir FicheEntite.get_capacites_a_proposer_en_combat) :
	# les capacités ACTIVES qui se lancent en combat, et — selon `GameConstants.AFFICHER_LES_CAPACITES_
	# INUTILISABLES` — celles qu'on ne peut pas payer, soit grisées, soit pas du tout. L'écran n'a donc plus
	# de filtre à lui : il habille ce qu'on lui donne.
	# ⭐⭐⭐ SAUF LES OBJETS, ET C'EST UNE DEMANDE DE L'AUTEUR (16 déc. 2026, ses mots : « Les objets apparaissent
	# toujours dans les deux sous-menus (sorts & capacités et objets) avec des notations différentes... les objets
	# doivent être au menu objet uniquement »). Cet écran a DEUX listes — les capacités, et les objets utilisables
	# (`_remplir_liste_objets`) — donc un pouvoir porté par un objet s'y trouvait deux fois, sous deux noms. Le
	# `true` demande à la fiche d'écarter ce qu'un objet propose déjà : une seule définition, et elle est là-bas.
	for cap: FicheCapacite in perso.get_capacites_a_proposer_en_combat(true):
		var ligne := HBoxContainer.new()
		var btn := Button.new()
		var cout := perso.get_cout_texte(cap)
		btn.text = cap.nom if cout.is_empty() else "%s (%s)" % [cap.nom, cout]
		# ⭐⭐⭐ L'ICÔNE DE LA CAPACITÉ, QUAND SA FICHE EN PORTE UNE (demande de l'auteur, 18 déc. 2026 : « si on veut
		# attribuer une icône dans les sous-menus on ajoute un champ icon dans la ficheCapacite exactement comme pour
		# la ficheItem »). ⚠️ L'écran ne décide rien : il lit le champ. Vide — le cas de tout le catalogue aujourd'hui
		# —, le bouton garde son mot seul. `expand_icon` borne l'image sur la hauteur du bouton, la même règle que les
		# icônes d'action (voir IconesDesActionsDeCombat.poser_sur).
		if cap.icon != null:
			btn.icon = cap.icon
			btn.expand_icon = true
		btn.tooltip_text = "%s\n%s" % [cap.description, perso.get_reserve_texte(cap)]
		# ⭐⭐⭐⭐⭐ UNE CAPACITÉ DONT LE TYPE D'ACTION N'EST PLUS PAYABLE EST GRISÉE (11 janv. 2027), comme une
		# capacité non lançable : le menu montre exactement ce que les réserves du tour permettent encore.
		btn.disabled = not perso.peut_lancer(cap) or not _capacite_est_payable_en_classique(perso, cap)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_sort_selectionne.bind(cap))
		ligne.add_child(btn)

		# ⭐ L'EMPLACEMENT : un sort à emplacement part dans n'importe quel niveau disponible à
		# partir du sien — pas seulement pour surclasser, mais aussi pour continuer à lancer quand
		# ceux de son niveau sont épuisés. Le choix se fait donc AVANT la cible, et il est recopié
		# dans l'ordre (voir _on_sort_selectionne et executer_capacite).
		var niveaux := perso.get_niveaux_de_slot_possibles(cap)
		if niveaux.size() > 1:
			var choix := OptionButton.new()
			for niveau in niveaux:
				choix.add_item("n%d" % niveau)
				choix.set_item_metadata(choix.item_count - 1, niveau)
			choix.tooltip_text = "Emplacement dépensé pour ce sort"
			niveaux_par_sort[cap] = choix
			ligne.add_child(choix)
		vbox_sorts.add_child(ligne)


## ⭐ LA LISTE DES OBJETS SERVABLES : une ligne par couple (objet, pouvoir), et non par objet — un
## objet peut porter plusieurs pouvoirs, et c'est l'un d'eux qu'on choisit. Le même objet en
## plusieurs exemplaires (une pile de potions) est annoncé « ×N » : l'usage n'en consomme qu'un.
func _remplir_liste_objets(perso: FicheEntite) -> void:
	if vbox_sorts == null: return
	for child in vbox_sorts.get_children():
		child.queue_free()
	niveaux_par_sort.clear()

	for utilisation in perso.get_utilisations_disponibles():
		var objet: FicheItem = utilisation["objet"]
		var cap: FicheCapacite = utilisation["capacite"]
		var ligne := HBoxContainer.new()
		var btn := Button.new()
		btn.text = _libelle_objet(perso, objet, cap)
		btn.tooltip_text = "%s\n%s" % [objet.description, perso.get_reserve_texte(cap)]
		# ⭐ LA RÉSERVE DE L'OBJET, dans l'info-bulle et NON dans le libellé : la colonne des actions a
		# une largeur FIXE (voir la règle du PanelContainer, corrigée le 9 déc. 2026) et un libellé plus
		# long la ferait s'élargir de nouveau — exactement le défaut qu'on vient de réparer.
		var charges := objet.get_charges_texte()
		if not charges.is_empty():
			btn.tooltip_text += "\n" + charges
		# ⭐⭐⭐⭐⭐ MÊME RÈGLE QUE LA LISTE DES SORTS (11 janv. 2027) : un objet dont le pouvoir ne peut plus être
		# payé dans les réserves du tour est grisé — un objet mineur ou gratuit reste utilisable après l'action
		# standard, un objet standard s'éteint avec elle.
		btn.disabled = cap != null and not _capacite_est_payable_en_classique(perso, cap)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_on_objet_selectionne.bind(objet, cap))
		ligne.add_child(btn)
		vbox_sorts.add_child(ligne)


## « Monomate ×3 » : ce que le SAC dit de cet objet — son nom affiché (un objet non identifié garde le
## sien), le nombre d'exemplaires identiques, et le nom du pouvoir quand l'objet en porte plusieurs
## (sans quoi on lirait deux fois le même nom).
func _libelle_objet(perso: FicheEntite, objet: FicheItem, cap: FicheCapacite) -> String:
	var texte := objet.get_nom_affiche()
	var exemplaires := perso.get_exemplaires_de(objet)
	if exemplaires > 1:
		texte += " ×%d" % exemplaires
	# ⭐ LE NOM DU POUVOIR QUAND L'OBJET EN PORTE PLUSIEURS, d'où qu'ils viennent : ses capacités
	# d'utilisation ET, pour un objet porté, ses capacités octroyées (les trois sorts d'un bâton). Sans cela,
	# un bâton à trois sorts ferait trois lignes du même nom, sans dire lequel on choisit.
	if cap != null and not cap.nom.is_empty() and perso.get_pouvoirs_de_l_objet(objet).size() > 1:
		texte += " : %s" % cap.nom
	# ⭐⭐⭐ ET SON COÛT, DANS LA NOTATION DE LA LISTE DES SORTS (demande de l'auteur, 16 déc. 2026, ses mots :
	# « "Wood cane (2H) — À VOLONTÉ" oui tu peux mettre ce genre de notation c'est parfait ») : « Wood cane (2H)
	# — à volonté », « Parchemin — 15 mana », « Potion ×3 — 3/jour ».
	# ⚠️ C'EST LA MÊME SOURCE QUE LA LISTE DES SORTS (`FicheEntite.get_cout_texte`) : un objet ne s'écrit donc pas
	# autrement qu'un sort, et une correction du coût vaudra pour les DEUX listes.
	var cout := perso.get_cout_texte(cap)
	if not cout.is_empty():
		texte += " — %s" % cout
	return texte


## L'emplacement que le joueur a choisi pour un sort (0 = le plus bas possible, décidé par la fiche).
func _niveau_choisi(cap: FicheCapacite) -> int:
	var choix: OptionButton = niveaux_par_sort.get(cap, null)
	if choix == null:
		return 0
	var niveau: Variant = choix.get_item_metadata(choix.selected)
	return int(niveau) if niveau != null else 0

func _on_sort_selectionne(cap: FicheCapacite) -> void:
	# Un sort n'est pas un objet : l'objet du sac éventuellement en cours de ciblage est oublié.
	objet_en_cours_d_utilisation = null
	capacite_en_cours_de_ciblage = cap
	niveau_slot_en_cours = _niveau_choisi(cap)
	_ordonner_capacite(cap)


## ⭐ L'OBJET CHOISI : c'est SA capacité qui se lance (voir FicheItem.capacite_utilisation), et c'est
## l'objet qui paiera — il sera consommé à la résolution de l'ordre (voir _resoudre_action_joueur).
func _on_objet_selectionne(objet: FicheItem, cap: FicheCapacite) -> void:
	objet_en_cours_d_utilisation = objet
	capacite_en_cours_de_ciblage = cap
	niveau_slot_en_cours = 0
	_ordonner_capacite(cap)


## ⭐ L'ORDRE D'UNE CAPACITÉ, selon la CIBLE qu'elle demande : c'est le seul endroit où les sept
## sortes de cibles se traduisent en ordres, et il sert AUSSI BIEN aux sorts qu'aux objets du sac. La
## seule différence est la présence de « objet » dans l'ordre, qui fera consommer l'objet.
func _ordonner_capacite(cap: FicheCapacite) -> void:
	var perso := equipe_joueurs[index_joueur_en_saisie]
	match cap.cible:
		GameConstants.Target.SELF:
			if not cap.accepte_l_entite(perso):
				_log("%s ne peut pas se prendre pour cible." % _capacite_coloree(cap))
				return
			enregistrer_ordre_joueur(_ordre_capacite(cap, [perso]))
		GameConstants.Target.ALL_ALLY:
			var vivants := equipe_joueurs.filter(
				func(j): return j != null and j.est_vivant() and cap.accepte_l_entite(j)
			)
			if vivants.is_empty():
				_log("%s ne trouve aucun allié du type visé." % _capacite_coloree(cap))
				return
			enregistrer_ordre_joueur(_ordre_capacite(cap, vivants))
		GameConstants.Target.ALL_ENEMY:
			var ennemis := _get_tous_monstres_vivants().filter(
				func(m): return cap.accepte_l_entite(m)
			)
			if ennemis.is_empty():
				_log("%s ne trouve aucun ennemi du type visé." % _capacite_coloree(cap))
				return
			enregistrer_ordre_joueur(_ordre_capacite(cap, ennemis))
		GameConstants.Target.ALL:
			var tous := equipe_joueurs.filter(
				func(j): return j != null and j.est_vivant() and cap.accepte_l_entite(j)
			)
			tous.append_array(_get_tous_monstres_vivants().filter(
				func(m): return cap.accepte_l_entite(m)
			))
			if tous.is_empty():
				_log("%s ne trouve aucune cible du type visé." % _capacite_coloree(cap))
				return
			enregistrer_ordre_joueur(_ordre_capacite(cap, tous))
		GameConstants.Target.ALLY:
			_changer_mode_ui(ModeUI.CIBLE_ALLIE)
			_surligner_allies_ciblables()
			_log("Choisissez un allié pour %s." % _capacite_coloree(cap))
		GameConstants.Target.ENEMY, GameConstants.Target.ENEMY_GROUP:
			# ⭐⭐ UNE SEULE CIBLE POSSIBLE : ELLE EST CHOISIE POUR LE JOUEUR (demande de l'auteur, 20 déc.
			# 2026 : « comme pour l'attaque, quand il n'y a qu'un seul groupe à l'écran pas besoin de
			# cliquer pour le sélectionner »). C'est le cas le plus fréquent — une mêlée à un seul groupe,
			# ou un pouvoir qui ne porte qu'au contact — et le clic n'y ajoutait qu'une confirmation.
			#
			# ⚠️⚠️ LES CANDIDATS SONT EXACTEMENT CEUX QU'UN CLIC ACCEPTERAIT : `get_groupes_ciblables` donne
			# les groupes vivants à portée (même source que le surlignage et que l'attaque), et
			# `FicheCapacite.atteint` y ajoute la portée PROPRE au pouvoir — celle que _on_slot_monstre_input
			# vérifie au clic. Compter autrement promettrait une cible que le clic refuserait ensuite.
			var ciblables: Array[GroupeEnnemis] = []
			for groupe in get_groupes_ciblables(int(cap.portee), cap):
				if cap.atteint(groupe.distance):
					ciblables.append(groupe)
			if ciblables.is_empty():
				if cap.targettype == GameConstants.TypeEntite.ALL:
					_log("%s n'atteint aucun groupe ennemi." % _capacite_coloree(cap))
				else:
					_log("%s ne trouve aucun groupe contenant une cible du type visé (%s)." % [
						_capacite_coloree(cap), GameConstants.get_nom_type_entite(cap.targettype)
					])
				return
			if ciblables.size() == 1:
				_log("%s vise la seule cible à portée." % _capacite_coloree(cap))
				# L'ordre part tel quel, celui du clic (voir _on_slot_monstre_input) : c'est LUI qui paie
				# le slot, l'objet éventuel et le niveau d'emplacement choisis.
				enregistrer_ordre_joueur({
					"type": "CAPACITE",
					"capacite": cap,
					"groupe_cible": ciblables[0],
					"niveau_slot": niveau_slot_en_cours,
					"objet": objet_en_cours_d_utilisation,
				})
				return
			_changer_mode_ui(ModeUI.CIBLE_ENNEMI)
			# La PORTÉE de la capacité, et non plus « tout l'écran » : une mêlée n'atteint que le
			# contact, une magie porte partout (voir FicheCapacite.portee).
			_surligner_groupes_ciblables(int(cap.portee), cap)
			_log("Choisissez un groupe ennemi pour %s." % _capacite_coloree(cap))


## Un ordre « lancer une capacité », avec l'objet qui la porte quand il y en a un : les cibles de
## masse sont fixées tout de suite, les autres par un clic (voir _on_slot_monstre_input et
## _on_hero_portrait_pressed) — et dans les deux cas l'ordre dit le MÊME objet, celui qui paiera.
func _ordre_capacite(cap: FicheCapacite, cibles: Array) -> Dictionary:
	return {
		"type": "CAPACITE",
		"capacite": cap,
		"cibles": cibles,
		"niveau_slot": niveau_slot_en_cours,
		"objet": objet_en_cours_d_utilisation,
	}

# --- CLICS SUR LES CIBLES (MONSTRES & HÉROS) ---

func _on_slot_monstre_input(event: InputEvent, index_slot: int) -> void:
	if etat_actuel != EtatCombat.PLANIFICATION or mode_ui_actuel != ModeUI.CIBLE_ENNEMI:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var groupe := slot_vers_groupe[index_slot]
		if groupe == null or groupe.est_elimine():
			return
		if capacite_en_cours_de_ciblage == null:
			var portee: int = equipe_joueurs[index_joueur_en_saisie].attaquer_avec_arme().portee
			if groupe.distance > portee:
				_log("Ce groupe est trop éloigné !")
				return
			enregistrer_ordre_joueur({ "type": "ATTAQUE", "groupe_cible": groupe })
		else:
			if not capacite_en_cours_de_ciblage.atteint(groupe.distance):
				_log("%s n'atteint pas un groupe à cette distance."
					% _capacite_coloree(capacite_en_cours_de_ciblage))
				return
			if not _groupe_a_une_cible_du_type(groupe, capacite_en_cours_de_ciblage):
				_log("%s ne prend aucun membre de ce groupe (type visé : %s)." % [
					_capacite_coloree(capacite_en_cours_de_ciblage),
					GameConstants.get_nom_type_entite(capacite_en_cours_de_ciblage.targettype)
				])
				return
			enregistrer_ordre_joueur({
				"type": "CAPACITE",
				"capacite": capacite_en_cours_de_ciblage,
				"groupe_cible": groupe,
				"niveau_slot": niveau_slot_en_cours,
				"objet": objet_en_cours_d_utilisation,
			})


func _on_hero_portrait_input(event: InputEvent, index_hero: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_on_hero_portrait_pressed(index_hero)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_ouvrir_fiche_hero_combat(index_hero)

func _ouvrir_fiche_hero_combat(index_hero: int) -> void:
	if popup_fiche_perso == null or index_hero >= equipe_joueurs.size():
		return
	var perso := equipe_joueurs[index_hero]
	if perso != null:
		popup_fiche_perso.ouvrir(perso, true) # true = lecture seule !

func _on_hero_portrait_pressed(index_hero: int) -> void:
	if etat_actuel != EtatCombat.PLANIFICATION or mode_ui_actuel != ModeUI.CIBLE_ALLIE:
		return
	if index_hero >= equipe_joueurs.size() or equipe_joueurs[index_hero] == null:
		return
	var cible := equipe_joueurs[index_hero]
	# ⭐⭐⭐ UN MORT SE CIBLE QUAND LE POUVOIR LE DIT (16 déc. 2026, retour de l'auteur : « Impossible de cibler un
	# mort avec un sort le permettant (rever) »).
	# ⚠️⚠️ CE REFUS ÉTAIT NU : `if not cible.est_vivant(): return`, quel que soit le pouvoir — donc « Rever », qui
	# RESSUSCITE (cible_les_morts = true, le P_DEAD du classeur), ne pouvait pas viser celui qu'il devait relever.
	# ⭐ La règle est celle du PLATEAU et du CAMP, écrite une seule fois : LancementsDeCamp.peut_viser_un_mort lit le
	# drapeau de la fiche ET, pour un pouvoir du d100, celui de ses paramètres.
	if not cible.est_vivant() and not LancementsDeCamp.peut_viser_un_mort(capacite_en_cours_de_ciblage, cible):
		return
	if capacite_en_cours_de_ciblage != null and not capacite_en_cours_de_ciblage.accepte_l_entite(cible):
		_log("%s ne prend pas %s : ce n'est pas le type visé (%s)." % [
			_capacite_coloree(capacite_en_cours_de_ciblage), _nom_colore(cible),
			GameConstants.get_nom_type_entite(capacite_en_cours_de_ciblage.targettype)
		])
		return
	enregistrer_ordre_joueur({
		"type": "CAPACITE",
		"capacite": capacite_en_cours_de_ciblage,
		"cibles": [cible],
		"niveau_slot": niveau_slot_en_cours,
		"objet": objet_en_cours_d_utilisation,
	})


# --- SURBRILLANCE VISUELLE DES CIBLES ---

func _surligner_groupes_ciblables(portee_max: int, capacite: FicheCapacite = null) -> void:
	for i in range(slots_visuels.size()):
		var groupe := slot_vers_groupe[i]
		if groupe != null and not groupe.est_elimine():
			var valide := groupe.distance <= portee_max and _groupe_a_une_cible_du_type(groupe, capacite)
			slots_visuels[i].modulate = Color(1.2, 1.2, 1.0) if valide else Color(0.35, 0.35, 0.35)


func _surligner_allies_ciblables() -> void:
	# ⭐⭐⭐ UN CADAVRE AUSSI, QUAND LE POUVOIR LE VISE (16 déc. 2026) : « Rever » relève un mort, et un mort qu'on
	# ne peut pas cliquer ne se relève jamais. ⚠️ Même règle que le clic, lue au même endroit — sinon on montre
	# cliquable ce qu'on refuse, ou l'inverse (voir _on_hero_portrait_pressed).
	# ⭐⭐⭐⭐⭐ ET LA QUESTION SE REPOSE POUR CHAQUE CORPS (7 janv. 2027) : viser les morts ne suffit pas — les
	# Cendres restent éteintes, même sous un pouvoir qui les déclare. La fonction est la MÊME que le clic, avec la
	# même fiche en main : montrer cliquable ce qu'on refuse est le défaut que cette paire existe pour empêcher.
	for i in range(portraits_joueurs.size()):
		if i < equipe_joueurs.size() and equipe_joueurs[i] != null:
			var fiche: FicheEntite = equipe_joueurs[i]
			var du_type: bool = capacite_en_cours_de_ciblage == null \
				or capacite_en_cours_de_ciblage.accepte_l_entite(fiche)
			if du_type and (fiche.est_vivant() \
					or LancementsDeCamp.peut_viser_un_mort(capacite_en_cours_de_ciblage, fiche)):
				portraits_joueurs[i].modulate = Color(1.0, 1.3, 1.0)


func _reinitialiser_surbrillance_cibles() -> void:
	for slot in slots_visuels:
		slot.modulate = Color.WHITE
	# ⭐⭐ ON REND À CHAQUE VIGNETTE SA PROPRE TEINTE, jamais « blanc » en dur : c'est la MÊME propriété
	# qui porte le gris d'un personnage tombé (voir HeroBattleCard.rappeler_la_teinte). La remettre à
	# blanc rallumait un mort avec les autres à chaque remise à zéro des cibles — c'est-à-dire à chaque
	# nouveau héros et à chaque fin de round (demande de l'auteur). L'éclat du héros ACTIF, lui, passe
	# par `self_modulate` (voir _mettre_a_jour_surbrillance_hero_actif) : les deux ne se gênent plus.
	for i in range(portraits_joueurs.size()):
		var portrait := portraits_joueurs[i]
		var fiche: FicheEntite = equipe_joueurs[i] if i < equipe_joueurs.size() else null
		if portrait.has_method("rappeler_la_teinte"):
			portrait.rappeler_la_teinte(fiche)
		else:
			portrait.modulate = Color.WHITE


func _mettre_a_jour_surbrillance_hero_actif(index_actif: int) -> void:
	for i in range(portraits_joueurs.size()):
		portraits_joueurs[i].self_modulate = Color.GOLD if i == index_actif else Color.WHITE


func _mettre_a_jour_affichage_equipe() -> void:
	for i in range(portraits_joueurs.size()):
		var card := portraits_joueurs[i]
		if i < equipe_joueurs.size() and equipe_joueurs[i] != null:
			card.visible = true
			# ⭐⭐⭐ `true` = NOUS SOMMES EN COMBAT (17 déc. 2026) : la vignette montre alors la CHAÎNE DE COMBAT
			# (`sprite` puis portrait), et non le seul portrait comme dans le bandeau du donjon — c'est la règle
			# de l'auteur, et la même vignette sert aux deux écrans (voir HeroBattleCard.actualiser).
			if card.has_method("actualiser"):
				card.actualiser(equipe_joueurs[i], i + 1, true)
		else:
			card.visible = false
	# ⭐⭐⭐ LES ALLIÉS INVOQUÉS PRENNENT LA CARTE LIBRE (21 déc. 2026) : la rangée des héros a des cartes en réserve
	# (elles étaient masquées au-delà de la troupe), et c'est exactement l'emplacement d'allié que l'auteur a demandé
	# — UN emplacement, qui tient un GROUPE (voir `groupe_des_allies`).
	# ⚠️ UNE SEULE CARTE POUR TOUT LE GROUPE : elle porte son PREMIER VIVANT (voir `_allie_montre`), ses PV et son
	# portrait. Ses frères d'invocation se battent et jouent leur tour, mais la rangée des héros n'a qu'une carte à
	# leur prêter.
	# ⭐⭐⭐ ET ELLE DIT COMBIEN ILS SONT (21 déc. 2026, demande de l'auteur : « seul le nom est affiché, pas leur
	# nombre entre parenthèses comme pour les autres monstres ») : la vignette écrit « Kobold (3) », exactement comme
	# l'étiquette d'un emplacement de monstres — c'est la MÊME information, avec les mêmes mots.
	# ⚠️ CE SONT LES VIVANTS QUI SE COMPTENT, comme partout : un groupe entièrement tombé montre sa carcasse et son
	# nom, sans nombre.
	# ⚠️ LE NUMÉRO EST CELUI DE SA CARTE, comme pour un héros : c'est un repère de position dans la rangée, et un
	# invoqué qui se range après la troupe s'y lit sans qu'on ait à savoir qu'il est invoqué.
	# ⚠️⚠️ ET UN ALLIÉ TOMBÉ GARDE SA CARTE, comme un héros tombé garde la sienne : c'est la PLACE qu'on montre, et
	# le joueur doit voir ce qu'il a perdu (voir `_allie_montre`, qui se rabat sur le dernier membre).
	# ⚠️ AVEC SIX HÉROS, C'EST LA CARTE DE DÉBORDEMENT (voir `_ready`, « Hero6 ») : elle était la seule libre, et
	# sans elle l'allié n'avait plus nulle part où se montrer.
	var allie := _allie_montre()
	var rang := equipe_joueurs.size()
	if allie != null and rang < portraits_joueurs.size():
		var carte_allie := portraits_joueurs[rang]
		carte_allie.visible = true
		if carte_allie.has_method("actualiser"):
			carte_allie.actualiser(allie, rang + 1, true, les_allies_vivants().size())

func _log_et_attendre(msg: String, couleur: Color = Color.WHITE) -> void:
	_log(msg, couleur)
	# ⭐⭐⭐ LE CLIC N'EST PLUS UNE OBLIGATION, C'EST UN RÉGLAGE (17 déc. 2026 — demande de l'auteur : « mettre une
	# option dans constants.gd pour activer/désactiver le clic à chaque action » et « mettre une constante en
	# secondes lorsque le clic est désactivé pour séparer les actions de chacun »).
	# ⚠️⚠️ À `false`, ON NE DEMANDE RIEN AU JOUEUR : les actions s'enchaînent, séparées par
	# `PAUSE_ENTRE_LES_ACTIONS`. On n'arme donc NI `en_attente_validation` NI l'indicateur — une attente fantôme
	# ferait clignoter l'écran pour un clic que personne n'attend.
	if not GameConstants.CLIC_A_CHAQUE_ACTION:
		await get_tree().create_timer(GameConstants.PAUSE_ENTRE_LES_ACTIONS).timeout
		return
	# Petite sécurité d'une frame pour éviter qu'un même clic valide 2 messages d'un coup
	await get_tree().process_frame
	en_attente_validation = true
	if indicateur_attente != null:
		indicateur_attente.visible = true
	await validation_log_recue
	if indicateur_attente != null:
		indicateur_attente.visible = false
