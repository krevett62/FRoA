extends Node

## ⭐⭐⭐ LA TAILLE DES ANIMATIONS DE L'ÉCRAN CLASSIQUE (16 déc. 2026).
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


## ⭐⭐⭐ LE COUP D'ARME SE VOIT, DANS LE COULOIR (16 déc. 2026, demande de l'auteur : « pour un objet on a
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


## ⭐⭐⭐ PLUSIEURS IMPACTS POUR UN MÊME SORT (16 déc. 2026, demande de l'auteur, ses mots) : « Ajout d'un champ int
## dans animation sous effet visuel (qui concerne le mode classique) -> nombre d'impacts (j'aimerais en mode
## classique on puisse afficher plusieurs impacts avec un court délai entre eux sur certains sorts) -> défaut à 1,
## purement visuel bien sûr (un peu comme le nombre de projectiles en tactique) ».
##
## ⚠️ L'ESSAI COMPTE LES EFFETS RÉELLEMENT POSÉS, par identifiant (voir la face du coup d'arme juste au-dessus, et
## pourquoi jamais par nom), et il attend le temps qu'il faut pour que TOUS soient là : le premier se pose tout de
## suite, les suivants à `GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE` d'intervalle — c'est le RÉGLAGE qu'on
## éprouve, jamais une valeur recopiée dans l'essai.
## ⚠️ Il éprouve aussi le DÉFAUT : un pouvoir qui n'en déclare qu'un ne doit en poser qu'un.
func test_un_pouvoir_a_plusieurs_impacts_les_pose_tous() -> void:
	var nom := "Un pouvoir qui déclare plusieurs impacts les pose tous, espacés du délai réglé"
	_debut(nom)

	var ecran: Variant = _une_partie()
	if ecran.equipe_joueurs.is_empty():
		_fin(nom)
		return
	var cible: FicheEntite = ecran.equipe_joueurs[0]

	var scene := PackedScene.new()
	var noeud := Node2D.new()
	noeud.name = "IMPACT"
	_egal(scene.pack(noeud), OK, "L'impact de l'essai se met en scène")
	noeud.free()

	var cap := FicheCapacite.new()
	cap.nom = "Pluie de l'essai"
	cap.effet_visuel = scene
	_egal(cap.nombre_d_impacts, 1, "Le défaut est UN impact : rien ne change pour les pouvoirs déjà écrits")

	# LE DÉFAUT D'ABORD : un seul impact, posé tout de suite et RENDU (c'est ce que l'appelant tient).
	var avant := {}
	for enfant in ecran.get_children():
		avant[enfant.get_instance_id()] = true
	var premier: Node = ecran.jouer_effet_visuel(cible, cap)
	_verifier(premier != null, "Le premier impact est posé et rendu, exactement comme avant ce champ")
	_egal(_compter_les_impacts(ecran, avant), 1, "Un pouvoir à un impact n'en pose qu'un")

	# ⭐ PUIS LE RÉGLAGE : trois impacts, et le temps qu'il faut pour qu'ils soient tous là.
	avant.clear()
	for enfant in ecran.get_children():
		avant[enfant.get_instance_id()] = true
	cap.nombre_d_impacts = 3
	ecran.jouer_effet_visuel(cible, cap)
	await get_tree().create_timer(2.0 * GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE + 0.4).timeout
	var poses: Array[Node] = _les_impacts(ecran, avant)
	_egal(poses.size(), 3, "Le pouvoir à trois impacts les pose tous les trois")

	# ⭐⭐⭐ ET LES SUIVANTS SONT DÉCALÉS (demande de l'auteur : « Est-ce qu'il est possible quand on joue plusieurs
	# impacts de leur mettre de légers offsets après le premier (premier centré et après un petit offset en x/y de
	# 5 à 15 pixels pour commencer) ? »). Le premier reste au centre : c'est l'impact du sort ; sans décalage, tous
	# tomberaient l'un sur l'autre et la répétition ne se lirait pas.
	#
	# ⚠️⚠️ ON ÉPROUVE LE DÉCALAGE LUI-MÊME, jamais la position des impacts à l'écran : entre le premier et les
	# suivants, il s'écoule deux délais pendant lesquels l'écran se replace (le journal grandit, les portraits
	# bougent) — mesurer leur écart mesurerait ce déménagement, pas le décalage. On pose donc un nœud à une position
	# connue, on lui applique le décalage comme le fait le rejeu, et on regarde ce qu'il a pris.
	# ⚠️ Les bornes sont LUES dans GameConstants : l'essai ne recopie ni 5 ni 15.
	var minimum := GameConstants.OFFSET_MIN_ENTRE_LES_IMPACTS_EN_CLASSIQUE
	var maximum := GameConstants.OFFSET_MAX_ENTRE_LES_IMPACTS_EN_CLASSIQUE
	var temoin := Node2D.new()
	temoin.global_position = Vector2(500.0, 300.0)
	for i in range(4):
		ecran._decaler_un_impact(temoin)
		var ecart: Vector2 = temoin.global_position - Vector2(500.0, 300.0)
		_verifier(
			absf(ecart.x) >= minimum - 0.01 and absf(ecart.x) <= maximum + 0.01
			and absf(ecart.y) >= minimum - 0.01 and absf(ecart.y) <= maximum + 0.01,
			"Le décalage reste entre les bornes réglées, dans les deux axes (écart : %s)" % str(ecart)
		)
		temoin.global_position = Vector2(500.0, 300.0)
	temoin.free()

	# ⭐ ET LES TROIS IMPACTS NE SONT PAS TOUS AU MÊME ENDROIT : c'est ce que le décalage cherche à obtenir.
	var distinctes := {}
	for pose in poses:
		distinctes[(pose as Node2D).global_position] = true
	_verifier(distinctes.size() > 1, "Les impacts d'une salve ne tombent pas tous exactement au même endroit")

	ecran.queue_free()
	_fin(nom)


