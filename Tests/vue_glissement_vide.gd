extends Control

## ⭐⭐ LA FIN D'UN COMBAT, QUAND IL N'Y A PLUS RIEN À GLISSER — un HARNAIS, pas un test : ce qu'on vérifie
## est une LIGNE DU JOURNAL DU MOTEUR, pas une valeur (voir Tests/test_slots_monstres.gd pour la règle).
##
## ⚠️ LE DÉFAUT, signalé par l'auteur le 12 déc. 2026 : `Combat._mettre_a_jour_affichage_monstres` créait son
## Tween AVANT de savoir s'il aurait de quoi l'animer. Quand le dernier monstre tombe, plus aucun emplacement
## n'est posé — et le Tween démarrait VIDE, ce que Godot écrit en ROUGE :
##
##     ERROR: step: Tween (bound to /root/Combat): started with no Tweeners.
##
## Elle revenait à chaque fin de combat et noyait les vraies erreurs.
##
## ⚠️ On monte le VRAI écran de combat (comme Tests/vue_combat) et on lui RETIRE ses ennemis : c'est
## exactement la situation visée. Ce qu'on lit à la sortie, c'est le journal de Godot.
##
## ⚠️ Le roster et la partie sont isolés (user://sauvegardes_test, slot 8), comme dans les autres harnais.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"
const RENCONTRE := "res://Resources/Encounters/d20_custom/embuscade_route.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais glissement"
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Combattants")
	for i in range(4):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Combattant %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	var table: FicheRencontre = load(RENCONTRE)
	GameState.rencontre_en_cours = table.tirer_rencontre()
	GameState.attaque_surprise_enabled = false

	var combat: Control = (load(GameConstants.BATTLE_SCREEN) as PackedScene).instantiate()
	add_child(combat)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout

	print("=== AVANT (les monstres sont en place) ===")
	print("   groupes ennemis : %d" % combat.groupes_ennemis.size())
	print("   première disposition posée : %s" % combat._disposition_posee)

	# ⚠️ ON RETIRE LES ENNEMIS : c'est la fin d'un combat. La mise à jour n'aura plus RIEN à poser — et c'est
	# là que le Tween vide se créait.
	combat.groupes_ennemis.clear()
	combat._mettre_a_jour_affichage_monstres()
	print("=== APRÈS LA MISE À JOUR ===")
	print("   glissement : %s" % (
		"aucun (c'est ce qu'on veut)" if combat._glissement == null else str(combat._glissement)
	))

	# ⚠️ ON ATTEND DEUX IMAGES : c'est au PREMIER PAS de l'arbre que Godot signale un Tween vide.
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== si une ligne « started with no Tweeners » est apparue, le défaut est revenu ===")
