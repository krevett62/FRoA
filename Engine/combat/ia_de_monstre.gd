class_name IaDeMonstre
extends RefCounted

## ==============================================================================
## LE CHOIX D'UN MONSTRE — LA RÈGLE, ÉCRITE UNE SEULE FOIS POUR LES DEUX ÉCRANS
## ==============================================================================
##
## Ce fichier porte ce qui est COMMUN aux deux écrans (le couloir et le plateau) : les priorités du classeur,
## leurs seuils, les tirages. Chaque écran garde ce qui lui est propre.
##
## Ce qu'il ne connaît pas : la façon d'ATTEINDRE une cible (le couloir mesure en BANDES, le plateau en CASES,
## avec des zones) et la façon de CHOISIR une cible. Les trois arrivent par des PORTES — des `Callable` fournis
## par l'appelant (même esprit que `IaSpecifiques`).
##
## Il porte les quatre priorités du classeur dans leur ordre (soin, renfort, offensif — le repli appartient aux
## écrans), le tirage AU POIDS, le tirage `ai_bit` de la créature et la mémoire d'un renfort déjà posé.
##
## L'ORDRE DES TIRAGES EST SACRÉ : chaque porte est appelée À L'ENDROIT EXACT où l'écran classique l'appelait,
## jamais plus tôt, jamais deux fois. Le blessé se cherche après le test « je me soigne », et les cibles d'un
## pouvoir se tirent UNE seule fois, celle qu'on garde.

