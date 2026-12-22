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

	# ⭐⭐⭐ LA DISTANCE DU PROJET A CHANGÉ LE 15 DÉC. 2026, PAR SA DÉCISION : « compter les cases en diagonale comme
	# 1.5 case en déplacement/range, arrondi à l'inférieur ». Elle n'est donc PLUS un Manhattan — elle l'était,
	# sans diagonale, et avancer en coin y coûtait DEUX pas. (3,2) vaut maintenant 4, et non 5.
	# ⚠️⚠️ CETTE ASSERTION A ÉTÉ VUE ROUGE AVANT D'ÊTRE MISE À JOUR (« attendu : 5, obtenu : 4 »), et c'est ce qui
	# prouve qu'elle affirmait bien l'ancienne règle : c'est lui qui a tranché, pas moi qui ai glissé une correction.
	_egal(plateau.distance(Vector2i(0, 0), Vector2i(3, 2)), 4, "Une diagonale vaut 1,5 : (3,2) est à 4")
	_egal(plateau.distance(Vector2i(3, 2), Vector2i(0, 0)), 4, "…et elle ne dépend pas du sens")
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
	# ⭐⭐⭐ LES CHIFFRES NE SONT PLUS ÉCRITS ICI, ILS SE MESURENT (15 déc. 2026) : depuis que la marche avance en
	# diagonale, le détour autour de la boue coûte MOINS cher qu'avant (3 points au lieu de 4), donc les
	# assertions chiffrées qui vivaient ici sont devenues fausses SANS que la règle ait changé quoi que ce
	# soit. Ce qui compte, lui, n'a pas bougé d'un pouce : LE PRIX DÉCIDE DU CHEMIN. On lit donc les prix sur le
	# plateau et on les COMPARE — l'essai reste juste si l'auteur retouche son terrain difficile.
	# ⚠️ MON PREMIER JET DE CET ESSAI ÉTAIT FAUX, ET SA RÈGLE M'A REPRIS (15 déc. 2026) : j'y affirmais qu'un
	# budget d'une seule case de boue ne mène pas au-delà, en oubliant que le DÉTOUR EN DIAGONALE coûte moins cher
	# que la boue — donc la case est bel et bien atteignable avec ce budget, par le côté. C'est le MÉCANISME, et
	# lui seul, qui compte ici : le prix décide du chemin, et la ligne juste en dessous le compare en lisant les
	# prix sur le plateau. Une assertion en moins vaut mieux qu'une assertion maquillée.

	# ⭐⭐ LE PRIX DÉCIDE DU CHEMIN, PAS LE NOMBRE DE PAS : à 3, la boue vaut le détour (4 pas), donc le chemin
	# passe à côté — c'est exactement ce qu'un simple parcours en largeur ne saurait pas faire.
	var chemin := plateau.chemin_vers(depart, au_dela, PlateauTactique.SANS_LIMITE)
	_verifier(not chemin.is_empty(), "La case d'au-delà est atteignable")
	_verifier(plateau.cout_du_chemin(chemin) < plateau.cout_de(boue) + plateau.cout_de(au_dela),
		"Le détour coûte moins cher que la traversée de la boue")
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
	_debut("Une case tenue par l'ENNEMI se contourne — mais celui qui l'occupe peut partir")

	# Un couloir d'une seule case de haut : impossible de contourner, tout se joue sur la case du milieu.
	var plateau := _plateau_libre(5, 1)
	var moi := "celui-qui-bouge"
	var ennemi := "celui-qui-gêne"
	var depart := Vector2i(0, 0)
	var milieu := Vector2i(2, 0)
	# ⭐ DEUX CAMPS : le meneur est du camp 0 (les héros), l'autre du camp 1 (les ennemis).
	plateau.poser(moi, depart, 0)
	plateau.poser(ennemi, milieu, 1)

	# ⚠️⚠️ CELUI QUI SE DÉPLACE OCCUPE SA PROPRE CASE : s'il se comptait comme un obstacle, personne ne
	# bougerait jamais. C'est la vérification qui doit échouer si on l'oublie.
	var atteintes := plateau.cases_accessibles(depart, 4, [] as Array[Vector2i], moi)
	_verifier(atteintes.has(depart), "Celui qui occupe sa case part quand même de là")
	_verifier(not atteintes.has(milieu), "On ne se pose pas sur une case ennemie")
	_verifier(not atteintes.has(Vector2i(3, 0)), "…et elle barre la route : rien au-delà dans ce couloir")
	_egal(plateau.unite_sur(milieu), ennemi, "La case rend celui qui s'y tient")
	_verifier(plateau.chemin_vers(depart, Vector2i(3, 0), 4, [] as Array[Vector2i], moi).is_empty(),
		"Aucun chemin ne traverse un ennemi")

	# La case libérée, le même chemin existe : c'est donc bien l'occupant qui barrait.
	plateau.retirer(ennemi)
	_verifier(not plateau.chemin_vers(depart, Vector2i(3, 0), 4, [] as Array[Vector2i], moi).is_empty(),
		"La case rendue, le chemin passe")

	# ⭐ Et un appelant qui déclare lui-même une case prise la barre sans qu'elle soit occupée (un piège, une
	# flaque, une règle à venir) : le plateau ne se demande jamais pourquoi.
	var declarees: Array[Vector2i] = [Vector2i(1, 0)]
	var barrees := plateau.cases_accessibles(depart, 4, declarees, moi)
	_verifier(not barrees.has(Vector2i(1, 0)), "Une case déclarée prise est barrée")
	_verifier(not barrees.has(Vector2i(2, 0)), "…et elle barre la suite du couloir")
	_verifier(barrees.has(depart), "…mais pas la case de départ, toujours exemptée")

	_fin("Une case tenue par l'ENNEMI se contourne — mais celui qui l'occupe peut partir")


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
	# ⭐⭐⭐ LE NOMBRE DE PAS N'EST PLUS LA DISTANCE (15 déc. 2026) : depuis que la marche avance en diagonale, un
	# pas peut valoir 1,5 point, donc un chemin de 5 pas couvre 7 de distance — et c'est la ligne SUIVANTE qui le
	# vérifie, elle, en comparant le PRIX du chemin à la distance. Celle-ci confondait les pas et le prix, ce que
	# faisait le Manhattan et que sa règle défait. ⚠️ Vue ROUGE avant d'être réécrite (« attendu : 7, obtenu : 5 »),
	# et c'est le SENS qui a changé, pas un chiffre : elle affirme maintenant qu'un chemin ne peut pas faire plus
	# de pas que la distance, ce qui reste vrai à huit directions comme à quatre.
	_verifier(direct.size() - 1 <= libre.distance(depart, arrivee), "Un chemin ne fait jamais plus de pas que la distance")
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
	# ⚠️⚠️ L'ASSERTION QUI VIVAIT ICI EST MORTE AVEC LE MANHATTAN (15 déc. 2026) : elle affirmait que le nombre de
	# pas vaut le prix (« à un point la case »), ce qui n'était vrai que tant qu'aucun pas ne valait 1,5. Un pas
	# en diagonale peut désormais valoir deux pas en ligne droite, donc ce chemin fait MOINS de pas que son prix
	# — 11 pour 13, vu au reçu. Elle est RETIRÉE plutôt que maquillée, parce que ce qu'elle voulait dire est déjà
	# vérifié deux fois juste au-dessus : « Le chemin coûte exactement le prix annoncé » (le prix) et « le détour
	# est bien plus long » (la ligne droite).
	_verifier(chemin.size() - 1 > tortueux.distance(depart, derriere_le_mur), "…et le détour est bien plus long")

	# Un départ sans issue, une arrivée hors carte : rien, jamais une erreur.
	_verifier(tortueux.chemin_vers(depart, Vector2i(9, 9)).is_empty(), "Une arrivée hors carte n'a pas de chemin")
	_verifier(tortueux.chemin_vers(Vector2i(9, 9), arrivee).is_empty(), "Un départ hors carte non plus")

	# ⚠️⚠️ « MURÉE DE PARTOUT » VEUT DIRE LES HUIT VOISINES, ET PLUS SEULEMENT QUATRE (15 déc. 2026) : cet essai
	# ne bouchait que les deux cases droites d'un coin, ce qui suffisait à l'enfermer tant que la marche ne
	# connaissait que quatre pas — la diagonale lui a ouvert une porte, et l'essai a rougi. On mure donc les HUIT
	# voisines, et la case enfermée n'est plus un coin : un coin n'a pas huit voisines.
	# ⭐ ET LA TABLE EST LUE (PlateauTactique.DIRECTIONS), pas recopiée : le jour où une neuvième direction
	# existerait, cet essai la murait tout seul.
	var enferme := _plateau_libre(5, 5)
	var dedans := Vector2i(2, 2)
	for direction in PlateauTactique.DIRECTIONS:
		enferme.obstacles[dedans + direction] = true
	_verifier(enferme.chemin_vers(Vector2i(2, 4), dedans, PlateauTactique.SANS_LIMITE).is_empty(),
		"Une case dont les huit voisines sont murées n'a pas de chemin non plus")
	# …et la preuve que cette liste est bien celle qui enferme : une seule ouverture rouvre le chemin.
	# ⚠️ ON EFFACE L'OBSTACLE, ON NE LE MET PAS À FAUX (15 déc. 2026, vu au premier essai) : la table des
	# obstacles est un dictionnaire de PRÉSENCE — une case écrite à false reste une clé, et selon la façon dont le
	# plateau la relit, elle peut continuer de barrer la route. C'est erase qui rouvre.
	enferme.obstacles.erase(dedans + Vector2i.RIGHT)
	_verifier(not enferme.chemin_vers(Vector2i(2, 4), dedans, PlateauTactique.SANS_LIMITE).is_empty(),
		"…et une seule ouverture suffit à y arriver")

	_fin("Le chemin est le plus court, et jamais un pas de trop")


