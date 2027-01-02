extends Node

## LE VOL, LA NAGE ET LA NATURE DU SOL (demande de l'auteur : « pour les entités un paramètre can_fly et
## can_swim et en parallèle sur les fichetypesTerrains un paramètre ground, water, obstacle (obstacle est
## différent de impassable dans le sens où une entité avec is_flying peut le traverser) »).
##
## ⭐⭐⭐ CE QUE CETTE SUITE ÉPROUVE : la traversée d'un plateau par un corps selon TROIS drapeaux de terrain
## (`ground`, `water`, `obstacle`) et DEUX capacités de corps (`can_fly`, `can_swim`), les restrictions de
## classe/race restant une permission EN SUPPLÉMENT.
##   • silence total des drapeaux = sol ordinaire, rien ne change (la règle du zéro) ;
##   • `water` exige la nage OU le vol ;
##   • `obstacle` exige le VOL seul (nager ne suffit pas) et n'est PAS un mur : `infranchissable`, lui,
##     bloque même le vol ;
##   • le profil (classe, race, vol, nage) est rangé sur le corps à la POSE et suit le déplacement.
##
## ⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE : la suite monte ses propres types de terrain et ses propres
## fiches, en code. Les énumérés de classe/race sont ceux du code (`GameConstants`), pas des fichiers de jeu.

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


## Un type de terrain monté ici, avec seulement les drapeaux demandés.
func _type(
	id_type: String,
	ground: bool = false,
	water: bool = false,
	obstacle: bool = false,
	infranchissable: bool = false
) -> FicheTypeDeTerrain:
	var type_du_sol := FicheTypeDeTerrain.new()
	type_du_sol.id = id_type
	type_du_sol.nom = id_type
	type_du_sol.ground = ground
	type_du_sol.water = water
	type_du_sol.obstacle = obstacle
	type_du_sol.infranchissable = infranchissable
	return type_du_sol


## Une fiche montée ici. Le gabarit par défaut (une case) suffit à tous les essais.
func _fiche(
	nom: String,
	can_fly: bool = false,
	can_swim: bool = false,
	classe: GameConstants.Classes = GameConstants.Classes.MONSTRE,
	race: GameConstants.Races = GameConstants.Races.MONSTRE
) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.can_fly = can_fly
	fiche.can_swim = can_swim
	fiche.classe = classe
	fiche.race = race
	return fiche


## Pose une fiche avec son profil complet, par la même traduction que `DeploiementTactique` et l'écran.
func _poser(plateau: PlateauTactique, fiche: FicheEntite, place: Vector2i) -> bool:
	return plateau.poser(
		fiche, place, 0, ReglesTactiques.taille(fiche),
		ReglesTactiques.classe(fiche), ReglesTactiques.race(fiche),
		ReglesTactiques.can_fly(fiche), ReglesTactiques.can_swim(fiche)
	)


## Un couloir de trois cases dont la case du MILIEU porte le type donné. Le corps est posé au départ (0, 0).
## Traverser de (0, 0) à (2, 0) oblige donc à passer par la case typée : c'est la mesure du franchissement.
func _couloir(type_du_milieu: FicheTypeDeTerrain, fiche: FicheEntite) -> PlateauTactique:
	var plateau := PlateauTactique.new(3, 1)
	plateau.types[Vector2i(1, 0)] = type_du_milieu
	_verifier(_poser(plateau, fiche, Vector2i(0, 0)), "La fiche se pose au départ du couloir")
	return plateau


func _traverse(plateau: PlateauTactique, fiche: FicheEntite) -> bool:
	return not plateau.chemin_vers(
		Vector2i(0, 0), Vector2i(2, 0), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], fiche
	).is_empty()


## ==============================================================================
## 1. LA RÈGLE DU ZÉRO : SANS DRAPEAUX, RIEN NE CHANGE
## ==============================================================================

