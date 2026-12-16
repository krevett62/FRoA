extends Node

## ⭐⭐⭐ OÙ SE POSENT LES EFFETS D'UNE ZONE, ET COMBIEN (20 déc. 2026).
##
## Demande de l'auteur, mot pour mot : « les impacts devraient se jouer sur les cibles touchées, pas sur la zone
## entière (ex on lance un sort défensif sur ses alliés, l'effet "impact" se joue sur les alliés présents dans la
## zone) et un ou plusieurs projectile par adversaire ciblé (ce serait bien d'avoir un nombre réglable ici) ».
##
## ⚠️⚠️ CE QUE CES ESSAIS MESURENT, ET COMMENT : ils COMPTENT LES NŒUDS que l'écran ajoute, en comparant les
## identifiants (`get_instance_id`) d'avant et d'après. C'est indispensable et non négociable : Godot RENOMME un
## enfant homonyme en `@Nom@N` quand deux instances de la même scène coexistent, donc compter « ceux qui
## commencent par IMPACT » fait croire à UN SEUL effet là où il y en a deux. C'est exactement l'erreur que la
## première mesure du 20 déc. a faite.
##
## ⚠️⚠️ ET ILS ATTENDENT LA SALVE : le décalage entre deux effets d'un même lancer est fait de minuteurs
## (`DECALAGE_ENTRE_LES_EFFETS`), donc compter juste après l'appel ne voit que le premier. L'attente se DÉDUIT des
## constantes de l'écran, jamais recopiée.
##
## ⚠️⚠️ ENFIN, LE PLATEAU CIBLE SUR `cible_plateau`, JAMAIS SUR `cible` (décision de l'auteur, 15 déc. : le
## classeur visait un GROUPE, le plateau prend des créatures CASE PAR CASE — deux champs qui vivent côte à côte).
## Un essai qui règle `cible` croit viser ses alliés et prend des monstres : c'est arrivé, et ça a failli me faire
## déclarer en panne un code qui marchait.
##
## ⚠️ Rien n'est sauvé : les trois chemins d'écriture du projet sont redirigés avant tout le reste (convention du
## projet), et la partie montée ne vit que dans GameState, le temps de l'essai.

const DOSSIER_DE_TEST: String = "user://test_animations_des_zones/"
const ECRAN: String = GameConstants.BATTLE_SCREEN_TACTIQUE

var echecs: Array[String] = []


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DE_TEST)
	GameState.dossier_sauvegardes = DOSSIER_DE_TEST + "sauvegardes"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_DE_TEST + "options_test.cfg"
	DefinitionsRegions.dossier_regions = DOSSIER_DE_TEST + "regions"


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	for dossier in ["sauvegardes", "regions"]:
		_supprimer_le_dossier(DOSSIER_DE_TEST + dossier)
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _supprimer_le_dossier(chemin: String) -> void:
	var dossier := DirAccess.open(chemin)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		DirAccess.remove_absolute(chemin + "/" + fichier)
	for sous_dossier in dossier.get_directories():
		_supprimer_le_dossier(chemin + "/" + sous_dossier)
	DirAccess.remove_absolute(chemin)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 600
	fiche.pv_actuels = 600
	return fiche


