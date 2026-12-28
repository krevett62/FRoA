extends Node

## LES DEUX TABLES DE RENCONTRES PAR NIVEAU, écrites le 18 déc. 2026 à la demande de l'auteur :
## une pour le bestiaire de 5e (`d20_edited`), une pour celui de Wizardry, toutes deux dans le dossier
## des rencontres du système d20 (c'est ce dossier que réclament les deux configurations de partie).
##
## ⚠️ Ce test ne recopie AUCUNE donnée de contenu : ni un nom de monstre, ni un montant d'or, ni un
## palier. Il vérifie la FORME et les invariants — de quoi tomber si une table est mal écrite ou si un
## monstre d'un autre dossier s'y glisse, jamais si l'auteur change une composition.
##
## Ce qui est vérifié, et pourquoi :
##   • chaque entrée porte son nom (unique), son niveau, son poids et sa plage de niveaux ;
##   • ses groupes tiennent dans la zone de combat (cinq au plus) et portent une distance de combat ;
##   • ⭐ UNE TABLE NE MÉLANGE PAS DEUX DOSSIERS DE MONSTRES : un palier de 5e se compose de créatures
##     de 5e, un palier de Wizardry de créatures de Wizardry (demande explicite de l'auteur) ;
##   • le tirage par niveau ne sort QUE des créatures de la plage demandée ;
##   • ⭐ le trésor de la fiche suit la règle unique de `Butin` : l'or (sa formule `goldvalue`) tombe
##     TOUJOURS quand il est déclaré, la chance ne décide que des objets — et à 100 % de chance, une
##     table qui propose des objets en donne parfois un.

const TABLES := {
	"d20": "res://Resources/Encounters/d20_custom/rencontres_d20_custom.tres",
	"wizardry": "res://Resources/Encounters/d20_custom/rencontres_d20_wizardry.tres",
}
## Le dossier de monstres que chaque table a le droit d'employer (voir test_une_table_par_dossier).
const DOSSIER_ATTENDU := {
	"d20": "res://Resources/Monsters/d20_edited/",
	"wizardry": "res://Resources/Monsters/d20_wizardry/",
}

var echecs: Array[String] = []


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


## La table d'un système, ou null : une table effacée fait sauter ses vérifications, elle ne fait pas
## tomber le test (c'est la règle des tests du projet : ils ne dépendent pas d'une ressource de contenu).
func _table(cle: String) -> FicheRencontre:
	if not ResourceLoader.exists(TABLES[cle]):
		return null
	return load(TABLES[cle])


## ==============================================================================
## 1. LES DEUX TABLES SE CHARGENT
## ==============================================================================

func test_les_deux_tables_se_chargent() -> void:
	_debut("Les deux tables de rencontres se chargent")

	for cle: String in TABLES:
		var table := _table(cle)
		_verifier(table != null, "La table « %s » existe (%s)" % [cle, TABLES[cle]])
		if table == null:
			continue
		# ⭐ UNE rencontre par tirage : chaque entrée porte déjà ses créatures (comme la table du
		# classeur) — la table ne COMPOSE pas une rencontre à partir de plusieurs tirages.
		_egal(table.groupes_monstres, "1d1", "« %s » : une rencontre par tirage" % cle)
		var noms := {}
		for entree in table.rencontres_possibles:
			var nom := str(entree.get("nom", ""))
			_verifier(not nom.is_empty(), "« %s » : chaque rencontre est nommée" % cle)
			_verifier(not noms.has(nom), "« %s » : le nom « %s » est unique" % [cle, nom])
			noms[nom] = true
		print("  %s : %d rencontre(s)" % [cle, table.rencontres_possibles.size()])
		_verifier(table.rencontres_possibles.size() >= 5, "« %s » : elle porte de quoi tirer" % cle)
	_fin("Les deux tables de rencontres se chargent")


## ==============================================================================
## 2. LES ENTRÉES SONT COHÉRENTES
## ==============================================================================

func test_les_entrees_sont_coherentes() -> void:
	_debut("Chaque rencontre porte ses monstres, ses bornes et sa distance")

	for cle: String in TABLES:
		var table := _table(cle)
		if table == null:
			continue
		for entree in table.rencontres_possibles:
			var nom := "%s/%s" % [cle, entree.get("nom", "?")]
			_verifier(int(entree.get("niveau", 0)) >= 1, "%s : un niveau" % nom)
			_verifier(int(entree.get("poids", 0)) >= 1, "%s : un poids de tirage" % nom)
			var minimum := int(entree.get("minlvl", 0))
			var maximum := int(entree.get("maxlvl", 0))
			_verifier(minimum >= 1, "%s : une borne basse" % nom)
			_verifier(minimum <= maximum, "%s : la plage de niveaux est dans le bon sens" % nom)
			# ⭐ Le niveau annoncé doit TOMBER dans la plage : sans quoi une rencontre s'annonce d'un
			# palier et se tire à un autre.
			_verifier(
				int(entree.get("niveau", 0)) >= minimum and int(entree.get("niveau", 0)) <= maximum,
				"%s : le niveau annoncé tombe dans sa plage (%d dans %d-%d)" % [
					nom, int(entree.get("niveau", 0)), minimum, maximum]
			)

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
	_fin("Chaque rencontre porte ses monstres, ses bornes et sa distance")


## ==============================================================================
## 3. UNE TABLE PAR DOSSIER DE MONSTRES — LA RÈGLE DE L'AUTEUR
## ==============================================================================

