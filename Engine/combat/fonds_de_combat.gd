class_name FondsDeCombat
extends RefCounted

## Le fond d'un combat, et sa provenance. La règle vit dans `Engine` pour ses deux clients : le crawler
## (`Scenes/Battle/combat.gd`) et le combat tactique (`Scenes/Battle/combat_tactical.gd`).
##
## Les trois sources, dans l'ordre (voir `choisir`) :
##   1. la capture faite par la scène d'où l'on vient (le couloir du donjon, la carte du monde) : le vrai
##      décor, celui qu'on avait sous les yeux ;
##   2. les fonds déclarés par le NIVEAU en cours (`FicheNiveau.battle_backgrounds`), posés par le donjon ou
##      par la région sur la carte du monde ;
##   3. la réserve générale, dans `Assets/Backgrounds/Battle`.
##
## Une scène qui ne veut pas de la capture (un plateau vu de dessus : la capture est une vue à la première
## personne, prise dans le couloir) compose les deux dernières marches elle-même : `du_niveau()` puis
## `de_reserve()`.

## La réserve générale : les fonds d'un combat qui n'en a pas de meilleur.
##
## La liste est un dossier, pas une liste de chemins : il est déclaré dans `constants.gd`
## (`GameConstants.DOSSIER_FONDS_DE_COMBAT`, avec celui du popup), si bien qu'ajouter, renommer ou déplacer une
## image ne demande aucune ligne de code.
##
## La lecture est celle de tout le projet (`FileUtils.get_files_in_dir`), le seul lister qui connaisse la règle
## de l'export, où une image rangée devient un `.remap`. On la garde en mémoire : un dossier ne change pas
## pendant une partie.
static var _chemins_de_la_reserve: Array[String] = []

static func fonds_disponibles() -> Array[String]:
	if _chemins_de_la_reserve.is_empty():
		_chemins_de_la_reserve = FileUtils.get_files_in_dir(
			GameConstants.DOSSIER_FONDS_DE_COMBAT, ["png"]
		)
	return _chemins_de_la_reserve


## Le fond du COMBAT EN COURS — la règle du crawler, dans l'ordre de ses trois sources.
static func choisir() -> Texture2D:
	if GameState.fond_combat_texture != null:
		return GameState.fond_combat_texture
	var celui_du_niveau := du_niveau()
	if celui_du_niveau != null:
		return celui_du_niveau
	return de_reserve()


## Le fond que le LIEU impose, tiré au hasard dans sa liste — ou null quand il n'en déclare aucun (c'est
## alors la réserve qui répond).
##
## La liste est celle que la scène d'où l'on vient a posée dans `GameState.fonds_combat_niveau` : le donjon
## y met les fonds de son étage, la carte du monde ceux de sa région. Elle lit donc ce que le lieu a déjà dit.
static func du_niveau() -> Texture2D:
	var fonds_du_niveau: Array[Texture2D] = GameState.fonds_combat_niveau
	if fonds_du_niveau.is_empty():
		return null
	return fonds_du_niveau.pick_random()


## Un fond de la réserve générale, tiré au hasard dans le dossier de la réserve (voir `fonds_disponibles`).
## Un dossier vidé rend null plutôt que de faire tomber le combat : c'est le zéro du projet.
static func de_reserve() -> Texture2D:
	var chemins := fonds_disponibles()
	if chemins.is_empty():
		return null
	return load(chemins.pick_random()) as Texture2D


## La réserve propre à la fenêtre d'animation du combat (`res://Assets/Backgrounds/Battle/FE/`).
##
## Elle ne remplace rien : `de_reserve()` reste la réserve des autres écrans de combat, et celle-ci ne sert
## qu'à la fenêtre d'un coup, seulement quand ni la mission, ni son terrain, ni le lieu n'ont déclaré de fond
## (voir `CombatTactique._l_image_du_popup`).
##
## La liste est lue dans le dossier, jamais écrite ici, par `FileUtils.get_files_in_dir` (voir
## `GameConstants.fichiers_de`). Elle est gardée en mémoire : la fenêtre s'ouvre à chaque coup porté, et un
## dossier vidé après coup ne la rafraîchit donc pas.
static var _chemins_du_popup: Array[String] = []

static func fonds_du_popup() -> Array[String]:
	if _chemins_du_popup.is_empty():
		_chemins_du_popup = FileUtils.get_files_in_dir(GameConstants.DOSSIER_FONDS_DU_POPUP, ["png"])
	return _chemins_du_popup


## Un fond de la réserve du popup, tiré au hasard — ou `null` quand le dossier est absent ou vidé, et
## l'appelant retombe alors sur la réserve générale (`de_reserve`). Jamais d'erreur pour un dossier manquant :
## c'est la règle de `FileUtils`, et une image absente ne doit pas empêcher un coup de se montrer.
static func de_reserve_du_popup() -> Texture2D:
	var fonds := fonds_du_popup()
	if fonds.is_empty():
		return null
	# `pick_random` existe sur `Array`, pas sur `PackedStringArray` : la liste est donc celle que `FileUtils` rend
	# déjà (`Array[String]`), sans conversion.
	return load(fonds.pick_random()) as Texture2D
