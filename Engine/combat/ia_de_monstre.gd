class_name IaDeMonstre
extends RefCounted

## ==============================================================================
## LE CHOIX D'UN MONSTRE — LA RÈGLE, ÉCRITE UNE SEULE FOIS POUR LES DEUX ÉCRANS
## ==============================================================================
##
## ⭐⭐⭐ DEMANDE DE L'AUTEUR (16 déc. 2026), ses mots : « la sélection des pouvoirs et les déplacements de l'IA sont
## les seules choses qui changent en mode tactique, ainsi que la zone d'application de ces pouvoirs, mais les modes
## de calculs/limitations etc n'ont aucune raison d'être différents ! »
##
## Autrement dit : ce fichier porte ce qui est COMMUN aux deux écrans — les priorités du classeur, leurs seuils, les
## tirages — et chaque écran garde ce qui lui est propre.
##
## ⚠️⚠️ CE QUI DIFFÈRE VRAIMENT, ET QUE CE FICHIER NE CONNAÎT DONC PAS : la façon d'ATTEINDRE une cible (le couloir
## mesure en BANDES, le plateau en CASES, avec des zones) et la façon de CHOISIR une cible. Les trois arrivent par des
## PORTES — des `Callable` — que l'appelant fournit (même esprit que `IaSpecifiques`, qui ne donne aux patrons que
## quelques portes sur le combat).
##
## ⭐ TOUT LE RESTE EST ICI : les quatre priorités du classeur, dans SON ordre (soin, renfort, offensif — le repli,
## lui, appartient aux écrans, qui frappent chacun à leur façon), le tirage AU POIDS, le tirage `ai_bit` de la
## créature, et la mémoire d'un renfort déjà posé.
##
## ⚠️⚠️ L'ORDRE DES TIRAGES EST SACRÉ (deux suites l'éprouvent : `test_ai_bit`, `test_poids_ia`). Chaque porte est donc
## appelée À L'ENDROIT EXACT où l'écran classique l'appelait — jamais plus tôt, jamais deux fois : le blessé se cherche
## après le test « je me soigne », et les cibles d'un pouvoir se tirent UNE seule fois, celle qu'on garde.

## ⭐⭐⭐ LA CIBLE TIRÉE AU POIDS DANS L'ÉQUIPE DU JOUEUR (17 déc. 2026) — la règle du combat classique
## (`Combat.choisir_cible_equipe_ponderee`), déplacée ici parce que les PATRONS D'IA SPÉCIFIQUES l'appellent
## maintenant depuis les DEUX écrans (voir `IaSpecifiques.cible_du_groupe`) : une règle écrite deux fois finit
## toujours par diverger.
##
## Le premier de l'équipe a le plus gros poids (`MAX_EQUIPES - i`), comme dans le classeur — celui de devant attire
## les coups. ⚠️ Ce qui est INSENSIBLE au type de dégâts (résistance >= 100) ne compte pas comme cible ; s'il ne
## reste QUE des insensibles, on en tire un au hasard (le combat doit continuer, comme avant).
## ⭐⭐⭐⭐⭐ `categorie_source` EST LA CATÉGORIE DE CE QUI VA FRAPPER (7 janv. 2027 — voir GameConstants.Rarete) :
## elle se donne QUAND ON LA CONNAÎT, c'est-à-dire quand le pouvoir qui part est déjà tiré (voir
## `IaSpecifiques.lancer_pouvoir`) — sinon la valeur par défaut laisse le tirage exactement comme avant.
## Née de la demande de l'auteur : « câbler 2 », c'est-à-dire que l'IA ne vise plus plus bas que son dû.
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
		# ⭐⭐⭐⭐⭐ ELLE PASSE LA CATÉGORIE DE LA SOURCE (7 janv. 2027) : une cible insensible à cet élément-là n'est
		# donc PAS écartée quand ce qui frappe est d'une catégorie supérieure — sa protection est percée, et l'IA
		# doit la voir comme une cible ordinaire (voir GameConstants.rarete_perce). Sans catégorie donnée, c'est le
		# comportement d'avant, au dé près.
		# ⭐⭐⭐⭐⭐ ET LA MATIÈRE AVEC (10 janv. 2027) : une lame d'argent traverse ce que l'IA croyait infranchissable.
		if perso.get_resistance_totale(type_degat, categorie_source, matiere_source) >= 100:
			continue
		var p: int = maxi(1, GameConstants.MAX_EQUIPES - i)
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


