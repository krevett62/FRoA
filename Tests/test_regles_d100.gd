extends Node

## Tests du système d100 (Engine/regles/regles_d100.gd et progression_d100.gd) : les
## formules du moteur VBA d'origine, portées telles quelles.
##
## Les jets sont forcés comme pour le d20 : on cherche une graine dont le PREMIER d100
## vaut la valeur voulue (la résolution commence toujours par ce jet), puis on la pose.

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


## ⚠️ Les fiches de ce fichier défendent avec la DÉFENSE du d100 (Constitution + équipement),
## pas avec une classe d'armure : le paramètre alimente donc la Constitution. La CA est posée
## aussi, pour que la fiche reste cohérente si un test lisait l'autre notion.
func _creer_combattant(nom: String, attaque: int, defense: int) -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = nom
	# ⚠️ Une fiche du d100 porte elle aussi une édition (à sa valeur par défaut, la 5e) : le terme
	# de niveau ne s'applique PAS hors du d20 (voir FicheEntite.get_stat_totale). C'était suffisant tant que
	# le terme de la 3e se calculait dans le moteur ; depuis le 5 janv. 2027 il se LIT sur la classe, et la
	# fiche doit donc dire qu'elle n'en veut aucun — `terme_attaque = "0"` (une formule qui vaut zéro).
	entite.edition = GameConstants.EditionD20.EDITION_3
	entite.terme_attaque = "0"
	entite.pv_max = 100
	entite.pv_actuels = 100
	entite.bonus_attaque = attaque
	entite.constitution = defense
	entite.classe_armure = defense
	entite.degats = "1d1"
	return entite


## Capacité de test : seuils, facteur et variance réglés au cas par cas
func _creer_capacite(seuil_touche: String, seuil_critique: String, facteur: float = 1.0) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Capacité de test"
	var params := ParametresD100.new()
	params.seuil_touche = seuil_touche
	params.seuil_critique = seuil_critique
	params.facteur_touche = facteur
	params.facteur_degats = facteur
	params.modificateur_degats = "1d1"
	cap.parametres_d100 = params
	return cap


## Graine dont le premier d100 vaut `jet`
func _graine_pour_jet(jet: int) -> int:
	for graine in range(1, 4000):
		seed(graine)
		if DiceUtils.random_int(1, 100) == jet:
			return graine
	return -1


func _resoudre_avec_jet(regles: ReglesD100, attaquant: FicheEntite, cible: FicheEntite, capacite: FicheCapacite, jet: int) -> ResultatAttaque:
	var graine := _graine_pour_jet(jet)
	if graine < 0:
		echecs.append("Aucune graine ne donne un jet de %d" % jet)
		return ResultatAttaque.new()
	seed(graine)
	return regles.resoudre_capacite(attaquant, cible, capacite)


## ==============================================================================
## 1. LES QUATRE DEGRÉS DE RÉUSSITE
## ==============================================================================

func test_les_quatre_issues() -> void:
	_debut("Les quatre degrés de réussite du jet de touche")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	var cible := _creer_combattant("Gobelin", 0, 0)
	# val = (40 − 0 + dé) × 1 ; seuil de touche 100, seuil de critique 200, échec en dessous de 20
	var cap := _creer_capacite("100", "200")

	# Touché : dé 60 → val 100, qui atteint le seuil sans atteindre le critique
	var touche := _resoudre_avec_jet(regles, attaquant, cible, cap, 60)
	_egal(touche.issue, ResultatAttaque.Issue.TOUCHE, "Val au seuil : touché")
	_egal(touche.jet, 60, "Le dé est repris")
	_egal(touche.attaque, 40, "La valeur d'attaque est reprise")
	_verifier(touche.degats > 0, "Une touche inflige des dégâts")

	# Critique : val 120 (dé 80), au-delà du seuil de critique de 110
	var bas := _creer_capacite("100", "110")
	var crit := _resoudre_avec_jet(regles, attaquant, cible, bas, 80)
	_egal(crit.issue, ResultatAttaque.Issue.CRITIQUE, "Val au-dessus du seuil de critique : critique")

	# Un dé de 100 est toujours un coup critique, même si val reste bas (règle du VBA)
	var dur := _creer_capacite("1000", "1000")
	var chance := _resoudre_avec_jet(regles, attaquant, cible, dur, 100)
	_egal(chance.issue, ResultatAttaque.Issue.CRITIQUE, "Le dé de 100 est un critique automatique")

	# Effleuré : val au-dessus du seuil d'échec (Fix(110 / 10) = 11) mais sous le seuil de touche
	var effleure := _resoudre_avec_jet(regles, attaquant, cible, bas, 20)
	_egal(effleure.issue, ResultatAttaque.Issue.RATE, "Un effleurement sans demi-dégâts ne compte pas")
	_egal(effleure.degats, 0, "Aucun dégât")

	var cap_demi := _creer_capacite("110", "110")
	cap_demi.parametres_d100.demi_degats_si_effleure = true
	var demi := _resoudre_avec_jet(regles, attaquant, cible, cap_demi, 20)
	_egal(demi.issue, ResultatAttaque.Issue.EFFLEURE, "Avec demi-dégâts, l'effleurement compte")
	_verifier(demi.degats > 0, "Et il inflige la moitié des dégâts")

	# Raté : val sous le seuil d'échec
	var rate := _resoudre_avec_jet(regles, attaquant, cible, dur, 20)
	_egal(rate.issue, ResultatAttaque.Issue.RATE, "Val sous le seuil d'échec : raté")

	# Échec critique : le dé le plus bas, quoi que dise val
	var echec := _resoudre_avec_jet(regles, attaquant, cible, bas, 1)
	_egal(echec.issue, ResultatAttaque.Issue.ECHEC_CRITIQUE, "Le dé de 1 est un échec critique")
	_egal(echec.degats, 0, "Aucun dégât")

	_fin("Les quatre degrés de réussite du jet de touche")


func test_seuil_echec_critique() -> void:
	_debut("Seuil d'échec critique : fidèle au VBA, ou corrigé")

	var attaquant := _creer_combattant("Ragnar", 5, 0)
	var cible := _creer_combattant("Gobelin", 0, 0)
	# val = 5 + dé ; seuil 50, critique 100 → Fix(100/10) = 10 (VBA) contre Fix(50/10) = 5 (corrigé)
	var cap := _creer_capacite("50", "100")
	cap.parametres_d100.demi_degats_si_effleure = true

	var fidele := ReglesD100.new()
	fidele.seuil_echec_sur_critique = true
	var jet_fidele := _resoudre_avec_jet(fidele, attaquant, cible, cap, 3)
	_egal(jet_fidele.issue, ResultatAttaque.Issue.RATE, "VBA : val 8 ≤ Fix(100/10) = 10, donc raté")

	var corrige := ReglesD100.new()
	corrige.seuil_echec_sur_critique = false
	var jet_corrige := _resoudre_avec_jet(corrige, attaquant, cible, cap, 3)
	_egal(jet_corrige.issue, ResultatAttaque.Issue.EFFLEURE, "Corrigé : val 8 > Fix(50/10) = 5, donc effleuré")

	_fin("Seuil d'échec critique : fidèle au VBA, ou corrigé")


