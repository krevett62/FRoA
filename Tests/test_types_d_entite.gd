extends Node

## ⭐⭐⭐⭐⭐ LES TYPES D'ENTITÉ ET LE CIBLAGE PAR TYPE (12 janv. 2027) :
## `FicheEntite.type_entite` (humanoïde par défaut) et `targettype` sur les capacités et les effets (`ALL` par
## défaut). Le MÉCANISME seul est éprouvé : un effet typé ne touche que le bon type, une capacité typée ne prend
## que les cibles de son type, `ALL` ne change rien, et le ciblage de l'IA / du camp / hors combat lit la même
## règle. ⭐ Pour un `BOOST`/`CURSE`, le `targettype` précis n'est PAS un filtre de cible : c'est une condition
## « bonus/malus contre ce type », lue au moment du coup.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les fiches, effets et capacités sont montés ici, et les défauts
## sont lus sur les classes du moteur. Aucun fichier n'est ouvert ni enregistré.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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


func _une_entite(nom: String, type_entite: GameConstants.TypeEntite, pv: int = 50) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.type_entite = type_entite
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	fiche.portee = 1
	return fiche


func _un_effet(
	type: GameConstants.Effect,
	cible_stat: GameConstants.EffectTarget,
	formule: String,
	targettype: GameConstants.TypeEntite = GameConstants.TypeEntite.ALL
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	effet.targettype = targettype
	return effet


func _une_capacite(nom: String, targettype: GameConstants.TypeEntite,
		cible: GameConstants.Target = GameConstants.Target.ENEMY) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = cible
	cap.portee = GameConstants.Distance.LONG
	cap.targettype = targettype
	return cap


func _phrase_contient(phrases: Array, mot: String) -> bool:
	for phrase in phrases:
		if str(phrase).contains(mot):
			return true
	return false


## ==============================================================================
## 1. LES DÉFAUTS ET L'ÉNUMÉRÉ
## ==============================================================================

func test_les_defauts_et_les_noms_des_types_d_entite() -> void:
	var nom := "Les défauts sont humanoïde pour une entité et ALL pour les capacités et effets"
	_debut(nom)

	var entite := FicheEntite.new()
	var capacite := FicheCapacite.new()
	var effet := EffetCapacite.new()
	_egal(entite.type_entite, GameConstants.TypeEntite.HUMANOIDE, "Une entité neuve est un humanoïde")
	_egal(capacite.targettype, GameConstants.TypeEntite.ALL, "Une capacité neuve prend tous les types")
	_egal(effet.targettype, GameConstants.TypeEntite.ALL, "Un effet neuf prend tous les types")

	for type_entite in GameConstants.TypeEntite.values():
		var libelle := GameConstants.get_nom_type_entite(type_entite)
		_verifier(not libelle.is_empty(), "Le type %d a un nom lisible" % int(type_entite))
		_verifier(libelle != "Inconnu", "Le type %d n'est pas un nom inconnu" % int(type_entite))
	_egal(
		GameConstants.NOMS_TYPES_ENTITES.size(), GameConstants.TypeEntite.keys().size(),
		"Chaque valeur de l'énuméré a son nom dans la table"
	)

	# La règle unique d'appariement : ALL d'un côté laisse passer, sinon il faut le même type.
	_verifier(
		GameConstants.type_entite_correspond(
			GameConstants.TypeEntite.ALL, GameConstants.TypeEntite.MORT_VIVANT
		),
		"ALL visé prend tous les types"
	)
	_verifier(
		GameConstants.type_entite_correspond(
			GameConstants.TypeEntite.MORT_VIVANT, GameConstants.TypeEntite.ALL
		),
		"Une entité ALL répond à tous les types visés"
	)
	_verifier(
		GameConstants.type_entite_correspond(
			GameConstants.TypeEntite.MORT_VIVANT, GameConstants.TypeEntite.MORT_VIVANT
		),
		"Un type précis correspond à lui-même"
	)
	_verifier(
		not GameConstants.type_entite_correspond(
			GameConstants.TypeEntite.MORT_VIVANT, GameConstants.TypeEntite.HUMANOIDE
		),
		"Deux types différents ne se correspondent pas"
	)
	_verifier(
		entite.est_du_type_entite(GameConstants.TypeEntite.HUMANOIDE)
		and not entite.est_du_type_entite(GameConstants.TypeEntite.MORT_VIVANT),
		"L'entité neuve est humanoïde et pas mort-vivante"
	)

	_fin(nom)


## ==============================================================================
## 2. UN EFFET TYPÉ NE TOUCHE QUE SON TYPE
## ==============================================================================

func test_un_effet_type_ne_touche_que_son_type_et_all_touche_tout_le_monde() -> void:
	var nom := "Un effet targettype MORT_VIVANT ne touche que le mort-vivant, et ALL garde tout le monde"
	_debut(nom)

	var regles: ReglesCombat = GameState.get_regles()
	var mort := _une_entite("Le mort-vivant", GameConstants.TypeEntite.MORT_VIVANT)
	var humain := _une_entite("L'humain", GameConstants.TypeEntite.HUMANOIDE)
	var effets: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7",
			GameConstants.TypeEntite.MORT_VIVANT)
	]
	var cibles: Array[FicheEntite] = [mort, humain]
	var rendu := ApplicationEffets.appliquer_et_rendre(
		effets, cibles, regles, false, 0, "", "Trait de l'essai"
	)

	_egal(mort.pv_actuels, 43, "Le mort-vivant encaisse les 7 dégâts")
	_egal(humain.pv_actuels, 50, "L'humain, d'un autre type, ne subit rien")
	_egal(rendu.lignes.size(), 2, "Une ligne par couple (effet, cible), refus de type compris")
	_verifier(
		_phrase_contient(rendu.phrases, "Mort-vivant"),
		"Le journal nomme le type visé sur la cible écartée"
	)

	# Même effet laissé à sa valeur par défaut : ALL laisse passer les deux.
	var mort_deux := _une_entite("Second mort-vivant", GameConstants.TypeEntite.MORT_VIVANT)
	var humain_deux := _une_entite("Second humain", GameConstants.TypeEntite.HUMANOIDE)
	var effets_tous: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "4")
	]
	var cibles_tous: Array[FicheEntite] = [mort_deux, humain_deux]
	ApplicationEffets.appliquer_et_rendre(
		effets_tous, cibles_tous, regles, false, 0, "", "Frappe de l'essai"
	)
	_egal(mort_deux.pv_actuels, 46, "Un effet ALL touche le mort-vivant")
	_egal(humain_deux.pv_actuels, 46, "Un effet ALL touche aussi l'humain")

	_fin(nom)