## ==============================================================================
## 6. LES CASES À PORTÉE (POUR LES ATTAQUES)
## ==============================================================================

func test_les_cases_a_portee() -> void:
	_debut("Les cases à portée d'une attaque, en couronnes")

	var plateau := _plateau_libre(7, 7)
	var centre := Vector2i(3, 3)

	var voisines := plateau.cases_a_portee(centre, 1, 1)
	# ⭐⭐⭐ HUIT VOISINES, ET NON QUATRE, DEPUIS SA RÈGLE DU 15 DÉC. 2026 : une diagonale vaut 1,5 arrondie vers le
	# bas, donc une case EN COIN est à 1 — elle entre donc dans la portée 1. L'ancienne assertion disait « les
	# quatre voisines » parce que le Manhattan comptait chaque diagonale DEUX pas, et l'écartait de la couronne.
	# ⚠️ Elle a été vue ROUGE avant d'être corrigée (« attendu : 4, obtenu : 8 ») : c'est sa décision qui change la
	# couronne, et non un goût de ma part.
	_egal(voisines.size(), 8, "À portée 1, les huit voisines — les diagonales y entrent, à 1")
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
	# ⚠️ HUIT ET NON SIX, pour la même raison, et le détail vaut d'être écrit : depuis un coin, (2,1) et (1,2) sont
	# à 2 + 0 = 2 sous la nouvelle règle, donc DANS la couronne ; le Manhattan les comptait 3 et les laissait
	# dehors. Le bord, lui, continue de couper ce qui n'existe pas.
	_egal(coin.size(), 8, "Dans un coin, la couronne est coupée par les bords")
	for case_visee in coin:
		_verifier(plateau.est_dans_la_carte(case_visee), "Toute case rendue existe sur le plateau")

	_verifier(plateau.cases_a_portee(centre, 0, -1).is_empty(), "Une portée maximale négative ne rend rien")

	_fin("Les cases à portée d'une attaque, en couronnes")


