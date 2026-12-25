extends Node

## ⭐⭐⭐ LES MARQUES D'UN LANCEMENT SUR L'ÉTAT QU'IL POSE (demande de l'auteur, 25 déc. 2026 : « il faudrait
## déjà deux choses pour permettre cela : que le lancé d'un effet soit "marqué" du niveau de son lanceur et
## qu'il porte aussi le niveau du slot avec lequel il a été lancé »).
##
## Deux marques voyagent donc avec chaque entrée d'état : `niveau_lanceur` (qui a lancé) et `niveau_slot`
## (l'emplacement dépensé). Elles ne décident de RIEN aujourd'hui — elles attendent la levée sélective
## (3e : le niveau du lanceur du dispel contre 10 + le niveau du lanceur de l'effet ; 5e : l'emplacement du
## dispel contre celui de l'effet, avec le surclassement).
##
## ⚠️⚠️ CE QU'ON ÉPROUVE EST LE MÉCANISME, ET RIEN D'AUTRE : que les marques ARRIVENT sur l'entrée quand un
## lanceur les donne, qu'elles RESTENT aux sentinelles du monde (0 = personne, -1 = aucun emplacement) quand
## personne ne les donne, que l'emplacement AU-DESSUS compte, et qu'elles survivent à une sauvegarde.
##
## ⚠️ L'ESSENTIEL EST LA SENTINELLE -1 : un pouvoir à usage journalier n'a pas d'emplacement, un TOUR DE MAGIE
## en a un de niveau 0, et une dalle n'a pas de lanceur du tout. Confondre les trois ferait dire n'importe quoi
## à la future règle de levée.

var echecs: Array[String] = []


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


## Une cible vivante : un état ne se pose que sur un vivant.
func _une_cible() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin"
	fiche.pv_max = 40
	fiche.pv_actuels = 40
	return fiche


## Un renfort qui TIENT : un effet sans durée ne pose aucun état, et ne prouverait donc rien.
func _un_renfort() -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.ATTAQUE
	effet.formule = "2"
	effet.duree_type = GameConstants.EffectDuration.ROUNDS
	effet.duree_tours = 3
	return effet


