extends Control

## LE HARNAIS DE LA FICHE **DANS L'AUBERGE** — le chemin réel de l'auteur.
##
## ⚠️ Le harnais `Tests/vue_fiche.tscn` pose la fiche directement sur la racine : il ne pouvait
## donc PAS voir le défaut signalé (« je ne vois plus rien dans le jeu »). La fiche était
## RECADRÉE PAR SON HÔTE : `inn_screen.tscn` portait de vieux offsets centrés (-540/-330/540/330)
## qui écrasaient les siens, et elle partait hors de la fenêtre.
##
## Ici, on passe par la VRAIE auberge : on garnit la guilde, on ouvre l'écran, on appuie sur la
## ligne d'un membre — exactement comme un joueur. Si la fiche est recadrée, ça se voit.

const CHEMIN_AUBERGE := "res://Scenes/Hub/inn_screen.tscn"


func _ready() -> void:
	# ⚠️ Une sauvegarde isolée : l'auberge écrit dans la partie (dormir, fiches).
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais fiche auberge"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var perso := _le_guerrier()
	GameState.guilde_personnages.append(perso)
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	var auberge: Control = (load(CHEMIN_AUBERGE) as PackedScene).instantiate()
	add_child(auberge)
	await get_tree().process_frame

	# La ligne d'un membre de l'auberge EST un bouton (voir inn_screen.gd) : on l'appuie.
	var liste := auberge.find_child("ListeMembres", true, false) as VBoxContainer
	if liste == null or liste.get_child_count() == 0:
		return
	var ligne := liste.get_child(0)
	if ligne is Button:
		(ligne as Button).pressed.emit()


## Un personnage de niveau 3, dont deux objets à très long nom — pour vérifier du même coup que
## rien n'est tronqué dans l'instance de l'auberge.
func _le_guerrier() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Guerrier"
	perso.level = 3
	perso.pv_max = 30
	perso.pv_actuels = 22
	perso.force = 18
	perso.dexterite = 12
	perso.constitution = 14
	perso.intelligence = 10
	perso.sagesse = 11
	perso.chance = 9

	var cotte := _un_objet("Cotte de mailles naine", GameConstants.TypeItem.ARMURE, GameConstants.SlotType.TORSE, 150)
	cotte.poids = 12.5
	cotte.bonus_classe_armure = 4
	perso.equiper_item(cotte)

	perso.inventaire.append(_un_objet("Greataxe", GameConstants.TypeItem.ARME, GameConstants.SlotType.DEUX_MAINS, 30))
	perso.inventaire.append(_un_objet("Greatsword of the Fallen Kings", GameConstants.TypeItem.ARME, GameConstants.SlotType.DEUX_MAINS, 240))
	perso.inventaire.append(_un_objet("Potion de soins", GameConstants.TypeItem.CONSOMMABLE, GameConstants.SlotType.AUCUN, 50))
	return perso


func _un_objet(nom: String, type: GameConstants.TypeItem, emplacement: GameConstants.SlotType, valeur: int) -> FicheItem:
	var item := FicheItem.new()
	item.nom = nom
	item.type = type
	item.emplacement = emplacement
	item.valeur_or = valeur
	item.poids = 1.5
	return item
