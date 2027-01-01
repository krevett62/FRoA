extends Node

## ⭐⭐⭐ LA MISSION (21 déc. 2026) : ce qu'elle apporte à l'écran du plateau, et RIEN de plus.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI : une mission est un objet de DONNÉES — elle dit qui se bat, où, et pour quoi —
## et elle ne contient aucune règle. L'essai monte donc SES missions (`FicheMission.new()`) et ne lit aucun .tres :
## les fichiers de l'auteur ne sont pas des données de test, et ils ne bougent pas d'un octet.
##
## ⚠️ ET IL VÉRIFIE LE ZÉRO DU PROJET : une mission VIDE est une mission jouable (plateau par défaut, camps vides),
## parce qu'un champ muet ne doit jamais empêcher un combat de se jouer — c'est la règle des terrains, des étages
## et des régions, et une mission n'a pas à être mieux lotie qu'eux.

var echecs: Array[String] = []

## ⚠️ UNE GRAINE FIXE POUR LES ESSAIS QUI DÉPLOIENT : le repli par zone mélange ses places (comme le vrai
## déploiement), et une graine le rend reproductible — c'est la convention de `DeploiementTactique`.
const GRAINE: int = 20261221


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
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


## UN GROUPE À LA FORME DE TOUT LE JEU — celle d'une rencontre de table, plus le plan quand on en donne un.
## ⚠️ On n'écrit jamais « 3 » ni « CLOSE » : le nombre et la distance sont ceux qu'on passe, et l'essai les relit.
func _un_groupe_montre(quantite: int, positions: Array = []) -> Dictionary:
	var fiche := FicheEntite.new()
	fiche.nom = "Unité d'essai"
	return {
		"fiche": fiche,
		"quantite": quantite,
		"distance": GameConstants.Distance.CLOSE,
		"positions": positions,
	}


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ LE ZÉRO DU PROJET : une mission qui ne dit RIEN est une mission jouable. Elle n'a pas de carte (le plateau
## prendra la taille d'arène du jeu), pas un camp, pas un objectif nommé — et rien de tout cela n'est une erreur.
func test_une_mission_vide_se_joue() -> void:
	_debut("une mission qui ne dit rien est jouable")
	var mission := FicheMission.new()

	_egal(mission.id, "", "une mission neuve ne se nomme pas")
	_egal(mission.terrain, null, "…et n'apporte aucune carte")
	_egal(mission.creer_plateau(), null, "…donc elle n'en fabrique aucune : c'est l'écran qui décide du plateau")
	_egal(mission.unites.size(), 0, "…et elle n'aligne aucune unité")
	_egal(mission.ennemis.size(), 0, "…ni aucun adversaire")
	_egal(
		mission.objectif, GameConstants.ObjectifDeMission.BALAYER,
		"…et son objectif est celui que le moteur sait juger"
	)
	# ⭐⭐ ET LA TROUPE DE LA PARTIE EST LÀ PAR DÉFAUT : c'est la campagne, où les personnages qu'on a formés SONT
	# l'armée. Une mission d'essai qui ne veut pas d'elle le dit explicitement.
	_verifier(mission.la_troupe_participe, "la troupe de la partie participe par défaut")
	_egal(FicheMission.compter_les_creatures(mission.unites), 0, "et rien n'est compté quand il n'y a personne")
	_fin("une mission qui ne dit rien est jouable")


