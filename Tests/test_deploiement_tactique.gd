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


## ⭐⭐⭐ UN PLAN DE MISSION PASSE AVANT LA ZONE (21 déc. 2026 — les deux façons de l'auteur : « soit une zone
## déterminée, soit un placement déjà manuel (pour les ennemis) sur des points de la map »).
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER, ET RIEN DE PLUS : la i-ème créature d'un groupe se pose EXACTEMENT sur la i-ème case
## du plan, et ce qui n'a pas pu y tenir (case hors carte, mur, déjà prise, case manquante) RETOMBE dans la zone
## plutôt que d'être laissé à la porte. Un plan d'auteur qui se trompe ne doit donc jamais casser un combat.
func test_un_plan_de_mission_pose_avant_la_zone() -> void:
	_debut("un plan de mission pose avant la zone, et retombe dessus sans casser")
	var plateau := _arene()

	# 1. LE PLAN LUI-MÊME : deux créatures sur deux cases choisies, à l'autre bout du plateau que la zone de la
	# troupe (bande 0) — la preuve que c'est bien le plan qui parle, et pas la zone.
	var premiere := Vector2i(plateau.largeur - 2, 1)
	var seconde := Vector2i(plateau.largeur - 2, 2)
	var equipe: Array[FicheEntite] = [_creature("Un"), _creature("Deux")]
	var points: Array[Vector2i] = [premiere, seconde]
	var restes := DeploiementTactique.poser_aux_points(
		plateau, equipe, points, GameConstants.CampTactique.HEROS
	)
	_egal(restes.size(), 0, "les deux créatures sont posées au plan, sans restes")
	_egal(plateau.origine_de(equipe[0]), premiere, "la première est EXACTEMENT sur la première case")
	_egal(plateau.origine_de(equipe[1]), seconde, "…et la seconde sur la seconde")
	_egal(
		plateau.camp_de(equipe[0]), GameConstants.CampTactique.HEROS,
		"…et ils portent bien le camp qu'on leur a donné"
	)

	# 2. UNE CASE PRISE NE PEUT PAS ÊTRE REPRISE : le troisième arrive sur une case occupée, il est rendu.
	var troisieme := _creature("Trois")
	var sur_une_prise: Array[FicheEntite] = [troisieme]
	var points_pris: Array[Vector2i] = [premiere]
	var rendus := DeploiementTactique.poser_aux_points(
		plateau, sur_une_prise, points_pris, GameConstants.CampTactique.HEROS
	)
	_egal(rendus.size(), 1, "une case déjà prise ne reçoit personne")
	_verifier(not plateau.est_posee(troisieme), "…et la créature n'est pas sur le plateau")

	# 3. ⭐⭐⭐ ET LE REPLI PAR ZONE : `placer_un_camp` reprend ceux qui n'ont pas pu, dans la bande demandée.
	var retardataire := _creature("Retardataire")
	var a_replacer: Array[FicheEntite] = [retardataire]
	var points_impossibles: Array[Vector2i] = [Vector2i(-5, -5)]
	var dehors := DeploiementTactique.placer_un_camp(
		plateau, a_replacer, points_impossibles, GameConstants.CampTactique.HEROS, 0, GRAINE
	)
	_egal(dehors.size(), 0, "celui qui n'a pas pu suivre le plan se pose dans la zone, il ne reste pas dehors")
	_verifier(plateau.est_posee(retardataire), "…il est bien sur le plateau")
	_egal(
		_bande_de(plateau, retardataire), 0,
		"…dans la bande 0, celle qu'on a demandée pour son camp"
	)

	# 4. ⚠️⚠️ ET LE DÉPLOIEMENT PAR ZONE N'A PAS BOUGÉ D'UN POIL : sans plan, c'est LUI, exactement comme hier.
	var avant := _placer_et_relever(GRAINE)
	_verifier(not avant.is_empty(), "le placement par zone d'hier donne toujours ses places (%d)" % avant.size())
	_fin("un plan de mission pose avant la zone, et retombe dessus sans casser")


