extends Node

## LES RENCONTRES IMPORTÉES DU CLASSEUR (d100).
##
## `Docs/VBA/rencontres_vers_tres.gd` écrit UNE table (`FicheRencontre`) dont `rencontres_possibles`
## porte les rencontres PRÉ-FABRIQUÉES de la feuille « Encounter data ». Ce fichier vérifie que
## les DEUX façons de faire une rencontre cohabitent :
##
##   1. LA TABLE DE MONSTRES : une liste de monstres et `groupes_monstres` = le nombre de
##      tirages, qui COMPOSE la rencontre — c'est ce que font les tables écrites à la main.
##      Le test MONTE la sienne (voir `_table_ecrite_a_la_main`) : un test ne doit pas dépendre
##      d'une ressource du projet, qu'on peut effacer (c'est arrivé à celle de démonstration) ;
##   2. LES GROUPES PRÉ-FABRIQUÉS : chaque entrée est un groupe complet avec sa plage de
##      niveaux (`MinLvl`/`MaxLvl`), et on en tire UNE, filtrée par le niveau
##      (`tirer_rencontre(niveau)`).
##
## Le test lit aussi la feuille : un monstre retiré du catalogue fait simplement sauter sa
## rencontre, il ne fait pas échouer la vérification.

const CHEMIN_TABLE := "res://Resources/Encounters/d100_ps4/rencontres_classeur.tres"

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


func _table() -> FicheRencontre:
	if not ResourceLoader.exists(CHEMIN_TABLE):
		return null
	return load(CHEMIN_TABLE)


func _entree(table: FicheRencontre, nom: String) -> Dictionary:
	for entree in table.rencontres_possibles:
		if str(entree.get("nom", "")) == nom:
			return entree
	return {}


## La table ÉCRITE À LA MAIN que ce test monte lui-même : une liste de monstres et un nombre de
## tirages, sans plage de niveaux — la méthode HISTORIQUE, celle qui COMPOSE sa rencontre.
## ⚠️ Aucune ressource du projet n'est lue : un fichier de démonstration effacé ne doit pas faire
## tomber un test.
func _table_ecrite_a_la_main() -> FicheRencontre:
	var monstre := FicheEntite.new()
	monstre.nom = "Gobelin de passage"
	monstre.pv_max = 7
	monstre.pv_actuels = 7
	monstre.degats = "1d6"
	var table := FicheRencontre.new()
	table.rencontres_possibles = [
		{
			"poids": 60,
			"groupes": [{ "fiche": monstre, "min": 2, "max": 2, "distance": GameConstants.Distance.CLOSE }]
		},
		{
			"poids": 40,
			"groupes": [{ "fiche": monstre, "min": 3, "max": 4, "distance": GameConstants.Distance.CLOSE }]
		}
	]
	table.groupes_monstres = "1d1"
	return table


## ==============================================================================
## 1. LA TABLE SE CHARGE
## ==============================================================================

func test_la_table_se_charge() -> void:
	_debut("La table des rencontres du classeur se charge")

	var table := _table()
	_verifier(table != null, "La table existe (%s)" % CHEMIN_TABLE)
	if table == null:
		_fin("La table des rencontres du classeur se charge")
		return

	var nombre := table.rencontres_possibles.size()
	_verifier(nombre >= 50, "Elle porte les rencontres du classeur (%d)" % nombre)
	# UNE rencontre par tirage : une entrée du classeur contient déjà ses créatures.
	_egal(table.groupes_monstres, "1d1", "Le nombre de tirages est de un groupe")

	var noms := {}
	for entree in table.rencontres_possibles:
		var nom := str(entree.get("nom", ""))
		_verifier(not nom.is_empty(), "Chaque rencontre est nommée")
		_verifier(not noms.has(nom), "Le nom « %s » est unique" % nom)
		noms[nom] = true

	print("  %d rencontre(s) pré-fabriquée(s)" % nombre)
	_fin("La table des rencontres du classeur se charge")


## ==============================================================================
## 2. LES ENTRÉES SONT COHÉRENTES
## ==============================================================================

