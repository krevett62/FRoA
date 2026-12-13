class_name DeploiementTactique
extends RefCounted

## ⭐⭐⭐ OÙ CHACUN SE TIENT EN ARRIVANT SUR LE PLATEAU (13 déc. 2026).
##
## Réponse de l'auteur : « leur distance actuelle décide de leur ligne de départ, avec une zone de déploiement
## et placement dans cette zone selon leur distance spécifiée ».
##
## ⭐⭐ LE PLATEAU EST COUPÉ EN QUATRE BANDES DE COLONNES, et c'est toute la règle :
##
##     [ la troupe ]   [ CLOSE ]   [ MEDIUM ]   [ LONG ]
##       bande 0         bande 1     bande 2      bande 3
##
## La troupe du joueur tient la première ; une créature se pose dans la bande de SA distance — un loup qui
## aime la mêlée (`Distance.CLOSE`) commence au contact de la troupe, un archer (`Distance.LONG`) à l'autre
## bout du plateau. ⭐ Le nombre de la distance EST le numéro de la bande : c'est l'énuméré qui décide, et
## personne n'a de table à tenir à jour.
##
## ⚠️ CE QU'IL NE FAIT PAS : il ne pose aucun décor et ne connaît AUCUNE règle de combat — ni les tours, ni
## les dégâts, ni les capacités. Il ne lit qu'une chose sur une créature, sa taille (`FicheEntite.gabarit`),
## et une chose sur un groupe, sa distance. Le reste est l'affaire du plateau et de la scène.

## Combien de bandes : celle de la troupe, puis une par valeur de `GameConstants.Distance` (CLOSE, MEDIUM,
## LONG). ⚠️ La dernière va jusqu'au bord du plateau : un plateau plus large que quatre quarts donne la place
## en trop au camp qui vient de loin, jamais à la troupe.
const NB_BANDES: int = 4


## ==============================================================================
## LES BANDES
## ==============================================================================

## LES BANDES DU PLATEAU, de gauche à droite : `bandes[i]` porte les deux bornes INCLUSES des colonnes de la
## bande i — `x` la première, `y` la dernière. La bande 0 est celle de la troupe du joueur.
##
## ⚠️ SUR UN PLATEAU ÉTROIT, LES DERNIÈRES BANDES SONT VIDES (bornes inversées, aucune colonne) : c'est
## `placer` qui rattrape alors une créature sans bande en la posant ailleurs, plutôt que de ne pas la poser.
static func bandes(plateau: PlateauTactique) -> Array[Vector2i]:
	# ⚠️ Division ENTIÈRE assumée, comme partout dans ce projet : un plateau de quatorze colonnes donne des
	# quarts de trois, et la dernière bande prend ce qui reste.
	@warning_ignore("integer_division")
	var quart: int = maxi(1, plateau.largeur / NB_BANDES)
	var liste: Array[Vector2i] = []
	for i in range(NB_BANDES):
		var debut := i * quart
		var fin := mini(plateau.largeur - 1, debut + quart - 1)
		if i == NB_BANDES - 1:
			fin = plateau.largeur - 1
		liste.append(Vector2i(debut, fin))
	return liste


## ==============================================================================
## LE PLACEMENT
## ==============================================================================

