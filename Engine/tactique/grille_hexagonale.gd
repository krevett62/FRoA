class_name GrilleHexagonale
extends RefCounted

## La géométrie d'une grille d'hexagones POINTY-TOP à rangées décalées (odd-r), partagée par tout le
## projet : le combat d'armée (`PlateauTactique`) et, demain, les cartes de région.
##
## Un hexagone pointy-top a ses pointes en haut et en bas, et deux côtés verticaux. Sa largeur
## plat-à-plat (`largeur_hex`) vaut √3 × son rayon ; sa hauteur pointe-à-pointe vaut 2 × rayon.
## Les rangées impaires sont décalées d'une demi-largeur vers la DROITE — c'est la convention
## `TILE_OFFSET_AXIS_HORIZONTAL` + `TILE_LAYOUT_STACKED` du TileSet hexagone du projet, et la même
## que les coordonnées `Vector2i` de `TileMapLayer` : une case de `TileMapLayer` et une case de cette
## grille sont le MÊME couple (colonne, rangée).
##
## Tout est STATIQUE et sans état : une grille de combat, une carte de région et un éditeur
## demandent la même géométrie, et elle ne doit exister qu'une fois.
##
## Rien ici ne parle de combat, de terrain ni de dessin : ce fichier ne connaît que des cases, des
## directions, des distances et des pixels.

## Les six directions d'une grille hexagonale, en coordonnées axiales (q, r). L'ordre est FIXE
## (droite, haut-droite, haut-gauche, gauche, bas-gauche, bas-droite) : un même départ et une même
## arrivée donnent toujours le même chemin. C'est aussi l'ordre des six voisines d'une case.
const DIRECTIONS_AXIALES: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

## Racine carrée de 3 : largeur d'un hexagone pointy-top = √3 × rayon.
const RACINE_CARREE_DE_3: float = 1.7320508075688772935


## ==============================================================================
## OFFSET (colonne, rangée) ↔ AXIAL (q, r)
## ==============================================================================

## Offset (colonne, rangée) → axial (q, r), pour les rangées impaires décalées vers la droite (odd-r).
static func axial_de(case_visee: Vector2i) -> Vector2i:
	var impair := posmod(case_visee.y, 2)
	return Vector2i(case_visee.x - (case_visee.y - impair) / 2, case_visee.y)


## Axial (q, r) → offset (colonne, rangée), l'inverse exact de `axial_de`.
static func offset_de(axiale: Vector2i) -> Vector2i:
	var impair := posmod(axiale.y, 2)
	return Vector2i(axiale.x + (axiale.y - impair) / 2, axiale.y)


## ==============================================================================
## DISTANCE ET VOISINAGE
## ==============================================================================

## La distance entre deux cases, en hexagones (0 pour la même case, 1 pour chacune des six voisines).
## Formule cubique : (|dq| + |dr| + |dq + dr|) / 2.
static func distance(case_a: Vector2i, case_b: Vector2i) -> int:
	var a := axial_de(case_a)
	var b := axial_de(case_b)
	var dq := a.x - b.x
	var dr := a.y - b.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## La voisine d'une case dans une de ses six directions (0..5, voir `DIRECTIONS_AXIALES`).
## Le pas se fait en axial : c'est lui qui tient compte de la parité de la rangée.
static func voisine(case_visee: Vector2i, direction: int) -> Vector2i:
	var axiale := axial_de(case_visee)
	var pas: Vector2i = DIRECTIONS_AXIALES[posmod(direction, DIRECTIONS_AXIALES.size())]
	return offset_de(axiale + pas)


## Avance de `pas` pas dans la direction donnée (0..5). Un `pas` négatif recule.
static func avancer(depart: Vector2i, direction: int, pas: int) -> Vector2i:
	var axiale := axial_de(depart)
	var delta: Vector2i = DIRECTIONS_AXIALES[posmod(direction, DIRECTIONS_AXIALES.size())]
	return offset_de(axiale + delta * pas)


