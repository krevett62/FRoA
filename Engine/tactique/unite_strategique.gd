@tool
class_name UniteStrategique
extends Node2D


## ⭐⭐⭐⭐⭐ LE MENU DE LA PALETTE, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ CE NŒUD EST `@tool` POUR CETTE SEULE RAISON : l'inspecteur de Godot ne construit pas d'instance d'un script qui
## ne l'est pas, donc il n'appellerait jamais cette fonction et le champ `palette` n'aurait AUCUN menu — les noms des
## vingt variantes étaient recopiés ici, ils vivent maintenant dans `GameConstants.NOMS_DES_PALETTES`, à côté des
## couleurs (voir `MenusDeLInspecteur`).
##
## ⚠️⚠️ ET C'EST POURQUOI `_ready` NE FAIT RIEN DANS L'ÉDITEUR (voir plus bas) : un nœud `@tool` VOIT son code tourner
## dans l'éditeur, et construire une unité — ou peindre ses images — n'y a aucun sens.
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "palette":
		MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_DES_PALETTES)

## ⭐⭐⭐ UNE UNITÉ DU MODE STRATÉGIQUE (21 déc. 2026, demande de l'auteur) : son MODÈLE, son NIVEAU, sa GRAINE et son
## ÉQUIPEMENT — et rien d'autre.
##
## ⚠️⚠️ POURQUOI `Node2D` ET NON `Node` (21 déc. 2026, quand l'auteur a posé ses premières unités sur sa carte) : une
## unité posée sur une carte A UNE POSITION, et c'est la carte qui la lui donne en la plaçant au centre d'une case
## (`position`). Un simple `Node` n'en a pas : la scène d'unité aurait été placée n'importe où, et rien n'aurait su
## dire sur quelle case elle se tient. Le nœud reste une DONNÉE (il ne se déplace pas tout seul, il ne se dessine pas
## lui-même) — mais il occupe le plan, comme un pion sur un plateau.
##
## COMMENT ON S'EN SERT (le geste de l'auteur, celui de son projet de plateforme) : on glisse une scène d'unité dans
## la scène qui porte la carte, on lui donne son `.tres` de niveau 1 (le « Warrior », l'« Infantry »…), on règle son
## niveau et son équipement, et c'est tout. À l'entrée en scène, l'unité se MONTE toute seule : on part du niveau 1 et
## on monte les niveaux un par un avec les mêmes fonctions qu'un héros (dés, croissance, capacités, réserves).
##
## ⚠️⚠️⚠️ LES RESSOURCES NE SONT JAMAIS MODIFIÉES PAR LE JEU — règle de l'auteur, 21 déc. 2026 : « l'unité au
## chargement de la scène doit utiliser un duplicate, les ressources ne sont modifiables que hors-jeu, jamais par le
## jeu ». Le modèle du disque reste donc un MODÈLE (niveau 1, PV pleins) ; ce que le combat manipule est une COPIE.
## C'est déjà ainsi que les monstres entrent en scène (voir GroupeEnnemis.instance_de).
##
## ⚠️ LA MONTÉE EST MUETTE (`appliquer_le_niveau_de_depart(niveau, true)`) : une unité hissée au niveau 5 à l'entrée
## en scène ne doit RIEN annoncer aux quêtes du joueur — « atteindre le niveau 5 » se déclencherait à la fabrication
## d'un ennemi ! Tout le reste est une VRAIE montée : dés de vie, tables, capacités, réserves.
##
## ⚠️ ET ELLE NE CHOISIT RIEN : dans ce mode, la croissance donne des caractéristiques, pas des points à répartir, et
## les dons ne servent pas (l'auteur : « ne servent pas en stratégique de toute façon »). Rien ne s'ouvre donc.
##
## ⚠️ L'ÉQUIPEMENT EST POSÉ APRÈS LA MONTÉE. Sans importance en d100 — la Constitution n'y compte pas dans les PV —,
## mais c'est le bon ordre le jour où on s'en servira en d20 : un `bonus_constitution` d'objet ne doit pas être gravé
## dans des PV gagnés avant lui.

## Le groupe où toute unité se range : c'est par lui qu'un chargeur de niveau les ramasse toutes, sans avoir à
## connaître la scène de l'auteur.
const GROUPE: StringName = &"unites_strategiques"