func test_resistance_elementaire() -> void:
	_debut("La résistance de la cible module le facteur (immunité incluse)")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	var cible := _creer_combattant("Gobelin", 0, 0)
	var cap := _creer_capacite("50", "95")
	var element: GameConstants.TypeDegats = cap.parametres_d100.element

	_egal(regles.facteur_touche(cible, element, cap), 1.0, "Sans résistance, facteur 1")

	cible.resistances[element] = 50
	_egal(regles.facteur_touche(cible, element, cap), 0.5, "50 % de résistance : facteur 0,5")

	cible.resistances[element] = -50
	_egal(regles.facteur_touche(cible, element, cap), 1.5, "Une faiblesse augmente le facteur")

	# Immunité : facteur 0, donc intouchable — même avec un dé de 100
	# ⚠️⚠️ IL FAUT LE DIRE : le classeur a DEUX colonnes d'élément, celle des dégâts (« DamElem », `element`)
	# et celle du jet de touche (« HitElem », `element_touche`), et ce sont deux éléments DIFFÉRENTS en général
	# (139 des 180 pouvoirs du classeur ne choisissent AUCUN élément de touche). Ce test portait l'immunité sur
	# la colonne des dégâts et ne fonctionnait que parce que les DEUX champs partageaient le même défaut, par
	# accident : `element_touche` vaut désormais AUCUN, comme la colonne « None » du classeur. Le sujet d'ici est
	# le facteur de TOUCHE, donc on nomme l'élément qu'on mesure.
	cible.resistances[element] = 100
	_egal(regles.facteur_touche(cible, element, cap), 0.0, "100 % de résistance : facteur 0")
	cap.parametres_d100.element_touche = element
	var immunise := _resoudre_avec_jet(regles, attaquant, cible, cap, 100)
	_egal(immunise.issue, ResultatAttaque.Issue.RATE, "Une cible immunisée ne peut pas être touchée")
	_egal(immunise.degats, 0, "Et ne subit rien")

	_fin("La résistance de la cible module le facteur (immunité incluse)")


func test_options_de_capacite() -> void:
	_debut("Les options P_* du VBA (toujours, critique, demi-dégâts)")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 5, 0)
	var cible := _creer_combattant("Gobelin", 0, 0)
	var cap := _creer_capacite("1000", "1000")

	# Sans autorise_critique, un dé de 100 ne fait plus de critique
	cap.parametres_d100.autorise_critique = false
	var sans_crit := _resoudre_avec_jet(regles, attaquant, cible, cap, 100)
	_egal(sans_crit.issue, ResultatAttaque.Issue.TOUCHE, "Sans critique autorisé, le 100 devient une touche")

	# Sans autorise_critique, un raté devient un effleurement (0 → 0,5) : il ne blesse que
	# si la capacité accepte les demi-dégâts
	cap.parametres_d100.demi_degats_si_effleure = false
	var demi := _resoudre_avec_jet(regles, attaquant, cible, cap, 20)
	_egal(demi.issue, ResultatAttaque.Issue.RATE, "Effleurement sans demi-dégâts : raté")
	cap.parametres_d100.demi_degats_si_effleure = true
	demi = _resoudre_avec_jet(regles, attaquant, cible, cap, 20)
	_egal(demi.issue, ResultatAttaque.Issue.EFFLEURE, "Avec demi-dégâts : effleuré")

	# touche_toujours : au moins « touché », quelle que soit la défense
	cap.parametres_d100.demi_degats_si_effleure = false
	cap.parametres_d100.touche_toujours = true
	var toujours := _resoudre_avec_jet(regles, attaquant, cible, cap, 20)
	_egal(toujours.issue, ResultatAttaque.Issue.TOUCHE, "touche_toujours garantit au moins une touche")

	# affecte_les_morts : sans elle, une cible morte annule l'action
	cible.pv_actuels = 0
	var morte := _resoudre_avec_jet(regles, attaquant, cible, cap, 20)
	_verifier(not morte.valide, "Cible morte : action annulée")
	cap.parametres_d100.affecte_les_morts = true
	var releve := _resoudre_avec_jet(regles, attaquant, cible, cap, 20)
	_verifier(releve.valide, "Avec affecte_les_morts, l'action a lieu")

	_fin("Les options P_* du VBA (toujours, critique, demi-dégâts)")


## ==============================================================================
## 2. LES QUATRE FORMULES DE DÉGÂTS (DAMAGE_CALCULATION)
## ==============================================================================

func test_les_quatre_modes_de_degats() -> void:
	_debut("Les quatre formules de dégâts")

	var regles := ReglesD100.new()
	# off = 20, def = 5, facteur 1, sans variance, niveaux 5 contre 5
	#
	# ⚠️⚠️ LES DEUX DERNIÈRES VALEURS ONT CHANGÉ LE 21 déc. 2026, ET C'EST VOULU : les FORMULES 3 et 4 ont été
	# réécrites à la demande de l'auteur (« j'aimerais juste que tu modifies le calcul des formules 3 et 4 pour
	# l'adaptation d'autres styles d100 si nécessaire »). Les valeurs ci-dessous sont celles que le moteur rend
	# DÉSORMAIS pour ces entrées-là — mesurées, pas recalculées de tête : « Bornes du mode 2 […] obtenu : (1, 1) » et
	# « Bornes du mode 3 […] obtenu : (7, 7) ».
	# ⚠️ L'essai ne recopie donc pas une donnée du catalogue : il fige le résultat de quatre FORMULES, chacune avec sa
	# ligne, pour qu'une cinquième ne puisse pas s'y glisser sans qu'on le voie. C'est ce qu'il fait depuis le début, et
	# c'est son intérêt — il a d'ailleurs attrapé ce changement tout seul.
	var attendus := {
		ReglesD100.ModeDegats.LINEAIRE: Vector2i(15, 15),       # 20 − 5                       (inchangée)
		ReglesD100.ModeDegats.RATIO: Vector2i(16, 16),          # 400 / 25                     (inchangée)
		ReglesD100.ModeDegats.RATIO_NIVEAUX: Vector2i(1, 1),    # formule 3 réécrite : (20^1,85 / 25) × (126 / 1025)
		ReglesD100.ModeDegats.EXPONENTIAL: Vector2i(7, 7)       # formule 4 réécrite : 1,015^5 × 1 × (20^1,5 / 12,24)
	}

	for mode in attendus:
		regles.mode_degats = mode
		var bornes := regles.bornes_degats(20, 5, 1.0, 0, 5, 5)
		_egal(bornes, attendus[mode], "Bornes du mode %d" % mode)

	_fin("Les quatre formules de dégâts")


func test_variance_et_bornes_de_degats() -> void:
	_debut("Variance, bornes et plancher des dégâts")

	var regles := ReglesD100.new()
	regles.mode_degats = ReglesD100.ModeDegats.RATIO

	# ± 50 % autour de 16 → de 8 à 24
	_egal(regles.bornes_degats(20, 5, 1.0, 50, 5, 5), Vector2i(8, 24), "Variance de ± 50 %")

	# Une attaque plus faible que la défense inflige quand même 1 point (facteur positif)
	_egal(regles.bornes_degats(2, 100, 1.0, 0), Vector2i(1, 1), "Jamais de dégâts négatifs")

	# Un facteur nul (immunité) donne 0 dégât
	_egal(regles.bornes_degats(20, 5, 0.0, 0), Vector2i(0, 0), "Facteur 0 : aucun dégât")

	# ⭐ LE TIRAGE RESTE DANS LES BORNES : c'est EXACTEMENT ce que le jeu fait (voir ReglesD100.jet_attaque,
	# les deux lignes qui suivent son appel à `bornes_degats`) — un tirage entre les deux bornes, bornes
	# INCLUSES, comme RandomInt en VBA.
	var bornes := regles.bornes_degats(20, 5, 1.0, 50, 5, 5)
	for i in range(50):
		var tirage := DiceUtils.random_int(bornes.x, bornes.y)
		_verifier(
			tirage >= bornes.x and tirage <= bornes.y,
			"Tirage %d dans les bornes %d..%d" % [tirage, bornes.x, bornes.y]
		)

	_fin("Variance, bornes et plancher des dégâts")


## ==============================================================================
## 3. SAUVEGARDES, INITIATIVE, SURPRISE
## ==============================================================================

func test_jet_de_sauvegarde() -> void:
	_debut("Jet de sauvegarde d100 (1d100 + Fix(stat / 4) ≥ seuil)")

	var regles := ReglesD100.new()
	# Constitution 40 → Fix(40/4) = 10 ; seuil 70 → il faut un dé d'au moins 60
	seed(_graine_pour_jet(60))
	_verifier(regles.jet_de_sauvegarde(40, 70), "Dé 60 + 10 = 70 : sauvegarde réussie")

	seed(_graine_pour_jet(59))
	_verifier(not regles.jet_de_sauvegarde(40, 70), "Dé 59 + 10 = 69 : sauvegarde ratée")

	# Une statistique nulle laisse tout au hasard du dé
	seed(_graine_pour_jet(70))
	_verifier(regles.jet_de_sauvegarde(0, 70), "Sans statistique, le seuil est celui du dé")

	seed(_graine_pour_jet(69))
	_verifier(not regles.jet_de_sauvegarde(0, 70), "Un dé sous le seuil échoue")

	_fin("Jet de sauvegarde d100 (1d100 + Fix(stat / 4) ≥ seuil)")