## ==============================================================================
## 3. UNE CAPACITÉ TYPÉE NE PREND QUE SON TYPE
## ==============================================================================

func test_une_capacite_typee_ne_prend_que_son_type() -> void:
	var nom := "Une capacité targettype MORT_VIVANT refuse l'humain sans rien payer ni blesser, et prend le mort-vivant"
	_debut(nom)

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _une_entite("Le lanceur", GameConstants.TypeEntite.HUMANOIDE)
	var humain := _une_entite("L'humain", GameConstants.TypeEntite.HUMANOIDE)
	var mort := _une_entite("Le mort-vivant", GameConstants.TypeEntite.MORT_VIVANT)
	var cap := _une_capacite("Sentence de l'essai", GameConstants.TypeEntite.MORT_VIVANT)
	cap.effets.append(_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "9"))
	var effets_de_la_capacite: Array[EffetCapacite] = [cap.effets[0]]

	var refus := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [humain] as Array[FicheEntite])
	_verifier(not bool(refus["valide"]), "Une cible d'un autre type est refusée")
	_egal(humain.pv_actuels, 50, "…et elle n'encaisse rien")
	_egal(effets_de_la_capacite.size(), 1, "La capacité porte bien son effet monté à la main")

	var ok := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [mort] as Array[FicheEntite])
	_verifier(bool(ok["valide"]), "La cible du bon type est acceptée")
	_egal(mort.pv_actuels, 41, "…et elle encaisse les 9 dégâts")

	# Le ciblage de l'IA lit la même règle : un pouvoir typé ne « répond » pas sur un autre type.
	_verifier(
		not regles.la_cible_repond_au_pouvoir(lanceur, cap, humain),
		"L'IA ne voit pas l'humain comme une cible répondant au pouvoir"
	)
	_verifier(
		regles.la_cible_repond_au_pouvoir(lanceur, cap, mort),
		"…et voit le mort-vivant comme une cible valable"
	)

	_fin(nom)


