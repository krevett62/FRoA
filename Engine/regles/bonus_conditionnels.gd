class_name BonusConditionnels
extends RefCounted

## Les effets conditionnels, lus AU MOMENT DU COUP.
##
## On lit UNE FOIS PAR COUP, pas une fois par ligne de code : le coup se résout dans une seule fonction
## (`ReglesD20.resoudre_attaque_contre`), qui tient les deux combattants dans la main. C'est là que ce fichier est
## appelé, et il rend le paquet complet que les étapes se partagent — un bonus au toucher et un bonus aux dégâts
## sont remplis par la même lecture. La donnée vit dans les FICHES : les entrées `EffetConditionnel` portées par
## ce qui frappe et par ce qui encaisse (aucune table dans `GameConstants`).
##
## Un calcul par cible : un pouvoir qui touche plusieurs personnes en juge une par une, d'où `du_coup` qui prend
## UNE cible et jamais une liste.
##
## Le paquet est rangé par CIBLE D'EFFET, et non par étape du coup : chaque système lit SES statistiques, à SES
## moments. Les deux listes ci-dessous sont tout ce qu'il y a à toucher pour ouvrir une cible de plus — une
## cible qui n'est dans aucune des deux est ignorée en silence (un effet qui vise des PV, un état, une
## résistance).
##
## Les deux côtés ne se mélangent pas : ce qui frappe se donne de l'attaque, jamais de la défense, et ce qui
## encaisse se donne de la défense, jamais de l'attaque — l'effet va au bénéfice de son porteur.
##
## Elle ne consomme aucun dé : les formules sont lues à leur MOYENNE (`DiceUtils.get_mean_value`, qui ne lance
## rien), un « 1d6 » valant donc 3 — l'ordre des tirages d'un combat ne bouge jamais, et l'aperçu affiché dit ce
## que le dé fera.
##
## Ce qu'elle ne lit pas encore : les entrées portées par les ÉTATS (`etats_actifs`) et par la main secondaire —
## des porteurs de plus, pas une autre mécanique.

## Ce que celui qui frappe se donne à lui-même : tout ce qui attaque, blesse, touche, critique ou frappe plus
## souvent. `ATTAQUE` sert aux DEUX systèmes (voir GameConstants.EffectTarget) : le bonus d'attaque de la classe
## en d20, la Force en d100 ; `MAGIE` est la seconde attaque du d100, celle d'un pouvoir.
const CIBLES_DU_FRAPPEUR: Array[int] = [
	GameConstants.EffectTarget.ATTAQUE,
	GameConstants.EffectTarget.MAGIE,
	GameConstants.EffectTarget.DEGATS,
	GameConstants.EffectTarget.ATTAQUE_SORT,
	GameConstants.EffectTarget.NB_ATTAQUES,
	GameConstants.EffectTarget.BONUS_TOUCHER,
	GameConstants.EffectTarget.BONUS_CRITIQUE,
	GameConstants.EffectTarget.BONUS_PUISSANCE,
]

## Ce que celui qui encaisse se donne à lui-même : les défenses, et elles seules — la CA, les quatre défenses du
## d100 (`DEFENSE` et `MDF`) et les trois sauvegardes (`VIG`, `REF`, `VOL`, plus « toutes les sauvegardes »).
const CIBLES_DE_LA_CIBLE: Array[int] = [
	GameConstants.EffectTarget.AC,
	GameConstants.EffectTarget.DEFENSE,
	GameConstants.EffectTarget.MDF,
	GameConstants.EffectTarget.VIG,
	GameConstants.EffectTarget.REF,
	GameConstants.EffectTarget.VOL,
	GameConstants.EffectTarget.ALL_SAVES,
]


