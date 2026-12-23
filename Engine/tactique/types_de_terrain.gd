class_name TypesDeTerrain
extends RefCounted

## ⭐⭐⭐ LES TYPES DE TERRAIN : LE CATALOGUE (23 déc. 2026).
##
## ⭐ LE CATALOGUE EST LE DOSSIER, comme les terrains de combat, les affixes, les classes et les régions :
## chaque type de terrain est une `FicheTypeDeTerrain` déposée dans `dossier`. L'auteur en écrit autant qu'il
## veut et n'a donc rien à énumérer nulle part — et le nom du fichier lui-même lui importe peu, c'est l'`id`
## du type qui compte.
##
## ⚠️⚠️ CE CATALOGUE N'EST PAS LA LISTE DES CASES D'UN PLATEAU : il dit QUELS TYPES EXISTENT (« le marais »,
## « la forêt »), pas OÙ ils sont. Une case qui porte « le marais » range la ressource elle-même, pas son
## identifiant (voir `FicheTerrainCombat.cases` et `PlateauTactique.types`) : deux cases du même type
## partagent donc la même fiche, et rien n'a besoin d'être relu au moment de jouer.
##
## ⚠️ C'EST UN DOUBLON VOULU DE `TerrainsDeCombat` — même forme, autre sujet —, et non une abstraction à
## deux têtes : les terrains de combat sont les GRANDS décors (une salle, une clairière, tout un plateau),
## les types de terrain sont les cases d'un plateau. Les confondre demanderait un jour de les démêler.

const DOSSIER_TYPES: String = "res://Resources/Terrains"

## Le dossier réellement lu. ⚠️ Modifiable, comme `TerrainsDeCombat.dossier` et `DefinitionsRegions.dossier_regions` :
## c'est ainsi qu'un test fabrique ses propres types dans un dossier à lui, au lieu de lire ceux du jeu.
static var dossier: String = DOSSIER_TYPES


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Tous les types du dossier, par ordre d'identifiant.
static func get_tous() -> Array[FicheTypeDeTerrain]:
	var types: Array[FicheTypeDeTerrain] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		# ⚠️ ON IGNORE CE QUI N'EST PAS UN TYPE DE TERRAIN, SANS ERREUR : le dossier peut contenir autre chose
		# — un essai, un fichier posé là par mégarde. Une affectation typée lèverait une erreur d'exécution, que
		# ce projet traite comme un échec, et qui emporterait toute la liste. On regarde avant de ranger.
		var charge := load(chemin)
		if charge is FicheTypeDeTerrain:
			types.append(charge)
	types.sort_custom(func(a, b): return a.id < b.id)
	return types


## Le type qui porte cet identifiant, ou null. ⚠️ Un identifiant vide ne nomme rien, comme partout.
static func get_par_id(id_type: String) -> FicheTypeDeTerrain:
	if id_type.strip_edges().is_empty():
		return null
	for type_du_sol in get_tous():
		if type_du_sol.id == id_type:
			return type_du_sol
	return null


## LE TYPE QUI PORTE CE NOM, ou null — la même lecture que par identifiant, pour qui écrit du contenu à la
## main. ⚠️ La comparaison ignore la casse et les espaces autour, jamais les accents : « Forêt » et « forêt »
## sont le même nom, « foret » n'en est pas un.
static func get_par_nom(nom_cherche: String) -> FicheTypeDeTerrain:
	var cherche := nom_cherche.strip_edges()
	if cherche.is_empty():
		return null
	for type_du_sol in get_tous():
		if type_du_sol.nom.strip_edges().nocasecmp_to(cherche) == 0:
			return type_du_sol
	return null
