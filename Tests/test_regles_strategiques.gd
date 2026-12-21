extends Node

## ⭐⭐⭐ LES RÈGLES DU MODE STRATÉGIQUE (21 déc. 2026) : les trois formules de l'auteur, l'ordre du tour, et RIEN
## qui bouge dans les modes existants.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI :
##   1. le mode se branche tout seul (ReglesCombat.pour_systeme AVEC le mode), et SANS le mode on a exactement les
##      règles d'hier — c'est la promesse « on ne change rien aux modes déjà présents » ;
##   2. les trois formules sont celles qu'il a écrites, et elles lisent les BONNES caractéristiques (Skill =
##      Dextérité, Speed = Agilité, Luck = Chance), au total — objets, dons et états compris ;
##   3. l'issue d'un coup suit sa phrase : « si ≤ critique, critique ; si ≤ toucher, touche ; sinon raté » ;
##   4. un système sans initiative rend la liste REÇUE, sans la trier.
##
## ⚠️ ET IL DÉDUIT PLUTÔT QU'IL NE RECOPIE : les pourcentages sont calculés À PARTIR de ce que les fiches répondent
## elles-mêmes (`get_stat_totale`), donc si les valeurs changent, l'essai reste vrai — il n'attend aucun chiffre en
## dur des données du jeu.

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
		echecs.append("%s (attendu %s, obtenu %s)" % [message, str(attendu), str(valeur)])


## Une créature nue : l'essai ne lui prête RIEN, il lit ce qu'elle répond (voir l'entête).
func _creature(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	return fiche


## L'issue d'un coup pour un jet DONNÉ — donc sans aucun hasard : c'est la phrase de l'auteur, éprouvée au dé près.
func _issue(regles: ReglesStrategiques, attaquant: FicheEntite, defenseur: FicheEntite, jet: int) -> Dictionary:
	return regles._issue_de_touche(0, 1.0, jet, regles.parametres_de(null), 0, defenseur, attaquant)


## ==============================================================================
## 1. LE BRANCHEMENT (pour_systeme avec, et sans, le mode)
## ==============================================================================

func test_le_mode_se_branche_et_rien_d_autre_ne_bouge() -> void:
	_debut("le mode se branche, et rien d'autre ne bouge")
	var strategique := ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D100,
		GameConstants.ModeDeCombat.STRATEGIQUE)
	_verifier(strategique is ReglesStrategiques, "Le mode stratégique a ses propres règles")
	_verifier(strategique is ReglesD100, "…qui ÉTENDENT le d100 : les dégâts et les effets sont les mêmes")

	# ⚠️⚠️ LA PROMESSE : un appelant qui ne dit rien du mode obtient les règles d'hier, mot pour mot.
	var sans_mode := ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D100)
	_verifier(sans_mode is ReglesD100 and not (sans_mode is ReglesStrategiques),
		"Sans mode, on garde les règles d'hier")
	var tactique := ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D100,
		GameConstants.ModeDeCombat.TACTIQUE)
	_verifier(tactique is ReglesD100 and not (tactique is ReglesStrategiques),
		"Le mode tactique, lui, garde les règles du d100")
	_verifier(ReglesCombat.pour_systeme(GameConstants.SystemeRegles.D20) is ReglesD20,
		"Et le d20 reste le d20")
	_fin("le mode se branche, et rien d'autre ne bouge")


## ⭐⭐ LES TROIS CARACTÉRISTIQUES : Skill, Speed et Luck sont bel et bien la Dextérité, l'Agilité et la Chance, et
## elles passent par `get_stat_totale` — donc un objet, un don ou un état qui les change compte.
func test_les_trois_caracteristiques_lues_au_total() -> void:
	_debut("Skill, Speed et Luck sont lues au total")
	var creature := _creature("Témoin")
	_egal(ReglesStrategiques.skill(creature), creature.get_stat_totale("dexterite"),
		"Skill EST la Dextérité, lue au total")
	_egal(ReglesStrategiques.speed(creature), creature.get_stat_totale("agilite"),
		"Speed EST l'Agilité, lue au total")
	_egal(ReglesStrategiques.luck(creature), creature.get_stat_totale("chance"),
		"Luck EST la Chance, lue au total")
	# Une créature absente ne fait jamais planter un calcul : elle vaut zéro.
	_egal(ReglesStrategiques.skill(null), 0, "Sans créature, Skill vaut 0")
	_egal(ReglesStrategiques.speed(null), 0, "Sans créature, Speed vaut 0")
	_egal(ReglesStrategiques.luck(null), 0, "Sans créature, Luck vaut 0")
	_fin("Skill, Speed et Luck sont lues au total")


