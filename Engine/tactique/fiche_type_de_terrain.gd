class_name FicheTypeDeTerrain
extends Resource

## Un type de terrain : ce qu'une case fait à qui marche dessus.
##
## Un type est une ressource déposée dans `res://Resources/Terrains` : c'est l'`id` qui compte, jamais le nom
## du fichier (voir `TypesDeTerrain`, le catalogue qui lit le dossier, montage de `TerrainsDeCombat`).
##
## Tous les champs sont muets par défaut : un prix à 0 vaut le prix normal du sol
## (`PlateauTactique.COUT_PAR_DEFAUT`), `infranchissable` à faux ne barre rien et des listes vides n'excluent
## personne. Un type vide ne change donc rien au jeu.

@export_group("Identité")
## L'identifiant du type, celui qu'une case cite : c'est lui qui compte, pas le nom du fichier.
@export var id: String = ""
## Le nom que le joueur lira — dans l'infobulle d'une case, et plus tard dans le journal.
@export var nom: String = ""
## Une phrase pour le survol : à quoi sert ce terrain, quand il se déclenche, ce qu'il refuse. Lue par
## aucune règle.
@export_multiline var description: String = ""
## La teinte que la carte peint sous ce terrain. Elle vit ici et non dans l'écran : c'est le terrain qui sait
## de quelle couleur il se dessine.
@export var couleur: Color = GameConstants.COULEUR_DU_TERRAIN_DIFFICILE

@export_group("Le décor")
## Le fond de la fenêtre d'animation quand on se bat sur cette case.
##
## Le décor d'un coup est d'abord celui du TYPE DE LA CASE où le coup tombe, avant celui de la mission ou du
## terrain : c'est ce qui donne plusieurs fonds à une même carte. Un type sans fond ne change rien, la chaîne
## retombe sur la mission, puis le terrain, puis le lieu, puis la réserve.
##
## Le format doit être un multiple exact de `GameConstants.FORMAT_DECORS_DE_COMBAT` : une image d'un autre
## format est rognée (la fenêtre cale le bas du décor et jette le reste).
@export var fond: Texture2D

@export_group("Le passage")
## Le prix d'entrer dans une case de ce terrain, en points de mouvement, en flottant (1.5 = une case et
## demie).
##
## La demi-case est l'unité du déplacement : une diagonale compte 1,5 (`PlateauTactique.distance`, payée 3
## demi-cases par `_cout_d_un_pas`).
##
## 0 (le défaut) laisse le prix normal du sol ; un prix sous 1 est ramené à 1 (on ne gagne pas de mouvement).
@export var prix_d_entree: float = 0.0
## Une case qui ne se franchit pas du tout : falaise, lave, gouffre. Elle rejoint les murs du plateau
## (`obstacles`) : contournée, barrée et dessinée comme eux.
@export var infranchissable: bool = false

@export_group("Qui peut le franchir")
## Les classes autorisées à entrer dans ce terrain (`GameConstants.Classes`) ; une liste VIDE n'exclut
## PERSONNE.
##
## Le vocabulaire est en énumérés, comme sur `EffetConditionnel` : une classe mal orthographiée est
## impossible. L'interdit vaut pour le franchissement comme pour l'arrêt.
@export var classes_autorisees: Array[GameConstants.Classes] = []
## Les races autorisées à franchir ce terrain (`GameConstants.Races`), même règle que ci-dessus : vide =
## tout le monde.
@export var races_autorisees: Array[GameConstants.Races] = []

@export_group("Ce que la case fait à qui s'y tient")
## Les trois moments d'un terrain : effet statique, à chaque tour, et événement. C'est l'endroit qui dit la
## répétition, d'où l'absence de champ « répétable » : trois listes, trois moments.
##
## Un effet de terrain est un `EffetCapacite`, comme les sorts, les pièges et les autels, et passe par le même
## chemin (`ApplicationEffets`) : l'attaque et la défense se donnent en visant ATTAQUE, DEGATS, AC ou DEFENSE.
## Un terrain n'écrit jamais sa propre formule (voir `FicheEntite.get_stat_totale`).
##
## `effet_statique` — l'effet de qui se tient sur la case, qui dure tant qu'il y est : posé à l'arrivée et
## repris au départ (`FicheEntite.retirer_etats_de_source`). Il s'écrit PERMANENT, sa fin étant la case et non
## une durée : laissé en INSTANT, il ne compte qu'à l'instant du pas et n'est jamais repris.
@export var effet_statique: Array[EffetCapacite] = []
## `a_chaque_tour` — ce qui revient au début de chaque tour passé ici : dégâts, soins. Le tour est
## strictement par unité : l'effet part quand une unité y commence son tour.
@export var a_chaque_tour: Array[EffetCapacite] = []
## `script_d_evenement` — le comportement écrit, joué à l'arrivée (texte, arrivée d'unités...).
##
## C'est le NOM d'un patron, jamais un chemin de fichier, comme `FicheMission.script_de_mission` et
## `FicheEntite.script_ia` : un `.tres` ne doit pas porter l'adresse d'un fichier déplaçable. Le carrefour vit
## dans `Engine/patrons/` (voir `PatronsDeMission`) ; un nom qu'il ne connaît pas ne fait rien, l'écran le
## signale.
##
## L'ordre est le script d'abord, les effets ensuite, sur le même déclencheur `UNE_CREATURE_ARRIVE`.
@export var script_d_evenement: String = ""
## `evenement` — l'effet unique, celui de la PREMIÈRE UNITÉ ARRIVÉE : la case s'en souvient pour tout le
## combat, la deuxième unité qui passe n'a rien.
##
## Le script ci-dessus et cette liste sont le même événement : la case ne se déclenche qu'une fois, le script
## d'abord. Une case qui n'a qu'un script se déclenche quand même.
@export var evenement: Array[EffetCapacite] = []


## Le prix effectif d'une case de ce terrain : ce qu'il annonce, ramené au prix normal du sol
## (`PlateauTactique.COUT_PAR_DEFAUT`) quand il n'a rien à dire ou annonce moins d'une case.
func prix() -> float:
	return maxf(PlateauTactique.COUT_PAR_DEFAUT, prix_d_entree)


## Ce terrain laisse-t-il passer ce corps ? Le terrain doit être franchissable, puis la classe et la race
## acceptées.
##
## Une liste VIDE n'exclut personne ; une liste qui nomme quelqu'un exclut tout le reste, y compris l'INCONNU
## (le silence ne vaut pas permission).
##
## Appelée par le plateau (`terrain_laisse_passer`), au même endroit que le test des murs, donc pour le
## FRANCHISSEMENT comme pour l'ARRÊT.
func laisse_passer(classe: GameConstants.Classes, race: GameConstants.Races) -> bool:
	if infranchissable:
		return false
	if not classes_autorisees.is_empty() and not classes_autorisees.has(classe):
		return false
	if not races_autorisees.is_empty() and not races_autorisees.has(race):
		return false
	return true
