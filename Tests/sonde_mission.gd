extends Node
## ⚠️⚠️ SONDE DE VÉRIFICATION — ELLE N'APPARTIENT PAS AU JEU, ELLE EST À MOI.
##
## Les essais de `Tests/test_missions.gd` prouvent la CHAÎNE d'une mission (sa carte, ses unités, son camp) sans
## jamais monter d'écran : montés en nus, ils ne dessinent rien. Cette sonde existe pour la seule chose qu'un essai
## ne sait pas dire — À QUOI ÇA RESSEMBLE — et pour lancer une mission AVANT que l'étape 8 (le bouton de ville) ne
## donne au joueur de quoi en déclencher une.
##
## Elle ne sauvegarde rien, ne modifie aucun fichier et ne dure que quelques secondes : elle pose une mission en
## mémoire (`GameState.mission_en_cours`, des données temporaires) et instancie l'écran du plateau, qui la lit.
##
## ⚠️ L'ORDRE EST TOUT : la mission est posée AVANT `add_child`, sinon le `_ready` de l'écran ne la verrait pas.
##
## Pour l'ouvrir : scène `res://Tests/sonde_mission.tscn` (F6), ou `run_scene` dessus.

func _ready() -> void:
	_prendre_une_configuration_strategique()
	GameState.equipe_active = _la_partie_de_la_sonde()
	GameState.mission_en_cours = _la_mission_de_la_sonde()
	GameState.rencontre_en_cours = [] as Array[Dictionary]
	add_child(load("res://Scenes/Battle/combat_tactical.tscn").instantiate())


## ⭐⭐⭐ LA SONDE SE MET DANS LE MODE DE SA MISSION (21 déc. 2026). Une mission EST stratégique — sa carte, ses deux
## camps sans plafond, et surtout ses règles SANS INITIATIVE (voir `ReglesStrategiques`) : c'est là que le joueur
## désigne lui-même l'unité qui agit.
##
## ⚠️⚠️ CE N'EST PAS L'ÉCRAN QUI LE DÉDUIT, et c'est mesuré : il prend ses règles de la CONFIGURATION ACTIVE
## (`GameState.get_regles`), exactement comme l'arène le fait en imposant son mode au lancement. Une mission posée sans
## son mode se joue donc avec l'initiative d'hier — la sonde l'a fait, et la mesure l'a dit (« règles ont-elles une
## initiative ? true »). La sonde pose donc le sien, comme l'arène.
##
## ⚠️ La configuration est trouvée PAR SON MODE, jamais par son nom : l'auteur range et nomme les siennes comme il
## veut. `appliquer(false)` ne touche NI la partie NI la guilde, et n'écrit RIEN sur le disque — c'est le même appel
## que l'arène, et c'est pour cela qu'une sonde ne laisse rien derrière elle.
func _prendre_une_configuration_strategique() -> void:
	for configuration in ConfigurationPartie.charger_du_dossier("res://Resources/Configuration"):
		if configuration != null and configuration.mode_effectif() == GameConstants.ModeDeCombat.STRATEGIQUE:
			configuration.appliquer(false)
			return


## ⚠️⚠️ LA PARTIE PRÊTE SES HÉROS, ET C'EST LE CAS LE PLUS COURANT D'UNE VRAIE MISSION : la troupe occupe la zone
## de la troupe (comme toujours), et les unités de la mission prennent leurs cases NOMMÉES. Les deux camps cohabitent
## sur le même plateau sans se disputer une case — la troupe est posée d'abord, puis les unités prennent leurs
## points, et celles qui n'auraient plus leur case se rabattent sur leur propre zone.
##
## ⚠️ Ces trois créatures sont fabriquées par la sonde, jamais lues d'une sauvegarde : la sonde ne touche à aucune
## partie de l'auteur et n'écrit rien.
func _la_partie_de_la_sonde() -> PartyData:
	var partie := PartyData.new()
	partie.membres = [
		_une_fiche("Chevalier"),
		_une_fiche("Prêtresse"),
		_une_fiche("Voleur"),
	] as Array[FicheEntite]
	return partie


## ⭐⭐⭐ LA FICHE TERRAIN DE L'AUTEUR QUAND IL Y EN A UNE (21 déc. 2026) : c'est elle qui porte TOUT le champ de
## bataille — sa scène peinte donne les TUILES à peindre sous le plateau —, et c'est le seul moyen de VOIR ce que
## le pont fiche terrain → mission apporte vraiment.
## ⚠️ Trouvée par sa PRÉSENCE, jamais par son nom : un terrain stratégique ajouté demain servira aussi. Un terrain
## sans scène peinte ne peint rien : la sonde préfère celui qui en a une. Sans terrain stratégique à scène peinte,
## elle retombe sur sa mission de démonstration.
func _la_mission_de_la_sonde() -> FicheMission:
	for terrain in TerrainsDeCombat.get_tous():
		if terrain == null or terrain.mode != FicheTerrainCombat.Mode.STRATEGIQUE:
			continue
		if terrain.scene_peinte == null:
			continue
		var lue := CarteStrategique.mission_de(terrain)
		if lue != null:
			return lue
	return _la_mission_de_demonstration()


## UNE MISSION DE DÉMONSTRATION, MONTÉE À LA MAIN : six unités du joueur (quatre miliciens sur des cases nommées,
## et deux archers en zone), et neuf envahisseurs en trois groupes — volontairement PLUS que les cinq emplacements
## qu'une rencontre de donjon accepterait.
##
## ⚠️ SA CARTE VIENT DE L'ARÈNE PAR DÉFAUT, qu'on retouche : `arene_par_defaut()` FABRIQUE son terrain à chaque
## appel (elle ne rend jamais la ressource d'un autre), donc on peut la modifier sans rien salir — et on hérite
## ainsi de son fond, qu'un terrain bâti de zéro n'aurait pas.
func _la_mission_de_demonstration() -> FicheMission:
	var terrain := TerrainsDeCombat.arene_par_defaut()
	terrain.id = "sonde_de_mission"
	terrain.nom = "Le champ de la sonde"
	terrain.largeur = 12
	terrain.hauteur = 9

	var mission := FicheMission.new()
	mission.id = "sonde"
	mission.nom = "La démonstration de la sonde"
	mission.description = "Six unités du joueur, neuf envahisseurs : de quoi voir la mission tourner."
	mission.terrain = terrain
	mission.objectif = GameConstants.ObjectifDeMission.BALAYER
	mission.unites = [
		{
			"fiche": _une_fiche("Milice"),
			"quantite": 4,
			"distance": GameConstants.Distance.CLOSE,
			"positions": [Vector2i(1, 2), Vector2i(1, 4), Vector2i(1, 6), Vector2i(1, 8)],
		},
		{
			"fiche": _une_fiche("Archer"),
			"quantite": 2,
			"distance": GameConstants.Distance.MEDIUM,
			"positions": [Vector2i(2, 3), Vector2i(2, 7)],
		},
	]
	mission.ennemis = [
		{ "fiche": _une_fiche("Envahisseur"), "quantite": 4, "distance": GameConstants.Distance.MEDIUM },
		{ "fiche": _une_fiche("Éclaireur"), "quantite": 3, "distance": GameConstants.Distance.LONG },
		{ "fiche": _une_fiche("Chef de bande"), "quantite": 2, "distance": GameConstants.Distance.CLOSE },
	]
	return mission


func _une_fiche(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche
