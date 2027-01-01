class_name CarteRegionale

## LE PONT ENTRE UNE CARTE RÉGIONALE PEINTE ET LA PARTIE — le pendant hexcrawl de `CarteStrategique`.
##
## Une carte régionale peinte est une SCÈNE, déposée dans `res://Scenes/Maps/Regions` (une par région, ex.
## `terres_oubliees.tscn`), et déclarée par la région (`FicheRegion.carte_peinte`) :
##   • un ou plusieurs `TileMapLayer` dont le `TileSet` est l'atlas hexagone du projet
##     (`res://Assets/Textures/Tilesets/Hex/overworld_hex_tileset.tres`) : c'est le DESSIN de la carte — peint à
##     la main case par case, pour que les routes aient la bonne orientation, que les côtes suivent le relief,
##     etc. ;
##   • des `ZoneDeTerrain` posées par-dessus : c'est la DONNÉE du terrain — quelle case coûte combien d'heures,
##     quelle case est infranchissable, quel décor de combat s'y joue. Elles ne dessinent RIEN en jeu : la carte
##     n'affiche que les couches de tuiles, et les zones sont lues hors de l'arbre puis oubliées.
##
## SANS CARTE PEINTE — ou quand la scène n'a aucune zone — les terrains viennent de la grille interne de la
## région (`FicheRegion.biomes_cases`) et c'est son image 2D (`FicheRegion.fond_carte`) qui sert de fond
## d'affichage. Voir `FicheRegion.get_biome` et `Worldmap._construire_la_carte_peinte`.
##
## Ce fichier ne fabrique rien : il LIT une scène, la dépouille de ce qui ne sert pas, et rend des données
## neuves (un dictionnaire de terrains, des couches de tuiles détachées). Le fichier du disque n'est jamais
## touché.

## Là où vivent les cartes régionales peintes du projet.
const DOSSIER_DES_CARTES: String = "res://Scenes/Maps/Regions"


## ==============================================================================
## LES TERRAINS PEINTS
## ==============================================================================

## Les terrains que la carte peinte déclare : `{ Vector2i: FicheTypeDeTerrain }`, une entrée par case couverte
## par une `ZoneDeTerrain` — la forme exacte de `FicheTerrainCombat.cases`, mais sur la grille de la région.
##
## Lecture HORS DE L'ARBRE (la scène est instanciée, lue, libérée aussitôt) : les positions se composent à la
## main depuis la racine, jamais par `global_position` — même règle que `CarteStrategique`.
##
## Deux zones qui se recouvrent : la DERNIÈRE RENCONTRÉE DANS L'ARBRE GAGNE, case par case (ce qui est posé
## au-dessus est ce qu'on voit). Une zone sans type ne peint rien — elle ne dit pas « enlève le terrain d'en
## dessous ». Sans carte, ou sans aucune zone, le dictionnaire est VIDE.
static func lire_les_terrains(carte_peinte: PackedScene) -> Dictionary:
	var terrains := {}
	if carte_peinte == null:
		return terrains
	var carte := carte_peinte.instantiate()
	if carte == null:
		return terrains
	_ramasser_les_terrains(carte, terrains)
	carte.free()
	return terrains


static func _ramasser_les_terrains(noeud: Node, terrains: Dictionary) -> void:
	if noeud is ZoneDeTerrain:
		var zone := noeud as ZoneDeTerrain
		if zone.type_de_terrain != null:
			var coin := zone.coin_depuis(_position_sur_la_carte(zone))
			for case_visee in zone.cases_depuis(coin):
				terrains[case_visee] = zone.type_de_terrain
		# On ne descend pas DANS une zone : ses enfants sont son dessin, jamais une autre zone.
		return
	for enfant in noeud.get_children():
		_ramasser_les_terrains(enfant, terrains)


## ==============================================================================
## LES COUCHES DE TUILES (LE DESSIN)
## ==============================================================================

