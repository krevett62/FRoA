extends Control

## HARNAIS : LE BOUTON « ENTRER » QUI PROPOSE LES ENTRÉES CONNUES DU DONJON.
##
## ⭐⭐⭐ C'est l'écran de la demande de l'auteur : « une fois qu'on en a débloqué plusieurs dans le donjon A
## le bouton "entrer dans A" propose les différentes entrées déjà visitées (ex 1,1: Niveau 1 - 12,18:
## Niveau 1 - 17,2: Niveau 4) ». Le harnais garnit donc la partie de TROIS entrées des cryptes — deux sur le
## premier étage, comme dans son exemple — et place l'équipe devant le donjon, sur la carte.
##
## ⚠️ Rien n'est écrit dans les ressources du projet : les fiches sont neuves, et la sauvegarde va dans
## user://sauvegardes_test.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Ouvrir le menu des entrées ? C'est un paramètre de confort : il permet de regarder les DEUX états — le
## bouton qui annonce la question au survol, puis la liste elle-même.
var avec_menu := false

## Combien d'entrées connues : 3 = la question se pose (le cas de l'auteur) ; 1 = le début d'une partie,
## où rien ne doit changer.
var combien := 3


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais entrées de donjon"
	GameState.region = DefinitionsRegions.get_region_par_defaut()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var equipe := GameState.creer_equipe("Les Éclaireurs")
	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Éclaireur"
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	# ⭐ L'ÉQUIPE EST SORTIE DU DONJON ET SE TIENT DEVANT LUI, sur la carte : c'est de là que le bouton
	# « Entrer » se clique (le chemin de « Sortir l'équipe du donjon », voir GameState.sortir_sur_la_carte).
	GameState.teleporter_equipe(equipe, donjon)
	GameState.sortir_sur_la_carte()
	GameState.site_actuel = donjon

	# Les trois entrées trouvées au fil des explorations. ⚠️ DES CASES QUI EXISTENT VRAIMENT dans la grille
	# de cet étage : les coordonnées de l'exemple de l'auteur (12,18 / 17,2) viennent d'un donjon plus grand,
	# et une entrée hors grille retombe volontairement sur la case d'arrivée (voir EntreesDonjon.case_valable).
	var etage: DonjonEtage = load("res://Resources/Levels/cryptes_cendregarde_N1.tres")
	var points: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(9, 7)]
	for i in range(clampi(combien, 0, points.size())):
		GameState.debloquer_entree(etage, points[i])

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	await get_tree().process_frame
	carte.call("_rafraichir")

	var bouton: Button = carte.find_child("BtnEntrer", true, false)
	print("Bouton « Entrer » : « %s »" % (bouton.text if bouton != null else "-"))
	print("Info-bulle : « %s »" % (bouton.tooltip_text if bouton != null else "-"))
	var entrees := GameState.get_entrees_du_donjon(donjon)
	print("Entrées connues : ", entrees.size())
	for entree in entrees:
		print("  · ", EntreesDonjon.get_libelle(donjon, entree))

	if avec_menu:
		carte.call("_demander_l_entree")
