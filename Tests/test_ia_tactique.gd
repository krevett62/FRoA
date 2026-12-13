extends Node

## ⭐⭐⭐ LE DÉPLACEMENT DE L'IA SUR UN PLATEAU (13 déc. 2026).
##
## L'auteur : « le seul point manquant de notre IA sera la gestion du déplacement ». Ce fichier éprouve la
## seule question que ce déplacement pose — « je veux frapper celui-là, où dois-je me mettre ? » — et les
## trois préférences qui y répondent : être à portée d'abord, au moindre coût ensuite, au plus près de la
## cible à défaut.
##
## ⚠️ AUCUN HASARD ICI, ni dans la règle ni dans ses tests : la même situation doit toujours donner la même
## réponse (voir IaTactique). C'est ce qui rend ces vérifications possibles.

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


## Une arène du jeu, ouverte.
func _arene() -> PlateauTactique:
	return TerrainsDeCombat.arene_par_defaut().creer_plateau()


## ⭐ LA VÉRIFICATION MAISON DE CE FICHIER : la distance à la cible de la case rendue doit être LA PLUS PETITE
## de toutes celles que la créature peut atteindre. On la recalcule ici, à partir du plateau — elle n'est
## jamais recopiée de la règle.
func _distance_minimale_atteignable(
	plateau: PlateauTactique, meneur: Variant, cible: Variant, points: int
) -> int:
	var minimum: int = -1
	var atteignables := plateau.cases_accessibles(plateau.origine_de(meneur), points, [] as Array[Vector2i], meneur)
	for position in atteignables:
		var ecart := plateau.distance_des_corps(
			position, plateau.taille_de(meneur), plateau.origine_de(cible), plateau.taille_de(cible)
		)
		if minimum < 0 or ecart < minimum:
			minimum = ecart
	return minimum


func _distance_a(plateau: PlateauTactique, position: Vector2i, meneur: Variant, cible: Variant) -> int:
	return plateau.distance_des_corps(
		position, plateau.taille_de(meneur), plateau.origine_de(cible), plateau.taille_de(cible)
	)


## ==============================================================================
## 1. SANS PORTÉE ATTEIGNABLE, ON S'APPROCHE
## ==============================================================================

func test_hors_de_portee_on_s_approche() -> void:
	_debut("Une créature qui ne peut pas atteindre sa cible s'en rapproche autant qu'elle peut")

	var plateau := _arene()
	var monstre := "le-loup"
	var proie := "la-proie"
	var depart := Vector2i(0, 7)
	var place_de_la_proie := Vector2i(10, 7)
	_verifier(plateau.poser(monstre, depart, GameConstants.CampTactique.ENNEMIS), "Le loup entre sur le plateau")
	_verifier(plateau.poser(proie, place_de_la_proie, GameConstants.CampTactique.HEROS), "La proie aussi")

	# Six points de mouvement, et la proie à dix cases : il ne peut pas l'atteindre ce tour-ci.
	var points := 6
	var ou := IaTactique.case_pour_attaquer(plateau, monstre, proie, 1, 1, points)

	_verifier(ou != depart, "Il ne reste pas où il est : il avance")
	_verifier(
		plateau.cases_accessibles(depart, points, [] as Array[Vector2i], monstre).has(ou),
		"La case choisie est bien l'une de celles qu'il peut atteindre"
	)
	_egal(
		_distance_a(plateau, ou, monstre, proie),
		_distance_minimale_atteignable(plateau, monstre, proie, points),
		"…et c'est la plus proche de la proie qu'il puisse atteindre"
	)

	_fin("Une créature qui ne peut pas atteindre sa cible s'en rapproche autant qu'elle peut")


## ==============================================================================
## 2. À PORTÉE, ON NE BOUGE PAS
## ==============================================================================

func test_a_portee_on_ne_bouge_pas() -> void:
	_debut("Une créature déjà à portée reste où elle est")

	var plateau := _arene()
	var monstre := "le-loup"
	var proie := "la-proie"
	var place_du_monstre := Vector2i(4, 4)
	_verifier(plateau.poser(monstre, place_du_monstre, GameConstants.CampTactique.ENNEMIS), "Le loup se pose")
	_verifier(plateau.poser(proie, Vector2i(5, 4), GameConstants.CampTactique.HEROS), "La proie, juste à côté")

	_egal(
		IaTactique.case_pour_attaquer(plateau, monstre, proie, 1, 1, 6),
		place_du_monstre,
		"À portée de mêlée, la meilleure place est celle où il se tient déjà"
	)

	_fin("Une créature déjà à portée reste où elle est")