## ⭐⭐⭐ OÙ CHACUN SE TIENT : c'est LA clé qui donne les deux façons de l'auteur — « soit une zone déterminée, soit un
## placement déjà manuel (pour les ennemis) sur des points de la map ».
##
## ⚠️⚠️ VIDE VEUT DIRE « JE NE DIS RIEN » (le déploiement par zone s'applique), et une position d'un autre type
## qu'une case est IGNORÉE : un plan d'auteur mal recopié ne doit pas faire tomber un combat.
func test_la_mission_dit_ou_chacun_se_tient() -> void:
	_debut("la mission dit où chacun se tient, et se taire est permis")
	var sans_plan := _un_groupe_montre(3)
	_egal(
		FicheMission.positions_du_groupe(sans_plan).size(), 0,
		"sans plan, la mission ne dit rien : le déploiement par zone s'appliquera"
	)

	var avec_plan := _un_groupe_montre(2, [Vector2i(1, 1), Vector2i(4, 6)])
	var positions := FicheMission.positions_du_groupe(avec_plan)
	_egal(positions.size(), 2, "un plan fourni est lu, case par case")
	_egal(positions[0], Vector2i(1, 1), "…dans l'ordre : la première créature sur la première case")
	_egal(positions[1], Vector2i(4, 6), "…et la seconde sur la seconde")

	# ⚠️ Un plan abîmé (une valeur qui n'est pas une case) se trie au lieu de tomber : les vraies cases sont gardées.
	var abime := _un_groupe_montre(2, [Vector2i(2, 2), "patatra", 3])
	_egal(
		FicheMission.positions_du_groupe(abime).size(), 1,
		"une position d'un autre type est ignorée, pas fatale"
	)
	_egal(FicheMission.positions_du_groupe({}).size(), 0, "…et un groupe sans clé du tout ne dit rien non plus")

	# ⭐ LE PLAN PAR GROUPE, DANS L'ORDRE : c'est ce dont un déploiement a besoin, un plan par groupe.
	var plans := FicheMission.positions_des_groupes([avec_plan, sans_plan, abime])
	_egal(plans.size(), 3, "un plan par groupe")
	_egal((plans[0] as Array).size(), 2, "…le premier a le sien")
	_egal((plans[1] as Array).size(), 0, "…le second se tait")
	_egal((plans[2] as Array).size(), 1, "…le troisième garde ce qu'il a de lisible")
	_fin("la mission dit où chacun se tient, et se taire est permis")


## ⭐⭐⭐ LA CARTE DE LA MISSION : elle se règle comme une SALLE — c'est le même `FicheTerrainCombat`, donc le même
## chemin de fabrication (`creer_plateau`). Une mission dessine donc son champ de bataille sans que l'écran de
## combat ait une ligne de plus.
func test_la_carte_de_la_mission_fait_son_plateau() -> void:
	_debut("la carte de la mission fabrique son plateau, comme une salle")
	var terrain := FicheTerrainCombat.new()
	terrain.id = "champ_d_essai"
	terrain.largeur = 9
	terrain.hauteur = 7
	var mur := Vector2i(4, 3)
	terrain.murs = [mur] as Array[Vector2i]
	terrain.couts = { Vector2i(1, 1): 2 }

	var mission := FicheMission.new()
	mission.terrain = terrain
	var plateau: PlateauTactique = mission.creer_plateau()
	_verifier(plateau != null, "la mission fabrique bien un plateau")
	_egal(plateau.largeur, 9, "…de la largeur de sa carte")
	_egal(plateau.hauteur, 7, "…et de sa hauteur")
	_verifier(plateau.est_obstacle(mur), "…avec son mur, qui arrête les corps")
	_egal(plateau.cout_de(Vector2i(1, 1)), 2, "…et son terrain difficile, qui se paie")

	# ⭐⭐⭐ LA GRILLE SUIT LE MODE DE LA FICHE TERRAIN (9 jan. 2027) : carrée pour une mission stratégique, hexagonale
	# pour une mission tactique — la mission ne choisit plus sa géométrie à part.
	_verifier(not mission.creer_plateau().est_hexagonale(),
		"Une fiche de terrain stratégique donne un plateau carré à la mission")
	terrain.mode = FicheTerrainCombat.Mode.TACTIQUE
	_verifier(mission.creer_plateau().est_hexagonale(),
		"Une fiche de terrain tactique donne un plateau hexagonal à la mission")
	terrain.mode = FicheTerrainCombat.Mode.STRATEGIQUE

	# ⚠️ UNE CARTE MUETTE (des dimensions à zéro) PREND LA TAILLE D'ARÈNE DU JEU : c'est le zéro du projet, et il est
	# lu ici sur la CONSTANTE — jamais recopié, elle est amenée à changer.
	var muette := FicheMission.new()
	muette.terrain = FicheTerrainCombat.new()
	var ouverte: PlateauTactique = muette.creer_plateau()
	_egal(
		ouverte.largeur, GameConstants.LARGEUR_ARENE_PAR_DEFAUT,
		"une carte sans dimensions prend la taille d'arène du jeu"
	)
	_verifier(ouverte.hauteur > 0, "…et une hauteur, elle aussi")
	_fin("la carte de la mission fabrique son plateau, comme une salle")


