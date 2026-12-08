extends Control

## HARNAIS : LA QUESTION DE SORTIE, À L'ENTRÉE DU DONJON.
##
## ⭐⭐⭐ C'est l'écran de la réponse (c) de l'auteur : à l'entrée, le bouton de sortie demande où l'on va —
## rentrer au hub (l'équipe y reste garée, le hub redevient libre) ou sortir l'équipe sur la carte du
## région, devant le donjon, pour prendre la route.
##
## ⚠️ Rien n'est écrit dans les ressources du projet : les fiches sont neuves, et la sauvegarde va dans
## user://sauvegardes_test (la convention des harnais).

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Ouvrir la question ? C'est un paramètre de confort : il permet de regarder les DEUX états — le donjon
## avec son bouton qui annonce le choix, puis la question elle-même.
var avec_choix := false

## Regarder l'autre état : l'équipe à une case de l'entrée. Le bouton reprend alors son nom d'origine et
## dit, au survol, où aller pour avoir le choix — et cliquer mène directement au hub, sans question.
var loin_de_l_entree := false


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais sortie donjon"
	GameState.region = DefinitionsRegions.get_region_par_defaut()

	var donjon_site := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.site_actuel = donjon_site

	# L'équipe est DEDANS, sur la case d'arrivée du niveau 1 — qui est justement la case d'entrée de cet
	# étage (le 'E' de sa grille) : c'est exactement la configuration de l'auteur.
	var equipe := GameState.creer_equipe("Les Éclaireurs")
	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Éclaireur"
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	# ⚠️ L'ORDRE COMPTE : on active l'équipe AVANT de la marquer dans le donjon (le moteur refuse de
	# rendre « active » une équipe déjà en exploration).
	GameState.definir_equipe_active(equipe)
	equipe.dans_donjon = true
	equipe.site_id = donjon_site.id
	equipe.map = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
	equipe.position_donjon = Vector2i(2, 1) if loin_de_l_entree else Vector2i(1, 1)

	var scene_donjon: Control = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(scene_donjon)
	await get_tree().process_frame
	scene_donjon.call("_actualiser_vue")

	var bouton: Button = scene_donjon.find_child("BtnSortir", true, false)
	print("Bouton de sortie : « %s »" % (bouton.text if bouton != null else "-"))
	print("Info-bulle : « %s »" % (bouton.tooltip_text if bouton != null else "-"))
	print("Sur la case entrée : ", scene_donjon.call("est_a_l_entree"))

	if avec_choix:
		scene_donjon.call("_demander_la_sortie")
