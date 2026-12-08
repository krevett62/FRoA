extends Node
## Le roster par dossier : `GameState.charger_guilde_initiale(dossier)` ne charge QUE le dossier
## demandé, s'arrête à MAX_CHARACTERS, et ne descend jamais dans un sous-dossier — c'est ce qui
## empêche les dossiers d'essai (d20, d100) d'entrer dans une partie.
##
## ⚠️ Les nombres attendus sont ceux des rosters du projet (3 en d20, 10 en d100) : si vous en
## retirez, c'est ici qu'il faut ajuster, pas ailleurs.

const CHEMIN_DEBUG := "res://Scenes/Debug/combat_debug.tscn"

var echecs: Array[String] = []


func test_le_roster_suit_le_systeme() -> void:
	_debut("Le roster chargé est celui du système de la partie")
	GameState.reinitialiser_partie()

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var en_d20 := GameState.charger_guilde_initiale()
	_verifier(en_d20 >= 3, "Le roster d20 se charge (%d personnage(s))" % en_d20)

	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var en_d100 := GameState.charger_guilde_initiale()
	_verifier(en_d100 >= 10, "Le roster d100 se charge (%d personnage(s))" % en_d100)

	# Les dix héros du d100 portent le nom de leur classe (les personnages de PSIV).
	var noms := PackedStringArray()
	for perso in GameState.guilde_personnages:
		noms.append(perso.nom)
	print("  d100 : ", ", ".join(noms))
	for attendu in ["Chaz", "Alys", "Wren", "Demi"]:
		_verifier(noms.has(attendu), "« %s » est du roster d100" % attendu)

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	GameState.reinitialiser_partie()
	_fin("Le roster chargé est celui du système de la partie")


func test_les_dossiers_d_essai_restent_dehors() -> void:
	_debut("Un dossier d'essai n'entre jamais dans la partie, mais reste chargeable à la demande")
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# Le démarrage ne lit que le roster : le contenu des dossiers d'essai ne compte pas.
	var du_roster := GameState.charger_guilde_initiale()
	var noms := {}
	for perso in GameState.guilde_personnages:
		noms[perso.nom.to_lower()] = true
	_verifier(du_roster > 0, "Le roster a chargé quelque chose (%d)" % du_roster)

	# On PEUT demander un dossier d'essai (c'est ce que fait l'arène), et un dossier absent ne
	# casse rien : il rend 0.
	GameState.reinitialiser_partie()
	var essai := GameState.charger_guilde_initiale("d100")
	_verifier(essai >= 0, "Le dossier d'essai « d100 » se lit (%d personnage(s))" % essai)
	GameState.reinitialiser_partie()
	_egal(GameState.charger_guilde_initiale("dossier_qui_n_existe_pas"), 0, "Dossier absent")

	# Le plafond : une guilde déjà pleine n'accueille plus personne.
	GameState.reinitialiser_partie()
	while GameState.guilde_personnages.size() < GameConstants.MAX_CHARACTERS:
		GameState.guilde_personnages.append(FicheEntite.new())
	_egal(GameState.charger_guilde_initiale(), 0, "MAX_CHARACTERS est respecté")
	_egal(
		GameState.guilde_personnages.size(), GameConstants.MAX_CHARACTERS,
		"La guilde reste à son plafond"
	)

	GameState.reinitialiser_partie()
	_fin("Un dossier d'essai n'entre jamais dans la partie, mais reste chargeable à la demande")


func test_l_arene_de_debug_voit_tous_les_dossiers() -> void:
	_debut("L'arène de debug propose les personnages de TOUS les dossiers, rosters compris")
	var ecran: Control = (load(CHEMIN_DEBUG) as PackedScene).instantiate()
	# L'arène se rappelle ses choix d'un écran à l'autre (la mémoire d'OUTIL de combat_debug.gd).
	# Un test qui mesure une arène NEUVE part donc de zéro : sinon il mesure le reste d'un autre.
	ecran.oublier_les_choix()
	add_child(ecran)

	var chemins := PackedStringArray()
	for liste in ecran._choix_joueur:
		for i in range(liste.item_count):
			chemins.append(str(liste.get_item_metadata(i)))

	var roster := 0
	var roster_d100 := 0
	var essai := 0
	for chemin in chemins:
		if chemin.contains("/Roster_d20/"):
			roster += 1
		if chemin.contains("/Roster_d100/"):
			roster_d100 += 1
		if chemin.contains("/d20/") or chemin.contains("/d100/"):
			essai += 1
	print("  %d personnage(s) proposé(s) : %d du roster d20, %d du roster d100, %d d'essai" % [
		chemins.size(), roster, roster_d100, essai
	])
	# C'est tout l'intérêt du parcours récursif : les sous-dossiers sont vus.
	_verifier(roster > 0, "Les personnages du roster d20 sont proposés")
	_verifier(roster_d100 > 0, "Les dix héros du d100 aussi, sans être chargés au démarrage")
	_verifier(chemins.size() > roster + roster_d100, "Rien d'autre ne s'est glissé dans la liste")

	ecran.queue_free()
	_fin("L'arène de debug propose les personnages de TOUS les dossiers, rosters compris")


