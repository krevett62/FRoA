class_name SaveSlots
extends Control

## Écran de gestion des sauvegardes : liste des slots, chargement, création,
## renommage, copie et suppression. Sert aussi bien au menu principal qu'à la reprise.

enum Mode {
	CHARGER, # On reprend une partie existante
	NOUVELLE_PARTIE # On choisit un slot pour démarrer une partie neuve
}

## Renseigné par le menu principal juste avant de changer de scène
static var mode_demande: Mode = Mode.CHARGER

const COULEUR_TITRE := Color(1, 1, 0)
const COULEUR_AIDE := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_SLOT_VIDE := Color(0.62, 0.62, 0.68)
const COULEUR_SUPPRIMER := Color(1.0, 0.55, 0.5)

@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_aide: Label = find_child("LabelAide", true, false)
@onready var liste_slots: VBoxContainer = find_child("ListeSlots", true, false)

var mode: Mode = Mode.CHARGER

# Infos des slots, relues une seule fois par rafraîchissement (le disque est sollicité)
var _infos_slots: Array[Dictionary] = []
# Message de retour affiché dans la ligne d'aide (ex. après une copie)
var _message: String = ""
# Copie en cours : on choisit le slot de destination
var _copie_en_cours: bool = false
var _slot_source_copie: int = 0

# Dialogues créés dans le code (textes dynamiques selon le slot visé)
var _dialogue_renommer: ConfirmationDialog
var _champ_nom: LineEdit
var _dialogue_confirmation: ConfirmationDialog
var _slot_en_attente: int = 0
var _action_en_attente: String = "" # "ecraser", "copier" ou "supprimer"


func _ready() -> void:
	# La musique du menu continue (même flux que `menu_principal.gd`).
	Son.jouer_musique(ConfigurationPartie.get_active().musique_menu)
	mode = mode_demande
	_construire_dialogues()
	_rafraichir()


## ==============================================================================
## RAFRAÎCHISSEMENT DE L'INTERFACE
## ==============================================================================

func _rafraichir() -> void:
	_infos_slots = GameState.lister_sauvegardes()
	_actualiser_entete()
	_construire_liste()


func _actualiser_entete() -> void:
	if label_titre != null:
		if _copie_en_cours:
			label_titre.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TITLE_COPIE_EN_COURS")
		else:
			label_titre.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TITLE_SINON") if mode == Mode.NOUVELLE_PARTIE else Traduction.texte("COMMON_CHARGER_UNE_PARTIE_TEXT")

	if label_aide == null:
		return

	if _copie_en_cours:
		label_aide.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TEXT_COPIE_EN_COURS") % [
			_nom_slot(_slot_source_copie), _slot_source_copie
		]
		_afficher_aide(COULEUR_AIDE)
		return

	if not _message.is_empty():
		label_aide.text = _message
		_afficher_aide(COULEUR_SUCCES)
		return

	if mode == Mode.NOUVELLE_PARTIE:
		label_aide.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TEXT_NOUVELLE_PARTIE")
		_afficher_aide(COULEUR_AIDE)
		return

	var nb := _nombre_slots_occupes()
	if nb == 0:
		label_aide.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TEXT_AUCUNE_SAUVEGARDE")
	else:
		label_aide.text = Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TEXT_SAUVEGARDE_SLOTS") % [nb, GameState.NB_SLOTS]
		# On dit POURQUOI une ligne de plus est apparue sous un slot : sans cette phrase, la
		# « ↳ Sauvegarde automatique » ressemble à un dixième slot.
		if _a_une_autosave():
			label_aide.text += Traduction.texte("SAUVEGARDE_ACTUALISER_ENTETE_TEXT_NOTE")
	_afficher_aide(COULEUR_AIDE)


## Y a-t-il au moins une sauvegarde automatique à proposer ? (Uniquement en mode manuel, voir GameState.)
func _a_une_autosave() -> bool:
	for infos in _infos_slots:
		if infos.existe and infos.autosave:
			return true
	return false


func _afficher_aide(couleur: Color) -> void:
	label_aide.add_theme_color_override("font_color", couleur)


func _construire_liste() -> void:
	if liste_slots == null:
		return

	for enfant in liste_slots.get_children():
		liste_slots.remove_child(enfant)
		enfant.queue_free()

	for infos in _infos_slots:
		liste_slots.add_child(_creer_ligne_slot(infos))
		# La sauvegarde automatique, juste sous son slot (voir _creer_ligne_autosave). Pas pendant une
		# copie : les lignes servent alors à choisir la destination, et une ligne de plus rendrait le
		# choix ambigu.
		if infos.existe and infos.autosave and not _copie_en_cours:
			liste_slots.add_child(_creer_ligne_autosave(infos))


