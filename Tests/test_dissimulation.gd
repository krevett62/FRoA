extends Node

## LA DISSIMULATION (le « concealment » des anciennes éditions) : le pendant OFFENSIF de la RM.
##
## La RM annule un SORT avant qu'il parte ; la dissimulation fait RATER un COUP avant qu'il soit
## résolu. Elle vit sur la fiche du DÉFENSEUR (`FicheEntite.dissimulation`, un pourcentage), et se
## tire toujours au d100 — c'est la valeur de la fiche qui change, pas la règle.
##
## ⚠️ Elle ne touche QUE les attaques QUI FAISAIENT UN JET DE TOUCHE : une capacité `no_attack`
## (une boule de feu, un souffle) n'en subit rien, et en d100 un soin ou un renfort non plus. C'est
## le SYSTÈME qui répond à « est-ce une attaque ? » — le test le mesure pour les deux.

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


## Un combattant minimal : vivant, avec des PV et de quoi être touché.
func _combattant(nom: String, dissimulation: int = 0) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 60
	fiche.pv_actuels = 60
	fiche.constitution = 12
	fiche.dissimulation = dissimulation
	return fiche


## Un pouvoir du classeur : c'est ses PARAMÈTRES qui décident de tout (voir ParametresD100).
func _pouvoir(nom: String, type_effet: GameConstants.Effect,
		cible_effet: GameConstants.EffectTarget) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.NONE
	cap.systeme = GameConstants.SystemeRegles.D100
	var params := ParametresD100.new()
	params.porte_une_valeur = true
	params.type_effet = type_effet
	params.cible_effet = cible_effet
	cap.parametres_d100 = params
	return cap


## Le d20 de la partie : les règles se fabriquent par système, sans toucher à la partie en cours.
func _d20() -> ReglesCombat:
	return ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D20)


func _d100() -> ReglesCombat:
	return ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D100)


## ==============================================================================
## 1. LA RÈGLE ELLE-MÊME
## ==============================================================================

func test_le_pourcentage() -> void:
	_debut("La dissimulation se tire au d100, et son pourcentage est borné")

	var regles := _d20()
	# 0 % : jamais, et sans même tirer un dé (la valeur de la fiche peut être négative : elle ne
	# doit pas rendre la cible PLUS facile à toucher pour autant).
	for _i in 200:
		_verifier(not regles.dissimule(_combattant("Nu", 0)), "À 0 %, on ne se dérobe jamais")
		_verifier(not regles.dissimule(_combattant("En négatif", -40)),
			"Une valeur négative ne se dérobe pas non plus")
	# 100 % : toujours, et au-delà aussi (il n'y a plus rien à cacher).
	for _i in 200:
		_verifier(regles.dissimule(_combattant("Caché", 100)), "À 100 %, toujours")
		_verifier(regles.dissimule(_combattant("Trop caché", 150)), "Au-delà de 100 % aussi")
	_verifier(not regles.dissimule(null), "Une cible absente ne se dérobe pas")

	_fin("La dissimulation se tire au d100, et son pourcentage est borné")


func test_la_mesure_du_hasard() -> void:
	_debut("Une dissimulation de 50 % fait rater environ une attaque sur deux")

	var regles := _d20()
	var cible := _combattant("Voilée", 50)
	var rates := 0
	for _i in 2000:
		if regles.dissimule(cible):
			rates += 1
	# Large exprès : c'est un tirage, pas une formule. Une règle cassée (0 % ou 100 %) tombe à
	# coup sûr hors de cette fourchette.
	_verifier(rates >= 850 and rates <= 1150,
		"Sur 2000 attaques à 50 %%, %d se dérobent (attendu : entre 850 et 1150)" % rates)

	_fin("Une dissimulation de 50 % fait rater environ une attaque sur deux")


## ==============================================================================
## 2. LE d20 : L'ATTAQUE, ET L'ATTAQUE DE SORT
## ==============================================================================

