class_name ObjectifQuete
extends Resource

## Un objectif de quête : la partie paramétrable d'une quête (voir FicheQuete et `Quetes`).
##
## Il dit trois choses : CE QU'IL FAUT (`type`, une valeur de `GameConstants.TypeObjectif` — chaque type est
## un FAIT QUE LE JEU SAIT DÉJÀ NOTER, et tous entrent par le même guichet, `Quetes.signaler`), SUR QUOI
## (`cle`) et OÙ (`lieu`), FACULTATIFS : vides ils veulent dire « n'importe laquelle », « n'importe où » —,
## et COMBIEN (`quantite`, 1 par défaut). `phrase` est ce que le journal écrit, et elle appartient à la
## DONNÉE : laissée vide, la phrase se construit d'après le type.
##
## La CLÉ D'UNE CRÉATURE S'ÉCRIT COMME SON FICHIER, SANS CHEMIN NI EXTENSION (« goblin »), là où le jeu
## nomme une créature par le chemin de son MODÈLE : c'est la clé du bestiaire (`Identification.get_cle`),
## que les monstres identifiés partagent aussi. Le rapprochement se fait à la comparaison (voir
## `Quetes._meme_cle`) : « goblin » vaut pour `res://Resources/Monsters/d20_edited/goblin.tres`. Le dossier
## du fichier ne compte pas (les fiches passent de `d20_custom` à `d20_edited`), la comparaison ne regarde
## que le NOM.

@export var type: GameConstants.TypeObjectif = GameConstants.TypeObjectif.TUER
## La cible : un nom de créature, un identifiant d'objet, de lieu, d'objet posé… Vide = n'importe laquelle.
@export var cle: String = ""
## Combien de fois. 1 suffit à « atteindre ce lieu ».
@export var quantite: int = 1
## L'endroit, quand l'objectif en impose un (ce donjon-ci, le lieu où l'on rapporte). Vide = n'importe où.
@export var lieu: String = ""
## Ce que le journal écrit. Vide = une phrase construite d'après le type.
@export_multiline var phrase: String = ""


## Ce que le journal écrit pour cet objectif : la phrase de la donnée, ou celle qu'on construit.
func get_phrase() -> String:
	var propre := phrase.strip_edges()
	if not propre.is_empty():
		return propre
	return _phrase_par_defaut()


## L'objectif est-il rempli, à ce compte-là ? La quantité demandée est PLANCHERÉE à 1 : une quête écrite avec
## « 0 » demande UNE chose, jamais zéro — sans quoi elle serait accomplie d'avance.
func est_fini(progres: int) -> bool:
	return progres >= get_quantite_voulue()


## Ce qu'il faut atteindre, jamais moins d'un.
func get_quantite_voulue() -> int:
	return maxi(1, quantite)


## La phrase de secours, quand la donnée n'en donne pas : elle dit le TYPE et le nombre, et la cible n'y
## est nommée que lorsqu'on la connaît (« goblin » plutôt que rien).
func _phrase_par_defaut() -> String:
	var decide := not cle.is_empty()
	match type:
		GameConstants.TypeObjectif.TUER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_TUER") % [quantite, cle if decide else Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_CREATURE")]
		GameConstants.TypeObjectif.EXPLORER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_EXPLORER") % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.ATTEINDRE:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_RENDRE") % (lieu if not lieu.is_empty() else Traduction.texte("COMMON_SUR_PLACE_TEXT"))
		GameConstants.TypeObjectif.RAMENER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_RAMENER") % [quantite, cle if decide else "objet(s)", _dans_le_lieu()]
		GameConstants.TypeObjectif.TROUVER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_TROUVER") % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.OUVRIR:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_OUVRIR") % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.DESAMORCER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_DESAMORCER") % [quantite, _dans_le_lieu()]
		GameConstants.TypeObjectif.UTILISER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_UTILISER_FOIS") % [quantite, cle if decide else Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_LIEU")]
		GameConstants.TypeObjectif.FABRIQUER:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_FABRIQUER") % [quantite, cle if decide else "objet(s)"]
		GameConstants.TypeObjectif.NIVEAU:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_NIVEAU") % quantite
		GameConstants.TypeObjectif.TENIR:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_TENIR") % quantite
		GameConstants.TypeObjectif.COMMERCE:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_COMMERCE") % quantite
		_:
			return Traduction.texte("QUETE_OBJECTIF_PHRASE_PAR_DEFAUT_TEXT_DEFAUT")


## « dans <lieu> », quand l'objectif en impose un.
func _dans_le_lieu() -> String:
	if lieu.is_empty():
		return ""
	return Traduction.texte("QUETE_OBJECTIF_DANS_LE_LIEU_TEXT") % lieu
