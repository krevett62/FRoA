extends Node

## ⭐⭐⭐ LA TAILLE DES ANIMATIONS DE L'ÉCRAN CLASSIQUE (20 déc. 2026).
##
## Demande de l'auteur : « les animations en mode classique il faut les grossir … un facteur x3 me semble
## pertinent ». Le plateau grossit les siennes depuis toujours (`ECHELLE_DES_EFFETS`) ; l'écran classique, lui,
## les posait à leur taille native (`jouer_effet_visuel`), et l'écart se voyait à l'œil : des impacts minuscules
## à côté des portraits.
##
## L'essai MONTE LA VRAIE SCÈNE, et ce n'est pas du luxe : c'est la seule façon d'avoir un portrait où poser
## l'effet (`_trouver_control_pour_entite` cherche la fiche dans les portraits que l'écran vient de construire).
## Puis il pose un effet d'essai dont la scale de départ n'est PAS 1 — c'est le cas qui dit si le réglage
## MULTIPLIE ce que la scène de l'effet s'est déjà donné, ou l'écrase.
##
## ⚠️ Rien n'est sauvé : les trois chemins d'écriture du projet sont redirigés avant tout le reste (convention du
## projet, voir les autres suites), et la partie montée ne vit que dans GameState, le temps de l'essai.

const DOSSIER_DE_TEST: String = "user://test_animations_classique/"
const ECRAN: String = GameConstants.BATTLE_SCREEN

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


## L'essai ne laisse derrière lui que ce qu'il a créé, et rien d'autre.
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


func _un_heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


func _un_monstre(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 20
	fiche.pv_actuels = 20
	return fiche


## L'écran classique, monté comme le jeu le monte : une équipe, un étage, une rencontre. Son `_ready` appelle
## alors `initialiser_combat`, donc les portraits existent quand l'essai pose son effet.
func _une_partie() -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_un_heros("Alpha"), _un_heros("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_animations_du_test"
	# ⚠️ AUCUN TERRAIN DÉCLARÉ : la règle retombe sur l'arène du jeu, comme dans les autres suites.
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	var rencontre: Array[Dictionary] = [
		{ "fiche": _un_monstre("Griffu"), "quantite": 1, "distance": GameConstants.Distance.CLOSE },
	]
	GameState.rencontre_en_cours = rencontre

	var ecran: Variant = (load(ECRAN) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


## ==============================================================================
## L'ÉCHELLE DES ANIMATIONS DE L'ÉCRAN CLASSIQUE
## ==============================================================================

func test_un_effet_du_classique_est_grossi() -> void:
	_debut("Un effet posé par l'écran classique sort à l'échelle réglée")

	var ecran: Variant = _une_partie()
	if ecran.equipe_joueurs.is_empty():
		_fin("Un effet posé par l'écran classique sort à l'échelle réglée")
		return
	var cible: FicheEntite = ecran.equipe_joueurs[0]

	# L'effet d'essai : un Node2D NU, et sa scale de départ n'est pas 1 — un effet peut se donner une taille dans
	# sa propre scène, et l'échelle de l'écran doit la MULTIPLIER, pas la remplacer.
	var effet := Node2D.new()
	effet.scale = Vector2(0.5, 0.5)
	var scene := PackedScene.new()
	_egal(scene.pack(effet), OK, "L'effet d'essai se met en scène")
	effet.free()

	var cap := FicheCapacite.new()
	cap.nom = "Explosion de l'essai"
	cap.effet_visuel = scene

	var pose: Node = ecran.jouer_effet_visuel(cible, cap)
	_verifier(pose != null, "L'écran pose bien l'effet sur le portrait de sa cible")
	if pose is CanvasItem:
		var attendu: float = 0.5 * GameConstants.ECHELLE_DES_ANIMATIONS_EN_CLASSIQUE
		_egal((pose as CanvasItem).scale.x, attendu, "L'effet prend la taille réglée, en MULTIPLIANT la sienne")
		_egal((pose as CanvasItem).z_index, 100, "Et il passe toujours par-dessus le reste")

	ecran.queue_free()
	_fin("Un effet posé par l'écran classique sort à l'échelle réglée")


## ⭐⭐⭐ LE COUP D'ARME SE VOIT, DANS LE COULOIR (20 déc. 2026, demande de l'auteur : « pour un objet on a
## également l'équivalent »). `FicheItem.anim_standard` existait depuis le 17 déc. et AUCUN code ne le lisait : un
## coup d'épée ne se voyait donc pas dans cet écran, alors que le plateau, lui, joue `anim_tactical` depuis la même
## date. C'est le pendant exact de `_l_animation_d_un_coup`.
##
## ⚠️⚠️ L'ESSAI COMPTE LES NŒUDS AJOUTÉS PAR IDENTIFIANT (jamais par nom : Godot renomme un doublon en @Nom@N), et
## il ne retient que les Node2D : `executer_attaque_arme` pose AUSSI un « -3 » flottant, qui est un Control et qui
## ne fait pas partie de ce qu'on mesure.
## ⚠️ Et il se donne une arme NEUVE : aucune donnée de l'auteur n'est lue ni recopiée.
func test_le_coup_d_arme_joue_l_animation_de_l_objet() -> void:
	var nom := "Un coup d'arme du couloir joue l'animation de l'arme tenue"
	_debut(nom)

	var ecran: Variant = _une_partie()
	if ecran.equipe_joueurs.size() < 2:
		_fin(nom)
		return
	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	var defenseur: FicheEntite = ecran.equipe_joueurs[1]

	var scene := PackedScene.new()
	var noeud := Node2D.new()
	noeud.name = "COUP"
	_egal(scene.pack(noeud), OK, "L'animation d'essai se met en scène")
	noeud.free()

	var arme := FicheItem.new()
	arme.nom = "Épée de l'essai"
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.anim_standard = scene
	_egal(attaquant.equiper_item(arme).get("succes", false), true, "L'essai équipe son arme")
	_egal(attaquant.get_arme_equipee(), arme, "…et c'est bien elle qui est tenue")

	var avant := {}
	for enfant in ecran.get_children():
		avant[enfant.get_instance_id()] = true

	ecran.executer_attaque_arme(attaquant, defenseur)

	var poses: Array[Node] = []
	for enfant in ecran.get_children():
		if not avant.has(enfant.get_instance_id()) and enfant is Node2D:
			poses.append(enfant)
	_egal(poses.size(), 1, "Le coup d'arme a posé l'animation de l'arme, une fois")
	if poses.size() == 1:
		# ⚠️ Le couloir n'a pas de « centre en pixels » (c'est l'outil du plateau) : il trouve le PORTRAIT de la
		# cible, et c'est son milieu qui compte — exactement là où l'écran pose l'animation.
		var support := ecran._trouver_control_pour_entite(defenseur) as Control
		_verifier(
			support != null and (poses[0] as Node2D).global_position.is_equal_approx(
				support.global_position + (support.size / 2.0)
			),
			"…sur le DÉFENSEUR, qui est là où un coup porte"
		)

	ecran.queue_free()
	_fin(nom)
