extends Node

## Tests des DONS : les capacités PASSIVES d'un personnage.
##
## Une capacité passive ne se lance pas — elle MODIFIE son porteur en permanence. C'est donc la
## FICHE qui l'applique, au calcul de ses totaux, et jamais le combat : un don n'a ni tour, ni
## cible, ni durée, ni réserve à payer. Ces tests vérifient la mécanique côté moteur ; le
## rangement à l'écran (Sorts & Pouvoirs d'un côté, Dons de l'autre) est dans test_fiche_perso.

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


## Un effet, écrit comme la donnée l'écrirait.
func _effet(
	cible: GameConstants.EffectTarget,
	formule: String,
	type: GameConstants.Effect = GameConstants.Effect.BOOST,
	chaque_tour: bool = false
) -> EffetCapacite:
	var eff := EffetCapacite.new()
	eff.type = type
	eff.cible_stat = cible
	eff.formule = formule
	eff.declencher_chaque_tour = chaque_tour
	return eff


## Un DON : une capacité passive qui porte des effets. Deux façons d'en être un, et les deux
## mènent au même endroit : être rangée dans le conteneur `dons`, ou porter le drapeau PASSIF.
func _don(nom: String, effets: Array[EffetCapacite], passif: bool = true) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.categorie = "Don"
	cap.type = GameConstants.TypeCapacite.PASSIF if passif else GameConstants.TypeCapacite.ACTIF
	cap.effets = effets
	return cap


func _perso() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	perso.force = 10
	perso.dexterite = 10
	perso.resistances[GameConstants.TypeDegats.FEU] = 10
	return perso


## ==============================================================================
## 1. LE DON MODIFIE LE PERSONNAGE, EN PERMANENCE
## ==============================================================================

func test_un_don_modifie_les_totaux() -> void:
	_debut("Un don modifie les totaux du personnage, sans être lancé")

	var systeme_avant := GameState.systeme_de_regles
	var perso := _perso()
	_egal(perso.get_stat_totale("force"), 10, "Sans don, la Force est celle de la fiche")
	_egal(
		perso.get_resistance_totale(GameConstants.TypeDegats.FEU), 10,
		"Sans don, la résistance au Feu est celle de la fiche"
	)

	# « -2 » écrit tel quel vaut -2 ; « 3 » avec CURSE vaut -3 : le SIGNE du type s'applique
	# comme pour un état, et un don s'écrit donc en entier, signe compris si besoin.
	var chetif := _don("Chétif", [_effet(GameConstants.EffectTarget.FOR, "-2")] as Array[EffetCapacite])
	var maudit := _don(
		"Maudit", [_effet(GameConstants.EffectTarget.FOR, "3", GameConstants.Effect.CURSE)] as Array[EffetCapacite]
	)
	var peau := _don(
		"Peau de fer",
		[_effet(GameConstants.EffectTarget.ALL_RESISTANCES, "25")] as Array[EffetCapacite]
	)
	var gracie := _don(
		"Grâce", [_effet(GameConstants.EffectTarget.ALL_STATS, "1")] as Array[EffetCapacite]
	)
	perso.dons = [chetif, maudit, peau, gracie] as Array[FicheCapacite]

	_egal(perso.get_stat_totale("force"), 10 - 2 - 3 + 1, "Les dons s'additionnent (Force)")
	_egal(perso.get_stat_totale("dexterite"), 11, "Un don « toutes caractéristiques » les touche toutes")
	_egal(
		perso.get_resistance_totale(GameConstants.TypeDegats.FEU), 35,
		"Un don de résistances s'ajoute à celle de la fiche"
	)
	_egal(
		perso.get_resistance_totale(GameConstants.TypeDegats.FROID), 25,
		"…et à TOUS les types, même ceux que la fiche ne déclarait pas"
	)

	# Le don est LU à chaque fois : le retirer rend la valeur de base, rien n'a été gravé.
	perso.dons = [gracie] as Array[FicheCapacite]
	_egal(perso.get_stat_totale("force"), 11, "Retirer un don rend la valeur : rien n'est figé")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don modifie les totaux du personnage, sans être lancé")


