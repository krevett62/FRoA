class_name FondsDeCombat
extends RefCounted

## ⭐⭐⭐ LE FOND D'UN COMBAT, ET D'OÙ IL VIENT (13 déc. 2026).
##
## Cette règle vivait dans l'écran de combat (`Scenes/Battle/combat.gd`), avec ses vingt-quatre chemins
## écrits en dur. Elle est ici parce qu'elle a maintenant DEUX clients : le crawler, et le combat
## tactique qui arrive (`Scenes/Battle/Tactical/`). Une seconde scène n'a pas à dépendre de la première
## pour savoir quel décor se pose derrière elle — et une règle se lit dans `Engine`, pas dans un écran.
##
## LES TROIS SOURCES, DANS L'ORDRE (voir `choisir`) :
##   1. la capture faite par la scène d'où l'on vient (le couloir du donjon, la carte du monde) : c'est le
##      vrai décor, celui qu'on avait sous les yeux ;
##   2. les fonds déclarés par le NIVEAU en cours (`FicheNiveau.battle_backgrounds`), posés par le donjon
##      — c'est par eux qu'un étage impose son ambiance, et par la région sur la carte du monde ;
##   3. la réserve générale, dans `Assets/Backgrounds/Battle` : les combats de mise au point, et tout ce
##      qui n'a rien capturé.
##
## ⭐ UNE SCÈNE QUI NE VEUT PAS DE LA CAPTURE (un plateau vu de dessus, par exemple : la capture est une
## vue à la première personne, prise dans le couloir) compose les deux dernières marches elle-même :
## `du_niveau()` puis `de_reserve()`. Elle n'a qu'à dire pourquoi.

## La réserve générale : les fonds d'un combat qui n'en a pas de meilleur. ⚠️ Les chemins sont écrits en
## toutes lettres (et non lus dans le dossier) parce qu'ils sont VÉRIFIÉS un par un par
## `Tests/test_fonds_combat.gd` : un fond renommé doit se voir tout de suite.
const DISPONIBLES: Array[String] = [
	"res://Assets/Backgrounds/Battle/PSIV/Academy.png",
	"res://Assets/Backgrounds/Battle/PSIV/Beach.png",
	"res://Assets/Backgrounds/Battle/PSIV/Bioplant.png",
	"res://Assets/Backgrounds/Battle/PSIV/Birthvalley.png",
	"res://Assets/Backgrounds/Battle/PSIV/Carnivoroustree.png",
	"res://Assets/Backgrounds/Battle/PSIV/Computer.png",
	"res://Assets/Backgrounds/Battle/PSIV/Desert.png",
	"res://Assets/Backgrounds/Battle/PSIV/Dezolis.png",
	"res://Assets/Backgrounds/Battle/PSIV/Edge.png",
	"res://Assets/Backgrounds/Battle/PSIV/Entrance.png",
	"res://Assets/Backgrounds/Battle/PSIV/Forest.png",
	"res://Assets/Backgrounds/Battle/PSIV/Garubektower.png",
	"res://Assets/Backgrounds/Battle/PSIV/Guardtower.png",
	"res://Assets/Backgrounds/Battle/PSIV/Ladeatower.png",
	"res://Assets/Backgrounds/Battle/PSIV/Mountains.png",
	"res://Assets/Backgrounds/Battle/PSIV/Passageway.png",
	"res://Assets/Backgrounds/Battle/PSIV/Plains.png",
	"res://Assets/Backgrounds/Battle/PSIV/Rykros.png",
	"res://Assets/Backgrounds/Battle/PSIV/Valleymaze.png",
	"res://Assets/Backgrounds/Battle/PSIV/Warehouse.png",
	"res://Assets/Backgrounds/Battle/PSIV/Wreckage.png",
	"res://Assets/Backgrounds/Battle/PSIV/Ziobattle.png",
	"res://Assets/Backgrounds/Battle/PSIV/Ziofort.png",
	"res://Assets/Backgrounds/Battle/PSIV/Zombietown.png",
]


