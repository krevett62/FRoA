class_name CroissanceParFormule
extends Croissance

## LA MONTÉE DE NIVEAU PAR FORMULE : la QUATRIÈME façon de grandir (ajout du 8 déc. 2026, à la demande
## de l'auteur — « Oui, fais CroissanceParFormule »).
##
## Là où CroissanceD100 jette les pourcentages du classeur, où CroissanceFixe donne toujours la même
## chose et où CroissanceParPoints laisse le joueur répartir des points, celle-ci demande à chaque
## caractéristique SA formule, lue au niveau ATTEINT. C'est le seul mode qui sait écrire une courbe
## sans table : un gain qui grandit, qui s'espacera, ou qui n'arrive qu'à partir d'un certain niveau.
##
##   { "force": "1" }                        → +1 en Force à chaque montée
##   { "intelligence": "niveau/4" }          → +1 au niveau 4, +2 au niveau 8, +3 au niveau 12…
##   { "constitution": "min(3, max(0, (niveau-2)/3))" }  → +1 au 5, +2 au 8, +3 au 11, jamais plus
##   { "agilite": "(niveau/2)-((niveau-1)/2)" }           → +1 aux niveaux PAIRS (le moteur n'a pas de
##                                              modulo : cette différence de moitiés tronquées en tient
##                                              lieu, et c'est la même arithmétique que le classeur)
##
## ⚠️ LA FORMULE DIT LE GAIN DE CE NIVEAU, pas un total cumulé : « 1 » donne +1 à chaque montée, et
## « niveau/4 » un gain qui grandit avec le niveau (1 au niveau 4, 2 au niveau 8). C'est la différence
## avec une table de la classe, qui donne elle aussi des gains PAR NIVEAU (voir DefinitionClasse).
##
## ⚠️ Comme TOUTE croissance, celle-ci ne touche QUE les caractéristiques : les réserves (PV, MP, SP)
## appartiennent à la CLASSE, qui en donne le dé (`de_vie`, `de_mp`, `de_sp`). Une façon de grandir
## nouvelle n'a donc jamais à réécrire les dés de PV ni le bonus de Constitution.
##
## ⚠️ Et comme les autres, elle s'annonce sur la fiche par `get_resume()` : c'est ce que le joueur lit
## avant de monter.

## Le gain de chaque caractéristique, écrit en formule. Les clés sont celles du moteur
## (GameConstants.CARACTERISTIQUES). Une caractéristique absente ne bouge pas.
##
## ⭐ FORME : `{ String: String }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution », « intelligence »…).
##    • VALEUR — une FORMULE citant `niveau` (ou un simple nombre), lue au niveau atteint : son
##      résultat est le GAIN de ce niveau (« 1 », « niveau/4 », « min(3, max(0, (niveau-2)/3)) »).
##    • Exemple : `{ "force": "1", "constitution": "niveau/6" }`
@export var formules: Dictionary = {}


## Le gain de cette croissance sur une caractéristique à ce niveau. 0 quand elle n'y touche pas — et
## 0 aussi quand la formule est illisible : une donnée abîmée ne doit pas faire planter une montée.
func get_gain(nom_stat: String, niveau: int = 1) -> int:
	return Formules.valeur(str(formules.get(nom_stat, "")), niveau)


## Les gains d'un niveau : une formule par caractéristique, lue À CE NIVEAU-LÀ. Les gains nuls ne
## sortent pas du dictionnaire — c'est le contrat des croissances (voir CroissanceFixe), et ça évite
## d'annoncer « Force +0 » dans le journal de montée.
func tirer_gains(niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	var gains := {}
	for cle in formules:
		var gain := Formules.valeur(str(formules[cle]), niveau)
		if gain != 0:
			gains[str(cle)] = gain
	return gains


## « FOR 1 · Con niveau/6 » : la formule est montrée TELLE QUELLE, faute de pouvoir la dire en mots —
## c'est elle que l'auteur relit dans l'inspecteur, et la résumer autrement serait la trahir.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.CARACTERISTIQUES:
		var formule := str(formules.get(cle, "")).strip_edges()
		if formule.is_empty():
			continue
		morceaux.append("%s %s" % [GameConstants.get_abrege_stat(cle), formule])
	return " · ".join(morceaux)
