class_name ChancesDeToucher
extends RefCounted

## ⭐⭐⭐ LA CHANCE DE TOUCHER, EN POUR CENT, POUR TOUS LES SYSTÈMES (21 déc. 2026).
##
## Demande de l'auteur : « en mode tactique ou stratégique, afficher une courte info sur les chances de toucher, on a
## déjà le survol de la souris analysé sur les ennemis, un tooltip serait suffisant — juste un calcul de to hit (dans
## tous les systèmes il faudra te creuser un peu la tête haha) ». La voici, la porte unique de ce chiffre.
##
## ⭐⭐⭐ LES TROIS SYSTÈMES NE DISENT PAS LA MÊME CHOSE, ET C'EST NORMAL : chacun a sa façon de toucher, et cette
## fonction ne l'invente jamais — elle LIT celle du système en cours :
##
##   • LE MODE STRATÉGIQUE (`ReglesStrategiques`) a ses propres pourcentages, écrits par l'auteur :
##        70 + (2·Skill + Luck) − (2·Speed + Luck) + bonus de l'arme, borné 0..100.
##     On les lui demande, tout simplement (`pourcentages_du_coup`, la porte du journal et de la fenêtre d'un coup).
##
##   • LE d100 (`ReglesD100`) touche quand `val = (stat attaquante − stat défensive + jet) × facteur >= seuil`, avec
##     `jet` de 1 à 100 et un 1 qui rate toujours. ⚠️⚠️ LES DEUX STATISTIQUES SONT CELLES QUE LA CAPACITÉ DÉCLARE
##     (`ParametresD100.stat_attaque` et `.stat_defense`) — Dextérité contre Agilité pour l'« Attack » du classeur
##     comme pour une attaque QUI N'EN DÉCLARE AUCUNE (24 déc. 2026 : voir les constantes `ATTAQUE_DE_BASE_*` en tête
##     de `regles_d100.gd`). ⭐ Les valeurs `att`/`def` du classeur, elles, ne servent qu'aux DÉGÂTS. Comme `jet` est
##     UNIFORME, la bande de jets qui touchent se traduit en pourcentage sans approximation : c'est le nombre de jets
##     gagnants sur `DICE_BASE` — et non une simulation.
##
##   • LE d20 (`ReglesD20`) touche quand `1d20 + bonus >= classe d'armure` : il gagne donc sur `21 − (CA − bonus)`
##     valeurs du dé, sur 20.
##
## ⭐⭐⭐⭐⭐ CE QUI SE RESSEMBLE ET CE QUI DIVERGE — À LIRE AVANT DE « SIMPLIFIER » QUOI QUE CE SOIT ICI (24 déc. 2026,
## écrit après une vraie casse ; l'auteur : « toute précision est importante à noter pour ne pas refaire l'erreur »).
##
## ⚠️⚠️ POUR UNE ARME, LE STRATÉGIQUE ET LE d100 COMPARENT EXACTEMENT LES DEUX MÊMES CARACTÉRISTIQUES — la Dextérité et
## l'Agilité — MAIS PAR DEUX CHEMINS QUI NE SE TOUCHENT JAMAIS. Le stratégique les nomme chez lui : ses
## `CARACTERISTIQUES_DE_L_ATTAQUE` valent `dexterite` et `agilite`, et c'est de là que sortent `skill` et `speed` ; le
## d100, lui, les DEMANDE À LA DONNÉE (`ParametresD100`), dont le repli d'attaque de base porte la même paire.
## ⭐ La coïncidence est VOULUE — c'est la même main qui frappe — et c'est un piège à elle toute seule : un seul grep
## le montre, `regles_strategiques.gd` ne contient AUCUNE occurrence de `stat_attaque`, `stat_defense`, `seuil_touche`
## ni `seuil_critique`. Faire lire à ce mode la paire du d100 « pour unifier » laisserait donc l'arme à peu près juste
## et casserait TOUS SES POUVOIRS en silence.
##
## ⭐⭐⭐ ET LES POUVOIRS DIVERGENT FRANCHEMENT : le stratégique juge les siens sur SES caractéristiques
## (`CARACTERISTIQUES_D_UN_POUVOIR` = intelligence contre mental, soit `70 + (2·INT + Luck) − (Res + Luck)`), tandis
## que le d100 lit ce que CHAQUE pouvoir déclare — un DeathSpell se juge « Int contre Men, seuil 45 », un autre sur
## « magie contre mdf ». Il n'y a rien à unifier là : ce sont deux règles de deux modes.
##
## ⭐⭐⭐ LE CRITIQUE DIVERGE ENCORE PLUS, ET PAR NATURE : le stratégique le CALCULE (`0,5·SKL + LCK − (0,5·SPD + LCK)`,
## demi-valeurs arrondies vers le bas — voir `ReglesStrategiques._moitie` —, et `0,5·INT` contre `0,5·Res` pour un
## pouvoir) tandis que le d100 le LIT dans la colonne du pouvoir (`seuil_critique`). Une formule d'un côté, une valeur
## déclarée de l'autre : c'est le même mot, ce n'est pas la même chose.
##
## ⭐⭐ EN REVANCHE LES DÉGÂTS, EUX, SONT BIEN COMMUNS AUX DEUX — et c'est là qu'est tombée la casse du 24 déc. 2026.
## Une attaque qui ne déclare aucune capacité passe par LE MÊME repli des deux côtés
## (`ReglesD100.parametres_de_l_attaque_de_base()`), donc par un même jeu de quatre colonnes : la TOUCHE d'un côté
## (dextérité contre agilité), les DÉGÂTS de l'autre (attaque contre constitution).
##
## ⚠️⚠️⚠️ ET LE PIÈGE EST LÀ, MESURÉ PAR L'AUTEUR EN PLEINE PARTIE : « les dégâts sont complètement faussés, ils
## utilisent attaque vs agilité ». UN `stat_defense_degats` VIDE NE VAUT PAS « defense », IL VAUT « LA MÊME QUE LA
## TOUCHE » — la règle du vide est appliquée par `ReglesD100.valeurs_degats` ET par `ApercuDuCoup`. Régler la touche sur
## l'agilité en laissant ce champ par défaut a donc entraîné la défense des DÉGÂTS avec elle, pour tous les personnages
## d'un coup. Les quatre constantes du repli sont désormais écrites en toutes lettres, et un essai vérifie que la
## défense des dégâts NE SUIT PAS celle de la touche (voir `Tests/test_regles_d100.gd`) : c'est un MÉCANISME qu'il faut
## éprouver, jamais la valeur d'un défaut de champ — c'est exactement ce que l'essai d'alors certifiait, en croyant le
## contraire.
##
## ⚠️⚠️ AUCUN DÉ N'EST LANCÉ ICI, ET C'EST LA MÊME RÈGLE QUE L'APERÇU D'UN COUP (voir `ApercuDuCoup`) : un affichage
## qui tire des dés décale tous les jets qui suivent, et le joueur rejouerait sa partie autrement. Les seuils et les
## formules qui peuvent porter des dés se lisent donc à leur MOYENNE (`DiceUtils.get_mean_value`).
##
## ⚠️ ELLE REND -1 QUAND ELLE NE SAIT PAS — un système qu'elle ne connaît pas, ou un coup qui ne dépend d'aucun dé :
## l'écran n'écrit alors rien, jamais un chiffre inventé. C'est la convention du projet (voir
## `ResultatAttaque.pourcentage_toucher`).
##
## ⭐⭐ CE QUI LA VÉRIFIE : `Tests/test_chances_de_toucher.gd` fait JOUER le combat des milliers de fois et compare le
## taux réel à ce qu'elle annonce. C'est la seule preuve qui vaille pour un pourcentage — et c'est ainsi qu'un
## changement de règle se verra tout de suite.