## LE MODÈLE : une `FicheEntite` de NIVEAU 1 (son `.tres` dans le dossier des unités). Jamais modifiée — voir
## l'avertissement en tête : chaque entrée en scène en fait une COPIE.
@export var modele: FicheEntite = null

## LE NIVEAU VOULU : 1 est le modèle tel quel. Au-delà, l'unité monte à l'entrée en scène.
@export_range(1, 99, 1) var niveau: int = 1

## LE TIRAGE EST-IL LIBRE ? (Demande de l'auteur : un booléen plutôt qu'une graine à zéro.)
##   • coché   : graine ALÉATOIRE — deux entrées en scène ne donnent pas exactement la même unité ;
##   • décoché : on lit `graine`, donc la MÊME unité est toujours montée à l'identique.
@export var graine_aleatoire: bool = true

## La graine FIXE, lue quand `graine_aleatoire` est décoché.
@export var graine: int = 20261221

## CE QUE L'UNITÉ PORTE EN PLUS DE SON MODÈLE : chaque objet va dans l'emplacement qu'IL déclare
## (`FicheItem.emplacement`), donc l'ordre de la liste n'a pas d'importance.
@export var equipement: Array[FicheItem] = []

## ⭐⭐⭐⭐⭐ LA COULEUR DE CETTE ENTRÉE EN SCÈNE (22 déc. 2026, demande de l'auteur : « c'est possible de mettre également
## le choix de palette sur l'unité stratégique (les ennemis de certaines missions peuvent changer de couleur en partant
## du même "monstre" en tres comme ça sinon il me faut un tres par variante pour un ennemi) ? »).
##
## ⚠️⚠️ ELLE S'ÉCRIT SUR LA COPIE, JAMAIS SUR LE MODÈLE (voir `unite()`) : DEUX « Warrior » DE COULEURS DIFFÉRENTES
## PEUVENT DONC SE TENIR DANS LA MÊME MISSION AVEC UN SEUL `.tres`. C'est exactement la règle du niveau et de
## l'équipement — et sans elle, colorer un placement aurait coloré tous les autres, puis le modèle sur le disque.
##
## ⚠️ ELLE SUIT L'UNITÉ JUSQU'AU COMBAT : c'est la copie qui entre dans la bataille, donc le même ennemi a la même couleur
## sur la carte stratégique ET dans la fenêtre du duel. Une seule couleur pour une seule unité, du début à la fin.
##
## ⚠️ AUCUNE (0, le défaut) : elle ne dit rien, et l'unité garde la couleur de son modèle — donc rien ne change pour les
## unités d'aujourd'hui. Le jour où un modèle portera lui-même une palette, « Aucune » ici voudra dire « la sienne ».
##
## ⚠️ LA LISTE DES NOMS VIENT DE `GameConstants.NOMS_DES_PALETTES`, DANS LE MÊME ORDRE QUE LES COULEURS, ET LE MENU SE
## CALCULE : plus rien n'est recopié ici (voir `_validate_property` en tête de fichier), et `Tests/test_palettes.gd`
## vérifie que ce que l'éditeur propose est bien cette liste-là.
@export var palette: int = 0

## L'unité construite, gardée pour qu'un même nœud ne la fabrique qu'UNE fois.
var _unite: FicheEntite = null


func _ready() -> void:
	# ⚠️⚠️ RIEN DANS L'ÉDITEUR (25 déc. 2026) : ce nœud est `@tool` pour que l'inspecteur propose son menu de palette
	# (voir `_validate_property` en tête de fichier), et non pour que son code tourne dans l'éditeur — construire une
	# unité et peindre ses images n'y a aucun sens, et le catalogue y serait interrogé sans raison.
	if Engine.is_editor_hint():
		return
	add_to_group(GROUPE)
	# ⚠️ ON LA CONSTRUIT À L'ENTRÉE EN SCÈNE (le niveau est chargé), mais `unite()` sait la refaire si un appelant
	# arrive avant que les définitions du jeu soient prêtes — voir plus bas.
	unite()
	# ⭐⭐⭐⭐⭐ ET ON DONNE SA COULEUR AU PION (22 déc. 2026) : les images du pion appartiennent à la SCÈNE de l'unité (un
	# `AnimatedSprite2D` nommé « Sprite », voir `Scenes/Units/Enemy/warrior.tscn`), donc c'est ici qu'on les peint — APRÈS
	# la construction, puisque c'est la copie qui porte la palette. ⚠️ On parcourt tout le sous-arbre : une unité peut un
	# jour porter plusieurs images (un fanion, une ombre), et la porte du jeu ne fait rien d'un nœud qui n'en est pas une.
	_appliquer_la_palette_aux_images(self)
	# ⚠️⚠️ ET UNE SECONDE FOIS, PLUS TARD DANS LA FRAME (22 déc. 2026, après que l'auteur a signalé que la couleur d'un
	# ennemi posé dans une scène ne se voyait pas) : une carte peut poser le MODÈLE, l'équipement ou les IMAGES juste
	# après l'entrée en scène — un créateur de carte, un chargeur de niveau, une scène qui remplit un pion à la volée —,
	# et le pion ne serait alors jamais peint, sans le moindre message. Le report laisse finir tout ce qui se pose
	# pendant cette frame. ⚠️ C'est sans effet quand rien n'a bougé : la porte réécrit le même matériau. Et si l'unité est
	# libérée entre-temps, l'appel reporté tombe simplement à l'eau (Godot l'oublie avec le nœud).
	rafraichir_la_palette.call_deferred()


