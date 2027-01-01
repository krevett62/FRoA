class_name CanevasDeTerrainCombat
extends Control

## LE CANEVAS DE L'ÉDITEUR DE TERRAIN DE COMBAT : le plan de travail d'une `FicheTerrainCombat` — son image `fond`
## étirée sous une grille CARRÉE (celle du plateau d'un combat stratégique ou classique), les types de terrain peints
## en voile de leur couleur, les murs en cases sombres barrées d'une croix, les coûts en pastilles chiffrées — et
## les gestes de la souris.
##
## Le pendant carré de `CanevasDeRegion` : il ne connaît que `FicheTerrainCombat` et n'écrit rien. Il ANNONCE la
## case touchée — c'est l'éditeur (`editeur_de_terrain_combat.gd`) qui décide ce qu'elle devient.
##
## Comme dans l'éditeur de carte régionale, le plan de travail est l'IMAGE `fond` du terrain (ou un aplat quand il
## n'en a pas). La scène peinte éventuelle (`FicheTerrainCombat.scene_peinte`) s'affiche EN JEU à la place de
## l'image : c'est un dessin, pas une donnée de ce canevas.

## Case cliquée (ou traversée en maintenant le bouton) : coordonnée du plateau et bouton de la souris.
signal case_cliquee(coord: Vector2i, bouton: int)
## Case survolée — (-1, -1) quand la souris sort du plateau.
signal case_survolee(coord: Vector2i)

const COULEUR_FOND := Color(0.055, 0.06, 0.075)
const COULEUR_SANS_IMAGE := Color(0.12, 0.13, 0.17)
## L'opacité du voile d'un type de terrain : la moitié, pour lire l'image `fond` dessous.
const OPACITE_TERRAIN: float = 0.5
const COULEUR_GRILLE := Color(0.86, 0.89, 0.96, 0.26)
const COULEUR_SURVOL := Color(0.96, 0.80, 0.34, 0.30)
const COULEUR_BORD_SURVOL := Color(0.96, 0.80, 0.34, 0.95)
const COULEUR_MUR := Color(0.05, 0.05, 0.08, 0.88)
const COULEUR_BORD_MUR := Color(0.62, 0.65, 0.74, 0.95)
const COULEUR_COUT := Color(1.0, 0.72, 0.36, 1.0)
## La taille maximale d'une case à l'écran : une grille de 2 × 2 ne devient pas géante.
const TAILLE_CASE_MAX: float = 64.0

## Le terrain à peindre (null = rien à montrer).
var terrain: FicheTerrainCombat = null
## La case sous la souris — (-1, -1) quand aucune.
var coord_survolee: Vector2i = Vector2i(-1, -1)

## Le bouton maintenu pendant un glissement (peindre ou effacer en passant plusieurs cases), et la dernière case
## touchée : un glissement ne repeint pas deux fois la même case.
var _bouton_appui: int = MOUSE_BUTTON_NONE
var _derniere_case: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_exited.connect(_sur_sortie_de_la_souris)


## Demande un redessin — appelé quand le terrain change ou qu'une case est peinte.
func rafraichir() -> void:
	queue_redraw()


## Arrête le glissement en cours sans attendre que le bouton se relâche.
func arreter_le_glissement() -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)


## ==============================================================================
## LA GRILLE → L'ÉCRAN
## ==============================================================================

## La taille du plateau en cases : `FicheTerrainCombat.get_largeur()` / `get_hauteur()`, ou zéro sans terrain.
func taille_de_la_grille() -> Vector2i:
	if terrain == null:
		return Vector2i.ZERO
	return Vector2i(terrain.get_largeur(), terrain.get_hauteur())


## Le côté d'une case à l'écran : la grille tient dans le canevas au plus juste, sans dépasser `TAILLE_CASE_MAX`.
func cote_d_une_case(taille_zone: Vector2 = Vector2.ZERO) -> float:
	var grille := taille_de_la_grille()
	var zone := taille_zone if taille_zone != Vector2.ZERO else size
	if grille.x <= 0 or grille.y <= 0 or zone.x <= 0.0 or zone.y <= 0.0:
		return 0.0
	return minf(TAILLE_CASE_MAX, minf(zone.x / float(grille.x), zone.y / float(grille.y)))


## Le rectangle occupé par le plateau dans le canevas : la grille est centrée et agrandie au plus juste.
func rect_de_la_carte(taille_zone: Vector2 = Vector2.ZERO) -> Rect2:
	var taille := taille_zone if taille_zone != Vector2.ZERO else size
	var grille := taille_de_la_grille()
	if grille.x <= 0 or grille.y <= 0 or taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var cote := cote_d_une_case(taille)
	var dessin := Vector2(grille) * cote
	return Rect2((taille - dessin) * 0.5, dessin)


## Le rectangle d'une case à l'écran.
func rect_de_la_case(case_visee: Vector2i) -> Rect2:
	var rect := rect_de_la_carte()
	var cote := cote_d_une_case()
	return Rect2(rect.position + Vector2(case_visee) * cote, Vector2(cote, cote))


## La case du plateau sous un point du canevas, ou (-1, -1) hors du plateau.
func position_vers_case(position_dans_le_canevas: Vector2) -> Vector2i:
	var grille := taille_de_la_grille()
	if grille.x <= 0 or grille.y <= 0:
		return Vector2i(-1, -1)
	var rect := rect_de_la_carte()
	var cote := cote_d_une_case()
	if cote <= 0.0 or not rect.has_point(position_dans_le_canevas):
		return Vector2i(-1, -1)
	var local := (position_dans_le_canevas - rect.position) / cote
	var case_visee := Vector2i(floori(local.x), floori(local.y))
	if case_visee.x < 0 or case_visee.y < 0 or case_visee.x >= grille.x or case_visee.y >= grille.y:
		return Vector2i(-1, -1)
	return case_visee


