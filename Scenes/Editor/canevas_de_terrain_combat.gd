class_name CanevasDeTerrainCombat
extends Control

## LE CANEVAS DE L'ÉDITEUR DE TERRAIN DE COMBAT : le plan de travail d'une `FicheTerrainCombat` — son DESSIN (la
## scène peinte `scene_peinte` si elle est déclarée, sinon l'image `fond`) sous une grille qui suit le MODE de la
## fiche (CARRÉE pour un terrain stratégique, HEXAGONALE pour un terrain tactique), les types de terrain peints en
## voile de leur couleur, les murs en cases sombres barrées d'une croix, les coûts en pastilles chiffrées — et les
## gestes de la souris.
##
## Le pendant combiné de `CanevasDeRegion` : il ne connaît que `FicheTerrainCombat` et n'écrit rien. Il ANNONCE la
## case touchée — c'est l'éditeur (`editeur_de_terrain_combat.gd`) qui décide ce qu'elle devient.
##
## ⭐ LE PLAN DE TRAVAIL MONTRE CE QUE LE COMBAT MONTRE : la scène peinte du terrain quand il en déclare une (elle
## remplace l'image en jeu), sinon l'image `fond`, sinon un aplat. La scène peinte est rendue dans un `SubViewport`
## (ses calques de tuiles détachés par `CarteRegionale.extraire_les_couches`), puis dessinée sous la grille. Elle
## reste un DESSIN : aucune donnée de jeu n'en est lue.

## Case cliquée (ou traversée en maintenant le bouton) : coordonnée du plateau et bouton de la souris.
signal case_cliquee(coord: Vector2i, bouton: int)
## Case survolée — (-1, -1) quand la souris sort du plateau.
signal case_survolee(coord: Vector2i)
## Molette de la souris : +1 vers le haut (grossir), -1 vers le bas (rétrécir).
signal molette(tournee: int)
## Glisser pour déplacer le plateau : vecteur à AJOUTER au défilement de l'éditeur (`scroll_horizontal += delta.x`,
## `scroll_vertical += delta.y`). Un glisser vers la gauche rend donc un delta positif et découvre la droite.
signal deplacement(delta: Vector2)

const COULEUR_FOND := Color(0.055, 0.06, 0.075)
const COULEUR_SANS_IMAGE := Color(0.12, 0.13, 0.17)
## L'opacité du voile d'un type de terrain : la moitié, pour lire le dessin dessous.
const OPACITE_TERRAIN: float = 0.5
const COULEUR_GRILLE := Color(0.86, 0.89, 0.96, 0.26)
const COULEUR_SURVOL := Color(0.96, 0.80, 0.34, 0.30)
const COULEUR_BORD_SURVOL := Color(0.96, 0.80, 0.34, 0.95)
const COULEUR_MUR := Color(0.05, 0.05, 0.08, 0.88)
const COULEUR_BORD_MUR := Color(0.62, 0.65, 0.74, 0.95)
const COULEUR_COUT := Color(1.0, 0.72, 0.36, 1.0)
## La taille maximale d'une case à l'écran : une grille de 2 × 2 ne devient pas géante. En hexagones, c'est la
## largeur plat-à-plat d'un hexagone.
const TAILLE_CASE_MAX: float = 64.0
## La taille d'une case quand la scène peinte n'a aucun TileSet à lire — la même valeur que `CarteStrategique`.
const TAILLE_DE_TUILE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## Le terrain à peindre (null = rien à montrer).
var terrain: FicheTerrainCombat = null
## La case sous la souris — (-1, -1) quand aucune.
var coord_survolee: Vector2i = Vector2i(-1, -1)
## Le côté d'une case à l'écran en pixels (zoom de l'éditeur) ; 0 = ajuster au canevas, plafonné à
## `TAILLE_CASE_MAX`. En hexagones, c'est la largeur plat-à-plat de l'hexagone.
var taille_case: float = 0.0

## Le bouton maintenu pendant un glissement (peindre ou effacer en passant plusieurs cases), et la dernière case
## touchée : un glissement ne repeint pas deux fois la même case.
var _bouton_appui: int = MOUSE_BUTTON_NONE
var _derniere_case: Vector2i = Vector2i(-1, -1)
## Le bouton qui déplace le plateau (bouton du milieu, ou clic gauche avec Espace tenu), ou `MOUSE_BUTTON_NONE`
## quand on ne déplace pas : pendant ce glissement, la souris ne peint ni n'efface.
var _bouton_deplacement: int = MOUSE_BUTTON_NONE

