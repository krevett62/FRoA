extends Node

## ⭐⭐⭐⭐⭐ L'ÉCONOMIE DES ACTIONS DU TOUR (11 janv. 2027) : les réserves `actions` / `minor_actions` des fiches,
## le `type_action` des capacités (AUCUNE, MOUVEMENT, MINEURE, STANDARD) et leur consommation dans les deux écrans
## de combat — le plateau tactique ET le combat classique.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les fiches et les capacités sont montées ici, et les défauts
## sont lus sur les classes du moteur. Le seul juge, c'est le MÉCANISME : poser une réserve, dépenser un type,
## voir exactement ce qui bouge et ce qui ne bouge pas.
## ⚠️ CE QUI EST PRÊTÉ EST RENDU (chemins d'écriture, équipe, rencontre, fonds) et aucune suite ne sauvegarde.

const CHEMIN_COMBAT_CLASSIQUE := "res://Scenes/Battle/combat.tscn"
const CHEMIN_COMBAT_TACTIQUE := "res://Scenes/Battle/Tactical/combat_tactical.tscn"

const DOSSIER_SAUVEGARDES_ESSAI := "user://test_economie_actions/sauvegardes"
const CHEMIN_OPTIONS_ESSAI := "user://test_economie_actions/options_test.cfg"
const DOSSIER_REGIONS_ESSAI := "user://test_economie_actions/regions"

var echecs: Array[String] = []
var _valider: bool = false
var _prete: Dictionary = {}


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	_prete_les_globals()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	_valider = false
	_rendre_les_globals()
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


func _prete_les_globals() -> void:
	_prete = {
		"sauvegardes": GameState.dossier_sauvegardes,
		"slot": GameState.slot_actuel,
		"options": Options.chemin,
		"regions": DefinitionsRegions.dossier_regions,
		"equipe": GameState.equipe_active,
		"rencontre": GameState.rencontre_en_cours,
		"surprise": GameState.attaque_surprise_enabled,
		"etage": GameState.etage_combat,
		"fonds": GameState.fonds_combat_niveau,
	}
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES_ESSAI
	GameState.slot_actuel = 8
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS_ESSAI
	GameState.attaque_surprise_enabled = false


func _rendre_les_globals() -> void:
	if _prete.is_empty():
		return
	GameState.equipe_active = _prete["equipe"]
	GameState.rencontre_en_cours = _prete["rencontre"]
	GameState.attaque_surprise_enabled = _prete["surprise"]
	GameState.etage_combat = _prete["etage"]
	GameState.fonds_combat_niveau = _prete["fonds"]
	GameState.dossier_sauvegardes = _prete["sauvegardes"]
	GameState.slot_actuel = _prete["slot"]
	Options.chemin = _prete["options"]
	DefinitionsRegions.dossier_regions = _prete["regions"]
	_prete = {}


func _creature(nom: String, pv: int = 100) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	fiche.portee = 1
	return fiche


## Une capacité de laboratoire, lançable à volonté, du type d'action demandé.
func _capacite(nom: String, type_action: GameConstants.TypeAction) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	cap.portee = GameConstants.Distance.CLOSE
	cap.type_action = type_action
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "1"
	cap.effets.append(effet)
	return cap


func _entree_de(actions: Array, cap: FicheCapacite) -> Dictionary:
	for entree in actions:
		if entree.get("capacite", null) == cap:
			return entree
	return {}


func _valider_les_journaux(ecran: Node) -> void:
	while _valider and is_instance_valid(ecran):
		ecran.validation_log_recue.emit()
		await get_tree().process_frame


func _mentions(texte: String, motif: String) -> int:
	return texte.count(motif)


## ==============================================================================
## 1. LES FICHES : DÉFAUTS ET RÉSERVES
## ==============================================================================

