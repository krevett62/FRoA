class_name CanevasDeRegion
extends Control

## LE CANEVAS DE L'ÉDITEUR DE CARTE RÉGIONALE : le dessin de la carte d'une région — son image `fond_carte`
## étirée sous sa grille hexagonale, les biomes peints en voile de leur couleur, les ZONES DE VOYAGE peintes
## par-dessus, et les LIEUX (`FicheSite.case_carte`) et PORTES (`LiaisonRegion.case_depart`) de la région posés
## à leur case — et les gestes de la souris.
##
## Le pendant de `GrilleDeCarte` (l'éditeur de cartes de donjon) pour les régions. Il ne connaît que
## `FicheRegion` et n'écrit rien : il lit les biomes par le même lecteur que le jeu (`FicheRegion.get_biome`) et
## ANNONCE la case touchée — c'est l'éditeur (`editeur_de_region.gd`) qui décide ce qu'elle devient.
##
## ⭐ C'EST ICI QUE LA CARTE 2D SERT DE PLAN DE TRAVAIL : l'image de la région (`fond_carte`) est affichée à la
## même place, à la même échelle et avec la même convention que sur l'écran de carte (`Worldmap.get_rect_carte`,
## `GrilleHexagonale`) — un clic sur la montagne de l'illustration tombe pile sur la case de la montagne, sans
## taper de coordonnées. Les cases peintes se posent par-dessus, semi-transparentes pour que le relief reste
## lisible dessous.
##
## ⭐ LE ZOOM (comme `GrilleDeCarte`, l'éditeur de cartes de donjon) : `taille_case` est la largeur plat-à-plat
## d'un hexagone à l'écran, en pixels. À ZÉRO (le défaut, pour un canevas isolé), la carte s'ajuste toute seule
## à la taille du canevas ; l'éditeur, lui, règle `taille_case` à la molette et aux boutons, et le canevas prend
## alors la taille du dessin (`taille_du_dessin`) dans son conteneur à défilement.

## Case cliquée (ou traversée en maintenant le bouton) : coordonnée de la grille et bouton de la souris.
signal case_cliquee(coord: Vector2i, bouton: int)
## Case survolée — (-1, -1) quand la souris sort de la carte.
signal case_survolee(coord: Vector2i)
## Molette de la souris : +1 vers le haut (grossir), -1 vers le bas (rétrécir).
signal molette(tournee: int)
## Glisser pour déplacer la carte : vecteur à AJOUTER au défilement de l'éditeur (`scroll_horizontal += delta.x`,
## `scroll_vertical += delta.y`). Un glisser vers la gauche rend donc un delta positif et découvre la droite.
signal deplacement(delta: Vector2)

const COULEUR_FOND := Color(0.055, 0.06, 0.075)
const COULEUR_SANS_IMAGE := Color(0.12, 0.13, 0.17)
## L'opacité du voile d'un biome peint : la moitié, pour lire l'image `fond_carte` sous le terrain posé.
const OPACITE_TERRAIN: float = 0.5
const COULEUR_CONTOUR := Color(0.86, 0.89, 0.96, 0.30)
const COULEUR_SURVOL: Color = Color(0.96, 0.80, 0.34, 0.30)
const COULEUR_BORD_SURVOL: Color = Color(0.96, 0.80, 0.34, 0.95)
const COULEUR_LIEU := Color(0.10, 0.11, 0.15, 0.92)
const COULEUR_BORD_LIEU := Color(0.90, 0.93, 1.0, 0.95)
const COULEUR_LIEU_CHOISI := Color(1.0, 0.78, 0.28, 0.98)
const COULEUR_PORTE := Color(0.30, 0.18, 0.10, 0.94)
const COULEUR_BORD_PORTE := Color(1.0, 0.66, 0.30, 0.96)
const COULEUR_PORTE_CHOISIE := Color(1.0, 0.86, 0.32, 1.0)
## Le rayon du rond d'un lieu, en fraction de la largeur d'un hexagone à l'écran.
const RAYON_LIEU: float = 0.30
## La couleur du numéro écrit dans une case peinte d'une zone (le haut de l'hexagone).
const COULEUR_ZONE_TEXTE := Color(0.98, 0.99, 1.0, 0.95)

