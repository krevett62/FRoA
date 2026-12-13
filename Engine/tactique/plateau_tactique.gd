class_name PlateauTactique
extends RefCounted

## ⭐⭐⭐ LE PLATEAU D'UN COMBAT TACTIQUE (chantier du 13 déc. 2026).
##
## L'auteur a rapporté dans le projet une démo de RPG tactique trouvée en accès libre, et sa demande est
## précise : « je parlais bien d'importer le plateau uniquement avec nos règles actuelles ». Ce fichier
## EST ce plateau — une grille de cases et rien d'autre —, écrit pour ce projet et non recopié : la démo
## (et ses fichiers) a vocation à disparaître, elle n'a servi que de référence.
##
## ⚠️⚠️ CE QU'IL NE SAIT PAS, ET C'EST VOLONTAIRE :
##   • ni les fiches, ni les dés, ni les tours, ni les camps, ni les dégâts : AUCUNE de nos règles de combat ;
##   • ce qu'est un « combattant » : `poser()` reçoit n'importe quoi et le rend tel quel (`unite_sur`) ;
##   • il ne DESSINE rien, et n'a besoin d'aucun nœud.
## Un appelant lui pose une seule question — « où peut-on aller en partant de là, avec tant de points de
## mouvement ? » — et c'est tout. La géométrie du plateau est donc ici, et une seule fois.
##
## ⭐ C'EST AUSSI CE QUI LE REND ÉPROUVABLE SEUL (voir Tests/test_plateau_tactique.gd) : une scène de
## combat ne se monte pas dans un arbre de test — elle attend des clics —, un plateau, si.

## Les quatre voisines d'une case. C'est la géométrie du projet : un Manhattan sans diagonale, celui de
## `distance()` et de la distance de combat du crawler.
##
## ⚠️ L'ORDRE COMPTE : à coûts égaux, un chemin emprunte la première direction rencontrée ici. C'est ce qui
## rend le résultat REPRODUCTIBLE (un même plateau, un même départ, une même arrivée donnent le même chemin).
const DIRECTIONS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## Le prix d'une case que rien ne déclare : on la traverse normalement.
const COUT_PAR_DEFAUT: int = 1

## Un mouvement sans limite de points (« va où tu veux »), pour les questions qui ne parlent pas de tours.
const SANS_LIMITE: int = -1


## La largeur du plateau, en cases.
var largeur: int = 0
## La hauteur du plateau, en cases.
var hauteur: int = 0
## Le prix d'ENTRER dans une case, pour les terrains difficiles : `Vector2i` → int. Une case absente (ou
## écrite à 0) vaut COUT_PAR_DEFAUT — la règle du zéro du projet : 0 veut dire « je ne dis rien ».
var couts: Dictionary = {}
## Les cases infranchissables — un mur, un rocher, un gouffre : `Vector2i` → true.
var obstacles: Dictionary = {}
## Qui se tient sur quelle case : `Vector2i` → la valeur que `poser()` a reçue. ⚠️ Le plateau ne la regarde
## JAMAIS : il ne sait pas si c'est un héros, un monstre ou un caillou.
var occupants: Dictionary = {}


func _init(largeur_voulue: int = 0, hauteur_voulue: int = 0) -> void:
	largeur = maxi(0, largeur_voulue)
	hauteur = maxi(0, hauteur_voulue)


## ==============================================================================
## LA GÉOMÉTRIE : OÙ EST QUOI
## ==============================================================================

## Cette case existe-t-elle sur le plateau ?
func est_dans_la_carte(case_visee: Vector2i) -> bool:
	return case_visee.x >= 0 and case_visee.y >= 0 and case_visee.x < largeur and case_visee.y < hauteur


## Le prix d'ENTRER dans cette case. Une case que rien ne déclare se traverse normalement, et un prix écrit
## à 0 ou en négatif n'a pas de sens (on ne gagne pas de mouvement en marchant) : il vaut 1.
func cout_de(case_visee: Vector2i) -> int:
	return maxi(COUT_PAR_DEFAUT, int(couts.get(case_visee, COUT_PAR_DEFAUT)))


## Cette case est-elle un mur, un gouffre ?
func est_obstacle(case_visee: Vector2i) -> bool:
	return obstacles.has(case_visee)


## Quelqu'un se tient-il sur cette case ?
func est_occupee(case_visee: Vector2i) -> bool:
	return occupants.has(case_visee)