## LE POUVOIR QUE LA CRÉATURE LANCE CE TOUR, et sur qui. Un dictionnaire VIDE veut dire « aucun pouvoir » — la
## créature frappera, ou avancera (voir le point 4 du repli, qui appartient aux écrans).
##
## Rend `{ "capacite": FicheCapacite, "cibles": Array, "sur_allie": bool }` :
##   • `cibles` sont les cibles DÉJÀ tirées (une seule fois), prêtes à lancer ;
##   • `sur_allie` est VRAI quand la capacité se pose sur la créature elle-même ou sur un blessé de son camp — ce que
##     le plateau lit pour savoir s'il vise un allié ou un ennemi (le couloir, lui, a les cibles sous la main).
##
## ⚠️ LES TROIS PORTES, ET CE QU'ELLES DOIVENT RÉPONDRE :
##   • `peut_vister(cap)` — cette capacité ATTEINT-ELLE quelqu'un D'ICI ? Le couloir répond avec la bande de sa portée,
##     le plateau avec ses cases, ses zones et le placement qu'il sait faire. Une porte qui répond « oui » à tort fait
##     perdre un tour à la créature ; c'est pour ça qu'elle est là.
##   • `trouver_un_allie_blesse()` — un blessé du MÊME CAMP sous 40 % de PV, au hasard, ou null (voir
##     `allie_le_plus_blesse`). C'est une porte et non un paramètre parce qu'elle TIRE AU SORT : elle doit être
##     appelée exactement là où le couloir l'appelait.
##   • `cibles_du_pouvoir(cap)` — les cibles que cette capacité prendrait RÉELLEMENT, déjà tirées. Le choix d'une cible
##     dépend de l'écran (le plateau connaît les corps de plusieurs cases, le couloir non) : on lui demande la liste,
##     et une liste vide annule le pouvoir.
static func pouvoir_du_tour(regles: RefCounted, monstre: FicheEntite,
		caps_dispo: Array[FicheCapacite], peut_vister: Callable,
		trouver_un_allie_blesse: Callable, cibles_du_pouvoir: Callable) -> Dictionary:
	if monstre == null or caps_dispo.is_empty():
		return {}

	# ---------------------------------------------------------------------------------------------
	# 1. SOIN — avant tout le reste, et SANS passer par l'ai_bit : c'est la règle du classeur, un monstre qui ne lance
	# rien peut quand même sauver sa peau ou celle d'un allié mourant.
	# ⚠️ Chaque tirage de pouvoir suit le POIDS de la capacité (voir tirer_selon_poids), et peut rendre null : un
	# poids de 0 dans la table du porteur écarte un pouvoir du tirage, et un monstre peut les écarter tous.
	# ---------------------------------------------------------------------------------------------
	var sorts_soin: Array[FicheCapacite] = []
	for c: FicheCapacite in caps_dispo:
		# ⚠️⚠️ ET PAS UN POUVOIR QUI SOIGNE EN FAISANT MAL (16 déc. 2026). Depuis que `contient_un_effet`
		# lit AUSSI les effets de TOUCHE, une morsure vampirique — des DÉGÂTS et un SOIN dans la même
		# liste — est reconnue comme un soin, et cette priorité la lancerait SUR ELLE-MÊME : la créature
		# se blesserait pour se soigner. `est_bienveillant` demande ce qu'il faut vraiment ici : aucun
		# effet qui nuit, aucun état que le catalogue dit nuisible.
		# ⚠️ `est_hostile` ne peut pas servir : elle rend faux dès qu'un pouvoir contient un soin.
		if c != null and regles.est_soin(c) and regles.est_bienveillant(c):
			sorts_soin.append(c)
	if not sorts_soin.is_empty():
		var sort_soin := tirer_selon_poids(sorts_soin, monstre)
		# ⚠️ SUR MOI : sous 45 % de mes PV, et pas à tous les coups (90 %).
		if sort_soin != null and sort_soin.accepte_l_entite(monstre) \
				and float(monstre.pv_actuels) / float(maxi(1, monstre.get_pv_max_totale())) <= 0.45 \
				and DiceUtils.random_int(1, 100) <= 90:
			return { "capacite": sort_soin, "cibles": [monstre], "sur_allie": true }
		# ⚠️ SUR UN ALLIÉ BLESSÉ : le blessé se cherche ICI, entre les deux tests — c'est ce tirage-là, à cet
		# endroit-là, que l'écran classique faisait ; le déplacer changerait la suite des dés d'un tour.
		var allie_blesse: FicheEntite = trouver_un_allie_blesse.call()
		if sort_soin != null and allie_blesse != null \
				and sort_soin.accepte_l_entite(allie_blesse) \
				and DiceUtils.random_int(1, 100) <= 70:
			return { "capacite": sort_soin, "cibles": [allie_blesse], "sur_allie": true }

	# ---------------------------------------------------------------------------------------------
	# 2. RENFORT — un buff pour soi, une fois, et seulement s'il n'est pas déjà posé. Comme le soin, il ne passe pas
	# par l'ai_bit.
	# ⭐⭐⭐ SON SEUIL BAISSE AVEC CE QUE LA CRÉATURE PORTE DÉJÀ (18 déc. 2026 — la règle et ses raisons sont écrites
	# dans GameConstants.SEUIL_DE_RENFORT) : 70 % quand rien ne l'aide encore, puis 50, 30, 10, 0. Une deuxième aide
	# est donc plus rare qu'une première, et un dispel lui rend ses 70 % au tour suivant.
	# ⚠️ Cela ne dit PAS « ce renfort-ci est déjà posé » (c'est a_deja_ce_renfort, juste en dessous) : cela dit
	# « elle est déjà aidée », quelle que soit la source de l'aide.
	# ---------------------------------------------------------------------------------------------
	var sorts_renfort: Array[FicheCapacite] = []
	for c: FicheCapacite in caps_dispo:
		# ⚠️ MÊME GARDE QUE POUR LE SOIN (voir est_bienveillant) : un renfort qui nuit en chemin n'est pas
		# un renfort pour soi.
		if c != null and regles.est_renfort(c) and regles.est_bienveillant(c):
			sorts_renfort.append(c)
	if not sorts_renfort.is_empty() and DiceUtils.random_int(1, 100) <= seuil_de_renfort(monstre):
		var sort_renfort := tirer_selon_poids(sorts_renfort, monstre)
		if sort_renfort != null and sort_renfort.accepte_l_entite(monstre) \
				and not a_deja_ce_renfort(monstre, sort_renfort):
			return { "capacite": sort_renfort, "cibles": [monstre], "sur_allie": true }

	# ---------------------------------------------------------------------------------------------
	# 3. OFFENSIF — LÀ, et là seulement, le tirage `ai_bit` de la créature décide : 0 = jamais de pouvoir, 100 = dès
	# qu'il y en a un (le classeur : c'est la chance propre de chaque monstre).
	#
	# ⚠️ LES ATTAQUES DE BASE SONT ÉCARTÉES D'ICI : ce ne sont pas des pouvoirs, mais les coups du repli, que la
	# créature enchaîne TOUS dans une salve. Lancée comme un pouvoir, la morsure du pit fiend ne porterait qu'un seul
	# coup au lieu de trois.
	#
	# ⭐⭐⭐ « EST_HOSTILE » ET NON « EST_OFFENSIVE » (16 déc. 2026 — le Lashiec de l'auteur : « il n'a utilisé qu'une
	# seule attaque: thunder halbert (alors qu'il est censé en avoir d'autres) »). `est_offensive` demande « ce pouvoir
	# est-il une ATTAQUE ? » et exige une VALEUR : les deux pouvoirs de Lashiec qui n'en portent aucune — Possession
	# (Effect → Sleep) et DeathSpell (Death) — n'auraient JAMAIS pu sortir, quel que soit le jet. `est_hostile` demande
	# ce dont l'IA a vraiment besoin : ce pouvoir s'en prend-il au camp d'en face, et fait-il quelque chose ?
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
	# ⭐⭐⭐ ELLE ESSAIE UN AUTRE POUVOIR QUAND CELUI-CI NE PREND PERSONNE (16 déc. 2026, règle du classeur). Dans
	# `GameScripts.bas`, chaque fonction de ciblage rend 0 quand plus personne ne répond, et l'IA repart alors à
	# « PowerSelection » : elle RETIRE la capacité de la liste et en tire une autre — elle ne se rabat pas sur son
	# attaque de base du premier coup.
	# ⚠️⚠️ C'EST CE QUI DONNE SON EFFET À `la_cible_repond_au_pouvoir` (voir ReglesCombat) : une créature immunisée
	# à l'élément de touche du pouvoir n'est jamais visée, et un monstre qui n'a QUE ce pouvoir finira par frapper.
	# ⚠️ L'ORDRE DES TIRAGES NE BOUGE PAS DANS LE CAS NORMAL : le premier tirage a lieu sur exactement la même liste
	# qu'avant, et il n'y a de tirages supplémentaires que quand le pouvoir tiré n'avait personne à prendre.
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

