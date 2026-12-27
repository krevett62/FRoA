extends Node

## ⭐⭐⭐ LES TROIS RETOURS DE L'AUTEUR SUR L'ÉCRAN CLASSIQUE (16 déc. 2026), ses mots :
##   « Impossible de cibler un mort avec un sort le permettant (rever) » ;
##   « lors d'une attaque multiple (thunder halbert par exemple), il faut cliquer pour chaque cible —
##    c'est possible de faire comme les capacités là dessus ? » ;
##   « Oui tu peux faire pareil sur les attaques d'arme de groupe ».
##
## Trois défauts du même genre : une règle qui existait ailleurs et que cet écran ne lisait pas.
## ① Le clic sur un portrait refusait TOUT mort (`if not cible.est_vivant(): return`), quel que soit le pouvoir —
##    donc « Rever », qui relève les morts, ne pouvait pas viser celui qu'il devait relever. Le plateau, lui,
##    applique depuis toujours LancementsDeCamp.peut_viser_un_mort.
## ② Une attaque qui prend le groupe (un POUVOIR, comme « Thunder halbert ») lançait la capacité UNE FOIS PAR CIBLE,
##    chacune suivie de son attente — cinq cibles, cinq clics — alors qu'une CAPACITÉ de groupe la prend d'un seul
##    appel et n'écrit qu'une ligne (« sur le groupe »).
## ③ La même chose pour les coups d'ARME de groupe (le boomerang d'Alys, `FicheItem.attaque_le_groupe`) : les coups
##    sont désormais tous portés d'abord, leurs lignes écrites ensemble, UN SEUL clic pour la volée — mais UNE LIGNE
##    PAR CIBLE, car un coup d'arme a son jet et ses dégâts.
##
## ⚠️⚠️ L'ESSAI MONTE LA VRAIE SCÈNE (`GameConstants.BATTLE_SCREEN`), et c'est nécessaire : ce qu'on mesure est ce
## que l'ÉCRAN écrit au joueur et ce que ses PORTRAITS acceptent — deux choses qui n'existent pas sur un nœud nu.
## Rien n'est sauvé : les trois chemins d'écriture du projet sont redirigés avant tout le reste (convention du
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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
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


## Combien de lignes du journal portent ce motif ? Sert à compter ce que l'écran a écrit, jamais à l'estimer.
func _compter_les_lignes(ecran: Variant, motif: String) -> int:
	var total := 0
	for ligne in ecran.rich_log.get_parsed_text().split("\n"):
		if ligne.contains(motif):
			total += 1
	return total


## Combien de coups d'ARME cet attaquant a-t-il écrits ? La marque d'un coup est son nom SUIVI de « attaque »,
## au DÉBUT de la ligne : les lignes de l'écran (« Choisir l'action de Alpha ») et celles des MONSTRES qui frappent
## (« Griffu B attaque Alpha ») contiennent le nom sans être ses coups — et en embuscade, elles sont là.
func _compter_les_coups(ecran: Variant, attaquant: FicheEntite) -> int:
	var marque := "%s attaque" % attaquant.nom
	var total := 0
	for ligne in ecran.rich_log.get_parsed_text().split("\n"):
		if ligne.strip_edges().begins_with(marque):
			total += 1
	return total


## La dernière ligne écrite par le journal — celle qui vient de réclamer une validation.
## ⚠️ On la lit dans le texte ANALYSÉ (`get_parsed_text`), en partant de la fin : le texte se termine par un saut de
## ligne, donc on saute les lignes vides.
func _derniere_ligne(ecran: Variant) -> String:
	var lignes: PackedStringArray = ecran.rich_log.get_parsed_text().split("\n")
	for i in range(lignes.size() - 1, -1, -1):
		var ligne: String = lignes[i].strip_edges()
		if not ligne.is_empty():
			return ligne
	return ""


