extends Control

## LA CARTE DU MONDE : les lieux de la région, les routes qui les relient, la durée des
## trajets et ce qui arrive en chemin.
##
## Cet écran ne calcule rien : les distances et les durées viennent de Voyage, les lieux de
## DefinitionsSites, l'échelle et la table d'événements de la région (FicheRegion).

const TAILLE_MARQUEUR := Vector2(170, 32)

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
## Le bouton d'action, un seul bouton pour deux gestes : « Voyager vers … » quand la cible est ailleurs,
## « Entrer dans … » quand l'équipe est dessus, grisé « Aucun lieu sélectionné » quand il n'y a rien à faire.
## Son état se lit dans `_etat_du_bouton_d_action`, son geste dans `_on_bouton_action_presse`.
@onready var bouton_action: Button = $Panneau/Marge/Colonne/BtnAction
@onready var bouton_camper: Button = $Panneau/Marge/Colonne/BtnCamper
@onready var menu_camp: MenuCamp = $MenuCamp
@onready var popup_fiche: PopupFichePerso = $PopupFichePerso
@onready var journal: Label = $Panneau/Marge/Colonne/Defilement/JournalVoyage
## La zone qui défile du journal : à chaque nouveau texte, le défilement redescend jusqu'à la dernière ligne
## (voir `_afficher_journal`), comme le journal du donjon.
@onready var defilement_journal: ScrollContainer = $Panneau/Marge/Colonne/Defilement

var region: FicheRegion = null
var site_selectionne: FicheSite = null
## La porte sélectionnée (voir LiaisonRegion) : une porte se choisit comme un lieu, elle ne se franchit pas
## d'un clic. C'est « Voyager » qui fait le reste — d'abord marcher jusqu'à elle, puis la franchir (voir
## _demander_le_passage).
var porte_selectionnee: LiaisonRegion = null
## Le trajet qui mène à une porte, gardé côté écran : `_voyage_destination` (un FicheSite) ne peut pas le
## porter. Confort d'affichage seulement — la vérité vit sur l'équipe (`PartyData.voyage_porte_id`), ce qui
## permet de reprendre la route après un combat, un camp ou une partie fermée.
var _voyage_porte: LiaisonRegion = null
## La question du passage — « Voulez-vous voyager vers … ? » avec son temps de route
## (`LiaisonRegion.heures`) —, construite en code pour ne pas avoir à toucher la scène.
var dialogue_passage: ConfirmationDialog = null
## L'avertissement de la route — « Si vous continuez la route, Poison (3 tours restants) prendra fin et
## infligera ses effets totaux à … » —, construit en code comme les autres questions. Il s'ouvre quand une
## étape ferait s'achever un effet néfaste compté en tours (voir _demander_l_avertissement_des_effets).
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
## Le voyage en cours (voir GameConstants.HEURES_PAR_ETAPE et _faire_une_etape) : où l'on va et combien
## d'heures il reste — c'est ce qui permet de camper au milieu du trajet et de reprendre ensuite.
var _voyage_destination: FicheSite = null
var _voyage_heures_restantes: float = 0.0
var _voyage_lignes: Array[String] = []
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
	# L'avertissement de la route, construit de la même façon : il prévient avant de consommer une étape qui
	# ferait s'achever un effet néfaste compté en tours (voir continuer_la_route).
	dialogue_avertissement = ConfirmationDialog.new()
	dialogue_avertissement.name = "DialogueAvertissementRoute"
	dialogue_avertissement.title = Traduction.texte("CARTE_AVERTISSEMENT_EFFETS_TITRE")
	dialogue_avertissement.ok_button_text = Traduction.texte("CARTE_AVERTISSEMENT_EFFETS_CONTINUER")
	dialogue_avertissement.cancel_button_text = Traduction.texte("COMMON_RENONCER_TEXT")
	dialogue_avertissement.confirmed.connect(_on_avertissement_de_route_confirme)
	add_child(dialogue_avertissement)
	zone_carte.resized.connect(_placer_marqueurs)
	# Le lecteur de coordonnées (outil de développement, voir _creer_le_lecteur) vit dans la zone de carte :
	# ses nombres sont exactement ceux de `FicheSite.position_carte`.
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


## Position à l'écran du marqueur d'un lieu, depuis FicheSite.position_carte.
func get_position_marqueur(site: FicheSite, taille_zone := Vector2.ZERO) -> Vector2:
	return get_position_ecran(site.position_carte, taille_zone)


## La conversion carte → écran, une seule fois pour tout le monde : les marqueurs de lieu et le pion de
## l'équipe, qui n'est pas un lieu mais un point de la carte (voir Voyage.get_position).
func get_position_ecran(sur_la_carte: Vector2, taille_zone := Vector2.ZERO) -> Vector2:
	var rect := get_rect_carte(taille_zone)
	var image := region.get_taille_carte() if region != null else Vector2.ONE
	if image.x <= 0.0 or image.y <= 0.0:
		return rect.position
	return rect.position + Vector2(
		sur_la_carte.x * rect.size.x / image.x,
		sur_la_carte.y * rect.size.y / image.y
	)


