extends Control

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1), # 0: Nord
	Vector2i(1, 0),  # 1: Est
	Vector2i(0, 1),  # 2: Sud
	Vector2i(-1, 0)  # 3: Ouest
]
const NOMS_DIRECTIONS: Array[String] = [
	"DIRECTION_NORD_TEXT", "DIRECTION_EST_TEXT", "DIRECTION_SUD_TEXT", "DIRECTION_OUEST_TEXT"
]

# Rayon du radar autour du joueur (4 -> grille de 9x9 cases affichées)
const RAYON_RADAR: int = 4

## LES QUATRE FLÈCHES DE DIRECTION posées sur la vue 3D : discrètes (semi-transparentes, contour doré),
## elles font le même geste que le clavier — ▲ avancer, ▼ reculer, ◀ tourner à gauche, ▶ tourner à droite.
const TAILLE_FLECHE_DIRECTION := 48.0
const ESPACEMENT_FLECHES_DIRECTION := 6.0
const MARGE_FLECHES_DIRECTION := 18.0
## L'écart entre le pavé et le panneau latéral (journal, mini-carte, boutons) : le pavé est collé à sa gauche.
const ECART_FLECHES_PANNEAU := 6.0
const COULEUR_OR_FLECHE := Color(0.88, 0.72, 0.36)
## LA DURÉE du message d'indice passif affiché au milieu de l'écran (l'auteur : « pendant 3-4 secondes »).
const DUREE_MESSAGE_CENTRE: float = 3.5
## LA COULEUR du message d'indice passif, au centre de l'écran comme dans le journal.
const COULEUR_INDICE_PASSIF := Color(1.0, 0.85, 0.2)
## LA COULEUR d'une ligne qui annonce une DÉCOUVERTE (chose cachée, piège repéré, passage secret,
## butin caché) : un turquoise qui se distingue du jaune des indices passifs et du vert des jets réussis.
const COULEUR_DECOUVERTE := Color(0.4, 0.9, 0.75)

## L'ÉTAGE que cette scène ouvre (un `DonjonEtage`, à assigner dans l'inspecteur — ex. `etage_1.tres`).
@export var etage_par_defaut: DonjonEtage # À assigner dans l'inspecteur (ex: etage_1.tres)

@onready var label_lieu: Label = find_child("LabelLieu", true, false)
@onready var mini_carte: GridContainer = find_child("MiniCarte", true, false)
@onready var btn_sortir: Button = find_child("BtnSortir", true, false)
@onready var btn_camp: Button = find_child("BtnCamp", true, false)
@onready var menu_camp: MenuCamp = find_child("MenuCamp", true, false)
@onready var vue_couloir: VueCouloir3D = find_child("VueCouloir", true, false)
@onready var popup_fiche_perso: PopupFichePerso = find_child("PopupFichePerso", true, false)
@onready var label_temps: Label = find_child("LabelTemps", true, false)
## Le journal de l'expédition, dans le panneau de droite comme le journal de la route (voir
## Worldmap._afficher_journal) : un titre, une zone qui DÉFILE, et l'historique de tout ce qui est arrivé dans
## l'étage.
@onready var journal: RichTextLabel = find_child("JournalDonjon", true, false)
@onready var defilement_journal: ScrollContainer = find_child("DefilementJournal", true, false)
@onready var btn_copier_journal: Button = find_child("BtnCopierJournal", true, false)
## Le message bref affiché au centre de l'écran quand un check passif réussit (voir `_signaler_l_indice`).
@onready var message_centre: Label = find_child("MessageCentre", true, false)
@onready var minuterie_message_centre: Timer = find_child("MinuterieMessageCentre", true, false)
@onready var btn_fouiller: Button = find_child("BtnFouiller", true, false)
## LE MENU « AUTRES ACTIONS » : un seul bouton dans la colonne, et les trois gestes (désamorcer, crocheter,
## enfoncer) rangés dessous, dans `MenuAutresActions` (voir `_basculer_le_menu_autres_actions`). Les trois
## boutons gardent leur nom et leur état grisé : c'est la MÊME règle qui les juge (voir `_actualiser_les_gestes`).
@onready var btn_autres_actions: Button = find_child("BtnAutresActions", true, false)
@onready var menu_autres_actions: Control = find_child("MenuAutresActions", true, false)
@onready var btn_desamorcer: Button = find_child("BtnDesamorcer", true, false)
@onready var btn_crocheter: Button = find_child("BtnCrocheter", true, false)
@onready var btn_activer: Button = find_child("BtnActiver", true, false)
@onready var btn_enfoncer: Button = find_child("BtnEnfoncer", true, false)
## Le panneau de la partie (voir Scenes/Commun/panneau_de_la_partie.tscn) : le MÊME bandeau que le hub et la carte
## du monde, dans la colonne de droite. Il se rafraîchit avec le reste (voir `_actualiser_bandeau_equipe`) : l'or
## ramassé et les vivres consommés s'y lisent à jour.
@onready var panneau_ressources: PanneauDeLaPartie = find_child("PanneauRessources", true, false)

## Le journal des quêtes, dans le panneau du donjon : une quête se termine parfois au fond d'une salle, et on la
## relit sans remonter en ville.
##
## Il n'y a plus d'écran de gestion d'équipe ici : c'est le CAMP qui porte le geste, sur chaque ligne de son ordre
## (voir MenuCamp et `_installer_le_journal`).
var journal_quetes: JournalDesQuetes = null

## L'historique de l'expédition (voir le journal du panneau) : ce qui est annoncé s'y ajoute au lieu d'écraser ce
## qui précédait. Le journal des QUÊTES est un écran à part (`journal_quetes`).
var journal_donjon: Array[String] = []
## Le dernier indice du check passif : repasser à chaque pas sur la même chose ne remplit pas le
## journal du même murmure (voir _signaler_l_indice).
var dernier_indice: String = ""
## Ce que le journal dit tant que rien n'est arrivé — le même mot que le journal de la route.
const TEXTE_JOURNAL_VIDE: String = "DONJON_TEXTE_JOURNAL_VIDE"

var cartes_equipe: Array[Control] = []
var etage_actuel: DonjonEtage = null
var pos_joueur: Vector2i = Vector2i(1, 1)
var dir_joueur: int = 1
var pas_depuis_combat: int = 0
## Le système de règles qui juge les tests de compétence (fouille, désamorçage, crochetage) : c'est la CLASSE de
## l'équipe qui le déclare (DefinitionsPersonnage.SYSTEME_PAR_KIT), demandé à GameState.get_regles() — voir
## ReglesCombat.pour_systeme().
var regles: ReglesCombat = ReglesD20.new()
var popup_carte_complete: AcceptDialog
var grille_carte_complete: GridContainer
## La question de sortie (voir `_demander_la_sortie`) : construite en code, comme la carte complète — elle ne
## s'ouvre que sur la case entrée.
var popup_sortie: AcceptDialog
## La question OUI/NON automatique en arrivant sur la case d'entrée (« E ») : « Voulez-vous quitter vers la
## carte de la région ? ». Oui sort l'équipe sur la carte, Non la laisse dans le donjon.
var popup_quitter_carte: ConfirmationDialog
## Le choix parmi PLUSIEURS destinations d'une case (monte-charge, escalier à plusieurs débouchés) : une
## fenêtre construite à la demande, une par ouverture, pour que les boutons soient toujours ceux de la case
## foulée. Sa présence bloque le déplacement, comme la question de sortie automatique.
var popup_choix_destination: AcceptDialog
## Le choix d'un membre pour un geste (crocheter, enfoncer) : une fenêtre construite à la demande, un
## bouton par membre vivant. Vide / invisible quand rien n'attend de réponse.
var popup_choix_acteur: AcceptDialog = null
#var coffres_ouverts: Array[String] = [] # Format "id_etage:x,y"
#var boss_vaincus: Array[String] = []


func _ready() -> void:
	# LE JOURNAL EST CELUI DE L'EXPÉDITION (`GameState.journal_donjon`) : il survit au retour d'un combat, où
	# cette scène est entièrement reconstruite. Le prendre AVANT tout `_message` de chargement.
	journal_donjon = GameState.journal_donjon
	if btn_copier_journal != null:
		btn_copier_journal.text = Traduction.texte("DONJON_COPIER_JOURNAL_TEXT")
		btn_copier_journal.tooltip_text = Traduction.texte("DONJON_COPIER_JOURNAL_TIP")
		btn_copier_journal.pressed.connect(_copier_le_journal)
	if defilement_journal != null:
		defilement_journal.mouse_filter = Control.MOUSE_FILTER_STOP
		var barre := defilement_journal.get_v_scroll_bar()
		if not barre.changed.is_connected(_sur_barre_du_journal_changee):
			barre.changed.connect(_sur_barre_du_journal_changee)
	if journal != null:
		journal.bbcode_enabled = true
		journal.scroll_active = false
		journal.fit_content = true
		if not journal.resized.is_connected(_sur_journal_redimensionne):
			journal.resized.connect(_sur_journal_redimensionne)
	if message_centre != null:
		message_centre.visible = false
	if minuterie_message_centre != null:
		minuterie_message_centre.one_shot = true
		minuterie_message_centre.wait_time = DUREE_MESSAGE_CENTRE
		if not minuterie_message_centre.timeout.is_connected(_masquer_message_centre):
			minuterie_message_centre.timeout.connect(_masquer_message_centre)
	if btn_sortir != null:
		btn_sortir.visible = true
		btn_sortir.text = Traduction.texte("DONJON_SORTIR_TEXT_2")
		btn_sortir.pressed.connect(_on_sortir_donjon)
	if mini_carte != null:
		mini_carte.mouse_filter = Control.MOUSE_FILTER_STOP
		mini_carte.gui_input.connect(_on_mini_carte_input)
	_creer_popup_carte_complete()
	_creer_popup_sortie()
	_creer_popup_quitter_carte()
	_installer_les_fleches_de_direction()

	for i in range(6):
		# Le chemin est celui de dungeon.tscn : la rangée ZoneEquipeDonjon pend de VuePrincipale, qui pend de
		# HBoxContainer. Sans le HBoxContainer, le chemin rendrait TOUJOURS null.
		var card := get_node_or_null("HBoxContainer/VuePrincipale/ZoneEquipeDonjon/Hero%d" % i)
		if card == null:
			card = find_child("Hero%d" % i, true, false)
		if card != null:
			cartes_equipe.append(card)
			if card is BaseButton:
				card.pressed.connect(_on_carte_equipe_pressed.bind(i))
				card.focus_mode = Control.FOCUS_NONE
				
	if popup_fiche_perso != null:
		popup_fiche_perso.fiche_modifiee.connect(_actualiser_bandeau_equipe)

	if btn_camp != null:
		btn_camp.pressed.connect(_on_bouton_Camp_pressed)
	if btn_fouiller != null:
		btn_fouiller.pressed.connect(_on_bouton_fouiller_pressed)
	if btn_autres_actions != null:
		btn_autres_actions.pressed.connect(_basculer_le_menu_autres_actions)
	if btn_desamorcer != null:
		btn_desamorcer.pressed.connect(_on_bouton_desamorcer_pressed)
	if btn_crocheter != null:
		btn_crocheter.pressed.connect(_on_bouton_crocheter_pressed)
	if btn_activer != null:
		btn_activer.pressed.connect(_on_bouton_activer_pressed)
	if btn_enfoncer != null:
		btn_enfoncer.pressed.connect(_on_bouton_enfoncer_pressed)
	_ecrire_les_libelles_des_actions()

	# LE CAMP PORTE LES GESTES SUR L'ÉQUIPE : chaque ligne de l'ordre du camp porte « Gérer… », avec le menu de la
	# taverne et de la route (voir Scenes/Commun/gestion_equipe.gd, qui ne garde que le menu).
	_installer_le_journal()

	# Le système de règles de l'équipe (d20 ou d100) : un seul endroit à changer pour en
	# essayer un autre, et c'est la classe du personnage qui décide.
	regles = GameState.get_regles()
	if menu_camp != null:
		menu_camp.camp_termine.connect(_on_camp_termine)
		menu_camp.fiche_demandee.connect(_on_fiche_demandee)
		# UN GESTE FAIT DANS LE CAMP CHANGE QUI EST DANS L'ÉQUIPE JOUÉE (transférer, séparer, retirer) : les vignettes
		# du bas doivent suivre, comme sur la carte du monde.
		menu_camp.equipe_modifiee.connect(_actualiser_bandeau_equipe)

	_actualiser_bandeau_equipe()
	_actualiser_horloge()
		
	# 1. Vérifie si l'équipe active a déjà un étage valide enregistré dans .map
	var chemin_etage := ""
	if GameState.equipe_active != null:
		# Être ici, c'est être DANS le donjon : c'est ce qui permettra de reprendre l'équipe
		# au bon endroit si on la gare en sortant.
		GameState.equipe_active.dans_donjon = true
		if ResourceLoader.exists(GameState.equipe_active.map):
			chemin_etage = GameState.equipe_active.map
		
	var etage_enregistre: DonjonEtage = load(chemin_etage) if not chemin_etage.is_empty() else null
	if etage_enregistre != null:
		charger_etage(etage_enregistre, false)
	else:
		# L'étage n'est plus construit dans le code : il vient du SITE (voir ci-dessous).
		_charger_l_etage_du_site()
	_afficher_journal()


## Ouvre le premier étage déclaré par le site où l'équipe se trouve (voir FicheSite.levels) : c'est le SITE qui
## commande, du premier niveau au dernier.
## Replis, dans l'ordre : l'étage assigné à la scène (`etage_par_defaut`, pour lancer dungeon.tscn sans partie),
## puis un message clair et le retour au hub.
func _charger_l_etage_du_site() -> void:
	var site: FicheSite = GameState.site_actuel
	var etages: Array[DonjonEtage] = []
	if site != null:
		etages = site.get_etages()
	if not etages.is_empty():
		charger_etage(etages[0], true)
		return
	# Sans SITE du tout (dungeon.tscn lancée directement), l'étage assigné dans l'inspecteur prend le relais. Un site
	# qui n'a pas d'étage est un vrai cas de jeu : on le dit, plutôt que de jouer le niveau d'un autre donjon.
	if site == null and etage_par_defaut != null:
		charger_etage(etage_par_defaut, true)
		return
	push_warning("Donjon sans étage déclaré : %s" % (site.id if site != null else Traduction.texte("DONJON_CHARGER_L_ETAGE_DU_SITE_TEXT_AUCUN_SITE")))
	_message(Traduction.texte("DONJON_CHARGER_L_ETAGE_DU_SITE_TEXT_DONJON_ENCORE"))
	if GameState.equipe_active != null:
		GameState.equipe_active.dans_donjon = false
	# Différé : on est encore dans _ready.
	call_deferred("_rendre_la_main_au_hub")


## Retour au hub quand il n'y a rien à explorer (voir _charger_l_etage_du_site).
func _rendre_la_main_au_hub() -> void:
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


# ==============================================================================
# CHARGEMENT & TRANSITION D'ÉTAGES
# ==============================================================================

func charger_etage(nouvel_etage: DonjonEtage, reinitialiser_pos: bool = true, pos_forcee: Vector2i = Vector2i(-1, -1)) -> void:
	if nouvel_etage == null:
		push_warning("charger_etage : aucun étage à charger")
		return
	etage_actuel = nouvel_etage
	# LA MUSIQUE DE L'ÉTAGE (voir `DonjonEtage.musique`) : changer d'étage change la musique ; un étage sans
	# musique fait silence. Le portier ne redémarre pas un flux déjà en cours.
	Son.jouer_musique(nouvel_etage.musique)
	pas_depuis_combat = 0
	
	if GameState.equipe_active != null:
		if not nouvel_etage.resource_path.is_empty():
			GameState.equipe_active.map = nouvel_etage.resource_path
			
		if pos_forcee != Vector2i(-1, -1):
			pos_joueur = pos_forcee
			dir_joueur = nouvel_etage.direction_arrivee_defaut
		elif not reinitialiser_pos and GameState.equipe_active.position_donjon != Vector2i.ZERO:
			pos_joueur = GameState.equipe_active.position_donjon
			dir_joueur = GameState.equipe_active.direction_donjon
			# ⭐ RENTRER PAR L'ENTRÉE (case E) APRÈS UNE SORTIE : l'équipe reprend le regard d'ARRIVÉE de l'étage,
			# tourné vers l'intérieur du donjon — pas le dernier sens qu'elle avait en sortant. Une reprise en
			# profondeur, elle, garde le regard qu'elle y avait.
			if CodesDonjon.est_de_famille(nouvel_etage.get_code_case(pos_joueur), CodesDonjon.SORTIE):
				dir_joueur = nouvel_etage.direction_arrivee_defaut
		else:
			pos_joueur = nouvel_etage.position_arrivee_defaut
			dir_joueur = nouvel_etage.direction_arrivee_defaut
			
		_sauvegarder_position_equipe()
	else:
		pos_joueur = nouvel_etage.position_arrivee_defaut
		dir_joueur = nouvel_etage.direction_arrivee_defaut
		
	_reveler_autour_joueur()
	_actualiser_vue()
	_message(Traduction.texte("DONJON_CHARGER_ETAGE_TEXT") % etage_actuel.nom_affiche)
	# ON NOTE L'ENTRÉE QU'ON VIENT DE FOULER (voir `_noter_l_entree`) : « le premier se débloque immédiatement », on
	# arrive sur la case entrée du premier étage.
	_noter_l_entree()
	# On arrive parfois SUR une équipe (retrouvée après un téléport, ou venue la secourir) : le log le dit tout de
	# suite, sans qu'on ait à faire un pas.
	_annoncer_les_equipes_ici()


