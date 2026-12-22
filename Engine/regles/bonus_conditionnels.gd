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
## c'est là que ce fichier est appelé, et il rend le paquet complet que les trois étapes se partagent. Rien, ensuite, ne
## redemande la race, la classe ou l'arme de quiconque — et les deux exemples de l'auteur (un bonus au toucher, un bonus
## aux dégâts) sont remplis par la MÊME lecture, lus à deux moments différents.
##
## ⚠️⚠️ OÙ LA DONNÉE VIT, ET CE FUT UNE CORRECTION DE SA PART (22 déc. 2026) : « je t'avoue que je ne comprends pas le
## principe d'avoir ce BONUS_CONTRE_PEUBLES qui liste une constante de bonus dans le code (ça pollue les milliers de
## constantes qu'on a déjà) ». Il avait raison : il n'y a donc PLUS de table dans `GameConstants`, et rien d'autre à
## lire que les FICHES — les entrées `EffetConditionnel` portées par ce qui frappe et par ce qui encaisse (voir plus
## bas). Son résumé est le bon : « le but c'est de poser sur un objet ou une capacité un ou plusieurs effets
## conditionnels quand on utilise cet objet contre une race, une classe ou une catégorie ».
##
## ⚠️ UN CALCUL PAR CIBLE, ET C'EST VOULU (sa réponse du même jour : « en effet ça fait un calcul par cible on est
## d'accord ») : un pouvoir qui touche plusieurs personnes en juge donc une par une. C'est pourquoi `du_coup` prend UNE
## cible, et jamais une liste.
##
## LES TROIS LECTURES, ET ELLES VIENNENT DU MÊME PAQUET :
##   • `toucher` — ce que l'ATTAQUANT gagne au dé d'attaque (le « +1 to hit » du d20) ;
##   • `degats`  — ce qu'il ajoute aux dégâts, AVANT les résistances de la cible et donc avant le ×1,5 du critique ;
##   • `defense` — ce que la CIBLE gagne quand on la vise (« être humain me donne +1 », l'armure qui protège mieux).
## C'est la `cible_stat` de chaque effet qui range sa valeur : `ATTAQUE`, `DEGATS` ou `AC`. ⚠️ Un effet qui vise autre
## chose (des PV, un état, une résistance) est IGNORÉ ICI, en silence : ces trois étapes-ci n'ont rien à en faire, et
## inventer un effet serait pire que de ne rien faire.
##
## ⚠️⚠️ ELLE NE CONSOMME AUCUN DÉ, ET C'EST UNE GARANTIE, PAS UN HASARD : les formules sont lues à leur MOYENNE
## (`DiceUtils.get_mean_value`, qui ne lance rien) — un « 1d6 » vaut donc 3. L'ordre des tirages d'un combat ne bouge
## jamais, exactement comme pour le bonus conditionnel des sauvegardes (`ReglesD20.bonus_de_sauvegarde_contre`), et
## l'aperçu affiché dit ce que le dé fera. ⚠️ C'est aussi ce qui permet à `Tests/test_bonus_conditionnels.gd` de
## comparer deux coups à GRAINE ÉGALE : les mêmes dés tombent, et le seul écart est la donnée des fiches.
##
## ⚠️ CE QU'ELLE NE LIT PAS ENCORE, ET QUI EST PRÉVU : les entrées portées par les ÉTATS (`etats_actifs`), la main
## secondaire, et les effets qui ne visent pas ces trois statistiques. Rien n'est fermé : ce sont des porteurs et des
## cibles de plus, pas une autre mécanique.