## ⭐⭐ LE TIRAGE AU POIDS — le cœur de « les monstres ne lancent pas toujours la même chose » : un pouvoir réglé à 5
## sort plus souvent qu'un pouvoir à 1 de la même créature, et un poids de 0 l'écarte du tirage (la table du porteur
## peut donc le lui interdire, voir FicheEntite.get_poids_ia). Un poids de 1 est NEUTRE.
##
## ⚠️ Il vivait dans l'écran classique (`Combat.tirer_selon_poids`) ; il est ici depuis que les deux écrans doivent
## jouer la même IA. Rend la capacité tirée, ou null quand rien n'est tirable (liste vide, ou tous les poids à 0).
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

## Le renfort est-il DÉJÀ posé sur la créature ? On compare par le NOM de la capacité ou par la statistique qu'elle
## touche : deux buffs différents de la même statistique se remplaceraient, donc le second serait jeté.
##
## ⚠️ Il vivait dans l'écran classique (`Combat._a_deja_buff`).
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


## ⭐⭐⭐ COMBIEN D'EFFETS FAVORABLES LA CRÉATURE PORTE-T-ELLE DÉJÀ ? (18 déc. 2026 — la question que pose la
## nouvelle règle de l'auteur : « on peut passer le seuil à 70 - 20 par effet positif déjà sur la créature ».)
##
## ⚠️⚠️ LA POLARITÉ NE SE JUGE PAS ICI : elle se lit sur la FICHE (`FicheEntite.get_effets_actifs`), qui la lit
## elle-même sur l'effet — un BOOST ou un SOIN est favorable — et, pour un état qui n'a pas d'effet, sur le
## CATALOGUE (`Statut.positif`). Une liste de « bons » états écrite dans ce fichier divergerait du catalogue au
## premier état ajouté.
##
## ⚠️ ON COMPTE LES ENTRÉES, PAS LES POSES : une entrée = un état, ses effets fusionnés (c'est ce que le joueur
## voit en pastilles). Deux sorts différents posés font donc deux entrées ; le même sort posé deux fois n'en fait
## qu'une — et c'est bien « elle est déjà aidée » que la règle mesure, pas « combien de fois on l'a aidée ».
static func effets_positifs_en_cours(monstre: FicheEntite) -> int:
	if monstre == null:
		return 0
	var compte := 0
	for entree: Dictionary in monstre.get_effets_actifs():
		if bool(entree.get("positif", false)):
			compte += 1
	return compte