## Annonce dans le log une équipe présente aux coordonnées où l'on se trouve. C'est la règle du MÊME ENDROIT de la
## taverne (GameState.get_equipes_au_meme_endroit) : ce que le log annonce est exactement ce que le bouton
## « Transférer » proposera.
func _annoncer_les_equipes_ici() -> void:
	var equipe := GameState.equipe_active
	if equipe == null or etage_actuel == null:
		return
	# La position de l'équipe doit être celle de l'ÉCRAN : `_sauvegarder_position_equipe` l'écrit à chaque pas, on la
	# resynchronise ici pour que l'annonce ne mente jamais d'une case.
	_sauvegarder_position_equipe()
	for autre in GameState.get_equipes_au_meme_endroit(equipe):
		# LA MÊME RÈGLE QUE LE BOUTON « Transférer » : on DIT LAQUELLE DES DEUX SITUATIONS on parle — sur cette case,
		# ou ailleurs dans ce donjon.
		var meme_case := autre.dans_donjon and equipe.dans_donjon \
			and autre.map == equipe.map and autre.position_donjon == equipe.position_donjon
		_message(Traduction.texte("DONJON_ANNONCER_LES_EQUIPES_ICI_TEXT_ICI_MEMBRE") % [
			autre.nom_equipe,
			Traduction.texte("DONJON_ANNONCER_LES_EQUIPES_ICI_TEXT_CASE") if meme_case else Traduction.texte("DONJON_ANNONCER_LES_EQUIPES_ICI_TEXT_DONJON"),
			autre.membres.size()
		])


## ==============================================================================
## LE JOURNAL DES QUÊTES, SUR PLACE
## ==============================================================================

## Le journal des quêtes, posé à côté du camp : ce qui vient de s'y passer (une salle explorée, une créature
## abattue, un piège désamorcé) s'y lit sur place. Comme le camp, le bouton et l'écran sont construits ici : la scène
## n'a pas à les connaître.
func _installer_le_journal() -> void:
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	# JUSTE APRÈS LE CAMP : l'ordre des boutons d'une colonne est un ordre, pas un sac (camp, journal, retour au hub).
	if btn_camp != null:
		JournalDesQuetes.poser_le_bouton(btn_camp, _ouvrir_le_journal)


func _ouvrir_le_journal() -> void:
	if journal_quetes == null:
		return
	# Le camp est déjà un écran plein : on ne le recouvre pas.
	if menu_camp != null and menu_camp.visible:
		return
	journal_quetes.ouvrir()




## ==============================================================================
## DÉPLACEMENTS, ENTRÉES CLAVIER & BROUILLARD DE GUERRE
## ==============================================================================

## LES RACCOURCIS CLAVIER DU DONJON — tous lus dans `Touches`, jamais un code de touche écrit ici.
##
##   • Z Q S D (et les flèches) : avancer, tourner à gauche, reculer, tourner à droite ;
##   • 1 à 6 : la fiche du membre de l'équipe (le même geste que cliquer sa vignette) ;
##   • C : le camp (Échap le referme) ; J : le journal des quêtes ;
##   • E : Activer / Ouvrir ; G : le menu « Autres actions » (désamorcer, crocheter, enfoncer) ; F : Fouiller.
func _unhandled_input(event: InputEvent) -> void:
	if etage_actuel == null:
		return
	# La question de sortie automatique, un choix de destination ou un choix d'acteur ouvert : aucune touche
	# ne fait marcher l'équipe.
	if _sortie_automatique_ouverte() or _choix_de_destination_ouvert() or _choix_d_acteur_ouvert():
		return
	# LE CAMP ouvert est modal : Échap le referme (MenuCamp le fait aussi de son côté), et rien d'autre ne
	# passe — ni une touche, ni une flèche.
	if menu_camp != null and menu_camp.visible:
		if Touches.est(event, Touches.FERMER):
			menu_camp.fermer()
		return
	# UNE FICHE DE PERSONNAGE ouverte l'est aussi : Échap la referme elle-même (voir PopupFichePerso) et les
	# touches 1 à 6 passent d'un membre à l'autre. Le reste ne fait rien derrière elle.
	if popup_fiche_perso != null and popup_fiche_perso.visible:
		var rang_ouvert := Touches.fiche_demandee(event)
		if rang_ouvert > 0:
			_on_carte_equipe_pressed(rang_ouvert - 1)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		# Les six fiches de l'équipe : la touche 1 ouvre celle du premier membre, 2 du deuxième…
		var numero_de_fiche := Touches.fiche_demandee(event)
		if numero_de_fiche > 0:
			_on_carte_equipe_pressed(numero_de_fiche - 1)
			return
		if Touches.est(event, Touches.CAMP):
			_on_bouton_Camp_pressed()
			return
		if Touches.est(event, Touches.JOURNAL):
			_ouvrir_le_journal()
			return
		# E comme Activer / Ouvrir : un autel à prier, un coffre à ouvrir. C'est le SEUL geste qui ne
		# coûte ni temps ni fatigue — on ne fait que tendre la main.
		if Touches.est(event, Touches.ENTRER):
			_on_bouton_activer_pressed()
			return
		# G comme « Autres actions » : ouvre (ou referme) le menu qui range désamorcer, crocheter et enfoncer.
		if Touches.est(event, Touches.AUTRES_ACTIONS):
			_basculer_le_menu_autres_actions()
			return
		# F comme Fouiller : la recherche ne demande pas la souris.
		if Touches.est(event, Touches.FOUILLER):
			_on_bouton_fouiller_pressed()
			return
		# Z Q S D : avancer, reculer, tourner — le même geste que les quatre flèches du clavier.
		if Touches.est(event, Touches.AVANCER):
			_deplacer(1)
			return
		if Touches.est(event, Touches.RECULER):
			_deplacer(-1)
			return
		if Touches.est(event, Touches.TOURNER_GAUCHE):
			_tourner(-1)
			return
		if Touches.est(event, Touches.TOURNER_DROITE):
			_tourner(1)
			return
	# Les FLÈCHES restent le second clavier du déplacement (les actions `ui_*` du moteur) : même geste que
	# Z Q S D, pour qui n'a pas l'habitude du pavé directionnel. Le camp et la fiche, déjà ouverts, ont rendu
	# la main plus haut : une flèche ne fait donc jamais marcher l'équipe derrière eux.
	if event.is_action_pressed("ui_up"):
		_deplacer(1)
	elif event.is_action_pressed("ui_down"):
		_deplacer(-1)
	elif event.is_action_pressed("ui_left"):
		_tourner(-1)
	elif event.is_action_pressed("ui_right"):
		_tourner(1)


## ==============================================================================
## LE MENU « AUTRES ACTIONS »
## ==============================================================================

## Les libellés qui portent une touche se réécrivent depuis `Touches` : changer une touche dans les options
## change aussi ce qui est écrit sur le bouton.
func _ecrire_les_libelles_des_actions() -> void:
	if btn_activer != null:
		btn_activer.text = Traduction.texte("DONJON_LIBELLES_DES_ACTIONS_TEXT_ACTIVER_OUVRIR") % Touches.rappel(Touches.ENTRER)
	if btn_fouiller != null:
		btn_fouiller.text = Traduction.texte("DONJON_LIBELLES_DES_ACTIONS_TEXT_FOUILLER") % Touches.rappel(Touches.FOUILLER)
	if btn_autres_actions != null:
		btn_autres_actions.text = Traduction.texte("DONJON_LIBELLES_DES_ACTIONS_TEXT_AUTRES_ACTIONS") % Touches.rappel(Touches.AUTRES_ACTIONS)
	if btn_camp != null:
		btn_camp.text = Traduction.texte("DONJON_LIBELLES_DES_ACTIONS_TEXT_CAMP") % Touches.rappel(Touches.CAMP)


## Le bouton « Autres actions » (et la touche G) ouvre ou referme le menu des trois gestes. Grisé, le bouton
## ne l'ouvre pas : c'est `_actualiser_les_gestes` qui le grise quand aucun des trois n'a rien à faire ici.
func _basculer_le_menu_autres_actions() -> void:
	if menu_autres_actions == null:
		return
	if btn_autres_actions != null and btn_autres_actions.disabled:
		_fermer_le_menu_autres_actions()
		return
	menu_autres_actions.visible = not menu_autres_actions.visible


## Referme le menu : après un geste choisi, ou dès que plus aucun des trois n'est possible.
func _fermer_le_menu_autres_actions() -> void:
	if menu_autres_actions != null:
		menu_autres_actions.visible = false


# ==============================================================================
# LES QUATRE FLÈCHES DE DIRECTION (pavé discret sur la vue 3D)
# ==============================================================================

## LE PAVÉ EN CROIX, en bas à DROITE de la vue 3D, collé sur la gauche du panneau latéral (journal, carte) :
## ▲ devant, ▼ derrière, ◀ et ▶ pour tourner. Semi-transparent à contour doré, il double le clavier sans le
## remplacer ; les boutons ne prennent pas le focus.
func _installer_les_fleches_de_direction() -> void:
	if vue_couloir == null:
		return
	var support := Control.new()
	support.name = "FlechesDeDirection"
	support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vue_couloir.add_child(support)
	support.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var croix := Control.new()
	croix.name = "Croix"
	croix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	support.add_child(croix)
	var pas := TAILLE_FLECHE_DIRECTION + ESPACEMENT_FLECHES_DIRECTION
	var cote := pas * 3.0 - ESPACEMENT_FLECHES_DIRECTION
	croix.anchor_left = 1.0
	croix.anchor_top = 1.0
	croix.anchor_right = 1.0
	croix.anchor_bottom = 1.0
	croix.offset_left = -cote - ECART_FLECHES_PANNEAU
	croix.offset_top = -cote - MARGE_FLECHES_DIRECTION
	croix.offset_right = -ECART_FLECHES_PANNEAU
	croix.offset_bottom = -MARGE_FLECHES_DIRECTION
	_creer_une_fleche_de_direction(
		croix, "FlecheAvant", "▲", Vector2i(1, 0),
		Traduction.texte("DONJON_INSTALLER_LES_FLECHES_DE_DIRECTION_TEXT_AVANCER_FLECHE") % Touches.nom_de_touche(Touches.touche_de(Touches.AVANCER)),
		_sur_fleche_avant
	)
	_creer_une_fleche_de_direction(
		croix, "FlecheGauche", "◀", Vector2i(0, 1),
		Traduction.texte("DONJON_INSTALLER_LES_FLECHES_DE_DIRECTION_TEXT_TOURNER_GAUCHE") % Touches.nom_de_touche(Touches.touche_de(Touches.TOURNER_GAUCHE)),
		_sur_fleche_gauche
	)
	_creer_une_fleche_de_direction(
		croix, "FlecheDroite", "▶", Vector2i(2, 1),
		Traduction.texte("DONJON_INSTALLER_LES_FLECHES_DE_DIRECTION_TEXT_TOURNER_DROITE") % Touches.nom_de_touche(Touches.touche_de(Touches.TOURNER_DROITE)),
		_sur_fleche_droite
	)
	_creer_une_fleche_de_direction(
		croix, "FlecheReculer", "▼", Vector2i(1, 2),
		Traduction.texte("DONJON_INSTALLER_LES_FLECHES_DE_DIRECTION_TEXT_RECULER_FLECHE") % Touches.nom_de_touche(Touches.touche_de(Touches.RECULER)),
		_sur_fleche_reculer
	)


func _creer_une_fleche_de_direction(
	parent: Control, nom: String, glyphe: String, case_grille: Vector2i, infobulle: String, action: Callable
) -> Button:
	var bouton := Button.new()
	bouton.name = nom
	bouton.text = glyphe
	bouton.tooltip_text = infobulle
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bouton.add_theme_font_size_override("font_size", 20)
	bouton.add_theme_stylebox_override("normal", _style_de_fleche(
		Color(0.05, 0.04, 0.03, 0.26), Color(COULEUR_OR_FLECHE.r, COULEUR_OR_FLECHE.g, COULEUR_OR_FLECHE.b, 0.55)
	))
	bouton.add_theme_stylebox_override("hover", _style_de_fleche(
		Color(0.20, 0.15, 0.07, 0.48), Color(COULEUR_OR_FLECHE.r, COULEUR_OR_FLECHE.g, COULEUR_OR_FLECHE.b, 0.90)
	))
	bouton.add_theme_stylebox_override("pressed", _style_de_fleche(
		Color(0.38, 0.29, 0.11, 0.55), Color(1.0, 0.90, 0.56, 0.95)
	))
	bouton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	bouton.add_theme_color_override("font_color", Color(COULEUR_OR_FLECHE.r, COULEUR_OR_FLECHE.g, COULEUR_OR_FLECHE.b, 0.80))
	bouton.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.60, 0.95))
	bouton.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.78, 1.0))
	parent.add_child(bouton)
	var pas := TAILLE_FLECHE_DIRECTION + ESPACEMENT_FLECHES_DIRECTION
	bouton.position = Vector2(float(case_grille.x) * pas, float(case_grille.y) * pas)
	bouton.custom_minimum_size = Vector2(TAILLE_FLECHE_DIRECTION, TAILLE_FLECHE_DIRECTION)
	bouton.size = bouton.custom_minimum_size
	bouton.pressed.connect(action)
	return bouton


func _style_de_fleche(fond: Color, contour: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fond
	style.border_color = contour
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.22)
	style.shadow_size = 2
	return style


## Vrai quand un geste de direction peut partir : un étage est ouvert, aucune question ne bloque l'écran,
## et le camp n'est pas ouvert. Le clavier et les flèches passent tous les deux par cette règle.
func _peut_diriger_le_groupe() -> bool:
	if etage_actuel == null:
		return false
	if _sortie_automatique_ouverte() or _choix_de_destination_ouvert() or _choix_d_acteur_ouvert():
		return false
	if menu_camp != null and menu_camp.visible:
		return false
	if popup_fiche_perso != null and popup_fiche_perso.visible:
		return false
	return true


func _sur_fleche_avant() -> void:
	if _peut_diriger_le_groupe():
		_deplacer(1)


func _sur_fleche_reculer() -> void:
	if _peut_diriger_le_groupe():
		_deplacer(-1)


func _sur_fleche_gauche() -> void:
	_tourner(-1)


func _sur_fleche_droite() -> void:
	_tourner(1)


func _tourner(sens: int) -> void:
	if not _peut_diriger_le_groupe():
		return
	var direction_depart := dir_joueur
	var lacet_visuel: Variant = null
	if vue_couloir != null and vue_couloir.camera() != null:
		lacet_visuel = vue_couloir.camera().rotation.y
	dir_joueur = (dir_joueur + (4 + sens)) % 4
	_sauvegarder_position_equipe()
	_actualiser_vue()
	# LA ROTATION : fluide, sans bond — la caméra tourne sur place de son ancien regard vers le nouveau.
	if vue_couloir != null:
		vue_couloir.animer_la_rotation(direction_depart, lacet_visuel)


func _deplacer(sens: int) -> void:
	# La question de sortie automatique, un choix de destination ou un choix d'acteur ouvert : pas un pas de plus.
	if _sortie_automatique_ouverte() or _choix_de_destination_ouvert() or _choix_d_acteur_ouvert():
		return
	# IMMOBILISÉ PAR SA CHARGE : pas un pas de plus ; le message dit quoi faire (jeter).
	var bloque := _membre_immobilise()
	if not bloque.is_empty():
		_message(str(bloque.get("message", "")))
		return

	var depart := pos_joueur
	var direction_depart := dir_joueur
	var cible := pos_joueur + (DIRECTIONS[dir_joueur] * sens)
	var passage_secret := false
	
	if etage_actuel.est_mur(cible):
		# Un PASSAGE SECRET déjà révélé se traverse ; tant qu'il ne l'est pas, la pierre reste de la pierre.
		var passage := _objet_cache(cible)
		if passage.is_empty() or not _est_revele(cible) or not passage.has("vers"):
			_message(Traduction.texte("DONJON_DEPLACER_TEXT_MUR_BLOQUE"))
			return
		var vers: Vector2i = passage.get("vers", cible)
		cible = vers
		passage_secret = true
		
	var code_cible := etage_actuel.get_code_case(cible)
	# ⭐ UNE PORTE NE SE TRAVERSE PLUS EN MARCHANT — MÊME DÉVERROUILLÉE (auteur, 31 déc. 2026 : « les portes
	# passent par la commande E (utiliser/ouvrir) même lorsqu'elles sont déverrouillées (le déplacement ne nous
	# fait plus "traverser" une porte) »). C'est le geste E qui la franchit et qui joue son son
	# (`_on_bouton_activer_pressed` → `_franchir_la_porte`). Verrouillée, le refus dit son mot.
	if _est_une_porte(code_cible):
		if _porte_verrouillee(cible):
			_message(_message_de_la_porte_verrouillee(cible))
		else:
			_message(Traduction.texte("DONJON_DEPLACER_TEXT_PORTE_FRANCHIR") % Touches.rappel(Touches.ENTRER))
		return
	# Un PLACEABLE qui déclare `bloque_le_passage` ferme sa case tant qu'il n'est pas ouvert : un coffre
	# (coffres_ouverts), une herse ou une serrure cédée (serrures_ouvertes). Une fois ouvert, on passe.
	if _placeable_bloque_le_passage(cible):
		var evt_bloque: Dictionary = etage_actuel.evenements_cases.get(cible, {})
		var message_blocage := ""
		if _placeable_cache_non_revele(cible):
			# Un placeable CACHÉ (`is_hidden`) que la Fouille n'a pas encore révélé ne se trahit pas : ni son
			# nom, ni son verrou, ni le texte de son piège. Il barre le passage, c'est tout.
			message_blocage = Traduction.texte("DONJON_DEPLACER_TEXT_OBSTACLE_CACHE")
		else:
			# Le message de la CASE, jamais celui de son PIÈGE : un dard ne surgit pas d'une serrure parce
			# qu'un coffre fermé bloque le passage (voir CaseDonjon.get_message_de_la_case).
			message_blocage = CaseDonjon.get_message_de_la_case(evt_bloque)
		if message_blocage.strip_edges().is_empty():
			if CodesDonjon.est_de_famille(code_cible, CodesDonjon.COFFRE):
				message_blocage = Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_COFFRE_FERME") % \
					Touches.nom_de_touche(Touches.touche_de(Touches.ENTRER))
			else:
				message_blocage = Traduction.texte("DONJON_DEPLACER_TEXT_MUR_BLOQUE")
		_message(message_blocage)
		return

	pos_joueur = cible
	_apres_le_pas(depart, direction_depart, sens, code_cible, false)
	# Se glisser dans un passage se raconte à la suite du journal, sans effacer le message de la case.
	if passage_secret:
		_message(Traduction.texte("DONJON_DEPLACER_TEXT_PASSAGE_SECRET"))