## ==============================================================================
## 4. BOOST/CURSE À TYPE PRÉCIS : UNE CONDITION « CONTRE CE TYPE »
## ==============================================================================

func test_un_boost_ou_une_malediction_a_targettype_est_une_condition_contre_ce_type() -> void:
	var nom := "Un BOOST/CURSE à targettype précis s'applique à son porteur et ne compte que contre le type visé"
	_debut(nom)

	var regles: ReglesCombat = GameState.get_regles()
	var porteur := _une_entite("Le porteur", GameConstants.TypeEntite.HUMANOIDE)
	var humain := _une_entite("L'humain", GameConstants.TypeEntite.HUMANOIDE)
	var mort := _une_entite("Le mort-vivant", GameConstants.TypeEntite.MORT_VIVANT)
	var autre_mort := _une_entite("L'autre mort-vivant", GameConstants.TypeEntite.MORT_VIVANT)

	# Un renfort de CA contre les morts-vivants se pose sur un humanoïde : il n'est PAS filtré par son type.
	var boost := _un_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2",
		GameConstants.TypeEntite.MORT_VIVANT)
	boost.duree_type = GameConstants.EffectDuration.ROUNDS
	boost.duree_tours = 10
	var avant_ca := porteur.get_stat_totale("classe_armure")
	ApplicationEffets.appliquer_et_rendre(
		[boost] as Array[EffetCapacite], [porteur] as Array[FicheEntite], regles, false, 0, "",
		"Protection de l'essai"
	)
	_egal(porteur.get_stat_totale("classe_armure"), avant_ca,
		"Le bonus conditionnel ne compte pas dans la CA générale")
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(mort, porteur), GameConstants.EffectTarget.AC),
		2, "Il compte quand un mort-vivant attaque le porteur"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(humain, porteur), GameConstants.EffectTarget.AC),
		0, "Il ne compte pas quand un humanoïde attaque le porteur"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(autre_mort, porteur), GameConstants.EffectTarget.AC),
		2, "Un autre mort-vivant le retrouve aussi"
	)

	# Une malédiction contre les humanoïdes se pose sur un mort-vivant et ne pénalise ses attaques que contre eux.
	var curse := _un_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ATTAQUE, "2",
		GameConstants.TypeEntite.HUMANOIDE)
	curse.duree_type = GameConstants.EffectDuration.ROUNDS
	curse.duree_tours = 10
	ApplicationEffets.appliquer_et_rendre(
		[curse] as Array[EffetCapacite], [mort] as Array[FicheEntite], regles, false, 0, "",
		"Malédiction de l'essai"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(mort, humain), GameConstants.EffectTarget.ATTAQUE),
		-2, "Le malus compte quand le porteur attaque un humanoïde"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(mort, autre_mort), GameConstants.EffectTarget.ATTAQUE),
		0, "Il ne compte pas quand le porteur attaque un mort-vivant"
	)

	_fin(nom)


## ==============================================================================
## 5. LE CAMP ET L'APPLICATION HORS COMBAT LISENT AUSSI LE TYPE
## ==============================================================================