func test_les_fiches_portent_leurs_reserves_et_le_type_d_action() -> void:
	var nom := "Les fiches portent actions/minor_actions et le type d'action des capacités"
	_debut(nom)

	var fiche := _creature("Sujet")
	_egal(fiche.actions, 1, "Une entité neuve a une action standard par défaut")
	_egal(fiche.minor_actions, 1, "…et une action mineure par défaut")

	var cap := _capacite("Sort standard", GameConstants.TypeAction.STANDARD)
	var capacite_neuve := FicheCapacite.new()
	_egal(
		capacite_neuve.type_action, GameConstants.TypeAction.STANDARD,
		"Une capacité neuve coûte une action STANDARD par défaut"
	)
	_egal(cap.type_action, GameConstants.TypeAction.STANDARD, "…et le champ se pose explicitement")

	# Les réserves de tour se recopient depuis la fiche, jamais l'inverse.
	fiche.actions = 3
	fiche.minor_actions = 2
	fiche.mouvement_utilise = true
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_egal(fiche.actions_restantes, fiche.actions, "Le tour ouvre toutes les actions standard de la fiche")
	_egal(fiche.minor_actions_restantes, fiche.minor_actions, "…et toutes ses actions mineures")
	_verifier(not fiche.mouvement_utilise, "…et rend aussi le déplacement du tour")

	_fin(nom)


## ==============================================================================
## 2. LA RÈGLE UNIQUE : LES QUATRE TYPES D'ACTION
## ==============================================================================

func test_les_quatre_types_d_action_se_paient_selon_leur_regle() -> void:
	var nom := "AUCUNE ne dépense rien, MINEURE et STANDARD ont chacune leur réserve, MOUVEMENT se consomme une fois"
	_debut(nom)

	var fiche := _creature("Sujet")
	fiche.actions = 2
	fiche.minor_actions = 2
	ActionsDeCombat.reinitialiser_le_tour(fiche)

	# --- AUCUNE : gratuite, payable autant de fois qu'on veut ---
	var actions_avant := fiche.actions_restantes
	var mineures_avant := fiche.minor_actions_restantes
	_verifier(
		ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.AUCUNE, false),
		"AUCUNE reste payable même sans mouvement"
	)
	ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.AUCUNE, false)
	ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.AUCUNE, false)
	_egal(fiche.actions_restantes, actions_avant, "AUCUNE n'entame pas l'action standard")
	_egal(fiche.minor_actions_restantes, mineures_avant, "…ni l'action mineure")
	_verifier(not fiche.mouvement_utilise, "…ni le mouvement")

	# --- STANDARD : consomme une action standard par paiement, et s'arrête à zéro ---
	_egal(fiche.actions_restantes, fiche.actions, "On repart des deux actions standard")
	for i in range(fiche.actions):
		_verifier(
			ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true),
			"L'action standard %d est payable" % (i + 1)
		)
		ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true)
	_egal(fiche.actions_restantes, 0, "Les deux actions standard sont consommées")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true),
		"Une troisième action standard est refusée"
	)
	ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true)
	_egal(fiche.actions_restantes, 0, "Un paiement refusé ne descend jamais sous zéro")

	# --- MINEURE : sa propre réserve, sans toucher à l'action standard ---
	var standard_avant_mineure := fiche.actions_restantes
	for i in range(fiche.minor_actions):
		_verifier(
			ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true),
			"L'action mineure %d est payable" % (i + 1)
		)
		ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true)
	_egal(fiche.minor_actions_restantes, 0, "Les actions mineures sont consommées")
	_egal(fiche.actions_restantes, standard_avant_mineure, "…sans jamais toucher à l'action standard")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true),
		"Une troisième action mineure est refusée"
	)

	# --- MOUVEMENT : disponible seulement s'il reste du déplacement, et une seule fois ---
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MOUVEMENT, false),
		"MOUVEMENT n'est pas payable quand le déplacement est indisponible"
	)
	_verifier(
		ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MOUVEMENT, true),
		"MOUVEMENT est payable quand le déplacement est disponible"
	)
	ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.MOUVEMENT, true)
	_verifier(fiche.mouvement_utilise, "Payer MOUVEMENT consomme le déplacement du tour")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MOUVEMENT, true),
		"Un second MOUVEMENT dans le même tour est refusé, même si le plateau dit « disponible »"
	)
	_egal(fiche.actions_restantes, fiche.actions, "MOUVEMENT n'entame pas l'action standard")

	# Chaque type a un nom lisible pour les messages.
	for type_action in [
		GameConstants.TypeAction.AUCUNE,
		GameConstants.TypeAction.MOUVEMENT,
		GameConstants.TypeAction.MINEURE,
		GameConstants.TypeAction.STANDARD,
	]:
		_verifier(
			not ActionsDeCombat.nom_du_type_action(type_action).is_empty(),
			"Le type %d a un nom lisible" % int(type_action)
		)

	_fin(nom)


## ==============================================================================
## 3. LES ENTRÉES ET LES ORDRES PORTENT LE TYPE D'ACTION
## ==============================================================================

