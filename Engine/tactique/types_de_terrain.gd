class_name TypesDeTerrain
extends RefCounted

## Les types de terrain : le catalogue.
##
## Le catalogue est le dossier, comme les terrains de combat, les affixes, les classes et les régions :
## chaque type est une `FicheTypeDeTerrain` déposée dans `dossier` ; c'est l'`id` du type qui compte, pas le
## nom du fichier.
##
## Ce catalogue n'est PAS la liste des cases d'un plateau : il dit QUELS TYPES EXISTENT (« le marais », « la
## forêt »), pas OÙ ils sont. Une case qui porte « le marais » range la ressource elle-même, pas son
## identifiant (voir `FicheTerrainCombat.cases` et `PlateauTactique.types`) : deux cases du même type
## partagent la même fiche, rien n'a besoin d'être relu au moment de jouer.
##
## Doublon voulu de `TerrainsDeCombat` : les terrains de combat sont les GRANDS décors (une salle, une
## clairière, tout un plateau), les types de terrain sont les cases d'un plateau.

const DOSSIER_TYPES: String = "res://Resources/Terrains"

## Le dossier réellement lu. Modifiable, comme `TerrainsDeCombat.dossier` et
## `DefinitionsRegions.dossier_regions` : un appelant peut ainsi lire ses propres types dans un dossier à lui.
static var dossier: String = DOSSIER_TYPES


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Tous les types du dossier, par ordre d'identifiant.
static func get_tous() -> Array[FicheTypeDeTerrain]:
	var types: Array[FicheTypeDeTerrain] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		# On ignore ce qui n'est pas un type de terrain, sans erreur : le dossier peut contenir autre chose. Une
		# affectation typée lèverait une erreur d'exécution et emporterait toute la liste.
		var charge := load(chemin)
		if charge is FicheTypeDeTerrain:
			types.append(charge)
	types.sort_custom(func(a, b): return a.id < b.id)
	return types


## Le type qui porte cet identifiant, ou null. Un identifiant vide ne nomme rien.
static func get_par_id(id_type: String) -> FicheTypeDeTerrain:
	if id_type.strip_edges().is_empty():
		return null
	for type_du_sol in get_tous():
		if type_du_sol.id == id_type:
			return type_du_sol
	return null


## Le type qui porte ce nom, ou null — la même lecture que par identifiant, pour qui écrit du contenu à la
## main. La comparaison ignore la casse et les espaces autour, jamais les accents : « Forêt » et « forêt »
## sont le même nom, « foret » n'en est pas un.
static func get_par_nom(nom_cherche: String) -> FicheTypeDeTerrain:
	var cherche := nom_cherche.strip_edges()
	if cherche.is_empty():
		return null
	for type_du_sol in get_tous():
		if type_du_sol.nom.strip_edges().nocasecmp_to(cherche) == 0:
			return type_du_sol
	return null
