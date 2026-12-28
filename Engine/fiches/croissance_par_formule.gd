class_name CroissanceParFormule
extends Croissance

## La montée de niveau par formule : chaque caractéristique reçoit SA formule, lue au niveau ATTEINT.
##
## Là où CroissanceD100 jette les pourcentages du classeur, où CroissanceFixe donne toujours la même
## chose et où CroissanceParPoints laisse le joueur répartir des points, celle-ci sait écrire une courbe
## sans table : un gain qui grandit, qui s'espacera, ou qui n'arrive qu'à partir d'un certain niveau.
##
##   { "force": "1" }                        → +1 en Force à chaque montée
##   { "intelligence": "niveau/4" }          → +1 au niveau 4, +2 au niveau 8, +3 au niveau 12…
##   { "constitution": "min(3, max(0, (niveau-2)/3))" }  → +1 au 5, +2 au 8, +3 au 11, jamais plus
##   { "agilite": "(niveau/2)-((niveau-1)/2)" }           → +1 aux niveaux PAIRS (le moteur n'a pas de
##                                              modulo : cette différence de moitiés tronquées en tient lieu)
##
## La formule dit le GAIN DE CE NIVEAU, pas un total cumulé : c'est aussi ce que donne une table de la
## classe (voir DefinitionClasse).
##
## Comme TOUTE croissance, celle-ci ne touche QUE les caractéristiques : les réserves (PV, MP, SP)
## appartiennent à la CLASSE, qui en donne le dé (`de_vie`, `de_mp`, `de_sp`), si bien qu'une façon de
## grandir nouvelle n'a jamais à réécrire les dés de PV ni le bonus de Constitution. Elle s'annonce sur
## la fiche par `get_resume()`.

## Le gain de chaque caractéristique, écrit en formule. Les clés sont celles du moteur
## (GameConstants.CARACTERISTIQUES) ; une caractéristique absente ne bouge pas.
##
## FORME : `{ String: String }`
##    • CLÉ — le nom d'une caractéristique (« force », « constitution »…).
##    • VALEUR — une FORMULE citant `niveau` (ou un simple nombre), lue au niveau atteint : son
##      résultat est le GAIN de ce niveau (« 1 », « niveau/4 »).
##    • Exemple : `{ "force": "1", "constitution": "niveau/6" }`
@export var formules: Dictionary = {}


## Le gain de cette croissance sur une caractéristique à ce niveau. 0 quand elle n'y touche pas, et 0
## aussi quand la formule est illisible : une donnée abîmée ne doit pas faire planter une montée.
func get_gain(nom_stat: String, niveau: int = 1) -> int:
	return Formules.valeur(str(formules.get(nom_stat, "")), niveau)


## Les gains d'un niveau : une formule par caractéristique, lue À CE NIVEAU-LÀ. Les gains nuls ne
## sortent pas du dictionnaire (contrat des croissances, voir CroissanceFixe) : pas de « Force +0 »
## dans le journal de montée.
func tirer_gains(niveau: int, _progression: ProgressionD100 = null) -> Dictionary:
	var gains := {}
	for cle in formules:
		var gain := Formules.valeur(str(formules[cle]), niveau)
		if gain != 0:
			gains[str(cle)] = gain
	return gains


## « FOR 1 · Con niveau/6 » : la formule est montrée TELLE QUELLE, faute de pouvoir la dire en mots.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.CARACTERISTIQUES:
		var formule := str(formules.get(cle, "")).strip_edges()
		if formule.is_empty():
			continue
		morceaux.append("%s %s" % [GameConstants.get_abrege_stat(cle), formule])
	return " · ".join(morceaux)
