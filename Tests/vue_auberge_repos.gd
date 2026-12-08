extends Control

## LE HARNAIS DE L'AUBERGE POUR LE REPOS — POUR REGARDER CE QU'ELLE ANNONCE.
##
## ⭐⭐⭐ La ligne des services vient de `Repos.get_texte_services` : elle a changé avec le RÉGLAGE DE LA
## PARTIE (`Repos.get_type_de_repos` : au jet ou au pourcentage) et elle a gagné la fatigue. Une ligne
## plus longue peut se faire couper par un bouton — alors on la REGARDE, on ne la déduit pas du code.
##
## Le harnais imprime les deux modes l'un après l'autre, laisse le POURCENTAGE à l'écran (le plus
## lisible en une capture) et rend à la partie le réglage qu'il a trouvé.

const CHEMIN_AUBERGE := "res://Scenes/Hub/inn_screen.tscn"

var _liste: VBoxContainer = null


func _ready() -> void:
	# ⚠️ Une sauvegarde isolée : l'auberge écrit dans la partie dès qu'on dort.
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais auberge repos"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Dormeurs")
	for i in range(3):
		var perso := FicheEntite.new()
		perso.nom = "Dormeur %d" % (i + 1)
		perso.level = 3
		perso.pv_max = 30
		perso.pv_actuels = 20
		perso.constitution = 14
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	var auberge: Control = (load(CHEMIN_AUBERGE) as PackedScene).instantiate()
	add_child(auberge)
	await get_tree().process_frame

	_liste = auberge.find_child("ListeQualites", true, false) as VBoxContainer
	if _liste == null:
		push_error("Harnais : la liste des services de l'auberge est introuvable.")
		return

	var avant := ConfigurationPartie.get_active().repos_type
	for mode in [GameConstants.RestTypeValues.ROLL, GameConstants.RestTypeValues.PERCENT]:
		ConfigurationPartie.get_active().repos_type = mode
		auberge.call("_rafraichir_qualites")
		await get_tree().process_frame
		print("=== %s ===" % GameConstants.get_nom_repos_type(mode))
		for enfant in _liste.get_children():
			if enfant is Button:
				var bouton := enfant as Button
				print("  « ", bouton.text.replace("\n", " » / « "), " »   largeur=", bouton.size.x)

	# On laisse le POURCENTAGE à l'écran pour la capture, puis on rend le réglage trouvé.
	ConfigurationPartie.get_active().repos_type = GameConstants.RestTypeValues.PERCENT
	auberge.call("_rafraichir_qualites")
	await get_tree().process_frame
	ConfigurationPartie.get_active().repos_type = avant
