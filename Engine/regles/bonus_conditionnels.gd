class_name BonusConditionnels
extends RefCounted

## ⭐⭐⭐⭐⭐ LES EFFETS CONDITIONNELS, LUS AU MOMENT DU COUP (22 déc. 2026).
##
## Demande de l'auteur : « je donne le raceID humain et un effet +1 to hit, et encore la raceID humain et un effet +2
## damage : cela est-il possible à cabler ou trop en dehors de ce qu'on a déjà ? Parce que le +1 to hit c'est lu à un
## moment bien différent du +2 dégâts et ça veut dire qu'à chaque fois il faut checker classe/race de la cible… est-ce
## trop lourd ? » — puis sa précision, qui est le cœur de la chose : « je parle de l'inverse : si je cible un humain
## alors je bénéficie de +1 pour toucher et +2 aux dégâts ».
##
## ⭐⭐⭐⭐ LA RÉPONSE TIENT EN UNE PHRASE : **on lit UNE FOIS PAR COUP, pas une fois par ligne de code.** Le coup se
## résout dans une seule fonction (`ReglesD20.resoudre_attaque_contre`), qui tient les DEUX combattants dans la main :
## c'est là que ce fichier est appelé, et il rend le paquet complet que les étapes se partagent. Rien, ensuite, ne
## redemande la race, la classe ou l'arme de quiconque — et les deux exemples de l'auteur (un bonus au toucher, un bonus
## aux dégâts) sont remplis par la MÊME lecture, lus à deux moments différents.
##
## ⚠️⚠️ OÙ LA DONNÉE VIT, ET CE FUT UNE CORRECTION DE SA PART (22 déc. 2026) : « je t'avoue que je ne comprends pas le
## principe d'avoir ce BONUS_CONTRE_PEUBLES qui liste une constante de bonus dans le code (ça pollue les milliers de
## constantes qu'on a déjà) ». Il avait raison : il n'y a donc PLUS de table dans `GameConstants`, et rien d'autre à
## lire que les FICHES — les entrées `EffetConditionnel` portées par ce qui frappe et par ce qui encaisse.
##
## ⚠️ UN CALCUL PAR CIBLE, ET C'EST VOULU (sa réponse du même jour : « en effet ça fait un calcul par cible on est
## d'accord ») : un pouvoir qui touche plusieurs personnes en juge donc une par une. C'est pourquoi `du_coup` prend UNE
## cible, et jamais une liste.
##
## ⭐⭐⭐⭐⭐ LE PAQUET EST RANGÉ PAR **CIBLE D'EFFET**, ET NON PAR ÉTAPE DU COUP (22 déc. 2026, seconde demande de
## l'auteur : « le minimum que ces bonus conditionnels doivent pouvoir affecter est l'ensemble des défenses (CA, jets de
## sauvegardes), les stats dérivées du d100/srpg (att, def, matt, mdef), les trois stats listées ci-dessus (bonus
## touche, bonus critique, bonus power), les stats utiles au d20 (bonus degats, spell attack bonus) et le nombre
## d'attaques »). C'est la seule forme qui tienne : chaque système lit SES statistiques, à SES moments, et un seul
## endroit dit qui peut donner quoi.
##
## ⚠️⚠️ LES DEUX LISTES CI-DESSOUS SONT TOUT CE QU'IL Y A À TOUCHER POUR OUVRIR UNE CIBLE DE PLUS. Y ajouter un nom
## d'énuméré la fait vivre ; l'oublier la laisse muette — et c'est le comportement qui protège tout l'existant : une
## cible qui n'est dans aucune des deux est ignorée en silence (un effet qui vise des PV, un état, une résistance).
##
## ⚠️ LES DEUX CÔTÉS NE SE MÉLANGENT PAS, et c'est la règle de l'auteur (« au bénéfice du porteur ») : ce qui frappe
## se donne de l'attaque, jamais de la défense, et ce qui encaisse se donne de la défense, jamais de l'attaque. C'est
## ce qui rend une armure « qui protège mieux contre les lances » possible, et c'est le sens de sa correction.
##
## ⚠️⚠️ ELLE NE CONSOMME AUCUN DÉ, ET C'EST UNE GARANTIE, PAS UN HASARD : les formules sont lues à leur MOYENNE
## (`DiceUtils.get_mean_value`, qui ne lance rien) — un « 1d6 » vaut donc 3. L'ordre des tirages d'un combat ne bouge
## jamais, exactement comme pour le bonus conditionnel des sauvegardes (`ReglesD20.bonus_de_sauvegarde_contre`), et
## l'aperçu affiché dit ce que le dé fera. ⚠️ C'est aussi ce qui permet à `Tests/test_bonus_conditionnels.gd` de
## comparer deux coups à GRAINE ÉGALE : les mêmes dés tombent, et le seul écart est la donnée des fiches.
##
## ⚠️ CE QU'ELLE NE LIT PAS ENCORE : les entrées portées par les ÉTATS (`etats_actifs`) et par la main secondaire. Comme
## les deux listes ci-dessous, ce sont des PORTEURS de plus, pas une autre mécanique.

