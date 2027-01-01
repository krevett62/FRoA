class_name PartyData
extends Resource

enum Status {
	AUBERGE,      # Disponible à la taverne/guilde
	ACTIVE,       # Équipe actuellement contrôlée par le joueur
	EXPLORATION   # Partie en expédition (indisponible pour l'instant)
}

## Le nom de l'équipe, tel qu'il se lit dans les listes.
@export var nom_equipe: String = Traduction.texte("EQUIPE_STRING_TEXT")
## Où en est l'équipe : à l'auberge, ACTIVE (celle que le joueur contrôle), ou en expédition (voir `Status`).
@export var statut: Status = Status.AUBERGE
## Les fiches des personnages qui composent l'équipe.
@export var membres: Array[FicheEntite] = []
## Le lieu où se trouve l'équipe (identifiant d'un FicheSite, voir GameState.get_site_equipe) : c'est ce
## qui permet de gérer plusieurs équipes. Vide = on retombe sur le site de départ (vieilles sauvegardes).
@export var site_id: String = ""
## La PORTE sur laquelle l'équipe se tient (identifiant d'une LiaisonRegion de la région courante — voir
## GameState.changer_de_region et LiaisonRegion.id).
##
## Une porte franchie, l'équipe se retrouve sur la porte correspondante de l'autre région, et non dans un
## lieu : aucun service ne s'ouvre, elle repart de là vers un lieu de la nouvelle région. `site_id` garde
## alors le dernier lieu, ce qui évite qu'une équipe se retrouve sans ancrage.
@export var porte_id: String = ""


## L'équipe est-elle sur la carte, et non dans un lieu ?
##
## La position seule ne dit pas où l'on est : une équipe arrêtée devant une ville (`site_id` = cette ville)
## et une équipe entrée dans cette ville portent le même `site_id`, et `scene_pour_equipe` les envoyait
## toutes deux au hub.
##
## Il n'est écrit que par les deux gestes qui font entrer et sortir d'un lieu
## (`GameState.teleporter_equipe`, qui rend le hub, le donjon ou la carte) et par les arrivées sur la
## carte. Faux = comportement d'avant : une sauvegarde ancienne se charge sans migration.
##
## Le donjon ignore ce champ : que l'équipe soit descendue ou restée à l'entrée, c'est le même endroit (le
## donjon l'inscrit dedans en s'ouvrant — voir scene_pour_equipe).
@export var sur_la_carte: bool = false
## Étages du donjon : le chemin de la ressource de l'étage en cours, si l'équipe y est.
@export var map: String = ""
## Vrai quand l'équipe est À L'INTÉRIEUR d'un donjon (sinon elle campe devant l'entrée).
@export var dans_donjon: bool = false
## La case de l'étage où l'équipe se tient, quand elle est dans un donjon (voir `dans_donjon`).
@export var position_donjon: Vector2i = Vector2i(0, 0)
## Le sens dans lequel elle regarde là-bas (0 = Nord, 1 = Est, 2 = Sud, 3 = Ouest).
@export var direction_donjon: int = 0

## ==============================================================================
## LE TRAJET EN COURS (l'équipe est SUR LA ROUTE)
## ==============================================================================
## Les données d'un trajet en cours : départ, arrivée prévue, COÛT total et COÛT parcouru, EN HEURES.
##
## Le voyage est hexagonal : le coût d'un trajet est la somme des coûts d'entrée des cases du chemin
## (voir `Voyage.chemin` et `FicheRegion.cout_de_case`). Le temps restant vaut donc simplement
## `totale − parcourue` (voir Voyage.get_heures_restantes) : la durée EST le coût, il n'y a plus d'échelle de
## pixels à convertir.
##
## `voyage_arrivee` vide veut dire « pas en route » (voir est_en_chemin). Le quatuor se pose au départ et
## s'efface à l'arrivée ; un combat de route ne l'efface pas.
@export var voyage_depart: String = ""
## Le LIEU que vise le trajet en cours (identifiant d'un `FicheSite`). Vide = pas de trajet vers un lieu (voir `voyage_porte_id`).
@export var voyage_arrivee: String = ""
## La longueur du trajet, en HEURES de marche (voir le commentaire du groupe).
@export var voyage_distance_totale: float = 0.0
## Ce qui en a déjà été fait, en heures : ce qui reste est le temps de marche restant.
@export var voyage_distance_parcourue: float = 0.0

## Le trajet qui mène à une porte, citée par son identifiant (voir LiaisonRegion.id) et non par un point
## de carte recopié : un point ne survivrait pas au déplacement de la porte, ni ne dirait quelle porte la
## partie visait.
##
## Les deux bouts se déduisent : départ depuis le lieu `site_id` ou la porte `porte_id`, arrivée au
## `depart` de la porte citée ici. Vide = le trajet va vers un lieu (`voyage_arrivee`).
@export var voyage_porte_id: String = ""

