class_name GrilleDeCarte
extends Control

## Le canevas de l'éditeur de cartes : le dessin de la grille d'un étage, et les gestes de la souris.
##
## Il ne connaît que DonjonEtage et n'écrit rien : il lit la grille et les événements par les mêmes lecteurs
## que le jeu (get_code_case, CaseDonjon.get_placeable) et ANNONCE la case touchée — c'est l'éditeur
## (map_creator.gd) qui décide ce qu'elle devient.
##
## Les couleurs sont celles de la mini-carte du donjon (dungeon.gd : sortie bleue, porte brune, escalier
## violet, boss cramoisi, coffre orangé, téléporteur cyan, murs gris), plus une teinte par placeable.

## Case cliquée (ou traversée en maintenant le bouton) : coordonnée de la grille et bouton de la souris.
signal case_cliquee(coord: Vector2i, bouton: int)
## Case survolée — (-1, -1) quand la souris sort de la grille.
signal case_survolee(coord: Vector2i)
## Molette de la souris : +1 vers le haut (grossir), -1 vers le bas (rétrécir).
signal molette(tournee: int)
## Glisser pour déplacer la grille : vecteur à AJOUTER au défilement de l'éditeur (`scroll_horizontal += delta.x`,
## `scroll_vertical += delta.y`). Un glisser vers la gauche rend donc un delta positif et découvre la droite.
signal deplacement(delta: Vector2)

const COULEUR_FOND := Color(0.055, 0.06, 0.075)
const COULEUR_SOL := Color(0.16, 0.175, 0.21)
const COULEUR_MUR := Color(0.33, 0.35, 0.40)
const COULEUR_MUR_TORCHE := Color(0.44, 0.37, 0.25)
const COULEUR_INCONNU := Color(0.45, 0.20, 0.45)
const COULEUR_GRILLE := Color(0.30, 0.32, 0.38, 0.75)
const COULEUR_TEXTE := Color(0.90, 0.92, 0.96)
const COULEUR_EVENEMENT := Color(0.98, 0.84, 0.36)
const COULEUR_ARRIVEE := Color(1.0, 0.96, 0.58)
const COULEUR_SURVOL := Color(0.82, 0.90, 1.0, 0.85)
const COULEUR_SELECTION := Color(1.0, 0.82, 0.30)
## La teinte d'un placeable qui n'en déclare pas (FichePlaceable.couleur_carte à alpha 0).
const COULEUR_PLACEABLE := Color(0.50, 0.41, 0.26)
## Les teintes des ZONES DE RENCONTRE (voir DonjonEtage.zones_rencontres), dans l'ordre des index : elles
## tournent quand un étage a plus de zones que la palette n'a de teintes. Semi-transparentes, elles se
## posent PAR-DESSUS la couleur de la case pour laisser lire le code et les événements.
const COULEURS_DES_ZONES: Array[Color] = [
	Color(0.30, 0.85, 0.55, 0.26), Color(0.98, 0.65, 0.25, 0.26),
	Color(0.45, 0.62, 1.00, 0.26), Color(0.86, 0.42, 0.86, 0.26),
	Color(0.95, 0.90, 0.32, 0.26), Color(0.30, 0.86, 0.90, 0.26),
]
## La couleur du numéro écrit dans une case peinte (le coin haut gauche).
const COULEUR_ZONE_TEXTE := Color(0.98, 0.99, 1.0, 0.92)

## Les quatre sens de regard (mêmes vecteurs que dungeon.gd : 0 Nord, 1 Est, 2 Sud, 3 Ouest).
const VECTEURS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)
]

## L'étage à dessiner (null = rien).
var etage: DonjonEtage = null
## La taille d'une case en pixels (zoom de l'éditeur).
var taille_case: int = 40
## La case sous la souris, et celle que l'éditeur a sélectionnée — deux contours différents.
var coord_survolee: Vector2i = Vector2i(-1, -1)
var coord_selectionnee: Vector2i = Vector2i(-1, -1)

var _appui: bool = false
var _bouton_appui: int = MOUSE_BUTTON_LEFT
## Le bouton qui déplace la grille (bouton du milieu, ou clic gauche avec Espace tenu), ou `MOUSE_BUTTON_NONE`
## quand on ne déplace pas : pendant ce glissement, la souris ne peint ni n'efface.
var _bouton_deplacement: int = MOUSE_BUTTON_NONE


## ==============================================================================
## LA LECTURE DES COORDONNÉES
## ==============================================================================

func position_vers_coord(position_dans_la_grille: Vector2) -> Vector2i:
	var pas := maxi(1, taille_case)
	return Vector2i(
		floori(position_dans_la_grille.x / pas), floori(position_dans_la_grille.y / pas)
	)


func rect_de(coord: Vector2i) -> Rect2:
	return Rect2(
		Vector2(coord * maxi(1, taille_case)), Vector2(maxi(1, taille_case), maxi(1, taille_case))
	)


