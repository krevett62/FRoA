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
## Le nom du terrain, tel qu'il se lit dans la liste de l'inspecteur.
@export var nom: String = ""

@export_group("Le décor")
## ⭐ L'IMAGE DE FOND de ce combat. ⚠️ Nulle (le défaut) = « je ne dis rien » : la scène demande alors son
## fond à `FondsDeCombat` (les fonds du lieu, sinon la réserve générale). C'est ainsi qu'un terrain peut
## n'apporter QUE sa grille, en laissant l'image au lieu — et c'est le cas le plus fréquent.
@export var fond: Texture2D

@export_group("Le plateau")
## La taille du plateau, en cases. ⚠️ 0 = la taille d'arène par défaut du jeu (voir en tête de ce fichier).
@export var largeur: int = 0
## La HAUTEUR du plateau, en cases. ⚠️ 0 = la taille d'arène par défaut du jeu (voir `largeur` juste au-dessus).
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
## ⚠️ CLÉS = UNE CASE (`Vector2i`), VALEUR = ce qu'elle coûte. ⭐ Un couple case → prix ne s'écrit pas dans un champ de
## texte : l'éditeur de données (F10) montre donc la case en LECTURE SEULE et ne laisse régler que le prix.
@export var couts: Dictionary[Vector2i, int] = {}

## ⭐⭐⭐⭐⭐ LES TYPES DE TERRAIN POSÉS SUR CE PLATEAU (23 déc. 2026) : quelle case porte quel type — « ces six
## cases sont un marais, ces quatre-ci une forêt ». C'est la forme RICHE, celle qui donne à une case un nom, un
## prix, des interdits de passage et (à venir) des effets, alors que `murs` et `couts` n'en disent que deux mots.
##
## ⭐⭐ FORME : `{ Vector2i: FicheTypeDeTerrain }`
##    • CLÉ — la case du plateau ;
##    • VALEUR — la fiche du TYPE, déposée dans `res://Resources/Terrains` (voir `TypesDeTerrain`).
##    • Exemple : `{ Vector2i(3, 4): <le marais>, Vector2i(3, 5): <le marais>, Vector2i(8, 2): <la forêt> }`
##
## ⚠️⚠️ C'EST LA RESSOURCE ELLE-MÊME QUI EST RANGÉE ICI, ET NON SON IDENTIFIANT : deux cases du même type
## partagent la même fiche, et déplacer ou renommer un `.tres` du dossier n'a donc rien à corriger ailleurs. Le
## catalogue (`TypesDeTerrain`) sert à les écrire et à les retrouver, pas à les relire à chaque case.
##
## ⭐ LES DEUX DICTIONNAIRES AU-DESSUS RESTENT, ET C'EST VOULU : ils décrivent un terrain en deux mots — « ici
## c'est un mur », « ici ça coûte deux » — ce qui est tout ce dont une salle à piliers a besoin. Une case déclarée
## DANS LES DEUX prend le prix de son TYPE : c'est l'énoncé le plus complet des deux, et l'inspecteur le montre.
@export var cases: Dictionary = {}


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
	# ⚠️ LE PRIX EST UN FLOTTANT DEPUIS LE 23 DÉC. 2026 (demande de l'auteur : « juste le coût en float pas en
	# int (ex cout de 1.5 cases) ») : un terrain qui annonce 2 reste entier, un bourbier qui annonce 1,5 se paie
	# une case et demie. ⚠️⚠️ ET LE `float(...)` N'EST PAS DÉCORATIF : un `Dictionary` écrit à la main dans
	# l'inspecteur peut ranger un ENTIER (Godot lit « 2 » comme un int), et `var x: int = 0` qui reçoit 1,5 vaut
	# 3 en silence — c'est mesuré, et c'est exactement le genre de perte qu'on ne voit qu'en jouant.
	for case_couteuse in couts:
		plateau.couts[case_couteuse] = float(couts[case_couteuse])
	# ⭐⭐⭐⭐⭐ LES TYPES DE TERRAIN, POSÉS UN PAR UN (23 déc. 2026) : c'est LÀ qu'une case peinte devient une case
	# qui A UN NOM, un prix, un interdit et bientôt des effets. ⚠️ Un type manquant (une valeur nulle, un `.tres`
	# effacé du dossier) laisse simplement la case telle qu'elle était : la boucle passe et la case garde le prix
	# des `couts`, ou le prix normal. C'est le silence du projet — un terrain mal écrit ne casse pas un combat.
	for case_peinte in cases:
		var type_du_sol: FicheTypeDeTerrain = cases[case_peinte]
		if type_du_sol == null:
			continue
		plateau.types[case_peinte] = type_du_sol
		# ⚠️ UN TYPE INFRAANCHISSABLE EST UN MUR, ET IL SE POSE EXACTEMENT COMME TEL : le plateau n'a pas deux
		# sortes d'obstacles, il n'en aura pas deux, et une falaise se contourne donc comme un pilier.
		if type_du_sol.infranchissable:
			plateau.obstacles[case_peinte] = true
	return plateau
