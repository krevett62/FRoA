extends Node

## ⭐⭐⭐ OÙ L'ON REPREND UNE PARTIE (voir GameState.scene_pour_equipe, seul endroit qui décide, et
## SaveSlots._scene_de_reprise, qui l'appelle).
##
## ⚠️⚠️ LA RÈGLE EST NÉE D'UN DÉFAUT SIGNALÉ PAR L'AUTEUR le 7 déc. 2026 : « si mon équipe est en chemin, en
## chargeant depuis le slot je me retrouve en ville, alors que par l'autosave je suis bien sur la carte, et il
## faut que je repasse par "partir en exploration" pour la retrouver au bon endroit ».
##
## ⚠️⚠️ CE QUI L'AVAIT CAUSÉ : la règle existait en DEUX copies — celle du hub (juste, et corrigée une
## première fois) et celle de l'écran de chargement (restée à l'ancienne : « le donjon, sinon la ville »).
## Ce fichier garde donc surtout ceci : **il n'y a plus qu'une réponse**, celle du moteur. Un équipe EN CHEMIN
## se reprend SUR LA CARTE, quel que soit l'écran d'où la partie a été sauvegardée.
##
## ⚠️ Aucune valeur n'est recopiée : les scènes viennent de GameConstants, les lieux de DefinitionsSites.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"
## Un lieu de chaque sorte, pris au CATALOGUE du jeu (jamais écrit en dur : ce sont les données de l'auteur).
const VILLE := "cendregarde"
const DONJON := "cryptes_cendregarde"

var etat: Node = null
var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _etat_jeu() -> Node:
	if etat != null:
		return etat
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre != null and arbre.root != null:
		etat = arbre.root.get_node_or_null("GameState")
	if etat == null:
		etat = load("res://Engine/jeu/game_state.gd").new()
	etat.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	return etat


## La scène que l'ÉCRAN DE CHARGEMENT choisirait dans l'état où l'on est.
func _reprise() -> String:
	var ecran: SaveSlots = SaveSlots.new()
	var scene: String = ecran.call("_scene_de_reprise")
	ecran.free()
	return scene


## Ce que le HUB choisirait pour la même équipe : les deux doivent dire la même chose (c'est tout l'objet de
## ce fichier — une règle, deux entrées).
func _reprise_du_hub() -> String:
	var hub: Control = (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	var scene: String = hub.call("scene_pour_equipe", _etat_jeu().equipe_active)
	hub.free()
	return scene


## Une équipe active, posée à un lieu, sur la route ou arrivée.
func _equipe(site_id: String, en_chemin: bool, combien: int = 1) -> PartyData:
	var jeu := _etat_jeu()
	jeu.reinitialiser_partie()
	var equipe: PartyData = jeu.creer_equipe("Les Routards")
	for i in range(combien):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routard%d" % (i + 1)
		jeu.guilde_personnages.append(fiche)
		jeu.ajouter_membre(equipe, fiche)
	var site: FicheSite = DefinitionsSites.get_site(site_id)
	if site != null:
		jeu.definir_site_equipe(equipe, site)
	jeu.equipe_active = equipe
	if en_chemin:
		# ⭐⭐ UNE ÉQUIPE EN ROUTE GARDE LE LIEU QU'ELLE A QUITTÉ (c'est l'arrivée qui l'écrira) : on part donc
		# d'une VILLE les trois fois, comme dans le jeu — c'est ce qui rendait la question de l'ordre si
		# importante.
		equipe.voyage_depart = VILLE
		equipe.voyage_arrivee = DONJON
	return equipe


## ==============================================================================
## 1. L'ÉQUIPE EST SUR LA ROUTE
## ==============================================================================

func test_une_equipe_en_chemin_reprend_sur_la_carte() -> void:
	_debut("Une équipe en chemin reprend sur la carte")
	var jeu := _etat_jeu()

	# ⭐⭐⭐ LE CŒUR DU DÉFAUT : en chemin, la reprise va SUR LA CARTE — que l'équipe vienne d'une ville, d'un
	# donjon, ou de nulle part. C'est la seule façon de retrouver sa place sur la route.
	for depart in [VILLE, DONJON, ""]:
		_equipe(depart, true)
		_egal(
			_reprise(), GameConstants.WORLDMAP,
			"En chemin depuis « %s » : l'écran de chargement rouvre sur la carte" % depart
		)
		# ⭐ ET LE HUB DIT LA MÊME CHOSE : c'est leur divergence qui avait fait le bug.
		_egal(
			_reprise_du_hub(), GameConstants.WORLDMAP,
			"…et le hub aussi (une seule règle pour les deux)"
		)

	# ⚠️ Et une écriture automatique, elle, ne change rien à cette décision.
	jeu.sauvegarder_partie()
	_egal(_reprise(), GameConstants.WORLDMAP, "Après une écriture automatique, on reprend toujours sur la carte")
	_fin("Une équipe en chemin reprend sur la carte")


## ==============================================================================
## 2. L'ÉQUIPE EST LÀ OÙ ELLE EST
## ==============================================================================

func test_on_reprend_la_partie_la_ou_est_l_equipe() -> void:
	_debut("On reprend la partie là où est l'équipe")
	_equipe(VILLE, false)
	_egal(_reprise(), GameConstants.TOWN_HUB, "Une équipe en ville : on reprend en ville")

	_equipe(DONJON, false)
	_egal(_reprise(), GameConstants.DUNGEON_SCENE, "Une équipe au donjon : on reprend dans le donjon")

	# ⚠️⚠️ UNE REPRISE NE S'OUVRE PAS SUR UNE ÉQUIPE QU'ON N'A PAS : sans équipiers, ou sans équipe active du
	# tout, on revient en ville — c'est le seul ajout de l'écran de chargement à la règle du moteur.
	_equipe(DONJON, false, 0)
	_egal(_reprise(), GameConstants.TOWN_HUB, "Sans équipiers, on ne rouvre pas dans le donjon")

	_etat_jeu().equipe_active = null
	_egal(_reprise(), GameConstants.TOWN_HUB, "Sans équipe active, on revient en ville")
	_fin("On reprend la partie là où est l'équipe")
