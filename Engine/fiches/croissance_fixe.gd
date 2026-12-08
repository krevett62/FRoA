class_name CroissanceFixe
extends Croissance

## LA MONTÉE DE NIVEAU FIXE : des caractéristiques qui montent SANS tirage.
##
## C'est la seconde façon de grandir du d20 — l'autre étant les pourcentages du d100
## (CroissanceD100). Une classe de guerrier peut dire « +1 en Force et +1 en Constitution à chaque
## niveau » et ne rien jeter du tout ; une classe de mage peut dire « +1 en Intelligence tous les
## deux niveaux » avec deux entrées… non : ici c'est PAR NIVEAU, et c'est voulu — un gain qui
## saute des niveaux se décrit mieux avec la table de la classe, ou avec les pourcentages.
##
## Le d20 n'est PAS obligé d'en avoir une : `null` reste le cas normal des classes à tables, qui
## ne gagnent leurs caractéristiques qu'à la création. Rien de ce qui existait ne change donc.
##
## Les RÉSERVES (PV, MP, SP) ne sont PAS ici : elles appartiennent à la CLASSE, qui en donne le
## dé (`DefinitionClasse.de_vie`, `de_mp`, `de_sp`). Une façon de grandir nouvelle n'a donc
## jamais à réécrire les dés de PV ni le bonus de Constitution.

## Gain FIXE par niveau, par caractéristique : { "force": 1, "constitution": 1 }.
## Les clés sont celles du moteur (GameConstants.CARACTERISTIQUES). Une caractéristique absente
## ne bouge pas.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution », « intelligence »…).
##    • VALEUR — le gain PAR NIVEAU, un int (peut être négatif).
##    • Exemple : `{ "force": 1, "constitution": 1 }`
@export var stats: Dictionary = {}


## Le gain fixe de cette croissance sur une caractéristique. 0 quand elle n'y touche pas.
func get_gain(nom_stat: String) -> int:
	return int(stats.get(nom_stat, 0))


## Les gains d'un niveau : les caractéristiques fixes, et rien d'autre (les réserves sont sur la
## classe). Le niveau ne change rien ici : le gain est le même à tous les niveaux.
func tirer_gains(_niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	var gains := {}
	for cle in stats:
		var gain := int(stats[cle])
		if gain != 0:
			gains[str(cle)] = gain
	return gains


## « FOR +1 par niveau · Con +1 par niveau »
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.CARACTERISTIQUES:
		var gain := get_gain(cle)
		if gain != 0:
			morceaux.append("%s %s par niveau" % [
				GameConstants.get_abrege_stat(cle), GameConstants.formater_modificateur(gain),
			])
	return " · ".join(morceaux)
