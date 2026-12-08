extends Node
## LES DEUX CROISSANCES D'UN EFFET : par le NIVEAU du lanceur, et par l'EMPLACEMENT employé.
##
## Un même effet ne vaut pas la même chose selon qui le lance et dans quel emplacement de sort. Le
## classeur du d100 n'en connaissait qu'une (le niveau) ; D&D 5e en a deux, l'autre étant le « At
## Higher Levels » de ses sorts : *« increases by 1d6 for each slot level above 3rd »* — un sort de
## niveau 3 lancé dans un emplacement de 5 frappe avec DEUX paliers de plus.
##
## Les champs correspondants vivent sur `EffetCapacite` — `level_scaling`/`scaling_strength`, son
## DÉCALAGE (`level_scaling_offset`, le niveau du premier palier) et son PLAFOND
## (`level_scaling_cap`, le nombre maximum de paliers), puis `slot_scaling`/`slot_strength` — et
## `formule_effective()` les réunit. ⚠️ Ce dernier point est le contrôle qui compte vraiment : une
## formule composée n'a de valeur que si l'ÉVALUATEUR la lit, donc on vérifie aussi le résultat
## chiffré, pas seulement le texte.

var echecs: Array[String] = []


func test_sans_croissance() -> void:
	_debut("Un effet sans croissance rend sa formule, inchangée quel que soit le niveau")
	var effet := _effet("1d6")
	_egal(effet.formule_effective(), "1d6", "Sans niveau ni emplacement")
	_egal(effet.formule_effective(20, 6), "1d6", "…et même au niveau 20 dans un slot de 6 de plus")

	# Un effet sans formule du tout reste lisible : l'évaluateur doit pouvoir le chiffrer.
	var muet := _effet("")
	_egal(muet.formule_effective(20, 3), "0", "Un effet muet rend « 0 », jamais une chaîne vide")
	_egal(DiceUtils.get_value(muet.formule_effective(20, 3)), 0, "…et cela vaut bien 0")

	_fin("Un effet sans croissance rend sa formule, inchangée quel que soit le niveau")


func test_la_croissance_de_niveau() -> void:
	_debut("La croissance de NIVEAU ajoute un palier tous les N niveaux du lanceur")
	var effet := _effet("1d6")
	effet.level_scaling = 5
	effet.scaling_strength = "1d6"

	_egal(effet.formule_effective(4), "1d6", "Niveau 4 : pas encore de palier")
	_egal(effet.formule_effective(5), "1d6 + 1d6", "Niveau 5 : le premier palier")
	_egal(effet.formule_effective(9), "1d6 + 1d6", "Niveau 9 : toujours un seul")
	_egal(
		effet.formule_effective(12), "1d6 + 1d6 + 1d6",
		"Niveau 12 : deux paliers (12 / 5 = 2), le reste ne compte pas"
	)

	_fin("La croissance de NIVEAU ajoute un palier tous les N niveaux du lanceur")


func test_la_croissance_de_slot() -> void:
	_debut("La croissance de SLOT ajoute un palier par niveau d'emplacement au-dessus du minimum")
	var boule := _effet("8d6")
	boule.slot_scaling = 1
	boule.slot_strength = "1d6"

	_egal(boule.formule_effective(0, 0), "8d6", "Lancé dans son emplacement minimum : rien de plus")
	_egal(
		boule.formule_effective(0, 2), "8d6 + 1d6 + 1d6",
		"Un sort de niveau 3 dans un emplacement de 5 : deux paliers (le cas de D&D 5e)"
	)

	# Un pas de 2 veut dire « un palier tous les DEUX niveaux de slot », et 6 d'écart en valent 3.
	boule.slot_scaling = 2
	_egal(
		boule.formule_effective(0, 6), "8d6 + 1d6 + 1d6 + 1d6",
		"Six niveaux d'écart avec un pas de 2 : trois paliers"
	)
	_egal(boule.formule_effective(0, 1), "8d6", "Un palier incomplet ne compte pas")

	_fin("La croissance de SLOT ajoute un palier par niveau d'emplacement au-dessus du minimum")