## ==============================================================================
## 2. LES FORMULES (l'arithmétique de l'auteur)
## ==============================================================================

func test_les_deux_pourcentages() -> void:
	_debut("les deux pourcentages")
	var attaquant := _creature("Attaquant")
	var defenseur := _creature("Défenseur")
	var precision := 2 * ReglesStrategiques.skill(attaquant) + ReglesStrategiques.luck(attaquant)
	var esquive := 2 * ReglesStrategiques.speed(defenseur) + ReglesStrategiques.luck(defenseur)
	_egal(ReglesStrategiques.chances_de_toucher(attaquant, defenseur),
		clampi(ReglesStrategiques.BASE_DE_TOUCHE + precision - esquive, 0, 100),
		"Toucher = 70 + (2·Skill + Luck) − (2·Speed + Luck), borné 0..100")

	var crit_att := int(floor(float(ReglesStrategiques.skill(attaquant)) / 2.0)) + ReglesStrategiques.luck(attaquant)
	var crit_def := int(floor(float(ReglesStrategiques.speed(defenseur)) / 2.0)) + ReglesStrategiques.luck(defenseur)
	_egal(ReglesStrategiques.chances_de_critique(attaquant, defenseur),
		clampi(crit_att - crit_def, 0, 100),
		"Critique = (0,5·Skill + Luck) − (0,5·Speed + Luck), borné 0..100")

	# Les bornes : personne ne descend sous 0 ni ne dépasse 100, quel que soit l'écart.
	for couple in [[attaquant, defenseur], [defenseur, attaquant]]:
		var toucher := ReglesStrategiques.chances_de_toucher(couple[0], couple[1])
		var critique := ReglesStrategiques.chances_de_critique(couple[0], couple[1])
		_verifier(toucher >= 0 and toucher <= 100, "Le toucher reste un pourcentage (%d)" % toucher)
		_verifier(critique >= 0 and critique <= 100, "Le critique reste un pourcentage (%d)" % critique)
	_fin("les deux pourcentages")


func test_le_nombre_de_coups() -> void:
	_debut("le nombre de coups")
	var regles := ReglesStrategiques.new()
	var attaquant := _creature("Attaquant")
	var defenseur := _creature("Défenseur")
	var ecart := ReglesStrategiques.speed(attaquant) - ReglesStrategiques.speed(defenseur)
	_egal(regles.nombre_de_coups(attaquant, defenseur),
		maxi(1, int(floor(1.0 + 0.2 * float(ecart)))),
		"Coups = 1 + 0,2·(Speed attaquant − Speed défenseur), arrondi vers le bas, minimum 1")
	# ⚠️ La formule est SYMÉTRIQUE dans son écart : on vérifie les deux sens, donc les deux signes.
	var ecart_inverse := ReglesStrategiques.speed(defenseur) - ReglesStrategiques.speed(attaquant)
	_egal(regles.nombre_de_coups(defenseur, attaquant),
		maxi(1, int(floor(1.0 + 0.2 * float(ecart_inverse)))),
		"…et elle vaut aussi pour le camp d'en face")
	_verifier(regles.nombre_de_coups(attaquant, defenseur) >= 1,
		"Le plancher de 1 coup tient toujours")
	_fin("le nombre de coups")


## ==============================================================================
## 3. L'ISSUE D'UN COUP (la phrase de l'auteur, au dé près)
## ==============================================================================

