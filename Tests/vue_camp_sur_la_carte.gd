extends Control

## LE HARNAIS DU CAMP PAR-DESSUS LA CARTE — la capture de l'auteur, refaite de propos délibéré.
##
## ⭐ Le drapeau de l'équipe (et son cerne doré) sont posés par la CARTE DU MONDE, à `z_index` 50 et 40. Le
## camp est un panneau de menu : il doit passer DEVANT eux, sinon on lit l'ordre de l'équipe à travers une
## hampe de drapeau — ce que l'auteur a vu sur sa capture.
##
## ⚠️ Il isole les sauvegardes, comme tous les harnais : aucun essai n'écrit dans la partie du joueur.

const CHEMIN_CARTE := "res://Scenes/World/worldmap.tscn"
const CHEMIN_CAMP := "res://Scenes/Dungeon/menu_camp.tscn"
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

const DEPART := "cendregarde"
const ARRIVEE := "cryptes_cendregarde"


func _ready() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	GameState.reinitialiser_partie()

	GameState.site_actuel = DefinitionsSites.get_site(DEPART)
	ville_guilde_du_depart()
	_une_equipe_en_route()

	var carte: Control = (load(CHEMIN_CARTE) as PackedScene).instantiate()
	add_child(carte)

	# ⭐ LE CAMP PAR-DESSUS, ouvert comme le joueur l'ouvrirait depuis la carte.
	var camp: Control = (load(CHEMIN_CAMP) as PackedScene).instantiate()
	add_child(camp)
	camp.call("ouvrir", "Sur la route, entre %s et %s" % [DEPART, ARRIVEE])


## Une équipe de quatre, ACTIVE et EN ROUTE : c'est ce qui fait apparaître le drapeau de la carte
## (voir Worldmap._placer_le_pion, qui ne montre le pion que si `est_en_chemin`).
func _une_equipe_en_route() -> void:
	var equipe := GameState.creer_equipe("Les Routards")
	for i in range(4):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = ["Guerrier1", "Guerrier2", "Cleric1", "Thief1"][i]
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_site_equipe(equipe, GameState.site_actuel)
	GameState.equipe_active = equipe
	equipe.voyage_depart = DEPART
	equipe.voyage_arrivee = ARRIVEE


func ville_guilde_du_depart() -> void:
	GameState.ville_guilde_id = DEPART