## CE QU'UN PAS FAIT À L'ARRIVÉE SUR UNE CASE : le son de la porte si le geste la franchit, le compteur de
## pas, le temps (DonjonEtage.minutes_par_pas) et la fatigue (c'est ce qui fait tomber la nuit sous terre et
## use l'équipe qui marche), la sauvegarde de la position, la révélation autour, la vue et son animation de
## pas, les messages d'aubes / de fatigue, le check passif (sauf sur un piège qui va se déclencher, et AVANT
## l'événement pour qu'un combat ne l'efface pas), l'événement de la case et les autres équipes.
## Un seul endroit pour la MARCHE (`_deplacer`) et pour le FRANCHISSEMENT d'une porte par le geste
## (`_franchir_la_porte`).
func _apres_le_pas(
	depart: Vector2i, direction_depart: int, sens: int, code_cible: String, son_de_porte: bool
) -> void:
	if son_de_porte:
		Son.jouer_le_son_de_porte(CaseDonjon.get_placeable(_evenement(pos_joueur)), etage_actuel)
	pas_depuis_combat += 1
	var fatigue_avant: String = GameState.get_nom_fatigue_equipe()
	var aubes: int = GameState.avancer_de_minutes(minutes_par_pas_etage(), Fatigue.PAR_HEURE_DONJON, 1)
	_actualiser_horloge()
	_journaliser_les_effets_du_temps()
	_sauvegarder_position_equipe()
	_reveler_autour_joueur()
	var position_visuelle_depart: Variant = null
	if vue_couloir != null and vue_couloir.camera() != null:
		position_visuelle_depart = vue_couloir.camera().position
	_actualiser_vue()
	# LE PAS DE MARCHE : la caméra glisse de la case quittée jusqu'à celle d'arrivée. Seulement pour un pas
	# réellement fait vers une case voisine (un passage secret qui saute ailleurs ne traverse pas les murs).
	if vue_couloir != null and absi(depart.x - pos_joueur.x) + absi(depart.y - pos_joueur.y) == 1:
		vue_couloir.animer_le_deplacement(depart, direction_depart, sens, position_visuelle_depart)
	if aubes > 0:
		_message(Traduction.texte("DONJON_DEPLACER_TEXT_AUBES"))
	elif GameState.get_nom_fatigue_equipe() != fatigue_avant:
		var palier: PalierFatigue = GameState.get_palier_fatigue_equipe()
		_message(Traduction.texte("PARTIE_REGION_TEXT_FATIGUE") % [palier.nom, palier.description])
	# UN PIÈGE QUI VA SE DÉCLENCHER SUR CE PAS : son jet passif ne doit pas être rejoué (et réussir) APRÈS
	# coup, alors que le piège vient de parler. On le note AVANT l'événement de case.
	var piege_sur_le_pas := _un_piege_va_se_declencher(pos_joueur)
	# LE CHECK PASSIF PASSE AVANT L'ÉVÉNEMENT DE CASE : si la case déclenche un combat (rencontre aléatoire,
	# gardien), l'indice est déjà écrit dans le journal de l'expédition, qui survit au changement de scène
	# (voir GameState.journal_donjon).
	var pos_avant_evenement := pos_joueur
	var etage_avant_evenement := etage_actuel
	if not piege_sur_le_pas:
		_actualiser_indice()
	_verifier_evenement_case(code_cible)
	# UNE AUTRE ÉQUIPE SUR CETTE CASE ? On le dit (voir `_annoncer_les_equipes_ici`) : même règle que la taverne.
	_annoncer_les_equipes_ici()
	# Si l'événement a DÉPLACÉ l'équipe (téléporteur, escalier, monte-charge), le check passif se refait à la
	# nouvelle case — comme avant. `_signaler_l_indice` évite de redire un indice déjà donné.
	if not piege_sur_le_pas and (pos_joueur != pos_avant_evenement or etage_actuel != etage_avant_evenement):
		_actualiser_indice()


func _reveler_autour_joueur() -> void:
	if etage_actuel == null:
		return
	# Révèle la case du joueur et les 8 cases adjacentes (rayon 1)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := pos_joueur + Vector2i(dx, dy)
			var cle := "%s:%d,%d" % [etage_actuel.id_etage, c.x, c.y]
			if not cle in GameState.cases_explorees:
				GameState.cases_explorees.append(cle)
				# LA QUÊTE : une case de plus, dans CET étage (voir Quetes.signaler).
				Quetes.signaler(int(GameConstants.TypeObjectif.EXPLORER), "", 1.0, etage_actuel.id_etage)

func _sauvegarder_position_equipe() -> void:
	if GameState.equipe_active != null:
		GameState.equipe_active.position_donjon = pos_joueur
		GameState.equipe_active.direction_donjon = dir_joueur


## ==============================================================================
## ÉVÉNEMENTS DE CASES (Escaliers, Coffres, Boss, Combats aléatoires)
## ==============================================================================

## Un piège de case (voir Engine/combat/piege.gd) ne se déclenche qu'UNE fois — SAUF s'il est RÉARMABLE
## (`FichePiege.reutilisable`) : celui-là ne s'inscrit pas dans `GameState.pieges_declenches`, reste armé et
## repique au pas suivant (ou au geste suivant). La mémoire vit dans GameState (donc dans la sauvegarde),
## jamais dans la ressource de l'étage, qui reste intacte. Un piège écrit en dictionnaire n'a pas de fiche :
## il reste à usage unique.
## `coord` est la case qui porte le piège : celle où l'on se tient (`_verifier_evenement_case`) OU celle
## qu'on ouvre ou qu'on désamorce à portée (`_declencher_le_piege_du_placeable`, bouton Désamorcer) — la clé
## de mémoire est celle de CETTE case, jamais celle de `pos_joueur` (un coffre piégé devant soi n'est pas la
## case où l'on se tient).
## `declencheur` : celui dont l'échec cuisant de désamorçage vient de déclencher le piège (voir
## `Piege.get_cibles`) — un piège « premier » ou « au hasard » le prend LUI ; un piège « équipe » prend tout
## le monde. `null` = déclenché sans désamorceur (on marche dessus, on ouvre un coffre piégé).
func _declencher_piege(evt: Dictionary, coord: Vector2i, declencheur: FicheEntite = null) -> void:
	var cle := _cle_de_case(coord)
	if cle in GameState.pieges_declenches:
		return
	# Un piège DÉSAMORCÉ est mort : même déclenché de force, il ne fait plus rien.
	if cle in GameState.pieges_desamorces:
		return
	var fiche_du_piege := CaseDonjon.get_piege(evt)
	if fiche_du_piege == null or not fiche_du_piege.reutilisable:
		GameState.pieges_declenches.append(cle)

	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres.assign(GameState.equipe_active.membres)

	# Le SON du piège : celui du placeable piégé (`FichePlaceable.son_piege`), sinon celui de la fiche
	# (`FichePiege.son`), sinon le repli générique `ConfigurationPartie.son_piege_generique`.
	Son.jouer_le_son_de_piege(CaseDonjon.get_placeable(evt), CaseDonjon.get_piege(evt))
	# Le SYSTÈME de règles part avec l'appel : c'est lui qui juge les sauvegardes des effets d'un piège en ressource
	# (voir Piege.appliquer_les_effets).
	# Un piège REPÉRÉ se déclenche quand même ; l'équipe se met simplement en posture de défense le temps
	# de la résolution (voir `Piege.declencher`, son dernier paramètre).
	for ligne in Piege.declencher(evt, membres, regles, declencheur, _est_piege_revele(coord)):
		_message(ligne)
	_actualiser_bandeau_equipe()
	# Le piège a parlé : l'indice du check passif n'a plus rien à apprendre, et pourra se redire plus tard.
	dernier_indice = ""


## Le piège de cette case attend-il le PAS du joueur ? Oui pour une case « PIEGE » (ancien dictionnaire
## ou `FichePiege`) et pour un placeable AU SOL qui ne porte que son piège — une dalle, une lame cachée.
## Non pour un coffre, une porte ou un placeable à USAGE (autel, levier) : leur piège se déclenche au
## GESTE (`_declencher_le_piege_du_placeable`, à l'ouverture ou à l'usage), jamais en marchant dessus.
func _est_un_piege_sous_le_pas(evt: Dictionary) -> bool:
	if evt.get("type") == "PIEGE":
		return true
	if CaseDonjon.get_piege(evt) == null:
		return false
	var placeable := CaseDonjon.get_placeable(evt)
	if placeable == null:
		return true
	if placeable.a_un_usage():
		return false
	var code := etage_actuel.get_code_case(pos_joueur)
	if _est_une_porte(code) or CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		return false
	return true


## Un piège ARMÉ est-il sur la case COURANTE et va-t-il partir au pas qui vient ? Sert au check passif :
## un piège qui se déclenche a parlé, son indice passif n'a plus lieu d'être jeté sur ce même pas.
func _un_piege_va_se_declencher(coord: Vector2i) -> bool:
	if coord != pos_joueur:
		return false
	var evt := _evenement(coord)
	if not _est_un_piege_sous_le_pas(evt):
		return false
	var cle := _cle_de_case(coord)
	return not cle in GameState.pieges_desamorces and not cle in GameState.pieges_declenches


