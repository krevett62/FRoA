class_name PlateauTactique
extends RefCounted

## Le plateau d'un combat tactique : une grille de cases, rien d'autre.
##
## Ce qu'il ne sait pas, et c'est volontaire :
##   • ni les fiches, ni les dés, ni les tours, ni les dégâts : AUCUNE règle de combat ;
##   • ce qu'est un « combattant » : `poser()` reçoit n'importe quoi et le rend tel quel (`unite_sur`) ;
##   • il ne DESSINE rien, et n'a besoin d'aucun nœud.
## Un appelant lui pose une seule question — « où peut-on aller en partant de là, avec tant de points de
## mouvement ? » — et c'est tout. La géométrie du plateau est ici, et une seule fois.
##
## LES DEUX RÈGLES DE DÉPLACEMENT :
##   1. ON TRAVERSE UN ALLIÉ, PAS UN ENNEMI : une case tenue par quelqu'un du MÊME CAMP se franchit,
##      mais on ne s'y arrête pas ; une case tenue par un autre camp se contourne. Un combattant sans camp
##      (`CAMP_AUCUN`) ne traverse personne et n'est traversé par personne.
##   2. UN CORPS DE PLUSIEURS CASES NE SE SUPERPOSE À RIEN : seules les créatures d'UNE case peuvent se
##      glisser sur une case alliée. Un corps de 2×2 qui passerait par là occuperait la case de son allié.

## Les huit voisines d'une case : les quatre DROITES, puis les quatre DIAGONALES.
##
## L'ORDRE COMPTE : à coûts égaux, un chemin emprunte la première direction rencontrée dans cette table.
## Les quatre premières sont donc les pas droits, et le résultat reste REPRODUCTIBLE : un même plateau,
## un même départ, une même arrivée donnent toujours le même chemin.
##
## Un corps d'UNE case ne se glisse pas entre deux obstacles en diagonale : le pas est refusé par
## `_le_coin_est_libre`. Un corps de 2×2, lui, n'y arrive pas non plus — `_peut_occuper` vérifie
## l'empreinte ENTIÈRE du corps à l'arrivée, donc un 2×2 qui coupe un coin occuperait le mur.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1),
]

## Le prix d'une case que rien ne déclare : on la traverse normalement.
## Flottant, comme le prix d'un pas : un terrain qui annonce 1,5 case se paie exactement comme deux pas
## en coin. La valeur reste entière quand personne ne demande rien.
const COUT_PAR_DEFAUT: float = 1.0

## Un mouvement sans limite de points (« va où tu veux »), pour les questions qui ne parlent pas de tours.
const SANS_LIMITE: float = -1.0

## Le camp de qui n'en a pas : il ne traverse personne, et personne ne le traverse.
const CAMP_AUCUN: int = -1

## Les deux géométries possibles de la grille. La CARREE est celle de tout le plateau
## d'aujourd'hui (STRATÉGIQUE, CLASSIQUE) ; l'HEXAGONALE est réservée au combat d'armée
## (mode TACTIQUE) : six voisines, distance en hexagones.
enum Geometrie {
	CARREE,
	HEXAGONALE,
}

## Les six directions d'une grille hexagonale, en coordonnées axiales (q, r) — pointy-top,
## rangées décalées d'une demi-case (odd-r). L'ordre est fixe (droite, haut-droite, haut-gauche,
## gauche, bas-gauche, bas-droite) : un même plateau donne toujours le même chemin.
const HEX_DIRECTIONS_AXIAL: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

## Racine carrée de 3 : largeur d'un hexagone pointy-top = sqrt(3) × rayon.
const RACINE_CARREE_DE_3: float = 1.7320508075688772935


## La largeur du plateau, en cases.
var largeur: int = 0
## La hauteur du plateau, en cases.
var hauteur: int = 0
## La géométrie de la grille : CARREE (le défaut) ou HEXAGONALE (combat d'armée / TACTIQUE).
var geometrie: int = Geometrie.CARREE
## Le prix d'ENTRER dans une case, pour les terrains difficiles : `Vector2i` → float (les demi-cases sont
## permises : 1.5). Une case absente (ou écrite à 0) vaut COUT_PAR_DEFAUT — la règle du zéro du projet :
## 0 veut dire « je ne dis rien ».
## Une case qui porte un TYPE de terrain n'a pas besoin d'être ici : c'est son type qui annonce son
## prix, et `cout_de` le lui demande (voir `types`). Ce dictionnaire reste pour un prix écrit À LA MAIN,
## sans type — ce que fait la salle aux piliers.
var couts: Dictionary = {}
## Les TYPES DE TERRAIN posés sur le plateau : `Vector2i` → `FicheTypeDeTerrain` — « cette case est un
## marais », avec tout ce que le type porte (nom, prix, interdits, couleur, effets). Une case sans type
## n'a pas d'entrée, et c'est le cas ordinaire.
##
## C'est la seule chose que le plateau ajoute pour eux, et elle suffit : `cout_de` y lit le prix,
## `terrain_laisse_passer` y lit les interdits, `cases_de_terrain` y lit ce qu'un dessin doit montrer.
## Un appelant qui PEINT une carte n'a donc qu'une écriture à faire par case, au lieu de tenir trois
## dictionnaires d'accord entre eux.
var types: Dictionary = {}
## Les cases infranchissables — un mur, un rocher, un gouffre : `Vector2i` → true.
var obstacles: Dictionary = {}
## Quelle unité occupe quelle case : `Vector2i` → l'unité que `poser()` a reçue. Le plateau ne la regarde
## JAMAIS : il ne sait pas si c'est un héros, un monstre ou un caillou. Ce qu'il sait d'elle, c'est son
## origine, sa taille et son camp (voir `_corps`).
var occupants: Dictionary = {}

## Ce que le plateau sait de chaque unité posée : son ORIGINE (la case de son coin haut-gauche), sa TAILLE
## en cases et son CAMP. L'unité elle-même sert de clé — deux créatures identiques restent deux corps.
var _corps: Dictionary = {}


func _init(
	largeur_voulue: int = 0, hauteur_voulue: int = 0, geometrie_voulue: int = Geometrie.CARREE
) -> void:
	largeur = maxi(0, largeur_voulue)
	hauteur = maxi(0, hauteur_voulue)
	geometrie = geometrie_voulue


## La grille est-elle hexagonale ? Faux pour la grille carrée d'origine.
func est_hexagonale() -> bool:
	return geometrie == Geometrie.HEXAGONALE


## ==============================================================================
## LA GÉOMÉTRIE : OÙ EST QUOI
## ==============================================================================

