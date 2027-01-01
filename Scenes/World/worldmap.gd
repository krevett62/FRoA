extends Control

## LA CARTE DU MONDE : les lieux de la région, les routes qui les relient, la durée des
## trajets et ce qui arrive en chemin.
##
## Cet écran ne calcule rien : les distances et les durées viennent de Voyage, les lieux de
## DefinitionsSites, l'échelle et la table d'événements de la région (FicheRegion).

## Un marqueur TEXTUEL sur la carte (une porte sans icône, par exemple) : une largeur de bouton.
const TAILLE_MARQUEUR := Vector2(170, 32)
## Un marqueur-ICÔNE posé sur le terrain : un carré, assez grand pour se lire sur un hexagone sans le couvrir.
## Son nom se lit au survol (infobulle) — il n'y a plus de bouton avec le nom du lieu sur la carte.
const TAILLE_ICONE_MARQUEUR := Vector2(64, 64)

## Le pas d'horloge pendant la marche : 15 minutes de jeu (0,25 h) — 0,75 s réelle à la cadence de
## SECONDES_PAR_HEURE_DE_MARCHE, et 15 tours pile (1 tour = MINUTES_PAR_ROUND = 1 minute), sans arrondi.
const PAS_DE_TEMPS_DE_ROUTE: float = 0.25

## Le pion de l'équipe active : il n'apparaît que pendant un trajet — à l'arrêt, c'est le marqueur du lieu
## qui dit où l'on est.
## La carte est peinte, pas du pixel art : l'icône se redimensionne donc en lissé (voir _creer_le_pion),
## sinon ses bords sont hachés par le filtre Nearest du projet.
const ICONE_PION := "res://Assets/Icons/Worldmap/pion_equipe.png"
const TAILLE_PION := 112.0

## Le cerne au sol sous le pion : une ellipse dorée, faite d'un StyleBoxFlat à coins arrondis, sans image.
const TAILLE_CERNE := Vector2(104.0, 52.0)
var cerne: Panel = null

## Le pion, une TextureRect créée avec les marqueurs (voir _creer_le_pion) et déplacée au fil des étapes,
## dans la même couche qu'eux.
var pion: TextureRect = null

@onready var zone_carte: Control = $ZoneCarte
@onready var carte: TextureRect = $ZoneCarte/Carte
## Le calque hexagonal dessiné par-dessus la carte : les contours des cases, le voile des cases
## infranchissables, la case survolée et le chemin prévisualisé (voir GrilleDeCarteRegionale). Il ne prend aucun
## clic.
@onready var grille: GrilleDeCarteRegionale = $ZoneCarte/Grille as GrilleDeCarteRegionale
@onready var marqueurs: Control = $ZoneCarte/Marqueurs
@onready var label_lieu: Label = $Panneau/Marge/Colonne/LabelLieu
@onready var label_temps: Label = $Panneau/Marge/Colonne/LabelTemps
## Le panneau de la partie, la même scène que le bandeau du hub (`Scenes/Commun/panneau_de_la_partie.tscn`) :
## un cadre partagé qui lit `GameState` lui-même (bourse et équipe active), sans phrase propre à cet écran.
## La carte n'en montre que deux lignes (la bourse et l'équipe active) : son lieu et son horloge vivent dans
## sa colonne, et un écran de voyage ne parle pas de sauvegarde — les trois autres lignes sont cachées dans
## la scène (voir ses réglages `montrer_...`).
@onready var panneau_ressources: PanneauDeLaPartie = $Panneau/Marge/Colonne/PanneauRessources as PanneauDeLaPartie
@onready var label_selection: Label = $Panneau/Marge/Colonne/LabelSelection
@onready var label_trajet: Label = $Panneau/Marge/Colonne/LabelTrajet
## Le bouton d'action : le déplacement se fait AU CLIC sur un hexagone (`_aller_a_la_case`), donc ce bouton ne
## sert plus à « Voyager vers » personne. Il ne fait que ce qui se fait SUR PLACE : entrer dans le lieu où
## l'équipe se tient, franchir la porte où elle se tient, ou, sur la route, faire l'étape suivante.
## Son état se lit dans `_etat_du_bouton_d_action`, son geste dans `_on_bouton_action_presse`.
@onready var bouton_action: Button = $Panneau/Marge/Colonne/BtnAction
@onready var bouton_camper: Button = $Panneau/Marge/Colonne/BtnCamper
@onready var menu_camp: MenuCamp = $MenuCamp
@onready var popup_fiche: PopupFichePerso = $PopupFichePerso
@onready var journal: Label = $Panneau/Marge/Colonne/Defilement/JournalVoyage
## La zone qui défile du journal : à chaque nouveau texte, le défilement redescend jusqu'à la dernière ligne
## (voir `_afficher_journal`), comme le journal du donjon.
@onready var defilement_journal: ScrollContainer = $Panneau/Marge/Colonne/Defilement

## Le DESSIN de la carte peinte de la région, quand elle en déclare une (`FicheRegion.carte_peinte`) : un
## `Node2D` posé entre l'image de fond et la grille, qui porte les `TileMapLayer` extraits de la scène peinte.
## Null quand la région n'a pas de carte peinte : c'est alors l'image 2D (`carte`) qui sert de fond
## d'affichage (voir `_construire_la_carte_peinte`).
var carte_peinte: Node2D = null
var region: FicheRegion = null
var site_selectionne: FicheSite = null
## La porte sélectionnée : debout dessus, elle est la cible du bouton (« Franchir la porte vers … ») ; un
## clic sur une porte d'ailleurs met en route vers elle (`_aller_a_la_case`), comme sur n'importe quel hexagone.
var porte_selectionnee: LiaisonRegion = null
## Le trajet qui mène à une porte, gardé côté écran : `_voyage_destination` (un FicheSite) ne peut pas le
## porter. Confort d'affichage seulement — la vérité vit sur l'équipe (`PartyData.voyage_porte_id`), ce qui
## permet de reprendre la route après un combat, un camp ou une partie fermée.
var _voyage_porte: LiaisonRegion = null
## Le trajet qui mène à un HEXAGONE NU (ni lieu ni porte), gardé côté écran comme le précédent — la vérité vit
## sur l'équipe (`PartyData.voyage_case_cible`). `Voyage.SANS_CASE` quand le trajet vise un lieu ou une porte.
var _voyage_case: Vector2i = Voyage.SANS_CASE
## La CASE sous la souris (survol de la carte) : mise en valeur par la grille, avec le chemin prévisualisé.
var _case_survolee: Vector2i = Voyage.SANS_CASE
## La question du passage — « Voulez-vous voyager vers … ? » avec son temps de route
## (`LiaisonRegion.heures`) —, construite en code pour ne pas avoir à toucher la scène.
var dialogue_passage: ConfirmationDialog = null
## L'avertissement de la route — « Si vous continuez la route, Poison (3 tours restants) prendra fin et
## infligera ses effets totaux à … » —, construit en code comme les autres questions. Il s'ouvre quand une
## créneau ferait s'achever un effet néfaste compté en tours (voir _verifier_l_avertissement_du_creneau).
var dialogue_avertissement: ConfirmationDialog = null
## La question d'un point d'intérêt — « L'eau est glacée. Y puiser ? » —, construite en code comme celle du
## passage : la carte n'a pas à porter un dialogue de plus dans sa scène.
var dialogue_point: ConfirmationDialog = null
## Le point d'intérêt sur lequel on a posé la question, le temps que le joueur réponde.
var _point_en_question: FicheSite = null
## La fenêtre de l'épreuve — « Qui tente ? », un bouton par membre vivant (voir _demander_qui_tente) —,
## construite en code comme les deux questions ci-dessus.
var dialogue_epreuve: AcceptDialog = null
## Le menu des entrées connues (voir _demander_l_entree), construit en code : il ne s'ouvre que devant un
## donjon dont on connaît plusieurs entrées.
var menu_entrees: PopupMenu = null
## Lignes du journal du dernier voyage.
var journal_voyage: Array[String] = []
## Le voyage en cours : où l'on va, et combien d'heures de marche il reste. Le déplacement est FLUIDE (voir
## `_avancer_le_deplacement` et `GameConstants.SECONDES_PAR_HEURE_DE_MARCHE`) : `_process` fait glisser le pion
## le long du chemin hexagonal pendant que le temps de jeu coule ; un clic droit (ou le bouton « S'arrêter ici »)
## l'interrompt là où il est arrivé.
var _voyage_destination: FicheSite = null
var _voyage_heures_restantes: float = 0.0
## Les lignes du journal du voyage, depuis le départ : chaque créneau bouclé y ajoute son bloc.
var _voyage_lignes: Array[String] = []
## Le CRÉNEAU d'événements en cours : les heures de marche écoulées depuis le dernier tirage, et la DURÉE de
## ce créneau (`_duree_du_creneau`, lue sur la région : `heures_entre_evenements` le jour,
## `heures_entre_evenements_nuit` la nuit — voir FicheRegion.get_heures_par_creneau). Le déplacement est continu,
## mais les événements de route ne se tirent qu'à cette cadence (voir _clore_le_creneau) — c'est ce qui garde
## « un événement tous les X heures maximum », X réglé dans la fiche de la région.
var _heures_du_creneau: float = 0.0
var _duree_du_creneau: float = 0.0
## Le temps de jeu déjà gagné par la marche et pas encore appliqué à l'horloge : l'horloge avance par pas de
## PAS_DE_TEMPS_DE_ROUTE, pour que le temps coule à l'écran pendant que le pion glisse.
var _heures_en_attente: float = 0.0
## Les lignes du journal du créneau en cours (effets en tours, fatigue, aubes, nuit comptée) : elles rejoignent
## le journal du voyage quand le créneau se boucle (voir _clore_le_creneau).
var _lignes_du_creneau: Array[String] = []
var _heures_de_nuit_du_creneau: float = 0.0
var _aubes_du_creneau: int = 0
## L'avertissement des effets en tours a-t-il déjà été posé pour le créneau en cours ?
var _avertissement_du_creneau: bool = false
## Le combat de route en attente : il attend qu'on ait lu le journal, et il est proposé, jamais imposé.
var _combat_en_attente: FicheRencontre = null
## L'embuscade que ce combat a le droit de faire : elle vient de l'ENDROIT qui a déclenché la rencontre — le
## lieu (`FicheSite.surprise_possible`), l'événement (`EvenementVoyage.surprise_possible`), l'étage de donjon
## (`DonjonEtage.surprise_possible`) — jamais de la fiche de rencontre, qui ne porte pas ce réglage.
var _surprise_du_combat_en_attente: bool = true
## La FUITE que ce combat laisse : même provenance que la surprise (`FicheSite.fuite_possible` /
## `EvenementVoyage.fuite_possible` / `DonjonEtage.fuite_possible`).
var _fuite_du_combat_en_attente: bool = true
## La provenance du combat vit dans `GameState.butin_en_attente`, une donnée de partie : un combat change de
## scène et détruit cette carte-ci (voir _livrer_le_butin_attendu).
var bouton_combattre: Button = null

## La gestion de l'équipe passe par le camp : `MenuCamp._on_gerer` ouvre `Scenes/Commun/gestion_equipe.gd`,
## le même menu que la taverne. Le donjon, lui, garde son propre bouton.

## L'état qu'une embuscade posera à l'entrée en combat (voir Voyage.appliquer_evenement) : mis de côté
## pendant l'événement, posé à l'instant où la bagarre part — jamais avant.
## Les états qu'un événement (embuscade, lieu) a mis de côté pour l'ENTRÉE EN COMBAT : posés à
## `_lancer_combat`, jamais sur la route.
var _statuts_du_combat: Array[String] = []

## Le journal des quêtes, sur la route aussi. Il s'appelle `journal_quetes` parce que `journal`, ici, est
## déjà le Label du journal de voyage.
var journal_quetes: JournalDesQuetes = null


## ==============================================================================
## MISE EN PLACE
## ==============================================================================

func _ready() -> void:
	region = GameState.region
	if region == null:
		region = DefinitionsRegions.get_region_par_defaut()
		GameState.region = region
	# Où l'on se tient : la carte montre l'équipe que l'on joue (chaque équipe a son lieu). Quand elle est sur
	# la route, le moteur ne rend rien (voir GameState.get_lieu_de_jeu) : sur une porte, l'équipe n'est à aucun
	# lieu, et le repli sur le lieu de départ ne s'applique pas — `site_actuel` n'est pas réécrit avec le lieu
	# quitté, sinon le panneau annoncerait une ville hors de la région affichée.
	var sur_la_route: bool = (
		GameState.equipe_active != null and GameState.equipe_active.est_sur_la_route()
	)
	if GameState.equipe_active != null:
		GameState.site_actuel = GameState.get_lieu_de_jeu(GameState.equipe_active)
	if GameState.site_actuel == null and not sur_la_route:
		# Le lieu de départ est celui de la région (voir FicheRegion.get_site_de_depart), non celui du catalogue
		# global : une région qui ne déclare aucun lieu n'en a donc aucun.
		GameState.site_actuel = region.get_site_de_depart() if region != null else null
	_appliquer_la_region()
	bouton_action.pressed.connect(_on_bouton_action_presse)
	bouton_camper.pressed.connect(_on_bouton_camper_presse)
	_ecrire_les_libelles_des_touches()
	if menu_camp != null:
		menu_camp.camp_termine.connect(_on_camp_termine)
		menu_camp.fiche_demandee.connect(_on_fiche_demandee)
		# Un geste d'équipe fait dans le camp (membre transféré, séparé, rendu à la guilde) change aussi ce que
		# la carte affiche.
		menu_camp.equipe_modifiee.connect(_rafraichir)
	_installer_le_journal()
	_installer_le_menu_des_entrees()
	_reprendre_le_trajet_en_cours()
	$Panneau/Marge/Colonne/BtnRetour.pressed.connect(_on_bouton_retour_presse)
	# Le bouton du combat de route : il n'apparaît qu'avec un combat en attente. Construit ici, juste sous
	# « Voyager », pour ne pas toucher à la scène.
	bouton_combattre = Button.new()
	bouton_combattre.name = "BtnCombattre"
	bouton_combattre.text = Traduction.texte("COMMON_COMBATTRE_TEXT")
	bouton_combattre.visible = false
	bouton_combattre.pressed.connect(_on_bouton_combattre_presse)
	bouton_action.get_parent().add_child(bouton_combattre)
	# La question du passage (voir _demander_le_passage), construite en code comme le bouton ci-dessus pour ne
	# pas avoir à toucher la scène. Elle ne s'ouvre que lorsqu'on se tient devant une porte.
	dialogue_passage = ConfirmationDialog.new()
	dialogue_passage.name = "DialoguePassage"
	dialogue_passage.title = Traduction.texte("CARTE_PASSAGE_TEXT_FRANCHIR_PORTE")
	dialogue_passage.ok_button_text = Traduction.texte("COMMON_VOYAGER_TEXT")
	dialogue_passage.cancel_button_text = Traduction.texte("CARTE_PASSAGE_TEXT_RESTER_ICI")
	dialogue_passage.confirmed.connect(_on_passage_confirme)
	add_child(dialogue_passage)
	# L'avertissement de la route, construit de la même façon : il prévient, une fois par créneau, avant des
	# heures de marche qui feraient s'achever un effet néfaste compté en tours (voir _verifier_l_avertissement_du_creneau).
	dialogue_avertissement = ConfirmationDialog.new()
	dialogue_avertissement.name = "DialogueAvertissementRoute"
	dialogue_avertissement.title = Traduction.texte("CARTE_AVERTISSEMENT_EFFETS_TITRE")
	dialogue_avertissement.ok_button_text = Traduction.texte("CARTE_AVERTISSEMENT_EFFETS_CONTINUER")
	dialogue_avertissement.cancel_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue_avertissement.confirmed.connect(_on_avertissement_de_route_confirme)
	# « Renoncer » n'annule pas seulement le créneau : la marche s'arrête là où le pion est arrivé, comme un clic droit.
	dialogue_avertissement.canceled.connect(_on_avertissement_de_route_annule)
	add_child(dialogue_avertissement)
	zone_carte.resized.connect(_placer_marqueurs)
	# Le lecteur de coordonnées (outil de développement, voir _creer_le_lecteur) vit dans la zone de carte :
	# ses nombres sont exactement ceux de `FicheSite.case_carte` (colonne, rangée hexagonale).
	_creer_le_lecteur()
	zone_carte.gui_input.connect(_on_zone_carte_clic)
	set_process(true)

	_creer_marqueurs()
	_rafraichir()
	# Si l'on a repris une route interrompue, le journal le dit tout de suite.
	if not _voyage_lignes.is_empty():
		_afficher_journal(_voyage_lignes)
	# Si un butin attendait son combat (voir GameState.butin_en_attente), c'est ici qu'il se ramasse : on ne
	# revient sur la carte qu'après la fin d'un combat.
	_livrer_le_butin_attendu()


## Le rectangle réellement occupé par l'image dans la zone de carte (l'image est
## centrée et garde ses proportions : c'est ce que fait TextureRect en stretch_mode 5).
## `taille_zone` permet d'interroger la conversion sans dépendre d'un affichage réel.
func get_rect_carte(taille_zone := Vector2.ZERO) -> Rect2:
	var taille := taille_zone if taille_zone != Vector2.ZERO else zone_carte.size
	if region == null or taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var image := region.get_taille_carte()
	if image.x <= 0.0 or image.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var echelle := minf(taille.x / image.x, taille.y / image.y)
	return Rect2((taille - image * echelle) * 0.5, image * echelle)


## Le centre, en PIXELS DE CARTE (le repère de `FicheRegion.get_taille_carte`), d'une case de la grille
## hexagonale de la région affichée. Seul endroit de l'écran qui traduit une case en pixels : marqueurs,
## pion et lecteur de coordonnées s'en servent tous.
func _pixels_de_case(case_visee: Vector2i) -> Vector2:
	if region == null:
		return Vector2.ZERO
	return GrilleHexagonale.centre_en_pixels(case_visee, region.taille_hex)


## Position à l'écran du marqueur d'un lieu, depuis FicheSite.case_carte.
func get_position_marqueur(site: FicheSite, taille_zone := Vector2.ZERO) -> Vector2:
	if site == null:
		return Vector2.ZERO
	return get_position_ecran(_pixels_de_case(site.case_carte), taille_zone)


## La conversion carte → écran, une seule fois pour tout le monde : les marqueurs de lieu et le pion de
## l'équipe, qui n'est pas un lieu mais le centre d'une case (voir Voyage.get_case_du_trajet).
func get_position_ecran(sur_la_carte: Vector2, taille_zone := Vector2.ZERO) -> Vector2:
	var rect := get_rect_carte(taille_zone)
	var image := region.get_taille_carte() if region != null else Vector2.ONE
	if image.x <= 0.0 or image.y <= 0.0:
		return rect.position
	return rect.position + Vector2(
		sur_la_carte.x * rect.size.x / image.x,
		sur_la_carte.y * rect.size.y / image.y
	)