## Les six voisines d'une case, dans l'ordre de `DIRECTIONS_AXIALES`.
static func voisines(case_visee: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for direction in range(DIRECTIONS_AXIALES.size()):
		liste.append(voisine(case_visee, direction))
	return liste


## ==============================================================================
## CASES ET PIXELS
## ==============================================================================
## `largeur_hex` est la largeur plat-à-plat d'un hexagone (la taille d'une case du TileSet) ; le
## rayon et la hauteur s'en déduisent. Aucune échelle du jeu n'est écrite ici : l'appelant prête la
## sienne, et les deux sens de la conversion suivent quand elle change.

## Le rayon d'un hexagone pointy-top dont la largeur plat-à-plat vaut `largeur_hex`.
static func rayon(largeur_hex: float) -> float:
	return largeur_hex / RACINE_CARREE_DE_3


## Le CENTRE d'une case en pixels, dans le repère d'une grille dont la case (0, 0) a son centre à
## (largeur_hex / 2, rayon) — c'est-à-dire le repère d'un `TileMapLayer` dont la cellule (0, 0)
## s'étend de (0, 0) à (largeur_hex, hauteur).
##   x = (colonne + 0,5 + 0,5 × impair) × largeur_hex
##   y = (1 + 1,5 × rangée) × rayon
static func centre_en_pixels(case_visee: Vector2i, largeur_hex: float) -> Vector2:
	var r := rayon(largeur_hex)
	var impair := posmod(case_visee.y, 2)
	return Vector2(
		(float(case_visee.x) + 0.5 + 0.5 * float(impair)) * largeur_hex,
		(1.0 + 1.5 * float(case_visee.y)) * r
	)


## La case sous un point, en pixels — l'inverse exact de `centre_en_pixels`.
## On retire le centre de la case (0, 0), on passe en axial fractionnaire, puis on arrondit au cube
## le plus proche (la composante la plus fausse est recalculée pour que x + y + z fasse zéro).
static func case_de_pixels(pixels: Vector2, largeur_hex: float) -> Vector2i:
	var r := rayon(largeur_hex)
	var local := pixels - Vector2(0.5 * largeur_hex, r)
	var x := local.x / largeur_hex - local.y / (3.0 * r)
	var z := local.y / (1.5 * r)
	var y := -x - z
	var rx := roundi(x)
	var ry := roundi(y)
	var rz := roundi(z)
	var dx := absf(rx - x)
	var dy := absf(ry - y)
	var dz := absf(rz - z)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return offset_de(Vector2i(rx, rz))


## Le polygone (six sommets) d'une case, dans le repère des centres ci-dessus.
static func polygone(case_visee: Vector2i, largeur_hex: float) -> PackedVector2Array:
	var sommets := PackedVector2Array()
	var centre := centre_en_pixels(case_visee, largeur_hex)
	var r := rayon(largeur_hex)
	for i in range(6):
		var angle := -PI / 2.0 + float(i) * PI / 3.0
		sommets.append(centre + Vector2(cos(angle), sin(angle)) * r)
	return sommets


## La taille en pixels d'une grille `largeur` × `hauteur` cases : la largeur inclut la demi-case
## débordée des rangées impaires, la hauteur la pointe de la première et de la dernière rangée.
static func taille_en_pixels(largeur: int, hauteur: int, largeur_hex: float) -> Vector2:
	if largeur <= 0 or hauteur <= 0:
		return Vector2.ZERO
	var r := rayon(largeur_hex)
	return Vector2(
		(float(largeur) + 0.5) * largeur_hex,
		(float(hauteur - 1) * 1.5 + 2.0) * r
	)


## La direction (0..5) qui va de `lanceur` vers une cible exprimée en pixels (vecteur ou position,
## au choix de l'appelant : seule la direction compte). Sans cible (`cible == ZERO`), rend 0.
static func direction_vers(lanceur: Vector2i, cible: Vector2, largeur_hex: float) -> int:
	if cible == Vector2.ZERO:
		return 0
	var meilleure := 0
	var meilleur_score := -INF
	var depart := centre_en_pixels(lanceur, largeur_hex)
	for direction in range(DIRECTIONS_AXIALES.size()):
		var vecteur := centre_en_pixels(voisine(lanceur, direction), largeur_hex) - depart
		if vecteur == Vector2.ZERO:
			continue
		var score := cible.normalized().dot(vecteur.normalized())
		if score > meilleur_score:
			meilleur_score = score
			meilleure = direction
	return meilleure
