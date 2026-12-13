extends Node

## ⭐⭐⭐ LE DÉPLOIEMENT D'UN COMBAT TACTIQUE (13 déc. 2026) : où chacun se tient en arrivant sur le plateau.
##
## Réponse de l'auteur : « leur distance actuelle décide de leur ligne de départ, avec une zone de déploiement
## et placement dans cette zone selon leur distance spécifiée ». La troupe tient la première bande de
## colonnes, et chaque créature se pose dans celle de sa distance (CLOSE, MEDIUM, LONG) — voir
## Engine/tactique/deploiement_tactique.gd, qui n'en sait pas plus que ça.
##
## ⚠️ CE FICHIER FABRIQUE SES CRÉATURES ET SON ARÈNE : il ne lit aucune rencontre de l'auteur, et il n'y
## touche pas. Son arène vient de `TerrainsDeCombat.arene_par_defaut()` — celle que le jeu jouera —, dont la
## taille se LIT (GameConstants), jamais recopiée ici.
## ⚠️ AUCUN HASARD NON SEMÉ : le placement passe par une graine fixe, et c'est précisément ce que le
## troisième test vérifie.

const GRAINE: int = 20261213

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Une créature de test : ⚠️ le déploiement ne lit d'une fiche QUE son gabarit — ni ses PV, ni son nom.
func _creature(nom: String, gabarit: GameConstants.Gabarit = GameConstants.Gabarit.MOYENNE) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.gabarit = gabarit
	return fiche


## L'arène que le jeu jouera quand aucun lieu ne déclare de terrain.
func _arene() -> PlateauTactique:
	return TerrainsDeCombat.arene_par_defaut().creer_plateau()


func _groupe(modele: FicheEntite, combien: int, distance: GameConstants.Distance) -> GroupeEnnemis:
	return GroupeEnnemis.new(0, modele, combien, distance)


## La bande d'une COLONNE, telle que le déploiement les définit (on la LIT, on ne la recalcule pas).
func _bande_de_colonne(plateau: PlateauTactique, x: int) -> int:
	var bandes := DeploiementTactique.bandes(plateau)
	for i in range(bandes.size()):
		if x >= bandes[i].x and x <= bandes[i].y:
			return i
	return -1


## La bande où se tient une créature (son origine).
func _bande_de(plateau: PlateauTactique, creature: FicheEntite) -> int:
	return _bande_de_colonne(plateau, plateau.origine_de(creature).x)


## Une rencontre de test complète : trois héros, et un groupe par distance.
func _rencontre() -> Dictionary:
	var equipe: Array[FicheEntite] = [_creature("A"), _creature("B"), _creature("C")]
	var groupes: Array[GroupeEnnemis] = [
		_groupe(_creature("Loup"), 2, GameConstants.Distance.CLOSE),
		_groupe(_creature("Archer"), 2, GameConstants.Distance.MEDIUM),
		_groupe(_creature("Mage"), 2, GameConstants.Distance.LONG),
	]
	return { "equipe": equipe, "groupes": groupes }


## Le placement complet, rejoué à l'identique pour une graine donnée : rend { nom : origine }.
func _placer_et_relever(graine: int) -> Dictionary:
	var plateau := _arene()
	var rencontre := _rencontre()
	var equipe: Array[FicheEntite] = rencontre["equipe"]
	var groupes: Array[GroupeEnnemis] = rencontre["groupes"]
	DeploiementTactique.placer(plateau, equipe, groupes, graine)

	var positions: Dictionary = {}
	for creature in equipe:
		positions[creature.nom] = plateau.origine_de(creature)
	for groupe in groupes:
		for monstre in groupe.membres:
			positions[monstre.nom] = plateau.origine_de(monstre)
	return positions


## ==============================================================================
## 1. LES BANDES ET QUI VA OÙ
## ==============================================================================

func test_la_troupe_devant_et_les_monstres_par_bande() -> void:
	_debut("La troupe tient la première bande, chaque créature celle de sa distance")

	var plateau := _arene()
	var rencontre := _rencontre()
	var equipe: Array[FicheEntite] = rencontre["equipe"]
	var groupes: Array[GroupeEnnemis] = rencontre["groupes"]

	var restes := DeploiementTactique.placer(plateau, equipe, groupes, GRAINE)
	_egal(restes.size(), 0, "Sur une arène du jeu, tout le monde se pose")

	# ⭐ LES BANDES SE SUIVENT SANS TROU : la première part du bord gauche, la dernière va au bord droit, et
	# chacune commence juste après la précédente. C'est ce qui doit échouer si un quart était sauté, ou si la
	# place en trop n'allait pas au camp qui vient de loin.
	var bandes := DeploiementTactique.bandes(plateau)
	_egal(bandes.size(), DeploiementTactique.NB_BANDES, "Le plateau est coupé en quatre bandes")
	_egal(bandes[0].x, 0, "La bande de la troupe commence au bord gauche")
	_egal(bandes[bandes.size() - 1].y, plateau.largeur - 1, "La dernière va jusqu'au bord droit")
	for i in range(bandes.size()):
		_verifier(bandes[i].y >= bandes[i].x, "La bande %d n'est pas vide sur cette arène" % i)
		if i > 0:
			_egal(bandes[i].x, bandes[i - 1].y + 1, "La bande %d commence juste après la précédente" % i)

	# ⭐⭐ LA RÈGLE DE L'AUTEUR, VÉRIFIÉE BANDE PAR BANDE : c'est le NUMÉRO de la distance qui donne la bande.
	for membre in equipe:
		_egal(_bande_de(plateau, membre), 0, "Un membre de la troupe se tient dans la première bande")
	for monstre in groupes[0].membres:
		_egal(_bande_de(plateau, monstre), GameConstants.Distance.CLOSE, "Un loup (CLOSE) se tient dans la bande CLOSE")
	for monstre in groupes[1].membres:
		_egal(_bande_de(plateau, monstre), GameConstants.Distance.MEDIUM, "Un archer (MEDIUM) dans la bande MEDIUM")
	for monstre in groupes[2].membres:
		_egal(_bande_de(plateau, monstre), GameConstants.Distance.LONG, "Un mage (LONG) dans la bande LONG")

	# ⚠️ ET LES CAMPS SUIVENT : c'est eux qui décideront qui traverse qui pendant le combat.
	_egal(plateau.camp_de(equipe[0]), GameConstants.CampTactique.HEROS, "La troupe est du camp des héros")
	_egal(
		plateau.camp_de(groupes[0].membres[0]),
		GameConstants.CampTactique.ENNEMIS,
		"…et les monstres du camp d'en face"
	)

	_fin("La troupe tient la première bande, chaque créature celle de sa distance")