## Ce que CE coup déclenche, sous la forme
## `{ "valeurs": { <cible d'effet>: total, … }, "raisons": Array[String] }`.
##
## Les valeurs sont indexées par `GameConstants.EffectTarget` (voir `valeur`), donc un système ne lit que ce qui
## le concerne : le d20 `ATTAQUE`, `ATTAQUE_SORT`, `AC`, `DEGATS` et les sauvegardes ; le d100/SRPG les mêmes plus
## `MAGIE`, `DEFENSE`, `MDF` ; le mode stratégique les trois `BONUS_*`.
##
## `raisons` nomme les entrées qui ont parlé, en clair (« fort contre « hache » »). Le JOURNAL du combat reste
## muet : c'est la fiche qui explique, pas le journal.
static func du_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null, main_secondaire: bool = false) -> Dictionary:
	var paquet := {
		"valeurs": {} as Dictionary,
		"raisons": [] as Array[String],
	}
	# Sans les deux combattants, il n'y a rien à dire : un appelant qui ne sait pas qui il vise n'obtient pas un
	# bonus deviné, il obtient le silence.
	if attaquant == null or defenseur == null:
		return paquet

	# Les deux côtés parlent, et chacun pour soi : ce que l'attaquant UTILISE se lit sur la défense de l'autre, ce
	# que le défenseur PORTE se lit sur l'attaque de l'autre. L'effet va toujours à SON PORTEUR, c'est ce qui rend
	# une armure possible.
	var ce_qui_frappe := categorie_de_ce_qui_frappe(attaquant, capacite)
	var ce_qui_encaisse := categorie_portee_par(defenseur)

	for entree in entrees_de_ce_qui_frappe(attaquant, capacite):
		if entree.correspond([ce_qui_encaisse], defenseur.race, defenseur.classe):
			_ajouter(paquet, entree, true)

	for entree in entrees_portees_par(defenseur):
		if entree.correspond([ce_qui_frappe], attaquant.race, attaquant.classe):
			_ajouter(paquet, entree, false)

	# Les BOOST/CURSE à `targettype` précis : des conditions « contre ce type », portées par les états actifs ou
	# les capacités passives des deux combattants. Chacun parle quand l'AUTRE est du type visé : ce que l'attaquant
	# porte contre le type du défenseur va à ses propres jets, et l'inverse à ses propres défenses. Lus une fois
	# par coup, sans dé.
	for modif in attaquant.modificateurs_contre_le_type(defenseur.type_entite):
		_ajouter_modificateur_contre_type(paquet, attaquant, modif, true)
	for modif in defenseur.modificateurs_contre_le_type(attaquant.type_entite):
		_ajouter_modificateur_contre_type(paquet, defenseur, modif, false)

	# Les bonus passifs d'objet « contre » : les quatre dictionnaires par TYPE D'ENTITÉ et celui de CA par TYPE
	# D'EFFET/DÉGÂTS (`FicheItem`), lus ici une seule fois par coup.
	_ajouter_les_bonus_des_objets(paquet, attaquant, defenseur, capacite, main_secondaire)

	return paquet


## La valeur d'une cible dans le paquet, ou 0 quand rien ne l'a visée — la lecture que font tous les systèmes, et
## qui ne peut pas se tromper de clé (un `get` sur un nom mal orthographié rendrait 0 en silence).
static func valeur(paquet: Dictionary, cible: GameConstants.EffectTarget) -> int:
	if paquet.is_empty():
		return 0
	var valeurs: Dictionary = paquet.get("valeurs", {})
	return int(valeurs.get(cible, 0))


## La cible d'effet d'une attaque du d100, par son nom de fiche : les deux attaques de `STATS_DERIVEES_D100`
## (« attaque » = la Force, « magie » = l'Intelligence). C'est le NOM qui vient de là, jamais d'une table
## parallèle.
static func cible_de_l_attaque_d100(nom_stat: String) -> GameConstants.EffectTarget:
	if nom_stat == "magie":
		return GameConstants.EffectTarget.MAGIE
	return GameConstants.EffectTarget.ATTAQUE


## …et celle d'une DÉFENSE du d100 (« defense » = la Constitution, « mdf » = le Mental).
static func cible_de_la_defense_d100(nom_stat: String) -> GameConstants.EffectTarget:
	if nom_stat == "mdf":
		return GameConstants.EffectTarget.MDF
	return GameConstants.EffectTarget.DEFENSE