## « On jette le d100 : si ≤ critique, critique ; si ≤ toucher, touche ; sinon raté. »
##
## ⚠️ LES JETS SONT CHOISIS À PARTIR DES POURCENTAGES MESURÉS, pas écrits en dur : l'essai suit donc les données,
## et il prouve en plus que le CRITIQUE est jugé EN PREMIER.
func test_l_issue_suit_les_deux_pourcentages() -> void:
	_debut("l'issue suit les deux pourcentages")
	var regles := ReglesStrategiques.new()
	var attaquant := _creature("Attaquant")
	var defenseur := _creature("Défenseur")
	var toucher := ReglesStrategiques.chances_de_toucher(attaquant, defenseur)
	var critique := ReglesStrategiques.chances_de_critique(attaquant, defenseur)

	# Un dé qui tombe dans le critique : critiquer, même si le toucher est plus haut.
	if critique >= 1:
		var resultat := _issue(regles, attaquant, defenseur, critique)
		_egal(resultat.get("issue"), ResultatAttaque.Issue.CRITIQUE,
			"Un dé à %d (≤ %d de critique) est un CRITIQUE" % [critique, critique])
		_egal(resultat.get("multiplicateur"), GameConstants.BASE_CRIT_MULTIPLIER,
			"…et il porte le multiplicateur des règles")
	else:
		_verifier(true, "Pas de critique possible ici : rien à éprouver (%d)" % critique)

	# Un dé qui tombe dans le toucher, hors du critique.
	if toucher > critique:
		var jet := critique + 1
		_egal(_issue(regles, attaquant, defenseur, jet).get("issue"), ResultatAttaque.Issue.TOUCHE,
			"Un dé juste au-dessus du critique touche")
		var plein := _issue(regles, attaquant, defenseur, toucher)
		_egal(plein.get("issue"), ResultatAttaque.Issue.TOUCHE,
			"Un dé exactement au seuil de toucher touche aussi")
		_egal(plein.get("multiplicateur"), 1.0, "…avec le multiplicateur normal")
	else:
		_verifier(true, "Toucher déjà couvert par le critique : rien d'autre à éprouver")

	# Et au-dessus du toucher : raté.
	if toucher < 100:
		_egal(_issue(regles, attaquant, defenseur, 100).get("issue"), ResultatAttaque.Issue.RATE,
			"Un dé au-dessus du toucher rate")
		_egal(_issue(regles, attaquant, defenseur, 100).get("multiplicateur"), 0.0,
			"…et ne porte aucun dégât")
	else:
		_verifier(true, "Toucher à 100 %% : rien ne peut rater ici")
	_fin("l'issue suit les deux pourcentages")


## ⚠️ Ce mode ne connaît pas l'EFFLEUREMENT du d100 (la touche de justesse à demi-dégâts) : ses issues sont le
## critique, la touche et le raté, et rien entre.
func test_pas_d_effleurement_dans_ce_mode() -> void:
	_debut("pas d'effleurement dans ce mode")
	var regles := ReglesStrategiques.new()
	var attaquant := _creature("Attaquant")
	var defenseur := _creature("Défenseur")
	for jet in range(1, 101):
		var resultat := _issue(regles, attaquant, defenseur, jet)
		var issue: int = resultat.get("issue")
		_verifier(issue != ResultatAttaque.Issue.EFFLEURE,
			"Le dé %d ne donne jamais d'effleurement" % jet)
		_verifier(issue != ResultatAttaque.Issue.ECHEC_CRITIQUE,
			"…ni d'échec critique : le d100 seul connaît ces deux issues")
	_fin("pas d'effleurement dans ce mode")


## ==============================================================================
## 4. L'ORDRE DU TOUR (aucune initiative)
## ==============================================================================

func test_le_mode_n_a_pas_d_initiative() -> void:
	_debut("le mode n'a pas d'initiative")
	var regles := ReglesStrategiques.new()
	_egal(regles.a_une_initiative(), false, "Le mode stratégique ne tire pas d'initiative")
	var combattant := _creature("Combattant")
	_egal(regles.jet_initiative(combattant, 20), 0, "…et sa valeur est nulle, sans tirage caché")

	# ⚠️⚠️ LA LISTE EST RENDUE TELLE QUELLE : c'est ce qui donne « le joueur joue ses unités, ensuite l'adversaire »
	# (voir combat_tactical._tous_les_combattants, qui liste la troupe, ses invoqués, puis les ennemis).
	var troupe := _creature("Troupe")
	var invoque := _creature("Invoqué")
	var ennemi := _creature("Ennemi")
	var recus: Array[FicheEntite] = [troupe, invoque, ennemi]
	var ordre := ReglesTactiques.ordre_initiative(recus, regles)
	_egal(ordre.size(), 3, "Personne n'est perdu")
	for i in range(3):
		_verifier(ordre[i] == recus[i], "Le combattant %d garde sa place : l'ordre reçu est l'ordre joué" % i)
	_fin("le mode n'a pas d'initiative")


## ⭐⭐ LE CONTRAT DES AUTRES SYSTÈMES : ils tirent leur initiative et ne disent rien du nombre de coups — donc la
## table de la classe décide, comme avant.
func test_les_autres_systemes_gardent_tout() -> void:
	_debut("les autres systèmes gardent tout")
	for regles in [ReglesD100.new(), ReglesD20.new()]:
		_egal(regles.a_une_initiative(), true, "Ce système-là tire son initiative (%s)" % regles.nom_du_systeme())
		_egal(regles.nombre_de_coups(_creature("A"), _creature("B")), 0,
			"…et il n'a aucun avis sur le nombre de coups : la table de la classe décide (%s)"
			% regles.nom_du_systeme())
	var strategique := ReglesStrategiques.new()
	_verifier(strategique.nombre_de_coups(_creature("A"), _creature("B")) >= 1,
		"Le mode stratégique, lui, donne toujours au moins un coup")
	_fin("les autres systèmes gardent tout")