## Les `TileMapLayer` de la carte peinte, DÉTACHÉS de leur scène et rendus dans le repère de la racine (la
## position de chacun est composée depuis la racine : un calque rangé sous un nœud de décor n'atterrit pas à
## côté). Le reste de la scène — les zones, les nœuds de décor — est libéré aussitôt.
##
## Un calque n'est pas copié : il est retiré de l'instance fraîche, son `owner` effacé (une scène libérée ne
## peut pas rester propriétaire d'un nœud vivant), puis rendu à l'appelant. L'appelant décide où et comment il
## l'affiche (voir `Worldmap._construire_la_carte_peinte`).
static func extraire_les_couches(carte_peinte: PackedScene) -> Array[TileMapLayer]:
	var couches: Array[TileMapLayer] = []
	if carte_peinte == null:
		return couches
	var carte := carte_peinte.instantiate()
	if carte == null:
		return couches
	var trouvees: Array[TileMapLayer] = []
	_ramasser_les_couches(carte, trouvees)
	for couche in trouvees:
		# La position se compose AVANT de détacher le calque : après, il n'a plus de parents à interroger.
		var position := _position_sur_la_carte(couche)
		var ancien := couche.get_parent()
		if ancien != null:
			ancien.remove_child(couche)
		couche.owner = null
		couche.position = position
		couches.append(couche)
	carte.free()
	return couches


## Les calques de tuiles d'un nœud, par le TYPE et dans l'ordre de l'arbre (sous-dossiers compris). Un `TileMap`
## (l'ancien type) n'est pas un `TileMapLayer` et n'est pas ramassé ici : ce projet peint en `TileMapLayer`.
static func _ramasser_les_couches(noeud: Node, couches: Array[TileMapLayer]) -> void:
	if noeud is TileMapLayer:
		couches.append(noeud as TileMapLayer)
	for enfant in noeud.get_children():
		_ramasser_les_couches(enfant, couches)


## ==============================================================================
## LA MISE À L'ÉCHELLE
## ==============================================================================

## Le facteur à appliquer aux cases PEINTES (tuiles natives, 176 × 204 dans l'atlas hexagone) pour qu'elles
## tombent EXACTEMENT sur la grille de la région (`GrilleHexagonale`, largeur `FicheRegion.taille_hex`) :
##   • x = `taille_hex` / largeur de tuile ;
##   • y = rayon(`taille_hex`) / demi-hauteur de tuile.
##
## Les deux facteurs diffèrent d'un demi pour cent : l'atlas est découpé en 176 × 204 (hauteur = 2 × 102) alors
## qu'un hexagone pointy-top de 176 de large a un rayon de 176/√3 ≈ 101,6. Un seul facteur laisserait les
## rangées dériver vers le bas de la carte (plus de 2 pixels à l'écran en bas des Terres Oubliées) ; deux
## facteurs, et chaque tuile tombe pile sur son hexagone, sur les marqueurs et sur le pion.
##
## Le résultat est dans le repère de la CARTE (celui de `GrilleHexagonale.centre_en_pixels`) : l'écran le
## multiplie ensuite par sa propre échelle d'affichage (`Worldmap.get_rect_carte`).
static func echelle_des_tuiles(region: FicheRegion, cote: Vector2) -> Vector2:
	if region == null or cote.x <= 0.0 or cote.y <= 0.0:
		return Vector2.ONE
	var largeur_hex := float(region.taille_hex)
	return Vector2(
		largeur_hex / cote.x,
		GrilleHexagonale.rayon(largeur_hex) / (cote.y * 0.5)
	)


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La position d'un nœud dans le repère de sa scène, composée parent par parent jusqu'à la RACINE (exclue).
static func _position_sur_la_carte(noeud: Node) -> Vector2:
	var racine: Node = noeud
	while racine.get_parent() != null:
		racine = racine.get_parent()
	var total := Vector2.ZERO
	var courant: Node = noeud
	while courant != null and courant != racine:
		if courant is Node2D:
			total += (courant as Node2D).position
		courant = courant.get_parent()
	return total
