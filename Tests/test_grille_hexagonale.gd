extends Node

## La géométrie hexagonale PARTAGÉE (Engine/tactique/grille_hexagonale.gd) : conversion offset ↔ axial,
## distance, voisinage, conversion cases ↔ pixels, polygone.
##
## ⚠️ AUCUNE VALEUR N'EST RECOPIÉE : la largeur d'un hexagone est prêtée par le test, les attentes se
## DÉDUISENT de la formule (distance cubique, centre en pixels) ou des constantes du fichier.
## ⚠️ Le test se pose sur le MÉCANISME (aller-retour, symétrie, six voisines distinctes), pas sur une
## table de positions écrite en dur.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Un carré de cases autour de l'origine, bords compris : de quoi éprouver les deux parités de rangée.
func _un_echantillon() -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	for colonne in range(-3, 4):
		for rangee in range(-3, 4):
			cases.append(Vector2i(colonne, rangee))
	return cases


func test_l_offset_et_l_axial_sont_inverses() -> void:
	_debut("Offset (colonne, rangée) ↔ axial (q, r)")
	for case_visee in _un_echantillon():
		var axiale := GrilleHexagonale.axial_de(case_visee)
		_egal(GrilleHexagonale.offset_de(axiale), case_visee, "L'offset revient au départ depuis son axial")
		_egal(axiale.y, case_visee.y, "L'axial garde la rangée pour r")
	# La convention odd-r : la rangée impaire est décalée d'une demi-case vers la DROITE. Deux cases
	# de même colonne, l'une en rangée paire, l'autre en impaire, n'ont donc pas le même q axial.
	_verifier(
		GrilleHexagonale.axial_de(Vector2i(0, 1)).x != GrilleHexagonale.axial_de(Vector2i(0, 2)).x,
		"Une rangée impaire décale bien l'offset x par rapport à une rangée paire"
	)
	_fin("Offset (colonne, rangée) ↔ axial (q, r)")


func test_les_six_voisines_sont_distinctes_et_a_un_pas() -> void:
	_debut("Les six voisines d'une case")
	for case_visee in _un_echantillon():
		var voisines := GrilleHexagonale.voisines(case_visee)
		_egal(voisines.size(), GrilleHexagonale.DIRECTIONS_AXIALES.size(), "Toujours six voisines")
		var uniques := {}
		for voisine in voisines:
			uniques[voisine] = true
			_egal(GrilleHexagonale.distance(case_visee, voisine), 1, "Chaque voisine est à un hexagone")
			_verifier(voisine != case_visee, "Une voisine n'est jamais la case elle-même")
		_egal(uniques.size(), voisines.size(), "Les six voisines sont distinctes")
		_egal(GrilleHexagonale.distance(case_visee, case_visee), 0, "Une case est à zéro d'elle-même")
	_fin("Les six voisines d'une case")


func test_la_distance_est_symetrique_et_bornee() -> void:
	_debut("Distance hexagonale : symétrie et borne")
	var cases := _un_echantillon()
	for a in cases:
		for b in cases:
			var d := GrilleHexagonale.distance(a, b)
			_egal(GrilleHexagonale.distance(b, a), d, "La distance ne dépend pas du sens")
			_verifier(d >= 0, "Une distance n'est jamais négative")
			# Chaque pas change la colonne d'au plus 1 et la rangée d'au plus 1 : la distance ne peut
			# pas dépasser la somme des deux écarts (elle peut dépasser le plus grand : (1, 1) vaut 2).
			_verifier(d <= absi(a.x - b.x) + absi(a.y - b.y), "La distance tient dans la somme des écarts")
	# Avancer de n pas dans une direction donne la distance n.
	var depart := Vector2i(1, 2)
	for direction in range(GrilleHexagonale.DIRECTIONS_AXIALES.size()):
		for pas in range(1, 5):
			var arrivee := GrilleHexagonale.avancer(depart, direction, pas)
			_egal(
				GrilleHexagonale.distance(depart, arrivee), pas,
				"Avancer de %d pas vaut une distance de %d" % [pas, pas]
			)
	_fin("Distance hexagonale : symétrie et borne")