## ==============================================================================
## 7. ON NE COUPE PAS LES COINS (16 déc. 2026, décision de l'auteur : « non on ne se glisse pas entre deux
## obstacles en diagonale »)
## ==============================================================================

## ⭐⭐⭐ UN PAS EN DIAGONALE PASSE ENTRE DEUX CASES, ET SON ANGLE DOIT ÊTRE LIBRE : la règle que l'auteur a tranchée
## le 16 déc. 2026, vérifiée DES DEUX CÔTÉS — l'angle deux fois bouché REFUSE le passage, et l'angle à moitié ouvert
## le LAISSE passer, puisque « entre DEUX obstacles » veut dire les deux.
##
## ⚠️ C'EST LA SECONDE MOITIÉ QUI REND L'ESSAI UTILE : si la règle refusait dès qu'UN côté est barré, la deuxième
## vérification rougirait. Les deux faces disent donc bien ce qu'elles prétendent.
func test_un_angle_deux_fois_barre_ferme_le_passage_diagonal() -> void:
	_debut("Un pas en diagonale ne se glisse pas entre deux obstacles")

	var angle := _plateau_libre(3, 3)
	angle.obstacles[Vector2i(1, 0)] = true
	angle.obstacles[Vector2i(0, 1)] = true
	_verifier(
		angle.chemin_vers(Vector2i(0, 0), Vector2i(1, 1), PlateauTactique.SANS_LIMITE).is_empty(),
		"Entre DEUX obstacles, la diagonale est fermée"
	)
	# ⚠️ ET ELLE EST FERMÉE POUR LA BONNE RAISON : dans ce coin, aucun contournement n'existe — (1,0) et (0,1) sont
	# les SEULES voies, et les deux sont barrées. Un essai qui l'aurait cru vide à cause d'un chemin mal remonté
	# aurait passé pour de mauvaises raisons, ce qui est arrivé à ma première écriture.
	_egal(
		angle.chemin_vers(Vector2i(0, 0), Vector2i(1, 1), PlateauTactique.SANS_LIMITE).size(), 0,
		"…et il n'y a aucun chemin, pas même un détour"
	)

	# ⚠️ Deux plateaux distincts plutôt qu'un obstacle effacé : on ne teste pas la façon dont un dictionnaire
	# s'oublie, et la table des obstacles est une table de PRÉSENCE (leçon de la même journée).
	var demi_ouvert := _plateau_libre(3, 3)
	demi_ouvert.obstacles[Vector2i(1, 0)] = true
	var le_pas := demi_ouvert.chemin_vers(Vector2i(0, 0), Vector2i(1, 1), PlateauTactique.SANS_LIMITE)
	_verifier(
		not le_pas.is_empty(),
		"…mais un SEUL obstacle ne ferme pas l'angle : c'est sa décision, prise au pied de la lettre"
	)
	_egal(le_pas.size(), 2, "…et le chemin fait ce pas-là, en un seul mouvement")

	# ⭐⭐⭐ LA ZONE BLEUE ET LE TRAJET DESSINÉ DOIVENT DIRE LA MÊME CHOSE (16 déc. 2026) : la règle de l'angle vit
	# dans UNE fonction, appelée par les DEUX — `_explorer` quand il avance, `_position_precedente` quand il remonte
	# le chemin. Sans cette vérification, on pourrait la poser d'un seul côté : la case disparaîtrait de la zone
	# bleue et le trajet la traverserait quand même (ou l'inverse), et ça ne se verrait qu'à l'écran.
	# ⚠️ L'angle deux fois bouché doit donc manquer des DEUX côtés, et l'angle à moitié ouvert être là des DEUX.
	_verifier(
		not angle.cases_accessibles(Vector2i(0, 0), 9).has(Vector2i(1, 1)),
		"La case derrière l'angle bouché n'est PAS dans la zone bleue non plus"
	)
	_verifier(
		demi_ouvert.cases_accessibles(Vector2i(0, 0), 9).has(Vector2i(1, 1)),
		"…et celle derrière l'angle à moitié ouvert y est, comme le chemin la franchit"
	)

	_fin("Un pas en diagonale ne se glisse pas entre deux obstacles")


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

	# Et un corps de 2×2 se pose au MILIEU de son rectangle — c'est ce que fait une image qui couvre
	# quatre cases, exactement comme celle d'une créature d'une case se pose au milieu de la sienne.
	_egal(
		plateau.centre_du_corps_en_pixels(Vector2i(1, 1), Vector2i(2, 2)),
		Vector2(2.0, 2.0) * GameConstants.PIXELS_PAR_CASE,
		"Un corps de 2×2 se pose au milieu de ses quatre cases"
	)
	_egal(
		plateau.centre_du_corps_en_pixels(Vector2i(2, 1)),
		plateau.centre_en_pixels(Vector2i(2, 1)),
		"Une créature d'une case se pose au centre de la sienne"
	)

	_fin("Des cases aux pixels, par l'échelle du projet")


