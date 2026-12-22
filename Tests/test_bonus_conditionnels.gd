extends Node

## ⭐⭐⭐⭐⭐ LES EFFETS CONDITIONNELS, ÉPROUVÉS SUR DE VRAIS OBJETS (22 déc. 2026).
##
## Demande de l'auteur : « le but de tout ça c'est de pouvoir poser sur un objet ou une capacité un ou plusieurs
## "effets" (nos fameuses ficheeffet capable de faire X choses différentes) conditionnel quand on utilise cet objet
## contre : 1. une race 2. une classe 3. une catégorie de la liste (SRPG_categorie) — ces effets sont au bénéfice du
## porteur vs la catégorie/classe/race si strong_vs, au détriment du porteur si weak_vs ».
##
## ⚠️⚠️ SA CORRECTION DU MÊME JOUR A CHANGÉ LA FORME, ET CET ESSAI LA VERROUILLE : la donnée vit sur la FICHE
## (`EffetConditionnel` porté par `FicheItem` / `FicheCapacite`), plus dans une constante du code — « je ne comprends
## pas le principe d'avoir ce BONUS_CONTRE_PEUBLES qui liste une constante de bonus dans le code (ça pollue les
## milliers de constantes qu'on a déjà) ». Il n'y a donc PLUS de table à injecter : l'essai monte ses objets, comme
## partout ailleurs dans ce projet.
##
## CE QU'IL PROUVE, DANS CET ORDRE :
##   1. les TROIS sujets parlent — une race, une classe, une catégorie — et un objet neuf n'en a aucun ;
##   2. l'effet va à SON PORTEUR : l'arme qui vise donne son bonus au frappeur, la pièce portée protège celui qui la
##      porte (l'armure qui protège mieux contre une catégorie) ;
##   3. il entre VRAIMENT dans les deux étapes du coup — le dé, puis les dégâts — et il n'ajoute AUCUN dé : deux coups
##      à GRAINE ÉGALE, avec et sans l'objet, tirent les mêmes dés, donc l'écart mesuré EST l'effet ;
##   4. l'APERÇU annonce ce que le dé fait — il est MESURÉ sur des milliers de coups, comme le fait déjà
##      `Tests/test_chances_de_toucher.gd` pour les pourcentages.

## Assez de coups pour que le hasard se taise, assez peu pour que l'essai reste rapide.
const COUPS := 2000
## L'écart toléré, en points de pourcentage (même mesure que `test_chances_de_toucher.gd`).
const TOLERANCE := 5.0
## Une graine fixe : l'essai est reproductible, et un écart se voit au lieu de dépendre du hasard.
const GRAINE := 20261222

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


## ⭐⭐ LES PEUPLES DE L'ESSAI, LUS DANS LES TABLES DE NOMS DU JEU (`NOMS_RACES` / `NOMS_CLASSES`) : aucun identifiant
## n'est écrit à la main, donc une race renommée demain ne cassera pas cet essai.
##
## Rend `[race visée, classe visée, autre race, autre classe]`, choisis pour que les quatre noms DIFFÈRENT deux à deux.
func _un_peuple() -> Array:
	var races: Array = GameConstants.NOMS_RACES.keys()
	var classes: Array = GameConstants.NOMS_CLASSES.keys()
	var cible: Array = [races[0], classes[0]]
	var autre: Array = []
	for race in races:
		for classe in classes:
			if race != cible[0] and classe != cible[1]:
				autre = [race, classe]
				break
		if not autre.is_empty():
			break
	assert(cible.size() == 2 and autre.size() == 2, "L'essai a besoin de deux couples de peuples distincts")
	return [cible[0], cible[1], autre[0], autre[1]]


## ⚠️ UN COMBATTANT MONTÉ ICI, jamais lu dans les ressources de l'auteur.
func _un_combattant(nom: String, race: Variant, classe: Variant) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.level = 1
	fiche.pv_max = 200
	fiche.pv_actuels = 200
	fiche.force = 10
	fiche.dexterite = 10
	fiche.constitution = 10
	fiche.classe_armure = 10
	fiche.race = race
	fiche.classe = classe
	return fiche


## ⚠️ UN OBJET MONTÉ ICI, et ÉQUIPÉ par la règle du jeu : un objet se porte par son TYPE et son EMPLACEMENT (voir
## `FicheEntite.equiper_item`), et il doit être au sac avant d'être pris en main.
func _un_objet(fiche: FicheEntite, nom: String, categorie: String,
		entrees: Array[EffetConditionnel]) -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = nom
	objet.type = GameConstants.TypeItem.ARME
	objet.emplacement = GameConstants.SlotType.MAIN_D
	objet.srpg_categorie = categorie
	objet.effets_conditionnels = entrees
	fiche.inventaire.append(objet)
	fiche.equiper_item(objet)
	return objet