## CE QUE CELUI QUI FRAPPE SE DONNE À LUI-MÊME : tout ce qui attaque, blesse, touche, critique ou frappe plus souvent.
## ⚠️ `ATTAQUE` sert aux DEUX systèmes (voir GameConstants.EffectTarget) : le bonus d'attaque de la classe en d20, la
## Force en d100 — et `MAGIE` est la seconde attaque du d100, celle d'un pouvoir.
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

## CE QUE CELUI QUI ENCAISSE SE DONNE À LUI-MÊME : les défenses, et elles seules — la CA, les quatre défenses du d100
## (`DEFENSE` et `MDF`) et les trois sauvegardes (`VIG`, `REF`, `VOL`, plus « toutes les sauvegardes »).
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
## ⚠️ LES VALEURS SONT INDEXÉES PAR `GameConstants.EffectTarget` (voir `valeur`), donc un système ne lit que ce qui le
## concerne : le d20 `ATTAQUE`, `ATTAQUE_SORT`, `AC`, `DEGATS` et les sauvegardes ; le d100/SRPG les mêmes plus
## `MAGIE`, `DEFENSE`, `MDF` ; le mode stratégique les trois `BONUS_*`.
##
## `raisons` nomme les entrées qui ont parlé, en clair (« fort contre « hache » ») : c'est ce qu'un essai lit, et ce
## qu'un écran pourrait montrer un jour. ⚠️ Le JOURNAL du combat reste muet, et c'est la décision de l'auteur (22 déc.
## 2026) : « si un tel objet est créé sa description doit l'expliquer en premier lieu » — c'est donc la fiche qui
## explique, pas le journal.
static func du_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null, main_secondaire: bool = false) -> Dictionary:
	var paquet := {
		"valeurs": {} as Dictionary,
		"raisons": [] as Array[String],
	}
	# ⚠️ SANS LES DEUX COMBATTANTS, IL N'Y A RIEN À DIRE : un appelant qui ne sait pas qui il vise n'obtient pas un
	# bonus deviné, il obtient le silence.
	if attaquant == null or defenseur == null:
		return paquet

	# ⭐⭐⭐ LES DEUX CÔTÉS PARLENT, ET CHACUN POUR SOI : ce que l'attaquant UTILISE se lit sur la défense de l'autre,
	# ce que le défenseur PORTE se lit sur l'attaque de l'autre. L'effet va toujours à SON PORTEUR — c'est la règle de
	# l'auteur (« au bénéfice du porteur »), et c'est ce qui rend une armure possible.
	var ce_qui_frappe := categorie_de_ce_qui_frappe(attaquant, capacite)
	var ce_qui_encaisse := categorie_portee_par(defenseur)

	for entree in entrees_de_ce_qui_frappe(attaquant, capacite):
		if entree.correspond([ce_qui_encaisse], defenseur.race, defenseur.classe):
			_ajouter(paquet, entree, true)

	for entree in entrees_portees_par(defenseur):
		if entree.correspond([ce_qui_frappe], attaquant.race, attaquant.classe):
			_ajouter(paquet, entree, false)

	# ⭐⭐⭐⭐⭐ LES BOOST/CURSE À `targettype` PRÉCIS (13 janv. 2027) : ce sont des conditions « contre ce type »,
	# portées par les états actifs ou les capacités passives des deux combattants. Chacun parle quand l'AUTRE est
	# du type visé : ce que l'attaquant porte contre le type du défenseur va à ses propres jets, et ce que le
	# défenseur porte contre le type de l'attaquant va à ses propres défenses. Comme tout le reste ici, ces
	# montants ne sont lus qu'UNE FOIS par coup et ne tirent aucun dé.
	for modif in attaquant.modificateurs_contre_le_type(defenseur.type_entite):
		_ajouter_modificateur_contre_type(paquet, attaquant, modif, true)
	for modif in defenseur.modificateurs_contre_le_type(attaquant.type_entite):
		_ajouter_modificateur_contre_type(paquet, defenseur, modif, false)

	# ⭐⭐⭐⭐⭐ LES BONUS PASSIFS D'OBJET « CONTRE » (13 janv. 2027) : les quatre dictionnaires par TYPE D'ENTITÉ et
	# celui de CA par TYPE D'EFFET/DÉGÂTS (`FicheItem`) se lisent ici, une seule fois par coup, comme le reste.
	_ajouter_les_bonus_des_objets(paquet, attaquant, defenseur, capacite, main_secondaire)

	return paquet