## PEINDRE LES IMAGES DE CETTE UNITÉ avec la palette de son entrée en scène (voir `palette`).
## ⚠️⚠️ UNE SEULE PORTE POUR TOUT LE PROJET : `AnimationsDeCreature.appliquer_la_palette`, la même que le pion du plateau
## tactique et la vignette du duel — trois écrans, un seul matériau, donc aucune chance qu'ils divergent un jour.
## ⚠️ Elle est MUETTE pour une unité sans palette : la porte retire alors le matériau, et l'image reste au pixel près.
func _appliquer_la_palette_aux_images(noeud: Node) -> void:
	var fiche: FicheEntite = unite()
	for enfant in noeud.get_children():
		if enfant is CanvasItem:
			AnimationsDeCreature.appliquer_la_palette(enfant as CanvasItem, fiche)
		_appliquer_la_palette_aux_images(enfant)


## ⭐⭐⭐⭐⭐ REPEINDRE LES IMAGES DE CETTE UNITÉ — LA PORTE PUBLIQUE (22 déc. 2026). Elle existe pour deux cas qui ne
## passent pas par `_ready` : un écran qui vient de CHANGER le modèle d'une unité déjà en scène (ou de lui poser une
## image), et l'essai qui veut voir le résultat sans attendre une frame.
##
## ⚠️⚠️ ELLE NE FAIT QUE REPEINDRE : la couleur, elle, se règle sur le placement (`palette`) et vit sur la COPIE de
## l'unité (voir `unite()`). Appeler cette porte avec `palette` à 0 ne fait donc rien de visible — elle retire seulement
## un matériau s'il y en avait un.
func rafraichir_la_palette() -> void:
	_appliquer_la_palette_aux_images(self)


## L'UNITÉ PRÊTE À SE BATTRE : montée, équipée, et TOUJOURS une copie du modèle.
##
## ⚠️ La construction est PARESSEUSE : si les définitions de classes ne sont pas encore chargées au premier appel, la
## fiche se monte sans classe ; le premier appelant venu redemande alors une unité COMPLÈTE. C'est peu coûteux et cela
## évite l'unité « à moitié née » qu'on ne saurait plus réparer.
func unite() -> FicheEntite:
	if _unite == null:
		_unite = fabriquer(modele, niveau, graine_du_moment(), equipement)
		# ⭐⭐⭐⭐⭐ LA COULEUR DE CETTE ENTRÉE EN SCÈNE, POSÉE SUR LA COPIE (voir `palette`, plus haut). ⚠️⚠️ ELLE S'ÉCRIT
		# ICI ET NULLE PART AILLEURS : c'est le seul endroit où l'unité de CE placement existe, donc le seul où la
		# colorer ne touche ni le modèle du disque ni les autres placements du même monstre.
		if _unite != null and palette > 0:
			_unite.palette = palette
	return _unite


## LA GRAINE EFFECTIVE : -1 quand le tirage est libre (voir `_semer`).
func graine_du_moment() -> int:
	return -1 if graine_aleatoire else graine


## ==============================================================================
## LES DEUX FABRIQUES — la même mécanique, deux points de départ
## ==============================================================================

