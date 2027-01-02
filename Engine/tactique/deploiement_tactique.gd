class_name DeploiementTactique
extends RefCounted

## Où chacun se tient en arrivant sur le plateau.
##
## Le plateau est coupé en quatre bandes de colonnes, et c'est toute la règle :
##
##     [ la troupe ]   [ CLOSE ]   [ MEDIUM ]   [ LONG ]
##       bande 0         bande 1     bande 2      bande 3
##
## La troupe du joueur tient la première ; une créature se pose dans la bande de SA distance — un loup qui
## aime la mêlée (`Distance.CLOSE`) commence au contact de la troupe, un archer (`Distance.LONG`) à l'autre
## bout du plateau. Le nombre de la distance EST le numéro de la bande.
##
## Il ne pose aucun décor et ne connaît aucune règle de combat : il ne lit que `FicheEntite.gabarit` sur une
## créature et la distance d'un groupe.

## Combien de bandes : celle de la troupe, puis une par valeur de `GameConstants.Distance`. La dernière va
## jusqu'au bord du plateau : un plateau plus large que quatre quarts donne la place en trop au camp qui
## vient de loin, jamais à la troupe.
const NB_BANDES: int = 4


## ==============================================================================
## LES BANDES
## ==============================================================================

## Bandes du plateau, de gauche à droite : `bandes[i]` porte les deux bornes INCLUSES des colonnes de la
## bande i — `x` la première, `y` la dernière. La bande 0 est celle de la troupe du joueur.
##
## Sur un plateau étroit, les dernières bandes sont vides (bornes inversées, aucune colonne) : `placer`
## rattrape alors la créature sans bande en la posant ailleurs.
static func bandes(plateau: PlateauTactique) -> Array[Vector2i]:
	# Division ENTIÈRE assumée : un plateau de quatorze colonnes donne des quarts de trois, et la dernière
	# bande prend ce qui reste.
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

## Pose tout le monde : la troupe dans la première bande, chaque groupe ennemi dans la sienne, au camp qui
## lui revient (`GameConstants.CampTactique` — c'est ce camp qui décide qui traverse qui, voir
## `PlateauTactique`).
##
## Rend la liste des créatures qui n'ont PAS pu être posées, vide quand tout le monde est en place.
##
## `graine` : 0 (le défaut) veut dire « au hasard », comme partout dans ce projet ; une graine donnée rend
## le placement reproductible.
##
## Il pose ce qu'on lui donne : à l'appelant d'écarter les morts avant d'appeler (voir
## `FicheEntite.est_vivant`).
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
		# La distance du GROUPE, pas celle de la fiche : c'est la rencontre qui décide où elle place ses
		# créatures. Une valeur hors des trois connues retombe sur CLOSE.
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


## Pose les créatures d'un groupe aux points que la mission donne : le plan se lit dans l'ordre, la i-ème
## créature sur la i-ème case. Une case de trop est ignorée, une créature de trop est rendue à l'appelant.
##
## Rend les créatures qu'elle n'a pas pu poser (case absente du plan, hors carte, sur un mur, déjà prise) :
## c'est l'appelant qui les reprend par zone — voir `placer_un_camp`, qui enchaîne les deux.
static func poser_aux_points(
	plateau: PlateauTactique,
	membres: Array[FicheEntite],
	points: Array[Vector2i],
	camp: int
) -> Array[FicheEntite]:
	var restes: Array[FicheEntite] = []
	for i in range(membres.size()):
		var membre := membres[i]
		if membre == null:
			continue
		if i >= points.size():
			restes.append(membre)
			continue
		var point := points[i]
		# C'est la taille du corps qui décide : un grand corps ne tient pas sur une case libre si ses voisines
		# sont prises (voir `PlateauTactique.est_libre_pour`). On demande donc la place ET la pose, cette
		# dernière rejouant le contrôle des bords.
		var taille := GameConstants.cases_du_gabarit(membre.gabarit)
		# Deux questions, dans cet ordre : la place est-elle libre (murs, corps — la seule que le plateau
		# puisse répondre d'un corps qu'il ne connaît pas encore), puis la pose, qui juge le TERRAIN avec la
		# classe et la race de la créature. Voir `_poser_sur`.
		if not plateau.est_place_libre(point, taille) or not _poser_sur(plateau, membre, point, camp, taille):
			restes.append(membre)
	return restes


## Pose une créature avec tout ce que le plateau a besoin de savoir d'elle : sa place, son camp, sa taille,
## sa CLASSE, sa RACE, son VOL et sa NAGE. Seul endroit du fichier qui appelle `poser`, pour qu'aucun appel
## n'oublie ces quatre traits ; la traduction vit dans `ReglesTactiques`, le plateau ne lit aucune fiche.
##
## Le terrain est jugé APRÈS la pose : le plateau ne connaît la classe et la race d'un corps qu'au moment où
## on le pose, donc une question posée avant refuserait le bois sacré à l'elfe comme au gobelin. On pose, on
## demande la vraie question, et on retire le corps si la réponse est non. La place doit avoir été reconnue
## libre juste avant (`est_place_libre`), sinon le retrait effacerait l'occupant de la case.
static func _poser_sur(
	plateau: PlateauTactique,
	creature: FicheEntite,
	place: Vector2i,
	camp: int,
	taille: Vector2i
) -> bool:
	if not plateau.poser(
		creature, place, camp, taille,
		ReglesTactiques.classe(creature), ReglesTactiques.race(creature),
		ReglesTactiques.can_fly(creature), ReglesTactiques.can_swim(creature)
	):
		return false
	if plateau.est_libre_pour(place, taille, creature):
		return true
	plateau.retirer(creature)
	return false