## UN EFFET D'ESSAI : ce qu'il vise (`cible_stat`) et ce qu'il vaut (`formule`). ⚠️ La valeur est un ENTIER, comme
## l'essai l'exige : une formule à dés serait lue à sa moyenne (voir `BonusConditionnels`), et l'essai mesure alors un
## demi-point, ce qui ne prouverait rien de net.
func _un_effet(cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.cible_stat = cible
	effet.formule = formule
	return effet


## UNE ENTRÉE CONDITIONNELLE : son campement, ce qu'elle regarde, et ce qu'elle fait.
func _une_entree(avantage: EffetConditionnel.Avantage, categorie: String, race: Variant, classe: Variant,
		effets: Array[EffetCapacite]) -> EffetConditionnel:
	var entree := EffetConditionnel.new()
	entree.avantage = avantage
	if not categorie.is_empty():
		entree.categories = ([categorie] as Array[String])
	if race != null:
		entree.races = ([race] as Array[GameConstants.Races])
	if classe != null:
		entree.classes = ([classe] as Array[GameConstants.Classes])
	entree.effets = effets
	return entree


## ⚠️ UNE GRAINE DONT LE COUP PORTE SANS L'OBJET, ET SANS CRITIQUE : un dé qui rate ne dirait rien des dégâts, et un
## critique multiplierait l'effet par 1,5. La recherche est déterministe. Rend -1 si elle n'en trouve pas.
func _une_graine_qui_touche(regles: ReglesD20, attaquant: FicheEntite, defenseur: FicheEntite) -> int:
	for essai in range(1, 500):
		seed(GRAINE + essai)
		var resultat := regles.resoudre_attaque(attaquant, defenseur)
		if resultat.a_touche() and not resultat.est_critique():
			return GRAINE + essai
	return -1


## ⭐ LE TAUX RÉEL : on fait jouer le combat, et on compte les coups qui PORTENT.
func _taux_reel(regles: Variant, attaquant: FicheEntite, defenseur: FicheEntite) -> float:
	var portes := 0
	for i in COUPS:
		if regles.resoudre_attaque(attaquant, defenseur).a_touche():
			portes += 1
	return 100.0 * float(portes) / float(COUPS)


## ==============================================================================
## 1. UN OBJET NEUF N'ENTRE DANS RIEN
## ==============================================================================

## ⭐⭐⭐ LE CAS LE PLUS IMPORTANT À TENIR : le catalogue d'aujourd'hui n'a AUCUNE entrée conditionnelle, donc rien de tout
## ceci ne change une seule de ses fiches. C'est la garantie qui protège mille objets d'un coup.
func test_un_objet_neuf_n_a_aucun_effet_conditionnel() -> void:
	_debut("Un objet neuf, et donc tout le catalogue, n'a aucun effet conditionnel")

	var arme := FicheItem.new()
	_egal(arme.effets_conditionnels.size(), 0, "Une arme neuve n'a aucune entrée conditionnelle")
	_verifier(not arme.est_efficace_contre("lance"), "…elle n'est donc favorisée contre rien")
	_verifier(not arme.est_faible_contre("hache"), "…ni défavorisée contre rien")

	var pouvoir := FicheCapacite.new()
	_egal(pouvoir.effets_conditionnels.size(), 0, "Un pouvoir neuf non plus")
	var entree := EffetConditionnel.new()
	_verifier(entree.effets.size() == 0, "Une entrée neuve ne fait rien")
	_verifier(
		not entree.correspond(["lance"], GameConstants.NOMS_RACES.keys()[0], GameConstants.NOMS_CLASSES.keys()[0]),
		"⭐ Une entrée dont les trois listes sont vides ne parle de PERSONNE — le silence, pas un joker"
	)

	_fin("Un objet neuf, et donc tout le catalogue, n'a aucun effet conditionnel")


## ==============================================================================
## 2. LES TROIS SUJETS PARLENT — RACE, CLASSE, CATÉGORIE
## ==============================================================================

func test_les_trois_sujets_parlent() -> void:
	_debut("Une race, une classe, une catégorie : les trois sujets parlent, et un autre ne dit rien")

	var peuples := _un_peuple()
	var cible := _un_combattant("La cible de l'essai", peuples[0], peuples[1])

	# 1. PAR LA RACE. ⚠️ UN FRAPPEUR NEUF PAR CAS, ET C'EST OBLIGATOIRE : équiper une arme dans une main DÉJÀ prise
	# ne remplace pas la précédente (`equiper_item` refuse la place occupée), donc réutiliser le même frappeur ferait
	# lire l'arme du premier cas dans tous les autres — ce qui ne prouverait rien.
	var par_race := _un_combattant("Le frappeur par race", peuples[2], peuples[3])
	_un_objet(par_race, "L'arme de l'essai", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "", peuples[0], null,
			[_un_effet(GameConstants.EffectTarget.ATTAQUE, "2")] as Array[EffetCapacite])
	])
	_egal(int(BonusConditionnels.valeur(BonusConditionnels.du_coup(par_race, cible),
		GameConstants.EffectTarget.ATTAQUE)), 2, "La RACE de la cible déclenche l'entrée")

	# 2. PAR LA CLASSE.
	var par_classe := _un_combattant("Le frappeur par classe", peuples[2], peuples[3])
	_un_objet(par_classe, "L'arme de l'essai", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "", null, peuples[1],
			[_un_effet(GameConstants.EffectTarget.DEGATS, "3")] as Array[EffetCapacite])
	])
	_egal(int(BonusConditionnels.valeur(BonusConditionnels.du_coup(par_classe, cible),
		GameConstants.EffectTarget.DEGATS)), 3, "…et la CLASSE aussi")

	# 3. PAR LA CATÉGORIE DE CE QUE LA CIBLE TIENT.
	_un_objet(cible, "Une lance", "lance", [] as Array[EffetConditionnel])
	var par_categorie := _un_combattant("Le frappeur du triangle", peuples[2], peuples[3])
	var arme_du_triangle := _un_objet(par_categorie, "L'arme du triangle", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.ATTAQUE, "4")] as Array[EffetCapacite])
	])
	_egal(int(BonusConditionnels.valeur(BonusConditionnels.du_coup(par_categorie, cible),
		GameConstants.EffectTarget.ATTAQUE)), 4,
		"⭐ La CATÉGORIE de l'arme d'en face (« lance ») déclenche l'entrée du triangle")
	_verifier(arme_du_triangle.est_efficace_contre("LANCE"), "…et l'ancienne porte le dit, sans la casse")
	_verifier(not arme_du_triangle.est_faible_contre("lance"), "…et elle n'est pas des deux côtés à la fois")

	# ⚠️ ET UN AUTRE PEUPLE, SANS ARME DU BON TYPE, NE DÉCLENCHE RIEN.
	var autre := _un_combattant("L'autre de l'essai", peuples[2], peuples[3])
	_egal(int(BonusConditionnels.valeur(BonusConditionnels.du_coup(par_categorie, autre),
		GameConstants.EffectTarget.ATTAQUE)), 0,
		"Aucune catégorie en face (personne n'a d'arme de ce genre) : rien ne se déclenche")
	_egal(int(BonusConditionnels.valeur(BonusConditionnels.du_coup(par_race, autre),
		GameConstants.EffectTarget.ATTAQUE)), 0, "Un autre peuple non plus")

	_fin("Une race, une classe, une catégorie : les trois sujets parlent, et un autre ne dit rien")