## La région à peindre (null = rien à montrer).
var region: FicheRegion = null
## Le lieu que l'éditeur est en train de placer (anneau doré), ou null.
var lieu_choisi: FicheSite = null
## La porte que l'éditeur est en train de placer (anneau doré), ou null.
var liaison_choisie: LiaisonRegion = null
## La case sous la souris — (-1, -1) quand aucune.
var coord_survolee: Vector2i = Vector2i(-1, -1)
## La largeur plat-à-plat d'un hexagone à l'écran, en pixels (zoom de l'éditeur) ; 0 = ajuster au canevas.
var taille_case: float = 0.0

## Le bouton maintenu pendant un glissement (peindre ou effacer en passant plusieurs cases), et la dernière case
## touchée : un glissement ne repeint pas deux fois la même case.
var _bouton_appui: int = MOUSE_BUTTON_NONE
var _derniere_case: Vector2i = Vector2i(-1, -1)
## Le bouton qui déplace la carte (bouton du milieu, ou clic gauche avec Espace tenu), ou `MOUSE_BUTTON_NONE`
## quand on ne déplace pas : pendant ce glissement, la souris ne peint ni n'efface.
var _bouton_deplacement: int = MOUSE_BUTTON_NONE


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_exited.connect(_sur_sortie_de_la_souris)


## Demande un redessin — appelé quand la région change ou qu'une case est peinte.
func rafraichir() -> void:
	queue_redraw()


## Arrête le glissement en cours sans attendre que le bouton se relâche : quand un clic droit a servi à annuler
## un placement de lieu, la suite du glissement ne doit pas effacer de terrain.
func arreter_le_glissement() -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)


## Règle le zoom du canevas (largeur d'un hexagone en pixels ; 0 = ajustement automatique).
func regler_le_zoom(taille: float) -> void:
	taille_case = maxf(0.0, taille)
	queue_redraw()


## La taille que le dessin demande à son conteneur : la carte entière au zoom courant.
func taille_du_dessin() -> Vector2:
	if region == null or not region.est_bornee() or taille_case <= 0.0:
		return Vector2(480, 360)
	var echelle := taille_case / maxf(1.0, region.taille_hex)
	return (region.get_taille_carte() * echelle).max(Vector2(1, 1))


## ==============================================================================
## LA CARTE → L'ÉCRAN (mêmes calculs que Worldmap.get_rect_carte)
## ==============================================================================

## L'échelle carte → canevas : celle du zoom `taille_case` s'il est réglé, sinon l'ajustement au plus juste dans
## la zone.
func echelle_a_l_ecran(taille_zone: Vector2 = Vector2.ZERO) -> float:
	var taille := taille_zone if taille_zone != Vector2.ZERO else size
	if region == null or not region.est_bornee() or taille.x <= 0.0 or taille.y <= 0.0:
		return 0.0
	var image := region.get_taille_carte()
	if image.x <= 0.0 or image.y <= 0.0:
		return 0.0
	if taille_case > 0.0:
		return taille_case / maxf(1.0, region.taille_hex)
	return minf(taille.x / image.x, taille.y / image.y)


## Le rectangle occupé par la carte dans le canevas : l'image a les proportions de la grille
## (`FicheRegion.get_taille_carte`), elle est centrée et agrandie au plus juste — ou, quand le zoom est réglé, à
## l'échelle de `taille_case` par hexagone.
func rect_de_la_carte(taille_zone: Vector2 = Vector2.ZERO) -> Rect2:
	var taille := taille_zone if taille_zone != Vector2.ZERO else size
	if region == null or not region.est_bornee() or taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var image := region.get_taille_carte()
	if image.x <= 0.0 or image.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var echelle := echelle_a_l_ecran(taille)
	if echelle <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	return Rect2((taille - image * echelle) * 0.5, image * echelle)