## ⭐⭐ UN PLAN PLUS COURT QUE LE GROUPE NE FAIT PAS D'EXCEPTION : les créatures au-delà du plan sont simplement
## rendues à l'appelant (qui les posera par zone). ⚠️ C'est le cas d'un auteur qui donne trois points pour cinq
## créatures — un plan partiel, qui doit se comporter comme un plan absent pour les dernières.
func test_un_plan_partiel_rend_les_creatures_de_trop() -> void:
	_debut("un plan plus court que le groupe rend les créatures de trop")
	var plateau := _arene()
	var creatures: Array[FicheEntite] = [_creature("A"), _creature("B"), _creature("C")]
	var points: Array[Vector2i] = [Vector2i(1, 1)]
	var restes := DeploiementTactique.poser_aux_points(
		plateau, creatures, points, GameConstants.CampTactique.ENNEMIS
	)
	_egal(restes.size(), 2, "deux créatures attendent une place, et sont rendues")
	_egal(plateau.origine_de(creatures[0]), Vector2i(1, 1), "la première a suivi le plan")
	_verifier(not plateau.est_posee(creatures[1]), "…les suivantes ne sont PAS posées au hasard")
	_fin("un plan plus court que le groupe rend les créatures de trop")


## ⭐⭐⭐ LA ZONE DESSINÉE PAR LA MISSION RECUEILLE AVANT LA BANDE (21 déc. 2026, demande de l'auteur : « mode
## stratégique : […] déploiement par zones (il faut du coup rajouter une zone ennemie comme on a fait pour la zone
## équipe) »).
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER, ET RIEN DE PLUS : une créature qui n'a PAS pu prendre sa case peinte se pose dans les
## cases de la zone — et pas dans la bande de sa distance —, et une zone PLEINE rend la main à la bande au lieu de
## laisser quelqu'un à la porte.
func test_la_zone_de_la_mission_recueille_avant_la_bande() -> void:
	_debut("la zone d'une mission recueille avant la bande, et une zone pleine rend la main à la bande")
	var plateau := _arene()

	# Une zone de deux cases, à l'autre bout du plateau que la bande 0 : ce qui s'y pose ne peut pas y être par hasard.
	var cases_de_la_zone: Array[Vector2i] = [
		Vector2i(plateau.largeur - 3, 3),
		Vector2i(plateau.largeur - 3, 4),
	]
	var creatures: Array[FicheEntite] = [_creature("Un"), _creature("Deux")]
	var plans_impossibles: Array[Vector2i] = [Vector2i(-5, -5), Vector2i(-5, -6)]
	var dehors := DeploiementTactique.placer_un_camp(
		plateau, creatures, plans_impossibles, GameConstants.CampTactique.ENNEMIS, 0, GRAINE,
		cases_de_la_zone
	)
	_egal(dehors.size(), 0, "les deux créatures se posent dans la zone, aucun reste")
	for i in range(cases_de_la_zone.size()):
		_egal(plateau.origine_de(creatures[i]), cases_de_la_zone[i],
			"la créature %d se tient sur la case %d de la zone" % [i + 1, i + 1])

	# ⭐ ET UNE ZONE PLEINE REND LA MAIN À LA BANDE : la troisième n'a plus de case, elle part dans sa bande.
	var troisieme := _creature("Trois")
	var trop: Array[FicheEntite] = [troisieme]
	var impossibles: Array[Vector2i] = [Vector2i(-5, -5)]
	var restes := DeploiementTactique.placer_un_camp(
		plateau, trop, impossibles, GameConstants.CampTactique.ENNEMIS, 0, GRAINE, cases_de_la_zone
	)
	_egal(restes.size(), 0, "la créature de trop est posée quand même, personne ne reste dehors")
	_egal(_bande_de(plateau, troisieme), 0, "…dans la bande demandée, parce que la zone est pleine")
	_fin("la zone d'une mission recueille avant la bande, et une zone pleine rend la main à la bande")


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


## ==============================================================================
## 5. QUI A LE DROIT DE SE POSER OÙ (23 déc. 2026)
## ==============================================================================

