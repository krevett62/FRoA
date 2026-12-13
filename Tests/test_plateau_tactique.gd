extends Node

## ⭐⭐⭐ LE PLATEAU TACTIQUE (chantier du 13 déc. 2026) : ce que le crawler n'avait pas — une grille de cases,
## le déplacement qui s'y compte en points de mouvement, et le chemin pour y aller.
##
## L'auteur a rapporté une démo de RPG tactique trouvée en accès libre et a demandé d'en reprendre LE
## PLATEAU, « uniquement avec nos règles actuelles » (voir Engine/tactique/plateau_tactique.gd, qui n'en
## connaît aucune). Cette suite éprouve cette grille, et rien d'autre.
##
## ⚠️ ELLE FABRIQUE SES PROPRES PLATEAUX : aucune carte, aucun monstre, aucun objet du jeu n'est lu ni
## touché. Elle reste donc valable quand l'auteur réécrit ses donjons et ses rencontres.
## ⚠️⚠️ AUCUNE VALEUR DE GameConstants N'EST RECOPIÉE : la taille d'une case et les prix se LISENT sur le
## plateau et sur les constantes, et les attentes en découlent.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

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


## Un plateau libre de tout : c'est le décor de presque tous ces tests.
func _plateau_libre(largeur: int, hauteur: int) -> PlateauTactique:
	return PlateauTactique.new(largeur, hauteur)


## Toutes les cases à `rayon` au plus d'un point, calculées ICI (le test déduit, il ne recopie pas).
func _boule_manhattan(plateau: PlateauTactique, centre: Vector2i, rayon: int) -> Array[Vector2i]:
	return plateau.cases_a_portee(centre, 0, rayon)


## ==============================================================================
## 1. LA GÉOMÉTRIE : LA CARTE, LES PRIX, LES DISTANCES
## ==============================================================================

func test_la_geometrie_de_base() -> void:
	_debut("La carte, ses bords, ses prix et ses distances")

	var plateau := _plateau_libre(6, 4)
	_egal(plateau.largeur, 6, "Le plateau a la largeur demandée")
	_egal(plateau.hauteur, 4, "Le plateau a la hauteur demandée")

	_verifier(plateau.est_dans_la_carte(Vector2i(0, 0)), "La première case existe")
	_verifier(plateau.est_dans_la_carte(Vector2i(5, 3)), "La dernière case existe")
	_verifier(not plateau.est_dans_la_carte(Vector2i(6, 3)), "Une case au-delà du bord droit n'existe pas")
	_verifier(not plateau.est_dans_la_carte(Vector2i(5, 4)), "Une case au-delà du bord bas n'existe pas")
	_verifier(not plateau.est_dans_la_carte(Vector2i(-1, 0)), "Une case négative n'existe pas")
	_verifier(not plateau.est_dans_la_carte(Vector2i(0, -1)), "…dans aucun sens")

	# ⭐ LA RÈGLE DU ZÉRO : une case que rien ne déclare se traverse normalement, et un prix écrit à zéro ne
	# dit rien non plus — on ne gagne pas de mouvement en marchant.
	_egal(plateau.cout_de(Vector2i(2, 2)), PlateauTactique.COUT_PAR_DEFAUT, "Une case muette se traverse normalement")
	plateau.couts[Vector2i(1, 1)] = 0
	_egal(plateau.cout_de(Vector2i(1, 1)), PlateauTactique.COUT_PAR_DEFAUT, "Un prix écrit à 0 ne dit rien de spécial")
	plateau.couts[Vector2i(1, 2)] = -3
	_egal(plateau.cout_de(Vector2i(1, 2)), PlateauTactique.COUT_PAR_DEFAUT, "Un prix négatif non plus")

	# La distance est celle du projet : un Manhattan sans diagonale.
	_egal(plateau.distance(Vector2i(0, 0), Vector2i(3, 2)), 5, "La distance est un Manhattan")
	_egal(plateau.distance(Vector2i(3, 2), Vector2i(0, 0)), 5, "…et elle ne dépend pas du sens")
	_egal(plateau.distance(Vector2i(2, 1), Vector2i(2, 1)), 0, "Une case est à zéro d'elle-même")

	_fin("La carte, ses bords, ses prix et ses distances")