## Cette case existe-t-elle sur le plateau ?
func est_dans_la_carte(case_visee: Vector2i) -> bool:
	return case_visee.x >= 0 and case_visee.y >= 0 and case_visee.x < largeur and case_visee.y < hauteur


## Un corps de cette TAILLE, posé à cette ORIGINE, tient-il entièrement sur le plateau ?
func est_dans_la_carte_du_corps(origine: Vector2i, taille: Vector2i = Vector2i.ONE) -> bool:
	var largeur_minimale := maxi(1, taille.x)
	var hauteur_minimale := maxi(1, taille.y)
	return (
		origine.x >= 0 and origine.y >= 0
		and origine.x + largeur_minimale <= largeur
		and origine.y + hauteur_minimale <= hauteur
	)


## Le prix d'ENTRER dans cette case. Une case que rien ne déclare se traverse normalement, et un prix
## écrit à 0 ou en négatif n'a pas de sens (on ne gagne pas de mouvement en marchant) : il vaut
## COUT_PAR_DEFAUT.
##
## Le TYPE DE TERRAIN PASSE AVANT LE PRIX ÉCRIT À LA MAIN : un appelant qui PEINT une carte n'a que
## `types` à remplir. Un type qui ne dit rien de son prix (0) laisse la case au prix normal.
func cout_de(case_visee: Vector2i) -> float:
	var type_du_sol := terrain_de(case_visee)
	var prix: float = (
		type_du_sol.prix() if type_du_sol != null else float(couts.get(case_visee, COUT_PAR_DEFAUT))
	)
	return maxf(COUT_PAR_DEFAUT, prix)


## Le TYPE DE TERRAIN DE CETTE CASE, ou null quand elle n'en porte aucun — la question qu'un dessin, un
## survol et un effet de case poseront tous les trois.
func terrain_de(case_visee: Vector2i) -> FicheTypeDeTerrain:
	return types.get(case_visee, null)


## Ce type laisse-t-il passer ce corps ? Vrai pour une case sans type — une case qui ne dit rien
## n'interdit rien.
##
## Il lit la CLASSE et la RACE rangées sur le corps par `poser()`, jamais la fiche elle-même : le plateau
## ne connaît ni fiche ni créature, il compare des énumérés qu'on lui a donnés, comme il compare des
## camps. Un corps dont on n'a rien déclaré est un monstre anonyme, exactement comme sur `FicheEntite`.
func terrain_laisse_passer(case_visee: Vector2i, unite: Variant = null) -> bool:
	var type_du_sol := terrain_de(case_visee)
	if type_du_sol == null:
		return true
	return type_du_sol.laisse_passer(classe_de(unite), race_de(unite))


## Les cases qu'un DESSIN doit montrer : celles qui portent un TYPE de terrain, et celles dont le prix
## écrit à la main dépasse le prix normal. Rendues dans l'ordre de lecture (de haut en bas, de gauche à
## droite), pour qu'un même plateau se dessine toujours pareil.
##
## L'écran n'a donc pas à connaître les deux dictionnaires : une case peinte par son TYPE resterait
## invisible sur `couts`, alors que le joueur y paie.
func cases_de_terrain() -> Array[Vector2i]:
	var marquees: Array[Vector2i] = []
	for y in range(hauteur):
		for x in range(largeur):
			var case_visee := Vector2i(x, y)
			if types.has(case_visee) or cout_de(case_visee) > COUT_PAR_DEFAUT:
				marquees.append(case_visee)
	return marquees


## Cette case est-elle un mur, un gouffre ?
func est_obstacle(case_visee: Vector2i) -> bool:
	return obstacles.has(case_visee)


## Quelqu'un se tient-il sur cette case ?
func est_occupee(case_visee: Vector2i) -> bool:
	return occupants.has(case_visee)


## Ce qui se tient sur cette case (le vide — null — quand personne), tel que `poser()` l'a reçu.
func unite_sur(case_visee: Vector2i) -> Variant:
	return occupants.get(case_visee, null)


## Le camp de qui se tient sur cette case, ou CAMP_AUCUN quand la case est vide.
func camp_sur(case_visee: Vector2i) -> int:
	var unite: Variant = unite_sur(case_visee)
	return camp_de(unite) if unite != null else CAMP_AUCUN


## Cette case arrête-t-elle un déplacement, AU SENS STRICT : un mur, quelqu'un qui s'y tient, ou ce que
## l'appelant ajoute (`bloquees_en_plus`).
## C'est la question SANS LES ALLIÉS : un déplacement peut franchir la case d'un allié (règle 1, en tête
## de ce fichier), et c'est `cases_accessibles` qui sait le faire — pas cette fonction, qui sert à lire
## un plateau, pas à le parcourir.
##
## La case de DÉPART n'y est jamais soumise : celui qui se déplace occupe la sienne.
func est_bloquee(case_visee: Vector2i, bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]) -> bool:
	return est_obstacle(case_visee) or est_occupee(case_visee) or bloquees_en_plus.has(case_visee)


