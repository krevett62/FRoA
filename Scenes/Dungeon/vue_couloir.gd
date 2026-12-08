class_name VueCouloir
extends Control

const COULEUR_PLAFOND  := Color(0.08, 0.08, 0.12)
const COULEUR_SOL      := Color(0.14, 0.12, 0.10)
const COULEUR_MUR_FACE := Color(0.42, 0.40, 0.45)
const COULEUR_MUR_COTE := Color(0.30, 0.28, 0.33)
const COULEUR_CONTOUR  := Color(0.05, 0.05, 0.07)
const COULEUR_OMBRE  := Color(0.0, 0.0, 0.10)

#const ECHELLES: Array[float] = [1.0, 0.62, 0.36, 0.20, 0.10] # Echelle pour affichage à 3 tiles
const ECHELLES: Array[float] = [1.0, 0.62, 0.36, 0.20, 0.11, 0.06] # Echelle pour affichage à 4 tiles

## ⭐ L'ÉCHELLE DES OBJETS DU DONJON — UNE SEULE, pour tout ce qui se pose ou se dresse : le coffre
## dessiné par le code, l'image d'un placeable posé au sol, celle d'un objet dressé devant un mur.
## Elle s'exprime en PROPORTION DE LA LARGEUR du panneau de la case (voir `_get_rect_profondeur`) et
## rétrécit donc avec la distance, comme tout le reste du dessin.
## ⚠️ C'est elle qui garantit qu'une statue fournie en image et un coffre dessiné à la main se valent.
const PROPORTION_OBJET := 0.35
## La hauteur d'un objet POSÉ, en proportion de sa largeur : le coffre fermé du code.
const HAUTEUR_POSE := 0.7
## La hauteur d'un objet DRESSÉ devant une face (un autel, une statue) : le double d'un objet posé.
const HAUTEUR_DRESSE := 1.4

# Coordonnées UV standards pour plaquer une texture sur un quadrilatère (Haut-Gauche -> Haut-Droite -> Bas-Droite -> Bas-Gauche)
var UVS_QUAD := PackedVector2Array([
	Vector2(0.0, 0.0),
	Vector2(1.0, 0.0),
	Vector2(1.0, 1.0),
	Vector2(0.0, 1.0)
])

var etage: DonjonEtage = null
var pos_joueur: Vector2i = Vector2i.ZERO
var dir_joueur: int = 0
var coffres_ouverts: Array[String] = []
var boss_vaincus: Array[String] = []
## Les cases révélées de la partie (bouton Fouiller) : un placeable CACHÉ ne se dessine que là.
var cases_revelees: Array[String] = []

const VECTEURS_AVANT: Array[Vector2i] = [
	Vector2i(0, -1), # 0: Nord
	Vector2i(1, 0),  # 1: Est
	Vector2i(0, 1),  # 2: Sud
	Vector2i(-1, 0)  # 3: Ouest
]
const VECTEURS_DROITE: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(0, -1)
]


func actualiser_vue(_etage: DonjonEtage, _pos: Vector2i, _dir: int, _coffres: Array[String] = [], _boss: Array[String] = [], _revelees: Array[String] = []) -> void:
	etage = _etage
	pos_joueur = _pos
	dir_joueur = _dir
	coffres_ouverts = _coffres
	boss_vaincus = _boss
	cases_revelees = _revelees
	queue_redraw()

