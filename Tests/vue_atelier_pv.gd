extends Control

## ⭐⭐ HARNAIS : LES POINTS DE VIE SE RÈGLENT DANS L'ATELIER (demande de l'auteur : « réglage des hp/hp_max
## dans l'atelier de personnage »). L'atelier ne les réglait pas : il fallait ouvrir le .tres à la main.
##
## Le harnais MESURE les trois choses qui font la règle :
##   1. les deux compteurs existent, aux valeurs de la fiche ;
##   2. le MAXIMUM BORNE L'ACTUEL — on descend le maximum sous les PV courants, et l'actuel suit ;
##   3. l'actuel ne dépasse jamais le maximum, quoi qu'on tourne ;
## puis il ramène la section à l'écran, pour que la capture la montre.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : la fiche est dupliquée (comme partout dans Tests/).

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8

	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Cobaye"
	fiche.pv_max = 20
	fiche.pv_actuels = 7

	var atelier := (
		load("res://Scenes/Debug/editeur_combattant.tscn") as PackedScene
	).instantiate() as EditeurCombattant
	add_child(atelier)
	atelier.ouvrir(fiche, "Atelier — points de vie (harnais)")
	await get_tree().process_frame

	var boite_max := atelier.find_child("PvMax", true, false) as SpinBox
	var boite := atelier.find_child("Pv", true, false) as SpinBox
	print("Fiche de départ : ", fiche.pv_actuels, " / ", fiche.pv_max, " PV")
	print("Compteurs trouvés : max = ", boite_max != null, " (",
		boite_max.value if boite_max != null else -1.0, ") | actuel = ", boite != null, " (",
		boite.value if boite != null else -1.0, ")")

	# ⭐ 1. LE MAXIMUM BORNE L'ACTUEL : on le descend SOUS les PV courants, et l'actuel doit suivre.
	if boite_max != null:
		boite_max.value = 5.0
		await get_tree().process_frame
		print("Maximum descendu à 5 : la fiche dit ", fiche.pv_actuels, " / ", fiche.pv_max,
			" | compteur actuel = ", boite.value if boite != null else -1.0,
			" | son plafond = ", boite.max_value if boite != null else -1.0)

	# ⭐ 2. L'ACTUEL NE DÉPASSE JAMAIS LE MAXIMUM : on essaie de le pousser bien plus haut.
	if boite != null:
		boite.value = 500.0
		await get_tree().process_frame
		print("Actuel poussé à 500 : la fiche dit ", fiche.pv_actuels, " / ", fiche.pv_max)

	# ⭐ 3. ON REMONTE LES DEUX (le maximum d'abord), et la note se remet à jour.
	if boite_max != null and boite != null:
		boite_max.value = 30.0
		boite.value = 24.0
		await get_tree().process_frame
		print("Réglé à 30 de maximum, 24 de courant : la fiche dit ", fiche.pv_actuels, " / ", fiche.pv_max)
		print("Note de la section : ", atelier.call("_texte_points_de_vie"))

	# La capture doit MONTRER la section : on fait défiler l'atelier jusqu'à elle.
	var defilements := atelier.find_children("*", "ScrollContainer", true, false)
	if boite != null and not defilements.is_empty():
		(defilements[0] as ScrollContainer).ensure_control_visible(boite)
	await get_tree().process_frame