## ==============================================================================
## 2. CE QUE LES POINTS DE MOUVEMENT PERMETTENT D'ATTEINDRE
## ==============================================================================

func test_les_points_de_mouvement_bornent_les_cases() -> void:
	_debut("Les points de mouvement bornent exactement ce qu'on atteint")

	var plateau := _plateau_libre(9, 9)
	var depart := Vector2i(4, 4)
	var pm := 3

	var atteintes := plateau.cases_accessibles(depart, pm)
	var attendues := _boule_manhattan(plateau, depart, pm)

	# Sur un plateau libre, tout est à un point par case : on atteint donc exactement la boule de Manhattan.
	_egal(atteintes.size(), attendues.size(), "On atteint exactement les cases à portée de ses points")
	for case_visee in attendues:
		_verifier(atteintes.has(case_visee), "La case %s est atteignable" % str(case_visee))

	# Et RIEN au-delà : c'est ce qui doit échouer si la limite n'était pas respectée.
	for case_visee in plateau.cases_a_portee(depart, pm + 1, plateau.largeur + plateau.hauteur):
		_verifier(not atteintes.has(case_visee), "La case %s est hors de portée" % str(case_visee))

	_egal(int(atteintes[depart]), 0, "Sa propre case ne coûte rien")
	_egal(int(atteintes[Vector2i(4, 1)]), 3, "Trois cases plus loin ont coûté trois points")

	# ⭐ SANS POINT DE MOUVEMENT, ON NE QUITTE PAS SA CASE — et ce n'est pas une erreur : c'est un tour où l'on
	# reste sur place.
	var immobile := plateau.cases_accessibles(depart, 0)
	_egal(immobile.size(), 1, "Sans point de mouvement, on ne bouge pas")
	_verifier(immobile.has(depart), "…et la seule case atteinte est la sienne")

	# Sans limite, on atteint tout ce qui est relié : sur un plateau libre, la carte entière.
	var partout := plateau.cases_accessibles(depart, PlateauTactique.SANS_LIMITE)
	_egal(partout.size(), plateau.largeur * plateau.hauteur, "Sans limite, un plateau libre se parcourt en entier")

	_fin("Les points de mouvement bornent exactement ce qu'on atteint")


## ==============================================================================
## 3. LES PRIX : UN TERRAIN DIFFICILE SE PAIE, ET LE CHEMIN L'ÉVITE
## ==============================================================================

func test_un_terrain_difficile_coute_plus_cher() -> void:
	_debut("Un terrain difficile coûte plus cher, et le chemin l'évite quand il peut")

	var plateau := _plateau_libre(5, 3)
	var boue := Vector2i(1, 1)
	var depart := Vector2i(0, 1)
	var au_dela := Vector2i(2, 1)
	plateau.couts[boue] = 3

	_egal(plateau.cout_de(boue), 3, "Un terrain difficile coûte ce qu'il annonce")

	# Traverser la boue coûte 3, puis sortir coûte 1 : il faut donc 4 points pour la dépasser d'une case.
	_verifier(not plateau.cases_accessibles(depart, 3).has(au_dela), "Trois points ne suffisent pas à traverser la boue")
	_verifier(plateau.cases_accessibles(depart, 4).has(au_dela), "Quatre points suffisent")
	_egal(int(plateau.cases_accessibles(depart, 4)[au_dela]), 4, "…et la case d'au-delà a bien coûté quatre points")

	# ⭐⭐ LE PRIX DÉCIDE DU CHEMIN, PAS LE NOMBRE DE PAS : à 3, la boue vaut le détour (4 pas), donc le chemin
	# passe à côté — c'est exactement ce qu'un simple parcours en largeur ne saurait pas faire.
	var chemin := plateau.chemin_vers(depart, au_dela, PlateauTactique.SANS_LIMITE)
	_verifier(not chemin.is_empty(), "La case d'au-delà est atteignable")
	_egal(plateau.cout_du_chemin(chemin), 4, "Le détour à quatre points est le moins cher")
	_verifier(not chemin.has(boue), "Le chemin évite la boue, trop chère")

	# Et quand la boue devient le seul passage abordable, il la traverse : le détour est alors plus cher.
	plateau.obstacles[Vector2i(0, 0)] = true
	plateau.obstacles[Vector2i(1, 0)] = true
	plateau.obstacles[Vector2i(2, 0)] = true
	plateau.obstacles[Vector2i(0, 2)] = true
	plateau.obstacles[Vector2i(1, 2)] = true
	plateau.obstacles[Vector2i(2, 2)] = true
	var force := plateau.chemin_vers(depart, au_dela, PlateauTactique.SANS_LIMITE)
	_verifier(force.has(boue), "Quand c'est le seul passage, le chemin traverse la boue")
	_egal(plateau.cout_du_chemin(force), 4, "…et le prix reste celui de la boue plus la sortie")

	_fin("Un terrain difficile coûte plus cher, et le chemin l'évite quand il peut")


