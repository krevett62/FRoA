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
## Les données d'un trajet en cours : départ, arrivée prévue, distance totale et distance parcourue
## en pixels.
##
## La distance est la source, le temps s'en déduit : le temps restant vaut
## `(totale − parcourue) / FicheRegion.pixels_par_heure` (voir Voyage.get_heures_restantes). Un trajet
## garde donc son sens même si l'échelle de la région est réglée autrement plus tard.
##
## `voyage_arrivee` vide veut dire « pas en route » (voir est_en_chemin). Le quatuor se pose au départ et
## s'efface à l'arrivée ; un combat de route ne l'efface pas.
@export var voyage_depart: String = ""
## Le LIEU que vise le trajet en cours (identifiant d'un `FicheSite`). Vide = pas de trajet vers un lieu (voir `voyage_porte_id`).
@export var voyage_arrivee: String = ""
## La longueur du trajet, en pixels de carte (voir le commentaire du groupe).
@export var voyage_distance_totale: float = 0.0
## Ce qui en a déjà été fait, en pixels : ce qui reste donne les heures qui restent.
@export var voyage_distance_parcourue: float = 0.0

## Le trajet qui mène à une porte, citée par son identifiant (voir LiaisonRegion.id) et non par un point
## de carte recopié : un point ne survivrait pas au déplacement de la porte, ni ne dirait quelle porte la
## partie visait.
##
## Les deux bouts se déduisent : départ depuis le lieu `site_id` ou la porte `porte_id`, arrivée au
## `depart` de la porte citée ici. Vide = le trajet va vers un lieu (`voyage_arrivee`).
@export var voyage_porte_id: String = ""

## Le point d'où le trajet est parti, en pixels de carte.
##
## `voyage_depart` dit d'où l'on est parti (un lieu, pour le journal) ; ce point-ci dit où commence la
## ligne qu'on est en train de suivre. Changer de destination en cours de route, c'est repartir d'un point
## de cette ligne (voir Voyage._viser), qui n'est aucun lieu.
##
## Zéro veut dire « pas de trajet, ou trajet d'avant ce champ » : la position retombe alors sur l'ancre
## que l'appelant fournit.
@export var voyage_depart_point: Vector2 = Vector2.ZERO


## L'équipe est-elle sur la route ? Vaut pour les deux sortes de trajet : vers un lieu
## (`voyage_arrivee`) comme vers une porte (`voyage_porte_id`).
func est_en_chemin() -> bool:
	return not voyage_arrivee.is_empty() or not voyage_porte_id.is_empty()


## L'équipe est-elle sur la route, et non dans un lieu ? Ce n'est pas la même question que
## `est_en_chemin` : une équipe qui vient de franchir une porte ne marche plus (`est_en_chemin` est faux)
## mais n'est à aucun lieu — elle se tient sur la porte, dans la région d'arrivée, et `site_id` garde le
## lieu d'où elle vient.
##
## C'est la question de tout ce qui veut la situer : le hub, l'écran de chargement, la carte. Posée avec
## `est_en_chemin` seul, une équipe arrêtée devant une porte était crue « en ville ».
func est_sur_la_route() -> bool:
	return est_en_chemin() or not porte_id.is_empty()
