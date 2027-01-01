class_name FicheTypeDeTerrain
extends Resource

## Un type de terrain : ce qu'une case fait à qui marche dessus — sur le PLATEAU TACTIQUE comme sur la CARTE
## DE RÉGION (hexcrawl).
##
## Un type est une ressource déposée dans `res://Resources/Terrains` : c'est l'`id` qui compte, jamais le nom
## du fichier (voir `TypesDeTerrain`, le catalogue qui lit le dossier, montage de `TerrainsDeCombat`).
##
## ⭐⭐⭐ UNE SEULE FICHE POUR LES DEUX CARTES (demande de l'auteur, 8 janvier 2027 : « réutiliser les
## ficheTerrain qu'on a créé pour le tactique également pour la hexmap, en séparant les réglages : une section
## pour le tactique, une section pour le hexcrawl »). Ses paramètres sont donc rangés en familles :
##   • HABILLAGE — commun : la `couleur` (teinte sous le terrain tactique, voile sur l'hexagone) et la `tuile`
##     de l'atlas hexagone ;
##   • HEXCRAWL — la carte de région seule : `cout_heures` (prix d'entrée d'un hexagone, ≤ 0 = infranchissable) ;
##   • TACTIQUE — le plateau de combat seul : `prix_d_entree`, `infranchissable`, classes/races autorisées, et
##     les effets de la case (statique, à chaque tour, événement).
## Les deux sections sont INDÉPENDANTES : un terrain infranchissable au combat peut être une simple route sur la
## carte de région, et un marais coûteux en hexcrawl peut être un sol ordinaire au plateau.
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
@export_group("Habillage (les deux cartes)")
## La teinte qui peint ce terrain sur les DEUX cartes : sous une case du plateau tactique, et en voile sur un
## hexagone de la carte de région quand aucune tuile n'est posée (voir `tuiles`). Elle vit ici et non dans
## l'écran : c'est le terrain qui sait de quelle couleur il se dessine.
@export var couleur: Color = GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
## Les cases (colonne, ligne — 0 = coin haut gauche) de l'atlas hexagone
## `res://Assets/Textures/Tilesets/Hex/overworld_hex_atlas.png` (176 × 204 pixels par tuile) qui habillent ce
## terrain sur la carte de région. Plusieurs VARIANTES pour un même terrain (plaine herbeuse, forêt dense…) :
## chaque hexagone en reçoit une par `get_tuile_pour`, toujours la même pour une case donnée.
## Liste VIDE = aucune tuile : l'hexagone se dessine en voile de `couleur`.
@export var tuiles: Array[Vector2i] = []

@export_group("Hexcrawl — carte de région")
## Heures de marche pour ENTRER dans un hexagone peint de ce terrain sur la carte de région (`FicheRegion`).
## 0 ou moins = INFRANCHISSABLE (mer, montagne, gouffre) : le chemin le contourne. Défaut 0.5 h, le même prix
## qu'une case non peinte de la région.
## C'est le seul réglage de déplacement de la carte de région : `prix_d_entree` et `infranchissable` ci-dessous
## ne concernent que le plateau tactique.
@export_range(0.0, 24.0, 0.25) var cout_heures: float = 0.5
## Les DÉCORS DE COMBAT de ce terrain sur la carte de région, LE JOUR : un combat qui éclate sur un hexagone
## peint de ce terrain prend l'une de ces images (tirée au hasard) au lieu des fonds génériques de la région
## (`FicheRegion.backgrounds_combat`). C'est le pendant hexcrawl de `fond` (section Tactique — Le décor), avec
## plusieurs images par biome et un moment du jour.
## Liste VIDE = ce terrain ne se prononce pas : la région, puis la capture de l'écran, répondent.
@export var fonds_combat_jour: Array[Texture2D] = []
## Les mêmes décors, LA NUIT : dès que le combat commence de nuit, c'est cette liste qui parle. Vide, la nuit
## retombe sur les décors de JOUR du même biome (jamais sur ceux d'un autre biome).
@export var fonds_combat_nuit: Array[Texture2D] = []

@export_group("Tactique — Le décor")
## Le fond de la fenêtre d'animation quand on se bat sur cette case.
##
## Le décor d'un coup est d'abord celui du TYPE DE LA CASE où le coup tombe, avant celui de la mission ou du
## terrain : c'est ce qui donne plusieurs fonds à une même carte. Un type sans fond ne change rien, la chaîne
## retombe sur la mission, puis le terrain, puis le lieu, puis la réserve.
##
## Le format doit être un multiple exact de `GameConstants.FORMAT_DECORS_DE_COMBAT` : une image d'un autre
## format est rognée (la fenêtre cale le bas du décor et jette le reste).
@export var fond: Texture2D

@export_group("Tactique — Le passage")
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

@export_group("Tactique — Qui peut le franchir")
## Les classes autorisées à entrer dans ce terrain (`GameConstants.Classes`) ; une liste VIDE n'exclut
## PERSONNE.
##
## Le vocabulaire est en énumérés, comme sur `EffetConditionnel` : une classe mal orthographiée est
## impossible. L'interdit vaut pour le franchissement comme pour l'arrêt.
@export var classes_autorisees: Array[GameConstants.Classes] = []
## Les races autorisées à franchir ce terrain (`GameConstants.Races`), même règle que ci-dessus : vide =
## tout le monde.
@export var races_autorisees: Array[GameConstants.Races] = []

@export_group("Tactique — Ce que la case fait à qui s'y tient")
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


## Ce terrain laisse-t-il passer sur la CARTE DE RÉGION ? C'est la règle du HEXCRAWL (sa section Hexcrawl) : un
## coût d'entrée nul ou négatif ferme l'hexagone. L'`infranchissable` du plateau tactique est une autre règle,
## qui ne dit rien ici.
func est_franchissable_en_hexcrawl() -> bool:
	return cout_heures > 0.0


## La tuile qui habille CETTE case de la carte de région, ou Vector2i(-1, -1) si le terrain n'a pas de tuile
## (la case se dessine alors en voile de `couleur`, voir GrilleDeCarteRegionale).
##
## Un terrain a souvent plusieurs variantes dans l'atlas : le choix est STABLE pour une case donnée — la même
## case rend toujours la même tuile à chaque redessin, la carte ne papillote pas — mais réparti d'une case à
## l'autre par un mélange entier de ses coordonnées.
func get_tuile_pour(case_visee: Vector2i) -> Vector2i:
	if tuiles.is_empty():
		return Vector2i(-1, -1)
	var melange := absi(case_visee.x * 73856093 ^ case_visee.y * 19349663)
	return tuiles[melange % tuiles.size()]


## Les décors de combat de ce terrain sur la carte de région pour ce moment du jour : sa liste de NUIT quand
## elle existe, sinon sa liste de JOUR. Liste vide = ce terrain ne se prononce pas (la région répond, puis la
## capture de l'écran).
func get_fonds_combat_hexcrawl(la_nuit: bool) -> Array[Texture2D]:
	if la_nuit and not fonds_combat_nuit.is_empty():
		return fonds_combat_nuit
	return fonds_combat_jour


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