func test_les_entrees_sont_coherentes() -> void:
	_debut("Chaque rencontre porte ses monstres, ses bornes et sa distance")

	var table := _table()
	if table == null:
		_fin("Chaque rencontre porte ses monstres, ses bornes et sa distance")
		return

	for entree in table.rencontres_possibles:
		var nom := str(entree.get("nom", "?"))
		var minimum := int(entree.get("minlvl", 0))
		var maximum := int(entree.get("maxlvl", 0))
		_verifier(int(entree.get("niveau", 0)) >= 1, "%s : un niveau global" % nom)
		_verifier(int(entree.get("poids", 0)) >= 1, "%s : un poids de tirage" % nom)
		if minimum > 0 and maximum > 0:
			_verifier(minimum <= maximum, "%s : la plage de niveaux est dans le bon sens" % nom)

		var groupes: Array = entree.get("groupes", [])
		_verifier(not groupes.is_empty(), "%s : au moins un groupe" % nom)
		_verifier(groupes.size() <= 5, "%s : pas plus de cinq groupes (la zone de combat)" % nom)
		for groupe in groupes:
			var fiche: FicheEntite = groupe.get("fiche", null)
			_verifier(fiche != null, "%s : le groupe a une fiche" % nom)
			if fiche == null:
				continue
			_verifier(not fiche.nom.is_empty(), "%s : la fiche est nommée" % nom)
			_verifier(int(groupe.get("min", 0)) >= 1, "%s : au moins une créature" % nom)
			_verifier(
				int(groupe.get("max", 0)) >= int(groupe.get("min", 0)),
				"%s : les bornes du nombre sont dans le bon sens" % nom
			)
			var distance := int(groupe.get("distance", 0))
			_verifier(
				distance >= GameConstants.Distance.CLOSE and distance <= GameConstants.Distance.LONG,
				"%s : la distance est une distance de combat (%d)" % [nom, distance]
			)

	# Le contrôle croisé : « Basement-3 » est « Zoran Bult ×1 + Xanafalgue ×2 » dans la feuille.
	var basements := _entree(table, "Basement-3")
	if not basements.is_empty():
		var noms_groupes := PackedStringArray()
		for groupe in basements["groupes"]:
			var fiche: FicheEntite = groupe["fiche"]
			noms_groupes.append("%s×%d" % [fiche.nom, groupe["min"]])
		_verifier(
			"Zoran Bult×1" in noms_groupes and "Xanafalgue×2" in noms_groupes,
			"Basement-3 correspond à la feuille (%s)" % ", ".join(noms_groupes)
		)
		_egal(int(basements["minlvl"]), 1, "Basement-3 est une rencontre de niveau 1")
		_egal(int(basements["maxlvl"]), 1, "…et elle s'arrête à 1")

	# Le préfixe « PS4- » du classeur (les monstres pas encore retouchés dans Excel) est retiré
	# du nom comme du fichier par l'import : aucune rencontre ne doit plus citer un monstre qui
	# le porterait encore.
	var avec_prefixe := PackedStringArray()
	for entree in table.rencontres_possibles:
		for groupe in entree["groupes"]:
			var fiche: FicheEntite = groupe["fiche"]
			if str(fiche.nom).to_lower().begins_with("ps4"):
				avec_prefixe.append(fiche.nom)
	_verifier(
		avec_prefixe.is_empty(),
		"Aucune rencontre ne cite un monstre resté préfixé : %s" % ", ".join(avec_prefixe)
	)

	_fin("Chaque rencontre porte ses monstres, ses bornes et sa distance")


## ==============================================================================
## 3. LES DEUX MÉTHODES COHABITENT
## ==============================================================================

func test_le_tirage_par_niveau() -> void:
	_debut("On tire UNE rencontre du classeur, filtrée par le niveau")

	var table := _table()
	if table == null:
		_fin("On tire UNE rencontre du classeur, filtrée par le niveau")
		return

	# Sans niveau demandé, toutes les rencontres sont tirables : c'est la méthode HISTORIQUE.
	_egal(
		table.get_entrees_pour_niveau(0).size(), table.rencontres_possibles.size(),
		"Sans niveau, toutes les rencontres restent tirables"
	)

	# À un niveau donné, seules celles dont la plage l'encadre.
	for niveau in [1, 2, 5]:
		var entrees := table.get_entrees_pour_niveau(niveau)
		_verifier(not entrees.is_empty(), "Le niveau %d a des rencontres" % niveau)
		for entree in entrees:
			var minimum := int(entree.get("minlvl", 0))
			var maximum := int(entree.get("maxlvl", 0))
			if minimum > 0 or maximum > 0:
				_verifier(
					niveau >= minimum and niveau <= maximum,
					"%s ne devrait pas sortir au niveau %d (%d-%d)" % [entree.get("nom", "?"), niveau, minimum, maximum]
				)

	# Un tirage réel : UN groupe (ou plusieurs si l'entrée en porte), jamais plus de cinq, et
	# les créatures viennent bien d'une rencontre du niveau demandé.
	var fiches_du_niveau := {}
	for entree in table.get_entrees_pour_niveau(1):
		for groupe in entree["groupes"]:
			fiches_du_niveau[groupe["fiche"].get_instance_id()] = true

	for essai in range(20):
		var rencontre := table.tirer_rencontre(1)
		_verifier(not rencontre.is_empty(), "Un tirage de niveau 1 donne des monstres")
		_verifier(rencontre.size() <= 5, "Un tirage ne dépasse jamais cinq groupes")
		for groupe in rencontre:
			_verifier(int(groupe["quantite"]) >= 1, "Chaque groupe a au moins une créature")
			_verifier(
				fiches_du_niveau.has(groupe["fiche"].get_instance_id()),
				"Le tirage ne sort que des créatures du niveau demandé"
			)

	# LA MÉTHODE HISTORIQUE, ÉCRITE À LA MAIN, N'A PAS BOUGÉ : une table qui n'a pas de plage de
	# niveaux compose toujours sa rencontre à partir de son nombre de tirages.
	var ancienne := _table_ecrite_a_la_main()
	_verifier(not ancienne.tirer_rencontre().is_empty(), "Une table écrite à la main compose encore sa rencontre")
	_verifier(
		not ancienne.tirer_rencontre(1).is_empty(),
		"…y compris quand on lui demande un niveau (elle n'a pas de plage : elle reste tirable)"
	)
	_egal(ancienne.tirer_rencontre().size(), 1, "Un seul tirage, comme « groupes_monstres » l'annonce")

	_fin("On tire UNE rencontre du classeur, filtrée par le niveau")