## L'inverse de la conversion — écran → carte : l'outil pour régler une position
## (`FicheSite.position_carte`, `LiaisonRegion.depart`).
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
	# LA MUSIQUE DE LA CARTE : celle de la région (voir `FicheRegion.musique`). Le portier `Son` ne redémarre pas
	# un flux déjà en cours ; sans musique déclarée, il fait silence.
	Son.jouer_musique(region.musique if region != null else null)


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
		bouton.text = "%d. %s" % [rang + 1, site.nom] # le chiffre est aussi un raccourci clavier
		bouton.custom_minimum_size = TAILLE_MARQUEUR
		bouton.size = TAILLE_MARQUEUR
		bouton.tooltip_text = "%s — %s" % [site.nom, site.get_type_texte()]
		# L'icône du lieu : celle de sa fiche, sinon celle de son type (voir FicheSite.get_icone_carte) — une
		# ville, un donjon et un point d'intérêt se distinguent sans rien assigner à la main.
		# `expand_icon` est indispensable : sans lui, l'image s'affiche à sa taille réelle (256 px) et dévore
		# le marqueur, qui en fait 32 de haut.
		bouton.icon = site.get_icone_carte()
		bouton.expand_icon = true
		# Lissé : les icônes sont peintes comme la carte et le pion (voir _creer_le_pion), le filtre Nearest
		# du projet hacherait leurs bords.
		bouton.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		bouton.pressed.connect(_on_marqueur_presse.bind(site))
		marqueurs.add_child(bouton)
	# Les portes vers les autres régions (voir LiaisonRegion, et DefinitionsRegions.get_liaisons_utilisables
	# qui écarte celles dont la zone n'existe pas encore). Elles se dessinent comme des lieux, avec le signe
	# qui les distingue. Pas de numéro : celui des lieux est celui des raccourcis clavier.
	for liaison in DefinitionsRegions.get_liaisons_utilisables(region):
		var cible := DefinitionsRegions.get_region(liaison.region_cible)
		var bouton_porte := Button.new()
		bouton_porte.name = "Liaison_%s" % liaison.region_cible
		bouton_porte.text = "⇢ %s" % liaison.nom
		bouton_porte.custom_minimum_size = TAILLE_MARQUEUR
		bouton_porte.size = TAILLE_MARQUEUR
		bouton_porte.tooltip_text = Traduction.texte("CARTE_MARQUEURS_TIP") % [
			cible.nom if cible != null else liaison.region_cible,
			"\n" + liaison.description.strip_edges() if not liaison.description.strip_edges().is_empty() else ""
		]
		# La position voyage avec le bouton : une porte n'est pas un lieu, et aller la rechercher par son nom
		# serait une seconde convention à tenir (voir _placer_marqueurs).
		bouton_porte.set_meta("sur_la_carte", liaison.depart)
		# On sélectionne, on ne traverse pas : cliquer une porte la choisit comme un lieu, et c'est « Voyager »
		# qui fait le reste (voir _on_porte_pressee et _demander_le_passage).
		bouton_porte.pressed.connect(_on_porte_pressee.bind(liaison))
		marqueurs.add_child(bouton_porte)
	_creer_le_pion()
	_placer_marqueurs()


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
	# Le pion se montre aussi quand on se tient sur une porte (voir GameState.est_sur_une_porte) : l'équipe
	# n'est alors à aucun lieu, et le marqueur du lieu qu'elle a quitté est dans une autre région.
	if equipe == null or (not equipe.est_en_chemin() and not GameState.est_sur_une_porte(equipe)):
		pion.visible = false
		cerne.visible = false
		return
	var sur_la_carte := get_position_ecran(_position_de_l_equipe())
	pion.visible = true
	cerne.visible = true
	# Le cerne est CENTRÉ sur l'endroit, le drapeau s'y plante par le bas de sa hampe (son monticule).
	cerne.position = sur_la_carte - TAILLE_CERNE * 0.5
	pion.position = sur_la_carte - Vector2(TAILLE_PION * 0.5, TAILLE_PION)


## L'ancre de l'équipe, en pixels de carte : la porte sur laquelle elle se tient (voir PartyData.porte_id),
## ou le lieu d'où elle vient.
## Elle n'est que le repli de la position : un trajet connaît son propre point de départ
## (`PartyData.voyage_depart_point`, posé par Voyage et réécrit quand la destination change), ce qui fait
## que le pion repart du milieu de la route après un demi-tour. Elle dit aussi où se tient une équipe qui ne
## voyage pas.
func _ancre_de_l_equipe(equipe: PartyData) -> Vector2:
	var porte := GameState.get_porte_equipe(equipe)
	if porte != null:
		return porte.depart
	var site := GameState.get_site_equipe(equipe)
	return site.position_carte if site != null else Vector2.ZERO


## Où le pion se dessine, en pixels de carte : l'ancre, ou le point courant du trajet.
## Le calcul est dans le moteur (`Voyage.get_position_du_trajet`), parce qu'il couvre les trois sortes de
## trajet — vers un lieu, vers une porte, et depuis une porte.
func _position_de_l_equipe() -> Vector2:
	var equipe := GameState.equipe_active
	if equipe == null:
		return Vector2.ZERO
	return Voyage.get_position_du_trajet(equipe, _ancre_de_l_equipe(equipe), region)


