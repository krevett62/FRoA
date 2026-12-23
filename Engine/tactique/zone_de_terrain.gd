@tool
class_name ZoneDeTerrain
extends Node2D

## ⭐⭐⭐⭐⭐ UNE ZONE DE TERRAIN PEINTE SUR UNE CARTE (23 déc. 2026).
##
## Demande de l'auteur : « étudier comment implémenter l'effet du terrain et une façon de le PEINDRE sur la carte »,
## puis son choix, entre une couche de tuiles et un nœud : « avec un noeud de zone c'est plus parlant pour moi je
## pense ». Ce nœud est ce pinceau.
##
## ⭐⭐⭐⭐⭐ ELLE EST LE PENDANT EXACT DE `ZoneDeDeploiement`, ET CE N'EST PAS UN HASARD : même dessin dans l'éditeur
## (`@tool`), même lecture (`cases()`, `cases_depuis(coin)`), même arrondi de rectangle, même taille de case lue sur
## la carte. Un auteur qui sait peindre une zone de déploiement sait donc peindre un marais — et
## `CarteStrategique` les lit de la même façon (voir `_ramasser_les_zones_de_terrain`).
##
## ⚠️⚠️ ELLE N'ÉCRIT RIEN ET NE CONTIENT AUCUNE RÈGLE : elle dit QUELLES CASES et QUEL TYPE, c'est tout. Le prix,
## l'interdit de passage et la couleur viennent de la fiche du type (`FicheTypeDeTerrain`) ; c'est le pont d'une
## carte qui les range dans un `FicheTerrainCombat.cases`, et ensuite le plateau les lit sans rien savoir d'une
## carte. Cette séparation est ce qui fait qu'une zone peinte et un terrain écrit à la main arrivent au moteur par
## la MÊME donnée.
##
## ⭐ ELLE SE DESSINE DE LA COULEUR DE SON TYPE, ET MONTRE SON NOM : c'est ce qui rend la peinture lisible d'un coup
## d'œil — deux verts ne se distinguent pas (une forêt d'un marais) —, et ce qu'on voit dans l'éditeur est ce qu'on
## jouera, puisque c'est cette même couleur que le plateau peint sous ses créatures.
##
## ⚠️ LA TAILLE D'UNE CASE SE LIT SUR LA CARTE, jamais en dur : la première couche de tuiles de la scène la donne
## (16 quand il n'y en a aucune). Une carte qui changerait d'échelle de tuiles ne doit pas déplacer ses zones.

## La taille d'une case quand la scène n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)

## ⭐⭐⭐⭐⭐ LE TYPE DE TERRAIN QU'ELLE PEINT : c'est lui qui porte tout — le nom, le prix du passage, qui a le droit
## d'y entrer, la couleur, et le décor de l'animation qui s'y joue. ⚠️ Laissé vide, la zone ne peint RIEN (le
## silence du projet) et se dessine en brun : c'est le signe qu'elle est à finir, pas une erreur.
@export var type_de_terrain: FicheTypeDeTerrain = null:
	set(valeur):
		type_de_terrain = valeur
		queue_redraw()

## LA TAILLE DE LA ZONE, EN CASES : ce que l'auteur règle, et qui se lit d'un coup d'œil dans l'inspecteur.
@export var taille_en_cases: Vector2i = Vector2i(1, 1):
	set(valeur):
		# ⚠️ Jamais zéro : une zone vide n'est pas une zone, et une taille négative n'a aucun sens sur une grille.
		taille_en_cases = Vector2i(maxi(1, valeur.x), maxi(1, valeur.y))
		queue_redraw()


## LA COULEUR DE LA ZONE : celle de son type, ou celle des terrains difficiles quand aucun type n'est choisi — le
## brun que l'écran employait déjà pour une case qui coûte cher.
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