## LA VALEUR D'UNE CIBLE DANS LE PAQUET, ou 0 quand rien ne l'a visée — c'est la lecture que font tous les systèmes,
## et elle ne peut pas se tromper de clé (un `get` sur un nom mal orthographié rendrait 0 en silence).
static func valeur(paquet: Dictionary, cible: GameConstants.EffectTarget) -> int:
	if paquet.is_empty():
		return 0
	var valeurs: Dictionary = paquet.get("valeurs", {})
	return int(valeurs.get(cible, 0))


## LA CIBLE D'EFFET D'UNE ATTAQUE DU d100, par son nom de fiche : les deux attaques de `STATS_DERIVEES_D100`
## (« attaque » = la Force, « magie » = l'Intelligence). ⚠️ C'est le NOM qui vient de là, jamais d'une table parallèle :
## un système qui écrirait « attaque » pour un sort se tromperait d'une seule lettre, et l'aperçu mentirait.
static func cible_de_l_attaque_d100(nom_stat: String) -> GameConstants.EffectTarget:
	if nom_stat == "magie":
		return GameConstants.EffectTarget.MAGIE
	return GameConstants.EffectTarget.ATTAQUE


## …et celle d'une DÉFENSE du d100 (« defense » = la Constitution, « mdf » = le Mental).
static func cible_de_la_defense_d100(nom_stat: String) -> GameConstants.EffectTarget:
	if nom_stat == "mdf":
		return GameConstants.EffectTarget.MDF
	return GameConstants.EffectTarget.DEFENSE


## LE NOMBRE DE COUPS DE CE COUP-LÀ (22 déc. 2026 — sa liste : « …et le nombre d'attaques »).
##
## ⚠️⚠️ C'EST UNE PORTE À PART DE `FicheEntite.get_nb_attaques`, ET ELLE A SA RAISON D'ÊTRE : la FICHE ne sait pas qui
## elle va frapper, donc elle ne peut pas lire une entrée conditionnelle — c'est la même raison qui fait vivre
## `ReglesD20.bonus_de_touche_contre` ici plutôt que dans la fiche. Celui qui COMPTE les coups au moment de frapper,
## lui, a l'adversaire sous la main : c'est à lui de le passer (voir `combat_tactical._porter_ses_coups`).
static func nb_attaques_de_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> int:
	if attaquant == null:
		return 1
	return maxi(1, attaquant.get_nb_attaques()
		+ valeur(du_coup(attaquant, defenseur, capacite), GameConstants.EffectTarget.NB_ATTAQUES))


## LES ENTRÉES DE CE QUI FRAPPE : le POUVOIR qui vise, quand c'en est un (c'est lui qu'on « utilise contre »), sinon
## l'ARME tenue en main principale.
##
## ⚠️ LA MAIN SECONDAIRE N'EST PAS LUE, pour l'instant : c'est une entrée de plus à brancher, pas une autre règle, et
## personne ne s'en sert aujourd'hui. Quand ce sera fait, ce sera ici.
static func entrees_de_ce_qui_frappe(attaquant: FicheEntite,
		capacite: FicheCapacite = null) -> Array[EffetConditionnel]:
	if capacite != null and not capacite.effets_conditionnels.is_empty():
		return capacite.effets_conditionnels
	var frappeur := _arme_tenue(attaquant)
	if frappeur != null:
		return frappeur.effets_conditionnels
	return [] as Array[EffetConditionnel]


