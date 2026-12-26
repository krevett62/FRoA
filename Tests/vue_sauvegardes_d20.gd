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
##   • la Volonté suit la SAGESSE, PLUS le terme de son édition, qui grandit avec le niveau.
##
## ⭐⭐⭐ DEPUIS LE 24 DÉC. 2026, LE MÊME MAGE EST MONTÉ DANS LES DEUX ÉDITIONS QUI DONNENT UN TERME À UNE
## SAUVEGARDE (demande de l'auteur : « en 3ème tu peux faire un truc similaire à la 5ème »). Le tableau
## imprimé les met donc côte à côte — la 5e, sa référence d'origine, et la 3e, dont SEULES les sauvegardes
## reçoivent un terme (voir GameConstants.TERME_SAUVEGARDE_*_EDITION_3).
##
## ⭐ La feuille montrée à l'écran est celle de l'édition ci-dessous ; l'autre n'est qu'imprimée. Un mot à
## changer, et c'est l'autre qu'on regarde.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le personnage est fabriqué en mémoire, et les
## sauvegardes du JOUEUR sont redirigées vers le dossier de test (les trois chemins d'écriture).

## L'édition dont la FEUILLE DE PERSONNAGE est ouverte à la fin. L'autre édition est seulement imprimée.
const EDITION_A_L_ECRAN: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_5


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"

	print("TERMES DES SAUVEGARDES — 3e maîtrisée « %s » · 3e ordinaire « %s » · la 4e et la 5e sont en code"
		% [
			GameConstants.TERME_SAUVEGARDE_MAITRISEE_EDITION_3,
			GameConstants.TERME_SAUVEGARDE_ORDINAIRE_EDITION_3,
		])
	var cinq := _fiche_du_mage(GameConstants.EditionD20.EDITION_5)
	var trois := _fiche_du_mage(GameConstants.EditionD20.EDITION_3)
	_montrer("5e — la référence de ce harnais", cinq)
	_montrer("3e — le terme ajouté le 24 déc. 2026", trois)

	var fiche_montree: FicheEntite = (
		trois if EDITION_A_L_ECRAN == GameConstants.EditionD20.EDITION_3 else cinq
	)
	var fiche_popup := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche_popup)
	fiche_popup.ouvrir(fiche_montree)
	await get_tree().process_frame
	await get_tree().process_frame

	# ⭐ ET CE QUE LA FICHE AFFICHE VRAIMENT — la ligne exacte qu'on lit dans « Défenses ».
	print("— FEUILLE AFFICHÉE : %s —" % GameConstants.get_nom_edition(fiche_montree.get_edition()))
	for entree in [["VIG", "vigueur"], ["REF", "reflexe"], ["VOL", "volonte"]]:
		print("ligne affichée : %s %s (%d)" % [
			entree[0],
			GameConstants.formater_modificateur(fiche_montree.get_stat_totale(entree[1])),
			10 + fiche_montree.get_stat_totale(entree[1]),
		])


## Le mage elfe de ce harnais, monté COMME LE JEU LE MONTE (voir la leçon en tête de fichier), puis basculé
## dans l'édition demandée — c'est le geste de l'atelier : la classe pose son édition, l'essai la change
## après coup (sans quoi `appliquer_definition_classe` la remettrait à celle de la classe).
func _fiche_du_mage(edition: GameConstants.EditionD20) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Mage elfe de niveau 100"
	fiche.classe = GameConstants.Classes.MAGE
	fiche.race = GameConstants.Races.ELFE
	# 1. Le CHEMIN DE LA CRÉATION, dans son ordre : la race, puis la classe.
	fiche.appliquer_race()
	fiche.appliquer_definition_classe()
	# 2. Puis les valeurs de l'essai, comme l'atelier de debug les pose : l'édition, les caractéristiques,
	#    le niveau.
	fiche.edition = edition
	fiche.force = 16
	fiche.constitution = 18
	fiche.dexterite = 27
	fiche.intelligence = 49
	fiche.sagesse = 38
	fiche.chance = 23
	fiche.level = 100
	fiche.pv_max = 120
	fiche.pv_actuels = 120
	return fiche


## Les trois sauvegardes d'une fiche, maillon par maillon : ce que le champ porte, ce que la
## caractéristique apporte, ce que l'ÉDITION ajoute, et le total qui en sort.
func _montrer(titre: String, fiche: FicheEntite) -> void:
	print("— %s —" % titre)
	print("champs de la fiche : vigueur=%d reflexe=%d volonte=%d  (ils ne portent que la TABLE de la classe)"
		% [fiche.vigueur, fiche.reflexe, fiche.volonte])
	print("maîtrises de la classe : %s" % str(fiche.sauvegardes_maitrisees))
	for sauvegarde in ["vigueur", "reflexe", "volonte"]:
		print("  %s : table %d + caractéristique %d + terme %d = %d" % [
			sauvegarde, int(fiche.get(sauvegarde)), fiche.get_modificateur_de_sauvegarde(sauvegarde),
			fiche.get_terme_edition(sauvegarde), fiche.get_stat_totale(sauvegarde),
		])