func test_le_silence_des_drapeaux_est_un_sol_ordinaire() -> void:
	_debut("Un type sans ground/water/obstacle est un sol ordinaire, et une fiche sans capacités est piétonne")

	var muet := _type("muet")
	_verifier(not muet.ground and not muet.water and not muet.obstacle,
		"Par défaut, les trois drapeaux sont à faux")
	_verifier(muet.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE),
		"Le sol muet laisse passer le piéton")
	_verifier(muet.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, true, false),
		"…et le volant aussi")

	var pieton := _fiche("piéton")
	_verifier(not pieton.can_fly and not pieton.can_swim,
		"Une fiche neuve ne vole ni ne nage : le silence vaut piéton")
	_verifier(not ReglesTactiques.can_fly(null) and not ReglesTactiques.can_swim(null),
		"Une créature absente ne vole ni ne nage")

	var plateau := _couloir(muet, pieton)
	_verifier(_traverse(plateau, pieton), "Le piéton traverse un type muet : le jeu d'hier ne change pas")

	_fin("Un type sans ground/water/obstacle est un sol ordinaire, et une fiche sans capacités est piétonne")


## ==============================================================================
## 2. GROUND : LE SOL FERME
## ==============================================================================

func test_ground_laisse_passer_les_pietons() -> void:
	_debut("ground=true laisse traverser un corps à pied, et les autres aussi")

	var sol := _type("sol_ferme", true, false, false)
	var pieton := _fiche("piéton")
	var plateau := _couloir(sol, pieton)

	_verifier(sol.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE),
		"Le sol ferme s'ouvre au piéton")
	_verifier(_traverse(plateau, pieton), "…et le chemin traverse la case de sol ferme")
	_verifier(plateau.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, pieton),
		"On peut s'y arrêter")

	# Un corps volant ou nageur reste un corps : il marche aussi sur un sol ferme.
	_verifier(sol.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, true, false),
		"Le sol ferme s'ouvre au volant")
	_verifier(sol.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, false, true),
		"Le sol ferme s'ouvre au nageur")

	_fin("ground=true laisse traverser un corps à pied, et les autres aussi")


## ==============================================================================
## 3. WATER : LA NAGE OU LE VOL
## ==============================================================================

func test_water_exige_de_nager_ou_de_voler() -> void:
	_debut("water=true ne s'ouvre qu'aux nageurs et aux volants")

	var eau := _type("eau", false, true, false)
	var pieton := _fiche("piéton")
	var nageur := _fiche("nageur", false, true)
	var volant := _fiche("volant", true, false)

	_verifier(not eau.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE),
		"L'eau refuse le piéton")
	_verifier(eau.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, false, true),
		"L'eau s'ouvre au nageur")
	_verifier(eau.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, true, false),
		"L'eau s'ouvre au volant")

	# Sur le plateau : le piéton ne traverse pas le couloir d'eau, le nageur et le volant si.
	var plateau_pieton := _couloir(eau, pieton)
	_verifier(not _traverse(plateau_pieton, pieton), "Le piéton ne traverse pas une case d'eau")
	_verifier(not plateau_pieton.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, pieton),
		"…et ne peut pas s'y arrêter")

	var plateau_nageur := _couloir(eau, nageur)
	_verifier(_traverse(plateau_nageur, nageur), "Le nageur traverse l'eau")
	_verifier(plateau_nageur.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, nageur),
		"…et peut s'y arrêter")

	var plateau_volant := _couloir(eau, volant)
	_verifier(_traverse(plateau_volant, volant), "Le volant traverse l'eau")
	_verifier(plateau_volant.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, volant),
		"…et peut s'y arrêter")

	_fin("water=true ne s'ouvre qu'aux nageurs et aux volants")


## ==============================================================================
## 4. OBSTACLE : LE VOL SEUL, ET PAS UN MUR
## ==============================================================================