## Cette position est-elle tenable pour un corps de cette taille ? Toutes ses cases doivent être sur le
## plateau, hors des murs et hors de `bloquees_en_plus`, et libres — sauf celles du meneur lui-même, qui
## s'y tient déjà (voir `_peut_occuper`, qui connaît toutes les règles).
##
## C'est la question qu'un DÉPLOIEMENT pose avant d'y poser quelqu'un (voir DeploiementTactique), et
## qu'un écran pose pour montrer où l'on peut se mettre. Elle ne dit rien de plus que `_peut_occuper`.
func est_libre_pour(
	origine: Vector2i,
	taille: Vector2i = Vector2i.ONE,
	meneur: Variant = null,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> bool:
	return _peut_occuper(origine, taille, meneur, bloquees_en_plus, false)


## Cette place est-elle libre, pour un corps de cette taille ? Toutes ses cases sur le plateau, hors des
## murs, hors de `bloquees_en_plus`, et sans personne dessus — et c'est tout.
##
## Elle ne parle pas du TERRAIN, et c'est tout son intérêt : « cette place est-elle libre » est une
## question de PLACE. Un appelant qui n'a pas encore posé son corps (un déploiement) ne peut pas obtenir
## la réponse du terrain — le plateau ne connaît la classe et la race d'un corps qu'à sa POSE — : c'est
## la pose qui jugera le reste. `est_libre_pour` répond à la question COMPLÈTE, terrain compris.
func est_place_libre(
	origine: Vector2i,
	taille: Vector2i = Vector2i.ONE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> bool:
	if not est_dans_la_carte_du_corps(origine, taille):
		return false
	for cellule in cellules_du_corps(origine, taille):
		if est_bloquee(cellule, bloquees_en_plus):
			return false
	return true


## LES CASES D'UN CORPS posé à cette origine : le rectangle `taille` à partir de `origine`, qui est son coin
## haut-gauche. C'est la seule définition d'un corps sur ce plateau — tout le reste s'en déduit.
func cellules_du_corps(origine: Vector2i, taille: Vector2i = Vector2i.ONE) -> Array[Vector2i]:
	var cellules: Array[Vector2i] = []
	for y in range(maxi(1, taille.y)):
		for x in range(maxi(1, taille.x)):
			cellules.append(origine + Vector2i(x, y))
	return cellules


## ==============================================================================
## POSER ET RETIRER LES CORPS
## ==============================================================================

## Pose une unité sur le plateau : `origine` est la case de son coin haut-gauche, `taille` le rectangle
## qu'elle occupe (voir `GameConstants.cases_du_gabarit`), `camp` la valeur qui décide QUI la traverse
## (règle 1) — deux unités du même camp sont alliées, un camp à CAMP_AUCUN n'est l'allié de personne.
##
## Rend faux quand le corps ne tient pas sur le plateau : l'unité n'est alors PAS posée. Le plateau ne
## crie pas, il refuse — c'est à l'appelant de dire que quelque chose ne va pas.
##
## `classe` et `race` servent aux terrains qui ne se franchissent pas par tout le monde. Elles se rangent
## sur le corps comme le camp et la taille, et pour la même raison : le plateau refuse de connaître les
## fiches (voir `ReglesTactiques`, qui traduit une fiche en cases et en points de mouvement). Le DÉFAUT
## est le monstre anonyme, celui de `FicheEntite` : un corps qu'on n'a pas décrit ne franchit donc pas un
## bois réservé aux elfes — le silence ne vaut pas permission.
func poser(
	unite: Variant,
	origine: Vector2i,
	camp: int = CAMP_AUCUN,
	taille: Vector2i = Vector2i.ONE,
	classe: GameConstants.Classes = GameConstants.Classes.MONSTRE,
	race: GameConstants.Races = GameConstants.Races.MONSTRE
) -> bool:
	if unite == null or not est_dans_la_carte_du_corps(origine, taille):
		return false
	# « GISANT » NAÎT À FAUX : c'est l'écran qui le posera (voir `laisser_le_corps`). Le silence vaut
	# « debout », comme partout dans ce projet.
	var corps := {
		"origine": origine,
		"taille": Vector2i(maxi(1, taille.x), maxi(1, taille.y)),
		"camp": camp,
		"gisant": false,
		# Qui peut passer par là : les deux énumérés du projet, tels que l'appelant les a lus sur sa fiche.
		"classe": classe,
		"race": race,
	}
	_corps[unite] = corps
	for cellule in cellules_du_corps(origine, corps["taille"]):
		occupants[cellule] = unite
	return true


## Retire une unité du plateau, avec TOUT son corps.
func retirer(unite: Variant) -> void:
	if not _corps.has(unite):
		return
	for cellule in cellules_de(unite):
		occupants.erase(cellule)
	_corps.erase(unite)


## Libère la case qu'on lui donne, en retirant le corps ENTIER qui la couvre : un corps ne se retire pas à
## moitié, et une case ne se libère pas sous les pieds de quelqu'un.
func liberer(case_visee: Vector2i) -> void:
	var unite: Variant = unite_sur(case_visee)
	if unite != null:
		retirer(unite)


## ==============================================================================
## LES MORTS : UN CORPS GISANT NE FERME PLUS LE PASSAGE
## ==============================================================================

## Les morts sont des gens comme les autres : ils occupent leurs cases, ils ne bloquent plus la route.
## ON FRANCHIT UN GISANT, ON NE S'Y ARRÊTE PAS — c'est la règle de l'allié (règle 1) étendue au camp d'en
## face, et elle est ici parce qu'elle ne parle que de CASES.
##
## Le corps reste donc POSÉ, lisible et ciblable (`unite_sur`, `camp_sur`, `cellules_de`) : un allié mort
## doit rester pour qu'on le ressuscite en combat, un ennemi mort pour un pouvoir qui le relèvera
## (`cible_les_morts`). La case reste interdite à l'ARRÊT (`est_libre_pour` dit toujours faux) : deux
## corps ne se superposent pas (règle 2), ce qui garde une résurrection POSABLE sur son cadavre.
##
## Le franchissement vaut aussi pour un GRAND CORPS : la règle 2 parle des VIVANTS qui tiennent leur case,
## pas des morts.
##
## C'est un ÉTAT DU PLATEAU, pas de la fiche : « gisant » est un fait de CASES, comme l'origine, la taille
## et le camp. C'est l'écran qui le pose en grisant le pion (`CombatTactique._laisser_le_corps`) et qui le
## retire en le relevant.
func laisser_le_corps(unite: Variant) -> void:
	if _corps.has(unite):
		_corps[unite]["gisant"] = true


## Le mort se relève : sa case redevient, pour les AUTRES, ce qu'elle était avant sa chute. Sans cet appel,
## un revenant resterait franchissable par ses adversaires — l'écran qui relève un corps
## (`CombatTactique._reprendre_le_corps`) appelle donc les deux fonctions.
func reprendre_le_corps(unite: Variant) -> void:
	if _corps.has(unite):
		_corps[unite]["gisant"] = false


## Cette unité est-elle GISANTE (tombée sur sa case, voir `laisser_le_corps`) ? Faux pour qui n'est pas posé.
func est_gisant(unite: Variant) -> bool:
	return _corps.has(unite) and bool(_corps[unite]["gisant"])


## Un corps gisant se tient-il sur cette case ? — la question que le parcours se pose, case par case.
func est_gisant_sur(case_visee: Vector2i) -> bool:
	return est_gisant(unite_sur(case_visee))


## Cette unité est-elle posée sur le plateau ?
func est_posee(unite: Variant) -> bool:
	return unite != null and _corps.has(unite)


## Toutes les unités posées sur le plateau, dans l'ordre de leur pose : les clés de `_corps`,
## donc UN corps par pion (les réserves d'un groupe ne sont jamais posées). C'est la liste que
## l'IA et le ciblage doivent lire au lieu de balayer tous les membres d'un groupe.
func unites_posees() -> Array:
	var posees: Array = []
	for unite in _corps:
		posees.append(unite)
	return posees


## L'ORIGINE d'une unité (le coin haut-gauche de son corps), ou `Vector2i(-1, -1)` si elle n'est pas posée.
func origine_de(unite: Variant) -> Vector2i:
	if not _corps.has(unite):
		return Vector2i(-1, -1)
	return _corps[unite]["origine"]


## LA TAILLE d'une unité, en cases — `Vector2i.ONE` pour qui n'est pas posé (une créature d'une case est le
## cas ordinaire, et le silence vaut ce cas-là).
func taille_de(unite: Variant) -> Vector2i:
	if not _corps.has(unite):
		return Vector2i.ONE
	return _corps[unite]["taille"]


## LE CAMP d'une unité — CAMP_AUCUN pour qui n'est pas posé.
func camp_de(unite: Variant) -> int:
	if not _corps.has(unite):
		return CAMP_AUCUN
	return _corps[unite]["camp"]


## La CLASSE de ce corps, telle qu'on l'a POSÉE (voir `poser`) : c'est elle que lit un terrain qui n'ouvre
## ses cases qu'à certaines classes. Un corps non posé — ou dont l'appelant n'a rien déclaré — vaut le
## monstre anonyme, et ne franchit donc rien de réservé.
func classe_de(unite: Variant) -> int:
	if not _corps.has(unite):
		return GameConstants.Classes.MONSTRE
	return _corps[unite]["classe"]


## LA RACE DE CE CORPS, même règle et même silence que la classe.
func race_de(unite: Variant) -> int:
	if not _corps.has(unite):
		return GameConstants.Races.MONSTRE
	return _corps[unite]["race"]


## Toutes les cases que cette unité occupe (vide si elle n'est pas posée).
func cellules_de(unite: Variant) -> Array[Vector2i]:
	if not _corps.has(unite):
		return [] as Array[Vector2i]
	return cellules_du_corps(origine_de(unite), taille_de(unite))


## ==============================================================================
## LES DISTANCES
## ==============================================================================

## La DISTANCE CARRÉE : une diagonale vaut 1,5 case, arrondie vers le bas.
##
## Formule : maxi(dx, dy) + mini(dx, dy) / 2 — le plus grand écart fait les PAS, le plus petit les
## DIAGONALES, ce que la division entière rend exactement : (1,1) = 1, (2,2) = 3, (3,3) = 4, (4,4) = 6.
##
## STATIQUE parce que les formes en diagonale du mode carré l'appellent sans avoir de plateau sous la
## main (voir `ReglesTactiques.cases_d_une_forme`). La distance d'un plateau se demande à l'instance
## (`distance`), qui choisit la règle de SA géométrie.
static func distance_carree(case_a: Vector2i, case_b: Vector2i) -> int:
	var ecart_x := absi(case_a.x - case_b.x)
	var ecart_y := absi(case_a.y - case_b.y)
	return maxi(ecart_x, ecart_y) + mini(ecart_x, ecart_y) / 2


## La distance entre deux cases sur CE plateau : la distance carrée d'hier, ou la distance
## hexagonale (nombre d'anneaux à parcourir, formule cubique) quand la grille est hexagonale.
func distance(case_a: Vector2i, case_b: Vector2i) -> int:
	if not est_hexagonale():
		return distance_carree(case_a, case_b)
	return distance_hexagonale(case_a, case_b)


## La distance entre deux cases d'une grille hexagonale, en hexagones (0 pour la même case, 1
## pour chacune des six voisines). Formule cubique : (|dq| + |dr| + |dq + dr|) / 2.
static func distance_hexagonale(case_a: Vector2i, case_b: Vector2i) -> int:
	var a := _axial_de(case_a)
	var b := _axial_de(case_b)
	var dq := a.x - b.x
	var dr := a.y - b.y
	return (absi(dq) + absi(dr) + absi(dq + dr)) / 2


## Offset (colonne, rangée) → axial (q, r), pour la grille hexagonale odd-r (les rangées impaires
## sont décalées d'une demi-case vers la droite).
static func _axial_de(case_visee: Vector2i) -> Vector2i:
	var impair := posmod(case_visee.y, 2)
	return Vector2i(case_visee.x - (case_visee.y - impair) / 2, case_visee.y)


## Axial (q, r) → offset (colonne, rangée), l'inverse de `_axial_de`.
static func _offset_de(axial: Vector2i) -> Vector2i:
	var impair := posmod(axial.y, 2)
	return Vector2i(axial.x + (axial.y - impair) / 2, axial.y)


## La voisine d'une case hexagonale dans une de ses six directions (0..5, voir
## `HEX_DIRECTIONS_AXIAL`). L'offset alterne selon la parité de la rangée : le calcul passe par
## l'axial pour que les six voisines soient toujours justes.
func hex_voisine(case_visee: Vector2i, direction: int) -> Vector2i:
	var axiale := _axial_de(case_visee)
	var pas: Vector2i = HEX_DIRECTIONS_AXIAL[posmod(direction, HEX_DIRECTIONS_AXIAL.size())]
	return _offset_de(axiale + pas)


## Avance de `pas` pas sur la grille hexagonale, dans la direction donnée (0..5).
func hex_avancer(depart: Vector2i, direction: int, pas: int) -> Vector2i:
	var axiale := _axial_de(depart)
	var delta: Vector2i = HEX_DIRECTIONS_AXIAL[posmod(direction, HEX_DIRECTIONS_AXIAL.size())]
	return _offset_de(axiale + delta * pas)


## La direction hexagonale (0..5) qui va de `lanceur` vers `origine` — ou celle de `direction_imposee`
## (un vecteur de grille comme les huit directions du mur) quand elle est fournie. Sert aux formes
## directionnelles (ligne, cône, blast, mur).
func hex_direction_vers(
	lanceur: Vector2i, origine: Vector2i, direction_imposee: Vector2i = Vector2i.ZERO
) -> int:
	var cible: Vector2 = (
		Vector2(direction_imposee) if direction_imposee != Vector2i.ZERO
		else centre_en_pixels(origine) - centre_en_pixels(lanceur)
	)
	if cible == Vector2.ZERO:
		return 0
	var meilleure := 0
	var meilleur_score := -INF
	for direction in range(HEX_DIRECTIONS_AXIAL.size()):
		var vecteur := centre_en_pixels(hex_voisine(lanceur, direction)) - centre_en_pixels(lanceur)
		if vecteur == Vector2.ZERO:
			continue
		var score := cible.normalized().dot(vecteur.normalized())
		if score > meilleur_score:
			meilleur_score = score
			meilleure = direction
	return meilleure


## Les voisines d'une case selon la géométrie : les huit directions carrées, ou les six
## directions hexagonales. Ordre fixe et reproductible dans les deux cas.
func voisines_de(case_visee: Vector2i) -> Array[Vector2i]:
	var voisines: Array[Vector2i] = []
	if est_hexagonale():
		for direction in range(HEX_DIRECTIONS_AXIAL.size()):
			voisines.append(hex_voisine(case_visee, direction))
		return voisines
	for direction in DIRECTIONS:
		voisines.append(case_visee + direction)
	return voisines


## La distance entre deux CORPS : celle de leurs cases les plus proches.
##
## C'est la distance qui compte en combat, et la seule qui rende justice aux grands gabarits : un géant de
## 2×2 posé en (0, 0) est à UNE case de (2, 0), pas à deux. Tout ce qui se mesure entre créatures (une
## portée d'attaque, un rapprochement d'IA) passe donc par ici.
func distance_des_corps(
	origine_a: Vector2i,
	taille_a: Vector2i,
	origine_b: Vector2i,
	taille_b: Vector2i
) -> int:
	var plus_courte: int = -1
	for cellule_a in cellules_du_corps(origine_a, taille_a):
		for cellule_b in cellules_du_corps(origine_b, taille_b):
			var ecart := distance(cellule_a, cellule_b)
			if plus_courte < 0 or ecart < plus_courte:
				plus_courte = ecart
	return maxi(0, plus_courte)


## Les cases à portée d'une attaque DEPUIS UNE CASE : tout ce qui est à `portee_min` au moins et
## `portee_max` au plus, en distance de plateau.
##
## Les MURS n'y sont pas regardés : une portée n'est pas un chemin.
##
## `portee_min` à 0 (le défaut, « je ne dis rien ») comprend la case où l'on se tient : c'est ainsi
## qu'un pouvoir qui se prend soi-même trouve sa cible.
func cases_a_portee(depart: Vector2i, portee_min: int = 0, portee_max: int = 0) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if portee_max < 0:
		return cases
	for y in range(hauteur):
		for x in range(largeur):
			var case_visee := Vector2i(x, y)
			var ecart := distance(depart, case_visee)
			if ecart >= portee_min and ecart <= portee_max:
				cases.append(case_visee)
	return cases


## Tout ce qu'une créature peut atteindre, depuis N'IMPORTE LAQUELLE de ses cases : l'union des portées
## de chacune. C'est ce qu'un écran surligne quand on choisit une cible, et ce qui fait qu'un géant de 2×2
## frappe plus loin qu'un humain sans qu'aucune règle de portée ait à le dire.
func cellules_a_portee(unite: Variant, portee_min: int = 1, portee_max: int = 1) -> Array[Vector2i]:
	var atteignables: Array[Vector2i] = []
	var vues: Dictionary = {}
	var mes_cases := cellules_de(unite)
	for cellule in mes_cases:
		for case_visee in cases_a_portee(cellule, portee_min, portee_max):
			# À PORTÉE 1 OU PLUS, ON NE SE VISE PAS SOI-MÊME : les cases du corps sont à 0 d'elles-mêmes,
			# mais aussi à 1 les unes des autres — sans cette ligne, un géant se tiendrait à portée de sa
			# propre épaule. À PORTÉE 0, elles restent (la règle du zéro).
			if portee_min >= 1 and mes_cases.has(case_visee):
				continue
			if not vues.has(case_visee):
				vues[case_visee] = true
				atteignables.append(case_visee)
	return atteignables


## ==============================================================================
## LE DÉPLACEMENT : OÙ PEUT-ON ALLER, ET PAR OÙ
## ==============================================================================

## Les positions ATTEIGNABLES depuis `depart` avec `points_de_mouvement` à dépenser, et ce que chacune
## COÛTE.
##
## Rend un dictionnaire `Vector2i` → float (le coût DÉPENSÉ pour y arriver : 0 pour la position de départ,
## qui est toujours du résultat). Ce sont des positions d'ORIGINE : pour un corps de 2×2, la clé est la case
## de son coin haut-gauche, et le résultat ne contient que celles où le corps tient ENTIER. Le prix rendu
## est ARRONDI VERS LE BAS, comme le budget : ce sont des POINTS DE MOUVEMENT, pas des demi-cases.
##
## `meneur` est l'unité qui se déplace, telle qu'elle est POSÉE sur le plateau (origine, taille et camp s'y
## lisent) : le plateau s'en sert pour traverser ses alliés (règle 1) et se reconnaître sur sa propre case
## de départ. `null` (le défaut) veut dire « un inconnu d'une case et sans camp » : il ne traverse personne.
##
## C'est un DIJKSTRA, pas un parcours en largeur : une case peut coûter plus d'un point (un terrain
## difficile, `couts`), et le chemin le moins cher n'est alors pas le plus court en nombre de pas.
## L'exactitude tient à ce qu'on REVIENT sur une case déjà atteinte quand on y arrive moins cher (la
## condition `atteintes[voisine] <= cout`) ; sortir la case la moins chère en premier n'est là que pour
## écourter le travail.
##
## `points_de_mouvement` :
##   • 0 — on ne bouge pas : seule la position de départ est rendue ;
##   • SANS_LIMITE (ou tout nombre négatif) — aucune limite : on rend tout ce qui est accessible ;
##   • n — on ne dépense pas plus de n points, et n peut valoir une demi-case (1,5).
func cases_accessibles(
	depart: Vector2i,
	points_de_mouvement: float = SANS_LIMITE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i],
	meneur: Variant = null
) -> Dictionary:
	var passage := _explorer(depart, points_de_mouvement, bloquees_en_plus, meneur)
	var taille := taille_de(meneur)
	var arrets: Dictionary = {}
	for position in passage:
		# LE FILTRE DE LA FIN : une position TRAVERSÉE n'est pas une position où l'on s'arrête. C'est ce qui
		# fait qu'on se glisse sur la case d'un allié sans pouvoir y finir son tour.
		if _peut_occuper(position, taille, meneur, bloquees_en_plus, false):
			# ON REDIT LE PRIX EN POINTS DE MOUVEMENT, PAS EN UNITÉS DOUBLÉES : la table qui sort d'ici est
			# publique, et personne n'a à connaître la façon dont le chemin compte ses diagonales.
			arrets[position] = floor(float(passage[position]) / 2.0)
	return arrets


## Où le corps ARRIVE quand on clique une case de sa zone.
##
## Un corps d'UNE case rend la case cliquée : c'est le cas de tous les héros. Un corps de PLUSIEURS cases
## occupe tout un BLOC : sa zone est celle des blocs qu'il peut occuper, et le joueur clique naturellement
## le bloc, pas le coin haut-gauche qui le représente. On cherche donc l'arrêt LE MOINS CHER dont le corps
## couvre la case cliquée — le prix vient de `cases_accessibles`, et l'ordre de parcours n'y change rien
## puisqu'on COMPARE. Rend (-1, -1) quand aucun arrêt ne couvre cette case : ce n'est pas un déplacement.
func arrivee_pour_case(case_visee: Vector2i, arrets: Dictionary, meneur: Variant = null) -> Vector2i:
	var taille := taille_de(meneur)
	var meilleure := Vector2i(-1, -1)
	var meilleur_prix: float = -1.0
	for arret: Vector2i in arrets:
		if not cellules_du_corps(arret, taille).has(case_visee):
			continue
		var prix := float(arrets[arret])
		if meilleur_prix < 0.0 or prix < meilleur_prix:
			meilleur_prix = prix
			meilleure = arret
	return meilleure


## Le parcours BRUT : toutes les positions qu'on peut ATTEINDRE, y compris celles où l'on ne fait que passer
## (la case d'un allié).
##
## Il est séparé de `cases_accessibles` pour le chemin, et pour lui seul : un chemin vers plus loin doit
## pouvoir désigner la case d'un allié comme une ÉTAPE, alors qu'on n'a pas le droit de s'y arrêter.
## C'est `chemin_vers` qui s'en sert — et il vérifie l'arrivée lui-même.
func _explorer(
	depart: Vector2i,
	points_de_mouvement: float,
	bloquees_en_plus: Array[Vector2i],
	meneur: Variant
) -> Dictionary:
	var atteintes: Dictionary = {}
	var taille := taille_de(meneur)
	if not est_dans_la_carte(depart) or not _peut_occuper(depart, taille, meneur, bloquees_en_plus, false):
		return atteintes
	atteintes[depart] = 0
	if points_de_mouvement == 0:
		return atteintes

	var sans_limite: bool = points_de_mouvement < 0
	var a_explorer: Array[Vector2i] = [depart]
	while not a_explorer.is_empty():
		# On sort la position la MOINS chère : c'est le cœur du Dijkstra.
		var meilleure: int = 0
		for i in range(1, a_explorer.size()):
			if float(atteintes[a_explorer[i]]) < float(atteintes[a_explorer[meilleure]]):
				meilleure = i
		var courante: Vector2i = a_explorer[meilleure]
		a_explorer.remove_at(meilleure)

		for voisine in voisines_de(courante):
			# Le PASSAGE est plus permissif que l'arrêt : on franchit un allié, on ne s'y pose pas.
			if not _peut_occuper(voisine, taille, meneur, bloquees_en_plus, true):
				continue
			# ET ON NE COUPE PAS LES COINS (voir _le_coin_est_libre) : le refus se pose ici parce que c'est ici
			# qu'on connaît le DÉPART et le PAS, et pas seulement la case d'arrivée. On AVANCE, donc le pas est
			# `voisine - courante` — la remontée, elle, le passe à l'envers.
			if not _le_coin_est_libre(courante, voisine - courante, taille, meneur, bloquees_en_plus):
				continue
			var cout: float = float(atteintes[courante]) + _cout_d_un_pas(courante, voisine, taille)
			# LE BUDGET AUSSI EST DOUBLÉ : les coûts circulent en unités doublées (voir _cout_d_un_pas), donc
			# les points de mouvement se comparent au double de ce que le joueur a. Zéro reste zéro, et
			# SANS_LIMITE (-1) reste négatif.
			# TOLÉRANCE DU DEMI-POINT : une diagonale vaut 1,5 et l'arrondi se fait vers le BAS, donc le prix
			# juste est payable avec le point entier en dessous. Un pas diagonal (3 unités = 1,5) se paie avec
			# UN point, deux pas diagonaux (6 = 3) avec DEUX — l'alternance « la première vaut 1 et la
			# deuxième vaut 2 ». Sans ce +1, une distance de 3,5 serait refusée avec 3 points.
			if not sans_limite and cout > points_de_mouvement * 2 + 1:
				continue
			if atteintes.has(voisine) and float(atteintes[voisine]) <= cout:
				continue
			atteintes[voisine] = cout
			a_explorer.append(voisine)

	return atteintes


## Le CHEMIN vers `arrivee`, du DÉPART (premier élément) à l'arrivée (dernier), ou un tableau vide quand on
## ne peut pas y aller (trop loin, mur, case prise, corps trop large pour le passage).
##
## `points_de_mouvement` vaut SANS_LIMITE par défaut : le chemin le plus court, sans se demander s'il est
## payable. Un appelant qui veut « ce qu'il peut atteindre CE tour-ci » passe ses points.
func chemin_vers(
	depart: Vector2i,
	arrivee: Vector2i,
	points_de_mouvement: float = SANS_LIMITE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i],
	meneur: Variant = null
) -> Array[Vector2i]:
	var vide: Array[Vector2i] = []
	var taille := taille_de(meneur)
	# LE PARCOURS BRUT, ET NON LES ARRÊTS : un chemin peut TRAVERSER la case d'un allié, il lui faut donc
	# pouvoir la désigner comme une étape. Seule l'ARRIVÉE doit être une position où l'on s'arrête.
	var atteintes := _explorer(depart, points_de_mouvement, bloquees_en_plus, meneur)
	if not atteintes.has(arrivee):
		return vide
	if not _peut_occuper(arrivee, taille, meneur, bloquees_en_plus, false):
		return vide

	# On remonte de l'arrivée vers le départ : à chaque pas, la voisine dont le coût plus le prix du pas vaut
	# exactement le nôtre. Remonter marche par marche produit donc le chemin le plus court, à l'envers.
	var chemin: Array[Vector2i] = [arrivee]
	var courante: Vector2i = arrivee
	while courante != depart:
		var precedente := _position_precedente(courante, float(atteintes[courante]), atteintes, taille, meneur, bloquees_en_plus)
		if precedente == courante:
			return vide
		courante = precedente
		chemin.push_front(courante)
	return chemin


