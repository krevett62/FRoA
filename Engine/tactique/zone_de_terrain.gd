@tool
class_name ZoneDeTerrain
extends Node2D

## Une zone de terrain peinte sur une carte.
##
## Pendant exact de `ZoneDeDeploiement` : même lecture (`cases()`, `cases_depuis(coin)`), même arrondi de
## rectangle, même taille de case lue sur la carte. `CarteStrategique` la lit pour un plateau tactique,
## `CarteRegionale` la lit pour la carte de région (hexagonale) : c'est la MÊME peinture.
##
## Elle n'écrit rien et ne contient aucune règle : elle dit QUELLES CASES et QUEL TYPE, c'est tout. Le prix,
## l'interdit de passage et la couleur viennent de la fiche du type (`FicheTypeDeTerrain`) ; le pont d'une carte
## les range dans un dictionnaire que le jeu lit sans rien savoir d'une carte.
##
## Elle se dessine de la couleur de son type et montre son nom : ce qu'on voit dans l'éditeur est ce qu'on
## joue. En jeu, la carte de région ne la montre PAS (elle n'affiche que ses couches de tuiles) : une zone n'y
## est qu'une donnée — le terrain et ses caractéristiques, sans dessin.
##
## ELLE S'ADAPTE À LA CARTE : sur un `TileMapLayer` en cases carrées (les cartes stratégiques), son rectangle
## est un rectangle de cases ; sur un `TileSet` HEXAGONAL (les cartes de région, `overworld_hex_tileset.tres`),
## ses cases sont des hexagones, son coin se lit sur la grille hexagonale de la carte et son dessin suit les
## hexagones (`GrilleHexagonale` pour la géométrie, `TileMapLayer.map_to_local` pour la position exacte des
## tuiles peintes).

## La taille d'une case quand la scène n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## Le type de terrain qu'elle peint : il porte tout — le nom, le prix du passage, qui a le droit d'y entrer, la
## couleur, et le décor de l'animation qui s'y joue. Laissé vide, la zone ne peint RIEN et se dessine en brun :
## c'est le signe qu'elle est à finir, pas une erreur.
@export var type_de_terrain: FicheTypeDeTerrain = null:
	set(valeur):
		type_de_terrain = valeur
		queue_redraw()

## La taille de la zone, en cases : ce que l'auteur règle dans l'inspecteur. Comptée en colonnes et en rangées
## de la carte (sur une carte hexagonale : en coordonnées de décalage odd-r, la convention de `GrilleHexagonale`
## et du `TileMapLayer`).
@export var taille_en_cases: Vector2i = Vector2i(1, 1):
	set(valeur):
		# Jamais zéro : une zone vide n'est pas une zone, et une taille négative n'a aucun sens sur une grille.
		taille_en_cases = Vector2i(maxi(1, valeur.x), maxi(1, valeur.y))
		queue_redraw()


## La couleur de la zone : celle de son type, ou celle des terrains difficiles quand aucun type n'est choisi
## (le brun de l'écran pour une case qui coûte cher).
func couleur() -> Color:
	if type_de_terrain == null:
		return GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
	return type_de_terrain.couleur


## Le nom à montrer dans l'éditeur : celui du type, à défaut son identifiant, et rien du tout quand il n'y a pas
## de type.
func nom_affiche() -> String:
	if type_de_terrain == null:
		return ""
	if type_de_terrain.nom.strip_edges().is_empty():
		return type_de_terrain.id
	return type_de_terrain.nom


## Les cases de la zone, de haut en bas et de gauche à droite — l'ordre de lecture du projet, celui qu'une carte
## et qu'un déploiement prennent tous les deux.
##
## Elle se cale sur la case la plus proche : une zone posée à trois pixels de travers prend exactement les mêmes
## cases qu'une zone posée juste. C'est le seul arrondi de ce fichier (même règle que `ZoneDeDeploiement`) : une
## zone qu'on déplace au clic doit rester la zone qu'on voit.
##
## En cases carrées, le rectangle va du coin à `taille_en_cases` cases plus loin. En hexagones, c'est le MÊME
## rectangle en coordonnées de décalage : une rangée de N cases est une ligne droite d'hexagones, une colonne de
## N cases une ligne d'hexagones qui zigzague d'une rangée à l'autre — les deux restent jointives.
func cases() -> Array[Vector2i]:
	if est_hexagonale():
		return cases_depuis(coin_depuis(_position_sur_la_carte(self)))
	var cote: Vector2i = taille_de_case()
	var pixels := Vector2(taille_en_cases * cote)
	var debut := Vector2i(roundi(global_position.x / cote.x), roundi(global_position.y / cote.y))
	var fin := Vector2i(
		roundi((global_position.x + pixels.x) / cote.x) - 1,
		roundi((global_position.y + pixels.y) / cote.y) - 1
	)
	var liste: Array[Vector2i] = []
	for y in range(debut.y, fin.y + 1):
		for x in range(debut.x, fin.x + 1):
			liste.append(Vector2i(x, y))
	return liste