## ==============================================================================
## DESSIN DE LA VUE PRINCIPALE
## ==============================================================================

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0 or etage == null:
		return
		
	var centre := Vector2(w * 0.5, h * 0.5)
	
	## 1. Fond : Plafond & Sol (Texture si définie, sinon aplat)
	var rect_plafond := Rect2(0, 0, w, h * 0.5)
	if etage.tex_plafond != null:
		# tile=true : le plafond est un GRAND rectangle (1920×540), on le RÉPÈTE au lieu de l'étirer.
		draw_texture_rect(etage.tex_plafond, rect_plafond, true)
	else:
		draw_rect(rect_plafond, COULEUR_PLAFOND)
		
	var rect_sol := Rect2(0, h * 0.5, w, h * 0.5)
	if etage.tex_sol != null:
		# tile=true, comme le plafond : le sol doit RACCORDER, pas s'étirer.
		draw_texture_rect(etage.tex_sol, rect_sol, true)
	else:
		draw_rect(rect_sol, COULEUR_SOL)
		
	## Point de fuite sombre au loin
	#draw_rect(_get_rect_profondeur(4, centre, w, h), Color.BLACK) # Pour 3 tiles
	draw_rect(_get_rect_profondeur(5, centre, w, h), COULEUR_OMBRE) # Pour 4 tiles
	
	var avant := VECTEURS_AVANT[dir_joueur]
	var droite := VECTEURS_DROITE[dir_joueur]
	
	## 2. Dessin du fond vers l'avant (Profondeur 3 -> 2 -> 1 -> 0)
	#for p in range(3, -1, -1):
	# 2. Dessin du fond vers l'avant (Profondeur 4 -> 3 -> 2 -> 1 -> 0)
	for p in range(4, -1, -1):
		var case_centre := pos_joueur + avant * p
		var case_gauche := case_centre - droite
		var case_droite := case_centre + droite
		
		var rect_proche := _get_rect_profondeur(p, centre, w, h)
		var rect_loin   := _get_rect_profondeur(p + 1, centre, w, h)
		#var ombre := 1.0 - (p * 0.22) # Pour 3 tiles
		var ombre := 1.0 - (p * 0.18) # Pour 4 tiles
		
		## A. Murs extérieurs de salle large (2 cases sur les côtés)
		if not etage.bouche_la_vue(case_gauche) and etage.bouche_la_vue(case_gauche - droite):
			var r_p_ext := Rect2(rect_proche.position.x - rect_proche.size.x, rect_proche.position.y, rect_proche.size.x, rect_proche.size.y)
			var r_l_ext := Rect2(rect_loin.position.x - rect_loin.size.x, rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
			_dessiner_mur_gauche(r_p_ext, r_l_ext, ombre * 0.85, case_gauche - droite)

		if not etage.bouche_la_vue(case_droite) and etage.bouche_la_vue(case_droite + droite):
			var r_p_ext := Rect2(rect_proche.position.x + rect_proche.size.x, rect_proche.position.y, rect_proche.size.x, rect_proche.size.y)
			var r_l_ext := Rect2(rect_loin.position.x + rect_loin.size.x, rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
			_dessiner_mur_droite(r_p_ext, r_l_ext, ombre * 0.85, case_droite + droite)

		## B. Murs frontaux latéraux (1 et 2 cases sur les côtés quand le passage est ouvert)
		if not etage.bouche_la_vue(case_gauche):
			if etage.bouche_la_vue(case_gauche + avant):
				var rect_ext_g1 := Rect2(rect_loin.position.x - rect_loin.size.x, rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
				if rect_ext_g1.end.x > 0:
					_dessiner_mur_frontal(rect_ext_g1, ombre * 0.88, case_gauche + avant)
			if etage.bouche_la_vue(case_gauche - droite + avant):
				var rect_ext_g2 := Rect2(rect_loin.position.x - (rect_loin.size.x * 2.0), rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
				if rect_ext_g2.end.x > 0:
					_dessiner_mur_frontal(rect_ext_g2, ombre * 0.85, case_gauche - droite + avant)

		if not etage.bouche_la_vue(case_droite):
			if etage.bouche_la_vue(case_droite + avant):
				var rect_ext_d1 := Rect2(rect_loin.end.x, rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
				if rect_ext_d1.position.x < w:
					_dessiner_mur_frontal(rect_ext_d1, ombre * 0.88, case_droite + avant)
			if etage.bouche_la_vue(case_droite + droite + avant):
				var rect_ext_d2 := Rect2(rect_loin.end.x + rect_loin.size.x, rect_loin.position.y, rect_loin.size.x, rect_loin.size.y)
				if rect_ext_d2.position.x < w:
					_dessiner_mur_frontal(rect_ext_d2, ombre * 0.85, case_droite + droite + avant)

		## C. Murs latéraux immédiats (1 case à gauche / droite)
		if etage.bouche_la_vue(case_gauche):
			_dessiner_mur_gauche(rect_proche, rect_loin, ombre, case_gauche)
			
		if etage.bouche_la_vue(case_droite):
			_dessiner_mur_droite(rect_proche, rect_loin, ombre, case_droite)
			
		## D. Mur frontal central juste devant la case p
		## ⚠️ LE MUR DU FOND D'ABORD, L'OBJET ENSUITE : ce mur est la face de la case SUIVANTE, donc
		## plus loin que l'objet de cette case-ci. Dans l'autre ordre, un coffre ou un autel posé à une
		## case était recouvert par le panneau du mur derrière lui — on ne voyait que sa base.
		#if p <= 3 and etage.est_mur(case_centre + avant):
		if p <= 4 and etage.bouche_la_vue(case_centre + avant):
			_dessiner_mur_frontal(rect_loin, ombre * 0.9, case_centre + avant)

		## E. Éléments au sol / objets sur la case centrale
		if p > 0 and not etage.bouche_la_vue(case_centre):
			_dessiner_element_case(case_centre, rect_proche, rect_loin, ombre)


## ==============================================================================
## GÉOMÉTRIE & DÉTAILS MURAUX (Torches, etc.)
## ==============================================================================

func _get_rect_profondeur(indice: int, centre: Vector2, w: float, h: float) -> Rect2:
	var e := ECHELLES[clampi(indice, 0, ECHELLES.size() - 1)]
	var rw := w * e
	var rh := h * e
	return Rect2(centre.x - rw * 0.5, centre.y - rh * 0.5, rw, rh)

## La texture PROPRE à ce code — porte, porte verrouillée, escalier, mur à torche — ou null.
##
## ⭐ C'EST ELLE QUI DÉCIDE DE DEUX CHOSES à la fois : ce que l'on plaque sur le mur, et si l'on
## dessine encore la forme colorée par-dessus (voir _dessiner_element_case). Un code qui a sa texture
## n'a plus besoin de son dessin — c'est exactement le motif que la torche suivait déjà.
func _texture_de_case(code: String) -> Texture2D:
	if etage == null:
		return null
	if CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE):
		return etage.tex_porte_verrouillee
	if CodesDonjon.est_de_famille(code, CodesDonjon.PORTE):
		return etage.tex_porte
	if CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS):
		return etage.tex_escalier_bas
	if CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT):
		return etage.tex_escalier_haut
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE):
		return etage.tex_mur_torche
	return null


## ⭐ L'IMAGE D'UNE FACE : d'abord celle du PLACEABLE qui occupe cette case — `texture_face` — puis
## celle de son CODE (porte, porte verrouillée, escalier, mur à torche).
##
## ⚠️ C'EST L'ORDRE DE TOUT LE PROJET, la ressource prime sur la table des codes (voir `CaseDonjon`),
## et c'est ce qui permet à une porte dérobée, à une herse ou à une fresque d'avoir SA face sans
## qu'un nouveau code soit inventé. Un placeable CACHÉ non révélé ne donne rien : on voit la pierre.
func _texture_de_face(coord: Vector2i, code: String) -> Texture2D:
	var placeable := _placeable_de_case(coord)
	if placeable != null and placeable.est_face and placeable.texture_face != null \
			and _placeable_visible(placeable, coord):
		return placeable.texture_face
	return _texture_de_case(code)


func _get_texture_mur(coord: Vector2i, code: String) -> Texture2D:
	var propre := _texture_de_face(coord, code)
	return propre if propre != null else etage.tex_mur_defaut

## Un pan de mur LATÉRAL. `coord` est la case qui l'occupe : c'est elle qui porte le code ET le
## placeable éventuel (voir `_texture_de_face`).
func _dessiner_mur_gauche(r_proche: Rect2, r_loin: Rect2, ombre: float, coord: Vector2i) -> void:
	var code := etage.get_code_case(coord)
	var pts := PackedVector2Array([
		r_proche.position,
		r_loin.position,
		Vector2(r_loin.position.x, r_loin.end.y),
		Vector2(r_proche.position.x, r_proche.end.y)
	])
	var tex := _get_texture_mur(coord, code)
	if tex != null:
		var teinte := Color(ombre * 0.85, ombre * 0.85, ombre * 0.85, 1.0)
		draw_colored_polygon(pts, teinte, UVS_QUAD, tex)
	else:
		draw_colored_polygon(pts, COULEUR_MUR_COTE * ombre)
		
	draw_polyline(pts + PackedVector2Array([pts[0]]), COULEUR_CONTOUR, 2.0)
	
	# Une torche SANS texture dédiée est dessinée par-dessus le mur (elle a toujours un dessin)
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE) and _texture_de_face(coord, code) == null:
		var pos_torche := Vector2(lerpf(r_proche.position.x, r_loin.position.x, 0.5), lerpf(r_proche.get_center().y, r_loin.get_center().y, 0.5))
		_dessiner_torche(pos_torche, (r_proche.size.y - r_loin.size.y) * 0.12, ombre)

	# Un objet qui SE DRESSE sur ce pan de côté : posé un peu en retrait, pour qu'il se lise à sa place.
	_dessiner_objet_dresse(coord,
		lerpf(r_proche.position.x, r_loin.position.x, 0.4),
		lerpf(r_proche.end.y, r_loin.end.y, 0.4),
		r_loin.size.x * PROPORTION_OBJET, ombre)


