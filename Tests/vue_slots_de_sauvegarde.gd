extends Control

## LE HARNAIS DE L'ÉCRAN DE CHARGEMENT — pour VOIR les deux modes de sauvegarde côte à côte.
##
## ⭐ Il monte DEUX parties : une en mode MANUEL, avec sa sauvegarde automatique (la ligne « ↳ » que ce
## harnais existe pour montrer), et une en mode HARDCORE, qui n'en a pas — c'est justement la différence.
##
## ⚠️ Comme tous les harnais du projet, il ISOLE tout : le dossier des sauvegardes ET le fichier des options.
## Une vue de contrôle ne doit jamais écrire dans la partie du joueur.

const CHEMIN_SLOTS := "res://Scenes/Menu/save_slots.tscn"

## Le roster dont on duplique les combattants : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

const DOSSIER_TEST := "user://sauvegardes_test"


func _ready() -> void:
	GameState.dossier_sauvegardes = DOSSIER_TEST
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = DOSSIER_TEST + "/options_test.cfg"
	_nettoyer_le_dossier()

	# 1. UNE PARTIE MANUELLE : son slot, puis une écriture automatique — qui, en mode manuel, va dans
	#    l'autosave du slot et laisse le slot intact. C'est ce que le jeu fait tout seul en jouant.
	_une_partie(1, GameConstants.ModeSauvegarde.MANUEL, "Les Prudents", 3)
	GameState.gold = 640
	GameState.sauvegarder_partie(1)

	# 2. UNE PARTIE HARDCORE : rien de plus à écrire, puisque le slot EST la sauvegarde automatique.
	_une_partie(2, GameConstants.ModeSauvegarde.HARDCORE, "Les Acharnés", 4)

	var ecran: Control = (load(CHEMIN_SLOTS) as PackedScene).instantiate()
	add_child(ecran)


## Monte une partie dans un slot, avec son mode et un début d'équipe.
func _une_partie(slot: int, mode: GameConstants.ModeSauvegarde, nom: String, combien: int) -> void:
	Options.set_mode_par_defaut(mode)
	GameState.nouvelle_partie(slot, nom)
	for i in range(combien):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "%s %d" % [nom.trim_prefix("Les "), i + 1]
		GameState.guilde_personnages.append(fiche)
	GameState.gold = 250 * slot
	GameState.sauvegarder_manuellement(slot)


func _nettoyer_le_dossier() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_TEST)
	var dossier := DirAccess.open(DOSSIER_TEST)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		dossier.remove(fichier)