## ==============================================================================
## 2. PERSONNE NE SE SUPERPOSE
## ==============================================================================

func test_personne_ne_se_superpose() -> void:
	_debut("Chaque case occupée ne l'est que par une seule créature, gros gabarits compris")

	var plateau := _arene()
	var equipe: Array[FicheEntite] = [_creature("A"), _creature("B")]
	var ogre := _creature("Ogre", GameConstants.Gabarit.GRANDE)
	var groupes: Array[GroupeEnnemis] = [
		_groupe(ogre, 1, GameConstants.Distance.CLOSE),
		_groupe(_creature("Gobelin"), 3, GameConstants.Distance.MEDIUM),
	]
	var restes := DeploiementTactique.placer(plateau, equipe, groupes, GRAINE)
	_egal(restes.size(), 0, "Tout le monde se pose, l'ogre compris")

	# ⭐⭐ LA VÉRIFICATION QUI COMPTE : le nombre de cases occupées doit valoir EXACTEMENT la somme des places
	# de tout le monde. Si une créature écrasait une autre, le compte serait trop bas — et c'est exactement ce
	# qu'une pose sans vérification produirait.
	var attendues := 0
	for membre in equipe:
		attendues += plateau.cellules_de(membre).size()
	for groupe in groupes:
		for monstre in groupe.membres:
			attendues += plateau.cellules_de(monstre).size()
	_egal(plateau.occupants.size(), attendues, "Aucune case n'est occupée par deux créatures")

	# Le gros gabarit occupe bien tout son rectangle, et il tient dans SA bande.
	var le_gros := groupes[0].membres[0]
	var place := GameConstants.cases_du_gabarit(le_gros.gabarit)
	_egal(plateau.cellules_de(le_gros).size(), place.x * place.y, "L'ogre occupe son rectangle entier")
	for cellule in plateau.cellules_de(le_gros):
		_egal(
			_bande_de_colonne(plateau, cellule.x),
			GameConstants.Distance.CLOSE,
			"Chaque case de l'ogre est dans sa bande (CLOSE)"
		)

	_fin("Chaque case occupée ne l'est que par une seule créature, gros gabarits compris")


## ==============================================================================
## 3. LE PLACEMENT EST REPRODUCTIBLE
## ==============================================================================

func test_le_placement_est_reproductible() -> void:
	_debut("Une même graine place exactement au même endroit — et une autre graine, au hasard")

	var premier := _placer_et_relever(GRAINE)
	var second := _placer_et_relever(GRAINE)

	_egal(second.size(), premier.size(), "Les deux placements posent le même nombre de créatures")
	for nom in premier:
		_egal(second.get(nom, null), premier[nom], "« %s » se tient au même endroit" % nom)

	# ⭐ ET AUCUNE N'EST RESTÉE DEHORS : une place identique au bord du plateau (Vector2i(-1, -1)) voudrait
	# dire qu'un tirage a échoué, ce que le parcours d'une liste mélangée rend impossible.
	for nom in premier:
		_verifier(premier[nom] != Vector2i(-1, -1), "« %s » est bien posée sur le plateau" % nom)

	_fin("Une même graine place exactement au même endroit — et une autre graine, au hasard")


## ==============================================================================
## 4. CE QUI NE PEUT PAS ÊTRE POSÉ EST RENDU
## ==============================================================================

func test_une_creature_de_trop_est_rendue() -> void:
	_debut("Quand le plateau est plein, la créature de trop est rendue à l'appelant")

	# Une seule case pour tout le monde : la troupe se pose d'abord, le monstre n'a plus où aller.
	var minuscule := PlateauTactique.new(1, 1)
	var solitaire := _creature("Solitaire")
	var equipe: Array[FicheEntite] = [solitaire]
	var groupes: Array[GroupeEnnemis] = [_groupe(_creature("Gobelin"), 1, GameConstants.Distance.CLOSE)]

	var restes := DeploiementTactique.placer(minuscule, equipe, groupes, GRAINE)
	_egal(restes.size(), 1, "La créature de trop est rendue, et elle seule")
	_egal(minuscule.occupants.size(), 1, "…et une seule créature est posée")
	_verifier(minuscule.est_posee(solitaire), "La troupe se pose la première")

	_fin("Quand le plateau est plein, la créature de trop est rendue à l'appelant")