func test_initiative_et_surprise() -> void:
	_debut("Initiative et surprise")

	var regles := ReglesD100.new()

	# Marge = Fix(Agilité max / 2) : 20 → 10, donc une initiative entre 11 et 20 pour une Agilité de 10
	# ⚠️ La formule prend la FICHE (son Agilité TOTALE, modificateurs compris) : c'est elle que le
	# combat lui passe, et non un nombre.
	var agile := _creer_combattant("Agile", 0, 0)
	agile.agilite = 10
	_egal(regles.marge_initiative(20), 10, "La marge vaut la moitié de l'Agilité maximale")
	var bornes_ok := true
	for i in range(100):
		var initiative := regles.jet_initiative(agile, 20)
		if initiative < 11 or initiative > 20:
			bornes_ok = false
	_verifier(bornes_ok, "L'initiative reste entre Agilité + 1 et Agilité + Fix(max / 2)")

	# Agilité maximale de 1 → marge arrondie à 0, ramenée à 1 : l'initiative est déterministe
	_egal(regles.marge_initiative(1), 1, "Marge minimale de 1 quand l'Agilité maximale est minuscule")
	_egal(regles.jet_initiative(agile, 1), 11, "…donc l'initiative vaut l'Agilité + 1")

	# Surprise : 1d100 + l'écart d'Agilité. ⚠️ Les bandes du degré de surprise sont à 10 et 90,
	# c'est-à-dire 50 ± 40 : le 50 du VBA est leur CENTRE, il ne s'ajoute donc PAS au jet (sinon
	# « le groupe est pris de court » serait impossible — un jet toujours supérieur à 50).
	var surprise_ok := true
	for i in range(100):
		var jet := regles.jet_surprise(10, 10)
		if jet < 1 or jet > 100:
			surprise_ok = false
	_verifier(surprise_ok, "À égalité d'Agilité, le jet va de 1 à 100")

	# Un camp bien plus agile surprend TOUJOURS, un camp bien plus lent est TOUJOURS surpris :
	# c'est ce qui prouve que le jet et les bandes se parlent.
	var toujours_surpris := true
	var toujours_surprenant := true
	for i in range(50):
		if regles.degre_surprise(regles.jet_surprise(0, 100)) != ReglesD100.Surprise.GROUPE_SURPRIS:
			toujours_surpris = false
		if regles.degre_surprise(regles.jet_surprise(100, 0)) != ReglesD100.Surprise.MONSTRES_SURPRIS:
			toujours_surprenant = false
	_verifier(toujours_surpris, "Agilité 0 contre 100 : le groupe est TOUJOURS pris de court")
	_verifier(toujours_surprenant, "Agilité 100 contre 0 : il surprend TOUJOURS")

	_egal(regles.degre_surprise(91), ReglesD100.Surprise.MONSTRES_SURPRIS, "Au-dessus de 90 : monstres surpris")
	_egal(regles.degre_surprise(90), ReglesD100.Surprise.AUCUNE, "90 est la limite, pas la bascule")
	_egal(regles.degre_surprise(9), ReglesD100.Surprise.GROUPE_SURPRIS, "Sous 10 : le groupe est surpris")
	_egal(regles.degre_surprise(10), ReglesD100.Surprise.AUCUNE, "10 est la limite, pas la bascule")
	_egal(regles.degre_surprise(50), ReglesD100.Surprise.AUCUNE, "Au milieu : personne n'est surpris")

	# Moyenne d'AGILITÉ des vivants, arrondie à la banquière : 7 et 8 → 7,5 → 8.
	# C'est bien l'Agilité qui compte : la Dextérité est une AUTRE caractéristique depuis que
	# le moteur distingue les deux (le VBA n'en avait qu'une). Elle ne doit rien changer ici.
	var premier := _creer_combattant("A", 0, 0)
	premier.agilite = 7
	premier.dexterite = 100
	var second := _creer_combattant("B", 0, 0)
	second.agilite = 8
	var mort := _creer_combattant("C", 0, 0)
	mort.agilite = 100
	mort.pv_actuels = 0
	_egal(regles.moyenne_agilite([premier, second, mort]), 8, "Moyenne des vivants seulement, sur l'Agilité")
	_egal(regles.moyenne_agilite([premier]), 7, "La Dextérité du même personnage ne compte pas")

	_fin("Initiative et surprise")


## ==============================================================================
## 4. MONTÉES DE NIVEAU (LES COURBES A/B/C DU VBA)
## ==============================================================================

func test_progression() -> void:
	_debut("Montée de niveau : courbes A/B/C et tirages")

	var courbe := ProgressionD100.new()

	# Les coefficients du VBA (0 / 0 / 1) donnent un gain plat, égal au tirage
	_egal(ProgressionD100.courbe(0.0, 0.0, 1.0, 7), 1.0, "Courbe du VBA : toujours 1")
	_egal(ProgressionD100.courbe(1.0, 1.0, 1.0, 2), 7.0, "Courbe quadratique complète")

	# Pourcentages : val2 % de +2, val1 % de +1, sinon rien (déterministe aux extrêmes)
	_egal(courbe.gain_caracteristique(0, 0, 1), 0, "Aucune chance : aucun gain")
	_egal(courbe.gain_caracteristique(100, 0, 1), 1, "100 % de chance simple : +1")
	_egal(courbe.gain_caracteristique(0, 100, 1), 2, "100 % de chance doublée : +2")

	# La courbe s'applique réellement au gain
	courbe.stat_a = 1.0
	courbe.stat_c = 0.0
	_egal(courbe.gain_caracteristique(100, 0, 3), 9, "Avec A = 1, le gain suit n²")

	# PV : « des » dés à « faces » + bonus, multiplié par la courbe
	courbe.stat_a = 0.0
	courbe.stat_c = 1.0
	_egal(courbe.gain_pv(1, 1, 3, 1), 4, "1d1 + 3, courbe plate")

	courbe.pv_a = 1.0
	courbe.pv_c = 0.0
	_egal(courbe.gain_pv(1, 1, 0, 3), 9, "Avec A = 1, les PV suivent n²")

	# La vigueur a sa propre courbe
	courbe.sp_a = 2.0
	courbe.sp_c = 0.0
	_egal(courbe.gain_pv(1, 1, 0, 3, false), 18, "La vigueur a ses propres coefficients")

	_fin("Montée de niveau : courbes A/B/C et tirages")


func test_arrondi_banquier() -> void:
	_debut("Arrondi bancaire de VBA (Round)")

	_egal(DiceUtils.arrondi_banquier(2.5), 2, "2,5 descend au pair")
	_egal(DiceUtils.arrondi_banquier(3.5), 4, "3,5 monte au pair")
	_egal(DiceUtils.arrondi_banquier(0.5), 0, "0,5 donne 0")
	_egal(DiceUtils.arrondi_banquier(1.5), 2, "1,5 donne 2")
	_egal(DiceUtils.arrondi_banquier(-2.5), -2, "Négatif : −2,5 donne −2")
	_egal(DiceUtils.arrondi_banquier(-3.5), -4, "Négatif : −3,5 donne −4")
	_egal(DiceUtils.arrondi_banquier(1.4), 1, "1,4 donne 1")
	_egal(DiceUtils.arrondi_banquier(2.6), 3, "2,6 donne 3")

	_fin("Arrondi bancaire de VBA (Round)")


## ==============================================================================
## 5. LE CONTRAT : LES RÈGLES N'ÉCRIVENT RIEN
## ==============================================================================