## ⭐⭐⭐ JOUER UNE VOLÉE COMME LE JOUEUR, ET COMPTER LES FOIS OÙ ELLE A DEMANDÉ UN CLIC — la chose même que l'auteur
## réclamait de ne plus avoir à faire.
##
## L'écran allume `indicateur_attente` quand il réclame (voir `_log_et_attendre`), puis l'éteint quand on le lui
## donne : c'est le seul témoin honnête de l'attente.
## ⚠️⚠️ PAS `en_attente_validation` : ce drapeau RESTE vrai après le premier arrêt (l'écran ne le redescend jamais),
## donc un compteur bâti dessus compte des frames — c'est l'erreur qu'a faite la première version (39 « arrêts »
## pour une volée !). Et émettre à chaque frame laissait l'écran traverser tous ses arrêts entre deux mesures.
##
## ⚠️⚠️⚠️ ET SURTOUT : ON N'ATTRIBUE L'ARRÊT QU'À CE QUE LA VOLÉE VIENT D'ÉCRIRE (`motif`). L'écran réclame aussi
## pour ses propres lignes — son entrée de round, la reconnaissance des monstres, « Choisir l'action de … » — et
## elles tombent tantôt dans la fenêtre mesurée, tantôt pas : compter les arrêts « en gros » rendait l'essai
## instable (constaté : 3 arrêts pour une cible, 2 pour trois). Ce qui vient de réclamer, c'est la dernière ligne du
## journal : c'est donc elle qui dit si cet arrêt appartient à la volée.
func _jouer_la_salve_en_cliquant(ecran: Variant, attaquant: FicheEntite,
		attaques: Array[FicheCapacite], cibles: Array[FicheEntite], motif: String) -> int:
	var fini := [false]
	var attentes := [0]
	# ⚠️⚠️ L'ÉCRAN EST DANS UNE BOÎTE, LUI AUSSI (7 janv. 2027) : une lambda capture ses variables, et quand l'objet
	# capturé est LIBÉRÉ, chaque REPRISE de la coroutine lève « Lambda capture at index 0 was freed » — le nœud
	# rangé dans un tableau n'est pas une capture d'objet, et l'écran libéré y devient simplement non valide, ce que
	# la garde ci-dessous attendait déjà. ⚠️ Ce n'était PAS la source du cri qui faisait rougir cette face (c'était
	# le `SceneTreeTimer` de `Scenes/Battle/combat.gd`, qui rappelait une lambda sur une animation libérée — voir le
	# correctif là-bas) : la boîte reste ici par la même règle, pour la course qui existe bel et bien entre
	# `fini[0] = true` et la libération de l'écran, qui s'écoulent dans le MÊME tour.
	var boite: Array = [ecran]
	var cliquer := func() -> void:
		while not fini[0]:
			await get_tree().process_frame
			# ⚠️⚠️ L'ÉCRAN PEUT AVOIR ÉTÉ LIBÉRÉ ENTRE DEUX FRAMES (la mesure qui vient de finir l'a rendu) : on
			# ne lit alors plus rien de lui, sinon le témoin lève une erreur sur un objet « previously freed »
			# — et cette erreur fait rougir un essai dont toutes les vérifications sont passées.
			var suivi: Variant = boite[0]
			if not is_instance_valid(suivi):
				break
			var allume: bool = suivi.indicateur_attente != null and suivi.indicateur_attente.visible
			if allume:
				if _derniere_ligne(suivi).contains(motif):
					attentes[0] += 1
				suivi.validation_log_recue.emit()
	cliquer.call()
	# ⚠️ ON Laisse L'ÉCRAN SE POSER D'ABORD : ses toutes premières lignes (l'entrée de round) arrivent après le
	# montage, et la volée doit partir une fois son installation terminée.
	await get_tree().create_timer(0.5).timeout
	await ecran.executer_et_annoncer_salve(
		attaquant,
		func(_cap_du_coup: FicheCapacite = null) -> Array[FicheEntite]: return cibles,
		attaques
	)
	# ⚠️ UNE FRAME DE PLUS, le temps de compter le dernier arrêt, avant de refermer la boucle.
	await get_tree().process_frame
	fini[0] = true
	return attentes[0]