## La case de la grille sous un point du canevas, ou (-1, -1) hors de la carte : c'est le geste qui remplace la
## saisie de coordonnées.
func position_vers_coord(position_dans_le_canevas: Vector2) -> Vector2i:
	if region == null or not region.est_bornee():
		return Vector2i(-1, -1)
	var rect := rect_de_la_carte()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return Vector2i(-1, -1)
	var image := region.get_taille_carte()
	if image.x <= 0.0 or image.y <= 0.0:
		return Vector2i(-1, -1)
	var dans_l_image := (position_dans_le_canevas - rect.position) * image / rect.size
	var case_visee := GrilleHexagonale.case_de_pixels(dans_l_image, region.taille_hex)
	return case_visee if region.est_dans_la_grille(case_visee) else Vector2i(-1, -1)


## Le centre d'une case à l'écran, dans le canevas — l'inverse de `position_vers_coord`.
func coord_vers_centre(case_visee: Vector2i) -> Vector2:
	if region == null or not region.est_bornee():
		return Vector2.ZERO
	var rect := rect_de_la_carte()
	var image := region.get_taille_carte()
	if rect.size.x <= 0.0 or image.x <= 0.0:
		return Vector2.ZERO
	var echelle := rect.size.x / image.x
	return rect.position + GrilleHexagonale.centre_en_pixels(case_visee, region.taille_hex) * echelle


## ==============================================================================
## LA SOURIS
## ==============================================================================

func _gui_input(evenement: InputEvent) -> void:
	if evenement is InputEventMouseMotion:
		var mouvement := evenement as InputEventMouseMotion
		if _bouton_deplacement != MOUSE_BUTTON_NONE:
			# GLISSER LA CARTE : le canevas vit dans un conteneur à défilement que l'éditeur fait défiler du delta
			# opposé au mouvement de la souris, pour que le dessin suive le curseur. Le survol se relit décalé
			# d'autant, puisque le canevas vient de glisser sous la souris.
			var delta := -mouvement.relative
			_signaler_le_survol(position_vers_coord(mouvement.position + delta))
			if not delta.is_zero_approx():
				deplacement.emit(delta)
			return
		_signaler_le_survol(position_vers_coord(mouvement.position))
		if _bouton_appui != MOUSE_BUTTON_NONE and coord_survolee.x >= 0 and coord_survolee != _derniere_case:
			_derniere_case = coord_survolee
			case_cliquee.emit(coord_survolee, _bouton_appui)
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
			var coord := position_vers_coord(bouton.position)
			_signaler_le_survol(coord)
			if coord.x >= 0 and coord.y >= 0:
				_bouton_appui = bouton.button_index
				_derniere_case = coord
				case_cliquee.emit(coord, bouton.button_index)
		else:
			_bouton_appui = MOUSE_BUTTON_NONE
			_derniere_case = Vector2i(-1, -1)


func _debuter_le_deplacement(bouton: int) -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)
	_bouton_deplacement = bouton
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _arreter_le_deplacement() -> void:
	if _bouton_deplacement == MOUSE_BUTTON_NONE:
		return
	_bouton_deplacement = MOUSE_BUTTON_NONE
	mouse_default_cursor_shape = Control.CURSOR_ARROW


func _signaler_le_survol(coord: Vector2i) -> void:
	if coord == coord_survolee:
		return
	coord_survolee = coord
	queue_redraw()
	case_survolee.emit(coord)


func _sur_sortie_de_la_souris() -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)
	_arreter_le_deplacement()
	_signaler_le_survol(Vector2i(-1, -1))