func test_aucun_effet_de_bord() -> void:
	_debut("La résolution d100 n'écrit jamais dans les fiches")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	# Cible sans défense : le jet de touche vaut alors exactement 40 + dé
	var cible := _creer_combattant("Gobelin", 0, 0)
	var cap := _creer_capacite("100", "110")

	var pv_attaquant := attaquant.pv_actuels
	var pv_cible := cible.pv_actuels

	for i in range(50):
		regles.resoudre_capacite(attaquant, cible, cap)

	_egal(cible.pv_actuels, pv_cible, "Les PV de la cible sont intacts")
	_egal(attaquant.pv_actuels, pv_attaquant, "Ceux de l'attaquant aussi")
	_egal(cible.etats_actifs.size(), 0, "Aucun état n'est ajouté")

	# C'est l'appelant qui applique le résultat
	var resultat := _resoudre_avec_jet(regles, attaquant, cible, cap, 60)
	cible.subir_degats(resultat.degats)
	_verifier(cible.pv_actuels < pv_cible, "L'appelant applique bien les dégâts renvoyés")

	_fin("La résolution d100 n'écrit jamais dans les fiches")


## ==============================================================================
## 6. LES DEUX ÉLÉMENTS (HITELEM ET DAMELEM), ET LE MOT-CLÉ « WEAPON »
## ==============================================================================

func test_immunite_elementaire() -> void:
	_debut("Immunité élémentaire : touché mais sans dégât")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	var cible := _creer_combattant("Golem", 0, 0)
	var cap := _creer_capacite("100", "200")

	# Dégâts de feu, mais un jet de touche qui ne dépend pas de l'élément : c'est le cas
	# général des données d'origine, où « HitElem » vaut « None » (⇒ AUCUN, donc aucune résistance)
	cap.parametres_d100.element = GameConstants.TypeDegats.FEU
	cap.parametres_d100.element_touche = GameConstants.TypeDegats.AUCUN
	cible.resistances[GameConstants.TypeDegats.FEU] = 100

	var resultat := _resoudre_avec_jet(regles, attaquant, cible, cap, 60)
	_egal(resultat.issue, ResultatAttaque.Issue.TOUCHE, "Une cible immunisée au feu est quand même touchée")
	_egal(resultat.degats, 0, "… mais ne subit aucun dégât")

	# Quand l'élément de touche est aussi celui des dégâts, l'immunité rend intouchable
	cap.parametres_d100.element_touche = GameConstants.TypeDegats.FEU
	var intouchable := _resoudre_avec_jet(regles, attaquant, cible, cap, 100)
	_egal(intouchable.issue, ResultatAttaque.Issue.RATE, "Avec un élément de touche, l'immunité protège")
	_egal(intouchable.degats, 0, "Aucun dégât")

	# Une faiblesse (résistance négative) augmente les dégâts
	cap.parametres_d100.element = GameConstants.TypeDegats.FROID
	cap.parametres_d100.element_touche = GameConstants.TypeDegats.AUCUN
	cible.resistances[GameConstants.TypeDegats.FROID] = -50
	var faible := _resoudre_avec_jet(regles, attaquant, cible, cap, 60)
	_verifier(faible.degats > 0, "Une faiblesse élémentaire laisse passer les dégâts")

	_fin("Immunité élémentaire : touché mais sans dégât")


## ⭐⭐⭐ CE QUE L'AUTEUR A DEMANDÉ DE VÉRIFIER (16 déc. 2026) : « vérifie bien que l'effet element touche prend
## en compte la résistance dans le calcul (exemple deathspell a element Bio, un personnage résistant à 100 % au
## bio ne peut être touché par ce sort, là il ne s'agit pas d'une résistance aux dégâts mais ce facteur est pris
## en compte dans le calcul des macros du classeur) ».
##
## La réponse est OUI, et elle est mesurée sur ses vraies données : `deathspell.tres` (élément de touche Bio) ne
## touche pas une cible résistante à 100 % au Bio (0 sur 300), tandis qu'une résistance au TRANCHANT ne la
## protège pas. La macro du classeur le dit en une ligne (GameScripts.bas:492) :
##
##     att = DoAttack(..., Cells(j, elt).Value2 * CSng(power(1, k+3)), ...)
##
## `elt` est la colonne de l'élément du pouvoir (« HitElem », k+22 avec k = 3), donc la CELLULE DE LA CIBLE
## dans cette colonne — sa résistance — multiplie le facteur de touche. Et `DoAttack` (SpecificFunctions.bas:322)
## ramène un facteur négatif à 0, puis refuse le coup naturel lui-même quand le facteur vaut 0
## (`If ... And factor <> 0 Then`), ce que `_issue_de_touche` fait à l'identique. « Ne peut pas être touché »
## est donc bien la règle, et pas seulement « ne subit pas de dégâts ».
##
## ⚠️⚠️ CE QUI RESTAIT À CORRIGER, ET QUI EST LE VRAI PIÈGE : le DÉFAUT de `element_touche`. Le classeur, quand
## il n'écrit aucun élément, lit la colonne « None » — aucune résistance. Un défaut qui vaudrait TRANCHANT ferait
## donc qu'un pouvoir n'ayant choisi aucun élément serait arrêté par la résistance au tranchant de sa cible,
## ce que le classeur ne fait jamais. Le test ci-dessous est le garde-fou de ce défaut.
func test_un_pouvoir_sans_element_de_touche_ne_subit_aucune_resistance() -> void:
	_debut("Un pouvoir qui n'écrit pas d'élément de touche n'en subit aucune résistance")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	var cible := _creer_combattant("Golem", 0, 0)
	var cap := _creer_capacite("100", "200")

	_egal(cap.parametres_d100.element_touche, GameConstants.TypeDegats.AUCUN,
		"Des paramètres neufs ne choisissent aucun élément de touche, comme la colonne « None » du classeur")

	# La cible est cuirassée contre le tranchant : sans élément choisi, cela ne doit RIEN changer.
	cible.resistances[GameConstants.TypeDegats.TRANCHANT] = 100
	var resultat := _resoudre_avec_jet(regles, attaquant, cible, cap, 60)
	_verifier(resultat.a_touche(),
		"Une résistance au tranchant n'arrête pas un pouvoir qui n'a pas choisi cet élément")

	_fin("Un pouvoir qui n'écrit pas d'élément de touche n'en subit aucune résistance")


## ⚠️ LE BUG DES « 1 DÉGÂT » : `valeurs_degats` prenait les dés de l'ARME pour socle, et
## `attaquer_avec_arme()` borne à `max(1, dégâts)` (fiche_entite.gd) : les armes du classeur valant
## « 0 », TOUTE attaque partait de 1, la Défense était retirée et le plancher du VBA ramenait le
## tout à 1 point — même sur un critique (`int(1 × 1,5)` = 1). Le VBA, lui, passe la COLONNE de
## caractéristique à DoDamage (GameScripts.bas:509) plus les dés de la CAPACITÉ (:530), et ne prend
## de l'arme que son Élément (:516).
func test_l_arme_n_ecrase_pas_la_statistique() -> void:
	_debut("Les dégâts partent de la statistique, jamais des dés de l'arme")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	attaquant.force = 16

	# Une arme qui donnerait 4 si on la prenait pour socle : 1d1 de dégâts plus la Force (+3)
	var arme := FicheItem.new()
	arme.nom = "Épée de test"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	arme.effet_value = "1d1"
	arme.effet_type = GameConstants.TypeDegats.FEU
	arme.portee = 1
	attaquant.equiper_item(arme)

	var cible := _creer_combattant("Gobelin", 0, 0)
	var cap := _creer_capacite("30", "95")
	cap.parametres_d100.element_de_l_arme = true
	cap.parametres_d100.modificateur_degats = ""

	# 1. Le mot-clé « Weapon » apporte l'ÉLÉMENT de l'arme — c'est tout ce que le VBA en prend
	var degats := regles.valeurs_degats(attaquant, cible, cap)
	_egal(degats.valeur, 40, "La statistique d'attaque est le socle, les 4 dégâts de l'arme ne la remplacent pas")
	_egal(degats.element, GameConstants.TypeDegats.FEU, "L'élément des dégâts vient de l'arme")

	# 2. Les dés de la CAPACITÉ s'ajoutent à la statistique (la colonne « DamVal » du classeur)
	cap.parametres_d100.modificateur_degats = "1d1"
	_egal(regles.valeurs_degats(attaquant, cible, cap).valeur, 41, "Les dés de la capacité s'ajoutent")

	# 3. L'attaque de base : la statistique seule — surtout pas le 1 de l'arme
	var base := regles.valeurs_degats(attaquant, cible, null)
	_egal(base.valeur, 40, "L'attaque de base vaut la statistique, même quand l'arme n'a aucun dé")

	# 4. LE CAS RÉEL : une arme du classeur — « effet_value » à 0, donc aucun dé, mais un E-Att de 5.
	# Elle ne fait pas tomber les dégâts à 1 : elle les AUGMENTE, par son bonus d'attaque, puisque
	# c'est ainsi qu'elle entre dans la statistique (40 + 5).
	var nue := _creer_combattant("Ragnar au couteau", 40, 0)
	var couteau := FicheItem.new()
	couteau.nom = "Hunt knife"
	couteau.type = GameConstants.TypeItem.ARME
	couteau.emplacement = GameConstants.SlotType.MAIN_D
	couteau.effet_value = "0"
	couteau.bonus_attaque = 5
	couteau.portee = 1
	nue.equiper_item(couteau)
	_egal(
		regles.valeurs_degats(nue, cible, null).valeur,
		45,
		"Une arme sans dé pèse quand même : elle ajoute son E-Att (+5)"
	)

	_fin("Les dégâts partent de la statistique, jamais des dés de l'arme")


