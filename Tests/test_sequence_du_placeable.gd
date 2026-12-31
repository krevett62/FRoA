extends Node

## LA SÉQUENCE COMPLÈTE D'UN PLACEABLE ET LE JOURNAL DU DONJON (Scenes/Dungeon/dungeon.gd).
##
## Ce que ce fichier verrouille — le MÉCANISME, avec des fiches d'essai montées sur place :
##  • un piège détecté activement s'annonce par une ligne « nom repère nom_du_piège » (PIEGE_REPERE_TEXT),
##    dans l'ordre du journal : fait, détail du jet, puis rencontre ;
##  • la chose cachée (`is_hidden`) et son piège ont deux états de révélation distincts
##    (`cases_revelees` / `pieges_reveles`) et deux jets de détection distincts ;
##  • `decouvre_le_butin_cache_aussi` réunit le butin caché sur le jet de la chose cachée (sans usage ni
##    `dd_fouille` séparé), et le récit de la cache sort dans l'ordre ;
##  • crocheter et enfoncer demandent QUI agit (fenêtre de choix), le piège part à TOUTE TENTATIVE et, s'il
##    est à cible unique, il vise CELUI QUI AGIT ; une cible ÉQUIPE prend tout le monde ;
##  • le journal du donjon défile jusqu'à sa dernière ligne et propose un bouton « Copier ».
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : l'étage et les fiches d'essai sont fabriqués ici.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde à
## l'ouverture d'un coffre.

const DOSSIER_ESSAI: String = "user://test_tmp/sequence_du_placeable"