func test_entrees_et_ordres_deduisent_le_type_d_action() -> void:
	var nom := "Les entrées et les ordres lisent le type d'action de leur capacité, ou STANDARD par défaut"
	_debut(nom)

	var fiche := _creature("Sujet")
	var cap_standard := _capacite("Sort standard", GameConstants.TypeAction.STANDARD)
	var cap_mineure := _capacite("Sort mineur", GameConstants.TypeAction.MINEURE)
	fiche.capacites_innées.append(cap_standard)
	fiche.capacites_innées.append(cap_mineure)

	var entrees := ActionsDeCombat.actions_possibles(fiche)
	var entree_standard := _entree_de(entrees, cap_standard)
	var entree_mineure := _entree_de(entrees, cap_mineure)
	_verifier(not entree_standard.is_empty(), "La capacité standard est proposée")
	_verifier(not entree_mineure.is_empty(), "La capacité mineure est proposée")
	if not entree_standard.is_empty():
		_egal(
			ActionsDeCombat.type_action_de_l_entree(entree_standard), GameConstants.TypeAction.STANDARD,
			"L'entrée d'une capacité standard porte STANDARD"
		)
	if not entree_mineure.is_empty():
		_egal(
			ActionsDeCombat.type_action_de_l_entree(entree_mineure), GameConstants.TypeAction.MINEURE,
			"L'entrée d'une capacité mineure porte MINEURE"
		)

	# Un objet qui porte un pouvoir hérite du type d'action de ce pouvoir.
	var objet := FicheItem.new()
	objet.id = "objet_d_essai"
	objet.nom = "Objet de l'essai"
	objet.type = GameConstants.TypeItem.CONSOMMABLE
	var cap_objet := _capacite("Pouvoir de l'objet", GameConstants.TypeAction.MOUVEMENT)
	objet.capacite_utilisation.append(cap_objet)
	fiche.inventaire.append(objet)
	var entree_objet := _entree_de(ActionsDeCombat.actions_possibles(fiche), cap_objet)
	_verifier(not entree_objet.is_empty(), "L'objet utilisable est proposé")
	if not entree_objet.is_empty():
		_egal(
			ActionsDeCombat.type_action_de_l_entree(entree_objet), GameConstants.TypeAction.MOUVEMENT,
			"L'entrée d'un objet porte le type de son pouvoir"
		)

	# Les ordres du combat classique.
	_egal(
		ActionsDeCombat.type_action_de_l_ordre({"type": "ATTAQUE"}), GameConstants.TypeAction.STANDARD,
		"Un ordre ATTAQUE coûte l'action STANDARD"
	)
	_egal(
		ActionsDeCombat.type_action_de_l_ordre({"type": "DEFENSE"}), GameConstants.TypeAction.STANDARD,
		"Un ordre DEFENSE coûte l'action STANDARD"
	)
	_egal(
		ActionsDeCombat.type_action_de_l_ordre({"type": "ATTENDRE"}), GameConstants.TypeAction.AUCUNE,
		"Un ordre ATTENDRE ne coûte rien"
	)
	_egal(
		ActionsDeCombat.type_action_de_l_ordre({"type": "CAPACITE", "capacite": cap_mineure}),
		GameConstants.TypeAction.MINEURE,
		"Un ordre CAPACITE lit le type de sa capacité"
	)
	_egal(
		ActionsDeCombat.type_action_de_l_ordre({
			"type": "CACHETTE", "type_action": cap_mineure.type_action,
		}),
		GameConstants.TypeAction.MINEURE,
		"Un ordre qui déclare son type_action l'emporte (aptitude « Se cacher » d'une autre action)"
	)

	_fin(nom)


## ==============================================================================
## 4. LE PLATEAU TACTIQUE
## ==============================================================================

func _prendre_la_main_tactique(ecran: Variant, heros: FicheEntite) -> void:
	ecran.unite_active = heros
	ecran.unite_ouverte = true
	ecran.deplacement_depense = 0.0
	ecran.deplacement_arme = false
	ActionsDeCombat.reinitialiser_le_tour(heros)