## ==============================================================================
## 3. CE QUE LE DÉFENSEUR PORTE LE PROTÈGE
## ==============================================================================

func test_ce_que_le_defenseur_porte_le_protege() -> void:
	_debut("La pièce portée protège : l'armure qui protège mieux contre une catégorie")

	var peuples := _un_peuple()
	var defenseur := _un_combattant("Le défenseur de l'essai", peuples[0], peuples[1])
	_un_objet(defenseur, "L'armure de l'essai", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.AC, "3")] as Array[EffetCapacite])
	])

	var piquier := _un_combattant("Le frappeur à la lance", peuples[2], peuples[3])
	_un_objet(piquier, "Une lance", "lance", [] as Array[EffetConditionnel])
	var bretteur := _un_combattant("Le frappeur à l'épée", peuples[2], peuples[3])
	_un_objet(bretteur, "Une épée", "épée", [] as Array[EffetConditionnel])

	var regles := ReglesD20.new()
	var nu: int = regles.valeur_defense(defenseur)
	_egal(regles.valeur_defense_contre(defenseur, piquier) - nu, 3, "Contre la LANCE, l'armure protège de 3")
	_egal(regles.valeur_defense_contre(defenseur, bretteur) - nu, 0, "Contre l'ÉPÉE, elle ne change rien")

	# ⚠️ ET LA RÉSOLUTION LE VOIT COMME L'APERÇU : c'est la même porte, donc les deux ne peuvent pas diverger.
	seed(GRAINE)
	var coup_arme := regles.resoudre_attaque(piquier, defenseur)
	_egal(coup_arme.defense - nu, 3, "…et le coup la vise avec ce même bonus")

	_fin("La pièce portée protège : l'armure qui protège mieux contre une catégorie")