var echecs: Array[String] = []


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
		print("    ✗ %s" % message)
	push_error("%s : %d vérification(s) en échec" % [nom_test, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


# ==============================================================================
# LA MISE EN PLACE
# ==============================================================================

func _isoler() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test séquence du placeable"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))


## Un membre d'essai : caractéristiques à 10 (modificateur 0), 60 PV.
func _un_membre(nom: String, investigation: int = 0, perception: int = 0) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 60
	fiche.pv_actuels = 60
	fiche.force = 10
	fiche.dexterite = 10
	fiche.constitution = 10
	fiche.intelligence = 10
	fiche.sagesse = 10
	fiche.chance = 10
	fiche.investigation = investigation
	fiche.perception = perception
	return fiche


func _une_equipe(membres: Array[FicheEntite]) -> PartyData:
	var equipe := GameState.creer_equipe("Les Enquêteurs")
	for membre in membres:
		GameState.guilde_personnages.append(membre)
		GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	return equipe


func _un_placeable(id: String, code: String) -> FichePlaceable:
	var fiche := FichePlaceable.new()
	fiche.id = id
	fiche.nom = id
	fiche.code = code
	return fiche


func _un_effet(type: GameConstants.Effect, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.formule = formule
	return effet


func _un_piege(nom: String, detection: int, cible: GameConstants.CiblagePiege) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = nom
	piege.seuil_detection = detection
	piege.seuil_desamorcage = 1000
	piege.seuil_passif = 99
	piege.cible = cible
	piege.indice = "Un déclic suspect."
	piege.text_message = "Le mécanisme se déclenche !"
	piege.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))
	return piege


## Un étage d'essai de 11 × 13 cases : chaque chose s'observe depuis (1, y), face à l'est.
func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_sequence_placeable"
	etage.nom_affiche = "Étage de la séquence"
	etage.carte_grille = EditeurDeCarte.grille_neuve(11, 13)
	for y in range(13):
		for x in range(1, 5):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# (2,1) — un coffre visible PIÉGÉ (détection 1) : la Fouille active repère le piège et le nomme.
	var coffre_piege := _un_placeable("coffre_piege_visible", CodesDonjon.COFFRE)
	coffre_piege.trap = _un_piege("Piège d'ordre", 1, GameConstants.CiblagePiege.PREMIER)
	coffre_piege.trap.seuil_passif = 99
	etage.set_code_case(Vector2i(2, 1), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": coffre_piege }

	# (2,3) — un placeable CACHÉ et PIÉGÉ : chose cachée facile (1), piège introuvable (1000) au départ.
	var cache_piege := _un_placeable("cache_piegee", CodesDonjon.SOL)
	cache_piege.is_hidden = true
	cache_piege.seuil_detection = 1
	cache_piege.seuil_passif = 10
	cache_piege.indice = "Des signes sous la poussière."
	cache_piege.description_cachee = "Une dalle porte une inscription antique."
	cache_piege.trap = _un_piege("Piège invisible", 1000, GameConstants.CiblagePiege.EQUIPE)
	cache_piege.trap.seuil_passif = 99
	etage.evenements_cases[Vector2i(2, 3)] = { "type": "PLACEABLE", "placeable": cache_piege }

	# (2,5) — un placeable CACHÉ non utilisable dont le butin caché est RÉUNI sur le jet de la chose cachée.
	var cache_reunie := _un_placeable("cache_reunie", CodesDonjon.SOL)
	cache_reunie.is_hidden = true
	cache_reunie.seuil_detection = 1
	cache_reunie.seuil_passif = 10
	cache_reunie.indice = "Une dalle semble descellée."
	cache_reunie.description_cachee = "Une dalle se soulève sous la poussière."
	cache_reunie.decouvre_le_butin_cache_aussi = true
	cache_reunie.dd_fouille = 0
	cache_reunie.goldvalue_cache = "17"
	cache_reunie.seuil_passif_cache = 99
	cache_reunie.texte_indice = "Un trésor dort sous la pierre."
	cache_reunie.texte_decouvert = "Sous la dalle, une bourse oubliée."
	etage.evenements_cases[Vector2i(2, 5)] = { "type": "PLACEABLE", "placeable": cache_reunie }

	# (2,7) — coffre VERROUILLÉ et PIÉGÉ (cible PREMIER) : crocheter doit viser le crocheteur.
	var coffre_crocheter := _un_placeable("coffre_a_crocheter", CodesDonjon.COFFRE)
	coffre_crocheter.serrure_difficulte = 1
	coffre_crocheter.trap = _un_piege("Dard du coffre", 1000, GameConstants.CiblagePiege.PREMIER)
	etage.set_code_case(Vector2i(2, 7), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 7)] = { "type": "PLACEABLE", "placeable": coffre_crocheter }

	# (2,8) — coffre VERROUILLÉ et PIÉGÉ ÉQUIPE : enfoncer prend tout le monde.
	var coffre_enfoncer := _un_placeable("coffre_a_enfoncer", CodesDonjon.COFFRE)
	coffre_enfoncer.serrure_difficulte = 1000
	coffre_enfoncer.dd_solidite_d20 = 1
	coffre_enfoncer.trap = _un_piege("Piège d'équipe", 1000, GameConstants.CiblagePiege.EQUIPE)
	etage.set_code_case(Vector2i(2, 8), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 8)] = { "type": "PLACEABLE", "placeable": coffre_enfoncer }

	# (2,9) — coffre VERROUILLÉ et PIÉGÉ PREMIER : enfoncer vise celui qui enfonce.
	var coffre_enfoncer_un := _un_placeable("coffre_a_enfoncer_un", CodesDonjon.COFFRE)
	coffre_enfoncer_un.serrure_difficulte = 1000
	coffre_enfoncer_un.dd_solidite_d20 = 1
	coffre_enfoncer_un.trap = _un_piege("Piège du sonneur", 1000, GameConstants.CiblagePiege.PREMIER)
	etage.set_code_case(Vector2i(2, 9), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 9)] = { "type": "PLACEABLE", "placeable": coffre_enfoncer_un }

	# (2,10) — coffre VERROUILLÉ impossible à crocheter (1000) mais PIÉGÉ : la TENTATIVE RATÉE déclenche le piège.
	var coffre_rate := _un_placeable("coffre_crochetage_rate", CodesDonjon.COFFRE)
	coffre_rate.serrure_difficulte = 1000
	coffre_rate.trap = _un_piege("Piège du raté", 1000, GameConstants.CiblagePiege.PREMIER)
	etage.set_code_case(Vector2i(2, 10), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 10)] = { "type": "PLACEABLE", "placeable": coffre_rate }

	# (2,11) — coffre visible PIÉGÉ PREMIER sans serrure : E l'ouvre et le piège vise la cible prévue (le premier).
	var coffre_ouvrir := _un_placeable("coffre_a_ouvrir", CodesDonjon.COFFRE)
	coffre_ouvrir.trap = _un_piege("Piège de l'ouverture", 1000, GameConstants.CiblagePiege.PREMIER)
	etage.set_code_case(Vector2i(2, 11), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 11)] = { "type": "PLACEABLE", "placeable": coffre_ouvrir }

	var chemin := DOSSIER_ESSAI.path_join("etage_sequence.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _ouvrir_le_donjon(etage: DonjonEtage, equipe: PartyData, depart: Vector2i, direction: int) -> Node:
	var site := FicheSite.new()
	site.id = "donjon_sequence_essai"
	site.nom = "Donjon de la séquence"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [etage]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	donjon.call("charger_etage", etage, true, depart)
	donjon.set("dir_joueur", direction)
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


func _journal(donjon: Node) -> Array:
	return donjon.get("journal_donjon") as Array


## L'indice de la première ligne du journal qui contient `texte`, ou -1.
func _rang_de(donjon: Node, texte: String, depuis: int = 0) -> int:
	var lignes := _journal(donjon)
	for i in range(depuis, lignes.size()):
		if str(lignes[i]).contains(texte):
			return i
	return -1


func _journal_contient(donjon: Node, texte: String) -> bool:
	return _rang_de(donjon, texte) >= 0


func _compte_lignes(donjon: Node, texte: String, depuis: int = 0) -> int:
	var compte := 0
	var lignes := _journal(donjon)
	for i in range(depuis, lignes.size()):
		if str(lignes[i]).contains(texte):
			compte += 1
	return compte


## Cherche récursivement un bouton qui porte EXACTEMENT ce texte.
func _bouton_du_texte(racine: Node, texte: String) -> Button:
	# `true` : les boutons d'un AcceptDialog vivent dans un HBoxContainer INTERNE (hors get_children() par défaut).
	for enfant in racine.get_children(true):
		if enfant is Button and (enfant as Button).text == texte:
			return enfant as Button
		var trouve := _bouton_du_texte(enfant, texte)
		if trouve != null:
			return trouve
	return null


## Le bouton de la fenêtre de choix d'acteur qui porte le nom du membre (avec ou sans son bonus
## entre parenthèses : voir `dungeon.gd::_demander_un_acteur`).
func _bouton_membre(donjon: Node, nom: String) -> Button:
	var dialogue := donjon.get("popup_choix_acteur") as AcceptDialog
	if dialogue == null:
		return null
	for enfant in dialogue.get_children(true):
		if enfant is Button:
			var texte := (enfant as Button).text
			if texte == nom or texte.begins_with(nom + " ("):
				return enfant as Button
		var trouve := _bouton_membre_dans(enfant, nom)
		if trouve != null:
			return trouve
	return null


func _bouton_membre_dans(racine: Node, nom: String) -> Button:
	for enfant in racine.get_children(true):
		if enfant is Button:
			var texte := (enfant as Button).text
			if texte == nom or texte.begins_with(nom + " ("):
				return enfant as Button
		var trouve := _bouton_membre_dans(enfant, nom)
		if trouve != null:
			return trouve
	return null


## Le texte attendu d'un bouton de la fenêtre de choix : le nom suivi du bonus TOTAL de la
## compétence du geste, lu par la même porte que le jet (`FicheEntite.get_total_competence`).
func _texte_du_bouton(membre: FicheEntite, competence: String) -> String:
	var total := membre.get_total_competence(competence)
	var nombre := (
		GameConstants.formater_modificateur(total)
		if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
		else str(total)
	)
	return "%s (%s)" % [membre.nom, nombre]


## Récupère le piège posé sur la case `coord` de l'étage d'essai.
func _piege_de(etage: DonjonEtage, coord: Vector2i) -> FichePiege:
	var placeable := CaseDonjon.get_placeable(etage.evenements_cases.get(coord, {})) as FichePlaceable
	return placeable.trap if placeable != null else null


## Récupère le placeable de la case `coord`.
func _placeable_de(etage: DonjonEtage, coord: Vector2i) -> FichePlaceable:
	return CaseDonjon.get_placeable(etage.evenements_cases.get(coord, {})) as FichePlaceable


# ==============================================================================
# 1. PIÈGE REPÉRÉ ACTIVEMENT : LA LIGNE « NOM REPÈRE PIÈGE » ET L'ORDRE DU JOURNAL
# ==============================================================================

func test_un_piege_repere_activement_s_annonce_par_une_ligne() -> void:
	var titre := "Un piège détecté activement s'annonce par « nom repère piège », avant le jet puis la rencontre"
	_debut(titre)
	_isoler()
	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var case_coffre := Vector2i(2, 1)
	var cle := str(donjon.call("_cle_de_case", case_coffre))
	var piege := _piege_de(source, case_coffre)
	_verifier(piege != null, "Le coffre piégé est posé devant le départ")
	if piege != null:
		var debut := _journal(donjon).size()
		donjon.call("_on_bouton_fouiller_pressed")
		var ligne_attendue := Traduction.texte("PIEGE_REPERE_TEXT") % [membre.nom, piege.nom]
		_verifier(cle in GameState.pieges_reveles, "La Fouille active marque le piège comme REPÉRÉ")
		_verifier(not cle in GameState.cases_revelees,
			"…dans l'état des pièges, pas dans celui des places cachés")
		_verifier(not cle in GameState.pieges_declenches, "Repérer le piège ne le déclenche pas")
		_egal(membre.pv_actuels, membre.pv_max, "…et ne blesse personne")
		_verifier(_journal_contient(donjon, ligne_attendue),
			"Le journal porte la ligne « %s »" % ligne_attendue)
		var rang_piege := _rang_de(donjon, ligne_attendue, debut)
		var rang_jet := _rang_de(donjon, "d20 ", debut)
		var rang_rencontre := _rang_de(donjon, Traduction.texte("DONJON_TENTER_RENCONTRE_TEXT"), debut)
		_verifier(rang_piege >= 0 and rang_jet > rang_piege,
			"ORDRE : le piège repéré est écrit AVANT le détail du jet")
		_verifier(rang_rencontre > rang_jet,
			"ORDRE : la rencontre (« %s ») vient EN DERNIER" % Traduction.texte("DONJON_TENTER_RENCONTRE_TEXT"))

		# Le piège REPÉRÉ se déclenche quand même à l'ouverture, en posture de défense (son état est lu).
		donjon.call("_on_bouton_activer_pressed")
		_verifier(cle in GameState.pieges_declenches, "Ouvrir le coffre déclenche le piège repéré")
		_verifier(_journal_contient(donjon, Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
			"…et l'équipe se met en posture de défense (le piège est bien vu comme repéré)")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 2. CHOSE CACHÉE ET PIÈGE : DEUX JETS, DEUX ÉTATS DE RÉVÉLATION
# ==============================================================================

func test_la_chose_cachee_et_son_piege_se_revelent_par_des_jets_distincts() -> void:
	var titre := "La chose cachée et son piège se révèlent séparément, chacun avec son jet"
	_debut(titre)
	_isoler()
	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 3), 1)
	var case_cache := Vector2i(2, 3)
	var cle := str(donjon.call("_cle_de_case", case_cache))
	var placeable := _placeable_de(source, case_cache)
	var piege := _piege_de(source, case_cache)
	_verifier(placeable != null and piege != null, "Le placeable caché et piégé est posé")
	if placeable != null and piege != null:
		donjon.call("_on_bouton_fouiller_pressed")
		_verifier(cle in GameState.cases_revelees, "Le jet de la chose cachée la révèle")
		_verifier(_journal_contient(donjon, placeable.description_cachee),
			"…avec sa `description_cachee`")
		_verifier(not cle in GameState.pieges_reveles,
			"Piège à 1000 : il n'est PAS repéré par le même geste")
		_verifier(not _journal_contient(donjon, piege.nom),
			"…et son nom n'apparaît pas encore")

		# Le placeable est déjà révélé ; le piège reste son propre secret, avec son propre jet.
		piege.seuil_detection = 1
		var debut := _journal(donjon).size()
		donjon.call("_on_bouton_fouiller_pressed")
		_verifier(cle in GameState.pieges_reveles, "Le second jet, sur le seuil du piège, le repère")
		_verifier(_journal_contient(donjon, Traduction.texte("PIEGE_REPERE_TEXT") % [membre.nom, piege.nom]),
			"…et l'annonce par la ligne « nom repère piège »")
		_egal(_compte_lignes(donjon, placeable.description_cachee), 1,
			"La chose cachée déjà révélée ne se raconte pas une seconde fois")
		_verifier(not cle in GameState.pieges_declenches, "Le piège repéré reste armé, pas déclenché")
		_verifier(debut >= 0, "Le journal a bien reçu les nouvelles lignes")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 3. BUTIN CACHÉ RÉUNI SUR LE JET DE LA CHOSE CACHÉE