## ==============================================================================
## 8. LA RÉSISTANCE AU-DELÀ DE 100 % DANS LE SYSTÈME D100
## ==============================================================================

func test_absorption_d100() -> void:
	_debut("Au-delà de 100 %, le d100 aussi nourrit la cible au lieu de la blesser")

	var regles := ReglesD100.new()
	var attaquant := _creer_combattant("Ragnar", 40, 0)
	var cap := _creer_capacite("50", "95")
	# L'élément des DÉGÂTS est distinct de celui du jet de touche, comme dans le VBA :
	# la résistance testée ici ne rend donc pas la cible plus difficile à toucher.
	cap.parametres_d100.element = GameConstants.TypeDegats.FEU

	var temoin := _creer_combattant("Témoin", 0, 10)
	var reference := _resoudre_avec_jet(regles, attaquant, temoin, cap, 60)
	_egal(reference.issue, ResultatAttaque.Issue.TOUCHE, "Le témoin est touché")
	_verifier(reference.degats >= 4, "Le témoin encaisse des dégâts mesurables (%d)" % reference.degats)
	_egal(reference.soins, 0, "Sans résistance, aucun soin")

	# 100 % PILE : intouchable, et rien à se mettre sous la dent — c'est le seuil exact
	var immunise := _creer_combattant("Colosse", 0, 10)
	immunise.resistances[GameConstants.TypeDegats.FEU] = 100
	var bloque := _resoudre_avec_jet(regles, attaquant, immunise, cap, 60)
	_egal(bloque.degats, 0, "100 % : l'attaque n'entame pas la cible")
	_egal(bloque.soins, 0, "…et à 100 % pile, elle ne se nourrit pas encore")

	# 150 % : la cible se nourrit de la moitié des dégâts bruts et n'encaisse rien. Le facteur
	# de résistance du système (_facteur) ramène les dégâts à zéro au-delà de 100 %, donc les
	# PV rendus se comptent sur un tirage calculé SANS ce facteur — c'est le « brut » de
	# ReglesCombat.mitiger, celui que l'ancienne absorption se partageait.
	var elementaire := _creer_combattant("Élémentaire", 0, 10)
	elementaire.resistances[GameConstants.TypeDegats.FEU] = 150
	var nourri := _resoudre_avec_jet(regles, attaquant, elementaire, cap, 60)
	_egal(nourri.degats, 0, "Au-delà de 100 %, rien n'atteint la cible")
	_verifier(
		nourri.soins > 0,
		"…et elle rend des PV, comptés sur les dégâts bruts (%d, pour un témoin à %d)"
			% [nourri.soins, reference.degats]
	)

	# Le raccourci d'entier rend bien 0 dégât. Il perd les PV rendus, c'est écrit dans son
	# commentaire : les écrans passent par resoudre_defenses().
	_egal(
		regles.appliquer_defenses(10, GameConstants.TypeDegats.FEU, elementaire), 0,
		"Le raccourci ne laisse rien passer d'un élément qui nourrit"
	)

	_fin("Au-delà de 100 %, le d100 nourrit la cible au lieu de la blesser")


## ==============================================================================
## 9. LE TEST DE COMPÉTENCE : C'EST ICI QUE LE POURCENTAGE VIT
## ==============================================================================

func test_competence_d100() -> void:
	_debut("La compétence d100 : stat brute + compétence + bonus, en % contre une cible")

	# La fiche lit le SYSTÈME DE LA PARTIE pour son total de compétence : on joue cet essai en d100.
	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles := ReglesD100.new()
	# La caractéristique de la compétence se LIT au catalogue (elle dépend du dossier actif).
	var stat := GameConstants.get_stat_caracteristique_competence("perception")
	var perso := _creer_combattant("Ragnar", 0, 0)
	perso.set(stat, 7)
	perso.perception = 2
	perso.rangs_competences["perception"] = 3

	# Compétence totale = stat base (valeur brute) + compétence (champ + points) + bonus.
	_egal(perso.get_total_competence("perception"), 7 + 2 + 3, "Le total d'une compétence d100")
	_egal(perso.get_bonus_competence("perception"), 2 + 3, "Le bonus de compétence porte le champ ET les points")
	_egal(perso.get_modificateur(stat), Formules.modificateur(7), "Le modificateur d20 existe toujours (d20)")
	_egal(perso.get_total_competence("perception"), 12, "Le modificateur d20 n'entre PAS dans le total d100")

	# Seuil (%) = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95).
	var cible := ReglesCombat.CIBLE_D100_DEFAUT
	var difficulte := ReglesCombat.DIFFICULTE_D100_DEFAUT
	_egal(
		regles.seuil_competence(perso, "perception"), cible + 12 - difficulte,
		"Sans paramètres : la cible et la difficulté par défaut"
	)
	_egal(regles.seuil_competence(perso, "perception", cible, 10), cible + 12 - 10, "La difficulté d100 retire du seuil")
	_egal(
		regles.seuil_competence(perso, "perception", cible, 200), ReglesD100.SEUIL_COMPETENCE_MIN,
		"Un gros retard laisse malgré tout le plancher, pour qu'un jet reste possible"
	)
	var tres_doue := _creer_combattant("Doué", 0, 0)
	tres_doue.set(stat, 100)
	_egal(
		regles.seuil_competence(tres_doue, "perception"), ReglesD100.SEUIL_COMPETENCE_MAX,
		"…et le plafond, pour que l'échec reste possible"
	)

	# Le CHECK PASSIF est un jet DU MOTEUR : 1d100 ≤ clamp(cible_d100 + BONUS_PASSIF + compétence totale
	# − difficulté_d100, 5, 95) ; le score stable qui classe le groupe reste get_score_passif.
	var seuil_passif := regles.seuil_competence(perso, "perception", cible + ReglesD100.BONUS_PASSIF, difficulte)
	var passif := regles.resoudre_competence(perso, "perception", 0, true, cible, difficulte)
	_verifier(passif.jet >= 1 and passif.jet <= 100, "Le check passif lance un d100 (%d)" % passif.jet)
	_egal(passif.total, seuil_passif, "Le seuil passif ajoute le bonus passif au seuil")
	_egal(passif.reussi, passif.jet <= passif.total, "Le passif réussit en passant sous son seuil")
	_verifier(not passif.actif, "…et il s'annonce comme passif")
	_verifier(passif.detail.contains("1d100"), "Le détail annonce le dé : %s" % passif.detail)
	_egal(passif.get_marge(), passif.total - passif.jet, "La marge d100 est l'écart du seuil au jet")
	_egal(
		regles.get_score_passif(perso, "perception"), perso.get_total_competence("perception"),
		"Le score passif stable d100 est la compétence totale"
	)

	# Le jet ACTIF passe SOUS le seuil, comme un jet de sauvegarde de ce système
	var actif := regles.resoudre_competence(perso, "perception", 0, false, cible, 0)
	_verifier(actif.jet >= 1 and actif.jet <= 100, "Le jet est un d100 (%d)" % actif.jet)
	_egal(actif.reussi, actif.jet <= actif.total, "…et il réussit en passant sous le seuil")
	_verifier(actif.detail.contains("1d100"), "Le détail annonce le jet : %s" % actif.detail)
	_egal(actif.get_marge(), actif.total - actif.jet, "La marge active aussi est seuil − jet")
	_egal(actif.bonus, 5, "Le résultat porte le bonus de compétence joué (champ + points)")
	_egal(actif.modificateur, 7, "…et la caractéristique BRUTE (pas son modificateur d20)")
	_verifier(not regles.resoudre_competence(null, "perception", 0).valide, "Sans fiche, aucun test")

	# Une CARACTÉRISTIQUE PURE suit la même échelle, sans bonus de compétence.
	_egal(
		regles.resoudre_caracteristique(perso, GameConstants.Abilities.NONE, 0).valide, false,
		"Abilité NONE : aucun test"
	)
	for candidat in [
		GameConstants.Abilities.STRENGTH, GameConstants.Abilities.DEXTERITY,
		GameConstants.Abilities.CONSTITUTION, GameConstants.Abilities.INTELLIGENCE,
		GameConstants.Abilities.WISDOM, GameConstants.Abilities.AGILITY,
		GameConstants.Abilities.MENTAL, GameConstants.Abilities.CHANCE
	]:
		if FicheEntite.nom_stat_pour_ability(candidat) != stat:
			continue
		_egal(
			regles.seuil_caracteristique(perso, candidat), cible + 7,
			"Une caractéristique pure : cible + valeur brute (%s)" % stat
		)

	# En d100, les POINTS comptent ; un degré de maîtrise (d20) ne compte pas.
	perso.degres_competences["perception"] = 2.0
	_egal(perso.get_total_competence("perception"), 12, "Un degré d'expertise ne compte pas en d100")
	_egal(perso.get_marque_competence("perception"), "", "Pas de sigle de maîtrise en d100")

	GameState.systeme_de_regles = systeme_avant
	_fin("La compétence d100 : stat brute + compétence + bonus, en % contre une cible")


