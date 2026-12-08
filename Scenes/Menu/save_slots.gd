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
			label_titre.text = "Copier une sauvegarde"
		else:
			label_titre.text = "Nouvelle partie" if mode == Mode.NOUVELLE_PARTIE else "Charger une partie"

	if label_aide == null:
		return

	if _copie_en_cours:
		label_aide.text = "Copie de « %s » (slot %d). Clique sur « Coller ici » dans le slot de destination, ou « Retour » pour annuler." % [
			_nom_slot(_slot_source_copie), _slot_source_copie
		]
		_afficher_aide(COULEUR_AIDE)
		return

	if not _message.is_empty():
		label_aide.text = _message
		_afficher_aide(COULEUR_SUCCES)
		return

	if mode == Mode.NOUVELLE_PARTIE:
		label_aide.text = "Choisis un slot pour ta nouvelle partie. Écraser un slot occupé demandera une confirmation."
		_afficher_aide(COULEUR_AIDE)
		return

	var nb := _nombre_slots_occupes()
	if nb == 0:
		label_aide.text = "Aucune sauvegarde pour le moment. Utilise « Nouvelle partie » pour en créer une."
	else:
		label_aide.text = "%d sauvegarde(s) sur %d slots. Clique sur un slot pour reprendre la partie." % [nb, GameState.NB_SLOTS]
		# ⭐ Et on dit POURQUOI une ligne de plus est apparue sous un slot : sans cette phrase, la
		# « ↳ Sauvegarde automatique » ressemble à un dixième slot.
		if _a_une_autosave():
			label_aide.text += " La ligne « ↳ Sauvegarde automatique » reprend au dernier passage du jeu, sans toucher la sauvegarde."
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
		# ⭐⭐⭐ ET LA SAUVEGARDE AUTOMATIQUE, JUSTE SOUS SON SLOT (voir _creer_ligne_autosave). ⚠️ Pas
		# pendant une copie : les lignes servent alors à choisir la destination, et une ligne de plus
		# rendrait le choix ambigu.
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
		bouton_coller.text = "Source" if est_source else "Coller ici"
		bouton_coller.disabled = est_source
		if not est_source:
			bouton_coller.pressed.connect(_on_coller_pressed.bind(slot))
		ligne.add_child(bouton_coller)
		return ligne

	# Copier
	var bouton_copier := Button.new()
	bouton_copier.custom_minimum_size = Vector2(110, 0)
	bouton_copier.focus_mode = Control.FOCUS_NONE
	bouton_copier.text = "Copier"
	bouton_copier.tooltip_text = "Copier cette sauvegarde vers un autre slot"
	bouton_copier.disabled = not existe
	bouton_copier.pressed.connect(_on_copier_pressed.bind(slot))
	ligne.add_child(bouton_copier)

	# Renommer
	var bouton_renommer := Button.new()
	bouton_renommer.custom_minimum_size = Vector2(150, 0)
	bouton_renommer.focus_mode = Control.FOCUS_NONE
	bouton_renommer.text = "Renommer"
	bouton_renommer.disabled = not existe
	bouton_renommer.pressed.connect(_on_renommer_pressed.bind(slot))
	ligne.add_child(bouton_renommer)

	# Supprimer
	var bouton_supprimer := Button.new()
	bouton_supprimer.custom_minimum_size = Vector2(150, 0)
	bouton_supprimer.focus_mode = Control.FOCUS_NONE
	bouton_supprimer.text = "Supprimer"
	bouton_supprimer.disabled = not existe
	bouton_supprimer.add_theme_color_override("font_color", COULEUR_SUPPRIMER)
	bouton_supprimer.pressed.connect(_on_supprimer_pressed.bind(slot))
	ligne.add_child(bouton_supprimer)

	return ligne


## ⭐⭐⭐ LA LIGNE DE LA SAUVEGARDE AUTOMATIQUE D'UN SLOT (voir GameState.chemin_autosave). Elle ne paraît
## que s'il y en a une, c'est-à-dire dans une partie en mode MANUEL : en hardcore, c'est le slot lui-même
## qui est réécrit à chaque passage du jeu, et cette ligne n'aurait rien de plus à dire.
##
## ⚠️⚠️ ELLE EST INDENTÉE SOUS SON SLOT, et son texte dit ce qui se passe : reprendre une autosave ne touche
## PAS la sauvegarde du joueur, qui ne bouge que sur « Sauvegarder ». Un « Reprendre » posé à côté d'un
## bouton de slot, sans cette phrase, ferait craindre d'écraser la partie — c'est justement l'inverse.
func _creer_ligne_autosave(infos: Dictionary) -> HBoxContainer:
	var slot: int = infos.slot
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	# Le décalage : la ligne doit se lire COMME UNE SUITE du slot au-dessus, pas comme un dixième slot.
	var marge := Control.new()
	marge.custom_minimum_size = Vector2(34, 0)
	ligne.add_child(marge)

	var explication := "Ce que le jeu a écrit tout seul (début de combat, changement d'écran, fouille…).\nReprendre ne touche pas ta sauvegarde : elle ne bouge que sur « Sauvegarder »."

	var bouton_auto := Button.new()
	bouton_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton_auto.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton_auto.focus_mode = Control.FOCUS_NONE
	bouton_auto.text = "↳ Sauvegarde automatique  ·  %s" % infos.autosave_date_texte
	bouton_auto.tooltip_text = explication
	bouton_auto.pressed.connect(_on_autosave_pressed.bind(slot))
	ligne.add_child(bouton_auto)

	var bouton_reprendre := Button.new()
	bouton_reprendre.custom_minimum_size = Vector2(150, 0)
	bouton_reprendre.focus_mode = Control.FOCUS_NONE
	bouton_reprendre.text = "Reprendre"
	bouton_reprendre.tooltip_text = explication
	bouton_reprendre.pressed.connect(_on_autosave_pressed.bind(slot))
	ligne.add_child(bouton_reprendre)

	return ligne