func test_une_table_par_dossier() -> void:
	_debut("Une table ne mélange jamais deux dossiers de monstres")

	for cle: String in TABLES:
		var table := _table(cle)
		if table == null:
			continue
		var attendu: String = DOSSIER_ATTENDU[cle]
		var intrus := PackedStringArray()
		var dossiers := {}
		for entree in table.rencontres_possibles:
			for groupe in entree["groupes"]:
				var fiche: FicheEntite = groupe.get("fiche", null)
				if fiche == null:
					continue
				var chemin := fiche.resource_path
				dossiers[chemin.get_base_dir() + "/"] = true
				if not chemin.begins_with(attendu):
					intrus.append("%s (%s)" % [fiche.nom, chemin.get_file()])
		_verifier(dossiers.size() == 1, "« %s » n'emploie qu'un dossier de monstres : %s" % [cle, str(dossiers.keys())])
		_verifier(
			intrus.is_empty(),
			"« %s » n'emploie que « %s » — intrus : %s" % [cle, attendu, ", ".join(intrus)]
		)
		print("  %s : %d dossier(s), %d intrus" % [cle, dossiers.size(), intrus.size()])
	_fin("Une table ne mélange jamais deux dossiers de monstres")


## ==============================================================================
## 4. LE TIRAGE PAR NIVEAU
## ==============================================================================

func test_le_tirage_par_niveau() -> void:
	_debut("Le tirage par niveau ne sort que les rencontres de la plage")

	for cle: String in TABLES:
		var table := _table(cle)
		if table == null:
			continue

		# Chaque entrée se retrouve dans les tirages de SA plage, et dans aucune autre.
		for entree in table.rencontres_possibles:
			var nom := "%s/%s" % [cle, entree.get("nom", "?")]
			var minimum := int(entree.get("minlvl", 0))
			var maximum := int(entree.get("maxlvl", 0))
			for niveau in [minimum, int((minimum + maximum) / 2.0), maximum]:
				var trouvee := false
				for candidate in table.get_entrees_pour_niveau(niveau):
					if str(candidate.get("nom", "")) == str(entree.get("nom", "")):
						trouvee = true
				_verifier(trouvee, "%s : tirable au niveau %d (%d-%d)" % [nom, niveau, minimum, maximum])
			for niveau in [minimum - 1, maximum + 1]:
				if niveau < 1:
					continue
				var hors := table.get_entrees_pour_niveau(niveau)
				for candidate in hors:
					var cmin := int(candidate.get("minlvl", 0))
					var cmax := int(candidate.get("maxlvl", 0))
					if cmin > 0 or cmax > 0:
						_verifier(
							niveau >= cmin and niveau <= cmax,
							"%s sort au niveau %d alors qu'elle couvre %d-%d" % [
								str(candidate.get("nom", "?")), niveau, cmin, cmax]
						)

		# Un tirage réel : les créatures viennent bien des rencontres de la plage demandée.
		for entree in table.rencontres_possibles:
			var niveau := int(entree.get("niveau", 1))
			var fiches_du_niveau := {}
			for candidate in table.get_entrees_pour_niveau(niveau):
				for groupe in candidate["groupes"]:
					fiches_du_niveau[groupe["fiche"].get_instance_id()] = true
			for essai in range(6):
				var rencontre := table.tirer_rencontre(niveau)
				_verifier(not rencontre.is_empty(), "« %s » : un tirage de niveau %d donne des monstres" % [cle, niveau])
				_verifier(rencontre.size() <= 5, "« %s » : un tirage ne dépasse pas cinq groupes" % cle)
				for groupe in rencontre:
					_verifier(int(groupe["quantite"]) >= 1, "« %s » : chaque groupe a au moins une créature" % cle)
					_verifier(
						fiches_du_niveau.has(groupe["fiche"].get_instance_id()),
						"« %s » : le tirage ne sort que des créatures du niveau %d" % [cle, niveau]
					)
	_fin("Le tirage par niveau ne sort que les rencontres de la plage")


## ==============================================================================
## 5. LE TRÉSOR DE LA FICHE — L'OR TOMBE TOUJOURS, LA CHANCE NE DÉCIDE QUE DES OBJETS
## ==============================================================================

func test_l_or_et_le_butin() -> void:
	_debut("L'or de la fiche tombe à chaque tirage, et ses objets suivent sa chance")

	for cle: String in TABLES:
		var table := _table(cle)
		if table == null:
			continue
		# ⚠️ AUCUNE VALEUR RECOPIÉE : la formule se lit sur la fiche (`goldvalue`, ou celle de la table de
		# trésor partagée), et l'essai n'éprouve que le MÉCANISME — l'or tombe toujours quand il est
		# déclaré, comme le dit `Butin.or_est_declare`.
		var or_lu := table.get_or_effectif().strip_edges()
		if not Butin.or_est_declare(or_lu):
			continue
		var bas := 999999999
		var haut := -1
		for essai in range(200):
			var or_tire := int(table.tirer_butin().get("gold", 0))
			bas = mini(bas, or_tire)
			haut = maxi(haut, or_tire)
		_verifier(bas > 0, "« %s » : l'or tombe à chaque tirage (%d au plus bas)" % [cle, bas])
		# Les objets : à 100 % de chance, une table qui en propose en donne au moins parfois.
		if table.get_chance_effective() >= 100 and not table.table_de_tresor.is_empty():
			var avec_objet := 0
			for essai in range(60):
				if not (table.tirer_butin().get("items", []) as Array).is_empty():
					avec_objet += 1
			_verifier(avec_objet > 0, "« %s » : à 100 %% de chance, un tirage donne parfois un objet" % cle)
		print("  %s : or %s (tiré %d-%d), chance %d %%, %d objet(s) au catalogue" % [
			cle, or_lu, bas, haut, table.get_chance_effective(), table.table_de_tresor.size()])
	_fin("L'or de la fiche tombe à chaque tirage, et ses objets suivent sa chance")