## Un pan de mur LATÉRAL, vu de l'autre côté (l'ordre des points évite une image inversée).
func _dessiner_mur_droite(r_proche: Rect2, r_loin: Rect2, ombre: float, coord: Vector2i) -> void:
	# Attention à l'ordre des points pour que la texture ne soit pas inversée horizontalement :
	# Haut-Gauche (loin) -> Haut-Droite (proche) -> Bas-Droite (proche) -> Bas-Gauche (loin)
	var code := etage.get_code_case(coord)
	var pts := PackedVector2Array([
		Vector2(r_loin.end.x, r_loin.position.y),
		Vector2(r_proche.end.x, r_proche.position.y),
		r_proche.end,
		r_loin.end
	])
	var tex := _get_texture_mur(coord, code)
	if tex != null:
		var teinte := Color(ombre * 0.85, ombre * 0.85, ombre * 0.85, 1.0)
		draw_colored_polygon(pts, teinte, UVS_QUAD, tex)
	else:
		draw_colored_polygon(pts, COULEUR_MUR_COTE * ombre)
		
	draw_polyline(pts + PackedVector2Array([pts[0]]), COULEUR_CONTOUR, 2.0)
	
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE) and _texture_de_face(coord, code) == null:
		var pos_torche := Vector2(lerpf(r_proche.end.x, r_loin.end.x, 0.5), lerpf(r_proche.get_center().y, r_loin.get_center().y, 0.5))
		_dessiner_torche(pos_torche, (r_proche.size.y - r_loin.size.y) * 0.12, ombre)

	# Un objet qui SE DRESSE sur ce pan de côté : posé un peu en retrait, pour qu'il se lise à sa place.
	_dessiner_objet_dresse(coord,
		lerpf(r_proche.end.x, r_loin.end.x, 0.4),
		lerpf(r_proche.end.y, r_loin.end.y, 0.4),
		r_loin.size.x * PROPORTION_OBJET, ombre)