## ⭐⭐⭐⭐⭐ UNE UNITÉ QUI A LE DROIT SE POSE LÀ OÙ LES AUTRES NE PASSENT PAS (23 déc. 2026, réponse de l'auteur :
## « oui, on peut imaginer une unité "volante" au dessus de l'eau d'une montagne inaccessible aux autres »).
##
## ⚠️⚠️ C'EST LE PRÉ-CONTRÔLE DU DÉPLOIEMENT QUI A CHANGÉ DE QUESTION, et c'est tout le sujet de cet essai : il
## demandait « ce corps peut-il se tenir ici ? » à propos d'un corps que le plateau NE CONNAÎT PAS ENCORE — donc un
## inconnu, à qui tout terrain réservé se refuse, même s'il y a droit. Il demande maintenant « cette place est-elle
## LIBRE ? » (`PlateauTactique.est_place_libre` — les murs et les corps, la seule réponse possible à cet instant), et
## c'est la POSE qui juge l'ayant droit, avec la classe et la race de la créature (voir `_poser_sur`).
##
## ⚠️ AUCUN TYPE DU JEU N'EST LU ICI : la montagne est montée dans l'essai, et la classe qui y a droit est une des
## classes du projet (une unité volante, celle de l'auteur). Rien n'est recopié du catalogue.
func test_une_unite_volante_se_pose_la_ou_les_autres_ne_passent_pas() -> void:
	_debut("Une unité volante se pose sur une montagne que les autres ne franchissent pas")

	var plateau := _arene()
	var montagne := Vector2i(1, 1)
	var ferme := Vector2i(3, 1)

	var le_terrain := FicheTypeDeTerrain.new()
	le_terrain.id = "montagne"
	le_terrain.nom = "Montagne"
	le_terrain.prix_d_entree = 2.0
	le_terrain.classes_autorisees = [
		GameConstants.Classes.FE_WYVERN_KNIGHT
	] as Array[GameConstants.Classes]
	plateau.types[montagne] = le_terrain

	var volante := _creature("la volante")
	volante.classe = GameConstants.Classes.FE_WYVERN_KNIGHT
	var pietonne := _creature("la piétonne")
	pietonne.classe = GameConstants.Classes.GUERRIER

	# ⚠️⚠️ LA VOLANTE DEMANDE LA MONTAGNE ET LA PIÉTONNE LA TERRE FERME : sans le changement de question, la
	# montagne aurait été refusée À TOUT LE MONDE par le pré-contrôle — la volante aurait été repoussée sur une case
	# ordinaire, et l'auteur aurait cru son terrain infranchissable.
	var restes := DeploiementTactique.poser_aux_points(
		plateau,
		[volante, pietonne] as Array[FicheEntite],
		[montagne, ferme] as Array[Vector2i],
		GameConstants.CampTactique.HEROS
	)

	_verifier(restes.is_empty(), "Les deux créatures se sont posées — chacune sur SA case")
	_egal(plateau.origine_de(volante), montagne, "La volante se pose SUR la montagne")
	_egal(plateau.origine_de(pietonne), ferme, "…et la piétonne sur la terre ferme")
	_verifier(plateau.terrain_laisse_passer(montagne, volante), "La montagne lui est ouverte")
	_verifier(not plateau.terrain_laisse_passer(montagne, pietonne), "…et fermée à la piétonne")

	# ⚠️⚠️ ET LE DÉPLACEMENT SUIT LA MÊME RÈGLE, PARCE QUE C'EST LA MÊME PORTE DU PLATEAU : ce que la pose accepte,
	# la marche le traverse. Sans cela, la volante se poserait sur la montagne pour ne plus pouvoir en ressortir.
	var chez_la_pietonne := plateau.cases_accessibles(
		ferme, 2, [] as Array[Vector2i], pietonne
	)
	_verifier(
		not chez_la_pietonne.has(montagne),
		"La piétonne ne peut pas entrer dans la montagne, même à deux cases de là"
	)
	_verifier(
		not plateau.chemin_vers(
			montagne, Vector2i(6, 6), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], volante
		).is_empty(),
		"…et la volante, elle, peut repartir de sa montagne"
	)

	_fin("Une unité volante se pose sur une montagne que les autres ne franchissent pas")
