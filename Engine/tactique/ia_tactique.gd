class_name IaTactique
extends RefCounted

## Où une créature va pour attaquer : la question que l'IA ne savait pas traiter — « je veux frapper
## celui-là, où dois-je me mettre ? ». La réponse est une POSITION d'origine sur le plateau, dont le coût
## est déjà vérifié : elle fait partie des cases atteignables avec les points de mouvement.
##
## Aucun hasard ici : à positions équivalentes, la même situation donne toujours la même réponse.
##
## Rien ne l'appelle encore : la scène tactique s'en servira, et elle seule décide ensuite si la créature
## frappe (les règles de combat ne sont pas ici).

## Ce qu'on préfère, dans l'ordre :
##   1. ÊTRE À PORTÉE passe avant tout : une créature qui peut frapper ce tour-ci le fait ;
##   2. à portée, la place la MOINS CHÈRE (on ne gaspille pas son mouvement) ;
##   3. sans portée atteignable, la place la plus PROCHE de la cible — c'est ce qui la fait avancer.
## À égalité parfaite, la première position dans l'ordre du plateau (de haut en bas, puis de gauche à
## droite) : un ordre fixe, pour que deux parties identiques donnent la même partie.
static func case_pour_attaquer(
	plateau: PlateauTactique,
	meneur: Variant,
	cible: Variant,
	portee_max: int,
	portee_min: int = 1,
	# FLOTTANT : `cases_accessibles` accepte une demi-case (les terrains coûtent ce qu'ils veulent, 1,5) et
	# `SANS_LIMITE` est un flottant lui aussi — un `int` ici l'aurait tronqué en silence.
	points_de_mouvement: float = PlateauTactique.SANS_LIMITE
) -> Vector2i:
	var depart := plateau.origine_de(meneur)
	if depart == Vector2i(-1, -1) or not plateau.est_posee(cible):
		return Vector2i(-1, -1)

	var atteignables := plateau.cases_accessibles(depart, points_de_mouvement, [] as Array[Vector2i], meneur)
	if not atteignables.has(depart):
		return Vector2i(-1, -1)

	var ma_taille := plateau.taille_de(meneur)
	var sa_place := plateau.origine_de(cible)
	var sa_taille := plateau.taille_de(cible)

	var meilleure := depart
	var meilleur_ecart := plateau.distance_des_corps(depart, ma_taille, sa_place, sa_taille)
	var meilleur_cout := 0
	var meilleure_est_a_portee := _a_portee(meilleur_ecart, portee_min, portee_max)

	# L'ordre d'examen est fixe : les positions sont triées avant d'être comparées, sinon la place retenue
	# dépendrait de l'ordre de parcours d'un dictionnaire.
	var positions: Array[Vector2i] = []
	for position in atteignables:
		positions.append(position)
	positions.sort_custom(_avant)

	for position in positions:
		var cout := int(atteignables[position])
		var ecart := plateau.distance_des_corps(position, ma_taille, sa_place, sa_taille)
		if not _est_meilleure(
			ecart, cout, _a_portee(ecart, portee_min, portee_max),
			meilleur_ecart, meilleur_cout, meilleure_est_a_portee
		):
			continue
		meilleure = position
		meilleur_ecart = ecart
		meilleur_cout = cout
		meilleure_est_a_portee = _a_portee(ecart, portee_min, portee_max)

	return meilleure


## Où se placer pour couvrir le plus d'adversaires (posture hybride : elle ne cherche pas forcément à
## reculer, mais à inclure le maximum d'adversaires dans ses attaques de zone).
##
## `note` est une fonction de L'ÉCRAN — `func(cellule: Vector2i) -> int` — qui répond « combien de mes
## adversaires ma meilleure attaque de zone couvrirait-elle depuis cette case ? ». Ce fichier ne connaît que
## la géométrie du déplacement (`PlateauTactique`) : la note lui est DONNÉE plutôt que devinée (l'écran la
## calcule avec `ReglesTactiques.cases_d_une_forme`, voir son `_couverture_depuis`).
##
## Elle ne se déplace que pour faire STRICTEMENT MIEUX : la case où elle se tient est la championne au
## départ, et il faut une couverture SUPÉRIEURE pour la déloger. À couverture égale entre plusieurs cases
## qui font mieux, la MOINS CHÈRE ; puis la première dans l'ordre fixe. Rend `Vector2i(-1, -1)` quand rien
## ne vaut un déplacement : l'appelant garde alors son propre choix de place.
static func case_qui_couvre_le_plus(
	plateau: PlateauTactique,
	meneur: Variant,
	points_de_mouvement: int,
	note: Callable
) -> Vector2i:
	var depart := plateau.origine_de(meneur)
	if depart == Vector2i(-1, -1) or not note.is_valid():
		return Vector2i(-1, -1)
	var atteignables := plateau.cases_accessibles(depart, points_de_mouvement, [] as Array[Vector2i], meneur)
	if not atteignables.has(depart):
		return Vector2i(-1, -1)

	# L'ordre d'examen est fixe, comme dans `case_pour_attaquer` : deux situations identiques donnent la même case.
	var positions: Array[Vector2i] = []
	for position in atteignables:
		positions.append(position)
	positions.sort_custom(_avant)

	var meilleure := depart
	var meilleure_couverture := int(note.call(depart))
	var meilleur_cout := 0
	for position in positions:
		if position == depart:
			continue
		var couverture := int(note.call(position))
		if couverture < meilleure_couverture:
			continue
		var cout := int(atteignables[position])
		if couverture == meilleure_couverture and cout >= meilleur_cout:
			continue
		meilleure = position
		meilleure_couverture = couverture
		meilleur_cout = cout

	# Rien à couvrir, ou rien de mieux qu'ici : ce n'est pas à cette règle de décider où se tenir.
	if meilleure_couverture <= 0:
		return Vector2i(-1, -1)
	return meilleure


## Cette position vaut-elle mieux que celle qu'on tient déjà ? (les trois idées, en tête de ce fichier)
static func _est_meilleure(
	ecart: int, cout: int, a_portee: bool,
	meilleur_ecart: int, meilleur_cout: int, meilleure_a_portee: bool
) -> bool:
	if a_portee != meilleure_a_portee:
		return a_portee
	if a_portee:
		return cout < meilleur_cout
	if ecart != meilleur_ecart:
		return ecart < meilleur_ecart
	return cout < meilleur_cout


## L'écart est-il dans la portée demandée ? Un `portee_min` à 0 comprend la case de la cible elle-même (la
## règle du zéro du projet), et un `portee_max` négatif n'attrape rien.
static func _a_portee(ecart: int, portee_min: int, portee_max: int) -> bool:
	return ecart >= portee_min and ecart <= portee_max


## L'ordre d'examen : de haut en bas, puis de gauche à droite. Un ordre FIXE, pour que deux situations
## identiques donnent la même réponse.
static func _avant(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x