## Ce qui se tient sur cette case (le vide — null — quand personne), tel que `poser()` l'a reçu.
func unite_sur(case_visee: Vector2i) -> Variant:
	return occupants.get(case_visee, null)


## Pose une unité sur une case. ⚠️ N'importe quoi : c'est l'appelant qui sait ce qu'il pose.
func poser(unite: Variant, case_visee: Vector2i) -> void:
	occupants[case_visee] = unite


## Libère une case.
func retirer(case_visee: Vector2i) -> void:
	occupants.erase(case_visee)


## La case de l'unité, ou `Vector2i(-1, -1)` si elle n'est pas sur le plateau.
func case_de(unite: Variant) -> Vector2i:
	for case_visee in occupants:
		if occupants[case_visee] == unite:
			return case_visee
	return Vector2i(-1, -1)


## La distance entre deux cases : le Manhattan du projet, sans diagonale.
func distance(case_a: Vector2i, case_b: Vector2i) -> int:
	return absi(case_a.x - case_b.x) + absi(case_a.y - case_b.y)


## Cette case arrête-t-elle un déplacement ? Un mur, quelqu'un qui s'y tient — ou ce que l'appelant ajoute
## (`bloquees_en_plus` : les cases qu'IL considère prises, voir `cases_accessibles`).
##
## ⚠️ LA CASE DE DÉPART N'Y EST JAMAIS SOUMISE : celui qui se déplace occupe la sienne, sinon personne ne
## bougerait jamais. C'est `cases_accessibles` qui l'exempte.
func est_bloquee(case_visee: Vector2i, bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]) -> bool:
	return est_obstacle(case_visee) or est_occupee(case_visee) or bloquees_en_plus.has(case_visee)


## ==============================================================================
## LE DÉPLACEMENT : OÙ PEUT-ON ALLER, ET PAR OÙ
## ==============================================================================