## ==============================================================================
## 4. LE BONUS ENTRE DANS LE JET ET DANS LES DÉGÂTS, SANS AJOUTER UN SEUL DÉ
## ==============================================================================

func test_le_bonus_entre_dans_le_jet_et_dans_les_degats() -> void:
	_debut("L'effet entre dans le jet et dans les dégâts, et n'ajoute aucun dé")

	var peuples := _un_peuple()
	var table := 3

	# L'attaquant NU, et le même AVEC son arme conditionnelle : deux fiches différentes, et c'est ce qui permet de
	# comparer — le même dé d'un côté et de l'autre, à graine égale.
	var nu := _un_combattant("L'attaquant nu", peuples[2], peuples[3])
	var equipe := _un_combattant("L'attaquant équipé", peuples[2], peuples[3])
	var cible := _un_combattant("La cible visée", peuples[0], peuples[1])
	_un_objet(equipe, "L'arme de l'essai", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "", peuples[0], peuples[1], [
			_un_effet(GameConstants.EffectTarget.ATTAQUE, "2"),
			_un_effet(GameConstants.EffectTarget.DEGATS, str(table)),
		] as Array[EffetCapacite])
	])

	var regles := ReglesD20.new()
	var graine := _une_graine_qui_touche(regles, nu, cible)
	_verifier(graine > 0, "L'essai a trouvé une graine dont le coup porte sans l'objet (sinon il ne prouve rien)")
	if graine <= 0:
		_fin("L'effet entre dans le jet et dans les dégâts, et n'ajoute aucun dé")
		return

	seed(graine)
	var coup_nu := regles.resoudre_attaque(nu, cible)
	seed(graine)
	var coup_equipe := regles.resoudre_attaque(equipe, cible)

	_egal(coup_equipe.jet, coup_nu.jet, "Les deux coups ont tiré le MÊME dé : l'entrée n'en consomme aucun")
	_egal(coup_equipe.attaque - coup_nu.attaque, 2, "…et le « +2 au toucher » s'ajoute à l'attaque")
	_verifier(coup_equipe.a_touche(), "…et ce même dé, avec l'effet, porte encore (un bonus ne retire jamais rien)")
	_egal(coup_equipe.degats - coup_nu.degats, table, "…et le « +3 aux dégâts » s'ajoute aux dégâts")

	# ⭐ C'EST LA CIBLE QUI DÉCIDE : le même attaquant équipé, contre un AUTRE peuple, frappe exactement comme avant.
	var autre := _un_combattant("L'autre de l'essai", peuples[2], peuples[3])
	seed(graine)
	var contre_autre := regles.resoudre_attaque(equipe, autre)
	seed(graine)
	var contre_autre_nu := regles.resoudre_attaque(nu, autre)
	_egal(contre_autre.attaque, contre_autre_nu.attaque, "Contre un AUTRE peuple, l'attaque est celle d'hier")
	_egal(contre_autre.degats, contre_autre_nu.degats, "…et ses dégâts aussi")

	_fin("L'effet entre dans le jet et dans les dégâts, et n'ajoute aucun dé")


## ==============================================================================
## 5. L'APERÇU ANNONCE CE QUE LE DÉ FAIT
## ==============================================================================

