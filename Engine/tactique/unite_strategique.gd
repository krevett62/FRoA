@tool
class_name UniteStrategique
extends Node2D


## Menu de `palette`, calculé depuis le catalogue : ce nœud est `@tool` pour que l'inspecteur
## construise son instance et appelle cette fonction — les noms des variantes vivent dans
## `GameConstants.NOMS_DES_PALETTES`, à côté des couleurs (voir `MenusDeLInspecteur`).
## C'est aussi pourquoi `_ready` ne fait rien dans l'éditeur.
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "palette":
		MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_DES_PALETTES)

## Une unité du mode stratégique : son MODÈLE, son NIVEAU, sa GRAINE et son ÉQUIPEMENT.
##
## `Node2D` et non `Node` : une unité posée sur une carte a une position, donnée par la carte qui la
## place au centre d'une case (`position`). Le nœud reste une DONNÉE — il ne se déplace pas et ne se
## dessine pas — mais il occupe le plan, comme un pion sur un plateau.
##
## À l'entrée en scène, l'unité se MONTE seule : niveau 1, puis les niveaux un par un avec les
## fonctions d'un héros (dés, croissance, capacités, réserves). Les ressources ne sont JAMAIS modifiées
## par le jeu : le modèle du disque reste un MODÈLE, ce que le combat manipule est une COPIE (voir
## GroupeEnnemis.instance_de). La montée est MUETTE (`appliquer_le_niveau_de_depart(niveau, true)`) :
## une unité hissée au niveau 5 n'annonce rien aux quêtes du joueur. Elle ne CHOISIT rien (pas de
## points à répartir, dons inutiles), et l'équipement est posé APRÈS la montée, pour qu'un
## `bonus_constitution` d'objet ne soit pas gravé dans des PV gagnés avant lui.

## Le groupe où toute unité se range : un chargeur de niveau les ramasse par lui, sans connaître la
## scène.
const GROUPE: StringName = &"unites_strategiques"

## Le modèle : une `FicheEntite` de NIVEAU 1 (son `.tres` dans le dossier des unités). Jamais modifiée —
## chaque entrée en scène en fait une COPIE.
@export var modele: FicheEntite = null

## LE NIVEAU VOULU : 1 est le modèle tel quel. Au-delà, l'unité monte à l'entrée en scène.
@export_range(1, 99, 1) var niveau: int = 1

## Tirage libre :
##   • coché   : graine ALÉATOIRE — deux entrées en scène ne donnent pas exactement la même unité ;
##   • décoché : on lit `graine`, donc la MÊME unité est toujours montée à l'identique.
@export var graine_aleatoire: bool = true

## La graine FIXE, lue quand `graine_aleatoire` est décoché.
@export var graine: int = 20261221

## CE QUE L'UNITÉ PORTE EN PLUS DE SON MODÈLE : chaque objet va dans l'emplacement qu'IL déclare
## (`FicheItem.emplacement`), donc l'ordre de la liste n'a pas d'importance.
@export var equipement: Array[FicheItem] = []

## La couleur de cette entrée en scène : deux « Warrior » de couleurs différentes peuvent se tenir dans
## la même mission avec un seul `.tres`. Elle s'écrit sur la COPIE, jamais sur le modèle (voir
## `unite()`), et suit l'unité jusqu'au combat — même couleur sur la carte stratégique et dans le duel.
## 0 = aucune : l'unité garde la couleur de son modèle.
## Les noms viennent de `GameConstants.NOMS_DES_PALETTES`, dans le même ordre que les couleurs, et le
## menu se calcule (voir `_validate_property` en tête de fichier).
@export var palette: int = 0

## L'unité construite, gardée pour qu'un même nœud ne la fabrique qu'UNE fois.
var _unite: FicheEntite = null