func _creer_ligne_slot(infos: Dictionary) -> HBoxContainer:
	var slot: int = infos.slot
	var existe: bool = infos.existe
	var est_source: bool = _copie_en_cours and slot == _slot_source_copie

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	# Bouton principal : le contenu du slot
	var bouton_slot := Button.new()
	bouton_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_slot.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton_slot.focus_mode = Control.FOCUS_NONE
	bouton_slot.text = _texte_slot(infos)
	bouton_slot.tooltip_text = _info_bulle_slot(infos)
	if not existe:
		bouton_slot.add_theme_color_override("font_color", COULEUR_SLOT_VIDE)
		bouton_slot.add_theme_color_override("font_hover_color", COULEUR_SLOT_VIDE)

	if est_source:
		bouton_slot.disabled = true
	elif _copie_en_cours:
		# Pendant une copie, la ligne sert à choisir la destination
		bouton_slot.pressed.connect(_on_coller_pressed.bind(slot))
	else:
		if not existe:
			# En mode "charger", un slot vide n'est pas cliquable
			bouton_slot.disabled = (mode == Mode.CHARGER)
		if existe or mode == Mode.NOUVELLE_PARTIE:
			bouton_slot.pressed.connect(_on_slot_pressed.bind(slot, existe))
	ligne.add_child(bouton_slot)

	if _copie_en_cours:
		var bouton_coller := Button.new()
		bouton_coller.custom_minimum_size = Vector2(150, 0)
		bouton_coller.focus_mode = Control.FOCUS_NONE
		bouton_coller.text = Traduction.texte("SAUVEGARDE_LIGNE_SLOT_TEXT_SOURCE") if est_source else Traduction.texte("SAUVEGARDE_LIGNE_SLOT_TEXT_COLLER_ICI")
		bouton_coller.disabled = est_source
		if not est_source:
			bouton_coller.pressed.connect(_on_coller_pressed.bind(slot))
		ligne.add_child(bouton_coller)
		return ligne

	# Copier
	var bouton_copier := Button.new()
	bouton_copier.custom_minimum_size = Vector2(110, 0)
	bouton_copier.focus_mode = Control.FOCUS_NONE
	bouton_copier.text = Traduction.texte("COMMON_COPIER_TEXT")
	bouton_copier.tooltip_text = Traduction.texte("SAUVEGARDE_LIGNE_SLOT_TIP")
	bouton_copier.disabled = not existe
	bouton_copier.pressed.connect(_on_copier_pressed.bind(slot))
	ligne.add_child(bouton_copier)

	# Renommer
	var bouton_renommer := Button.new()
	bouton_renommer.custom_minimum_size = Vector2(150, 0)
	bouton_renommer.focus_mode = Control.FOCUS_NONE
	bouton_renommer.text = Traduction.texte("COMMON_RENOMMER_TEXT")
	bouton_renommer.disabled = not existe
	bouton_renommer.pressed.connect(_on_renommer_pressed.bind(slot))
	ligne.add_child(bouton_renommer)

	# Supprimer
	var bouton_supprimer := Button.new()
	bouton_supprimer.custom_minimum_size = Vector2(150, 0)
	bouton_supprimer.focus_mode = Control.FOCUS_NONE
	bouton_supprimer.text = Traduction.texte("COMMON_SUPPRIMER_TEXT")
	bouton_supprimer.disabled = not existe
	bouton_supprimer.add_theme_color_override("font_color", COULEUR_SUPPRIMER)
	bouton_supprimer.pressed.connect(_on_supprimer_pressed.bind(slot))
	ligne.add_child(bouton_supprimer)

	return ligne


## La ligne de la sauvegarde automatique d'un slot (voir GameState.chemin_autosave). Elle ne paraît que
## s'il y en a une, c'est-à-dire en mode MANUEL : en hardcore, c'est le slot lui-même qui est réécrit à
## chaque passage du jeu.
##
## Elle est INDENTÉE sous son slot, et son texte dit ce qui se passe : reprendre une autosave ne touche PAS
## la sauvegarde du joueur, qui ne bouge que sur « Sauvegarder ».
func _creer_ligne_autosave(infos: Dictionary) -> HBoxContainer:
	var slot: int = infos.slot
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	# Le décalage : la ligne doit se lire COMME UNE SUITE du slot au-dessus, pas comme un dixième slot.
	var marge := Control.new()
	marge.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(marge)

	var explication := Traduction.texte("SAUVEGARDE_LIGNE_AUTOSAVE_TEXT_JEU_ECRIT")

	var bouton_auto := Button.new()
	bouton_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_auto.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton_auto.focus_mode = Control.FOCUS_NONE
	bouton_auto.text = Traduction.texte("SAUVEGARDE_LIGNE_AUTOSAVE_TEXT_SAUVEGARDE_AUTOMATIQ") % infos.autosave_date_texte
	bouton_auto.tooltip_text = explication
	bouton_auto.pressed.connect(_on_autosave_pressed.bind(slot))
	ligne.add_child(bouton_auto)

	var bouton_reprendre := Button.new()
	bouton_reprendre.custom_minimum_size = Vector2(150, 0)
	bouton_reprendre.focus_mode = Control.FOCUS_NONE
	bouton_reprendre.text = Traduction.texte("COMMON_REPRENDRE_TEXT")
	bouton_reprendre.tooltip_text = explication
	bouton_reprendre.pressed.connect(_on_autosave_pressed.bind(slot))
	ligne.add_child(bouton_reprendre)

	return ligne


