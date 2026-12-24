extends Control

## LE HARNAIS DE LA ROUTE — pour VOIR l'écran de carte PENDANT un trajet.
##
## ⭐⭐ C'est l'écran que l'auteur a signalé, et le correctif se regarde : l'équipe est mise EN CHEMIN
## (deux étapes faites sur les quatre que compte le trajet jusqu'aux cryptes), donc le journal raconte
## les étapes, le bouton d'action dit « Voyager vers … », « Camper » est à côté pour
## s'arrêter sans finir le trajet — et un combat de route attend d'être déclenché (« Combattre »).
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, et les sauvegardes vont dans
## user://sauvegardes_test.

## Le roster dont on duplique les combattants : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Faut-il proposer un combat de route en plus des deux étapes ? C'est un paramètre de confort : il
## permet de regarder les DEUX états de l'écran — la route qui continue (faux), puis la pause devant un
## combat qui attend (vrai).
var avec_combat := false

## Faut-il simuler une INTERRUPTION puis une REPRISE ? (ce que fait un combat de route : la carte se
## referme, on la rouvre, et le trajet doit reprendre là où il en était — voir
## PartyData.voyage_distance_parcourue).
var reprendre := false


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais route"
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	# ⚠️ LE TYPE EST ÉCRIT : `creer_equipe` ne le laisse pas déduire, et un harnais qui ne compile pas ne montre
	# rien du tout (celui-ci est resté muet jusqu'à ce qu'on le regarde).
	var equipe: PartyData = GameState.creer_equipe("Les Routiers")
	for i in range(3):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routier %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	await get_tree().process_frame

	# Deux étapes sur les quatre du trajet : on est en chemin, pas arrivé.
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	carte.call("commencer_le_voyage", donjon)
	carte.call("continuer_la_route")

	# …et un combat de route proposé, qu'on a tout le temps de lire avant de le déclencher.
	if avec_combat:
		carte.call("_proposer_le_combat", GameState.region.get_table_de_rencontre())

	# ⭐⭐ UNE ROUTE INTERROMPUE PUIS REPRISE : on referme la carte (exactement ce que fait un combat de
	# route) et on la rouvre. Le trajet doit être retrouvé tel quel — c'est ce que porte l'équipe.
	if reprendre:
		remove_child(carte)
		carte.free()
		var reprise: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
		add_child(reprise)
		await get_tree().process_frame
		carte = reprise