func _verifier_evenement_case(code: String) -> void:
	var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, pos_joueur.x, pos_joueur.y]
	var evt: Dictionary = etage_actuel.evenements_cases.get(pos_joueur, {})
	
	# 1. Événement personnalisé défini dans evenements_cases (Texte, Téléporteur...)
	if evt.get("type") == "TELEPORTEUR" and evt.has("vers"):
		pos_joueur = evt.vers
		_sauvegarder_position_equipe()
		_reveler_autour_joueur()
		_actualiser_vue()
		_message(evt.get("message", Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_FLASH_LUMINEUX")))
		return
	elif evt.get("type") == "TEXTE":
		_message(evt.get("message", ""))
		return
	elif _est_un_piege_sous_le_pas(evt):
		# Un piège DÉSAMORCÉ ne parle plus du tout : on passe dessus comme sur une case ordinaire.
		if _cle_de_case(pos_joueur) in GameState.pieges_desamorces:
			return
		# Un piège REPÉRÉ se déclenche aussi ; l'équipe se met alors en posture de défense le temps du
		# déclenchement (voir `_declencher_piege` / `Piege.declencher`).
		_declencher_piege(evt, pos_joueur)
		return

	# 1 bis. LIAISON PROPRE À LA CASE (escalier / monte-charge) : elle PRIME sur les Connexions (Escaliers) de
	# l'étage. Une seule destination = on y va directement ; plusieurs = le joueur choisit.
	var destinations_case: Array[Dictionary] = etage_actuel.destinations_de_case(pos_joueur)
	if not destinations_case.is_empty():
		_proposer_les_destinations_de_case(destinations_case)
		return

	# 2. Comportement standard selon le code de la case
	if CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE):
		# LA CASE DEVIENT UNE ENTRÉE CONNUE DE LA PARTIE (voir EntreesDonjon) : elle se proposera au bouton
		# « Entrer » de la carte, si le donjon en connaît plusieurs.
		_noter_l_entree()
		# ET LA QUESTION SORTIE AUTOMATIQUE S'OUVRE (demande de l'auteur) : plus besoin de cliquer le bouton
		# « Sortir du donjon » pour repartir sur la carte de la région — marcher sur l'entrée suffit.
		_message(Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_ENTREE_DONJON"))
		_demander_de_quitter_vers_la_carte()
		
	elif CodesDonjon.est_de_famille(code, CodesDonjon.PORTE) or CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE):
		_message(Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_FRANCHISSEZ_LOURDE"))
		
	elif CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS):
		if not etage_actuel.chemin_etage_inferieur.is_empty() and ResourceLoader.exists(etage_actuel.chemin_etage_inferieur):
			var suivant: DonjonEtage = load(etage_actuel.chemin_etage_inferieur)
			charger_etage(suivant, true, etage_actuel.pos_arrivee_inferieur)
			GameState.sauvegarder_partie()
		else:
			_message(Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_5"))
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT):
		if not etage_actuel.chemin_etage_superieur.is_empty() and ResourceLoader.exists(etage_actuel.chemin_etage_superieur):
			var precedent: DonjonEtage = load(etage_actuel.chemin_etage_superieur)
			charger_etage(precedent, true, etage_actuel.pos_arrivee_superieur)
			GameState.sauvegarder_partie()
		else:
			_message(Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_6"))
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		# UN COFFRE NE S'OUVRE PAS EN MARCHANT DESSUS : c'est le geste « Activer / Ouvrir » qui l'ouvre — sans cela
		# un coffre PIÉGÉ s'ouvrirait tout seul, sans occasion de le DÉSAMORCER.
		_message(
			Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_COFFRE_FERME")
			% Touches.nom_de_touche(Touches.touche_de(Touches.ENTRER))
		)
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.BOSS):
		# LA RENCONTRE DU GARDIEN : celle de son PLACEABLE d'abord, sinon celle de l'étage (voir
		# rencontre_de_gardien). Vide = il n'y a personne à affronter ici.
		var rencontre_boss: Array[Dictionary] = rencontre_de_gardien(evt)
		if not cle_case in GameState.boss_vaincus and not rencontre_boss.is_empty():
			GameState.boss_vaincus.append(cle_case)
			# LE BUTIN D'UN BOSS : le trésor du gardien s'il en porte un s'ajoute aux dépouilles des monstres, et
			# le trésor de l'ÉTAGE n'est qu'un REPLI (voir ButinDuCombat). Jamais la fiche de rencontre : un boss
			# n'est pas une rencontre aléatoire.
			var gardien: FichePlaceable = CaseDonjon.get_placeable(evt)
			_lancer_combat_du_donjon(rencontre_boss, false, false, ButinDuCombat.d_un_gardien(gardien, etage_actuel))
		else:
			_message(Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_SALLE_GARDIEN"))
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.SOL):
		_tenter_rencontre()


## ==============================================================================
## LES LIAISONS PROPRES À UNE CASE (escalier à débouché multiple, monte-charge)
## ==============================================================================

## UNE OU PLUSIEURS DESTINATIONS POUR LA CASE FOULÉE : on ne garde que celles qui mènent à un vrai
## `DonjonEtage` existant. Aucune valide = on le dit et l'on reste sur place ; une seule = on y va
## directement ; plusieurs = on demande au joueur laquelle il veut (fenêtre modale).
func _proposer_les_destinations_de_case(destinations: Array[Dictionary]) -> void:
	var valides: Array[Dictionary] = []
	for destination in destinations:
		var chemin := str(destination.get("chemin", "")).strip_edges()
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var chargee: Resource = load(chemin)
		if not (chargee is DonjonEtage):
			continue
		var arrivee: Vector2i = destination.get("arrivee", Vector2i(1, 1))
		valides.append({"chemin": chemin, "arrivee": arrivee, "etage": chargee as DonjonEtage})
	if valides.is_empty():
		_message(Traduction.texte("DONJON_PROPOSER_LES_DESTINATIONS_DE_CASE_TEXT"))
		return
	if valides.size() == 1:
		_voyager_vers_la_destination(valides[0])
		return
	_ouvrir_le_choix_de_destination(valides)


## LA FENÊTRE DU CHOIX : un bouton par destination (nom de l'étage + case d'arrivée), et « Renoncer » pour
## rester sur place. Construite à neuf à chaque ouverture : les boutons portent toujours les destinations de
## la case qu'on vient de fouler, et la fenêtre se libère en se fermant.
func _ouvrir_le_choix_de_destination(valides: Array[Dictionary]) -> void:
	var dialogue := AcceptDialog.new()
	dialogue.name = "ChoixDestination"
	dialogue.title = Traduction.texte("DONJON_CHOIX_DE_DESTINATION_TEXT_CHOISIR_DESTINATION")
	dialogue.dialog_text = Traduction.texte("DONJON_CHOIX_DE_DESTINATION_TEXT_PLUSIEURS_DESTINATIO")
	dialogue.ok_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue.always_on_top = true
	dialogue.exclusive = true
	for destination in valides:
		var etage_cible: DonjonEtage = destination.get("etage", null) as DonjonEtage
		var arrivee: Vector2i = destination.get("arrivee", Vector2i(1, 1))
		var bouton := dialogue.add_button(_libelle_de_destination(etage_cible, arrivee), false, "")
		bouton.pressed.connect(_choisir_une_destination.bind(dialogue, destination))
	dialogue.confirmed.connect(_fermer_le_choix_de_destination.bind(dialogue))
	dialogue.close_requested.connect(_fermer_le_choix_de_destination.bind(dialogue))
	add_child(dialogue)
	popup_choix_destination = dialogue
	dialogue.popup_centered()


## LE LIBELLÉ D'UN BOUTON DE DESTINATION : le nom de l'étage et la case d'arrivée (deux destinations vers le
## même étage restent distinctes), avec le nom du fichier si l'étage n'en déclare pas.
func _libelle_de_destination(etage_cible: DonjonEtage, arrivee: Vector2i) -> String:
	var nom := etage_cible.nom_affiche.strip_edges() if etage_cible != null else ""
	if nom.is_empty() and etage_cible != null:
		nom = etage_cible.resource_path.get_file().get_basename()
	if nom.is_empty():
		nom = Traduction.texte("DONJON_LIBELLE_DE_DESTINATION_TEXT")
	return "%s  (%d, %d)" % [nom, arrivee.x, arrivee.y]


func _choisir_une_destination(dialogue: AcceptDialog, destination: Dictionary) -> void:
	_fermer_le_choix_de_destination(dialogue)
	_voyager_vers_la_destination(destination)


## LE DÉPLACEMENT VERS LA DESTINATION CHOISIE : même geste que les escaliers (`charger_etage` avec la case
## d'arrivée forcée, puis la sauvegarde de la partie).
func _voyager_vers_la_destination(destination: Dictionary) -> void:
	var etage_cible: DonjonEtage = destination.get("etage", null) as DonjonEtage
	if etage_cible == null:
		var chemin := str(destination.get("chemin", "")).strip_edges()
		if not chemin.is_empty() and ResourceLoader.exists(chemin):
			etage_cible = load(chemin) as DonjonEtage
	if etage_cible == null:
		_message(Traduction.texte("DONJON_PROPOSER_LES_DESTINATIONS_DE_CASE_TEXT"))
		return
	var arrivee: Vector2i = destination.get("arrivee", Vector2i(1, 1))
	charger_etage(etage_cible, true, arrivee)
	GameState.sauvegarder_partie()


func _fermer_le_choix_de_destination(dialogue: AcceptDialog) -> void:
	if dialogue == null or not is_instance_valid(dialogue) or dialogue.is_queued_for_deletion():
		return
	if popup_choix_destination == dialogue:
		popup_choix_destination = null
	if dialogue.visible:
		dialogue.hide()
	dialogue.queue_free()


## Vrai quand la fenêtre de choix d'une destination bloque le déplacement (comme `_sortie_automatique_ouverte`).
func _choix_de_destination_ouvert() -> bool:
	return popup_choix_destination != null \
		and is_instance_valid(popup_choix_destination) \
		and popup_choix_destination.visible


## ==============================================================================
## LE CHOIX D'UN ACTEUR POUR UN GESTE (crocheter, enfoncer)
## ==============================================================================
## Un seul membre vivant : il s'y colle tout de suite, sans fenêtre. Plusieurs : une fenêtre modale, un
## bouton par membre (même forme que le choix d'une destination). C'est l'acteur choisi qui tente le geste
## et, si un piège à cible unique part, c'est LUI qui l'encaisse (voir `Piege.get_cibles`).
func _membres_vivants(membres: Array[FicheEntite]) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	return vivants


## Demande QUI fait le geste quand il y a plusieurs membres vivants. `competence` est celle que le
## geste va jouer (« crochetage », « athletisme »…) : son bonus total s'affiche entre parenthèses à
## côté du nom, pour que le joueur voie tout de suite qui a le plus de chances de réussir. Le total
## vient de `FicheEntite.get_total_competence`, le même chiffre que la fiche du héros et que le jet :
## « +N » en d20, valeur brute en d100. Vide = le nom seul.
func _demander_un_acteur(
	titre: String, question: String, membres: Array[FicheEntite], competence: String, au_choix: Callable
) -> void:
	if membres.is_empty():
		return
	if membres.size() == 1:
		if au_choix.is_valid():
			au_choix.call(membres[0])
		return
	_fermer_le_choix_d_acteur()
	var dialogue := AcceptDialog.new()
	dialogue.name = "ChoixActeur"
	dialogue.title = titre
	dialogue.dialog_text = question
	dialogue.ok_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue.always_on_top = true
	dialogue.exclusive = true
	for membre in membres:
		var texte := membre.nom
		if not competence.is_empty():
			var total := membre.get_total_competence(competence)
			var nombre := (
				GameConstants.formater_modificateur(total)
				if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
				else str(total)
			)
			texte = "%s (%s)" % [membre.nom, nombre]
		var bouton := dialogue.add_button(texte, false, "")
		bouton.pressed.connect(_choisir_un_acteur.bind(dialogue, membre, au_choix))
	dialogue.confirmed.connect(_fermer_le_choix_d_acteur.bind(dialogue))
	dialogue.close_requested.connect(_fermer_le_choix_d_acteur.bind(dialogue))
	add_child(dialogue)
	popup_choix_acteur = dialogue
	dialogue.popup_centered()


func _choisir_un_acteur(dialogue: AcceptDialog, membre: FicheEntite, au_choix: Callable) -> void:
	_fermer_le_choix_d_acteur(dialogue)
	if au_choix.is_valid():
		au_choix.call(membre)


func _fermer_le_choix_d_acteur(dialogue: AcceptDialog = null) -> void:
	var cible := dialogue if dialogue != null else popup_choix_acteur
	if cible == null or not is_instance_valid(cible) or cible.is_queued_for_deletion():
		return
	if popup_choix_acteur == cible:
		popup_choix_acteur = null
	if cible.visible:
		cible.hide()
	cible.queue_free()


func _choix_d_acteur_ouvert() -> bool:
	return popup_choix_acteur != null \
		and is_instance_valid(popup_choix_acteur) \
		and popup_choix_acteur.visible


## Le tirage de rencontre, sur le compteur des pas : plus on s'attarde sous terre (marcher, mais aussi fouiller),
## plus on risque de croiser quelque chose.
func _tenter_rencontre() -> void:
	var chance_combat := pas_depuis_combat * etage_actuel.taux_rencontre_par_pas
	if DiceUtils.random_int(1, 100) <= chance_combat:
		pas_depuis_combat = 0
		_declencher_combat_aleatoire()
	else:
		_message(Traduction.texte("DONJON_TENTER_RENCONTRE_TEXT"))


## ==============================================================================
## FOUILLE : LE CHECK PASSIF ET L'INSPECTION (voir Engine/combat/fouille.gd)
## ==============================================================================
## Deux vitesses :
##   - le CHECK PASSIF, à chaque pas, ne donne qu'un INDICE (écrit seulement quand il change — voir
##     `_signaler_l_indice`) ;
##   - l'INSPECTION, sur le bouton « Fouiller » (ou la touche F), RÉVÈLE : le piège est repéré (il se
##     déclenche quand même si on marche dessus, mais l'équipe se met en défense ; désamorcer est le seul
##     moyen de l'éteindre pour de bon), le passage secret s'ouvre (on le traverse).
##
## Elle regarde la case où l'on se tient, celle que l'on regarde, ET — pour la fouille seule — celle d'après, tant
## que la vue n'est pas bouchée (voir `_cases_a_fouiller`).

## Une inspection prend du temps — et donc de la fatigue — et compte comme un pas. Le chiffre vit dans
## GameConstants (MINUTES_FOUILLE), avec tous les autres réglages d'usure.


## Les membres de l'équipe active. Vide s'il n'y a personne à envoyer fouiller.
func _membres_equipe() -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres.assign(GameState.equipe_active.membres)
	return membres


## La clé d'une case, au même format que les cases explorées et les pièges déclenchés.
func _cle_de_case(coord: Vector2i) -> String:
	return "%s:%d,%d" % [etage_actuel.id_etage, coord.x, coord.y]


## La chose CACHÉE d'une case (un piège, un passage secret), ou {} : c'est Fouille qui décide
## de ce qui se cache, l'écran ne fait que lire et retenir.
func _objet_cache(coord: Vector2i) -> Dictionary:
	var evt: Dictionary = etage_actuel.evenements_cases.get(coord, {})
	return evt if Fouille.est_cache(evt) else {}


## Vrai si la chose CACHÉE de cette case (passage secret, placeable `is_hidden`) a déjà été révélée par une
## inspection. Les pièges ont leur propre état (`_est_piege_revele`) : un placeable caché et piégé peut être
## révélé sans que son piège le soit, et l'inverse.
func _est_revele(coord: Vector2i) -> bool:
	return _cle_de_case(coord) in GameState.cases_revelees


## Vrai si le PIÈGE de cette case a été repéré par une inspection active (voir `GameState.pieges_reveles`).
func _est_piege_revele(coord: Vector2i) -> bool:
	return _cle_de_case(coord) in GameState.pieges_reveles


## Vrai si la case porte un placeable `is_hidden` que la Fouille n'a pas encore révélé : l'équipe ne doit
## ni le voir dans ses gestes ni apprendre son nom avant de l'avoir trouvé. Il peut toujours barrer le
## passage (`bloque_le_passage`), mais sans se trahir (voir `_deplacer`).
func _placeable_cache_non_revele(coord: Vector2i) -> bool:
	var placeable := CaseDonjon.get_placeable(_evenement(coord))
	return placeable != null and placeable.is_hidden and not _est_revele(coord)


## Les cases sur lesquelles les gestes de l'équipe agissent : celle où l'on se tient, et celle que l'on regarde.
## On agit sur ce qu'on a sous la main ou devant soi, jamais sur ce qui est à trois pas.
func _cases_a_portee() -> Array[Vector2i]:
	var cases: Array[Vector2i] = [pos_joueur]
	var devant := pos_joueur + DIRECTIONS[dir_joueur]
	if devant != pos_joueur:
		cases.append(devant)
	return cases


## La fouille va UNE CASE PLUS LOIN que les autres gestes : on cherche devant, TANT QUE LA VUE N'EST PAS BOUCHÉE.
## La case du mur, elle, se fouille : c'est ainsi qu'on trouve un passage secret. Les autres gestes gardent la
## portée courte de `_cases_a_portee`.
func _cases_a_fouiller() -> Array[Vector2i]:
	var cases := _cases_a_portee()
	var devant := pos_joueur + DIRECTIONS[dir_joueur]
	if devant == pos_joueur or etage_actuel.bouche_la_vue(devant):
		return cases
	var au_dela := devant + DIRECTIONS[dir_joueur]
	if au_dela != devant:
		cases.append(au_dela)
	return cases


## L'ÉVÉNEMENT de case d'une coordonnée, tel quel (il peut être vide).
func _evenement(coord: Vector2i) -> Dictionary:
	return etage_actuel.evenements_cases.get(coord, {})


## Vrai si la case porte un placeable qui déclare `bloque_le_passage` et qu'il n'est pas encore ouvert :
## un coffre ouvert (`coffres_ouverts`) ou une serrure cédée (`serrures_ouvertes`) laisse passer.
func _placeable_bloque_le_passage(coord: Vector2i) -> bool:
	var evt := _evenement(coord)
	if not CaseDonjon.bloque_le_passage(evt):
		return false
	var cle := _cle_de_case(coord)
	return not cle in GameState.coffres_ouverts and not cle in GameState.serrures_ouvertes


## ==============================================================================
## LES PORTES : ELLES SE FRANCHISSENT PAR LE GESTE E, PLUS EN MARCHANT
## ==============================================================================
## Demande de l'auteur (31 déc. 2026) : « je voudrais que les portes passent par la commande E
## (utiliser/ouvrir) même lorsqu'elles sont déverrouillées (le déplacement ne nous fait plus "traverser" une
## porte. Le bouton utiliser nous fait "avancer à travers" la porte si elle est déverrouillée). »
##   • `_deplacer` refuse TOUTE case de porte (message : celui du verrou, ou le rappel de la touche E) ;
##   • `_on_bouton_activer_pressed` la FRANCHIT (avance sur sa case) si elle est déverrouillée, ou dit qu'elle
##     tient et joue son son de verrou sinon. C'est aussi le geste qui joue le son de la porte.

## Vrai pour un code de porte : `P` (porte) ou `PV` (porte verrouillée) — même lecture par FAMILLE que le
## reste du donjon (`CodesDonjon.est_de_famille`).
func _est_une_porte(code: String) -> bool:
	return CodesDonjon.est_de_famille(code, CodesDonjon.PORTE) \
		or CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE)


## La PORTE à portée du geste E, ou (-1, -1) : la case DEVANT soi dont le code est une porte. La case où l'on
## se tient (où l'on arrive en la franchissant) n'est jamais proposée : il n'y a plus rien à ouvrir là.
func _porte_a_portee() -> Vector2i:
	for coord in _cases_a_portee():
		if coord == pos_joueur:
			continue
		if _est_une_porte(etage_actuel.get_code_case(coord)):
			return coord
	return Vector2i(-1, -1)


## Le placeable d'une case est-il VERROUILLÉ ? Trois obstacles, dans cet ordre : sa serrure qui n'a pas
## cédé (la case n'est pas dans `serrures_ouvertes`), sa clé nommée qui manque au sac, ou sa serrure déclarée
## (`Serrure.est_serrure` : un placeable à `serrure_difficulte`, ou un type de serrure). Sans serrure ni clé,
## un placeable n'est jamais verrouillé.
func _placeable_verrouille(coord: Vector2i) -> bool:
	var evt := _evenement(coord)
	if _cle_de_case(coord) in GameState.serrures_ouvertes:
		return false
	var cle_requise := CaseDonjon.get_cle_requise(evt)
	if not cle_requise.is_empty():
		return not _possede_la_cle(cle_requise)
	return Serrure.est_serrure(evt)


## Une PORTE est-elle verrouillée ? Même règle que `_placeable_verrouille`, PLUS le code « PV » : une porte
## verrouillée sans événement déclaré reste une porte verrouillée (elle se crochète à la difficulté des
## règles, voir `Serrure.get_difficulte`). Une clé requise possédée la déverrouille ; une serrure cédée
## (`serrures_ouvertes` — crochetée ou enfoncée) aussi.
func _porte_verrouillee(coord: Vector2i) -> bool:
	if _cle_de_case(coord) in GameState.serrures_ouvertes:
		return false
	var evt := _evenement(coord)
	var cle_requise := CaseDonjon.get_cle_requise(evt)
	if not cle_requise.is_empty():
		return not _possede_la_cle(cle_requise)
	if Serrure.est_serrure(evt):
		return true
	return CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.PORTE_VERROUILLEE)


## Le mot d'une PORTE VERROUILLÉE : celui du placeable (`text_message`), sinon celui de la case, sinon la
## phrase des règles (« Cette porte est solidement verrouillée. »).
func _message_de_la_porte_verrouillee(coord: Vector2i) -> String:
	# Le message de la PORTE (son placeable ou sa case), JAMAIS celui de son piège : un dard ne surgit pas
	# d'une serrure parce qu'on a poussé une porte encore verrouillée.
	var message := CaseDonjon.get_message_de_la_case(_evenement(coord))
	if message.strip_edges().is_empty():
		message = Traduction.texte("DONJON_DEPLACER_TEXT_PORTE_SOLIDEMENT")
	return message


## Le mot d'un VERROU de placeable qui tient : la clé nommée qui manque (la phrase vaut pour tout placeable),
## celui d'un coffre fermé à clé, sinon la phrase générale du verrou.
func _message_du_verrou(coord: Vector2i) -> String:
	var evt := _evenement(coord)
	var cle_requise := CaseDonjon.get_cle_requise(evt)
	if not cle_requise.is_empty() and not _possede_la_cle(cle_requise):
		return Traduction.texte("DONJON_PEUT_OUVRIR_LE_COFFRE_TEXT_EMPTY") % cle_requise
	if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
		return Traduction.texte("DONJON_PEUT_OUVRIR_LE_COFFRE_TEXT_SERRURE")
	return Traduction.texte("DONJON_VERROU_TEXT_SERRURE")


## FRANCHIR UNE PORTE (geste E) : l'équipe AVANCE SUR la case de la porte et la traverse. Un pas comme les
## autres (temps, fatigue, rencontre, événement de la case), avec le son de la porte. Une porte PIÉGÉE
## déclenche son piège au moment où on l'ouvre — le verrou a déjà été contrôlé par l'appelant.
func _franchir_la_porte(coord: Vector2i) -> void:
	var depart := pos_joueur
	var direction_depart := dir_joueur
	_declencher_le_piege_du_placeable(coord)
	pos_joueur = coord
	_apres_le_pas(depart, direction_depart, 1, etage_actuel.get_code_case(coord), true)