## La chance de toucher d'un coup, en pour cent (0 à 100), ou -1 quand le système n'en dit rien.
##
## ⚠️ `capacite` EST LE POUVOIR QUI FRAPPE, quand c'en est un : il change la façon dont un coup se juge (un sort se
## juge sur Magie contre Résistance, pas sur Skill contre Speed — voir `ReglesStrategiques.profil_physique`), et il
## porte ses propres bonus. Aucune = l'attaque de base, l'arme tenue.
static func pour(regles: Variant, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> int:
	if regles == null or attaquant == null or defenseur == null:
		return -1
	var strategiques := regles as ReglesStrategiques
	if strategiques != null:
		return int(strategiques.pourcentages_du_coup(attaquant, defenseur, capacite).get("toucher", -1))
	var d100 := regles as ReglesD100
	if d100 != null:
		return _pour_le_d100(d100, attaquant, defenseur, capacite)
	var d20 := regles as ReglesD20
	if d20 != null:
		return _pour_le_d20(d20, attaquant, defenseur, capacite)
	return -1


## LE d100 — « val >= seuil », sur un dé de `DICE_BASE` faces.
##
## ⚠️⚠️ LA BANDE DE JETS QUI TOUCHENT, ET RIEN D'AUTRE : `val` grandit avec le jet, donc les jets qui touchent sont
## ceux qui PARTENT d'un minimum. Le nombre de faces gagnantes divisé par le nombre de faces EST le pourcentage — pas
## une estimation : un dé uniforme donne exactement ce taux.
##
## ⚠️ LE SEUIL VIENT DE LA CAPACITÉ (`params.seuil_touche`), et le MALUS DE DISCRÉTION AUSSI (voir Discretion) : un
## attaquant qui sort de l'ombre touche plus facilement, et l'info-bulle doit le dire.
##
## ⚠️ `touche_toujours` (une capacité qui ne peut pas rater) vaut 100 %, et un facteur nul vaut 0 : sans facteur, la
## valeur du coup s'écrase à zéro et rien ne passe le seuil. Ce sont les deux seuls cas que la formule ci-dessus ne
## couvre pas.
static func _pour_le_d100(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite) -> int:
	var params: ParametresD100 = regles.parametres_de(capacite)
	if params.touche_toujours:
		return 100
	# ⭐⭐⭐⭐⭐ LA CATÉGORIE DE LA SOURCE ENTRE DANS LE POURCENTAGE (7 janv. 2027) : c'est la MÊME lecture que la
	# résolution (`ReglesD100.resoudre_capacite`), donc l'info-bulle ne peut pas annoncer autre chose que ce que le
	# dé jugera — une source qui perce une protection touche dans les mêmes conditions (voir GameConstants.rarete_perce).
	var facteur := regles.facteur_touche(
		defenseur, regles.element_touche(attaquant, capacite), capacite, attaquant.categorie_de_l_attaque(capacite))
	if facteur <= 0.0:
		return 0
	# ⚠️ CHAQUE LECTURE UNE SEULE FOIS, DANS L'ORDRE DE LA RÉSOLUTION (voir ReglesD100.resoudre_capacite) : ce qui
	# attaque, ce qui défend, puis le seuil — et le 1 rate toujours (CRITICAL_FAILURE).
	# ⭐⭐⭐ L'APERÇU DU d100 PASSE PAR LES MÊMES DEUX LECTURES QUE LA RÉSOLUTION (22 déc. 2026), effets conditionnels
	# compris : c'est la promesse du projet — un écran ne peut pas annoncer autre chose que ce que le dé jugera.
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, null)
	var attaque := attaquant.get_stat_totale(params.stat_attaque) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_l_attaque_d100(params.stat_attaque)) \
		+ DiceUtils.get_mean_value(params.modificateur_touche)
	var defense := defenseur.get_stat_totale(params.stat_defense) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_la_defense_d100(params.stat_defense))
	# ⭐⭐⭐ « BONUS TOUCHER » DU TRIANGLE, EN d100 : il RABAISSE LA VALEUR CIBLE (22 déc. 2026, symétrie demandée par
	# l'auteur : « ce qu'on pourrait implémenter comme symétrie, c'est le bonus touche du srpg en d100 qui pourrait
	# réduire la valeur cible pour être équivalent »). En d20 ce bonus monte le jet ; ici, où l'on touche quand
	# `val >= seuil`, descendre la cible est le MÊME effet — écrit dans la langue de ce système, exactement comme la
	# discrétion le fait (voir Discretion.malus_de_seuil_d100).
	var seuil := DiceUtils.get_mean_value(params.seuil_touche) \
		- Discretion.malus_de_seuil_d100(attaquant, defenseur) \
		- BonusConditionnels.valeur(du_peuple, GameConstants.EffectTarget.BONUS_TOUCHER)
	# Le plus petit jet qui passe : `(attaque − defense + jet) × facteur >= seuil`.
	var jet_min := maxi(ReglesD100.CRITICAL_FAILURE + 1, ceili(float(seuil) / facteur - float(attaque - defense)))
	if jet_min > ReglesD100.DICE_BASE:
		return 0
	return clampi(
		int(round(100.0 * float(ReglesD100.DICE_BASE - jet_min + 1) / float(ReglesD100.DICE_BASE))), 0, 100
	)