## ==============================================================================
## 3. LA PORTÉE MINIMALE COMPTE (UN ARCHER RECULE)
## ==============================================================================

func test_la_portee_minimale_compte() -> void:
	_debut("Une créature de trait trop près de sa cible s'en écarte, à sa portée")

	var plateau := _arene()
	var archer := "l-archer"
	var proie := "la-proie"
	var place_de_l_archer := Vector2i(4, 4)
	_verifier(plateau.poser(archer, place_de_l_archer, GameConstants.CampTactique.ENNEMIS), "L'archer se pose")
	# La proie est collée à lui : trop près pour un trait, qui veut trois cases au moins.
	_verifier(plateau.poser(proie, Vector2i(5, 4), GameConstants.CampTactique.HEROS), "La proie est au contact")

	var ou := IaTactique.case_pour_attaquer(plateau, archer, proie, 5, 3, 6)
	var ecart := _distance_a(plateau, ou, archer, proie)
	_verifier(ecart != 1, "Il ne reste pas au contact, où il ne peut pas tirer")
	_verifier(ecart >= 3 and ecart <= 5, "Il se met à sa portée, entre trois et cinq cases (écart obtenu : %d)" % ecart)
	_verifier(
		plateau.cases_accessibles(place_de_l_archer, 6, [] as Array[Vector2i], archer).has(ou),
		"…et il y arrive avec son mouvement"
	)

	_fin("Une créature de trait trop près de sa cible s'en écarte, à sa portée")


## ==============================================================================
## 4. UN CORPS DE PLUSIEURS CASES NE SE POSE QUE LÀ OÙ IL TIENT
## ==============================================================================

func test_un_grand_corps_ne_se_pose_que_ou_il_tient() -> void:
	_debut("Un grand corps ne choisit qu'une place où il tient en entier")

	# Un plateau étroit, avec un trou : un corps de 2×2 n'a pas partout où se mettre.
	var plateau := PlateauTactique.new(5, 3)
	for y in range(3):
		plateau.obstacles[Vector2i(2, y)] = true
	var ogre := "l-ogre"
	var proie := "la-proie"
	var place_de_l_ogre := Vector2i(0, 0)
	_verifier(
		plateau.poser(ogre, place_de_l_ogre, GameConstants.CampTactique.ENNEMIS, Vector2i(2, 2)),
		"L'ogre se pose à gauche du mur"
	)
	_verifier(plateau.poser(proie, Vector2i(4, 2), GameConstants.CampTactique.HEROS), "La proie se pose derrière")

	# ⚠️ Le mur du milieu ne le laisse pas passer : sa place est forcément de son côté.
	var ou := IaTactique.case_pour_attaquer(plateau, ogre, proie, 1, 1, 6)
	_verifier(ou != Vector2i(-1, -1), "L'ogre trouve une place")
	_verifier(
		plateau.est_libre_pour(ou, plateau.taille_de(ogre), ogre),
		"…et son corps entier y tient"
	)
	for cellule in plateau.cellules_du_corps(ou, plateau.taille_de(ogre)):
		_verifier(cellule.x < 2, "Aucune de ses cases ne passe le mur (colonne 2)")

	_fin("Un grand corps ne choisit qu'une place où il tient en entier")


## ==============================================================================
## 5. CE QUI N'EST PAS SUR LE PLATEAU NE RÉPOND RIEN
## ==============================================================================

func test_hors_du_plateau_rien_ne_se_decide() -> void:
	_debut("Sans créature posée, il n'y a pas de place à choisir")

	var plateau := _arene()
	var fantome := "jamais-posé"
	var proie := "la-proie"
	_egal(
		IaTactique.case_pour_attaquer(plateau, fantome, proie, 1, 1, 6),
		Vector2i(-1, -1),
		"Une créature qui n'est pas sur le plateau ne se déplace pas"
	)

	_verifier(plateau.poser(proie, Vector2i(3, 3), GameConstants.CampTactique.HEROS), "La proie, elle, y est")
	_egal(
		IaTactique.case_pour_attaquer(plateau, fantome, proie, 1, 1, 6),
		Vector2i(-1, -1),
		"…et elle ne se déplace pas davantage vers une cible qui existe"
	)

	var monstre := "le-loup"
	_verifier(plateau.poser(monstre, Vector2i(0, 0), GameConstants.CampTactique.ENNEMIS), "Le loup se pose")
	_egal(
		IaTactique.case_pour_attaquer(plateau, monstre, "jamais-posé", 1, 1, 6),
		Vector2i(-1, -1),
		"Une cible qui n'est pas sur le plateau ne se vise pas"
	)

	_fin("Sans créature posée, il n'y a pas de place à choisir")
