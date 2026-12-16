extends Node

## ⭐⭐⭐ DEUX RETOURS DE L'AUTEUR SUR L'ÉCRAN CLASSIQUE (20 déc. 2026), ses mots :
##   « Impossible de cibler un mort avec un sort le permettant (rever) » ;
##   « lors d'une attaque multiple (thunder halbert par exemple), il faut cliquer pour chaque cible —
##    c'est possible de faire comme les capacités là dessus ? »
##
## Les deux défauts étaient le même genre d'oubli : une règle qui existait ailleurs et que cet écran ne lisait pas.
## ① Le clic sur un portrait refusait TOUT mort (`if not cible.est_vivant(): return`), quel que soit le pouvoir —
##    donc « Rever », qui relève les morts, ne pouvait pas viser celui qu'il devait relever. Le plateau, lui,
##    applique depuis toujours LancementsDeCamp.peut_viser_un_mort.
## ② Une attaque qui prend le groupe lançait la capacité UNE FOIS PAR CIBLE, chacune suivie de son attente de
##    validation — cinq cibles, cinq lignes, cinq clics — alors qu'une CAPACITÉ de groupe la prend d'un seul appel
##    et n'écrit qu'une ligne (« sur le groupe »).
##
## ⚠️⚠️ L'ESSAI MONTE LA VRAIE SCÈNE (`GameConstants.BATTLE_SCREEN`), et c'est nécessaire : ce qu'on mesure est ce
## que l'ÉCRAN écrit au joueur et ce que ses portraits acceptent — deux choses qui n'existent pas sur un nœud nu.
## Il CLIQUE à la place du joueur (l'écran attend `validation_log_recue` à chaque ligne), et il compte les
## paragraphes RÉELLEMENT écrits dans le journal (`rich_log.get_paragraph_count()`), jamais une estimation.
##
## ⚠️ Rien n'est sauvé : les trois chemins d'écriture du projet sont redirigés avant tout le reste (convention du
## projet, voir les autres suites), et les objets de l'essai sont montés par l'essai — aucune donnée de l'auteur
## n'est lue, recopiée ni modifiée.