## La cible tirée au poids dans l'équipe du joueur — la règle du combat classique, déplacée ici parce que les
## patrons d'IA spécifiques l'appellent depuis les deux écrans (voir `IaSpecifiques.cible_du_groupe`).
##
## Le premier de l'équipe a le plus gros poids (`MAX_EQUIPES - i`) : celui de devant attire les coups. Ce qui est
## INSENSIBLE au type de dégâts (résistance >= 100) ne compte pas comme cible ; s'il ne reste que des
## insensibles, on en tire un au hasard.
##
## `categorie_source` et `matiere_source` sont la catégorie et la matière de ce qui va frapper (voir
## GameConstants.Rarete), à donner quand on les connaît, c'est-à-dire quand le pouvoir qui part est déjà tiré
## (voir `IaSpecifiques.lancer_pouvoir`).
static func cible_ponderee_dans(
	equipe: Array[FicheEntite],
	type_degat: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT,
	categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> FicheEntite:
	var candidats: Array[FicheEntite] = []
	var poids: Array[int] = []
	var total_poids: int = 0
	for i in range(equipe.size()):
		var perso := equipe[i]
		if perso == null or not perso.est_vivant():
			continue
		# Elle passe la catégorie et la matière de la source : une cible insensible à cet élément-là n'est pas
		# écartée quand ce qui frappe perce sa protection (voir GameConstants.rarete_perce), et une lame
		# d'argent traverse ce que l'IA croyait infranchissable.
		if perso.get_resistance_totale(type_degat, categorie_source, matiere_source) >= 100:
			continue
		var p: int = poids_de_l_ordre(i)
		candidats.append(perso)
		poids.append(p)
		total_poids += p
	if candidats.is_empty():
		var vivants := equipe.filter(func(e): return e != null and e.est_vivant())
		return vivants.pick_random() if not vivants.is_empty() else null
	var rand := DiceUtils.random_int(1, total_poids)
	var cumul: int = 0
	for i in range(candidats.size()):
		cumul += poids[i]
		if rand <= cumul:
			return candidats[i]
	return candidats[0]


## Le POIDS d'une position dans l'ordre de marche : le premier (`i = 0`) attire le plus gros, le dernier le
## moins — `MAX_EQUIPES - i`, jamais moins que 1. C'est la règle du combat classique, partagée par l'IA
## (`cible_ponderee_dans`) et les pièges (`Piege.get_cibles`).
static func poids_de_l_ordre(i: int) -> int:
	return maxi(1, GameConstants.MAX_EQUIPES - i)


## La cible tirée AU POIDS selon l'ordre de marche, sans aucun filtre de résistance : un piège prend celui
## qui passe, résistant ou non. `null` si personne n'est vivant. Même règle de poids que `cible_ponderee_dans`.
static func cible_par_l_ordre(equipe: Array[FicheEntite]) -> FicheEntite:
	var candidats: Array[FicheEntite] = []
	var poids: Array[int] = []
	var total_poids: int = 0
	for i in range(equipe.size()):
		var perso := equipe[i]
		if perso == null or not perso.est_vivant():
			continue
		var p := poids_de_l_ordre(i)
		candidats.append(perso)
		poids.append(p)
		total_poids += p
	if candidats.is_empty():
		return null
	var rand := DiceUtils.random_int(1, total_poids)
	var cumul := 0
	for i in range(candidats.size()):
		cumul += poids[i]
		if rand <= cumul:
			return candidats[i]
	return candidats[0]


## Le pouvoir que la créature lance ce tour, et sur qui. Un dictionnaire VIDE veut dire « aucun pouvoir » — la
## créature frappera, ou avancera (voir le repli, qui appartient aux écrans).
##
## Rend `{ "capacite": FicheCapacite, "cibles": Array, "sur_allie": bool }` :
##   • `cibles` sont les cibles DÉJÀ tirées (une seule fois), prêtes à lancer ;
##   • `sur_allie` est VRAI quand la capacité se pose sur la créature ou sur un blessé de son camp — ce que le
##     plateau lit pour savoir s'il vise un allié ou un ennemi.
##
## Les trois portes, et ce qu'elles doivent répondre :
##   • `peut_vister(cap)` — cette capacité ATTEINT-ELLE quelqu'un D'ICI ? Le couloir répond avec la bande de sa
##     portée, le plateau avec ses cases, ses zones et son placement. Une porte qui répond « oui » à tort fait
##     perdre un tour à la créature.
##   • `trouver_un_allie_blesse()` — un blessé du MÊME CAMP sous 40 % de PV, au hasard, ou null (voir
##     `allie_le_plus_blesse`). C'est une porte et non un paramètre parce qu'elle TIRE AU SORT : elle doit être
##     appelée exactement là où le couloir l'appelait.
##   • `cibles_du_pouvoir(cap)` — les cibles que cette capacité prendrait RÉELLEMENT, déjà tirées ; une liste
##     vide annule le pouvoir.
static func pouvoir_du_tour(regles: RefCounted, monstre: FicheEntite,
		caps_dispo: Array[FicheCapacite], peut_vister: Callable,
		trouver_un_allie_blesse: Callable, cibles_du_pouvoir: Callable) -> Dictionary:
	if monstre == null or caps_dispo.is_empty():
		return {}

	# ---------------------------------------------------------------------------------------------
	# 1. SOIN — avant tout le reste, et SANS passer par l'ai_bit : un monstre qui ne lance rien peut quand
	# même sauver sa peau ou celle d'un allié mourant.
	# Chaque tirage de pouvoir suit le POIDS de la capacité (voir tirer_selon_poids) et peut rendre null : un
	# poids de 0 dans la table du porteur écarte un pouvoir du tirage, et un monstre peut les écarter tous.
	# ---------------------------------------------------------------------------------------------
	var sorts_soin: Array[FicheCapacite] = []
	for c: FicheCapacite in caps_dispo:
		# Pas non plus un pouvoir qui soigne EN FAISANT MAL : depuis que `contient_un_effet` lit aussi les
		# effets de TOUCHE, une morsure vampirique (DÉGÂTS et SOIN dans la même liste) serait reconnue comme
		# un soin et lancée SUR ELLE-MÊME. `est_bienveillant` demande ce qu'il faut vraiment : aucun effet qui
		# nuit, aucun état que le catalogue dit nuisible (`est_hostile` ne peut pas servir, elle rend faux dès
		# qu'un pouvoir contient un soin).
		if c != null and regles.est_soin(c) and regles.est_bienveillant(c):
			sorts_soin.append(c)
	if not sorts_soin.is_empty():
		var sort_soin := tirer_selon_poids(sorts_soin, monstre)
		# SUR MOI : sous 45 % de mes PV, et pas à tous les coups (90 %).
		if sort_soin != null and sort_soin.accepte_l_entite(monstre) \
				and float(monstre.pv_actuels) / float(maxi(1, monstre.get_pv_max_totale())) <= 0.45 \
				and DiceUtils.random_int(1, 100) <= 90:
			return { "capacite": sort_soin, "cibles": [monstre], "sur_allie": true }
		# SUR UN ALLIÉ BLESSÉ : le blessé se cherche ICI, entre les deux tests — c'est à cet endroit que l'écran
		# classique l'appelait, le déplacer changerait la suite des dés d'un tour.
		var allie_blesse: FicheEntite = trouver_un_allie_blesse.call()
		if sort_soin != null and allie_blesse != null \
				and sort_soin.accepte_l_entite(allie_blesse) \
				and DiceUtils.random_int(1, 100) <= 70:
			return { "capacite": sort_soin, "cibles": [allie_blesse], "sur_allie": true }

	# ---------------------------------------------------------------------------------------------
	# 2. RENFORT — un buff pour soi, une fois, et seulement s'il n'est pas déjà posé. Comme le soin, il ne
	# passe pas par l'ai_bit.
	# Son seuil baisse avec ce que la créature porte déjà (voir GameConstants.SEUIL_DE_RENFORT) : 70 % quand
	# rien ne l'aide, puis 50, 30, 10, 0 — un dispel lui rend ses 70 % au tour suivant. Cela ne dit pas « ce
	# renfort-ci est déjà posé » (c'est a_deja_ce_renfort) mais « elle est déjà aidée ».
	# ---------------------------------------------------------------------------------------------
	var sorts_renfort: Array[FicheCapacite] = []
	for c: FicheCapacite in caps_dispo:
		# Même garde que pour le soin (voir est_bienveillant) : un renfort qui nuit en chemin n'est pas un
		# renfort pour soi.
		if c != null and regles.est_renfort(c) and regles.est_bienveillant(c):
			sorts_renfort.append(c)
	if not sorts_renfort.is_empty() and DiceUtils.random_int(1, 100) <= seuil_de_renfort(monstre):
		var sort_renfort := tirer_selon_poids(sorts_renfort, monstre)
		if sort_renfort != null and sort_renfort.accepte_l_entite(monstre) \
				and not a_deja_ce_renfort(monstre, sort_renfort):
			return { "capacite": sort_renfort, "cibles": [monstre], "sur_allie": true }

	# ---------------------------------------------------------------------------------------------
	# 3. OFFENSIF — là, et là seulement, le tirage `ai_bit` de la créature décide : 0 = jamais de pouvoir,
	# 100 = dès qu'il y en a un (c'est la chance propre de chaque monstre).
	#
	# Les attaques de base sont écartées d'ici : ce ne sont pas des pouvoirs mais les coups du repli, que la
	# créature enchaîne TOUS dans une salve.
	#
	# `est_hostile` et non `est_offensive` : `est_offensive` demande « ce pouvoir est-il une ATTAQUE ? » et
	# exige une VALEUR, si bien qu'un pouvoir sans valeur (Possession, DeathSpell) ne sortirait jamais.
	# `est_hostile` demande ce dont l'IA a besoin : le pouvoir s'en prend-il au camp d'en face, et fait-il
	# quelque chose ?
	# ---------------------------------------------------------------------------------------------
	var offensifs: Array[FicheCapacite] = []
	for c: FicheCapacite in caps_dispo:
		if c == null or monstre.est_attaque_de_base(c):
			continue
		if not regles.est_hostile(c) or not bool(peut_vister.call(c)):
			continue
		offensifs.append(c)
	if offensifs.is_empty() or DiceUtils.random_int(1, 100) > monstre.ai_bit:
		return {}
	# Elle essaie un autre pouvoir quand celui-ci ne prend personne (règle du classeur) : la capacité est
	# RETIRÉE de la liste et une autre est tirée, sans se rabattre tout de suite sur l'attaque de base.
	# C'est ce qui donne son effet à `la_cible_repond_au_pouvoir` (voir ReglesCombat) : une créature immunisée
	# à l'élément de touche du pouvoir n'est jamais visée, et un monstre qui n'a QUE ce pouvoir finira par
	# frapper. Dans le cas normal l'ordre des tirages ne bouge pas : il n'y a de tirages supplémentaires que
	# quand le pouvoir tiré n'avait personne à prendre.
	var restants: Array[FicheCapacite] = offensifs.duplicate()
	while not restants.is_empty():
		var cap := tirer_selon_poids(restants, monstre)
		if cap == null:
			return {}
		var cibles: Array = cibles_du_pouvoir.call(cap)
		if not cibles.is_empty():
			return { "capacite": cap, "cibles": cibles, "sur_allie": false }
		restants.erase(cap)
	return {}

## Le tirage au poids : un pouvoir réglé à 5 sort plus souvent qu'un pouvoir à 1 de la même créature, et un
## poids de 0 l'écarte du tirage (la table du porteur peut donc le lui interdire, voir FicheEntite.get_poids_ia).
## Un poids de 1 est NEUTRE. Rend la capacité tirée, ou null quand rien n'est tirable (liste vide, ou tous les
## poids à 0).
static func tirer_selon_poids(caps: Array, porteur: FicheEntite = null) -> FicheCapacite:
	var candidates: Array[FicheCapacite] = []
	var poids: Array[int] = []
	var total := 0
	for c in caps:
		var cap: FicheCapacite = c
		if cap == null:
			continue
		var poids_du_pouvoir := maxi(1, cap.poids_ia) if porteur == null else porteur.get_poids_ia(cap)
		if poids_du_pouvoir <= 0:
			continue
		candidates.append(cap)
		poids.append(poids_du_pouvoir)
		total += poids_du_pouvoir
	if candidates.is_empty():
		return null

	var tirage := DiceUtils.random_int(1, total)
	var cumul := 0
	for i in range(candidates.size()):
		cumul += poids[i]
		if tirage <= cumul:
			return candidates[i]
	return candidates[candidates.size() - 1]

## Le renfort est-il DÉJÀ posé sur la créature ? On compare par le NOM de la capacité ou par la statistique
## qu'elle touche : deux buffs différents de la même statistique se remplaceraient, le second serait jeté.
static func a_deja_ce_renfort(monstre: FicheEntite, cap: FicheCapacite) -> bool:
	if monstre == null or cap == null:
		return false
	for eff: EffetCapacite in cap.effets:
		if eff.type != GameConstants.Effect.BOOST:
			continue
		for entree: Dictionary in monstre.etats_actifs:
			var effet: EffetCapacite = entree.get("effet")
			if effet == null:
				continue
			if entree.get("nom", "") == cap.nom:
				return true
			if effet.type == GameConstants.Effect.BOOST and effet.cible_stat == eff.cible_stat:
				return true
	return false


## Combien d'effets favorables la créature porte-t-elle déjà ? C'est ce que mesure le seuil de renfort.
##
## La polarité ne se juge pas ici : elle se lit sur la FICHE (`FicheEntite.get_effets_actifs`), qui la lit sur
## l'effet (un BOOST ou un SOIN est favorable) et, pour un état sans effet, sur le CATALOGUE (`Statut.positif`).
##
## On compte les ENTRÉES, pas les poses : une entrée = un état, ses effets fusionnés (les pastilles du joueur).
## Deux sorts différents posés font deux entrées, le même sort posé deux fois n'en fait qu'une.
static func effets_positifs_en_cours(monstre: FicheEntite) -> int:
	if monstre == null:
		return 0
	var compte := 0
	for entree: Dictionary in monstre.get_effets_actifs():
		if bool(entree.get("positif", false)):
			compte += 1
	return compte


## Le seuil d'un renfort, calculé : 70 moins 20 par effet favorable déjà porté, jamais sous zéro. La règle et
## ses raisons : voir `GameConstants.SEUIL_DE_RENFORT`.
##
## Aucun dé n'est consommé ici — la fonction ne fait que lire la fiche, ce qui permet de l'appeler sans décaler
## la suite des tirages d'un tour (voir l'avertissement en tête de ce fichier).
static func seuil_de_renfort(monstre: FicheEntite) -> int:
	return maxi(0, GameConstants.SEUIL_DE_RENFORT
		- GameConstants.ECART_PAR_EFFET_POSITIF * effets_positifs_en_cours(monstre))

## Le plus blessé d'un camp sous un seuil de PV donné, ou null. C'est le `_trouver_monstre_blesse` du couloir,
## ici pour que le plateau soigne ses alliés de la même façon.
##
## Il TIRE AU SORT parmi les blessés (`pick_random`), comme le couloir : ce tirage fait partie de l'ordre des dés
## d'un tour, on ne le remplace pas par « le premier de la liste ».
static func allie_le_plus_blesse(monstres: Array, seuil_pct: float) -> FicheEntite:
	var blesses: Array[FicheEntite] = []
	for m in monstres:
		var monstre: FicheEntite = m
		if monstre == null or not monstre.est_vivant():
			continue
		if monstre.get_pv_max_totale() > 0 \
				and float(monstre.pv_actuels) / float(monstre.get_pv_max_totale()) <= seuil_pct:
			blesses.append(monstre)
	return blesses.pick_random() if not blesses.is_empty() else null