# ==============================================================================

func test_le_butin_cache_reuni_sur_le_jet_de_la_chose_cachee() -> void:
	var titre := "« Découvre aussi le butin caché » : le butin tombe sur le jet de la chose cachée, dans l'ordre"
	_debut(titre)
	_isoler()
	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 5), 1)
	var case_cache := Vector2i(2, 5)
	var cle := str(donjon.call("_cle_de_case", case_cache))
	var placeable := _placeable_de(source, case_cache)
	_verifier(placeable != null, "La cache unie est posée devant le départ")
	if placeable != null:
		_verifier(placeable.a_un_butin_cache(),
			"Le flag `decouvre_le_butin_cache_aussi` rend le butin existant même sans `dd_fouille`")
		_verifier(str(donjon.call("_check_passif")).contains(placeable.indice),
			"Avant la Fouille, le check passif donne l'indice de la CHOSE CACHÉE")
		_verifier(not str(donjon.call("_check_passif")).contains(placeable.texte_indice),
			"…pas l'indice du butin caché (qui a son propre seuil)")
		_verifier(not bool(donjon.call("_placeable_pret_pour_la_cache", case_cache)),
			"Le butin caché n'est pas encore « prêt » avant la révélation")
		var or_avant := GameState.gold
		var debut := _journal(donjon).size()
		donjon.call("_on_bouton_fouiller_pressed")
		_verifier(cle in GameState.cases_revelees, "Le jet de la chose cachée la révèle")
		_verifier(cle in GameState.butins_caches_trouves,
			"…et DÉCOUVRE le butin caché sur le MÊME jet")
		_egal(GameState.gold, or_avant + int(placeable.goldvalue_cache),
			"…l'or caché tombe dans la bourse")
		_verifier(_journal_contient(donjon, placeable.description_cachee),
			"Le journal raconte d'abord la révélation de la chose cachée")
		_verifier(_journal_contient(donjon, placeable.texte_decouvert),
			"…puis le `texte_decouvert` du butin caché")
		var rang_revele := _rang_de(donjon, placeable.description_cachee, debut)
		var rang_butin := _rang_de(donjon, placeable.texte_decouvert, debut)
		var rang_jet := _rang_de(donjon, "d20 ", debut)
		var rang_rencontre := _rang_de(donjon, Traduction.texte("DONJON_TENTER_RENCONTRE_TEXT"), debut)
		_verifier(rang_revele >= 0 and rang_butin > rang_revele,
			"ORDRE : révélation de la chose cachée, puis butin découvert")
		_verifier(rang_jet > rang_butin,
			"ORDRE : le détail du jet vient APRÈS les faits")
		_verifier(rang_rencontre > rang_jet,
			"ORDRE : la rencontre vient EN DERNIER")
		_egal(_compte_lignes(donjon, "d20 ", debut), 1,
			"Un seul jet (celui de la chose cachée) : pas de second jet de `dd_fouille`")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 4. CROCHETER / ENFONCER : CHOIX DE L'ACTEUR ET CIBLAGE DU PIÈGE