## Reprendre la sauvegarde automatique d'un slot : on CHARGE son état, mais le slot du joueur reste le sien
## (voir GameState.charger_partie, qui ne change pas `slot_actuel`). On repart là où le jeu s'était arrêté.
func _on_autosave_pressed(slot: int) -> void:
	if not GameState.charger_partie(slot, true):
		return
	get_tree().change_scene_to_file(_scene_de_reprise())


func _texte_slot(infos: Dictionary) -> String:
	var slot: int = infos.slot
	if not infos.existe:
		return Traduction.texte("SAUVEGARDE_TEXTE_SLOT_TEXT_SLOT_VIDE") % slot
	# Le MODE est écrit sur la ligne : c'est ce qui change la façon de jouer de cette partie-là — en MANUEL,
	# il faut penser à sauvegarder soi-même, et une mort renvoie à la dernière sauvegarde. Le mot vient de
	# GameConstants.get_nom_mode, jamais d'ici.
	return Traduction.texte("SAUVEGARDE_TEXTE_SLOT_TEXT_SLOT_PERSOS") % [
		slot,
		infos.nom,
		infos.date_texte,
		infos.personnages,
		infos.niveau,
		infos.or,
		GameConstants.get_nom_mode(infos.mode)
	]


func _info_bulle_slot(infos: Dictionary) -> String:
	if not infos.existe:
		return Traduction.texte("SAUVEGARDE_INFO_BULLE_SLOT_TEXT_SLOT_LIBRE")
	var texte := Traduction.texte("SAUVEGARDE_INFO_BULLE_SLOT_TEXT_EQUIPE_ACTIVE") % [
		infos.resume_equipe if not String(infos.resume_equipe).is_empty() else Traduction.texte("COMMON_AUCUNE_MINUSCULE_TEXT"),
		infos.date_texte,
		GameConstants.get_nom_mode(infos.mode)
	]
	if infos.mode == GameConstants.ModeSauvegarde.MANUEL:
		texte += Traduction.texte("SAUVEGARDE_INFO_BULLE_SLOT_TEXT_MANUEL")
	if infos.autosave:
		texte += Traduction.texte("SAUVEGARDE_INFO_BULLE_SLOT_TEXT_NOTE")
	return texte


func _nom_slot(slot: int) -> String:
	for infos in _infos_slots:
		if infos.slot == slot:
			return infos.nom if infos.existe else Traduction.texte("SAUVEGARDE_NOM_SLOT_TEXT") % slot
	return Traduction.texte("SAUVEGARDE_NOM_SLOT_TEXT") % slot


func _nombre_slots_occupes() -> int:
	var nb := 0
	for infos in _infos_slots:
		if infos.existe:
			nb += 1
	return nb


## ==============================================================================
## DIALOGUES
## ==============================================================================

func _construire_dialogues() -> void:
	_dialogue_renommer = ConfirmationDialog.new()
	_dialogue_renommer.title = Traduction.texte("SAUVEGARDE_DIALOGUES_TEXT_RENOMMER_SAUVEGARDE")
	_dialogue_renommer.ok_button_text = Traduction.texte("COMMON_RENOMMER_TEXT")
	_dialogue_renommer.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = GameState.LONGUEUR_NOM_MAX
	_champ_nom.custom_minimum_size = Vector2(420, 0)
	_dialogue_renommer.add_child(_champ_nom)
	_dialogue_renommer.register_text_enter(_champ_nom)
	_dialogue_renommer.confirmed.connect(_on_renommer_confirme)
	add_child(_dialogue_renommer)

	_dialogue_confirmation = ConfirmationDialog.new()
	_dialogue_confirmation.ok_button_text = Traduction.texte("COMMON_CONFIRMER_TEXT")
	_dialogue_confirmation.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	_dialogue_confirmation.confirmed.connect(_on_confirmation_acceptee)
	add_child(_dialogue_confirmation)


