class_name PartyData
extends Resource

enum Status {
	AUBERGE,      # Disponible à la taverne/guilde
	ACTIVE,       # Équipe actuellement contrôlée par le joueur
	EXPLORATION   # Partie en expédition (indisponible pour l'instant)
}

## Le nom de l'équipe, tel qu'il se lit dans les listes.
@export var nom_equipe: String = "Nouvelle Équipe"
## Où en est l'équipe : à l'auberge, ACTIVE (celle que le joueur contrôle), ou en expédition (voir `Status`).
@export var statut: Status = Status.AUBERGE
## Les fiches des personnages qui composent l'équipe.
@export var membres: Array[FicheEntite] = []
## Le LIEU où se trouve l'équipe (identifiant d'un FicheSite, voir GameState.get_site_equipe).
## C'est ce qui permet de gérer plusieurs équipes : l'une campe au donjon, l'autre est en
## ville. Vide = on retombe sur le site de départ (vieilles sauvegardes).
@export var site_id: String = ""
## ⭐⭐⭐ LA PORTE SUR LAQUELLE L'ÉQUIPE SE TIENT (identifiant d'une LiaisonRegion de la région courante —
## voir GameState.changer_de_region et LiaisonRegion.id).
##
## Une porte franchie, l'équipe se retrouve SUR la porte correspondante de l'AUTRE région, et non dans un
## lieu : elle n'est alors à aucun endroit où l'on entre (aucun service ne s'ouvre), et c'est de là qu'elle
## repart vers un lieu de la nouvelle région. C'est ce que l'auteur a demandé : « on arrive donc sur le
## bouton de transition correspondant de l'autre région, seulement après on peut utiliser voyager de
## nouveau pour se rendre au nouveau site de la nouvelle région ».
## ⚠️ `site_id` garde alors le DERNIER lieu (celui d'où l'on vient, ou celui que l'on a quitté) : c'est
## déjà la règle d'une équipe en chemin, et elle évite qu'une équipe se retrouve sans aucun ancrage.
@export var porte_id: String = ""


## ⭐⭐⭐ L'ÉQUIPE EST-ELLE SUR LA CARTE, ET NON DANS UN LIEU ? (idée de l'auteur, 7 déc. 2026 : « niveau
## sauvegarde on a besoin des données suivantes sur l'équipe : est-elle sur la carte ? […] si la variable
## est_sur_la_carte est vraie, on charge l'équipe à ses coordonnées sur la carte »).
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE LA POSITION SEULE NE DIT PAS OÙ L'ON EST : une équipe ARRÊTÉE DEVANT une ville
## (`site_id` = cette ville) et une équipe ENTRÉE DANS cette ville portaient EXACTEMENT le même `site_id` — et
## `scene_pour_equipe` envoyait donc les deux au hub. L'auteur a payé la confusion : « quand je clique dessus,
## l'équipe est dissoute ». Elle n'était pas dissoute : elle était devenue INATTEIGNABLE, le jeu la croyant
## dans une ville où elle n'avait jamais mis les pieds, sans aucun bouton pour la reprendre.
##
## ⚠️ CE N'EST PAS UN DRAPEAU DE PLUS À TENIR PARTOUT : il n'est écrit que par les DEUX gestes qui font entrer
## et sortir d'un lieu (`GameState.teleporter_equipe`, qui rend le hub, le donjon ou la carte) et par les
## arrivées sur la carte, qui le SONT déjà par construction. Faux = le comportement d'avant, donc une
## sauvegarde ancienne se charge comme avant, sans migration.
##
## ⚠️ LE DONJON GARDE SA RÈGLE ET IGNORE CE CHAMP : l'auteur veut le donjon « qu'elle soit descendue ou restée
## à l'entrée » (c'est le même endroit, et le donjon l'inscrit dedans en s'ouvrant — voir scene_pour_equipe).
@export var sur_la_carte: bool = false
## Étages du donjon : le chemin de la ressource de l'étage en cours, si l'équipe y est.
@export var map: String = "" # Utile pour savoir où elle est si elle est en exploration
## Vrai quand l'équipe est À L'INTÉRIEUR d'un donjon (sinon elle campe devant l'entrée).
@export var dans_donjon: bool = false
## La case de l'étage où l'équipe se tient, quand elle est DANS un donjon (voir `dans_donjon` ci-dessus).
@export var position_donjon: Vector2i = Vector2i(0, 0)
## Le sens dans lequel elle regarde là-bas (0 = Nord, 1 = Est, 2 = Sud, 3 = Ouest).
@export var direction_donjon: int = 0 # 0=Nord, 1=Est, 2=Sud, 3=Ouest

