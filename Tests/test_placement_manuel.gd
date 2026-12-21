extends Node

## ⭐⭐⭐ LE PLACEMENT MANUEL DES UNITÉS DU JOUEUR (21 déc. 2026).
##
## Le chantier demandé par l'auteur : « placement manuel des unités » — que le JOUEUR place ses héros lui-même avant
## que la bataille ne commence, au lieu de les recevoir posés.
##
## ⚠️⚠️ CE QUE CE FICHIER DOIT PROUVER, ET RIEN D'AUTRE :
##   1. le jeu d'aujourd'hui (SANS mission) ne change pas d'un poil — c'est la première chose à tenir ;
##   2. une mission ouvre le placement, et la zone proposée est CELLE DU DÉPLOIEMENT (les cases de la mission, ou la
##      bande de la troupe) — jamais une zone inventée par l'écran ;
##   3. placer ne dépense AUCUN point de mouvement : on choisit une place dans celle qu'on nous a donnée ;
##   4. on ne sort pas de la zone, même en cliquant ailleurs ;
##   5. « Commencer le combat » rend la main au tour, et c'est le tour ordinaire qui reprend.
##
## ⚠️ IL MONTE TOUT LUI-MÊME (une équipe, un terrain, une mission, une rencontre) : aucun fichier de l'auteur n'est
## lu, et rien n'est écrit — l'écran tactique ne sauvegarde nulle part (même promesse que test_combat_tactical).

const COMBAT_TACTICAL: String = "res://Scenes/Battle/Tactical/combat_tactical.tscn"

var echecs: Array[String] = []
## Le mode de la configuration active, mis de côté le temps de l'essai (comme l'écran de mise au point : en mémoire
## seulement, aucun .tres n'est écrit).
var _mode_mis_de_cote: int = -1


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


## Le MODE de la bataille, posé et rendu. ⚠️ C'est la configuration active qui le porte (voir GameState.mode_de_combat),
## et l'écran de mise au point la modifie exactement de cette façon : on ne touche à aucun fichier.
func _poser_le_mode(mode: int) -> bool:
	var active := ConfigurationPartie.get_active()
	if active == null:
		return false
	if _mode_mis_de_cote < 0:
		_mode_mis_de_cote = active.mode_de_combat
	active.mode_de_combat = mode
	return true


func _rendre_le_mode() -> void:
	var active := ConfigurationPartie.get_active()
	if active != null and _mode_mis_de_cote >= 0:
		active.mode_de_combat = _mode_mis_de_cote
	_mode_mis_de_cote = -1


func _un_heros(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.force = 8
	perso.constitution = 6
	perso.dexterite = 5
	perso.agilite = 5
	return perso


func _un_monstre(nom: String) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = nom
	monstre.pv_max = 12
	monstre.pv_actuels = 12
	monstre.force = 6
	return monstre


## LA MISSION DE L'ESSAI : un terrain de 12 × 9, six cases pour la troupe, un groupe d'en face. Elle est montée en
## code, jamais lue dans les ressources de l'auteur.
func _une_mission() -> FicheMission:
	var terrain := FicheTerrainCombat.new()
	terrain.id = "champ_du_placement"
	terrain.largeur = 12
	terrain.hauteur = 9

	var mission := FicheMission.new()
	mission.id = "placement_d_essai"
	mission.nom = "Le placement de l'essai"
	mission.terrain = terrain
	mission.la_troupe_participe = true
	mission.cases_de_la_troupe = [
		Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3),
		Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3),
	] as Array[Vector2i]
	mission.ennemis = [{ "fiche": _un_monstre("Rôdeur"), "quantite": 1, "distance": GameConstants.Distance.LONG }]
	return mission