## La vue hors écran qui rend la scène peinte du terrain, et la clé (scène + grille) pour laquelle elle a été
## bâtie : on ne la reconstruit que quand le terrain change de dessin ou de dimensions.
var _vue: SubViewport = null
var _vue_scene: PackedScene = null
var _vue_grille: Vector2i = Vector2i.ZERO


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_exited.connect(_sur_sortie_de_la_souris)
	_mettre_a_jour_la_vue()


## Demande un redessin — appelé quand le terrain change ou qu'une case est peinte. C'est aussi la porte qui remplace
## la scène peinte rendue en fond quand elle a changé.
func rafraichir() -> void:
	_mettre_a_jour_la_vue()
	queue_redraw()


## Arrête le glissement en cours sans attendre que le bouton se relâche.
func arreter_le_glissement() -> void:
	_bouton_appui = MOUSE_BUTTON_NONE
	_derniere_case = Vector2i(-1, -1)


## Règle le zoom du canevas (côté d'une case en pixels ; 0 = ajustement automatique).
func regler_le_zoom(taille: float) -> void:
	taille_case = maxf(0.0, taille)
	queue_redraw()


## La taille que le dessin demande à son conteneur : le plateau entier au zoom courant.
func taille_du_dessin() -> Vector2:
	var grille := taille_de_la_grille()
	if grille.x <= 0 or grille.y <= 0:
		return Vector2(480, 360)
	var cote := taille_case if taille_case > 0.0 else TAILLE_CASE_MAX
	if est_hexagonal():
		return GrilleHexagonale.taille_en_pixels(grille.x, grille.y, cote).max(Vector2(1, 1))
	return Vector2(grille) * cote


## Vrai quand le terrain ouvert se peint sur la grille HEXAGONALE du combat d'armée (mode TACTIQUE).
func est_hexagonal() -> bool:
	return terrain != null and terrain.mode == FicheTerrainCombat.Mode.TACTIQUE


## ==============================================================================
## LA GRILLE → L'ÉCRAN
## ==============================================================================

## La taille du plateau en cases : `FicheTerrainCombat.get_largeur()` / `get_hauteur()`, ou zéro sans terrain.
func taille_de_la_grille() -> Vector2i:
	if terrain == null:
		return Vector2i.ZERO
	return Vector2i(terrain.get_largeur(), terrain.get_hauteur())


## Le côté d'une case à l'écran : le zoom réglé (`taille_case`) s'il y en a un, sinon la grille tient dans le
## canevas au plus juste, sans dépasser `TAILLE_CASE_MAX`. Pour une grille hexagonale, c'est la largeur
## plat-à-plat d'un hexagone (`GrilleHexagonale`).
func cote_d_une_case(taille_zone: Vector2 = Vector2.ZERO) -> float:
	var grille := taille_de_la_grille()
	var zone := taille_zone if taille_zone != Vector2.ZERO else size
	if grille.x <= 0 or grille.y <= 0 or zone.x <= 0.0 or zone.y <= 0.0:
		return 0.0
	if taille_case > 0.0:
		return taille_case
	if est_hexagonal():
		var dessin := GrilleHexagonale.taille_en_pixels(grille.x, grille.y, 1.0)
		if dessin.x <= 0.0 or dessin.y <= 0.0:
			return 0.0
		return minf(TAILLE_CASE_MAX, minf(zone.x / dessin.x, zone.y / dessin.y))
	return minf(TAILLE_CASE_MAX, minf(zone.x / float(grille.x), zone.y / float(grille.y)))


## Le rectangle occupé par le plateau dans le canevas : la grille est centrée et agrandie au plus juste.
func rect_de_la_carte(taille_zone: Vector2 = Vector2.ZERO) -> Rect2:
	var taille := taille_zone if taille_zone != Vector2.ZERO else size
	var grille := taille_de_la_grille()
	if grille.x <= 0 or grille.y <= 0 or taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var cote := cote_d_une_case(taille)
	if cote <= 0.0:
		return Rect2(Vector2.ZERO, taille)
	var dessin := Vector2(grille) * cote
	if est_hexagonal():
		dessin = GrilleHexagonale.taille_en_pixels(grille.x, grille.y, cote)
	return Rect2((taille - dessin) * 0.5, dessin)