## ==============================================================================
## LE DESSIN
## ==============================================================================

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COULEUR_FOND)
	if region == null or not region.est_bornee():
		return
	var rect := rect_de_la_carte()
	var image := region.get_taille_carte()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or image.x <= 0.0:
		return
	var echelle := rect.size.x / image.x
	var police := ThemeDB.fallback_font

	# 1. LE PLAN DE TRAVAIL : l'image peinte de la région, ou un aplat quand elle n'en a pas.
	if region.fond_carte != null:
		draw_texture_rect(region.fond_carte, rect, false)
	else:
		draw_rect(rect, COULEUR_SANS_IMAGE)

	# 2. LES CASES : le voile du biome peint (assez transparent pour lire le relief dessous), le voile de la zone
	# de voyage peinte par-dessus, puis le contour hexagonal de la grille pour cliquer juste.
	for rangee in range(region.hauteur_grille):
		for colonne in range(region.largeur_grille):
			var case_visee := Vector2i(colonne, rangee)
			var points := _polygone_ecran(case_visee, rect, echelle)
			if points.is_empty():
				continue
			var biome := region.get_biome(case_visee)
			if biome != null:
				var teinte: Color = biome.couleur
				teinte.a = OPACITE_TERRAIN
				draw_colored_polygon(points, teinte)
			if region.zones_cases.has(case_visee):
				var index_zone := int(region.zones_cases[case_visee])
				if index_zone >= 0:
					draw_colored_polygon(points, GrilleDeCarte.couleur_de_zone(index_zone))
			draw_polyline(_ferme(points), COULEUR_CONTOUR, 1.0, true)
			if police != null and region.zones_cases.has(case_visee):
				var numero := int(region.zones_cases[case_visee]) + 1
				var largeur_hex := region.taille_hex * echelle
				var centre := coord_vers_centre(case_visee)
				var taille_texte := clampi(int(largeur_hex * 0.28), 8, 16)
				draw_string_outline(
					police, centre + Vector2(-largeur_hex * 0.34, largeur_hex * 0.18), "Z%d" % numero,
					HORIZONTAL_ALIGNMENT_LEFT, -1, taille_texte, 3, Color(0.0, 0.0, 0.0, 0.85)
				)
				draw_string(
					police, centre + Vector2(-largeur_hex * 0.34, largeur_hex * 0.18), "Z%d" % numero,
					HORIZONTAL_ALIGNMENT_LEFT, -1, taille_texte, COULEUR_ZONE_TEXTE
				)

	# 3. LA CASE SURVOLÉE : par-dessus, pour savoir exactement où le clic tombera.
	if region.est_dans_la_grille(coord_survolee):
		var points_survol := _polygone_ecran(coord_survolee, rect, echelle)
		if not points_survol.is_empty():
			draw_colored_polygon(points_survol, COULEUR_SURVOL)
			draw_polyline(_ferme(points_survol), COULEUR_BORD_SURVOL, 2.0, true)

	# 4. LES LIEUX ET LES PORTES : par-dessus tout, pour lire où ils tombent ; celui qu'on place porte un anneau
	# doré.
	_dessiner_les_lieux(rect, echelle)
	_dessiner_les_portes(rect, echelle)


## Un lieu par pastille : un rond sombre bordé, l'icône du lieu dedans quand il en a une, et son nom au-dessous.
## Seuls les lieux dont la case est dans la grille sont dessinés — un lieu tombé hors grille est signalé dans les
## avertissements de la fiche.
func _dessiner_les_lieux(rect: Rect2, echelle: float) -> void:
	if region == null or ThemeDB.fallback_font == null:
		return
	var largeur_hex := region.taille_hex * echelle
	var rayon := maxf(7.0, largeur_hex * RAYON_LIEU)
	for site in region.sites:
		if site == null or not region.est_dans_la_grille(site.case_carte):
			continue
		var centre := coord_vers_centre(site.case_carte)
		var choisi := site == lieu_choisi
		if choisi:
			draw_arc(centre, rayon + 4.0, 0.0, TAU, 24, COULEUR_LIEU_CHOISI, 2.5, true)
		draw_circle(centre, rayon, COULEUR_LIEU)
		draw_arc(centre, rayon, 0.0, TAU, 24, COULEUR_LIEU_CHOISI if choisi else COULEUR_BORD_LIEU, 2.0, true)
		if site.icone != null:
			var cote_icone := rayon * 1.3
			draw_texture_rect(
				site.icone,
				Rect2(centre - Vector2(cote_icone, cote_icone) * 0.5, Vector2(cote_icone, cote_icone)),
				false
			)
		var nom := _nom_du_lieu(site)
		if nom.is_empty():
			continue
		var largeur_texte := largeur_hex * 2.2
		var position_du_texte := Vector2(
			centre.x - largeur_texte * 0.5,
			minf(centre.y + rayon + 14.0, rect.end.y - 2.0)
		)
		draw_string_outline(
			ThemeDB.fallback_font, position_du_texte, nom, HORIZONTAL_ALIGNMENT_CENTER, largeur_texte, 12, 4,
			Color(0.0, 0.0, 0.0, 0.85)
		)
		draw_string(
			ThemeDB.fallback_font, position_du_texte, nom, HORIZONTAL_ALIGNMENT_CENTER, largeur_texte, 12,
			Color(1.0, 1.0, 1.0, 0.95)
		)