## LE PIÈGE PORTÉ PAR UN PLACEABLE (`FichePlaceable.trap`, ou celui de la case) : il se déclenche quand on
## l'OUVRE ou qu'on l'UTILISE, jamais avant — le verrou est contrôlé par l'appelant avant d'arriver ici, et
## `_declencher_piege` tient la mémoire (`pieges_declenches`, `pieges_desamorces`). Rend vrai si le piège a
## parlé ce coup-ci.
func _declencher_le_piege_du_placeable(coord: Vector2i, declencheur: FicheEntite = null) -> bool:
	var evt := _evenement(coord)
	if CaseDonjon.get_piege(evt) == null:
		return false
	var cle := _cle_de_case(coord)
	if cle in GameState.pieges_declenches or cle in GameState.pieges_desamorces:
		return false
	_declencher_piege(evt, coord, declencheur)
	return true


## LA RENCONTRE D'UN GARDIEN sur la case où l'on arrive : celle que porte son PLACEABLE (voir
## FichePlaceable.rencontre_fixe), sinon celle de l'étage (`DonjonEtage.rencontres_fixes`, l'ancienne
## forme par case). Vide = il n'y a personne à affronter ici.
func rencontre_de_gardien(evt: Dictionary) -> Array[Dictionary]:
	var du_placeable := CaseDonjon.get_rencontre_fixe(evt)
	if not du_placeable.is_empty():
		return du_placeable
	var de_l_etage: Array[Dictionary] = []
	if etage_actuel != null and etage_actuel.rencontres_fixes.has(pos_joueur):
		de_l_etage.assign(etage_actuel.rencontres_fixes[pos_joueur])
	return de_l_etage


## Le check passif, à chaque pas : un indice, jamais une révélation — on sait qu'il y a quelque chose, pas ce que
## c'est. C'est l'inspection qui révèle.
func _check_passif() -> String:
	var membres := _membres_equipe()
	if membres.is_empty():
		return ""
	for coord in _cases_a_portee():
		# Chaque chose cachée a SON état de révélation : appeler `_indice_de_la_case` même sur une case déjà
		# révélée laisse le piège non repéré parler, ou l'inverse (voir `_indice_de_la_case`).
		var phrase := _indice_de_la_case(coord, membres)
		if not phrase.is_empty():
			return phrase
		# Le BUTIN CACHÉ se remarque même sur une case déjà révélée (un coffre ouvert par exemple) : il a sa
		# propre condition de disponibilité (voir `_indice_du_butin_cache`).
		var phrase_du_butin := _indice_du_butin_cache(coord, membres)
		if not phrase_du_butin.is_empty():
			return phrase_du_butin
	return ""


## L'INDICE passif d'une case (voir `Fouille.indice` : la PERCEPTION contre le `seuil_passif` de la chose).
## DEUX choses indépendantes peuvent le donner, et le PIÈGE parle en premier :
##   1. le PIÈGE de la case (sa `FichePiege.indice`, ou l'ancien dictionnaire), s'il est caché et pas encore
##      repéré par une inspection active ;
##   2. le PLACEABLE CACHÉ lui-même (`FichePlaceable.is_hidden` et son `indice`), tant qu'il n'est pas révélé ;
##      sa section « Chose cachée » ne sert QU'À ça : indice passif, révélation active ;
##   3. un PASSAGE SECRET, qui est un secret de la case.
func _indice_de_la_case(coord: Vector2i, membres: Array[FicheEntite]) -> String:
	var evt := _evenement(coord)
	var placeable := CaseDonjon.get_placeable(evt)
	var type := Fouille.get_type(evt)
	var cle := _cle_de_case(coord)
	# 1. Le PIÈGE (fiche ou dictionnaire), SEULEMENT S'IL EST ENCORE ARMÉ ET PAS DÉJÀ REPÉRÉ : un piège
	# déclenché, désamorcé ou repéré a déjà parlé, le check passif ne redonne pas son indice après coup.
	if not cle in GameState.pieges_declenches and not cle in GameState.pieges_desamorces \
			and not _est_piege_revele(coord):
		if CaseDonjon.get_piege(evt) != null or type == "PIEGE":
			if Fouille.est_cache(evt):
				var phrase_du_piege := Fouille.indice(evt, membres, regles)
				if not phrase_du_piege.is_empty():
					return phrase_du_piege
	# 2. Le PLACEABLE CACHÉ : sa propre fiche, contre son propre `seuil_passif`, jamais le piège qu'il porte.
	if placeable != null and placeable.is_hidden and not _est_revele(coord):
		var phrase_du_placeable := Fouille.indice(placeable, membres, regles)
		if not phrase_du_placeable.is_empty():
			return phrase_du_placeable
	# 3. Un PASSAGE SECRET.
	if type == "PASSAGE_SECRET" and Fouille.est_cache(evt) and not _est_revele(coord):
		return Fouille.indice(evt, membres, regles)
	return ""


## Le check passif du BUTIN CACHÉ d'un placeable : son PROPRE `seuil_passif_cache` et son PROPRE
## `texte_indice` (voir `Fouille.indice_du_butin_cache`), seulement quand le placeable a été UTILISÉ ou OUVERT
## (`_placeable_pret_pour_la_cache`) et que la cache n'est pas déjà trouvée. Renvoie "" sinon.
func _indice_du_butin_cache(coord: Vector2i, membres: Array[FicheEntite]) -> String:
	if _cle_de_case(coord) in GameState.butins_caches_trouves:
		return ""
	var placeable := CaseDonjon.get_placeable(_evenement(coord))
	if placeable == null or not placeable.a_un_butin_cache():
		return ""
	if not _placeable_pret_pour_la_cache(coord):
		return ""
	return Fouille.indice_du_butin_cache(placeable, membres, regles)


## Le placeable a-t-il été UTILISÉ (placeable à usage, `usages_placeables`) ou OUVERT (coffre dans
## `coffres_ouverts`, porte déverrouillée dans `serrures_ouvertes` pour un non-coffre) ? C'est la condition
## de disponibilité du butin caché : ni son check passif, ni sa fouille active n'existent avant cet instant.
func _placeable_utilise_ou_ouvert(coord: Vector2i) -> bool:
	var evt := _evenement(coord)
	var cle := _cle_de_case(coord)
	var placeable := CaseDonjon.get_placeable(evt)
	if placeable == null:
		return false
	if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
		return cle in GameState.coffres_ouverts
	if placeable.a_un_usage() and GameState.usages_placeables.has(cle):
		return true
	if not CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE) \
			and cle in GameState.serrures_ouvertes:
		return true
	return false


## Le placeable de cette case est-il PRÊT à livrer son BUTIN CACHÉ ? Il faut son piège NEUTRALISÉ (désamorcé
## ou déjà déclenché, donc plus armé), lui UTILISÉ ou OUVERT (`_placeable_utilise_ou_ouvert`) et, s'il était
## caché (`is_hidden`), d'abord RÉVÉLÉ. Tant qu'il ne l'est pas, ni le check passif ni la fouille active ne
## cherchent sa cache : le butin caché se joue APRÈS le piège et l'usage / l'ouverture.
func _placeable_pret_pour_la_cache(coord: Vector2i) -> bool:
	var evt := _evenement(coord)
	var placeable := CaseDonjon.get_placeable(evt)
	if placeable == null or not placeable.a_un_butin_cache():
		return false
	if placeable.is_hidden and not _est_revele(coord):
		return false
	if not _placeable_utilise_ou_ouvert(coord):
		return false
	var cle := _cle_de_case(coord)
	if CaseDonjon.get_piege(evt) != null and not cle in GameState.pieges_desamorces \
			and not cle in GameState.pieges_declenches:
		return false
	return true


## Le résultat du check passif, à la suite du journal.
func _actualiser_indice() -> void:
	_signaler_l_indice(_check_passif())


## L'indice ne monte au journal que lorsqu'il CHANGE : le check passif repasse à chaque pas sur la même chose. Un
## indice épuisé (le piège a parlé, voir `_declencher_piege`) remet `dernier_indice` à vide pour pouvoir se redire.
func _signaler_l_indice(texte: String) -> void:
	if texte == dernier_indice:
		return
	dernier_indice = texte
	if texte.strip_edges().is_empty():
		return
	# UN INDICE PASSIF RÉUSSI S'ENTEND ET SE VOIT : son générique de la configuration, une ligne JAUNE dans
	# le journal, et le même texte brièvement au milieu de l'écran (l'auteur, 31 déc. 2026).
	Son.jouer_le_son_d_indice()
	_message("[color=#%s]%s[/color]" % [COULEUR_INDICE_PASSIF.to_html(false), texte])
	_afficher_message_indice_au_centre(texte)


## Affiche un indice passif au milieu de l'écran, en jaune, pendant `DUREE_MESSAGE_CENTRE` secondes.
func _afficher_message_indice_au_centre(texte: String) -> void:
	if message_centre == null:
		return
	message_centre.text = _sans_balises_bbcode(texte)
	message_centre.visible = true
	if minuterie_message_centre != null:
		minuterie_message_centre.start(DUREE_MESSAGE_CENTRE)


func _masquer_message_centre() -> void:
	if message_centre != null:
		message_centre.visible = false


## Une ligne de DÉCOUVERTE dans le journal : colorée (voir COULEUR_DECOUVERTE), balises retirées au rendu
## par le RichTextLabel et à la copie par `texte_du_journal()`.
func _ligne_de_decouverte(texte: String) -> String:
	if texte.strip_edges().is_empty():
		return texte
	return "[color=#%s]%s[/color]" % [COULEUR_DECOUVERTE.to_html(false), texte]


## Retire les balises BBCode d'un texte (pour le copier ou l'afficher dans un Label simple).
func _sans_balises_bbcode(texte: String) -> String:
	var motif := RegEx.new()
	motif.compile("\\[/?[a-zA-Z][^\\]]*\\]")
	return motif.sub(texte, "", true)


## L'inspection, sur le bouton « Fouiller » : elle révèle pour de bon ce qui se cache.
##   • la CHOSE CACHÉE d'un placeable (`is_hidden`) a sa propre détection active (`seuil_detection`), même
##     quand la case porte aussi un piège ; révélée, elle peut livrer son butin caché sur le même jet si
##     `decouvre_le_butin_cache_aussi` ;
##   • le PIÈGE a la sienne (seuil de sa fiche) et, repéré, s'annonce par une ligne (« nom repère piège ») ;
##   • le BUTIN CACHÉ d'un placeable déjà UTILISÉ ou OUVERT se cherche ensuite, avec son `dd_fouille` et son
##     `texte_decouvert` — jamais avant, jamais avec les champs de la chose cachée.
## Les états « révélé » vivent dans GameState.cases_revelees (chose cachée) et GameState.pieges_reveles (piège).
## ORDRE DU JOURNAL : les faits (découvertes, piège repéré, butin) d'abord, les détails de jets ensuite, puis
## le pas / la rencontre en dernier — le « couloir est calme » ne coupe plus l'histoire.
func _on_bouton_fouiller_pressed() -> void:
	if etage_actuel == null:
		return
	if menu_camp != null and menu_camp.visible:
		return
	if _choix_d_acteur_ouvert():
		return

	var membres := _membres_equipe()
	if membres.is_empty():
		_message(Traduction.texte("DONJON_BOUTON_FOUILLER_TEXT_EMPTY"))
		return

	GameState.avancer_de_minutes(GameConstants.MINUTES_FOUILLE, Fatigue.PAR_HEURE_DONJON, 1)
	_actualiser_horloge()

	# Fouiller, c'est s'attarder : cela compte comme un pas (voir _tenter_rencontre).
	pas_depuis_combat += 1

	var messages: Array[String] = []
	# Ce que le pas vient de faire aux états (dégâts continus, régénération, dissipation) s'affiche AVANT les
	# découvertes de la fouille.
	for ligne_du_temps in GameState.journal_du_temps:
		if not str(ligne_du_temps).strip_edges().is_empty():
			messages.append(str(ligne_du_temps))
	var jets: Array[String] = []
	var trouve := false

	for coord in _cases_a_fouiller():
		var evt := _evenement(coord)
		var cle := _cle_de_case(coord)
		var placeable: FichePlaceable = CaseDonjon.get_placeable(evt)

		# 1. LA CHOSE CACHÉE d'un placeable (`is_hidden`) : sa détection propre, distincte de celle du piège.
		if placeable != null and placeable.is_hidden and not _est_revele(coord):
			var inspection := Fouille.inspecter_le_placeable_cache(placeable, membres, regles)
			var verdict: ResultatCompetence = inspection["resultat"]
			if verdict != null:
				jets.append(verdict.detail)
			if bool(inspection["trouve"]):
				trouve = true
				GameState.cases_revelees.append(cle)
				for phrase in inspection["phrases"]:
					messages.append(_ligne_de_decouverte(str(phrase)))
				# BUTIN CACHÉ RÉUNI sur le même jet (`decouvre_le_butin_cache_aussi`) : pas d'usage ni de
				# `dd_fouille` séparé, on découvre le butin sur cette fouille.
				if placeable.decouvre_le_butin_cache_aussi and placeable.a_un_butin_cache() \
						and not cle in GameState.butins_caches_trouves:
					GameState.butins_caches_trouves.append(cle)
					Quetes.signaler(int(GameConstants.TypeObjectif.TROUVER), "", 1.0, etage_actuel.id_etage)
					messages.append(_ligne_de_decouverte(Fouille.texte_decouvert_du_butin_cache(
						placeable, inspection["qui"] as FicheEntite
					)))
					messages.append(_ligne_de_decouverte(_donner_le_butin(placeable.tirer_butin_cache())))

		# 2. LE PIÈGE de la case : sa propre détection active, s'il est caché, pas encore repéré ET ENCORE
		#    ARMÉ. Un piège déjà déclenché ou désamorcé n'existe plus : la fouille ne doit pas le « repérer »
		#    après coup (même règle que le check passif, voir _indice_de_la_case).
		var piege := CaseDonjon.get_piege(evt)
		var est_piege_cache := (piege != null or str(evt.get("type", "")) == "PIEGE") and Fouille.est_cache(evt)
		if est_piege_cache and not _est_piege_revele(coord) \
				and not cle in GameState.pieges_desamorces and not cle in GameState.pieges_declenches:
			var inspection_piege := Fouille.inspecter(evt, membres, regles)
			var verdict_piege: ResultatCompetence = inspection_piege["resultat"]
			if verdict_piege != null:
				jets.append(verdict_piege.detail)
			if bool(inspection_piege["trouve"]):
				trouve = true
				GameState.pieges_reveles.append(cle)
				var fouilleur := inspection_piege["qui"] as FicheEntite
				var nom_du_piege := Traduction.texte("PIEGE_REPERE_NOM_INCONNU_TEXT")
				if piege != null and not piege.nom.strip_edges().is_empty():
					nom_du_piege = piege.nom.strip_edges()
				messages.append(_ligne_de_decouverte(Traduction.texte("PIEGE_REPERE_TEXT") % [
					fouilleur.nom if fouilleur != null else "", nom_du_piege
				]))

		# 3. LE PASSAGE SECRET (un mur caché) : cas générique de la fouille.
		if Fouille.est_passage(evt) and not _est_revele(coord):
			var inspection_passage := Fouille.inspecter(evt, membres, regles)
			var verdict_passage: ResultatCompetence = inspection_passage["resultat"]
			if verdict_passage != null:
				jets.append(verdict_passage.detail)
			if bool(inspection_passage["trouve"]):
				trouve = true
				GameState.cases_revelees.append(cle)
				for phrase in inspection_passage["phrases"]:
					messages.append(_ligne_de_decouverte(str(phrase)))

	# 4. LE BUTIN CACHÉ des placeables PRÊTS : utilisé ou ouvert, piège neutralisé, chose cachée révélée.
	for coord in _cases_a_fouiller():
		var cle_cache := _cle_de_case(coord)
		if cle_cache in GameState.butins_caches_trouves:
			continue
		var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		if placeable == null or not placeable.a_un_butin_cache():
			continue
		if not _placeable_pret_pour_la_cache(coord):
			continue
		# Avec `decouvre_le_butin_cache_aussi`, la cache se découvre sur le jet de chose cachée ci-dessus.
		if placeable.is_hidden and placeable.decouvre_le_butin_cache_aussi:
			continue
		var recherche := Fouille.chercher_butin_cache(_evenement(coord), membres, regles)
		var verdict_cache: ResultatCompetence = recherche["resultat"]
		if verdict_cache != null:
			jets.append(verdict_cache.detail)
		if not bool(recherche["trouve"]):
			continue
		trouve = true
		GameState.butins_caches_trouves.append(cle_cache)
		# LA QUÊTE : une cache de plus, dans cet étage.
		Quetes.signaler(int(GameConstants.TypeObjectif.TROUVER), "", 1.0, etage_actuel.id_etage)
		for phrase in recherche["phrases"]:
			messages.append(_ligne_de_decouverte(str(phrase)))
		messages.append(_ligne_de_decouverte(_donner_le_butin(placeable.tirer_butin_cache())))

	if messages.is_empty() and not trouve:
		messages.append(Traduction.texte("DONJON_BOUTON_FOUILLER_TEXT_SONDEZ_PIERRE"))
	for ligne in messages:
		_message(ligne)
	for jet in jets:
		_note_jet(jet)
	_tenter_rencontre()
	_actualiser_vue()