func test_le_plateau_tactique_depense_les_types_d_action() -> void:
	var nom := "Plateau tactique : réserves d'action, entrées payables, mouvement consommé"
	_debut(nom)

	var heros := _creature("Alpha", 60)
	heros.actions = 2
	heros.minor_actions = 1
	var cap_standard := _capacite("Sort standard", GameConstants.TypeAction.STANDARD)
	var cap_mineure := _capacite("Sort mineur", GameConstants.TypeAction.MINEURE)
	heros.capacites_innées.append(cap_standard)
	heros.capacites_innées.append(cap_mineure)
	var allie := _creature("Beta", 60)
	var monstre := _creature("Griffu", 40)

	var equipe := PartyData.new()
	equipe.membres = [heros, allie] as Array[FicheEntite]
	GameState.equipe_active = equipe
	var etage := DonjonEtage.new()
	etage.id_etage = "essai_economie_actions_tactique"
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]
	GameState.rencontre_en_cours = [
		{"fiche": monstre, "quantite": 1, "distance": GameConstants.Distance.CLOSE},
	] as Array[Dictionary]

	var ecran: Variant = (load(CHEMIN_COMBAT_TACTIQUE) as PackedScene).instantiate()
	ecran.graine_du_deploiement = 20261216
	add_child(ecran)
	await get_tree().process_frame

	_prendre_la_main_tactique(ecran, heros)
	var entrees := ActionsDeCombat.actions_possibles(heros)
	var entree_standard := _entree_de(entrees, cap_standard)
	var entree_mineure := _entree_de(entrees, cap_mineure)
	_verifier(not entree_standard.is_empty(), "Le sort standard est une entrée du plateau")
	_verifier(not entree_mineure.is_empty(), "Le sort mineur est une entrée du plateau")

	# Première action standard sur deux : la main reste ouverte.
	ecran._depenser_l_action(GameConstants.TypeAction.STANDARD)
	_egal(heros.actions_restantes, 1, "Première action standard dépensée sur deux")
	_verifier(not ecran.action_prise, "Il reste une action standard : la main n'est pas fermée")
	_verifier(
		ecran._entree_est_payable(heros, entree_standard),
		"Un sort standard reste payable tant qu'il reste une action standard"
	)

	# Seconde action standard : la main se ferme pour le STANDARD, pas pour la mineure.
	ecran._depenser_l_action(GameConstants.TypeAction.STANDARD)
	_egal(heros.actions_restantes, 0, "Les deux actions standard sont dépensées")
	_verifier(ecran.action_prise, "Plus d'action standard : `action_prise` est vrai")
	_verifier(
		not ecran._entree_est_payable(heros, entree_standard),
		"Le sort standard est grisé une fois la réserve à zéro"
	)
	_verifier(
		ecran._entree_est_payable(heros, entree_mineure),
		"Le sort MINEUR reste payable après l'action standard"
	)
	ecran._choisir_un_pouvoir(entree_mineure)
	_verifier(
		not ecran.pouvoir_choisi.is_empty()
			and ecran.pouvoir_choisi.get("capacite", null) == cap_mineure,
		"On peut armer un pouvoir mineur même l'action standard épuisée"
	)
	ecran._choisir_un_pouvoir(entree_standard)
	_verifier(
		ecran.pouvoir_choisi.get("capacite", null) == cap_mineure,
		"Un pouvoir standard ne s'arme plus quand sa réserve est épuisée : le choix mineur reste armé"
	)
	ecran._depenser_l_action(GameConstants.TypeAction.MINEURE)
	_egal(heros.minor_actions_restantes, 0, "L'action mineure se dépense dans sa propre réserve")
	_verifier(
		not ecran._entree_est_payable(heros, entree_mineure),
		"Le sort mineur est grisé une fois l'action mineure dépensée"
	)

	# Action gratuite : rien ne bouge.
	_prendre_la_main_tactique(ecran, heros)
	var avant_std := heros.actions_restantes
	var avant_min := heros.minor_actions_restantes
	ecran._depenser_l_action(GameConstants.TypeAction.AUCUNE)
	_egal(heros.actions_restantes, avant_std, "Une action gratuite ne touche pas l'action standard")
	_egal(heros.minor_actions_restantes, avant_min, "…ni la mineure")
	_verifier(not heros.mouvement_utilise, "…ni le mouvement")

	# Action de mouvement : consomme tout le déplacement du tour.
	_verifier(ecran._mouvement_du_tour_disponible(), "Le déplacement du tour est disponible au départ")
	ecran._depenser_l_action(GameConstants.TypeAction.MOUVEMENT)
	_verifier(heros.mouvement_utilise, "Une action de MOUVEMENT marque le mouvement utilisé")
	_verifier(not ecran._mouvement_du_tour_disponible(), "…et vide la réserve de déplacement du plateau")
	_verifier(
		not ecran._peut_payer_action(GameConstants.TypeAction.MOUVEMENT),
		"…une seconde action de MOUVEMENT est refusée ce tour-ci"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 5. LE COMBAT CLASSIQUE : PLANIFICATION MULTI-ORDRES
## ==============================================================================

func _monter_combat_classique(heros: Array[FicheEntite]) -> Dictionary:
	var temoin := _creature("Témoin", 600)
	GameState.rencontre_en_cours = [
		{"fiche": temoin, "quantite": 1, "distance": GameConstants.Distance.CLOSE}
	] as Array[Dictionary]
	GameState.etage_combat = null
	var equipe := PartyData.new()
	equipe.membres = heros
	GameState.equipe_active = equipe
	var ecran: Node = (load(CHEMIN_COMBAT_CLASSIQUE) as PackedScene).instantiate()
	add_child(ecran)
	_valider = true
	_valider_les_journaux(ecran)
	for _i in range(600):
		if is_instance_valid(ecran) and ecran.planification_ouverte:
			break
		await get_tree().process_frame
	_valider = false
	return {"ecran": ecran, "temoin": temoin}


func test_le_combat_classique_donne_deux_actions_standard() -> void:
	var nom := "Combat classique : deux actions standard, annulation, fin du tour et exécution des deux ordres"
	_debut(nom)

	var heros := _creature("Guerrier", 80)
	heros.actions = 2
	var autre := _creature("Mage", 60)
	var monde := await _monter_combat_classique([heros, autre] as Array[FicheEntite])
	var ecran: Node = monde["ecran"]
	_verifier(ecran.planification_ouverte, "La manche est ouverte")
	_egal(heros.actions_restantes, heros.actions, "La planification ouvre toutes les actions standard du héros")

	# Deux ordres standard acceptés, le héros reste actif entre les deux.
	ecran.enregistrer_ordre_joueur({"type": "DEFENSE"})
	_egal(heros.actions_restantes, heros.actions - 1, "Le premier ordre dépense une action standard")
	_egal(ecran.index_joueur_en_saisie, 0, "Le héros reste actif tant qu'il a une action à payer")
	_verifier(ecran.ordres_joueurs.has(heros), "Le premier ordre est dans ordres_joueurs")
	ecran.enregistrer_ordre_joueur({"type": "DEFENSE"})
	_egal(heros.actions_restantes, 0, "Le second ordre dépense la seconde action standard")
	_egal(
		(ecran.ordres_supplementaires.get(heros, []) as Array).size(), 1,
		"Le second ordre est gardé dans les ordres supplémentaires du héros"
	)
	_egal(ecran.index_joueur_en_saisie, 1, "Sans réserve, la main passe au héros suivant")

	# Annuler rend le SECOND ordre puis le PREMIER, avec les réserves qui suivent.
	ecran.annuler_dernier_ordre()
	_egal(ecran.index_joueur_en_saisie, 0, "Annuler le second ordre rend la main au héros")
	_egal(heros.actions_restantes, 1, "…et lui rend l'action standard payée par ce second ordre")
	_egal(
		(ecran.ordres_supplementaires.get(heros, []) as Array).size(), 0,
		"Le second ordre est retiré des ordres supplémentaires"
	)
	_verifier(ecran.ordres_joueurs.has(heros), "Le premier ordre reste posé")
	ecran.annuler_dernier_ordre()
	_egal(heros.actions_restantes, heros.actions, "Annuler le premier ordre rend toutes les actions")
	_verifier(not ecran.ordres_joueurs.has(heros), "Plus aucun ordre pour ce héros")
	_verifier(ecran.decision_de_fuite_ouverte, "La manche rouverte rend la décision de fuite")

	# Fin du tour : un ordre gratuit ATTENDRE, qui ne consomme rien et passe la main.
	ecran._on_btn_fin_de_tour_pressed()
	_egal(ecran.index_joueur_en_saisie, 1, "« Fin du tour » passe au héros suivant")
	_egal(
		ecran.ordres_joueurs.get(heros, {}).get("type", ""), ActionsDeCombat.ATTENDRE,
		"…en inscrivant un ordre ATTENDRE gratuit pour le héros"
	)
	_egal(heros.actions_restantes, heros.actions, "« Fin du tour » ne consomme aucune action")
	ecran.annuler_dernier_ordre()
	_egal(ecran.index_joueur_en_saisie, 0, "Annuler « Fin du tour » rend la main au héros")
	_verifier(not ecran.ordres_joueurs.has(heros), "…et retire son ordre ATTENDRE")

	# Les deux ordres standard sont joués tous les deux à l'exécution.
	ecran.enregistrer_ordre_joueur({"type": "DEFENSE"})
	ecran.enregistrer_ordre_joueur({"type": "DEFENSE"})
	var journal_avant: String = ecran.rich_log.get_parsed_text()
	_valider = true
	_valider_les_journaux(ecran)
	await ecran._resoudre_action_joueur(heros)
	_valider = false
	var journal_apres: String = ecran.rich_log.get_parsed_text()
	_egal(
		_mentions(journal_apres, "se met en posture défensive")
			- _mentions(journal_avant, "se met en posture défensive"),
		2,
		"Les deux ordres DEFENSE sont résolus l'un après l'autre à l'exécution"
	)
	_egal(heros.actions_restantes, 0, "…et les deux actions standard sont bien payées")

	ecran.queue_free()
	_fin(nom)


func test_le_combat_classique_paie_mineure_gratuite_et_mouvement() -> void:
	var nom := "Combat classique : une capacité mineure, gratuite ou de mouvement se paie dans sa propre réserve"
	_debut(nom)

	var heros := _creature("Tacticien", 80)
	heros.actions = 1
	heros.minor_actions = 1
	var cap_mineure := _capacite("Sort mineur", GameConstants.TypeAction.MINEURE)
	var cap_gratuite := _capacite("Sort gratuit", GameConstants.TypeAction.AUCUNE)
	var cap_mouvement := _capacite("Sort de mouvement", GameConstants.TypeAction.MOUVEMENT)
	heros.capacites_innées.append(cap_mineure)
	heros.capacites_innées.append(cap_gratuite)
	heros.capacites_innées.append(cap_mouvement)
	var autre := _creature("Mage", 60)
	var monde := await _monter_combat_classique([heros, autre] as Array[FicheEntite])
	var ecran: Node = monde["ecran"]

	# L'action standard part, mais une capacité mineure reste payable : le héros garde la main.
	ecran.enregistrer_ordre_joueur({"type": "DEFENSE"})
	_egal(heros.actions_restantes, 0, "L'ordre standard a dépensé l'action standard")
	_egal(ecran.index_joueur_en_saisie, 0, "Le héros reste actif : une capacité mineure lui reste payable")
	_egal(heros.minor_actions_restantes, heros.minor_actions, "…sans avoir touché à sa réserve mineure")

	# Une seconde action standard est refusée, et rien n'est inscrit.
	var ordres_avant: int = (ecran.ordres_supplementaires.get(heros, []) as Array).size()
	ecran.enregistrer_ordre_joueur({"type": "ATTAQUE"})
	_egal(
		(ecran.ordres_supplementaires.get(heros, []) as Array).size(), ordres_avant,
		"Une seconde action standard est refusée quand la réserve est vide"
	)

	# La capacité gratuite ne coûte rien.
	ecran.enregistrer_ordre_joueur({"type": "CAPACITE", "capacite": cap_gratuite})
	_egal(heros.actions_restantes, 0, "Une capacité gratuite ne rend pas l'action standard")
	_egal(heros.minor_actions_restantes, heros.minor_actions, "…ni n'entame l'action mineure")
	_egal(ecran.index_joueur_en_saisie, 0, "Il reste la capacité mineure : le héros garde la main")

	# La capacité mineure se paie dans sa propre réserve.
	ecran.enregistrer_ordre_joueur({"type": "CAPACITE", "capacite": cap_mineure})
	_egal(heros.minor_actions_restantes, 0, "La capacité mineure a dépensé l'action mineure")
	_egal(heros.actions_restantes, 0, "…toujours sans toucher à l'action standard")
	_egal(ecran.index_joueur_en_saisie, 0, "La capacité de mouvement reste payable")

	# La capacité de mouvement consomme le déplacement du tour, une seule fois.
	ecran.enregistrer_ordre_joueur({"type": "CAPACITE", "capacite": cap_mouvement})
	_verifier(heros.mouvement_utilise, "La capacité de MOUVEMENT marque le déplacement utilisé")
	_egal(ecran.index_joueur_en_saisie, 0, "La capacité gratuite reste payable : c'est « Fin du tour » qui décide du départ")

	# Annuler le dernier ordre (mouvement) rend le mouvement, pas les autres réserves.
	ecran.annuler_dernier_ordre()
	_verifier(not heros.mouvement_utilise, "Annuler l'ordre de mouvement rend son déplacement au héros")
	_egal(heros.actions_restantes, 0, "…les autres ordres restent payés")
	_egal(heros.minor_actions_restantes, 0, "…y compris l'action mineure")

	# Une capacité de MOUVEMENT est refusée une seconde fois tant que le déplacement est pris.
	ecran.enregistrer_ordre_joueur({"type": "CAPACITE", "capacite": cap_mouvement})
	_verifier(heros.mouvement_utilise, "Le déplacement est de nouveau consommé")
	var ordres_avant_refus: int = (ecran.ordres_supplementaires.get(heros, []) as Array).size()
	ecran.enregistrer_ordre_joueur({"type": "CAPACITE", "capacite": cap_mouvement})
	_egal(
		(ecran.ordres_supplementaires.get(heros, []) as Array).size(), ordres_avant_refus,
		"Un second ordre de MOUVEMENT est refusé dans le même tour"
	)

	ecran.queue_free()
	_fin(nom)


## ==============================================================================
## 6. LES RÉSERVES D'ACTION SONT DES CIBLES D'EFFET
## ==============================================================================

func test_les_reserves_d_actions_sont_des_cibles_d_effet() -> void:
	var nom := "Un BOOST/CURSE sur ACTIONS/ACTIONS_MINEURES change vraiment les réserves du tour"
	_debut(nom)

	# Les deux cibles existent dans l'énumération et portent un nom lisible, distinct de l'ancien repli.
	var nom_actions := GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.ACTIONS)
	var nom_mineures := GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.ACTIONS_MINEURES)
	_verifier(not nom_actions.is_empty() and nom_actions != "?", "ACTIONS a un nom français")
	_verifier(not nom_mineures.is_empty() and nom_mineures != "?", "ACTIONS_MINEURES a un nom français")
	_verifier(nom_actions != nom_mineures, "Les deux cibles ont des libellés différents")

	var fiche := _creature("Sujet")
	fiche.actions = 2
	fiche.minor_actions = 2
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_egal(fiche.get_actions_max_totales(), fiche.actions, "Sans effet, le total standard est la base")
	_egal(
		fiche.get_actions_mineures_max_totales(), fiche.minor_actions,
		"Sans effet, le total mineur est la base"
	)

	# --- BOOST sur ACTIONS : +1 action standard, sans toucher aux actions mineures ---
	var hate := EffetCapacite.new()
	hate.type = GameConstants.Effect.BOOST
	hate.cible_stat = GameConstants.EffectTarget.ACTIONS
	hate.formule = "1"
	hate.duree_type = GameConstants.EffectDuration.ROUNDS
	hate.duree_tours = 3
	fiche.ajouter_etat("Hâte", hate, 1, 3)
	_egal(fiche.get_actions_max_totales(), fiche.actions + 1, "Le BOOST ajoute une action au total")
	_egal(
		fiche.get_stat_totale("actions"), fiche.actions + 1,
		"…et la statistique « actions » le lit aussi"
	)
	_egal(
		fiche.get_actions_mineures_max_totales(), fiche.minor_actions,
		"Le BOOST sur ACTIONS ne touche pas aux actions mineures"
	)
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_egal(fiche.actions_restantes, fiche.actions + 1, "Le tour ouvre le total augmenté")
	for i in range(fiche.actions + 1):
		_verifier(
			ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true),
			"L'action standard %d du total augmenté est payable" % (i + 1)
		)
		ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true)
	_egal(fiche.actions_restantes, 0, "Le total augmenté se dépense entièrement")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.STANDARD, true),
		"…et pas une de plus"
	)
	_egal(
		fiche.minor_actions_restantes, fiche.minor_actions,
		"Les actions mineures du tour n'ont pas bougé"
	)

	# --- CURSE sur ACTIONS_MINEURES : -1 action mineure, sans toucher au standard ---
	var malefice := EffetCapacite.new()
	malefice.type = GameConstants.Effect.CURSE
	malefice.cible_stat = GameConstants.EffectTarget.ACTIONS_MINEURES
	malefice.formule = "1"
	malefice.duree_type = GameConstants.EffectDuration.ROUNDS
	malefice.duree_tours = 3
	fiche.ajouter_etat("Maléfice", malefice, 1, 3)
	_egal(
		fiche.get_actions_mineures_max_totales(), fiche.minor_actions - 1,
		"Le CURSE retire une action mineure au total"
	)
	_egal(
		fiche.get_actions_max_totales(), fiche.actions + 1,
		"…sans toucher au total des actions standard"
	)
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_egal(
		fiche.minor_actions_restantes, fiche.minor_actions - 1,
		"Le tour n'ouvre que les actions mineures restantes"
	)
	for i in range(fiche.minor_actions - 1):
		_verifier(
			ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true),
			"L'action mineure %d restante est payable" % (i + 1)
		)
		ActionsDeCombat.payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true)
	_egal(fiche.minor_actions_restantes, 0, "Les actions mineures restantes sont consommées")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true),
		"…et l'action retirée n'est pas payable"
	)

	# --- Un malus plus fort que la base laisse ZÉRO, jamais un négatif ---
	var epuisement := EffetCapacite.new()
	epuisement.type = GameConstants.Effect.CURSE
	epuisement.cible_stat = GameConstants.EffectTarget.ACTIONS_MINEURES
	epuisement.formule = "10"
	epuisement.duree_type = GameConstants.EffectDuration.ROUNDS
	epuisement.duree_tours = 3
	fiche.ajouter_etat("Épuisement", epuisement, 10, 3)
	_egal(fiche.get_actions_mineures_max_totales(), 0, "Un malus plus fort que la base tombe à zéro")
	ActionsDeCombat.reinitialiser_le_tour(fiche)
	_egal(fiche.minor_actions_restantes, 0, "…et le tour n'ouvre aucune action mineure")
	_verifier(
		not ActionsDeCombat.peut_payer_l_action(fiche, GameConstants.TypeAction.MINEURE, true),
		"…aucune action mineure n'est payable"
	)

	# --- Retirer les états rend la base intacte ---
	fiche.etats_actifs.clear()
	_egal(fiche.get_actions_max_totales(), fiche.actions, "Sans état, le total standard revient à la base")
	_egal(
		fiche.get_actions_mineures_max_totales(), fiche.minor_actions,
		"Sans état, le total mineur revient à la base"
	)

	_fin(nom)