## ⭐⭐ COMBIEN DE CRÉATURES UNE MISSION ALIGNE : c'est le nombre dont un déploiement doit avoir la place, et c'est LA
## question de l'auteur (« pas de limites au nombre d'unités par camp »). On lit `quantite`, la clé de toutes les
## rencontres du jeu.
func test_la_mission_compte_son_monde() -> void:
	_debut("la mission compte son monde, camp par camp")
	var mission := FicheMission.new()
	mission.unites = [_un_groupe_montre(4), _un_groupe_montre(3)]
	mission.ennemis = [_un_groupe_montre(6)]
	_egal(FicheMission.compter_les_creatures(mission.unites), 7, "sept unités d'un côté")
	_egal(FicheMission.compter_les_creatures(mission.ennemis), 6, "…et six de l'autre")
	_egal(FicheMission.compter_les_creatures([]), 0, "…et rien du tout quand il n'y a personne")

	# ⚠️ Une quantité absente ou absurde ne compte pas NÉGATIVEMENT : un groupe incomplet vaut zéro, jamais moins.
	_egal(FicheMission.compter_les_creatures([{ "fiche": null }]), 0, "un groupe sans quantité vaut zéro")
	_egal(FicheMission.compter_les_creatures([{ "quantite": -3 }]), 0, "…et une quantité négative aussi")
	_fin("la mission compte son monde, camp par camp")


## ⭐⭐⭐ LES FORMES QU'UN INSPECTEUR ÉCRIT (21 déc. 2026) : c'est ce que l'auteur rencontrera en écrivant sa première
## mission à la main — et ce serait un piège SILENCIEUX, un plan qui ne pose personne sans le moindre message.
##
## ⚠️⚠️ C'EST UNE DONNÉE D'AUTEUR, PAS UNE RÈGLE : la forme canonique reste `Array[Vector2i]` ; les autres sont des
## façons d'écrire LA MÊME CHOSE, et elles doivent se lire.
func test_un_plan_se_lit_quelles_que_soient_ses_formes() -> void:
	_debut("un plan de mission se lit quelles que soient les formes de l'éditeur")

	# 1. La forme propre : `Array[Vector2i]`, celle que le code écrit et qu'un fichier soigné contient.
	var propre := { "positions": [Vector2i(1, 2), Vector2i(3, 4)] as Array[Vector2i] }
	_egal(FicheMission.positions_du_groupe(propre).size(), 2, "un plan de cases se lit")

	# 2. ⭐ LA FORME DE L'INSPECTEUR : un tableau NON TYPÉ, avec des `Vector2` — l'éditeur ne vise pas toujours juste.
	var de_l_editeur := { "positions": [Vector2(1.0, 2.0), Vector2(3.4, 4.6)] }
	var points := FicheMission.positions_du_groupe(de_l_editeur)
	_egal(points.size(), 2, "…et un plan écrit par l'inspecteur se lit AUSSI (des Vector2, tableau non typé)")
	if points.size() == 2:
		_egal(points[0], Vector2i(1, 2), "…une coordonnée entière est prise telle quelle")
		_egal(points[1], Vector2i(3, 5), "…et une coordonnée à virgule devient la case la plus proche")

	# 3. La forme compactée, que produit aussi l'éditeur.
	var compacte := { "positions": PackedVector2Array([Vector2(5, 6), Vector2(7, 8)]) }
	_egal(FicheMission.positions_du_groupe(compacte).size(), 2, "…un tableau compacté également")

	# 4. RIEN : le déploiement par zone reprend la main, exactement comme avant.
	_egal(FicheMission.positions_du_groupe({}).size(), 0, "…et sans plan du tout, la zone décide (comme hier)")
	_egal(
		FicheMission.positions_du_groupe({ "positions": [] }).size(), 0,
		"…un plan VIDE dit « je ne dis rien », il ne dit pas « personne »"
	)
	_fin("un plan de mission se lit quelles que soient les formes de l'éditeur")