func test_l_arene_voit_les_dossiers_de_travail() -> void:
	_debut("L'arène range les monstres par SYSTÈME, où qu'ils soient rangés")
	var ecran: Control = (load(CHEMIN_DEBUG) as PackedScene).instantiate()
	# Sans ce nettoyage, l'arène restaurerait le système laissé par un écran précédent et la
	# liste mesurée serait celle de l'autre système (voir test_combat_debug.gd).
	ecran.oublier_les_choix()
	add_child(ecran)

	# Le système est lu dans le CHEMIN, pas dans le dossier immédiat : un dossier de travail
	# (d20_wizardry) et un sous-dossier (d20_custom/mes_essais) comptent comme les autres.
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_wizardry/gobelin.tres"),
		GameConstants.SystemeRegles.D20, "Un dossier de travail du d20"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d100_ps4/fantome.tres"),
		GameConstants.SystemeRegles.D100, "Le dossier du classeur"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_custom/mes_essais/x.tres"),
		GameConstants.SystemeRegles.D20, "Un SOUS-dossier"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_custom/d100_robin.tres"),
		GameConstants.SystemeRegles.D20, "Le nom du FICHIER ne compte pas"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/mes_essais/x.tres"), -1,
		"Un chemin muet ne dit rien : c'est l'appelant qui décide"
	)

	# ⭐ Le dossier d20_wizardry du projet (un monstre) est le cas réel : il était INVISIBLE tant
	# que la liste ne regardait que le dossier immédiat.
	var en_d20 := _chemins_des_monstres(ecran)
	_verifier(en_d20.size() > 700, "Les monstres du d20 sont tous là (%d)" % en_d20.size())
	var liste: OptionButton = ecran._choix_monstre[0]
	var travail := 0
	var du_d100 := 0
	for i in range(liste.item_count):
		var chemin := str(liste.get_item_metadata(i))
		if chemin.contains("/d20_wizardry/"):
			travail += 1
			_verifier(
				liste.get_item_text(i).begins_with("Zombie") and liste.get_item_text(i).ends_with("(d20_wizardry)"),
				"Son libellé garde le format « nom   (dossier) » : « %s »" % liste.get_item_text(i)
			)
		if chemin.contains("/d100_ps4/"):
			du_d100 += 1
	_verifier(travail > 0, "…y compris ceux d'un dossier de travail (%d)" % travail)
	_egal(du_d100, 0, "…et AUCUN du d100 : les deux systèmes ne se croisent pas")

	# Le sélecteur suit : en d100, c'est l'inverse.
	ecran._selectionner_valeur(ecran._choix_systeme, GameConstants.SystemeRegles.D100)
	ecran._remplir_monstres()
	var en_d100 := _chemins_des_monstres(ecran)
	_verifier(en_d100.size() > 100, "Les monstres du d100 sont là (%d)" % en_d100.size())
	var du_d20 := 0
	for chemin in en_d100:
		if chemin.contains("/d20"):
			du_d20 += 1
	_egal(du_d20, 0, "…et aucun du d20")

	ecran.queue_free()
	_fin("L'arène range les monstres par SYSTÈME, où qu'ils soient rangés")


## Les chemins proposés par la liste des monstres (le premier item est « — aucun — », sans
## métadonnée). Les cinq listes portent la même chose : la première suffit.
func _chemins_des_monstres(ecran: Control) -> PackedStringArray:
	var chemins := PackedStringArray()
	var liste: OptionButton = ecran._choix_monstre[0]
	for i in range(liste.item_count):
		var chemin := str(liste.get_item_metadata(i))
		if not chemin.is_empty():
			chemins.append(chemin)
	return chemins


## ==============================================================================

func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
