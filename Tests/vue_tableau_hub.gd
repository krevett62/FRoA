extends Control

## LE HARNAIS DU TABLEAU DES PERSONNAGES — pour VOIR la colonne FATIGUE sur les écrans qui
## l'affichent (auberge, taverne, temple, voir TableauPersonnages).
##
## ⭐ Il garnit l'équipe de QUATRE personnages dont la fatigue couvre les quatre paliers (Frais,
## Fatigué, Épuisé, Rompu) : c'est la seule façon de vérifier à l'œil que la colonne tient dans sa
## largeur, que l'en-tête « Fatigue » n'est pas rogné, et que le tableau ne déborde pas du panneau de
## l'auberge. On ouvre l'auberge sans rien cliquer — le tableau reste donc visible.

const CHEMIN_AUBERGE := "res://Scenes/Hub/inn_screen.tscn"

## ⭐ LE SYSTÈME DONT ON VEUT VOIR LE TABLEAU : le d20 porte la colonne FATIGUE, le d100 n'en a
## aucune (il ignore complètement l'usure, voir Fatigue.est_geree). Basculer cette seule ligne suffit
## à comparer les deux tableaux.
const SYSTEME := GameConstants.SystemeRegles.D20

## ⭐ LES CLASSES DES QUATRE LIGNES : c'est avec elles que la colonne « Classe » montre ce qu'elle
## montre en jeu (« Clé N2 »), et qu'on voit VRAIMENT si la valeur de l'attaque se décolle d'elle —
## c'est le défaut que l'auteur a signalé sur sa capture : « Clé NI +3 » se lisait d'un seul mot.
const CLASSES := [
	GameConstants.Classes.CLERC,
	GameConstants.Classes.GUERRIER,
	GameConstants.Classes.MAGE,
	GameConstants.Classes.VOLEUR,
]


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = SYSTEME
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais tableau"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Fatigués")
	var rang := 0
	for nom in ["Arnaud", "Brunehaut", "Cedric", "Damien"]:
		var perso := _un_membre(nom, CLASSES[rang % CLASSES.size()])
		rang += 1
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	# ⭐⭐ LA PREUVE DE LA RÈGLE, À L'ÉCRAN : une SECONDE équipe, garée au donjon. L'auberge ne doit
	# PAS la proposer (une équipe qui campe dehors n'a ni lit ni soin — voir
	# GameState.get_equipes_a_l_auberge), alors qu'elle est bien dans le roster de la guilde.
	var couches := GameState.creer_equipe("Les Couchés")
	var absent := _un_membre("Absent", GameConstants.Classes.GUERRIER)
	GameState.guilde_personnages.append(absent)
	GameState.ajouter_membre(couches, absent)
	GameState.definir_site_equipe(couches, DefinitionsSites.get_site("cryptes_cendregarde"))
	GameState.parker_equipe(couches)

	# ⭐ QUATRE PALIERS, QUATRE LIGNES : la colonne Fatigue doit les distinguer d'un coup d'œil.
	var membres := equipe.membres
	if membres.size() >= 4:
		membres[1].ajouter_fatigue(Fatigue.SEUIL_FATIGUE + 5)
		membres[2].ajouter_fatigue(Fatigue.SEUIL_EPUISE + 5)
		membres[3].ajouter_fatigue(Fatigue.FATIGUE_MAX)

	var auberge: Control = (load(CHEMIN_AUBERGE) as PackedScene).instantiate()
	add_child(auberge)


func _un_membre(nom: String, classe: GameConstants.Classes) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.classe = classe
	perso.level = 2
	perso.pv_max = 20
	perso.pv_actuels = 15
	perso.force = 16
	perso.dexterite = 12
	perso.classe_armure = 12
	perso.bonus_attaque = 3
	perso.fatigue = 0.0
	return perso
