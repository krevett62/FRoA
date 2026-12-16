extends Control

## ⭐⭐⭐ HARNAIS : LES TROIS SAUVEGARDES DU d20, À L'ÉCRAN.
##
## Écrit après le signalement de l'auteur du 16 déc. 2026 — « J'ai de nouveau des problèmes sur le calcul
## des jets de sauvegardes en d20… Pourtant il me semble que tu avais déjà corrigé ça » —, sur une fiche
## de mage elfe de niveau 100 qui affichait « VIG +0 (10), REF +0 (10), VOL +0 (10) ».
##
## ⚠️⚠️ LA LEÇON DE CETTE SAISIE (elle vaut pour tout harnais de fiche) : **monter la fiche COMME LE JEU LA
## MONTE**, jamais à moitié. La première fois, une fiche bricolée à la main donnait un résultat qui n'avait
## rien à voir avec le jeu, et l'on a cherché un bug de calcul qui n'existait pas. Ici : `appliquer_race()`
## puis `appliquer_definition_classe()` (le chemin de la création), ET SEULEMENT ENSUITE les valeurs de
## l'essai et le niveau, comme le fait l'atelier.
##
## Ce qu'on doit lire à l'écran, pour un mage elfe de niveau 100 avec les caractéristiques ci-dessous :
##   • la Vigueur suit la CONSTITUTION (la meilleure de Force/Constitution) ;
##   • les Réflexes suivent la DEXTÉRITÉ (la meilleure d'Intelligence/Dextérité) ;
##   • la Volonté suit la SAGESSE, PLUS la maîtrise du mage (« +2 + niveau/4 »), qui grandit avec le niveau.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le personnage est fabriqué en mémoire, et les
## sauvegardes du JOUEUR sont redirigées vers le dossier de test (les trois chemins d'écriture).

func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"

	var fiche := FicheEntite.new()
	fiche.nom = "Mage elfe de niveau 100"
	fiche.classe = GameConstants.Classes.MAGE
	fiche.race = GameConstants.Races.ELFE
	# 1. Le CHEMIN DE LA CRÉATION, dans son ordre : la race, puis la classe.
	fiche.appliquer_race()
	fiche.appliquer_definition_classe()
	# 2. Puis les valeurs de l'essai, comme l'atelier de debug les pose : les caractéristiques, le niveau.
	fiche.force = 16
	fiche.constitution = 18
	fiche.dexterite = 27
	fiche.intelligence = 49
	fiche.sagesse = 38
	fiche.chance = 23
	fiche.level = 100
	fiche.pv_max = 120
	fiche.pv_actuels = 120

	print("champs de la fiche : vigueur=", fiche.vigueur, " reflexe=", fiche.reflexe, " volonte=", fiche.volonte,
		"  (ils ne portent que la TABLE de la classe)")
	print("maîtrises de la classe : ", fiche.sauvegardes_maitrisees)
	for sauvegarde in ["vigueur", "reflexe", "volonte"]:
		print("  %s : table %d + caractéristique %d + maîtrise %d = %d" % [
			sauvegarde, int(fiche.get(sauvegarde)), fiche.get_modificateur_de_sauvegarde(sauvegarde),
			fiche.get_terme_edition(sauvegarde), fiche.get_stat_totale(sauvegarde),
		])

	var fiche_popup := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche_popup)
	fiche_popup.ouvrir(fiche)
	await get_tree().process_frame
	await get_tree().process_frame

	# ⭐ ET CE QUE LA FICHE AFFICHE VRAIMENT — la ligne exacte qu'on lit dans « Défenses ».
	for entree in [["VIG", "vigueur"], ["REF", "reflexe"], ["VOL", "volonte"]]:
		print("ligne affichée : %s %s (%d)" % [
			entree[0],
			GameConstants.formater_modificateur(fiche.get_stat_totale(entree[1])),
			10 + fiche.get_stat_totale(entree[1]),
		])