## L'inverse de la conversion — écran → carte : le lecteur de coordonnées s'en sert pour retrouver la
## case sous la souris (`GrilleHexagonale.case_de_pixels`).
##
## C'est l'exact inverse de get_position_ecran, et il vit juste à côté de lui : deux calculs séparés
## finiraient par diverger.
func get_position_sur_carte(position_ecran: Vector2, taille_zone := Vector2.ZERO) -> Vector2:
	var rect := get_rect_carte(taille_zone)
	var image := region.get_taille_carte() if region != null else Vector2.ONE
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or image.x <= 0.0 or image.y <= 0.0:
		return Vector2.ZERO
	var dans_l_image := position_ecran - rect.position
	return Vector2(
		dans_l_image.x * image.x / rect.size.x,
		dans_l_image.y * image.y / rect.size.y
	)


## Ce que la région change à l'écran : son image. Isolé parce que franchir une porte change de carte sans
## changer de scène (voir _on_liaison_pressee) : le même écran montre alors une autre carte, avec ses propres
## marqueurs, son échelle et ses événements.
func _appliquer_la_region() -> void:
	if region != null:
		carte.texture = region.fond_carte
	else:
		carte.texture = null
	# LA MUSIQUE DE LA CARTE : celle de la région (voir `FicheRegion.musique`). Le portier `Son` ne redémarre pas
	# un flux déjà en cours ; sans musique déclarée, il fait silence.
	Son.jouer_musique(region.musique if region != null else null)
	# Le DESSIN de la carte : la scène peinte de la région si elle en déclare une, sinon l'image 2D ci-dessus.
	_construire_la_carte_peinte()
	# La grille hexagonale se redessine pour la nouvelle région (elle lit `region` et la carte, voir GrilleDeCarte).
	_afficher_le_fond()
	if grille != null:
		grille.region = region
		grille.carte = self
		grille.rafraichir()


## Monte (ou démonte) le DESSIN de la carte peinte de la région : les `TileMapLayer` de sa scène
## (`FicheRegion.carte_peinte`, voir `CarteRegionale.extraire_les_couches`), dépouillés du reste — les
## `ZoneDeTerrain` de la scène ne sont que des données de terrain et ne dessinent rien. Sans carte peinte, il
## n'y a rien à monter : c'est l'image `fond_carte` qui s'affiche (voir `_afficher_le_fond`).
func _construire_la_carte_peinte() -> void:
	if carte_peinte != null:
		# Détaché tout de suite (queue_free seul le laisserait dans l'arbre jusqu'à la fin de l'image) : la place
		# est libre pour la carte suivante.
		if carte_peinte.get_parent() != null:
			carte_peinte.get_parent().remove_child(carte_peinte)
		carte_peinte.queue_free()
		carte_peinte = null
	if region == null or region.carte_peinte == null:
		return
	var couches := CarteRegionale.extraire_les_couches(region.carte_peinte)
	if couches.is_empty():
		return
	carte_peinte = Node2D.new()
	carte_peinte.name = "CartePeinte"
	for couche in couches:
		carte_peinte.add_child(couche)
	zone_carte.add_child(carte_peinte)
	# AU-DESSUS de l'image de fond, SOUS la grille (contours, survol, chemin) et les marqueurs.
	zone_carte.move_child(carte_peinte, mini(carte.get_index() + 1, zone_carte.get_child_count() - 1))


## L'image de fond est un DÉCOR : elle se pose exactement sur le rectangle de la grille (voir get_rect_carte),
## sans garder ses propres proportions, pour que ses cases peintes soient sous les mêmes hexagones que la
## grille, les marqueurs et le pion. Sans cela, l'image (16/9) et la grille (largeur/hauteur des cases)
## glissaient l'une par rapport à l'autre.
##
## Elle ne s'affiche que TANT QU'AUCUNE CARTE PEINTE n'est déclarée : avec une carte peinte, c'est son dessin
## qui tient lieu de fond d'affichage, et l'image s'efface (elle ne se verrait que dans les coins transparents
## des hexagones).
func _afficher_le_fond() -> void:
	if carte != null:
		carte.visible = carte_peinte == null
		carte.stretch_mode = TextureRect.STRETCH_SCALE
		var rect := get_rect_carte()
		carte.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		carte.position = rect.position
		carte.size = rect.size
	_afficher_la_carte_peinte()


## Place et met à l'échelle le DESSIN peint sur le rectangle de la carte (`get_rect_carte`) : chaque case
## peinte tombe ainsi pile sur son hexagone de `GrilleHexagonale`, sous les marqueurs, le pion et le calque de
## contours (voir `CarteRegionale.echelle_des_tuiles`, qui porte le calcul de l'alignement).
func _afficher_la_carte_peinte() -> void:
	if carte_peinte == null or region == null or not region.est_bornee():
		return
	var rect := get_rect_carte()
	var taille_carte := region.get_taille_carte()
	if rect.size.x <= 0.0 or taille_carte.x <= 0.0:
		return
	var cote := _la_taille_de_tuile_peinte()
	if cote.x <= 0.0 or cote.y <= 0.0:
		return
	var echelle := rect.size.x / taille_carte.x
	carte_peinte.position = rect.position
	carte_peinte.scale = CarteRegionale.echelle_des_tuiles(region, cote) * echelle


## La taille d'une tuile peinte (celle du `TileSet` du premier calque de la carte peinte), ou zéro s'il n'y en a
## aucune : l'appelant s'arrête plutôt que de diviser par zéro.
func _la_taille_de_tuile_peinte() -> Vector2:
	if carte_peinte == null:
		return Vector2.ZERO
	for enfant in carte_peinte.get_children():
		if enfant is TileMapLayer and (enfant as TileMapLayer).tile_set != null:
			return Vector2((enfant as TileMapLayer).tile_set.tile_size)
	return Vector2.ZERO


## Franchir une porte vers une autre région (voir LiaisonRegion ; `GameState.changer_de_region` décide).
## L'état change avant l'écran : ici on ne fait que reconstruire ce qui se voit — fond, marqueurs,
## commandes, journal.
func _on_liaison_pressee(liaison: LiaisonRegion) -> void:
	var compte_rendu := GameState.changer_de_region(liaison)
	if compte_rendu.is_empty():
		return
	region = GameState.region
	_appliquer_la_region()
	_creer_marqueurs()
	# On journalise la traversée et on laisse le temps de la lire (LiaisonRegion.heures) : un combat en
	# traversant est proposé, jamais imposé — la règle de la route vaut ici aussi.
	var lignes: Array[String] = compte_rendu["logs"]
	_afficher_journal(lignes)
	_statuts_du_combat.assign(_lire_les_statuts_du_combat(compte_rendu))
	_rafraichir()
	if compte_rendu["combat"] != null:
		_proposer_le_combat(
			compte_rendu["combat"] as FicheRencontre,
			bool(compte_rendu.get("surprise_possible", true)),
			bool(compte_rendu.get("fuite_possible", true))
		)


## La question du passage : elle s'ouvre quand l'équipe arrive sur une porte, qui ne se franchit que sur un
## oui — le temps de lire, et de refuser.
##
## La porte à franchir est celle sur laquelle on se tient (`GameState.get_porte_equipe`), donc celle qui
## ramène d'où l'on vient.
func _demander_le_passage() -> void:
	var liaison := GameState.get_porte_equipe(GameState.equipe_active)
	if dialogue_passage == null or liaison == null:
		return
	var cible := DefinitionsRegions.get_region(liaison.region_cible)
	dialogue_passage.dialog_text = Traduction.texte("CARTE_PASSAGE_TEXT_VOULEZ_VOYAGER") % [
		cible.nom if cible != null else liaison.region_cible,
		Voyage.get_texte_duree(liaison.heures),
		liaison.nom
	]
	# La traversée compte aussi ses tours (voir GameState.changer_de_region) : un effet qui s'y achèvera est
	# annoncé avant que le joueur ne franchisse la porte.
	var avertissements := GameState.get_avertissement_des_effets_en_tours(liaison.heures)
	if not avertissements.is_empty():
		dialogue_passage.dialog_text = "%s\n\n%s" % [
			dialogue_passage.dialog_text, "\n".join(PackedStringArray(avertissements))
		]
	dialogue_passage.popup_centered()


func _on_passage_confirme() -> void:
	var liaison := GameState.get_porte_equipe(GameState.equipe_active)
	if liaison == null:
		return
	_on_liaison_pressee(liaison)


func _creer_marqueurs() -> void:
	# On les retire tout de suite puis on les libère : `queue_free` seul les laisse dans l'arbre jusqu'à la
	# fin de la frame, et un clic pouvait tomber sur les marqueurs de l'ancienne région (idiome du projet,
	# voir SaveSlots._construire_liste).
	for enfant in marqueurs.get_children():
		marqueurs.remove_child(enfant)
		enfant.queue_free()
	if region == null:
		return
	# Les lieux viennent de la région (voir FicheRegion.get_sites) : c'est elle qui les déclare avec leurs
	# coordonnées. Une région qui n'en déclare aucun n'affiche aucun lieu — pas de repli sur le catalogue
	# global.
	var lieux := region.get_sites()
	for rang in range(lieux.size()):
		var site := lieux[rang]
		var bouton := Button.new()
		bouton.name = "Marqueur_%s" % site.id
		bouton.tooltip_text = "%s — %s" % [site.nom, site.get_type_texte()]
		# ⭐⭐⭐ LES SITES POSENT LEUR ICÔNE SUR LE TERRAIN (demande de l'auteur, 8 jan. 2027) : plus de bouton
		# avec le nom du lieu — l'icône seule, et le nom se lit au survol (infobulle). Le bouton d'action
		# « Entrer dans … » s'active de toute façon dès qu'on se tient sur la case du lieu.
		# L'icône du lieu : SEULEMENT celle que sa fiche déclare (voir FicheSite.get_icone_carte) — une région
		# dont l'image a déjà les lieux peints n'en superpose pas. Sans icône, le marqueur reste une ZONE
		# CLIQUABLE invisible (son nom au survol) : le clic sur la case et le raccourci numéroté marchent
		# toujours.
		_habiller_le_marqueur(bouton, site.get_icone_carte(), "%d. %s" % [rang + 1, site.nom], true)
		bouton.pressed.connect(_on_marqueur_presse.bind(site))
		marqueurs.add_child(bouton)
	# Les portes vers les autres régions (voir LiaisonRegion, et DefinitionsRegions.get_liaisons_utilisables
	# qui écarte celles dont la zone n'existe pas encore). Une porte qui a une icône dans sa fiche se pose
	# comme un lieu ; sans icône, elle garde son bouton texte « ⇢ La route du nord ».
	for liaison in DefinitionsRegions.get_liaisons_utilisables(region):
		var cible := DefinitionsRegions.get_region(liaison.region_cible)
		var bouton_porte := Button.new()
		bouton_porte.name = "Liaison_%s" % liaison.region_cible
		bouton_porte.tooltip_text = Traduction.texte("CARTE_MARQUEURS_TIP") % [
			cible.nom if cible != null else liaison.region_cible,
			"\n" + liaison.description.strip_edges() if not liaison.description.strip_edges().is_empty() else ""
		]
		_habiller_le_marqueur(bouton_porte, liaison.icone, "⇢ %s" % liaison.nom)
		# La CASE de la porte voyage avec le bouton : une porte n'est pas un lieu, et aller la rechercher par
		# son nom serait une seconde convention à tenir (voir _placer_marqueurs).
		bouton_porte.set_meta("case_carte", liaison.case_depart)
		# On sélectionne, on ne traverse pas : cliquer une porte la choisit comme un lieu, et c'est « Voyager »
		# qui fait le reste (voir _on_porte_pressee et _demander_le_passage).
		bouton_porte.pressed.connect(_on_porte_pressee.bind(liaison))
		marqueurs.add_child(bouton_porte)
	_creer_le_pion()
	_placer_marqueurs()


## L'habit d'un marqueur de la carte : une ICÔNE SEULE quand il en a une — son nom est alors dans son infobulle,
## affichée au survol de la souris (`tooltip_text`, posé par l'appelant) —, sinon le bouton texte `texte`.
##
## `invisible_sans_icone` : pour un LIEU dont la fiche ne déclare aucune icône (typiquement parce que l'image de
## région a déjà ses villes et donjons peints), on ne pose ni icône ni texte par-dessus — seulement une zone
## cliquable transparente, de la taille d'une icône, qui garde son infobulle et son clic. Les portes, elles,
## gardent leur bouton texte quand elles n'ont pas d'icône.
##
## Les deux tailles se rangent dans la méta « taille_marqueur » : c'est elle que `_placer_marqueurs` lit pour
## centrer le marqueur sur sa case (une icône carrée n'a pas la largeur d'un bouton texte).
func _habiller_le_marqueur(
		bouton: Button, icone: Texture2D, texte: String, invisible_sans_icone: bool = false
	) -> void:
	bouton.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bouton.focus_mode = Control.FOCUS_NONE
	if icone != null:
		# L'icône est un TextureRect enfant, PAS `Button.icon` : l'icône de bouton (`expand_icon`) ne remplit
		# pas la case comme on veut et se réduit à un point dans notre thème. Un TextureRect se pose et se
		# redimensionne exactement comme le pion de l'équipe (voir _creer_le_pion), et le bouton reste la zone
		# cliquable (infobulle + clic).
		bouton.text = ""
		for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
			bouton.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
		bouton.custom_minimum_size = TAILLE_ICONE_MARQUEUR
		bouton.size = TAILLE_ICONE_MARQUEUR
		bouton.set_meta("taille_marqueur", TAILLE_ICONE_MARQUEUR)
		var image := TextureRect.new()
		image.name = "Image"
		image.texture = icone
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bouton.add_child(image)
		image.size = TAILLE_ICONE_MARQUEUR
		return
	if invisible_sans_icone:
		bouton.text = ""
		for etat in ["normal", "hover", "pressed", "focus", "disabled"]:
			bouton.add_theme_stylebox_override(etat, StyleBoxEmpty.new())
		bouton.custom_minimum_size = TAILLE_ICONE_MARQUEUR
		bouton.size = TAILLE_ICONE_MARQUEUR
		bouton.set_meta("taille_marqueur", TAILLE_ICONE_MARQUEUR)
		return
	bouton.text = texte
	bouton.custom_minimum_size = TAILLE_MARQUEUR
	bouton.size = TAILLE_MARQUEUR
	bouton.set_meta("taille_marqueur", TAILLE_MARQUEUR)


## Le pion de l'équipe : créé comme les marqueurs et reconstruit avec eux (voir _creer_marqueurs).
func _creer_le_pion() -> void:
	pion = TextureRect.new()
	pion.name = "PionEquipe"
	pion.texture = load(ICONE_PION)
	# Sans ces deux lignes, le pion est géant : par défaut un TextureRect prend la taille de sa texture
	# (512 px ici) comme taille minimum. `EXPAND_IGNORE_SIZE` le laisse libre de sa taille, `STRETCH_SCALE`
	# fait suivre l'image.
	pion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pion.stretch_mode = TextureRect.STRETCH_SCALE
	# Lissé : la carte et son pion sont peints, là où le reste du projet est en pixel art.
	pion.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pion.z_index = 50
	pion.visible = false
	marqueurs.add_child(pion)
	# La taille se donne APRÈS l'entrée dans l'arbre : avant, la taille minimum de la texture gagne.
	pion.size = Vector2(TAILLE_PION, TAILLE_PION)

	# Le cerne au sol, sous le drapeau (z_index plus bas) : une ellipse dorée qui accroche l'œil.
	cerne = Panel.new()
	cerne.name = "CerneEquipe"
	cerne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cerne.z_index = 40
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.18)
	style.border_color = Color(0.96, 0.80, 0.34)
	style.set_border_width_all(3)
	var rayon := int(TAILLE_CERNE.y * 0.5)
	style.corner_radius_top_left = rayon
	style.corner_radius_top_right = rayon
	style.corner_radius_bottom_left = rayon
	style.corner_radius_bottom_right = rayon
	cerne.add_theme_stylebox_override("panel", style)
	cerne.visible = false
	marqueurs.add_child(cerne)
	cerne.size = TAILLE_CERNE


## Le pion se place par le bas et par le centre : c'est le monticule de l'icône qui marque l'endroit où
## l'équipe se trouve, pas le sommet de sa hampe.
func _placer_le_pion() -> void:
	if pion == null or cerne == null:
		return
	var equipe := GameState.equipe_active
	# Le pion se montre aussi quand on se tient sur une porte ou sur un hexagone nu (voir
	# PartyData.est_sur_la_route) : l'équipe n'est alors à aucun lieu, et le marqueur du lieu qu'elle a quitté
	# est loin d'elle — ou dans une autre région.
	if equipe == null or not equipe.est_sur_la_route():
		pion.visible = false
		cerne.visible = false
		return
	var sur_la_carte := get_position_ecran(_position_de_l_equipe())
	pion.visible = true
	cerne.visible = true
	# Le cerne est CENTRÉ sur l'endroit, le drapeau s'y plante par le bas de sa hampe (son monticule).
	cerne.position = sur_la_carte - TAILLE_CERNE * 0.5
	pion.position = sur_la_carte - Vector2(TAILLE_PION * 0.5, TAILLE_PION)


## L'ancre de l'équipe, EN CASE de la grille : la porte sur laquelle elle se tient (voir PartyData.porte_id),
## ou le lieu d'où elle vient ; `Voyage.SANS_CASE` quand elle n'est nulle part de connu.
## Elle n'est que le repli de la position : un trajet connaît sa propre case de départ
## (`PartyData.voyage_depart_case`, posé par Voyage et réécrit quand la destination change), ce qui fait
## que le pion repart de la case où il se tenait après un demi-tour. Elle dit aussi où se tient une équipe
## qui ne voyage pas.
func _ancre_de_l_equipe(equipe: PartyData) -> Vector2i:
	# ⭐ EN HALTE, la route garde sa propre case de départ (`voyage_depart_case`, relue par Voyage) ; l'ancre
	# n'est qu'un repli, et c'est la case où le pion s'est arrêté (`case_position`, écrite par la halte).
	if equipe.est_en_halte() and equipe.case_position != Voyage.SANS_CASE:
		return equipe.case_position
	var porte := GameState.get_porte_equipe(equipe)
	if porte != null:
		return porte.case_depart
	# Une équipe arrêtée sur un hexagone nu (voir PartyData.case_position) : c'est cette case, pas le dernier
	# lieu quitté (que `site_id` garde pourtant encore).
	if not equipe.est_en_chemin() and equipe.case_position != Voyage.SANS_CASE:
		return equipe.case_position
	var site := GameState.get_site_equipe(equipe)
	return site.case_carte if site != null else Voyage.SANS_CASE


## La CASE où l'équipe se tient sur la carte : son ancre, ou la case courante de son trajet.
## Sans équipe active (carte consultée sans équipe, essais d'écran), c'est le lieu sous les pieds
## (`GameState.site_actuel`) qui dit où l'on est.
func _case_de_l_equipe() -> Vector2i:
	if region == null:
		return Voyage.SANS_CASE
	var equipe := GameState.equipe_active
	if equipe != null:
		return Voyage.get_case_du_trajet(equipe, region, _ancre_de_l_equipe(equipe))
	if GameState.site_actuel != null:
		return GameState.site_actuel.case_carte
	return Voyage.SANS_CASE