## La taille minimum que le canevas demande à son conteneur : la grille entière au zoom courant.
func taille_du_dessin() -> Vector2:
	if etage == null:
		return Vector2(120, 120)
	var largeur := maxi(1, etage.get_largeur())
	var hauteur := maxi(1, etage.get_hauteur())
	return Vector2(largeur, hauteur) * maxi(1, taille_case)


## ==============================================================================
## LA COULEUR D'UNE CASE — la même lecture que la mini-carte du donjon
## ==============================================================================

## LA TEINTE D'UNE ZONE DE RENCONTRE, par son index (elle tourne sur la palette des zones).
static func couleur_de_zone(index: int) -> Color:
	if index < 0:
		return Color(0, 0, 0, 0)
	return COULEURS_DES_ZONES[index % COULEURS_DES_ZONES.size()]


## Toute la couleur se LIT sur la case : d'abord le placeable qui l'occupe (sa `couleur_carte`, sinon la
## teinte des placeables), puis la famille de son code. Un code inconnu vire au magenta : une faute de frappe
## dans une grille se voit à l'œil nu.
static func couleur_d_une_case(etage_lu: DonjonEtage, coord: Vector2i) -> Color:
	if etage_lu == null:
		return COULEUR_FOND
	var code := etage_lu.get_code_case(coord)
	var placeable := CaseDonjon.get_placeable(etage_lu.evenements_cases.get(coord, {}))
	if placeable != null:
		if placeable.couleur_carte.a > 0.0:
			return placeable.couleur_carte
		return COULEUR_PLACEABLE
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE):
		return COULEUR_MUR_TORCHE
	if CodesDonjon.est_mur(code):
		return COULEUR_MUR
	if CodesDonjon.est_de_famille(code, CodesDonjon.SOL):
		return COULEUR_SOL
	if CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE):
		return Color.DODGER_BLUE
	if CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE):
		return Color(0.64, 0.28, 0.24)
	if CodesDonjon.est_de_famille(code, CodesDonjon.PORTE):
		return Color.SADDLE_BROWN
	if CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS) \
			or CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT):
		return Color.MEDIUM_PURPLE
	if CodesDonjon.est_de_famille(code, CodesDonjon.BOSS):
		return Color.CRIMSON
	if CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		return Color.ORANGE
	if CodesDonjon.est_de_famille(code, CodesDonjon.TELEPORTEUR):
		return Color.CYAN
	# Un code de placeable sans événement sur la case : la palette de l'étage donne sa teinte.
	var fiche := etage_lu.get_placeable_de_la_palette(code)
	if fiche != null:
		if fiche.couleur_carte.a > 0.0:
			return fiche.couleur_carte
		return COULEUR_PLACEABLE
	return COULEUR_INCONNU


## ==============================================================================
## LE DESSIN
## ==============================================================================

func actualiser() -> void:
	custom_minimum_size = taille_du_dessin()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COULEUR_FOND)
	if etage == null:
		return
	var font := get_theme_default_font()
	var largeur := etage.get_largeur()
	var hauteur := etage.get_hauteur()
	# 1. Les aplats de couleur.
	for y in range(hauteur):
		for x in range(largeur):
			var coord := Vector2i(x, y)
			draw_rect(rect_de(coord), couleur_d_une_case(etage, coord))
	# 1bis. Les ZONES DE RENCONTRE par-dessus (voir DonjonEtage.zones_rencontres) : une case peinte se
	# reconnaît à sa teinte, sans toucher à la couleur ni au code de la case.
	for coord in etage.zones_rencontres:
		if coord is Vector2i:
			draw_rect(rect_de(coord as Vector2i), couleur_de_zone(etage.index_de_zone(coord)))
	# 2. Les traits de la grille, par-dessus les aplats.
	var pas := float(maxi(1, taille_case))
	for x in range(largeur + 1):
		draw_line(Vector2(x * pas, 0.0), Vector2(x * pas, hauteur * pas), COULEUR_GRILLE, 1.0)
	for y in range(hauteur + 1):
		draw_line(Vector2(0.0, y * pas), Vector2(largeur * pas, y * pas), COULEUR_GRILLE, 1.0)
	# 3. Les codes, les marqueurs d'événement et d'arrivée, le survol et la sélection.
	for y in range(hauteur):
		for x in range(largeur):
			_dessiner_le_contenu(Vector2i(x, y), font)