## ==============================================================================
## 2. UNE VALEUR FIXE, SINON RIEN
## ==============================================================================

func test_une_formule_en_des_est_refusee() -> void:
	_debut("Une formule en dés est refusée : un don n'a pas de valeur tirée au sort")

	var systeme_avant := GameState.systeme_de_regles
	var perso := _perso()
	var flamme := _don("Flamme", [_effet(GameConstants.EffectTarget.FOR, "1d4")] as Array[EffetCapacite])
	perso.dons = [flamme] as Array[FicheCapacite]

	# ⚠️ Une valeur tirée donnerait « 12 » puis « 8 » d'un affichage à l'autre, ce qui n'a aucun
	# sens pour un effet PERMANENT. Elle est refusée, signalée, et compte pour 0.
	_egal(perso._valeur_de_don(flamme.effets[0], flamme), 0, "Une notation de dés ne vaut rien")
	_egal(perso.get_stat_totale("force"), 10, "…et ne touche donc pas la caractéristique")

	# Un entier, lui, passe — y compris négatif.
	_egal(perso._valeur_de_don(_effet(GameConstants.EffectTarget.FOR, "-3"), flamme), -3, "Un entier négatif passe")
	_egal(perso._valeur_de_don(_effet(GameConstants.EffectTarget.FOR, "  4  "), flamme), 4, "Un entier passe, espaces compris")

	GameState.systeme_de_regles = systeme_avant
	_fin("Une formule en dés est refusée : un don n'a pas de valeur tirée au sort")


## ==============================================================================
## 3. CE QUI NE PÈSE PAS SUR UN TOTAL
## ==============================================================================

func test_un_effet_par_tour_n_est_pas_un_modificateur() -> void:
	_debut("Un effet qui se déclenche chaque tour ne pèse pas sur les totaux")

	var systeme_avant := GameState.systeme_de_regles
	var perso := _perso()
	var regeneration := _don(
		"Régénération",
		[_effet(GameConstants.EffectTarget.FOR, "5", GameConstants.Effect.BOOST, true)] as Array[EffetCapacite]
	)
	perso.dons = [regeneration] as Array[FicheCapacite]

	# C'est la règle des états (poison, régénération) : ça se joue à chaque tour de combat, ça
	# ne pèse pas sur un total qu'on lit hors combat.
	_egal(perso.get_stat_totale("force"), 10, "Un effet par tour ne modifie pas la Force")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un effet qui se déclenche chaque tour ne pèse pas sur les totaux")


## ==============================================================================
## 4. ACTIF OU PASSIF : C'EST LE TYPE QUI DÉCIDE, PAS LE CONTENEUR
## ==============================================================================

func test_actif_ou_passif() -> void:
	_debut("Un don ACTIF se lance, un don PASSIF s'applique — c'est le type qui décide")

	var systeme_avant := GameState.systeme_de_regles

	# Le souffle d'un dragonborn : un DON, rangé avec les talents de race, mais ACTIF — il se
	# lance et se paie comme un sort. Il ne doit donc PAS compter parmi les passifs.
	var souffle := _don("Souffle de feu", [_effet(GameConstants.EffectTarget.FOR, "-9")] as Array[EffetCapacite], false)
	souffle.cost = GameConstants.AbilityCost.DAILY
	souffle.usages_max = 1
	# L'immunité au sommeil d'un elfe : un DON, passif celui-là, qui modifie la fiche en silence.
	var immunite := _don("Immunité au sommeil", [_effet(GameConstants.EffectTarget.VOL, "2")] as Array[EffetCapacite], true)

	var perso := _perso()
	perso.talents_race = [souffle, immunite] as Array[FicheCapacite]

	# Le personnage POSSÈDE les deux, mais un seul s'applique en permanence.
	_egal(perso.get_dons_et_talents().size(), 2, "Les deux sont des dons et talents du personnage")
	_egal(perso.get_capacites_connues().size(), 2, "…et des capacités connues de sa fiche")
	_egal(perso.get_capacites_passives().size(), 1, "Un seul est PASSIF : l'immunité")
	_egal(perso.get_capacites_passives()[0].nom, "Immunité au sommeil", "…et c'est le bon")
	_egal(
		perso.get_capacites_utilisables().size(), 1,
		"⚠️ Le SOUFFLE est lançable : un don actif se lance comme un sort"
	)
	_egal(perso.get_capacites_utilisables()[0].nom, "Souffle de feu", "…et c'est bien lui")

	# Ce qui sépare vraiment les deux : le passif pèse sur les totaux, l'actif n'y touche pas tant
	# qu'il n'est pas lancé (ses effets partent au lancement, pas sur la fiche).
	_egal(perso.get_stat_totale("volonte"), 2, "Le don passif modifie la Volonté, sans être lancé")
	_egal(perso.get_stat_totale("force"), 10, "Un don actif ne modifie PAS la fiche")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don ACTIF se lance, un don PASSIF s'applique — c'est le type qui décide")