## ==============================================================================
## 8. LES CAMPS : ON TRAVERSE UN ALLIÉ, PAS UN ENNEMI
## ==============================================================================

func test_on_traverse_un_allie_sans_s_y_arreter() -> void:
	_debut("On se glisse sur la case d'un allié, mais on ne s'y arrête pas")

	# Un couloir d'une case de haut : la seule façon d'avancer est de passer sur l'autre.
	var plateau := _plateau_libre(5, 1)
	var moi := "le-meneur"
	var allie := "son-voisin"
	var depart := Vector2i(0, 0)
	var place_de_l_allie := Vector2i(2, 0)
	plateau.poser(moi, depart, 0)
	plateau.poser(allie, place_de_l_allie, 0)

	var atteintes := plateau.cases_accessibles(depart, 4, [] as Array[Vector2i], moi)
	_verifier(atteintes.has(Vector2i(3, 0)), "On atteint la case DERRIÈRE un allié : on l'a donc traversé")
	_verifier(atteintes.has(Vector2i(4, 0)), "…et même le bout du couloir")
	_verifier(not atteintes.has(place_de_l_allie), "Mais on ne s'arrête pas sur sa case")
	_verifier(
		plateau.chemin_vers(depart, place_de_l_allie, 4, [] as Array[Vector2i], moi).is_empty(),
		"Le chemin vers la case d'un allié n'existe pas : on n'y finit pas son tour"
	)

	# ⭐ Le chemin PLUS LOIN passe par sa case : c'est la même règle, vue de l'autre bout.
	var chemin := plateau.chemin_vers(depart, Vector2i(3, 0), 4, [] as Array[Vector2i], moi)
	_verifier(chemin.has(place_de_l_allie), "Mais le chemin qui va plus loin le traverse bel et bien")

	# ⚠️ SANS CAMP DÉCLARÉ, PERSONNE NE TRAVERSE PERSONNE : c'est la règle du silence du projet, et c'est ce
	# qui doit échouer si la traversée des alliés devenait inconditionnelle.
	var sans_camp := plateau.cases_accessibles(depart, 4, [] as Array[Vector2i], null)
	_verifier(not sans_camp.has(Vector2i(3, 0)), "Un meneur sans camp ne traverse personne")

	# Et un ENNEMI au milieu du même couloir barre la route : camp contre camp.
	var ennemi := "l-adversaire"
	plateau.retirer(allie)
	plateau.poser(ennemi, place_de_l_allie, 1)
	var contre_un_ennemi := plateau.cases_accessibles(depart, 4, [] as Array[Vector2i], moi)
	_verifier(not contre_un_ennemi.has(Vector2i(3, 0)), "Un ennemi, lui, barre la route")

	_fin("On se glisse sur la case d'un allié, mais on ne s'y arrête pas")


## ==============================================================================
## 8 bis. UN CORPS GISANT NE FERME PLUS LE PASSAGE
## ==============================================================================