func _placer_marqueurs() -> void:
	for enfant in marqueurs.get_children():
		if enfant is Button:
			enfant.size = TAILLE_MARQUEUR
			# Un lieu se retrouve par son nom (Marqueur_<id>), une porte porte sa position avec elle (voir
			# _creer_marqueurs). Les deux finissent au même endroit, get_position_ecran.
			var sur_la_carte: Vector2 = Vector2.ZERO
			if enfant.has_meta("sur_la_carte"):
				sur_la_carte = enfant.get_meta("sur_la_carte")
			else:
				var site := _site_du_marqueur(enfant.name)
				if site == null:
					continue
				sur_la_carte = site.position_carte
			enfant.position = get_position_ecran(sur_la_carte) - TAILLE_MARQUEUR * 0.5
	# Le pion se replace avec eux : un redimensionnement de la fenêtre bouge la carte, donc la route.
	_placer_le_pion()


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

## Le lecteur de coordonnées, pour placer une ville (`FicheSite.position_carte`) ou une porte
## (`LiaisonRegion.depart`) sur sa carte : il suit la souris, affiche le couple en pixels de la carte, et un
## clic le met dans le presse-papier — à coller dans l'inspecteur.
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


## Le couple affiché, en clair : c'est ce texte-là qu'on colle dans la fiche.
func get_texte_coordonnees() -> String:
	var sur_la_carte := get_position_sur_carte(zone_carte.get_local_mouse_position())
	return "%d, %d" % [roundi(sur_la_carte.x), roundi(sur_la_carte.y)]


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


func _process(_delta: float) -> void:
	_rafraichir_le_lecteur()


## Un clic sur la carte (pas sur un marqueur : eux gardent leur clic pour eux) met le couple dans le
## presse-papier, à coller dans l'inspecteur. On ne l'écrit pas dans le journal du voyage : il raconte la
## route, pas les outils.
func _on_zone_carte_clic(evenement: InputEvent) -> void:
	if not MenuDebug.montrer_les_coordonnees:
		return
	var clic := evenement as InputEventMouseButton
	if clic == null or not clic.pressed or clic.button_index != MOUSE_BUTTON_LEFT:
		return
	var texte := get_texte_coordonnees()
	DisplayServer.clipboard_set(texte)
	_copie_recente = true
	print("Coordonnées de carte copiées : ", texte)


## ==============================================================================
## AFFICHAGE
## ==============================================================================

## Rafraîchir : on règle d'abord les commandes selon l'état du jeu, puis on impose le seul cas qui les
## surclasse toutes — un combat en attente, qui ne laisse que « Combattre ».
func _rafraichir() -> void:
	_rafraichir_les_commandes()
	# Le pion suit chaque étape : _rafraichir est appelé après chacune (voir continuer_la_route).
	_placer_le_pion()
	if _combat_en_attente == null:
		return
	# Un combat en attente ne laisse qu'un geste : lire le journal, et le lancer. Les autres commandes sont
	# bloquées, sinon on entrait dans la ville ou on campait en pleine embuscade (voir continuer_la_route).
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

	# ── 1. EN CHEMIN : le bouton fait l'étape suivante, et on entre en arrivant (c'est dit au survol). ──
	if en_route:
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_EN_ROUTE") % _nom_de_la_destination()
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_COMBAT_ATTEND")
			if combat
			else Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_ETAPE_VERS") % _nom_de_la_destination()
		)
		return

	# ── 2. UNE PORTE : la choisie passe avant celle où l'on se tient (voir _on_bouton_voyager_presse). ──
	if porte_selectionnee != null:
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_EN_ROUTE") % _nom_de_region(porte_selectionnee.region_cible)
		bouton_action.disabled = combat
		bouton_action.tooltip_text = (
			Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_3") % porte_selectionnee.nom
			if porte_ici != null and porte_selectionnee.id == porte_ici.id
			else Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_MARCHER_JUSQU")
		)
		return
	if porte_ici != null and site_selectionne == null:
		bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_EN_ROUTE") % _nom_de_region(porte_ici.region_cible)
		bouton_action.disabled = combat
		bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_3") % porte_ici.nom
		return

	# ── 3. LA CIBLE : ce qui est choisi, sinon le lieu SOUS LES PIEDS (voir la note plus haut). ──
	var cible: FicheSite = site_selectionne if site_selectionne != null else ici
	if cible == null:
		bouton_action.text = Traduction.texte("COMMON_AUCUN_LIEU_SELECTIONNE_TEXT")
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

	# ── 5. LA CIBLE EST AILLEURS : ON Y VA. ──
	bouton_action.text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_EN_ROUTE") % cible.nom
	bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_MARCHER_JUSQU") % cible.nom
	# Depuis une porte, on rejoint n'importe quel lieu de la région : le graphe des routes relie des lieux
	# entre eux (DefinitionsSites.peut_aller), et une porte n'en est pas un — la marche se compte alors depuis
	# la porte (voir _rafraichir_les_commandes).
	var joignable := (
		(porte_ici != null and ici == null) or (ici != null and DefinitionsSites.peut_aller(ici, cible))
	)
	if not joignable:
		bouton_action.disabled = true
		bouton_action.tooltip_text = Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TIP_AUCUNE_ROUTE")
		return
	bouton_action.disabled = combat