func test_en_d20_l_attaque_rate_sans_jet() -> void:
	_debut("En d20, une cible dissimulée fait rater AVANT le dé — la boule de feu, elle, passe")

	var regles := _d20()
	var attaquant := _combattant("Guerrier")
	var cachee := _combattant("Ombre", 100)

	var coup := regles.resoudre_attaque(attaquant, cachee)
	_egal(coup.issue, ResultatAttaque.Issue.RATE, "L'attaque est un raté")
	_verifier(coup.dissimule, "…et le résultat le DIT : c'est une dissimulation")
	_egal(coup.jet, 0, "Aucun dé n'a été lancé : le raté est automatique")
	_verifier(coup.valide, "L'action a bien eu lieu — elle a seulement manqué")
	_egal(coup.degats, 0, "Aucun dégât")

	# ⭐ LE CAS QUI DOIT ÊTRE ÉPARGNÉ : une capacité qui ne fait AUCUN jet d'attaque (boule de feu,
	# souffle de dragon) n'est pas concernée — la dissimulation ne vaut que pour un coup qui se
	# résout par un jet de touche.
	var boule := FicheCapacite.new()
	boule.nom = "Boule de feu"
	boule.no_attack = true
	var souffle: ResultatAttaque = (regles as ReglesD20).resoudre_touche_de_capacite(
		attaquant, cachee, boule
	)
	_egal(souffle.issue, ResultatAttaque.Issue.TOUCHE, "Une capacité sans jet d'attaque passe")
	_verifier(not souffle.dissimule, "…et n'est jamais dite dissimulée")

	# Témoin : sans dissimulation, rien ne change.
	var normale := regles.resoudre_attaque(attaquant, _combattant("Cible ordinaire"))
	_verifier(not normale.dissimule, "Une cible ordinaire ne se dérobe pas")

	_fin("En d20, une cible dissimulée fait rater AVANT le dé — la boule de feu, elle, passe")


## ==============================================================================
## 3. LE d100 : L'ATTAQUE, MAIS PAS LE SOIN
## ==============================================================================

func test_en_d100_l_attaque_rate_mais_pas_le_soin() -> void:
	_debut("En d100, la dissimulation arrête une attaque — jamais un soin sur un allié")

	var regles := _d100()
	var lanceur := _combattant("Lanceur")
	var cachee := _combattant("Ombre", 100)

	var attaque := _pouvoir("Éclair noir", GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP)
	var coup := regles.resoudre_capacite(lanceur, cachee, attaque)
	_verifier(coup.dissimule, "Un pouvoir offensif est arrêté par la dissimulation")
	_egal(coup.issue, ResultatAttaque.Issue.RATE, "…et c'est un raté")
	_egal(coup.jet, 0, "Sans jet de touche")

	# Un affaiblissement (« Damage » sur une statistique) est une attaque lui aussi : le classeur le
	# résout par le même jet de touche.
	var malefice := _pouvoir("Malédiction", GameConstants.Effect.CURSE,
		GameConstants.EffectTarget.FOR)
	_verifier(regles.resoudre_capacite(lanceur, cachee, malefice).dissimule,
		"Un affaiblissement est une attaque, lui aussi")

	# ⭐ LE CAS QUI DOIT ÊTRE ÉPARGNÉ : le soin d'un allié dissimulé. Le pouvoir bienveillant n'est
	# pas une attaque — le classeur ne lui fait pas subir un jet de touche hostile.
	var soin := _pouvoir("Soin", GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP)
	_verifier(not regles.resoudre_capacite(lanceur, cachee, soin).dissimule,
		"Un soin passe : on ne rate pas un allié parce qu'il est caché")
	var renfort := _pouvoir("Hâte", GameConstants.Effect.BOOST, GameConstants.EffectTarget.FOR)
	_verifier(not regles.resoudre_capacite(lanceur, cachee, renfort).dissimule,
		"Un renfort passe aussi")

	_fin("En d100, la dissimulation arrête une attaque — jamais un soin sur un allié")


## ==============================================================================
## 4. LE JOURNAL (les mots, pas la mécanique)
## ==============================================================================

func test_les_mots_du_journal() -> void:
	_debut("Un raté dissimulé ne se dit pas comme un raté ordinaire")

	# Le raisonnement vit dans combat.gd (l'écran) et parle par le drapeau du résultat : on mesure
	# donc qu'un résultat dissimulé se DISTINGUE d'un raté ordinaire par ce seul drapeau.
	var regles := _d20()
	var dissimule := regles.resoudre_attaque(_combattant("Guerrier"), _combattant("Ombre", 100))
	var ordinaire := ResultatAttaque.new()
	ordinaire.issue = ResultatAttaque.Issue.RATE
	_egal(dissimule.issue, ordinaire.issue, "Les deux sont des ratés pour les règles")
	_verifier(dissimule.dissimule and not ordinaire.dissimule,
		"…et c'est le drapeau `dissimule` qui permet à l'écran de les distinguer")

	_fin("Un raté dissimulé ne se dit pas comme un raté ordinaire")


## ==============================================================================
## 5. ELLE SE LIT EN TOTAL : LES OBJETS ET LES ÉTATS LA DONNENT
## ==============================================================================