## UNE UNITÉ À PARTIR DE SON MODÈLE (le cas de la scène glissée dans une carte) : on COPIE le modèle de niveau 1, on
## le monte au niveau voulu, on l'équipe.
##
## ⚠️⚠️ LE MODÈLE N'EST JAMAIS TOUCHÉ : `duplicate(true)` en fait une copie profonde, et c'est elle seule que le
## combat modifie. Un modèle qu'on monterait sur place écrirait un « Warrior niveau 5 » dans le dossier des unités.
## ⚠️ Les paramètres portent les mêmes noms que les champs d'instance — c'est voulu (c'est la même chose, vue d'un
## appel) — d'où l'annotation : sans elle, GDScript signale un masquage à chaque paramètre.
@warning_ignore("shadowed_variable")
static func fabriquer(modele: FicheEntite, niveau: int, graine: int = -1,
		equipement: Array[FicheItem] = []) -> FicheEntite:
	if modele == null:
		return null
	# ⚠️ LE LOCAL S'APPELLE « copie » ET NON « unite » : un local du même nom que la méthode `unite()` la masque, et
	# GDScript le signale à chaque lecture du fichier. Le nommer autrement dit d'ailleurs mieux ce que c'est.
	var copie: FicheEntite = modele.duplicate(true)
	_semer(graine)
	copie.appliquer_le_niveau_de_depart(niveau, true)
	_equiper(copie, equipement)
	_desemer(graine)
	return copie


## UNE UNITÉ À PARTIR DE SA SEULE CLASSE : celle qu'on n'a pas encore écrite en modèle, ou celles qu'un scénario
## demande à la volée (« trois Infantry de niveau 4 »).
##
## ⚠️ C'EST ICI QUE LES VALEURS DE DÉPART DE LA CLASSE SERVENT (`DefinitionClasse.points_de_depart`) : elles sont
## tirées UNE FOIS (un dé se relance à chaque lecture) et posées AVANT la naissance, parce que la classe AJOUTE ses
## propres modificateurs par-dessus. Une classe qui n'en écrit pas garde la base du système — la promesse du champ.
##
## ⚠️ Et une caractéristique n'est écrite que si la classe la nomme : les autres gardent la base, exactement comme
## dans le mode « aucune répartition » d'aujourd'hui.
@warning_ignore("shadowed_variable")
static func depuis_classe(def_classe: DefinitionClasse, niveau: int = 1, graine: int = -1,
		equipement: Array[FicheItem] = []) -> FicheEntite:
	if def_classe == null:
		return null
	# ⚠️ « neuve » et non « unite » : même raison que dans `fabriquer` — la méthode `unite()` du nœud serait masquée.
	var neuve := FicheEntite.new()
	neuve.nom = def_classe.nom
	neuve.classe = def_classe.id
	neuve.systeme = def_classe.systeme
	_semer(graine)

	# 1. LES VALEURS DE DÉPART, tirées une seule fois.
	var depart := def_classe.rouler_les_points_de_depart()
	var base := GameConstants.get_base_sans_repartition(def_classe.systeme)
## ⚠️ CETTE LIGNE DOIT SUIVRE LA CLASSE DU JOUEUR, ET RIEN DE PLUS : `DefinitionClasse.points_de_depart` décrit ce
## qu'une SHAPE (= une classe du jeu) donne à ses troupes, et les clés lues sont celles de SA shape.
##
## ⚠️⚠️ LES CARACTÉRISTIQUES SE DEMANDENT AU **SYSTÈME**, PLUS AU MODE (21 déc. 2026) : c'est la même correction que
## pour les règles — un mode dit comment se joue une bataille, un système dit comment le monde marche. Le jour où une
## unité se battra sous d'autres règles, c'est `classe.systeme` qu'il faudra lire ici.
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		if not depart.has(cle):
			continue
		# ⚠️ `_ajouter_stat_base` est le seul chemin d'écriture des caractéristiques de base (celui de la montée de
		# niveau) : on passe par lui, avec l'écart à combler, plutôt que d'écrire un champ à la main.
		var valeur := int(depart[cle])
		if valeur == base:
			continue
		neuve._ajouter_stat_base(cle, valeur - neuve.get_stat_base(cle))

	# 2. LA NAISSANCE : les tables de la classe au niveau 1 (PV, MP/SP, compétences, style de coût).
	neuve.appliquer_definition_classe()

	# 3. LA MONTÉE MUETTE, PUIS L'ÉQUIPEMENT.
	neuve.appliquer_le_niveau_de_depart(niveau, true)
	_equiper(neuve, equipement)
	_desemer(graine)
	return neuve