## Le rectangle d'une case à l'écran : le carré de la grille carrée, ou la boîte englobante de l'hexagone (son centre
## est le centre de l'hexagone).
func rect_de_la_case(case_visee: Vector2i) -> Rect2:
	var rect := rect_de_la_carte()
	var cote := cote_d_une_case()
	if est_hexagonal():
		if cote <= 0.0:
			return Rect2()
		var rayon := GrilleHexagonale.rayon(cote)
		var centre := rect.position + GrilleHexagonale.centre_en_pixels(case_visee, 1.0) * cote
		return Rect2(centre - Vector2(cote * 0.5, rayon), Vector2(cote, 2.0 * rayon))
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
	var case_visee: Vector2i
	if est_hexagonal():
		var local := (position_dans_le_canevas - rect.position) / cote
		case_visee = GrilleHexagonale.case_de_pixels(local, 1.0)
	else:
		var local := (position_dans_le_canevas - rect.position) / cote
		case_visee = Vector2i(floori(local.x), floori(local.y))
	if case_visee.x < 0 or case_visee.y < 0 or case_visee.x >= grille.x or case_visee.y >= grille.y:
		return Vector2i(-1, -1)
	return case_visee


## Le polygone (six sommets) d'une case hexagonale à l'écran.
func _polygone_ecran(case_visee: Vector2i) -> PackedVector2Array:
	var points := PackedVector2Array()
	var cote := cote_d_une_case()
	if cote <= 0.0:
		return points
	var rect := rect_de_la_carte()
	for point in GrilleHexagonale.polygone(case_visee, 1.0):
		points.append(rect.position + point * cote)
	return points


## ==============================================================================
## LA VUE DE LA SCÈNE PEINTE (le dessin en fond)
## ==============================================================================

## Bâtit (ou libère) la vue hors écran qui rend la scène peinte du terrain. Sans scène peinte, il n'y a rien à
## rendre : c'est l'image `fond` qui sert de plan de travail.
func _mettre_a_jour_la_vue() -> void:
	var grille := taille_de_la_grille()
	var scene: PackedScene = terrain.scene_peinte if terrain != null else null
	if scene == null or grille.x <= 0 or grille.y <= 0:
		_liberer_la_vue()
		return
	if _vue != null and _vue_scene == scene and _vue_grille == grille:
		return
	_liberer_la_vue()
	var couches := CarteRegionale.extraire_les_couches(scene)
	if couches.is_empty():
		return
	var taille_tuile := TAILLE_DE_TUILE_PAR_DEFAUT
	for couche in couches:
		if couche.tile_set != null and couche.tile_set.tile_size.x > 0 and couche.tile_set.tile_size.y > 0:
			taille_tuile = couche.tile_set.tile_size
			break
	var pixels: Vector2
	var echelle := Vector2.ONE
	if est_hexagonal():
		# Le repère d'une grille hexagonale : la case (0, 0) s'étend de (0, 0) à (largeur, hauteur), comme la carte
		# régionale peinte (voir `CarteRegionale.echelle_des_tuiles`).
		var largeur_hex := float(taille_tuile.x)
		pixels = GrilleHexagonale.taille_en_pixels(grille.x, grille.y, largeur_hex)
		echelle = Vector2(1.0, GrilleHexagonale.rayon(largeur_hex) / (float(taille_tuile.y) * 0.5))
	else:
		pixels = Vector2(float(grille.x * taille_tuile.x), float(grille.y * taille_tuile.y))
	var vue := SubViewport.new()
	vue.name = "VueDuDessin"
	vue.size = Vector2i(maxi(1, ceili(pixels.x)), maxi(1, ceili(pixels.y)))
	vue.transparent_bg = true
	vue.disable_3d = true
	vue.gui_disable_input = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var dessin := Node2D.new()
	dessin.name = "Dessin"
	dessin.scale = echelle
	for couche in couches:
		dessin.add_child(couche)
	vue.add_child(dessin)
	add_child(vue)
	_vue = vue
	_vue_scene = scene
	_vue_grille = grille
	# La première image de la vue arrive après la fin du rendu : on redessine le canevas à ce moment-là, sans quoi
	# le premier plan de travail resterait noir jusqu'au geste suivant.
	if is_inside_tree():
		_redessiner_apres_le_rendu(vue)


func _redessiner_apres_le_rendu(vue: SubViewport) -> void:
	await RenderingServer.frame_post_draw
	if is_instance_valid(vue) and vue == _vue:
		queue_redraw()


func _liberer_la_vue() -> void:
	if _vue != null and is_instance_valid(_vue):
		if _vue.get_parent() != null:
			_vue.get_parent().remove_child(_vue)
		if _vue.is_inside_tree():
			_vue.queue_free()
		else:
			_vue.free()
	_vue = null
	_vue_scene = null
	_vue_grille = Vector2i.ZERO


