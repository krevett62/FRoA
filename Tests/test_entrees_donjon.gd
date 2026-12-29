extends Node

## ⭐⭐⭐ LES ENTRÉES DE DONJON DÉJÀ TROUVÉES (« les points E débloqués »).
##
## Demande de l'auteur : « il va falloir ajouter un paramètre dans la sauvegarde (non lié à l'équipe, mais à
## la partie) -> les points E "débloqués" dans un donjon (il faut ID du donjon et coordonnées du point) par
## défaut le premier se débloque immédiatement (vu qu'on entre par cet étage) et une fois qu'on en a
## débloqué plusieurs dans le donjon A le bouton "entrer dans A" propose les différentes entrées déjà
## visitées (ex 1,1: Niveau 1 - 12,18: Niveau 1 - 17,2: Niveau 4) ».
##
## Ce que ce fichier mesure, dans l'ordre : la RÈGLE (EntreesDonjon, éprouvée sur des données montées à la
## main), le VRAI geste (descendre dans un donjon débloque son entrée), sa VIE dans la sauvegarde, et la
## PORTE (le bouton « Entrer » qui propose les entrées connues et redescend par celle qu'on choisit).
##
## ⚠️ GameState bien ISOLÉ : le donjon et la carte sauvegardent en s'ouvrant, un test ne doit pas écraser
## une partie. Les sauvegardes de test vont dans user://sauvegardes_test (la convention du projet).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## ==============================================================================
## LA MISE EN PLACE
## ==============================================================================

func _isoler() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test entrées de donjon"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Éclaireurs")
	var fiche: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


## L'étage des cryptes : un VRAI étage du projet, lu seulement — on n'y écrit jamais.
func _un_etage() -> DonjonEtage:
	return load("res://Resources/Levels/cryptes_cendregarde_N1.tres") as DonjonEtage


## Un donjon monté à la main pour éprouver la règle seule (aucune fiche du projet n'est touchée).
func _un_donjon_d_essai(id: String, etage: DonjonEtage) -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = "Donjon d'essai"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [etage]
	site.levels = niveaux
	return site


func _lacher(ecran: Node) -> void:
	remove_child(ecran)
	ecran.free()


## La première case de la famille demandée dans l'étage (une VRAIE case de sa grille, jamais devinée).
func _premiere_case_de_code(etage: DonjonEtage, code: String) -> Vector2i:
	for y in range(etage.get_hauteur()):
		for x in range(etage.get_largeur()):
			var coord := Vector2i(x, y)
			if CodesDonjon.est_de_famille(etage.get_code_case(coord), code):
				return coord
	return Vector2i(-1, -1)


## ==============================================================================
## 1. LA RÈGLE
## ==============================================================================