## Ce que coûte un chemin : la somme du prix des cases ENTRÉES. La position de départ ne coûte rien — on y
## était déjà. `taille` est celle du corps qui marche : un corps de 2×2 paie les cases qu'il gagne, pas
## celles qu'il occupait déjà.
func cout_du_chemin(chemin: Array[Vector2i], taille: Vector2i = Vector2i.ONE) -> float:
	var total: float = 0.0
	for i in range(1, chemin.size()):
		total += _cout_d_un_pas(chemin[i - 1], chemin[i], taille)
	# ET ON REDEVIENT DES POINTS DE MOUVEMENT : le total est en unités doublées (voir _cout_d_un_pas), et
	# l'arrondi vers le bas se fait ici — pas à chaque pas, ce qui aurait compté 1 puis 1 au lieu de 1 puis 2.
	# `floor` est écrit parce que les prix sont flottants : le budget, lui, n'accordera jamais qu'un point.
	return floor(total / 2.0)


## ==============================================================================
## CASES ET PIXELS : LE SEUL ENDROIT QUI CONNAÎT L'ÉCHELLE
## ==============================================================================

## Le CENTRE d'une case, en pixels — le point où se pose l'image d'une créature d'une case.
##
## L'échelle est celle du projet (GameConstants.PIXELS_PAR_CASE), lue et jamais recopiée : les deux sens
## de la conversion suivent si elle change.
func centre_en_pixels(case_visee: Vector2i) -> Vector2:
	if est_hexagonale():
		var rayon := _rayon_hexagonal()
		var impair := posmod(case_visee.y, 2)
		return Vector2(
			(float(case_visee.x) + 0.5 + 0.5 * float(impair)) * GameConstants.PIXELS_PAR_CASE,
			(1.0 + 1.5 * float(case_visee.y)) * rayon
		)
	return (Vector2(case_visee) + Vector2(0.5, 0.5)) * GameConstants.PIXELS_PAR_CASE


