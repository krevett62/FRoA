class_name TerrainsDeCombat
extends RefCounted

## ⭐⭐⭐ LES TERRAINS DE COMBAT TACTIQUE : le catalogue, et LA RÈGLE QUI DIT LEQUEL SERT (13 déc. 2026).
##
## Demande de l'auteur : « j'aimerais utiliser des fonds différents effectivement en fonction des combats »,
## puis, sur la grille qui va avec : « une ressource de terrain, avec un défaut ».
##
## ⭐ LE CATALOGUE EST LE DOSSIER, comme les affixes, les classes et les régions : chaque terrain est une
## `FicheTerrainCombat` déposée dans `dossier`. L'auteur n'a donc rien à énumérer nulle part, et le nom du
## fichier lui-même lui importe peu (c'est l'`id` du terrain qui compte).
##
## ⭐⭐ LA RÈGLE DE CHOIX, EN UN SEUL ENDROIT (`pour_le_lieu`) : le LIEU déclare un identifiant — un étage de
## donjon par `DonjonEtage.terrain_combat`, une région par `FicheRegion.terrain_combat` —, cet identifiant
## nomme un terrain du dossier, et TOUT LE RESTE tombe sur l'arène par défaut : rien de déclaré, un
## identifiant qui ne nomme rien, un dossier vide. Une donnée muette ne change donc rien — les étages et les
## régions d'aujourd'hui, qui n'en déclarent aucun, jouent sur une arène ouverte comme avant.
##
## ⚠️ RIEN DANS LE JEU NE L'APPELLE ENCORE : c'est, pour le plateau, le pendant de ce que `FondsDeCombat`
## fait pour les images. La scène tactique l'appellera.

const DOSSIER_TERRAINS: String = "res://Resources/TerrainsCombat"

## Le dossier réellement lu. ⚠️ Modifiable, comme `Affixes.dossier` et `DefinitionsRegions.dossier_regions` :
## c'est ainsi qu'un test fabrique ses propres terrains dans un dossier à lui, au lieu de lire ceux du jeu.
static var dossier: String = DOSSIER_TERRAINS


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Tous les terrains du dossier, par ordre d'identifiant.
static func get_tous() -> Array[FicheTerrainCombat]:
	var terrains: Array[FicheTerrainCombat] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		# ⚠️ ON IGNORE CE QUI N'EST PAS UN TERRAIN, SANS ERREUR : le dossier peut contenir autre chose — un
		# essai, un fichier posé là par mégarde. Une affectation typée lèverait une erreur d'exécution, que ce
		# projet traite comme un échec, et qui emporterait toute la liste. On regarde avant de ranger.
		var charge := load(chemin)
		if charge is FicheTerrainCombat:
			terrains.append(charge)
	terrains.sort_custom(func(a, b): return a.id < b.id)
	return terrains


## Le terrain qui porte cet identifiant, ou null. ⚠️ Un identifiant vide ne nomme rien, comme partout.
static func get_par_id(id_terrain: String) -> FicheTerrainCombat:
	if id_terrain.strip_edges().is_empty():
		return null
	for terrain in get_tous():
		if terrain.id == id_terrain:
			return terrain
	return null


## ==============================================================================
## LA RÈGLE : QUEL TERRAIN POUR CE LIEU
## ==============================================================================

## LE TERRAIN QUI SERT pour un lieu qui déclare cet identifiant — l'arène par défaut quand rien n'est déclaré
## ou quand l'identifiant ne nomme rien du dossier.
##
## ⚠️ L'ARÈNE PAR DÉFAUT PORTE UN `id` VIDE : c'est le SEUL signal dont dispose un appelant qui veut savoir
## que le lieu n'a rien déclaré de valable (`terrain.id == id_du_lieu`). Cette fonction ne crie pas — elle
## rend toujours de quoi jouer, un combat ne s'interrompant pas parce qu'un identifiant est mal écrit.
static func pour_le_lieu(id_du_lieu: String) -> FicheTerrainCombat:
	var declare := get_par_id(id_du_lieu)
	if declare != null:
		return declare
	return arene_par_defaut()


## L'ARÈNE PAR DÉFAUT : ouverte, sans mur, sans prix particulier, sans fond — la taille du jeu et rien
## d'autre. C'est elle que jouent les étages et les régions qui ne déclarent aucun terrain.
##
## ⭐ ELLE EST FABRIQUÉE À CHAQUE APPEL, plutôt que gardée : un terrain une fois lu est fait pour être modifié
## (la scène y pose ses créatures), et une ressource partagée se garderait d'un combat à l'autre.
static func arene_par_defaut() -> FicheTerrainCombat:
	var arene := FicheTerrainCombat.new()
	arene.id = ""
	arene.nom = "Arène par défaut"
	arene.largeur = GameConstants.LARGEUR_ARENE_PAR_DEFAUT
	arene.hauteur = GameConstants.HAUTEUR_ARENE_PAR_DEFAUT
	return arene
