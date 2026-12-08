class_name CroissanceD100
extends Croissance

## LA MONTÉE DE NIVEAU DU d100 (classeur d'origine, feuille « XP table »).
##
## Là où le d20 lit des tables fixes par niveau (DefinitionClasse), le d100 grandit par
## POURCENTAGES : à chaque niveau et pour chaque caractéristique, il y a une chance de gagner
## +1, une chance de gagner +2, et le reste du temps rien. Les deux colonnes de la feuille ne
## font d'ailleurs pas toujours 100 (85/10 laisse 5 % de ne rien gagner).
##
## Les points de vie et la réserve magique (le « TP » du classeur) se gagnent en lançant un dé
## plus un bonus fixe : « 8d+2 » dans la feuille = 1d8 + 2 par niveau. Ces dés sont ceux de la
## CLASSE (`de_vie`, `de_mp`) — cette croissance ne s'occupe que des caractéristiques.
##
## Le MOTEUR de tirage est ProgressionD100 (mêmes formules que le VBA : courbe A·n² + B·n + C
## multipliée par le tirage, toutes les courbes à 0/0/1 pour l'instant, donc linéaire). Cette
## ressource ne porte que les DONNÉES d'une classe.

## Par caractéristique : [chances de +1, chances de +2]. Les clés sont les noms du moteur
## ("force", "constitution", "dexterite", "agilite", "intelligence", "mental").
##
## ⭐ FORME : `{ String: Array[int] }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution », « intelligence »…).
##    • VALEUR — un `Array[int]` de DEUX nombres : [chance de +1, chance de +2], en POUR CENT.
##      Le reste (100 moins les deux) est la chance de ne rien gagner : 85 et 10 laissent 5 %.
##    • Exemple : `{ "force": [85, 10], "intelligence": [90, 5] }`
@export var stats: Dictionary = {}


## Chances de gain d'une caractéristique : [chances de +1, chances de +2]
func get_chances(nom_stat: String) -> Array:
	var chances: Array = stats.get(nom_stat, [])
	if chances.size() < 2:
		return [0, 0]
	return [int(chances[0]), int(chances[1])]


## Tirage d'un NIVEAU ENTIER : les chances de chaque caractéristique, rien d'autre. Le
## dictionnaire rend les gains à appliquer à la BASE du personnage (c'est la règle du moteur :
## une montée ne doit jamais écraser ce qu'un objet ou un don a donné). Les caractéristiques
## absentes du tirage ne sont pas renvoyées — et les réserves ne s'y trouvent jamais : elles
## appartiennent aux dés de la CLASSE (voir Croissance).
func tirer_gains(niveau: int, progression: ProgressionD100 = null) -> Dictionary:
	var pro: ProgressionD100 = progression if progression != null else ProgressionD100.new()
	var gains := {}
	for cle in GameConstants.CARACTERISTIQUES:
		if not stats.has(cle):
			continue
		var chances := get_chances(cle)
		var gain: int = pro.gain_caracteristique(chances[0], chances[1], niveau)
		if gain != 0:
			gains[cle] = gain
	return gains


## Résumé lisible, pour la fiche ou un écran de création : "For 85/15 · Con 85/10".
## Les dés de réserves, eux, sont sur la CLASSE : DefinitionClasse.get_resume() les montre.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.CARACTERISTIQUES:
		if not stats.has(cle):
			continue
		var chances := get_chances(cle)
		morceaux.append("%s %d/%d" % [GameConstants.get_abrege_stat(cle), chances[0], chances[1]])
	return " · ".join(morceaux)
