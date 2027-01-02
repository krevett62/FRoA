extends Node

## ⭐⭐⭐ LE POURCENTAGE DE LA ROUTE CALME : un créneau sans événement majeur ne tente un événement mineur
## que dans ce pourcentage de cas, réglé sur la région (`FicheRegion.chance_evenement_mineur`, et
## `chance_evenement_mineur_nuit` la nuit — -1 = comme le jour). C'est ce qui permet de garder la même
## fréquence d'événements mineurs quand on raccourcit la cadence du créneau.
##
## Ce que la suite éprouve, c'est le MÉCANISME — jamais une valeur de donnée du projet :
##   • la fiche règle le pourcentage (jour, et nuit qui suit le jour tant qu'elle n'est pas réglée) ;
##   • `Voyage.tenter_evenement_de_route_calme` respecte les deux bornes (0 = jamais, 100 = toujours) et
##     laisse le hasard trancher entre les deux ;
##   • sur la carte (`worldmap._clore_le_creneau`), un créneau sans événement majeur n'écrit AUCUN événement
##     mineur quand le pourcentage est à 0, et en écrit un quand il est à 100.

const DOSSIER_ESSAI: String = "user://test_tmp/chance_mineur"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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


func _logs_contiennent(logs: Array, texte: String) -> bool:
	for ligne in logs:
		if str(ligne).contains(texte):
			return true
	return false


## ==============================================================================
## LES ESSAIS
## ==============================================================================

func test_la_fiche_regle_le_pourcentage_mineur() -> void:
	_debut("La fiche règle le pourcentage d'événement mineur")
	var region := FicheRegion.new()
	region.chance_evenement_mineur = 37
	region.chance_evenement_mineur_nuit = -1
	_egal(region.get_chance_evenement_mineur(false), 37.0, "Le jour lit son pourcentage")
	_egal(region.get_chance_evenement_mineur(true), 37.0, "Nuit non réglée (-1) : elle suit le jour")
	region.chance_evenement_mineur_nuit = 0
	_egal(region.get_chance_evenement_mineur(true), 0.0, "Nuit réglée à 0 : elle l'emporte sur le jour")
	region.chance_evenement_mineur_nuit = 100
	_egal(region.get_chance_evenement_mineur(true), 100.0, "Nuit réglée à 100 : elle l'emporte aussi")
	_egal(region.get_chance_evenement_mineur(false), 37.0, "…et le jour garde son propre réglage")
	_fin("La fiche règle le pourcentage d'événement mineur")


func test_le_jet_respecte_le_pourcentage() -> void:
	_debut("La route calme se tente selon le pourcentage")
	var region := FicheRegion.new()
	var jour := TempsJeu.new(1, 10.0)
	var nuit := TempsJeu.new(1, 23.0)
	var essais := 200

	# --- 0 % : jamais tentée, ni le jour ni la nuit.
	region.chance_evenement_mineur = 0
	region.chance_evenement_mineur_nuit = 0
	var toujours_non := true
	for i in essais:
		var tente_jour := Voyage.tenter_evenement_de_route_calme(region, jour)
		var tente_nuit := Voyage.tenter_evenement_de_route_calme(region, nuit)
		if tente_jour or tente_nuit:
			toujours_non = false
	_verifier(toujours_non, "À 0 %, la route calme n'est jamais tentée (jour comme nuit)")

	# --- 100 % : toujours tentée, ni le jour ni la nuit.
	region.chance_evenement_mineur = 100
	region.chance_evenement_mineur_nuit = 100
	var toujours_oui := true
	for i in essais:
		var tente_jour := Voyage.tenter_evenement_de_route_calme(region, jour)
		var tente_nuit := Voyage.tenter_evenement_de_route_calme(region, nuit)
		if not tente_jour or not tente_nuit:
			toujours_oui = false
	_verifier(toujours_oui, "À 100 %, la route calme est toujours tentée (jour comme nuit)")

	# --- Entre les deux : le hasard tranche.
	region.chance_evenement_mineur = 50
	region.chance_evenement_mineur_nuit = -1
	var oui := 0
	var non := 0
	for i in essais:
		if Voyage.tenter_evenement_de_route_calme(region, jour):
			oui += 1
		else:
			non += 1
	_verifier(oui > 0 and non > 0,
		"À un pourcentage intermédiaire, le hasard tranche (%d oui, %d non sur %d)" % [oui, non, essais])

	# --- La nuit a SON réglage : un jour à 100 ne force pas la nuit à tenter.
	region.chance_evenement_mineur = 100
	region.chance_evenement_mineur_nuit = 0
	_verifier(not Voyage.tenter_evenement_de_route_calme(region, nuit),
		"Nuit à 0 : même avec un jour à 100, la route calme n'est pas tentée la nuit")
	_verifier(Voyage.tenter_evenement_de_route_calme(region, jour),
		"…et le jour, lui, reste tenté")

	# --- Sans horloge, c'est le réglage du jour qui s'applique.
	region.chance_evenement_mineur = 0
	region.chance_evenement_mineur_nuit = 100
	_verifier(not Voyage.tenter_evenement_de_route_calme(region),
		"Sans horloge, c'est le pourcentage du jour qui décide")
	_fin("La route calme se tente selon le pourcentage")


