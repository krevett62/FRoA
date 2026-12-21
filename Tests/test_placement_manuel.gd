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


## ⭐⭐⭐ LA MISSION DONT LA ZONE EST EXACTEMENT CELLE DE LA TROUPE (21 déc. 2026) : c'est LA CARTE DE L'AUTEUR, mesurée
## — trois cases peintes pour trois unités —, et c'est ce cas-là qui ne montrait AUCUNE zone : la troupe occupait toutes
## les cases du déploiement, donc `est_libre_pour` les refusait toutes. Elle est montée ici sur DEUX cases, pour
## l'équipe de deux du fichier.
func _une_mission_pleine() -> FicheMission:
	var mission := _une_mission()
	mission.id = "placement_plein"
	mission.nom = "La zone pleine de l'essai"
	mission.cases_de_la_troupe = [Vector2i(1, 1), Vector2i(2, 1)] as Array[Vector2i]
	return mission


## ⭐⭐⭐ LA MISSION QUI DIT LES DEUX CHOSES (21 déc. 2026, retour de l'auteur : « quand la partie démarre les trois
## unités ne sont pas sur leurs places attitrées par défaut (les fameux points unite 1, unite 2, unite 3) ») : ses
## PLACES — où la troupe PART, « selon le positionnement des nodes unite1, unite2… » — ET sa ZONE, le rectangle où elle a
## le droit d'aller. C'est exactement ce que sa carte peint depuis qu'elle est bien lue, et c'est ce que le placement doit
## distinguer : le bleu se lit sur la ZONE, le départ se lit sur les PLACES.
func _une_mission_avec_zone() -> FicheMission:
	var mission := _une_mission()
	mission.id = "placement_avec_zone"
	mission.nom = "La mission à zone de l'essai"
	mission.cases_de_la_troupe = [Vector2i(1, 1), Vector2i(2, 1)] as Array[Vector2i]
	var zone: Array[Vector2i] = []
	for x in range(5, 8):
		for y in range(4, 6):
			zone.append(Vector2i(x, y))
	mission.zone_de_la_troupe = zone
	return mission


