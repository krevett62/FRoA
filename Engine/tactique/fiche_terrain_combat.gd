class_name FicheTerrainCombat
extends Resource

## Le terrain d'un combat tactique : la grille qui va avec un fond — la taille du plateau, ses murs, ses
## terrains difficiles — déclarée par le même objet que l'image (`GameState.fonds_combat_niveau`, voir
## FondsDeCombat).
##
## Un terrain est une RESSOURCE déposée dans `res://Resources/TerrainsCombat` : l'auteur en écrit autant qu'il
## veut, sans rien énumérer (voir `TerrainsDeCombat`, le catalogue qui lit le dossier).
##
## ⭐ LA FICHE PORTE TOUT LE TERRAIN, ET LE DESSIN EST À PART (le même modèle que `FicheRegion`) :
##   • la DONNÉE DE JEU — `mode`, dimensions, `murs`, `couts`, et les TYPES DE TERRAIN peints (`cases`, la forme
##     riche : `Vector2i` → `FicheTypeDeTerrain`) — vit ICI, et elle seule est lue par le plateau
##     (`creer_plateau`) ;
##   • le DESSIN est facultatif : une SCÈNE PEINTE (`scene_peinte`, de simples `TileMapLayer`, dessin seul) qui
##     remplace l'image `fond` sous la grille du combat, ou l'image `fond` elle-même quand il n'y a pas de scène.
##     Aucun type, aucun mur ne se lit dans la scène peinte.
##   • le MODE (`stratégique` ou `tactique`) dit à qui la fiche a affaire : l'un se joue sur grille carrée (la carte
##     stratégique, qui peut porter ses camps dans sa scène peinte — voir `CarteStrategique`), l'autre sur grille
##     hexagonale (le combat d'armée). Les deux peuvent être dessinés par une scène peinte ou une image.
##
## Tous ses champs sont muets par défaut, règle du zéro du projet : une `largeur` à 0 vaut la taille d'arène du
## jeu (`GameConstants.LARGEUR_ARENE_PAR_DEFAUT`), un `fond` nul laisse la scène choisir l'image (voir
## `FondsDeCombat`), et des listes vides donnent un plateau ouvert. Un terrain vide se joue.

## Le type de combat de ce terrain : STRATÉGIQUE (grille carrée, missions et cartes de niveau) ou TACTIQUE (grille
## hexagonale, combat d'armée). C'est le MODE qui donne la géométrie du plateau (`get_geometrie`).
enum Mode { STRATEGIQUE, TACTIQUE }

@export_group("Identité")
## L'identifiant du terrain dans le catalogue (`TerrainsDeCombat.get_par_id`). Un lieu, lui, référence
## directement la ressource (`FicheRegion.terrain_combat`, `DonjonEtage.terrain_combat`) : c'est cet `id`
## qui compte pour le catalogue, pas le nom du fichier.
@export var id: String = ""
## Le nom du terrain, tel qu'il se lit dans la liste de l'inspecteur.
@export var nom: String = ""
## Le mode du terrain : stratégique (grille carrée) ou tactique (grille hexagonale du combat d'armée).
@export var mode: Mode = Mode.STRATEGIQUE

@export_group("Le décor")
## L'image de fond de ce combat. Nulle (le défaut) = « je ne dis rien » : la scène demande alors son fond à
## `FondsDeCombat` (les fonds du lieu, sinon la réserve générale). Un terrain peut donc n'apporter QUE sa
## grille, ce qui est le cas le plus fréquent.
@export var fond: Texture2D
## La SCÈNE PEINTE de ce terrain, facultative — LE DESSIN SEUL, comme `FicheRegion.carte_peinte` : une scène dont
## les `TileMapLayer` remplacent l'image `fond` sous la grille du combat (voir `CombatTactique._peindre_les_tuiles`),
## et que l'éditeur de terrain de combat affiche sous sa grille. Ses coordonnées sont celles du plateau : la case
## (0, 0) de la scène est la case (0, 0) du plateau (pas de décalage).
##
## Pour un terrain STRATÉGIQUE, c'est AUSSI la carte de niveau : ses nœuds `EquipeDeNiveau`, ennemis et zones de
## déploiement donnent les deux camps de la mission (voir `CarteStrategique.mission_de`), tandis que la fiche reste
## la seule source du terrain — dimensions, murs, coûts et types. Pour un terrain TACTIQUE, c'est un simple dessin.
## La scène ne porte aucun script et ne référence aucune fiche.
##
## NULLE (le défaut) = le combat montre l'image `fond` (comportement d'hier). Comme pour une carte régionale peinte,
## quand une scène peinte est déclarée, les murs ne sont plus peints en noir par-dessus : c'est le dessin de
## l'auteur qui doit les montrer.
@export var scene_peinte: PackedScene = null