## Où le pion se dessine, en pixels de carte : le centre de la case courante (voir `Voyage.get_case_du_trajet`
## pour les trois sortes de trajet — vers un lieu, vers une porte, et depuis une porte).
func _position_de_l_equipe() -> Vector2:
	var equipe := GameState.equipe_active
	if equipe == null:
		return Vector2.ZERO
	return Voyage.get_position_du_trajet(equipe, _ancre_de_l_equipe(equipe), region)


func _placer_marqueurs() -> void:
	# Le fond et la grille suivent la taille de la zone de carte : on les repose avant les marqueurs.
	_afficher_le_fond()
	for enfant in marqueurs.get_children():
		if enfant is Button:
			# Une icône carrée ou un bouton texte : la taille que l'habit du marqueur a posée (voir
			# _habiller_le_marqueur) sert à le centrer.
			var taille: Vector2 = enfant.get_meta("taille_marqueur", TAILLE_MARQUEUR)
			enfant.size = taille
			# Un lieu se retrouve par son nom (Marqueur_<id>), une porte porte sa case avec elle (voir
			# _creer_marqueurs). Les deux finissent au même endroit, get_position_ecran.
			var case_marqueur := Vector2i.ZERO
			if enfant.has_meta("case_carte"):
				case_marqueur = enfant.get_meta("case_carte")
			else:
				var site := _site_du_marqueur(enfant.name)
				if site == null:
					continue
				case_marqueur = site.case_carte
			# Le centre du marqueur tombe sur le centre de la case : on lit sa taille RÉELLE après l'avoir
			# posée, un bouton texte pouvant grandir pour son libellé.
			enfant.position = get_position_ecran(_pixels_de_case(case_marqueur)) - enfant.size * 0.5
	# Le pion se replace avec eux : un redimensionnement de la fenêtre bouge la carte, donc la route.
	_placer_le_pion()
	_rafraichir_la_grille()


## Met à jour le calque hexagonal : la case survolée, le chemin prévisualisé depuis l'équipe (hors route
## seulement — en chemin, c'est le pion qui la suit), et le redessin.
##
## Le survol ne met rien en route : il montre où l'on irait (GrilleDeCarte dessine le chemin et la case).
func _rafraichir_la_grille() -> void:
	if grille == null:
		return
	grille.region = region
	grille.carte = self
	grille.case_survolee = _case_survolee
	grille.chemin_survole = []
	if region != null and region.est_bornee() and region.est_dans_la_grille(_case_survolee):
		var equipe := GameState.equipe_active
		# Une HALTE ne cache pas la prévisualisation : le pion ne bouge plus, le joueur peut choisir une autre
		# destination du regard avant de cliquer.
		var occupe := equipe != null and equipe.marche_en_cours()
		if not occupe:
			var depuis := _case_de_l_equipe()
			if region.est_dans_la_grille(depuis) and depuis != _case_survolee:
				grille.chemin_survole = Voyage.chemin(region, depuis, _case_survolee)
	grille.rafraichir()


func _site_du_marqueur(nom: String) -> FicheSite:
	# Le lieu se retrouve d'abord dans la région affichée (voir FicheRegion.get_site) : c'est elle qui l'a
	# déclaré, avec sa position sur sa carte. Le catalogue global reste en second, pour un lieu que la région
	# ne déclare pas (une ville de guilde, par exemple), mais il ne fait pas apparaître de marqueur.
	var identifiant := nom.trim_prefix("Marqueur_")
	if region != null:
		var lieu := region.get_site(identifiant)
		if lieu != null:
			return lieu
	return DefinitionsSites.get_site(identifiant)


## ==============================================================================
## LE LECTEUR DE COORDONNÉES (outil de développement)
## ==============================================================================

## Le lecteur de coordonnées, pour placer une ville (`FicheSite.case_carte`) ou une porte
## (`LiaisonRegion.case_depart`) sur sa carte : il suit la souris, affiche la CASE de la grille hexagonale
## (colonne, rangée — la convention odd-r de `GrilleHexagonale`), et un clic la met dans le presse-papier — à
## coller dans l'inspecteur.
##
## Il n'existe que si l'interrupteur est ouvert dans le menu de debug (F10, voir
## MenuDebug.montrer_les_coordonnees).
const TAILLE_LECTEUR := 190
var lecteur: Label = null
## Le dernier couple affiché, et si le clic vient de le copier : « copié ! » disparaît dès que la souris
## bouge.
var _dernier_texte: String = ""
var _copie_recente: bool = false


func _creer_le_lecteur() -> void:
	lecteur = Label.new()
	lecteur.name = "LecteurCoordonnees"
	lecteur.visible = false
	# Il ne prend aucun clic : on doit pouvoir continuer à cliquer les marqueurs sous lui.
	lecteur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sous la fiche de personnage (100), au-dessus des marqueurs et du pion.
	lecteur.z_index = 90
	lecteur.add_theme_color_override("font_color", Color(1, 1, 1))
	lecteur.add_theme_font_size_override("font_size", 15)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.72)
	style.border_color = Color(0.96, 0.80, 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	lecteur.add_theme_stylebox_override("normal", style)
	# Une taille minimum, pas une taille imposée : une hauteur de 0 ou une taille fixe le laisse sans rien à
	# dessiner. Largeur mini pour le cadrage (voir _rafraichir_le_lecteur), hauteur libre selon son texte.
	lecteur.custom_minimum_size = Vector2(TAILLE_LECTEUR, 24)
	zone_carte.add_child(lecteur)


## La case affichée, en clair : c'est ce couple (colonne, rangée) qu'on colle dans la fiche.
func get_texte_coordonnees() -> String:
	var sur_la_carte := get_position_sur_carte(zone_carte.get_local_mouse_position())
	var largeur_hex: float = region.taille_hex if region != null else 64.0
	var case_visee := GrilleHexagonale.case_de_pixels(sur_la_carte, largeur_hex)
	return "%d, %d" % [case_visee.x, case_visee.y]


func _rafraichir_le_lecteur() -> void:
	if lecteur == null:
		return
	lecteur.visible = MenuDebug.montrer_les_coordonnees and region != null
	if not lecteur.visible:
		return
	# « copié ! » ne survit pas au mouvement de la souris : dès que le couple change, il disparaît.
	var texte := get_texte_coordonnees()
	if texte != _dernier_texte:
		_dernier_texte = texte
		_copie_recente = false
	lecteur.text = Traduction.texte("CARTE_LECTEUR_TEXT_CARTE") % [texte, Traduction.texte("CARTE_LECTEUR_TEXT_COPIE") if _copie_recente else ""]
	# Sa taille suit son texte (voir custom_minimum_size dans _creer_le_lecteur) : lui en imposer une ici
	# écraserait le réglage, et le cadre serait coupé.
	# Le lecteur suit la souris sans jamais sortir de la zone de carte, les deux bords bornés : sinon il
	# partirait à gauche (coordonnées négatives) ou passerait sous le panneau de droite.
	var coin := zone_carte.get_local_mouse_position() + Vector2(14, 14)
	coin.x = clampf(coin.x, 0.0, maxf(0.0, zone_carte.size.x - TAILLE_LECTEUR))
	coin.y = clampf(coin.y, 0.0, maxf(0.0, zone_carte.size.y - 28.0))
	lecteur.position = coin


func _process(delta: float) -> void:
	_rafraichir_le_lecteur()
	_rafraichir_le_survol()
	# Le déplacement fluide : chaque image fait marcher l'équipe sur son chemin (voir _avancer_le_deplacement).
	_avancer_le_deplacement(delta)


## La CASE sous un point de la zone de carte (la souris par défaut), en coordonnées de la grille. `SANS_CASE`
## si la région n'a pas de grille ou si le point tombe hors de la carte.
func get_case_sous(point_zone: Vector2 = Vector2.INF) -> Vector2i:
	if region == null or not region.est_bornee():
		return Voyage.SANS_CASE
	if point_zone == Vector2.INF:
		point_zone = zone_carte.get_local_mouse_position()
	var sur_la_carte := get_position_sur_carte(point_zone)
	var case_visee := GrilleHexagonale.case_de_pixels(sur_la_carte, region.taille_hex)
	if not region.est_dans_la_grille(case_visee):
		return Voyage.SANS_CASE
	return case_visee


## Le SURVOL de la carte : la case sous la souris est mise en valeur et, hors route, le chemin qui y mène est
## tracé en doré (GrilleDeCarte). Rien n'est déplacé par le survol : c'est le clic qui marche.
func _rafraichir_le_survol() -> void:
	var nouvelle := Voyage.SANS_CASE
	if region != null and zone_carte.is_visible_in_tree() and zone_carte.size.x > 0.0:
		var souris := zone_carte.get_local_mouse_position()
		if Rect2(Vector2.ZERO, zone_carte.size).has_point(souris):
			nouvelle = get_case_sous(souris)
	if nouvelle != _case_survolee:
		_case_survolee = nouvelle
		_rafraichir_la_grille()


## Un clic sur la carte : sur un HEXAGONE, l'équipe s'y met en route — c'est tout le geste de la carte
## (voir `_aller_a_la_case`). Les marqueurs de lieu et de porte sont des boutons : leur clic passe par
## `_on_marqueur_presse` / `_on_porte_pressee`, qui finissent au même endroit.
##
## L'outil de développement (MenuDebug.montrer_les_coordonnees) prend le clic pour lui : il copie le couple
## (colonne, rangée) dans le presse-papier, à coller dans l'inspecteur, et ne déplace personne.
func _on_zone_carte_clic(evenement: InputEvent) -> void:
	var clic := evenement as InputEventMouseButton
	if clic == null or not clic.pressed:
		return
	# ⭐⭐⭐ LE CLIC DROIT SUSPEND LA MARCHE SUR PLACE (halte exacte : le pion reste où il est, entre deux cases s'il
	# y est) — pour camper ou changer d'avis à tout moment (voir arreter_le_deplacement). Il passe avant tout le
	# reste : même l'outil de coordonnées le laisse.
	if clic.button_index == MOUSE_BUTTON_RIGHT:
		arreter_le_deplacement()
		return
	if clic.button_index != MOUSE_BUTTON_LEFT:
		return
	if MenuDebug.montrer_les_coordonnees:
		var texte := get_texte_coordonnees()
		DisplayServer.clipboard_set(texte)
		_copie_recente = true
		print("Coordonnées de carte copiées : ", texte)
		return
	var case_visee := get_case_sous()
	if case_visee != Voyage.SANS_CASE:
		_aller_a_la_case(case_visee)


## Le LIEU posé sur une case de la région (null s'il n'y en a pas).
func _site_a_la_case(case_visee: Vector2i) -> FicheSite:
	if region == null:
		return null
	for site in region.get_sites():
		if site != null and site.case_carte == case_visee:
			return site
	return null


## La PORTE posée sur une case de la région (parmi celles qui mènent quelque part), ou null.
func _porte_a_la_case(case_visee: Vector2i) -> LiaisonRegion:
	if region == null:
		return null
	for liaison in DefinitionsRegions.get_liaisons_utilisables(region):
		if liaison != null and liaison.case_depart == case_visee:
			return liaison
	return null


## LE GESTE DE LA CARTE : cliquer un hexagone y amène l'équipe.
##   • Pendant une route, le clic RÉÉCRIT la route vers la nouvelle case (voir Voyage.viser_*).
##   • Debout sur la case cliquée : un lieu s'y sélectionne, une porte s'y franchit (la question du passage
##     s'ouvre) — on y est déjà, il n'y a rien à marcher.
##   • Sinon : l'équipe se met en route, sur-le-champ. Un lieu se marche (`commencer_le_voyage`, qui y entre
##     ensuite au bouton), une porte aussi (`commencer_le_voyage_vers_la_porte`), un hexagone nu de même
##     (`commencer_le_voyage_vers_case`).
func _aller_a_la_case(case_visee: Vector2i) -> void:
	# Une région sans grille bornée (plaine ouverte) reste cliquable sur ses lieux et ses portes : c'est le
	# clic sur un HEXAGONE NU qui a besoin d'une grille pour dire quelle case a été cliquée.
	if region == null or not region.est_dans_la_grille(case_visee):
		return
	var site := _site_a_la_case(case_visee)
	var porte := _porte_a_la_case(case_visee)
	var equipe := GameState.equipe_active
	# ⭐ EN HALTE, le pion peut se tenir ENTRE deux cases : cliquer la case où il est PILE (au centre) ne réécrit
	# pas la route — on sélectionne ce qui s'y trouve, comme en arrivant. Partout ailleurs, le clic repart de ce
	# point exact (voir Voyage._viser) et la marche reprend.
	if equipe != null and equipe.est_en_halte():
		var point := Voyage.get_position_exacte(equipe, region, _ancre_de_l_equipe(equipe))
		var sur_le_centre := float(point["fraction"]) <= 0.0 and case_visee == _case_de_l_equipe()
		if not sur_le_centre:
			site_selectionne = site
			porte_selectionnee = porte
			_reviser_la_route_si_l_on_marche(site, porte, case_visee)
			_rafraichir()
			return
	if equipe != null and equipe.est_en_chemin():
		site_selectionne = site
		porte_selectionnee = porte
		_reviser_la_route_si_l_on_marche(site, porte, case_visee)
		_rafraichir()
		return
	if case_visee == _case_de_l_equipe():
		if site != null:
			_on_marqueur_presse(site)
		elif porte != null:
			_on_porte_pressee(porte)
		return
	if site != null:
		commencer_le_voyage(site)
	elif porte != null:
		commencer_le_voyage_vers_la_porte(porte)
	else:
		commencer_le_voyage_vers_case(case_visee)


## ==============================================================================
## AFFICHAGE
## ==============================================================================

## Rafraîchir : on règle d'abord les commandes selon l'état du jeu, puis on impose le seul cas qui les
## surclasse toutes — un combat en attente, qui ne laisse que « Combattre ».
func _rafraichir() -> void:
	_rafraichir_les_commandes()
	# Le pion suit le trajet : _rafraichir est appelé après chaque changement d'état (voir _rafraichir_le_deplacement).
	_placer_le_pion()
	# La grille suit aussi : le chemin prévisualisé s'efface pendant une route, et la case de départ du survol
	# devient la nouvelle case de l'équipe.
	_rafraichir_la_grille()
	if _combat_en_attente == null:
		return
	# Un combat en attente ne laisse qu'un geste : lire le journal, et le lancer. Les autres commandes sont
	# bloquées, sinon on entrait dans la ville ou on campait en pleine embuscade (voir _proposer_le_combat).
	var boutons: Array[Button] = [bouton_action, bouton_camper]
	for bouton in boutons:
		if bouton == null:
			continue
		bouton.disabled = true
		bouton.tooltip_text = Traduction.texte("CARTE_RAFRAICHIR_TIP")
	var retour := $Panneau/Marge/Colonne/BtnRetour as Button
	if retour != null:
		retour.disabled = true
		retour.tooltip_text = Traduction.texte("CARTE_RAFRAICHIR_TIP_2")
	if bouton_combattre != null:
		bouton_combattre.visible = true


## L'état du bouton d'action : un seul bouton, deux familles de mots.
##
## Le geste ne change pas : `_on_bouton_action_presse` aiguille vers les mêmes chemins. Ici on ne choisit que le
## mot, et avant tous les `return` de `_rafraichir_les_commandes` : l'état ne dépend que de la situation (où
## l'on est, ce qui est choisi, ce qui attend).
##
## « Rien de sélectionné » vaut le lieu sous les pieds : debout dans une ville, il y a quelque chose à faire
## (« Entrer dans Cendregarde »). Le bouton n'est grisé que lorsqu'il n'y a vraiment rien à faire.
func _etat_du_bouton_d_action(ici: FicheSite, porte_ici: LiaisonRegion, en_route: bool) -> void:
	if bouton_action == null:
		return
	var combat := _combat_en_attente != null

	# ── 1. EN HALTE : le trajet est suspendu sur place ; le bouton reprend la marche exactement là où le pion
	# s'est arrêté (même geste que la touche ENTRER, voir _on_bouton_action_presse). ──
	if en_route and _en_halte():
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_REPRENDRE")
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_COMBAT_ATTEND")
			if combat
			else Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_REPRENDRE") % _nom_de_la_destination()
		)
		return

	# ── 1 bis. EN CHEMIN : le déplacement est fluide, le bouton l'interrompt sur place (même geste que le clic
	# droit sur la carte) : le pion reste à sa position exacte et pourra repartir de là. ──
	if en_route:
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_ARRETER")
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_COMBAT_ATTEND")
			if combat
			else Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_ARRETER") % _nom_de_la_destination()
		)
		return

	# ── 2. UNE PORTE OÙ L'ON SE TIENT : le bouton la franchit, après la question du passage. ──
	if porte_ici != null and site_selectionne == null:
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_FRANCHIR") % _nom_de_region(porte_ici.region_cible)
		bouton_action.disabled = combat
		bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_3") % porte_ici.nom
		return

	# ── 3. LA CIBLE : ce qui est choisi, sinon le lieu SOUS LES PIEDS (voir la note plus haut). ──
	var cible: FicheSite = site_selectionne if site_selectionne != null else ici
	if cible == null or cible != ici:
		# Rien sous les pieds (hexagone nu), ou un lieu qui n'est pas le nôtre : y aller n'est plus l'affaire du
		# bouton, c'est le clic sur l'hexagone (voir _aller_a_la_case). Le bouton le dit et reste grisé.
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_CLIQUEZ_HEX")
		bouton_action.disabled = true
		bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_CLIQUEZ_LIEU")
		return

	# ── 4. LA CIBLE EST SOUS LES PIEDS : ON ENTRE (et le verbe vient de la fiche du lieu). ──
	if cible == ici:
		var entrable := lieu_entrable()
		if entrable == null:
			bouton_action.text = Traduction.texte("COMMON_ENTRER_TEXT")
			bouton_action.disabled = true
			bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_AUCUNE_EQUIPE")
			return
		bouton_action.disabled = combat
		if entrable.est_un_point_d_interet():
			# Un point d'intérêt ne s'« entre » pas : il s'utilise. Le verbe vient de sa fiche (voir
			# FicheSite.verbe) — « Puiser », « Fouiller », « Prier » — et, à défaut, « Explorer ».
			# Épuisé, il reste visible mais fermé, avec son texte d'indisponibilité (voir
			# PointInteret.get_texte_indisponible) : le lieu n'est pas effacé, il est terminé.
			var disponible := PointInteret.est_disponible(entrable)
			bouton_action.disabled = combat or not disponible
			var verbe := entrable.verbe.strip_edges()
			bouton_action.text = verbe if not verbe.is_empty() else Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_UN_POINT_D_INTERET")
			bouton_action.tooltip_text = "%s — %s" % [entrable.nom, entrable.get_type_texte()]
			if not disponible:
				bouton_action.tooltip_text += "\n" + PointInteret.get_texte_indisponible(entrable)
			return
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_6") % entrable.nom
		bouton_action.tooltip_text = "%s — %s" % [entrable.nom, entrable.get_type_texte()]
		# Plusieurs entrées connues de ce donjon : le survol en donne le compte (voir _demander_l_entree).
		var entrees := GameState.get_entrees_du_donjon(entrable)
		if entrees.size() > 1:
			bouton_action.tooltip_text += (
				Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_NOTE") % entrees.size()
			)
		return