## Le placement d'un camp de mission : les points d'abord, la zone pour ceux qui n'ont pas pu — c'est ce
## qu'appelle un combat de mission (voir `CombatTactical`).
##
## `bande` est la zone de repli : 0 est celle de la troupe du joueur, et un camp d'en face prend la bande de sa
## distance (voir `bandes`). `zone` : les cases de la zone dessinée par la mission pour ce camp ; vide, on
## retombe sur la bande.
##
## Rend les créatures restées dehors, qui doivent être ZÉRO sur un plateau qui a de la place.
static func placer_un_camp(
	plateau: PlateauTactique,
	membres: Array[FicheEntite],
	points: Array[Vector2i],
	camp: int,
	bande: int = 0,
	graine: int = 0,
	zone: Array[Vector2i] = []
) -> Array[FicheEntite]:
	var restes := poser_aux_points(plateau, membres, points, camp)
	if restes.is_empty():
		return restes
	# La zone de la mission avant la bande : la i-ème créature restante sur la i-ème case de la zone, dans
	# l'ordre de lecture. Même enchaînement que pour les points : une case impossible laisse la créature
	# suivante à sa propre case, et une zone PLEINE renvoie à la bande.
	if not zone.is_empty():
		restes = poser_aux_points(plateau, restes, zone, camp)
		if restes.is_empty():
			return restes
	# Le hasard du repli suit la MÊME convention que `placer` : graine 0 = au hasard, une graine = reproductible.
	var hasard := RandomNumberGenerator.new()
	if graine == 0:
		hasard.randomize()
	else:
		hasard.seed = graine
	var bandes_du_plateau := bandes(plateau)
	# Nommée « bande de repli » et non « zone » : `placer_un_camp` reçoit aussi les cases d'une zone dessinée,
	# deux choses différentes ne peuvent pas porter le même mot.
	var bande_du_repli: Vector2i = bandes_du_plateau[clampi(bande, 0, bandes_du_plateau.size() - 1)]
	var encore_dehors: Array[FicheEntite] = []
	for membre in restes:
		if not _poser_dans(plateau, membre, bande_du_repli, camp, hasard):
			encore_dehors.append(membre)
	return encore_dehors


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================
## Pose UNE créature dans une bande : les places possibles y sont mélangées et l'on prend la première qui
## est libre. Rend faux quand il n'y en a aucune.
##
## L'ordre est mélangé une fois puis parcouru, plutôt que tiré au hasard à répétition : un tirage malchanceux
## ne peut pas laisser une créature dehors alors que le plateau a de la place.
##
## La bande pleine, on essaie le plateau entier avant de renoncer ; s'il n'y a plus une case libre, la
## créature est rendue à l'appelant.
static func _poser_dans(
	plateau: PlateauTactique,
	creature: FicheEntite,
	bande: Vector2i,
	camp: int,
	hasard: RandomNumberGenerator
) -> bool:
	var taille := GameConstants.cases_du_gabarit(creature.gabarit)

	# La question de place, et elle seule, ici : `est_place_libre` dit « personne, et pas de mur » — tout ce
	# qu'un corps pas encore posé peut obtenir du plateau, puisque sa classe et sa race ne lui sont dites qu'à
	# la pose. Le terrain se juge dans la pose (`_poser_sur`), avec la vraie créature.
	var dans_la_bande := _places_de_la_bande(plateau, bande, taille)
	_melanger(dans_la_bande, hasard)
	for place in dans_la_bande:
		if plateau.est_place_libre(place, taille):
			return _poser_sur(plateau, creature, place, camp, taille)

	var partout := _places_de_la_bande(plateau, Vector2i(0, plateau.largeur - 1), taille)
	_melanger(partout, hasard)
	for place in partout:
		if plateau.est_place_libre(place, taille):
			return _poser_sur(plateau, creature, place, camp, taille)

	return false


## Les origines où un corps de cette taille tient ENTIÈREMENT dans ces colonnes, et sur le plateau.
## Des bornes inversées (une bande vide) ne donnent aucune place, sans erreur : cas d'un plateau trop étroit
## pour quatre bandes.
static func _places_de_la_bande(plateau: PlateauTactique, bande: Vector2i, taille: Vector2i) -> Array[Vector2i]:
	var places: Array[Vector2i] = []
	for y in range(plateau.hauteur):
		for x in range(bande.x, bande.y + 1):
			var origine := Vector2i(x, y)
			if plateau.est_dans_la_carte_du_corps(origine, taille):
				places.append(origine)
	return places


## Mélange une liste sur place (Fisher-Yates) avec le hasard qu'on lui donne, jamais le hasard global : c'est
## ce qui rend un placement reproductible quand une graine est fournie.
static func _melanger(places: Array[Vector2i], hasard: RandomNumberGenerator) -> void:
	for i in range(places.size() - 1, 0, -1):
		var j := hasard.randi_range(0, i)
		var tampon := places[i]
		places[i] = places[j]
		places[j] = tampon