@export_group("Le plateau")
## La taille du plateau, en cases. 0 = la taille d'arène par défaut du jeu (voir en tête de ce fichier).
@export var largeur: int = 0
## La hauteur du plateau, en cases. 0 = la taille d'arène par défaut du jeu (voir `largeur` juste au-dessus).
@export var hauteur: int = 0
## Les murs : les cases infranchissables du plateau — un pilier, un rocher, un fossé. C'est ce qui donne sa
## forme au combat : un couloir, une salle à piliers, une clairière ouverte.
@export var murs: Array[Vector2i] = []
## Les terrains difficiles : le prix d'ENTRER dans une case (`Vector2i` → int). Une case que rien ne déclare
## se traverse normalement (prix 1) ; une case à 2 coûte deux points de mouvement (bourbier, escalier,
## décombres).
##
## FORME : `{ Vector2i: int }`
##    • CLÉ — la case du plateau ;
##    • VALEUR — le prix d'y entrer, un int (0 = rien de spécial, comme partout).
##    • Exemple : `{ Vector2i(3, 4): 2, Vector2i(3, 5): 2 }`
## Un couple case → prix ne s'écrit pas dans un champ de texte : l'éditeur de données (F10) montre donc la case
## en LECTURE SEULE et ne laisse régler que le prix.
@export var couts: Dictionary[Vector2i, int] = {}

## Les types de terrain posés sur ce plateau : quelle case porte quel type — « ces six cases sont un marais,
## ces quatre-ci une forêt ». C'est la forme RICHE, celle qui donne à une case un nom, un prix, des interdits
## de passage et des effets, alors que `murs` et `couts` n'en disent que deux mots.
##
## FORME : `{ Vector2i: FicheTypeDeTerrain }`
##    • CLÉ — la case du plateau ;
##    • VALEUR — la fiche du TYPE, déposée dans `res://Resources/Terrains` (voir `TypesDeTerrain`).
##    • Exemple : `{ Vector2i(3, 4): <le marais>, Vector2i(3, 5): <le marais>, Vector2i(8, 2): <la forêt> }`
##
## C'est la ressource elle-même qui est rangée ici, et non son identifiant : deux cases du même type partagent
## la même fiche, et déplacer ou renommer un `.tres` n'a donc rien à corriger ailleurs.
##
## `murs` et `couts` restent, et c'est voulu : ils décrivent un terrain en deux mots — « ici c'est un mur »,
## « ici ça coûte deux ». Une case déclarée DANS LES DEUX prend le prix de son TYPE.
@export var cases: Dictionary = {}


## La largeur du plateau en cases : `largeur` quand elle est déclarée (> 0), sinon la largeur d'arène par défaut
## du jeu — la même règle que `creer_plateau`, lue aussi par l'éditeur de terrain de combat.
func get_largeur() -> int:
	return largeur if largeur > 0 else GameConstants.LARGEUR_ARENE_PAR_DEFAUT


## La hauteur du plateau en cases : `hauteur` quand elle est déclarée (> 0), sinon la hauteur d'arène par défaut.
func get_hauteur() -> int:
	return hauteur if hauteur > 0 else GameConstants.HAUTEUR_ARENE_PAR_DEFAUT


## La géométrie de plateau que le mode de ce terrain appelle : HEXAGONALE pour un terrain TACTIQUE, CARREE pour un
## terrain STRATÉGIQUE.
func get_geometrie() -> int:
	return PlateauTactique.Geometrie.HEXAGONALE if mode == Mode.TACTIQUE \
			else PlateauTactique.Geometrie.CARREE


## Le plateau de ce terrain : une grille neuve, à ses dimensions, avec ses murs et ses prix.
##
## Un plateau neuf à chaque appel : la scène y pose ses créatures, un test y ajoute un mur — une grille
## partagée se garderait d'un combat à l'autre.
##
## `geometrie` à -1 (le défaut) suit le MODE de la fiche (`get_geometrie`) ; un appelant qui impose une géométrie la
## passe explicitement (l'écran de combat suit le mode de la partie, voir `CombatTactique._ready`).
func creer_plateau(geometrie: int = -1) -> PlateauTactique:
	var geometrie_retenue := geometrie if geometrie >= 0 else get_geometrie()
	var plateau := PlateauTactique.new(get_largeur(), get_hauteur(), geometrie_retenue)
	for mur in murs:
		plateau.obstacles[mur] = true
	# Le prix est un FLOTTANT : un terrain qui annonce 2 reste entier, un bourbier qui annonce 1,5 se paie une
	# case et demie. Le `float(...)` n'est pas décoratif : un `Dictionary` écrit à la main dans l'inspecteur
	# peut ranger un ENTIER (Godot lit « 2 » comme un int), et `var x: int = 0` qui reçoit 1,5 vaut 3 en
	# silence.
	for case_couteuse in couts:
		plateau.couts[case_couteuse] = float(couts[case_couteuse])
	# Les types de terrain, posés un par un : c'est là qu'une case peinte devient une case qui A UN NOM, un
	# prix, un interdit et des effets. Un type manquant (valeur nulle, `.tres` effacé du dossier) laisse la
	# case telle qu'elle était : elle garde le prix des `couts`, ou le prix normal. Un terrain mal écrit ne
	# casse pas un combat.
	for case_peinte in cases:
		var type_du_sol: FicheTypeDeTerrain = cases[case_peinte]
		if type_du_sol == null:
			continue
		plateau.types[case_peinte] = type_du_sol
		# Un type infranchissable est un mur, posé exactement comme tel : le plateau n'a pas deux sortes
		# d'obstacles, et une falaise se contourne donc comme un pilier.
		if type_du_sol.infranchissable:
			plateau.obstacles[case_peinte] = true
	return plateau