## ==============================================================================
## DÉSAMORCER ET CROCHETER : LES DEUX GESTES QUI SUIVENT LA FOUILLE
## ==============================================================================
## La fouille RÉVÈLE ; ces deux actions en tirent parti :
##   - DÉSAMORCER le piège DÉJÀ REPÉRÉ de la case où l'on se tient. En cas d'échec, le mécanisme joue et le
##     piège se déclenche pour de bon (c'est le prix du geste).
##   - CROCHETER la porte verrouillée que l'on regarde (une case « PV »), ou le coffre fermé à clé sur lequel
##     on se tient. GameState.serrures_ouvertes retient ce qui est ouvert.
## Les deux prennent le même temps qu'une fouille — donc de la fatigue — et comptent comme un pas.

## Le temps d'un geste d'équipe (désamorcer, crocheter). Le chiffre vit dans GameConstants (MINUTES_GESTE),
## avec tous les autres réglages d'usure.


## Le temps et le risque d'un geste : dix minutes, de la fatigue, et un pas de plus vers la
## Qui est immobilisé par sa charge ? On rafraîchit d'abord la charge de chacun — son sac a pu changer depuis le
## dernier pas (un achat, du butin, un transfert) —, puis on regarde.
##
## Renvoie un dictionnaire VIDE si l'on peut marcher, sinon { "nom", "message" } du premier bloqué.
func _membre_immobilise() -> Dictionary:
	var membres := _membres_equipe()
	Charge.rafraichir_equipe(membres)
	for membre in membres:
		if membre != null and not Charge.peut_se_deplacer(membre):
			return { "nom": membre.nom, "message": Charge.get_message_blocage(membre) }
	return {}


## prochaine rencontre. Renvoie les membres de l'équipe, ou vide si personne n'est là.
func _commencer_geste(message_sans_equipe: String) -> Array[FicheEntite]:
	var membres := _membres_equipe()
	if membres.is_empty():
		_message(message_sans_equipe)
		return membres
	GameState.avancer_de_minutes(GameConstants.MINUTES_GESTE, Fatigue.PAR_HEURE_DONJON, 1)
	_actualiser_horloge()
	_journaliser_les_effets_du_temps()
	pas_depuis_combat += 1
	return membres


## Les phrases d'un geste, mises bout à bout : les modules en renvoient une ou deux, l'écran n'a qu'un label pour
## les dire (et le jet va dans le label secondaire).
func _texte_phrases(paquet: Dictionary) -> String:
	return " ".join(PackedStringArray(paquet.get("phrases", [])))


## La coordonnée du piège DÉJÀ REPÉRÉ à portée, ou (-1, -1) : tant qu'un piège n'est pas repéré, on ne peut pas le
## désamorcer — et l'action ne doit pas trahir sa présence.
## LA PORTÉE EST CELLE DES AUTRES GESTES : le piège sous nos pieds, ou celui d'un PLACEABLE devant nous.
func _piege_a_desamorcer_a_portee() -> Vector2i:
	for coord in _cases_a_portee():
		var objet := _objet_cache(coord)
		if objet.is_empty() or Fouille.get_type(objet) != "PIEGE":
			continue
		var cle := _cle_de_case(coord)
		# Un piège DÉSAMORCÉ ou DÉJÀ DÉCLENCHÉ n'a plus rien à désamorcer : le bouton s'éteint.
		if not _est_piege_revele(coord) or cle in GameState.pieges_desamorces \
				or cle in GameState.pieges_declenches:
			continue
		return coord
	return Vector2i(-1, -1)


## La serrure à portée : une porte VERROUILLÉE (code « PV ») ou un placeable à serrure, sur la case où l'on se
## tient ou celle que l'on regarde. On peut ainsi crocheter un coffre fermé DEVANT soi, même quand il bloque
## le passage (`bloque_le_passage`). Vector2i(-1, -1) s'il n'y a rien à crocheter.
func _serrure_a_portee() -> Vector2i:
	for coord in _cases_a_portee():
		if _placeable_cache_non_revele(coord):
			continue
		var cle := _cle_de_case(coord)
		if cle in GameState.serrures_ouvertes or cle in GameState.coffres_ouverts:
			continue
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.PORTE_VERROUILLEE):
			return coord
		if Serrure.est_serrure(_evenement(coord)):
			return coord
	return Vector2i(-1, -1)


func _on_bouton_desamorcer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return
	_fermer_le_menu_autres_actions()

	var coord := _piege_a_desamorcer_a_portee()
	if coord.x < 0:
		_message(Traduction.texte("DONJON_BOUTON_DESAMORCER_TEXT_TATEZ_PIERRE"))
		return
	var objet := _objet_cache(coord)

	var membres := _commencer_geste(Traduction.texte("DONJON_BOUTON_DESAMORCER_TEXT_PERSONNE_DESAMORCER"))
	if membres.is_empty():
		return

	var tentative := Piege.desamorcer(objet, membres, regles)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""

	if bool(tentative["reussi"]):
		GameState.pieges_desamorces.append(_cle_de_case(coord))
		# LA QUÊTE : un piège désamorcé de plus, dans cet étage.
		Quetes.signaler(int(GameConstants.TypeObjectif.DESAMORCER), "", 1.0, etage_actuel.id_etage)
		_message(_texte_phrases(tentative))
		_note_jet(jet)
	elif bool(tentative["echoue_de_loin"]):
		# ÉCHEC CUISANT : le mécanisme joue et le piège se déclenche pour de bon, puis le jet et l'aveu de l'échec
		# suivent au journal. CELUI QUI DÉSAMORÇAIT est le déclencheur : un piège « équipe » prend la troupe,
		# un piège « premier » ou « au hasard » le prend LUI (voir `Piege.get_cibles`).
		var desamorceur: FicheEntite = tentative["qui"]
		_declencher_piege(objet, coord, desamorceur)
		_note_jet("%s — %s" % [jet, _texte_phrases(tentative)])
	else:
		# ÉCHEC DE JUSTESSE (dans l'écart critique du système : 5 pts en d20, 25 en d100, voir
		# ReglesCombat.a_echoue_de_loin) : RIEN ne se
		# déclenche, et on le dit.
		_message(Traduction.texte("DONJON_BOUTON_DESAMORCER_TEXT_SINON"))
		_note_jet("%s — %s" % [jet, _texte_phrases(tentative)])
	# La rencontre se juge en DERNIER : le geste et son récit sont déjà au journal (ordre de lecture).
	_tenter_rencontre()
	_actualiser_vue()