## Un trajet est en cours, vers un LIEU (`_voyage_destination`), une PORTE (`_voyage_porte`) ou un HEXAGONE NU
## (`_voyage_case`) : les trois comptent comme « en route », sinon le panneau offrirait « Entrer » au milieu
## d'une marche. Reste vrai pendant une HALTE (voir `_en_halte`) : le trajet est conservé sur l'équipe pour
## reprendre exactement là où le pion s'est arrêté.
func _en_route() -> bool:
	return _voyage_destination != null or _voyage_porte != null or _voyage_case != Voyage.SANS_CASE


## ⭐⭐⭐ LA HALTE : la marche est suspendue sur place (clic droit ou « S'arrêter ici », voir
## `arreter_le_deplacement`). L'écran garde la destination et le temps restant pour le panneau, mais le pion ne
## bouge plus, l'horloge s'arrête, et le bouton d'action propose de reprendre la marche — exactement là où le
## pion s'est arrêté (aucun saut de case, donc aucun temps de marche volé au trajet).
func _en_halte() -> bool:
	var equipe := GameState.equipe_active
	return _en_route() and equipe != null and equipe.est_en_halte()


func _rafraichir_les_commandes() -> void:
	var ici := GameState.site_actuel
	# La porte sur laquelle on se tient (voir GameState.est_sur_une_porte) : elle sert aux libellés — « vous
	# êtes à la porte … » plutôt que « vous n'êtes nulle part » — comme aux commandes plus bas. Lue une fois.
	var porte_ici := GameState.get_porte_equipe(GameState.equipe_active)

	# En chemin, on n'est à aucun des deux endroits : `site_actuel` d'une équipe qui voyage est encore le lieu
	# qu'elle a quitté (c'est l'arrivée qui l'écrira). Le trajet se lit sur l'équipe (PartyData).
	var en_chemin := GameState.equipe_active != null and GameState.equipe_active.est_en_chemin()
	var vers: FicheSite = DefinitionsSites.get_site(
		GameState.equipe_active.voyage_arrivee
	) if en_chemin else null

	if label_temps != null and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()

	# Le panneau de la partie, le même que celui du hub : la bourse et l'équipe active, dans un cadre. Il ne
	# s'affiche que s'il y a une équipe à nourrir — même garde que les boutons de voyage (`bouton_action`).
	# Il se rafraîchit ici, avec le reste : `_rafraichir` passe par cette fonction après chaque étape de route,
	# chaque camp et chaque retour de combat.
	if panneau_ressources != null:
		var il_y_a_une_equipe := GameState.equipe_active != null \
			and not GameState.equipe_active.membres.is_empty()
		panneau_ressources.visible = il_y_a_une_equipe
		if il_y_a_une_equipe:
			# Le bandeau lit GameState lui-même (bourse et équipe active) : la carte n'a aucune phrase à écrire.
			panneau_ressources.rafraichir()

	for enfant in marqueurs.get_children():
		if not enfant is Button:
			continue
		var site := _site_du_marqueur(enfant.name)
		var bouton := enfant as Button
		if site == null or ici == null:
			continue
		if en_chemin and site == ici:
			# Le lieu qu'on a quitté : on n'y est plus, c'est de là qu'on vient.
			bouton.modulate = Color.WHITE
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_LIEU_AVEZ") % site.nom
		elif en_chemin and site == vers:
			bouton.modulate = Color(1.0, 0.92, 0.6)
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_DESTINATION") % site.nom
		elif site == ici:
			bouton.modulate = Color(1.0, 0.92, 0.6) # le lieu où l'on se trouve
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_ETES_ICI") % site.nom
		elif region != null and Voyage.est_joignable(region, ici.case_carte, site.case_carte):
			bouton.modulate = Color.WHITE
			var heures_route := Voyage.duree_heures(region, ici.case_carte, site.case_carte)
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_MARCHE") % [site.nom, Voyage.get_texte_duree(heures_route)]
		else:
			bouton.modulate = Color(0.65, 0.65, 0.65)
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_SINON") % site.nom

	if en_chemin:
		# En halte, l'en-tête le dit : la route n'avance plus, elle attend qu'on la reprenne.
		var cle_lieu := "CARTE_COMMANDES_TEXT_EN_HALTE" if _en_halte() else "CARTE_COMMANDES_TEXT"
		label_lieu.text = Traduction.texte(cle_lieu) % (vers.nom if vers != null else _nom_de_la_destination())
	elif porte_ici != null and ici == null:
		# Se tenir sur une porte se dit comme un lieu : l'équipe n'est à aucun LIEU (aucun service ne s'ouvre),
		# mais elle est quelque part, et la carte doit le dire.
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_4") % porte_ici.nom
	elif ici != null:
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_ETES") % ici.nom
	elif (
		GameState.equipe_active != null
		and GameState.equipe_active.case_position != Voyage.SANS_CASE
	):
		# Arrêtée sur un hexagone nu : elle n'est à aucun lieu, mais elle est sur la carte.
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_SUR_UNE_CASE") % _nom_de_case(
			GameState.equipe_active.case_position
		)
	else:
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_SINON")

	# Un seul bouton pour deux gestes : `_on_bouton_action_presse` aiguille vers les mêmes chemins (continuer la
	# route, franchir une porte, entrer, marcher). Ce qui suit ne s'occupe que des libellés du panneau ; l'état
	# du bouton, lui, est décidé avant leurs `return` — il ne dépend que de la situation.
	var en_route := _en_route()
	_etat_du_bouton_d_action(ici, porte_ici, en_route)

	# On ne campe qu'avec une équipe jouée : c'est elle que le camp soigne
	if bouton_camper != null:
		var peut_camper := GameState.equipe_active != null and not GameState.equipe_active.membres.is_empty()
		bouton_camper.disabled = not peut_camper
		bouton_camper.tooltip_text = "" if peut_camper else Traduction.texte("COMMON_AUCUNE_EQUIPE_ACTIVE_TIP")

	# Pendant un voyage, le bouton d'action fait l'étape suivante (« Voyager vers … », voir
	# _etat_du_bouton_d_action) ; « Camper », juste à côté, reste ouvert : on entre dans le lieu en arrivant.
	if bouton_combattre != null:
		bouton_combattre.visible = _combat_en_attente != null

	if en_route:
		var vers_texte := _nom_de_la_destination()
		if _en_halte():
			# ⭐ HALTE : le trajet attend, à la position exacte du pion (voir arreter_le_deplacement).
			label_selection.text = Traduction.texte("CARTE_COMMANDES_TEXT_EN_HALTE") % vers_texte
			label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_HALTE_DETAIL") % Voyage.get_texte_duree(_voyage_heures_restantes)
		else:
			label_selection.text = Traduction.texte("CARTE_COMMANDES_TEXT") % vers_texte
			label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_ENCORE_MARCHE_FLUIDE") % Voyage.get_texte_duree(_voyage_heures_restantes)
		# On change de destination en cliquant la nouvelle (voir _reviser_la_route_si_l_on_marche) : la route
		# est réécrite à l'instant du clic, donc tout ce qui précède dit déjà où l'on va.
		return

	# Se tenir sur une porte (voir GameState.est_sur_une_porte) : l'équipe est arrivée de l'autre côté, sur la
	# route et à aucun lieu. Le bouton, ici, franchit la porte — la même question repose pour le joueur qui a
	# répondu « Rester ici » (voir _demander_le_passage).
	if porte_ici != null and site_selectionne == null and porte_selectionnee == null:
		label_selection.text = Traduction.texte("CARTE_COMMANDES_TEXT_7") % [
			porte_ici.nom,
			porte_ici.description.strip_edges() if not porte_ici.description.strip_edges().is_empty() else Traduction.texte("CARTE_COMMANDES_TEXT_LA_POUVEZ")
		]
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_FRANCHIR_PORTE") % [
			Voyage.get_texte_duree(porte_ici.heures),
			_nom_de_region(porte_ici.region_cible)
		]
		return

	# Une porte sélectionnée : la région où elle mène, la marche pour y arriver et la traversée elle-même
	# (LiaisonRegion.heures). C'est le pendant d'un lieu choisi, juste en dessous.
	if porte_selectionnee != null:
		var vers_region := _nom_de_region(porte_selectionnee.region_cible)
		label_selection.text = Traduction.texte("CARTE_COMMANDES_TEXT_PORTE_VERS") % [
			porte_selectionnee.nom,
			vers_region,
			porte_selectionnee.description.strip_edges() if not porte_selectionnee.description.strip_edges().is_empty() else Traduction.texte("CARTE_COMMANDES_TEXT_PASSAGE_VERS")
		]
		# Une porte sur laquelle on se tient déjà (voir GameState.est_sur_une_porte) : il n'y a aucune marche à
		# annoncer, et le bouton la franchit (voir _demander_le_passage).
		if porte_ici != null and porte_selectionnee.id == porte_ici.id:
			label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_12") % [
				Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
			]
			return
		var heures_marche := (
			Voyage.duree_heures(region, _case_de_l_equipe(), porte_selectionnee.case_depart)
			if region != null else 0.0
		)
		# La distance (ici, le coût du chemin hexagonal en heures) ne s'affiche pas : seule la durée de la
		# marche est une information de jeu. Ne pas remettre le nombre de cases dans la phrase.
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_MARCHE_JUSQU") % [
			Voyage.get_texte_duree(heures_marche), Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
		]
		return

	# Depuis une porte, on rejoint n'importe quel lieu de la région : le chemin hexagonal part de la case de
	# la porte (`_case_de_l_equipe()`), qui n'est aucun lieu. `site_actuel` étant vide, la marche se compte
	# depuis elle.
	if porte_ici != null and ici == null and site_selectionne != null:
		label_selection.text = "%s — %s\n%s" % [
			site_selectionne.nom, site_selectionne.get_type_texte(), site_selectionne.description
		]
		var heures := (
			Voyage.duree_heures(region, _case_de_l_equipe(), site_selectionne.case_carte)
			if region != null else 0.0
		)
		# La distance sert au calcul des heures, elle ne s'affiche pas (voir plus haut).
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_14") % Voyage.get_texte_duree(heures)
		return

	if site_selectionne == null:
		# L'invite ne nomme plus de bouton : il n'y en a qu'un, et c'est lui qui dit ce qu'il fera — « Entrer
		# dans … », « Voyager vers … », ou grisé « Aucun lieu sélectionné » (voir _etat_du_bouton_d_action).
		label_selection.text = _texte_de_l_invite()
		label_trajet.text = ""
		return

	label_selection.text = "%s — %s\n%s" % [
		site_selectionne.nom,
		site_selectionne.get_type_texte(),
		site_selectionne.description,
	]

	if ici == null or site_selectionne == ici:
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_16")
		return

	if region == null or not Voyage.est_joignable(region, ici.case_carte, site_selectionne.case_carte):
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_AUCUNE_ROUTE") % [ici.nom, site_selectionne.nom]
		return

	var heures := Voyage.duree_heures(region, ici.case_carte, site_selectionne.case_carte)
	# La distance sert au calcul des heures, elle ne s'affiche pas (voir plus haut).
	label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_14") % Voyage.get_texte_duree(heures)


func _afficher_journal(lignes: Array[String]) -> void:
	journal_voyage = lignes
	journal.text = "\n".join(lignes) if not lignes.is_empty() else Traduction.texte("COMMON_RIEN_A_SIGNALER_TEXT")
	# Le journal défile jusqu'à sa DERNIÈRE ligne quand il devient plus grand que la zone : la barre de
	# défilement ne connaît sa nouvelle hauteur qu'après la mise en page, d'où le différé (même geste que le
	# journal du donjon, `Dungeon._mettre_le_journal_en_bas`).
	_mettre_le_journal_en_bas.call_deferred()


## Remet le défilement du journal sur sa dernière ligne. Un `Label` : le texte est la hauteur du défilement.
func _mettre_le_journal_en_bas() -> void:
	if defilement_journal != null:
		defilement_journal.scroll_vertical = int(defilement_journal.get_v_scroll_bar().max_value)


## Le nom de ce que l'on va atteindre : un lieu, une porte (voir _voyage_porte) ou un hexagone nu (voir
## _voyage_case). C'est ce que le panneau annonce, et le sujet de ses survols — une seule formulation.
func _nom_de_la_destination() -> String:
	if _voyage_porte != null:
		return Traduction.texte("CARTE_NOM_DE_LA_DESTINATION_TEXT_PORTE") % _voyage_porte.nom
	if _voyage_destination != null:
		return _voyage_destination.nom
	if _voyage_case != Voyage.SANS_CASE:
		return _nom_de_case(_voyage_case)
	return Traduction.texte("CARTE_COMMANDES_TEXT_DESTINATION_PERDUE")


## Le nom d'une CASE de la carte en clair : « la case (colonne, rangée) », la même coordonnée que le lecteur
## de coordonnées de développement.
func _nom_de_case(case_visee: Vector2i) -> String:
	return Traduction.texte("CARTE_NOM_DE_CASE_TEXT") % [case_visee.x, case_visee.y]


## Le nom d'une région par son identifiant, ou l'identifiant lui-même si elle n'existe pas encore : une
## porte peut viser une région pas encore écrite, et elle ne se dessine alors pas.
func _nom_de_region(region_id: String) -> String:
	var cible := DefinitionsRegions.get_region(region_id)
	return cible.nom if cible != null else region_id


## ==============================================================================
## VOYAGER
## ==============================================================================

## Le clic sur le marqueur d'un lieu : c'est le geste de la carte, vers la case du lieu (voir
## `_aller_a_la_case`). Debout sur ce lieu, il se sélectionne simplement — le bouton propose alors d'y entrer.
## Pendant une route, il réécrit la route vers ce lieu.
func _on_marqueur_presse(site: FicheSite) -> void:
	if site == null:
		site_selectionne = null
		porte_selectionnee = null
		_rafraichir()
		return
	site_selectionne = site
	porte_selectionnee = null
	# Sans équipe active (carte consultée sans équipe, essais d'écran), il n'y a personne à déplacer : le clic
	# se contente de choisir le lieu pour le lire, et le bouton d'action reste grisé.
	if GameState.equipe_active == null:
		_rafraichir()
		return
	if GameState.equipe_active.est_en_chemin():
		_reviser_la_route_si_l_on_marche(site, null)
		_rafraichir()
		return
	if _case_de_l_equipe() == site.case_carte:
		_rafraichir()
		return
	_aller_a_la_case(site.case_carte)


## Le clic sur le marqueur d'une porte (voir _creer_marqueurs) : comme un lieu, il met en route vers sa case.
## Debout sur la porte, le geste est de la franchir — et cela se demande (voir `_demander_le_passage`).
func _on_porte_pressee(liaison: LiaisonRegion) -> void:
	if liaison == null:
		porte_selectionnee = null
		_rafraichir()
		return
	porte_selectionnee = liaison
	site_selectionne = null
	# Sans équipe active, personne à déplacer ni à faire passer : la porte se choisit pour être lue.
	if GameState.equipe_active == null:
		_rafraichir()
		return
	if GameState.equipe_active.est_en_chemin():
		_reviser_la_route_si_l_on_marche(null, liaison)
		_rafraichir()
		return
	if _case_de_l_equipe() == liaison.case_depart:
		_rafraichir()
		_demander_le_passage()
		return
	_aller_a_la_case(liaison.case_depart)


## Le geste du bouton d'action — ce qui se fait SUR PLACE, puisque le déplacement se fait au clic sur un
## hexagone (voir `_etat_du_bouton_d_action` pour ce que le bouton annonce) :
##   • une halte est en cours : reprendre la marche exactement là où le pion s'est arrêté (`reprendre_la_marche`) ;
##   • un trajet est en cours : le suspendre sur place (`arreter_le_deplacement`, comme le clic droit sur la
##     carte) — pour camper, changer d'avis ou repartir ailleurs ;
##   • l'équipe est sur une porte : la franchir, après la question du passage ;
##   • l'équipe est dans un lieu : y entrer (`_on_bouton_entrer_presse`).
## Il n'y a plus de « Voyager vers » : le clic sur la carte a repris ce geste.
func _on_bouton_action_presse() -> void:
	if _en_halte():
		reprendre_la_marche()
		return
	if _en_route():
		arreter_le_deplacement()
		return
	if site_selectionne != null and site_selectionne == GameState.site_actuel:
		_on_bouton_entrer_presse()
		return
	if GameState.est_sur_une_porte(GameState.equipe_active):
		_demander_le_passage()
		return
	var ici := GameState.site_actuel
	if ici != null and (site_selectionne == null or site_selectionne == ici):
		_on_bouton_entrer_presse()
		return
	if porte_selectionnee != null and GameState.get_porte_equipe(GameState.equipe_active) == porte_selectionnee:
		_demander_le_passage()


## Ancien nom du même geste, gardé pour les appels directs : le bouton n'a plus qu'un seul chemin.
func _on_bouton_voyager_presse() -> void:
	_on_bouton_action_presse()


## Le combat de route est proposé, jamais imposé : le journal reste affiché et le bouton « Combattre »
## apparaît, c'est le joueur qui déclenche.
## La provenance d'un combat n'est pas ici : un lieu qui attend le sien s'est déjà inscrit dans la partie
## (`GameState.butin_en_attente`), parce que le combat change de scène et détruit cette carte-ci.
func _proposer_le_combat(table: FicheRencontre, surprise_possible: bool = true, fuite_possible: bool = true) -> void:
	_combat_en_attente = table
	_surprise_du_combat_en_attente = surprise_possible
	_fuite_du_combat_en_attente = fuite_possible
	if bouton_combattre != null:
		bouton_combattre.visible = true
		bouton_combattre.tooltip_text = Traduction.texte("CARTE_PROPOSER_LE_COMBAT_TIP")
	_rafraichir()


func _on_bouton_combattre_presse() -> void:
	var table := _combat_en_attente
	var surprise := _surprise_du_combat_en_attente
	var fuite := _fuite_du_combat_en_attente
	_combat_en_attente = null
	_surprise_du_combat_en_attente = true
	_fuite_du_combat_en_attente = true
	if bouton_combattre != null:
		bouton_combattre.visible = false
	if table != null:
		_lancer_combat(table, surprise, fuite)