func _ready() -> void:
	# Rien dans l'éditeur : ce nœud est `@tool` pour le menu de palette seulement — construire une unité
	# et peindre ses images n'y a aucun sens.
	if Engine.is_editor_hint():
		return
	add_to_group(GROUPE)
	# On la construit à l'entrée en scène (le niveau est chargé) ; `unite()` sait la refaire si un
	# appelant arrive avant que les définitions du jeu soient prêtes.
	unite()
	# On donne sa couleur au pion : ses images appartiennent à la SCÈNE de l'unité (un `AnimatedSprite2D`
	# nommé « Sprite », voir `Scenes/Units/Enemy/warrior.tscn`), donc on les peint ici, APRÈS la
	# construction — c'est la copie qui porte la palette. On parcourt tout le sous-arbre : une unité peut
	# porter plusieurs images.
	_appliquer_la_palette_aux_images(self)
	# Et une seconde fois, plus tard dans la frame : une carte peut poser le MODÈLE, l'équipement ou les
	# IMAGES juste après l'entrée en scène, et le pion ne serait alors jamais peint. Le report laisse
	# finir tout ce qui se pose pendant cette frame.
	rafraichir_la_palette.call_deferred()


## Peindre les images de cette unité avec la palette de son entrée en scène (voir `palette`).
## Une seule porte pour tout le projet : `AnimationsDeCreature.appliquer_la_palette`, la même que le
## pion du plateau tactique et la vignette du duel. Muette pour une unité sans palette : la porte retire
## alors le matériau, et l'image reste au pixel près.
func _appliquer_la_palette_aux_images(noeud: Node) -> void:
	var fiche: FicheEntite = unite()
	for enfant in noeud.get_children():
		if enfant is CanvasItem:
			AnimationsDeCreature.appliquer_la_palette(enfant as CanvasItem, fiche)
		_appliquer_la_palette_aux_images(enfant)


## Repeindre les images de cette unité — porte publique, pour un écran qui vient de CHANGER le modèle
## d'une unité déjà en scène (ou de lui poser une image).
## Elle ne fait que repeindre : la couleur se règle sur `palette` et vit sur la COPIE de l'unité (voir
## `unite()`) — avec `palette` à 0, elle retire seulement un matériau s'il y en avait un.
func rafraichir_la_palette() -> void:
	_appliquer_la_palette_aux_images(self)


## L'unité prête à se battre : montée, équipée, et TOUJOURS une copie du modèle.
##
## La construction est PARESSEUSE : si les définitions de classes ne sont pas encore chargées au
## premier appel, la fiche se monte sans classe ; le premier appelant venu redemande alors une unité
## COMPLÈTE.
func unite() -> FicheEntite:
	if _unite == null:
		_unite = fabriquer(modele, niveau, graine_du_moment(), equipement)
		# La couleur de cette entrée en scène, posée sur la COPIE (voir `palette`, plus haut) : c'est le
		# seul endroit où l'unité de CE placement existe, donc le seul où la colorer ne touche ni le
		# modèle du disque ni les autres placements du même monstre.
		if _unite != null and palette > 0:
			_unite.palette = palette
	return _unite


## LA GRAINE EFFECTIVE : -1 quand le tirage est libre (voir `_semer`).
func graine_du_moment() -> int:
	return -1 if graine_aleatoire else graine


## ==============================================================================
## LES DEUX FABRIQUES — la même mécanique, deux points de départ
## ==============================================================================

## Une unité à partir de son modèle (le cas de la scène glissée dans une carte) : on COPIE le modèle
## de niveau 1, on le monte au niveau voulu, on l'équipe.
##
## Le modèle n'est JAMAIS touché : `duplicate(true)` en fait une copie profonde, seule chose que le
## combat modifie. Les paramètres portent les mêmes noms que les champs d'instance — d'où l'annotation
## `@warning_ignore`, sans quoi GDScript signale un masquage à chaque paramètre.
@warning_ignore("shadowed_variable")
static func fabriquer(modele: FicheEntite, niveau: int, graine: int = -1,
		equipement: Array[FicheItem] = []) -> FicheEntite:
	if modele == null:
		return null
	# Le local s'appelle « copie » et non « unite » : un local du même nom que la méthode `unite()` la
	# masque, et GDScript le signale.
	var copie: FicheEntite = modele.duplicate(true)
	_semer(graine)
	copie.appliquer_le_niveau_de_depart(niveau, true)
	_equiper(copie, equipement)
	_desemer(graine)
	return copie