## ==============================================================================
## LE SECOND JET DU CLASSEUR (DoEffect) — « l'effet de cette action s'applique-t-il ? »
## ==============================================================================

## ⭐ UN POUVOIR DU CLASSEUR A DEUX JETS, PAS UN SEUL : celui de la TOUCHE (les colonnes « Hit* »,
## `DoAttack`) et celui de son EFFET (les colonnes « Eff* », `DoEffect`). Une attaque empoisonneuse
## peut donc porter sans empoisonner. Le bit P_SECONDARY annonce ce second jet, et P_ALWAYS le force
## au succès — le VBA l'écrit en toutes lettres : « if action always success, secondary too ».
func test_le_second_jet_du_classeur() -> void:
	_debut("L'effet secondaire du classeur dépend de son propre jet")

	var regles := ReglesD100.new()
	var attaquant := FicheEntite.new()
	attaquant.nom = "Ragnar"
	attaquant.force = 10
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	cible.constitution = 10

	# « Poison attack » : une attaque (Att contre Def) qui EMPOISONNE si son second jet réussit.
	var pouvoir: FicheCapacite = load("res://Resources/Powers/d100_ps4/poison_attack.tres")
	_verifier(pouvoir != null, "« Poison attack » est au catalogue")
	if pouvoir == null:
		_fin("L'effet secondaire du classeur dépend de son propre jet")
		return
	var params: ParametresD100 = pouvoir.parametres_d100
	_egal(params.secondaire, true, "Le pouvoir annonce un second effet (bit P_SECONDARY)")
	_egal(params.stat_attaque_effet, "force", "…qui attaque par la Force (colonne EffAtt)")
	_egal(params.stat_defense_effet, "constitution", "…contre la Constitution (EffDef)")
	_egal(params.seuil_effet, "50", "…avec un seuil de 50 (Eff TV, la « Target value »)")
	_egal(params.element_effet, GameConstants.TypeDegats.BIO, "…et l'élément qui le module (SecElem)")

	# Un pouvoir SANS ce bit n'a pas de second jet du tout : c'est le cas de l'immense majorité.
	var foi: FicheCapacite = load("res://Resources/Powers/d100_ps4/foi.tres")
	_egal(foi.parametres_d100.secondaire, false, "Foi n'annonce aucun second effet")
	_verifier(
		not regles.resoudre_effet_secondaire(attaquant, cible, foi),
		"…donc son second jet n'existe jamais"
	)

	# Le jet lui-même : une Force très au-dessus du seuil le fait tomber presque toujours, une Force
	# nulle presque jamais. Les deux extrêmes restent possibles (le classeur garde l'échec critique
	# et le dé parfait), on mesure donc une proportion sur cent jets, jamais un coup.
	attaquant.force = 300
	var reussites := 0
	for i in range(100):
		if regles.resoudre_effet_secondaire(attaquant, cible, pouvoir):
			reussites += 1
	_verifier(reussites >= 80, "300 de Force contre un seuil de 50 : l'effet tombe (%d/100)" % reussites)

	attaquant.force = 0
	var echecs := 0
	for i in range(100):
		if not regles.resoudre_effet_secondaire(attaquant, cible, pouvoir):
			echecs += 1
	_verifier(echecs >= 40, "Sans Force, il tombe rarement (%d/100)" % echecs)

	# P_ALWAYS : le second effet d'une action qui réussit toujours réussit toujours.
	var toujours := FicheCapacite.new()
	toujours.nom = "Bénédiction éternelle"
	var ses_params := ParametresD100.new()
	ses_params.secondaire = true
	ses_params.touche_toujours = true
	ses_params.seuil_effet = "100"
	ses_params.stat_defense_effet = "constitution"
	toujours.parametres_d100 = ses_params
	cible.constitution = 90
	_verifier(
		regles.resoudre_effet_secondaire(attaquant, cible, toujours),
		"Avec P_ALWAYS, le second effet réussit malgré un seuil de 100 et 90 de Constitution"
	)

	_fin("L'effet secondaire du classeur dépend de son propre jet")


## ==============================================================================
## LA POSTURE DÉFENSIVE (l'action « Défense » du classeur)
## ==============================================================================