## Le centre d'un CORPS de cette taille posé à cette origine : le milieu de son rectangle (ou la
## moyenne des centres de ses hexagones en grille hexagonale). C'est là qu'une image de 2×2 se pose
## pour couvrir ses quatre cases.
func centre_du_corps_en_pixels(origine: Vector2i, taille: Vector2i = Vector2i.ONE) -> Vector2:
	if est_hexagonale():
		var cellules := cellules_du_corps(origine, taille)
		if cellules.is_empty():
			return centre_en_pixels(origine)
		var somme := Vector2.ZERO
		for cellule in cellules:
			somme += centre_en_pixels(cellule)
		return somme / float(cellules.size())
	var demi := Vector2(maxi(1, taille.x), maxi(1, taille.y)) * 0.5
	return (Vector2(origine) + demi) * GameConstants.PIXELS_PAR_CASE


## La case sous un point, en pixels.
func case_de_pixels(pixels: Vector2) -> Vector2i:
	if not est_hexagonale():
		return Vector2i((pixels / GameConstants.PIXELS_PAR_CASE).floor())
	# Pointy-top odd-r : on retire le centre de la case (0, 0) — (0.5 * largeur, rayon) — puis on
	# passe en coordonnées axiales fractionnaires et on arrondit au cube le plus proche.
	var rayon := _rayon_hexagonal()
	var largeur_hex := GameConstants.PIXELS_PAR_CASE
	var local := pixels - Vector2(0.5 * largeur_hex, rayon)
	var qf := local.x / largeur_hex - local.y / (3.0 * rayon)
	var rf := local.y / (1.5 * rayon)
	var x := qf
	var z := rf
	var y := -x - z
	var rx := roundi(x)
	var ry := roundi(y)
	var rz := roundi(z)
	var dx := absf(rx - x)
	var dy := absf(ry - y)
	var dz := absf(rz - z)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return _offset_de(Vector2i(rx, rz))