## Une unité à partir de sa seule classe : celle qu'on n'a pas encore écrite en modèle, ou celles
## qu'un scénario demande à la volée (« trois Infantry de niveau 4 »).
##
## Les valeurs de départ de la classe (`DefinitionClasse.points_de_depart`) sont tirées UNE FOIS (un dé
## se relance à chaque lecture) et posées AVANT la naissance, parce que la classe AJOUTE ses propres
## modificateurs par-dessus. Une caractéristique n'est écrite que si la classe la nomme ; les autres
## gardent la base du système, comme dans le mode « aucune répartition ».
@warning_ignore("shadowed_variable")
static func depuis_classe(def_classe: DefinitionClasse, niveau: int = 1, graine: int = -1,
		equipement: Array[FicheItem] = []) -> FicheEntite:
	if def_classe == null:
		return null
	# « neuve » et non « unite » : même raison que dans `fabriquer` — la méthode du nœud serait masquée.
	var neuve := FicheEntite.new()
	neuve.nom = def_classe.nom
	neuve.classe = def_classe.id
	neuve.systeme = def_classe.systeme
	_semer(graine)

	# 1. LES VALEURS DE DÉPART, tirées une seule fois.
	var depart := def_classe.rouler_les_points_de_depart()
	var base := GameConstants.get_base_sans_repartition(def_classe.systeme)
	# Cette ligne doit suivre la classe du joueur, et rien de plus : `DefinitionClasse.points_de_depart`
	# décrit ce qu'une SHAPE (= une classe du jeu) donne à ses troupes, et les clés lues sont les siennes.
	#
	# Les caractéristiques se demandent au SYSTÈME, plus au mode : un mode dit comment se joue une
	# bataille, un système dit comment le monde marche. Le jour où une unité se battra sous d'autres
	# règles, c'est `classe.systeme` qu'il faudra lire ici.
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		if not depart.has(cle):
			continue
		# `_ajouter_stat_base` est le seul chemin d'écriture des caractéristiques de base (celui de la
		# montée de niveau) : on passe par lui, avec l'écart à combler.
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

## GDScript n'a qu'un générateur aléatoire, et il est global : `seed()` le fixe pour tout le jeu, dés
## de combat compris. On sème donc JUSTE AUTOUR de la montée, et on relâche ensuite (`_desemer`) —
## sinon la première unité fabriquée figerait les dés de toute la partie.
## Une graine négative veut dire « tirage libre » : on ne sème rien du tout.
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

## `equiper_item` place l'objet dans l'emplacement que l'OBJET déclare (`FicheItem.emplacement`) : une
## liste dans le désordre donne le même résultat.
@warning_ignore("shadowed_variable")
static func _equiper(unite: FicheEntite, equipement: Array[FicheItem]) -> void:
	for objet in equipement:
		if objet != null:
			unite.equiper_item(objet)


## ==============================================================================
## LE RAMASSEUR — comment une carte livre ses unités au combat
## ==============================================================================

## Toutes les unités posées sous `racine`, montées et prêtes à se battre, DANS L'ORDRE DE L'ARBRE.
##
## C'est la porte que le chargeur d'un niveau appelle : l'ordre de l'arbre est celui de la carte, et
## c'est ce qu'un déploiement veut (« la première posée est la première placée »).
## On parcourt l'arbre à la main, pas par le groupe : `get_nodes_in_group` ne PROMET aucun ordre.
## Un nœud qui n'est pas une unité est simplement traversé : une carte contient aussi ses décors.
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


## Les unités d'un fichier de scène, sans carte à créer : une unité rangée dans
## `res://Scenes/Battle/Units/` entre sur le plateau sans qu'aucune carte n'existe — on instancie sa
## scène, on ramasse ce qu'elle porte, et on la libère aussitôt.
##
## Il faut entrer la scène dans l'ARBRE pour que ses unités naissent (`_ready` les construit) ; les
## fiches rendues sont des RESSOURCES indépendantes, pas des morceaux du nœud.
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
