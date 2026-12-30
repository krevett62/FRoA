extends Control

@onready var bouton_charger: Button = find_child("LoadGame", true, false)

func _ready() -> void:
	# La musique du menu (configuration du jeu, voir `ConfigurationPartie.musique_menu`). Les écrans options et
	# emplacements de sauvegarde la redemandent : même flux, elle ne redémarre pas.
	Son.jouer_musique(ConfigurationPartie.get_active().musique_menu)
	# Rien à charger s'il n'existe aucune sauvegarde
	if bouton_charger != null:
		bouton_charger.disabled = GameState.trouver_slot_le_plus_recent() == GameState.SLOT_AUCUN


func _on_bouton_NewGame_pressed() -> void:
	SaveSlots.mode_demande = SaveSlots.Mode.NOUVELLE_PARTIE
	get_tree().change_scene_to_file(GameConstants.SAVE_SLOTS)


func _on_bouton_LoadGame_pressed() -> void:
	SaveSlots.mode_demande = SaveSlots.Mode.CHARGER
	get_tree().change_scene_to_file(GameConstants.SAVE_SLOTS)


func _on_bouton_Options_pressed() -> void:
	get_tree().change_scene_to_file(GameConstants.OPTIONS)


func _on_bouton_Quitter_pressed() -> void:
	get_tree().quit()