## Cliquer une destination, c'est la choisir — et pendant une route, c'est la réécrire.
##
## Il n'y a qu'une chose à tenir : la route, sur l'équipe. Le clic réécrit la route aussitôt
## (`Voyage.viser_un_lieu` / `viser_une_porte`), donc le panneau et le journal ne peuvent pas annoncer autre
## chose que ce qui est mémorisé ; un clic de trop ne coûte rien, viser deux fois de suite repart du même
## point tant qu'aucune étape n'est faite (voir `Voyage._viser`).
##
## Hors trajet, le clic ne fait que choisir, et c'est « Voyager » qui fait partir ; un clic sur l'endroit où
## l'on se tient déjà n'écrit rien.
func _reviser_la_route_si_l_on_marche(
		lieu: FicheSite, porte: LiaisonRegion, case_cible: Vector2i = Voyage.SANS_CASE) -> void:
	var equipe := GameState.equipe_active
	if equipe == null or not equipe.est_en_chemin():
		return
	# ⭐ EN HALTE, cliquer la destination qu'on visait déjà REPREND la marche là où elle s'était arrêtée : la
	# route est la même, au temps près qu'il restait exactement (voir reprendre_la_marche).
	if equipe.est_en_halte() and (
		(lieu != null and lieu == _voyage_destination)
		or (porte != null and porte == _voyage_porte)
		or (lieu == null and porte == null and case_cible != Voyage.SANS_CASE and case_cible == _voyage_case)
	):
		reprendre_la_marche()
		return
	var ancre := _ancre_de_l_equipe(equipe)
	var vise := false
	if lieu != null:
		vise = Voyage.viser_un_lieu(equipe, ancre, lieu, region)
	elif porte != null:
		vise = Voyage.viser_une_porte(equipe, ancre, porte, region)
	elif case_cible != Voyage.SANS_CASE:
		vise = Voyage.viser_une_case(equipe, ancre, case_cible, region)
	if not vise:
		return
	# ⭐⭐⭐ LA ROUTE PART DU POINT EXACT DU PION (voir Voyage._viser) : ni saut de case, ni temps volé. Si l'on
	# était en halte, changer de destination repart aussitôt — `Voyage._viser` a levé la halte.
	_voyage_destination = lieu
	_voyage_porte = porte
	_voyage_case = case_cible if lieu == null and porte == null else Voyage.SANS_CASE
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	# La ligne va au journal, mais le journal ne s'affiche qu'à la clôture du créneau (voir _boucler_le_creneau) : un
	# clic ne doit pas réécrire le panneau de récit.
	_voyage_lignes.append(Traduction.texte("CARTE_REVISER_LA_ROUTE_SI_L_ON_MARCHE_TEXT") % [
		_nom_de_la_destination(), Voyage.get_texte_duree(_voyage_heures_restantes)
	])


## `surprise_possible` et `fuite_possible` viennent de l'ENDROIT qui a déclenché la rencontre (le lieu, son
## événement, l'événement de route, l'étage de donjon) : la fiche de rencontre ne porte ni l'un ni l'autre
## (voir FicheRencontre), ce qui permet de partager la même table avec des réglages de combat différents. À
## `false`, le combat ne surprend personne / la fuite est interdite, quel que soit le tirage.
##
## RENCONTRE ALÉATOIRE DE LA ROUTE : le trésor de la fiche tirée s'ajoute aux dépouilles des monstres (l'or
## toujours, les objets selon sa chance — voir `ButinDuCombat.d_une_rencontre`).
func _lire_les_statuts_du_combat(compte_rendu: Dictionary) -> Array[String]:
	var statuts: Array[String] = []
	for id_etat in compte_rendu.get("statuts_du_combat", []):
		statuts.append(str(id_etat))
	if statuts.is_empty():
		var unique := str(compte_rendu.get("statut_du_combat", ""))
		if not unique.is_empty():
			statuts.append(unique)
	return statuts


func _lancer_combat(table: FicheRencontre, surprise_possible: bool = true, fuite_possible: bool = true) -> void:
	var rencontre := table.tirer_rencontre()
	if rencontre.is_empty():
		# Un combat qui n'a pas lieu abandonne l'état qui l'accompagnait, sinon le groupe garderait une blessure
		# pour une bagarre qui n'a jamais commencé. Le lieu n'est pas consommé non plus : sans adversaire, rien
		# n'a été vécu.
		_statuts_du_combat.clear()
		GameState.sauvegarder_partie()
		return
	# Rien n'est consommé ici : un lieu qui proposait ce combat attend son résultat — c'est au retour sur la
	# carte, si l'on a gagné, qu'il sera consommé et son butin versé (voir _livrer_le_butin_attendu).
	# L'état d'une embuscade se pose ici, à l'entrée en combat : il est posé à l'instant où la bagarre part, et
	# à personne d'autre — sur la route, le groupe reste intact, et sa fiche comme le tableau des membres ne
	# montrent aucun état.
	if not _statuts_du_combat.is_empty() and GameState.equipe_active != null:
		var statuts_a_poser := _statuts_du_combat.duplicate()
		_statuts_du_combat.clear()
		for membre in GameState.equipe_active.membres:
			if membre != null and membre.est_vivant():
				for id_etat in statuts_a_poser:
					# Les états d'une embuscade sont subis, donc ils se résistent : `true` en dernier argument
					# (voir FicheEntite.appliquer_statut) — une amulette qui protège des états vaut aussi contre eux.
					membre.appliquer_statut(str(id_etat), -1, "", null, false, 0, true)
	# Les fonds de combat : d'abord ceux du TERRAIN peint sous l'équipe pour le moment du jour (jour ou nuit,
	# voir _fonds_de_combat_de_la_case), sinon les fonds génériques de la RÉGION (FicheRegion.backgrounds_combat),
	# comme un étage de donjon a les siens. La capture de l'écran ne sert que de repli : sur une embuscade en
	# pleine carte, elle ne donne aucun fond.
	var fonds_de_combat := _fonds_de_combat_de_la_case()
	GameState.fonds_combat_niveau = []
	if not fonds_de_combat.is_empty():
		GameState.fonds_combat_niveau.assign(fonds_de_combat)
	else:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image != null:
			GameState.fond_combat_texture = ImageTexture.create_from_image(image)
	GameState.sauvegarder_partie()
	GameState.lancer_combat(rencontre, GameConstants.WORLDMAP, ButinDuCombat.d_une_rencontre(table), surprise_possible, fuite_possible)


## Les décors de combat de la CASE où l'équipe se tient sur la carte : les fonds hexcrawl du TERRAIN qui la peint
## (jour ou nuit selon l'heure — voir FicheTypeDeTerrain.get_fonds_combat_hexcrawl), sinon les fonds génériques de
## la RÉGION (`backgrounds_combat`). Liste VIDE = l'appelant se rabat sur la capture de l'écran.
func _fonds_de_combat_de_la_case() -> Array[Texture2D]:
	var fonds: Array[Texture2D] = []
	if region == null:
		return fonds
	var biome := region.get_biome(_case_de_l_equipe())
	if biome != null:
		var la_nuit := GameState.temps != null and GameState.temps.est_nuit()
		fonds.assign(biome.get_fonds_combat_hexcrawl(la_nuit))
	if fonds.is_empty() and not region.backgrounds_combat.is_empty():
		fonds.assign(region.backgrounds_combat)
	return fonds


## Le voyage d'une TRAITE, hors temps réel : tout le trajet est consommé d'un coup, créneau par créneau
## (horloge, fatigue, effets, événements de route), jusqu'à l'arrivée ou au premier combat. C'est le contrat des
## appels directs (hub, essais) ; l'écran, lui, fait marcher le pion en continu, image par image (voir
## `_avancer_le_deplacement`).
func voyager_vers(destination: FicheSite) -> Dictionary:
	var depart := GameState.site_actuel
	if depart == null or destination == null or depart == destination:
		return {}
	if region == null or not Voyage.est_joignable(region, depart.case_carte, destination.case_carte):
		return {}
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return {}

	var lignes: Array[String] = []
	var or_gagne := 0
	var combat: FicheRencontre = null
	# L'embuscade et la fuite du combat qui va partir, lues sur le créneau qui l'a déclenché (voir _clore_le_creneau).
	var surprise_possible := true
	var fuite_possible := true
	_commencer_le_voyage(destination)
	_reinitialiser_le_creneau()
	lignes.append_array(_voyage_lignes)
	var tours := 0
	while combat == null and _voyage_heures_restantes > 0.0 and tours < 1000:
		tours += 1
		var heures := minf(_duree_du_creneau - _heures_du_creneau, _voyage_heures_restantes)
		_avancer_le_trajet_de(heures)
		_appliquer_du_temps_de_route(heures)
		var creneau := _clore_le_creneau(true)
		lignes.append_array(creneau["logs"])
		or_gagne += int(creneau["or"])
		combat = creneau["combat"]
		surprise_possible = bool(creneau.get("surprise_possible", true))
		fuite_possible = bool(creneau.get("fuite_possible", true))

	if combat == null:
		_arriver_a_destination(lignes)
	_afficher_journal(lignes)
	if combat != null:
		_lancer_combat(combat, surprise_possible, fuite_possible)
		return {"logs": lignes, "or": or_gagne, "combat": combat}
	_fin_du_voyage()
	GameState.sauvegarder_partie()
	site_selectionne = null
	_rafraichir()
	return {"logs": lignes, "or": or_gagne, "combat": null}


## Reprendre une route interrompue : l'équipe que l'on joue porte le chemin (PartyData), l'écran ne fait que
## le relire. Trois cas mènent ici : un combat de route, une nuit de camp, ou une partie fermée entre deux
## étapes.
##
## Une destination qui n'existe plus ne laisse pas l'équipe en chemin pour toujours : on efface le trajet.
func _reprendre_le_trajet_en_cours() -> void:
	var equipe := GameState.equipe_active
	if equipe == null or not equipe.est_en_chemin():
		return
	# La marche reprend d'elle-même à l'image suivante (voir _avancer_le_deplacement) : le créneau repart à zéro.
	# ⚠️ SAUF EN HALTE : une équipe garée en halte reste arrêtée, au même point exact, et c'est le bouton
	# « Reprendre la marche » (ou un clic) qui la relance — le journal dit qu'elle est en halte.
	_reinitialiser_le_creneau()
	var texte_route := (
		"CARTE_REPRENDRE_LE_TRAJET_EN_COURS_TEXT_HALTE" if equipe.est_en_halte()
		else "CARTE_REPRENDRE_LE_TRAJET_EN_COURS_TEXT_ROUTE_VERS"
	)
	# Un trajet vers une porte se reprend comme un autre : la porte est citée par son identifiant sur l'équipe
	# (`voyage_porte_id`) ; si la fiche a changé entre deux parties, on lâche le trajet.
	if not equipe.voyage_porte_id.is_empty():
		var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
		if porte == null:
			Voyage.terminer(equipe)
			return
		_voyage_porte = porte
		_voyage_destination = null
		_voyage_case = Voyage.SANS_CASE
		_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
		_voyage_lignes = [Traduction.texte(
			"CARTE_REPRENDRE_LE_TRAJET_EN_COURS_TEXT_EMPTY" if not equipe.est_en_halte() else texte_route
		) % [
			porte.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		return
	# Un trajet vers un HEXAGONE NU (ni lieu ni porte) se reprend comme les autres : la case est écrite sur
	# l'équipe (`voyage_case_cible`), l'écran n'a qu'à la relire.
	if equipe.voyage_arrivee.is_empty() and equipe.voyage_case_cible != Voyage.SANS_CASE:
		_voyage_destination = null
		_voyage_porte = null
		_voyage_case = equipe.voyage_case_cible
		_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
		_voyage_lignes = [Traduction.texte(texte_route) % [
			_nom_de_case(equipe.voyage_case_cible), Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		return
	var destination := DefinitionsSites.get_site(equipe.voyage_arrivee)
	if destination == null:
		Voyage.terminer(equipe)
		return
	_voyage_destination = destination
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	_voyage_lignes = [Traduction.texte(texte_route) % [
		destination.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
	]]


## La première étape, depuis le bouton « Voyager » : on note où l'on va et le temps qu'il reste.
func commencer_le_voyage(destination: FicheSite) -> void:
	if destination == null or GameState.equipe_active == null:
		return
	var depart := GameState.site_actuel
	# Depuis une porte, on rejoint n'importe quel lieu de la région (voir LiaisonRegion) : le trajet part du
	# point où l'équipe se tient, et sa distance se mesure depuis ce point — pas depuis un lieu quitté.
	var porte := GameState.get_porte_equipe(GameState.equipe_active)
	if porte != null and depart == null:
		var blocage_porte := _blocage_de_charge()
		if not blocage_porte.is_empty():
			_afficher_journal([blocage_porte])
			return
		if not Voyage.commencer_depuis_un_point(
			GameState.equipe_active, region, porte.case_depart, destination
		):
			return
		_voyage_destination = destination
		_voyage_porte = null
		_voyage_case = Voyage.SANS_CASE
		_voyage_heures_restantes = Voyage.get_heures_restantes(GameState.equipe_active, region)
		_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_DEPUIS") % [
			porte.nom, destination.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		site_selectionne = null
		_demarrer_le_deplacement()
		return
	# Depuis un HEXAGONE NU (voir PartyData.case_position) : la marche part de cette case, sans lieu de départ.
	if depart == null and (
		not GameState.equipe_active.est_en_chemin()
		and GameState.equipe_active.case_position != Voyage.SANS_CASE
	):
		var blocage_case := _blocage_de_charge()
		if not blocage_case.is_empty():
			_afficher_journal([blocage_case])
			return
		if not Voyage.commencer_depuis_un_point(
			GameState.equipe_active, region, GameState.equipe_active.case_position, destination
		):
			return
		_voyage_destination = destination
		_voyage_porte = null
		_voyage_case = Voyage.SANS_CASE
		_voyage_heures_restantes = Voyage.get_heures_restantes(GameState.equipe_active, region)
		_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_VERS") % [
			destination.nom, GameState.temps.get_heure_texte(), Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		site_selectionne = null
		_demarrer_le_deplacement()
		return
	if depart == null or depart == destination:
		return
	if region == null or not Voyage.est_joignable(region, depart.case_carte, destination.case_carte):
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	_commencer_le_voyage(destination)
	_demarrer_le_deplacement()


## Marcher jusqu'à une porte : le même voyage que vers un lieu (mêmes étapes, même fatigue, mêmes événements
## de route), seul le bout change de nature. Il se lit sur l'équipe (`voyage_porte_id`), jamais sur l'écran,
## ce qui permet de reprendre la route après un combat, un camp ou une partie fermée.
func commencer_le_voyage_vers_la_porte(liaison: LiaisonRegion) -> void:
	if liaison == null or GameState.equipe_active == null:
		return
	# On ne marche pas vers la porte sur laquelle on se tient déjà : la marche partirait de l'ancre de l'équipe
	# — la porte elle-même —, sa distance vaudrait zéro et la route s'achèverait dans la foulée.
	# Ici le geste n'est pas de marcher mais de franchir, et cela se demande.
	if not GameState.equipe_active.porte_id.is_empty() and liaison.id == GameState.equipe_active.porte_id:
		_demander_le_passage()
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	# On part de LÀ OÙ L'ON EST : le lieu où l'on se tient, ou la porte sur laquelle on est déjà posé.
	var depuis := _ancre_de_l_equipe(GameState.equipe_active)
	# Le moteur refuse une route de zéro pas (voir Voyage.commencer_vers_porte) : si l'on est déjà sur la
	# porte, le geste juste est de la franchir. L'écran ne modifie rien avant de savoir que le trajet a
	# commencé, sinon il garderait un drapeau pour une route qui n'existe pas.
	if not Voyage.commencer_vers_porte(GameState.equipe_active, region, depuis, liaison):
		_demander_le_passage()
		return
	_voyage_porte = liaison
	_voyage_destination = null
	_voyage_case = Voyage.SANS_CASE
	_voyage_heures_restantes = Voyage.get_heures_restantes(GameState.equipe_active, region)
	_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_VERS_LA_PORTE_TEXT") % [
		liaison.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
	]]
	porte_selectionnee = null
	_demarrer_le_deplacement()


## Marcher jusqu'à un HEXAGONE de la carte — le geste du clic sur la carte quand la case ne porte ni lieu ni
## porte (voir `_aller_a_la_case`). Même trajet que vers un lieu : même première étape, mêmes événements de
## route, même fatigue, même bouton pour la suite. La case visée s'inscrit sur l'équipe
## (`PartyData.voyage_case_cible`), ce qui permet de reprendre la route après un combat, un camp ou une
## partie fermée.
func commencer_le_voyage_vers_case(case_cible: Vector2i) -> void:
	if region == null or not region.est_bornee() or not region.est_dans_la_grille(case_cible):
		return
	var equipe := GameState.equipe_active
	if equipe == null:
		return
	var depuis := _case_de_l_equipe()
	if depuis == case_cible or depuis == Voyage.SANS_CASE:
		return
	if not Voyage.est_joignable(region, depuis, case_cible):
		_afficher_journal([Traduction.texte("CARTE_COMMANDES_TEXT_AUCUNE_ROUTE_CASE") % _nom_de_case(case_cible)])
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	if not Voyage.commencer_vers_case(equipe, region, depuis, case_cible):
		return
	_voyage_case = case_cible
	_voyage_destination = null
	_voyage_porte = null
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_CASE") % [
		_nom_de_case(case_cible), GameState.temps.get_heure_texte(), Voyage.get_texte_duree(_voyage_heures_restantes)
	]]
	site_selectionne = null
	porte_selectionnee = null
	_demarrer_le_deplacement()


## ==============================================================================
## LE DÉPLACEMENT FLUIDE
## ==============================================================================

## Remet le créneau d'événements et le temps en attente à zéro : au départ d'un trajet, à une reprise, à la
## fin du trajet.
func _reinitialiser_le_creneau() -> void:
	_heures_du_creneau = 0.0
	_duree_du_creneau = _duree_du_creneau_actuelle()
	_heures_en_attente = 0.0
	_lignes_du_creneau.clear()
	_heures_de_nuit_du_creneau = 0.0
	_aubes_du_creneau = 0
	_avertissement_du_creneau = false


## La durée du créneau qui COMMENCE, en heures de marche : la cadence de la région pour le moment du jour qu'il
## est (jour ou nuit — voir FicheRegion.get_heures_par_creneau). Sans région (carte sans monde, essais d'écran),
## le défaut du jeu s'applique.
func _duree_du_creneau_actuelle() -> float:
	if region == null:
		return GameConstants.HEURES_PAR_CRENEAU
	return region.get_heures_par_creneau(GameState.temps != null and GameState.temps.est_nuit())


## Le DÉPART EFFECTIF d'un trajet que l'écran vient d'inscrire sur l'équipe : remet le créneau à zéro, montre la
## ligne de départ au journal, et pose tout de suite la question des effets en tours s'il y a lieu (voir
## _verifier_l_avertissement_du_creneau). C'est ensuite `_process` qui fait glisser le pion, image par image.
func _demarrer_le_deplacement() -> void:
	if not _en_route():
		return
	_reinitialiser_le_creneau()
	_afficher_journal(_voyage_lignes)
	if _voyage_heures_restantes <= 0.0:
		_arriver_au_bout_du_trajet()
		return
	_verifier_l_avertissement_du_creneau()
	_rafraichir()


## Fait avancer le déplacement de `secondes` secondes RÉELLES — c'est ce que fait `_process` à chaque image, et
## c'est aussi le geste des essais (aucun essai n'attend vraiment trois secondes par heure de marche).
func avancer_le_deplacement(secondes: float) -> void:
	_avancer_le_deplacement(secondes)


