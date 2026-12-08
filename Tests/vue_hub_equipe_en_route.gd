extends Control

## ⭐⭐ HARNAIS : REPRENDRE DEPUIS LE HUB UNE ÉQUIPE QUI EST EN CHEMIN.
##
## Reproduit le parcours de l'auteur, mot pour mot : le hub annonce « Équipes sur le terrain (1) », on
## clique, on choisit l'équipe en chemin — et l'on doit arriver SUR LA CARTE, au point du chemin où elle
## était. Avant, on arrivait EN VILLE, et il fallait re-cliquer « Partir en exploration » pour retrouver la
## route (« sa position est mémorisée en effet, mais cela me renvoie d'abord en ville… et je me retrouve sur
## le chemin là où j'étais »).
##
## La cause, mesurée : une équipe en chemin garde le `site_id` du lieu qu'elle a QUITTÉ (c'est l'arrivée qui
## l'écrira), et ce lieu est une ville — le hub testait donc la ville AVANT le trajet. Un trajet n'est pas un
## lieu.
##
## `avec_clic = true` fait le geste complet : le hub part alors sur la carte, et la capture montre la route
## reprise (« En route vers … »). `false` reste sur le hub et imprime tout — dont la garde frère : une équipe
## en chemin n'a pas les services de la ville.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, les sauvegardes vont dans
## user://sauvegardes_test.

## Le roster dont on duplique les combattants : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Faire le geste (le hub envoie alors sur la carte) ou seulement mesurer sur place.
var avec_clic := true


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais équipe en route"
	# ⚠️ Une COPIE de la région : c'est ici qu'on rend le trajet calme, sans toucher à la ressource du projet.
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Routiers")
	for i in range(2):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routier %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	# --- 1. ON PART par la carte : UNE étape, donc l'équipe est en chemin sans être arrivée. ---
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	await get_tree().process_frame
	carte.call("commencer_le_voyage", DefinitionsSites.get_site("cryptes_cendregarde"))
	remove_child(carte)
	carte.free()

	# --- 2. ON GARE, exactement comme « Retour au hub ». ---
	GameState.parker_equipe(equipe)

	# --- 3. ET ON OUVRE LE HUB, comme le joueur. ---
	var hub: Control = (load(GameConstants.TOWN_HUB) as PackedScene).instantiate()
	add_child(hub)
	await get_tree().process_frame
	_mesurer(hub, equipe)

	if avec_clic:
		await get_tree().create_timer(0.3).timeout
		hub.call("_on_bouton_EquipeOut_pressed")
		await get_tree().process_frame
		var popup := hub.get("popup_equipes_out") as AcceptDialog
		var bouton: Button = null
		for noeud in popup.find_children("", "Button", true, false):
			bouton = noeud
			break
		if bouton == null:
			push_error("Harnais : la liste des équipes sur le terrain est vide.")
			return
		# ⚠️ `pressed.emit()` est EXACTEMENT ce qu'un clic déclenche : on passe donc par le vrai chemin.
		print("Popup — on clique : « ", bouton.text, " »")
		bouton.pressed.emit() # ⇒ change_scene_to_file : la carte s'ouvre sur la route en cours
		return

	# --- 4. LA GARDE FRÈRE, mesurée avec l'équipe REPÊCHÉE (c'est là qu'elle compte : c'est l'équipe jouée). ---
	GameState.reprendre_equipe(equipe)
	print("Une fois repêchée, « en ville » : ", GameState.equipe_active_est_en_ville(),
		" | membres à l'auberge : ", GameState.get_personnages_a_l_auberge().size())


## Un harnais de regard dit ce qu'il a trouvé plutôt que de rester muet : sans cela, une capture ne
## montrerait qu'un écran, sans la donnée qui explique pourquoi il est celui-là.
func _mesurer(hub: Control, equipe: PartyData) -> void:
	var bouton_out: Button = hub.find_child("BtnExploreResume", true, false)
	if bouton_out != null:
		print("Bouton du hub : « ", bouton_out.text, " » (désactivé=", bouton_out.disabled, ")")
	var lieu := GameState.get_site_equipe(equipe)
	print("L'équipe est en chemin : ", equipe.est_en_chemin())
	print("Son lieu, encore celui qu'elle a quitté : ", lieu.id,
		" (une ville : ", lieu.est_une_ville(), ")")
	print("Écran où le hub la reprend : ", hub.call("scene_pour_equipe", equipe))
	print("Garée : « en ville » : ", GameState.equipe_active_est_en_ville(),
		" | membres à l'auberge : ", GameState.get_personnages_a_l_auberge().size())