## ==============================================================================
## 5. UN DON PEUT VISER UNE COMPÉTENCE
## ==============================================================================

func test_un_don_peut_viser_une_competence() -> void:
	_debut("Un don peut augmenter une compétence, et le jeu s'en sert")

	var systeme_avant := GameState.systeme_de_regles
	var perso := _perso()
	perso.crochetage = 3

	var doigts := _don(
		"Doigts de fée", [_effet(GameConstants.EffectTarget.CROCHETAGE, "2")] as Array[EffetCapacite]
	)
	var maladroit := _don(
		"Grosses mains",
		[_effet(GameConstants.EffectTarget.CROCHETAGE, "1", GameConstants.Effect.CURSE)] as Array[EffetCapacite]
	)
	perso.dons = [doigts, maladroit] as Array[FicheCapacite]

	# Le don n'ÉCRIT pas le champ, il s'ajoute au total comme une caractéristique : c'est ce qui
	# permet de le retirer sans avoir à réparer quoi que ce soit.
	_egal(perso.crochetage, 3, "Le champ de la fiche n'est pas modifié par le don")
	_egal(
		perso.get_bonus_competence("crochetage"), 3 + 2 - 1,
		"C'est le TOTAL qui compte : c'est lui que lisent la fouille, les serrures et les pièges"
	)
	_egal(perso.get_bonus_competence("perception"), 0, "Une autre compétence n'est pas touchée")

	# ⚠️ Les compétences ne sont PAS des caractéristiques : « toutes les caractéristiques » ne
	# les touche pas, volontairement — un buff de Force ne rend pas plus habile.
	var grace := _don("Grâce", [_effet(GameConstants.EffectTarget.ALL_STATS, "2")] as Array[EffetCapacite])
	perso.dons = [grace] as Array[FicheCapacite]
	_egal(perso.get_bonus_competence("crochetage"), 3, "ALL_STATS ne touche PAS aux compétences")
	_egal(perso.get_bonus_competence("inconnue"), 0, "Une compétence inconnue vaut 0")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don peut augmenter une compétence, et le jeu s'en sert")


## ==============================================================================
## 6. UN DON PEUT RENDRE INSENSIBLE À UN ÉTAT
## ==============================================================================

