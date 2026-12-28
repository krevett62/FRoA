@tool
class_name ZoneDeDeploiement
extends Node2D

## Zone de déploiement d'un niveau : le rectangle de cases où le joueur pose ses unités au début d'un
## combat. Se pose dans la carte, sous le nœud « Equipe » (voir `EquipeDeNiveau`).
##
## Elle ne contient aucune règle et ne pose personne : elle dit QUELLES CASES sont à l'équipe, dans la
## forme attendue par `DeploiementTactique.poser_aux_points()` — `Array[Vector2i]`, ordre de lecture.
## Les contrôles (bords de carte, murs, cases déjà prises, taille du corps) restent ailleurs ; une case
## refusée par le moteur est laissée libre. Elle se dessine dans l'éditeur (`@tool`), la même fonction
## décidant des cases et du dessin. La taille d'une case se lit sur la carte : la première couche de
## tuiles de la scène la donne (16 quand il n'y en a aucune).

## Taille d'une case quand la scène n'a aucune couche de tuiles : 16, la taille des jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## Taille de la zone, en cases, réglée dans l'inspecteur.
@export var taille_en_cases: Vector2i = Vector2i(6, 6):
	set(valeur):
		# Jamais zéro : une taille vide ou négative n'a pas de sens sur une grille.
		taille_en_cases = Vector2i(maxi(1, valeur.x), maxi(1, valeur.y))
		queue_redraw()

## La couleur du rectangle : bleu par défaut, la couleur du camp du joueur.
@export var couleur: Color = Color(0.25, 0.55, 1.0, 0.35):
	set(valeur):
		couleur = valeur
		queue_redraw()


## Cases de la zone, de haut en bas et de gauche à droite : c'est l'ordre dans lequel les unités s'y
## posent (la première unité sur la première case).
##
## Elle se cale sur la case la plus proche : une zone posée à trois pixels de travers prend les mêmes
## cases qu'une zone posée juste. Sans cet arrondi, une zone décalée d'un pixel gagnait une rangée d'un
## côté et en perdait une de l'autre.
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


## Les mêmes cases quand on connaît déjà le coin de la zone sur le plateau : porte du pont CARTE →
## MISSION, qui lit une carte HORS DE L'ARBRE (une zone hors de l'arbre n'a pas de position globale).
##
## C'est la seule définition du rectangle : `cases()` lit son coin puis demande le rectangle, si bien
## qu'une zone déplacée et une zone lue depuis le disque prennent exactement les mêmes cases.
func cases_depuis(coin: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille_en_cases.y):
		for x in range(taille_en_cases.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## Le dessin : un carré par case.
func _draw() -> void:
	var cote := Vector2(taille_de_case())
	var bord := Color(couleur.r, couleur.g, couleur.b, 1.0)
	for case in cases():
		# Un `_draw()` dessine en coordonnées locales, Godot applique ensuite le transform du nœud ; `cases()`
		# raisonne en coordonnées de CARTE (elle lit `global_position`). On retire donc la position du nœud, et
		# rien de plus : l'ajouter en plus la comptait deux fois et décalait le rectangle plus bas.
		var coin := Vector2(case) * cote - global_position
		draw_rect(Rect2(coin, cote), couleur, true)
		draw_rect(Rect2(coin, cote), bord, false, 1.0)


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La couche de tuiles de la SCÈNE, la première trouvée depuis la racine : la zone n'a pas à savoir où elle est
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