## ⭐⭐⭐⭐ DEMANDE DE L'AUTEUR (22 déc. 2026) : « peux tu vérifier qu'un ennemi grisé ne bloque pas le passage d'une autre
## unité dans les modes tactique et strategique ? Sinon on devra trouver une solution (cela pourrait bloquer un passage
## étroit), faire disparaître un ennemi mort n'est pas trop gênant, mais un allié mort qui disparaît pour "faire de la
## place", on ne pourrait plus le ressuciter en combat… »
##
## ⚠️⚠️ L'ESSAI EST UN COULOIR D'UNE SEULE CASE, PARCE QUE C'EST LE CAS QU'IL DÉCRIT : une grille 5×3 dont la ligne du
## milieu est murée sauf en (2,1) — tout passage d'un côté à l'autre emprunte donc cette case. C'est exactement ce que la
## règle 1 (« on traverse un allié, pas un ennemi ») FERMAIT, et c'est mesuré : un corps ennemi y laissait 5 cases
## atteignables au lieu de 10, et `chemin_vers` rendait un chemin VIDE.
##
## ⭐⭐ LA RÈGLE ÉPROUVÉE ICI : ON FRANCHIT UN GISANT, ON NE S'Y ARRÊTE PAS — quel que soit son camp. ⚠️ Et RIEN NE
## DISPARAÎT : le corps reste posé, avec son camp, donc visable — c'est la contrainte que l'auteur a mise en une phrase,
## et elle est aussi importante que la règle elle-même.
func test_un_gisant_ne_ferme_plus_le_passage() -> void:
	_debut("Un mort ne ferme plus un couloir, et rien ne quitte le plateau")

	var plateau := PlateauTactique.new(5, 3)
	for x in [0, 1, 3, 4]:
		plateau.obstacles[Vector2i(x, 1)] = true
	var moi := "le-meneur"
	var corps := "le-corps"
	var depart := Vector2i(2, 0)
	var couloir := Vector2i(2, 1)
	var derriere := Vector2i(2, 2)
	plateau.poser(moi, depart, 0)
	plateau.poser(corps, couloir, 1)

	# ⚠️ LE TÉMOIN D'ABORD, ET IL EST INDISPENSABLE : debout, un ennemi ferme bel et bien le couloir. Sans ce constat,
	# l'essai ne dirait pas que quelque chose a changé.
	_verifier(
		plateau.chemin_vers(depart, derriere, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], moi).is_empty(),
		"Debout, l'ennemi ferme le couloir (le témoin de ce qui change)"
	)
	_verifier(not plateau.est_gisant(corps), "Un corps fraîchement posé n'est pas gisant : le silence vaut « debout »")

	# ⭐ IL TOMBE.
	plateau.laisser_le_corps(corps)
	_verifier(plateau.est_gisant(corps), "Une fois couché, le corps est gisant")
	_verifier(plateau.est_gisant_sur(couloir), "…et le plateau sait que c'est SA case qui le porte")

	# ⚠️⚠️ RIEN N'A DISPARU — la contrainte de l'auteur, et elle se vérifie en quatre lectures.
	_verifier(plateau.est_posee(corps), "⚠️ Le corps n'a pas quitté le plateau")
	_verifier(plateau.est_occupee(couloir), "⚠️ Sa case reste occupée")
	_verifier(plateau.unite_sur(couloir) == corps, "…et c'est bien LUI qu'on trouve dessus, donc il reste visable")
	_egal(plateau.camp_sur(couloir), 1, "…avec son camp, donc une résurrection sait à qui elle a affaire")
	_verifier(not plateau.est_libre_pour(couloir, Vector2i.ONE, moi), "⚠️ Mais on ne s'ARRÊTE pas sur un mort")

	# ⭐ LE COULOIR SE ROUVRE, POUR LE CAMP D'EN FACE : c'est la demande, mot pour mot.
	var atteintes := plateau.cases_accessibles(depart, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], moi)
	_verifier(atteintes.has(derriere), "L'autre côté du couloir est de nouveau atteignable")
	_verifier(not atteintes.has(couloir), "…et la case du mort n'est jamais une arrivée possible")
	var chemin := plateau.chemin_vers(depart, derriere, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], moi)
	_verifier(chemin.has(couloir), "Le chemin passe PAR la case du mort, sans s'y arrêter")

	# ⭐⭐⭐ ET ELLE SE REFERME QUAND IL SE RELÈVE : un vivant tient sa case, quel que soit son camp.
	plateau.reprendre_le_corps(corps)
	_verifier(not plateau.est_gisant(corps), "Relevé, il n'est plus gisant")
	_verifier(
		plateau.chemin_vers(depart, derriere, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], moi).is_empty(),
		"…et sa case referme le couloir : un ENNEMI vivant se contourne"
	)

	# ⚠️ ET LE GISANT ALLIÉ SE FRANCHIT AUSSI : la règle vaut pour les deux camps, même si celle de l'allié existait déjà.
	plateau.retirer(corps)
	plateau.poser(corps, couloir, 0)
	plateau.laisser_le_corps(corps)
	_verifier(
		plateau.cases_accessibles(depart, PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], moi).has(derriere),
		"Un gisant de son propre camp se franchit aussi"
	)

	_fin("Un mort ne ferme plus un couloir, et rien ne quitte le plateau")


