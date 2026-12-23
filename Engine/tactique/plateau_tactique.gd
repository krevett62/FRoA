class_name PlateauTactique
extends RefCounted

## ⭐⭐⭐ LE PLATEAU D'UN COMBAT TACTIQUE (chantier du 13 déc. 2026).
##
## L'auteur a rapporté dans le projet une démo de RPG tactique trouvée en accès libre, et sa demande est
## précise : « je parlais bien d'importer le plateau uniquement avec nos règles actuelles ». Ce fichier EST
## ce plateau — une grille de cases et rien d'autre —, écrit pour ce projet et non recopié : la démo (et ses
## fichiers) a vocation à disparaître, elle n'a servi que de référence.
##
## ⚠️⚠️ CE QU'IL NE SAIT PAS, ET C'EST VOLONTAIRE :
##   • ni les fiches, ni les dés, ni les tours, ni les dégâts : AUCUNE de nos règles de combat ;
##   • ce qu'est un « combattant » : `poser()` reçoit n'importe quoi et le rend tel quel (`unite_sur`) ;
##   • il ne DESSINE rien, et n'a besoin d'aucun nœud.
## Un appelant lui pose une seule question — « où peut-on aller en partant de là, avec tant de points de
## mouvement ? » — et c'est tout. La géométrie du plateau est donc ici, et une seule fois.
##
## ⭐ C'EST AUSSI CE QUI LE REND ÉPROUVABLE SEUL (voir Tests/test_plateau_tactique.gd) : une scène de combat
## ne se monte pas dans un arbre de test — elle attend des clics —, un plateau, si.
##
## LES DEUX RÈGLES DE DÉPLACEMENT (demande de l'auteur, 13 déc. 2026) :
##   1. « ON TRAVERSE UN ALLIÉ, PAS UN ENNEMI » : une case tenue par quelqu'un du MÊME CAMP se franchit,
##      mais on ne s'y arrête pas ; une case tenue par un autre camp se contourne. Un combattant sans camp
##      (`CAMP_AUCUN`) ne traverse personne et n'est traversé par personne — c'est le silence, comme partout.
##   2. UN CORPS DE PLUSIEURS CASES NE SE SUPERPOSE À RIEN : seules les créatures d'UNE case peuvent se
##      glisser sur une case alliée. La règle 1 est écrite ainsi parce que la 2 en découle : un corps de 2×2
##      qui passerait par là occuperait la case de son allié, ce qui n'a pas de sens sur un plateau.

## Les huit voisines d'une case : les quatre DROITES, puis les quatre DIAGONALES.
##
## ⭐⭐⭐ HUIT ET NON QUATRE DEPUIS SA DÉCISION DU 15 DÉC. 2026 : « compter les cases en diagonale comme 1.5 case en
## déplacement/range ». La marche ne connaissait que quatre pas, donc AUCUN chemin réel ne contenait de diagonale, et
## le prix des diagonales — écrit juste avant à quatre endroits (_cout_d_un_pas, _explorer, cases_accessibles,
## cout_du_chemin) — était INERTE. ⚠️ Et c'est MESURÉ, pas supposé : les quatre rouges de test_plateau_tactique
## étaient identiques AVANT et APRÈS ces quatre edits de coût. Voilà pourquoi ils se résolvent ici, et pas là-bas.
##
## ⚠️ LES DIAGONALES SONT À LA FIN, ET L'ORDRE COMPTE : à coûts égaux, un chemin emprunte la première direction
## rencontrée dans cette table. Les quatre premières n'ont donc pas bougé d'un pouce, et les chemins d'aujourd'hui
## restent les mêmes — c'est ce qui rend cette ouverture ADDITIVE. Le résultat reste REPRODUCTIBLE : un même
## plateau, un même départ, une même arrivée donnent toujours le même chemin.
##
## ⚠️ CE QU'ELLE N'INTERDIT PAS, ET QU'IL FAUT SAVOIR (question posée à l'auteur, non tranchée) : un corps d'UNE
## case peut désormais se glisser en diagonale entre deux cases bloquées — le « corner cutting » des jeux de
## plateau. Un corps de 2×2, lui, NE le peut pas, et sans une ligne de plus : _peut_occuper vérifie l'empreinte
## ENTIÈRE du corps à l'arrivée, donc un 2×2 qui coupe un coin occuperait le mur. C'est exactement le raisonnement
## que l'auteur a écrit lui-même en tête de ce fichier (« un corps de 2×2 qui passerait par là occuperait la case de
## son allié, ce qui n'a pas de sens sur un plateau ») — ici, c'est le MUR qu'il occuperait. Si le passage doit un
## jour être fermé au 1×1 aussi, c'est une condition à ajouter au PAS DIAGONAL, pas une table à rallonger.
const DIRECTIONS: Array[Vector2i] = [
	Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1),
]

## Le prix d'une case que rien ne déclare : on la traverse normalement.
## ⭐⭐⭐⭐⭐ ET C'EST UN FLOTTANT DEPUIS LE 23 DÉC. 2026 (demande de l'auteur : « juste le coût en float pas en int
## (ex cout de 1.5 cases) »). ⚠️⚠️ LA DEMI-CASE N'EST PAS UNE NOUVEAUTÉ ICI, C'ÉTAIT SEULEMENT IMPOSSIBLE À
## ÉCRIRE : une diagonale vaut 1,5 depuis le 15 déc. (« compter les cases en diagonale comme 1.5 case en
## déplacement »), et le prix d'un pas se compte déjà en demi-cases. Un terrain qui annonce 1,5 se paie donc
## exactement comme deux pas en coin, sans qu'aucune règle nouvelle n'ait à l'apprendre.
## ⚠️ La valeur reste entière quand personne ne demande rien, donc rien ne bouge pour tout l'existant.
const COUT_PAR_DEFAUT: float = 1.0

## Un mouvement sans limite de points (« va où tu veux »), pour les questions qui ne parlent pas de tours.
const SANS_LIMITE: float = -1.0

## Le camp de qui n'en a pas : il ne traverse personne, et personne ne le traverse.
const CAMP_AUCUN: int = -1