## Reprendre la sauvegarde automatique d'un slot : on CHARGE son état, mais le slot du joueur reste le sien
## (voir GameState.charger_partie, qui ne change pas `slot_actuel`). On repart ensuite là où le jeu s'était
## arrêté, exactement comme après un chargement normal.
func _on_autosave_pressed(slot: int) -> void:
	if not GameState.charger_partie(slot, true):
		return
	get_tree().change_scene_to_file(_scene_de_reprise())


func _texte_slot(infos: Dictionary) -> String:
	var slot: int = infos.slot
	if not infos.existe:
		return "Slot %d - (vide)" % slot
	# ⭐⭐⭐ LE MODE EST ÉCRIT SUR LA LIGNE (demande de l'auteur) : c'est la seule chose qui change la façon
	# de jouer de cette partie-là — en MANUEL, il faut penser à sauvegarder soi-même, et une mort renvoie à
	# la dernière sauvegarde. Le mot vient de GameConstants.get_nom_mode, jamais d'ici.
	return "Slot %d - %s  ·  %s  ·  %d persos (niv. %d)  ·  %d po  ·  %s" % [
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
		return "Slot libre"
	var texte := "Équipe active : %s\nDernière sauvegarde : %s\nMode de sauvegarde : %s" % [
		infos.resume_equipe if not String(infos.resume_equipe).is_empty() else "aucune",
		infos.date_texte,
		GameConstants.get_nom_mode(infos.mode)
	]
	if infos.mode == GameConstants.ModeSauvegarde.MANUEL:
		texte += "\nLe jeu n'écrit dans ce slot que sur « Sauvegarder » (taverne, menu de camp)."
	if infos.autosave:
		texte += "\nSauvegarde automatique disponible sous ce slot (↳)."
	return texte


func _nom_slot(slot: int) -> String:
	for infos in _infos_slots:
		if infos.slot == slot:
			return infos.nom if infos.existe else "Slot %d" % slot
	return "Slot %d" % slot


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
	_dialogue_renommer.title = "Renommer la sauvegarde"
	_dialogue_renommer.ok_button_text = "Renommer"
	_dialogue_renommer.cancel_button_text = "Annuler"
	_champ_nom = LineEdit.new()
	_champ_nom.max_length = GameState.LONGUEUR_NOM_MAX
	_champ_nom.custom_minimum_size = Vector2(420, 0)
	_dialogue_renommer.add_child(_champ_nom)
	_dialogue_renommer.register_text_enter(_champ_nom)
	_dialogue_renommer.confirmed.connect(_on_renommer_confirme)
	add_child(_dialogue_renommer)

	_dialogue_confirmation = ConfirmationDialog.new()
	_dialogue_confirmation.ok_button_text = "Confirmer"
	_dialogue_confirmation.cancel_button_text = "Annuler"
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
			"Écraser la sauvegarde",
			"Le slot %d contient déjà « %s ».\n\nCette sauvegarde sera définitivement écrasée par la nouvelle partie. Continuer ?" % [slot, _nom_slot(slot)]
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


## ⭐⭐⭐ OÙ L'ON REPREND UNE PARTIE — ET C'EST LA RÈGLE DU MOTEUR, PAS UNE SECONDE RÈGLE ICI (défaut signalé
## par l'auteur : « si mon équipe est en chemin, en chargeant depuis le slot je me retrouve en ville, alors
## que par l'autosave je suis bien sur la carte »).
##
## ⚠️⚠️ CE QUI S'ÉTAIT PASSÉ : la reprise ne connaissait QUE le donjon et renvoyait tout le reste en ville —
## une règle ancienne, restée là quand le hub recevait la sienne (voir GameState.scene_pour_equipe, où elle
## vit désormais). Deux copies d'une même règle, deux comportements : un bug qui revient par la porte de
## derrière. Il n'y a plus qu'une réponse possible, celle du moteur.
##
## ⚠️ Le seul ajout d'ici est la question de la REPRISE : on ne rouvre pas une partie dans une équipe qu'on
## n'a pas — sans personne à jouer, on revient en ville.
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
			"Écraser la sauvegarde",
			"Le slot %d contient déjà « %s ».\n\nIl sera écrasé par la copie du slot %d. Continuer ?" % [slot, _nom_slot(slot), _slot_source_copie]
		)
	else:
		_copier_vers(slot)


func _copier_vers(destination: int) -> void:
	var reussi := GameState.copier_sauvegarde(_slot_source_copie, destination)
	_copie_en_cours = false
	_slot_source_copie = 0
	_rafraichir()
	if reussi:
		_message = "Copie effectuée : le slot %d contient maintenant « %s »." % [destination, _nom_slot(destination)]
	else:
		_message = "La copie a échoué."
	_actualiser_entete()


## --- RENOMMER ---

func _on_renommer_pressed(slot: int) -> void:
	_message = ""
	_slot_en_attente = slot
	_champ_nom.text = _nom_slot(slot)
	_dialogue_renommer.dialog_text = "Nouveau nom pour le slot %d :" % slot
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
		"Supprimer la sauvegarde",
		"La sauvegarde « %s » (slot %d) sera définitivement supprimée.\n\nContinuer ?" % [_nom_slot(slot), slot]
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