## ⭐ « DEFENSE » : le classeur en fait un ÉTAT (ApplyStatus(i, DEFENSE)) et le lit SUR LA CIBLE au
## moment des dégâts — « If GetStatus(j, DEFENSE) Then defstate = DEFENSE_FACTOR » — en précisant
## qu'il ne s'applique QU'AUX DÉGÂTS DE PV : « only apply to hp damage ! ». La réduction porte sur
## le FACTEUR (off × 0,75 − def), pas sur le résultat, exactement comme DoDamage le reçoit.
func test_la_posture_defensive() -> void:
	_debut("La posture défensive réduit les dégâts de PV, et rien d'autre")

	# ⚠️ Le combat doit être EN d100 : « attaque » ne se calcule pas pareil dans les deux systèmes
	# (Force ici, table de la classe en d20), et la posture n'est pas lue de la même façon.
	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles := ReglesD100.new()
	var attaquant := FicheEntite.new()
	attaquant.nom = "Ragnar"
	attaquant.force = 30
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	cible.pv_max = 500
	cible.pv_actuels = 500
	cible.constitution = 10

	# Un pouvoir NU, sans variance et sans critique : sa valeur est alors EXACTE, ce qui rend la
	# posture mesurable au point près (30 − 10 = 20).
	var params := ParametresD100.normaux()
	params.variance_degats = 0.0
	params.touche_toujours = true
	params.autorise_critique = false
	params.stat_defense_degats = "constitution"
	var coup := FicheCapacite.new()
	coup.nom = "Attaque"
	coup.parametres_d100 = params

	var debout := regles.resoudre_capacite(attaquant, cible, coup)
	_egal(debout.degats, 20, "Debout, la cible encaisse 30 − 10 = 20")

	# L'état se pose par le même chemin que le bouton « Défense » du combat (voir _resoudre_action_joueur).
	cible.appliquer_statut("defense")
	_verifier(cible.a_le_statut("defense"), "La cible se met en posture défensive")
	var en_garde := regles.resoudre_capacite(attaquant, cible, coup)
	_egal(en_garde.degats, 12, "…et elle encaisse 30 × 0,75 − 10 = 12, pas 20")

	# Le MÊME pouvoir, mais un SOIN : la posture ne le touche pas du tout.
	var params_soin := ParametresD100.normaux()
	params_soin.type_effet = GameConstants.Effect.HEAL
	params_soin.cible_effet = GameConstants.EffectTarget.HP
	params_soin.variance_degats = 0.0
	params_soin.touche_toujours = true
	params_soin.autorise_critique = false
	params_soin.stat_defense_degats = "constitution"
	var soin := FicheCapacite.new()
	soin.nom = "Res"
	soin.parametres_d100 = params_soin
	var rendu := regles.resoudre_capacite(attaquant, cible, soin)
	_egal(rendu.degats, 20, "Un soin n'en subit rien : « only apply to hp damage »")

	GameState.systeme_de_regles = systeme_avant
	_fin("La posture défensive réduit les dégâts de PV, et rien d'autre")


## ⭐ CE QU'UN POUVOIR DU CLASSEUR FAIT, L'IA DOIT LE LIRE DANS SES PARAMÈTRES : un pouvoir du d100
## ne porte AUCUN effet (voir ParametresD100), et c'est exactement ainsi que le VBA d'origine s'y
## prend — son IA regarde les colonnes « Type » et « Target » (GameScripts.bas:737-778). Sans cette
## lecture, les 129 pouvoirs offensifs du catalogue passaient pour des pouvoirs inertes : aucun
## monstre d100 ne lançait jamais ses attaques spéciales.
func test_l_ia_reconnait_ce_que_fait_un_pouvoir() -> void:
	_debut("L'IA reconnaît les dégâts, les soins et les renforts d'un pouvoir du classeur")

	var regles := ReglesD100.new()
	var attaque := _pouvoir(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "Attack")
	_verifier(regles.est_offensive(attaque), "« Damage » sur les PV est offensif")
	_verifier(
		not regles.est_soin(attaque) and not regles.est_renfort(attaque),
		"…et ce n'est ni un soin ni un renfort"
	)

	var affaiblissement := _pouvoir(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "War cry")
	_verifier(regles.est_offensive(affaiblissement), "« Damage » sur une statistique est offensif")

	var soin := _pouvoir(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "Res")
	_verifier(regles.est_soin(soin), "« Boost » sur les PV est un soin")

	var renfort := _pouvoir(GameConstants.Effect.BOOST, GameConstants.EffectTarget.FOR, "Boost")
	_verifier(regles.est_renfort(renfort), "« Boost » sur une statistique est un renfort")

	# Un pouvoir SANS VALEUR — mort subite, délivrance, simple jet — ne fait rien qu'une valeur
	# puisse dire : le classeur le traite à part, et l'IA ne doit pas le prendre pour un coup.
	var mort := _pouvoir(GameConstants.Effect.EXECUTION, GameConstants.EffectTarget.HP, "Death")
	mort.parametres_d100.porte_une_valeur = false
	_verifier(not regles.est_offensive(mort), "Un pouvoir sans valeur n'est pas une attaque")

	# Le d20 garde sa lecture : les EFFETS écrits dans la capacité.
	var d20 := ReglesD20.new()
	_verifier(not d20.est_offensive(attaque), "Le d20 ne lit pas les paramètres du classeur")
	var boule := FicheCapacite.new()
	boule.nom = "Boule de feu"
	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	boule.effets.append(degats)
	_verifier(d20.est_offensive(boule), "Une capacité à effet de dégâts est offensive en d20")

	# …et sur le VRAI catalogue : ses pouvoirs sont enfin vus pour ce qu'ils font.
	var vraie: FicheCapacite = load("res://Resources/Powers/d100_ps4/poison_attack.tres")
	_verifier(
		vraie != null and regles.est_offensive(vraie),
		"« Poison attack » du catalogue est offensif (sans aucun effet écrit)"
	)

	_fin("L'IA reconnaît les dégâts, les soins et les renforts d'un pouvoir du classeur")


## ⭐⭐⭐ CE QUE L'IA D'UN MONSTRE PEUT LANCER SUR UN ENNEMI — la question de l'auteur (16 déc. 2026) :
## « j'aimerais aussi que tu checkes Lashiec s'il n'a pas d'erreur dans le tres du monstre pour toi car il n'a
## utilisé qu'une seule attaque: thunder halbert (alors qu'il est censé en avoir d'autres) ».
##
## MESURÉ : son `.tres` de monstre est fidèle au classeur et ses cinq pouvoirs sont utilisables, mais
## `est_offensive` — qui exige une VALEUR — n'en laissait que deux à l'IA : « Possession » (Effect → Sleep) et
## « DeathSpell » (Death) n'en portent aucune, et ne pouvaient donc JAMAIS sortir, quel que soit le jet de
## `ai_bit`. `est_hostile` est la question de l'IA : ce pouvoir s'en prend-il au camp d'en face, et fait-il
## quelque chose ? — et ce sont ici des pouvoirs MONTÉS À LA MAIN, pas des entrées du catalogue.
func test_l_ia_peut_lancer_un_pouvoir_qui_ne_frappe_pas() -> void:
	_debut("L'IA peut lancer un sommeil ou une mort subite, pas seulement un coup")

	var regles := ReglesD100.new()

	# UN SOMMEIL, monté comme « Possession » du classeur : « Effect » → Sleep, aucune valeur. ⭐⭐⭐⭐⭐ L'ÉTAT
	# D'UN POUVOIR DU CLASSEUR VIT DANS SON GROUPE (5 janv. 2027) : le champ `FicheCapacite.statut_inflige` a
	# été RETIRÉ, et c'est `ParametresD100.statut_principal` — quelques lignes plus bas — qui le porte.
	var sommeil := FicheCapacite.new()
	sommeil.nom = "Possession"
	sommeil.cible = GameConstants.Target.ENEMY
	sommeil.cost = GameConstants.AbilityCost.ATWILL
	var params_sommeil := ParametresD100.normaux()
	params_sommeil.porte_une_valeur = false
	params_sommeil.statut_principal = GameConstants.EffetDuClasseur.SOMMEIL
	sommeil.parametres_d100 = params_sommeil
	_verifier(
		not regles.est_offensive(sommeil),
		"Un pouvoir de sommeil n'est pas une ATTAQUE : il ne frappe pas"
	)
	_verifier(regles.est_hostile(sommeil), "…mais l'IA peut le lancer : il vise l'ennemi et il endort")

	# UNE MORT SUBITE, montée comme « DeathSpell » : « Death », aucune valeur non plus — mais un EFFET.
	var mort := FicheCapacite.new()
	mort.nom = "DeathSpell"
	mort.cible = GameConstants.Target.ENEMY
	mort.cost = GameConstants.AbilityCost.ATWILL
	var params_mort := ParametresD100.normaux()
	params_mort.porte_une_valeur = false
	params_mort.type_effet = GameConstants.Effect.EXECUTION
	mort.parametres_d100 = params_mort
	var execution := EffetCapacite.new()
	execution.type = GameConstants.Effect.EXECUTION
	mort.effets.append(execution)
	_verifier(
		not regles.est_offensive(mort),
		"Une mort subite sans valeur n'est pas une attaque non plus"
	)
	_verifier(regles.est_hostile(mort), "…et elle est hostile : l'IA doit pouvoir la lancer")

	# LA FICHE QUI LES PORTE : les trois pouvoirs sont bien dans ce que l'IA peut tirer.
	var coup := _pouvoir(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "Coup de hallebarde")
	coup.cible = GameConstants.Target.ENEMY
	coup.cost = GameConstants.AbilityCost.ATWILL
	var monstre := FicheEntite.new()
	monstre.nom = "Un boss"
	monstre.capacites_innées.assign([sommeil, mort, coup])
	var tirables: Array[FicheCapacite] = []
	for cap: FicheCapacite in monstre.get_capacites_utilisables():
		if regles.est_hostile(cap):
			tirables.append(cap)
	_egal(tirables.size(), 3, "Les trois pouvoirs du boss sont tirables par l'IA")

	# ⚠️ CE QUI NE DOIT PAS PASSER POUR AUTANT : un soin n'est jamais hostile, même si sa cible dit le
	# contraire, et un pouvoir VIDE (rien à faire, donc rien à lancer) ne mérite pas un tour.
	var soin := _pouvoir(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "Res")
	soin.cible = GameConstants.Target.ENEMY
	_verifier(
		not regles.est_hostile(soin),
		"Un soin n'est pas hostile, même quand sa cible prétend le contraire"
	)

	var vide := FicheCapacite.new()
	vide.nom = "Rien"
	vide.cible = GameConstants.Target.ENEMY
	vide.cost = GameConstants.AbilityCost.ATWILL
	var params_vide := ParametresD100.normaux()
	params_vide.porte_une_valeur = false
	vide.parametres_d100 = params_vide
	_verifier(not regles.est_hostile(vide), "Un pouvoir qui ne fait rien ne mérite pas un tour")

	_fin("L'IA peut lancer un sommeil ou une mort subite, pas seulement un coup")