## Le polygone (six sommets) d'une case hexagonale, dans le repère de la carte. Vide pour une
## grille carrée : l'appelant dessine alors son rectangle habituel.
func polygone_de_case(case_visee: Vector2i) -> PackedVector2Array:
	var sommets := PackedVector2Array()
	if not est_hexagonale():
		return sommets
	var centre := centre_en_pixels(case_visee)
	var rayon := _rayon_hexagonal()
	for i in range(6):
		var angle := -PI / 2.0 + float(i) * PI / 3.0
		sommets.append(centre + Vector2(cos(angle), sin(angle)) * rayon)
	return sommets


## La taille du plateau en pixels, pour centrer la carte et calculer son défilement.
func taille_en_pixels() -> Vector2:
	if not est_hexagonale():
		return Vector2(largeur, hauteur) * GameConstants.PIXELS_PAR_CASE
	if largeur <= 0 or hauteur <= 0:
		return Vector2.ZERO
	var rayon := _rayon_hexagonal()
	return Vector2(
		(float(largeur) + 0.5) * GameConstants.PIXELS_PAR_CASE,
		(float(hauteur - 1) * 1.5 + 2.0) * rayon
	)


## Le rayon d'un hexagone pointy-top : sa largeur vaut `PIXELS_PAR_CASE` (sqrt(3) × rayon).
func _rayon_hexagonal() -> float:
	return GameConstants.PIXELS_PAR_CASE / RACINE_CARREE_DE_3


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## Cette position est-elle tenable ? Toutes les cases du corps doivent être sur le plateau, hors des murs,
## hors de `bloquees_en_plus` — et libres, sauf :
##   • les cases du meneur LUI-MÊME, qui s'y tient déjà (un corps de 2×2 qui avance d'une case recouvre sa
##     propre place, ce n'est pas une superposition) ;
##   • la case d'un ALLIÉ, mais seulement quand on ne fait que PASSER et qu'on tient sur une seule case
##     (règles 1 et 2, en tête de ce fichier).
##
## ON NE COUPE PAS LES COINS : un pas en diagonale passe ENTRE DEUX cases ; si les deux sont barrées, le pas
## est refusé — d'où le `or`, « entre deux obstacles » étant pris au pied de la lettre. Seuls les corps d'UNE
## case sont concernés : un 2×2 qui couperait un coin occuperait le mur, et `_peut_occuper` le refuse déjà en
## vérifiant son EMPREINTE entière.
##
## Le contrat est « le pas PART DE `depuis` ET VA VERS `depuis + pas` » : dans la REMONTÉE du chemin, on
## remonte de `courante` vers `courante + direction`, donc le pas vaut −direction — passer `direction`
## testerait les deux mauvaises cases et refuserait des pas légitimes.
##
## Une seule règle, deux appelants : `_explorer` la pose quand il avance, `_position_precedente` quand il
## remonte le chemin.
func _le_coin_est_libre(
	depuis: Vector2i,
	pas: Vector2i,
	taille: Vector2i,
	meneur: Variant,
	bloquees_en_plus: Array[Vector2i]
) -> bool:
	# En hexagone, deux voisines partagent une arête : il n'y a pas de coin à couper.
	if est_hexagonale():
		return true
	if pas.x == 0 or pas.y == 0:
		return true
	if taille.x > 1 or taille.y > 1:
		return true
	var cote_horizontal := depuis + Vector2i(pas.x, 0)
	var cote_vertical := depuis + Vector2i(0, pas.y)
	return (
		_peut_occuper(cote_horizontal, taille, meneur, bloquees_en_plus, true)
		or _peut_occuper(cote_vertical, taille, meneur, bloquees_en_plus, true)
	)