## ==============================================================================
## 4. CE QUI BARRE LA ROUTE : LES MURS ET LES OCCUPANTS
## ==============================================================================

func test_un_mur_detourne_le_chemin() -> void:
	_debut("Un mur se contourne, et le détour est plus long que la ligne droite")

	var plateau := _plateau_libre(5, 5)
	# Un mur vertical sur la colonne 2, percé en bas seulement (y = 4).
	for y in range(4):
		plateau.obstacles[Vector2i(2, y)] = true
	var depart := Vector2i(0, 0)
	var arrivee := Vector2i(4, 0)

	var en_ligne_droite := plateau.distance(depart, arrivee)
	var chemin := plateau.chemin_vers(depart, arrivee)

	_verifier(not chemin.is_empty(), "On atteint l'autre côté du mur")
	_verifier(chemin.size() - 1 > en_ligne_droite, "Le détour fait plus de pas que la ligne droite")
	_egal(chemin[0], depart, "Le chemin part du départ")
	_egal(chemin[chemin.size() - 1], arrivee, "…et arrive à l'arrivée")
	_verifier(chemin.has(Vector2i(2, 4)), "Il passe par l'ouverture du mur")

	# Chaque pas va d'une case à une VOISINE, et aucune case du chemin n'est un mur : c'est ce qui doit
	# échouer si un chemin coupait les coins ou traversait un obstacle.
	for i in range(1, chemin.size()):
		_egal(plateau.distance(chemin[i - 1], chemin[i]), 1, "Deux cases qui se suivent sont voisines")
		_verifier(not plateau.est_obstacle(chemin[i]), "Le chemin ne traverse aucun mur")

	_fin("Un mur se contourne, et le détour est plus long que la ligne droite")


func test_une_case_occupee_se_contourne() -> void:
	_debut("Une case occupée ne se foule pas — mais celui qui l'occupe peut partir")

	# Un couloir d'une seule case de haut : impossible de contourner, tout se joue sur la case du milieu.
	var plateau := _plateau_libre(5, 1)
	var moi := "celui-qui-bouge"
	var autre := "celui-qui-gêne"
	var depart := Vector2i(0, 0)
	var milieu := Vector2i(2, 0)
	plateau.poser(moi, depart)
	plateau.poser(autre, milieu)

	# ⚠️⚠️ CELUI QUI SE DÉPLACE OCCUPE SA PROPRE CASE : s'il se comptait comme un obstacle, personne ne
	# bougerait jamais. C'est la vérification qui doit échouer si on l'oublie.
	var atteintes := plateau.cases_accessibles(depart, 4)
	_verifier(atteintes.has(depart), "Celui qui occupe sa case part quand même de là")
	_verifier(not atteintes.has(milieu), "On ne se pose pas sur une case occupée")
	_verifier(not atteintes.has(Vector2i(3, 0)), "…et elle barre la route : rien au-delà dans ce couloir")
	_egal(plateau.unite_sur(milieu), autre, "La case rend celui qui s'y tient")
	_verifier(plateau.chemin_vers(depart, Vector2i(3, 0), 4).is_empty(), "Aucun chemin ne traverse un occupant")

	# La case libérée, le même chemin existe : c'est donc bien l'occupant qui barrait.
	plateau.retirer(milieu)
	_verifier(not plateau.chemin_vers(depart, Vector2i(3, 0), 4).is_empty(), "La case rendue, le chemin passe")

	# ⭐ Et un appelant qui déclare lui-même une case prise la barre sans qu'elle soit occupée (un piège, une
	# flaque, une règle à venir) : le plateau ne se demande jamais pourquoi.
	var declarees: Array[Vector2i] = [Vector2i(1, 0)]
	var barrees := plateau.cases_accessibles(depart, 4, declarees)
	_verifier(not barrees.has(Vector2i(1, 0)), "Une case déclarée prise est barre")
	_verifier(not barrees.has(Vector2i(2, 0)), "…et elle barre la suite du couloir")
	_verifier(barrees.has(depart), "…mais pas la case de départ, toujours exemptée")

	_fin("Une case occupée ne se foule pas — mais celui qui l'occupe peut partir")