## ==============================================================================
## LA MISSION DANS L'ÉCRAN DU PLATEAU (étape 4)
## ==============================================================================

## ⭐⭐⭐ LE PLUS IMPORTANT DES ESSAIS DE CE FICHIER : SANS MISSION, LA PRÉPARATION DU COMBAT EST CELLE D'HIER.
##
## ⚠️⚠️ C'est la promesse que l'auteur a demandée (« vérifie surtout que rien ne bouge dans ce qu'on a déjà »), et
## elle se MESURE : les groupes d'en face viennent de la rencontre du donjon — plafond de cinq emplacements
## compris —, la carte vient du lieu, et `allies` reste VIDE (le déploiement d'hier ne fait naître personne, il ne
## fait que poser ce qu'on lui donne).
func test_sans_mission_la_preparation_est_celle_d_hier() -> void:
	_debut("sans mission, la préparation du combat est celle d'hier")
	var ecran: Variant = _l_ecran_tactique()
	var rencontre_avant := GameState.rencontre_en_cours

	# La rencontre du donjon, telle que le jeu la prépare — sept groupes, pour que le plafond parle.
	var rencontre: Array[Dictionary] = []
	for i in range(7):
		rencontre.append({
			"fiche": _une_fiche("Groupe %d" % i),
			"quantite": 1,
			"distance": GameConstants.Distance.CLOSE,
		})
	GameState.rencontre_en_cours = rencontre

	ecran.mission = null
	ecran.groupes = ecran._les_groupes_d_en_face()
	_egal(ecran.groupes.size(), 5, "sans mission, la rencontre garde son plafond de cinq emplacements")
	# ⚠️ ON COMPARE L'IDENTIFIANT, PAS L'OBJET : la porte du lieu FABRIQUE son terrain à chaque appel (c'est sa
	# règle), donc deux appels rendent deux objets qui disent la même chose — et c'est la chose qui compte.
	_egal(
		ecran._le_terrain_du_combat().id, TerrainsDeCombat.arene_par_defaut().id,
		"…et la carte vient du LIEU, exactement comme avant"
	)

	# ⭐ ET `allies` RESTE VIDE : la branche d'hier est le déploiement par zone, appelé tel quel.
	ecran.equipe = [_une_fiche("Héros")] as Array[FicheEntite]
	ecran.plateau = ecran._le_terrain_du_combat().creer_plateau()
	ecran.allies = [] as Array[FicheEntite]
	var restes: Array[FicheEntite] = ecran._deployer_les_deux_camps()
	_egal(ecran.allies.size(), 0, "…et personne n'entre dans le camp des héros")
	_egal(restes.size(), 0, "…tout le monde trouve sa place")
	_verifier(ecran.plateau.est_posee(ecran.equipe[0]), "…et la troupe est posée sur le plateau")

	GameState.rencontre_en_cours = rencontre_avant
	ecran.free()
	_fin("sans mission, la préparation du combat est celle d'hier")


