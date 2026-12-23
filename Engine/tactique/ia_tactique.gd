class_name IaTactique
extends RefCounted

## ⭐⭐⭐ OÙ UNE CRÉATURE VA POUR ATTAQUER (13 déc. 2026).
##
## L'auteur a dit ce qui manquait à son IA pour jouer sur un plateau : « le seul point manquant de notre IA
## sera la gestion du déplacement ». Notre IA sait DÉJÀ tout le reste — qui viser, avec quel pouvoir, dans
## quel ordre (`Scenes/Battle/combat.gd::calculer_action_ia`, `Engine/patrons/ia_specifiques.gd`) — mais elle
## raisonne en BANDES de distance (CLOSE, MEDIUM, LONG) et en emplacements, jamais en positions.
##
## Ce fichier répond à la seule question qui manquait : « je veux frapper celui-là, où dois-je me mettre ? »
## La réponse est une POSITION d'origine sur le plateau, et son coût est déjà vérifié : elle fait partie de
## ce que la créature peut atteindre avec ses points de mouvement.
##
## ⭐ AUCUN HASARD ICI, ET C'EST VOULU : à positions équivalentes, la même situation donne toujours la même
## réponse. Un monstre qui hésite entre deux cases aurait l'air de tirer à la courte paille, et un test ne
## pourrait rien affirmer.
##
## ⚠️ RIEN NE L'APPELLE ENCORE : la scène tactique s'en servira, et elle seule décide ensuite si la créature
## frappe (avec les règles de combat, qui ne sont PAS ici).

## CE QU'ON PRÉFÈRE, DANS L'ORDRE — c'est tout le raisonnement, et il tient en trois idées :
##   1. ÊTRE À PORTÉE passe avant tout le reste : une créature qui peut frapper ce tour-ci le fait ;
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
	# ⚠️ FLOTTANT, COMME LA QUESTION QU'IL POSE (23 déc. 2026) : `cases_accessibles` accepte une demi-case depuis que
	# les terrains coûtent ce qu'ils veulent (1,5), et `SANS_LIMITE` est un flottant lui aussi — un `int` ici
	# l'aurait tronqué en silence, ce que le compilateur a signalé avant moi.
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

	# ⚠️ L'ORDRE D'EXAMEN EST FIXE : les positions sont triées avant d'être comparées, sinon la place retenue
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


## ⭐⭐⭐ OÙ SE PLACER POUR COUVRIR LE PLUS D'ADVERSAIRES — LA POSTURE HYBRIDE (règle de l'auteur, 17 déc. 2026 :
## « comme lashiec, elle ne cherche pas forcément à reculer mais cherche à se placer pour inclure le maximum
## d'adversaire dans ses attaques de zone »).
##
## `note` est une fonction de L'ÉCRAN — `func(cellule: Vector2i) -> int` — qui répond « combien de mes adversaires
## ma meilleure attaque de zone couvrirait-elle depuis cette case ? ». ⚠️⚠️ CE FICHIER NE CONNAÎT QUE LA GÉOMÉTRIE DU
## DÉPLACEMENT (`PlateauTactique`) : ce qu'une attaque touche ne le regarde pas, et c'est pourquoi la note lui est
## DONNÉE plutôt que devinée (l'écran la calcule avec `ReglesTactiques.cases_d_une_forme`, voir son `_couverture_depuis`).
##
## ⚠️⚠️ ELLE NE SE DÉPLACE QUE POUR FAIRE STRICTEMENT MIEUX : la case où elle se tient est la championne au départ,
## et il faut une couverture SUPÉRIEURE pour la déloger. C'est le « elle ne cherche pas forcément à reculer » de
## l'auteur, au pied de la lettre — un hybride qui bougerait à couverture égale bougerait pour rien.
## À couverture égale entre plusieurs cases qui font mieux, la MOINS CHÈRE ; puis la première dans l'ordre fixe.
## Rend `Vector2i(-1, -1)` quand rien ne vaut un déplacement : l'appelant garde alors son propre choix de place.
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

	# ⚠️ L'ORDRE D'EXAMEN EST FIXE, comme dans `case_pour_attaquer` : deux situations identiques donnent la même case.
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