## LES ENTRÉES DE CE QUI EST PORTÉ : tout l'ÉQUIPEMENT du défenseur — c'est l'armure, le bouclier, l'anneau, et c'est
## par là qu'un objet protège mieux contre quelque chose.
##
## ⚠️ ON LIT TOUT L'ÉQUIPEMENT, ARME COMPRISE : distinguer « ce qu'on porte » de « ce qu'on manie » demanderait de
## trancher au cas par cas, et c'est l'AUTEUR qui le tranche en posant ses entrées où il veut. Un effet conditionnel
## qui ne doit servir qu'en attaquant n'a rien à faire sur une armure.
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


## LA CATÉGORIE SRPG DE CE QUI FRAPPE — le pouvoir quand c'en est un qui vise, l'arme tenue sinon. Vide quand il n'y a
## rien à comparer (un monstre qui griffe, un pouvoir sans catégorie) : aucune catégorie ne correspond alors, et
## l'entrée ne se déclenche pas — c'est le silence, jamais une invention.
static func categorie_de_ce_qui_frappe(attaquant: FicheEntite, capacite: FicheCapacite = null) -> String:
	if capacite != null and not capacite.srpg_categorie.strip_edges().is_empty():
		return capacite.srpg_categorie
	var frappeur := _arme_tenue(attaquant)
	return frappeur.srpg_categorie if frappeur != null else ""


## LA CATÉGORIE SRPG DE CE QUI EST PORTÉ — l'arme de la main principale : c'est ce qui permet à une entrée de dire
## « faible contre les lances » et d'être lue sur la personne d'en face, qui est peut-être la cible (son arme) ou
## l'attaquant (le sien).
static func categorie_portee_par(entite: FicheEntite) -> String:
	var frappeur := _arme_tenue(entite)
	if frappeur != null:
		return frappeur.srpg_categorie
	return ""


## L'ARME TENUE EN MAIN PRINCIPALE, ou rien — `FicheEntite.get_arme_equipee` sait déjà qu'un bouclier n'en est pas une.
static func _arme_tenue(entite: FicheEntite) -> FicheItem:
	return entite.get_arme_equipee() if entite != null else null


## ⭐⭐⭐ CE QU'UNE ENTRÉE AJOUTE À SON PORTEUR : chaque effet vise une statistique (`cible_stat`), et c'est cet
## énuméré qui décide de sa place — dans le camp du frappeur ou dans celui de la cible (voir les deux listes du haut).
##
## ⚠️ UNE CIBLE DES DEUX LISTES ABSENTE EST IGNORÉE, et c'est délibéré : un effet qui vise des PV, un état ou une
## résistance n'a rien à faire dans un coup, et l'inventer serait pire que de ne rien faire.
## ⚠️ `c_est_le_frappeur` DÉCIDE DU CAMP QUI REÇOIT LES VALEURS. Le sens est celui de l'auteur — l'effet va à son
## PORTEUR, et un attaquant ne se donne pas de la défense.
static func _ajouter(paquet: Dictionary, entree: EffetConditionnel, c_est_le_frappeur: bool) -> void:
	var a_parle := false
	for effet in entree.effets:
		if effet == null:
			continue
		# ⚠️ PAS DE VARIABLE NOMMÉE `valeur` ICI : elle masquerait la fonction statique du même nom (voir `valeur`).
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


## ⭐⭐⭐ CE QU'UN MODIFICATEUR CONDITIONNEL « CONTRE CE TYPE » AJOUTE À SON PORTEUR : chaque cible d'effet que
## l'effet vise est rangée dans le camp qui le porte (celui qui frappe ou celui qui encaisse), exactement comme
## `_ajouter`. ⚠️ `ALL_SAVES` n'est rangé QUE sous sa clé — les système qui lisent une sauvegarde nommée ajoutent
## déjà `ALL_SAVES` à côté (voir ReglesD20.resoudre_attaque_contre) : l'éclater ici compterait le bonus deux fois.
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
		paquet["raisons"].append("contre %s" % GameConstants.get_nom_type_entite(effet.targettype))