## Le nombre de coups de ce coup-là.
##
## C'est une porte à part de `FicheEntite.get_nb_attaques` : la FICHE ne sait pas qui elle va frapper, donc elle ne
## peut pas lire une entrée conditionnelle. Celui qui COMPTE les coups au moment de frapper a l'adversaire sous la
## main, c'est à lui de le passer (voir `combat_tactical._porter_ses_coups`).
static func nb_attaques_de_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> int:
	if attaquant == null:
		return 1
	return maxi(1, attaquant.get_nb_attaques()
		+ valeur(du_coup(attaquant, defenseur, capacite), GameConstants.EffectTarget.NB_ATTAQUES))


## Les entrées de ce qui frappe : le POUVOIR qui vise quand c'en est un (c'est lui qu'on « utilise contre »), sinon
## l'ARME tenue en main principale.
##
## La main secondaire n'est pas lue pour l'instant : c'est une entrée de plus à brancher, pas une autre règle.
static func entrees_de_ce_qui_frappe(attaquant: FicheEntite,
		capacite: FicheCapacite = null) -> Array[EffetConditionnel]:
	if capacite != null and not capacite.effets_conditionnels.is_empty():
		return capacite.effets_conditionnels
	var frappeur := _arme_tenue(attaquant)
	if frappeur != null:
		return frappeur.effets_conditionnels
	return [] as Array[EffetConditionnel]


## Les entrées de ce qui est porté : tout l'ÉQUIPEMENT du défenseur — armure, bouclier, anneau —, c'est par là
## qu'un objet protège mieux contre quelque chose.
##
## On lit tout l'équipement, arme comprise : distinguer « ce qu'on porte » de « ce qu'on manie » demanderait de
## trancher au cas par cas, et c'est l'AUTEUR qui tranche en posant ses entrées où il veut.
static func entrees_portees_par(entite: FicheEntite) -> Array[EffetConditionnel]:
	var entrees: Array[EffetConditionnel] = []
	if entite == null:
		return entrees
	for objet in entite.equipement.values():
		var piece := objet as FicheItem
		if piece == null:
			continue
		for entree in piece.effets_conditionnels:
			if entree != null:
				entrees.append(entree)
	return entrees


## La catégorie SRPG de ce qui frappe — le pouvoir quand c'en est un qui vise, l'arme tenue sinon. Vide quand il
## n'y a rien à comparer (un monstre qui griffe, un pouvoir sans catégorie) : aucune catégorie ne correspond alors
## et l'entrée ne se déclenche pas.
static func categorie_de_ce_qui_frappe(attaquant: FicheEntite, capacite: FicheCapacite = null) -> String:
	if capacite != null and not capacite.srpg_categorie.strip_edges().is_empty():
		return capacite.srpg_categorie
	var frappeur := _arme_tenue(attaquant)
	return frappeur.srpg_categorie if frappeur != null else ""


## La catégorie SRPG de ce qui est porté : l'arme de la main principale. C'est ce qui permet à une entrée de dire
## « faible contre les lances » et d'être lue sur la personne d'en face, qui est peut-être la cible ou l'attaquant.
static func categorie_portee_par(entite: FicheEntite) -> String:
	var frappeur := _arme_tenue(entite)
	if frappeur != null:
		return frappeur.srpg_categorie
	return ""


## L'ARME TENUE EN MAIN PRINCIPALE, ou rien — `FicheEntite.get_arme_equipee` sait déjà qu'un bouclier n'en est pas une.
static func _arme_tenue(entite: FicheEntite) -> FicheItem:
	return entite.get_arme_equipee() if entite != null else null


