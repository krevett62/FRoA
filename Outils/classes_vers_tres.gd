## ==============================================================================
## VÉRIFIER LA COUVERTURE DES DÉFINITIONS DE CLASSE ET DE RACE
## ==============================================================================
##
## POURQUOI CET OUTIL NE FABRIQUE PLUS RIEN. Les définitions de classes et de races vivent TOUTES dans
## leurs ressources (`Resources/Classes`, `Resources/Races`) : le code n'en construit plus aucune et
## `DefinitionsPersonnage` n'a plus de repli. Il n'y a donc plus de « valeurs du code » à recopier dans
## un `.tres` — cet outil se contentait de les écrire, et ce rôle a disparu avec les tables du code.
##
## CE QU'IL FAIT DÉSORMAIS
##   • il parcourt les fichiers de `Resources/Classes` / `Resources/Races` ;
##   • il rend dans `sautees` les fichiers déjà écrits (ils sont la DONNÉE, jamais touchés) ;
##   • il rend dans `erreurs` les identifiants demandés qui n'ont AUCUNE ressource ;
##   • il n'écrit rien sur le disque et ne recharge pas les définitions.
##
## COMMENT S'EN SERVIR :
##
##     var outil := load("res://Outils/classes_vers_tres.gd")
##     outil.ecrire_les_classes()                       # vérifie toutes les classes nommées de l'énuméré
##     outil.ecrire_les_races()                         # idem pour les races

## Écrit une ressource par CLASSE. `ids` vide = tous les identifiants nommés de `GameConstants.Classes`.
## ⚠️ Conservé pour la compatibilité : plus rien n'est écrit, le rapport liste l'existant et les manques.
static func ecrire_les_classes(ids: Array = [], _forcer: bool = false) -> Dictionary:
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()
	var trouvees := DefinitionsPersonnage.charger_classes_du_dossier(DefinitionsPersonnage.DOSSIER_CLASSES)
	for id_classe in _ids_de_classes(ids):
		if not trouvees.has(id_classe):
			erreurs.append(
				"aucune ressource pour %s" % DefinitionsPersonnage.identifiant_de_classe(id_classe)
			)
	for def_classe in trouvees.values():
		sautees.append(
			"res://Resources/Classes : %s" % DefinitionsPersonnage.identifiant_de_classe(def_classe.id)
		)
	return _rapport(sautees, erreurs)


## Écrit une ressource par RACE. `ids` vide = tous les identifiants nommés de `GameConstants.Races`.
static func ecrire_les_races(ids: Array = [], _forcer: bool = false) -> Dictionary:
	var erreurs := PackedStringArray()
	var sautees := PackedStringArray()
	var trouvees := DefinitionsPersonnage.charger_races_du_dossier(DefinitionsPersonnage.DOSSIER_RACES)
	for id_race in _ids_de_races(ids):
		if not trouvees.has(id_race):
			erreurs.append(
				"aucune ressource pour %s" % DefinitionsPersonnage.identifiant_de_race(id_race)
			)
	for def_race in trouvees.values():
		sautees.append(
			"res://Resources/Races : %s" % DefinitionsPersonnage.identifiant_de_race(def_race.id)
		)
	return _rapport(sautees, erreurs)


## ==============================================================================
## OUTILS
## ==============================================================================

## Les identifiants demandés, ou tous ceux que l'énuméré nomme (les places gardées sans nom sont ignorées).
static func _ids_de_classes(ids: Array) -> Array:
	if not ids.is_empty():
		return ids
	var liste: Array = []
	for id_classe in GameConstants.Classes.values():
		if GameConstants.NOMS_CLASSES.has(id_classe) and id_classe != GameConstants.Classes.ALL:
			liste.append(id_classe)
	return liste


static func _ids_de_races(ids: Array) -> Array:
	if not ids.is_empty():
		return ids
	var liste: Array = []
	for id_race in GameConstants.Races.values():
		if GameConstants.NOMS_RACES.has(id_race) and id_race != GameConstants.Races.ALL:
			liste.append(id_race)
	return liste


static func _rapport(ecrits: PackedStringArray, erreurs: PackedStringArray) -> Dictionary:
	return {
		"ecrits": PackedStringArray(),
		"erreurs": erreurs,
		"sautees": ecrits,
	}