func _peut_occuper(
	origine: Vector2i,
	taille: Vector2i,
	meneur: Variant,
	bloquees_en_plus: Array[Vector2i],
	pour_passage: bool
) -> bool:
	if not est_dans_la_carte_du_corps(origine, taille):
		return false
	var mes_cases := cellules_de(meneur)
	var mon_camp := camp_de(meneur)
	for cellule in cellules_du_corps(origine, taille):
		if est_obstacle(cellule) or bloquees_en_plus.has(cellule):
			return false
		# ET LE TERRAIN PEUT REFUSER AUSSI : la vérification est ici, avec celle des murs, parce que c'est ici
		# que se décide TOUT franchissement — le corps entier, case par case —, qu'on passe (règle 1) ou qu'on
		# s'arrête. Un bois interdit aux gobelins se contourne donc, et le chemin ne le traverse pas plus que
		# la zone bleue ne l'inclut.
		if not terrain_laisse_passer(cellule, meneur):
			return false
		if mes_cases.has(cellule) or not est_occupee(cellule):
			continue
		if not pour_passage:
			return false
		# UN CORPS GISANT NE FERME PLUS LE PASSAGE : on le franchit, quel que soit son CAMP et quelle que soit
		# la TAILLE de celui qui passe (voir le bloc « LES MORTS » plus haut). La vérification vient AVANT les
		# deux refus qui suivent, sinon le cadavre d'un ennemi resterait un mur et celui d'un allié refermerait
		# le passage aux grands. S'arrêter sur un mort reste impossible : c'est la ligne du dessus qui le dit.
		if est_gisant_sur(cellule):
			continue
		if taille != Vector2i.ONE:
			return false
		if mon_camp == CAMP_AUCUN or camp_sur(cellule) != mon_camp:
			return false
	return true


