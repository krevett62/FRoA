class_name FicheTerrainCombat
extends Resource

## ⭐⭐⭐ LE TERRAIN D'UN COMBAT TACTIQUE (13 déc. 2026).
##
## Demande de l'auteur : « j'aimerais utiliser des fonds différents effectivement en fonction des combats ».
## Les fonds existaient déjà (`GameState.fonds_combat_niveau`, voir FondsDeCombat) ; ce qui manquait, c'est
## LA GRILLE QUI VA AVEC — la taille du plateau, ses murs, ses terrains difficiles — et le fait qu'elles
## soient déclarées ensemble, par le même objet.
##
## ⭐ UN TERRAIN EST UNE RESSOURCE, déposée dans `res://Resources/TerrainsCombat` : l'auteur en écrit autant
## qu'il veut, et n'a rien à énumérer nulle part (voir `TerrainsDeCombat`, le catalogue qui lit le dossier).
##
## ⚠️ TOUS SES CHAMPS SONT MUETS PAR DÉFAUT, et c'est la règle du zéro du projet : une `largeur` à 0 vaut la
## taille d'arène du jeu (`GameConstants.LARGEUR_ARENE_PAR_DEFAUT`), un `fond` nul laisse la scène choisir
## l'image (voir `FondsDeCombat`), et des listes vides donnent un plateau ouvert. Un terrain vide se joue,
## exactement comme les étages et les régions d'aujourd'hui qui n'en déclarent aucun.

@export_group("Identité")
## L'identifiant du terrain, celui qu'un étage de donjon ou une région cite dans son `terrain_combat`.
## ⚠️ C'est LUI qui compte, pas le nom du fichier (même si les nommer pareil aide à s'y retrouver).
@export var id: String = ""
@export var nom: String = ""

@export_group("Le décor")
## ⭐ L'IMAGE DE FOND de ce combat. ⚠️ Nulle (le défaut) = « je ne dis rien » : la scène demande alors son
## fond à `FondsDeCombat` (les fonds du lieu, sinon la réserve générale). C'est ainsi qu'un terrain peut
## n'apporter QUE sa grille, en laissant l'image au lieu — et c'est le cas le plus fréquent.
@export var fond: Texture2D

@export_group("Le plateau")
## La taille du plateau, en cases. ⚠️ 0 = la taille d'arène par défaut du jeu (voir en tête de ce fichier).
@export var largeur: int = 0
@export var hauteur: int = 0
## ⭐ LES MURS : les cases infranchissables du plateau — un pilier, un rocher, un fossé. C'est ce qui donne
## sa forme au combat : un couloir, une salle à piliers, une clairière ouverte.
@export var murs: Array[Vector2i] = []
## ⭐ LES TERRAINS DIFFICILES : le prix d'ENTRER dans une case (`Vector2i` → int). Une case que rien ne
## déclare se traverse normalement (prix 1) ; une case à 2 coûte deux points de mouvement, un bourbier, un
## escalier, des décombres.
##
## ⭐ FORME : `{ Vector2i: int }`
##    • CLÉ — la case du plateau ;
##    • VALEUR — le prix d'y entrer, un int (0 = rien de spécial, comme partout).
##    • Exemple : `{ Vector2i(3, 4): 2, Vector2i(3, 5): 2 }`
@export var couts: Dictionary = {}


## LE PLATEAU DE CE TERRAIN : une grille neuve, à ses dimensions, avec ses murs et ses prix.
##
## ⚠️ Un plateau neuf à chaque appel, et c'est voulu : la scène y pose ses créatures, un test y ajoute un
## mur — une grille partagée se garderait d'un combat à l'autre.
func creer_plateau() -> PlateauTactique:
	var plateau := PlateauTactique.new(
		largeur if largeur > 0 else GameConstants.LARGEUR_ARENE_PAR_DEFAUT,
		hauteur if hauteur > 0 else GameConstants.HAUTEUR_ARENE_PAR_DEFAUT
	)
	for mur in murs:
		plateau.obstacles[mur] = true
	for case_couteuse in couts:
		plateau.couts[case_couteuse] = int(couts[case_couteuse])
	return plateau