## ⭐⭐⭐ UNE MESURE = UNE PARTIE NEUVE, UNE SEULE VOLÉE.
## ⚠️⚠️ POURQUOI PAS DEUX VOLÉES DANS LA MÊME PARTIE : l'écran écrit ses propres lignes (« Round 1 », la
## reconnaissance des monstres), et celles-là ne se répètent pas — la deuxième volée n'en a plus. En repartant de
## zéro à chaque mesure, ces lignes sont identiques des deux côtés et s'annulent.
func _mesurer_une_volee(nb_cibles: int, cap: FicheCapacite, motif: String) -> int:
	var ecran: Variant = _une_partie(3)
	await get_tree().process_frame
	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	var toutes: Array[FicheEntite] = _tous_les_monstres_vivants(ecran)
	var cibles: Array[FicheEntite] = []
	cibles.assign(toutes.slice(0, nb_cibles))
	var attaques: Array[FicheCapacite] = []
	if cap != null:
		attaques.append(cap)
	var attentes: int = await _jouer_la_salve_en_cliquant(ecran, attaquant, attaques, cibles, motif)
	ecran.queue_free()
	return attentes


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

	# ⚠️ LE POUVOIR EST MONTÉ PAR L'ESSAI : rien du catalogue n'est lu, et sa cible est LE GROUPE — c'est elle que
	# la salve doit lire (le cas de « Thunder halbert », dont l'auteur disait qu'il ne prenait qu'un ennemi).
	# ⭐ IL EST GRATUIT, ET C'EST INDISPENSABLE : le coût par défaut d'une capacité est un EMPLACEMENT DE SORT, que
	# ce héros de test n'a pas — la salve retomberait alors sur le coup d'arme, et l'essai mesurerait l'autre
	# branche (c'est exactement ce qu'il a fait, et son journal le disait).
	var cap := FicheCapacite.new()
	cap.nom = "Souffle de l'essai"
	cap.cible = GameConstants.Target.ENEMY_GROUP
	cap.cost = GameConstants.AbilityCost.NONE

	var pour_une: int = await _mesurer_une_volee(1, cap, cap.nom)
	var pour_trois: int = await _mesurer_une_volee(3, cap, cap.nom)

	# ⭐⭐⭐ LE NOMBRE D'ARRÊTS SE LIT DANS LA CONSTANTE, il ne se recopie pas (convention du projet) : à
	# `CLIC_A_CHAQUE_ACTION` FAUX (17 déc. 2026), l'écran n'attend RIEN — il enchaîne après
	# `PAUSE_ENTRE_LES_ACTIONS` — et n'allume donc aucun indicateur. L'essai suit le réglage ; c'est l'auteur qui
	# le règle, et un essai qui exigerait un clic le ferait rougir pour rien.
	# ⚠️ CE QUI RESTE VRAI DANS LES DEUX MODES, ET C'EST L'INVARIANT QUI COMPTE : UNE cible et TROIS cibles
	# demandent AUTANT d'arrêts l'une que l'autre — c'est exactement ce que l'auteur demandait.
	var attendu := 1 if GameConstants.CLIC_A_CHAQUE_ACTION else 0
	_egal(pour_une, attendu, "Une volée sur UNE cible demande %d arrêt(s), comme le réglage du clic le dit" % attendu)
	_egal(
		pour_trois, pour_une,
		"Deux cibles de plus ne demandent AUCUN arrêt de plus (une cible : %d, trois : %d)" % [
			pour_une, pour_trois
		]
	)

	# ⭐⭐⭐ ET LA LIGNE ELLE-MÊME : une volée sur trois ennemis écrit UNE ligne, celle d'une capacité de groupe.
	var ecran: Variant = _une_partie(3)
	await get_tree().process_frame
	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	_verifier(attaquant.peut_lancer(cap), "Le héros de l'essai peut bien lancer ce pouvoir gratuit")
	await _jouer_la_salve_en_cliquant(
		ecran, attaquant, [cap] as Array[FicheCapacite], _tous_les_monstres_vivants(ecran), cap.nom
	)
	_egal(
		_compter_les_lignes(ecran, cap.nom), 1,
		"…et elle n'écrit qu'UNE ligne. LE JOURNAL DIT : [ " +
		ecran.rich_log.get_parsed_text().replace("\n", " ] [ ").strip_edges() + " ]"
	)
	_egal(
		_compter_les_lignes(ecran, "sur le groupe"), 1,
		"…et cette ligne dit elle-même qu'elle a pris le groupe"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 3. UNE VOLÉE D'ARME DE GROUPE AUSSI
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR (16 déc. 2026, ses mots) : « Oui tu peux faire pareil sur les attaques d'arme de
## groupe » — le boomerang d'Alys, les slashers, tout ce qui porte `FicheItem.attaque_le_groupe`.
##
## ⚠️ C'est L'AUTRE BRANCHE de la salve : celle du coup d'arme (`executer_attaque_arme`), qui n'était pas concernée
## par la correction du pouvoir. Elle écrivait une ligne ET attendait un clic PAR CIBLE, elle aussi.
## ⚠️ ET LE DÉTAIL DOIT RESTER : un coup d'arme a SON jet et SES dégâts, donc sa ligne à lui. C'est le CLIC que
## l'on regroupe, jamais le détail — d'où les deux vérifications de cette face : UN arrêt, mais TROIS lignes.
func test_une_volee_d_arme_de_groupe_ne_demande_qu_un_clic() -> void:
	var nom := "Une volée d'arme de groupe ne demande qu'UN clic, et garde le détail de chaque cible"
	_debut(nom)

	# ⚠️ AUCUNE CAPACITÉ n'est passée à la salve : c'est donc bien le COUP D'ARME qui part, la branche du bas.
	# ⭐ LA MARQUE D'UN ARRÊT D'ARME EST « <nom> attaque », et pas le seul nom : l'écran écrit aussi « Choisir
	# l'action de Alpha » et « Alpha ne reconnaît pas ??? », qu'on ne veut surtout pas compter comme des coups.
	var marque := "Alpha attaque"
	var pour_une: int = await _mesurer_une_volee(1, null, marque)
	var pour_trois: int = await _mesurer_une_volee(3, null, marque)

	var attendu := 1 if GameConstants.CLIC_A_CHAQUE_ACTION else 0
	_egal(pour_une, attendu, "Une volée d'arme sur UNE cible demande %d arrêt(s), comme le réglage le dit" % attendu)
	_egal(
		pour_trois, pour_une,
		"Deux cibles de plus ne demandent AUCUN arrêt de plus (une cible : %d, trois : %d)" % [
			pour_une, pour_trois
		]
	)

	# ⭐⭐ ET LES TROIS COUPS RESTENT ÉCRITS, un par cible : c'est le clic qu'on regroupe, pas le détail.
	var ecran: Variant = _une_partie(3)
	await get_tree().process_frame
	var attaquant: FicheEntite = ecran.equipe_joueurs[0]
	await _jouer_la_salve_en_cliquant(
		ecran, attaquant, [] as Array[FicheCapacite], _tous_les_monstres_vivants(ecran), marque
	)
	_egal(
		_compter_les_coups(ecran, attaquant), 3,
		"…et les trois coups sont bien écrits, un par cible. LE JOURNAL DIT : [ " +
		ecran.rich_log.get_parsed_text().replace("\n", " ] [ ").strip_edges() + " ]"
	)

	ecran.queue_free()
	_fin(nom)
