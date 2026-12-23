class_name LiaisonRegion
extends Resource

## ⭐⭐⭐ UNE PORTE ENTRE DEUX RÉGIONS (demande de l'auteur, 7 déc. 2026) : « de la même façon qu'elle puisse
## contenir une liste de "liaisons" et leur point d'arrivée vers d'autres ficheMonde — on peut ainsi
## imaginer représenter des "zones" différentes avec des combats/événements et sites à visiter différents ».
##
## ⭐⭐ ELLE VIT DANS LA RÉGION DE DÉPART (`FicheRegion.liaisons`) ET SE DESSINE SUR SA CARTE, à `depart`.
## C'est une PORTE, pas un lieu : on ne s'y rend pas, on la franchit — et l'arrivée est de l'autre côté.
##
## ⚠️⚠️ ELLE EST UNE DONNÉE PURE ET SE TAIT : elle ne va pas chercher sa région elle-même (ce serait une
## boucle de ressources entre FicheRegion, LiaisonRegion et DefinitionsRegions). C'est DefinitionsRegions qui
## dit lesquelles sont utilisables (get_liaisons_utilisables), et GameState qui fait le saut
## (changer_de_region).
##
## ⚠️⚠️ LES RÉGIONS SE CITENT PAR IDENTIFIANT, JAMAIS PAR RÉFÉRENCE : c'est la règle déjà suivie par
## `FicheSite.voisins` — une région ne se référence pas elle-même sans faire une boucle, et une sauvegarde
## doit pouvoir citer une région qu'on renommera plus tard.

@export_group("Identité")
## ⭐⭐ L'IDENTIFIANT DE LA PORTE — il sert à la NOMMER, jamais à la numéroter : une équipe qui se tient sur
## une porte la cite par cet identifiant (voir PartyData.porte_id), et une sauvegarde doit pouvoir le faire.
## ⚠️ La numérotation (les raccourcis clavier) reste celle des LIEUX : insérer des portes dedans décalerait
## les touches de tout ce qui existe (voir worldmap._creer_marqueurs).
@export var id: String = ""
## Le nom de la porte, tel qu'il se lit quand on la franchit.
@export var nom: String = "Passe"
## Une phrase pour l'auteur : où mène cette porte. Aucune règle ne la lit.
@export_multiline var description: String = ""
## L'icône de la porte sur la carte (facultative).
@export var icone: Texture2D

@export_group("Par où l'on passe")
## OÙ SE TROUVE LA PORTE SUR LA CARTE DE LA RÉGION DE DÉPART, en PIXELS de son image (comme
## FicheSite.position_carte : 0,0 = le coin haut-gauche).
@export var depart: Vector2 = Vector2.ZERO

## LA RÉGION VERS OÙ L'ON DÉBOUCHE, par son identifiant (voir DefinitionsRegions.get_region).
@export var region_cible: String = ""

## LE LIEU OÙ L'ÉQUIPE ARRIVE, DANS LA RÉGION D'ARRIVÉE, par son identifiant.
##
## ⚠️⚠️ L'ARRIVÉE EST UN LIEU, ET NON UN POINT LIBRE : tout le jeu sait situer une équipe À UN SITE — le
## voyage, le hub, « reprendre une exploration », le donjon. Un point dans le vide demanderait une seconde
## façon de situer les équipes, dans tout le moteur, pour un gain qui n'existe pas.
##
## ⭐ Vide : le lieu de départ de la région d'arrivée (voir FicheRegion.get_site_de_depart).
@export var site_arrivee: String = ""

@export_group("Le temps de la traversée")
## ⭐⭐⭐ COMBIEN D'HEURES DEMANDE LA TRAVERSÉE — demande de l'auteur (7 déc. 2026) : « on peut aussi ajouter
## un mini détail je pense dans l'array liaisons vers les autres régions c'est un temps de route en heures
## (qui ajoutera uniquement à la fatigue mais ça compte) ».
##
## ⭐ POURQUOI UNE DURÉE ÉCRITE, ET NON UNE DISTANCE : les deux cartes sont différentes, il n'y a aucune
## route à mesurer entre elles. C'est donc la PORTE qui déclare ce que la traversée coûte.
##
## ⚠️ ELLE AVANCE L'HORLOGE ET FATIGUE COMME UNE ROUTE ORDINAIRE (Fatigue.PAR_HEURE_ROUTE), mais elle NE TIRE
## AUCUN ÉVÉNEMENT de la région d'arrivée : la table d'événements d'une région ne concerne que ses propres
## routes. Ce qui se passe pendant la traversée, c'est `evenements`, juste en dessous.
##
## ⭐ 0 = on passe sans que le temps avance (une porte « instantanée »).
@export_range(0.0, 240.0, 0.5) var heures: float = 0.0

@export_group("Ce qui arrive en traversant")
## ⭐⭐⭐ LES ÉVÉNEMENTS DE LA TRAVERSÉE — l'auteur : « potentiellement une ficheÉvénement, tu en penses
## quoi ? ». Réponse : on RÉUTILISE `EvenementVoyage`, celui des routes — poids, table de nuit, embuscade,
## statut du combat, objet perdu, trouvaille, or… Il porte DÉJÀ tout ce qu'un événement sait faire, et lui
## en inventer un second serait recopier toute cette mécanique pour la même chose (une seule source par règle).
##
## ⚠️ Ils sont jugés UNE FOIS, au passage, et par le même chemin qu'une embuscade de route :
## `Voyage.appliquer_evenement` les applique, la carte journalise et propose le combat.
##
## ⭐ VIDE = rien ne se passe : on traverse, et c'est tout.
@export var evenements: Array[EvenementVoyage] = []