## La largeur du plateau, en cases.
var largeur: int = 0
## La hauteur du plateau, en cases.
var hauteur: int = 0
## Le prix d'ENTRER dans une case, pour les terrains difficiles : `Vector2i` → float (des demi-cases sont donc
## permises : 1.5). Une case absente (ou écrite à 0) vaut COUT_PAR_DEFAUT — la règle du zéro du projet : 0 veut
## dire « je ne dis rien ».
## ⚠️ UNE CASE QUI PORTE UN TYPE DE TERRAIN N'A PAS BESOIN D'ÊTRE ICI : c'est son type qui annonce son prix, et
## `cout_de` le lui demande (voir `types`, juste en dessous). Ce dictionnaire reste pour un prix écrit À LA MAIN,
## sans type — ce que fait la salle aux piliers.
var couts: Dictionary = {}
## ⭐⭐⭐⭐⭐ LES TYPES DE TERRAIN POSÉS SUR LE PLATEAU (23 déc. 2026) : `Vector2i` → `FicheTypeDeTerrain` — « cette
## case est un marais », avec tout ce que le type porte (son nom, son prix, ses interdits, sa couleur, ses effets).
## Une case sans type n'a pas d'entrée, et c'est le cas ordinaire.
##
## ⚠️⚠️ C'EST LA SEULE CHOSE QUE LE PLATEAU AJOUTE POUR EUX, ET ELLE SUFFIT : `cout_de` y lit le prix,
## `terrain_laisse_passer` y lit les interdits, `cases_de_terrain` y lit ce qu'un dessin doit montrer, et le
## survol y lira le nom. Un appelant qui PEINT une carte n'a donc qu'UNE écriture à faire par case — la sienne —
## au lieu de tenir trois dictionnaires d'accord entre eux.
var types: Dictionary = {}
## Les cases infranchissables — un mur, un rocher, un gouffre : `Vector2i` → true.
var obstacles: Dictionary = {}
## Quelle unité occupe quelle case : `Vector2i` → l'unité que `poser()` a reçue. ⚠️ Le plateau ne la regarde
## JAMAIS : il ne sait pas si c'est un héros, un monstre ou un caillou. Ce qu'il sait d'elle, c'est son
## origine, sa taille et son camp — c'est tout, et c'est dans `_corps`.
var occupants: Dictionary = {}

## Ce que le plateau sait de chaque unité posée : son ORIGINE (la case de son coin haut-gauche), sa TAILLE
## en cases et son CAMP. L'unité elle-même sert de clé — deux créatures identiques restent deux corps.
var _corps: Dictionary = {}


func _init(largeur_voulue: int = 0, hauteur_voulue: int = 0) -> void:
	largeur = maxi(0, largeur_voulue)
	hauteur = maxi(0, hauteur_voulue)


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


## Le prix d'ENTRER dans cette case. Une case que rien ne déclare se traverse normalement, et un prix écrit
## à 0 ou en négatif n'a pas de sens (on ne gagne pas de mouvement en marchant) : il vaut COUT_PAR_DEFAUT.
##
## ⭐⭐⭐⭐⭐ LE TYPE DE TERRAIN PASSE AVANT LE PRIX ÉCRIT À LA MAIN (23 déc. 2026) : c'est ce qui permet à un
## appelant qui PEINT une carte de ne remplir QUE `types` — une case peinte coûte ce que son type annonce, sans
## qu'aucun des deux dictionnaires n'ait à recopier l'autre. Un type qui ne dit rien de son prix (0) laisse la
## case au prix normal, comme s'il n'y était pas.
func cout_de(case_visee: Vector2i) -> float:
	var type_du_sol := terrain_de(case_visee)
	var prix: float = (
		type_du_sol.prix() if type_du_sol != null else float(couts.get(case_visee, COUT_PAR_DEFAUT))
	)
	return maxf(COUT_PAR_DEFAUT, prix)


## LE TYPE DE TERRAIN DE CETTE CASE, ou null quand elle n'en porte aucun — la question qu'un dessin, un survol
## et un effet de case poseront tous les trois, et qui n'a donc qu'un endroit pour être répondue.
func terrain_de(case_visee: Vector2i) -> FicheTypeDeTerrain:
	return types.get(case_visee, null)


## CE TYPE LAISSE-T-IL PASSER CE CORPS ? Vrai pour une case sans type — une case qui ne dit rien n'interdit rien.
##
## ⚠️⚠️ IL LIT LA CLASSE ET LA RACE RANGÉES SUR LE CORPS PAR `poser()`, JAMAIS LA FICHE ELLE-MÊME : le plateau ne
## connaît toujours ni fiche ni créature, c'est sa doctrine écrite en tête de ce fichier — il compare des
## énumérés qu'on lui a donnés, comme il compare des camps. Un corps dont on n'a rien déclaré est un monstre
## anonyme, exactement comme sur `FicheEntite`.
func terrain_laisse_passer(case_visee: Vector2i, unite: Variant = null) -> bool:
	var type_du_sol := terrain_de(case_visee)
	if type_du_sol == null:
		return true
	return type_du_sol.laisse_passer(classe_de(unite), race_de(unite))


## ⭐⭐⭐ LES CASES QU'UN DESSIN DOIT MONTRER : celles qui portent un TYPE de terrain, et celles dont le prix écrit
## à la main dépasse le prix normal. Rendues dans l'ordre de lecture (de haut en bas, de gauche à droite), pour
## qu'un même plateau se dessine toujours pareil.
##
## ⚠️⚠️ ELLE EXISTE POUR QUE L'ÉCRAN N'AIT PAS À CONNAÎTRE LES DEUX DICTIONNAIRES : il parcourait `couts`, et une
## case peinte par son TYPE lui aurait échappé — le marais serait resté invisible, alors que le joueur y paie.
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
## ⚠️ C'EST LA QUESTION SANS LES ALLIÉS : un déplacement peut franchir la case d'un allié (règle 1, en tête
## de ce fichier), et c'est `cases_accessibles` qui sait le faire — pas cette fonction, qui sert à lire un
## plateau, pas à le parcourir.
##
## ⚠️ LA CASE DE DÉPART N'Y EST JAMAIS SOUMISE : celui qui se déplace occupe la sienne, sinon personne ne
## bougerait jamais.
func est_bloquee(case_visee: Vector2i, bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]) -> bool:
	return est_obstacle(case_visee) or est_occupee(case_visee) or bloquees_en_plus.has(case_visee)