func _monstre(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 200
	fiche.pv_actuels = 200
	return fiche


## Un effet d'essai : un Node2D NU et nommé (la porte l'accepte comme n'importe quelle scène).
func _un_effet(nom: String) -> PackedScene:
	var noeud := Node2D.new()
	noeud.name = nom
	var scene := PackedScene.new()
	scene.pack(noeud)
	noeud.free()
	return scene


## ⚠️ Les nœuds présents AVANT, par identifiant : c'est ce qui permet de compter ce qu'un lancer ajoute, sans se
## fier aux noms (que Godot change).
func _enfants(ecran: Node) -> Dictionary:
	var vus := {}
	for enfant in ecran.get_children():
		vus[enfant.get_instance_id()] = enfant
	return vus


## Les nœuds VISUELS ajoutés depuis le relevé (un effet est une scène : Node2D ou Control).
func _effets_ajoutes(ecran: Node, avant: Dictionary) -> Array[Node]:
	var trouves: Array[Node] = []
	for enfant in ecran.get_children():
		if avant.has(enfant.get_instance_id()):
			continue
		if enfant is Node2D or enfant is Control:
			trouves.append(enfant)
	return trouves


func _liberer(effets: Array[Node]) -> void:
	for noeud in effets:
		noeud.free()


## ⚠️⚠️ ATTENDRE LA SALVE : chaque effet au-delà du premier est posé par un minuteur (`DECALAGE_ENTRE_LES_EFFETS`),
## et un projectile met en plus le temps de son vol avant de poser son impact. La durée se DÉDUIT des constantes de
## l'écran : si l'auteur les tourne, l'essai suit tout seul.
func _attendre_la_salve(ecran: Variant) -> void:
	var salve: float = float(ecran.EFFETS_SIMULTANES_MAX) * float(ecran.DECALAGE_ENTRE_LES_EFFETS)
	await get_tree().create_timer(salve + 1.0).timeout


## L'écran tactique monté comme le jeu le monte, avec une graine fixe pour que le déploiement soit reproductible.
func _une_partie() -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_heros("Alpha"), _heros("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_animations_des_zones"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	var rencontre: Array[Dictionary] = [
		{ "fiche": _monstre("Griffu"), "quantite": 2, "distance": GameConstants.Distance.CLOSE },
	] as Array[Dictionary]
	GameState.rencontre_en_cours = rencontre

	var ecran: Variant = (load(ECRAN) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261220
	add_child(ecran)
	return ecran


## ⚠️⚠️ RÉ-ARMER ENTRE DEUX LANCERS : après une action, `unite_active` peut être remis à null par l'écran (le tour
## passe), et un second lancer partirait alors dans le vide SANS RIEN DIRE — c'est exactement ce qui a fait croire
## à une mesure que rien ne se posait.
func _armer(ecran: Variant, cap: FicheCapacite, lanceur: FicheEntite) -> void:
	ecran.unite_active = lanceur
	ecran.pouvoir_choisi = { "capacite": cap, "objet": null }
	ecran.set("action_prise", false)


## Un sort de GROUPE sur ses alliés — l'exemple de l'auteur (« un sort défensif sur ses alliés »). ⚠️ Le ciblage du
## PLATEAU est `cible_plateau` : `cible` ne le regarde pas.
func _sort_de_groupe() -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Zone de l'essai"
	cap.forme_de_zone = GameConstants.FormeDeZone.BURST
	cap.taille_de_zone = 6
	cap.range_squares = 40
	cap.cible_plateau = GameConstants.Target.ALL_ALLY
	cap.anim_tactical = _un_effet("IMPACT")
	# ⚠️ Sans cela, la couche refuse le sort (le coût par défaut d'une capacité neuve est un emplacement).
	cap.set("cout_capacites", GameConstants.AbilityCost.NONE)
	cap.set("cost", GameConstants.AbilityCost.NONE)
	return cap


## ==============================================================================
## 1. LES IMPACTS TOMBENT SUR LES CIBLES TOUCHÉES
## ==============================================================================

func test_les_impacts_tombent_sur_les_cibles_touchees() -> void:
	var nom := "Un impact par créature touchée — et un seul sur la zone si la fiche le demande"
	_debut(nom)

	var ecran: Variant = _une_partie()
	await get_tree().process_frame
	var alpha: FicheEntite = ecran.equipe[0]
	var beta: FicheEntite = ecran.equipe[1]
	var cap := _sort_de_groupe()
	var mienne: Vector2i = ecran.plateau.origine_de(alpha)
	var centre_alpha: Vector2 = ecran._centre_en_pixels(alpha)
	var centre_beta: Vector2 = ecran._centre_en_pixels(beta)
	_egal(cap.impact_global, false, "Une capacité neuve pose un impact par cible, comme le veut l'auteur")

	# ---- 1. LE DÉFAUT : un impact par créature touchée, posé SUR ELLE ------------------------------
	_armer(ecran, cap, alpha)
	var avant := _enfants(ecran)
	ecran._poser_la_zone(mienne)
	await _attendre_la_salve(ecran)
	var poses := _effets_ajoutes(ecran, avant)
	_egal(poses.size(), 2, "Deux alliés dans la zone : deux impacts, un par créature touchée")
	var sur_alpha := 0
	var sur_beta := 0
	for effet in poses:
		var ou := (effet as Node2D).global_position
		if ou.is_equal_approx(centre_alpha):
			sur_alpha += 1
		elif ou.is_equal_approx(centre_beta):
			sur_beta += 1
	_egal(sur_alpha, 1, "Un impact tombe SUR le premier allié")
	_egal(sur_beta, 1, "…et un SUR le second — pas au centre de la zone")
	_liberer(poses)

	# ---- 2. « IMPACT GLOBAL » : un seul, et il grandit avec la zone -------------------------------
	cap.impact_global = true
	_armer(ecran, cap, alpha)
	avant = _enfants(ecran)
	ecran._poser_la_zone(mienne)
	await _attendre_la_salve(ecran)
	poses = _effets_ajoutes(ecran, avant)
	_egal(poses.size(), 1, "Impact global : UN SEUL impact pour toute la zone")
	if poses.size() == 1 and poses[0] is Node2D:
		var grand := (poses[0] as Node2D).scale.x
		_verifier(
			grand > ecran.ECHELLE_DES_EFFETS,
			"…et il est plus grand que l'échelle normale du plateau (%.2f contre %.2f)"
			% [grand, ecran.ECHELLE_DES_EFFETS]
		)
	_liberer(poses)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 2. LE NOMBRE DE PROJECTILES PAR CIBLE
## ==============================================================================

func test_le_nombre_de_projectiles_par_cible_est_respecte() -> void:
	var nom := "Le nombre de projectiles par cible est celui de la fiche — et rien ne vole sur soi-même"
	_debut(nom)

	var ecran: Variant = _une_partie()
	await get_tree().process_frame
	var alpha: FicheEntite = ecran.equipe[0]
	var beta: FicheEntite = ecran.equipe[1]
	var centre_alpha: Vector2 = ecran._centre_en_pixels(alpha)
	var centre_beta: Vector2 = ecran._centre_en_pixels(beta)
	var cap := _sort_de_groupe()
	cap.effet_de_projectile = _un_effet("PROJECTILE")
	cap.projectiles_par_cible = 2
	_egal(cap.projectiles_par_cible, 2, "L'essai demande deux projectiles par cible")
	_armer(ecran, cap, alpha)

	# ⚠️ ON COMPTE LES IMPACTS, PAS LES PROJECTILES : un projectile met le temps de son vol avant de poser le sien,
	# et il disparaît avec lui. Un impact = un projectile parti.
	# ⚠️⚠️ ET LE LANCEUR COMPTE POUR UN : il est LUI-MÊME dans la zone (« tout le camp », et le caster en fait
	# partie), et sur lui rien ne vole — donc UN impact, pas la salve. C'est la règle de l'auteur, pas un défaut.
	var avant := _enfants(ecran)
	ecran._poser_la_zone(ecran.plateau.origine_de(alpha))
	await _attendre_la_salve(ecran)
	var poses := _effets_ajoutes(ecran, avant)
	var attendu: int = cap.projectiles_par_cible + 1
	_egal(poses.size(), attendu, "La salve sur le second allié, plus le seul impact du lanceur")
	var sur_alpha := 0
	var sur_beta := 0
	for effet in poses:
		var ou := (effet as Node2D).global_position
		if ou.is_equal_approx(centre_alpha):
			sur_alpha += 1
		elif ou.is_equal_approx(centre_beta):
			sur_beta += 1
	_egal(sur_alpha, 1, "Sur le lanceur : un seul impact (rien ne vole vers soi-même)")
	_egal(
		sur_beta, cap.projectiles_par_cible,
		"Sur l'autre allié : autant d'impacts que de projectiles demandés, tous posés SUR lui"
	)
	_liberer(poses)

	# ⚠️ SUR SOI, RIEN NE VOLE : c'est la décision de l'auteur (« le seul cas que je vois c'est pour self où seul
	# l'impact serait joué »). Le ciblage du PLATEAU, encore lui.
	cap.cible_plateau = GameConstants.Target.SELF
	cap.projectiles_par_cible = 3
	_armer(ecran, cap, alpha)
	avant = _enfants(ecran)
	ecran._poser_la_zone(ecran.plateau.origine_de(alpha))
	await _attendre_la_salve(ecran)
	poses = _effets_ajoutes(ecran, avant)
	_egal(poses.size(), 1, "Un sort lancé sur soi-même ne joue QUE son impact, quelle que soit la salve demandée")
	if poses.size() == 1 and poses[0] is Node2D:
		_verifier(
			(poses[0] as Node2D).global_position.is_equal_approx(centre_alpha),
			"…et cet impact se joue sur le lanceur lui-même"
		)
	_liberer(poses)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 3. UNE ZONE QUI NE PREND PERSONNE
## ==============================================================================

func test_une_zone_qui_ne_prend_personne_ne_pose_rien() -> void:
	var nom := "Une zone qui ne prend personne ne pose rien du tout (et ne fait rien voler)"
	_debut(nom)

	var ecran: Variant = _une_partie()
	await get_tree().process_frame
	var alpha: FicheEntite = ecran.equipe[0]
	var monstres: Array = ecran.plateaux_occupants().filter(
		func(u: Variant) -> bool: return u is FicheEntite and ecran.plateau.camp_de(u) != ecran.plateau.camp_de(alpha)
	)
	_verifier(not monstres.is_empty(), "L'essai a besoin d'au moins un monstre sur le plateau")

	var cap := _sort_de_groupe()
	cap.effet_de_projectile = _un_effet("PROJECTILE")
	# ⚠️ Un sort qui ne prend QUE son lanceur, posé sur une case de monstre : la zone ne prend personne. C'est la
	# décision de l'auteur — « pas de projectile » quand il n'y a personne.
	cap.cible_plateau = GameConstants.Target.SELF
	cap.anim_tactical = _un_effet("IMPACT")
	_armer(ecran, cap, alpha)

	var avant := _enfants(ecran)
	ecran._poser_la_zone(ecran.plateau.origine_de(monstres[0] as FicheEntite))
	await _attendre_la_salve(ecran)
	var poses := _effets_ajoutes(ecran, avant)
	_egal(poses.size(), 0, "Personne dans la zone : rien n'est posé, ni impact ni projectile")

	ecran.queue_free()
	_fin(nom)