## Le pan de mur FRONTAL que l'on regarde. `coord` est la case qui l'occupe : c'est elle qui porte le
## code ET le placeable éventuel (voir `_texture_de_face`).
func _dessiner_mur_frontal(rect: Rect2, ombre: float, coord: Vector2i) -> void:
	var code := etage.get_code_case(coord)
	var tex := _get_texture_mur(coord, code)
	if tex != null:
		draw_texture_rect(tex, rect, false, Color(ombre, ombre, ombre, 1.0))
	else:
		draw_rect(rect, COULEUR_MUR_FACE * ombre)
	draw_rect(rect, COULEUR_CONTOUR, false, 2.0)
	
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE) and _texture_de_face(coord, code) == null:
		_dessiner_torche(rect.get_center(), rect.size.y * 0.08, ombre)
	# ⭐ UNE PORTE SANS IMAGE DÉDIÉE garde son cadre dessiné : sans lui, elle serait un mur comme un
	# autre et rien ne dirait qu'elle s'ouvre. Dès qu'une image `<set>_mur_porte.png` existe — ou
	# qu'un placeable de face porte la sienne — c'est elle qui parle et il n'y a plus rien à dessiner.
	if _est_porte(code) and _texture_de_face(coord, code) == null:
		_dessiner_porte(rect, ombre, CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE))

	# ⭐ UN PLACEABLE QUI SE DRESSE : il occupe la face SANS avoir d'image de face — c'est sa `texture`
	# seule qui parle, et elle se dresse DEVANT le mur, au bas du panneau. C'est ici qu'il se dessine,
	# et pas avec les objets au sol : la face d'une case est peinte à son tour (celui de sa distance),
	# donc rien ne recouvre l'objet — alors qu'un objet dressé dans la bande de sol, si.
	_dessiner_objet_dresse(coord, rect.get_center().x, rect.end.y, rect.size.x * PROPORTION_OBJET, ombre)