func test_un_don_peut_immuniser() -> void:
	_debut("Un don rend le personnage insensible à un état du catalogue")

	var systeme_avant := GameState.systeme_de_regles
	var perso := _perso()
	_verifier(not perso.est_immunise_contre("sleep"), "Sans don, le sommeil prend")

	# ⭐⭐⭐⭐⭐ C'EST UN EFFET DU DON QUI PORTE L'IMMUNITÉ (5 janv. 2027) : la fiche d'une capacité n'a plus
	# de liste d'immunités à elle — ce qu'elle protège est ce que ses effets protègent (voir
	# FicheEntite.get_immunites, qui lit `EffetCapacite.statuts_immunises`).
	var sang := EffetCapacite.new()
	sang.statuts_immunises = PackedStringArray(["sleep"])
	var elfique := _don("Sang elfique", [sang] as Array[EffetCapacite])
	perso.talents_race = [elfique] as Array[FicheCapacite]

	_egal(perso.get_immunites().size(), 1, "Le don annonce une immunité")
	_egal(perso.get_immunites()[0], "sleep", "…c'est le sommeil")
	_verifier(perso.est_immunise_contre("sleep"), "Le sommeil ne prend plus")
	_verifier(not perso.est_immunise_contre("poison"), "…mais le poison, si")

	# C'est le point de passage UNIQUE des états qui décide : rien n'est posé, et le journal le
	# dit — sans quoi le joueur croirait à un sommeil qu'il aurait raté.
	var logs := perso.appliquer_statut("sleep", 3)
	_verifier(not perso.a_le_statut("sleep"), "L'état n'est PAS posé")
	_verifier(
		not logs.is_empty() and logs[0].contains("insensible"),
		"…et le journal l'explique : %s" % str(logs)
	)
	_verifier(perso.appliquer_statut("poison", 3).size() >= 1, "Un état non couvert s'applique")
	_verifier(perso.a_le_statut("poison"), "…et il est bien en place")

	# Une immunité est PERMANENTE : elle vient d'une capacité passive. Une capacité active devrait
	# sinon être lancée pour agir, ce qu'une immunité ne fait jamais.
	var peur := EffetCapacite.new()
	peur.statuts_immunises = PackedStringArray(["fear"])
	var actif := _don("Souffle", [peur] as Array[EffetCapacite], false)
	perso.talents_race = [elfique, actif] as Array[FicheCapacite]
	_egal(perso.get_immunites().size(), 1, "Un don ACTIF ne donne AUCUNE immunité")
	_verifier(not perso.est_immunise_contre("fear"), "…la peur prend donc encore")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don rend le personnage insensible à un état du catalogue")


## ==============================================================================
## 7. INITIATIVE, ATTAQUES, MAXIMUMS ET EMPLACEMENTS : LES CIBLES QUI MANQUAIENT
## ==============================================================================

func _emplacements(niveau_1: int) -> Array[int]:
	var ligne: Array[int] = []
	for i in range(10):
		ligne.append(niveau_1 if i == 0 else 0)
	return ligne