## Les mêmes cases quand on connaît déjà le coin de la zone sur le plateau : c'est la porte du pont
## carte → mission, qui lit une carte HORS DE L'ARBRE — et une zone hors de l'arbre n'a pas de position globale.
##
## Il n'y a qu'une définition du rectangle, et c'est celle-ci : `cases()` n'est que « je lis mon coin, puis je
## demande le rectangle ». Une zone déplacée et une zone lue depuis le disque prennent donc les mêmes cases.
func cases_depuis(coin: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille_en_cases.y):
		for x in range(taille_en_cases.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## Le coin de la zone (sa case haut-gauche) depuis sa position dans le repère de la carte — celui du
## `TileMapLayer` de la scène. Les deux ponts s'en servent : `CarteStrategique` lui passe la position composée
## depuis la racine (la carte est lue hors de l'arbre), `cases()` sa propre position.
##
## En cases carrées, c'est l'arrondi d'un rectangle (`position / taille de case`). En hexagones, la zone est
## posée sur le coin haut-gauche de sa première case (`centre - demi-tuile`) : on demande donc au `TileMapLayer`
## quelle case contient le CENTRE de cette tuile (`local_to_map`), ce qui donne la même case quelle que soit la
## rangée — les rangées impaires sont décalées d'une demi-tuile. Sans `TileMapLayer` (essai sans scène), la
## grille hexagonale du projet (`GrilleHexagonale.case_de_pixels`) répond.
func coin_depuis(position_sur_la_carte: Vector2) -> Vector2i:
	var cote := Vector2(taille_de_case())
	if est_hexagonale():
		var centre := position_sur_la_carte + cote * 0.5
		var couche := _la_couche()
		if couche != null and couche.tile_set != null:
			return couche.local_to_map(centre - _position_sur_la_carte(couche))
		return GrilleHexagonale.case_de_pixels(centre, cote.x)
	return Vector2i(roundi(position_sur_la_carte.x / cote.x), roundi(position_sur_la_carte.y / cote.y))


## La taille d'une case de la carte : celle de sa première couche de tuiles, ou le défaut du projet.
func taille_de_case() -> Vector2i:
	var couche := _la_couche()
	if couche != null and couche.tile_set != null:
		return couche.tile_set.tile_size
	return TAILLE_DE_CASE_PAR_DEFAUT


## La carte qui porte la zone est-elle en hexagones ? On le lit sur le `TileSet` de sa couche de tuiles, jamais
## sur un nom : un `TileSet` carré (les cartes stratégiques) garde le rectangle historique, un `TileSet`
## hexagonal (les cartes de région) prend les cases hexagonales.
func est_hexagonale() -> bool:
	var couche := _la_couche()
	return couche != null and couche.tile_set != null \
		and couche.tile_set.tile_shape == TileSet.TILE_SHAPE_HEXAGON


## Le dessin : les cases de la zone de la couleur du type, et son nom au-dessus — la zone ne dit pas si le
## passage est permis, elle le MONTRE par sa couleur. En hexagones, chaque case est l'hexagone de la tuile
## (mêmes sommets que l'image : largeur de tuile, demi-hauteur pour le rayon).
##
## Un `_draw()` dessine en coordonnées locales : Godot applique ensuite le transform du nœud. `cases()`, elle,
## raisonne en coordonnées de carte : on retire donc la position du nœud, et rien de plus (comme sur
## `ZoneDeDeploiement`, où l'ajouter la comptait deux fois).
func _draw() -> void:
	var cote := Vector2(taille_de_case())
	var teinte := couleur()
	var bord := Color(teinte.r, teinte.g, teinte.b, 1.0)
	var mien := _position_sur_la_carte(self)
	if est_hexagonale():
		for case_visee in cases():
			var polygone := PackedVector2Array()
			for point in _polygone_hexagonal(case_visee, cote):
				polygone.append(point - mien)
			if polygone.is_empty():
				continue
			draw_colored_polygon(polygone, teinte)
			draw_polyline(_ferme(polygone), bord, 1.0, true)
		_le_nom_du_type(cote)
		return
	for case_visee in cases():
		var coin := Vector2(case_visee) * cote - mien
		draw_rect(Rect2(coin, cote), teinte, true)
		draw_rect(Rect2(coin, cote), bord, false, 1.0)
	_le_nom_du_type(cote)


## Les six sommets d'une case hexagonale, dans le repère de la carte : centre de la case (celui que donne le
## `TileMapLayer` de la scène, sinon `GrilleHexagonale`) et sommets d'un hexagone pointy-top inscrit dans la
## tuile — (0, -h/2), (l/2, -h/4), (l/2, h/4), (0, h/2), (-l/2, h/4), (-l/2, -h/4).
func _polygone_hexagonal(case_visee: Vector2i, cote: Vector2) -> PackedVector2Array:
	var polygone := PackedVector2Array()
	if cote.x <= 0.0 or cote.y <= 0.0:
		return polygone
	var centre := _centre_hexagonal(case_visee, cote)
	var demi_largeur := cote.x * 0.5
	var demi_hauteur := cote.y * 0.5
	var quart := cote.y * 0.25
	polygone.append(centre + Vector2(0.0, -demi_hauteur))
	polygone.append(centre + Vector2(demi_largeur, -quart))
	polygone.append(centre + Vector2(demi_largeur, quart))
	polygone.append(centre + Vector2(0.0, demi_hauteur))
	polygone.append(centre + Vector2(-demi_largeur, quart))
	polygone.append(centre + Vector2(-demi_largeur, -quart))
	return polygone


## Le centre d'une case hexagonale dans le repère de la carte : celui que le `TileMapLayer` de la scène utilise
## pour poser ses tuiles (donc l'hexagone se superpose EXACTEMENT à la tuile peinte), ou `GrilleHexagonale`
## quand la scène n'a pas de tuiles.
func _centre_hexagonal(case_visee: Vector2i, cote: Vector2) -> Vector2:
	var couche := _la_couche()
	if couche != null and couche.tile_set != null:
		return _position_sur_la_carte(couche) + couche.map_to_local(case_visee)
	return GrilleHexagonale.centre_en_pixels(case_visee, cote.x)


## Le nom du type, au-dessus du rectangle : le seul endroit où l'auteur peut LIRE ce qu'il a posé sans cliquer sur
## le nœud pour ouvrir l'inspecteur.
##
## La police et le test de nullité comptent : un `_draw()` peut être appelé avant que le thème du projet existe,
## et `draw_string` sur une police nulle échouerait. Une zone sans nom ne dessine donc rien.
func _le_nom_du_type(cote: Vector2) -> void:
	var texte := nom_affiche()
	if texte.is_empty() or ThemeDB.fallback_font == null:
		return
	draw_string(
		ThemeDB.fallback_font,
		Vector2(2.0, -4.0),
		texte,
		HORIZONTAL_ALIGNMENT_LEFT,
		cote.x * maxi(1, taille_en_cases.x),
		11,
		Color(1.0, 1.0, 1.0, 0.9)
	)


## Une zone sans type ne peint rien, et l'éditeur le dit : c'est le seul défaut qu'on ne voit pas en la regardant
## (elle se dessine en brun, comme un terrain difficile).
func _get_configuration_warnings() -> PackedStringArray:
	if type_de_terrain == null:
		return PackedStringArray(["Cette zone ne peint rien : choisis un type de terrain."])
	return PackedStringArray()


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La couche de tuiles de la SCÈNE, la première trouvée depuis la racine : la zone n'a pas à savoir où l'auteur
## l'a rangée, seulement qu'une carte l'entoure.
func _la_couche() -> TileMapLayer:
	var racine: Node = self
	while racine.get_parent() != null:
		racine = racine.get_parent()
	return _chercher_la_couche(racine)


func _chercher_la_couche(noeud: Node) -> TileMapLayer:
	if noeud is TileMapLayer:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _chercher_la_couche(enfant)
		if trouvee != null:
			return trouvee
	return null


## La position d'un nœud dans le repère de sa scène, composée parent par parent jusqu'à la RACINE (exclue) : une
## carte se lit HORS DE L'ARBRE, où `global_position` n'existe pas (même règle que `CarteStrategique`).
func _position_sur_la_carte(noeud: Node) -> Vector2:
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


## Un polygone refermé sur son premier sommet, pour `draw_polyline`.
static func _ferme(polygone: PackedVector2Array) -> PackedVector2Array:
	var ferme := polygone.duplicate()
	if not polygone.is_empty():
		ferme.append(polygone[0])
	return ferme
