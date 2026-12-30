class_name MusiquesDeCombat
extends RefCounted

## La musique d'un combat, et sa provenance — le pendant sonore de `FondsDeCombat`.
##
## DEUX SOURCES, dans l'ordre (voir `pour_le_combat_en_cours`) :
##   1. LA RENCONTRE : `FicheRencontre.musique`, quand la fiche qui a lancé ce combat en déclare une. C'est le
##      cas des rencontres qui portent leur musique à elles (la plupart), retrouvée par
##      `GameState.butin_du_combat.fiche_rencontre` — le même contexte que son trésor ;
##   2. LA RÉSERVE : un tirage au hasard dans un DOSSIER (`GameConstants.DOSSIER_MUSIQUES_DE_COMBAT`), comme
##      les fonds de combat. Un combat sans fiche (l'arène de mise au point), une rencontre qui ne déclare
##      rien, un gardien de salle : la réserve répond.
##
## Dossier absent ou vidé, ou aucune donnée nulle part : la règle rend `null` et RIEN n'est joué. C'est le zéro
## du projet (voir `FondsDeCombat.de_reserve`).

## La liste du dossier est gardée en mémoire : un dossier ne change pas pendant une partie. `dossier` est la
## variable que les essais redirigent vers leur propre dossier (`SocleDuProjet` la remet au défaut).
static var dossier: String = GameConstants.DOSSIER_MUSIQUES_DE_COMBAT
static var _chemins: Array[String] = []
static var _dossier_lu: String = ""

## Les extensions qu'un flux audio peut prendre dans un dossier de musiques.
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]


## Oublie la liste lue : à appeler après avoir changé `dossier` ou déposé/retiré un fichier d'essai.
static func vider_le_cache() -> void:
	_chemins.clear()
	_dossier_lu = ""


## Les chemins des musiques de la réserve, triés : la liste est le dossier (`FileUtils.get_files_in_dir`), jamais
## une liste écrite à la main. Un dossier absent rend une liste vide, sans erreur.
static func musiques_disponibles() -> Array[String]:
	if _dossier_lu != dossier or _chemins.is_empty():
		_chemins = FileUtils.get_files_in_dir(dossier, EXTENSIONS)
		_chemins.sort()
		_dossier_lu = dossier
	var copie: Array[String] = []
	copie.assign(_chemins)
	return copie


## La musique du combat en cours : celle de la rencontre d'où il est tiré, sinon la réserve.
static func pour_le_combat_en_cours() -> AudioStream:
	return pour(GameState.butin_du_combat)


## La même règle, sur un contexte de butin donné — le seul endroit qui sait où vit la fiche de rencontre d'un
## combat (`ButinDuCombat.fiche_rencontre`). Un combat d'arène (contexte nul) n'a pas de fiche : réserve.
static func pour(contexte: ButinDuCombat) -> AudioStream:
	if contexte != null and contexte.fiche_rencontre != null and contexte.fiche_rencontre.musique != null:
		return contexte.fiche_rencontre.musique
	return de_reserve()


## Une musique de la réserve, tirée au hasard — ou `null` quand le dossier est absent ou vide.
static func de_reserve() -> AudioStream:
	var chemins := musiques_disponibles()
	if chemins.is_empty():
		return null
	var flux := load(chemins.pick_random()) as AudioStream
	return flux