## ⭐⭐ « Il faut ID du donjon et coordonnées du point. » Et l'exemple de l'auteur montre le piège : deux de
## ses trois entrées sont sur le MÊME étage (1,1 et 12,18 sur Niveau 1). Ce sont donc bien les COORDONNÉES
## qui distinguent deux entrées, et non l'étage.
func test_la_regle_des_entrees() -> void:
	_debut("La règle : on débloque en foulant, et deux entrées du même étage restent deux entrées")
	_isoler()

	var etage := _un_etage()
	var site := _un_donjon_d_essai("donjon_d_essai", etage)
	var entrees: Dictionary = {}

	_verifier(EntreesDonjon.debloquer(entrees, site, etage, Vector2i(1, 1)), "La première entrée se note")
	_verifier(
		EntreesDonjon.debloquer(entrees, site, etage, Vector2i(12, 18)),
		"Une seconde, ailleurs sur le même étage"
	)
	_verifier(EntreesDonjon.debloquer(entrees, site, etage, Vector2i(17, 2)), "…et une troisième")
	_verifier(
		not EntreesDonjon.debloquer(entrees, site, etage, Vector2i(1, 1)),
		"Repasser sur la première ne la compte pas deux fois"
	)
	_egal(EntreesDonjon.du_donjon(entrees, site).size(), 3, "Le donjon en connaît trois")
	_egal(entrees.size(), 1, "…et tout est rangé sous l'identifiant du donjon")

	# ⭐ L'ORDRE DES TROUVAILLES est gardé : c'est le journal du joueur, pas un tri automatique.
	var libelles: Array[String] = []
	for entree in EntreesDonjon.du_donjon(entrees, site):
		libelles.append(EntreesDonjon.get_libelle(site, entree))
	_egal(libelles.size(), 3, "Trois libellés, un par entrée")
	if libelles.size() == 3:
		_egal(libelles[0], "1, 1 : %s" % etage.nom_affiche, "La première trouvée reste la première proposée")
		_egal(
			libelles[1],
			"12, 18 : %s" % etage.nom_affiche,
			"…et deux entrées du même étage se distinguent par leurs coordonnées"
		)
		_egal(libelles[2], "17, 2 : %s" % etage.nom_affiche, "…jusqu'à la dernière")

	# Deux donjons ne se mélangent pas, et sans donjon il n'y a rien à proposer.
	var autre := _un_donjon_d_essai("autre_donjon", etage)
	_egal(EntreesDonjon.du_donjon(entrees, autre).size(), 0, "Un autre donjon n'hérite de rien")
	_egal(EntreesDonjon.du_donjon(entrees, null).size(), 0, "Et sans donjon, il n'y a rien à proposer")

	# ⚠️ Un étage sans chemin de ressource ne se retrouverait plus après une sauvegarde : on refuse de le
	# noter, plutôt que d'écrire une entrée qui ne mènerait nulle part.
	var orphelin := DonjonEtage.new()
	_verifier(
		not EntreesDonjon.debloquer(entrees, site, orphelin, Vector2i(1, 1)),
		"Un étage qui n'est pas une ressource enregistrée ne se note pas"
	)

	# ⚠️ ET UNE CASE QUI N'EXISTE PLUS DANS LA GRILLE — l'auteur retaille ses niveaux à la main, et une
	# grille rétrécie laisse des entrées dans le vide. On les reconnaît pour ce qu'elles sont : l'écran
	# retombera sur la case d'arrivée au lieu de poser l'équipe hors de la carte (voir case_valable).
	_verifier(EntreesDonjon.case_valable(etage, Vector2i(1, 1)), "Une case de la grille est valable")
	_verifier(
		not EntreesDonjon.case_valable(etage, Vector2i(etage.get_largeur(), etage.get_hauteur())),
		"Une case juste au-delà du bord ne l'est pas (l'étage fait %d × %d)" % [
			etage.get_largeur(), etage.get_hauteur()
		]
	)
	_verifier(not EntreesDonjon.case_valable(etage, Vector2i(-1, 0)), "…ni une case négative")
	_verifier(not EntreesDonjon.case_valable(null, Vector2i(1, 1)), "…ni une case sans étage")

	_fin("La règle : on débloque en foulant, et deux entrées du même étage restent deux entrées")


## ==============================================================================
## 2. LE GESTE : DESCENDRE DANS UN DONJON
## ==============================================================================

