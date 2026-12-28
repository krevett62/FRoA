extends Node

## ⭐⭐⭐ LA PRÉPARATION DU TEMPS RÉEL (demande de l'auteur, 12 déc. 2026 : « le moteur de combat actuel
## pourrait également servir … à un action RPG … sans modifier le moteur actuel, j'aimerais ajouter des
## variables »).
##
## Ce fichier éprouve les TROIS choses ajoutées — et surtout qu'elles sont INERTES : rien de ce qu'elles
## portent ne change le crawler au tour par tour.
##
## ⚠️ AUCUNE VALEUR DE GameConstants N'EST RECOPIÉE ICI : les deux facteurs sont LUS (PIXELS_PAR_CASE,
## SECONDES_PAR_ROUND), et les attentes en découlent.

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


## ==============================================================================
## 1. LES UNITÉS : DES CASES, UN FACTEUR, ET RIEN QUI BOUGE
## ==============================================================================

func test_les_facteurs_et_la_vitesse() -> void:
	_debut("Les facteurs de conversion et la vitesse d'une créature")

	_verifier(GameConstants.PIXELS_PAR_CASE > 0.0, "Une case fait des pixels (%f)" % GameConstants.PIXELS_PAR_CASE)
	_verifier(
		GameConstants.SECONDES_PAR_ROUND > 0.0,
		"Un round dure des secondes (%f)" % GameConstants.SECONDES_PAR_ROUND
	)

	# ⭐ LA CONVERSION SE LIT DANS LES CONSTANTES, elle ne se recopie pas : deux cases valent deux fois le
	# facteur, et c'est le moteur qui le dit.
	_egal(
		GameConstants.pixels_de_cases(2.0),
		2.0 * GameConstants.PIXELS_PAR_CASE,
		"Deux cases font deux fois le facteur"
	)

	# ⚠️ L'ÉTAT PAR DÉFAUT EST LE SILENCE : une créature neuve n'a AUCUNE vitesse, et rien n'est changé pour
	# elle — c'est la promesse faite à l'auteur (« cela ne modifie pas le moteur actuel »).
	var creature := FicheEntite.new()
	_egal(creature.vitesse_cases, 0.0, "Une créature neuve ne déclare aucune vitesse")
	_egal(creature.get_pixels_par_seconde(), 0.0, "…et sa vitesse en pixels est nulle, pas une erreur")

	# Une vitesse déclarée se convertit par les DEUX facteurs : des cases par round en pixels par seconde.
	creature.vitesse_cases = 3.0
	_egal(
		creature.get_pixels_par_seconde(),
		GameConstants.pixels_de_cases(3.0) / GameConstants.SECONDES_PAR_ROUND,
		"Trois cases par round se convertissent en pixels par seconde"
	)

	# ⭐ LES DEUX CHAMPS DES OBJETS ET DES POUVOIRS, inertes eux aussi.
	var objet := FicheItem.new()
	_egal(objet.speed_factor, 0.0, "Un objet neuf ne touche pas à la vitesse")
	_egal(objet.range_squares, 0, "…et n'impose aucune portée")
	var pouvoir := FicheCapacite.new()
	_egal(pouvoir.speed_factor, 0.0, "Un pouvoir neuf ne touche pas à la vitesse")
	_egal(pouvoir.range_squares, 0, "…et n'impose aucune portée")

	_fin("Les facteurs de conversion et la vitesse d'une créature")


## ==============================================================================
## 2. LES TABLES DE BUTIN PONDÉRÉES
## ==============================================================================

func test_les_tables_de_butin_ponderees() -> void:
	_debut("Les tables de butin pondérées d'une créature")

	var commune := FicheTresor.new()
	commune.id = "commune"
	var legendaire := FicheTresor.new()
	legendaire.id = "legendaire"
	var creature := FicheEntite.new()

	# ⭐ SANS RIEN DÉCLARER, C'EST LA TABLE PAR DÉFAUT QUI RÉPOND : une donnée muette ne change rien, et les
	# créatures d'aujourd'hui — qui n'ont que `fiche_tresor` — continuent de donner la même chose.
	creature.fiche_tresor = commune
	_egal(creature.choisir_une_table_de_tresor(), commune, "Sans table pondérée, la fiche de butin répond")

	# Une seule table, et un poids pour elle : elle sort TOUJOURS (les autres poids sont nuls, donc jamais tirés).
	creature.tables_de_tresor.append(legendaire)
	creature.poids_des_tables.append(0) # le poids de « rien »
	creature.poids_des_tables.append(10) # celui de la table
	for _essai in range(20):
		_egal(creature.choisir_une_table_de_tresor(), legendaire, "La table au poids positif sort")

	# ⚠️ LE PREMIER POIDS EST CELUI DE N'AVOIR RIEN : avec lui seul, la créature ne lâche jamais de table —
	# c'est ainsi qu'on écrit « une fois sur dix, rien du tout ».
	creature.poids_des_tables[0] = 10
	creature.poids_des_tables[1] = 0
	for _essai in range(20):
		_egal(creature.choisir_une_table_de_tresor(), null, "Le poids de « rien » l'emporte : aucune table")

	# ⚠️ UNE TABLE SANS POIDS NE TOMBE JAMAIS (le « poids 0 = jamais » du projet) — et si AUCUN poids n'est
	# écrit du tout, on retombe sur la fiche de butin : la donnée muette ne change rien.
	creature.poids_des_tables = [] as Array[int]
	_egal(creature.choisir_une_table_de_tresor(), commune, "Aucun poids écrit : la fiche de butin répond")

	# ⭐ LE HASARD PASSE PAR LA RÈGLE DU PROJET (`FicheRencontre.tirer_entree_ponderee`) : deux tables de même
	# poids sortent toutes les deux. Une graine fixe, pour que le test soit le même à chaque lancement.
	creature.tables_de_tresor.append(commune)
	creature.poids_des_tables.append(0)
	creature.poids_des_tables.append(5)
	creature.poids_des_tables.append(5)
	seed(20261212)
	var vues := {}
	for _essai in range(200):
		var tiree := creature.choisir_une_table_de_tresor()
		vues[tiree.id if tiree != null else "rien"] = true
	_verifier(vues.has("legendaire"), "Un tirage donne la table légendaire")
	_verifier(vues.has("commune"), "…et un autre la commune")
	_verifier(not vues.has("rien"), "…mais jamais « rien » : son poids est à 0")

	_fin("Les tables de butin pondérées d'une créature")