## Un trajet est en cours, vers un LIEU ou vers une PORTE (voir _voyage_porte) : les deux comptent comme
## « en route », sinon le panneau offrirait « Voyager » au milieu d'une marche vers une porte.
func _en_route() -> bool:
	return _voyage_destination != null or _voyage_porte != null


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
		elif DefinitionsSites.peut_aller(ici, site):
			bouton.modulate = Color.WHITE
			var heures_route := Voyage.duree_heures(ici, site, region)
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_MARCHE") % [site.nom, Voyage.get_texte_duree(heures_route)]
		else:
			bouton.modulate = Color(0.65, 0.65, 0.65)
			bouton.tooltip_text = Traduction.texte("CARTE_COMMANDES_TIP_SINON") % site.nom

	if en_chemin:
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT") % (vers.nom if vers != null else Traduction.texte("CARTE_COMMANDES_TEXT_DESTINATION_PERDUE"))
	elif porte_ici != null and ici == null:
		# Se tenir sur une porte se dit comme un lieu : l'équipe n'est à aucun LIEU (aucun service ne s'ouvre),
		# mais elle est quelque part, et la carte doit le dire.
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_4") % porte_ici.nom
	elif ici != null:
		label_lieu.text = Traduction.texte("CARTE_COMMANDES_TEXT_ETES") % ici.nom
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
		label_selection.text = Traduction.texte("CARTE_COMMANDES_TEXT") % vers_texte
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_ENCORE_MARCHE") % [
			Voyage.get_texte_duree(_voyage_heures_restantes),
			Voyage.get_texte_duree(GameConstants.HEURES_PAR_ETAPE)
		]
		# On change de destination en cliquant la nouvelle (voir _reviser_la_route_si_l_on_marche) : la route
		# est réécrite à l'instant du clic, donc tout ce qui précède dit déjà où l'on va.
		return

	# Se tenir sur une porte (voir GameState.est_sur_une_porte) : l'équipe est arrivée de l'autre côté, sur la
	# route et à aucun lieu. « Voyager », ici, c'est franchir la porte — la même question repose pour le joueur
	# qui a répondu « Rester ici » (voir _demander_le_passage).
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
		# annoncer, et « Voyager » la franchit (voir commencer_le_voyage_vers_la_porte).
		if porte_ici != null and porte_selectionnee.id == porte_ici.id:
			label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_12") % [
				Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
			]
			return
		var marche := _position_de_l_equipe().distance_to(porte_selectionnee.depart)
		var heures_marche := region.get_heures(marche) if region != null else 0.0
		# La distance ne s'affiche pas : elle sert au calcul des heures de marche, et le nombre de pixels de la
		# carte n'est pas une information de jeu. Ne pas remettre `roundi(marche)` dans la phrase.
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_MARCHE_JUSQU") % [
			Voyage.get_texte_duree(heures_marche), Voyage.get_texte_duree(porte_selectionnee.heures), vers_region
		]
		return

	# Depuis une porte, on rejoint n'importe quel lieu de la région : le graphe des routes relie des lieux
	# entre eux (DefinitionsSites.peut_aller), et une porte n'en est pas un. `site_actuel` étant vide, la
	# distance se compte depuis la porte.
	if porte_ici != null and ici == null and site_selectionne != null:
		label_selection.text = "%s — %s\n%s" % [
			site_selectionne.nom, site_selectionne.get_type_texte(), site_selectionne.description
		]
		var pixels := _position_de_l_equipe().distance_to(site_selectionne.position_carte)
		var heures := region.get_heures(pixels) if region != null else 0.0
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

	if not DefinitionsSites.peut_aller(ici, site_selectionne):
		label_trajet.text = Traduction.texte("CARTE_COMMANDES_TEXT_AUCUNE_ROUTE") % [ici.nom, site_selectionne.nom]
		return

	var pixels := Voyage.distance(ici, site_selectionne)
	var heures := Voyage.duree_heures(ici, site_selectionne, region)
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


## Le nom de ce que l'on va atteindre : un lieu, ou une porte (voir _voyage_porte). C'est ce que le panneau
## annonce, et le sujet de ses survols — une seule formulation pour les deux.
func _nom_de_la_destination() -> String:
	if _voyage_porte != null:
		return Traduction.texte("CARTE_NOM_DE_LA_DESTINATION_TEXT_PORTE") % _voyage_porte.nom
	return _voyage_destination.nom if _voyage_destination != null else Traduction.texte("CARTE_COMMANDES_TEXT_DESTINATION_PERDUE")


## Le nom d'une région par son identifiant, ou l'identifiant lui-même si elle n'existe pas encore : une
## porte peut viser une région pas encore écrite, et elle ne se dessine alors pas.
func _nom_de_region(region_id: String) -> String:
	var cible := DefinitionsRegions.get_region(region_id)
	return cible.nom if cible != null else region_id


## ==============================================================================
## VOYAGER
## ==============================================================================

func _on_marqueur_presse(site: FicheSite) -> void:
	site_selectionne = site
	porte_selectionnee = null
	# Le clic est le geste du changement de destination (voir _reviser_la_route_si_l_on_marche) : pendant une
	# route, il la réécrit sur-le-champ vers ce lieu ; le reste du temps, il ne fait que choisir.
	_reviser_la_route_si_l_on_marche(site, null)
	_rafraichir()


## Choisir une porte (voir _creer_marqueurs) : elle se sélectionne comme un lieu. Le voyage vers un lieu et
## celui vers une porte s'excluent : cliquer l'un vide l'autre.
func _on_porte_pressee(liaison: LiaisonRegion) -> void:
	porte_selectionnee = liaison
	site_selectionne = null
	# Une porte est une destination comme une autre : le clic la vise pendant une route ; le reste du temps,
	# il la choisit, et « Voyager » la marche puis la franchit.
	_reviser_la_route_si_l_on_marche(null, liaison)
	_rafraichir()


## Le geste du bouton d'action : « Entrer dans … » quand la cible (ce qui est choisi, ou le lieu sous les
## pieds — voir `_etat_du_bouton_d_action`) est le lieu où l'équipe se tient. Le lieu s'ouvre alors comme le
## faisait son bouton.
##
## Ni porte choisie ni trajet en cours : une porte choisie et une route qui marche ont leurs propres chemins,
## juste en dessous, et ce sont eux qui doivent gagner.
func _on_bouton_action_presse() -> void:
	var ici := GameState.site_actuel
	var cible: FicheSite = site_selectionne if site_selectionne != null else ici
	if not _en_route() and porte_selectionnee == null and cible != null and cible == ici:
		_on_bouton_entrer_presse()
		return
	_on_bouton_voyager_presse()


## Un seul bouton, deux sens : « Voyager » commence le trajet (première étape) et, pendant un voyage, fait
## l'étape suivante. « Camper », juste à côté, permet de s'arrêter en chemin.
func _on_bouton_voyager_presse() -> void:
	if _voyage_destination != null or _voyage_porte != null:
		continuer_la_route()
		return
	# Ce qui est choisi passe avant la porte où l'on se tient : debout sur une porte, la question du passage est
	# la réponse à « rien n'est choisi » — jamais à un lieu choisi, qui se marche. L'ordre inverse avalait le
	# geste, et le joueur ne pouvait plus quitter la porte qu'en la franchissant.
	if porte_selectionnee != null:
		commencer_le_voyage_vers_la_porte(porte_selectionnee)
		return
	if site_selectionne != null:
		commencer_le_voyage(site_selectionne)
		return
	# Rien n'est choisi et l'on se tient sur une porte : « Voyager », c'est alors la franchir, après la question
	# (voir _demander_le_passage). Sans cette branche, le bouton ne faisait rien du tout sur une porte.
	if GameState.est_sur_une_porte(GameState.equipe_active):
		_demander_le_passage()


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
func _reviser_la_route_si_l_on_marche(lieu: FicheSite, porte: LiaisonRegion) -> void:
	var equipe := GameState.equipe_active
	if equipe == null or not equipe.est_en_chemin():
		return
	var ancre := _ancre_de_l_equipe(equipe)
	var vise := false
	if lieu != null:
		vise = Voyage.viser_un_lieu(equipe, ancre, lieu, region)
	elif porte != null:
		vise = Voyage.viser_une_porte(equipe, ancre, porte, region)
	if not vise:
		return
	# Le but précédent s'efface : un lieu et une porte ne vont jamais ensemble (voir Voyage._viser). Les laisser
	# tous les deux levés ferait dire au panneau « En route vers la porte … » alors que la route mène ailleurs.
	_voyage_destination = lieu
	_voyage_porte = porte
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	# La ligne va au journal, mais le journal ne s'affiche qu'à l'étape suivante (voir continuer_la_route) : un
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
	# Les fonds de combat de la région (FicheRegion.backgrounds_combat), comme un étage de donjon a les siens.
	# La capture de l'écran ne sert que de repli : sur une embuscade en pleine carte, elle ne donne aucun fond.
	GameState.fonds_combat_niveau = []
	if region != null and not region.backgrounds_combat.is_empty():
		GameState.fonds_combat_niveau.assign(region.backgrounds_combat)
	else:
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image != null:
			GameState.fond_combat_texture = ImageTexture.create_from_image(image)
	GameState.sauvegarder_partie()
	GameState.lancer_combat(rencontre, GameConstants.WORLDMAP, ButinDuCombat.d_une_rencontre(table), surprise_possible, fuite_possible)


