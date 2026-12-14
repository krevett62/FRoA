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