## Un lanceur du niveau voulu, et la capacité qu'il lance — par défaut un sort qui coûte un emplacement.
func _un_lanceur(niveau: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Lanceuse"
	perso.level = niveau
	perso.pv_max = 30
	perso.pv_actuels = 30
	return perso


func _une_capacite(cout: GameConstants.AbilityCost, niveau_d_emplacement: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Renfort d'essai"
	cap.cost = cout
	cap.niveau_slot = niveau_d_emplacement
	return cap


## Le lancement, par la porte du combat : `ApplicationEffets.appliquer` avec un lanceur et sa capacité, et
## l'emplacement éventuellement surclassé. C'est le chemin réel d'un sort, sans monter un combat.
func _lancer(cible: FicheEntite, lanceur: FicheEntite, capacite: FicheCapacite,
		slots_en_plus: int = 0) -> void:
	var effets: Array[EffetCapacite] = [_un_renfort()]
	var cibles: Array[FicheEntite] = [cible]
	ApplicationEffets.appliquer(
		effets, cibles, null, false, 0, "", capacite.nom,
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE,
		0, lanceur, slots_en_plus, cibles, capacite)


func _les_marques(fiche: FicheEntite) -> Dictionary:
	if fiche.etats_actifs.is_empty():
		return {}
	var entree: Dictionary = fiche.etats_actifs[0]
	return {
		"niveau_lanceur": int(entree.get("niveau_lanceur", -999)),
		"niveau_slot": int(entree.get("niveau_slot", -999)),
	}


## ==============================================================================
## 1. UN LANCEMENT MARQUE L'ÉTAT
## ==============================================================================

func test_un_lancement_marque_l_etat_qu_il_pose() -> void:
	_debut("Un sort lancé marque l'état du niveau de son lanceur et de son emplacement")
	var cible := _une_cible()
	var lanceur := _un_lanceur(7)
	_lancer(cible, lanceur, _une_capacite(GameConstants.AbilityCost.SLOT, 3))

	_egal(cible.etats_actifs.size(), 1, "Le renfort s'est posé en un état")
	var marques := _les_marques(cible)
	_egal(marques.get("niveau_lanceur"), 7, "…marqué du niveau du LANCEUR")
	_egal(marques.get("niveau_slot"), 3, "…et de l'emplacement dépensé")
	_fin("Un sort lancé marque l'état du niveau de son lanceur et de son emplacement")


## ⭐⭐ LE SURCLASSEMENT (le « upscale » du 5e) : l'emplacement dépensé n'est pas celui du sort, c'est celui
## qu'on a mis au-dessus. C'est exactement ce que la règle du 5e compare, et le marquage le porte déjà.
func test_un_emplacement_surclasse_compte() -> void:
	_debut("Un emplacement surclassé compte dans la marque")
	var cible := _une_cible()
	var lanceur := _un_lanceur(7)
	_lancer(cible, lanceur, _une_capacite(GameConstants.AbilityCost.SLOT, 3), 2)

	_egal(_les_marques(cible).get("niveau_slot"), 5,
		"Un sort de niveau 3 lancé avec deux emplacements au-dessus marque 5")
	_fin("Un emplacement surclassé compte dans la marque")


func test_un_pouvoir_sans_emplacement_n_en_marque_aucun() -> void:
	_debut("Un pouvoir sans emplacement marque son lanceur, et aucun emplacement")
	var cible := _une_cible()
	var lanceur := _un_lanceur(7)
	_lancer(cible, lanceur, _une_capacite(GameConstants.AbilityCost.ATWILL, 1))

	var marques := _les_marques(cible)
	_egal(marques.get("niveau_lanceur"), 7, "Le lanceur est là")
	_egal(marques.get("niveau_slot"), -1,
		"…et l'emplacement vaut -1 : « aucun », pas « zéro », qui est celui d'un tour de magie")
	_fin("Un pouvoir sans emplacement marque son lanceur, et aucun emplacement")


## ==============================================================================
## 2. QUI N'A PAS DE LANCEUR NE MARQUE RIEN
## ==============================================================================

## Un autel qui purifie, une dalle empoisonnée, une potion : le monde agit, mais PERSONNE ne lance. Les deux
## sentinelles le disent — c'est ce que la future levée lira pour savoir qu'elle n'a aucun niveau à opposer.
func test_un_effet_du_monde_ne_marque_rien() -> void:
	_debut("Un effet qui ne vient de personne ne marque ni lanceur ni emplacement")
	var cible := _une_cible()
	var effets: Array[EffetCapacite] = [_un_renfort()]
	var cibles: Array[FicheEntite] = [cible]
	ApplicationEffets.appliquer(
		effets, cibles, null, false, 0, "", "Statue bénie",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE)

	_egal(cible.etats_actifs.size(), 1, "La statue a bien posé son renfort")
	var marques := _les_marques(cible)
	_egal(marques.get("niveau_lanceur"), 0, "…sans lanceur (0 = personne)")
	_egal(marques.get("niveau_slot"), -1, "…et sans emplacement")
	_fin("Un effet qui ne vient de personne ne marque ni lanceur ni emplacement")


## ==============================================================================
## 3. LE CAMP, ET LA TRAVERSÉE D'UNE SAUVEGARDE
## ==============================================================================

func test_un_lancement_du_camp_est_marque_et_survit_a_la_sauvegarde() -> void:
	_debut("Un renfort lancé au camp est marqué, et le reste après une sauvegarde")
	var cible := _une_cible()
	# La porte ELLE-MÊME que LancementsDeCamp appelle (voir Appliquer_effet_hors_combat).
	cible.appliquer_effet_hors_combat(_un_renfort(), "Bénédiction du camp", 5, 2)

	var marques := _les_marques(cible)
	_egal(marques.get("niveau_lanceur"), 5, "Le renfort du camp porte le niveau de son lanceur")
	_egal(marques.get("niveau_slot"), 2, "…et l'emplacement dépensé")

	# LA TRAVERSÉE : on enregistre les états, on les repose sur une fiche NEUVE, exactement comme GameState.
	cible.synchroniser_etats()
	var rechargee := _une_cible()
	rechargee.etats_sauvegardes.assign(cible.etats_sauvegardes)
	var restaures := rechargee.restaurer_etats()
	_verifier(restaures > 0, "Au moins un état a été reconstruit")
	var marques_apres := _les_marques(rechargee)
	_egal(marques_apres.get("niveau_lanceur"), 5,
		"⚠️ Le niveau du lanceur a traversé la sauvegarde (sans quoi la levée n'aurait plus rien à comparer)")
	_egal(marques_apres.get("niveau_slot"), 2, "…et l'emplacement aussi")
	_fin("Un renfort lancé au camp est marqué, et le reste après une sauvegarde")


## ==============================================================================
## 4. LES ÉTATS DU CATALOGUE, ET LA PLUS FORTE DES APPLICATIONS
## ==============================================================================

## ⭐⭐ MÊME RÈGLE QUE LA FORCE (voir `appliquer_statut`) : un état NON CUMULABLE ne garde que l'instance la
## plus forte — et c'est donc LE SIEN de lanceur qui doit rester. Une réapplication plus faible ne doit pas
## changer qui a lancé l'état qui pèse.
func test_la_plus_forte_des_applications_garde_son_lanceur() -> void:
	_debut("Un état réappliqué plus faiblement garde le lanceur de l'instance la plus forte")
	var statut := _un_statut_non_cumulable()
	if statut == null:
		_fin("Un état réappliqué plus faiblement garde le lanceur de l'instance la plus forte")
		return
	var cible := _une_cible()
	# D'ABORD la plus forte (niveau 3, lanceur 9, emplacement 4)…
	cible.appliquer_statut(statut.id, 5, "Première", null, false, 3, false, 9, 4)
	# …PUIS une plus faible (niveau 1, lanceur 4, emplacement 1).
	cible.appliquer_statut(statut.id, 5, "Seconde", null, false, 1, false, 4, 1)

	# ⚠️ ON NE COMPTE PAS LES ENTRÉES : un état du catalogue en pose UNE PAR EFFET (« un effet = une entrée »,
	# mesuré : l'état pris ici en porte trois). Ce qu'on vérifie, c'est que TOUTES celles de cet état-là
	# portent les marques de la plus forte des applications — le mécanisme, jamais la forme d'une donnée.
	var rencontrees := 0
	for entree in cible.etats_actifs:
		if str(entree.get("statut", "")) != statut.id:
			continue
		rencontrees += 1
		_egal(int(entree.get("niveau_lanceur", -999)), 9,
			"…l'entrée porte le lanceur de la plus FORTE des applications")
		_egal(int(entree.get("niveau_slot", -999)), 4, "…avec son emplacement")
	_verifier(rencontrees > 0, "L'état est bien posé sur la cible (%d entrée(s))" % rencontrees)
	_fin("Un état réappliqué plus faiblement garde le lanceur de l'instance la plus forte")


## Un état du CATALOGUE non cumulable, trouvé PAR SA PROPRIÉTÉ — jamais par son identifiant : le jour où
## l'auteur en ajoute, retire ou renomme un, cet essai suit tout seul.
func _un_statut_non_cumulable() -> Statut:
	for etat in Statuts.get_tous():
		if etat != null and not etat.cumulable and not etat.effets.is_empty() and not etat.reserve_aux_morts:
			return etat
	return null
