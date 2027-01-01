@tool
class_name ZoneDeTerrain
extends Node2D

## Un REPÈRE VISUEL de terrain dans l'éditeur 2D (`@tool`) : il dessine un rectangle de cases de la couleur de son
## type et son nom, pour voir dans la scène ce que l'auteur a peint. Il ne contient aucune règle.
##
## ⚠️ IL N'EST PLUS LU PAR LE JEU : les types de terrain d'une carte de combat vivent dans sa fiche
## (`FicheTerrainCombat.cases`, `Vector2i` → `FicheTypeDeTerrain`), que la fiche désigne elle-même sa scène
## stratégique (`FicheTerrainCombat.scene_peinte` porte les données de jeu dans la fiche) ; un nœud `ZoneDeTerrain`
## posé dans une scène n'ajoute donc
## rien au jeu. `cases()` et `cases_depuis()` restent les lectures de son rectangle (pour un outil qui voudrait
## s'en servir).
##
## Elle se dessine de la couleur de son type et montre son nom : ce qu'on voit dans l'éditeur est ce qu'on
## jouera, puisque c'est cette même couleur que le plateau peint sous ses créatures.
##
## La taille d'une case se lit sur la carte, jamais en dur : la première couche de tuiles de la scène la donne
## (16 quand il n'y en a aucune).

## La taille d'une case quand la scène n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## Le type de terrain qu'elle peint : il porte tout — le nom, le prix du passage, qui a le droit d'y entrer, la
## couleur, et le décor de l'animation qui s'y joue. Laissé vide, la zone ne peint RIEN et se dessine en brun :
## c'est le signe qu'elle est à finir, pas une erreur.
@export var type_de_terrain: FicheTypeDeTerrain = null:
	set(valeur):
		type_de_terrain = valeur
		queue_redraw()

## La taille de la zone, en cases : ce que l'auteur règle dans l'inspecteur.
@export var taille_en_cases: Vector2i = Vector2i(1, 1):
	set(valeur):
		# Jamais zéro : une zone vide n'est pas une zone, et une taille négative n'a aucun sens sur une grille.
		taille_en_cases = Vector2i(maxi(1, valeur.x), maxi(1, valeur.y))
		queue_redraw()


## La couleur de la zone : celle de son type, ou celle des terrains difficiles quand aucun type n'est choisi
## (le brun de l'écran pour une case qui coûte cher).
func couleur() -> Color:
	if type_de_terrain == null:
		return GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
	return type_de_terrain.couleur


## Le nom à montrer dans l'éditeur : celui du type, à défaut son identifiant, et rien du tout quand il n'y a pas
## de type.
func nom_affiche() -> String:
	if type_de_terrain == null:
		return ""
	if type_de_terrain.nom.strip_edges().is_empty():
		return type_de_terrain.id
	return type_de_terrain.nom


## Les cases de la zone, de haut en bas et de gauche à droite — l'ordre de lecture du projet, celui qu'une carte
## et qu'un déploiement prennent tous les deux.
##
## Elle se cale sur la case la plus proche : une zone posée à trois pixels de travers prend exactement les mêmes
## cases qu'une zone posée juste. C'est le seul arrondi de ce fichier (même règle que `ZoneDeDeploiement`) : une
## zone qu'on déplace au clic doit rester la zone qu'on voit.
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


## Les mêmes cases quand on connaît déjà le coin de la zone sur le plateau : c'est la porte du pont
## carte → mission, qui lit une carte HORS DE L'ARBRE — et une zone hors de l'arbre n'a pas de position globale.
##
## Il n'y a qu'une définition du rectangle, et c'est celle-ci : `cases()` n'est que « je lis mon coin, puis je
## demande le rectangle ». Une zone déplacée et une zone lue depuis le disque prennent donc les mêmes cases.
func cases_depuis(coin: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille_en_cases.y):
		for x in range(taille_en_cases.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## La taille d'une case de la carte : celle de sa première couche de tuiles, ou le défaut du projet.
func taille_de_case() -> Vector2i:
	var couche := _la_couche()
	if couche != null and couche.tile_set != null:
		return couche.tile_set.tile_size
	return TAILLE_DE_CASE_PAR_DEFAUT


## Le dessin : un carré de la couleur du type par case, et son nom au-dessus du rectangle — la zone ne dit pas si
## le passage est permis, elle le MONTRE par sa couleur.
##
## Un `_draw()` dessine en coordonnées locales : Godot applique ensuite le transform du nœud. `cases()`, elle,
## raisonne en coordonnées de carte (elle lit `global_position`) : on retire donc la position du nœud, et rien de
## plus (comme sur `ZoneDeDeploiement`, où l'ajouter la comptait deux fois).
func _draw() -> void:
	var cote := Vector2(taille_de_case())
	var teinte := couleur()
	var bord := Color(teinte.r, teinte.g, teinte.b, 1.0)
	for case in cases():
		var coin := Vector2(case) * cote - global_position
		draw_rect(Rect2(coin, cote), teinte, true)
		draw_rect(Rect2(coin, cote), bord, false, 1.0)
	_le_nom_du_type(cote)


## Le nom du type, au-dessus du rectangle : le seul endroit où l'auteur peut LIRE ce qu'il a posé sans cliquer sur
## le nœud pour ouvrir l'inspecteur.
##
## La police et le test de nullité comptent : un `_draw()` peut être appelé avant que le thème du projet existe,
## et `draw_string` sur une police nulle échouerait. Une zone sans nom ne dessine donc rien.
func _le_nom_du_type(cote: Vector2) -> void:
	var texte := nom_affiche()
	if texte.is_empty() or ThemeDB.fallback_font == null:
		return
	draw_string(
		ThemeDB.fallback_font,
		Vector2(2.0, -4.0),
		texte,
		HORIZONTAL_ALIGNMENT_LEFT,
		cote.x * maxi(1, taille_en_cases.x),
		11,
		Color(1.0, 1.0, 1.0, 0.9)
	)


## Une zone sans type ne peint rien, et l'éditeur le dit : c'est le seul défaut qu'on ne voit pas en la regardant
## (elle se dessine en brun, comme un terrain difficile).
func _get_configuration_warnings() -> PackedStringArray:
	if type_de_terrain == null:
		return PackedStringArray(["Cette zone ne peint rien : choisis un type de terrain."])
	return PackedStringArray()


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La couche de tuiles de la SCÈNE, la première trouvée depuis la racine : la zone n'a pas à savoir où l'auteur
## l'a rangée, seulement qu'une carte l'entoure.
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