func test_le_camp_filtre_les_cibles_et_l_effet_hors_combat_respecte_le_type() -> void:
	var nom := "Le camp ne propose que les membres du type visé et l'effet hors combat ne touche pas les autres"
	_debut(nom)

	var lanceur := _une_entite("Le prêtre", GameConstants.TypeEntite.HUMANOIDE)
	var humain := _une_entite("L'humain blessé", GameConstants.TypeEntite.HUMANOIDE)
	var mort := _une_entite("Le mort-vivant blessé", GameConstants.TypeEntite.MORT_VIVANT)
	humain.pv_actuels = 25
	mort.pv_actuels = 25

	var cap := _une_capacite("Repos des morts", GameConstants.TypeEntite.MORT_VIVANT,
		GameConstants.Target.ALL_ALLY)
	cap.effets.append(
		_un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "10")
	)
	var membres: Array[FicheEntite] = [humain, mort]
	var lancements := LancementsDeCamp.cibles_possibles(cap, lanceur, membres)
	_egal(lancements.size(), 1, "Le camp propose un lancement pour toute l'équipe compatible")
	if lancements.size() == 1:
		var proposees: Array = lancements[0]["cibles"]
		_egal(proposees.size(), 1, "Seul le mort-vivant est proposé")
		_verifier(proposees.has(mort) and not proposees.has(humain),
			"La cible proposée est le mort-vivant, pas l'humain")

	var rapport := LancementsDeCamp.lancer(lanceur, cap, [humain, mort] as Array)
	_verifier(bool(rapport["succes"]), "Le lancement hors combat part sur la cible compatible")
	_egal(mort.pv_actuels, 35, "Le mort-vivant est soigné de 10 PV")
	_egal(humain.pv_actuels, 25, "L'humain, d'un autre type, n'est pas soigné")

	# Et un effet `targettype` précis filtré directement, hors combat comme en combat.
	var humain_deux := _une_entite("Second humain blessé", GameConstants.TypeEntite.HUMANOIDE)
	var mort_deux := _une_entite("Second mort-vivant blessé", GameConstants.TypeEntite.MORT_VIVANT)
	humain_deux.pv_actuels = 20
	mort_deux.pv_actuels = 20
	var effet_type := _un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "6",
		GameConstants.TypeEntite.MORT_VIVANT)
	_egal(humain_deux.appliquer_effet_hors_combat(effet_type, "Bénédiction de l'essai"), "", "L'effet typé se tait sur l'humain")
	_egal(humain_deux.pv_actuels, 20, "…et ne le soigne pas")
	mort_deux.appliquer_effet_hors_combat(effet_type, "Bénédiction de l'essai")
	_egal(mort_deux.pv_actuels, 26, "…mais il soigne le mort-vivant")

	_fin(nom)


