class_name LiaisonRegion
extends Resource

## Une porte entre deux régions : elle vit dans la région de départ (`FicheRegion.liaisons`) et se dessine
## sur sa carte, à `depart`. C'est une PORTE, pas un lieu : on la franchit, l'arrivée est de l'autre côté.
##
## Donnée pure : elle ne va pas chercher sa région elle-même (boucle de ressources entre FicheRegion,
## LiaisonRegion et DefinitionsRegions). DefinitionsRegions dit lesquelles sont utilisables
## (`get_liaisons_utilisables`), GameState fait le saut (`changer_de_region`).
##
## Les régions se citent par IDENTIFIANT, jamais par référence, comme `FicheSite.voisins` : une sauvegarde
## doit pouvoir citer une région qu'on renommera plus tard.

@export_group("Identité")
## L'identifiant de la porte : il sert à la NOMMER, jamais à la numéroter. Une équipe qui se tient sur une
## porte la cite par cet identifiant (voir PartyData.porte_id). La numérotation (raccourcis clavier) reste
## celle des LIEUX : insérer des portes dedans décalerait les touches (voir worldmap._creer_marqueurs).
@export var id: String = ""
## Le nom de la porte, tel qu'il se lit quand on la franchit.
@export var nom: String = "Passe"
## Où mène cette porte. Aucune règle ne la lit.
@export_multiline var description: String = ""
## L'icône de la porte sur la carte (facultative).
@export var icone: Texture2D

@export_group("Par où l'on passe")
## CASE de la porte sur la grille hexagonale de la région de départ (comme `FicheSite.case_carte` :
## (colonne, rangée), convention odd-r de `GrilleHexagonale`). On marche jusqu'à cette case, et c'est en
## s'y tenant qu'on peut la franchir.
@export var case_depart: Vector2i = Vector2i.ZERO

## La région vers où l'on débouche, par son identifiant (voir DefinitionsRegions.get_region).
@export var region_cible: String = ""

## Le lieu où l'équipe arrive, dans la région d'arrivée, par son identifiant.
##
## L'arrivée est un LIEU et non un point libre : tout le jeu sait situer une équipe à un site (voyage, hub,
## reprise d'exploration, donjon). Vide = le lieu de départ de la région d'arrivée (voir
## FicheRegion.get_site_de_depart).
@export var site_arrivee: String = ""

## La PORTE d'arrivée dans la région visée, par son identifiant (`LiaisonRegion.id`) : l'équipe se pose
## directement sur cette porte de l'autre région, et c'est elle qui est prioritaire sur la porte de retour
## automatique et sur `site_arrivee`.
##
## Vide = la porte de retour vers la région quittée (voir GameState._porte_de_retour_de), sinon `site_arrivee`
## (ou le lieu de départ de la région d'arrivée).
@export var porte_arrivee: String = ""

@export_group("Le temps de la traversée")
## Combien d'heures demande la traversée. C'est une durée écrite et non une distance : les deux cartes sont
## différentes, il n'y a aucune route à mesurer entre elles.
##
## Elle avance l'horloge et fatigue comme une route ordinaire (Fatigue.PAR_HEURE_ROUTE), mais ne tire AUCUN
## ÉVÉNEMENT de la région d'arrivée : la table d'événements d'une région ne concerne que ses propres routes.
## Ce qui se passe pendant la traversée, c'est `evenements`, juste en dessous.
##
## 0 = on passe sans que le temps avance.
@export_range(0.0, 240.0, 0.5) var heures: float = 0.0

@export_group("Ce qui arrive en traversant")
## Les événements de la traversée : on RÉUTILISE `EvenementVoyage`, celui des routes (poids, table de
## nuit, embuscade, statut du combat, objet perdu, trouvaille, or…).
##
## Ils sont jugés UNE FOIS, au passage, par le même chemin qu'une embuscade de route :
## `Voyage.appliquer_evenement` les applique, la carte journalise et propose le combat.
##
## VIDE = rien ne se passe.
@export var evenements: Array[EvenementVoyage] = []