## Les effets NOUVEAUX posés sur l'écran, dans l'ordre où ils s'y trouvent. On les reconnaît par identifiant (Godot
## renomme un doublon en @Nom@N) et on ne retient que les Node2D : un « -3 » flottant est un Control.
func _les_impacts(ecran: Variant, avant: Dictionary) -> Array[Node]:
	var poses: Array[Node] = []
	for enfant in ecran.get_children():
		if not avant.has(enfant.get_instance_id()) and enfant is Node2D:
			poses.append(enfant)
	return poses


## Combien d'effets NOUVEAUX sont posés sur l'écran ? Voir _les_impacts, qui sait lesquels.
func _compter_les_impacts(ecran: Variant, avant: Dictionary) -> int:
	return _les_impacts(ecran, avant).size()


## ==============================================================================
## ⭐⭐⭐⭐⭐ UN ÉTAT REFUSÉ NE MONTRE PAS SON SIGLE (5 janv. 2027).
##
## Retour de l'auteur : « vérifie les affichages flottants en mode de combat classique … des états affichés alors
## qu'ils n'ont pas été infligés, « MOR » entre autres ».
##
## ⚠️⚠️ LA CAUSE EST MESURÉE, ET ELLE EST ICI EXACTEMENT : `FicheEntite.appliquer_statut` écrit une PHRASE même
## quand il REFUSE de poser un état — « Ragnar : insensible à Mort », « … résiste à Poisson » — puis rend la main
## SANS RIEN POSER. Or l'écran des armes jugeait sur cette phrase seule (`if phrase.is_empty(): return`) : il
## posait donc le SIGLE d'un état que la cible ne portait pas. Le second chemin (les états portés par un EFFET de
## capacité) avait le même défaut par un autre biais : il lisait les états DÉCLARÉS par l'effet dès que la ligne
## n'avait pas résisté, sans jamais savoir si la pose avait été acceptée.
##
## ⭐⭐ LES DEUX SE MESURENT MAINTENANT SUR LA CIBLE. L'essai monte la VRAIE scène et compte les textes flottants
## (un sigle flottant est un `Label`, voir combat.gd::afficher_texte_flottant) : un état POSÉ en affiche un, un
## état REFUSÉ n'en affiche AUCUN — et la phrase du refus, elle, part quand même au journal.
##
## ⚠️ L'essai ne recopie aucune donnée de l'auteur : son état et son arme sont montés ici, et l'état repart comme
## il est venu (le catalogue est partagé par tout le processus, voir test_application_effets).
## ⚠️ Il n'attend PAS la fin de l'annonce, comme le test du coup d'arme juste au-dessus : le sigle est posé avant
## l'attente du journal, et c'est lui qu'on mesure.
func test_un_etat_refuse_ne_montre_pas_son_sigle() -> void:
	var nom := "Un état refusé ne montre pas son sigle, un état posé le montre"
	_debut(nom)

	var ecran: Variant = _une_partie()
	if ecran.equipe_joueurs.size() < 2:
		_fin(nom)
		return
	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	var defenseur: FicheEntite = ecran.equipe_joueurs[1]

	# L'état d'essai porte un SIGLE bien à lui : c'est lui qu'on compte à l'écran, et il ne doit rien au catalogue.
	var etat := Statut.new()
	etat.id = "essai_etat_affiche"
	etat.nom = "État affiché de l'essai"
	etat.sigle = "EES"
	etat.duree_tours = 5
	Statuts._ajouter(etat)

	# Une arme NEUVE qui inflige cet état : c'est le chemin de `_annoncer_statut_d_attaque`, celui du défaut.
	var arme := FicheItem.new()
	arme.nom = "Lame de l'essai"
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.statut_inflige = etat.id
	_egal(attaquant.equiper_item(arme).get("succes", false), true, "L'essai équipe son arme")

	var touche := ResultatAttaque.new()
	touche.issue = ResultatAttaque.Issue.TOUCHE

	# --- ① LA CIBLE Y EST INSENSIBLE : rien n'est posé, donc aucun sigle à l'écran ---------------------------
	defenseur.statuts_immunises = PackedStringArray([etat.id])
	var avant_refus := _les_enfants(ecran)
	ecran._annoncer_statut_d_attaque(attaquant, defenseur, touche)
	_verifier(not defenseur.a_le_statut(etat.id), "La cible insensible ne porte pas l'état")
	_egal(
		_les_textes_a_l_ecran(ecran, avant_refus, etat.sigle).size(), 0,
		"…et son SIGLE n'apparaît pas : c'est le défaut corrigé"
	)

	# --- ② LA MÊME ANNONCE SUR UNE CIBLE ORDINAIRE : l'état se pose, et le sigle se voit ---------------------
	defenseur.statuts_immunises = PackedStringArray()
	var avant_pose := _les_enfants(ecran)
	ecran._annoncer_statut_d_attaque(attaquant, defenseur, touche)
	_verifier(defenseur.a_le_statut(etat.id), "Là, l'état est réellement posé")
	_egal(
		_les_textes_a_l_ecran(ecran, avant_pose, etat.sigle).size(), 1,
		"…et le sigle s'affiche, une fois"
	)

	ecran.queue_free()
	Statuts._statuts.erase(etat)
	Statuts._par_id.erase(etat.id)
	_fin(nom)


## Les identifiants des enfants de l'écran, pour ne regarder que ce qui apparaît ENSUITE.
func _les_enfants(ecran: Variant) -> Dictionary:
	var vus := {}
	for enfant in ecran.get_children():
		vus[enfant.get_instance_id()] = true
	return vus


## Les TEXTES FLOTTANTS nés depuis `avant`, et — si `texte` est donné — ceux dont le texte est exactement celui-là.
## Ce sont les `Label` que pose `afficher_texte_flottant` : les lignes du journal, elles, n'en sont pas.
func _les_textes_a_l_ecran(ecran: Variant, avant: Dictionary, texte: String = "") -> Array[Label]:
	var trouves: Array[Label] = []
	for enfant in ecran.get_children():
		if not (enfant is Label) or avant.has(enfant.get_instance_id()):
			continue
		var label := enfant as Label
		if texte.is_empty() or label.text == texte:
			trouves.append(label)
	return trouves