func test_l_apercu_annonce_ce_que_le_de_fait() -> void:
	_debut("L'aperçu annonce ce que le dé fait vraiment, l'effet conditionnel compris")

	var peuples := _un_peuple()
	var attaquant := _un_combattant("L'attaquant de l'essai", peuples[2], peuples[3])
	var cible := _un_combattant("La cible visée", peuples[0], peuples[1])
	var autre := _un_combattant("L'autre de l'essai", peuples[2], peuples[3])

	_un_objet(attaquant, "L'arme de l'essai", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "", peuples[0], null,
			[_un_effet(GameConstants.EffectTarget.ATTAQUE, "2")] as Array[EffetCapacite])
	])

	var regles := ReglesD20.new()
	seed(GRAINE)
	var taux_cible := _taux_reel(regles, attaquant, cible)
	var annonce_cible: int = ChancesDeToucher.pour(regles, attaquant, cible)
	seed(GRAINE)
	var taux_autre := _taux_reel(regles, attaquant, autre)
	var annonce_autre: int = ChancesDeToucher.pour(regles, attaquant, autre)

	_verifier(
		annonce_cible > annonce_autre,
		"L'aperçu contre le peuple visé est meilleur (%d %% → %d %%)" % [annonce_autre, annonce_cible]
	)
	_verifier(
		absf(taux_cible - float(annonce_cible)) <= TOLERANCE,
		"Le taux réel contre ce peuple (%0.1f %%) est celui qu'elle annonce (%d %%)" % [taux_cible, annonce_cible]
	)
	_verifier(
		absf((taux_cible - taux_autre) - float(annonce_cible - annonce_autre)) <= TOLERANCE,
		"Et c'est bien CET effet que l'on gagne : +%0.1f points mesurés, +%d annoncés"
			% [taux_cible - taux_autre, annonce_cible - annonce_autre]
	)

	_fin("L'aperçu annonce ce que le dé fait vraiment, l'effet conditionnel compris")


## ==============================================================================
## 6. LES TROIS VALEURS DU MODE STRATÉGIQUE (BONUS TOUCHER / CRITIQUE / PUISSANCE)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE TRIANGLE DES ARMES, MESURÉ DANS LE SEUL MODE QUI LE LIT (22 déc. 2026 — demande de l'auteur : « je crois
## qu'il va falloir agrandir un poil la liste des boost/curse disponibles (les valeurs qu'on a ajoutées spécifiquement
## pour les objets du srpg : bonus toucher, bonus critique, bonus power) »).
##
## CE QU'IL PROUVE : une entrée qui vise `BONUS_TOUCHER` change VRAIMENT le pourcentage annoncé, et le dé joue celui-ci
## — parce que l'afficheur (`pourcentages_du_coup`) et le juge (`_issue_de_touche`) passent par la MÊME porte,
## `ReglesStrategiques.bonus_de_toucher`, à laquelle le défenseur est donné.
## ⚠️ LES VALEURS SONT CELLES DE L'ESSAI, JAMAIS CELLES DU CATALOGUE DU JOUEUR : il ne s'agit pas de vérifier
## l'équilibrage du triangle, mais que le mécanisme le transporte.
func test_les_valeurs_du_mode_strategique() -> void:
	_debut("Les valeurs du triangle entrent dans le pourcentage ET dans le dé")

	var peuples := _un_peuple()
	var vaillant := 15
	var chanceux := 20

	# L'attaquant SANS l'entrée et le même AVEC : deux fiches pour comparer, et la même arme des deux côtés (une arme
	# sans catégorie n'entre dans aucun triangle), donc le seul écart est l'entrée conditionnelle.
	var nu := _un_combattant("L'attaquant du triangle, sans entrée", peuples[2], peuples[3])
	_un_objet(nu, "L'arme du triangle", "", [] as Array[EffetConditionnel])
	var equipe := _un_combattant("L'attaquant du triangle, avec entrée", peuples[2], peuples[3])
	_un_objet(equipe, "L'arme du triangle", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null, [
			_un_effet(GameConstants.EffectTarget.BONUS_TOUCHER, str(vaillant)),
			_un_effet(GameConstants.EffectTarget.BONUS_CRITIQUE, str(chanceux)),
		] as Array[EffetCapacite]),
		_une_entree(EffetConditionnel.Avantage.FAIBLE, "hache", null, null, [
			_un_effet(GameConstants.EffectTarget.BONUS_TOUCHER, str(-vaillant)),
		] as Array[EffetCapacite]),
	])

	var piquier := _un_combattant("Celui qui tient la lance", peuples[0], peuples[1])
	_un_objet(piquier, "Une lance", "lance", [] as Array[EffetConditionnel])
	var hacheur := _un_combattant("Celui qui tient la hache", peuples[0], peuples[1])
	_un_objet(hacheur, "Une hache", "hache", [] as Array[EffetConditionnel])

	# 1. LE PAQUET : les valeurs du campement FORT, et le SIGNE du campement FAIBLE.
	var fort: Dictionary = BonusConditionnels.du_coup(equipe, piquier)
	_egal(BonusConditionnels.valeur(fort, GameConstants.EffectTarget.BONUS_TOUCHER), vaillant,
		"⭐ Le « bonus toucher » du mode stratégique se remplit")
	_egal(BonusConditionnels.valeur(fort, GameConstants.EffectTarget.BONUS_CRITIQUE), chanceux,
		"…et son « bonus critique » aussi")
	var faible: Dictionary = BonusConditionnels.du_coup(equipe, hacheur)
	_egal(BonusConditionnels.valeur(faible, GameConstants.EffectTarget.BONUS_TOUCHER), -vaillant,
		"⭐ Un campement FAIBLE donne la valeur NÉGATIVE")
	_egal(BonusConditionnels.valeur(faible, GameConstants.EffectTarget.BONUS_CRITIQUE), 0,
		"…et il ne prête rien à l'autre catégorie")

	# 2. LE POURCENTAGE ANNONCÉ — c'est ce que l'écran montre, donc c'est lui qui doit bouger.
	var regles := ReglesStrategiques.new()
	var contre_lance: Dictionary = regles.pourcentages_du_coup(equipe, piquier)
	var contre_hache: Dictionary = regles.pourcentages_du_coup(equipe, hacheur)
	var annonce_nue: int = regles.pourcentages_du_coup(nu, piquier)["toucher"]
	_egal(int(contre_lance["toucher"]) - annonce_nue, vaillant,
		"Le pourcentage annoncé gagne ses %d points contre la lance" % vaillant)
	_egal(int(contre_hache["toucher"]) - annonce_nue, -vaillant, "…et les perd contre la hache")
	_verifier(int(contre_lance["critique"]) > int(regles.pourcentages_du_coup(nu, piquier)["critique"]),
		"…et les chances de critique montent aussi")

	# 3. LE DÉ JOUE CE QUI EST ANNONCÉ : c'est la preuve que les deux portes ne divergent pas.
	seed(GRAINE)
	var taux_lance := _taux_reel(regles, equipe, piquier)
	seed(GRAINE)
	var taux_hache := _taux_reel(regles, equipe, hacheur)
	_verifier(absf(taux_lance - float(contre_lance["toucher"])) <= TOLERANCE,
		"Le dé joue l'annonce contre la lance (%0.1f %% mesurés, %d %% annoncés)"
			% [taux_lance, int(contre_lance["toucher"])])
	_verifier(absf(taux_hache - float(contre_hache["toucher"])) <= TOLERANCE,
		"…et contre la hache aussi (%0.1f %% mesurés, %d %% annoncés)"
			% [taux_hache, int(contre_hache["toucher"])])
	_verifier(taux_lance - taux_hache > float(vaillant),
		"⭐ L'écart mesuré (%0.1f points) couvre bien les DEUX fois %d points du triangle"
			% [taux_lance - taux_hache, vaillant])

	# 4. AUCUN DÉ N'EST CONSOMMÉ : à graine égale, l'entrée ne décale pas le tirage (voir BonusConditionnels).
	seed(GRAINE)
	var coup_equipe := regles.resoudre_attaque(equipe, piquier)
	seed(GRAINE)
	var coup_nu := regles.resoudre_attaque(nu, piquier)
	_egal(coup_equipe.jet, coup_nu.jet, "⭐ Aucun dé n'est ajouté : le tirage est identique avec et sans l'entrée")

	_fin("Les valeurs du triangle entrent dans le pourcentage ET dans le dé")