func test_le_centre_en_pixels_suit_le_quinconce() -> void:
	_debut("Le centre en pixels : quinconce des rangées")
	var largeur_hex := 64.0
	var rayon := GrilleHexagonale.rayon(largeur_hex)
	_egal(snappedf(rayon * GrilleHexagonale.RACINE_CARREE_DE_3, 0.0001), largeur_hex, "Le rayon redonne la largeur")
	for rangee in range(-2, 5):
		for colonne in range(-2, 5):
			var case_visee := Vector2i(colonne, rangee)
			var centre := GrilleHexagonale.centre_en_pixels(case_visee, largeur_hex)
			_egal(
				GrilleHexagonale.case_de_pixels(centre, largeur_hex), case_visee,
				"Le centre d'une case la retrouve"
			)
			# La case voisine de droite est à exactement une largeur d'hexagone.
			var droite := GrilleHexagonale.voisine(case_visee, 0)
			if droite.y == case_visee.y:
				_egal(
					snappedf(GrilleHexagonale.centre_en_pixels(droite, largeur_hex).x - centre.x, 0.001),
					largeur_hex,
					"Une voisine de droite est à une largeur d'hexagone"
				)
	# Une rangée impaire est décalée d'une demi-largeur vers la droite de la rangée paire précédente.
	var paire := GrilleHexagonale.centre_en_pixels(Vector2i(0, 2), largeur_hex)
	var impaire := GrilleHexagonale.centre_en_pixels(Vector2i(0, 3), largeur_hex)
	_egal(snappedf(impaire.x - paire.x, 0.001), largeur_hex * 0.5, "La rangée impaire est décalée d'une demi-case")
	_fin("Le centre en pixels : quinconce des rangées")


func test_le_polygone_entoure_le_centre() -> void:
	_debut("Le polygone d'une case")
	var largeur_hex := 48.0
	var rayon := GrilleHexagonale.rayon(largeur_hex)
	for case_visee in [Vector2i(0, 0), Vector2i(2, 1), Vector2i(3, 4)]:
		var centre := GrilleHexagonale.centre_en_pixels(case_visee, largeur_hex)
		var sommets := GrilleHexagonale.polygone(case_visee, largeur_hex)
		_egal(sommets.size(), 6, "Un hexagone a six sommets")
		for sommet in sommets:
			_verifier(
				absf(sommet.distance_to(centre) - rayon) < 0.001,
				"Chaque sommet est à une distance égale au rayon du centre"
			)
	_fin("Le polygone d'une case")


func test_la_direction_vers_une_voisine_la_nomme() -> void:
	_debut("La direction vers une cible")
	var largeur_hex := 64.0
	var depart := Vector2i(0, 0)
	var centre := GrilleHexagonale.centre_en_pixels(depart, largeur_hex)
	for direction in range(GrilleHexagonale.DIRECTIONS_AXIALES.size()):
		var voisine := GrilleHexagonale.voisine(depart, direction)
		var vers := GrilleHexagonale.centre_en_pixels(voisine, largeur_hex) - centre
		_egal(
			GrilleHexagonale.direction_vers(depart, vers, largeur_hex), direction,
			"La cible posée sur la voisine %d désigne la direction %d" % [direction, direction]
		)
	_egal(GrilleHexagonale.direction_vers(depart, Vector2.ZERO, largeur_hex), 0, "Sans cible, la direction 0")
	_fin("La direction vers une cible")


func test_la_taille_en_pixels_englobe_les_cases() -> void:
	_debut("La taille d'une grille en pixels")
	var largeur_hex := 64.0
	var rayon := GrilleHexagonale.rayon(largeur_hex)
	var largeur := 6
	var hauteur := 5
	var taille := GrilleHexagonale.taille_en_pixels(largeur, hauteur, largeur_hex)
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for rangee in hauteur:
		for colonne in largeur:
			var centre := GrilleHexagonale.centre_en_pixels(Vector2i(colonne, rangee), largeur_hex)
			min_x = minf(min_x, centre.x - largeur_hex * 0.5)
			max_x = maxf(max_x, centre.x + largeur_hex * 0.5)
			min_y = minf(min_y, centre.y - rayon)
			max_y = maxf(max_y, centre.y + rayon)
	_verifier(taille.x >= max_x - 0.001 and taille.x >= -min_x - 0.001, "La largeur couvre la case la plus à droite")
	_verifier(taille.y >= max_y - 0.001, "La hauteur couvre la pointe de la dernière rangée")
	_verifier(absf(min_y) < 0.001, "La première rangée commence au bord haut")
	_egal(GrilleHexagonale.taille_en_pixels(0, 5, largeur_hex), Vector2.ZERO, "Une grille vide n'a pas de taille")
	_fin("La taille d'une grille en pixels")