## Ce qu'une entrée ajoute à son porteur : chaque effet vise une statistique (`cible_stat`), et c'est cet énuméré
## qui décide de sa place — dans le camp du frappeur ou dans celui de la cible (voir les deux listes du haut).
##
## Une cible absente des deux listes est ignorée : un effet qui vise des PV, un état ou une résistance n'a rien à
## faire dans un coup. `c_est_le_frappeur` décide du camp qui reçoit les valeurs.
static func _ajouter(paquet: Dictionary, entree: EffetConditionnel, c_est_le_frappeur: bool) -> void:
	var a_parle := false
	for effet in entree.effets:
		if effet == null:
			continue
		# Pas de variable nommée `valeur` ici : elle masquerait la fonction statique du même nom (voir `valeur`).
		var montant := int(DiceUtils.get_mean_value(effet.formule))
		if montant == 0:
			continue
		var cible := effet.cible_stat
		var me_revient := cible in (CIBLES_DU_FRAPPEUR if c_est_le_frappeur else CIBLES_DE_LA_CIBLE)
		if not me_revient:
			continue
		var valeurs: Dictionary = paquet["valeurs"]
		valeurs[cible] = int(valeurs.get(cible, 0)) + montant
		a_parle = true
	if a_parle:
		paquet["raisons"].append(_raison(entree))


## Ce qu'un modificateur conditionnel « contre ce type » ajoute à son porteur : chaque cible d'effet visée est rangée
## dans le camp qui le porte (celui qui frappe ou celui qui encaisse), exactement comme `_ajouter`. `ALL_SAVES`
## n'est rangé QUE sous sa clé — les systèmes qui lisent une sauvegarde nommée ajoutent déjà `ALL_SAVES` à côté
## (voir ReglesD20.resoudre_attaque_contre) : l'éclater ici compterait le bonus deux fois.
static func _ajouter_modificateur_contre_type(paquet: Dictionary, porteur: FicheEntite, modif: Dictionary,
		c_est_le_frappeur: bool) -> void:
	var effet: EffetCapacite = modif.get("effet")
	if effet == null:
		return
	var montant := int(modif.get("valeur", 0))
	if montant == 0:
		return
	var cibles := CIBLES_DU_FRAPPEUR if c_est_le_frappeur else CIBLES_DE_LA_CIBLE
	var a_parle := false
	for cible in cibles:
		if effet.cible_stat == GameConstants.EffectTarget.ALL_SAVES \
				and cible != GameConstants.EffectTarget.ALL_SAVES:
			continue
		if not porteur.effet_vise_la_stat(effet, cible):
			continue
		var valeurs: Dictionary = paquet["valeurs"]
		valeurs[cible] = int(valeurs.get(cible, 0)) + montant
		a_parle = true
	if a_parle:
		paquet["raisons"].append(Traduction.texte("BONUS_MODIFICATEUR_CONTRE_TYPE_TEXT") % GameConstants.get_nom_type_entite(effet.targettype))