## LE DÉPLACEMENT FLUIDE DE L'ÉQUIPE (demande de l'auteur, 8 janvier 2027 : « fluidifier le déplacement (dans le
## style du plateau tactique, on clique, l'icône se déplace progressivement », « le déplacement du pion ralentit
## sur un hex plus difficile à traverser, commence par 3 s/heure »).
##
## Chaque image, le temps réel écoulé depuis la dernière est converti en heures de jeu à la cadence de
## `GameConstants.SECONDES_PAR_HEURE_DE_MARCHE` (3 s réelles par heure) : le trajet avance d'autant, donc le pion
## glisse le long de son chemin hexagonal à la vitesse du terrain (une case à 2 h se traverse en 6 s, un marais à
## 6 h en 18 s). L'horloge de la partie et tout ce qu'elle entraîne (fatigue, effets en tours, nuit, aubes)
## suivent en même temps, par pas de PAS_DE_TEMPS_DE_ROUTE ; les événements de route se tirent à la clôture de
## chaque créneau (la cadence de la région, voir _duree_du_creneau_actuelle), et l'équipe arrive d'elle-même au
## bout du trajet.
##
## Le temps s'arrête (sans effacer le trajet) pendant tout ce qui demande une réponse : un combat proposé, le camp,
## une fiche, la question du passage ou l'avertissement de la route (voir _deplacement_est_en_pause). Un clic droit
## ou le bouton « S'arrêter ici » interrompt définitivement le trajet là où le pion est arrivé
## (voir arreter_le_deplacement).
func _avancer_le_deplacement(delta_secondes: float) -> void:
	# Une HALTE arrête tout : le pion reste à sa position exacte et l'horloge ne coule plus (voir
	# arreter_le_deplacement / reprendre_la_marche).
	if not _en_route() or _en_halte() or delta_secondes <= 0.0 or _deplacement_est_en_pause():
		return
	if _verifier_l_avertissement_du_creneau():
		return
	if _voyage_heures_restantes <= 0.0:
		_arriver_au_bout_du_trajet()
		return
	var heures := delta_secondes / maxf(0.001, GameConstants.SECONDES_PAR_HEURE_DE_MARCHE)
	heures = minf(heures, _voyage_heures_restantes)
	_avancer_le_trajet_de(heures)
	_consommer_du_temps_de_marche(heures)
	if _heures_du_creneau >= _duree_du_creneau - 0.0001:
		_boucler_le_creneau()
	if _voyage_heures_restantes <= 0.0001:
		# L'ARRIVÉE : le temps restant en attente est versé, le créneau entamé est bouclé (la dernière portion
		# d'un trajet juge quand même ses événements), puis l'équipe est posée.
		_verser_le_temps_en_attente()
		if _heures_du_creneau > 0.0001 or not _lignes_du_creneau.is_empty():
			_boucler_le_creneau()
		_arriver_au_bout_du_trajet()
		return
	_rafraichir_le_deplacement()


## Ce qui bouge à chaque image de la marche : l'horloge du panneau, le temps de marche restant, et le pion.
func _rafraichir_le_deplacement() -> void:
	if label_temps != null and GameState.temps != null:
		label_temps.text = GameState.temps.get_texte()
	if label_trajet != null and _en_route():
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_ENCORE_MARCHE_FLUIDE") % Voyage.get_texte_duree(_voyage_heures_restantes)
	_placer_le_pion()


## La marche attend-elle une réponse ou un écran ? Un combat proposé qui attend d'être déclenché, le camp, la
## fiche d'un personnage, la question du passage ou d'un point d'intérêt, l'avertissement de la route : le pion
## s'arrête pendant ce temps-là, et repart quand la fenêtre se referme.
func _deplacement_est_en_pause() -> bool:
	if _combat_en_attente != null:
		return true
	if menu_camp != null and menu_camp.visible:
		return true
	if popup_fiche != null and popup_fiche.visible:
		return true
	for fenetre in [dialogue_avertissement, dialogue_passage, dialogue_point, dialogue_epreuve, menu_entrees]:
		if fenetre != null and fenetre is Window and (fenetre as Window).visible:
			return true
	return false


## L'AVERTISSEMENT DE LA ROUTE : une fois par créneau, avant d'entamer les heures suivantes, si des effets
## NÉFASTES comptés en tours vont s'achever pendant ces heures et frapper leurs porteurs, la question s'ouvre et
## la marche attend la réponse (un créneau vaut 60 × heures / MINUTES_PAR_ROUND tours, soit 240 pour quatre
## heures). Rend VRAI quand la question attend : la marche ne fait pas un pas de plus pour cette image.
func _verifier_l_avertissement_du_creneau() -> bool:
	if _avertissement_du_creneau or dialogue_avertissement == null or _combat_en_attente != null:
		return false
	if _voyage_heures_restantes <= 0.0:
		return false
	# La fenêtre annoncée est ce qui reste du créneau en cours (sa durée vient de la région, voir
	# _duree_du_creneau_actuelle) : c'est exactement ce que le prochain tirage couvrira.
	var duree := _duree_du_creneau if _duree_du_creneau > 0.0 else _duree_du_creneau_actuelle()
	var heures := minf(duree, _voyage_heures_restantes)
	var avertissements := GameState.get_avertissement_des_effets_en_tours(heures)
	if avertissements.is_empty():
		_avertissement_du_creneau = true
		return false
	dialogue_avertissement.dialog_text = "\n".join(PackedStringArray(avertissements))
	dialogue_avertissement.popup_centered()
	return true


## Le joueur accepte le créneau annoncé : la marche reprend à l'image suivante (voir _process).
func _on_avertissement_de_route_confirme() -> void:
	_avertissement_du_creneau = true


## Le joueur renonce au créneau annoncé : la marche s'arrête là où le pion est arrivé (même geste que le clic
## droit), et il pourra camper ou repartir ailleurs.
func _on_avertissement_de_route_annule() -> void:
	arreter_le_deplacement()


## Avance le TRAJET lui-même de `heures` heures de jeu : le parcouru de l'équipe (le pion en dépend), ou le
## décompte de l'écran quand il n'y a pas d'équipe active (carte consultée sans équipe, essais d'écran).
func _avancer_le_trajet_de(heures: float) -> void:
	if heures <= 0.0:
		return
	if GameState.equipe_active != null:
		_voyage_heures_restantes = Voyage.avancer(GameState.equipe_active, heures, region)
	else:
		_voyage_heures_restantes = maxf(0.0, _voyage_heures_restantes - heures)
	_heures_du_creneau += heures


## Le temps de jeu écoulé pendant la marche : la fraction `heures` s'ajoute à ce qui attend, et chaque pas complet
## de PAS_DE_TEMPS_DE_ROUTE fait avancer l'horloge (voir _appliquer_du_temps_de_route). Les tours sont comptés
## par pas de 15 minutes (15 tours pile) pour ne jamais arrondir un effet en tours au hasard des images.
func _consommer_du_temps_de_marche(heures: float) -> void:
	_heures_en_attente += heures
	while _heures_en_attente >= PAS_DE_TEMPS_DE_ROUTE:
		_heures_en_attente -= PAS_DE_TEMPS_DE_ROUTE
		_appliquer_du_temps_de_route(PAS_DE_TEMPS_DE_ROUTE)


## Verse le reste de temps en attente (moins d'un pas) : à l'arrivée et à l'arrêt, pour que l'horloge soit
## toujours exactement à l'heure du trajet parcouru.
func _verser_le_temps_en_attente() -> void:
	if _heures_en_attente > 0.0001:
		var reste := _heures_en_attente
		_heures_en_attente = 0.0
		_appliquer_du_temps_de_route(reste)
	_heures_en_attente = 0.0


## Un pas d'horloge de route : l'horloge et la fatigue avancent de `pas` heures, les effets en tours écoulent
## `FicheEntite.tours_de_duree(pas)` tours, et leurs lignes (tics, dissipations, aubes, palier de fatigue) et la
## nuit comptée s'ajoutent au créneau en cours. Les événements, eux, attendent la clôture du créneau.
func _appliquer_du_temps_de_route(pas: float) -> void:
	if pas <= 0.0:
		return
	var heures_de_nuit := Voyage.get_heures_de_nuit(pas, GameState.temps)
	var fatigue_avant := GameState.get_nom_fatigue_equipe()
	var aubes := GameState.avancer_le_temps(pas, Fatigue.PAR_HEURE_ROUTE, FicheEntite.tours_de_duree(pas))
	for ligne_du_temps in GameState.journal_du_temps:
		if not str(ligne_du_temps).strip_edges().is_empty():
			_lignes_du_creneau.append(str(ligne_du_temps))
	_heures_de_nuit_du_creneau += heures_de_nuit
	_aubes_du_creneau += aubes
	if GameState.get_nom_fatigue_equipe() != fatigue_avant:
		var palier := GameState.get_palier_fatigue_equipe()
		_lignes_du_creneau.append(
			Traduction.texte("PARTIE_REGION_TEXT_FATIGUE") % [palier.nom, palier.description]
		)


## ⭐⭐⭐ LE CLIC DROIT (et le bouton « S'arrêter ici ») : SUSPEND LA MARCHE SUR PLACE (demande de l'auteur,
## 8 janvier 2027 : « quand on arrête la marche ce n'est pas possible de garder la position exacte ? Car le
## pion se "décale" sur un hex si on l'arrête entre deux zones ... il ne doit pas diminuer à cause d'un saut
## soudain lors d'un arrêt »).
##
## Le trajet et sa progression restent inscrits sur l'équipe (`PartyData.halte`) : le pion reste À LA POSITION
## EXACTE où il se trouve — entre deux cases s'il y est —, l'horloge s'arrête (le temps en attente est versé,
## la fatigue et les effets sont comptés), et le créneau d'événements en cours est CONSERVÉ : il continuera de
## se remplir à la reprise, jusqu'au bout de sa durée (`_duree_du_creneau`). Reprendre la marche repart de ce point précis
## (`reprendre_la_marche`) ; cliquer ailleurs réécrit la route depuis ce point (`Voyage._viser`). Dans les deux
## cas, le temps de marche total d'un trajet A→B est exactement le même, arrêts ou non.
func arreter_le_deplacement() -> void:
	if not _en_route() or _en_halte():
		return
	var equipe := GameState.equipe_active
	_verser_le_temps_en_attente()
	var lignes: Array[String] = _voyage_lignes.duplicate()
	lignes.append(Traduction.texte("CARTE_ARRETER_LE_DEPLACEMENT_TEXT") % GameState.temps.get_texte())
	if equipe != null:
		equipe.halte = true
		# La case d'ancrage est le dernier centre atteint (le pion, lui, reste dessiné à sa position exacte sur la
		# route conservée) : c'est elle qui dit où l'on se tient sur la carte (voir PartyData.case_position).
		equipe.case_position = Voyage.get_case_du_trajet(equipe, region, _ancre_de_l_equipe(equipe))
		equipe.sur_la_carte = true
		lignes.append(Traduction.texte("CARTE_ARRETER_LE_DEPLACEMENT_TEXT_HALTE") % [
			Voyage.get_texte_duree(_voyage_heures_restantes), _nom_de_la_destination()
		])
		_voyage_lignes = lignes
	else:
		# Sans équipe active (carte consultée sans équipe, essais d'écran), il n'y a nulle part où garder la
		# halte : le trajet de l'écran s'achève comme avant.
		_fin_du_voyage()
	_afficher_journal(lignes)
	GameState.sauvegarder_partie()
	site_selectionne = null
	_rafraichir()


## ⭐⭐ REPRENDRE LA MARCHE APRÈS UNE HALTE : la route conservée sur l'équipe (`PartyData.halte`) repart du point
## EXACT où le pion s'est arrêté — rien n'est recalculé, rien n'est perdu ni gagné : le temps restant est celui
## qui restait. C'est le geste du bouton « Reprendre la marche », de la touche ENTRER, ou d'un clic sur la
## destination que l'on visait déjà.
func reprendre_la_marche() -> void:
	if not _en_route() or not _en_halte():
		return
	var equipe := GameState.equipe_active
	if equipe == null:
		return
	equipe.halte = false
	# Le créneau d'événements interrompu par la halte reprend où il en était (voir arreter_le_deplacement) :
	# aucune remise à zéro, sinon s'arrêter souvent repousserait indéfiniment les rencontres.
	_afficher_journal(_voyage_lignes)
	GameState.sauvegarder_partie()
	_rafraichir()


func _commencer_le_voyage(destination: FicheSite) -> void:
	# Le trajet s'inscrit sur l'équipe (PartyData), pas sur l'écran, ce qui permet de le reprendre (voir
	# _reprendre_le_trajet_en_cours). Le coût du chemin hexagonal, en heures, EST la durée du trajet
	# (Voyage.commencer → Voyage.cout_du_chemin).
	var equipe := GameState.equipe_active
	var depart := GameState.site_actuel
	if equipe != null:
		Voyage.commencer(equipe, region, depart, destination)
	_voyage_destination = destination
	_voyage_porte = null
	_voyage_case = Voyage.SANS_CASE
	# Sans équipe active (carte consultée sans équipe, essais d'écran), il n'y a personne à inscrire : le
	# décompte d'heures de l'écran suffit au trajet, et la durée est celle du chemin calculée par le moteur.
	_voyage_heures_restantes = (
		Voyage.get_heures_restantes(equipe, region)
		if equipe != null
		else Voyage.duree_heures(
			region,
			depart.case_carte if depart != null else Voyage.SANS_CASE,
			destination.case_carte
		)
	)
	_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_VERS") % [
		destination.nom, GameState.temps.get_heure_texte(), Voyage.get_texte_duree(_voyage_heures_restantes)
	]]


func _fin_du_voyage() -> void:
	_voyage_destination = null
	# Le trajet vers une porte compte aussi : sans ce nettoyage, le drapeau restait levé après l'arrivée et
	# l'écran croyait encore une route en cours — panneau sur « En route vers la porte… », bouton sur
	# « S'arrêter ici », et cliquer un lieu ne changeait plus rien.
	_voyage_porte = null
	_voyage_case = Voyage.SANS_CASE
	_voyage_heures_restantes = 0.0
	_voyage_lignes = []
	_reinitialiser_le_creneau()
	# Et les états d'une embuscade ne survivent pas au trajet qu'ils accompagnaient.
	_statuts_du_combat.clear()


## Qui ramasse un objet trouvé en chemin : la règle vit dans le moteur (`GameState.distribuer_objet_trouve`),
## pas ici — la traversée d'une porte fait trouver des objets elle aussi. L'écran ne fait qu'écrire la ligne
## que le moteur lui rend.
func _ranger_un_objet_trouve(objet: FicheItem, membres: Array[FicheEntite], logs: Array[String]) -> void:
	var ligne := GameState.distribuer_objet_trouve(objet, membres)
	if not ligne.is_empty():
		logs.append(ligne)


## LA CLÔTURE D'UN CRÉNEAU de route (la durée de la région : FicheRegion.get_heures_par_creneau, ou ce qu'il en
## reste à l'arrivée) :
## les événements de la route sont tirés à la case où marche l'équipe, avec la table et la chance de sa zone
## peinte, et le bloc raconte la marche au journal. L'horloge, la fatigue et les effets, eux, ont déjà avancé
## pendant la marche (voir _appliquer_du_temps_de_route) : leur récit attend ici, dans `_lignes_du_creneau`.
##
## `juger_les_evenements` à faux : le temps écoulé est dû et raconté, mais on ne tire rien (la halte, elle,
## n'appelle même pas cette clôture : elle conserve le créneau en cours — voir arreter_le_deplacement).
## Rend `{ "logs", "or", "combat", "surprise_possible", "fuite_possible" }`.
func _clore_le_creneau(juger_les_evenements: bool = true) -> Dictionary:
	var logs: Array[String] = []
	var resultat := {"logs": logs, "or": 0, "combat": null, "surprise_possible": true, "fuite_possible": true}
	var heures := _heures_du_creneau
	if heures > 0.0:
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_MARCHE") % [
			Voyage.get_texte_duree(heures),
			"" if _voyage_heures_restantes <= 0.0 else Traduction.texte("CARTE_ETAPE_TEXT_ENCORE") % Voyage.get_texte_duree(_voyage_heures_restantes)
		])
	logs.append_array(_lignes_du_creneau)
	if _heures_de_nuit_du_creneau > 0.0:
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_HEURES_DE_NUIT") % Voyage.get_texte_duree(_heures_de_nuit_du_creneau))
	if _aubes_du_creneau > 0:
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_AUBES"))
	_lignes_du_creneau.clear()
	_heures_de_nuit_du_creneau = 0.0
	_aubes_du_creneau = 0
	_heures_du_creneau = 0.0
	_avertissement_du_creneau = false
	# Le créneau SUIVANT aura la durée de la région pour le moment où il commence (jour ou nuit).
	_duree_du_creneau = _duree_du_creneau_actuelle()
	if not juger_les_evenements or heures <= 0.0:
		resultat["logs"] = logs
		return resultat

	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres

	# Les événements du créneau, jugés à l'heure qu'il est sur la route : c'est ce qui donne son sens au combat
	# en chemin, et la nuit compte pour de bon.
	var table_rencontree: FicheRencontre = null
	var or_gagne := 0
	# Les événements du créneau : s'il n'en vient aucun, la table des événements automatiques s'en mêle
	# (voir « LA ROUTE CALME » plus bas).
	var evenements_vecus := Voyage.tirer_evenements(heures, region, GameState.temps)
	for evenement in evenements_vecus:
		# La musique COURTE de l'événement majeur (voir `EvenementVoyage.musique`), sinon le générique de repli des
		# événements majeurs : le portier la joue en fondu-remplacement-reprise de la musique de la carte.
		Son.musique_d_evenement_majeur(evenement)
		var compte_rendu := Voyage.appliquer_evenement(evenement, membres)
		for ligne in compte_rendu["logs"]:
			logs.append(ligne)
		or_gagne += _appliquer_un_retour(compte_rendu, membres, logs)
		# La perte d'un objet n'est pas faite ici : c'est le moteur qui choisit la victime — un membre du groupe,
		# un objet de son sac non équipé et qu'on peut lâcher —, le retire et écrit la ligne dans les logs
		# (voir Voyage.appliquer_evenement et Voyage.tirer_objet_a_perdre).
		# Une embuscade a besoin de quelqu'un à attaquer : sans équipe active, on passe
		if compte_rendu["rencontre"] != null and table_rencontree == null and not membres.is_empty():
			table_rencontree = compte_rendu["rencontre"]
			# L'embuscade et la fuite que l'événement autorise (ou pas) partent avec la table : c'est le seul
			# moment où on les connaît, la fiche de rencontre ne les porte pas (voir _lancer_combat).
			resultat["surprise_possible"] = bool(compte_rendu.get("surprise_possible", true))
			resultat["fuite_possible"] = bool(compte_rendu.get("fuite_possible", true))
			# La blessure de l'embuscade attend le combat (voir Voyage.appliquer_evenement) : le groupe ne porte
			# donc aucun état sur la route, c'est _lancer_combat qui le posera.
			_statuts_du_combat.assign(_lire_les_statuts_du_combat(compte_rendu))

	if evenements_vecus.is_empty():
		# La route calme : il ne s'est rien passé sur ce créneau, alors la table des événements automatiques
		# s'en mêle — une cueillette, une chasse, une récolte… Un seul jet pour le créneau, le meilleur du groupe
		# s'y colle, et un échec ne dit rien : la ligne « La route est calme. » plus bas est alors tout ce que
		# le joueur lit (voir Voyage.tirer_evenement_de_route_calme).
		var calme := Voyage.tirer_evenement_de_route_calme(
			membres, GameState.get_regles(), EvenementsVoyage.get_mineurs()
		)
		# L'événement tiré (s'il y en a un) a pu déclarer sa musique courte, sinon le générique des événements
		# mineurs : on le retrouve par son identifiant (voir `Son.musique_d_evenement_mineur`).
		# ⚠️ SEULEMENT S'IL A RÉUSSI : un événement mineur tire son identifiant AVANT le jet, et un jet raté
		# (ou personne pour tenter) laisse la route calme — « La route est calme. » — sans événement vécu. Sans
		# cette condition, le son d'un événement mineur jouait à chaque étape silencieuse (constaté par l'auteur
		# le 30 déc. 2026 : « le son Event-minor se joue toujours même quand il n'y a aucun évènement mineur »).
		var evenement_calme := EvenementsVoyage.get_par_id(str(calme.get("id", "")))
		if evenement_calme != null and bool(calme.get("reussi", false)):
			Son.musique_d_evenement_mineur(evenement_calme)
		for ligne in calme["logs"]:
			logs.append(ligne)
		or_gagne += _appliquer_un_retour(calme, membres, logs)

	if or_gagne != 0:
		GameState.gold = maxi(0, GameState.gold + or_gagne)
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_BOURSE_PO") % GameState.gold)
	if table_rencontree == null:
		# « Rien ne se passe » est une réponse en soi : chaque créneau doit pouvoir se lire.
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_ROUTE_CALME"))
	else:
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_SINON"))

	resultat["logs"] = logs
	resultat["or"] = or_gagne
	resultat["combat"] = table_rencontree
	return resultat