## ⭐⭐⭐ « Par défaut le premier se débloque immédiatement (vu qu'on entre par cet étage). » C'est mesuré
## ici sur le vrai donjon du projet : on entre dans les cryptes avec une équipe, et l'entrée est connue
## sans qu'on ait rien foulé d'autre — parce qu'on arrive dessus.
func test_entrer_dans_un_donjon_debloque_son_entree() -> void:
	_debut("Descendre dans les cryptes en débloque l'entrée, sans rien faire de plus")
	_isoler()

	var equipe := _une_equipe()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_egal(GameState.get_entrees_du_donjon(donjon).size(), 0, "Avant d'y mettre les pieds, on ne connaît rien")

	GameState.teleporter_equipe(equipe, donjon)
	var scene: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(scene)

	var etage: DonjonEtage = scene.get("etage_actuel")
	_verifier(etage != null, "Le donjon a chargé son étage")
	var entrees := GameState.get_entrees_du_donjon(donjon)
	_egal(entrees.size(), 1, "En descendant, la première entrée se débloque toute seule")
	if entrees.size() == 1 and etage != null:
		_egal(entrees[0].get("etage"), etage.resource_path, "…c'est l'étage où l'on est arrivé")
		_egal(
			entrees[0].get("case"),
			etage.position_arrivee_defaut,
			"…sur la case d'arrivée, qui est justement la case entrée"
		)
		_egal(
			scene.call("est_a_l_entree"),
			true,
			"…et le donjon la reconnaît comme telle (le code de la case, voir Dungeon.est_a_l_entree)"
		)
		# ⭐ L'ÉTAGE EST GARDÉ PAR LE CHEMIN DE SA RESSOURCE, et son nom se relit dedans : c'est ce qui permet
		# à l'auteur de réordonner ses niveaux ou de les renommer sans casser une sauvegarde.
		_verifier(
			EntreesDonjon.get_etage(donjon, str(entrees[0].get("etage"))) != null,
			"L'étage se retrouve depuis ce qui est écrit dans la sauvegarde"
		)
		_verifier(
			EntreesDonjon.get_libelle(donjon, entrees[0]).contains("Niveau 1"),
			"…et son nom se lit dans la ressource : « %s »" % EntreesDonjon.get_libelle(donjon, entrees[0])
		)

	# ⭐⭐ ET L'ON NE COMPTE PAS DEUX FOIS LA MÊME MARCHE : repasser sur la case d'entrée ne change rien.
	var avant := GameState.get_entrees_du_donjon(donjon).size()
	scene.call("_noter_l_entree")
	_egal(GameState.get_entrees_du_donjon(donjon).size(), avant, "Repasser sur la case entrée ne double rien")

	_lacher(scene)
	_fin("Descendre dans les cryptes en débloque l'entrée, sans rien faire de plus")


## ==============================================================================
## 3. LA PARTIE S'EN SOUVIENT
## ==============================================================================

## ⭐⭐ « Un paramètre dans la sauvegarde (non lié à l'équipe, mais à la partie) » : les entrées suivent la
## PARTIE. On le mesure en sauvant, en réinitialisant tout, puis en rechargeant — c'est le seul moyen de
## voir la différence entre « en mémoire » et « dans la sauvegarde ».
func test_la_partie_s_en_souvient() -> void:
	_debut("Les entrées sont une donnée de partie : elles traversent la sauvegarde")
	_isoler()

	_une_equipe()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var etage := _un_etage()
	GameState.site_actuel = donjon
	_verifier(GameState.debloquer_entree(etage, Vector2i(1, 1)), "On débloque une entrée")
	_verifier(GameState.debloquer_entree(etage, Vector2i(4, 7)), "…et une seconde")
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")

	GameState.reinitialiser_partie()
	_egal(GameState.get_entrees_du_donjon(donjon).size(), 0, "Après réinitialisation, plus rien en mémoire")
	_verifier(GameState.charger_partie(8), "La partie se recharge")
	var revenues := GameState.get_entrees_du_donjon(donjon)
	_egal(revenues.size(), 2, "…et les deux entrées sont revenues")
	if revenues.size() == 2:
		_egal(revenues[0].get("case"), Vector2i(1, 1), "…dans l'ordre où on les a trouvées")
		_egal(revenues[1].get("case"), Vector2i(4, 7), "…jusqu'à la dernière")
		_egal(revenues[0].get("etage"), etage.resource_path, "…avec leur étage intact")

	_fin("Les entrées sont une donnée de partie : elles traversent la sauvegarde")


## ==============================================================================
## 4. LA PORTE : LE BOUTON « ENTRER »
## ==============================================================================

