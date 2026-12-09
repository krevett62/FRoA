extends Control

## LE HARNAIS DE LA PRÉPARATION DES SORTS — pour VOIR la liste que montrent le camp, l'auberge et la taverne.
##
## ⭐⭐ C'est elle qui doit DIRE QUAND elle prend effet (demande de l'auteur, 10 déc. 2026 : « si je modifie mes
## sorts préparés ils ne doivent changer qu'une fois reposé (le préciser) ») : une phrase en tête, et la marque
## « à partir du prochain repos » sur chaque sort qui vient d'être ajouté.
##
## ⚠️ UN HARNAIS N'ÉCRIT JAMAIS DANS LES FICHES DU PROJET : le lanceur est une COPIE du roster, et la partie
## n'est pas touchée (dossier de sauvegardes détourné, comme tous les harnais).

const ROSTER := "res://Resources/Characters/Roster_d20/mage1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais préparation"

	var mage: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	mage.nom = "Mage d'essai"
	# ⚠️ ON FORCE LA RÈGLE QU'ON VEUT VOIR : c'est elle qui fait apparaître la liste (une classe qui ne
	# mémorise pas ses sorts n'a rien à préparer, et la section serait vide).
	mage.memorisation_requise = true
	if mage.spell_slots_max.is_empty():
		mage.spell_slots_max = [4, 2, 1, 0, 0, 0, 0, 0, 0, 0]
		mage.spell_slots_actuels = mage.spell_slots_max.duplicate()
	# Un sort dans la liste à préparer : c'est ce qui fait écrire « à partir du prochain repos » sur sa ligne.
	if not mage.grimoire_sorts.is_empty():
		mage.memoriser(mage.grimoire_sorts[0])

	var popup: PopupPreparationSorts = preload(
		"res://Scenes/Commun/popup_preparation_sort.tscn"
	).instantiate()
	add_child(popup)
	popup.ouvrir([mage], "Auberge")
