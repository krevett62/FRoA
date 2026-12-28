class_name ChancesDeToucher
extends RefCounted

## La chance de toucher, en pour cent, pour tous les systèmes : porte unique de ce chiffre.
##
## Chaque système dit sa façon de toucher, que cette fonction LIT sans l'inventer :
##   • stratégique (`ReglesStrategiques`) : ses propres pourcentages (`pourcentages_du_coup`),
##     `70 + (2·Skill + Luck) − (2·Speed + Luck) + bonus de l'arme`, borné 0..100 ;
##   • d100 (`ReglesD100`) : `val = (stat attaquante − stat défensive + jet) × facteur >= seuil`, `jet` de 1 à 100
##     et un 1 qui rate toujours ; les deux statistiques sont celles que la capacité déclare
##     (`ParametresD100.stat_attaque` / `.stat_defense`, repli `ATTAQUE_DE_BASE_*`), `jet` étant uniforme le
##     pourcentage est le nombre de jets gagnants sur `DICE_BASE` ; les `att`/`def` du classeur ne servent
##     qu'aux DÉGÂTS ;
##   • d20 (`ReglesD20`) : `1d20 + bonus >= classe d'armure`, soit `21 − (CA − bonus)` valeurs du dé sur 20.
##
## Ne rien unifier : le stratégique et le d100 comparent la même paire (Dextérité, Agilité) par deux chemins qui
## ne se touchent jamais — le stratégique la nomme chez lui (`CARACTERISTIQUES_DE_L_ATTAQUE`), le d100 la demande
## à la donnée (`ParametresD100`). Pouvoirs et critique divergent de même : `CARACTERISTIQUES_D_UN_POUVOIR` et un
## critique calculé d'un côté, ce que chaque pouvoir déclare et `seuil_critique` de l'autre.
##
## Les dégâts, eux, sont communs : une attaque sans capacité passe par le même repli
## (`ReglesD100.parametres_de_l_attaque_de_base()`), quatre colonnes — touche (dextérité contre agilité) et
## dégâts. Piège : un `stat_defense_degats` VIDE vaut « la même que la touche » (voir `ReglesD100.valeurs_degats`
## et `ApercuDuCoup`), d'où les quatre constantes du repli écrites en toutes lettres.
##
## Aucun dé n'est lancé ici, comme pour `ApercuDuCoup` : un affichage qui tire des dés décalerait les jets
## suivants ; les formules à dés se lisent à leur moyenne (`DiceUtils.get_mean_value`).
##
## Rend -1 quand elle ne sait pas (système inconnu, coup sans dé) : l'écran n'écrit alors rien (voir
## `ResultatAttaque.pourcentage_toucher`).


## La chance de toucher d'un coup, en pour cent (0 à 100), ou -1 quand le système n'en dit rien.
##
## `capacite` est le pouvoir qui frappe, quand c'en est un : il change la façon dont un coup se juge (un sort se
## juge sur Magie contre Résistance, pas sur Skill contre Speed — voir `ReglesStrategiques.profil_physique`) et il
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


## Le d100 — « val >= seuil », sur un dé de `DICE_BASE` faces.
##
## `val` grandit avec le jet, donc les jets qui touchent PARTENT d'un minimum : le nombre de faces gagnantes divisé
## par le nombre de faces est le pourcentage exact, pas une estimation.
##
## Le seuil vient de la capacité (`params.seuil_touche`), le malus de discrétion aussi (voir Discretion) : un
## attaquant qui sort de l'ombre touche plus facilement. `touche_toujours` (capacité qui ne peut pas rater) vaut
## 100 %, un facteur nul vaut 0 : ce sont les deux seuls cas que la formule ne couvre pas.
static func _pour_le_d100(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite) -> int:
	var params: ParametresD100 = regles.parametres_de(capacite)
	if params.touche_toujours:
		return 100
	# La catégorie de la source entre dans le pourcentage : même lecture que la résolution
	# (`ReglesD100.resoudre_capacite`), donc l'info-bulle ne peut pas annoncer autre chose que ce que le dé jugera
	# (voir GameConstants.rarete_perce).
	var facteur := regles.facteur_touche(
		defenseur, regles.element_touche(attaquant, capacite), capacite, attaquant.categorie_de_l_attaque(capacite))
	if facteur <= 0.0:
		return 0
	# Chaque lecture une seule fois, dans l'ordre de la résolution (voir ReglesD100.resoudre_capacite) : ce qui
	# attaque, ce qui défend, puis le seuil — et le 1 rate toujours (CRITICAL_FAILURE). L'aperçu passe par les
	# mêmes deux lectures, effets conditionnels compris.
	var du_peuple := BonusConditionnels.du_coup(attaquant, defenseur, null)
	var attaque := attaquant.get_stat_totale(params.stat_attaque) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_l_attaque_d100(params.stat_attaque)) \
		+ DiceUtils.get_mean_value(params.modificateur_touche)
	var defense := defenseur.get_stat_totale(params.stat_defense) \
		+ BonusConditionnels.valeur(du_peuple, BonusConditionnels.cible_de_la_defense_d100(params.stat_defense))
	# « Bonus toucher » du triangle, en d100 : il RABAISSE LA VALEUR CIBLE. En d20 ce bonus monte le jet ; ici, où
	# l'on touche quand `val >= seuil`, descendre la cible est le même effet — comme la discrétion (voir
	# Discretion.malus_de_seuil_d100).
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


## Le d20 — « 1d20 + bonus >= classe d'armure ». Un d20 donne 20 résultats également probables : il en faut
## `21 − (CA − bonus)` pour atteindre la classe d'armure, d'où le pourcentage.
##
## Les deux valeurs viennent des portes du système — `bonus_de_touche_contre` et `valeur_defense_contre`, celles
## qu'appelle `resoudre_attaque_contre` —, jamais d'un calcul refait ici : une arme, un don, un état ou un bonus
## conditionnel porté par une fiche (`EffetConditionnel`, voir `BonusConditionnels`, et non une table de
## `GameConstants`) comptent donc dans l'info-bulle comme au combat. Le pouvoir est passé à `_bonus_de_touche` :
## un sort à jet d'attaque suit sa caractéristique et ses propres bonus.
static func _pour_le_d20(regles: ReglesD20, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite) -> int:
	var bonus: int = regles.bonus_de_touche_contre(attaquant, defenseur, false, capacite)
	var defense: int = regles.valeur_defense_contre(defenseur, attaquant, capacite)
	var a_atteindre: int = 21 - (defense - bonus)
	return clampi(int(round(100.0 * float(a_atteindre) / 20.0)), 0, 100)