## POSE TOUT LE MONDE : la troupe dans la première bande, chaque groupe ennemi dans la sienne, au camp qui
## lui revient (`GameConstants.CampTactique` — c'est ce camp qui décidera qui traverse qui, voir PlateauTactique).
##
## Rend la liste des créatures qui n'ont PAS pu être posées, vide quand tout le monde est en place. ⚠️ Un
## appelant qui a quelque chose à en dire le dit : un combat ne se joue pas avec une créature restée dehors.
##
## ⭐ `graine` : 0 (le défaut) veut dire « au hasard », comme partout dans ce projet ; une graine donnée rend
## le placement REPRODUCTIBLE — ce dont un test a besoin, et ce qu'un joueur ne verra jamais.
##
## ⚠️ IL POSE CE QU'ON LUI DONNE, et rien d'autre : à l'appelant de ne passer que ceux qui se tiennent debout
## (l'écran de combat, lui, écarte les morts avant d'appeler — voir `FicheEntite.est_vivant`).
static func placer(
	plateau: PlateauTactique,
	equipe: Array[FicheEntite],
	groupes: Array[GroupeEnnemis],
	graine: int = 0
) -> Array[FicheEntite]:
	var hasard := RandomNumberGenerator.new()
	if graine == 0:
		hasard.randomize()
	else:
		hasard.seed = graine

	var restes: Array[FicheEntite] = []
	var bandes_du_plateau := bandes(plateau)

	for membre in equipe:
		if membre == null:
			continue
		var pose := _poser_dans(
			plateau, membre, bandes_du_plateau[0], GameConstants.CampTactique.HEROS, hasard
		)
		if not pose:
			restes.append(membre)

	for groupe in groupes:
		if groupe == null:
			continue
		# ⚠️ La distance du GROUPE, pas celle de la fiche : c'est la rencontre qui décide où elle place ses
		# créatures (la fiche ne donne que leur goût par défaut). Une valeur hors des trois connues retombe
		# sur CLOSE, comme le silence retombe toujours sur le plus simple.
		var bande := clampi(groupe.distance, 1, NB_BANDES - 1)
		for monstre in groupe.membres:
			if monstre == null:
				continue
			var pose := _poser_dans(
				plateau, monstre, bandes_du_plateau[bande], GameConstants.CampTactique.ENNEMIS, hasard
			)
			if not pose:
				restes.append(monstre)

	return restes


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## Pose UNE créature dans une bande : les places possibles y sont mélangées, et l'on prend la première qui
## est libre. Rend faux quand il n'y en a aucune.
##
## ⭐ L'ORDRE EST MÉLANGÉ UNE FOIS PUIS PARCOURU, plutôt que tiré au hasard à répétition : un tirage
## malchanceux ne peut donc pas laisser une créature dehors alors que le plateau a de la place.
##
## ⚠️ LA BANDE PLEINE, ON ESSAIE LE PLATEAU ENTIER avant de renoncer : une rencontre trop nombreuse pour son
## quart se répand sur l'arène au lieu de rester à la porte. Si vraiment il n'y a plus une case libre, la
## créature est rendue à l'appelant.
static func _poser_dans(
	plateau: PlateauTactique,
	creature: FicheEntite,
	bande: Vector2i,
	camp: int,
	hasard: RandomNumberGenerator
) -> bool:
	var taille := GameConstants.cases_du_gabarit(creature.gabarit)

	var dans_la_bande := _places_de_la_bande(plateau, bande, taille)
	_melanger(dans_la_bande, hasard)
	for place in dans_la_bande:
		if plateau.est_libre_pour(place, taille):
			return plateau.poser(creature, place, camp, taille)

	var partout := _places_de_la_bande(plateau, Vector2i(0, plateau.largeur - 1), taille)
	_melanger(partout, hasard)
	for place in partout:
		if plateau.est_libre_pour(place, taille):
			return plateau.poser(creature, place, camp, taille)

	return false


## Les origines où un corps de cette taille tient ENTIÈREMENT dans ces colonnes, et sur le plateau.
## ⚠️ Des bornes inversées (une bande vide) ne donnent aucune place, sans erreur : c'est le cas d'un plateau
## trop étroit pour quatre bandes.
static func _places_de_la_bande(plateau: PlateauTactique, bande: Vector2i, taille: Vector2i) -> Array[Vector2i]:
	var places: Array[Vector2i] = []
	for y in range(plateau.hauteur):
		for x in range(bande.x, bande.y + 1):
			var origine := Vector2i(x, y)
			if plateau.est_dans_la_carte_du_corps(origine, taille):
				places.append(origine)
	return places


## Mélange une liste sur place (Fisher-Yates) — avec LE hasard qu'on lui donne, jamais le hasard global :
## c'est ce qui rend un placement reproductible quand une graine est fournie.
static func _melanger(places: Array[Vector2i], hasard: RandomNumberGenerator) -> void:
	for i in range(places.size() - 1, 0, -1):
		var j := hasard.randi_range(0, i)
		var tampon := places[i]
		places[i] = places[j]
		places[j] = tampon