## Le voyage se fait par étapes : chacune fait avancer l'horloge et la fatigue de ses propres heures, puis
## tire ses événements à cette heure-là — le combat a donc lieu en chemin et non à l'arrivée. Entre deux
## étapes, on peut camper : le voyage reprend où il en était.
##
## Deux portes, un seul chemin : `voyager_vers` fait le trajet d'une traite, `commencer_le_voyage` /
## `continuer_la_route` le font étape par étape pour l'écran. Les deux passent par `_faire_une_etape`.
func voyager_vers(destination: FicheSite) -> Dictionary:
	var depart := GameState.site_actuel
	if depart == null or destination == null or depart == destination:
		return {}
	if not DefinitionsSites.peut_aller(depart, destination):
		return {}
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return {}

	var lignes: Array[String] = []
	var or_gagne := 0
	var combat: FicheRencontre = null
	# L'embuscade et la fuite du combat qui va partir, lues sur l'étape qui l'a déclenché (voir _faire_une_etape).
	var surprise_possible := true
	var fuite_possible := true
	_commencer_le_voyage(destination)
	while combat == null:
		var etape := _faire_une_etape()
		lignes.append_array(etape["logs"])
		or_gagne += int(etape["or"])
		combat = etape["combat"]
		surprise_possible = bool(etape.get("surprise_possible", true))
		fuite_possible = bool(etape.get("fuite_possible", true))
		if etape["arrive"] or combat != null:
			break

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
	# Un trajet vers une porte se reprend comme un autre : la porte est citée par son identifiant sur l'équipe
	# (`voyage_porte_id`) ; si la fiche a changé entre deux parties, on lâche le trajet.
	if not equipe.voyage_porte_id.is_empty():
		var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
		if porte == null:
			Voyage.terminer(equipe)
			return
		_voyage_porte = porte
		_voyage_destination = null
		_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
		_voyage_lignes = [Traduction.texte("CARTE_REPRENDRE_LE_TRAJET_EN_COURS_TEXT_EMPTY") % [
			porte.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		return
	var destination := DefinitionsSites.get_site(equipe.voyage_arrivee)
	if destination == null:
		Voyage.terminer(equipe)
		return
	_voyage_destination = destination
	_voyage_heures_restantes = Voyage.get_heures_restantes(equipe, region)
	_voyage_lignes = [Traduction.texte("CARTE_REPRENDRE_LE_TRAJET_EN_COURS_TEXT_ROUTE_VERS") % [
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
		_voyage_destination = destination
		_voyage_porte = null
		_voyage_heures_restantes = (
			region.get_heures(porte.depart.distance_to(destination.position_carte)) if region != null else 0.0
		)
		Voyage.commencer_depuis_un_point(GameState.equipe_active, porte.depart, destination)
		_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_DEPUIS") % [
			porte.nom, destination.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
		]]
		site_selectionne = null
		continuer_la_route()
		return
	if depart == null or depart == destination:
		return
	if not DefinitionsSites.peut_aller(depart, destination):
		return
	var blocage := _blocage_de_charge()
	if not blocage.is_empty():
		_afficher_journal([blocage])
		return
	_commencer_le_voyage(destination)
	continuer_la_route()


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
	# Le moteur refuse une route de zéro pixel (voir Voyage.commencer_vers_porte) : si l'on est déjà sur la
	# porte, le geste juste est de la franchir. L'écran ne modifie rien avant de savoir que le trajet a
	# commencé, sinon il garderait un drapeau pour une route qui n'existe pas.
	if not Voyage.commencer_vers_porte(GameState.equipe_active, depuis, liaison):
		_demander_le_passage()
		return
	_voyage_porte = liaison
	_voyage_destination = null
	_voyage_heures_restantes = region.get_heures(depuis.distance_to(liaison.depart)) if region != null else 0.0
	_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_VERS_LA_PORTE_TEXT") % [
		liaison.nom, Voyage.get_texte_duree(_voyage_heures_restantes)
	]]
	porte_selectionnee = null
	continuer_la_route()


## Continuer la route : une étape de plus (c'est ce que fait le bouton « Voyager » pendant un voyage).
## « Camper » reste à côté, et le voyage attend là où il en est.
##
## ⚠️ AVANT de consommer l'étape : si des effets NÉFASTES comptés en tours vont s'achever pendant ces heures
## de marche — une étape vaut 60 × heures / MINUTES_PAR_ROUND tours, soit 240 pour quatre heures — et frapper
## leurs porteurs, le joueur en est prévenu, effet par effet et tour restant par tour restant. Rien n'avance
## tant qu'il n'a pas confirmé (voir _on_avertissement_de_route_confirme).
func continuer_la_route() -> void:
	# Un trajet vers une porte n'a pas de `_voyage_destination` (une porte n'est pas un FicheSite) : s'arrêter à
	# lui seul ferait qu'on ne marcherait jamais vers une porte.
	if _voyage_destination == null and _voyage_porte == null:
		return
	var heures_prochaine := minf(GameConstants.HEURES_PAR_ETAPE, _voyage_heures_restantes)
	if heures_prochaine > 0.0 and dialogue_avertissement != null:
		var avertissements := GameState.get_avertissement_des_effets_en_tours(heures_prochaine)
		if not avertissements.is_empty():
			_demander_l_avertissement_des_effets(avertissements)
			return
	_continuer_la_route_confirmee()


## La question des effets qui vont s'achever en route : une phrase par (effet, personnage), et « Continuer la
## route » pour acquiescer (le bouton d'annulation rend la main sans avoir marché).
func _demander_l_avertissement_des_effets(lignes: Array[String]) -> void:
	if dialogue_avertissement == null:
		return
	dialogue_avertissement.dialog_text = "\n".join(PackedStringArray(lignes))
	dialogue_avertissement.popup_centered()


func _on_avertissement_de_route_confirme() -> void:
	_continuer_la_route_confirmee()