## Cette famille de code est-elle une porte ?
func _est_porte(code: String) -> bool:
	return CodesDonjon.est_de_famille(code, CodesDonjon.PORTE) \
		or CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE)


## Le cadre d'une porte dessiné sur la face que l'on regarde (repli d'un étage sans image de porte).
## C'est le dessin d'avant, posé sur la face frontale au lieu du sol.
func _dessiner_porte(rect_face: Rect2, ombre: float, verrouillee: bool) -> void:
	var rect_cadre := Rect2(
		rect_face.position.x + rect_face.size.x * 0.22,
		rect_face.position.y + rect_face.size.y * 0.15,
		rect_face.size.x * 0.56,
		rect_face.size.y * 0.85)
	var col_porte := Color(0.45, 0.22, 0.12) if verrouillee else Color(0.36, 0.24, 0.14)
	draw_rect(rect_cadre, col_porte * ombre)
	draw_rect(rect_cadre, COULEUR_CONTOUR, false, 2.5)
	# Poignée dorée (ou serrure rouge si verrouillée)
	var col_poignee := Color.CRIMSON if verrouillee else Color.GOLD
	draw_circle(Vector2(rect_cadre.end.x - rect_cadre.size.x * 0.18, rect_cadre.get_center().y), maxf(2.5, rect_cadre.size.x * 0.06), col_poignee)


func _dessiner_torche(pos: Vector2, rayon: float, ombre: float) -> void:
	var r := maxf(3.0, rayon)
	draw_rect(Rect2(pos.x - r * 0.25, pos.y, r * 0.5, r * 2.2), Color(0.35, 0.2, 0.1) * ombre)
	draw_circle(pos, r * 1.4, Color(1.0, 0.6, 0.1, 0.35))
	draw_circle(pos, r * 0.8, Color(1.0, 0.85, 0.2))