## La CASE d'où le trajet est parti, sur la grille hexagonale de la région.
##
## `voyage_depart` dit d'où l'on est parti (un lieu, pour le journal) ; cette case dit où commence la
## route qu'on est en train de suivre. Changer de destination en cours de route, c'est repartir de la case
## où l'on se tient sur cette route (voir Voyage._viser), qui n'est aucun lieu.
##
## (-1, -1) (`Voyage.SANS_CASE`) veut dire « pas de trajet, ou case inconnue » : la position retombe alors sur
## l'ancre que l'appelant fournit.
@export var voyage_depart_case: Vector2i = Vector2i(-1, -1)

## La CASE que vise le trajet en cours quand ce n'est NI un lieu (`voyage_arrivee`) NI une porte
## (`voyage_porte_id`) : l'hexagone cliqué sur la carte (voir Voyage.commencer_vers_case). (-1, -1) = le trajet
## vise un lieu, une porte, ou il n'y a pas de trajet.
@export var voyage_case_cible: Vector2i = Vector2i(-1, -1)

## La PREMIÈRE CASE que la route aborde quand elle ne part pas d'un centre de case mais d'un point situé
## ENTRE DEUX CASES : `voyage_depart_case` est alors la case quittée, celle-ci la case abordée, et
## `voyage_distance_parcourue` commence à la part DÉJÀ PAYÉE de son entrée (voir Voyage._viser et
## Voyage.get_position_exacte). (-1, -1) = route ordinaire, qui part du centre de `voyage_depart_case`.
@export var voyage_premiere_case: Vector2i = Vector2i(-1, -1)

## ==============================================================================
## LA CASE OÙ SE TIENT L'ÉQUIPE, QUAND ELLE N'EST NI À UN LIEU NI SUR UNE PORTE
## ==============================================================================
## L'hexagone de la carte régionale sur lequel l'équipe s'est arrêtée (voir Voyage.commencer_vers_case) :
## elle a cliqué un hexagone vide et y est posée, `site_id` gardant le dernier lieu quitté (comme pour une
## porte, voir porte_id). (-1, -1) = l'équipe est à un lieu ou sur une porte, pas sur un hexagone nu.
@export var case_position: Vector2i = Vector2i(-1, -1)

## ⭐⭐⭐ LA HALTE (demande de l'auteur, 8 janvier 2027 : « quand on arrête la marche ce n'est pas possible de
## garder la position exacte ? ... il ne doit pas diminuer à cause d'un saut soudain lors d'un arrêt ») :
## la marche est SUSPENDUE sur place, À LA POSITION EXACTE DU PION — la route (`voyage_*`) et sa progression
## (`voyage_distance_parcourue`) restent inscrites telles quelles, donc le pion ne saute sur aucune case et
## reprendre la marche repart de ce point précis. Le temps de marche total d'un trajet A→B est ainsi
## exactement le même, que l'on se soit arrêté ou non (seul le repos du camp ajoute son propre temps).
##
## `est_en_chemin` reste VRAI pendant la halte : l'équipe est toujours sur la route, à aucun lieu (pas de
## services de ville). C'est `halte` qui dit que le pion ne bouge plus (voir est_en_halte / marche_en_cours).
@export var halte: bool = false


## L'équipe est-elle sur la route ? Vaut pour les trois sortes de trajet : vers un lieu
## (`voyage_arrivee`), vers une porte (`voyage_porte_id`) ou vers une case (`voyage_case_cible`).
## Reste vrai pendant une halte (la route est conservée) : poser la question « la marche avance-t-elle ? »
## se fait avec `marche_en_cours`.
func est_en_chemin() -> bool:
	return (
		not voyage_arrivee.is_empty()
		or not voyage_porte_id.is_empty()
		or voyage_case_cible != Vector2i(-1, -1)
	)


## L'équipe est-elle EN HALTE sur sa route (voir `halte`) : le trajet est conservé, mais le pion ne bouge plus
## et l'horloge s'arrête tant que le joueur n'a pas repris la marche ou choisi une autre destination.
func est_en_halte() -> bool:
	return halte and est_en_chemin()


## La marche AVANCE-t-elle en ce moment ? (sur la route, et pas en halte — voir `halte`)
func marche_en_cours() -> bool:
	return est_en_chemin() and not halte


## L'équipe est-elle sur la route, et non dans un lieu ? Ce n'est pas la même question que
## `est_en_chemin` : une équipe qui vient de franchir une porte ne marche plus (`est_en_chemin` est faux)
## mais n'est à aucun lieu — elle se tient sur la porte, dans la région d'arrivée, et `site_id` garde le
## lieu d'où elle vient. Une équipe arrêtée sur un hexagone nu de la carte (voir `case_position`) est dans
## le même cas.
##
## C'est la question de tout ce qui veut la situer : le hub, l'écran de chargement, la carte. Posée avec
## `est_en_chemin` seul, une équipe arrêtée devant une porte était crue « en ville ».
func est_sur_la_route() -> bool:
	return est_en_chemin() or not porte_id.is_empty() or case_position != Vector2i(-1, -1)