## CETTE POSITION EST-ELLE TENABLE pour un corps de cette taille ? Toutes ses cases doivent être sur le
## plateau, hors des murs et hors de `bloquees_en_plus`, et libres — sauf celles du meneur lui-même, qui s'y
## tient déjà (voir `_peut_occuper`, qui connaît toutes les règles).
##
## ⭐ C'EST LA QUESTION QU'UN DÉPLOIEMENT POSE avant d'y poser quelqu'un (voir DeploiementTactique), et que
## posera aussi un écran qui montre où l'on peut se mettre. Elle ne dit rien de plus que `_peut_occuper` :
## elle le dit tout haut.
func est_libre_pour(
	origine: Vector2i,
	taille: Vector2i = Vector2i.ONE,
	meneur: Variant = null,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i]
) -> bool:
	return _peut_occuper(origine, taille, meneur, bloquees_en_plus, false)


## ⭐⭐⭐⭐⭐ CETTE PLACE EST-ELLE LIBRE, POUR UN CORPS DE CETTE TAILLE (23 déc. 2026) ? Toutes ses cases sur le
## plateau, hors des murs, hors de `bloquees_en_plus`, et sans personne dessus — ET C'EST TOUT.
##
## ⚠️⚠️ ELLE NE PARLE PAS DU TERRAIN, ET C'EST TOUT SON INTÉRÊT : « cette place est-elle libre » est une question de
## PLACE, pas d'ayant droit. Un appelant qui n'a pas encore posé son corps (un déploiement) ne peut PAS obtenir la
## réponse du terrain — le plateau ne connaît la classe et la race d'un corps qu'à sa POSE —, donc il demande ici ce
## qu'on peut lui répondre, et c'est la pose qui jugera le reste.
## ⭐ La différence avec `est_libre_pour`, qui répond à la question COMPLÈTE, tient en un mot : le terrain. Un
## appelant qui a un corps DÉJÀ POSÉ sous la main (l'écran de placement, une IA, une zone de déplacement) appelle
## `est_libre_pour` et n'a rien à savoir de cette nuance.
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
## Rend faux quand le corps ne tient pas sur le plateau : l'unité n'est alors PAS posée. ⚠️ Le plateau ne
## crie pas, il refuse — c'est à l'appelant de dire que quelque chose ne va pas (et de le dire une fois).
##
## ⭐⭐⭐⭐⭐ `classe` ET `race` SONT ARRIVÉES LE 23 DÉC. 2026, POUR LES TERRAINS QUI NE SE FRANCHISSENT PAS PAR
## TOUT LE MONDE (« les classes/races autorisées à le franchir », demande de l'auteur). ⚠️ ELLES SE RANGENT SUR
## LE CORPS COMME LE CAMP ET LA TAILLE, ET POUR LA MÊME RAISON : le plateau refuse de connaître les fiches — il
## garde ce qu'on lui dit d'un corps, et c'est à l'appelant de le lui dire (`ReglesTactiques`, qui traduit déjà
## une fiche en cases et en points de mouvement).
## ⚠️ LE DÉFAUT EST LE MONSTRE ANONYME, celui de `FicheEntite` : un corps qu'on n'a pas décrit ne franchit donc
## pas un bois réservé aux elfes. Le silence ne vaut pas permission — il vaut « je ne sais pas qui tu es ».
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
	# ⚠️ « GISANT » NAÎT À FAUX, ET C'EST L'ÉCRAN QUI LE POSERA (voir `laisser_le_corps`) : rien n'arrive mort sur un
	# plateau, et le silence vaut « debout », comme partout dans ce projet.
	var corps := {
		"origine": origine,
		"taille": Vector2i(maxi(1, taille.x), maxi(1, taille.y)),
		"camp": camp,
		"gisant": false,
		# ⚠️ Qui peut passer par là : les deux énumérés du projet, tels que l'appelant les a lus sur sa fiche.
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

## LES MORTS SONT DES GENS COMME LES AUTRES : ils occupent leurs cases, ils ne bloquent plus la route.
##
## ⭐⭐⭐⭐ POURQUOI CE BLOC EXISTE (22 déc. 2026, question de l'auteur : « peux tu vérifier qu'un ennemi grisé ne bloque
## pas le passage d'une autre unité dans les modes tactique et strategique ? Sinon on devra trouver une solution (cela
## pourrait bloquer un passage étroit), faire disparaître un ennemi mort n'est pas trop gênant, mais un allié mort qui
## disparaît pour "faire de la place", on ne pourrait plus le ressuciter en combat… »).
##
## ⚠️⚠️ ON A MESURÉ AVANT DE TOUCHER À QUOI QUE CE SOIT, et sa crainte était fondée : dans un couloir d'UNE case (une
## grille 5×3 murée sauf en (2,1)), un corps ENNEMI FERMAIT LE PASSAGE — 5 cases atteignables au lieu de 10, et
## `chemin_vers` rendait un chemin VIDE. La raison est la règle 1 de ce fichier : on ne franchit que la case d'un
## ALLIÉ. Un corps allié, lui, se franchissait déjà (10 cases), simplement sans qu'on puisse s'y arrêter.
##
## ⭐⭐ LA RÈGLE, DONC, ET ELLE VAUT POUR LES DEUX CAMPS : **ON FRANCHIT UN GISANT, ON NE S'Y ARRÊTE PAS.** C'est
## exactement la règle de l'allié, étendue au camp d'en face — et elle est ici parce qu'elle ne parle que de CASES.
##
## ⚠️⚠️ POURQUOI ON N'A PAS « FAIT DISPARAÎTRE LE MORT », alors que l'auteur l'aurait toléré pour un ennemi : sa
## contrainte tient en une phrase — un allié mort doit RESTER pour qu'on puisse le ressusciter en combat. Le corps
## reste donc POSÉ, lisible et ciblable (`unite_sur`, `camp_sur`, `cellules_de`), il cesse simplement d'être un mur.
## ⭐ Et l'ennemi non plus ne disparaît : rien à rattraper le jour où un pouvoir relèvera un adversaire
## (`cible_les_morts`), et rien à expliquer au joueur qui voit un pion s'évaporer.
##
## ⚠️ LA CASE RESTE INTERDITE À L'ARRÊT (`est_libre_pour` dit toujours faux) : deux corps ne se superposent pas —
## règle 2 —, et c'est aussi ce qui garde une résurrection POSABLE sur son cadavre.
##
## ⚠️ LE FRANCHISSEMENT VAUT AUSSI POUR UN GRAND CORPS, ET C'EST LE SEUL ENDROIT OÙ LA RÈGLE 2 S'INCLINE : elle parle
## des VIVANTS qui tiennent leur case, pas des morts. Un 2×2 qui traverse un cadavre ne se superpose pas davantage
## qu'un 1×1, et refuser aux grands ce qu'on accorde aux petits serait une incohérence gratuite.
##
## ⚠️ C'EST UN ÉTAT DU PLATEAU, PAS DE LA FICHE : le plateau ne saura jamais si une unité a des PV (`est_vivant` ne
## vit pas ici). « Gisant » est un fait de CASES, comme l'origine, la taille et le camp — c'est l'écran qui le pose à
## l'instant où il grise le pion (`CombatTactique._laisser_le_corps`, dans les modes TACTIQUE et STRATEGIQUE) et qui le
## retire en le relevant.
func laisser_le_corps(unite: Variant) -> void:
	if _corps.has(unite):
		_corps[unite]["gisant"] = true


## LE MORT SE RELÈVE : sa case redevient, pour les AUTRES, ce qu'elle était avant sa chute. ⚠️ Sans cet appel, un
## revenant resterait franchissable par ses adversaires — les deux vont donc ensemble, et l'écran qui relève un corps
## (`CombatTactique._reprendre_le_corps`) appelle les deux.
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


## ⭐⭐⭐ LA CLASSE DE CE CORPS, telle qu'on l'a POSÉE (voir `poser`) : c'est elle que lit un terrain qui n'ouvre
## ses cases qu'à certaines classes. ⚠️ Un corps qui n'est pas posé — ou dont l'appelant n'a rien déclaré — vaut
## le monstre anonyme, et ne franchit donc rien de réservé (la même règle que le camp : le silence ne vaut pas
## permission).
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

## ⭐⭐⭐ LA DISTANCE DU PLATEAU : UNE DIAGONALE VAUT 1,5 CASE, ARRONDIE VERS LE BAS (15 déc. 2026, demande de
## l'auteur : « il faudrait compter les cases en diagonale comme 1.5 case en déplacement/range (arrondi à
## l'inférieur, donc la première vaut "1" et la deuxième vaut "2", ainsi de suite…) »). Elle remplace le MANHATTAN
## qui comptait chaque diagonale comme DEUX pas : sous cette ancienne règle, avancer en coin coûtait le double de
## ce que ça vaut, et une portée mesurée ainsi ne ressemblait à rien.
##
## ⭐ LA FORMULE TIENT EN UNE LIGNE : maxi(dx, dy) + mini(dx, dy) / 2. Le plus grand écart fait les PAS, le plus
## petit fait les DIAGONALES — et chaque paire de diagonales coûte 3 au lieu de 2 (la première 1, la deuxième 2,
## la troisième 1, la quatrième 2…), ce que la division entière rend exactement.
## Vérifié sur ses propres mots : (1,1) = 1, (2,2) = 3, (3,3) = 4, (4,4) = 6.
##
## ⚠️⚠️ ELLE SERT À TOUT CE QUI SE MESURE EN CASES : les portées des armes et des pouvoirs, le ciblage rouge, le
## rapprochement de l'IA, et la distance entre deux CORPS (distance_des_corps, juste en dessous, qui additionne des
## gabarits). Un seul endroit à changer, donc, pour que tout le plateau parle de la même longueur.
## ⚠️⚠️ ELLE EST STATIQUE DEPUIS LE 16 DÉC. 2026, ET C'EST UNE RÈGLE QUI L'A DEMANDÉ : le cône en diagonale doit
## recalculer sa longueur avec ELLE (une case en coin vaut 1,5), et la règle des formes n'a aucun plateau sous la
## main. Elle ne lit que ses deux cases, donc elle n'avait rien à faire dans une instance — et la rendre statique
## évite de RECOPIER la formule dans les formes, ce qui aurait été le vrai dégât : deux endroits à changer le jour
## où il retouche sa distance. Un appelant qui a un plateau continue de l'appeler de la même façon.
static func distance(case_a: Vector2i, case_b: Vector2i) -> int:
	var ecart_x := absi(case_a.x - case_b.x)
	var ecart_y := absi(case_a.y - case_b.y)
	return maxi(ecart_x, ecart_y) + mini(ecart_x, ecart_y) / 2


## LA DISTANCE ENTRE DEUX CORPS : celle de leurs cases les plus proches.
##
## ⭐ C'EST LA DISTANCE QUI COMPTE EN COMBAT, et la seule qui rende justice aux grands gabarits : un géant de
## 2×2 posé en (0, 0) est à UNE case de (2, 0), pas à deux — il tend déjà la main. Tout ce qui se mesure
## entre créatures (une portée d'attaque, un rapprochement d'IA) passe donc par ici.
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


## Les cases à portée d'une attaque DEPUIS UNE CASE : tout ce qui est à `portee_min` au moins et `portee_max`
## au plus, en distance de Manhattan.
##
## ⚠️ LES MURS N'Y SONT PAS REGARDÉS : une portée n'est pas un chemin. Ce que la ligne de vue fait d'un mur
## est une question qu'aucune de nos règles ne pose encore — le jour où elle se posera, elle se posera ici.
##
## `portee_min` à 0 (le défaut, « je ne dis rien ») comprend la case où l'on se tient : c'est ainsi qu'un
## pouvoir qui se prend soi-même trouve sa cible. Un appelant qui ne veut que les AUTRES l'écarte lui-même.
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


## TOUT CE QU'UNE CRÉATURE PEUT ATTEINDRE, depuis N'IMPORTE LAQUELLE de ses cases : l'union des portées de
## chacune. C'est ce qu'un écran surligne quand on choisit une cible, et c'est aussi ce qui fait qu'un géant
## de 2×2 frappe plus loin qu'un humain sans qu'aucune règle de portée ait à le dire.
func cellules_a_portee(unite: Variant, portee_min: int = 1, portee_max: int = 1) -> Array[Vector2i]:
	var atteignables: Array[Vector2i] = []
	var vues: Dictionary = {}
	var mes_cases := cellules_de(unite)
	for cellule in mes_cases:
		for case_visee in cases_a_portee(cellule, portee_min, portee_max):
			# ⚠️ À PORTÉE 1 OU PLUS, ON NE SE VISE PAS SOI-MÊME : les cases du corps sont à 0 d'elles-mêmes,
			# mais elles se retrouvent aussi à 1 les unes des autres — sans cette ligne, un géant se tiendrait
			# à portée de sa propre épaule. À PORTÉE 0, elles restent : c'est ainsi qu'un pouvoir qui se prend
			# soi-même trouve sa cible (la règle du zéro).
			if portee_min >= 1 and mes_cases.has(case_visee):
				continue
			if not vues.has(case_visee):
				vues[case_visee] = true
				atteignables.append(case_visee)
	return atteignables


## ==============================================================================
## LE DÉPLACEMENT : OÙ PEUT-ON ALLER, ET PAR OÙ
## ==============================================================================

## LES POSITIONS ATTEIGNABLES depuis `depart` avec `points_de_mouvement` à dépenser, et ce que chacune
## COÛTE.
##
## Rend un dictionnaire `Vector2i` → float (le coût DÉPENSÉ pour y arriver : 0 pour la position de départ, qui
## est toujours du résultat). ⚠️ Ce sont des positions d'ORIGINE : pour un corps de 2×2, la clé est la case
## de son coin haut-gauche, et le résultat ne contient que celles où le corps tient ENTIER.
## ⚠️⚠️ ET LE PRIX RENDU EST ARRONDI VERS LE BAS, COMME LE BUDGET (23 déc. 2026) : ce sont des POINTS DE
## MOUVEMENT DÉPENSÉS, pas des demi-cases — la division par deux est celle du budget, un seul endroit.
##
## `meneur` est l'unité qui se déplace, telle qu'elle est POSÉE sur le plateau (son origine, sa taille et son
## camp se lisent là) : le plateau s'en sert pour deux choses — traverser ses alliés (règle 1) et se
## reconnaître lui-même sur sa propre case de départ. `null` (le défaut) veut dire « un inconnu d'une case et
## sans camp » : il ne traverse personne, et c'est le cas des questions purement géométriques.
##
## ⭐ C'EST UN DIJKSTRA, PAS UN PARCOURS EN LARGEUR : une case peut coûter plus d'un point (un terrain
## difficile, `couts`), et le chemin le moins cher n'est alors pas le plus court en nombre de pas.
##
## ⚠️ CE QUI GARANTIT L'EXACTITUDE, c'est de REVENIR sur une case déjà atteinte quand on y arrive moins cher
## (la condition `atteintes[voisine] <= cout`) ; sortir la case la moins chère en premier n'est là que pour
## écourter le travail. Les deux sont écrits, et le second seul se retirerait sans rien casser.
##
## `points_de_mouvement` :
##   • 0 — on ne bouge pas : seule la position de départ est rendue ;
##   • SANS_LIMITE (ou tout nombre négatif) — aucune limite : on rend tout ce qui est accessible ;
##   • n — on ne dépense pas plus de n points.
## ⭐⭐ ET n PEUT ÊTRE UNE DEMI-CASE DEPUIS LE 23 DÉC. 2026 : après avoir payé un bourbier à 1,5, il reste un
## budget qui finit en « ,5 », et le passer en entier volerait cette demi-case à chaque pas — exactement le bug
## que l'auteur avait signalé deux fois sur les diagonales. Le budget, le prix d'un pas et cette fonction
## parlent donc tous la même langue.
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
		# ⚠️ LE FILTRE DE LA FIN : une position TRAVERSÉE n'est pas une position où l'on s'arrête. C'est ce
		# qui fait qu'on se glisse sur la case d'un allié sans pouvoir y finir son tour.
		if _peut_occuper(position, taille, meneur, bloquees_en_plus, false):
			# ⚠️ ON REDIT LE PRIX EN POINTS DE MOUVEMENT, PAS EN UNITÉS DOUBLÉES : la table qui sort d'ici est
			# publique, et personne n'a à connaître la façon dont le chemin compte ses diagonales. Les appelants
			# d'aujourd'hui ne lisent que les CLÉS (la zone bleue, l'IA), mais un prix faux qui traîne finit par
			# être lu un jour.
			arrets[position] = floor(float(passage[position]) / 2.0)
	return arrets


## ⭐⭐⭐ OÙ LE CORPS ARRIVE QUAND ON CLIQUE UNE CASE DE SA ZONE (17 déc. 2026, retour de l'auteur : « lashiec
## (taille 3x3) recouvre une zone étrange et apparemment ne se déplace que de 2 cases… étrange ! » puis « on dirait
## qu'elle ne part pas bien de sa base »).
##
## Un corps d'UNE case rend la case cliquée : c'est le cas de tous les héros, et rien ne change pour eux. Un corps
## de PLUSIEURS cases occupe tout un BLOC : sa zone est celle des blocs qu'il peut occuper, et le joueur clique
## naturellement le bloc, pas le coin haut-gauche qui le représente. On cherche donc l'arrêt LE MOINS CHER dont le
## corps couvre la case cliquée — le prix vient de `cases_accessibles`, et l'ordre de parcours n'y change rien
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


## LE PARCOURS BRUT : toutes les positions qu'on peut ATTEINDRE, y compris celles où l'on ne fait que passer
## (la case d'un allié).
##
## ⚠️ IL EST SÉPARÉ DE `cases_accessibles` POUR LE CHEMIN, ET POUR LUI SEUL : un chemin vers plus loin doit
## pouvoir désigner la case d'un allié comme une ÉTAPE de son parcours, alors qu'on n'a pas le droit de s'y
## arrêter. C'est `chemin_vers` qui s'en sert — et il vérifie l'arrivée lui-même.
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

		for direction in DIRECTIONS:
			var voisine: Vector2i = courante + direction
			# Le PASSAGE est plus permissif que l'arrêt : on franchit un allié, on ne s'y pose pas.
			if not _peut_occuper(voisine, taille, meneur, bloquees_en_plus, true):
				continue
			# ⚠️⚠️ ET ON NE COUPE PAS LES COINS (voir _le_coin_est_libre) : c'est ici que le refus se pose, parce que
			# c'est ici qu'on connaît le DÉPART et le PAS, et pas seulement la case d'arrivée. On AVANCE, donc le pas
			# est `direction` — la remontée, elle, le passe à l'envers.
			if not _le_coin_est_libre(courante, direction, taille, meneur, bloquees_en_plus):
				continue
			var cout: float = float(atteintes[courante]) + _cout_d_un_pas(courante, voisine, taille)
			# ⚠️ LE BUDGET AUSSI EST DOUBLÉ : les coûts circulent en unités doublées (voir _cout_d_un_pas), donc
			# les points de mouvement se comparent au double de ce que le joueur a. Zéro reste zéro, et
			# SANS_LIMITE (-1) reste négatif — le test `sans_limite` plus haut n'a pas bougé.
			# ⭐⭐⭐ ET LA TOLÉRANCE DU DEMI-POINT, SANS LAQUELLE LA RÈGLE DE L'AUTEUR N'EST PAS RESPECTÉE : une
			# diagonale vaut 1,5 et l'arrondi se fait vers le BAS, donc un chemin dont le prix tombe juste est
			# payable avec le point entier en dessous. Un seul pas diagonal (3 unités = 1,5) doit se payer avec
			# UN point, et deux pas diagonaux (6 = 3) avec DEUX — c'est exactement son alternance « la première
			# vaut 1 et la deuxième vaut 2 ». Sans ce +1, une distance de 3,5 était refusée avec 3 points et même
			# un pas en coin refusé avec 1 : huit cases légitimes disparaissaient de la zone bleue, et c'est
			# l'essai des points de mouvement qui l'a montré (les cases à écart impair, une par une).
			if not sans_limite and cout > points_de_mouvement * 2 + 1:
				continue
			if atteintes.has(voisine) and float(atteintes[voisine]) <= cout:
				continue
			atteintes[voisine] = cout
			a_explorer.append(voisine)

	return atteintes


## LE CHEMIN vers `arrivee`, du DÉPART (premier élément) à l'arrivée (dernier), ou un tableau vide quand on
## ne peut pas y aller (trop loin, mur, case prise, corps trop large pour le passage).
##
## ⚠️ `points_de_mouvement` vaut SANS_LIMITE par défaut : le chemin le plus court, sans se demander si le
## bonhomme a de quoi le payer. Un appelant qui veut « ce qu'il peut atteindre CE tour-ci » passe ses points.
func chemin_vers(
	depart: Vector2i,
	arrivee: Vector2i,
	points_de_mouvement: float = SANS_LIMITE,
	bloquees_en_plus: Array[Vector2i] = [] as Array[Vector2i],
	meneur: Variant = null
) -> Array[Vector2i]:
	var vide: Array[Vector2i] = []
	var taille := taille_de(meneur)
	# ⚠️ LE PARCOURS BRUT, ET NON LES ARRÊTS : un chemin peut TRAVERSER la case d'un allié, il lui faut donc
	# pouvoir la désigner comme une étape. Seule l'ARRIVÉE doit être une position où l'on s'arrête.
	var atteintes := _explorer(depart, points_de_mouvement, bloquees_en_plus, meneur)
	if not atteintes.has(arrivee):
		return vide
	if not _peut_occuper(arrivee, taille, meneur, bloquees_en_plus, false):
		return vide

	# On remonte de l'arrivée vers le départ : à chaque pas, la voisine dont le coût atteint, PLUS le prix du
	# pas qu'on vient de faire, vaut exactement le nôtre. Remonter marche par marche ne peut donc pas produire
	# un chemin plus long que le plus court — c'est le chemin le plus court, à l'envers.
	var chemin: Array[Vector2i] = [arrivee]
	var courante: Vector2i = arrivee
	while courante != depart:
		var precedente := _position_precedente(courante, float(atteintes[courante]), atteintes, taille, meneur, bloquees_en_plus)
		if precedente == courante:
			return vide
		courante = precedente
		chemin.push_front(courante)
	return chemin


## Ce que coûte un chemin : la somme du prix des cases ENTRÉES. La position de départ, elle, ne coûte rien —
## on y était déjà. `taille` est celle du corps qui marche : un corps de 2×2 paie les cases qu'il gagne, pas
## celles qu'il occupait déjà.
func cout_du_chemin(chemin: Array[Vector2i], taille: Vector2i = Vector2i.ONE) -> float:
	var total: float = 0.0
	for i in range(1, chemin.size()):
		total += _cout_d_un_pas(chemin[i - 1], chemin[i], taille)
	# ⚠️ ET ON REDEVIENT DES POINTS DE MOUVEMENT : le total est en unités doublées (voir _cout_d_un_pas), et c'est
	# ici que se fait l'arrondi vers le bas — pas à chaque pas, ce qui aurait compté 1 puis 1 au lieu de 1 puis 2.
	# ⚠️ ET L'ARRONDI EST ÉCRIT (`floor`) DEPUIS QUE LES PRIX SONT FLOTTANTS : `total / 2.0` seul rendrait 1,5 pour
	# un chemin d'une diagonale, alors que le budget, lui, n'accordera jamais qu'un point — les deux doivent dire
	# la même chose, et c'est cette division qui les tient d'accord.
	return floor(total / 2.0)


## ==============================================================================
## CASES ET PIXELS : LE SEUL ENDROIT QUI CONNAÎT L'ÉCHELLE
## ==============================================================================

## Le CENTRE d'une case, en pixels — le point où se pose l'image d'une créature d'une case.
##
## ⭐ L'échelle est celle du projet (GameConstants.PIXELS_PAR_CASE), lue et jamais recopiée : le jour où
## l'auteur change la taille d'une case, les deux sens de la conversion suivent.
func centre_en_pixels(case_visee: Vector2i) -> Vector2:
	return (Vector2(case_visee) + Vector2(0.5, 0.5)) * GameConstants.PIXELS_PAR_CASE


## Le centre d'un CORPS de cette taille posé à cette origine : le milieu de son rectangle. C'est là qu'une
## image de 2×2 se pose pour couvrir ses quatre cases, exactement comme une image d'une case au centre de la
## sienne.
func centre_du_corps_en_pixels(origine: Vector2i, taille: Vector2i = Vector2i.ONE) -> Vector2:
	var demi := Vector2(maxi(1, taille.x), maxi(1, taille.y)) * 0.5
	return (Vector2(origine) + demi) * GameConstants.PIXELS_PAR_CASE


## La case sous un point, en pixels.
func case_de_pixels(pixels: Vector2) -> Vector2i:
	return Vector2i((pixels / GameConstants.PIXELS_PAR_CASE).floor())


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## Cette position est-elle tenable ? Toutes les cases du corps doivent être sur le plateau, hors des murs,
## hors de `bloquees_en_plus` — et libres, sauf :
##   • les cases du meneur LUI-MÊME, qui s'y tient déjà (un corps de 2×2 qui avance d'une case recouvre sa
##     propre place, et ce n'est pas une superposition) ;
##   • la case d'un ALLIÉ, mais seulement quand on ne fait que PASSER et qu'on tient sur une seule case
##     (règles 1 et 2, en tête de ce fichier).
## ⭐⭐⭐ ON NE COUPE PAS LES COINS (16 déc. 2026, décision de l'auteur : « non on ne se glisse pas entre deux
## obstacles en diagonale »). Un pas en diagonale passe ENTRE DEUX cases : si les deux sont barrées, le pas est
## refusé — sinon un corps d'une case se faufile par l'angle, ce qu'aucune table n'accepte.
##
## ⚠️⚠️ LE CONTRAT EST « le pas PART DE `depuis` ET VA VERS `depuis + pas` », ET C'EST CE QUI M'A FAIT ÉCHOUER LA
## PREMIÈRE FOIS (16 déc. 2026) : dans la REMONTÉE du chemin, on remonte de `courante` vers `courante + direction`,
## donc le pas va dans le sens INVERSE et vaut −direction. Lui passer `direction` testait les deux MAUVAISES cases,
## ce qui refusait des pas parfaitement légitimes — le chemin se retrouvait VIDE, et le détour d'un mur devenait
## impossible. Le contrat est écrit ici pour que l'appelant n'ait plus à le deviner.
##
## ⚠️⚠️ SEULS LES CORPS D'UNE CASE SONT CONCERNÉS, ET CE N'EST PAS UN OUBLI : un corps de 2×2 qui couperait un coin
## occuperait le mur, et `_peut_occuper` le refuse déjà en vérifiant son EMPREINTE entière — c'est le raisonnement
## que l'auteur a écrit lui-même en tête de ce fichier. Le tester ici aussi le refuserait deux fois.
##
## ⚠️ « ENTRE DEUX OBSTACLES » EST PRIS AU PIED DE LA LETTRE : il faut que les DEUX cases latérales soient barrées,
## donc c'est un `or` — l'une des deux qui passe suffit. La version stricte (un seul obstacle suffit à interdire)
## serait un `and`, et rien d'autre à changer.
##
## ⭐ UNE SEULE RÈGLE, DEUX APPELANTS : `_explorer` la pose quand il avance, `_position_precedente` quand il remonte
## le chemin. Si les deux divergeaient, le trajet dessiné à l'écran traverserait un coin que la zone bleue refuse.
func _le_coin_est_libre(
	depuis: Vector2i,
	pas: Vector2i,
	taille: Vector2i,
	meneur: Variant,
	bloquees_en_plus: Array[Vector2i]
) -> bool:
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
		# ⭐⭐⭐⭐⭐ ET LE TERRAIN PEUT REFUSER AUSSI (23 déc. 2026) : deux métiers, un seul endroit. ⚠️⚠️ LA
		# VÉRIFICATION EST ICI, AVEC CELLE DES MURS, ET PAS AILLEURS, parce que c'est ici que se décide TOUT
		# franchissement — le corps entier, case par case —, que l'on passe (règle 1) ou que l'on s'arrête. Un
		# bois interdit aux gobelins se contourne donc, et le chemin ne le traverse pas plus que la zone bleue
		# ne l'inclut : c'est la demande de l'auteur (« autorisées à le FRANCHIR »), et un seul test la tient.
		if not terrain_laisse_passer(cellule, meneur):
			return false
		if mes_cases.has(cellule) or not est_occupee(cellule):
			continue
		if not pour_passage:
			return false
		# ⭐⭐⭐⭐ UN CORPS GISANT NE FERME PLUS LE PASSAGE, ET C'EST ICI QUE ÇA SE DÉCIDE (22 déc. 2026) : on le franchit
		# — quel que soit son CAMP, et quelle que soit la TAILLE de celui qui passe (voir le bloc « LES MORTS » plus
		# haut, et la mesure du couloir qui a motivé la règle). ⚠️ La vérification vient AVANT les deux refus qui
		# suivent, sinon le cadavre d'un ennemi resterait un mur et celui d'un allié refermerait le passage aux grands.
		# ⚠️ ET ELLE NE VAUT QUE POUR LE PASSAGE (`pour_passage`) : s'arrêter sur un mort reste impossible, c'est la
		# ligne du dessus qui le dit.
		if est_gisant_sur(cellule):
			continue
		if taille != Vector2i.ONE:
			return false
		if mon_camp == CAMP_AUCUN or camp_sur(cellule) != mon_camp:
			return false
	return true


## Le prix d'un pas : ce que le SOL coûte au corps qui avance. Pour une créature d'une case, c'est le prix de la
## case où elle entre — et pour un corps de 2×2 ou de 3×3, c'est le prix de la PLUS CHÈRE des cases qu'il ajoute :
## le prix d'un pas ne dépend donc jamais de la taille du corps (17 déc. 2026).
## ⭐⭐⭐ LE PRIX RÉEL D'UN CHEMIN, DANS L'UNITÉ DU DÉPLACEMENT (16 déc. 2026, bug signalé par l'auteur : « si je me
## déplace au maximum dans ma diagonale, une fois arrivé le calcul me laisse encore une case »).
##
## ⚠️⚠️ LA RÈGLE EXISTAIT DÉJÀ — un pas droit vaut 2, une diagonale 3 (voir _cout_d_un_pas) — mais elle n'était PAS
## APPLIQUÉE au moment de payer : l'écran additionnait le prix d'ENTRÉE de chaque case du chemin, ce qui vaut 1 par
## case. Deux fautes en une : la demi-case des diagonales était perdue, et la case de DÉPART était payée alors
## qu'on ne la parcourt pas. Mesuré sur une avance de quatre diagonales : la règle dit 12, l'écran en dépensait 5,
## et le joueur voyait donc un reste de mouvement qu'il avait déjà marché.
##
## ⭐⭐⭐ ELLE EST ICI, ET PAS DANS L'ÉCRAN : c'est la même fonction de pas que le Dijkstra (voir _explorer), donc le
## prix payé et la zone atteignable parlent enfin la même langue — c'était tout le problème.
## ⚠️ ON PART DE L'INDICE 1 : le premier élément d'un chemin est la case de DÉPART. La boucle qui anime le
## déplacement fait exactement pareil, et les deux lisent maintenant le même chemin de la même façon.
func prix_du_chemin(chemin: Array[Vector2i], meneur: Variant = null) -> float:
	var taille := taille_de(meneur)
	var total := 0.0
	for i in range(1, chemin.size()):
		total += _cout_d_un_pas(chemin[i - 1], chemin[i], taille)
	return total


func _cout_d_un_pas(ancienne: Vector2i, nouvelle: Vector2i, taille: Vector2i) -> float:
	var deja_occupées := cellules_du_corps(ancienne, taille)
	# ⭐⭐⭐ LE TERRAIN LE PLUS CHER QUE LE CORPS AJOUTE DÉCIDE, ET NON LA SOMME DE CE QU'IL AJOUTE (17 déc. 2026,
	# retour de l'auteur : « lashiec (taille 3x3) recouvre une zone étrange et apparemment ne se déplace que de 2
	# cases… étrange ! »). La SOMME faisait payer à un 3×3 trois points un pas droit et cinq et demi une diagonale :
	# un patron de six cases de mouvement n'en parcourait donc que DEUX, et sa nappe verte prenait une forme en croix
	# qu'aucune règle ne dessinait. Le prix d'un pas ne dépend maintenant que DU SOL — 1 case, 1,5 en diagonale, le
	# prix de la boue quand on y met les pieds — pour un 1×1 comme pour un 4×4.
	# ⚠️ C'est la règle de la 4e édition, et elle rend son sens à `vitesse_cases` : six cases veulent dire six cases.
	# Le corps recouvre toujours sa propre place en marchant (voir _peut_occuper) ; il ne la paie simplement plus
	# plusieurs fois parce qu'il est large.
	# ⭐⭐⭐⭐⭐ ET LE PRIX DU SOL EST UN FLOTTANT DEPUIS LE 23 DÉC. 2026 (demande de l'auteur : « juste le coût en
	# float ») : un bourbier peut valoir une case et demie, et le pas se paie alors 3 demi-cases — soit exactement
	# une diagonale sur sol ordinaire. Rien à décider, donc : le même doublement les met sur la même échelle.
	var pire_du_terrain: float = COUT_PAR_DEFAUT
	for cellule in cellules_du_corps(nouvelle, taille):
		if not deja_occupées.has(cellule):
			pire_du_terrain = maxf(pire_du_terrain, cout_de(cellule))
	# ⭐⭐⭐ UNE DIAGONALE COÛTE UNE CASE ET DEMIE, ET C'EST ICI QUE ÇA SE PAIE (15 déc. 2026, demande de l'auteur :
	# « compter les cases en diagonale comme 1.5 case en DÉPLACEMENT/range »). Le déplacement comptait chaque
	# diagonale comme un pas, alors que les portées la comptaient 1,5 : la zone bleue et les portées ne parlaient
	# donc plus de la même longueur, et les essais de l'auteur l'ont dit avant moi (« le chemin fait la distance,
	# attendu 7, obtenu 10 »).
	#
	# ⚠️⚠️ ON COMPTE EN UNITÉS DOUBLÉES, ET LA RAISON EST ARITHMÉTIQUE, PAS ESTHÉTIQUE : un pas droit vaut 2, une
	# diagonale 3, et l'on divise par deux à la sortie. Comme les deux coûts sont ENTIERS, le budget de points de
	# mouvement, le prix d'un chemin et la comparaison des cases atteignables restent des entiers — sans un flottant
	# ni un arrondi de machine dans une boucle de chemin. Et `floor(total / 2)` redonne EXACTEMENT l'alternance
	# 1-2-1-2 demandée : pour k diagonales, il vaut (2·k + k) / 2 = k + k/2, arrondi vers le bas.
	# ⭐ Elle vaut pour TOUT, détours compris, parce que l'identité tient quels que soient les nombres de pas.
	var double_du_terrain := pire_du_terrain * 2.0
	if ancienne.x != nouvelle.x and ancienne.y != nouvelle.y:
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
	for direction in DIRECTIONS:
		var voisine: Vector2i = courante + direction
		if not atteintes.has(voisine):
			continue
		# ⚠️⚠️ LE PAS VA DANS LE SENS INVERSE, ET C'EST −direction QU'IL FAUT PASSER (16 déc. 2026) : on remonte de
		# `courante` vers `voisine`, donc le pas part de `voisine` et vaut `courante − voisine`, c'est-à-dire
		# −direction. Passer `direction` testait les deux autres cases latérales — et refusait des pas légitimes, ce
		# qui VIDait le chemin au lieu de le dessiner. C'est l'unique raison de mon premier échec.
		if not _le_coin_est_libre(voisine, -direction, taille, meneur, bloquees_en_plus):
			continue
		if float(atteintes[voisine]) + _cout_d_un_pas(voisine, courante, taille) == cout_atteint:
			return voisine
	return courante
