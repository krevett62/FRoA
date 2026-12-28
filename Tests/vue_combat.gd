extends Control

## LE HARNAIS DU COMBAT — l'écran de bataille monté directement, sans passer par l'arène de mise au point,
## pour juger ce qu'on y LIT.
##
## ⭐⭐ Demande de l'auteur : « si tu peux légèrement agrandir les labels des monstres en combat ainsi que le
## log de voyage sur la carte du monde, la police est un poil trop petite ». Le harnais ne se contente PAS
## d'afficher l'écran : il lit la taille RÉELLEMENT rendue par Godot pour chaque label de monstre
## (`get_theme_font_size`) et la place que son texte occupe. C'est la MESURE qui dit si l'agrandissement
## déborde — à l'œil, un texte qui sort de sa boîte ne se voit pas toujours.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, la partie va dans
## user://sauvegardes_test (slot 8).

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"
const RENCONTRE := "res://Resources/Encounters/d20_custom/embuscade_route.tres"

## La taille attendue sous chaque monstre (18 avant l'agrandissement, 21 depuis).
const TAILLE_ATTENDUE := 21

var echecs: Array[String] = []


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais combat"
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Combattants")
	for i in range(4):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Combattant %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	# La rencontre vient d'une TABLE du catalogue, tirée comme en jeu. Pas de surprise : on veut voir
	# poser les monstres et lire leurs labels, pas une phase de surprise.
	var table: FicheRencontre = load(RENCONTRE)
	GameState.rencontre_en_cours = table.tirer_rencontre()
	GameState.attaque_surprise_enabled = false
	_verifier(
		not GameState.rencontre_en_cours.is_empty(),
		"La table de rencontre a donné des monstres"
	)

	var combat: Control = (load(GameConstants.BATTLE_SCREEN) as PackedScene).instantiate()
	add_child(combat)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout

	print("=== LES LABELS DES MONSTRES, TELS QUE GODOT LES REND ===")
	var tailles: Array[int] = []
	for i in range(5):
		var slot := combat.get_node_or_null("ZoneMonstres/SlotMonstre%d" % i)
		if slot == null or not slot.visible:
			continue
		var label := slot.get_node_or_null("LabelInfo") as Label
		if label == null:
			continue
		var taille := label.get_theme_font_size("font_size")
		var texte := label.get_minimum_size()
		tailles.append(taille)
		print("   %-13s « %s » — police %d | texte %.0f x %.0f px | place %.0f px de large" % [
			slot.name, label.text, taille, texte.x, texte.y, label.size.x
		])
		_verifier(taille == TAILLE_ATTENDUE,
			"Le label de %s se rend en %d (attendu %d)" % [slot.name, taille, TAILLE_ATTENDUE])
		_verifier(texte.x <= label.size.x,
			"Le texte de %s tient dans sa place (%.0f px de texte pour %.0f px)" % [
				slot.name, texte.x, label.size.x])
	_verifier(not tailles.is_empty(), "Au moins un monstre est affiché, donc au moins un label")
	print("   tailles relevées : ", str(tailles), " (attendu : ", TAILLE_ATTENDUE, ")")

	print("=== L'ÉQUIPE EST-ELLE LÀ ? ===")
	var poses := 0
	for i in range(6):
		var portrait := combat.get_node_or_null("ZoneEquipe/Hero%d" % i)
		if portrait != null and portrait.visible:
			poses += 1
	print("   %d héros affichés" % poses)
	_verifier(poses > 0, "Les héros de l'équipe active sont posés")

	if echecs.is_empty():
		print("HARNAIS COMBAT : toutes les vérifications passent.")
		return
	for message in echecs:
		push_error("Harnais combat -> %s" % message)