func test_les_objets_et_les_etats_la_donnent() -> void:
	_debut("La dissimulation se lit en total : objets, états et dons s'y ajoutent")

	var regles := _d20()
	var cible := _combattant("Préparée", 10)
	_egal(cible.get_stat_totale("dissimulation"), 10, "Le champ de la fiche est sa BASE")

	# --- UN OBJET équipé (la cape qui déplace l'image) ---
	var cape := FicheItem.new()
	cape.nom = "Cape de déplacement"
	cape.emplacement = GameConstants.SlotType.EPAULES
	cape.bonus_dissimulation = 20
	var pose := cible.equiper_item(cape)
	_verifier(bool(pose.get("succes", false)),
		"La cape se porte (%s)" % str(pose.get("message", "")))
	_egal(cible.get_stat_totale("dissimulation"), 30, "L'objet s'ajoute au total")

	# --- LES ÉTATS du catalogue : « Flou » (20 %), puis « Dissimulation » (50 %) ---
	cible.appliquer_statut("blur")
	_egal(cible.get_stat_totale("dissimulation"), 50, "« Flou » ajoute ses 20 %")
	cible.appliquer_statut("concealed")
	# ⭐ Les deux visent la MÊME valeur : ils ne se cumulent pas, le meilleur compte — 30 + 50 = 80,
	# et non 30 + 20 + 50 = 100 (voir FicheEntite._gagnant_des_non_cumulables).
	_egal(cible.get_stat_totale("dissimulation"), 80, "…et « Dissimulation » ses 50 %, sans empiler")
	cible.retirer_statut("concealed")
	_egal(cible.get_stat_totale("dissimulation"), 50, "Retirée, le Flou reprend la main")

	# ⭐ C'EST LE TOTAL QUI SE JETTE, pas le champ de la fiche : une cible dont le champ vaut 0 mais
	# qui porte de quoi la couvrir entièrement ne peut plus être touchée par une attaque.
	var couverte := _combattant("Couverte")
	var voile := FicheItem.new()
	voile.nom = "Voile total"
	voile.emplacement = GameConstants.SlotType.EPAULES
	voile.bonus_dissimulation = 100
	couverte.equiper_item(voile)
	_egal(couverte.dissimulation, 0, "Le champ de la fiche n'a pas bougé")
	for _i in 100:
		_verifier(regles.dissimule(couverte), "Le total, lui, couvre tout : aucune attaque ne passe")

	# --- ET LE TOTAL SE BORNE À 100, comme le champ seul ---
	var trop := _combattant("Trop cachée", 90)
	trop.appliquer_statut("concealed")
	_egal(trop.get_stat_totale("dissimulation"), 140, "Un total peut dépasser 100 %")
	for _i in 100:
		_verifier(regles.dissimule(trop), "…et il ne laisse alors rien passer du tout")

	_fin("La dissimulation se lit en total : objets, états et dons s'y ajoutent")


func test_le_catalogue_porte_les_deux_degres() -> void:
	_debut("Le catalogue porte les deux degrés : « Flou » 20 %, « Dissimulation » 50 %")

	var flou := Statuts.get_statut("blur")
	var cache := Statuts.get_statut("concealed")
	_verifier(flou != null, "« Flou » est au catalogue")
	_verifier(cache != null, "« Dissimulation » aussi")
	if flou == null or cache == null:
		_fin("Le catalogue porte les deux degrés : « Flou » 20 %, « Dissimulation » 50 %")
		return

	_egal(flou.etat, GameConstants.States.BLUR, "…et il déclare son état")
	_egal(cache.etat, GameConstants.States.CONCEALED, "…chacun le sien")
	_egal(flou.get_resume(), "dissimulation +20", "Le résumé dit ce qu'il fait")
	_egal(cache.get_resume(), "dissimulation +50", "…avec son pourcentage")

	# Le CHIFFRE lui-même : posé sur une fiche vide, l'état y met exactement son pourcentage.
	var cobaye := _combattant("Cobaye")
	cobaye.appliquer_statut("blur")
	_egal(cobaye.get_stat_totale("dissimulation"), 20, "« Flou » vaut 20 % en jeu")
	cobaye.retirer_statut("blur")
	cobaye.appliquer_statut("concealed")
	_egal(cobaye.get_stat_totale("dissimulation"), 50, "« Dissimulation » vaut 50 % en jeu")

	_egal(
		GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.DISSIMULATION), "dissimulation",
		"La cible d'effet se nomme — c'est ce que lit une infobulle"
	)

	_fin("Le catalogue porte les deux degrés : « Flou » 20 %, « Dissimulation » 50 %")
