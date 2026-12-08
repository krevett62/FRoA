extends Control

## HARNAIS : LA GESTION DE L'ÉQUIPE DEPUIS LE DONJON.
##
## ⭐⭐ C'est le cas exact de l'auteur : « mes deux équipes sont au même endroit dans le donjon, je n'ai
## pas de bouton "gérer l'équipe" sur la vue donjon ». Le harnais garnit donc DEUX équipes sur la MÊME
## case des cryptes et ouvre le donjon : le bouton doit être là, dans la colonne des gestes, juste après
## « Camp » — et l'écran doit proposer de réunir les deux équipes.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : les fiches sont neuves, et les sauvegardes vont dans
## user://sauvegardes_test.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Faut-il ouvrir aussi le menu des gestes ? C'est un paramètre de confort : il permet de regarder les
## DEUX états — la liste des membres, puis le menu avec ses trois gestes et leurs raisons.
var avec_menu := false

## L'équipe que l'on joue : c'est elle que l'écran de gestion réorganise.
var premiers: PartyData = null


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais gestion donjon"
	GameState.region = DefinitionsRegions.get_region_par_defaut()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.site_actuel = donjon
	var case_donjon := Vector2i(1, 1) # la case d'arrivée du niveau 1

	# ⚠️ L'ORDRE COMPTE : on active la première AVANT de la marquer dans le donjon — le moteur refuse de
	# rendre « active » une équipe déjà en exploration.
	premiers = _equipe("Les Premiers", donjon, case_donjon, 2, false)
	GameState.definir_equipe_active(premiers)
	premiers.dans_donjon = true
	# ⭐⭐ LA SECONDE EST GARÉE DEHORS, sur une AUTRE case — c'est la configuration exacte de l'auteur, et
	# celle où le menu ne proposait rien avant : l'une est descendue, l'autre est restée à l'entrée.
	_equipe("Les Seconds", donjon, case_donjon + Vector2i(2, 1), 2, false)

	var scene_donjon: Control = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(scene_donjon)
	await get_tree().process_frame

	var gestion: GestionEquipe = scene_donjon.get("gestion_equipe")
	if gestion == null:
		push_error("Harnais : le donjon n'a pas d'écran de gestion d'équipe.")
		return
	print("Bouton de gestion : ", scene_donjon.find_child("BtnGererEquipe", true, false))
	gestion.ouvrir(premiers)
	print("Équipes trouvées ici : ", GameState.get_equipes_au_meme_endroit(premiers).size())
	if avec_menu and not premiers.membres.is_empty():
		gestion.call("_sur_gerer", premiers.membres[0])


## Une équipe de `combien` membres, DANS le donjon, à la case demandée.
func _equipe(
	nom: String, donjon: FicheSite, case_donjon: Vector2i, combien: int, dans_le_donjon: bool
) -> PartyData:
	var equipe := GameState.creer_equipe(nom)
	for i in range(combien):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "%s %d" % [nom.trim_prefix("Les "), i + 1]
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	equipe.site_id = donjon.id
	equipe.dans_donjon = dans_le_donjon
	equipe.map = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
	equipe.position_donjon = case_donjon
	return equipe
