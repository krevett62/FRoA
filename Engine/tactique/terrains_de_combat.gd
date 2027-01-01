class_name TerrainsDeCombat
extends RefCounted

## Les terrains de combat tactique : le catalogue, et la règle qui dit lequel sert.
##
## Le catalogue est le dossier, comme les affixes, les classes et les régions : chaque terrain est une
## `FicheTerrainCombat` déposée dans `dossier` ; le nom du fichier importe peu, c'est son `id` qui compte.
## ⭐ LES SOUS-DOSSIERS SONT LUS AUSSI (récursivement), pour ranger les terrains par mode — par exemple
## `Strategiques/` et `Tactiques/` — sans rien changer aux appelants.
##
## La règle de choix tient dans `pour_le_lieu` : le LIEU déclare un identifiant — un étage de donjon par
## `DonjonEtage.terrain_combat`, une région par `FicheRegion.terrain_combat` —, cet identifiant nomme un
## terrain du dossier, et tout le reste tombe sur l'arène par défaut. Rien dans le jeu ne l'appelle
## encore : c'est pour le plateau le pendant de `FondsDeCombat` pour les images.

const DOSSIER_TERRAINS: String = "res://Resources/TerrainsCombat"

## Le dossier réellement lu. Modifiable, comme `Affixes.dossier` et `DefinitionsRegions.dossier_regions` :
## un appelant peut ainsi lire ses propres terrains au lieu de ceux du jeu.
static var dossier: String = DOSSIER_TERRAINS


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Les CHEMINS des terrains d'un dossier, SOUS-DOSSIERS COMPRIS, triés par chemin. Un dossier absent rend une liste
## vide. C'est le lister que l'éditeur de terrain de combat utilise pour remplir son menu : l'éditeur et le catalogue
## lisent ainsi exactement les mêmes fichiers.
static func chemins(dossier_lu: String = DOSSIER_TERRAINS) -> Array[String]:
	var trouves: Array[String] = []
	_ramasser_les_chemins(dossier_lu, trouves)
	trouves.sort()
	return trouves


## La descente récursive de `chemins` : les `.tres` du dossier, puis ceux de chacun de ses sous-dossiers.
static func _ramasser_les_chemins(dossier_lu: String, trouves: Array[String]) -> void:
	if not DirAccess.dir_exists_absolute(dossier_lu):
		return
	for chemin in FileUtils.get_files_in_dir(dossier_lu, ["tres"]):
		if load(chemin) is FicheTerrainCombat:
			trouves.append(chemin)
	for sous_dossier in DirAccess.get_directories_at(dossier_lu):
		_ramasser_les_chemins(dossier_lu.path_join(sous_dossier), trouves)


## Tous les terrains du dossier — sous-dossiers compris — par ordre d'identifiant.
static func get_tous() -> Array[FicheTerrainCombat]:
	var terrains: Array[FicheTerrainCombat] = []
	for chemin in chemins(dossier):
		# `chemins` a déjà écarté ce qui n'est pas un terrain : on charge ici la fiche relue par le moteur.
		var charge := load(chemin)
		if charge is FicheTerrainCombat:
			terrains.append(charge)
	terrains.sort_custom(func(a, b): return a.id < b.id)
	return terrains


## Le terrain qui porte cet identifiant, ou null. Un identifiant vide ne nomme rien.
static func get_par_id(id_terrain: String) -> FicheTerrainCombat:
	if id_terrain.strip_edges().is_empty():
		return null
	for terrain in get_tous():
		if terrain.id == id_terrain:
			return terrain
	return null


## Le terrain qui DÉSIGNE cette scène comme sa `carte_strategique`, ou null. C'est ainsi qu'une carte stratégique
## retrouve sa fiche : la fiche désigne la scène (`FicheTerrainCombat.carte_strategique`), jamais la scène la fiche —
## comme `FicheRegion.carte_peinte` désigne la carte peinte d'une région. Un chemin vide ne nomme rien.
static func pour_une_scene(chemin_scene: String) -> FicheTerrainCombat:
	if chemin_scene.strip_edges().is_empty():
		return null
	for terrain in get_tous():
		if terrain.carte_strategique != null and terrain.carte_strategique.resource_path == chemin_scene:
			return terrain
	return null


## ==============================================================================
## LA RÈGLE : QUEL TERRAIN POUR CE LIEU
## ==============================================================================

## Le terrain qui sert pour un lieu qui déclare cet identifiant — l'arène par défaut quand rien n'est
## déclaré ou quand l'identifiant ne nomme rien du dossier.
##
## L'arène par défaut porte un `id` VIDE : c'est le seul signal dont dispose un appelant qui veut savoir
## que le lieu n'a rien déclaré de valable (`terrain.id == id_du_lieu`). Elle rend toujours de quoi jouer.
static func pour_le_lieu(id_du_lieu: String) -> FicheTerrainCombat:
	var declare := get_par_id(id_du_lieu)
	if declare != null:
		return declare
	return arene_par_defaut()


## L'arène par défaut : ouverte, sans mur, sans prix particulier, sans fond — la taille du jeu et rien
## d'autre. C'est elle que jouent les étages et les régions qui ne déclarent aucun terrain.
##
## Elle est fabriquée à chaque appel plutôt que gardée : un terrain une fois lu est fait pour être modifié
## (la scène y pose ses créatures), une ressource partagée se garderait d'un combat à l'autre.
static func arene_par_defaut() -> FicheTerrainCombat:
	var arene := FicheTerrainCombat.new()
	arene.id = ""
	arene.nom = Traduction.texte("TERRAIN_COMBAT_ARENE_PAR_DEFAUT_TEXT")
	arene.largeur = GameConstants.LARGEUR_ARENE_PAR_DEFAUT
	arene.hauteur = GameConstants.HAUTEUR_ARENE_PAR_DEFAUT
	return arene
