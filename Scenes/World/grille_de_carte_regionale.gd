class_name GrilleDeCarteRegionale
extends Control

## LE CALQUE HEXAGONAL DE LA CARTE RÉGIONALE : dessine les hexagones par-dessus l'image de fond (qui n'est
## plus qu'un décor peint, voir FicheRegion.fond_carte), met en valeur la case survolée et trace le chemin
## prévisualisé depuis l'équipe.
##
## La géométrie vient de `GrilleHexagonale` (la même que le combat d'armée et le TileSet hexagone) et la
## conversion carte → écran reste celle de la carte (`Worldmap.get_rect_carte`) : ce calque ne refait aucun
## calcul, il lit `region` et `carte` et redessine quand on le lui demande (`rafraichir`).
##
## Ce n'est qu'un DESSIN : il ne prend aucun clic (`mouse_filter = IGNORE` dans la scène), le clic sur la
## carte est traité par `Worldmap._on_zone_carte_clic`.

## Une case peinte d'un TERRAIN (`FicheTypeDeTerrain`, section Hexcrawl) se dessine :
##   • avec la variante que le terrain lui destine (`FicheTypeDeTerrain.get_tuile_pour(case)`, parmi ses
##     `tuiles` de l'atlas hexagone — même découpage que le TileSet du projet) ;
##   • sinon en VOILE de sa `couleur`, posé par-dessus l'image.
## Une case non peinte reste telle quelle, seul son contour la montre.
const OPACITE_BIOME: float = 0.38
## L'atlas des tuiles hexagones (16 colonnes) et la taille d'une tuile : celle des régions du TileSet.
const ATLAS_HEX: Texture2D = preload("res://Assets/Textures/Tilesets/Hex/overworld_hex_atlas.png")
const TAILLE_TUILE_HEX: Vector2 = Vector2(176.0, 204.0)
## Une case infranchissable (biome à coût ≤ 0) est assombrie pour se voir au premier coup d'œil.
const VOILE_INFRANCHISSABLE: Color = Color(0.05, 0.04, 0.03, 0.55)
const COULEUR_CONTOUR: Color = Color(0.08, 0.06, 0.04, 0.55)
const COULEUR_SURVOL: Color = Color(0.96, 0.80, 0.34, 0.28)
const COULEUR_BORD_SURVOL: Color = Color(0.96, 0.80, 0.34, 0.95)
const COULEUR_CHEMIN: Color = Color(0.96, 0.80, 0.34, 0.85)

## La région dont on dessine la grille (null = rien à dessiner : pas de carte encore).
var region: FicheRegion = null
## La carte qui porte la conversion carte → écran (`get_rect_carte`) ; ce calque ne refait pas ce calcul.
var carte: Control = null
## La case sous la souris, mise en valeur. (-1, -1) = aucune.
var case_survolee: Vector2i = Vector2i(-1, -1)
## Le chemin prévisualisé (suite de cases du départ à la case survolée) : il est tracé ligne à ligne.
var chemin_survole: Array[Vector2i] = []


## Demande un redessin — appelé quand la carte change de région, de taille, d'équipe ou de survol.
func rafraichir() -> void:
	queue_redraw()


func _draw() -> void:
	if region == null or carte == null or not region.est_bornee():
		return
	var rect: Rect2 = carte.call("get_rect_carte")
	var image := region.get_taille_carte()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or image.x <= 0.0:
		return
	var echelle := rect.size.x / image.x

	# 1. LES CASES : le voile du biome peint, le voile sombre de l'infranchissable, le contour hexagonal.
	for rangee in range(region.hauteur_grille):
		for colonne in range(region.largeur_grille):
			var case_visee := Vector2i(colonne, rangee)
			var points := _polygone_ecran(case_visee, rect, echelle)
			if points.is_empty():
				continue
			var biome := region.get_biome(case_visee)
			if biome != null:
				var tuile := biome.get_tuile_pour(case_visee)
				if tuile.x >= 0 and tuile.y >= 0:
					_dessiner_la_tuile(points, tuile)
				else:
					var voile := biome.couleur
					voile.a = OPACITE_BIOME
					draw_colored_polygon(points, voile)
			if not region.est_franchissable(case_visee):
				draw_colored_polygon(points, VOILE_INFRANCHISSABLE)
			draw_polyline(_ferme(points), COULEUR_CONTOUR, 1.0, true)

	# 2. LE CHEMIN PRÉVISUALISÉ : une ligne dorée d'une case à l'autre.
	if chemin_survole.size() >= 2:
		var centres := PackedVector2Array()
		for case_du_chemin in chemin_survole:
			centres.append(_centre_ecran(case_du_chemin, rect, echelle))
		draw_polyline(centres, COULEUR_CHEMIN, 3.0, true)

	# 3. LA CASE SURVOLÉE : posée par-dessus pour rester lisible.
	if region.est_dans_la_grille(case_survolee):
		var points_survol := _polygone_ecran(case_survolee, rect, echelle)
		if not points_survol.is_empty():
			draw_colored_polygon(points_survol, COULEUR_SURVOL)
			draw_polyline(_ferme(points_survol), COULEUR_BORD_SURVOL, 2.0, true)


## Peint un hexagone avec la tuile de son terrain : le rectangle qui entoure le polygone écran reçoit la région
## de l'atlas (les tuiles de l'atlas sont déjà découpées en hexagones pointy-top à fond transparent).
func _dessiner_la_tuile(points: PackedVector2Array, tuile: Vector2i) -> void:
	if points.is_empty() or ATLAS_HEX == null:
		return
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	draw_texture_rect_region(ATLAS_HEX, rect, Rect2(Vector2(tuile) * TAILLE_TUILE_HEX, TAILLE_TUILE_HEX))


## Le centre d'une case à l'ÉCRAN (position dans ce calque, qui couvre la zone de carte).
func _centre_ecran(case_visee: Vector2i, rect: Rect2, echelle: float) -> Vector2:
	if region == null:
		return Vector2.ZERO
	return rect.position + GrilleHexagonale.centre_en_pixels(case_visee, region.taille_hex) * echelle


## Le polygone d'une case à l'ÉCRAN : les sommets donnés par `GrilleHexagonale.polygone` (repère de la carte,
## en pixels) passés une seule fois par la transformation de la carte.
func _polygone_ecran(case_visee: Vector2i, rect: Rect2, echelle: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if region == null:
		return points
	for point in GrilleHexagonale.polygone(case_visee, region.taille_hex):
		points.append(rect.position + point * echelle)
	return points


## Un polygone refermé sur son premier sommet, pour `draw_polyline`.
static func _ferme(points: PackedVector2Array) -> PackedVector2Array:
	var ferme := points.duplicate()
	if not points.is_empty():
		ferme.append(points[0])
	return ferme