## ==============================================================================
## 5. LE CHEMIN EST LE PLUS COURT
## ==============================================================================

func test_le_chemin_est_le_plus_court() -> void:
	_debut("Le chemin est le plus court, et jamais un pas de trop")

	# Sur un plateau libre, le plus court est la ligne droite : autant de pas que la distance.
	var libre := _plateau_libre(6, 6)
	var depart := Vector2i(0, 0)
	var arrivee := Vector2i(5, 5)
	var direct := libre.chemin_vers(depart, arrivee)
	_egal(direct.size() - 1, libre.distance(depart, arrivee), "Sur un plateau libre, le chemin fait la distance")
	_egal(libre.cout_du_chemin(direct), libre.distance(depart, arrivee), "…et coûte autant de points")

	# Avec un mur, le chemin se détourne — et il coûte EXACTEMENT ce que le calcul d'accessibilité annonce
	# pour l'arrivée : un chemin qui ferait un pas de trop se verrait ici.
	#
	# ⚠️ L'ARRIVÉE EST CHOISIE POUR QUE LE DÉTOUR SOIT VRAIMENT PLUS LONG : une arrivée dans le coin du trou
	# s'atteindrait en ligne droite par l'ouverture, et le détour ne mesurerait alors rien de plus (c'est ce
	# que ce test a montré du premier coup — la première version de ce cas passait à côté).
	var tortueux := _plateau_libre(6, 6)
	for y in range(5):
		tortueux.obstacles[Vector2i(3, y)] = true
	var derriere_le_mur := Vector2i(5, 0)
	var atteintes := tortueux.cases_accessibles(depart, PlateauTactique.SANS_LIMITE)
	var chemin := tortueux.chemin_vers(depart, derriere_le_mur)
	_verifier(not chemin.is_empty(), "Le mur se contourne")
	_egal(tortueux.cout_du_chemin(chemin), int(atteintes[derriere_le_mur]), "Le chemin coûte exactement le prix annoncé")
	_egal(chemin.size(), int(atteintes[derriere_le_mur]) + 1, "À un point la case, le nombre de pas est le prix")
	_verifier(chemin.size() - 1 > tortueux.distance(depart, derriere_le_mur), "…et le détour est bien plus long")

	# Un départ sans issue, une arrivée hors carte : rien, jamais une erreur.
	_verifier(tortueux.chemin_vers(depart, Vector2i(9, 9)).is_empty(), "Une arrivée hors carte n'a pas de chemin")
	_verifier(tortueux.chemin_vers(Vector2i(9, 9), arrivee).is_empty(), "Un départ hors carte non plus")

	var enferme := _plateau_libre(3, 3)
	enferme.obstacles[Vector2i(1, 0)] = true
	enferme.obstacles[Vector2i(0, 1)] = true
	_verifier(enferme.chemin_vers(Vector2i(0, 0), Vector2i(2, 2), PlateauTactique.SANS_LIMITE).is_empty(),
		"Une case murée de partout n'a pas de chemin non plus")

	_fin("Le chemin est le plus court, et jamais un pas de trop")


