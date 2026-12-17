extends Node

## ⭐⭐⭐ LA TROUPE TIENT À GAUCHE DU JOURNAL (17 déc. 2026).
##
## Demande de l'auteur : « redécale le groupe un peu vers la gauche pour que le dernier portrait ne passe pas sous
## le journal/menu (mieux centré dans l'écran de combat) ». Sur sa capture, la sixième vignette (« Rune #6 »)
## disparaissait sous le panneau des actions.
##
## ⚠️⚠️ LA RÈGLE EST LA MÊME QUE POUR LES MONSTRES, et c'est ce que l'essai surveille : le panneau et son journal
## occupent une bande RÉSERVÉE (`_rect_reserve`), la grille des monstres s'arrête devant elle depuis toujours, et la
## troupe doit, elle aussi, tenir à gauche. Les deux réglages ne doivent jamais se séparer — c'est pourquoi l'essai
## mesure l'écart réel entre les deux rectangles, et non un chiffre écrit ici.
##
## ⚠️ IL MONTE LA VRAIE SCÈNE, comme les autres suites de l'écran classique : le placement dépend de la mise en page
## (les ancres du panneau, la taille de l'écran), et rien de tout ça n'existe avant la première image. C'est aussi
## pour ça que l'essai ATTEND une image entre le montage et la mesure.
##
## ⚠️ Rien n'est sauvé : les trois chemins d'écriture du projet sont redirigés avant tout le reste, et la partie
## montée ne vit que dans GameState, le temps de l'essai.

const DOSSIER_DE_TEST: String = "user://test_troupe_du_combat/"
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


## L'écran classique, monté comme le jeu le monte : une équipe, un étage, une rencontre.
func _une_partie(nombre_de_heros: int) -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "La troupe de l'essai"
	var membres: Array[FicheEntite] = []
	for i in range(nombre_de_heros):
		membres.append(_un_heros("Heros%d" % (i + 1)))
	equipe.membres = membres
	GameState.definir_equipe_active(equipe)

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_troupe_du_test"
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


## Le panneau du journal et la troupe, tels que l'écran les a posés.
func _les_deux_cadres(ecran: Variant) -> Dictionary:
	return {
		"journal": ecran.get_node_or_null("InterfaceActions") as Control,
		"troupe": ecran.get_node_or_null("ZoneEquipe") as Control,
	}


## ==============================================================================
## LA TROUPE DANS L'ÉCRAN DE COMBAT
## ==============================================================================

func test_la_troupe_ne_passe_pas_sous_le_panneau() -> void:
	_debut("La troupe tient à gauche du journal")
	var ecran: Variant = _une_partie(6)
	# ⚠️ LA MISE EN PAGE DOIT AVOIR EU LIEU : c'est elle qui donne au panneau sa position (voir l'en-tête).
	await get_tree().process_frame
	await get_tree().process_frame

	var cadres := _les_deux_cadres(ecran)
	var journal := cadres["journal"] as Control
	var troupe := cadres["troupe"] as Control
	_verifier(journal != null and troupe != null, "L'écran a son journal et sa troupe")
	if journal != null and troupe != null:
		var gauche := troupe.global_position.x
		var droite := gauche + troupe.size.x
		var bord := journal.global_position.x
		# ⭐ LE DÉFAUT DE LA CAPTURE : la dernière vignette passait SOUS le panneau.
		_verifier(
			droite <= bord + 0.5,
			"⭐⭐ Le dernier portrait ne passe pas sous le journal (bord de la troupe %.1f px, journal %.1f px)" % [
				droite, bord
			]
		)
		# ⭐⭐ ET ELLE RESTE VISIBLE : sa place ne doit pas être poussée hors de l'écran pour autant.
		_verifier(gauche >= -0.5, "…et la troupe ne sort pas de l'écran par la gauche (%.1f px)" % gauche)

	ecran.queue_free()
	_fin("La troupe tient à gauche du journal")


func test_la_troupe_se_centre_dans_la_place_restante() -> void:
	_debut("La troupe se centre dans la place que le journal laisse")
	var ecran: Variant = _une_partie(6)
	await get_tree().process_frame
	await get_tree().process_frame

	var cadres := _les_deux_cadres(ecran)
	var journal := cadres["journal"] as Control
	var troupe := cadres["troupe"] as Control
	if journal != null and troupe != null:
		var gauche := troupe.global_position.x
		var droite := gauche + troupe.size.x
		# ⭐⭐⭐ « MIEUX CENTRÉ DANS L'ÉCRAN DE COMBAT » : les deux blancs autour du groupe sont ÉGAUX. C'est le
		# journal qui borne la droite — pas le bord de l'écran, sinon la troupe repasserait dessous.
		_verifier(
			absf(gauche - (journal.global_position.x - droite)) <= 1.0,
			"⭐⭐⭐ Les deux blancs autour de la troupe sont égaux (%.1f px à gauche, %.1f px à droite)" % [
				gauche, journal.global_position.x - droite
			]
		)
		# ⚠️ ET ELLE N'EST PAS RÉTRÉCIE POUR AUTANT : on la déplace, ses six vignettes gardent leur taille.
		var largeur := troupe.offset_right - troupe.offset_left
		_verifier(
			is_equal_approx(largeur, troupe.size.x),
			"⚠️ La largeur de la troupe n'a pas bougé (%.1f px)" % largeur
		)

	ecran.queue_free()
	_fin("La troupe se centre dans la place que le journal laisse")


func test_la_troupe_se_replace_quand_le_journal_change() -> void:
	_debut("La troupe se replace quand le journal change de largeur")
	var ecran: Variant = _une_partie(6)
	await get_tree().process_frame
	await get_tree().process_frame

	var cadres := _les_deux_cadres(ecran)
	var journal := cadres["journal"] as Control
	var troupe := cadres["troupe"] as Control
	if journal != null and troupe != null:
		# ⭐ UN PANNEAU PLUS LARGE PREND PLUS DE PLACE (c'est le cas d'un écran plus étroit, ou d'un journal plus
		# gras) : la troupe doit suivre TOUTE SEULE, sans qu'on la replace à la main.
		journal.offset_left = journal.offset_left - 200.0
		await get_tree().process_frame
		await get_tree().process_frame

		var droite := troupe.global_position.x + troupe.size.x
		_verifier(
			droite <= journal.global_position.x + 0.5,
			"⭐⭐ Elle suit le journal élargi (bord de la troupe %.1f px, journal %.1f px)" % [
				droite, journal.global_position.x
			]
		)
		# ⚠️ ET ELLE NE DÉRIVE PAS : chaque replacement repart de la largeur de la scène, il ne s'accumule pas.
		_verifier(
			is_equal_approx(troupe.offset_right - troupe.offset_left, troupe.size.x),
			"⚠️ Elle garde sa largeur après le replacement (%.1f px)" % (troupe.offset_right - troupe.offset_left)
		)

	ecran.queue_free()
	_fin("La troupe se replace quand le journal change de largeur")
