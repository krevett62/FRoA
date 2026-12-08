extends Control

## LE HARNAIS DE LA FICHE FATIGUÉE — pour VOIR ce que la fatigue écrit réellement sur une fiche.
##
## ⭐⭐ L'auteur signale : « la fatigue semble toujours affecter les stats (for, dex, etc...) en plus des
## jets qui étaient demandés au départ (attaque, défenses, dd, initiative) ». Le MOTEUR a été mesuré :
## à 60 de fatigue, `get_stat_totale("force")` et ses sœurs ne bougent pas — seuls les jets baissent.
## Reste donc la question de l'AFFICHAGE : ce harnais ouvre la vraie fiche d'un personnage fatigué et
## imprime EXACTEMENT le texte de son onglet Caractéristiques, puis le montre à l'écran.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, et la fiche s'ouvre en
## lecture seule.

const CHEMIN_POPUP := "res://Scenes/Hub/popup_fiche_perso.tscn"

## Le roster dont on duplique le combattant : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## La fatigue à poser : 60 franchit le premier palier (Fatigué, −2 à tous les jets).
const FATIGUE := 60.0


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8

	var perso: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	perso.nom = "Fatigué"
	perso.fatigue = 0.0
	Fatigue.rafraichir(perso)
	var avant := _les_totaux(perso)
	perso.fatigue = FATIGUE
	Fatigue.rafraichir(perso)
	var apres := _les_totaux(perso)

	print("Palier : ", Fatigue.get_texte(perso.fatigue))
	print("--- Les totaux qui CHANGENT avec la fatigue ---")
	for cle in avant:
		if avant[cle] != apres[cle]:
			print("  ", cle, " : ", avant[cle], " -> ", apres[cle])
	print("--- Les CARACTÉRISTIQUES (elles ne doivent PAS changer) ---")
	for cle in ["force", "dexterite", "constitution", "intelligence", "sagesse", "chance", "agilite", "mental"]:
		print("  ", cle, " : ", avant[cle], " -> ", apres[cle])

	var popup: PopupFichePerso = (load(CHEMIN_POPUP) as PackedScene).instantiate()
	add_child(popup)
	await get_tree().process_frame
	popup.ouvrir(perso, true)
	print("--- TEXTE DE L'ONGLET CARACTÉRISTIQUES TEL QU'IL S'AFFICHE ---")
	print(popup.call("_texte_onglet_caracteristiques"))


## Toutes les valeurs qu'une fiche peut montrer, lues par le même chemin que les écrans.
func _les_totaux(perso: FicheEntite) -> Dictionary:
	var valeurs := {}
	for cle in [
		"force", "dexterite", "constitution", "intelligence", "sagesse", "chance", "agilite", "mental",
		"classe_armure", "attaque", "magie", "defense", "mdf", "initiative", "degats", "dd",
		"attaque_sort", "vigueur", "reflexe", "volonte", "perception", "crochetage",
	]:
		valeurs[cle] = perso.get_stat_totale(cle)
	return valeurs