## Quatre choses n'avaient AUCUNE cible : l'initiative (le champ existait, le combat le
## demandait, mais la table de correspondance rendait 0), le nombre d'attaques, les trois
## maximums des réserves et les emplacements de sorts. Les voici, telles que la donnée les écrit.
func test_les_cibles_qui_manquaient() -> void:
	_debut("Un don peut viser l'initiative, les attaques, les trois maximums et les emplacements")

	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _perso()
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.mp_max = 10
	perso.mp_actuels = 10
	perso.sp_max = 4
	perso.sp_actuels = 4

	# --- 1. L'INITIATIVE ---
	perso.initiative = 2
	_egal(perso.get_stat_totale("initiative"), 2, "L'initiative de la fiche est enfin lue")
	var vif := _don(
		"Réflexes du félin", [_effet(GameConstants.EffectTarget.INITIATIVE, "3")] as Array[EffetCapacite]
	)
	perso.dons = [vif] as Array[FicheCapacite]
	_egal(perso.get_stat_totale("initiative"), 5, "…et un don s'y ajoute : 2 + 3")
	_egal(perso.initiative, 2, "Le champ, lui, n'est pas touché : rien n'est gravé")

	# --- 2. LE NOMBRE D'ATTAQUES ---
	_egal(perso.get_nb_attaques(), 1, "Un combattant de base frappe une fois")
	var furie := _don("Furie", [_effet(GameConstants.EffectTarget.NB_ATTAQUES, "1")] as Array[EffetCapacite])
	perso.dons = [furie] as Array[FicheCapacite]
	_egal(perso.get_nb_attaques(), 2, "Un don peut donner un second coup par action")
	_egal(perso.nb_attaques, 1, "…sans écrire le champ de la fiche")
	var lent := _don(
		"Lenteur",
		[_effet(GameConstants.EffectTarget.NB_ATTAQUES, "3", GameConstants.Effect.CURSE)] as Array[EffetCapacite]
	)
	perso.dons = [lent] as Array[FicheCapacite]
	_egal(perso.get_nb_attaques(), 1, "Un malus ne descend jamais sous un coup par action")

	# --- 3. LES TROIS MAXIMUMS ---
	var costaud := _don("Costaud", [
		_effet(GameConstants.EffectTarget.PV_MAX, "10"),
		_effet(GameConstants.EffectTarget.MP_MAX, "5"),
		_effet(GameConstants.EffectTarget.SP_MAX, "2"),
	] as Array[EffetCapacite])
	perso.dons = [costaud] as Array[FicheCapacite]
	_egal(perso.get_pv_max_totale(), 30, "Un don « +10 PV » relève le maximum")
	_egal(perso.get_mp_max_totale(), 15, "…celui de la réserve de magie aussi (MP ou TP)")
	_egal(perso.get_sp_max_totale(), 6, "…et celui de la vigueur")
	_egal(perso.pv_max, 20, "Le champ `pv_max` n'est pas modifié")
	_egal(perso.pv_actuels, 20, "⚠️ Un MAXIMUM n'est pas une réserve : il ne donne pas les PV")
	_egal(perso.rendre_pv(100), 10, "Le soin remplit jusqu'au maximum MODIFIÉ")
	_egal(perso.pv_actuels, 30, "…et pas au-delà")
	perso.mp_actuels = 0
	_verifier(perso.se_reposer_selon(QualiteRepos.complete()).size() > 0, "Le repos raconte ce qu'il fait")
	_egal(perso.mp_actuels, 15, "Le repos remplit la magie sur le maximum modifié")
	_egal(perso.pv_actuels, 30, "…et les PV de même")

	# Retirer le don rend tout : rien n'a été écrit dans la fiche.
	perso.dons.clear()
	_egal(perso.get_pv_max_totale(), 20, "Sans don, le maximum redevient celui de la fiche")
	_egal(perso.get_mp_max_totale(), 10, "…la magie aussi")
	_egal(perso.get_sp_max_totale(), 4, "…et la vigueur")

	# --- 4. LES EMPLACEMENTS DE SORTS ---
	perso.spell_slots_max = _emplacements(1)
	perso.spell_slots_actuels = _emplacements(1)
	# Le NIVEAU visé se lit dans le `niveau_slot` de la capacité, pas dans la formule : c'est le
	# SEUL endroit où il pouvait déjà se dire.
	var erudit := _don("Érudit", [_effet(GameConstants.EffectTarget.EMPLACEMENTS_SORTS, "1")] as Array[EffetCapacite])
	erudit.niveau_slot = 3
	var troisieme := _don("Troisième cercle", [_effet(GameConstants.EffectTarget.EMPLACEMENTS_SORTS, "1")] as Array[EffetCapacite])
	troisieme.niveau_slot = 3
	perso.dons = [erudit, troisieme] as Array[FicheCapacite]
	_egal(perso.get_slots_max(1), 1, "Le niveau 1 n'est pas touché")
	_egal(perso.get_slots_max(2), 0, "…ni le niveau 2")
	_egal(perso.get_slots_max(3), 2, "Deux dons de niveau 3 donnent deux emplacements de niveau 3")
	_egal(perso.get_slots_libres(3), 0, "…mais ils sont à REMPLIR : un maximum ne donne rien")
	perso.se_reposer_selon(QualiteRepos.complete())
	_egal(perso.get_slots_libres(3), 2, "Le repos les remplit")
	_egal(perso.get_slots_libres(1), 1, "…sans toucher au niveau 1")

	# Un don qui RESTREINT les emplacements passe aussi (CURSE = un malus).
	var malédiction := _don(
		"Malédiction du cercle",
		[_effet(GameConstants.EffectTarget.EMPLACEMENTS_SORTS, "1", GameConstants.Effect.CURSE)] as Array[EffetCapacite]
	)
	malédiction.niveau_slot = 1
	perso.dons = [malédiction] as Array[FicheCapacite]
	_egal(perso.get_slots_max(1), 0, "Un don peut aussi RETIRER un emplacement")

	GameState.systeme_de_regles = systeme_avant
	_fin("Un don peut viser l'initiative, les attaques, les trois maximums et les emplacements")