# ==============================================================================

func test_crocheter_et_enfoncer_choisissent_l_acteur_et_le_piege_le_vise() -> void:
	var titre := "Crocheter et enfoncer choisissent l'acteur ; le piège vise l'acteur (ou toute l'équipe), même au raté"
	_debut(titre)
	_isoler()
	GameState.ajouter_ressource(GameConstants.RESSOURCE_BRICOLAGE, 10)
	# Ragnar est EN TÊTE de l'ordre de marche ; Vesper est choisie dans la fenêtre de choix d'acteur.
	var ragnar := _un_membre("Ragnar")
	var vesper := _un_membre("Vesper")
	# Des profils différents pour éprouver le bonus affiché : Ragnar est fort (Athlétisme), Vesper a les
	# doigts lestes (Crochetage) — les deux gestes ne montrent donc pas le même chiffre.
	ragnar.force = 18
	ragnar.athletisme = 2
	vesper.dexterite = 16
	vesper.crochetage = 3
	var equipe := _une_equipe([ragnar, vesper])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# --- A. CROCHETER : piège PREMIER, on choisit Vesper ; c'est ELLE qui encaisse, pas Ragnar -----------
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 7), 1)
	var case_crocheter := Vector2i(2, 7)
	var cle_crocheter := str(donjon.call("_cle_de_case", case_crocheter))
	var piege_crocheter := _piege_de(source, case_crocheter)
	var debut := _journal(donjon).size()
	var bricolage_avant := GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE)
	donjon.call("_on_bouton_crocheter_pressed")
	var dialogue := donjon.get("popup_choix_acteur") as AcceptDialog
	_verifier(dialogue != null and dialogue.visible,
		"Plusieurs membres vivants : crocheter ouvre la fenêtre de choix de l'acteur")
	var bouton_vesper := _bouton_membre(donjon, "Vesper")
	_verifier(bouton_vesper != null, "La fenêtre propose un bouton par membre (Vesper)")
	var competence_crochetage := Serrure.get_competence(source.evenements_cases.get(case_crocheter, {}))
	if bouton_vesper != null:
		_egal(bouton_vesper.text, _texte_du_bouton(vesper, competence_crochetage),
			"Le bouton de crochetage affiche le nom et le bonus total de Crochetage entre parenthèses")
		bouton_vesper.emit_signal("pressed")
	_verifier(cle_crocheter in GameState.pieges_declenches,
		"Le piège part dès la TENTATIVE de crocheter")
	_verifier(vesper.pv_actuels < vesper.pv_max,
		"Piège PREMIER : il vise VESPER, celle qui crochetait (%d PV)" % vesper.pv_actuels)
	_egal(ragnar.pv_actuels, ragnar.pv_max,
		"…et pas Ragnar, la tête de troupe, qui n'a rien tenté")
	_verifier(not cle_crocheter in GameState.serrures_ouvertes,
		"Piège déclenché : AUCUN jet de crochetage n'est lancé, la serrure reste fermée")
	_verifier(not cle_crocheter in GameState.coffres_ouverts,
		"…et le coffre ne s'ouvre pas")
	_egal(GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE), bricolage_avant,
		"…le matériel de bricolage n'est pas consommé par une tentative qui n'a pas eu lieu")
	_egal(_compte_lignes(donjon, "d20 ", debut), 0,
		"…et aucun dé de crochetage n'apparaît au journal")
	if piege_crocheter != null:
		var rang_piege := _rang_de(donjon, piege_crocheter.text_message, debut)
		_verifier(rang_piege >= 0, "ORDRE : le récit du piège est au journal")
		_egal(_rang_de(donjon, "fait céder la serrure", debut), -1,
			"…sans le récit d'un crochetage qui n'a pas été joué")
	# Le piège est maintenant DÉCLENCHÉ (donc neutralisé) : la tentative suivante crochète vraiment et ouvre.
	donjon.call("_crocheter_avec", case_crocheter, vesper)
	_verifier(cle_crocheter in GameState.serrures_ouvertes,
		"Tentative suivante, piège déjà déclenché : la serrure est crochetée")
	_verifier(cle_crocheter in GameState.coffres_ouverts,
		"…et le coffre s'ouvre")
	_lacher(donjon)

	# --- B. ENFONCER : piège ÉQUIPE, on choisit Vesper ; tout le monde encaisse -------------------------
	var ragnar_avant_b := ragnar.pv_actuels
	var vesper_avant_b := vesper.pv_actuels
	donjon = _ouvrir_le_donjon(source, equipe, Vector2i(1, 8), 1)
	var case_enfoncer_equipe := Vector2i(2, 8)
	var cle_enfoncer_equipe := str(donjon.call("_cle_de_case", case_enfoncer_equipe))
	donjon.call("_on_bouton_enfoncer_pressed")
	_verifier(donjon.get("popup_choix_acteur") != null,
		"Plusieurs membres vivants : enfoncer ouvre aussi la fenêtre de choix de l'acteur")
	var bouton_b := _bouton_membre(donjon, "Vesper")
	if bouton_b != null:
		_egal(bouton_b.text, _texte_du_bouton(vesper, Serrure.COMPETENCE_FORCER),
			"Le bouton d'enfoncement affiche le bonus d'Athlétisme, pas celui de Crochetage")
		_verifier(bouton_b.text != _texte_du_bouton(vesper, competence_crochetage),
			"…et les deux gestes montrent bien deux bonus différents pour le même membre")
		bouton_b.emit_signal("pressed")
	_verifier(cle_enfoncer_equipe in GameState.pieges_declenches,
		"Le piège part dès la TENTATIVE d'enfoncer")
	_verifier(ragnar.pv_actuels < ragnar_avant_b,
		"Piège ÉQUIPE : Ragnar encaisse aussi")
	_verifier(vesper.pv_actuels < vesper_avant_b,
		"Piège ÉQUIPE : Vesper, qui enfonçait, encaisse aussi")
	_verifier(not cle_enfoncer_equipe in GameState.serrures_ouvertes,
		"Piège déclenché : la porte n'est PAS enfoncée (aucun jet de force)")
	_verifier(not cle_enfoncer_equipe in GameState.coffres_ouverts,
		"…et le coffre reste fermé")
	_lacher(donjon)

	# --- C. ENFONCER : piège PREMIER, Vesper choisie -> elle seule encaisse ------------------------------
	var ragnar_avant_c := ragnar.pv_actuels
	var vesper_avant_c := vesper.pv_actuels
	donjon = _ouvrir_le_donjon(source, equipe, Vector2i(1, 9), 1)
	var case_enfoncer_un := Vector2i(2, 9)
	var cle_enfoncer_un := str(donjon.call("_cle_de_case", case_enfoncer_un))
	donjon.call("_on_bouton_enfoncer_pressed")
	var bouton_c := _bouton_membre(donjon, "Vesper")
	if bouton_c != null:
		bouton_c.emit_signal("pressed")
	_verifier(vesper.pv_actuels < vesper_avant_c,
		"Piège PREMIER à l'enfoncement : Vesper, qui enfonçait, encaisse")
	_egal(ragnar.pv_actuels, ragnar_avant_c,
		"…et Ragnar, la tête de troupe, est épargné")
	_verifier(not cle_enfoncer_un in GameState.coffres_ouverts,
		"Piège déclenché : le coffre n'est pas ouvert par la tentative")
	_lacher(donjon)

	# --- D. TENTATIVE RATÉE : le piège part quand même, et prend celui qui a tenté ------------------------
	var donjon_rate := _ouvrir_le_donjon(source, equipe, Vector2i(1, 10), 1)
	var case_rate := Vector2i(2, 10)
	var cle_rate := str(donjon_rate.call("_cle_de_case", case_rate))
	var vesper_avant_d := vesper.pv_actuels
	donjon_rate.call("_crocheter_avec", case_rate, vesper)
	_verifier(cle_rate in GameState.pieges_declenches,
		"Même un crochetage RATÉ (difficulté 1000) déclenche le piège de la tentative")
	_verifier(vesper.pv_actuels < vesper_avant_d,
		"…et il vise Vesper, celle qui a tenté")
	_verifier(not cle_rate in GameState.coffres_ouverts,
		"…sans ouvrir le coffre, la serrure n'ayant pas cédé")
	_verifier(not cle_rate in GameState.serrures_ouvertes,
		"…et sans même lancer le jet de crochetage : le piège arrête la tentative")
	_lacher(donjon_rate)

	# --- E. OUVRIR (E) : cible unique = cible PRÉVUE, pas un acteur désigné ------------------------------
	var ragnar_avant_e := ragnar.pv_actuels
	var vesper_avant_e := vesper.pv_actuels
	var donjon_ouvrir := _ouvrir_le_donjon(source, equipe, Vector2i(1, 11), 1)
	var case_ouvrir := Vector2i(2, 11)
	var cle_ouvrir := str(donjon_ouvrir.call("_cle_de_case", case_ouvrir))
	donjon_ouvrir.call("_on_bouton_activer_pressed")
	_verifier(cle_ouvrir in GameState.pieges_declenches, "Ouvrir par E déclenche le piège du coffre")
	_verifier(ragnar.pv_actuels < ragnar_avant_e,
		"Piège PREMIER sans acteur désigné : c'est la cible prévue, la tête de troupe Ragnar")
	_egal(vesper.pv_actuels, vesper_avant_e, "…et Vesper est épargnée")
	_lacher(donjon_ouvrir)

	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 5. JOURNAL : DÉFILEMENT JUSQU'EN BAS ET BOUTON « COPIER »