## Un créneau bouclé pendant la marche : ses lignes rejoignent le journal du voyage, et un combat éventuel met la
## marche en pause — le pion s'arrête là, et le combat attend d'être déclenché (voir _proposer_le_combat).
func _boucler_le_creneau(juger_les_evenements: bool = true) -> void:
	var resultat := _clore_le_creneau(juger_les_evenements)
	_voyage_lignes.append_array(resultat["logs"])
	_afficher_journal(_voyage_lignes)
	if resultat["combat"] != null:
		_proposer_le_combat(
			resultat["combat"],
			bool(resultat.get("surprise_possible", true)),
			bool(resultat.get("fuite_possible", true))
		)


## L'ARRIVÉE au bout du trajet : l'équipe est posée au lieu, sur la porte ou sur la case visée, le journal raconte
## l'arrivée, et la route s'efface. Un combat proposé pendant la dernière portion reste proposé par-dessus.
func _arriver_au_bout_du_trajet() -> void:
	if not _en_route():
		return
	var lignes: Array[String] = _voyage_lignes.duplicate()
	# Deux arrivées, deux règles : sur un lieu (ou une case), l'équipe s'y pose ; sur une porte, elle se tient
	# dessus et l'on demande si l'on franchit.
	if not _arriver_a_la_porte(lignes):
		_arriver_a_destination(lignes)
	_fin_du_voyage()
	_afficher_journal(lignes)
	GameState.sauvegarder_partie()
	if _combat_en_attente != null:
		_rafraichir()
		return
	site_selectionne = null
	_rafraichir()


## L'arrivée sur une porte : l'équipe se tient désormais sur elle (voir PartyData.porte_id), plus à aucun lieu,
## et l'on demande si l'on franchit. C'est le pendant de `_arriver_a_destination` pour un trajet vers un lieu.
##
## Rend FAUX quand ce trajet ne menait pas à une porte : l'appelant fait alors l'arrivée ordinaire.
func _arriver_a_la_porte(lignes: Array[String]) -> bool:
	var equipe := GameState.equipe_active
	if equipe == null or equipe.voyage_porte_id.is_empty():
		return false
	var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
	_fin_du_voyage()
	if porte != null:
		_poser_sur_la_porte(porte, lignes)
	return true


## Pose l'équipe sur une PORTE : plus à aucun lieu, `case_position` relevé, et la question du passage s'ouvre.
## `_fin_du_voyage` est déjà passé (voir _arriver_a_la_porte).
func _poser_sur_la_porte(porte: LiaisonRegion, lignes: Array[String]) -> void:
	var equipe := GameState.equipe_active
	if equipe != null:
		equipe.porte_id = porte.id
		# Sur une porte, on quitte l'hexagone nu où l'on pouvait se tenir (voir PartyData.case_position) : une
		# porte est un autre endroit.
		equipe.case_position = Voyage.SANS_CASE
		Voyage.terminer(equipe)
		# Se tenir sur une porte, c'est être sur la carte (voir PartyData.sur_la_carte) : la position de l'équipe
		# n'est plus un lieu mais un point de la région, et une sauvegarde faite ici doit y ramener.
		equipe.sur_la_carte = true
	GameState.site_actuel = null
	lignes.append(Traduction.texte("CARTE_ARRIVER_A_LA_PORTE_TEXT") % [porte.nom, GameState.temps.get_texte()])
	_demander_le_passage()


## L'ARRIVÉE : l'équipe ET l'écran sont à la destination du trajet, et on le dit.
func _arriver_a_destination(logs: Array[String]) -> void:
	var destination := _voyage_destination
	# LA DESTINATION ÉTAIT UNE CASE (l'hexagone cliqué, voir commencer_le_voyage_vers_case) : si un lieu s'y
	# trouve, c'est lui que l'on atteint, comme si on l'avait cliqué.
	if destination == null and _voyage_case != Voyage.SANS_CASE:
		destination = _site_a_la_case(_voyage_case)
	if destination != null:
		_arriver_au_lieu(destination, logs)
		return
	if _voyage_case != Voyage.SANS_CASE:
		_arriver_sur_une_case(_voyage_case, logs)


## L'arrivée à un LIEU : l'équipe s'y pose, la musique du lieu joue, les autres équipes présentes sont nommées.
func _arriver_au_lieu(destination: FicheSite, logs: Array[String]) -> void:
	GameState.site_actuel = destination
	GameState.definir_site_equipe(GameState.equipe_active, destination)
	# Arriver à un lieu, c'est ne plus être sur une porte ni sur un hexagone nu : on relève l'ancre de l'équipe
	# (voir PartyData.porte_id et PartyData.case_position), sinon elle serait dessinée là où elle était avant.
	if GameState.equipe_active != null:
		GameState.equipe_active.porte_id = ""
		GameState.equipe_active.case_position = Voyage.SANS_CASE
		# On est sur la carte, devant ce lieu — pas dedans (voir PartyData.sur_la_carte) : c'est ce qu'une
		# sauvegarde faite ici doit dire, sinon le jeu renvoie l'équipe au hub d'une ville où elle n'est jamais
		# entrée.
		GameState.equipe_active.sur_la_carte = true
	# L'arrivée efface le trajet : c'est la seule chose qui l'efface — un combat, un camp ou une halte le
	# laissent en place, exprès.
	Voyage.terminer(GameState.equipe_active)
	logs.append(Traduction.texte("CARTE_ARRIVER_A_DESTINATION_TEXT_ARRIVEZ") % [destination.nom, GameState.temps.get_texte()])
	# LA MUSIQUE DU SITE À L'ARRIVÉE (voir `Son.musique_de_site_a_l_arrivee`) : pour un site AUTRE QU'UNE VILLE, la
	# musique du lieu (`FicheSite.musique`), sinon le générique `son_site_generique`, joue tout de suite — la
	# musique de zone baisse en fondu puis revient. Une ville garde sa musique d'écran.
	# ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE : sa musique (`musique_reussite`) joue à la récompense,
	# dans `_resoudre_le_point_d_interet`, pas ici.
	Son.musique_de_site_a_l_arrivee(destination)
	# Si une autre équipe est ici, on le dit : sur la carte, l'endroit c'est le lieu — même règle que la
	# taverne et le donjon (GameState.get_equipes_au_meme_endroit).
	for autre in GameState.get_equipes_au_meme_endroit(GameState.equipe_active):
		logs.append(Traduction.texte("CARTE_ARRIVER_A_DESTINATION_TEXT_ICI_AUSSI") % [
			autre.nom_equipe, autre.membres.size()
		])


## Pose l'équipe sur un HEXAGONE NU : ni à un lieu (`site_actuel` reste vide) ni sur une porte (`porte_id`
## relevé) ; `site_id` garde le dernier lieu quitté, et `case_position` dit où elle se tient (voir
## PartyData.case_position et PartyData.est_sur_la_route).
func _arriver_sur_une_case(case_arrivee: Vector2i, logs: Array[String]) -> void:
	var equipe := GameState.equipe_active
	if equipe != null:
		equipe.porte_id = ""
		equipe.case_position = case_arrivee
		equipe.sur_la_carte = true
	GameState.site_actuel = null
	Voyage.terminer(equipe)
	logs.append(Traduction.texte("CARTE_ARRIVER_A_LA_CASE_TEXT") % [
		_nom_de_case(case_arrivee), GameState.temps.get_texte()
	])


## Le blocage par la charge, en clair — ou "" si l'on peut partir. Une seule question, posée deux fois
## (départ d'une traite, départ par étapes) : elle vit donc ici.
func _blocage_de_charge() -> String:
	if GameState.equipe_active == null:
		return ""
	Charge.rafraichir_equipe(GameState.equipe_active.membres)
	for membre in GameState.equipe_active.membres:
		if membre != null and not Charge.peut_se_deplacer(membre):
			return Charge.get_message_blocage(membre)
	return ""


## ==============================================================================
## RACCOURCIS CLAVIER
## ==============================================================================

## Les libellés qui portent une touche se réécrivent depuis `Touches` : changer une touche dans les options
## change aussi ce qui est écrit sur l'écran.
func _ecrire_les_libelles_des_touches() -> void:
	if bouton_camper != null:
		bouton_camper.text = Traduction.texte("CARTE_LIBELLES_DES_TOUCHES_TEXT") % Touches.rappel(Touches.CAMP)
	if label_selection != null:
		label_selection.text = _texte_de_l_invite()


## L'invite du panneau quand aucun lieu n'est sélectionné : elle dit les touches, lues dans `Touches` (les
## chiffres 1 à 6 ouvrent les fiches de l'équipe, ils ne numérotent plus les lieux).
func _texte_de_l_invite() -> String:
	var premiere_fiche := Touches.touche_de(Touches.FICHES[0])
	var derniere_fiche := Touches.touche_de(Touches.FICHES[Touches.FICHES.size() - 1])
	return Traduction.texte(
		"CARTE_TEXTE_DE_L_INVITE_TEXT"
	) % [
		Touches.nom_de_touche(premiere_fiche),
		Touches.nom_de_touche(derniere_fiche),
		Touches.nom_de_touche(Touches.touche_de(Touches.CAMP)),
		Touches.nom_de_touche(Touches.touche_de(Touches.JOURNAL)),
		Touches.nom_de_touche(Touches.touche_de(Touches.FERMER)),
	]


## Dans l'esprit du donjon : 1 à 6 ouvrent la fiche d'un membre de l'équipe, C le camp, E le bouton d'action
## (« Entrer dans … » sur le lieu où l'on se tient, « Franchir la porte » sur une porte, « S'arrêter ici » en
## marche), J le journal des quêtes, Échap revient au hub. Toutes ces touches viennent de `Touches`.
##
## Le CLIC DROIT, où qu'il tombe (et pas seulement sur la carte, voir _on_zone_carte_clic), arrête aussi la
## marche en cours — sauf pendant un combat en attente ou un menu modal, qui ont la main.
func _unhandled_input(evenement: InputEvent) -> void:
	# Un combat en attente ne laisse rien passer : ni les fiches, ni E, ni C, ni J, ni Échap — le pendant
	# clavier de _rafraichir.
	if _combat_en_attente != null:
		return
	# Le clic droit interrompt la marche là où l'équipe est arrivée, même si le clic tombe sur un marqueur ou
	# sur le panneau : le geste ne dépend pas de l'endroit cliqué.
	if evenement is InputEventMouseButton:
		var clic := evenement as InputEventMouseButton
		if clic.pressed and clic.button_index == MOUSE_BUTTON_RIGHT and _en_route():
			arreter_le_deplacement()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	# Le camp est modal : tant qu'il est ouvert, il a la main (comme dans le donjon), et c'est lui qui porte le
	# geste d'équipe (MenuCamp._on_gerer). Échap le referme de son côté (MenuCamp._unhandled_input).
	if menu_camp != null and menu_camp.visible:
		return
	# La fiche d'un personnage est modale elle aussi : Échap la referme (PopupFichePerso), les touches 1 à 6
	# passent d'un membre à l'autre, et le reste ne fait rien derrière elle.
	if popup_fiche != null and popup_fiche.visible:
		if evenement is InputEventKey and evenement.is_pressed() and not evenement.is_echo():
			var rang_ouvert := Touches.fiche_demandee(evenement)
			if rang_ouvert > 0:
				ouvrir_la_fiche_du_membre(rang_ouvert)
		return
	if not evenement is InputEventKey or not evenement.is_pressed() or evenement.is_echo():
		return

	var numero_de_fiche := Touches.fiche_demandee(evenement)
	var reconnue := true
	if numero_de_fiche > 0:
		ouvrir_la_fiche_du_membre(numero_de_fiche)
	elif Touches.est(evenement, Touches.CAMP):
		_on_bouton_camper_presse()
	elif Touches.est(evenement, Touches.JOURNAL):
		_ouvrir_le_journal()
	elif Touches.est(evenement, Touches.ENTRER):
		# La touche suit le bouton d'action, et non `voyager_vers` : elle arrête la marche en cours comme la
		# souris, entre quand on se tient sur le lieu, franchit la porte (voir _on_bouton_action_presse).
		# `voyager_vers` garde son contrat — le trajet d'une traite — pour les appels directs. Un bouton grisé
		# (« Aucune équipe à faire entrer », combat en attente…) ne répond pas non plus au clavier.
		if bouton_action != null and not bouton_action.disabled:
			_on_bouton_action_presse()
	elif Touches.est(evenement, Touches.FERMER):
		_on_bouton_retour_presse()
	else:
		reconnue = false
	if not reconnue:
		return
	# On consomme la touche AVANT d'agir : quitter la carte libère la scène, et le viewport
	# n'existe alors plus pour l'annoncer.
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


## Ouvre la fiche du membre `numero` (1 à 6) de l'équipe active : la touche 1 ouvre celle du premier membre,
## comme les vignettes du donjon. Sans membre à ce rang, il ne se passe rien.
func ouvrir_la_fiche_du_membre(numero: int) -> void:
	if popup_fiche == null or GameState.equipe_active == null:
		return
	var membres: Array[FicheEntite] = GameState.equipe_active.membres
	var index := numero - 1
	if index < 0 or index >= membres.size() or membres[index] == null:
		return
	popup_fiche.ouvrir(membres[index], false)


func selectionner_par_numero(numero: int) -> void:
	# Les mêmes lieux que les marqueurs, dans le même ordre : la liste vient de la région (voir _creer_marqueurs),
	# non du catalogue global.
	var lieux: Array[FicheSite] = region.get_sites() if region != null else [] as Array[FicheSite]
	if numero < 1 or numero > lieux.size():
		return
	_on_marqueur_presse(lieux[numero - 1])


## ==============================================================================
## ENTRER DANS UN DONJON ET QUITTER LA CARTE
## ==============================================================================

## Le lieu devant lequel on peut entrer : celui où l'équipe se trouve, dès qu'il a une FicheSite et qu'une
## équipe est jouée. C'est la même question pour une ville, un donjon et un point d'intérêt.
func lieu_entrable() -> FicheSite:
	if GameState.equipe_active == null:
		return null
	return GameState.site_actuel


func peut_entrer_dans_le_lieu() -> bool:
	return lieu_entrable() != null


## Peut-on descendre ? Il faut être devant un lieu de type donjon, avec une équipe jouée. C'est la
## question que pose le DONJON seul (une ville s'ouvre, elle, par `entrer_dans_le_lieu`) — gardée à
## part parce que c'est elle qui dit si l'étage a un sens.
func peut_entrer_dans_le_donjon() -> bool:
	var ici := GameState.site_actuel
	return ici != null and ici.est_un_donjon() and GameState.equipe_active != null


## Entrer dans le lieu où l'on est, et rendre l'écran qui le montre : le hub pour une ville (l'équipe y rentre
## à l'auberge, ce qui la sort de l'exploration), le donjon pour un donjon, la carte pour le reste. Tout l'état
## est posé par `GameState.teleporter_equipe`, le même chemin que le départ en exploration et le téléport du
## menu de debug.
## Rend une chaîne vide quand il n'y a rien à faire entrer : l'appelant ne change alors pas de scène.
func entrer_dans_le_lieu() -> String:
	var ici := lieu_entrable()
	if ici == null:
		return ""
	return GameState.teleporter_equipe(GameState.equipe_active, ici)


## On entre dans le donjon : l'équipe est marquée « dedans », ce qui la fera reprendre ici
## même si on la gare en sortant. L'appelant change de scène.
func entrer_dans_le_donjon() -> bool:
	if not peut_entrer_dans_le_donjon():
		return false
	GameState.equipe_active.dans_donjon = true
	GameState.sauvegarder_partie()
	return true


func _on_bouton_entrer_presse() -> void:
	# Un point d'intérêt s'utilise sur place (voir _utiliser_le_point_d_interet) : son action n'est pas une
	# entrée et ne change pas d'écran. On le traite avant tout le reste — sans quoi il tomberait dans la branche
	# « entrer », qui ne mène nulle part pour un lieu sans écran.
	var ici := lieu_entrable()
	if ici != null and ici.est_un_point_d_interet() and ici.ecran.strip_edges().is_empty():
		_utiliser_le_point_d_interet(ici)
		return
	# Plusieurs entrées connues ? C'est une question, pas une entrée en force (voir _demander_l_entree).
	if _demander_l_entree():
		return
	var scene := entrer_dans_le_lieu()
	if not scene.is_empty():
		get_tree().change_scene_to_file(scene)


## Utiliser un point d'intérêt depuis la carte (voir FicheSite, groupe « Point d'intérêt ») : le texte d'abord
## — s'il y en a un, c'est une question et l'on peut renoncer — puis le geste, la rencontre et l'heure de
## l'usage.
##
## La règle n'est pas ici : `PointInteret` dit ce qui est possible, `Usage` dit comment un geste s'applique,
## `GameState` retient quand on y est venu.
func _utiliser_le_point_d_interet(site: FicheSite) -> void:
	if site == null or not PointInteret.est_disponible(site):
		return
	if not site.texte_action.strip_edges().is_empty():
		_demander_le_point_d_interet(site)
		return
	_agir_sur_le_point_d_interet(site)


## La question du lieu. La fenêtre est construite à la PREMIÈRE question, comme celle du passage.
func _demander_le_point_d_interet(site: FicheSite) -> void:
	if dialogue_point == null:
		dialogue_point = ConfirmationDialog.new()
		dialogue_point.name = "DialoguePointInteret"
		dialogue_point.ok_button_text = Traduction.texte("COMMON_OUI_TEXT")
		dialogue_point.cancel_button_text = Traduction.texte("COMMON_NON_TEXT")
		dialogue_point.confirmed.connect(_on_point_d_interet_confirme)
		add_child(dialogue_point)
	_point_en_question = site
	dialogue_point.title = site.get_titre()
	dialogue_point.dialog_text = site.texte_action.strip_edges()
	dialogue_point.popup_centered()


func _on_point_d_interet_confirme() -> void:
	if _point_en_question != null:
		_agir_sur_le_point_d_interet(_point_en_question)