func test_obstacle_exige_le_vol_et_non_la_nage() -> void:
	_debut("obstacle=true ne s'ouvre qu'au vol, et reste un terrain (pas un mur du plateau)")

	var rocher := _type("rocher", false, false, true)
	var pieton := _fiche("piéton")
	var nageur := _fiche("nageur", false, true)
	var volant := _fiche("volant", true, false)

	_verifier(not rocher.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE),
		"L'obstacle refuse le piéton")
	_verifier(not rocher.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, false, true),
		"…et le nageur : nager ne fait pas sauter un rocher")
	_verifier(rocher.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, true, false),
		"L'obstacle s'ouvre au volant")

	var plateau_pieton := _couloir(rocher, pieton)
	_verifier(not plateau_pieton.est_obstacle(Vector2i(1, 0)),
		"Un terrain `obstacle` n'est PAS inscrit dans les murs du plateau")
	_verifier(not _traverse(plateau_pieton, pieton), "Le piéton ne franchit pas l'obstacle")

	var plateau_nageur := _couloir(rocher, nageur)
	_verifier(not _traverse(plateau_nageur, nageur), "Le nageur ne franchit pas l'obstacle non plus")

	var plateau_volant := _couloir(rocher, volant)
	_verifier(_traverse(plateau_volant, volant), "Le volant traverse l'obstacle")
	_verifier(plateau_volant.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, volant),
		"…et peut s'y arrêter")

	_fin("obstacle=true ne s'ouvre qu'au vol, et reste un terrain (pas un mur du plateau)")


## ==============================================================================
## 5. INFRANCHISSABLE : MÊME LE VOL NE PASSE PAS
## ==============================================================================

func test_infranchissable_bloque_meme_le_vol() -> void:
	_debut("infranchissable=true barre la case à tout le monde, vol compris")

	var falaise := _type("falaise", false, false, true, true)
	var volant := _fiche("volant", true, true)
	_verifier(not falaise.laisse_passer(GameConstants.Classes.MONSTRE, GameConstants.Races.MONSTRE, true, true),
		"Le vol et la nage ne contournent pas infranchissable")

	var plateau := _couloir(falaise, volant)
	_verifier(not _traverse(plateau, volant), "Un volant ne traverse pas un couloir barré par infranchissable")
	_verifier(not plateau.est_libre_pour(Vector2i(1, 0), Vector2i.ONE, volant),
		"…et ne peut pas s'y arrêter")

	# Et par une fiche de terrain de combat, infranchissable devient un vrai mur : la distinction avec
	# `obstacle` tient donc aussi à ce que `creer_plateau` en fait.
	var fiche_de_terrain := FicheTerrainCombat.new()
	fiche_de_terrain.largeur = 3
	fiche_de_terrain.hauteur = 1
	fiche_de_terrain.cases[Vector2i(1, 0)] = falaise
	var plateau_fiche := fiche_de_terrain.creer_plateau()
	_verifier(plateau_fiche.est_obstacle(Vector2i(1, 0)),
		"Sur une fiche, infranchissable rejoint les murs du plateau")

	_fin("infranchissable=true barre la case à tout le monde, vol compris")


## ==============================================================================
## 6. CLASSE ET RACE RESTENT UNE PERMISSION EN SUPPLÉMENT
## ==============================================================================

func test_les_classes_et_races_s_ajoutent_aux_nouveaux_drapeaux() -> void:
	_debut("Un terrain réservé à une classe ou une race reste fermé aux autres, même volants ou nageurs")

	# Eau réservée à une classe : un volant d'une autre classe ne passe pas, un nageur de la classe permise si.
	var eau_reservee := _type("eau_reservee", false, true, false)
	eau_reservee.classes_autorisees = [GameConstants.Classes.VOLEUR] as Array[GameConstants.Classes]
	_verifier(
		eau_reservee.laisse_passer(GameConstants.Classes.VOLEUR, GameConstants.Races.MONSTRE, false, true),
		"Le nageur de la classe permise franchit l'eau réservée"
	)
	_verifier(
		not eau_reservee.laisse_passer(GameConstants.Classes.GUERRIER, GameConstants.Races.MONSTRE, true, false),
		"Le volant d'une autre classe en reste exclu : la classe filtre en plus du mode de déplacement"
	)

	# Obstacle réservé à une race : même le vol ne dispense pas de la race.
	var rocher_elfique := _type("rocher_elfique", false, false, true)
	rocher_elfique.races_autorisees = [GameConstants.Races.ELFE] as Array[GameConstants.Races]
	_verifier(
		rocher_elfique.laisse_passer(GameConstants.Classes.RODEUR, GameConstants.Races.ELFE, true, false),
		"Le volant de la race permise franchit l'obstacle réservé"
	)
	_verifier(
		not rocher_elfique.laisse_passer(GameConstants.Classes.RODEUR, GameConstants.Races.HUMAIN, true, false),
		"Le volant d'une autre race reste exclu"
	)
	_verifier(
		not rocher_elfique.laisse_passer(GameConstants.Classes.RODEUR, GameConstants.Races.ELFE, false, false),
		"…et le piéton de la race permise ne passe pas l'obstacle : les deux conditions se cumulent"
	)

	_fin("Un terrain réservé à une classe ou une race reste fermé aux autres, même volants ou nageurs")