const DOSSIER_DE_TEST: String = "user://test_ciblage_classique/"
const ECRAN: String = GameConstants.BATTLE_SCREEN
const VERT_DE_CIBLE: Color = Color(1.0, 1.3, 1.0)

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
## alors `initialiser_combat`, donc les portraits et les groupes existent quand l'essai les manipule.
func _une_partie(quantite: int = 1) -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_un_heros("Alpha"), _un_heros("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_ciblage_du_test"
	# ⚠️ AUCUN TERRAIN DÉCLARÉ : la règle retombe sur l'arène du jeu, comme dans les autres suites.
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	var rencontre: Array[Dictionary] = [
		{ "fiche": _un_monstre("Griffu"), "quantite": quantite, "distance": GameConstants.Distance.CLOSE },
	]
	GameState.rencontre_en_cours = rencontre

	var ecran: Variant = (load(ECRAN) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


func _tous_les_monstres_vivants(ecran: Variant) -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for groupe in ecran.groupes_ennemis:
		liste.append_array(groupe.get_vivants())
	return liste


## ⭐ ON JOUE LA VOLÉE COMME LE JOUEUR : l'écran attend une validation du joueur à chaque ligne du journal
## (`validation_log_recue`). Sans elle, l'essai attendrait un clic qui ne viendrait jamais.
func _jouer_la_salve_en_cliquant(ecran: Variant, attaquant: FicheEntite,
		attaques: Array[FicheCapacite], cibles: Array[FicheEntite]) -> void:
	var fini := [false]
	var cliquer := func() -> void:
		while not fini[0]:
			await get_tree().process_frame
			ecran.validation_log_recue.emit()
	cliquer.call()
	await ecran.executer_et_annoncer_salve(
		attaquant,
		func(_cap_du_coup: FicheCapacite = null) -> Array[FicheEntite]: return cibles,
		attaques
	)
	fini[0] = true
	await get_tree().process_frame


## ==============================================================================
## 1. UN MORT SE CIBLE QUAND LE POUVOIR LE DIT
## ==============================================================================

func test_un_mort_se_cible_quand_le_pouvoir_le_dit() -> void:
	var nom := "Un personnage tombé se cible quand le pouvoir le relève, et jamais autrement"
	_debut(nom)

	var ecran: Variant = _une_partie()
	await get_tree().process_frame
	if ecran.equipe_joueurs.size() < 2:
		_fin(nom)
		return

	# ⚠️ L'ESSAI POSE L'ÉTAT DU TOMBÉ, il ne le joue pas : ce qu'on éprouve est le CIBLAGE, pas la mort.
	var tombe: FicheEntite = ecran.equipe_joueurs[1]
	tombe.pv_actuels = 0
	ecran.etat_actuel = ecran.EtatCombat.PLANIFICATION
	ecran.planification_ouverte = true
	ecran.index_joueur_en_saisie = 0
	ecran.mode_ui_actuel = ecran.ModeUI.CIBLE_ALLIE

	# Les deux pouvoirs de l'essai : le même, avec et sans le drapeau qui autorise à viser un mort.
	var releveur := FicheCapacite.new()
	releveur.nom = "Pouvoir de l'essai qui relève"
	releveur.cible = GameConstants.Target.ALLY
	releveur.cible_les_morts = true
	var ordinaire := FicheCapacite.new()
	ordinaire.nom = "Pouvoir de l'essai ordinaire"
	ordinaire.cible = GameConstants.Target.ALLY

	ecran.ordres_joueurs.clear()
	ecran.capacite_en_cours_de_ciblage = releveur
	ecran._on_hero_portrait_pressed(1)
	_egal(ecran.ordres_joueurs.size(), 1, "Un pouvoir qui relève prend le tombé pour cible")
	if not ecran.ordres_joueurs.is_empty():
		var ordre: Dictionary = ecran.ordres_joueurs.values()[0]
		_egal((ordre.get("cibles", []) as Array)[0], tombe, "…et c'est bien LUI que l'ordre vise")

	# ⭐ LE REFUS RESTE, sinon on relèverait n'importe quoi : sans le drapeau, le même clic ne fait rien.
	ecran.ordres_joueurs.clear()
	ecran.index_joueur_en_saisie = 0
	ecran.capacite_en_cours_de_ciblage = ordinaire
	ecran._on_hero_portrait_pressed(1)
	_egal(ecran.ordres_joueurs.size(), 0, "Sans le drapeau, un tombé n'est jamais une cible")

	# ⭐⭐ ET LA SURBRILLANCE SUIT LA MÊME RÈGLE, lue au même endroit : montrer cliquable ce que le clic refuse
	# (ou l'inverse) serait le défaut suivant.
	ecran.capacite_en_cours_de_ciblage = releveur
	ecran._surligner_allies_ciblables()
	_egal(ecran.portraits_joueurs[1].modulate, VERT_DE_CIBLE, "Le portrait du tombé s'allume quand le pouvoir le vise")
	ecran._reinitialiser_surbrillance_cibles()
	ecran.capacite_en_cours_de_ciblage = ordinaire
	ecran._surligner_allies_ciblables()
	_verifier(
		ecran.portraits_joueurs[1].modulate != VERT_DE_CIBLE,
		"…et il reste éteint quand le pouvoir ne le vise pas"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 2. UNE ATTAQUE QUI PREND LE GROUPE S'ÉCRIT D'UN BLOC
## ==============================================================================

func test_une_attaque_de_groupe_s_ecrit_en_une_seule_ligne() -> void:
	var nom := "Une attaque qui prend le groupe s'annonce en UNE ligne, comme une capacité"
	_debut(nom)

	var ecran: Variant = _une_partie(3)
	await get_tree().process_frame

	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	var cibles: Array[FicheEntite] = _tous_les_monstres_vivants(ecran)
	_egal(cibles.size(), 3, "La rencontre de l'essai aligne bien trois ennemis")

	# ⚠️ LE POUVOIR EST MONTÉ PAR L'ESSAI : rien du catalogue n'est lu, et sa cible est LE GROUPE — c'est elle
	# que la salve doit lire (le cas de « Thunder halbert », dont l'auteur disait qu'il ne prenait qu'un ennemi).
	# ⭐ IL EST GRATUIT, ET C'EST INDISPENSABLE : le coût par défaut d'une capacité est un EMPLACEMENT DE SORT,
	# que ce héros de test n'a pas — la salve retomberait alors sur le coup d'arme, et l'essai mesurerait
	# l'autre branche (c'est exactement ce qu'il a fait, et son journal le disait).
	var cap := FicheCapacite.new()
	cap.nom = "Souffle de l'essai"
	cap.cible = GameConstants.Target.ENEMY_GROUP
	cap.cost = GameConstants.AbilityCost.NONE
	_verifier(attaquant.peut_lancer(cap), "Le héros de l'essai peut bien lancer ce pouvoir gratuit")

	# ⭐⭐⭐ CE QU'ON COMPTE EST CE QUE L'ÉCRAN A ÉCRIT DE CE POUVOIR : c'était une ligne ET une attente de clic PAR
	# CIBLE (trois cibles, trois lignes, trois clics) ; c'est maintenant UNE ligne pour toute la volée, dans la
	# forme même d'une capacité de groupe (« … attaque avec … sur le groupe ! »). ⚠️ L'écran écrit aussi son entrée
	# de round pendant l'essai (« Round 1 », « Choisir l'action de Alpha ») : on ne compte donc QUE les lignes qui
	# nomment le pouvoir du test, jamais le total du journal.
	await _jouer_la_salve_en_cliquant(ecran, attaquant, [cap] as Array[FicheCapacite], cibles)
	var lignes_du_pouvoir: PackedStringArray = PackedStringArray()
	for ligne in ecran.rich_log.get_parsed_text().split("\n"):
		if ligne.contains(cap.nom):
			lignes_du_pouvoir.append(ligne.strip_edges())

	_egal(
		lignes_du_pouvoir.size(), 1,
		"Une volée sur trois ennemis n'écrit qu'UNE ligne, donc ne demande qu'un clic. LE JOURNAL DIT : [ " +
		", ".join(Array(lignes_du_pouvoir)) + " ]"
	)
	_verifier(
		lignes_du_pouvoir.size() == 1 and lignes_du_pouvoir[0].contains("sur le groupe"),
		"…et cette ligne dit elle-même qu'elle a pris le groupe : " + str(Array(lignes_du_pouvoir))
	)
	_verifier(
		not ecran.rich_log.get_parsed_text().is_empty(),
		"…et cette ligne dit quelque chose"
	)

	ecran.queue_free()
	_fin(nom)