## La vue hors écran de la scène peinte (null quand il n'y en a pas). Les essais s'en servent pour vérifier que le
## plan de travail affiche bien le dessin du terrain.
func vue_de_la_scene_peinte() -> SubViewport:
	return _vue


## ==============================================================================
## LA SOURIS
## ==============================================================================

func _gui_input(evenement: InputEvent) -> void:
	if evenement is InputEventMouseMotion:
		var mouvement := evenement as InputEventMouseMotion
		if _bouton_deplacement != MOUSE_BUTTON_NONE:
			# GLISSER LE PLATEAU : le canevas vit dans un conteneur à défilement que l'éditeur fait défiler du delta
			# opposé au mouvement de la souris, pour que le dessin suive le curseur. Le survol se relit décalé
			# d'autant, puisque le canevas vient de glisser sous la souris.
			var delta := -mouvement.relative
			_signaler_le_survol(position_vers_case(mouvement.position + delta))
			if not delta.is_zero_approx():
				deplacement.emit(delta)
			return
		_signaler_le_survol(position_vers_case(mouvement.position))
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
			var coord := position_vers_case(bouton.position)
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
	var grille := taille_de_la_grille()
	if terrain == null or grille.x <= 0 or grille.y <= 0:
		return
	var rect := rect_de_la_carte()
	var cote := cote_d_une_case()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0 or cote <= 0.0:
		return

	# 1. LE PLAN DE TRAVAIL : la scène peinte du terrain (ce que le combat montre), sinon son image fond, sinon un
	# aplat quand il n'a rien.
	if _vue != null and is_instance_valid(_vue) and _vue.get_texture() != null:
		draw_texture_rect(_vue.get_texture(), rect, false)
	elif terrain.fond != null:
		draw_texture_rect(terrain.fond, rect, false)
	else:
		draw_rect(rect, COULEUR_SANS_IMAGE)

	# 2. LES CASES : le voile du type peint, le mur sombre barré, le coût chiffré, puis le contour de la grille.
	var hexagonale := est_hexagonal()
	for y in range(grille.y):
		for x in range(grille.x):
			var case_visee := Vector2i(x, y)
			var rect_case := rect_de_la_case(case_visee)
			var points := _polygone_ecran(case_visee) if hexagonale else PackedVector2Array()
			var type_du_sol: Variant = terrain.cases.get(case_visee, null)
			if type_du_sol is FicheTypeDeTerrain:
				var teinte: Color = (type_du_sol as FicheTypeDeTerrain).couleur
				teinte.a = OPACITE_TERRAIN
				if hexagonale:
					draw_colored_polygon(points, teinte)
				else:
					draw_rect(rect_case, teinte, true)
			if terrain.murs.has(case_visee):
				if hexagonale:
					draw_colored_polygon(points, COULEUR_MUR)
				else:
					draw_rect(rect_case, COULEUR_MUR, true)
				_dessiner_une_croix(rect_case)
			if terrain.couts.has(case_visee):
				_dessiner_le_cout(rect_case, int(terrain.couts[case_visee]))
			if hexagonale:
				draw_polyline(_ferme(points), COULEUR_GRILLE, 1.0, true)
			else:
				draw_rect(rect_case, COULEUR_GRILLE, false, 1.0)

	# 3. LA CASE SURVOLÉE : par-dessus, pour savoir exactement où le clic tombera.
	if coord_survolee.x >= 0 and coord_survolee.y >= 0 \
			and coord_survolee.x < grille.x and coord_survolee.y < grille.y:
		var rect_survol := rect_de_la_case(coord_survolee)
		if hexagonale:
			var points_survol := _polygone_ecran(coord_survolee)
			draw_colored_polygon(points_survol, COULEUR_SURVOL)
			draw_polyline(_ferme(points_survol), COULEUR_BORD_SURVOL, 2.0, true)
		else:
			draw_rect(rect_survol, COULEUR_SURVOL, true)
			draw_rect(rect_survol, COULEUR_BORD_SURVOL, false, 2.0)


## Une croix d'un mur : deux diagonales de sa boîte englobante, en retrait des bords.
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


## Un polygone refermé sur son premier sommet, pour `draw_polyline`.
static func _ferme(points: PackedVector2Array) -> PackedVector2Array:
	var ferme := points.duplicate()
	if not points.is_empty():
		ferme.append(points[0])
	return ferme
