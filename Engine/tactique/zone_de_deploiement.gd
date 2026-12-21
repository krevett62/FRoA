@tool
class_name ZoneDeDeploiement
extends Node2D

## ⭐⭐⭐ LA ZONE DE DÉPLOIEMENT D'UN NIVEAU (21 déc. 2026, demande de l'auteur) : le rectangle de cases où le joueur
## pose ses unités au début d'un combat. Elle se pose dans la carte, sous le nœud « Equipe » (voir `EquipeDeNiveau`).
##
## ⚠️⚠️ ELLE NE CONTIENT AUCUNE RÈGLE ET NE POSE PERSONNE : elle dit QUELLES CASES sont à l'équipe, dans la forme que
## le moteur attend déjà — `Array[Vector2i]`, l'ordre de lecture — c'est-à-dire exactement ce que
## `DeploiementTactique.poser_aux_points()` prend. Les contrôles restent là où ils sont (bords de carte, murs, cases
## déjà prises, taille du corps), et une case de la zone que le moteur refuse est simplement laissée libre.
##
## ⚠️ ELLE SE DESSINE DANS L'ÉDITEUR (`@tool`) : une zone qu'on ne voit pas ne sert à rien quand on pose des unités
## dessus. Le rectangle suit la taille réglée, à l'échelle de la carte — et c'est la MÊME fonction qui décide des
## cases et du dessin, donc ce qu'on voit est ce qui sera joué.
##
## ⚠️ LA TAILLE D'UNE CASE SE LIT SUR LA CARTE, jamais en dur : la première couche de tuiles de la scène la donne
## (16 quand il n'y en a aucune). Une carte qui changerait d'échelle de tuiles ne doit pas déplacer ses zones.

## La taille d'une case quand la scène n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## LA TAILLE DE LA ZONE, EN CASES : c'est ce que l'auteur règle, et cela se lit d'un coup d'œil dans l'inspecteur.
@export var taille_en_cases: Vector2i = Vector2i(6, 6):
	set(valeur):
		# ⚠️ Jamais zéro : une zone vide n'est pas une zone, et une taille négative n'a aucun sens sur une grille.
		taille_en_cases = Vector2i(maxi(1, valeur.x), maxi(1, valeur.y))
		queue_redraw()

## La couleur du rectangle : bleu par défaut, la couleur du camp du joueur.
@export var couleur: Color = Color(0.25, 0.55, 1.0, 0.35):
	set(valeur):
		couleur = valeur
		queue_redraw()


## ⭐⭐⭐ LES CASES DE LA ZONE, DE HAUT EN BAS ET DE GAUCHE À DROITE : c'est la forme que le déploiement prend, et son
## ordre est celui dans lequel les unités s'y posent (la première unité sur la première case).
##
## ⚠️⚠️ ELLE SE CALE SUR LA CASE LA PLUS PROCHE : une zone posée à trois pixels de travers prend exactement les
## mêmes cases qu'une zone posée juste. C'est le seul arrondi du fichier, et il compte : sans lui, une zone décalée
## d'un pixel gagnait une rangée d'un côté et en perdait une de l'autre — mesuré par l'essai, qui est né de là.
## Une zone qu'on déplace au clic doit rester la zone qu'on voit.
func cases() -> Array[Vector2i]:
	var cote := taille_de_case()
	var pixels := Vector2(taille_en_cases * cote)
	var debut := Vector2i(roundi(global_position.x / cote.x), roundi(global_position.y / cote.y))
	var fin := Vector2i(
		roundi((global_position.x + pixels.x) / cote.x) - 1,
		roundi((global_position.y + pixels.y) / cote.y) - 1
	)
	var liste: Array[Vector2i] = []
	for y in range(debut.y, fin.y + 1):
		for x in range(debut.x, fin.x + 1):
			liste.append(Vector2i(x, y))
	return liste


## LA TAILLE D'UNE CASE DE LA CARTE : celle de sa première couche de tuiles, ou le défaut du projet.
func taille_de_case() -> Vector2i:
	var couche := _la_couche()
	if couche != null and couche.tile_set != null:
		return couche.tile_set.tile_size
	return TAILLE_DE_CASE_PAR_DEFAUT


## ⭐⭐⭐ LES MÊMES CASES, QUAND ON CONNAÎT DÉJÀ LE COIN DE LA ZONE SUR LE PLATEAU (21 déc. 2026) : c'est la porte du
## PONT CARTE → MISSION, qui lit une carte HORS DE L'ARBRE — et une zone hors de l'arbre n'a pas de position globale.
##
## ⚠️⚠️ IL N'Y A QU'UNE DÉFINITION DU RECTANGLE, ET C'EST CELLE-CI QUI LA PORTE AUSSI : `cases()` n'est que « je lis mon
## coin, puis je demande le rectangle ». Une zone qu'on déplace et une zone qu'on lit depuis le disque prennent donc
## exactement les mêmes cases, et l'ordre de lecture (de haut en bas, de gauche à droite) est le même partout.
func cases_depuis(coin: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille_en_cases.y):
		for x in range(taille_en_cases.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## LE DESSIN : une case, un carré — c'est la grille du jeu, et rien d'autre.
func _draw() -> void:
	var cote := Vector2(taille_de_case())
	var bord := Color(couleur.r, couleur.g, couleur.b, 1.0)
	for case in cases():
		# ⚠️⚠️ UN `_draw()` DESSINE EN COORDONNÉES LOCALES : Godot applique ENSUITE le transform du nœud. `cases()`,
		# elle, raisonne en coordonnées de CARTE (elle lit `global_position`). On retire donc la position du nœud, et
		# RIEN DE PLUS — ajouter `position` en plus la comptait deux fois, et le rectangle se dessinait une zone plus
		# bas (mesuré : 208 px trop bas, exactement la position du nœud).
		var coin := Vector2(case) * cote - global_position
		draw_rect(Rect2(coin, cote), couleur, true)
		draw_rect(Rect2(coin, cote), bord, false, 1.0)


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La couche de tuiles de la SCÈNE, la première trouvée depuis la racine : la zone n'a pas à savoir où l'auteur l'a
## rangée, seulement qu'une carte l'entoure.
func _la_couche() -> TileMapLayer:
	var racine: Node = self
	while racine.get_parent() != null:
		racine = racine.get_parent()
	return _chercher_la_couche(racine)


func _chercher_la_couche(noeud: Node) -> TileMapLayer:
	if noeud is TileMapLayer:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _chercher_la_couche(enfant)
		if trouvee != null:
			return trouvee
	return null