## ⭐⭐⭐ UN GRAND CORPS PASSE SUR UN CADAVRE, LUI AUSSI (22 déc. 2026, même demande).
##
## ⚠️ LA RÈGLE 2 DE CE PLATEAU (« un corps de plusieurs cases ne se superpose à rien ») PARLE DES VIVANTS QUI TIENNENT
## LEUR CASE : elle ne dit rien d'un mort, qui ne tient plus rien. Accorder aux créatures d'une case ce qu'on refuse aux
## grandes serait une incohérence gratuite — et c'est justement dans un passage étroit qu'un 2×2 a le plus besoin de
## passer.
##
## ⚠️ LA GÉOMÉTRIE EST CHOISIE POUR QUE LE PASSAGE SOIT OBLIGÉ : la grille 4×5 est murée en (0,2) et (3,2), donc le
## 2×2 de la colonne 1 ne peut descendre QUE par une empreinte qui recouvre (1,2) — la case du mort.
func test_un_grand_corps_traverse_un_gisant() -> void:
	_debut("Un corps de 2×2 traverse lui aussi un gisant")

	var plateau := PlateauTactique.new(4, 5)
	plateau.obstacles[Vector2i(0, 2)] = true
	plateau.obstacles[Vector2i(3, 2)] = true
	var gros := "la-grande"
	var corps := "le-corps"
	plateau.poser(gros, Vector2i(1, 0), 0, Vector2i(2, 2))
	plateau.poser(corps, Vector2i(1, 2), 1)

	_verifier(
		plateau.chemin_vers(Vector2i(1, 0), Vector2i(1, 3), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], gros).is_empty(),
		"Debout, l'ennemi barre la descente au 2×2 (le témoin)"
	)

	plateau.laisser_le_corps(corps)
	var chemin := plateau.chemin_vers(Vector2i(1, 0), Vector2i(1, 3), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], gros)
	_verifier(not chemin.is_empty(), "Couché, il laisse passer le grand corps")
	_verifier(chemin.has(Vector2i(1, 2)), "…et le chemin recouvre bien la case du mort au passage")
	_verifier(
		not plateau.est_libre_pour(Vector2i(1, 2), Vector2i(2, 2), gros),
		"⚠️ Mais un grand corps ne s'arrête pas sur lui non plus"
	)

	_fin("Un corps de 2×2 traverse lui aussi un gisant")


## ==============================================================================
## 9. LES CORPS DE PLUSIEURS CASES (LES GABARITS)
## ==============================================================================

func test_la_place_des_gabarits() -> void:
	_debut("La place d'une créature sur la grille, selon son gabarit")

	# ⭐ LES DEUX NOMBRES QUE L'AUTEUR A CHIFFRÉS (13 déc. 2026) : « 2×2 pour les Grandes, 3×3 pour les Énormes ».
	_egal(GameConstants.cases_du_gabarit(GameConstants.Gabarit.GRANDE), Vector2i(2, 2), "Une GRANDE occupe 2×2")
	_egal(GameConstants.cases_du_gabarit(GameConstants.Gabarit.ENORME), Vector2i(3, 3), "Une ÉNORME occupe 3×3")

	# Une créature de taille humaine — et tout ce qui est plus petit — tient sur UNE case : c'est le cas de
	# tous les combats d'aujourd'hui, et il ne doit pas changer.
	_egal(GameConstants.cases_du_gabarit(GameConstants.Gabarit.MOYENNE), Vector2i.ONE, "Une MOYENNE tient sur une case")
	_egal(GameConstants.cases_du_gabarit(GameConstants.Gabarit.PETITE), Vector2i.ONE, "Une PETITE aussi")
	_egal(GameConstants.cases_du_gabarit(GameConstants.Gabarit.TRES_PETITE), Vector2i.ONE, "Une TRÈS PETITE aussi")

	# ⚠️ ET LA TABLE NE SE CONTREDIT PAS : chaque gabarit occupe au moins autant de place que celui du dessous,
	# jamais moins. C'est la vérification qui doit échouer si deux lignes de la table s'inversent.
	var ordre: Array[int] = [
		GameConstants.Gabarit.TRES_PETITE,
		GameConstants.Gabarit.PETITE,
		GameConstants.Gabarit.MOYENNE,
		GameConstants.Gabarit.GRANDE,
		GameConstants.Gabarit.ENORME,
		GameConstants.Gabarit.GIGANTESQUE,
	]
	var precedente := Vector2i.ZERO
	for valeur in ordre:
		var place := GameConstants.cases_du_gabarit(valeur)
		_verifier(place.x >= 1 and place.y >= 1, "Aucune créature n'occupe moins d'une case")
		_verifier(
			place.x >= precedente.x and place.y >= precedente.y,
			"%s n'occupe pas moins de place que la taille du dessous" % GameConstants.Gabarit.keys()[valeur]
		)
		precedente = place

	_fin("La place d'une créature sur la grille, selon son gabarit")