## L'étape elle-même, une fois le joueur d'accord.
func _continuer_la_route_confirmee() -> void:
	if _voyage_destination == null and _voyage_porte == null:
		return
	var etape := _faire_une_etape()
	var lignes: Array[String] = _voyage_lignes.duplicate()
	lignes.append_array(etape["logs"])
	if etape["arrive"]:
		# Deux arrivées, deux règles : sur un lieu, l'équipe s'y pose (le moteur le fait) ; sur une porte, elle
		# se tient dessus et l'on demande si l'on franchit.
		if not _arriver_a_la_porte(lignes):
			_arriver_a_destination(lignes)
	_afficher_journal(lignes)
	_voyage_lignes = lignes

	if etape["combat"] != null:
		# Un combat en chemin : on s'arrête là et il attend qu'on ait lu le journal, l'équipe restant en route.
		# Seule l'arrivée efface une route (voir Voyage.terminer et _arriver_a_destination).
		if etape["arrive"]:
			# On arrive quand même : si le trajet menait à une porte, l'équipe s'y tient, le combat est proposé
			# par-dessus et le journal raconte les deux. Sinon, c'est la fin du trajet ordinaire.
			if not _arriver_a_la_porte(lignes):
				_fin_du_voyage()
			else:
				_afficher_journal(lignes)
		_proposer_le_combat(
			etape["combat"],
			bool(etape.get("surprise_possible", true)),
			bool(etape.get("fuite_possible", true))
		)
		return
	if etape["arrive"]:
		_fin_du_voyage()
		GameState.sauvegarder_partie()
	site_selectionne = null
	_rafraichir()


func _commencer_le_voyage(destination: FicheSite) -> void:
	_voyage_destination = destination
	_voyage_heures_restantes = Voyage.duree_heures(GameState.site_actuel, destination, region)
	# Le trajet s'inscrit sur l'équipe (PartyData), pas sur l'écran, ce qui permet de le reprendre (voir
	# _reprendre_le_trajet_en_cours). La distance en pixels de carte est la source ; le temps s'en déduit
	# (Voyage.get_heures_restantes).
	Voyage.commencer(GameState.equipe_active, GameState.site_actuel, destination)
	_voyage_lignes = [Traduction.texte("CARTE_COMMENCER_LE_VOYAGE_TEXT_DEPART_VERS") % [
		destination.nom, GameState.temps.get_heure_texte(), Voyage.get_texte_duree(_voyage_heures_restantes)
	]]


func _fin_du_voyage() -> void:
	_voyage_destination = null
	# Le trajet vers une porte compte aussi : sans ce nettoyage, le drapeau restait levé après l'arrivée et
	# l'écran croyait encore une route en cours — panneau sur « En route vers la porte… », bouton sur
	# « Continuer la route », et cliquer un lieu ne changeait plus rien.
	_voyage_porte = null
	_voyage_heures_restantes = 0.0
	_voyage_lignes = []
	# Et les états d'une embuscade ne survivent pas au trajet qu'ils accompagnaient.
	_statuts_du_combat.clear()


## Qui ramasse un objet trouvé en chemin : la règle vit dans le moteur (`GameState.distribuer_objet_trouve`),
## pas ici — la traversée d'une porte fait trouver des objets elle aussi. L'écran ne fait qu'écrire la ligne
## que le moteur lui rend.
func _ranger_un_objet_trouve(objet: FicheItem, membres: Array[FicheEntite], logs: Array[String]) -> void:
	var ligne := GameState.distribuer_objet_trouve(objet, membres)
	if not ligne.is_empty():
		logs.append(ligne)