## ==============================================================================
## LA SOURIS
## ==============================================================================

func _gui_input(evenement: InputEvent) -> void:
	if evenement is InputEventMouseMotion:
		var mouvement := evenement as InputEventMouseMotion
		_signaler_le_survol(position_vers_case(mouvement.position))
		if _bouton_appui != MOUSE_BUTTON_NONE and coord_survolee.x >= 0 and coord_survolee != _derniere_case:
			_derniere_case = coord_survolee
			case_cliquee.emit(coord_survolee, _bouton_appui)
		return
	if evenement is InputEventMouseButton:
		var bouton := evenement as InputEventMouseButton
		if bouton.button_index != MOUSE_BUTTON_LEFT and bouton.button_index != MOUSE_BUTTON_RIGHT:
			return
		if bouton.pressed:
			var coord := position_vers_case(bouton.position)
			_signaler_le_survol(coord)
			if coord.x >= 0 and coord.y >= 0:
				_bouton_appui = bouton.button_index
				_derniere_case = coord
				case_cliquee.emit(coord, bouton.button_index)
		else:
			_bouton_appui = MOUSE_BUTTON_NONE
			_derniere_case = Vector2i(-1, -1)


func _signaler_le_survol(coord: Vector2i) -> void:
	if coord == coord_survolee:
		return
	coord_survolee = coord
	queue_redraw()
	case_survolee.emit(coord)


func _sur_sortie_de_la_souris() -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)
	_signaler_le_survol(Vector2i(-1, -1))


## ==============================================================================
## LE DESSIN
## ==============================================================================

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COULEUR_FOND)
	var grille := taille_de_la_grille()
	if terrain == null or grille.x <= 0 or grille.y <= 0:
		return
	var rect := rect_de_la_carte()
	var cote := cote_d_une_case()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or cote <= 0.0:
		return

	# 1. LE PLAN DE TRAVAIL : l'image du terrain, ou un aplat quand il n'en a pas.
	if terrain.fond != null:
		draw_texture_rect(terrain.fond, rect, false)
	else:
		draw_rect(rect, COULEUR_SANS_IMAGE)

	# 2. LES CASES : le voile du type peint, le mur sombre barré, le coût chiffré, puis le contour de la grille.
	for y in range(grille.y):
		for x in range(grille.x):
			var case_visee := Vector2i(x, y)
			var rect_case := rect_de_la_case(case_visee)
			var type_du_sol: Variant = terrain.cases.get(case_visee, null)
			if type_du_sol is FicheTypeDeTerrain:
				var teinte: Color = (type_du_sol as FicheTypeDeTerrain).couleur
				teinte.a = OPACITE_TERRAIN
				draw_rect(rect_case, teinte, true)
			if terrain.murs.has(case_visee):
				draw_rect(rect_case, COULEUR_MUR, true)
				_dessiner_une_croix(rect_case)
			if terrain.couts.has(case_visee):
				_dessiner_le_cout(rect_case, int(terrain.couts[case_visee]))
			draw_rect(rect_case, COULEUR_GRILLE, false, 1.0)

	# 3. LA CASE SURVOLÉE : par-dessus, pour savoir exactement où le clic tombera.
	if coord_survolee.x >= 0 and coord_survolee.y >= 0 \
			and coord_survolee.x < grille.x and coord_survolee.y < grille.y:
		var rect_survol := rect_de_la_case(coord_survolee)
		draw_rect(rect_survol, COULEUR_SURVOL, true)
		draw_rect(rect_survol, COULEUR_BORD_SURVOL, false, 2.0)


## Une croix d'un mur : deux diagonales du carré, en retrait des bords.
func _dessiner_une_croix(rect_case: Rect2) -> void:
	var marge := rect_case.size * 0.18
	var haut_gauche := rect_case.position + marge
	var bas_droite := rect_case.end - marge
	var haut_droite := Vector2(bas_droite.x, haut_gauche.y)
	var bas_gauche := Vector2(haut_gauche.x, bas_droite.y)
	draw_line(haut_gauche, bas_droite, COULEUR_BORD_MUR, 2.0, true)
	draw_line(haut_droite, bas_gauche, COULEUR_BORD_MUR, 2.0, true)


## Le prix d'entrée d'un terrain difficile, écrit au centre de sa case.
func _dessiner_le_cout(rect_case: Rect2, cout: int) -> void:
	if ThemeDB.fallback_font == null:
		return
	var taille_police := clampi(int(rect_case.size.x * 0.48), 9, 20)
	var texte := str(cout)
	var largeur := rect_case.size.x
	var position_du_texte := Vector2(
		rect_case.position.x,
		rect_case.position.y + rect_case.size.y * 0.5 + taille_police * 0.36
	)
	draw_string_outline(
		ThemeDB.fallback_font, position_du_texte, texte, HORIZONTAL_ALIGNMENT_CENTER, largeur, taille_police, 4,
		Color(0.0, 0.0, 0.0, 0.9)
	)
	draw_string(
		ThemeDB.fallback_font, position_du_texte, texte, HORIZONTAL_ALIGNMENT_CENTER, largeur, taille_police,
		COULEUR_COUT
	)