func test_un_corps_de_plusieurs_cases() -> void:
	_debut("Un corps de 2×2 occupe quatre cases, paie le sol et non sa taille, et recouvre sa place en marchant")

	var plateau := _plateau_libre(6, 3)
	var geant := "l-ogre"
	var deux_par_deux := Vector2i(2, 2)
	var origine := Vector2i(0, 0)
	_verifier(plateau.poser(geant, origine, 0, deux_par_deux), "Un 2×2 se pose sur le plateau")
	_egal(plateau.cellules_de(geant).size(), 4, "Il occupe quatre cases")
	_egal(plateau.unite_sur(Vector2i(1, 1)), geant, "…y compris la diagonale de son origine")
	_egal(plateau.unite_sur(Vector2i(2, 1)), null, "…mais pas la case juste à côté de son corps")
	_egal(plateau.origine_de(geant), origine, "Son origine est son coin haut-gauche")
	_egal(plateau.taille_de(geant), deux_par_deux, "Sa taille est celle qu'on lui a donnée")

	# ⭐⭐⭐ LE PRIX D'UN PAS NE DÉPEND PAS DE LA TAILLE DU CORPS (17 déc. 2026, retour de l'auteur : « lashiec
	# (taille 3x3) … ne se déplace que de 2 cases… étrange ! »). Il était la SOMME des cases que le corps ajoutait :
	# un 3×3 payait donc 3 points un pas droit et 5,5 une diagonale, et six cases de mouvement n'en faisaient plus
	# que deux. ⚠️ AUCUN PRIX N'EST RECOPIÉ ICI : on lit celui d'un corps d'UNE case sur le MÊME plateau et on exige
	# l'égalité — le jour où l'auteur retouche son terrain, cette comparaison suit toute seule.
	var droit: Array[Vector2i] = [origine, Vector2i(1, 0)]
	var diagonale: Array[Vector2i] = [origine, Vector2i(1, 1)]
	_egal(
		plateau.prix_du_chemin(droit, geant),
		plateau.prix_du_chemin(droit),
		"Un pas droit coûte à un 2×2 ce qu'il coûte à un corps d'une case"
	)
	_egal(
		plateau.prix_du_chemin(diagonale, geant),
		plateau.prix_du_chemin(diagonale),
		"…et la diagonale aussi, la demi-case comprise"
	)
	var a_un_point := plateau.cases_accessibles(origine, 1, [] as Array[Vector2i], geant)
	_verifier(a_un_point.has(Vector2i(1, 0)), "Un seul point suffit donc à avancer un corps de 2×2")
	# ⚠️ ET IL RECOUVRE SA PROPRE PLACE EN MARCHANT : c'est permis, sans quoi un grand corps serait immobile.
	_verifier(a_un_point.has(Vector2i(0, 1)), "Il peut aussi descendre d'une case, en recouvrant la moitié de sa place")

	# --- Un corps de 2×2 ne passe pas par un trou d'une case ---
	var etroit := _plateau_libre(5, 3)
	for y in range(etroit.hauteur):
		etroit.obstacles[Vector2i(2, y)] = true
	etroit.obstacles.erase(Vector2i(2, 1))
	_verifier(etroit.poser(geant, Vector2i(0, 0), 0, deux_par_deux), "Le 2×2 se pose à gauche du mur")
	_verifier(
		etroit.chemin_vers(Vector2i(0, 0), Vector2i(3, 0), PlateauTactique.SANS_LIMITE,
			[] as Array[Vector2i], geant).is_empty(),
		"Un trou d'une case ne laisse pas passer un corps de 2×2"
	)

	_fin("Un corps de 2×2 occupe quatre cases, paie le sol et non sa taille, et recouvre sa place en marchant")


## ⭐⭐⭐ UNE GRANDE CARCASSE SE CLIQUE PARTOUT DANS SA ZONE (17 déc. 2026, retour de l'auteur : « sa zone de
## déplacement est buggée (mais ça à mon avis toutes les créatures qui font plus d'une case doivent être dans le même
## cas) -> on dirait qu'elle ne part pas bien de sa base »). L'auteur a raison : la zone se dessinait ET se cliquait
## sur la CASE D'ORIGINE de chaque arrêt — le coin haut-gauche d'un 3×3 — alors qu'un joueur clique le bloc.
##
## ⚠️ ON ÉPROUVE LA RÈGLE, PAS UNE POSITION ÉCRITE D'AVANCE : chaque case du bloc d'un arrêt possible doit ramener à
## un arrêt dont le bloc la couvre, et au meilleur prix ; c'est la propriété qui compte, et elle tient quel que soit
## le terrain que l'auteur mettra dessous.
func test_une_grande_carcasse_se_clique_par_sa_carcasse() -> void:
	_debut("Une grande carcasse se clique n'importe où dans la zone que son corps peut occuper")

	var plateau := _plateau_libre(8, 8)
	var geant := "l-ogre"
	var trois_par_trois := Vector2i(3, 3)
	var origine := Vector2i(2, 2)
	_verifier(plateau.poser(geant, origine, 0, trois_par_trois), "Un 3×3 se pose au centre")
	var mes_pieds: Array = plateau.cellules_du_corps(origine, trois_par_trois)
	_egal(mes_pieds.size(), 9, "Sa carcasse couvre neuf cases")
	var arrets: Dictionary = plateau.cases_accessibles(origine, 3, [] as Array[Vector2i], geant)
	_verifier(arrets.size() > 1, "Il a de quoi bouger ce tour-ci")

	for arret: Vector2i in arrets:
		for cellule in plateau.cellules_du_corps(arret, trois_par_trois):
			var rendu: Vector2i = plateau.arrivee_pour_case(cellule, arrets, geant)
			_verifier(arrets.has(rendu), "Chaque case d'un bloc possible ramène à un arrêt DE LA ZONE")
			_verifier(
				plateau.cellules_du_corps(rendu, trois_par_trois).has(cellule),
				"…dont le bloc couvre bien la case cliquée"
			)
	# ⚠️ LE PRIX DÉCIDE QUAND DEUX ARRÊTS SE RECOUVRENT : cliquer au milieu d'une zone qui se recouvre ne doit jamais
	# faire payer un détour.
	for cellule in mes_pieds:
		var rendu: Vector2i = plateau.arrivee_pour_case(cellule, arrets, geant)
		for arret: Vector2i in arrets:
			if not plateau.cellules_du_corps(arret, trois_par_trois).has(cellule):
				continue
			_verifier(
				int(arrets[rendu]) <= int(arrets[arret]),
				"Le clic rend l'arrêt le MOINS cher qui couvre la case"
			)
	# ⚠️ HORS DE LA ZONE, IL N'Y A PAS DE DÉPLACEMENT — et c'est au clic de le dire, pas au dessin.
	_egal(plateau.arrivee_pour_case(Vector2i(7, 7), arrets, geant), Vector2i(-1, -1), "Hors de la zone, rien")
	# ⚠️ ET UN CORPS D'UNE CASE REND EXACTEMENT LA CASE CLIQUÉE : rien ne change pour les héros.
	var seule_origine := Vector2i(0, 0)
	var seul: Dictionary = plateau.cases_accessibles(seule_origine, 3, [] as Array[Vector2i], null)
	var quelquune := seule_origine + Vector2i(2, 1)
	_verifier(seul.has(quelquune), "Un corps d'une case a bien cette case d'arrêt")
	_egal(plateau.arrivee_pour_case(quelquune, seul, null), quelquune, "Un 1×1 rend la case cliquée")

	_fin("Une grande carcasse se clique n'importe où dans la zone que son corps peut occuper")