## ==============================================================================
## 7. LA LISTE DES CIBLES QUE L'AUTEUR A DEMANDÉES
## ==============================================================================

## ⭐⭐⭐⭐⭐ « LE MINIMUM QUE CES BONUS CONDITIONNELS DOIVENT POUVOIR AFFECTER » (22 déc. 2026, ses mots) : « l'ensemble
## des défenses (CA, jets de sauvegardes), les stats dérivées du d100/srpg (att, def, matt, mdef), les trois stats
## listées ci-dessus (bonus touche, bonus critique, bonus power), les stats utiles au d20 (bonus degats, spell attack
## bonus) et le nombre d'attaques ».
##
## CE QU'IL PROUVE, ET POURQUOI CHAQUE BLOC EST LÀ :
##   • les DÉFENSES vont à QUI ENCAISSE, et chacune a SA cible — la CA, la sauvegarde visée, et « toutes les
##     sauvegardes » qui s'ajoute à toutes (c'est cette séparation qu'un seul compteur ne saurait pas dire) ;
##   • l'ATTAQUE DES SORTS ne compte que sur un pouvoir qui demande un jet de touche ;
##   • le NOMBRE D'ATTAQUES a DEUX chemins et c'est voulu : le champ d'un objet (qui manquait à la liste des bonus
##     passifs) se lit sur la FICHE, l'entrée conditionnelle se lit sur le COUP — parce que la fiche ne sait pas qui
##     elle frappe. Les deux sont éprouvés ici.
## ⚠️ LES VALEURS SONT CELLES DE L'ESSAI, jamais celles du catalogue du joueur : on éprouve la plomberie.
func test_les_cibles_de_la_liste() -> void:
	_debut("La liste des cibles : chaque famille traverse le système où elle vit")

	var peuples := _un_peuple()
	var regles := ReglesD20.new()

	# ── 1. LES DÉFENSES : elles appartiennent à QUI ENCAISSE.
	var bretteur := _un_combattant("Le bretteur de l'essai", peuples[2], peuples[3])
	_un_objet(bretteur, "Une épée", "épée", [] as Array[EffetConditionnel])
	var piquier := _un_combattant("Le piquier de l'essai", peuples[0], peuples[1])
	_un_objet(piquier, "Une lance", "lance", [
		_une_entree(EffetConditionnel.Avantage.FORT, "épée", null, null, [
			_un_effet(GameConstants.EffectTarget.AC, "4"),
			_un_effet(GameConstants.EffectTarget.VIG, "5"),
			_un_effet(GameConstants.EffectTarget.REF, "3"),
			_un_effet(GameConstants.EffectTarget.ALL_SAVES, "2"),
		] as Array[EffetCapacite])
	])

	var ca_nue: int = regles.valeur_defense(piquier)
	_egal(regles.valeur_defense_contre(piquier, bretteur) - ca_nue, 4,
		"⭐ La CA gagne ses 4 points contre l'épée")
	seed(GRAINE)
	_egal(regles.resoudre_attaque_contre(bretteur, piquier).defense - ca_nue, 4, "…et le coup la vise avec")
	_egal(regles.valeur_defense_de_sauvegarde(piquier, "vigueur"), 10,
		"⚠️ La porte SANS adversaire (la fiche seule) ne peut pas lire l'entrée : la vigueur nue reste 10")
	seed(GRAINE)
	_egal(regles.resoudre_attaque_contre(bretteur, piquier, "vigueur").defense - (10 + 5), 2,
		"⭐ …où « toutes les sauvegardes » s'ajoute aussi")
	seed(GRAINE)
	_egal(regles.resoudre_attaque_contre(bretteur, piquier, "reflexe").defense - 10, 3 + 2,
		"…et la sauvegarde visée y ajoute la sienne")
	seed(GRAINE)
	_egal(regles.resoudre_attaque_contre(bretteur, piquier, "volonte").defense - 10, 2,
		"…tandis qu'une sauvegarde que l'entrée ne vise pas ne reçoit que « toutes les sauvegardes »")

	# ── 2. L'ATTAQUE DES SORTS : elle ne compte que sur un pouvoir qui demande un jet de touche.
	var mage := _un_combattant("Le mage de l'essai", peuples[2], peuples[3])
	_un_objet(mage, "Un bâton", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.ATTAQUE_SORT, "5")] as Array[EffetCapacite])
	])
	var sort := FicheCapacite.new()
	sort.nom = "Trait de feu d'essai"
	sort.is_spell_attack = true
	var sans_le_sort: int = regles.bonus_de_touche_contre(mage, piquier, false, null)
	_egal(regles.bonus_de_touche_contre(mage, piquier, false, sort) - sans_le_sort, 5,
		"⭐ L'« attaque des sorts » compte quand le pouvoir en est un")
	_egal(regles.bonus_de_touche_contre(mage, bretteur, false, sort) - sans_le_sort, 0,
		"…et pas contre une autre catégorie")

	# ── 3. LE NOMBRE D'ATTAQUES : le champ d'objet (sur la FICHE), puis l'entrée conditionnelle (sur le COUP).
	var gantelets := _un_combattant("Le porteur de gantelets", peuples[2], peuples[3])
	var arme_rapide := _un_objet(gantelets, "Gantelets d'essai", "", [] as Array[EffetConditionnel])
	_egal(gantelets.get_nb_attaques(), 1, "Un combattant de niveau 1 frappe une fois")
	arme_rapide.bonus_nb_attaques = 1
	_egal(gantelets.get_nb_attaques(), 2,
		"⭐ Le champ d'objet ajoute un coup — il manquait à la liste des bonus passifs")
	arme_rapide.effets_conditionnels = ([
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.NB_ATTAQUES, "1")] as Array[EffetCapacite])
	] as Array[EffetConditionnel])
	_egal(gantelets.get_nb_attaques(), 2,
		"⚠️ La FICHE seule ne peut pas savoir qui elle frappe : son compte ne bouge pas")
	_egal(BonusConditionnels.nb_attaques_de_coup(gantelets, piquier), 3,
		"⭐ …mais la porte du COUP, qui connaît l'adversaire, ajoute le sien")
	_egal(BonusConditionnels.nb_attaques_de_coup(gantelets, bretteur), 2,
		"…et rien contre une autre catégorie")

	# ── 4. LE d100/STRATÉGIQUE : la même cible, dans les DÉGÂTS cette fois (sa demande : « tu peux câbler sur tous
	# les systèmes, aucune raison qu'un des trois n'en bénéficie pas »).
	var piquier_du_d100 := _un_combattant("Le piquier du d100", peuples[0], peuples[1])
	_un_objet(piquier_du_d100, "Une lance", "lance", [] as Array[EffetConditionnel])
	var hacheur_du_d100 := _un_combattant("Le hacheur du d100", peuples[2], peuples[3])
	_un_objet(hacheur_du_d100, "Une hache", "hache", [] as Array[EffetConditionnel])
	var regles_d100 := ReglesD100.new()
	# ⚠️ L'ENTRÉE EST SUR CE QUI FRAPPE : c'est le campement du frappeur, et c'est la « lance » que tient l'adversaire
	# qui le déclenche (comme partout : la condition regarde l'AUTRE).
	var frappeur_du_d100 := _un_combattant("Le frappeur du d100", peuples[2], peuples[3])
	_un_objet(frappeur_du_d100, "Une hache", "hache", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.ATTAQUE, "2")] as Array[EffetCapacite])
	])
	# ⚠️ DEUX APPELS À GRAINE ÉGALE : la formule tire le modificateur de dégâts, et comparer deux tirages différents
	# ne prouverait rien — le même dé des deux côtés laisse l'effet conditionnel seul en cause.
	seed(GRAINE)
	var degats_contre_lance: Dictionary = regles_d100.valeurs_degats(frappeur_du_d100, piquier_du_d100)
	seed(GRAINE)
	var degats_contre_hache: Dictionary = regles_d100.valeurs_degats(frappeur_du_d100, hacheur_du_d100)
	_egal(int(degats_contre_lance["valeur_stat"]) - int(degats_contre_hache["valeur_stat"]), 2,
		"⭐ Le d100 aussi : la stat qui frappe gagne les 2 points du campement FORT")
	_egal(int(degats_contre_lance["valeur"]) - int(degats_contre_hache["valeur"]), 2,
		"…et sa valeur de dégâts suit (le journal recompose donc ce qu'il affiche)")

	# ── 5. LA SYMÉTRIE DU d100 : « bonus toucher » y RABAISSE LA VALEUR CIBLE, au lieu de monter le jet.
	# Sa demande : « ce qu'on pourrait implémenter en revanche comme symétrie, c'est le bonus touche du srpg en d100
	# qui pourrait réduire la valeur cible pour être équivalent ».
	# ⚠️ ON COMPARE DEUX FRAPPEURS SUR LA MÊME CIBLE : une autre cible (une autre race, une autre classe) changerait
	# aussi sa Défense, et l'écart ne prouverait plus rien de l'effet.
	var nu_du_d100 := _un_combattant("Le frappeur nu du d100", peuples[2], peuples[3])
	_un_objet(nu_du_d100, "Une lame", "", [] as Array[EffetConditionnel])
	var fin_limier := _un_combattant("Le frappeur précis du d100", peuples[2], peuples[3])
	_un_objet(fin_limier, "Une lame", "", [
		_une_entree(EffetConditionnel.Avantage.FORT, "lance", null, null,
			[_un_effet(GameConstants.EffectTarget.BONUS_TOUCHER, "20")] as Array[EffetCapacite])
	])
	var toucher_nu: int = ChancesDeToucher.pour(regles_d100, nu_du_d100, piquier_du_d100)
	var toucher_precis: int = ChancesDeToucher.pour(regles_d100, fin_limier, piquier_du_d100)
	_verifier(toucher_nu >= 0 and toucher_precis > toucher_nu,
		"⭐ Le « bonus toucher » rabaisse la cible du d100 : %d %% → %d %%" % [toucher_nu, toucher_precis])
	_egal(
		ChancesDeToucher.pour(regles_d100, fin_limier, hacheur_du_d100),
		ChancesDeToucher.pour(regles_d100, nu_du_d100, hacheur_du_d100),
		"…et contre une catégorie que l'entrée ne vise pas, les deux frappeurs sont identiques"
	)

	_fin("La liste des cibles : chaque famille traverse le système où elle vit")