## CROCHETER : l'écran demande QUI s'y colle dès qu'il y a plusieurs membres vivants (fenêtre de choix),
## puis `_crocheter_avec` fait le geste. Le piège porté par la serrure part à TOUTE TENTATIVE et, s'il est à
## cible unique, il prend CELUI QUI CROCHÈTE (voir `Piege.get_cibles`).
func _on_bouton_crocheter_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible) or _choix_d_acteur_ouvert():
		return
	_fermer_le_menu_autres_actions()

	var coord := _serrure_a_portee()
	if coord.x < 0:
		_message(Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_SERRURE_PORTEE"))
		return

	# CROCHETER COÛTE DU MATÉRIEL : au moins 1 pour tenter, et c'est l'ÉCHEC qui casse, pas la réussite.
	# CE CONTRÔLE PASSE AVANT `_commencer_geste`, qui PAIE le geste (dix minutes, de la fatigue, un pas de plus) :
	# placé après, un joueur sans matériel paierait pour un crochetage qui n'a pas lieu.
	if not GameState.peut_payer_ressource(GameConstants.RESSOURCE_BRICOLAGE, Serrure.MATERIEL_PAR_TENTATIVE):
		_message(Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_FAUT_MATERIEL"))
		return

	var vivants := _membres_vivants(_membres_equipe())
	if vivants.is_empty():
		_message(Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_PERSONNE_CROCHETER"))
		return
	_demander_un_acteur(
		Traduction.texte("DONJON_CHOIX_ACTEUR_CROCHETER_TITLE"),
		Traduction.texte("DONJON_CHOIX_ACTEUR_TEXT"),
		vivants,
		Serrure.get_competence(_evenement(coord)),
		func(acteur: FicheEntite) -> void: _crocheter_avec(coord, acteur)
	)


## Le geste de crochetage pour l'acteur choisi. Rend le journal dans l'ordre : piège de la tentative, récit du
## jet, détail du dé, ouverture éventuelle du coffre, puis la rencontre.
func _crocheter_avec(coord: Vector2i, acteur: FicheEntite) -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible) or acteur == null:
		return
	if not GameState.peut_payer_ressource(GameConstants.RESSOURCE_BRICOLAGE, Serrure.MATERIEL_PAR_TENTATIVE):
		_message(Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_FAUT_MATERIEL"))
		return
	var membres := _commencer_geste(Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_PERSONNE_CROCHETER"))
	if membres.is_empty():
		return

	var evt: Dictionary = etage_actuel.evenements_cases.get(coord, {})
	# LE PIÈGE PORTÉ PART À TOUTE TENTATIVE, avec celui qui tente comme déclencheur (une cible ÉQUIPE prend
	# tout le monde quoi qu'il arrive, voir `Piege.get_cibles`). S'IL PART, on résout son effet et on s'arrête
	# là : la serrure n'est PAS tentée (aucun jet de crochetage, aucun matériel consommé).
	if _declencher_le_piege_du_placeable(coord, acteur) or not acteur.est_vivant():
		_tenter_rencontre()
		_actualiser_vue()
		return

	var tentative := Serrure.crocheter(evt, membres, regles, acteur)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""
	var phrase := _texte_phrases(tentative)
	var coffre_ouvert := false
	if bool(tentative["reussi"]):
		GameState.serrures_ouvertes.append(_cle_de_case(coord))
		# Un coffre crocheté livre son butin tout de suite : la serrure a cédé, l'ouvrir est la suite naturelle du
		# geste.
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
			coffre_ouvert = true
		else:
			# LA QUÊTE : crocheter une PORTE compte pour une serrure. Un coffre se compte à l'ouverture (voir
			# `_ouvrir_coffre`) — compter les deux ferait deux serrures d'un seul geste.
			Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)
	else:
		# L'ÉCHEC AU-DELÀ DE L'ÉCART CRITIQUE DU SYSTÈME (5 en d20, 25 en d100) CASSE LE MATÉRIEL. Le compte
		# vient de la règle (Serrure.materiel_consomme, qui lit la MARGE du jet), la dépense se fait ici.
		var marge := verdict.get_marge() if verdict != null else 0
		var casse := Serrure.materiel_consomme(false, marge, regles.get_ecart_critique())
		if casse > 0:
			GameState.ajouter_ressource(GameConstants.RESSOURCE_BRICOLAGE, -casse)
			phrase += Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_CASSE") % \
				GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE)
		else:
			phrase += Traduction.texte("DONJON_BOUTON_CROCHETER_TEXT_SINON")
	_message(phrase)
	_note_jet(jet)
	if coffre_ouvert:
		_ouvrir_coffre(coord)
	elif bool(tentative["reussi"]):
		var phrase_du_butin := _indice_du_butin_cache(coord, membres)
		if not phrase_du_butin.is_empty():
			_signaler_l_indice(phrase_du_butin)
	_tenter_rencontre()
	_actualiser_vue()


## ==============================================================================
## ACTIVER / OUVRIR ET ENFONCER
## ==============================================================================
## La portée de TOUS les gestes est la même : la case où l'on se tient et celle que l'on regarde (voir
## `_cases_a_portee`).
##   - ACTIVER / OUVRIR : on PRIE un autel, on ACTIVISE un mécanisme, on OUVRE un coffre. C'est le seul geste
##     GRATUIT : ni minutes, ni fatigue, ni pas de plus vers la prochaine rencontre.
##   - ENFONCER : l'épaule du plus fort contre ce qui déclare une solidité (`dd_solidite_d20`). Il coûte comme
##     les autres gestes (voir `_commencer_geste`).
## Chaque bouton s'ÉTEINT quand il n'a rien à faire (voir `_actualiser_les_gestes`) : il interroge les mêmes
## lecteurs que le geste, donc il ne peut pas mentir sur ce qu'il peut.

## La coordonnée d'un placeable qui a quelque chose à FAIRE quand on l'active, ou (-1, -1).
## Un usage ÉPUISÉ n'en fait plus partie : un autel déjà prié (`usage_unique`) ou encore en repos
## (`usage_delai_minutes`) ne s'allume plus — voir `Usage.est_disponible`.
func _placeable_a_activer() -> Vector2i:
	var maintenant := GameState.get_minutes_de_jeu()
	for coord in _cases_a_portee():
		if _placeable_cache_non_revele(coord):
			continue
		var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		if placeable == null or not placeable.a_un_usage():
			continue
		var dernier := float(GameState.usages_placeables.get(_cle_de_case(coord), Usage.JAMAIS_UTILISE))
		if not Usage.est_disponible(_evenement(coord), dernier, maintenant):
			continue
		return coord
	return Vector2i(-1, -1)


## La coordonnée d'un coffre FERMÉ qu'on peut ouvrir — la case où l'on se tient, puis celle que l'on regarde.
## C'est le GESTE qui ouvre, plus la marche : on peut ouvrir DE DEVANT, ce qu'il faut quand le coffre est piégé (on
## désamorce, puis on ouvre).
func _coffre_a_ouvrir() -> Vector2i:
	for coord in _cases_a_portee():
		# Un coffre caché non révélé ne s'offre pas au geste : c'est la Fouille qui le fait apparaître.
		if _placeable_cache_non_revele(coord):
			continue
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE) \
				and not _cle_de_case(coord) in GameState.coffres_ouverts:
			return coord
	return Vector2i(-1, -1)


## Peut-on l'ouvrir ? Deux obstacles : la SERRURE (crochetage ou enfoncement) et la CLÉ NOMMÉE (`cle_requise`,
## qui doit se trouver dans le sac de la guilde). Dit NON en le racontant ; c'est `_ouvrir_coffre` qui appelle.
func _peut_ouvrir_le_coffre(coord: Vector2i) -> bool:
	var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
	if Serrure.est_serrure(_evenement(coord)) and not _cle_de_case(coord) in GameState.serrures_ouvertes:
		_message(Traduction.texte("DONJON_PEUT_OUVRIR_LE_COFFRE_TEXT_SERRURE"))
		Son.jouer_le_son_de_verrouille(placeable)
		return false
	var cle := CaseDonjon.get_cle_requise(_evenement(coord))
	if not cle.is_empty() and not _possede_la_cle(cle):
		_message(Traduction.texte("DONJON_PEUT_OUVRIR_LE_COFFRE_TEXT_EMPTY") % cle)
		Son.jouer_le_son_de_verrouille(placeable)
		return false
	return true


## Le sac de la guilde contient-il cette clé ? Elle se lit par IDENTIFIANT (voir
## `FichePlaceable.cle_requise`) : une clé ne se consomme pas — elle ouvre, et elle reste.
func _possede_la_cle(cle: String) -> bool:
	for item in GameState.inventaire_guilde:
		if item != null and item.id == cle:
			return true
	return false


## La coordonnée d'une chose à ENFONCER : une solidité déclarée, pas déjà ouverte.
func _chose_a_enfoncer() -> Vector2i:
	for coord in _cases_a_portee():
		if _placeable_cache_non_revele(coord):
			continue
		if not Serrure.est_forcable(_evenement(coord)):
			continue
		var cle := _cle_de_case(coord)
		if cle in GameState.serrures_ouvertes or cle in GameState.coffres_ouverts:
			continue
		return coord
	return Vector2i(-1, -1)


func _on_bouton_activer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible):
		return
	var membres := _membres_equipe()
	if membres.is_empty():
		_message(Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_PERSONNE_TENDRE"))
		return

	# 1. Un placeable qui FAIT quelque chose : on l'active (les règles sont dans Usage.utiliser).
	var coord := _placeable_a_activer()
	if coord.x >= 0:
		var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		# ⚠️ LE VERROU PASSE AVANT LE PIÈGE : un placeable verrouillé ET piégé REFUSE le geste (message + son
		# du verrou), et son piège ne part PAS — il ne se déclenchera qu'à l'usage suivant, la serrure cédée
		# (auteur, 31 déc. 2026 : « le piège ne se déclenche que lorsqu'on l'utilise APRÈS qu'il a été
		# déverrouillé »).
		if _placeable_verrouille(coord):
			_message(_message_du_verrou(coord))
			Son.jouer_le_son_de_verrouille(placeable)
			return
		var cle_usage := _cle_de_case(coord)
		var maintenant := GameState.get_minutes_de_jeu()
		var dernier := float(GameState.usages_placeables.get(cle_usage, Usage.JAMAIS_UTILISE))
		# LE REPOS : la fiche peut borner la répétition (`usage_unique`, `usage_delai_minutes`), et c'est l'écran qui
		# retient l'heure du dernier usage — voir `Usage.est_disponible`.
		if not Usage.est_disponible(_evenement(coord), dernier, maintenant):
			if placeable != null and placeable.usage_unique:
				_message(Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_AVEZ_DEJA"))
			else:
				var minutes := int(ceil(Usage.minutes_restantes(_evenement(coord), dernier, maintenant)))
				_message(Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_SINON") % minutes)
			return

		# LE PIÈGE DU PLACEABLE se déclenche à l'usage (une seule fois) — le verrou a déjà été contrôlé.
		_declencher_le_piege_du_placeable(coord)
		var phrases := Usage.utiliser(_evenement(coord), membres, regles)
		if phrases.is_empty():
			_message(Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_TOUCHEZ") % _nom_du_placeable(coord))
		else:
			# L'heure du dernier usage entre dans la partie : c'est elle qui rend un délai (ou un usage unique)
			# effectif, et elle voyage avec la sauvegarde.
			GameState.usages_placeables[cle_usage] = maintenant
			_message(" ".join(PackedStringArray(phrases)))
			# Le SON du placeable activé (voir `FichePlaceable.son_usage`).
			if placeable != null:
				Son.jouer_son(placeable.son_usage)
			# Le placeable vient d'être UTILISÉ : son check passif de butin caché peut parler maintenant (et
			# seulement maintenant, voir `_placeable_pret_pour_la_cache`).
			var phrase_du_butin := _indice_du_butin_cache(coord, membres)
			if not phrase_du_butin.is_empty():
				_signaler_l_indice(phrase_du_butin)
		_actualiser_vue()
		return

	# 2. Un coffre fermé à portée : on l'ouvre par le geste, plus en marchant dessus.
	coord = _coffre_a_ouvrir()
	if coord.x >= 0:
		_ouvrir_coffre(coord)
		return

	# 3. Une PORTE devant soi : le geste E la FRANCHIT si elle est déverrouillée (elle n'est plus jamais
	# traversée en marchant, voir `_deplacer`), sinon elle dit qu'elle tient et joue son son de verrou.
	coord = _porte_a_portee()
	if coord.x >= 0:
		var porte: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
		if _porte_verrouillee(coord):
			_message(_message_de_la_porte_verrouillee(coord))
			Son.jouer_le_son_de_verrouille(porte)
			return
		_franchir_la_porte(coord)
		return

	_message(Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_RIEN_ACTIVER"))


## Le nom d'un placeable, pour les phrases : son nom, sinon « l'objet ».
func _nom_du_placeable(coord: Vector2i) -> String:
	var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
	if placeable != null and not placeable.nom.strip_edges().is_empty():
		return placeable.nom
	return Traduction.texte("DONJON_PLACEABLE_SANS_NOM_TEXT")


## ENFONCER : même choix d'acteur que le crochetage (fenêtre s'il y a plusieurs membres vivants), puis
## `_enfoncer_avec`. Le piège de la chose part à TOUTE TENTATIVE et vise celui qui enfonce s'il est à cible
## unique (une cible ÉQUIPE prend tout le monde, voir `Piege.get_cibles`).
func _on_bouton_enfoncer_pressed() -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible) or _choix_d_acteur_ouvert():
		return
	_fermer_le_menu_autres_actions()
	var coord := _chose_a_enfoncer()
	if coord.x < 0:
		_message(Traduction.texte("DONJON_BOUTON_ENFONCER_TEXT_RIEN_ENFONCER"))
		return

	var vivants := _membres_vivants(_membres_equipe())
	if vivants.is_empty():
		_message(Traduction.texte("DONJON_BOUTON_ENFONCER_TEXT_PERSONNE_ENFONCER"))
		return
	_demander_un_acteur(
		Traduction.texte("DONJON_CHOIX_ACTEUR_ENFONCER_TITLE"),
		Traduction.texte("DONJON_CHOIX_ACTEUR_TEXT"),
		vivants,
		Serrure.COMPETENCE_FORCER,
		func(acteur: FicheEntite) -> void: _enfoncer_avec(coord, acteur)
	)


## Le geste d'enfoncement pour l'acteur choisi. Même ordre de journal que le crochetage : piège de la
## tentative, récit du jet, détail du dé, ouverture éventuelle du coffre, rencontre en dernier.
func _enfoncer_avec(coord: Vector2i, acteur: FicheEntite) -> void:
	if etage_actuel == null or (menu_camp != null and menu_camp.visible) or acteur == null:
		return
	var membres := _commencer_geste(Traduction.texte("DONJON_BOUTON_ENFONCER_TEXT_PERSONNE_ENFONCER"))
	if membres.is_empty():
		return

	# S'IL PART, on résout son effet et on s'arrête : la porte ou le coffre n'est PAS forcé.
	if _declencher_le_piege_du_placeable(coord, acteur) or not acteur.est_vivant():
		_tenter_rencontre()
		_actualiser_vue()
		return

	var tentative := Serrure.forcer(_evenement(coord), membres, regles, acteur)
	var verdict: ResultatCompetence = tentative["resultat"]
	var jet := verdict.detail if verdict != null else ""
	_message(_texte_phrases(tentative))
	_note_jet(jet)
	var coffre_ouvert := false
	if bool(tentative["reussi"]):
		GameState.serrures_ouvertes.append(_cle_de_case(coord))
		# Un coffre enfoncé livre son butin tout de suite, comme un coffre crocheté.
		if CodesDonjon.est_de_famille(etage_actuel.get_code_case(coord), CodesDonjon.COFFRE):
			coffre_ouvert = true
		else:
			# LA QUÊTE : une porte enfoncée compte pour une serrure (même règle qu'au crochetage).
			Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)
	if coffre_ouvert:
		_ouvrir_coffre(coord)
	elif bool(tentative["reussi"]):
		var phrase_du_butin := _indice_du_butin_cache(coord, membres)
		if not phrase_du_butin.is_empty():
			_signaler_l_indice(phrase_du_butin)
	_tenter_rencontre()
	_actualiser_vue()


## Les boutons s'éteignent quand ils n'ont rien à faire : ils interrogent les mêmes lecteurs que les gestes, donc
## ils ne peuvent pas mentir. Un bouton grisé dit « pas ici, pas maintenant ».
func _actualiser_les_gestes() -> void:
	# Le bouton « Activer / Ouvrir » s'allume aussi devant une PORTE (verrouillée ou non) : c'est lui qui la
	# franchit désormais, la marche ne la traverse plus (voir `_porte_a_portee`).
	if btn_activer != null:
		btn_activer.disabled = _placeable_a_activer().x < 0 and _coffre_a_ouvrir().x < 0 \
			and _porte_a_portee().x < 0
	var peut_desamorcer := _piege_a_desamorcer_a_portee().x >= 0
	var peut_crocheter := _serrure_a_portee().x >= 0
	var peut_enfoncer := _chose_a_enfoncer().x >= 0
	if btn_desamorcer != null:
		btn_desamorcer.disabled = not peut_desamorcer
	if btn_crocheter != null:
		btn_crocheter.disabled = not peut_crocheter
	if btn_enfoncer != null:
		btn_enfoncer.disabled = not peut_enfoncer
	# LE BOUTON DU MENU s'éteint quand aucun des trois gestes n'a rien à faire ici — et le menu, s'il était
	# ouvert, se referme : un menu dont tous les articles sont grisés n'a plus lieu d'être.
	if btn_autres_actions != null:
		btn_autres_actions.disabled = not (peut_desamorcer or peut_crocheter or peut_enfoncer)
		if btn_autres_actions.disabled:
			_fermer_le_menu_autres_actions()


## ==============================================================================
## LE BUTIN : LE DONNER ET LE DIRE
## ==============================================================================

## Donner un butin et le raconter : l'or va à la bourse de la guilde, les objets à son inventaire, et on NOMME ce
## qu'on a trouvé — les objets par leur nom, pas seulement le total.
func _donner_le_butin(butin: Dictionary) -> String:
	var or_trouve := int(butin.get("gold", 0))
	var items: Array = butin.get("items", [])
	if or_trouve > 0:
		GameState.gold += or_trouve
	for item in items:
		GameState.ajouter_item_guilde(item)
	var morceaux: Array[String] = []
	if or_trouve > 0:
		morceaux.append(Traduction.texte("DONJON_BUTIN_TEXT_OR_TROUVE") % or_trouve)
	for item in items:
		morceaux.append(str(item.nom))
	if morceaux.is_empty():
		return Traduction.texte("DONJON_BUTIN_TEXT_EMPTY")
	return ", ".join(morceaux) + " !"


## Ouvrir un coffre et donner son butin : le même code pour un coffre devant soi, crocheté ou enfoncé.
## LE BUTIN DU PLACEABLE D'ABORD : un coffre déclaré par une fiche porte le SIEN (sa table, sa chance, ses entrées
## « toujours »). La table de l'ÉTAGE n'est qu'un repli — sans quoi un coffre écrit pour donner l'épée de famille
## donnerait le trésor du niveau.
func _ouvrir_coffre(coord: Vector2i) -> void:
	var cle_case := _cle_de_case(coord)
	if cle_case in GameState.coffres_ouverts:
		_message(Traduction.texte("DONJON_COFFRE_TEXT_COFFRE_DEJA"))
		return
	if not _peut_ouvrir_le_coffre(coord):
		return
	# LE PIÈGE DU COFFRE se déclenche quand on l'OUVRE (une seule fois) : le verrou a été contrôlé juste
	# avant, un coffre verrouillé et piégé ne piège donc pas avant d'être déverrouillé.
	_declencher_le_piege_du_placeable(coord)
	GameState.coffres_ouverts.append(cle_case)
	# LA QUÊTE : un coffre ouvert — crocheté, enfoncé ou simplement soulevé — compte UNE fois, ici.
	Quetes.signaler(int(GameConstants.TypeObjectif.OUVRIR), "", 1.0, etage_actuel.id_etage)

	# LE TRÉSOR D'UN COFFRE (voir ButinDuCombat) : celui du PLACEABLE s'il en porte un, sinon celui de l'ÉTAGE
	# — le repli des coffres et des récompenses du niveau. Jamais la fiche de rencontre : un coffre n'est pas
	# une rencontre aléatoire.
	var placeable: FichePlaceable = CaseDonjon.get_placeable(_evenement(coord))
	# Le SON du coffre qui s'ouvre : celui de son placeable (`FichePlaceable.son_usage`), s'il en déclare un.
	if placeable != null:
		Son.jouer_son(placeable.son_usage)
	var butin: Dictionary = ButinDuCombat.tresor_d_un_placeable(placeable, etage_actuel)

	_message(Traduction.texte("DONJON_COFFRE_TEXT_COFFRE_OUVERT") % _donner_le_butin(butin))
	# LE BUTIN CACHÉ DU COFFRE OUVERT : le jet passif (son `seuil_passif_cache` / son `texte_indice`) peut
	# maintenant parler, sans attendre le pas suivant (voir `_indice_du_butin_cache` et
	# `_placeable_pret_pour_la_cache` : utilisé ou ouvert, c'est la condition).
	var phrase_du_butin := _indice_du_butin_cache(coord, _membres_equipe())
	if not phrase_du_butin.is_empty():
		_signaler_l_indice(phrase_du_butin)
	GameState.sauvegarder_partie()
	_actualiser_vue()


## Lance le combat depuis le donjon. Le décor est TRANSMIS : l'étage, la case et l'orientation partent avec la
## rencontre, et la scène de combat redessine elle-même le couloir avec sa propre VueCouloir3D (même étage, mêmes
## matériaux, mêmes coordonnées, à la taille de l'écran de combat, caméra reculée d'une demi-case).
##
## `surprise` et `fuite` sont transmis tels quels : la salle d'un gardien se bat sans attaque surprise et sans
## qu'on puisse fuir (`false, false`), tandis qu'une rencontre aléatoire suit l'ÉTAGE — ses deux réglages sont
## `DonjonEtage.surprise_possible` et `DonjonEtage.fuite_possible` (la fiche de rencontre ne les porte pas).
## `butin` : ce que le lieu donne à la victoire en plus des dépouilles des monstres (voir `ButinDuCombat`) :
## le trésor de la fiche de rencontre tirée pour une rencontre aléatoire, ou le trésor du gardien et le repli
## de l'étage pour un boss.
func _lancer_combat_du_donjon(rencontre: Array[Dictionary], surprise: bool, fuite: bool, butin: ButinDuCombat = null) -> void:
	GameState.etage_combat = etage_actuel
	GameState.pos_combat = pos_joueur
	GameState.dir_combat = dir_joueur
	# Les fonds déclarés par l'étage prennent le relais si la scène de combat n'a rien à redessiner (voir
	# Combat.choisir_fond) : c'est par eux qu'un niveau impose son décor.
	GameState.fonds_combat_niveau = etage_actuel.battle_backgrounds
	GameState.sauvegarder_partie()
	GameState.lancer_combat(rencontre, GameConstants.DUNGEON_SCENE, butin, surprise, fuite)


## LA FICHE DE RENCONTRE DE LA CASE OÙ SE TIENT L'ÉQUIPE : celle de la ZONE peinte sur cette case quand elle en
## porte une, sinon celle de l'étage (voir DonjonEtage.table_de_rencontre_pour). C'est LE seul endroit où le
## donjon demande sa fiche — la rencontre tirée au pas comme le trésor qui la suit.
func table_de_rencontre_ici() -> FicheRencontre:
	if etage_actuel == null:
		return null
	return etage_actuel.table_de_rencontre_pour(pos_joueur)


func _declencher_combat_aleatoire() -> void:
	var table := table_de_rencontre_ici()
	if table == null:
		return
	var rencontre := table.tirer_rencontre()
	if rencontre.is_empty():
		return
	# RENCONTRE ALÉATOIRE : les dépouilles des monstres, ET le trésor de la fiche tirée s'y ajoute (l'or
	# toujours, les objets selon sa chance — voir ButinDuCombat). La SURPRISE et la FUITE sont celles de
	# l'ÉTAGE : elles valent pour sa table par défaut comme pour ses zones peintes (`DonjonEtage`), jamais pour
	# la fiche de rencontre (qui ne les porte pas — même table partagée ailleurs avec d'autres réglages).
	_lancer_combat_du_donjon(
		rencontre,
		etage_actuel.surprise_possible,
		etage_actuel.fuite_possible,
		ButinDuCombat.d_une_rencontre(table)
	)


## ==============================================================================
## LE CAMP (repos de fortune, sorts à préparer, fiches)
## ==============================================================================

func _on_bouton_Camp_pressed() -> void:
	if menu_camp == null:
		return
	var contexte := ""
	if etage_actuel != null:
		contexte = Traduction.texte("DONJON_BOUTON_CAMP_TEXT") % [
			etage_actuel.nom_affiche, pos_joueur.x, pos_joueur.y,
			Traduction.texte(NOMS_DIRECTIONS[dir_joueur])
		]
	menu_camp.ouvrir(contexte)


## Le camp est terminé : s'il a été troublé, la rencontre commence tout de suite.
func _on_camp_termine(rencontre: bool) -> void:
	_actualiser_horloge() # le camp a fait passer une nuit
	if not rencontre:
		return
	menu_camp.fermer()
	pas_depuis_combat = 0
	if etage_actuel == null or table_de_rencontre_ici() == null:
		_message(Traduction.texte("DONJON_CAMP_TERMINE_TEXT_BRUITS_NOIR"))
		return
	_message(Traduction.texte("DONJON_CAMP_TERMINE_TEXT_CAMP_SURPRIS"))
	# Un court instant pour lire la phrase avant que l'écran de combat prenne la main
	await get_tree().create_timer(0.9).timeout
	_declencher_combat_aleatoire()


func _on_fiche_demandee(perso: FicheEntite) -> void:
	if popup_fiche_perso != null:
		popup_fiche_perso.ouvrir(perso, false)


# Laisse l'équipe sur place en mode EXPLORATION ("OUT") et retourne au Hub. L'équipe reste DEVANT le donjon :
# le joueur peut reprendre cet équipage ou en envoyer un autre.
# L'ÉTAT D'ABORD, LA SCÈNE ENSUITE — la convention du projet (voir Worldmap.quitter_vers_le_hub et
# TownHub.scene_pour_equipe).
func sortir_du_donjon() -> void:
	if GameState.equipe_active == null:
		return
	_sauvegarder_position_equipe()
	GameState.equipe_active.dans_donjon = false
	# SORTIR DU DONJON, C'EST SE RETROUVER SUR LA CARTE, devant son entrée (voir PartyData.sur_la_carte) : c'est ce
	# qui fait que l'on reprend la carte — et non le donjon — en reprenant cette équipe.
	GameState.equipe_active.sur_la_carte = true
	GameState.definir_site_equipe(GameState.equipe_active, GameState.site_actuel)
	GameState.parker_equipe(GameState.equipe_active) # Libère le slot actif au Hub !
	GameState.sauvegarder_partie()
	# L'EXPÉDITION SOUS TERRE EST FINIE : son journal ne suit pas au Hub.
	GameState.journal_donjon.clear()


func _on_sortir_donjon() -> void:
	# À L'ENTRÉE, LA SORTIE SE DEMANDE (voir `est_a_l_entree`) : rentrer au hub, ou sortir l'équipe sur la carte pour
	# prendre la route. Partout ailleurs, « Retourner au Hub » garde la mécanique d'origine.
	if est_a_l_entree():
		_demander_la_sortie()
		return
	_on_retour_au_hub()


## Est-on sur la « case entrée » ? C'est le CODE de la case qui décide ('E', voir CodesDonjon.SORTIE), jamais une
## coordonnée écrite en dur : une seconde entrée, plus bas, marchera sans toucher à cette fonction — il suffira de
## poser un 'E' dans la grille de l'étage.
func est_a_l_entree() -> bool:
	if etage_actuel == null:
		return false
	return CodesDonjon.est_de_famille(etage_actuel.get_code_case(pos_joueur), CodesDonjon.SORTIE)


## La sortie d'origine : l'équipe est GARÉE devant le donjon et le hub redevient libre pour recruter, soigner ou
## jouer une autre équipe (voir GameState.parker_equipe).
func _on_retour_au_hub() -> void:
	sortir_du_donjon()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


## Sortir du donjon pour prendre la route : la seconde porte de la question. Tout l'état est posé par le MOTEUR
## (`GameState.sortir_sur_la_carte` : l'équipe reste celle que l'on joue et se retrouve devant le donjon, sur la
## carte) ; l'écran ne fait ensuite que suivre.
func _on_sortir_sur_la_carte() -> void:
	var ecran := GameState.sortir_sur_la_carte()
	if not ecran.is_empty():
		get_tree().change_scene_to_file(ecran)


## La question, quand on est à l'entrée : [Retourner au Hub] ou [Sortir l'équipe du donjon]. Chacune annonce ce
## qu'elle fait : rien ne disait qu'on pouvait repartir sur la route sans rentrer.
func _demander_la_sortie() -> void:
	if popup_sortie == null:
		return
	var lieu := GameState.site_actuel
	var nom := Traduction.texte("DONJON_SORTIE_TEXT_DONJON")
	if lieu != null:
		nom = lieu.nom_affiche if not lieu.nom_affiche.is_empty() else lieu.nom
	popup_sortie.dialog_text = (
		(
			Traduction.texte("DONJON_SORTIE_TEXT_ETES_ENTREE")
		)
		% nom
	)
	popup_sortie.popup_centered()


func _creer_popup_sortie() -> void:
	popup_sortie = AcceptDialog.new()
	popup_sortie.title = Traduction.texte("DONJON_POPUP_SORTIE_TEXT_SORTIR_DONJON")
	# LE BOUTON OK GARDE LA MÉCANIQUE D'ORIGINE, et la seconde porte est un bouton À PART : les deux se répondent
	# par une action NOMMÉE, pas par la position d'un bouton dans la boîte de dialogue.
	popup_sortie.ok_button_text = Traduction.texte("DONJON_SORTIR_TEXT_2")
	popup_sortie.always_on_top = true
	popup_sortie.add_button(Traduction.texte("DONJON_POPUP_SORTIE_TEXT_SORTIR_EQUIPE"), true, "sortir_sur_la_carte")
	popup_sortie.confirmed.connect(_on_retour_au_hub)
	popup_sortie.custom_action.connect(_sur_choix_de_sortie)
	add_child(popup_sortie)


## Ce que l'on a choisi dans la question de sortie. L'action est le mot donné à `add_button` ; le bouton OK n'en a
## pas — il passe par `confirmed` (voir `_creer_popup_sortie`).
func _sur_choix_de_sortie(action: StringName) -> void:
	if action == &"sortir_sur_la_carte":
		_on_sortir_sur_la_carte()


## LA QUESTION DE SORTIE AUTOMATIQUE, en arrivant sur la case d'entrée : OUI sort l'équipe sur la carte de la
## région (`_on_sortir_sur_la_carte`), NON referme et laisse l'équipe dans le donjon.
func _creer_popup_quitter_carte() -> void:
	popup_quitter_carte = ConfirmationDialog.new()
	popup_quitter_carte.title = Traduction.texte("DONJON_POPUP_QUITTER_CARTE_TEXT_QUITTER_DONJON")
	popup_quitter_carte.dialog_text = Traduction.texte("DONJON_POPUP_QUITTER_CARTE_TEXT_VOULEZ_QUITTER")
	popup_quitter_carte.ok_button_text = Traduction.texte("COMMON_OUI_TEXT")
	popup_quitter_carte.cancel_button_text = Traduction.texte("COMMON_NON_TEXT")
	popup_quitter_carte.always_on_top = true
	popup_quitter_carte.exclusive = true
	popup_quitter_carte.confirmed.connect(_on_sortir_sur_la_carte)
	add_child(popup_quitter_carte)


func _demander_de_quitter_vers_la_carte() -> void:
	if popup_quitter_carte == null:
		return
	if not popup_quitter_carte.visible:
		popup_quitter_carte.popup_centered()


func _sortie_automatique_ouverte() -> bool:
	return popup_quitter_carte != null and popup_quitter_carte.visible


## On note l'entrée du donjon sur laquelle on se tient — « les points E débloqués » (voir EntreesDonjon). Le CODE
## de la case décide ('E', la même famille que `est_a_l_entree`) : une case foulée devient une entrée connue de la
## PARTIE, donc retrouvable par n'importe quelle équipe plus tard.
##
## Silence pour la PREMIÈRE entrée (celle par laquelle on vient d'arriver) ; les suivantes sont annoncées.
func _noter_l_entree() -> void:
	if etage_actuel == null:
		return
	if not CodesDonjon.est_de_famille(etage_actuel.get_code_case(pos_joueur), CodesDonjon.SORTIE):
		return
	var avant := GameState.get_entrees_du_donjon(GameState.site_actuel).size()
	if not GameState.debloquer_entree(etage_actuel, pos_joueur):
		return
	if avant >= 1:
		_message(
			Traduction.texte("DONJON_NOTER_L_ENTREE_TEXT")
			% (avant + 1)
		)


## ==============================================================================
## RADAR LOCAL, CARTE COMPLÈTE & BANDEAU ÉQUIPE
## ==============================================================================

func _actualiser_vue() -> void:
	if label_lieu != null:
		label_lieu.text = "%s (%d, %d) - %s" % [
			etage_actuel.nom_affiche, pos_joueur.x, pos_joueur.y,
			Traduction.texte(NOMS_DIRECTIONS[dir_joueur])
		]
	if vue_couloir != null:
		# Les cases RÉVÉLÉES partent avec la vue : un placeable caché (une porte dérobée) ne se
		# dessine qu'une fois trouvé — c'est tout l'intérêt.
		vue_couloir.actualiser_vue(etage_actuel, pos_joueur, dir_joueur, GameState.coffres_ouverts, GameState.boss_vaincus, GameState.cases_revelees)
	_actualiser_bandeau_equipe()
	_actualiser_les_gestes()
	# LE BOUTON DE SORTIE DIT CE QU'IL VA FAIRE : sur la case entrée, une question va s'ouvrir (d'où les points de
	# suspension) ; partout ailleurs, on rentre au hub et l'info-bulle dit où aller pour avoir le choix.
	if btn_sortir != null:
		var entree := est_a_l_entree()
		btn_sortir.text = Traduction.texte("DONJON_ACTUALISER_VUE_TEXT_SORTIR_DONJON") if entree else Traduction.texte("DONJON_SORTIR_TEXT_2")
		btn_sortir.tooltip_text = (
			"" if entree
			else Traduction.texte("DONJON_ACTUALISER_VUE_TEXT_SORTIR_EQUIPE")
		)
	_dessiner_mini_carte()


func _couleur_case_carte(coord: Vector2i, cle_case: String) -> Color:
	var code := etage_actuel.get_code_case(coord)
	var evt := _evenement(coord)
	# UN PLACEABLE DÉCLARE SA COULEUR DE CARTE (voir FichePlaceable.couleur_carte) : un autel, une stèle ou une porte
	# dérobée DÉCOUVERTE se repère d'un coup d'œil. Un placeable caché ne se montre qu'une fois révélé.
	var placeable: FichePlaceable = CaseDonjon.get_placeable(evt)
	if placeable != null and placeable.couleur_carte.a > 0.0:
		if not placeable.is_hidden or cle_case in GameState.cases_revelees:
			return placeable.couleur_carte
	# UN PASSAGE SECRET révélé se voit sur la carte, même dans un mur.
	if cle_case in GameState.cases_revelees and Fouille.est_passage(evt):
		var couleur_passage: Variant = Fouille.get_couleur_carte(evt)
		if couleur_passage != null:
			return couleur_passage as Color
	# UN PIÈGE REPÉRÉ (état à lui, voir `pieges_reveles`) et encore ARMÉ se peint en couleur de piège — sauf si
	# son placeable est caché et pas encore révélé (le piège ne doit pas trahir sa cachette). Un piège DÉSAMORCÉ
	# ou DÉCLENCHÉ n'est plus un danger : la case reprend la couleur ordinaire de son code ou de son placeable.
	if cle_case in GameState.pieges_reveles and not cle_case in GameState.pieges_desamorces \
			and not cle_case in GameState.pieges_declenches:
		if not _placeable_cache_non_revele(coord):
			var couleur: Variant = Fouille.get_couleur_carte(evt)
			if couleur != null:
				return couleur as Color
	if etage_actuel.est_mur(coord):
		return Color.DIM_GRAY
	elif code == "E":
		return Color.DODGER_BLUE
	elif code.begins_with("P"):
		return Color.SADDLE_BROWN
	elif code.begins_with("S") or code.begins_with("M"):
		return Color.MEDIUM_PURPLE
	elif code.begins_with("B") and not cle_case in GameState.boss_vaincus:
		return Color.CRIMSON
	elif code.begins_with("C") and not cle_case in GameState.coffres_ouverts:
		return Color.ORANGE
	elif code.begins_with("T"):
		return Color.CYAN
	return Color(0.18, 0.18, 0.20)


func _dessiner_mini_carte() -> void:
	if mini_carte == null or etage_actuel == null:
		return
	for c in mini_carte.get_children():
		mini_carte.remove_child(c)
		c.queue_free()
		
	var taille_radar := (RAYON_RADAR * 2) + 1
	mini_carte.columns = taille_radar
	
	for dy in range(-RAYON_RADAR, RAYON_RADAR + 1):
		for dx in range(-RAYON_RADAR, RAYON_RADAR + 1):
			var case := ColorRect.new()
			case.custom_minimum_size = Vector2(22, 22)
			case.mouse_filter = Control.MOUSE_FILTER_IGNORE
			
			var coord := pos_joueur + Vector2i(dx, dy)
			var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, coord.x, coord.y]
			
			if coord == pos_joueur:
				case.color = Color.GOLD
			elif not cle_case in GameState.cases_explorees:
				case.color = Color(0.04, 0.04, 0.05)
			else:
				case.color = _couleur_case_carte(coord, cle_case)
				
			mini_carte.add_child(case)


func _on_mini_carte_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_ouvrir_carte_complete()


func _creer_popup_carte_complete() -> void:
	popup_carte_complete = AcceptDialog.new()
	popup_carte_complete.title = Traduction.texte("DONJON_POPUP_CARTE_COMPLETE_TEXT_CARTE_ETAGE")
	popup_carte_complete.ok_button_text = Traduction.texte("COMMON_FERMER_TEXT")
	popup_carte_complete.always_on_top = true
	
	var center := CenterContainer.new()
	popup_carte_complete.add_child(center)
	
	grille_carte_complete = GridContainer.new()
	grille_carte_complete.add_theme_constant_override("h_separation", 1)
	grille_carte_complete.add_theme_constant_override("v_separation", 1)
	center.add_child(grille_carte_complete)
	
	add_child(popup_carte_complete)


func _ouvrir_carte_complete() -> void:
	if etage_actuel == null or grille_carte_complete == null:
		return
		
	for c in grille_carte_complete.get_children():
		grille_carte_complete.remove_child(c)
		c.queue_free()
		
	var largeur := etage_actuel.get_largeur()
	var hauteur := etage_actuel.get_hauteur()
	if largeur == 0 or hauteur == 0:
		return
		
	popup_carte_complete.title = Traduction.texte("DONJON_CARTE_COMPLETE_TEXT") % etage_actuel.nom_affiche
	grille_carte_complete.columns = largeur
	var taille_case := clampi(floori(520.0 / max(hauteur, largeur)), 10, 22)
	
	for y in range(hauteur):
		for x in range(largeur):
			var coord := Vector2i(x, y)
			var cle_case := "%s:%d,%d" % [etage_actuel.id_etage, x, y]
			var case := ColorRect.new()
			case.custom_minimum_size = Vector2(taille_case, taille_case)
			
			if coord == pos_joueur:
				case.color = Color.GOLD
			elif not cle_case in GameState.cases_explorees:
				case.color = Color(0.04, 0.04, 0.05)
			else:
				case.color = _couleur_case_carte(coord, cle_case)
				
			grille_carte_complete.add_child(case)
			
	popup_carte_complete.size = Vector2i.ZERO
	popup_carte_complete.popup_centered()


func _actualiser_bandeau_equipe() -> void:
	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres
		
	for i in range(cartes_equipe.size()):
		var card := cartes_equipe[i]
		if i < membres.size() and membres[i] != null:
			card.visible = true
			if card.has_method("actualiser"):
				card.actualiser(membres[i], i + 1)
		else:
			card.visible = false

	# LE BANDEAU DE LA PARTIE SE RAFRAÎCHIT ICI, AVEC LES VIGNETTES : c'est le seul endroit par lequel passe tout ce
	# qui change l'état de l'équipe (fiche modifiée, objet ramassé, camp, geste du camp).
	if panneau_ressources != null:
		panneau_ressources.rafraichir()


func _on_carte_equipe_pressed(index_hero: int) -> void:
	if popup_fiche_perso == null or GameState.equipe_active == null:
		return
	var membres: Array[FicheEntite] = GameState.equipe_active.membres
	if index_hero < membres.size() and membres[index_hero] != null:
		popup_fiche_perso.ouvrir(membres[index_hero], false)


## Tout ce qui s'annonce s'ajoute au journal (voir le journal du panneau), comme le journal de la route
## (Worldmap._afficher_journal) : on garde l'historique, on l'écrit, et le défilement se remet en bas pour que la
## dernière ligne soit celle qu'on lit.
func _message(txt: String) -> void:
	if txt.strip_edges().is_empty():
		return
	journal_donjon.append(txt)
	_afficher_journal()


func _afficher_journal() -> void:
	if journal == null:
		return
	journal.text = (
		"\n".join(PackedStringArray(journal_donjon))
		if not journal_donjon.is_empty()
		else Traduction.texte(TEXTE_JOURNAL_VIDE)
	)
	if btn_copier_journal != null:
		btn_copier_journal.disabled = journal_donjon.is_empty()
	# Différé : la barre de défilement ne connaît sa nouvelle hauteur qu'après la mise en page.
	_mettre_le_journal_en_bas.call_deferred()


## Le texte complet du journal, tel qu'il est copié par le bouton « Copier » (une ligne par entrée).
func texte_du_journal() -> String:
	# Le presse-papiers reçoit du TEXTE LISIBLE : les balises de couleur du journal (les états de combat et
	# les indices passifs) sont retirées, comme le rendu à l'écran les retire.
	return _sans_balises_bbcode("\n".join(PackedStringArray(journal_donjon)))


## Copie tout le journal dans le presse-papiers : l'auteur peut le coller dans la discussion pour montrer
## exactement l'ordre des lignes.
func _copier_le_journal() -> void:
	var texte := texte_du_journal()
	if texte.is_empty():
		return
	DisplayServer.clipboard_set(texte)
	if btn_copier_journal != null:
		btn_copier_journal.text = Traduction.texte("DONJON_COPIER_JOURNAL_TEXT_COPIE")
		var arbre := get_tree()
		if arbre != null:
			arbre.create_timer(1.5).timeout.connect(_rendre_le_libelle_du_bouton_copier)


func _rendre_le_libelle_du_bouton_copier() -> void:
	if btn_copier_journal != null and is_instance_valid(btn_copier_journal):
		btn_copier_journal.text = Traduction.texte("DONJON_COPIER_JOURNAL_TEXT")


func _sur_journal_redimensionne() -> void:
	# Le RichTextLabel vient de changer de hauteur : le défilement se remet en bas une fois la barre recalculée.
	_mettre_le_journal_en_bas.call_deferred()


func _sur_barre_du_journal_changee() -> void:
	# La plage de défilement a grandi (nouveau texte, mise en page) : suivre jusqu'à la dernière ligne.
	_mettre_le_journal_en_bas.call_deferred()


func _mettre_le_journal_en_bas() -> void:
	if defilement_journal == null:
		return
	defilement_journal.scroll_vertical = int(defilement_journal.get_v_scroll_bar().max_value)


## Le détail d'un jet de dés (le « dé » d'un geste) : une ligne du journal, à la suite de son histoire.
func _note_jet(texte: String) -> void:
	if not texte.strip_edges().is_empty():
		_message(texte)


## L'horloge du donjon : sous terre aussi, les heures passent et la nuit tombe. La ligne dit aussi où en est
## l'équipe (voir Fatigue).
## Range dans le journal du donjon ce que le temps qui vient de passer a fait aux états (tic de dégâts
## continus, soin, résistance à un tic, dissipation) : `GameState.avancer_de_minutes(..., 1)` les a écrits
## dans `journal_du_temps`, et sans ce passage ils resteraient invisibles sous terre.
func _journaliser_les_effets_du_temps() -> void:
	for ligne in GameState.journal_du_temps:
		if not str(ligne).strip_edges().is_empty():
			_message(str(ligne))


func _actualiser_horloge() -> void:
	if label_temps == null or GameState.temps == null:
		return
	var texte: String = GameState.temps.get_texte()
	# Le palier du groupe, QUAND le système en a un : en d100 le nom est vide (voir Fatigue) et l'horloge reste
	# seule, sans tiret orphelin.
	var palier_du_groupe := GameState.get_nom_fatigue_equipe()
	if GameState.equipe_active != null and not palier_du_groupe.is_empty():
		texte += " — %s" % palier_du_groupe
	label_temps.text = texte


## Le coût en minutes d'un pas dans l'étage courant — la durée par défaut vient de GameConstants
## (MINUTES_PAR_PAS) ; un étage peut en décider autrement (DonjonEtage.minutes_par_pas).
func minutes_par_pas_etage() -> float:
	if etage_actuel == null or etage_actuel.minutes_par_pas <= 0.0:
		return GameConstants.MINUTES_PAR_PAS
	return etage_actuel.minutes_par_pas
