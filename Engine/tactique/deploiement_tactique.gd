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


## ⭐⭐⭐ POSER LES CRÉATURES D'UN GROUPE AUX POINTS QUE LA MISSION DONNE (21 déc. 2026) — la seconde façon de
## l'auteur : « soit une zone déterminée, soit un placement déjà manuel (pour les ennemis) sur des points de la map ».
##
## ⚠️⚠️ ELLE NE REMPLACE PAS LE DÉPLOIEMENT PAR ZONE, ELLE LE PRÉCÈDE : elle rend les créatures qu'elle n'a PAS pu
## poser (case absente du plan, hors carte, sur un mur, déjà prise) et c'est l'appelant qui les reprend par zone —
## voir `placer_un_camp`, qui enchaîne les deux. Un plan d'auteur qui se trompe ne laisse donc personne à la porte.
##
## ⚠️ LE PLAN SE LIT DANS L'ORDRE : la i-ème créature sur la i-ème case. Une case de trop est ignorée (il y a moins
## de créatures que de points), une créature de trop est rendue au déploiement par zone.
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
		# ⚠️ C'EST LA TAILLE DU CORPS QUI DÉCIDE, comme partout sur ce plateau : un grand corps ne tient pas sur une
		# case libre si ses voisines sont prises (voir `PlateauTactique.est_libre_pour`). On demande donc les deux :
		# la place ET la pose — la seconde rejoue le contrôle des bords, et un plan qui déborde ne passe pas.
		var taille := GameConstants.cases_du_gabarit(membre.gabarit)
		# ⚠️ DEUX QUESTIONS, DANS CET ORDRE : la place est-elle libre (murs, corps — la seule que le plateau puisse
		# répondre d'un corps qu'il ne connaît pas encore), puis la pose, qui juge le TERRAIN avec la classe et la
		# race de la créature. Voir `_poser_sur`.
		if not plateau.est_place_libre(point, taille) or not _poser_sur(plateau, membre, point, camp, taille):
			restes.append(membre)
	return restes


## ⭐⭐⭐⭐⭐ POSER UNE CRÉATURE, AVEC TOUT CE QUE LE PLATEAU A BESOIN DE SAVOIR D'ELLE (23 déc. 2026) : sa place, son
## camp, sa taille, sa CLASSE et sa RACE. C'est le seul endroit de ce fichier qui appelle `poser`, et c'est voulu :
## une classe oubliée à un seul des appels rendrait un héros incapable d'entrer là où il a le droit d'aller.
##
## ⚠️⚠️ LA TRADUCTION VIT DANS `ReglesTactiques`, comme pour la taille : le plateau ne lit aucune fiche, il range
## ce qu'on lui dit (voir sa doctrine en tête de `PlateauTactique`).
##
## ⭐⭐⭐⭐⭐ ET C'EST ICI QUE LE TERRAIN EST JUGÉ, APRÈS LA POSE ET NON AVANT (23 déc. 2026, réponse de l'auteur : « on
## peut imaginer une unité "volante" au dessus de l'eau d'une montagne inaccessible aux autres ») : le plateau ne
## connaît la classe et la race d'un corps qu'au moment où on le lui pose, donc une question posée AVANT la pose ne
## peut pas dire si un terrain lui est ouvert — elle refuserait le bois sacré à l'elfe comme au gobelin. On pose
## donc, PUIS on demande la vraie question ; et si la réponse est non, on retire le corps.
##
## ⚠️⚠️ LA POSE INTERMÉDIAIRE EST SANS DANGER, ET ELLE A UNE CONDITION : la place doit avoir été reconnue LIBRE
## juste avant (`est_place_libre`), sans quoi poser écraserait l'occupant de la case — et le retrait qui suit
## l'effacerait pour de bon. Les deux appels de ce fichier font donc exactement ça, dans cet ordre.
## ⭐ Rien d'autre ne regarde le plateau entre les deux : ce fichier n'a ni attente ni signal.
static func _poser_sur(
	plateau: PlateauTactique,
	creature: FicheEntite,
	place: Vector2i,
	camp: int,
	taille: Vector2i
) -> bool:
	if not plateau.poser(
		creature, place, camp, taille, ReglesTactiques.classe(creature), ReglesTactiques.race(creature)
	):
		return false
	if plateau.est_libre_pour(place, taille, creature):
		return true
	plateau.retirer(creature)
	return false