## ⭐⭐⭐ « Une fois qu'on en a débloqué plusieurs dans le donjon A le bouton "entrer dans A" propose les
## différentes entrées déjà visitées. » La question est posée à partir de DEUX entrées, et jamais avant : à
## une seule, la réponse serait unique, donc on entre comme avant (c'est le cas du début de partie).
func test_le_bouton_propose_les_entrees() -> void:
	_debut("Le bouton « Entrer » propose les entrées connues, et redescend par celle qu'on choisit")
	_isoler()

	var equipe := _une_equipe()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var etage := _un_etage()

	# On se met dans la situation exacte de l'auteur : l'équipe est sortie du donjon et se tient DEVANT lui,
	# sur la carte — c'est de là que le bouton « Entrer » se clique.
	GameState.teleporter_equipe(equipe, donjon)
	_egal(GameState.sortir_sur_la_carte(), GameConstants.WORLDMAP, "On sort du donjon pour se retrouver sur la carte")
	GameState.site_actuel = donjon

	# Trois entrées trouvées au fil des explorations — deux sur le premier étage, comme dans l'exemple de
	# l'auteur. ⚠️ Des cases qui existent VRAIMENT dans la grille de ce donjon (11 × 9) : ses coordonnées à
	# lui (12,18 / 17,2) viennent d'un donjon plus grand, et une entrée hors grille retombe sur la case
	# d'arrivée — c'est éprouvé plus bas, exprès.
	GameState.debloquer_entree(etage, Vector2i(1, 1))
	GameState.debloquer_entree(etage, Vector2i(4, 7))
	GameState.debloquer_entree(etage, Vector2i(9, 7))

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var bouton: Button = carte.find_child("BtnAction", true, false)
	carte.call("_rafraichir")

	var entrees := GameState.get_entrees_du_donjon(donjon)
	_egal(carte.call("get_entrees_du_lieu").size(), 3, "La carte connaît les trois entrées du donjon")
	_verifier(
		bouton != null and bouton.tooltip_text.contains("3 entrées connues"),
		"…et le bouton le dit au survol : « %s »" % (bouton.tooltip_text if bouton != null else "-")
	)

	# ⭐ LA QUESTION SE POSE, et elle énumère — l'exemple de l'auteur, avec ses coordonnées.
	_verifier(carte.call("_demander_l_entree"), "Devant un donjon à trois entrées, le bouton pose la question")
	var menu: PopupMenu = carte.get("menu_entrees")
	_verifier(menu != null, "Le menu des entrées existe")
	if menu != null:
		_egal(menu.item_count, 3, "Il propose les trois entrées")
		_egal(
			menu.get_item_text(1),
			EntreesDonjon.get_libelle(donjon, entrees[1]),
			"…et la deuxième se lit telle que l'auteur l'a écrite : « %s »" % menu.get_item_text(1)
		)

	# ⭐⭐ ET CHOISIR REDESCEND LÀ : c'est un déplacement d'équipe ordinaire (GameState.placer_equipe_dans_le_donjon),
	# donc l'équipe se retrouve à CET étage et à CETTE case, et l'écran du donjon s'ouvre.
	var choisie := GameState.get_entrees_du_donjon(donjon)[2]
	_egal(
		carte.call("entrer_par_l_entree", choisie),
		GameConstants.DUNGEON_SCENE,
		"Choisir la troisième entrée renvoie dans le donjon"
	)
	_egal(equipe.position_donjon, Vector2i(9, 7), "…à ses coordonnées, pas à celles de l'entrée principale")
	_egal(equipe.map, etage.resource_path, "…et à son étage")
	_verifier(equipe.dans_donjon, "…donc de nouveau dedans")
	_egal(GameState.get_site_equipe(equipe).id, donjon.id, "…et dans le bon donjon")

	# ⚠️ ET UNE ENTRÉE DONT LA CASE N'EXISTE PLUS (une grille retaillée depuis) NE POSE PAS L'ÉQUIPE DANS LE
	# VIDE : on tient la promesse « redescendre à cet étage », à sa case d'arrivée. `Vector2i.ZERO` veut
	# exactement dire cela pour GameState.placer_equipe_dans_le_donjon, et c'est le donjon qui la posera.
	var perimee: Dictionary = {"etage": etage.resource_path, "case": Vector2i(etage.get_largeur() + 1, 0)}
	_egal(
		carte.call("entrer_par_l_entree", perimee),
		GameConstants.DUNGEON_SCENE,
		"Une entrée périmée mène quand même dans le donjon"
	)
	_egal(
		equipe.position_donjon,
		Vector2i.ZERO,
		"…sans coordonnée : le donjon la posera à la case d'arrivée de l'étage"
	)

	# ⭐ UNE SEULE ENTRÉE CONNUE : pas de question — la réponse serait unique, et le début d'une partie ne
	# doit rien changer au comportement d'avant.
	var seul := _un_donjon_d_essai("donjon_a_une_entree", etage)
	GameState.site_actuel = seul
	GameState.entrees_debloquees[seul.id] = [{"etage": etage.resource_path, "case": Vector2i(1, 1)}]
	_egal(carte.call("get_entrees_du_lieu").size(), 1, "Le donjon n'a qu'une entrée connue")
	_verifier(not carte.call("_demander_l_entree"), "…et le bouton n'a donc rien à demander")

	# ⭐ ET UN LIEU QUI N'EST PAS UN DONJON N'A JAMAIS D'ENTRÉES : une ville s'ouvre par sa ville, pas par
	# une case.
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	_egal(carte.call("get_entrees_du_lieu").size(), 0, "Une ville n'a pas d'entrée de donjon")

	_lacher(carte)
	_fin("Le bouton « Entrer » propose les entrées connues, et redescend par celle qu'on choisit")