## Le placeable déclaré sur cette case, ou null (voir `FichePlaceable` et `CaseDonjon`).
func _placeable_de_case(coord: Vector2i) -> FichePlaceable:
	if etage == null:
		return null
	return CaseDonjon.get_placeable(etage.evenements_cases.get(coord, {}))


## ⭐ L'OBJET QUI SE DRESSE DEVANT UNE FACE : un autel, une statue — un placeable qui OCCUPE la face
## (il bouche la vue) sans avoir d'image pour la remplir. Sa `texture` seule le représente, debout.
## ⚠️ Il est appelé par les TROIS pans de mur, et chacun donne le PIED de l'objet (son centre et sa
## base) : la largeur, elle, est toujours la même unité (`PROPORTION_OBJET` de la case) — c'est ce qui
## met un autel, une statue et un coffre à la même échelle.
func _dessiner_objet_dresse(coord: Vector2i, centre_x: float, base_y: float, largeur: float, ombre: float) -> void:
	var objet := _objet_qui_se_dresse(coord)
	if objet == null or objet.texture == null:
		return
	draw_texture_rect(
		objet.texture,
		_rect_d_objet(objet.texture, centre_x, base_y, largeur, largeur * HAUTEUR_DRESSE),
		false,
		Color(ombre, ombre, ombre, 1.0))


## ⭐ OÙ SE DESSINE L'IMAGE D'UN OBJET : dans la boîte qu'on lui donne, sans la DÉFORMER (on la
## contient), centrée en largeur et POSÉE sur la base donnée. Une image plein cadre occupe donc toute
## la boîte ; une image dessinée avec des marges transparentes — ce que fait l'art du projet — y
## occupe exactement la place que l'auteur lui a donnée.
func _rect_d_objet(image: Texture2D, centre_x: float, base_y: float, largeur: float, hauteur: float) -> Rect2:
	var taille := image.get_size()
	if taille.x <= 0.0 or taille.y <= 0.0:
		return Rect2(centre_x - largeur * 0.5, base_y - hauteur, largeur, hauteur)
	var echelle := minf(largeur / taille.x, hauteur / taille.y)
	var l := taille.x * echelle
	var h := taille.y * echelle
	return Rect2(centre_x - l * 0.5, base_y - h, l, h)


## ⭐ Un placeable CACHÉ ne se dessine qu'une fois RÉVÉLÉ (bouton Fouiller) : c'est tout l'intérêt
## d'une porte dérobée — on ne la voit pas, on ne voit que le mur. Un placeable visible se voit.
func _placeable_visible(placeable: FichePlaceable, coord: Vector2i) -> bool:
	if not placeable.is_hidden:
		return true
	return _cle_de_case(coord) in cases_revelees


## ⭐ Le placeable d'une case qui SE DRESSE devant son mur : il occupe la face (donc il bouche la vue)
## et n'a PAS d'image de face — c'est sa `texture` seule qui parle, et elle se dessine DEBOUT.
## C'est lui qui autorise le dessin d'une case que `bouche_la_vue` refuserait sans lui.
func _objet_qui_se_dresse(coord: Vector2i) -> FichePlaceable:
	var placeable := _placeable_de_case(coord)
	if placeable == null or not placeable.est_face or placeable.texture == null \
			or placeable.texture_face != null:
		return null
	return placeable if _placeable_visible(placeable, coord) else null


## La clé d'une case dans les listes de la partie (« etage:x,y ») — la même que celle de GameState.
func _cle_de_case(coord: Vector2i) -> String:
	if etage == null:
		return ""
	return "%s:%d,%d" % [etage.id_etage, coord.x, coord.y]

# ==============================================================================
# DESSIN DES PORTES, COFFRES, ESCALIERS & ÉVÉNEMENTS
# ==============================================================================