## Une porte par losange : un fond sombre bordé d'orange, son icône quand elle en a une, et son nom au-dessus.
## Seules les portes dont la case est dans la grille sont dessinées — une porte hors grille est signalée dans les
## avertissements de la fiche.
func _dessiner_les_portes(rect: Rect2, echelle: float) -> void:
	if region == null:
		return
	var largeur_hex := region.taille_hex * echelle
	var rayon := maxf(6.0, largeur_hex * 0.26)
	for liaison in region.liaisons:
		if liaison == null or not region.est_dans_la_grille(liaison.case_depart):
			continue
		var centre := coord_vers_centre(liaison.case_depart)
		var choisi := liaison == liaison_choisie
		if choisi:
			draw_arc(centre, rayon + 4.0, 0.0, TAU, 24, COULEUR_PORTE_CHOISIE, 2.5, true)
		var losange := PackedVector2Array([
			centre + Vector2(0.0, -rayon), centre + Vector2(rayon, 0.0),
			centre + Vector2(0.0, rayon), centre + Vector2(-rayon, 0.0),
		])
		draw_colored_polygon(losange, COULEUR_PORTE)
		draw_polyline(_ferme(losange),
			COULEUR_PORTE_CHOISIE if choisi else COULEUR_BORD_PORTE, 2.0, true)
		if liaison.icone != null:
			var cote_icone := rayon * 1.3
			draw_texture_rect(
				liaison.icone,
				Rect2(centre - Vector2(cote_icone, cote_icone) * 0.5, Vector2(cote_icone, cote_icone)),
				false
			)
		var nom := _nom_de_la_porte(liaison)
		if nom.is_empty() or ThemeDB.fallback_font == null:
			continue
		var largeur_texte := largeur_hex * 2.2
		var position_du_texte := Vector2(
			centre.x - largeur_texte * 0.5,
			maxf(centre.y - rayon - 6.0, 12.0)
		)
		draw_string_outline(
			ThemeDB.fallback_font, position_du_texte, nom, HORIZONTAL_ALIGNMENT_CENTER, largeur_texte, 11, 4,
			Color(0.0, 0.0, 0.0, 0.85)
		)
		draw_string(
			ThemeDB.fallback_font, position_du_texte, nom, HORIZONTAL_ALIGNMENT_CENTER, largeur_texte, 11,
			Color(1.0, 0.90, 0.72, 0.98)
		)


## Le polygone d'une case à l'ÉCRAN : les sommets de `GrilleHexagonale.polygone` (repère de la carte) passés par
## la transformation du canevas.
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


## Le nom d'un lieu tel qu'il se lit sur la carte : `nom_affiche`, à défaut `nom`, à défaut l'identifiant.
static func _nom_du_lieu(site: FicheSite) -> String:
	if site == null:
		return ""
	var nom := str(site.nom_affiche).strip_edges()
	if nom.is_empty():
		nom = str(site.nom).strip_edges()
	if nom.is_empty():
		return site.id
	return nom


## Le nom d'une porte : `nom`, à défaut l'identifiant.
static func _nom_de_la_porte(liaison: LiaisonRegion) -> String:
	if liaison == null:
		return ""
	var nom := str(liaison.nom).strip_edges()
	if nom.is_empty():
		return liaison.id
	return nom