## ⭐⭐⭐⭐⭐ LES BONUS D'OBJET « CONTRE » (13 janv. 2027) — le paquet du coup les reçoit UNE FOIS, comme tout le reste.
##   • CE QUI FRAPPE, contre le TYPE DU DÉFENSEUR : `bonus_attaque_contre_type` (ATTAQUE, et MAGIE pour le d100),
##     `bonus_degats_contre_type` (DEGATS) ;
##   • CE QUI ENCAISSE, contre le TYPE DE L'ATTAQUANT : `bonus_classe_armure_contre_type` (AC et DEFENSE),
##     `bonus_sauvegarde_contre_type` (ALL_SAVES — la porte des sauvegardes l'ajoute à chaque jet) ;
##   • CE QUI ENCAISSE, contre les TYPES D'EFFET/DÉGÂTS de l'attaque : `bonus_classe_armure_contre` (AC et DEFENSE).
## ⚠️ AUCUN DÉ : ce sont des entiers de fiche. Les types d'effet subis se déduisent comme pour une sauvegarde — les
## types de la capacité et de ses effets, ou le type de dégâts de l'arme tenue pour une attaque de base.
static func _ajouter_les_bonus_des_objets(paquet: Dictionary, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite, main_secondaire: bool) -> void:
	var type_du_defenseur := defenseur.type_entite
	var type_de_l_attaquant := attaquant.type_entite
	var contre_defenseur := "contre %s" % GameConstants.get_nom_type_entite(type_du_defenseur).to_lower()
	var contre_attaquant := "contre %s" % GameConstants.get_nom_type_entite(type_de_l_attaquant).to_lower()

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
		var raison := "contre %s" % "/".join(types_subis) if not types_subis.is_empty() else "contre tous types"
		_ajouter_un_montant(paquet, GameConstants.EffectTarget.AC, ca_contre, raison)
		_ajouter_un_montant(paquet, GameConstants.EffectTarget.DEFENSE, ca_contre, raison)


## LES TYPES D'EFFET/DÉGÂTS QUE CETTE ATTAQUE FAIT SUBIR. Pour une capacité, `ReglesCombat.types_de_la_capacite` les
## réunit tous (types des effets, type de dégâts, états, catégorie). Pour un coup d'arme ou naturel, c'est le type de
## dégâts de l'ARME TENUE (ou de la créature) — la même porte que le combat, sans lancer de dé.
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


## AJOUTE UN MONTANT À UNE CIBLE DU PAQUET, avec sa raison — sans rien faire à zéro, pour qu'un dictionnaire vide ou un
## objet muet ne laisse aucune trace. ⚠️ Le nom est distinct de `_ajouter`, qui range un `EffetConditionnel`.
static func _ajouter_un_montant(paquet: Dictionary, cible: GameConstants.EffectTarget, montant: int,
		raison: String) -> void:
	if montant == 0:
		return
	var valeurs: Dictionary = paquet["valeurs"]
	valeurs[cible] = int(valeurs.get(cible, 0)) + montant
	if not (paquet["raisons"] as Array).has(raison):
		(paquet["raisons"] as Array).append(raison)


## LE MOT D'UNE ENTRÉE, pour lire ce qui a parlé : son campement, puis ce qu'elle regardait. Court, et il vient de la
## DONNÉE — jamais d'une table parallèle à tenir à jour.
static func _raison(entree: EffetConditionnel) -> String:
	var cote := "fort" if entree.avantage == EffetConditionnel.Avantage.FORT else "faible"
	var quoi: Array[String] = []
	for mot in entree.categories:
		quoi.append("« %s »" % mot)
	for race in entree.races:
		quoi.append(GameConstants.get_nom_race(race))
	for classe in entree.classes:
		quoi.append(GameConstants.get_nom_classe(classe))
	return "%s contre %s" % [cote, ", ".join(quoi)] if not quoi.is_empty() else cote
