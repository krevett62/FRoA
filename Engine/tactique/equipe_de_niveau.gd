class_name EquipeDeNiveau
extends Node2D

## ⭐⭐⭐ L'ÉQUIPE DU JOUEUR SUR UNE CARTE (21 déc. 2026, demande de l'auteur) : ce que le NIVEAU accorde au joueur —
## une ZONE DE DÉPLOIEMENT (où il pose ses unités au début du combat) et des SLOTS (combien d'unités il peut y jouer).
##
## ⚠️⚠️ ELLE NE PORTE PAS LES UNITÉS DU JOUEUR, et c'est la règle du projet : les unités du joueur sont sa TROUPE — la
## partie, donc la sauvegarde — et un niveau ne fait que dire COMBIEN il en accepte et OÙ elles se posent. C'est
## exactement la séparation déjà en place du côté des ennemis : une carte donne des groupes, elle ne les possède pas.
##
## LE GESTE DE L'AUTEUR : sous ce nœud, une « Zone de déploiement » (`ZoneDeDeploiement`) et AUTANT DE NŒUDS D'UNITÉ
## qu'il veut de places — un par unité que le joueur peut jouer sur ce niveau. Un seul slot, une seule unité.
##
## ⭐ UN SLOT PEUT AUSSI PORTER QUELQU'UN (`modele` rempli) : c'est alors une unité que le niveau PRÊTE, déjà là au
## premier tour (un allié de scénario) — et elle ne coûte rien à la troupe, comme toute unité de mission.
## Vide, un slot ne compte que par sa présence : il dit « une place de plus », il ne joue personne.
##
## ⚠️ ON TROUVE PAR LE TYPE, JAMAIS PAR LE NOM DE L'AUTEUR : il renomme ses nœuds comme il l'entend, et rien ici ne
## doit en dépendre. C'est la règle du projet (voir `UniteStrategique.recueillir`).


## COMBIEN D'UNITÉS LE JOUEUR PEUT ALIGNER ICI : le nombre de slots posés sous ce nœud, et rien d'autre. Il n'y a donc
## aucun compte à tenir à jour dans un champ : ajouter un nœud, c'est ajouter une place.
func nombre_de_slots() -> int:
	return slots().size()


## LES SLOTS, DANS L'ORDRE DE L'ARBRE : le premier posé est le premier joué, comme partout dans ce projet.
func slots() -> Array[UniteStrategique]:
	var liste: Array[UniteStrategique] = []
	for enfant in get_children():
		if enfant is UniteStrategique:
			liste.append(enfant)
	return liste


## LES UNITÉS QUE LE NIVEAU PRÊTE : celles des slots qui portent VRAIMENT un modèle, dans l'ordre de l'arbre.
## ⚠️ Un slot vide ne donne rien — il compte, il ne joue pas — et une unité prêtée est une COPIE du modèle (c'est
## `UniteStrategique.unite()` qui la fabrique, avec ses règles : modèle jamais touché, montée muette).
func unites_remplies() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for slot in slots():
		var unite := slot.unite()
		if unite != null:
			liste.append(unite)
	return liste


## LA ZONE DE DÉPLOIEMENT DE CE NIVEAU (la première trouvée), ou null quand il n'en déclare aucune — le déploiement
## retombe alors sur la règle du jeu, les quatre bandes de `DeploiementTactique`, qui reste la règle par défaut.
func zone() -> ZoneDeDeploiement:
	for enfant in get_children():
		if enfant is ZoneDeDeploiement:
			return enfant
	return null


## ⭐⭐⭐ OÙ LE JOUEUR POSE SES UNITÉS, DANS L'ORDRE DE LECTURE : c'est ce que `DeploiementTactique.poser_aux_points()`
## prend, et une liste VIDE veut dire « je ne dis rien » — le moteur déploie alors par bandes, comme il l'a toujours
## fait. Un niveau sans zone reste donc un niveau jouable.
func cases_de_deploiement() -> Array[Vector2i]:
	var declaree := zone()
	if declaree == null:
		var vide: Array[Vector2i] = []
		return vide
	return declaree.cases()