## L'ÉCRAN, monté comme le fait test_combat_tactical : une équipe de deux, un étage, une rencontre, une graine FIXE
## (le déploiement mélange ses cases, et sans graine aucun essai ne serait reproductible).
## ⚠️ `avec_mission` est le SEUL écart entre les deux montages, et c'est justement ce que ce fichier compare.
## ⚠️ ET `mission_particuliere` N'EST LÀ QUE POUR UN ESSAI QUI VEUT LA SIENNE (voir `_une_mission_pleine`) : sans
## elle, on garde exactement la mission d'hier — les autres essais ne voient donc aucun changement.
## ⚠️ ET `combien_de_heros` SERT AU SURPLUS (21 déc. 2026) : le cas de l'auteur est une troupe PLUS GRANDE que les
## places peintes — « j'ai rajouté +1 unité dans chaque camp grâce au débug ». Sans ce paramètre, aucun essai ne
## pourrait éprouver le repli, et c'est justement là qu'était le défaut.
func _une_partie(avec_mission: bool, mission_particuliere: FicheMission = null,
		combien_de_heros: int = 2) -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux du placement"
	var membres: Array[FicheEntite] = [_un_heros("Alpha"), _un_heros("Beta")]
	for i in range(2, combien_de_heros):
		membres.append(_un_heros("Héros %d" % (i + 1)))
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_placement_du_test"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	GameState.rencontre_en_cours = [
		{ "fiche": _un_monstre("Griffu"), "quantite": 1, "distance": GameConstants.Distance.CLOSE },
	] as Array[Dictionary]

	GameState.mission_en_cours = mission_particuliere if mission_particuliere != null \
		else (_une_mission() if avec_mission else null)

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
		# ⚠️⚠️ UNE CASE DE LA ZONE PEUT ÊTRE TENUE PAR UN DES SIENS (21 déc. 2026) : c'est même le cas de la carte de
		# l'auteur, qui peint autant de cases que d'unités — la zone est alors PLEINE, et c'est par ÉCHANGE qu'on s'y
		# place (voir `_echanger_deux_heros`). Ce qui reste interdit, et qui doit le rester : le mur, et la créature du
		# camp d'en face.
		_verifier(
			ecran.plateau.est_libre_pour(case_visee, Vector2i.ONE, ecran.heros_en_placement, [] as Array[Vector2i])
				or ecran._la_case_est_prise_par_la_troupe(case_visee),
			"…et elle est tenable, ou tenue par l'un des nôtres (elle se prend alors par échange)"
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
## 6. UNE ZONE PLEINE NE SE RÉORGANISE PLUS PAR ÉCHANGE
## ==============================================================================

## ⭐⭐⭐ LE GESTE D'ÉCHANGE A ÉTÉ RETIRÉ À LA DEMANDE DE L'AUTEUR (21 déc. 2026 : « en déploiement cliquer sur une autre
## unité échange sa place avec celle actuelle c'est bien mais au final c'est super galère pour placer tes unités où tu
## veux vu que dès que tu en sélectionnes une autre, elle inverse sa place avec celle que tu venais de placer au bon
## endroit justement… il faut enlever ça ! »).
##
## ⚠️⚠️ CE QUE CE TEST VERROUILLE MAINTENANT : la zone reste AFFICHÉE et cliquable — c'était le défaut d'avant, une zone
## vide, qui rendait tout déplacement impossible —, et cliquer un frère ne fait que le PRENDRE : aucun pion ne bouge, ni
## celui qu'on vient de placer ni le sien. C'est exactement la gêne que l'auteur décrivait.
##
## ⚠️ LE CONTRÔLE QUI COMPTE EST CELUI DES DEUX CASES : un échange déplacerait les deux corps à la fois, donc c'est en
## regardant CHAQUE case qu'on voit qu'aucun des deux n'a bougé.
func test_cliquer_un_autre_heros_ne_deplace_personne() -> void:
	_debut("Cliquer un autre héros ne déplace personne")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Cliquer un autre héros ne déplace personne")
		return

	var ecran: Variant = _une_partie(true, _une_mission_pleine())
	var premier: FicheEntite = ecran.equipe[0]
	var second: FicheEntite = ecran.equipe[1]
	var ou_premier: Vector2i = ecran.plateau.origine_de(premier)
	var ou_second: Vector2i = ecran.plateau.origine_de(second)

	# ⚠️⚠️ LE DÉFAUT, MOT POUR MOT : la zone n'a plus une seule case libre — et elle doit POURTANT rester là, parce que
	# c'est la seule chose que le joueur puisse cliquer pour bouger quelqu'un.
	_verifier(
		ecran.positions_atteignables.has(ou_second),
		"La case de l'autre héros est dans la zone (elle reste cliquable)"
	)
	_verifier(
		ecran.positions_atteignables.size() >= ecran.equipe.size(),
		"La zone propose au moins une case par héros (%d cases pour %d héros)" % [
			ecran.positions_atteignables.size(), ecran.equipe.size()
		]
	)

	_clic(ecran, ou_second)

	# ⭐⭐⭐ LE CLIC SUR UN FRÈRE LE PREND, ET NE BOUGE PERSONNE (voir l'en-tête : le geste d'échange a été retiré).
	_egal(ecran.plateau.origine_de(premier), ou_premier, "Le héros qu'on venait de placer n'a pas bougé")
	_egal(ecran.plateau.origine_de(second), ou_second, "…et celui qu'on a cliqué non plus")
	_egal(ecran.unite_active, second, "C'est celui qu'on a cliqué qui a la main, maintenant")
	_verifier(ecran.placement_en_cours, "Le placement continue : on peut encore déplacer")
	# ⚠️ ET PERSONNE N'EST DUPLIQUÉ NI PERDU : deux poses, deux corps — chacun sur SA case, exactement une fois.
	_egal(ecran.plateau.unite_sur(ou_second), second, "Sa case porte toujours le second, et lui seul")
	_egal(ecran.plateau.unite_sur(ou_premier), premier, "…et celle du premier porte toujours le premier")
	for heros in ecran.equipe:
		_verifier(ecran.plateau.est_posee(heros), "%s est toujours posé" % heros.nom)

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Cliquer un autre héros ne déplace personne")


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


## ==============================================================================
## 7. LA ZONE PEINTE COMMANDE LES CASES BLEUES, LES PLACES COMMANDENT LE DÉPART
## ==============================================================================

## ⭐⭐⭐ LES DEUX DÉFAUTS DE L'AUTEUR, TENUS ENSEMBLE (21 déc. 2026) : « aucune zone de déploiement qui apparaît » puis
## « les trois unités ne sont pas sur leurs places attitrées par défaut ». La zone et les places sont DEUX choses, et ce
## test refuse qu'on les confonde encore.
func test_la_zone_peinte_commande_les_cases_bleues() -> void:
	_debut("Le bleu, c'est la zone peinte ; le départ, ce sont les places")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Le bleu, c'est la zone peinte ; le départ, ce sont les places")
		return

	var mission := _une_mission_avec_zone()
	var ecran: Variant = _une_partie(true, mission)

	# ⭐⭐⭐ 1. LA TROUPE PART DE SES PLACES. C'est le second défaut, mot pour mot : elle arrivait n'importe où dans la
	# zone, au lieu des points que l'auteur a posés sur sa carte.
	for heros in ecran.equipe:
		var ou: Vector2i = ecran.plateau.origine_de(heros)
		_verifier(
			mission.cases_de_la_troupe.has(ou),
			"%s part sur une place de la mission (%s)" % [heros.nom, str(ou)]
		)

	# ⭐⭐⭐ 2. ET LE BLEU, C'EST LA ZONE : toute la zone, et rien qu'elle.
	var zone: Dictionary = ecran.positions_atteignables
	_verifier(not zone.is_empty(), "Une zone bleue est proposée")
	_egal(zone.size(), mission.zone_de_la_troupe.size(), "…et c'est la zone peinte, entière")
	for case_visee: Vector2i in zone:
		_verifier(
			mission.zone_de_la_troupe.has(case_visee),
			"La case %s est dans la zone peinte" % str(case_visee)
		)

	# ⭐⭐⭐ 3. ET ON PEUT VRAIMENT Y ALLER : un clic dans la zone déplace le héros. C'est ce que l'auteur cherchait —
	# une zone visible, et des unités qu'on bouge dedans, sans perdre le départ qu'il a dessiné.
	var heros: FicheEntite = ecran.equipe[0]
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var visee := Vector2i(-1, -1)
	for case_visee: Vector2i in zone:
		if case_visee != depart and ecran.plateau.unite_sur(case_visee) == null:
			visee = case_visee
			break
	_verifier(visee != Vector2i(-1, -1), "Une case libre de la zone attend le héros")
	if visee != Vector2i(-1, -1):
		_clic(ecran, visee)
		_egal(ecran.plateau.origine_de(heros), visee, "Le héros s'est posé dans la zone")

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Le bleu, c'est la zone peinte ; le départ, ce sont les places")


## ==============================================================================
## 8. LE SURPLUS SE POSE DANS LA ZONE DU JOUEUR, JAMAIS CHEZ L'ADVERSAIRE
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT DE L'AUTEUR (21 déc. 2026) : « j'ai rajouté +1 unité dans chaque camp grâce au débug. […] le 4ème
## membre de l'équipe apparaît lui aussi dans la zone ennemi (les 3 unités de base elles sont correctement placées dans
## leurs points de départ) ».
##
## ⚠️⚠️ LA CAUSE ÉTAIT LE REPLI, PAS LES PLACES : `placer_un_camp` enchaîne les places peintes, PUIS la zone du camp,
## PUIS la bande du mode — mais l'appel de la troupe ne lui passait pas sa zone. Le surplus tombait donc dans la bande
## de la troupe (colonnes 0 à 7), qui recouvre la zone d'en face. C'est ce que ce test interdit.
func test_une_unite_de_plus_se_pose_dans_la_zone_du_joueur() -> void:
	_debut("Une unité de plus que les places se pose dans la zone du joueur")

	if not _poser_le_mode(GameConstants.ModeDeCombat.STRATEGIQUE):
		echecs.append("Aucune configuration active : impossible de poser le mode stratégique")
		_fin("Une unité de plus que les places se pose dans la zone du joueur")
		return

	var mission := _une_mission_avec_zone()
	var ecran: Variant = _une_partie(true, mission, 3)

	_egal(ecran.equipe.size(), 3, "Trois héros pour deux places peintes : il y a bien un surplus")
	for heros in ecran.equipe:
		var ou: Vector2i = ecran.plateau.origine_de(heros)
		_verifier(
			mission.cases_de_la_troupe.has(ou) or mission.zone_de_la_troupe.has(ou),
			"%s est sur une place, ou dans la zone du joueur (%s)" % [heros.nom, str(ou)]
		)
		# ⚠️ LA VÉRIFICATION QUI COMPTE, ET C'EST ELLE QUE L'AUTEUR A VUE ÉCHOUER : personne du bon camp ne se tient
		# dans la zone d'en face. Sans elle, « il est quelque part sur le plateau » passerait pour bon.
		_verifier(
			not mission.cases_des_ennemis.has(ou),
			"%s n'est pas dans la zone d'en face" % heros.nom
		)

	# ⭐ ET LE SURPLUS EST DANS LA ZONE, PAS SEULEMENT « QUELQUE PART » : les places sont comptées sur la mission, le
	# reste doit être dans sa zone — c'est ce que le joueur a le droit de voir, et le contraire d'une bande de repli.
	var sur_une_place := 0
	var dans_la_zone := 0
	for heros in ecran.equipe:
		var ou: Vector2i = ecran.plateau.origine_de(heros)
		if mission.cases_de_la_troupe.has(ou):
			sur_une_place += 1
		elif mission.zone_de_la_troupe.has(ou):
			dans_la_zone += 1
	_egal(sur_une_place, mission.cases_de_la_troupe.size(), "Les places peintes sont toutes prises")
	_egal(
		dans_la_zone, ecran.equipe.size() - sur_une_place,
		"Le surplus s'est posé dans la zone du joueur"
	)

	_lacher(ecran)
	_rendre_le_mode()
	_fin("Une unité de plus que les places se pose dans la zone du joueur")