func _dessiner_element_case(coord: Vector2i, r_proche: Rect2, r_loin: Rect2, ombre: float) -> void:
	var code := etage.get_code_case(coord)
	var cle := "%s:%d,%d" % [etage.id_etage, coord.x, coord.y]
	var base_y := lerpf(r_proche.end.y, r_loin.end.y, 0.5)
	var cx := r_loin.get_center().x
	var largeur := r_loin.size.x * PROPORTION_OBJET
	
	# ⚠️ LES PORTES NE SONT PLUS ICI : une porte bouche la vue, elle est donc dessinée comme une FACE
	# frontale (voir _dessiner_mur_frontal), et non comme un objet posé au sol.

	# ⭐ UN PLACEABLE : s'il est encore CACHÉ et non révélé, il n'y a rien à voir — on sort.
	# ⚠️ ICI, CE SONT LES OBJETS AU SOL (un coffre, une dalle, un levier) : un objet qui OCCUPE LA FACE
	# (un autel, une statue) se dessine avec elle, dans `_dessiner_mur_frontal` — la face d'une case
	# est peinte à SON tour, et un objet dressé dans la bande de sol serait recouvert par le mur du
	# fond. C'est `_objet_qui_se_dresse` qui tranche, et c'est la donnée qui le dit.
	var placeable := _placeable_de_case(coord)
	if placeable != null:
		if not _placeable_visible(placeable, coord):
			return
		if not placeable.est_face and placeable.texture != null:
			draw_texture_rect(
				placeable.texture,
				_rect_d_objet(placeable.texture, cx, base_y, largeur, largeur * HAUTEUR_POSE),
				false,
				Color(ombre, ombre, ombre, 1.0))
			return

	# Un COFFRE : ouvert, il s'aplatit. (« C », « C1 », « C12 »… : une famille, voir CodesDonjon.)
	if CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		var ouvert := cle in coffres_ouverts
		var hauteur := largeur * (0.45 if ouvert else HAUTEUR_POSE)
		var rect_coffre := Rect2(cx - largeur * 0.5, base_y - hauteur, largeur, hauteur)
		var col := Color(0.45, 0.30, 0.15) if ouvert else Color(0.85, 0.55, 0.15)
		draw_rect(rect_coffre, col * ombre)
		draw_rect(rect_coffre, COULEUR_CONTOUR, false, 2.0)
		
	# Des escaliers sans texture dédiée gardent leurs marches dessinées.
	elif _texture_de_face(coord, code) == null and (
			CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS)
			or CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT)
	):
		var monte := CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT)
		for i in range(4):
			var ratio := float(i) / 4.0
			var mw := largeur * (1.2 - ratio * 0.3)
			var mh := (r_loin.size.y * 0.08)
			var my := base_y - (i * mh) if monte else base_y + (i * mh * 0.4) - (mh * 1.5)
			var r_marche := Rect2(cx - mw * 0.5, my, mw, mh)
			draw_rect(r_marche, Color(0.55, 0.45, 0.65) * ombre)
			draw_rect(r_marche, COULEUR_CONTOUR, false, 1.5)
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE): # Arche de sortie vers le Hub
		var rect_porte := Rect2(cx - largeur * 0.5, r_loin.position.y + r_loin.size.y * 0.2, largeur, r_loin.size.y * 0.8)
		draw_rect(rect_porte, Color(0.2, 0.5, 0.9) * ombre)
		draw_rect(rect_porte, Color.GOLD * ombre, false, 2.0)
		
	elif CodesDonjon.est_de_famille(code, CodesDonjon.BOSS): # Boss
		if not cle in boss_vaincus:
			var rayon := largeur * 0.5
			draw_circle(Vector2(cx, base_y - rayon), rayon, Color(0.8, 0.15, 0.2) * ombre)
			
	elif CodesDonjon.est_de_famille(code, CodesDonjon.TELEPORTEUR): # Téléporteur / cercle magique
		draw_circle(Vector2(cx, base_y), largeur * 0.45, Color(0.2, 0.85, 0.9, 0.5) * ombre)