## Ce que la CIBLE déclenche pour ce coup, sous la forme
## `{ "toucher": int, "degats": int, "defense": int, "raisons": Array[String] }`.
##
## `raisons` nomme les entrées qui ont parlé, en clair (« fort contre « hache » ») : c'est ce qu'un essai lit, et ce
## qu'un écran pourrait montrer un jour. ⚠️ Le JOURNAL du combat reste muet, et c'est la décision de l'auteur (22 déc.
## 2026) : « si un tel objet est créé sa description doit l'expliquer en premier lieu » — c'est donc la fiche qui
## explique, pas le journal.
static func du_coup(attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	var paquet := {
		"toucher": 0,
		"degats": 0,
		"defense": 0,
		"bonus_toucher": 0,
		"bonus_critique": 0,
		"bonus_puissance": 0,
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

	return paquet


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


## LA CATÉGORIE SRPG DE CE QUI EST PORTÉ — l'arme de la main principale, puis les autres pièces dans l'ordre de
## l'équipement : c'est ce qui permet à une entrée de dire « faible contre les lances » et d'être lue sur la personne
## d'en face, qui est peut-être la cible (son arme) ou l'attaquant (le sien).
static func categorie_portee_par(entite: FicheEntite) -> String:
	var frappeur := _arme_tenue(entite)
	if frappeur != null:
		return frappeur.srpg_categorie
	return ""


## L'ARME TENUE EN MAIN PRINCIPALE, ou rien — `FicheEntite.get_arme_equipee` sait déjà qu'un bouclier n'en est pas une.
static func _arme_tenue(entite: FicheEntite) -> FicheItem:
	return entite.get_arme_equipee() if entite != null else null


## ⭐⭐⭐ CE QU'UNE ENTRÉE FAIT À SON PORTEUR : ses effets visent une STATISTIQUE, et trois d'entre elles seulement ont
## une place dans un coup — le dé (`ATTAQUE`), les dégâts (`DEGATS`) et la défense (`AC`). Le reste est ignoré, dit
## ici et pas ailleurs.
##
## ⚠️ `c_est_le_frappeur` DÉCIDE DU SEIN QUI RECEVRONT LES VALEURS : un attaquant ne se donne pas de la défense, et un
## défenseur ne se donne pas du toucher. Le sens est celui de l'auteur — l'effet va à son PORTEUR.
static func _ajouter(paquet: Dictionary, entree: EffetConditionnel, c_est_le_frappeur: bool) -> void:
	var a_parle := false
	for effet in entree.effets:
		if effet == null:
			continue
		var valeur := int(DiceUtils.get_mean_value(effet.formule))
		if valeur == 0:
			continue
		match effet.cible_stat:
			GameConstants.EffectTarget.ATTAQUE:
				if c_est_le_frappeur:
					paquet["toucher"] = int(paquet["toucher"]) + valeur
					a_parle = true
			GameConstants.EffectTarget.DEGATS:
				if c_est_le_frappeur:
					paquet["degats"] = int(paquet["degats"]) + valeur
					a_parle = true
			GameConstants.EffectTarget.AC:
				if not c_est_le_frappeur:
					paquet["defense"] = int(paquet["defense"]) + valeur
					a_parle = true
			# ⭐⭐⭐ LES TROIS VALEURS DU MODE STRATÉGIQUE (22 déc. 2026, voir GameConstants.EffectTarget) : le
			# pourcentage de toucher, celui de critique et la précision magique. C'est le TRIANGLE DES ARMES qui les
			# réclame — « +5 au toucher si fort, −5 si faible » — et elles ne sont lues que par ce mode-là, aux quatre
			# points de lecture de `ReglesStrategiques` (l'issue jouée et les deux pourcentages affichés).
			# ⚠️ ELLES AUSSI VONT AU FRAPPEUR SEUL : c'est lui qui touche, qui critique, ou qui lance mieux.
			GameConstants.EffectTarget.BONUS_TOUCHER:
				if c_est_le_frappeur:
					paquet["bonus_toucher"] = int(paquet["bonus_toucher"]) + valeur
					a_parle = true
			GameConstants.EffectTarget.BONUS_CRITIQUE:
				if c_est_le_frappeur:
					paquet["bonus_critique"] = int(paquet["bonus_critique"]) + valeur
					a_parle = true
			GameConstants.EffectTarget.BONUS_PUISSANCE:
				if c_est_le_frappeur:
					paquet["bonus_puissance"] = int(paquet["bonus_puissance"]) + valeur
					a_parle = true
			_:
				pass
	if a_parle:
		paquet["raisons"].append(_raison(entree))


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