## Les bonus d'objet « contre » : le paquet du coup les reçoit UNE FOIS, comme tout le reste.
##   • CE QUI FRAPPE, contre le TYPE DU DÉFENSEUR : `bonus_attaque_contre_type` (ATTAQUE, et MAGIE pour le d100),
##     `bonus_degats_contre_type` (DEGATS) ;
##   • CE QUI ENCAISSE, contre le TYPE DE L'ATTAQUANT : `bonus_classe_armure_contre_type` (AC et DEFENSE),
##     `bonus_sauvegarde_contre_type` (ALL_SAVES — la porte des sauvegardes l'ajoute à chaque jet) ;
##   • CE QUI ENCAISSE, contre les TYPES D'EFFET/DÉGÂTS de l'attaque : `bonus_classe_armure_contre` (AC et DEFENSE).
## Aucun dé : ce sont des entiers de fiche, les types subis se déduisant comme pour une sauvegarde.
static func _ajouter_les_bonus_des_objets(paquet: Dictionary, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite, main_secondaire: bool) -> void:
	var type_du_defenseur := defenseur.type_entite
	var type_de_l_attaquant := attaquant.type_entite
	var contre_defenseur := Traduction.texte("BONUS_MODIFICATEUR_CONTRE_TYPE_TEXT") % GameConstants.get_nom_type_entite(type_du_defenseur).to_lower()
	var contre_attaquant := Traduction.texte("BONUS_MODIFICATEUR_CONTRE_TYPE_TEXT") % GameConstants.get_nom_type_entite(type_de_l_attaquant).to_lower()

	var attaque_vs := attaquant.get_bonus_d_attaque_contre_type(type_du_defenseur)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.ATTAQUE, attaque_vs, contre_defenseur)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.MAGIE, attaque_vs, contre_defenseur)
	var degats_vs := attaquant.get_bonus_de_degats_contre_type(type_du_defenseur)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.DEGATS, degats_vs, contre_defenseur)

	var ca_vs := defenseur.get_bonus_de_classe_armure_contre_type(type_de_l_attaquant)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.AC, ca_vs, contre_attaquant)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.DEFENSE, ca_vs, contre_attaquant)
	var sauvegarde_vs := defenseur.get_bonus_de_sauvegarde_contre_type(type_de_l_attaquant)
	_ajouter_un_montant(paquet, GameConstants.EffectTarget.ALL_SAVES, sauvegarde_vs, contre_attaquant)

	var types_subis := _types_de_ce_qui_frappe(attaquant, capacite, main_secondaire)
	var ca_contre := defenseur.get_bonus_de_classe_armure_contre(types_subis)
	if ca_contre != 0:
		var raison := Traduction.texte("BONUS_MODIFICATEUR_CONTRE_TYPE_TEXT") % "/".join(types_subis) if not types_subis.is_empty() else Traduction.texte("BONUS_BONUS_DES_OBJETS_TEXT_CONTRE_TYPES")
		_ajouter_un_montant(paquet, GameConstants.EffectTarget.AC, ca_contre, raison)
		_ajouter_un_montant(paquet, GameConstants.EffectTarget.DEFENSE, ca_contre, raison)


## Les types d'effet/dégâts que cette attaque fait subir. Pour une capacité, `ReglesCombat.types_de_la_capacite` les
## réunit tous (types des effets, type de dégâts, états, catégorie). Pour un coup d'arme ou naturel, c'est le type
## de dégâts de l'ARME TENUE (ou de la créature) — la même porte que le combat, sans lancer de dé.
static func _types_de_ce_qui_frappe(attaquant: FicheEntite, capacite: FicheCapacite,
		main_secondaire: bool) -> Array[String]:
	if capacite != null:
		return ReglesCombat.types_de_la_capacite(capacite)
	var mots: Array[String] = []
	if attaquant == null:
		return mots
	var mot := ReglesCombat.mot_du_type_degats(attaquant.get_type_de_l_attaque_de_base(main_secondaire))
	if not mot.is_empty():
		mots.append(mot)
	return mots


## Ajoute un montant à une cible du paquet, avec sa raison — sans rien faire à zéro, pour qu'un dictionnaire vide
## ou un objet muet ne laisse aucune trace. Le nom est distinct de `_ajouter`, qui range un `EffetConditionnel`.
static func _ajouter_un_montant(paquet: Dictionary, cible: GameConstants.EffectTarget, montant: int,
		raison: String) -> void:
	if montant == 0:
		return
	var valeurs: Dictionary = paquet["valeurs"]
	valeurs[cible] = int(valeurs.get(cible, 0)) + montant
	if not (paquet["raisons"] as Array).has(raison):
		(paquet["raisons"] as Array).append(raison)


## Le mot d'une entrée, pour lire ce qui a parlé : son campement, puis ce qu'elle regardait. Court, et il vient de
## la DONNÉE — jamais d'une table parallèle à tenir à jour.
static func _raison(entree: EffetConditionnel) -> String:
	var cote := (
		Traduction.texte("COMMON_FORT_TEXT")
		if entree.avantage == EffetConditionnel.Avantage.FORT
		else Traduction.texte("COMMON_FAIBLE_TEXT")
	)
	var quoi: Array[String] = []
	for mot in entree.categories:
		quoi.append("« %s »" % mot)
	for race in entree.races:
		quoi.append(GameConstants.get_nom_race(race))
	for classe in entree.classes:
		quoi.append(GameConstants.get_nom_classe(classe))
	return Traduction.texte("STATUT_BONUS_CONTRE_TEXT") % [cote, ", ".join(quoi)] if not quoi.is_empty() else cote