## ==============================================================================
## 7. LE PROFIL SUIT LE CORPS : POSE, DÉPLOIEMENT ET CHEMIN
## ==============================================================================

func test_le_profil_de_traversee_est_range_a_la_pose() -> void:
	_debut("Le vol et la nage se rangent sur le corps à la pose, et le déploiement les respecte")

	var volant := _fiche("volant", true, false)
	var nageur := _fiche("nageur", false, true)
	var pieton := _fiche("piéton")
	_verifier(ReglesTactiques.can_fly(volant) and not ReglesTactiques.can_swim(volant),
		"La fiche volante se traduit en vol pour le plateau")
	_verifier(not ReglesTactiques.can_fly(nageur) and ReglesTactiques.can_swim(nageur),
		"La fiche nageuse se traduit en nage pour le plateau")

	var eau := _type("eau", false, true, false)
	var plateau := PlateauTactique.new(3, 1)
	plateau.types[Vector2i(1, 0)] = eau

	# Le déploiement pose sur l'eau celui qui nage, et refuse le piéton (case libre de corps, mais terrain fermé).
	var restes := DeploiementTactique.poser_aux_points(
		plateau, [nageur] as Array[FicheEntite], [Vector2i(1, 0)] as Array[Vector2i],
		GameConstants.CampTactique.HEROS
	)
	_verifier(restes.is_empty(), "Le nageur se déploie sur la case d'eau")
	_egal(plateau.origine_de(nageur), Vector2i(1, 0), "…et c'est bien là qu'il est posé")
	_verifier(plateau.peut_nager(nageur) and not plateau.peut_voler(nageur),
		"Le plateau a gardé son profil de nageuse")

	var plateau_pieton := PlateauTactique.new(3, 1)
	plateau_pieton.types[Vector2i(1, 0)] = eau
	var refuses := DeploiementTactique.poser_aux_points(
		plateau_pieton, [pieton] as Array[FicheEntite], [Vector2i(1, 0)] as Array[Vector2i],
		GameConstants.CampTactique.HEROS
	)
	_egal(refuses.size(), 1, "Le piéton est refusé sur la case d'eau")
	_verifier(not plateau_pieton.est_posee(pieton), "…et n'est pas posé")

	# Un volant posé sur un obstacle peut en repartir : le profil est bien celui du corps posé.
	var rocher := _type("rocher", false, false, true)
	var plateau_volant := PlateauTactique.new(3, 1)
	plateau_volant.types[Vector2i(1, 0)] = rocher
	var restes_volant := DeploiementTactique.poser_aux_points(
		plateau_volant, [volant] as Array[FicheEntite], [Vector2i(1, 0)] as Array[Vector2i],
		GameConstants.CampTactique.HEROS
	)
	_verifier(restes_volant.is_empty(), "Le volant se déploie sur l'obstacle")
	_verifier(plateau_volant.peut_voler(volant), "Le plateau a gardé son profil de volant")
	_verifier(
		not plateau_volant.chemin_vers(
			Vector2i(1, 0), Vector2i(0, 0), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], volant
		).is_empty(),
		"Le volant peut repartir de l'obstacle où il s'est posé"
	)

	_fin("Le vol et la nage se rangent sur le corps à la pose, et le déploiement les respecte")