## Le prix d'un pas : ce que le SOL coûte au corps qui avance. Pour une créature d'une case, c'est le prix de
## la case où elle entre — et pour un corps de 2×2 ou de 3×3, le prix de la PLUS CHÈRE des cases qu'il
## ajoute : le prix d'un pas ne dépend donc jamais de la taille du corps.
##
## Le prix réel d'un chemin, dans l'unité du déplacement : un pas droit vaut 2, une diagonale 3. C'est la
## même fonction de pas que le Dijkstra (voir `_explorer`), donc le prix payé et la zone atteignable parlent
## la même langue. ON PART DE L'INDICE 1 : le premier élément d'un chemin est la case de DÉPART.
func prix_du_chemin(chemin: Array[Vector2i], meneur: Variant = null) -> float:
	var taille := taille_de(meneur)
	var total := 0.0
	for i in range(1, chemin.size()):
		total += _cout_d_un_pas(chemin[i - 1], chemin[i], taille)
	return total


func _cout_d_un_pas(ancienne: Vector2i, nouvelle: Vector2i, taille: Vector2i) -> float:
	var deja_occupées := cellules_du_corps(ancienne, taille)
	# LE TERRAIN LE PLUS CHER QUE LE CORPS AJOUTE DÉCIDE, ET NON LA SOMME DE CE QU'IL AJOUTE : la somme ferait
	# payer à un 3×3 trois points un pas droit et cinq et demi une diagonale. Le prix d'un pas ne dépend que DU
	# SOL — 1 case, 1,5 en diagonale, le prix de la boue quand on y met les pieds — pour un 1×1 comme pour un
	# 4×4, ce qui rend son sens à `vitesse_cases` : six cases veulent dire six cases. Le corps recouvre
	# toujours sa propre place en marchant (voir _peut_occuper) ; il ne la paie plus plusieurs fois parce
	# qu'il est large. Le prix du sol est un FLOTTANT : un bourbier peut valoir une case et demie, et le pas se
	# paie alors 3 demi-cases — une diagonale sur sol ordinaire.
	var pire_du_terrain: float = COUT_PAR_DEFAUT
	for cellule in cellules_du_corps(nouvelle, taille):
		if not deja_occupées.has(cellule):
			pire_du_terrain = maxf(pire_du_terrain, cout_de(cellule))
	# UNE DIAGONALE COÛTE UNE CASE ET DEMIE, ET C'EST ICI QUE ÇA SE PAIE : sans cela la zone bleue et les
	# portées ne parlaient plus de la même longueur.
	#
	# ON COMPTE EN UNITÉS DOUBLÉES, ET LA RAISON EST ARITHMÉTIQUE : un pas droit vaut 2, une diagonale 3, et
	# l'on divise par deux à la sortie. Comme les deux coûts sont ENTIERS, le budget, le prix d'un chemin et
	# la comparaison des cases atteignables restent des entiers — sans flottant ni arrondi de machine dans une
	# boucle de chemin. Et `floor(total / 2)` redonne EXACTEMENT l'alternance 1-2-1-2, quels que soient les
	# nombres de pas.
	var double_du_terrain := pire_du_terrain * 2.0
	# En hexagone, toutes les voisines sont à un pas : pas de supplément diagonale.
	if not est_hexagonale() and ancienne.x != nouvelle.x and ancienne.y != nouvelle.y:
		return double_du_terrain + 1.0
	return double_du_terrain


## La voisine par laquelle on est arrivé le moins cher sur `courante`. Rend `courante` elle-même quand il n'y
## en a aucune : c'est impossible sur un résultat de Dijkstra, et l'appelant s'en sert comme d'un aveu.
func _position_precedente(
	courante: Vector2i,
	cout_atteint: float,
	atteintes: Dictionary,
	taille: Vector2i,
	meneur: Variant = null,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> Vector2i:
	for voisine in voisines_de(courante):
		if not atteintes.has(voisine):
			continue
		# LE PAS VA DANS LE SENS INVERSE : on remonte de `courante` vers `voisine`, donc le pas part
		# de `voisine` et vaut `courante − voisine`.
		if not _le_coin_est_libre(voisine, courante - voisine, taille, meneur, bloquees_en_plus):
			continue
		if float(atteintes[voisine]) + _cout_d_un_pas(voisine, courante, taille) == cout_atteint:
			return voisine
	return courante