## ==============================================================================
## 7. LES SORTS DU COMPENDIUM À ACTION BONUS
## ==============================================================================

## Les sorts de 5e, dans les deux dossiers du compendium (même partage que les monstres : l'import écrit dans
## `d20_custom`, l'auteur corrige dans `d20_edited`).
func _sorts_du_compendium() -> PackedStringArray:
	var trouve := PackedStringArray()
	for dossier in [
		"res://Resources/Spells/d20_custom",
		"res://Resources/Spells/d20_edited",
	]:
		var d := DirAccess.open(dossier)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".tres"):
				trouve.append("%s/%s" % [dossier, f])
	return trouve


## ⚠️ AUCUN SORT N'EST NOMMÉ ICI : on parcourt le compendium et c'est le TEMPS D'INCANTATION écrit dans sa
## description qui décide. Un sort « Incantation : 1 bonus action » doit coûter une action MINEURE ; un autre
## sort ne doit pas avoir été basculé par erreur.
func test_les_sorts_a_action_bonus_coutent_une_action_mineure() -> void:
	var nom := "Les sorts du compendium dont l'incantation est « 1 bonus action » coûtent une action MINEURE"
	_debut(nom)

	var parcourus := 0
	var bonus := 0
	for chemin in _sorts_du_compendium():
		var texte := FileAccess.get_file_as_string(chemin)
		if texte.is_empty():
			continue
		parcourus += 1
		var est_bonus := texte.contains("Incantation : 1 bonus action")
		var declare_mineure := texte.contains("\ntype_action = 2\n")
		if est_bonus or declare_mineure:
			_egal(
				declare_mineure, est_bonus,
				"%s : seule une incantation « 1 bonus action » doit porter type_action = 2" % chemin
			)
			var sort := load(chemin) as FicheCapacite
			if sort == null:
				echecs.append("%s : le sort ne se charge pas" % chemin)
				continue
			if est_bonus:
				_egal(
					sort.type_action, GameConstants.TypeAction.MINEURE,
					"%s : une incantation bonus action se charge en action MINEURE" % chemin
				)
				bonus += 1
			else:
				_egal(
					sort.type_action, GameConstants.TypeAction.STANDARD,
					"%s : un sort sans incantation bonus action reste STANDARD" % chemin
				)
	_verifier(parcourus > 0, "Le compendium des sorts a bien été parcouru")
	_fin(nom)