## ⭐⭐ Le gate branché sur la carte : le créneau sans majeur n'atteint la table des événements mineurs que
## si le pourcentage de la région le permet. L'essai fabrique son propre catalogue dans un dossier de test —
## aucun fichier de l'auteur n'est lu — et un DD de 0 en d20 réussit toujours : seul le pourcentage décide.
func test_la_carte_ne_tente_le_mineur_que_selon_le_pourcentage() -> void:
	_debut("La carte n'écrit un événement mineur que selon le pourcentage")
	var configuration := ConfigurationPartie.get_active()
	var dossier_avant: String = configuration.dossier_evenements_voyage
	var regles_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	var dossier_essai: String = DOSSIER_ESSAI
	var sous_dossier: String = dossier_essai.path_join(EvenementsVoyage.SOUS_DOSSIER_MINEURS)
	DirAccess.make_dir_recursive_absolute(sous_dossier)
	var chemin: String = sous_dossier.path_join("ev_mineur_pourcentage_essai.tres")
	var competences := Competences.get_ids()
	_verifier(not competences.is_empty(), "Le catalogue propose au moins une compétence pour l'épreuve")
	if competences.is_empty():
		_fin("La carte n'écrit un événement mineur que selon le pourcentage")
		return
	var evenement := EvenementVoyage.new()
	evenement.id = "ev_mineur_pourcentage_essai"
	evenement.nom = "L'épreuve du pourcentage"
	evenement.competences.append(competences[0])
	evenement.dd = 0
	_egal(ResourceSaver.save(evenement, chemin), OK,
		"L'événement mineur d'essai est écrit dans le dossier de test")
	configuration.dossier_evenements_voyage = dossier_essai
	EvenementsVoyage.vider_le_cache()
	_egal(EvenementsVoyage.get_mineurs().size(), 1, "Le catalogue d'essai a un événement mineur")

	# Tous les chemins d'écriture sont redirigés vers les dossiers d'essai (jamais la partie du joueur).
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	var region := FicheRegion.new()
	region.id = "region_essai_pourcentage"
	region.chance_evenement_par_heure = 0
	region.chance_evenement_par_heure_nuit = 0
	region.chance_evenement_mineur = 0
	region.chance_evenement_mineur_nuit = 0
	GameState.region = region
	var destination := FicheSite.new()
	destination.id = "destination_essai_pourcentage"
	destination.type = GameConstants.TYPE_SITE.SITE

	var carte: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	equipe.voyage_depart = "depart_essai"
	equipe.voyage_arrivee = "arrivee_essai"
	equipe.voyage_distance_totale = 1000.0
	equipe.voyage_distance_parcourue = 0.0
	carte.set("_voyage_destination", destination)
	carte.set("_voyage_heures_restantes", 10.0)
	var creneau := minf(region.get_heures_par_creneau(false), 10.0)

	# --- 1. POURCENTAGE À 0 : la route reste calme, AUCUN événement mineur.
	carte.set("_heures_du_creneau", creneau)
	var ferme: Dictionary = carte.call("_clore_le_creneau", true)
	var logs_ferme: Array = ferme["logs"]
	_verifier(not _logs_contiennent(logs_ferme, evenement.nom),
		"À 0 %, le créneau ne conte aucun événement mineur")

	# --- 2. POURCENTAGE À 100 : l'événement mineur est tenté et réussit (DD 0).
	region.chance_evenement_mineur = 100
	region.chance_evenement_mineur_nuit = 100
	equipe.voyage_distance_parcourue = 0.0
	carte.set("_voyage_heures_restantes", 10.0)
	carte.set("_heures_du_creneau", creneau)
	var ouvert: Dictionary = carte.call("_clore_le_creneau", true)
	var logs_ouvert: Array = ouvert["logs"]
	_verifier(_logs_contiennent(logs_ouvert, evenement.nom),
		"À 100 %, le créneau conte l'événement mineur réussi")

	carte.queue_free()
	await get_tree().process_frame
	configuration.dossier_evenements_voyage = dossier_avant
	EvenementsVoyage.vider_le_cache()
	var fichiers := DirAccess.open(sous_dossier)
	if fichiers != null:
		for fichier in fichiers.get_files():
			DirAccess.remove_absolute(sous_dossier.path_join(fichier))
	DirAccess.remove_absolute(sous_dossier)
	if DirAccess.dir_exists_absolute(dossier_essai):
		DirAccess.remove_absolute(dossier_essai)
	GameState.region = null
	GameState.systeme_de_regles = regles_avant
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()
	_fin("La carte n'écrit un événement mineur que selon le pourcentage")