## ⭐⭐⭐ UNE SEULE VALEUR POUR UNE SEULE RÈGLE (nettoyage du 10 déc. 2026) : le facteur de coup critique
## vivait DEUX FOIS — `GameConstants.BASE_CRIT_MULTIPLIER` (celui que le d20 lit, regles_d20.gd) et une
## constante locale `CRITICAL_VALUE` dans ce fichier, avec le même 1,5 recopié. Il ne reste que celle du
## catalogue des constantes : le jour où l'auteur règle le critique, c'est UN chiffre qu'il change.
func test_le_critique_ne_vaut_qu_une_fois() -> void:
	_debut("Le facteur de critique n'est écrit qu'une seule fois")
	var script: GDScript = load("res://Engine/regles/regles_d100.gd") as GDScript
	var constantes := script.get_script_constant_map()
	_verifier(
		not constantes.has("CRITICAL_VALUE"),
		"ReglesD100 ne porte plus sa propre valeur de critique (elle vit dans GameConstants)"
	)
	_verifier(
		GameConstants.BASE_CRIT_MULTIPLIER > 1.0,
		"Le facteur du catalogue est bien une majoration (%s)" % str(GameConstants.BASE_CRIT_MULTIPLIER)
	)
	_fin("Le facteur de critique n'est écrit qu'une seule fois")


## ⭐⭐⭐⭐⭐ L'ATTAQUE DE BASE — celle qui ne déclare AUCUNE capacité (49 monstres du d100, ET TOUS LES
## PERSONNAGES) : elle se juge sur la paire écrite en tête de ReglesD100, et sur son seuil. Ces valeurs sont
## LUES, jamais recopiées : l'auteur les déplace quand il veut.
##
## ⚠️ CE TEST NE DIT RIEN DES DONNÉES DU CATALOGUE — ni ce que porte `attack.tres`, ni ce que valent les
## constantes. Il vérifie le MÉCANISME : l'attaque sans capacité suit ces constantes, et une capacité garde
## les siennes.
func test_l_attaque_de_base_suit_les_constantes_du_haut_du_fichier() -> void:
	_debut("L'attaque de base se juge sur la paire déclarée en tête de ReglesD100")

	var regles := ReglesD100.new()
	var sans_capacite := regles.parametres_de(null)
	_egal(sans_capacite.stat_attaque, ReglesD100.ATTAQUE_DE_BASE_STAT_ATTAQUE, "La statistique d'attaque de l'attaque de base")
	_egal(sans_capacite.stat_defense, ReglesD100.ATTAQUE_DE_BASE_STAT_DEFENSE, "Sa statistique de défense")
	_egal(sans_capacite.seuil_touche, ReglesD100.ATTAQUE_DE_BASE_SEUIL_DE_TOUCHE, "Son seuil de touche")
	# ⭐⭐⭐⭐ ET VOICI LE PIÈGE DU 24 DÉC. 2026, CELUI QUE CET ESSAI A LAISSÉ PASSER — retour de l'auteur en pleine
	# partie : « les dégâts sont complètement faussés, ils utilisent attaque vs agilité ».
	#
	# ⚠️⚠️ UN `stat_defense_degats` VIDE NE VAUT PAS « defense », IL VAUT « LA MÊME QUE LA TOUCHE » (voir la règle du
	# vide, appliquée par ReglesD100.valeurs_degats et ApercuDuCoup). Cet essai comparait donc la valeur à CELLE DES
	# DÉFAUTS — c'est-à-dire au vide — et certifiait ainsi précisément ce qui cassait : les dégâts de TOUS LES
	# PERSONNAGES se sont mis à se calculer contre l'agilité sans qu'un seul essai rougisse.
	#
	# ⭐⭐ CE QUI SE VÉRIFIE ICI N'EST DONC PAS UNE VALEUR MAIS LE MÉCANISME : la paire des dégâts d'une attaque de base
	# ne doit pas dépendre de sa paire de touche. Un essai qui lit une constante reste juste si l'auteur la déplace ;
	# un essai qui compare à un défaut ne dit rien du tout.
	var suit_la_touche := sans_capacite.stat_defense_degats.strip_edges().is_empty() \
		or sans_capacite.stat_defense_degats == sans_capacite.stat_defense
	_verifier(not suit_la_touche, "La défense des DÉGÂTS ne suit pas la défense de la TOUCHE")
	_egal(sans_capacite.stat_degats, ReglesD100.ATTAQUE_DE_BASE_STAT_DEGATS, "La statistique de dégâts du repli")
	_egal(
		sans_capacite.stat_defense_degats, ReglesD100.ATTAQUE_DE_BASE_STAT_DEFENSE_DEGATS,
		"…et celle qui défend les dégâts"
	)

	# Une capacité garde SES colonnes : le repli ne les écrase pas.
	var capacite := _creer_capacite("100", "200")
	capacite.parametres_d100.stat_attaque = "force"
	_egal(regles.parametres_de(capacite).stat_attaque, "force", "Une capacité garde la statistique qu'elle déclare")
	_egal(regles.parametres_de(capacite).seuil_touche, "100", "…et son propre seuil de touche")

	# Et le MÉCANISME jusqu'au bout : c'est bien la caractéristique déclarée qui entre dans le coup. On met une
	# valeur dans la statistique des constantes, et une autre (différente) dans l'ancienne paire : le coup doit
	# lire la première.
	var jauge := 40
	var attaquant := _creer_combattant("Ragnar", jauge + 7, 0)
	attaquant.set(ReglesD100.ATTAQUE_DE_BASE_STAT_ATTAQUE, jauge)
	_egal(regles.bonus_attaque(attaquant), jauge, "Le coup lit la statistique déclarée, pas l'ancienne paire")
	_egal(
		regles.resoudre_attaque(attaquant, _creer_combattant("Gobelin", 0, 0)).attaque,
		jauge,
		"…et c'est cette valeur qui entre dans le jet"
	)

	_fin("L'attaque de base se juge sur la paire déclarée en tête de ReglesD100")


## Un pouvoir du classeur tel que l'import l'écrit : ses paramètres portent tout ce qu'il fait.
func _pouvoir(type_effet: GameConstants.Effect, cible: GameConstants.EffectTarget, nom: String) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	var params := ParametresD100.normaux()
	params.type_effet = type_effet
	params.cible_effet = cible
	cap.parametres_d100 = params
	return cap