func test_un_corps_de_trois_par_trois_a_besoin_de_place() -> void:
	_debut("Un corps de 3×3 a besoin de trois cases libres pour avancer")

	var plateau := _plateau_libre(5, 3)
	var geant := "le-géant"
	var trois_par_trois := GameConstants.cases_du_gabarit(GameConstants.Gabarit.ENORME)
	var origine := Vector2i(0, 0)
	_verifier(plateau.poser(geant, origine, 0, trois_par_trois), "Le 3×3 se pose sur un plateau de sa taille")

	_verifier(
		plateau.cases_accessibles(origine, 3, [] as Array[Vector2i], geant).has(Vector2i(1, 0)),
		"Trois cases libres suffisent à un 3×3 pour avancer"
	)

	# Une seule case prise dans la colonne qu'il veut gagner, et ce pas lui est refusé.
	plateau.obstacles[Vector2i(3, 1)] = true
	_verifier(
		not plateau.cases_accessibles(origine, 3, [] as Array[Vector2i], geant).has(Vector2i(1, 0)),
		"Une seule case prise dans son chemin suffit à le bloquer"
	)

	# Et un corps qui dépasse du plateau n'est pas posé du tout.
	var minuscule := _plateau_libre(2, 3)
	_verifier(
		not minuscule.poser(geant, Vector2i(0, 0), 0, trois_par_trois),
		"Un corps qui dépasse du plateau n'est pas posé"
	)

	_fin("Un corps de 3×3 a besoin de trois cases libres pour avancer")


func test_la_distance_entre_deux_corps() -> void:
	_debut("La distance se mesure entre les cases les plus proches des deux corps")

	var plateau := _plateau_libre(6, 4)
	var geant := "l-ogre"
	var homme := "le-héros"
	_verifier(plateau.poser(geant, Vector2i(0, 0), 0, Vector2i(2, 2)), "Le 2×2 se pose en (0, 0)")
	_verifier(plateau.poser(homme, Vector2i(2, 0), 1), "L'humain se pose en (2, 0)")

	# ⭐ LE GÉANT TEND DÉJÀ LA MAIN : sa case (1, 0) touche celle de l'humain, donc la distance est 1 — alors
	# que celle de leurs ORIGINES vaut 2. C'est ce qui doit échouer si on mesurait les origines.
	_egal(
		plateau.distance_des_corps(plateau.origine_de(geant), plateau.taille_de(geant), Vector2i(2, 0), Vector2i.ONE),
		1,
		"Un géant de 2×2 est à une case de son voisin"
	)
	_egal(plateau.distance(plateau.origine_de(geant), Vector2i(2, 0)), 2, "…même si leurs origines sont à deux cases")

	# Et ce qu'un corps peut atteindre se mesure de la même façon : depuis n'importe laquelle de ses cases.
	var atteignables := plateau.cellules_a_portee(geant, 1, 1)
	_verifier(atteignables.has(Vector2i(2, 0)), "Le 2×2 atteint la case de son voisin, à portée 1")
	_verifier(atteignables.has(Vector2i(2, 1)), "…et celle qui la borde")
	_verifier(not atteignables.has(Vector2i(1, 1)), "…mais pas l'une de ses propres cases")
	_verifier(not atteignables.has(Vector2i(3, 0)), "…ni une case à deux de lui")

	_fin("La distance se mesure entre les cases les plus proches des deux corps")
