class_name Options
extends RefCounted

## ⭐⭐⭐ LES RÉGLAGES DU JOUEUR, ceux qui valent pour les parties À VENIR (demande de l'auteur, 7 déc.
## 2026 : l'écran d'options du menu principal). Ils vivent dans un fichier à part, `user://options.cfg`,
## et JAMAIS dans une sauvegarde : changer un réglage ici ne touche aucune partie en cours.
##
## ⚠️⚠️ NE PAS CONFONDRE AVEC GameConstants : une CONSTANTE se règle dans le code, c'est le point de
## départ d'une installation neuve ; un RÉGLAGE se règle en jeu, et le fichier garde le choix du joueur.
## C'est la constante qui donne la valeur de DÉPART, lue quand le fichier n'existe pas encore.
##
## ⚠️ Il n'y a qu'un réglage pour le moment (le mode de sauvegarde des nouvelles parties). La base est
## posée exprès : en ajouter un, c'est une clé et deux fonctions, pas un nouveau système.

const CHEMIN_DEFAUT: String = "user://options.cfg"
const SECTION: String = "jeu"
const CLE_MODE: String = "mode_sauvegarde_par_defaut"

## Le fichier des options. ⚠️ Modifiable, comme `GameState.dossier_sauvegardes` : c'est ainsi qu'un test
## écrit dans SON fichier au lieu de celui du joueur (voir Tests/test_modes_de_sauvegarde.gd).
static var chemin: String = CHEMIN_DEFAUT


## Relit le fichier, ou rend un ConfigFile vide s'il n'existe pas encore (le cas d'une installation
## neuve, et celui d'un joueur qui n'a jamais ouvert l'écran d'options).
static func _lire() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(chemin)
	return config


## ⭐⭐⭐ LE MODE DE SAUVEGARDE DES PARTIES À VENIR — celui que recevra la prochaine partie créée (voir
## GameState.nouvelle_partie). ⚠️ Il ne change RIEN à une partie déjà commencée : son mode est dans sa
## sauvegarde, et c'est elle qui décide (voir SaveData.mode_sauvegarde).
static func get_mode_par_defaut() -> GameConstants.ModeSauvegarde:
	var depart := GameConstants.ModeSauvegarde.MANUEL if GameConstants.SAUVEGARDE_MANUELLE \
		else GameConstants.ModeSauvegarde.HARDCORE
	return _lire().get_value(SECTION, CLE_MODE, depart) as GameConstants.ModeSauvegarde


static func set_mode_par_defaut(mode: GameConstants.ModeSauvegarde) -> void:
	var config := _lire()
	config.set_value(SECTION, CLE_MODE, int(mode))
	# ⚠️⚠️ LE DOSSIER PEUT NE PAS EXISTER, ET `ConfigFile.save` NE LE CRÉE PAS : il échoue alors sur
	# ERR_FILE_CANT_OPEN, sans rien dire de plus. C'est le cas d'un dossier d'options redirigé par un test,
	# ou d'un dossier de sauvegardes effacé à la main. On le crée donc, comme le fait déjà l'écriture des
	# sauvegardes (voir GameState._assurer_dossier_sauvegardes).
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var erreur := config.save(chemin)
	if erreur != OK:
		push_error("Impossible d'écrire les options (%s) : %s" % [chemin, str(erreur)])