## ⭐⭐⭐ LE PLACEMENT D'UN CAMP DE MISSION : LES POINTS D'ABORD, LA ZONE POUR CEUX QUI N'ONT PAS PU — les DEUX
## façons de l'auteur dans un seul appel, et c'est ce qu'un combat de mission appelle (voir `CombatTactical`).
##
## `bande` est la zone de repli : 0 est celle de la troupe du joueur, et un camp d'en face prend la bande de sa
## distance (voir `bandes`). Rend les créatures restées dehors — qui doivent être ZÉRO sur un plateau qui a de la
## place, et qu'un combat doit ANNONCER plutôt que de les cacher.
##
## ⭐⭐⭐ `zone` : les cases de la ZONE DESSINÉE par la mission pour ce camp, s'il y en a une (21 déc. 2026, demande de
## l'auteur : « mode stratégique : […] déploiement par zones (il faut du coup rajouter une zone ennemie comme on a fait
## pour la zone équipe) »). Vide, on retombe sur la bande — la règle d'hier, intacte.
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
	# ⭐⭐⭐ LA ZONE DE LA MISSION AVANT LA BANDE (21 déc. 2026) : quand la carte DESSINE la zone de ce camp, c'est elle
	# qui recueille ceux qui n'ont pas pu prendre leur case peinte — la i-ème créature restante sur la i-ème case de la
	# zone, dans l'ordre de lecture. ⚠️ C'est le MÊME enchaînement que pour les points : une case impossible (mur, déjà
	# prise) laisse la créature suivante à sa propre case, et une zone PLEINE renvoie à la bande — personne ne reste
	# jamais à la porte.
	if not zone.is_empty():
		restes = poser_aux_points(plateau, restes, zone, camp)
		if restes.is_empty():
			return restes
	# ⚠️ Le hasard du repli suit la MÊME convention que `placer` : graine 0 = au hasard, une graine = reproductible.
	var hasard := RandomNumberGenerator.new()
	if graine == 0:
		hasard.randomize()
	else:
		hasard.seed = graine
	var bandes_du_plateau := bandes(plateau)
	# ⚠️ ELLE S'APPELLE « BANDE DE REPLI » ET NON « ZONE » (21 déc. 2026) : depuis que `placer_un_camp` reçoit AUSSI les
	# cases d'une zone dessinée, deux choses différentes portaient le même mot — et le compilateur l'a dit.
	var bande_du_repli: Vector2i = bandes_du_plateau[clampi(bande, 0, bandes_du_plateau.size() - 1)]
	var encore_dehors: Array[FicheEntite] = []
	for membre in restes:
		if not _poser_dans(plateau, membre, bande_du_repli, camp, hasard):
			encore_dehors.append(membre)
	return encore_dehors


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

	# ⚠️⚠️ LA QUESTION DE PLACE, ET ELLE SEULE, ICI (23 déc. 2026) : `est_place_libre` dit « personne, et pas de
	# mur » — c'est tout ce qu'un corps PAS ENCORE POSÉ peut obtenir du plateau, puisque sa classe et sa race ne
	# lui seront dites qu'à la pose. ⭐ Le terrain, lui, se juge DANS la pose (`_poser_sur`), avec la vraie créature :
	# c'est ce qui permet à une unité volante de se poser sur une eau que les autres contournent, sans qu'aucune
	# règle soit écrite deux fois.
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