func test_une_force_numerique_se_multiplie() -> void:
	_debut("Une force qui est un NOMBRE se multiplie, une notation de dés se répète")
	var bonus := _effet("2")
	bonus.level_scaling = 1
	bonus.scaling_strength = "2"

	_egal(bonus.formule_effective(3), "2 + 6", "Trois paliers de « 2 » valent un « 6 », pas trois « 2 »")
	_egal(DiceUtils.get_value(bonus.formule_effective(3)), 8, "…soit 2 + 6 : l'évaluateur lit la somme")

	var des := _effet("1d6")
	des.level_scaling = 1
	des.scaling_strength = "3d6"
	_egal(
		des.formule_effective(2), "1d6 + 3d6 + 3d6",
		"Une notation de dés se RÉPÈTE : « 3d6 » ne veut pas dire trois dés à additionner"
	)

	_fin("Une force qui est un NOMBRE se multiplie, une notation de dés se répète")


func test_les_deux_croissances_ensemble() -> void:
	_debut("Les deux croissances s'ajoutent, et la formule composée reste évaluable")
	var effet := _effet("8d6")
	effet.level_scaling = 1
	effet.scaling_strength = "1d6"
	effet.slot_scaling = 1
	effet.slot_strength = "1d6"

	# Niveau 2 avec un pas de 1 : DEUX paliers (2 / 1) ; deux niveaux de slot au-dessus : deux
	# autres. ⚠️ Sans décalage, le pas compte les niveaux ATTEINTS et non les niveaux gagnés : à 1,
	# un effet est donc déjà renforcé au niveau 1. C'est la forme « 1d6 par niveau » ; celle de 5e
	# (un premier palier à 5, puis tous les 6) s'écrit avec un DÉCALAGE — voir son test.
	_egal(effet.formule_effective(1, 0), "8d6 + 1d6", "Au niveau 1 avec un pas de 1 : déjà un palier")
	_egal(effet.formule_effective(2, 2), "8d6 + 1d6 + 1d6 + 1d6 + 1d6", "Les quatre paliers se suivent")

	# ⚠️ LE CONTRÔLE QUI COMPTE : une somme de dés n'est utile que si l'évaluateur la comprend.
	# Au maximum, 8d6 = 48, plus quatre paliers de 6 : 72.
	_egal(
		DiceUtils.get_value(effet.formule_effective(2, 2), true), 72,
		"L'évaluateur lit la formule composée (8 × 6 + 4 × 6)"
	)

	_fin("Les deux croissances s'ajoutent, et la formule composée reste évaluable")


func test_le_decalage_du_premier_palier() -> void:
	_debut("Un DÉCALAGE place le premier palier au niveau choisi, et rien avant")
	# « 1d6 de plus aux niveaux 5, 11 et 17 » : le pas vaut 6, le premier palier tombe à 5.
	var cantrip := _effet("1d6")
	cantrip.level_scaling = 6
	cantrip.level_scaling_offset = 5
	cantrip.scaling_strength = "1d6"

	_egal(cantrip.formule_effective(4), "1d6", "Niveau 4 : le décalage n'est pas encore atteint")
	_egal(cantrip.formule_effective(5), "1d6 + 1d6", "Niveau 5 : le premier palier")
	_egal(cantrip.formule_effective(10), "1d6 + 1d6", "Niveau 10 : toujours un seul, le suivant est à 11")
	_egal(cantrip.formule_effective(11), "1d6 + 1d6 + 1d6", "Niveau 11 : le deuxième")
	_egal(cantrip.formule_effective(17), "1d6 + 1d6 + 1d6 + 1d6", "Niveau 17 : le troisième")
	# ⚠️ Sans plafond, un pas ne s'arrête jamais : les paliers suivants tombent à 23 et à 29.
	_egal(
		cantrip.formule_effective(30), "1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6",
		"Niveau 30 : cinq paliers, aux niveaux 5, 11, 17, 23 et 29"
	)

	# ⚠️ PIÈGE : la croissance s'AJOUTE à la formule de base. La vieille boule de feu « 1d6 par
	# niveau », qui vaut 10d6 au niveau 10, demande donc une formule de base VIDE et son dé dans la
	# force de croissance. Écrite « 1d6 » en base avec un pas de 1, elle donnerait 11d6 au niveau 10.
	var en_double := _effet("1d6")
	en_double.level_scaling = 1
	en_double.scaling_strength = "1d6"
	_egal(
		DiceUtils.get_value(en_double.formule_effective(10), true), 66,
		"Base « 1d6 » + un palier par niveau : 11d6 au niveau 10, un dé de trop"
	)

	var fidele := _effet("")
	fidele.level_scaling = 1
	fidele.scaling_strength = "1d6"
	_egal(
		DiceUtils.get_value(fidele.formule_effective(10), true), 60,
		"Base vide + un palier par niveau : les 10d6 de la boule de feu"
	)

	_fin("Un DÉCALAGE place le premier palier au niveau choisi, et rien avant")