# ==============================================================================

func test_le_journal_du_donjon_defile_et_se_copie() -> void:
	var titre := "Le journal du donjon défile jusqu'à sa dernière ligne et se copie"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe([_un_membre("Torpierre", 30, 30)])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var defilement := donjon.get("defilement_journal") as ScrollContainer
	var journal := donjon.get("journal") as RichTextLabel
	var bouton := donjon.get("btn_copier_journal") as Button
	_verifier(defilement != null, "Le journal a sa zone de défilement")
	_verifier(journal != null, "Le journal a son RichTextLabel")
	_verifier(bouton != null, "Le panneau a son bouton « Copier » (BtnCopierJournal)")
	if defilement == null or journal == null or bouton == null:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# Un journal vide ne propose rien à copier ; beaucoup de lignes font défiler jusqu'en bas.
	GameState.journal_donjon.clear()
	donjon.call("_afficher_journal")
	await get_tree().process_frame
	_verifier(bouton.disabled, "Journal vide : le bouton « Copier » est grisé")
	for i in range(80):
		donjon.call("_message", "Ligne %d du journal du donjon — un texte assez long pour occuper la largeur." % i)
	await get_tree().process_frame
	await get_tree().process_frame
	var barre := defilement.get_v_scroll_bar()
	_verifier(barre.max_value > 0.0,
		"Avec 80 lignes, le journal dépasse la zone (max_value=%.1f)" % barre.max_value)
	_verifier(defilement.scroll_vertical > 0,
		"…et le défilement est descendu (scroll_vertical=%d)" % defilement.scroll_vertical)
	_verifier(float(defilement.scroll_vertical) >= barre.max_value - barre.page - 1.0,
		"…jusqu'en bas (scroll=%d, bas=%d)" % [
			defilement.scroll_vertical, int(barre.max_value - barre.page)
		])
	_verifier(not bouton.disabled, "Avec du contenu, « Copier » est actif")

	# On peut remonter à la main, puis revenir en bas.
	defilement.scroll_vertical = 0
	await get_tree().process_frame
	_egal(defilement.scroll_vertical, 0, "Le journal se remonte à la main (défilement manuel)")
	donjon.call("_mettre_le_journal_en_bas")
	_verifier(defilement.scroll_vertical > 0, "…et se remet en bas sur demande")

	# Le texte copié est le journal complet, une ligne par entrée.
	var attendu := "\n".join(PackedStringArray(GameState.journal_donjon))
	_egal(str(donjon.call("texte_du_journal")), attendu, "Le texte du journal est le journal complet")
	donjon.call("_copier_le_journal")
	_egal(bouton.text, Traduction.texte("DONJON_COPIER_JOURNAL_TEXT_COPIE"),
		"Le bouton confirme la copie (« Copié »)")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