## Agir sur un point d'intérêt : la première chose à décider est l'épreuve, quand il y en a une (voir
## FicheSite.a_un_test) — réussie, le lieu se résout comme prévu ; ratée, l'événement d'échec s'applique.
##
## Qui tente est un choix du joueur, jamais une optimisation automatique : on ouvre une fenêtre de noms au lieu
## d'envoyer d'office le meilleur du groupe, et c'est sur celui qu'on a désigné que l'échec retombera.
func _agir_sur_le_point_d_interet(site: FicheSite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	if site.a_un_test():
		_demander_qui_tente(site)
		return
	_resoudre_le_point_d_interet(site)


## Qui tente l'épreuve ? Une fenêtre, un bouton par membre vivant de l'équipe active, et « Renoncer » pour ne
## rien tenter du tout : un lieu ne prend jamais le joueur au piège.
##
## Les morts n'y figurent pas : un personnage tombé ne tente rien, comme il ne subit rien (voir
## Voyage.get_cibles). Personne debout = personne à proposer, et l'on renonce.
func _demander_qui_tente(site: FicheSite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	if dialogue_epreuve == null:
		dialogue_epreuve = AcceptDialog.new()
		dialogue_epreuve.name = "DialogueEpreuve"
		add_child(dialogue_epreuve)
	# Les boutons sont refaits à chaque question : ils portent le nom de ceux qui sont debout maintenant.
	# `add_button` range les boutons dans un conteneur interne de la fenêtre : `get_children()` ne les voit pas
	# (et `find_children` ne les trouverait pas non plus, `owned` valant vrai par défaut pour du code) — d'où
	# les deux drapeaux explicites ci-dessous, sans quoi ils s'accumuleraient à chaque visite.
	for enfant in dialogue_epreuve.find_children("*", "Button", true, false):
		if enfant != dialogue_epreuve.get_ok_button():
			enfant.queue_free()
	var proposes := 0
	for membre in equipe.membres:
		if membre == null or not membre.est_vivant():
			continue
		# Le NOM et le BONUS de l'épreuve entre parenthèses, comme le choix d'acteur du donjon
		# (voir dungeon._demander_un_acteur) : le joueur voit qui a le plus de chances de réussir.
		var bonus := PointInteret.get_bonus_du_test(site, membre)
		var texte := membre.nom if bonus.is_empty() else "%s (%s)" % [membre.nom, bonus]
		var bouton := dialogue_epreuve.add_button(texte, false, "")
		bouton.pressed.connect(_on_membre_tente.bind(membre, site))
		proposes += 1
	if proposes == 0:
		return
	# Le bouton d'acquiescement sert de porte de sortie : il ne tente rien, il referme.
	dialogue_epreuve.ok_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue_epreuve.title = site.get_titre()
	dialogue_epreuve.dialog_text = Traduction.texte("CARTE_QUI_TENTE_TEXT_TENTE_EPREUVE") % [
		site.texte_action.strip_edges(), site.get_nom_du_test(), site.difficulte
	]
	dialogue_epreuve.popup_centered()


func _on_membre_tente(membre: FicheEntite, site: FicheSite) -> void:
	if dialogue_epreuve != null:
		dialogue_epreuve.hide()
	_resoudre_l_epreuve(site, membre)


## L'épreuve, jouée par celui qu'on a désigné : la règle est dans `PointInteret.tester`, qui sait qui l'échec
## touche et si le lieu se referme — l'écran ne fait que l'appliquer et la raconter.
##
## Un échec arrête tout : le lieu n'est ni vécu ni consommé (aucun usage marqué, aucun butin, aucun combat de
## lieu) — on pourra revenir et retenter. La seule façon pour un échec de fermer un lieu est le drapeau
## `echec_desactive_le_site` de sa fiche.
func _resoudre_l_epreuve(site: FicheSite, membre: FicheEntite) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null or membre == null:
		return
	var retour := PointInteret.tester(site, membre, GameState.get_regles())
	var logs: Array[String] = retour["logs"]
	if not bool(retour["reussi"]):
		# LA MUSIQUE DE L'ÉCHEC (`EvenementVoyage.musique` de l'événement d'échec, sinon `FicheSite.musique_echec`) :
		# jouée UNE FOIS par-dessus la musique de la carte, qui baisse en fondu puis revient à la fin (voir
		# `Son.musique_d_evenement_d_echec_de_site`). Sans musique sur l'événement ni sur la fiche : rien (pas de
		# repli générique, celui-ci est le son de l'ARRIVÉE sur le lieu). Un COMBAT perdu, lui, joue sa propre
		# défaite et ramène au hub.
		Son.musique_d_evenement_d_echec_de_site(site)
		# Ce qu'un échec coûte : l'événement de la fiche, appliqué à celui qui a tenté, et ce qu'il peut
		# entraîner — de l'or, un objet, un combat même (proposé, jamais imposé, comme sur la route).
		var or_du_a_l_echec := _appliquer_un_retour(retour, equipe.membres, logs)
		if or_du_a_l_echec != 0:
			GameState.gold = maxi(0, GameState.gold + or_du_a_l_echec)
			logs.append(Traduction.texte("PARTIE_REGION_TEXT_BOURSE_PO") % GameState.gold)
		if retour["rencontre"] != null:
			_proposer_le_combat(
				retour["rencontre"],
				bool(retour["surprise_possible"]),
				bool(retour["fuite_possible"])
			)
		if not logs.is_empty():
			_afficher_journal(logs)
		_rafraichir()
		return
	if not logs.is_empty():
		_afficher_journal(logs)
	_resoudre_le_point_d_interet(site, logs)


## Le geste, une fois la question répondue — et l'épreuve passée, quand il y en avait une : on l'applique, on
## raconte ce qui arrive, et l'on propose la rencontre s'il y en a une (proposée, jamais imposée).
## `logs_initiaux` porte ce qui s'est déjà dit (le jet de l'épreuve) : le journal du lieu le garde en tête au
## lieu de l'effacer.
##
## Le lieu est consommé quand il a été vécu, pas quand on le touche : un lieu qui a un geste ou un gain a donné
## ce qu'il avait. Un lieu qui n'a que son combat attend que le combat parte vraiment (voir `_lancer_combat`) —
## on peut donc renoncer, repartir et revenir plus tard.
func _resoudre_le_point_d_interet(site: FicheSite, logs_initiaux: Array[String] = [] as Array[String]) -> void:
	var equipe := GameState.equipe_active
	if site == null or equipe == null:
		return
	var retour := PointInteret.agir(site, equipe.membres, GameState.get_regles())
	var logs: Array[String] = logs_initiaux
	var logs_du_geste: Array[String] = retour["logs"]
	for ligne in logs_du_geste:
		logs.append(ligne)
	# ⭐ CE QUE LA RÉUSSITE VERSE TOUT DE SUITE : un événement de réussite porte son or, ses objets et son gain de
	# ressources par le retour de `agir` (`PointInteret.agir`). Le geste d'un lieu classique n'en produit pas :
	# ce passage ne fait rien pour lui.
	var or_de_la_reussite := _appliquer_un_retour(retour, equipe.membres, logs)
	if or_de_la_reussite != 0:
		GameState.gold = maxi(0, GameState.gold + or_de_la_reussite)
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_BOURSE_PO") % GameState.gold)
	# Le combat avant le butin : un lieu dont la résolution est un combat ne donne rien maintenant et n'est pas
	# consommé. On retient seulement quel lieu attend, dans la partie — le combat change de scène et détruit
	# cette carte-ci. La rencontre vient de l'événement de réussite s'il y en a un, moins son `site.rencontre`
	# qui est alors remplacé (voir `PointInteret.get_la_rencontre`).
	if PointInteret.est_consomme_au_geste(site):
		# LA MUSIQUE DE LA RÉUSSITE, AU MOMENT OÙ LA RÉCOMPENSE EST VERSÉE (voir `Son.musique_d_evenement_de_site`) :
		# `evenement_reussite.musique` d'abord, sinon `FicheSite.musique_reussite` — jouée UNE FOIS par-dessus la
		# musique de la carte, qui baisse en fondu puis revient. Sans musique sur l'événement ni sur la fiche : rien
		# (pas de repli générique : le générique est le son de l'ARRIVÉE sur le lieu).
		# ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE (qui joue `FicheSite.musique`), et un lieu dont la
		# résolution est un COMBAT ne passe pas ici : le combat a sa musique, et sa réussite joue à la livraison du
		# butin après la victoire (voir `_livrer_le_butin_attendu`).
		Son.musique_d_evenement_de_site(site)
		var gain := PointInteret.donner_le_gain(site)
		var logs_du_gain: Array[String] = gain["logs"]
		for ligne in logs_du_gain:
			logs.append(ligne)
		var or_gagne := _appliquer_un_retour(gain, equipe.membres, logs)
		if or_gagne != 0:
			GameState.gold = maxi(0, GameState.gold + or_gagne)
			logs.append(Traduction.texte("PARTIE_REGION_TEXT_BOURSE_PO") % GameState.gold)
		PointInteret.marquer_usage(site)
	else:
		GameState.butin_en_attente = site.id
		logs.append(Traduction.texte("CARTE_POINT_D_INTERET_TEXT_SINON"))
	var rencontre := PointInteret.get_la_rencontre(site)
	if rencontre != null:
		# L'état d'une embuscade d'événement attend l'entrée en combat, comme sur la route (voir _lancer_combat).
		_statuts_du_combat.assign(_lire_les_statuts_du_combat(retour))
		_proposer_le_combat(
			rencontre,
			PointInteret.la_rencontre_surprend(site),
			PointInteret.la_rencontre_laisse_fuir(site)
		)
	if not logs.is_empty():
		_afficher_journal(logs)
	_rafraichir()


## Livrer le butin d'un lieu dont le combat est fini : appelée à l'ouverture de la carte, parce que l'on ne
## revient ici qu'après la fin d'un combat (voir GameState.butin_en_attente).
##
## Gagné, et seulement gagné : fuir ou perdre ne consomme rien et ne donne rien, le lieu reste intact et l'on
## peut revenir le refaire.
## L'état se vide dans tous les cas, pour qu'un butin oublié ne resurgisse pas au milieu d'un autre voyage ni
## sur une autre carte.
func _livrer_le_butin_attendu() -> void:
	var id := GameState.butin_en_attente
	var gagne := GameState.dernier_combat_gagne
	GameState.butin_en_attente = ""
	GameState.dernier_combat_gagne = false
	if id.is_empty() or not gagne:
		return
	var site := DefinitionsSites.get_site(id)
	if site == null:
		return
	var membres: Array[FicheEntite] = [] as Array[FicheEntite]
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres
	var gain := PointInteret.donner_le_gain(site)
	var logs: Array[String] = gain["logs"]
	var or_gagne := _appliquer_un_retour(gain, membres, logs)
	if or_gagne != 0:
		GameState.gold = maxi(0, GameState.gold + or_gagne)
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_BOURSE_PO") % GameState.gold)
	PointInteret.marquer_usage(site)
	# LA MUSIQUE DE LA RÉUSSITE DU SITE, AU MOMENT OÙ LA RÉCOMPENSE EST VERSÉE : le combat est GAGNÉ, le lieu vient
	# de vivre son épreuve et son butin vient d'être versé (auteur, 30 déc. 2026 : « après un combat oui je veux
	# également jouer la musique de réussite du site au moment de la récompense »). Même porte que la réussite
	# d'une épreuve (`Son.musique_d_evenement_de_site`) : `evenement_reussite.musique` d'abord, sinon
	# `FicheSite.musique_reussite`, sinon rien. La musique de la carte a déjà été redemandée par `_rafraichir` :
	# elle baisse en fondu puis revient. Une fuite ou une défaite ne passe pas ici (rien n'est livré).
	Son.musique_d_evenement_de_site(site)
	# Sauvegarder ici : la victoire a déjà écrit sa partie (voir combat.gd), mais c'est maintenant que le butin
	# est dans la réserve — un plantage entre les deux le perdrait.
	GameState.sauvegarder_partie()
	if not logs.is_empty():
		_afficher_journal(logs)


## Appliquer ce qu'un retour promet, et rien qu'ici : les ressources, les objets, l'or. Les événements de route
## et les points d'intérêt passent par cette porte unique (le vocabulaire est celui de
## `Voyage.appliquer_un_gain`), donc une cueillette de chemin et une récolte de filon ne peuvent pas diverger.
## Rend l'or gagné, que l'appelant ajoute à la bourse à sa façon : la route en fait son total d'étape, un lieu
## le dit tout de suite.
func _appliquer_un_retour(retour: Dictionary, membres: Array[FicheEntite], logs: Array[String]) -> int:
	for cle in retour.get("ressources", {}):
		GameState.ajouter_ressource(cle, int(retour["ressources"][cle]))
	for objet in retour.get("objets", []):
		_ranger_un_objet_trouve(objet, membres, logs)
	return int(retour.get("or", 0))


## Les entrées connues du lieu devant lequel on se tient — « les points E débloqués » (voir EntreesDonjon).
## Vide pour une ville, pour un point d'intérêt, et pour un donjon où l'on n'a encore rien foulé : le bouton
## « Entrer » garde alors son comportement ordinaire.
func get_entrees_du_lieu() -> Array[Dictionary]:
	var ici := lieu_entrable()
	if ici == null or not ici.est_un_donjon():
		return [] as Array[Dictionary]
	return GameState.get_entrees_du_donjon(ici)


## Redescendre par une entrée choisie : l'équipe est posée à cet étage et à cette case, et l'on repart dans le
## donjon. Tout l'état passe par `GameState.placer_equipe_dans_le_donjon`, le même chemin que le menu de debug
## et le départ en exploration.
## Rend l'écran à ouvrir, ou "" si l'entrée ne mène nulle part (un étage supprimé entre deux parties).
func entrer_par_l_entree(entree: Dictionary) -> String:
	var ici := lieu_entrable()
	if ici == null or entree.is_empty():
		return ""
	var etage := EntreesDonjon.get_etage(ici, str(entree.get("etage", "")))
	if etage == null:
		return ""
	var case: Vector2i = entree.get("case", Vector2i.ZERO)
	# Une entrée dont la case n'existe plus (la grille a été retaillée depuis) ne pose pas l'équipe dans le vide :
	# on tient la promesse « redescendre à cet étage » à sa case d'arrivée, `Vector2i.ZERO`, que le donjon posera
	# (voir Dungeon.charger_etage).
	if not EntreesDonjon.case_valable(etage, case):
		case = Vector2i.ZERO
	return GameState.placer_equipe_dans_le_donjon(GameState.equipe_active, ici, etage, case)


## Plusieurs entrées connues ? On demande par laquelle. Avec une seule — ou aucune — on entre par la porte
## ordinaire : poser une question dont la réponse est unique ne sert à rien.
## Rend vrai quand la question a été posée : l'appelant ne fait alors rien d'autre.
func _demander_l_entree() -> bool:
	if menu_entrees == null:
		return false
	var entrees := get_entrees_du_lieu()
	if entrees.size() < 2:
		return false
	menu_entrees.clear()
	# On tient le compte nous-mêmes : `add_item` ne rend rien, et le rang de l'article est son identifiant.
	var index := 0
	for entree in entrees:
		menu_entrees.add_item(EntreesDonjon.get_libelle(GameState.site_actuel, entree))
		menu_entrees.set_item_metadata(index, entree)
		index += 1
	menu_entrees.position = Vector2i(get_viewport().get_mouse_position())
	menu_entrees.popup()
	return true


func _installer_le_menu_des_entrees() -> void:
	menu_entrees = PopupMenu.new()
	menu_entrees.name = "MenuEntrees"
	add_child(menu_entrees)
	menu_entrees.id_pressed.connect(_sur_entree_choisie)


func _sur_entree_choisie(id: int) -> void:
	if menu_entrees == null:
		return
	var entree: Variant = menu_entrees.get_item_metadata(id)
	if not (entree is Dictionary):
		return
	var scene := entrer_par_l_entree(entree as Dictionary)
	if not scene.is_empty():
		get_tree().change_scene_to_file(scene)


## ==============================================================================
## LE CAMP, SUR LA ROUTE COMME DANS LE DONJON
## ==============================================================================

## Le MÊME menu de camp que le donjon (MenuCamp) : repos de fortune, sorts à préparer,
## fiches. Ce qui change sur la route, c'est le contexte affiché — et le fait qu'une nuit
## passée dehors fait aussi avancer l'horloge (MenuCamp appelle GameState.dormir_une_nuit).
func _on_bouton_camper_presse() -> void:
	if menu_camp == null:
		return
	# Camper suspend d'abord la marche sur place (même geste que le clic droit : halte exacte, le pion reste où il
	# est) : on ne dort pas en marchant, et l'équipe repart ensuite de ce point précis.
	if _en_route() and not _en_halte():
		arreter_le_deplacement()
	var lieu := GameState.site_actuel.nom if GameState.site_actuel != null else Traduction.texte("CARTE_BOUTON_CAMPER_PRESSE_TEXT_LIEU_NOM")
	var heure := GameState.temps.get_texte() if GameState.temps != null else ""
	menu_camp.ouvrir(Traduction.texte("CARTE_BOUTON_CAMPER_PRESSE_TEXT_ROUTE") % [lieu, heure])


## Le journal des quêtes, posé à côté de « Camper » : sur la route, ce qui vient de se passer se relit sur
## place — une embuscade, un lieu découvert, une nuit passée — sans rentrer au hub.
func _installer_le_journal() -> void:
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	if bouton_camper != null:
		JournalDesQuetes.poser_le_bouton(bouton_camper, _ouvrir_le_journal)


func _ouvrir_le_journal() -> void:
	if journal_quetes == null:
		return
	# Le camp est déjà un écran plein : on ne le recouvre pas.
	if menu_camp != null and menu_camp.visible:
		return
	journal_quetes.ouvrir()


## Le camp est terminé. S'il a été troublé, on se bat là où l'on est : la table de rencontres vient de la
## région (FicheRegion.get_table_de_rencontre), jamais d'un chemin en dur — et ses réglages de combat
## (surprise, fuite) sont ceux de l'ÉVÉNEMENT qui la porte (`FicheRegion.get_evenement_de_rencontre`).
func _on_camp_termine(rencontre: bool) -> void:
	site_selectionne = null
	_rafraichir()
	if not rencontre:
		GameState.sauvegarder_partie()
		return
	menu_camp.fermer()
	var evenement := region.get_evenement_de_rencontre() if region != null else null
	var table: FicheRencontre = evenement.rencontre if evenement != null else null
	if table == null:
		_afficher_journal([Traduction.texte("CARTE_CAMP_TERMINE_TEXT")])
		GameState.sauvegarder_partie()
		return
	_lancer_combat(table, evenement.surprise_possible, evenement.fuite_possible)


func _on_fiche_demandee(perso: FicheEntite) -> void:
	if popup_fiche != null:
		popup_fiche.ouvrir(perso, false)


## Quitter la carte : l'équipe reste où elle est (garée, mémorisée) et l'interface revient au hub — c'est ce
## qui permet de recruter ou de gérer une autre équipe.
func quitter_vers_le_hub() -> void:
	GameState.parker_equipe(GameState.equipe_active)
	GameState.sauvegarder_partie()


func _on_bouton_retour_presse() -> void:
	quitter_vers_le_hub()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)