func _dessiner_le_contenu(coord: Vector2i, font: Font) -> void:
	var rect := rect_de(coord)
	var code := etage.get_code_case(coord)
	if font != null and not code.is_empty():
		var taille := _taille_du_texte(code)
		var largeur_texte := font.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var hauteur_texte := font.get_height(taille)
		var pos := rect.position + Vector2(
			(maxi(1, taille_case) - largeur_texte) * 0.5,
			(maxi(1, taille_case) + hauteur_texte) * 0.5 - font.get_descent(taille)
		)
		draw_string(font, pos, code, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, COULEUR_TEXTE)
	# Le numéro de la ZONE DE RENCONTRE, dans le coin haut gauche (1 = première zone).
	var zone: int = etage.index_de_zone(coord)
	if zone >= 0 and font != null:
		var taille_zone := int(maxf(8.0, maxi(1, taille_case) * 0.28))
		draw_string(
			font, rect.position + Vector2(3.0, font.get_height(taille_zone) - 1.0),
			"Z%d" % (zone + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, taille_zone, COULEUR_ZONE_TEXTE
		)
	# Le point d'or : cette case porte un événement (piège, porte verrouillée, placeable…).
	var evt: Variant = etage.evenements_cases.get(coord, null)
	if evt is Dictionary and not (evt as Dictionary).is_empty():
		draw_circle(rect.position + Vector2(maxi(1, taille_case) - 7.0, 7.0), 3.5, COULEUR_EVENEMENT)
	# L'arrivée : un anneau, et le trait du sens dans lequel on regarde en arrivant.
	if coord == etage.position_arrivee_defaut:
		var centre := rect.get_center()
		var rayon := maxi(1, taille_case) * 0.36
		draw_arc(centre, rayon, 0.0, TAU, 24, COULEUR_ARRIVEE, 2.0)
		var sens: Vector2i = VECTEURS[posmod(etage.direction_arrivee_defaut, 4)]
		draw_line(centre, centre + Vector2(sens) * rayon, COULEUR_ARRIVEE, 2.0)
	# Le survol et la sélection, en dernier : ce sont des contours, ils se lisent par-dessus tout.
	if coord == coord_selectionnee:
		draw_rect(rect.grow(-1.5), COULEUR_SELECTION, false, 3.0)
	elif coord == coord_survolee:
		draw_rect(rect.grow(-1.0), COULEUR_SURVOL, false, 2.0)


## La hauteur du texte d'un code : une lettre se lit grand, un mot de placeable (« AUTEL ») se
## rétrécit pour tenir dans sa case plutôt que de déborder chez la voisine.
func _taille_du_texte(code: String) -> int:
	var base := maxf(9.0, taille_case * 0.42)
	if code.length() >= 5:
		return int(maxf(8.0, base * 0.55))
	if code.length() >= 3:
		return int(base * 0.72)
	if code.length() == 2:
		return int(base * 0.85)
	return int(base)


## ==============================================================================
## LA SOURIS
## ==============================================================================

func _gui_input(evenement: InputEvent) -> void:
	if etage == null:
		return
	if evenement is InputEventMouseMotion:
		var mouvement := evenement as InputEventMouseMotion
		if _bouton_deplacement != MOUSE_BUTTON_NONE:
			# GLISSER LA GRILLE : le canevas vit dans un conteneur à défilement que l'éditeur fait défiler du delta
			# opposé au mouvement de la souris, pour que le dessin suive le curseur. Le survol se relit décalé
			# d'autant, puisque la grille vient de glisser sous la souris.
			var delta := -mouvement.relative
			var coord_deplacee := position_vers_coord(mouvement.position + delta)
			if coord_deplacee != coord_survolee:
				coord_survolee = coord_deplacee
				case_survolee.emit(coord_deplacee)
				queue_redraw()
			if not delta.is_zero_approx():
				deplacement.emit(delta)
			return
		var coord := position_vers_coord(mouvement.position)
		if coord != coord_survolee:
			coord_survolee = coord
			case_survolee.emit(coord)
			queue_redraw()
		if _appui:
			case_cliquee.emit(coord, _bouton_appui)
		return
	if evenement is InputEventMouseButton:
		var bouton := evenement as InputEventMouseButton
		if bouton.pressed and bouton.button_index == MOUSE_BUTTON_WHEEL_UP:
			molette.emit(1)
			accept_event()
			return
		if bouton.pressed and bouton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			molette.emit(-1)
			accept_event()
			return
		if bouton.pressed and bouton.button_index == MOUSE_BUTTON_MIDDLE:
			_debuter_le_deplacement(MOUSE_BUTTON_MIDDLE)
			accept_event()
			return
		if not bouton.pressed and bouton.button_index == _bouton_deplacement:
			_arreter_le_deplacement()
			accept_event()
			return
		if bouton.pressed and bouton.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE):
			_debuter_le_deplacement(MOUSE_BUTTON_LEFT)
			accept_event()
			return
		if bouton.button_index != MOUSE_BUTTON_LEFT and bouton.button_index != MOUSE_BUTTON_RIGHT:
			return
		if bouton.pressed:
			_appui = true
			_bouton_appui = bouton.button_index
			coord_survolee = position_vers_coord(bouton.position)
			case_cliquee.emit(coord_survolee, bouton.button_index)
		else:
			_appui = false
		accept_event()


func _debuter_le_deplacement(bouton: int) -> void:
	_appui = false
	_bouton_deplacement = bouton
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _arreter_le_deplacement() -> void:
	if _bouton_deplacement == MOUSE_BUTTON_NONE:
		return
	_bouton_deplacement = MOUSE_BUTTON_NONE
	mouse_default_cursor_shape = Control.CURSOR_ARROW


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_appui = false
		_arreter_le_deplacement()
		if coord_survolee != Vector2i(-1, -1):
			coord_survolee = Vector2i(-1, -1)
			case_survolee.emit(coord_survolee)
			queue_redraw()