## ⭐⭐⭐ CE QU'UNE MISSION APPORTE, ET C'EST TOUT CE QU'ELLE APPORTE : sa carte, son monde — SANS PLAFOND — et ses
## unités, qui entrent dans le camp des héros par la porte des alliés (`allies`), jamais dans la troupe.
##
## ⚠️⚠️ « SANS PLAFOND » EST LA MESURE DU MODE : sept groupes d'en face là où une rencontre n'en accepterait que
## cinq, et six unités de plus du côté du joueur. C'est le « pas de limites au nombre d'unités par camp » de
## l'auteur, et il se lit ici.
func test_une_mission_amene_sa_carte_ses_unites_et_son_monde() -> void:
	_debut("une mission amène sa carte, ses unités et son monde sans plafond")
	var ecran: Variant = _l_ecran_tactique()
	var equipe_avant := GameState.equipe_active
	var rencontre_avant := GameState.rencontre_en_cours
	GameState.equipe_active = null # la partie ne participe pas : l'essai le fait exprès
	GameState.rencontre_en_cours = [] as Array[Dictionary]

	var mission := _une_mission()
	ecran.mission = mission
	ecran.graine_du_deploiement = GRAINE

	# 1. SA CARTE.
	ecran.plateau = ecran._le_terrain_du_combat().creer_plateau()
	_egal(ecran.plateau.largeur, mission.terrain.largeur, "le plateau est celui que la mission dessine")
	_egal(ecran.plateau.hauteur, mission.terrain.hauteur, "…et de sa hauteur")

	# 2. ⭐⭐⭐ SON MONDE, SANS PLAFOND.
	ecran.groupes = ecran._les_groupes_d_en_face()
	_egal(
		ecran.groupes.size(), mission.ennemis.size(),
		"les groupes d'en face sont ceux de la mission (%d), sans plafond" % mission.ennemis.size()
	)

	# 3. ⭐⭐⭐ SES UNITÉS : dans `allies`, sur LEURS points, jamais dans la troupe.
	ecran.equipe = [] as Array[FicheEntite]
	ecran.allies = [] as Array[FicheEntite]
	var restes: Array[FicheEntite] = ecran._deployer_les_deux_camps()
	_egal(
		ecran.allies.size(), FicheMission.compter_les_creatures(mission.unites),
		"les unités de la mission entrent toutes dans le camp des héros"
	)
	_egal(restes.size(), 0, "…et tout le monde trouve sa place")
	_verifier(not ecran.allies.is_empty(), "l'essai a bien des unités à regarder")
	for unite in ecran.allies:
		_verifier(not ecran.equipe.has(unite), "une unité de mission n'est JAMAIS dans la troupe de la partie")
		_verifier(ecran.plateau.est_posee(unite), "…et elle est bien sur le plateau")

	# ⭐ LE PLAN EST SUIVI : la première unité du premier groupe est exactement sur la case que la mission indique.
	var plan := FicheMission.positions_du_groupe(mission.unites[0])
	if not plan.is_empty() and not ecran.allies.is_empty():
		_egal(
			ecran.plateau.origine_de(ecran.allies[0]), plan[0],
			"…et sur la case que son plan lui donne"
		)

	# ⭐⭐ ET ELLES JOUENT : la porte des combattants — celle qui porte le camp, les cibles, les images et
	# l'initiative — les voit comme les autres. Sans elle, une unité de mission serait un décor.
	var tous: Array[FicheEntite] = ecran._tous_les_combattants()
	for unite in ecran.allies:
		_verifier(tous.has(unite), "…et elles sont des combattantes à part entière")
	_egal(
		ecran.plateau.camp_de(ecran.allies[0]), GameConstants.CampTactique.HEROS,
		"…du camp des héros, comme la troupe"
	)

	GameState.equipe_active = equipe_avant
	GameState.rencontre_en_cours = rencontre_avant
	ecran.free()
	_fin("une mission amène sa carte, ses unités et son monde sans plafond")