## ==============================================================================
## 5. LE REGARD EN RENTRANT
## ==============================================================================

## ⭐ « Quand on sort du donjon puis qu'on y rentre de nouveau le regard de l'équipe garde la même direction
## qu'à la sortie. » C'est vraiment mineur, mais la règle est simple : rentrer par la case E (une entrée) rend
## le regard d'ARRIVÉE de l'étage — tourné vers l'intérieur —, tandis qu'une reprise en profondeur garde le
## regard qu'on avait.
func test_le_regard_reprend_le_sens_d_arrivee_en_rentrant() -> void:
	_debut("En rentrant dans le donjon, l'équipe regarde dans le sens d'arrivée de l'étage")
	_isoler()

	var equipe := _une_equipe()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var etage := _un_etage()
	_egal(GameState.teleporter_equipe(equipe, donjon), GameConstants.DUNGEON_SCENE, "On entre dans le donjon")
	_egal(GameState.sortir_sur_la_carte(), GameConstants.WORLDMAP, "On sort du donjon pour se retrouver sur la carte")
	GameState.site_actuel = donjon

	# On se place dans l'état laissé par une sortie par la case E : l'équipe y était, regard tourné dans un
	# autre sens que celui d'arrivée.
	var entree := _premiere_case_de_code(etage, CodesDonjon.SORTIE)
	_verifier(entree != Vector2i(-1, -1), "L'étage a une case d'entrée")
	equipe.map = etage.resource_path
	equipe.position_donjon = entree
	equipe.direction_donjon = (etage.direction_arrivee_defaut + 1) % 4
	_egal(GameState.teleporter_equipe(equipe, donjon), GameConstants.DUNGEON_SCENE, "On rentre dans le donjon")

	var ecran: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(ecran)
	_egal(ecran.get("pos_joueur"), entree, "L'équipe revient sur la case d'entrée")
	_egal(
		ecran.get("dir_joueur"),
		etage.direction_arrivee_defaut,
		"…et son regard reprend le sens d'arrivée de l'étage, pas celui de la sortie"
	)
	_lacher(ecran)

	# En revanche, reprendre une équipe en profondeur (hors case E) garde le regard qu'elle avait sur place.
	var case_sol := _premiere_case_de_code(etage, CodesDonjon.SOL)
	_verifier(case_sol != Vector2i(-1, -1), "L'étage a une case ordinaire")
	var sens_garde := (etage.direction_arrivee_defaut + 2) % 4
	equipe.map = etage.resource_path
	equipe.position_donjon = case_sol
	equipe.direction_donjon = sens_garde
	GameState.teleporter_equipe(equipe, donjon)
	var reprise: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(reprise)
	_egal(reprise.get("pos_joueur"), case_sol, "Reprendre en profondeur ramène au même endroit")
	_egal(reprise.get("dir_joueur"), sens_garde, "…avec le regard qu'on y avait, pas celui d'arrivée")
	_lacher(reprise)

	_fin("En rentrant dans le donjon, l'équipe regarde dans le sens d'arrivée de l'étage")