## L'ÉCRAN, monté comme le fait test_combat_tactical : une équipe de deux, un étage, une rencontre, une graine FIXE
## (le déploiement mélange ses cases, et sans graine aucun essai ne serait reproductible).
## ⚠️ `avec_mission` est le SEUL écart entre les deux montages, et c'est justement ce que ce fichier compare.
func _une_partie(avec_mission: bool) -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux du placement"
	var membres: Array[FicheEntite] = [_un_heros("Alpha"), _un_heros("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_placement_du_test"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	GameState.rencontre_en_cours = [
		{ "fiche": _un_monstre("Griffu"), "quantite": 1, "distance": GameConstants.Distance.CLOSE },
	] as Array[Dictionary]

	GameState.mission_en_cours = _une_mission() if avec_mission else null

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261221
	add_child(ecran)
	return ecran


func _lacher(ecran: Variant) -> void:
	remove_child(ecran)
	ecran.queue_free()
	GameState.mission_en_cours = null


## Un vrai événement de souris, à l'endroit du plateau où se trouve cette case (le geste du fichier voisin : le clic
## passe par le VRAI guichet de l'écran, pas par un raccourci de test).
func _clic(ecran: Variant, ou: Vector2i) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = ecran.carte.position + ecran.plateau.centre_du_corps_en_pixels(ou, Vector2i(1, 1))
	ecran._unhandled_input(clic)


## ==============================================================================
## 1. LE JEU D'AUJOURD'HUI N'A PAS BOUGÉ
## ==============================================================================

func test_sans_mission_le_placement_n_existe_pas() -> void:
	_debut("Hors mode à zones, le placement n'existe pas : le combat commence comme avant")

	# ⚠️⚠️ HORS MODE À ZONES : c'est le MODE qui décide (voir _deploiement_en_zone), et le jeu d'aujourd'hui
	# (classique ou tactique) ne doit rien voir changer — pas de phase, pas de bouton.
	if not _poser_le_mode(GameConstants.ModeDeCombat.TACTIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode tactique")
		_fin("Hors mode à zones, le placement n'existe pas : le combat commence comme avant")
		return

	var ecran: Variant = _une_partie(false)
	_verifier(not ecran.placement_en_cours, "Aucun placement ne s'ouvre hors mode à zones")
	if ecran.bouton_commencer != null:
		_verifier(not ecran.bouton_commencer.visible, "…et son bouton reste caché")
	_verifier(not ecran.ordre.is_empty(), "Le combat a bien commencé (tout le monde est dans l'ordre)")
	_verifier(ecran.unite_active != null, "…et quelqu'un joue déjà")
	# ⚠️ ET LA MAIN EST OUVERTE, comme hier : le premier tour n'attend pas qu'on ait cliqué quoi que ce soit.
	_verifier(ecran.unite_ouverte or ecran.en_attente_du_choix, "Le tour est ouvert, comme avant")
	_lacher(ecran)
	_rendre_le_mode()
	_fin("Hors mode à zones, le placement n'existe pas : le combat commence comme avant")


## ==============================================================================
## 1bis. SANS MISSION, LA ZONE EST LA BANDE DE LA TROUPE
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT QUE L'AUTEUR A VU (21 déc. 2026 : « aucune zone bleue n'apparaît en début de combat ») : son projet
## n'a AUCUNE FicheMission, et mes premières batailles exigeaient donc une mission pour ouvrir la phase. C'est le MODE
## qui doit décider — comme pour la zone du camp d'en face —, et une bataille SRPG sans mission se déploie dans la
## BANDE de la troupe, celle que le jeu lui donnait déjà.
func test_sans_mission_la_zone_est_la_bande_de_la_troupe() -> void:
	_debut("Sans mission, le placement s'ouvre sur la bande de déploiement de la troupe")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Sans mission, le placement s'ouvre sur la bande de déploiement de la troupe")
		return

	var ecran: Variant = _une_partie(false)
	_verifier(ecran.placement_en_cours, "Le placement s'ouvre SANS mission, en mode à zones")
	_verifier(not ecran.positions_atteignables.is_empty(), "…avec des cases bleues à montrer")

	# ⚠️ ET CES CASES SONT CELLES DE LA PREMIÈRE BANDE : on la lit sur la règle du déploiement, jamais recopiée.
	var bandes := DeploiementTactique.bandes(ecran.plateau)
	_verifier(not bandes.is_empty(), "Le plateau a bien une bande de troupe")
	if not bandes.is_empty():
		var bande: Vector2i = bandes[0]
		for case_visee: Vector2i in ecran.positions_atteignables:
			_verifier(
				case_visee.x >= bande.x and case_visee.x <= bande.y,
				"La case %s est dans la bande de la troupe (colonnes %d à %d)" % [
					str(case_visee), bande.x, bande.y
				]
			)
	if ecran.bouton_commencer != null:
		_verifier(ecran.bouton_commencer.visible, "Le bouton « Commencer le combat » est là")

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Sans mission, le placement s'ouvre sur la bande de déploiement de la troupe")


## ==============================================================================
## 2. UNE MISSION OUVRE LE PLACEMENT, SUR LA ZONE DU DÉPLOIEMENT
## ==============================================================================

func test_une_mission_ouvre_le_placement() -> void:
	_debut("Une mission ouvre le placement, sur les cases du déploiement")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Une mission ouvre le placement, sur les cases du déploiement")
		return

	var mission := _une_mission()
	var ecran: Variant = _une_partie(true)

	_verifier(ecran.placement_en_cours, "Le placement est ouvert")
	_verifier(ecran.unite_active != null, "Un héros est déjà désigné (la zone se voit sans rien cliquer)")
	_verifier(
		ecran.deplacement_arme,
		"Le déplacement est armé : c'est ce qui rend les cases bleues cliquables ET peintes"
	)
	if ecran.bouton_commencer != null:
		_verifier(ecran.bouton_commencer.visible, "Le bouton « Commencer le combat » est là")
		_verifier(not ecran.bouton_commencer.disabled, "…et il est cliquable")

	# ⭐⭐⭐ LA ZONE EST CELLE DU DÉPLOIEMENT, ET RIEN D'AUTRE : aucune case proposée ne doit sortir des cases de la
	# mission (ni se poser sur un mur).
	var zone: Dictionary = ecran.positions_atteignables
	_verifier(not zone.is_empty(), "La zone du placement n'est pas vide")
	for case_visee: Vector2i in zone:
		_verifier(
			mission.cases_de_la_troupe.has(case_visee),
			"La case %s fait partie du déploiement de la mission" % str(case_visee)
		)
		_verifier(
			ecran.plateau.est_libre_pour(case_visee, Vector2i.ONE, ecran.heros_en_placement, [] as Array[Vector2i]),
			"…et elle est tenable (pas un mur, personne dessus)"
		)

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Une mission ouvre le placement, sur les cases du déploiement")


## ==============================================================================
## 3. PLACER NE COÛTE AUCUN POINT DE MOUVEMENT
## ==============================================================================

func test_placer_ne_coute_aucun_point_de_mouvement() -> void:
	_debut("Placer un héros ne dépense rien : la zone reste la même")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Placer un héros ne dépense rien : la zone reste la même")
		return

	var ecran: Variant = _une_partie(true)
	var heros: FicheEntite = ecran.equipe[0]
	var zone_avant: Array = ecran.positions_atteignables.keys().duplicate()
	var depart: Vector2i = ecran.plateau.origine_de(heros)

	# ⚠️ ON CHERCHE UNE CASE LIBRE DE LA ZONE, AUTRE QUE CELLE DU HÉROS, ET QUI NE SOIT À PERSONNE : sinon le clic
	# devrait déloger quelqu'un, et ce n'est pas ce que ce test mesure.
	var visee := Vector2i(-1, -1)
	for case_visee: Vector2i in ecran.positions_atteignables:
		if case_visee != depart and ecran.plateau.unite_sur(case_visee) == null:
			visee = case_visee
			break
	_verifier(visee != Vector2i(-1, -1), "Une case libre attend le héros dans sa zone")
	if visee == Vector2i(-1, -1):
		_lacher(ecran)
		_rendre_le_mode()
		_fin("Placer un héros ne dépense rien : la zone reste la même")
		return

	_clic(ecran, visee)

	_egal(ecran.plateau.origine_de(heros), visee, "Le héros est à la case cliquée")
	_verifier(ecran.placement_en_cours, "Le placement est toujours en cours (rien ne l'a refermé)")
	# ⭐⭐ L'INVARIANT QUI COMPTE : la zone n'a pas fondu. Un déplacement ordinaire la réduirait de ce qu'il vient de
	# parcourir — ici, placer ne coûte rien, et les mêmes cases restent proposées.
	for case_visee: Vector2i in zone_avant:
		if case_visee == depart:
			continue
		_verifier(
			ecran.positions_atteignables.has(case_visee),
			"La case %s reste proposée après un placement" % str(case_visee)
		)

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Placer un héros ne dépense rien : la zone reste la même")


## ==============================================================================
## 4. ON NE SORT PAS DE LA ZONE
## ==============================================================================

func test_on_ne_sort_pas_de_la_zone() -> void:
	_debut("Un clic hors de la zone ne déplace personne")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Un clic hors de la zone ne déplace personne")
		return

	var ecran: Variant = _une_partie(true)
	var heros: FicheEntite = ecran.equipe[0]
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var loin := Vector2i(ecran.plateau.largeur - 1, ecran.plateau.hauteur - 1)
	_verifier(not ecran.positions_atteignables.has(loin), "Le coin opposé n'est pas dans la zone (sinon ce test ne prouve rien)")

	_clic(ecran, loin)

	_egal(ecran.plateau.origine_de(heros), depart, "Le héros n'a pas bougé d'un pouce")

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Un clic hors de la zone ne déplace personne")


## ==============================================================================
## 5. « COMMENCER LE COMBAT » REND LA MAIN AU TOUR
## ==============================================================================

func test_commencer_le_combat_rend_la_main_au_tour() -> void:
	_debut("« Commencer le combat » referme le placement et ouvre le premier tour")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("« Commencer le combat » referme le placement et ouvre le premier tour")
		return

	var ecran: Variant = _une_partie(true)
	_verifier(ecran.placement_en_cours, "Le placement est ouvert avant l'appui")
	if ecran.bouton_commencer != null:
		ecran.bouton_commencer.pressed.emit()

	_verifier(not ecran.placement_en_cours, "Le placement est refermé")
	# ⚠️⚠️ ON NE DEMANDE PAS QUE LA LISTE SOIT VIDE, ET C'EST VOULU : le premier tour ordinaire ouvre sa PROPRE zone
	# de déplacement (voir `_montrer_ce_qu_il_peut_faire`), qui peut donc être remplie au moment où l'on regarde. Ce
	# qui compte est que la phase soit finie — et que ses cases à elle ne soient plus armées.
	_verifier(not ecran.deplacement_arme, "Les cases bleues du placement sont éteintes")
	# ⭐⭐⭐ LA MAIN REVIENT AU TOUR ORDINAIRE, ET C'EST LUI QUI DÉCIDE : dans un mode sans initiative, il demande au
	# joueur quelle unité agit (voir _commencer_le_tour) — donc soit la main est ouverte, soit la question est posée.
	_verifier(
		ecran.unite_ouverte or ecran.en_attente_du_choix,
		"Le tour ordinaire a repris la main (ouverte, ou en attente du choix de l'unité)"
	)
	if ecran.bouton_commencer != null:
		_verifier(not ecran.bouton_commencer.visible, "Le bouton du placement s'est effacé")

	_lacher(ecran)
	_rendre_le_mode()
	_fin("« Commencer le combat » referme le placement et ouvre le premier tour")