## ⭐⭐ LA TROUPE DE LA PARTIE MONTE AU FRONT SI LA MISSION LE VEUT : c'est le réglage `la_troupe_participe`, et il
## commande UNE chose — la troupe est-elle posée, oui ou non. Les unités de la mission, elles, viennent dans les deux
## cas : elles ne dépendent pas de la partie.
func test_la_troupe_participe_si_la_mission_le_veut() -> void:
	_debut("la troupe participe si la mission le veut")
	var equipe_avant := GameState.equipe_active
	var partie := PartyData.new()
	partie.membres = [_une_fiche("Héros"), _une_fiche("Compagnon")] as Array[FicheEntite]
	GameState.equipe_active = partie

	var ecran: Variant = _l_ecran_tactique()
	ecran.mission = _une_mission()
	ecran.plateau = ecran.mission.creer_plateau()
	ecran.graine_du_deploiement = GRAINE
	ecran.equipe = ecran._la_troupe()
	ecran.groupes = ecran._les_groupes_d_en_face()
	ecran.allies = [] as Array[FicheEntite]
	_egal(ecran.equipe.size(), 2, "la troupe de la partie est là")

	ecran.mission.la_troupe_participe = true
	ecran._deployer_les_deux_camps()
	for membre in ecran.equipe:
		_verifier(ecran.plateau.est_posee(membre), "la troupe participe : elle est posée sur le plateau")

	# ⚠️ ET SANS ELLE, LES UNITÉS DE LA MISSION VIENNENT QUAND MÊME : la mission n'est pas suspendue à la partie.
	ecran.plateau = ecran.mission.creer_plateau()
	ecran.allies = [] as Array[FicheEntite]
	ecran.mission.la_troupe_participe = false
	ecran._deployer_les_deux_camps()
	for membre in ecran.equipe:
		_verifier(not ecran.plateau.est_posee(membre), "sans la troupe : elle reste en dehors du champ")
	_verifier(
		ecran.allies.size() > 0,
		"…et les unités de la mission sont là de toute façon (%d)" % ecran.allies.size()
	)

	GameState.equipe_active = equipe_avant
	ecran.free()
	_fin("la troupe participe si la mission le veut")


## ⭐⭐⭐ LA LEÇON DE LA SONDE (21 déc. 2026) : UNE MISSION SANS TROUPE N'EST PAS VAINCUE PARCE QUE LA PARTIE NE LUI
## PRÊTE PERSONNE. Son armée est dans `allies`, et c'est elle qu'il faut regarder.
##
## ⚠️⚠️ LE DÉFAUT SE VOYAIT À L'ŒIL NU : la sonde d'essai (`Tests/sonde_mission.tscn`) a montré l'écran annoncer
## « L'ÉQUIPE A ÉTÉ VAINCUE » au premier tour, avec six unités intactes sur la carte — la fin du combat ne lisait
## que `equipe`. Cet essai le mesure : le camp du joueur porte les unités de la mission, et le combat continue.
func test_une_mission_sans_troupe_n_est_pas_vaincue() -> void:
	_debut("une mission sans troupe n'est pas vaincue par la partie qu'on ne lui prête pas")
	var ecran: Variant = _l_ecran_tactique()
	var equipe_avant := GameState.equipe_active
	GameState.equipe_active = null
	ecran.mission = _une_mission()
	ecran.plateau = ecran.mission.creer_plateau()
	ecran.graine_du_deploiement = GRAINE
	ecran.equipe = [] as Array[FicheEntite]
	ecran.allies = [] as Array[FicheEntite]
	ecran.groupes = ecran._les_groupes_d_en_face()
	ecran._deployer_les_deux_camps()
	_verifier(not ecran.allies.is_empty(), "l'essai a bien une armée à regarder")

	# ⭐ LA PORTE : la troupe ET les alliés — les unités de la mission en font partie.
	var camp: Array[FicheEntite] = ecran._le_camp_du_joueur()
	for membre in ecran.equipe:
		_verifier(camp.has(membre), "…la troupe de la partie appartient au camp du joueur")
	for unite in ecran.allies:
		_verifier(camp.has(unite), "…et une unité de mission aussi")

	# ⭐⭐⭐ ET DONC LE COMBAT CONTINUE : c'est exactement le défaut que la sonde a montré, et il est réparé.
	_verifier(not ecran._verifier_la_fin(), "…et le combat n'est pas déclaré perdu")
	_verifier(not ecran.combat_fini, "…l'écran n'a pas fermé le combat")

	GameState.equipe_active = equipe_avant
	ecran.free()
	_fin("une mission sans troupe n'est pas vaincue par la partie qu'on ne lui prête pas")


