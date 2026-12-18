class_name ObjectifQuete
extends Resource

## ⭐⭐⭐ UN OBJECTIF DE QUÊTE — LA PARTIE PARAMÉTRABLE D'UNE QUÊTE (voir FicheQuete et `Quetes`).
##
## Il dit trois choses, et rien de plus :
##   • CE QU'IL FAUT (`type`, une valeur de `GameConstants.TypeObjectif`). Chaque type est un FAIT QUE LE
##     JEU SAIT DÉJÀ NOTER — une case explorée, un coffre ouvert, un monstre tué — et TOUS entrent par le
##     même guichet : `Quetes.signaler`. C'est ce qui rend une quête paramétrable sans écrire de code.
##   • SUR QUOI (`cle`) et OÙ (`lieu`), quand le type en demande. Les deux sont FACULTATIFS, et vides ils
##     veulent dire « n'importe laquelle », « n'importe où » : une même quête peut donc être précise ou
##     large sans qu'on ait à choisir un autre type.
##   • COMBIEN (`quantite`) — 1 par défaut, ce qui suffit à « atteindre ce lieu ».
##
## ⭐ `phrase` EST CE QUE LE JOURNAL ÉCRIT, et elle appartient à la DONNÉE : « Tuer cinq rats géants »
## plutôt qu'un texte fabriqué par un écran — le projet fait déjà ainsi pour les événements de route, qui
## écrivent leur propre résumé. Laissée vide, la phrase se construit d'après le type : un objectif dit
## toujours quelque chose de vrai, jamais rien.
##
## ⚠️ LA CLÉ D'UNE CRÉATURE S'ÉCRIT COMME SON FICHIER, SANS CHEMIN NI EXTENSION (« goblin »). Le jeu, lui,
## nomme une créature par le chemin de son MODÈLE : c'est la clé du bestiaire (`Identification.get_cle`),
## et c'est aussi celle que les monstres identifiés partagent. Le rapprochement se fait à la comparaison
## (voir `Quetes._meme_cle`) : « goblin » vaut pour `res://Resources/Monsters/d20_edited/goblin.tres`.
## ⚠️ Le dossier du fichier ne compte pas : l'auteur DÉPLACE ses fiches de `d20_custom` vers
## `d20_edited` dès qu'il les retouche (un sprite câblé), et la comparaison ne regarde que le NOM.

@export var type: GameConstants.TypeObjectif = GameConstants.TypeObjectif.TUER
## La cible : un nom de créature, un identifiant d'objet, de lieu, d'objet posé… Vide = n'importe laquelle.
@export var cle: String = ""
## Combien de fois. 1 suffit à « atteindre ce lieu ».
@export var quantite: int = 1
## L'endroit, quand l'objectif en impose un (ce donjon-ci, le lieu où l'on rapporte). Vide = n'importe où.
@export var lieu: String = ""
## Ce que le journal écrit. Vide = une phrase construite d'après le type.
@export_multiline var phrase: String = ""


## ⭐ CE QUE LE JOURNAL ÉCRIT POUR CET OBJECTIF : la phrase de la donnée, ou celle qu'on construit.
func get_phrase() -> String:
	var propre := phrase.strip_edges()
	if not propre.is_empty():
		return propre
	return _phrase_par_defaut()


## L'OBJECTIF EST-IL REMPLI, à ce compte-là ? ⚠️ La quantité demandée est PLANCHERÉE à 1 : une quête écrite
## avec « 0 » demande UNE chose, jamais zéro — sans quoi elle serait accomplie d'avance.
func est_fini(progres: int) -> bool:
	return progres >= get_quantite_voulue()


## Ce qu'il faut atteindre, jamais moins d'un.
func get_quantite_voulue() -> int:
	return maxi(1, quantite)


## La phrase de secours, quand la donnée n'en donne pas. Elle dit le TYPE et le nombre ; la cible n'y est
## nommée que lorsqu'on la connaît vraiment (« goblin » plutôt que rien). Volontairement banale : une
## quête écrite à la hâte se lit quand même.
func _phrase_par_defaut() -> String:
	var decide := not cle.is_empty()
	match type:
		GameConstants.TypeObjectif.TUER:
			return "Tuer %d %s" % [quantite, cle if decide else "créature(s)"]
		GameConstants.TypeObjectif.EXPLORER:
			return "Explorer %d case(s)%s" % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.ATTEINDRE:
			return "Se rendre %s" % (lieu if not lieu.is_empty() else "sur place")
		GameConstants.TypeObjectif.RAMENER:
			return "Rapporter %d %s%s" % [quantite, cle if decide else "objet(s)", _dans_le_lieu()]
		GameConstants.TypeObjectif.TROUVER:
			return "Trouver %d cache(s)%s" % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.OUVRIR:
			return "Ouvrir %d serrure(s) ou coffre(s)%s" % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.DESAMORCER:
			return "Désamorcer %d piège(s)%s" % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.UTILISER:
			return "Utiliser %d fois %s" % [quantite, cle if decide else "ce lieu"]
		GameConstants.TypeObjectif.FABRIQUER:
			return "Fabriquer %d %s" % [quantite, cle if decide else "objet(s)"]
		GameConstants.TypeObjectif.NIVEAU:
			return "Atteindre le niveau %d" % quantite
		GameConstants.TypeObjectif.TENIR:
			return "Tenir %d jour(s)" % quantite
		GameConstants.TypeObjectif.COMMERCE:
			return "Vendre pour %d pièce(s) d'or" % quantite
		_:
			return "Accomplir l'objectif"


## « dans <lieu> », quand l'objectif en impose un.
func _dans_le_lieu() -> String:
	if lieu.is_empty():
		return ""
	return " dans %s" % lieu