## ⭐⭐⭐ LES CASES DE LA ZONE, DE HAUT EN BAS ET DE GAUCHE À DROITE — l'ordre de lecture du projet, celui qu'une
## carte et qu'un déploiement prennent tous les deux.
##
## ⚠️⚠️ ELLE SE CALE SUR LA CASE LA PLUS PROCHE : une zone posée à trois pixels de travers prend exactement les
## mêmes cases qu'une zone posée juste. C'est le seul arrondi de ce fichier, et il compte — une zone qu'on déplace
## au clic doit rester la zone qu'on voit (c'est la règle de `ZoneDeDeploiement`, mesurée là-bas).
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


## ⭐⭐⭐ LES MÊMES CASES, QUAND ON CONNAÎT DÉJÀ LE COIN DE LA ZONE SUR LE PLATEAU : c'est la porte du PONT
## CARTE → MISSION, qui lit une carte HORS DE L'ARBRE — et une zone hors de l'arbre n'a pas de position globale.
##
## ⚠️⚠️ IL N'Y A QU'UNE DÉFINITION DU RECTANGLE, ET C'EST CELLE-CI QUI LA PORTE AUSSI : `cases()` n'est que « je lis
## mon coin, puis je demande le rectangle ». Une zone qu'on déplace et une zone qu'on lit depuis le disque prennent
## donc exactement les mêmes cases.
func cases_depuis(coin: Vector2i) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for y in range(taille_en_cases.y):
		for x in range(taille_en_cases.x):
			liste.append(coin + Vector2i(x, y))
	return liste


## LA TAILLE D'UNE CASE DE LA CARTE : celle de sa première couche de tuiles, ou le défaut du projet.
func taille_de_case() -> Vector2i:
	var couche := _la_couche()
	if couche != null and couche.tile_set != null:
		return couche.tile_set.tile_size
	return TAILLE_DE_CASE_PAR_DEFAUT


## LE DESSIN : une case, un carré de la couleur du type, et son nom au-dessus du rectangle. ⚠️ C'est ce que
## l'auteur voit en peignant, et rien d'autre — la zone ne dit pas si le passage est permis, elle le MONTRE par sa
## couleur.
##
## ⚠️⚠️ UN `_draw()` DESSINE EN COORDONNÉES LOCALES : Godot applique ENSUITE le transform du nœud. `cases()`, elle,
## raisonne en coordonnées de CARTE (elle lit `global_position`). On retire donc la position du nœud, et rien de
## plus — c'est la correction mesurée sur `ZoneDeDeploiement`, où l'ajouter la comptait deux fois.
func _draw() -> void:
	var cote := Vector2(taille_de_case())
	var teinte := couleur()
	var bord := Color(teinte.r, teinte.g, teinte.b, 1.0)
	for case in cases():
		var coin := Vector2(case) * cote - global_position
		draw_rect(Rect2(coin, cote), teinte, true)
		draw_rect(Rect2(coin, cote), bord, false, 1.0)
	_le_nom_du_type(cote)


## LE NOM DU TYPE, AU-DESSUS DU RECTANGLE : c'est le seul endroit où l'auteur peut LIRE ce qu'il a posé sans cliquer
## sur le nœud pour ouvrir l'inspecteur.
##
## ⚠️⚠️ LA POLICE ET LE TEST DE NULLITÉ COMPTENT : un `_draw()` peut être appelé avant que le thème du projet existe
## (et il n'existe jamais dans un essai sans rendu), et `draw_string` sur une police nulle échouerait. Une zone sans
## nom ne dessine donc simplement rien — le silence, comme partout.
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


## ⚠️ UNE ZONE SANS TYPE NE PEINT RIEN, ET L'ÉDITEUR LE DIT : c'est le seul défaut qu'on ne voit pas en la regardant
## (elle se dessine en brun, comme un terrain difficile, et l'auteur pourrait croire qu'elle est finie).
func _get_configuration_warnings() -> PackedStringArray:
	if type_de_terrain == null:
		return PackedStringArray(["Cette zone ne peint rien : choisis un type de terrain."])
	return PackedStringArray()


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