func _demander_confirmation(action: String, slot: int, titre: String, texte: String) -> void:
	_action_en_attente = action
	_slot_en_attente = slot
	_dialogue_confirmation.title = titre
	_dialogue_confirmation.dialog_text = texte
	_dialogue_confirmation.popup_centered()


## ==============================================================================
## ACTIONS SUR LES SLOTS
## ==============================================================================

func _on_slot_pressed(slot: int, existe: bool) -> void:
	_message = ""
	if mode == Mode.CHARGER:
		_charger_slot(slot)
		return

	if existe:
		_demander_confirmation(
			"ecraser",
			slot,
			Traduction.texte("SAUVEGARDE_SLOT_TEXT_ECRASER_SAUVEGARDE"),
			Traduction.texte("SAUVEGARDE_SLOT_TEXT_SLOT_CONTIENT") % [slot, _nom_slot(slot)]
		)
	else:
		_creer_nouvelle_partie(slot)


func _charger_slot(slot: int) -> void:
	if not GameState.charger_partie(slot):
		return
	get_tree().change_scene_to_file(_scene_de_reprise())


func _creer_nouvelle_partie(slot: int) -> void:
	if not GameState.nouvelle_partie(slot):
		return
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)


## Où l'on reprend une partie : c'est la règle du MOTEUR (voir GameState.scene_pour_equipe), pas une seconde
## règle ici.
##
## Le seul ajout d'ici est la question de la REPRISE : on ne rouvre pas une partie dans une équipe qu'on n'a
## pas — sans personne à jouer, on revient en ville.
func _scene_de_reprise() -> String:
	var equipe := GameState.equipe_active
	if equipe == null or equipe.membres.is_empty():
		return GameConstants.TOWN_HUB
	return GameState.scene_pour_equipe(equipe)


## --- COPIE D'UN SLOT ---

func _on_copier_pressed(slot: int) -> void:
	_message = ""
	_copie_en_cours = true
	_slot_source_copie = slot
	_rafraichir()


func _on_coller_pressed(slot: int) -> void:
	if slot == _slot_source_copie:
		return

	var destination_occupee := false
	for infos in _infos_slots:
		if infos.slot == slot:
			destination_occupee = infos.existe
			break

	if destination_occupee:
		_demander_confirmation(
			"copier",
			slot,
			Traduction.texte("SAUVEGARDE_SLOT_TEXT_ECRASER_SAUVEGARDE"),
			Traduction.texte("SAUVEGARDE_COLLER_TEXT_SLOT_CONTIENT") % [slot, _nom_slot(slot), _slot_source_copie]
		)
	else:
		_copier_vers(slot)


func _copier_vers(destination: int) -> void:
	var reussi := GameState.copier_sauvegarde(_slot_source_copie, destination)
	_copie_en_cours = false
	_slot_source_copie = 0
	_rafraichir()
	if reussi:
		_message = Traduction.texte("SAUVEGARDE_COPIER_VERS_TEXT_REUSSI") % [destination, _nom_slot(destination)]
	else:
		_message = Traduction.texte("SAUVEGARDE_COPIER_VERS_TEXT_SINON")
	_actualiser_entete()


## --- RENOMMER ---

func _on_renommer_pressed(slot: int) -> void:
	_message = ""
	_slot_en_attente = slot
	_champ_nom.text = _nom_slot(slot)
	_dialogue_renommer.dialog_text = Traduction.texte("SAUVEGARDE_RENOMMER_TEXT") % slot
	_dialogue_renommer.popup_centered()
	_champ_nom.grab_focus()
	_champ_nom.select_all()


func _on_renommer_confirme() -> void:
	if GameState.renommer_sauvegarde(_slot_en_attente, _champ_nom.text):
		_rafraichir()


## --- SUPPRIMER ---

func _on_supprimer_pressed(slot: int) -> void:
	_message = ""
	_demander_confirmation(
		"supprimer",
		slot,
		Traduction.texte("SAUVEGARDE_SUPPRIMER_TEXT_SUPPRIMER_SAUVEGARDE"),
		Traduction.texte("SAUVEGARDE_SUPPRIMER_TEXT_SAUVEGARDE_SLOT") % [_nom_slot(slot), slot]
	)


func _on_confirmation_acceptee() -> void:
	var slot := _slot_en_attente
	var action := _action_en_attente
	_action_en_attente = ""
	match action:
		"ecraser":
			_creer_nouvelle_partie(slot)
		"copier":
			_copier_vers(slot)
		"supprimer":
			if GameState.supprimer_sauvegarde(slot):
				_rafraichir()


func _on_retour_pressed() -> void:
	# « Retour » annule d'abord une copie en cours
	if _copie_en_cours:
		_copie_en_cours = false
		_slot_source_copie = 0
		_message = ""
		_rafraichir()
		return

	get_tree().change_scene_to_file(GameConstants.MENU_PRINCIPAL)
