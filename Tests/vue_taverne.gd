extends Control

## LE HARNAIS DE LA GESTION DE L'ÉQUIPE — pour VOIR la réorganisation des équipes.
##
## ⭐ Il garnit DEUX équipes au même endroit (devant Cendregarde) : celle que l'on joue, et une autre qui
## campe là. C'est exactement ce que la règle du même endroit autorise à réorganiser (voir
## GameState.equipes_au_meme_endroit) — donc « Transférer » et « Séparer » doivent être là, et
## « Retirer » aussi (les deux équipes sont à la guilde).
##
## ⚠️ Une TROISIÈME équipe est GARÉE au donjon : elle n'est ni à l'auberge, ni réorganisable d'ici. On
## ouvre la Gestion de l'équipe sans rien cliquer — la liste des membres et ses boutons restent visibles.

const CHEMIN_TAVERNE := "res://Scenes/Hub/tavern_screen.tscn"

## Le roster dont on duplique les combattants : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais taverne"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	# ⭐ L'équipe du TERRAIN est la première de la liste : c'est la situation signalée par l'auteur
	# (« je n'ai aucun bouton pour gérer l'équipe en exploration, et donc je ne peux gérer le
	# regroupement des deux équipes que j'ai créées »). La taverne la présélectionne, et son bouton
	# « Gérer… » doit être là.
	#
	# ⚠️ On ne la rend pas « active » : le moteur le refuse (« Impossible de sélectionner une équipe déjà
	# en exploration ! ») — c'est justement la règle qui rend la gestion par la taverne nécessaire.
	var couches := _une_equipe("Les Couchés", "cryptes_cendregarde", 2)
	GameState.parker_equipe(couches)
	_une_equipe("Les Joués", "cendregarde", 3)
	_une_equipe("Les Campeurs", "cendregarde", 2)

	var taverne: Control = (load(CHEMIN_TAVERNE) as PackedScene).instantiate()
	add_child(taverne)


## Une équipe de `combien` membres, posée au lieu demandé.
func _une_equipe(nom: String, site_id: String, combien: int) -> PartyData:
	var equipe := GameState.creer_equipe(nom)
	for i in range(combien):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "%s %d" % [nom.trim_prefix("Les "), i + 1]
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	equipe.site_id = site_id
	return equipe