## LES CASES ATTEIGNABLES depuis `depart` avec `points_de_mouvement` à dépenser, et ce que chacune COÛTE.
##
## Rend un dictionnaire `Vector2i` → int (le coût DÉPENSÉ pour y arriver : 0 pour la case de départ, qui est
## toujours du résultat). Les murs, les cases occupées et celles de `bloquees_en_plus` s'arrêtent là : on
## n'y entre pas, mais on peut les contourner.
##
## ⭐ C'EST UN DIJKSTRA, PAS UN PARCOURS EN LARGEUR : une case peut coûter plus d'un point (un terrain
## difficile, `couts`), et le chemin le moins cher n'est alors pas le plus court en nombre de pas.
##
## ⚠️ CE QUI GARANTIT L'EXACTITUDE, c'est de REVENIR sur une case déjà atteinte quand on y arrive moins cher
## (la condition `atteintes[voisine] <= cout`) ; sortir la case la moins chère en premier n'est là que pour
## écourter le travail. Les deux sont écrits, et la seconde seule se retirerait sans rien casser.
##
## `points_de_mouvement` :
##   • 0 — on ne bouge pas : seule la case de départ est rendue ;
##   • SANS_LIMITE (ou tout nombre négatif) — aucune limite : on rend tout ce qui est accessible ;
##   • n — on ne dépense pas plus de n points.
func cases_accessibles(
	depart: Vector2i,
	points_de_mouvement: int = SANS_LIMITE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> Dictionary:
	var atteintes: Dictionary = {}
	if not est_dans_la_carte(depart) or est_obstacle(depart):
		return atteintes
	atteintes[depart] = 0
	if points_de_mouvement == 0:
		return atteintes

	var sans_limite: bool = points_de_mouvement < 0
	var a_explorer: Array[Vector2i] = [depart]
	while not a_explorer.is_empty():
		# On sort la case la MOINS chère : c'est le cœur du Dijkstra.
		var meilleure: int = 0
		for i in range(1, a_explorer.size()):
			if int(atteintes[a_explorer[i]]) < int(atteintes[a_explorer[meilleure]]):
				meilleure = i
		var courante: Vector2i = a_explorer[meilleure]
		a_explorer.remove_at(meilleure)

		for direction in DIRECTIONS:
			var voisine: Vector2i = courante + direction
			if not est_dans_la_carte(voisine) or est_bloquee(voisine, bloquees_en_plus):
				continue
			var cout: int = int(atteintes[courante]) + cout_de(voisine)
			if not sans_limite and cout > points_de_mouvement:
				continue
			if atteintes.has(voisine) and int(atteintes[voisine]) <= cout:
				continue
			atteintes[voisine] = cout
			a_explorer.append(voisine)

	return atteintes


## LE CHEMIN vers `arrivee`, du DÉPART (premier élément) à l'arrivée (dernier), ou un tableau vide quand on
## ne peut pas y aller (trop loin, mur, case prise).
##
## ⚠️ `points_de_mouvement` vaut SANS_LIMITE par défaut : le chemin le plus court, sans se demander si le
## bonhomme a de quoi le payer. Un appelant qui veut « ce qu'il peut atteindre CE tour-ci » passe ses points.
func chemin_vers(
	depart: Vector2i,
	arrivee: Vector2i,
	points_de_mouvement: int = SANS_LIMITE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> Array[Vector2i]:
	var vide: Array[Vector2i] = []
	var atteintes := cases_accessibles(depart, points_de_mouvement, bloquees_en_plus)
	if not atteintes.has(arrivee):
		return vide

	# On remonte de l'arrivée vers le départ : à chaque pas, la voisine dont le coût atteint, PLUS le prix
	# de la case où l'on se tient, vaut exactement le nôtre. Remonter marche par marche ne peut donc pas
	# produire un chemin plus long que le plus court — c'est le chemin le plus court, à l'envers.
	var chemin: Array[Vector2i] = [arrivee]
	var courante: Vector2i = arrivee
	while courante != depart:
		var precedente := _case_precedente(courante, int(atteintes[courante]), atteintes)
		if precedente == courante:
			return vide
		courante = precedente
		chemin.push_front(courante)
	return chemin


## Ce que coûte un chemin : la somme du prix des cases ENTRÉES. La case de départ, elle, ne coûte rien — on
## y était déjà.
func cout_du_chemin(chemin: Array[Vector2i]) -> int:
	var total: int = 0
	for i in range(1, chemin.size()):
		total += cout_de(chemin[i])
	return total


## Les cases à portée d'une attaque : tout ce qui est à `portee_min` au moins et `portee_max` au plus, en
## distance de Manhattan.
##
## ⚠️ LES MURS N'Y SONT PAS REGARDÉS : une portée n'est pas un chemin. Ce que la ligne de vue fait d'un mur
## est une question qu'aucune de nos règles ne pose encore — le jour où elle se posera, elle se posera ici.
##
## `portee_min` à 0 (le défaut, « je ne dis rien ») comprend la case où l'on se tient : c'est ainsi qu'un
## pouvoir qui se prend soi-même trouve sa cible. Un appelant qui ne veut que les AUTRES l'écarte lui-même.
func cases_a_portee(depart: Vector2i, portee_min: int = 0, portee_max: int = 0) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if portee_max < 0:
		return cases
	for y in range(hauteur):
		for x in range(largeur):
			var case_visee := Vector2i(x, y)
			var ecart := distance(depart, case_visee)
			if ecart >= portee_min and ecart <= portee_max:
				cases.append(case_visee)
	return cases


## ==============================================================================
## CASES ET PIXELS : LE SEUL ENDROIT QUI CONNAÎT L'ÉCHELLE
## ==============================================================================

## Le CENTRE d'une case, en pixels — le point où se pose l'image d'une créature.
##
## ⭐ L'échelle est celle du projet (GameConstants.PIXELS_PAR_CASE), lue et jamais recopiée : le jour où
## l'auteur change la taille d'une case, les deux sens de la conversion suivent.
func centre_en_pixels(case_visee: Vector2i) -> Vector2:
	return (Vector2(case_visee) + Vector2(0.5, 0.5)) * GameConstants.PIXELS_PAR_CASE


## La case sous un point, en pixels.
func case_de_pixels(pixels: Vector2) -> Vector2i:
	return Vector2i((pixels / GameConstants.PIXELS_PAR_CASE).floor())


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La voisine par laquelle on est arrivé le moins cher sur `courante`. Rend `courante` elle-même quand il n'y
## en a aucune : c'est impossible sur un résultat de Dijkstra, et l'appelant s'en sert comme d'un aveu.
func _case_precedente(courante: Vector2i, cout_atteint: int, atteintes: Dictionary) -> Vector2i:
	for direction in DIRECTIONS:
		var voisine: Vector2i = courante + direction
		if not atteintes.has(voisine):
			continue
		if int(atteintes[voisine]) + cout_de(courante) == cout_atteint:
			return voisine
	return courante