## LE SEUIL D'UN RENFORT, calculé : 70 moins 20 par effet favorable déjà porté, jamais sous zéro (un seuil
## négatif voudrait dire la même chose, autant l'écrire). La règle et ses raisons : voir
## `GameConstants.SEUIL_DE_RENFORT`.
##
## ⚠️ AUCUN DÉ N'EST CONSOMMÉ ICI — la fonction ne fait que lire la fiche. C'est ce qui permet de l'appeler dans
## la comparaison sans décaler la suite des tirages d'un tour (voir l'avertissement en tête de ce fichier).
static func seuil_de_renfort(monstre: FicheEntite) -> int:
	return maxi(0, GameConstants.SEUIL_DE_RENFORT
		- GameConstants.ECART_PAR_EFFET_POSITIF * effets_positifs_en_cours(monstre))

## LE PLUS BLESSÉ D'UN CAMP, sous un seuil de PV donné — ou null. C'est le `_trouver_monstre_blesse` du couloir, ici
## pour que le plateau soigne ses alliés de la même façon.
##
## ⚠️ IL TIRE AU SORT PARMI LES BLESSÉS (`pick_random`), comme le couloir : ce tirage fait partie de l'ordre des dés
## d'un tour, on ne le remplace donc pas par « le premier de la liste ».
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