## LE d20 — « 1d20 + bonus >= classe d'armure ». Un d20 donne 20 résultats également probables : il en faut
## `21 − (CA − bonus)` pour atteindre la classe d'armure, d'où le pourcentage.
##
## ⚠️ LES DEUX VALEURS VIENNENT DES PORTES DU SYSTÈME (`bonus_attaque`, `valeur_defense`), jamais d'un calcul refait
## ici : c'est ce qui fait qu'une arme, un don ou un état comptent dans l'info-bulle comme ils comptent au combat.
##
## ⭐⭐⭐ DEPUIS LE 22 DÉC. 2026, ELLE DEMANDE LES PORTES QUI CONNAISSENT LA CIBLE — `bonus_de_touche_contre` et
## `valeur_defense_contre`, celles-là MÊMES qu'appelle `resoudre_attaque_contre`. Deux conséquences, et les deux sont
## voulues : les bonus conditionnels de la personne visée (« viser un humain : +1 au toucher ») apparaissent dans
## l'aperçu comme ils apparaissent au dé — ⚠️ ils viennent des entrées `EffetConditionnel` portées par les FICHES, et
## d'AUCUNE table de `GameConstants` (celle-ci a existé, et l'auteur l'a fait retirer le 22 déc. 2026 : voir
## `BonusConditionnels`) — et le POUVOIR est passé à `_bonus_de_touche` : un sort à jet d'attaque suit donc SA
## caractéristique et ses propres bonus dans l'info-bulle aussi, alors qu'elle lisait `bonus_attaque`, qui ne connaît
## que l'arme tenue.
static func _pour_le_d20(regles: ReglesD20, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite) -> int:
	var bonus: int = regles.bonus_de_touche_contre(attaquant, defenseur, false, capacite)
	var defense: int = regles.valeur_defense_contre(defenseur, attaquant, capacite)
	var a_atteindre: int = 21 - (defense - bonus)
	return clampi(int(round(100.0 * float(a_atteindre) / 20.0)), 0, 100)