## ==============================================================================
## 6. LES CASES À PORTÉE (POUR LES ATTAQUES)
## ==============================================================================

func test_les_cases_a_portee() -> void:
	_debut("Les cases à portée d'une attaque, en couronnes")

	var plateau := _plateau_libre(7, 7)
	var centre := Vector2i(3, 3)

	var voisines := plateau.cases_a_portee(centre, 1, 1)
	_egal(voisines.size(), 4, "À portée 1, les quatre voisines")
	_verifier(not voisines.has(centre), "…et pas soi-même quand la portée commence à 1")
	for case_visee in voisines:
		_egal(plateau.distance(centre, case_visee), 1, "Chaque case de la couronne est à 1")

	var couronne := plateau.cases_a_portee(centre, 2, 3)
	for case_visee in couronne:
		var ecart := plateau.distance(centre, case_visee)
		_verifier(ecart >= 2 and ecart <= 3, "La couronne ne contient que la bonne épaisseur")
	_verifier(couronne.has(Vector2i(3, 0)), "Une case à 3 est de la couronne")
	_verifier(couronne.has(Vector2i(0, 3)), "…de même dans l'autre sens")
	_verifier(not couronne.has(centre), "Le centre n'y est pas")

	# ⭐ UNE PORTÉE QUI COMMENCE À ZÉRO COMPREND SA PROPRE CASE : c'est ainsi qu'un pouvoir qui se prend
	# soi-même trouve sa cible. C'est la règle du zéro du projet, appliquée à une portée.
	_egal(plateau.cases_a_portee(centre, 0, 0), [centre] as Array[Vector2i], "À portée 0, il n'y a que soi-même")

	# ⚠️ LES BORDS COUPENT LA COURONNE : le plateau ne rend jamais une case qui n'existe pas.
	var coin := plateau.cases_a_portee(Vector2i(0, 0), 0, 2)
	_egal(coin.size(), 6, "Dans un coin, la couronne est coupée par les bords")
	for case_visee in coin:
		_verifier(plateau.est_dans_la_carte(case_visee), "Toute case rendue existe sur le plateau")

	_verifier(plateau.cases_a_portee(centre, 0, -1).is_empty(), "Une portée maximale négative ne rend rien")

	_fin("Les cases à portée d'une attaque, en couronnes")


## ==============================================================================
## 7. CASES ET PIXELS
## ==============================================================================

func test_les_cases_et_les_pixels() -> void:
	_debut("Des cases aux pixels, par l'échelle du projet")

	var plateau := _plateau_libre(4, 4)
	var case_visee := Vector2i(2, 1)
	var centre := plateau.centre_en_pixels(case_visee)

	# ⭐ L'ÉCHELLE SE LIT DANS LES CONSTANTES, elle ne se recopie pas ici : le jour où l'auteur change la
	# taille d'une case, ce test suit tout seul.
	_egal(centre, (Vector2(2, 1) + Vector2(0.5, 0.5)) * GameConstants.PIXELS_PAR_CASE,
		"Le centre d'une case se place au milieu de la case")
	_egal(plateau.case_de_pixels(centre), case_visee, "Un point au centre de la case rend cette case")
	_egal(plateau.case_de_pixels(Vector2(0.0, 0.0)), Vector2i(0, 0), "Le coin haut-gauche appartient à la première case")
	_egal(
		plateau.centre_en_pixels(Vector2i(3, 1)) - centre,
		Vector2(GameConstants.PIXELS_PAR_CASE, 0.0),
		"Deux cases voisines sont séparées d'une case, en pixels"
	)

	# Le tour complet : les pixels d'une case redonnent la même case, pour toutes celles du plateau.
	for y in range(plateau.hauteur):
		for x in range(plateau.largeur):
			var une_case := Vector2i(x, y)
			_egal(plateau.case_de_pixels(plateau.centre_en_pixels(une_case)), une_case,
				"Le centre de %s redonne %s" % [str(une_case), str(une_case)])

	_fin("Des cases aux pixels, par l'échelle du projet")