## Une étape : le temps passe, la fatigue monte, les événements sont jugés à cette heure-là, et l'or et les
## objets sont rangés ici (la bourse de la guilde).
## Rend `{ "logs", "or", "combat", "arrive" }`.
func _faire_une_etape() -> Dictionary:
	var logs: Array[String] = []
	var resultat := {"logs": logs, "or": 0, "combat": null, "arrive": false, "surprise_possible": true, "fuite_possible": true}
	# Un trajet vers une porte n'a pas de `_voyage_destination` : c'est `_voyage_porte` qui le porte (et après
	# une reprise, l'équipe — voir _reprendre_le_trajet_en_cours). Sans les deux, on croirait le voyage terminé
	# avant d'avoir fait un pas.
	if (_voyage_destination == null and _voyage_porte == null) or _voyage_heures_restantes <= 0.0:
		resultat["arrive"] = true
		return resultat

	var heures := minf(GameConstants.HEURES_PAR_ETAPE, _voyage_heures_restantes)
	# L'étape s'inscrit sur l'équipe, en pixels de carte : le temps restant s'en déduit (la distance est la
	# source, voir PartyData), ce qui rend une route reprenable. Sans équipe active, on retombe sur le décompte
	# d'heures, qui suffit à finir le trajet.
	if GameState.equipe_active != null:
		_voyage_heures_restantes = Voyage.avancer(GameState.equipe_active, heures, region)
	else:
		_voyage_heures_restantes = maxf(0.0, _voyage_heures_restantes - heures)
	logs.append(Traduction.texte("CARTE_ETAPE_TEXT_MARCHE") % [
		Voyage.get_texte_duree(heures),
		"" if _voyage_heures_restantes <= 0.0 else Traduction.texte("CARTE_ETAPE_TEXT_ENCORE") % Voyage.get_texte_duree(_voyage_heures_restantes)
	])

	var membres: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		membres = GameState.equipe_active.membres

	# Le voyage fait avancer l'horloge — et la nuit tombe peut-être en route. Marcher fatigue
	# aussi : le rythme de la route est une donnée (Fatigue.PAR_HEURE_ROUTE).
	var heures_de_nuit := Voyage.get_heures_de_nuit(heures, GameState.temps)
	var fatigue_avant := GameState.get_nom_fatigue_equipe()
	# La marche USE ses heures comme des tours de jeu (60 par heure, voir FicheEntite.tours_de_duree) : les
	# effets à durée en tours s'achèvent en chemin et leurs tics tombent — leurs lignes vont au journal.
	var aubes := GameState.avancer_le_temps(
		heures, Fatigue.PAR_HEURE_ROUTE, FicheEntite.tours_de_duree(heures)
	)
	for ligne_du_temps in GameState.journal_du_temps:
		if not str(ligne_du_temps).strip_edges().is_empty():
			logs.append(str(ligne_du_temps))
	if heures_de_nuit > 0.0:
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_HEURES_DE_NUIT") % Voyage.get_texte_duree(heures_de_nuit))
	if aubes > 0:
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_AUBES"))
	if GameState.get_nom_fatigue_equipe() != fatigue_avant:
		var palier := GameState.get_palier_fatigue_equipe()
		logs.append(Traduction.texte("PARTIE_REGION_TEXT_FATIGUE") % [palier.nom, palier.description])

	# Les événements de cette étape, jugés à l'heure qu'il est sur la route : c'est ce qui donne son sens au
	# combat en chemin, et la nuit compte pour de bon.
	var table_rencontree: FicheRencontre = null
	var or_gagne := 0
	# Les événements programmés de cette étape : s'il n'en vient aucun, la table des événements automatiques
	# s'en mêle (voir « LA ROUTE CALME » plus bas).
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
		# La route calme : il ne s'est rien passé sur cette étape, alors la table des événements automatiques
		# s'en mêle — une cueillette, une chasse, une récolte… Un seul jet pour l'étape, le meilleur du groupe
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
		# « Rien ne se passe » est une réponse en soi : chaque étape doit pouvoir se lire.
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_ROUTE_CALME"))
	else:
		logs.append(Traduction.texte("CARTE_ETAPE_TEXT_SINON"))

	resultat["logs"] = logs
	resultat["or"] = or_gagne
	resultat["combat"] = table_rencontree
	resultat["arrive"] = _voyage_heures_restantes <= 0.0
	return resultat


## L'arrivée sur une porte : l'équipe se tient désormais sur elle (voir PartyData.porte_id), plus à aucun
## lieu, et l'on demande si l'on franchit. C'est le pendant de `_arriver_a_destination` pour un trajet vers un
## lieu.
##
## Rend FAUX quand ce trajet ne menait pas à une porte : l'appelant fait alors l'arrivée ordinaire.
func _arriver_a_la_porte(lignes: Array[String]) -> bool:
	var equipe := GameState.equipe_active
	if equipe == null or equipe.voyage_porte_id.is_empty():
		return false
	var porte := DefinitionsRegions.get_liaison(region, equipe.voyage_porte_id)
	# On se pose sur la porte et plus à aucun lieu : `site_actuel` reste vide, donc « Entrer » n'a rien à
	# proposer et aucun service ne s'ouvre.
	equipe.porte_id = equipe.voyage_porte_id
	Voyage.terminer(equipe)
	# Se tenir sur une porte, c'est être sur la carte (voir PartyData.sur_la_carte) : la position de l'équipe
	# n'est plus un lieu mais un point de la région, et une sauvegarde faite ici doit y ramener.
	equipe.sur_la_carte = true
	GameState.site_actuel = null
	_fin_du_voyage()
	if porte != null:
		lignes.append(Traduction.texte("CARTE_ARRIVER_A_LA_PORTE_TEXT") % [porte.nom, GameState.temps.get_texte()])
		_demander_le_passage()
	return true


## L'ARRIVÉE : l'équipe ET l'écran sont au lieu voulu, et on le dit.
func _arriver_a_destination(logs: Array[String]) -> void:
	var destination := _voyage_destination
	if destination == null:
		return
	GameState.site_actuel = destination
	GameState.definir_site_equipe(GameState.equipe_active, destination)
	# Arriver à un lieu, c'est ne plus être sur une porte : on relève l'ancre de l'équipe (voir
	# PartyData.porte_id), sinon elle serait dessinée sur la porte qu'elle a quittée.
	if GameState.equipe_active != null:
		GameState.equipe_active.porte_id = ""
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
## (« Entrer dans … » sur le lieu où l'on se tient, « Voyager vers … » ailleurs), J le journal des quêtes,
## Échap revient au hub. Toutes ces touches viennent de `Touches` — aucune n'est écrite en dur ici.
func _unhandled_input(evenement: InputEvent) -> void:
	# Un combat en attente ne laisse rien passer : ni les fiches, ni E, ni C, ni J, ni Échap — le pendant
	# clavier de _rafraichir.
	if _combat_en_attente != null:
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
		# La touche suit le bouton d'action, et non `voyager_vers` : elle fait une étape, propose le combat comme
		# la souris, et entre aussi quand on se tient sur le lieu visé (voir _on_bouton_action_presse).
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