func test_le_plafond_des_paliers() -> void:
	_debut("Un PLAFOND arrête la croissance, quel que soit le niveau atteint ensuite")
	var souffle := _effet("2d6")
	souffle.level_scaling = 1
	souffle.scaling_strength = "1d6"
	souffle.level_scaling_cap = 3

	_egal(souffle.formule_effective(2), "2d6 + 1d6 + 1d6", "Niveau 2 : deux paliers")
	_egal(souffle.formule_effective(3), "2d6 + 1d6 + 1d6 + 1d6", "Niveau 3 : trois paliers, tout juste")
	_egal(souffle.formule_effective(4), "2d6 + 1d6 + 1d6 + 1d6", "Niveau 4 : le plafond tient")
	_egal(souffle.formule_effective(30), "2d6 + 1d6 + 1d6 + 1d6", "…et il tient encore au niveau 30")

	# ⭐ LE CAS RÉEL : le cantrip de 5e. Le décalage 5 et le pas 6 le font monter aux niveaux 5 et 11,
	# et c'est le PLAFOND qui l'arrête à 17 — sans lui, un personnage de haut niveau continuerait à en
	# gagner un à 23 puis à 29, ce que le sort ne prévoit pas.
	var cantrip := _effet("1d6")
	cantrip.level_scaling = 6
	cantrip.level_scaling_offset = 5
	cantrip.level_scaling_cap = 3
	cantrip.scaling_strength = "1d6"
	_egal(cantrip.formule_effective(5), "1d6 + 1d6", "Niveau 5 : le premier palier")
	_egal(cantrip.formule_effective(11), "1d6 + 1d6 + 1d6", "Niveau 11 : le deuxième")
	_egal(cantrip.formule_effective(17), "1d6 + 1d6 + 1d6 + 1d6", "Niveau 17 : le troisième")
	_egal(
		cantrip.formule_effective(30), "1d6 + 1d6 + 1d6 + 1d6",
		"Niveau 30 : le plafond l'emporte, ni palier à 23 ni à 29"
	)

	_fin("Un PLAFOND arrête la croissance, quel que soit le niveau atteint ensuite")


func test_les_garde_fous() -> void:
	_debut("Ni un pas nul, ni une quantité négative ne font quoi que ce soit")
	var effet := _effet("1d6")
	effet.level_scaling = 0
	effet.slot_scaling = -3
	_egal(effet.formule_effective(10, 10), "1d6", "Un pas nul ou négatif éteint la croissance")

	effet.level_scaling = 3
	effet.scaling_strength = ""
	_egal(effet.formule_effective(30), "1d6", "Une force vide n'ajoute rien")

	effet.scaling_strength = "1d6"
	_egal(effet.formule_effective(0), "1d6", "Un niveau nul ne donne aucun palier")
	# 30 / 3 = dix paliers, donc DIX « 1d6 » ajoutés à celui de la formule : onze termes en tout.
	_egal(
		effet.formule_effective(30),
		"1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6 + 1d6",
		"Dix paliers au niveau 30 avec un pas de 3"
	)
	_egal(effet.formule_effective(30, -2), effet.formule_effective(30), "Un emplacement négatif ne retire rien")

	_fin("Ni un pas nul, ni une quantité négative ne font quoi que ce soit")


## ==============================================================================

func _effet(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.formule = formule
	return effet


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