## ==============================================================================
## LE TRAJET EN COURS (l'équipe est SUR LA ROUTE)
## ==============================================================================
## ⭐⭐ L'auteur a décrit exactement ce qu'il faut pour reprendre une route interrompue : « il faut le
## départ, l'arrivée prévue, la distance totale et la distance parcourue (distance en px je suppose vu
## qu'elle permet de calculer le temps restant ou déjà écoulé grâce aux constantes) ».
##
## ⭐⭐ LA DISTANCE EST LA SOURCE, LE TEMPS S'EN DÉDUIT — jamais l'inverse : le temps restant vaut
## `(totale − parcourue) / FicheRegion.pixels_par_heure` (voir Voyage.get_heures_restantes). Un trajet
## garde donc son sens même si l'échelle de la région est réglée autrement plus tard, ce qu'un nombre
## d'heures stocké ne garantirait pas.
##
## ⚠️ `voyage_arrivee` VIDE VEUT DIRE « PAS EN ROUTE » : c'est le cas normal, et c'est lui qui décide
## (aucun drapeau à tenir, voir est_en_chemin). Le quatuor se pose au DÉPART et s'efface à l'ARRIVÉE ;
## un combat de route ne l'efface pas — c'est tout l'intérêt.
@export var voyage_depart: String = ""
## Le LIEU que vise le trajet en cours (identifiant d'un `FicheSite`). Vide = pas de trajet vers un lieu (voir `voyage_porte_id`).
@export var voyage_arrivee: String = ""
## La longueur du trajet, en PIXELS de carte — c'est la distance qui fait le temps, jamais l'inverse (voir le commentaire du groupe).
@export var voyage_distance_totale: float = 0.0
## Ce qui en a déjà été fait, en pixels : ce qui reste donne les heures qui restent.
@export var voyage_distance_parcourue: float = 0.0

## ⭐⭐⭐ LE TRAJET QUI MÈNE À UNE PORTE (et non à un lieu) : la porte est citée par son IDENTIFIANT
## (voir LiaisonRegion.id), et non par un point de carte recopié.
##
## ⚠️⚠️ POURQUOI UN IDENTIFIANT ET PAS UNE POSITION : un point recopié dans la partie ne survivrait pas à un
## déplacement de la porte sur la carte (l'auteur les règle avec le lecteur de coordonnées), et une partie
## rechargée ne saurait plus QUELLE porte elle visait — donc plus quel passage proposer en arrivant. Un
## identifiant, lui, se relit : c'est déjà la règle des lieux (site_id, voyage_depart, voyage_arrivee).
##
## ⭐ Les deux bouts du trajet se déduisent donc : on part de LÀ OÙ L'ON EST (le lieu `site_id`, ou la porte
## `porte_id`), et l'on va au `depart` de la porte citée ici. Vide = le trajet va vers un LIEU (voyage_arrivee).
@export var voyage_porte_id: String = ""

## ⭐⭐⭐ LE POINT D'OÙ LE TRAJET EST PARTI, en pixels de carte.
##
## ⚠️⚠️ POURQUOI UN POINT, ALORS QUE `voyage_depart` EST DÉJÀ UN LIEU : les deux ne répondent pas à la même
## question, et ils cessent de coïncider dès qu'on REBROUSSE CHEMIN. `voyage_depart` dit d'où l'on est parti
## (un lieu, pour le journal : « Départ vers X — 4 h de marche ») ; celui-ci dit OÙ COMMENCE LA LIGNE QU'ON EST
## EN TRAIN DE SUIVRE — et changer de destination en cours de route, c'est justement repartir d'un POINT de
## cette ligne (voir Voyage._viser), qui n'est aucun lieu.
##
## ⚠️ Sans lui, le pion se dessinait sur le segment « lieu quitté → nouvelle destination » alors que la
## marche, elle, repartait du milieu : il sautait en arrière à l'instant du changement, puis ne bougeait plus
## quand les deux bouts se touchaient (rebrousser chemin vers le lieu d'où l'on vient donne un segment de
## longueur nulle).
##
## ⚠️ Zéro veut dire « pas de trajet, ou trajet d'avant ce champ » : la position retombe alors sur l'ancre
## que l'appelant fournit (l'ancien comportement — mieux vaut une position approchée qu'aucune).
@export var voyage_depart_point: Vector2 = Vector2.ZERO


## L'équipe est-elle SUR LA ROUTE ? C'est la seule question à poser — et elle vaut pour les deux sortes de
## trajet : vers un lieu (son identifiant est noté), comme vers une porte (le sien l'est).
func est_en_chemin() -> bool:
	return not voyage_arrivee.is_empty() or not voyage_porte_id.is_empty()


## ⭐⭐⭐ L'ÉQUIPE EST-ELLE SUR LA ROUTE, ET NON DANS UN LIEU ? ⚠️⚠️ CE N'EST PAS LA MÊME QUESTION QUE
## `est_en_chemin`, ET C'EST CE QUI A ÉTÉ PAYÉ CHER : une équipe qui vient de FRANCHIR une porte ne marche plus
## (son trajet est fini, `est_en_chemin` est donc FAUX) mais elle n'est à AUCUN lieu non plus — elle se tient
## SUR la porte, dans la région d'arrivée, et `site_id` garde encore le lieu d'où elle vient (quelquefois une
## ville, dans l'autre région !).
##
## C'est la question que pose tout ce qui veut la SITUER : le hub (« où est cette équipe ? »), l'écran de
## chargement, la carte. Tant qu'elle était posée avec `est_en_chemin` seul, une équipe arrêtée devant une
## porte était crue « en ville » : on la reprenait dans le hub et l'on atterrissait au hub, à des lieues
## d'elle — « l'équipe disparaît », a dit l'auteur.
func est_sur_la_route() -> bool:
	return est_en_chemin() or not porte_id.is_empty()
