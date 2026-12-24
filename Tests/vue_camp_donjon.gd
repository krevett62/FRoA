extends Control

## HARNAIS : LE CAMP DU DONJON PORTE LES GESTES SUR L'ÉQUIPE.
##
## ⭐⭐⭐ C'est le cas exact de l'auteur : « mes deux équipes sont au même endroit dans le donjon, je n'ai pas de
## bouton "gérer l'équipe" sur la vue donjon (ou même en exploration…) » — puis, le 24 déc. 2026 : « Dans le donjon
## pareil, "camp" et "gérer l'équipe" peuvent former un seul bouton. Tout ce qui est en rapport avec l'ancien bouton
## "Gestion d'équipe" et qui ne sert plus peut être supprimé ».
##
## Le harnais garnit donc DEUX équipes sur la MÊME case des cryptes et ouvre le donjon : la colonne ne doit plus
## porter qu'un bouton de camp (l'ancien `BtnGererEquipe` a disparu), et c'est le CAMP qui propose de réunir les
## deux équipes — sur chaque ligne de son ordre (« Gérer… »).
##
## ⚠️ Rien n'est écrit dans les fiches du projet : les fiches sont neuves, et les sauvegardes vont dans
## user://sauvegardes_test.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Faut-il ouvrir aussi le menu des gestes ? C'est un paramètre de confort : il permet de regarder les DEUX états
## — la liste des membres, puis le menu avec ses trois gestes et leurs raisons.
var avec_menu := false

## Faut-il ouvrir le camp ? ⚠️ LE CAMP COUVRE LE DONJON : à Faux, on regarde la vue donjon elle-même — sa colonne
## de droite, où se trouve désormais le BANDEAU DE LA PARTIE (demande de l'auteur : « pouvoir aussi consulter les
## ressources quand on est dans un donjon »). À Vrai, on regarde le camp et son « Gérer… ».
@export var avec_camp := true

## L'équipe que l'on joue : c'est elle que le camp ordonne.
var premiers: PartyData = null

## Le camp du donjon, pour que le harnais puisse le dire à l'écran.
var camp: MenuCamp = null


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais camp du donjon"
	GameState.region = DefinitionsRegions.get_region_par_defaut()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.site_actuel = donjon
	var case_donjon := Vector2i(1, 1) # la case d'arrivée du niveau 1

	# ⚠️ L'ORDRE COMPTE : on active la première AVANT de la marquer dans le donjon — le moteur refuse de
	# rendre « active » une équipe déjà en exploration.
	premiers = _equipe("Les Premiers", donjon, case_donjon, 2, false)
	GameState.definir_equipe_active(premiers)
	premiers.dans_donjon = true
	# ⭐⭐ LA SECONDE EST DANS LE MÊME COULOIR, sur une AUTRE case — c'est la configuration exacte de l'auteur :
	# l'une est descendue, l'autre est restée à l'entrée, et l'on veut les réunir sans remonter en ville.
	_equipe("Les Seconds", donjon, case_donjon + Vector2i(2, 1), 2, false)

	var scene_donjon: Control = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(scene_donjon)
	await get_tree().process_frame

	print("Bouton du camp            : ", scene_donjon.find_child("BtnCamp", true, false))
	print("Ancien bouton de gestion  : ", scene_donjon.find_child("BtnGererEquipe", true, false),
		"  (doit être <null> : il a été supprimé)")
	print("Écran de gestion instancié : ", scene_donjon.get("gestion_equipe"),
		"  (doit être <null> : il a été supprimé)")
	print("Équipes trouvées ici      : ", GameState.get_equipes_au_meme_endroit(premiers).size())

	camp = scene_donjon.find_child("MenuCamp", true, false) as MenuCamp
	if camp == null:
		push_error("Harnais : le donjon n'a pas de camp.")
		return

	# ⭐ LE BANDEAU DE LA PARTIE, dans la colonne du donjon : on DIT ce qu'il affiche, parce que c'est la
	# demande de l'auteur (« pouvoir consulter les ressources quand on est dans un donjon »).
	var bandeau: PanneauDeLaPartie = scene_donjon.find_child("PanneauRessources", true, false)
	if bandeau == null:
		push_error("Harnais : le donjon n'a pas de bandeau de la partie.")
	else:
		var ligne_or: Label = bandeau.find_child("LabelGold", true, false)
		var ligne_equipe: Label = bandeau.find_child("LabelEquipeActive", true, false)
		print("Bandeau du donjon : bourse = « ", ligne_or.text if ligne_or != null else "ABSENT",
			" » / équipe = « ", ligne_equipe.text if ligne_equipe != null else "ABSENT", " »")
		print("Lignes cachées : lieu=", bandeau.find_child("LabelLieu", true, false).visible,
			" temps=", bandeau.find_child("LabelTemps", true, false).visible,
			" sauvegarde=", bandeau.find_child("LabelSauvegarde", true, false).visible)

	if not avec_camp:
		return

	camp.ouvrir("Harnais : deux équipes dans le même couloir.")
	await get_tree().process_frame

	var liste: VBoxContainer = camp.find_child("ListeOrdre", true, false)
	if liste == null:
		push_error("Harnais : le camp n'a pas bâti son ordre.")
		return
	var gerer: Button = liste.find_child("Gerer_0", true, false)
	print("« Gérer… » de la première ligne : ", gerer)
	if gerer != null:
		print("Son info-bulle : ", gerer.tooltip_text)
	if avec_menu and not premiers.membres.is_empty():
		camp.call("_on_gerer", premiers.membres[0])


## Une équipe de `combien` membres, DANS le donjon, à la case demandée.
func _equipe(
	nom: String, donjon: FicheSite, case_donjon: Vector2i, combien: int, dans_le_donjon: bool
) -> PartyData:
	var equipe: PartyData = GameState.creer_equipe(nom)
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