## Le fond du COMBAT EN COURS — la règle du crawler, dans l'ordre de ses trois sources.
static func choisir() -> Texture2D:
	if GameState.fond_combat_texture != null:
		return GameState.fond_combat_texture
	var celui_du_niveau := du_niveau()
	if celui_du_niveau != null:
		return celui_du_niveau
	return de_reserve()


## Le fond que le LIEU impose, tiré au hasard dans sa liste — ou null quand il n'en déclare aucun (une
## donnée muette ne change rien : c'est la réserve qui répondra).
##
## ⚠️ La liste est celle que la scène d'où l'on vient a posée dans `GameState.fonds_combat_niveau` : le
## donjon y met les fonds de son étage, la carte du monde ceux de sa région. Cette fonction ne va donc
## rien chercher elle-même — elle lit ce que le lieu a déjà dit.
static func du_niveau() -> Texture2D:
	var fonds_du_niveau: Array[Texture2D] = GameState.fonds_combat_niveau
	if fonds_du_niveau.is_empty():
		return null
	return fonds_du_niveau.pick_random()


## Un fond de la réserve générale, tiré au hasard. Jamais null tant que `DISPONIBLES` porte un chemin
## valable — ce qu'un test vérifie fichier par fichier.
static func de_reserve() -> Texture2D:
	var chemin: String = DISPONIBLES.pick_random()
	return load(chemin)


## ⭐⭐⭐ LA RÉSERVE PROPRE À LA FENÊTRE D'ANIMATION DU COMBAT (21 déc. 2026, demande de l'auteur : « tu pourrais
## spécifier une autre liste par défaut uniquement pour le popup d'animation (on garde la liste actuelle pour les écrans
## de combat autres) ? » — `res://Assets/Backgrounds/Battle/FE/`).
##
## ⚠️⚠️ ELLE NE REMPLACE RIEN : `DISPONIBLES` et `de_reserve()` restent la réserve des autres écrans de combat, mot
## pour mot. Celle-ci ne sert qu'à la fenêtre d'un coup, et seulement quand ni la mission, ni son terrain, ni le lieu
## n'ont déclaré de fond (voir `CombatTactique._l_image_du_popup`).
##
## ⚠️ LA LISTE EST LUE DANS LE DOSSIER, JAMAIS ÉCRITE ICI : l'auteur y dépose et y retire ses images librement. C'est
## `FileUtils.get_files_in_dir` qui lit — le seul lister du projet qui connaisse la règle de l'export, où une image
## rangée devient un `.remap` (voir le long commentaire de `GameConstants.fichiers_de`).
##
## ⚠️ ON LA GARDE EN MÉMOIRE : c'est une lecture de disque, et la fenêtre s'ouvre à chaque coup porté. Un dossier vidé
## après coup ne la rafraîchit pas — c'est sans importance pour une liste qu'on ne change pas pendant un combat, et
## cela se paie à l'ouverture de la première frappe.
static var _chemins_du_popup: Array[String] = []

static func fonds_du_popup() -> Array[String]:
	if _chemins_du_popup.is_empty():
		_chemins_du_popup = FileUtils.get_files_in_dir(GameConstants.DOSSIER_FONDS_DU_POPUP, ["png"])
	return _chemins_du_popup


## Un fond de la réserve du popup, tiré au hasard — ou `null` quand le dossier est absent ou vidé, et c'est
## l'appelant qui retombe alors sur la réserve générale (`de_reserve`). ⚠️ Jamais d'erreur pour un dossier manquant :
## c'est la règle de `FileUtils`, et une image absente ne doit pas empêcher un coup de se montrer.
static func de_reserve_du_popup() -> Texture2D:
	var fonds := fonds_du_popup()
	if fonds.is_empty():
		return null
	# ⚠️⚠️ `pick_random` EXISTE SUR `Array`, PAS SUR `PackedStringArray` : la liste est donc celle que `FileUtils` rend
	# déjà (`Array[String]`), sans conversion — la version compactée faisait ÉCHOUER le script au chargement, et ce
	# fichier ne se chargeait plus du tout (mesuré, pas supposé).
	return load(fonds.pick_random()) as Texture2D