## ==============================================================================
## 6. LES BONUS PASSIFS D'OBJET « CONTRE UN TYPE D'ENTITÉ »
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES QUATRE DICTIONNAIRES DE `FicheItem` CONTRE UN TYPE D'ENTITÉ (13 janv. 2027) : CA, sauvegarde, attaque et
## dégâts. L'essai éprouve le MÉCANISME dans les deux sens — ce que le porteur subit de ce type, et ce qu'il inflige à
## ce type — puis vérifie qu'un type qui ne correspond pas ne déclenche rien, et que `ALL` est un joker.
func test_un_objet_equipe_donne_ses_bonus_contre_un_type_d_entite() -> void:
	var nom := "Un objet équipé donne CA, sauvegarde, attaque et dégâts contre un type d'entité"
	_debut(nom)

	var regles := ReglesD20.new()
	var cible := _une_entite("La cible de l'essai", GameConstants.TypeEntite.HUMANOIDE)
	var mort := _une_entite("Le mort-vivant de l'essai", GameConstants.TypeEntite.MORT_VIVANT)
	var humain := _une_entite("L'humain de l'essai", GameConstants.TypeEntite.HUMANOIDE)

	# ── 1. CE QUI ENCAISSE : entre un mort-vivant, un humanoïde porte une armure qui protège des morts-vivants.
	var armure := FicheItem.new()
	armure.nom = "Armure de l'essai"
	armure.emplacement = GameConstants.SlotType.AUCUN
	var ca_contre: Dictionary[int, int] = {}
	ca_contre[GameConstants.TypeEntite.MORT_VIVANT] = 3
	armure.bonus_classe_armure_contre_type = ca_contre
	var sauvegarde_contre: Dictionary[int, int] = {}
	sauvegarde_contre[GameConstants.TypeEntite.MORT_VIVANT] = 2
	armure.bonus_sauvegarde_contre_type = sauvegarde_contre
	cible.equipement[GameConstants.SlotType.AUCUN] = armure

	var ca_nue := regles.valeur_defense(cible)
	_egal(regles.valeur_defense_contre(cible, mort) - ca_nue, 3,
		"⭐ La CA de la cible gagne +3 quand un mort-vivant l'attaque")
	_egal(regles.valeur_defense_contre(cible, humain) - ca_nue, 0,
		"…et rien quand c'est un humanoïde")
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(mort, cible), GameConstants.EffectTarget.AC),
		3, "Le paquet du coup porte le bonus de CA contre le type de l'attaquant"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(mort, cible), GameConstants.EffectTarget.DEFENSE),
		3, "…et la Défense du d100 reçoit le même bonus"
	)

	var sauvegarde_nue := regles.valeur_defense_de_sauvegarde(cible, "vigueur")
	_egal(regles.resoudre_attaque_contre(mort, cible, "vigueur").defense - sauvegarde_nue, 2,
		"⭐ Une attaque de mort-vivant qui vise la Vigueur trouve +2 de sauvegarde")
	_egal(regles.resoudre_attaque_contre(humain, cible, "vigueur").defense - sauvegarde_nue, 0,
		"…et une attaque d'humanoïde n'a rien")
	var sort_avec_sauvegarde := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "5")
	sort_avec_sauvegarde.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	var details_mort := regles.details_jet_de_sauvegarde(cible, sort_avec_sauvegarde, 20, null, mort)
	var details_humain := regles.details_jet_de_sauvegarde(cible, sort_avec_sauvegarde, 20, null, humain)
	_egal(int(details_mort.get("bonus", 0)), 2,
		"⭐⭐ Une sauvegarde forcée par un mort-vivant reçoit le bonus (source transmise)")
	_egal(int(details_humain.get("bonus", 0)), 0,
		"…et celle forcée par un humanoïde, non")

	# ── 2. CE QUI FRAPPE : un chasseur humanoïde porte une lame qui vise les morts-vivants.
	var chasseur := _une_entite("Le chasseur de l'essai", GameConstants.TypeEntite.HUMANOIDE)
	var avant_toucher := regles.bonus_de_touche_contre(chasseur, mort)
	var lame := FicheItem.new()
	lame.nom = "Lame de l'essai"
	lame.emplacement = GameConstants.SlotType.MAIN_D
	lame.type = GameConstants.TypeItem.ARME
	lame.effet_value = "1d1"
	lame.effet_type = GameConstants.TypeDegats.TRANCHANT
	var attaque_contre: Dictionary[int, int] = {}
	attaque_contre[GameConstants.TypeEntite.MORT_VIVANT] = 2
	lame.bonus_attaque_contre_type = attaque_contre
	var degats_contre: Dictionary[int, int] = {}
	degats_contre[GameConstants.TypeEntite.MORT_VIVANT] = 4
	lame.bonus_degats_contre_type = degats_contre
	chasseur.equipement[GameConstants.SlotType.MAIN_D] = lame

	_egal(regles.bonus_de_touche_contre(chasseur, mort) - avant_toucher, 2,
		"⭐⭐ Le chasseur gagne +2 pour toucher un mort-vivant")
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(chasseur, mort), GameConstants.EffectTarget.ATTAQUE),
		2, "Le paquet du coup porte aussi le bonus d'attaque"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(chasseur, mort), GameConstants.EffectTarget.MAGIE),
		2, "…et le d100 magique lit le même bonus"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(chasseur, mort), GameConstants.EffectTarget.DEGATS),
		4, "⭐⭐ Le bonus de dégâts contre les morts-vivants entre dans le coup"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(chasseur, humain), GameConstants.EffectTarget.DEGATS),
		0, "…et pas contre un humanoïde"
	)

	# ── 3. LES DÉGÂTS D'UN SORT OU D'UN EFFET suivent la même cible : `degats_augmentes(montant, cible)`.
	var cible_morte_pv := _une_entite("Mort blessé par l'essai", GameConstants.TypeEntite.MORT_VIVANT, 50)
	var cible_humaine_pv := _une_entite("Humain blessé par l'essai", GameConstants.TypeEntite.HUMANOIDE, 50)
	var sort := _une_capacite("Sort de l'essai", GameConstants.TypeEntite.ALL)
	var effet_degats := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "10")
	sort.effets.append(effet_degats)
	var effets: Array[EffetCapacite] = [effet_degats]
	ApplicationEffets.appliquer_et_rendre(
		effets, [cible_morte_pv] as Array[FicheEntite], regles, false, 0, "", "Sort de l'essai",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, chasseur, 0, [], sort
	)
	ApplicationEffets.appliquer_et_rendre(
		effets, [cible_humaine_pv] as Array[FicheEntite], regles, false, 0, "", "Sort de l'essai",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, chasseur, 0, [], sort
	)
	_egal(cible_morte_pv.pv_actuels, 50 - 10 - 4,
		"⭐⭐ Les dégâts d'un sort gagnent le bonus de dégâts contre le type de la cible")
	_egal(cible_humaine_pv.pv_actuels, 50 - 10,
		"…et la cible d'un autre type n'en reçoit rien")

	# ── 4. `ALL` EST UN JOKER : un objet qui vise « Tous » parle à n'importe quel adversaire.
	var universel := _une_entite("Le porteur universel", GameConstants.TypeEntite.HUMANOIDE)
	var anneau := FicheItem.new()
	anneau.nom = "Anneau universel de l'essai"
	anneau.emplacement = GameConstants.SlotType.AUCUN
	var partout: Dictionary[int, int] = {}
	partout[GameConstants.TypeEntite.ALL] = 1
	anneau.bonus_attaque_contre_type = partout
	universel.equipement[GameConstants.SlotType.AUCUN] = anneau
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(universel, mort), GameConstants.EffectTarget.ATTAQUE),
		1, "⭐⭐ La clé ALL vaut contre un mort-vivant"
	)
	_egal(
		BonusConditionnels.valeur(BonusConditionnels.du_coup(universel, humain), GameConstants.EffectTarget.ATTAQUE),
		1, "…et contre un humanoïde aussi"
	)

	# ── 5. LE d100 LIT LES MÊMES BONUS : ses dégâts et sa Défense viennent de `valeurs_degats`.
	var regles_d100 := ReglesD100.new()
	var blesseur := _une_entite("Le blesseur d'essai", GameConstants.TypeEntite.HUMANOIDE)
	var griffe := FicheItem.new()
	griffe.nom = "Griffe de l'essai"
	griffe.emplacement = GameConstants.SlotType.AUCUN
	var degats_griffe: Dictionary[int, int] = {}
	degats_griffe[GameConstants.TypeEntite.MORT_VIVANT] = 4
	griffe.bonus_degats_contre_type = degats_griffe
	blesseur.equipement[GameConstants.SlotType.AUCUN] = griffe
	var degats_contre_mort := regles_d100.valeurs_degats(blesseur, mort, null, {}, false)
	var degats_contre_humain := regles_d100.valeurs_degats(blesseur, humain, null, {}, false)
	_egal(
		int(degats_contre_mort.get("valeur_stat", 0)) - int(degats_contre_humain.get("valeur_stat", 0)),
		4, "⭐⭐ Le d100 ajoute le bonus de dégâts contre le type dans sa valeur de dégâts"
	)
	var defense_subie_par_mort := regles_d100.valeurs_degats(mort, cible, null, {}, false)
	var defense_subie_par_humain := regles_d100.valeurs_degats(humain, cible, null, {}, false)
	_egal(
		int(defense_subie_par_mort.get("defense", 0)) - int(defense_subie_par_humain.get("defense", 0)),
		3, "⭐⭐ Le d100 voit aussi la Défense contre un type d'attaquant"
	)

	_fin(nom)