## ==============================================================================
## OUTILS DES ESSAIS DE L'ÉCRAN
## ==============================================================================

## ⚠️ L'ÉCRAN DU PLATEAU, EN NUE : comme les essais de l'invocation alliée, on ne l'ajoute jamais à l'arbre — les
## portes éprouvées ici ne lisent que des champs, et un écran monté déclencherait tout son `_ready`.
func _l_ecran_tactique() -> Variant:
	return (load("res://Scenes/Battle/combat_tactical.gd") as GDScript).new()


func _une_fiche(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


## UNE MISSION MONTÉE À LA MAIN : sa carte (12 × 9, avec un mur et un terrain difficile), deux groupes d'unités
## (4 puis 2, les quatre premières sur des cases nommées), et SEPT groupes d'en face — plus que le plafond d'une
## rencontre, exprès : c'est ainsi que « pas de limite » se mesure.
func _une_mission() -> FicheMission:
	var terrain := FicheTerrainCombat.new()
	terrain.id = "champ_de_l_essai"
	terrain.largeur = 12
	terrain.hauteur = 9
	terrain.murs = [Vector2i(6, 4)] as Array[Vector2i]
	terrain.couts = { Vector2i(2, 2): 2 }

	var mission := FicheMission.new()
	mission.id = "mission_d_essai"
	mission.nom = "La mission de l'essai"
	mission.terrain = terrain
	mission.unites = [
		{
			"fiche": _une_fiche("Milice"),
			"quantite": 4,
			"distance": GameConstants.Distance.CLOSE,
			"positions": [Vector2i(1, 1), Vector2i(1, 3), Vector2i(1, 5), Vector2i(1, 7)],
		},
		{ "fiche": _une_fiche("Archer"), "quantite": 2, "distance": GameConstants.Distance.MEDIUM },
	]
	var ennemis: Array[Dictionary] = []
	for i in range(7):
		ennemis.append({
			"fiche": _une_fiche("Envahisseur %d" % i),
			"quantite": 1,
			"distance": GameConstants.Distance.MEDIUM,
		})
	mission.ennemis = ennemis
	return mission


## ⭐⭐⭐ ET LA MISSION EN COURS SE RANGE AVEC LES DONNÉES TEMPORAIRES DE LA PARTIE : elle se pose pour un combat, et
## s'efface. ⚠️ C'est ce qui garantit qu'aucun fichier de sauvegarde n'en garde la trace (voir GameState) : une
## mission n'est pas un état de partie, c'est un combat qu'on joue.
func test_la_mission_en_cours_est_temporaire() -> void:
	_debut("la mission en cours se pose et s'efface")
	var avant: FicheMission = GameState.mission_en_cours
	var mission := FicheMission.new()
	mission.id = "essai_temporaire"
	GameState.mission_en_cours = mission
	_egal(GameState.mission_en_cours.id, "essai_temporaire", "la mission en cours est celle qu'on vient de poser")
	GameState.mission_en_cours = avant
	_egal(GameState.mission_en_cours, avant, "…et l'essai rend la partie comme il l'a trouvée")
	_fin("la mission en cours se pose et s'efface")