## ==============================================================================
## LA GRAINE — le seul tour de main de ce fichier
## ==============================================================================

## ⚠️⚠️ GDScript N'A QU'UN GÉNÉRATEUR ALÉATOIRE, ET IL EST GLOBAL : `seed()` le fixe pour tout le jeu, dés de combat
## compris. On sème donc JUSTE AUTOUR de la montée, et on relâche ensuite (`_desemer`) — sinon la première unité
## fabriquée figerait les dés de toute la partie, et deux batailles se ressembleraient.
##
## ⚠️ Une graine négative veut dire « tirage libre » : on ne sème rien du tout.
@warning_ignore("shadowed_variable")
static func _semer(graine: int) -> void:
	if graine >= 0:
		seed(graine)


@warning_ignore("shadowed_variable")
static func _desemer(graine: int) -> void:
	if graine >= 0:
		randomize()


## ==============================================================================
## L'ÉQUIPEMENT
## ==============================================================================

## ⚠️ `equiper_item` place l'objet dans l'emplacement que l'OBJET déclare (`FicheItem.emplacement`) : on ne devine
## donc rien ici, et une liste dans le désordre donne le même résultat.
@warning_ignore("shadowed_variable")
static func _equiper(unite: FicheEntite, equipement: Array[FicheItem]) -> void:
	for objet in equipement:
		if objet != null:
			unite.equiper_item(objet)


## ==============================================================================
## LE RAMASSEUR — comment une carte livre ses unités au combat
## ==============================================================================

## ⭐⭐⭐ TOUTES LES UNITÉS POSÉES SOUS `racine`, montées et prêtes à se battre, DANS L'ORDRE DE L'ARBRE.
##
## C'est la porte que le chargeur d'un niveau appelle : une ligne, aucune ressource en plus, aucun groupe à tenir à
## jour. L'ordre de l'arbre est celui de la carte, et c'est exactement ce qu'un déploiement veut (« la première posée
## est la première placée »).
##
## ⚠️ ON PARCOURT L'ARBRE À LA MAIN, et pas par le groupe : `get_nodes_in_group` ne PROMET aucun ordre, alors que le
## parcours, lui, suit les enfants dans leur ordre — c'est tout ce qui compte ici.
## ⚠️ Un nœud qui n'est pas une unité est simplement traversé, sans un mot : une carte contient aussi ses décors.
static func recueillir(racine: Node) -> Array[FicheEntite]:
	var unites: Array[FicheEntite] = []
	if racine == null:
		return unites
	_ramasser(racine, unites)
	return unites


@warning_ignore("shadowed_variable")
static func _ramasser(noeud: Node, unites: Array[FicheEntite]) -> void:
	if noeud is UniteStrategique:
		var portee: FicheEntite = (noeud as UniteStrategique).unite()
		if portee != null:
			unites.append(portee)
	for enfant in noeud.get_children():
		_ramasser(enfant, unites)


## ⭐⭐⭐ …ET DEPUIS UN FICHIER DE SCÈNE, SANS CARTE À CRÉER (21 déc. 2026, question de l'auteur : « je ne sais pas
## comment tester en mode debug sans créer de map »).
##
## Une unité rangée dans `res://Scenes/Battle/Units/` peut donc entrer sur le plateau sans qu'aucune carte n'existe :
## on instancie sa scène, on ramasse ce qu'elle porte, et on la libère aussitôt. C'est la même porte que le
## ramasseur, appliquée à une scène au lieu d'une carte en cours de jeu.
##
## ⚠️⚠️ IL FAUT ENTRER LA SCÈNE DANS L'ARBRE pour que ses unités naissent : c'est `_ready` qui les construit (voir
## plus haut). On la libère ensuite — et c'est sans danger : les fiches rendues sont des RESSOURCES indépendantes, pas
## des morceaux du nœud.
static func depuis_une_scene(chemin: String, arbre: SceneTree) -> Array[FicheEntite]:
	var unites: Array[FicheEntite] = []
	if arbre == null or chemin.is_empty() or not ResourceLoader.exists(chemin):
		return unites
	var scene: PackedScene = load(chemin)
	if scene == null:
		return unites
	var racine := scene.instantiate()
	if racine == null:
		return unites
	arbre.root.add_child(racine)
	unites = recueillir(racine)
	racine.queue_free()
	return unites
