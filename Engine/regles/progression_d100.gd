class_name ProgressionD100
extends RefCounted

## Montées de niveau du système d100 (VBA : GetStatGrowth et GetHPGrowth,
## SpecificFunctions.bas:120-138). Le gain suit une courbe quadratique A·n² + B·n + C,
## multipliée par un tirage aléatoire — c'est le second interrupteur du moteur d'origine,
## avec DAMAGE_CALCULATION (voir ReglesD100).
##
## En VBA ces coefficients sont des constantes globales (LEVELUP_STAT_A/B/C,
## LEVELUP_HP_A/B/C, LEVELUP_TP_A/B/C) toutes à 0/0/1 : la courbe est donc plate et le
## gain vaut exactement le tirage. Ils sont ici des variables, pour pouvoir régler la
## progression sans recompiler — même un seul jeu de valeurs non nulles change tout.
##
##   STAT : val2 % de chances de +2, puis val1 % de chances de +1, sinon rien
##   PV / VIGUEUR : on lance « des » dés à « faces » + bonus, et on multiplie la courbe

var stat_a: float = 0.0
var stat_b: float = 0.0
var stat_c: float = 1.0

var pv_a: float = 0.0
var pv_b: float = 0.0
var pv_c: float = 1.0

var sp_a: float = 0.0
var sp_b: float = 0.0
var sp_c: float = 1.0


## La courbe de gain : A·n² + B·n + C (les coefficients du VBA)
static func courbe(a: float, b: float, c: float, niveau: int) -> float:
	return a * float(niveau) * float(niveau) + b * float(niveau) + c


## Gain d'une caractéristique à la montée de niveau.
## `val1` et `val2` sont les pourcentages lus dans la table de classe : `val2` donne le
## gain doublé, `val1` le gain simple. Le reste du temps, la caractéristique ne bouge pas.
func gain_caracteristique(val1: int, val2: int, niveau: int) -> int:
	var jet := DiceUtils.random_int(1, 100)
	var gain := courbe(stat_a, stat_b, stat_c, niveau)
	if jet <= val2:
		return int(gain * 2.0)
	if jet <= val1 + val2:
		return int(gain)
	return 0


## Gain de points de vie (ou de vigueur) à la montée de niveau : « des » dés à « faces »
## plus un bonus fixe, multiplié par la courbe.
func gain_pv(des: int, faces: int, bonus: int, niveau: int, est_pv: bool = true) -> int:
	var tirage := DiceUtils.random_roll(des, faces, bonus)
	if est_pv:
		return int(courbe(pv_a, pv_b, pv_c, niveau) * float(tirage))
	return int(courbe(sp_a, sp_b, sp_c, niveau) * float(tirage))
