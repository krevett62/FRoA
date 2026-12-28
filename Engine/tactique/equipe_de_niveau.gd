class_name EquipeDeNiveau
extends Node2D

## L'équipe du joueur sur une carte : ce que le NIVEAU accorde au joueur — une ZONE DE DÉPLOIEMENT (où il pose
## ses unités au début du combat) et des SLOTS (combien d'unités il peut y jouer).
##
## Elle ne porte PAS les unités du joueur : elles sont sa TROUPE — la partie, donc la sauvegarde — et un niveau
## ne fait que dire COMBIEN il en accepte et OÙ elles se posent, comme une carte donne des groupes d'ennemis
## sans les posséder.
##
## Sous ce nœud : une « Zone de déploiement » (`ZoneDeDeploiement`) et autant de nœuds d'unité qu'il veut de
## places. Un slot PEUT AUSSI PORTER QUELQU'UN (`modele` rempli) : c'est alors une unité que le niveau PRÊTE,
## déjà là au premier tour (un allié de scénario), qui ne coûte rien à la troupe ; vide, un slot ne compte que
## par sa présence. On trouve par le TYPE, jamais par le nom du nœud (voir `UniteStrategique.recueillir`).


## Combien d'unités le joueur peut aligner ici : le nombre de slots posés sous ce nœud. Aucun compte à tenir
## dans un champ : ajouter un nœud, c'est ajouter une place.
func nombre_de_slots() -> int:
	return slots().size()


## Les slots, dans l'ordre de l'arbre : le premier posé est le premier joué.
func slots() -> Array[UniteStrategique]:
	var liste: Array[UniteStrategique] = []
	for enfant in get_children():
		if enfant is UniteStrategique:
			liste.append(enfant)
	return liste


## Les unités que le niveau prête : celles des slots qui portent VRAIMENT un modèle, dans l'ordre de l'arbre.
## Un slot vide ne donne rien (il compte, il ne joue pas), et une unité prêtée est une COPIE du modèle fabriquée
## par `UniteStrategique.unite()` (modèle jamais touché, montée muette).
func unites_remplies() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for slot in slots():
		var unite := slot.unite()
		if unite != null:
			liste.append(unite)
	return liste


## La zone de déploiement de ce niveau (la première trouvée), ou null quand il n'en déclare aucune : le
## déploiement retombe alors sur la règle du jeu, les quatre bandes de `DeploiementTactique`.
func zone() -> ZoneDeDeploiement:
	for enfant in get_children():
		if enfant is ZoneDeDeploiement:
			return enfant
	return null


## Où le joueur pose ses unités, dans l'ordre de lecture : ce que `DeploiementTactique.poser_aux_points()` prend.
## Une liste VIDE veut dire « je ne dis rien » : le moteur déploie alors par bandes, et un niveau sans zone
## reste donc jouable.
func cases_de_deploiement() -> Array[Vector2i]:
	var declaree := zone()
	if declaree == null:
		var vide: Array[Vector2i] = []
		return vide
	return declaree.cases()
