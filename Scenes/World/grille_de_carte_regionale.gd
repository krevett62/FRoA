class_name GrilleDeCarteRegionale
extends Control

## LE CALQUE HEXAGONAL DE LA CARTE RÉGIONALE : dessine les hexagones par-dessus la carte (le DESSIN peint de la
## région — ses couches de tuiles — ou, à défaut, son image `fond_carte`), met en valeur la case survolée et
## trace le chemin prévisualisé depuis l'équipe.
##
## LE TERRAIN NE SE DESSINE PAS ICI. Les terrains peints (`FicheTypeDeTerrain`, grille interne ou
## `ZoneDeTerrain` de la carte peinte) ne portent que des CARACTÉRISTIQUES — coût d'entrée, franchise, décors de
## combat — et ne peignent rien sur la carte : le paysage vient de la carte peinte (`FicheRegion.carte_peinte`,
## affichée sous ce calque par `Worldmap`) ou de l'image `fond_carte`. Ce calque ne garde donc que la GRILLE :
## les contours des hexagones, le voile sombre des cases infranchissables, la case survolée et le chemin.
##
## La géométrie vient de `GrilleHexagonale` (la même que le combat d'armée et le TileSet hexagone) et la
## conversion carte → écran reste celle de la carte (`Worldmap.get_rect_carte`) : ce calque ne refait aucun
## calcul, il lit `region` et `carte` et redessine quand on le lui demande (`rafraichir`).
##
## Ce n'est qu'un DESSIN : il ne prend aucun clic (`mouse_filter = IGNORE` dans la scène), le clic sur la
## carte est traité par `Worldmap._on_zone_carte_clic`.

## Une case infranchissable (terrain à coût ≤ 0) est assombrie pour se voir au premier coup d'œil : c'est la
## seule information de terrain que le calque montre, parce qu'elle dit où l'on ne peut pas aller.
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

	# 1. LES CASES : le contour hexagonal, et le voile sombre des cases infranchissables. Aucun dessin de terrain
	# ici : le paysage est la carte peinte ou l'image de fond (voir l'en-tête).
	for rangee in range(region.hauteur_grille):
		for colonne in range(region.largeur_grille):
			var case_visee := Vector2i(colonne, rangee)
			var points := _polygone_ecran(case_visee, rect, echelle)
			if points.is_empty():
				continue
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
