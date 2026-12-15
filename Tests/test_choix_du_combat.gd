extends Node

## ⭐⭐⭐ LE CHOIX CLASSIQUE / TACTIQUE EST UN RÉGLAGE, PLUS UNE CONSTANTE À ÉDITER (demande de l'auteur,
## 19 déc. 2026 : « mettre le choix classique/tactique dans le fichier de configuration pour ne pas avoir à
## éditer constants à chaque test »).
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER, ET RIEN DE PLUS : sans clé dans le fichier, on joue EXACTEMENT comme avant —
## le réglage répond donc la CONSTANTE de l'auteur, qui est LUE ici et jamais recopiée (elle est amenée à
## changer) ; et avec une clé écrite, c'est l'AUTRE écran qui s'ouvre. Le test ne dit donc jamais « tactique »
## ni « classique » : il dit « l'inverse de ce que dit la constante ».
##
## ⚠️ Comme tout test qui touche un réglage : il écrit dans SON fichier d'options, jamais dans celui du joueur
## (convention du projet, voir Tests/test_modes_de_sauvegarde.gd).

const DOSSIER_TEST: String = "user://test_tmp/choix_du_combat"
const FICHIER_OPTIONS: String = DOSSIER_TEST + "/options_test.cfg"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Le fichier du test, effacé avant chaque essai : c'est ce qui rend le « sans clé » vrai et reproductible,
## quel que soit ce qu'un essai précédent y a laissé.
func _preparer() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_TEST)
	if FileAccess.file_exists(FICHIER_OPTIONS):
		DirAccess.remove_absolute(FICHIER_OPTIONS)
	Options.chemin = FICHIER_OPTIONS
	# ⚠️ Les autres chemins d'écriture, par prudence : cet essai-ci ne sauvegarde aucune partie, mais rien
	# ici ne doit pouvoir toucher les fichiers du joueur (convention du projet).
	GameState.dossier_sauvegardes = DOSSIER_TEST + "/sauvegardes"
	GameState.slot_actuel = 8


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ SANS CLÉ DANS LE FICHIER : c'est la constante de l'auteur qui décide, et l'écran ouvert est celui
## qu'elle annonce. C'est l'invariant du chantier : personne ne change de jeu en ne touchant à rien.
func test_sans_cle_le_defaut_est_la_constante() -> void:
	_debut("sans clé, le défaut est la constante de l'auteur")
	_preparer()
	_egal(Options.get_combat_tactique(), GameConstants.COMBAT_SUR_LE_PLATEAU,
		"sans clé, le réglage répond la constante de l'auteur")
	_egal(Options.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"sans clé, l'écran de combat est celui de la constante")
	_fin("sans clé, le défaut est la constante de l'auteur")


## ⭐⭐⭐ AVEC LA CLÉ : c'est ELLE qui décide — l'autre écran s'ouvre, et l'auteur n'a plus à éditer ses
## constantes ni pour voir le plateau, ni pour revenir à l'écran d'origine.
func test_avec_la_cle_l_autre_ecran_s_ouvre() -> void:
	_debut("avec la clé, l'autre écran s'ouvre")
	_preparer()
	var autrefois: bool = GameConstants.COMBAT_SUR_LE_PLATEAU
	Options.set_combat_tactique(not autrefois)
	_egal(Options.get_combat_tactique(), not autrefois, "le réglage écrit se relit")
	_egal(Options.ecran_de_combat(),
		GameConstants.BATTLE_SCREEN if autrefois else GameConstants.BATTLE_SCREEN_TACTIQUE,
		"l'écran est l'AUTRE : celui que la constante n'annonce pas")
	# ⚠️ Et on efface la clé : la constante reprend la main. C'est le geste de l'auteur qui rentre chez lui.
	DirAccess.remove_absolute(FICHIER_OPTIONS)
	_egal(Options.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"clé effacée, la constante reprend la main")
	_fin("avec la clé, l'autre écran s'ouvre")
