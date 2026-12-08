extends Control

## ⭐⭐ HARNAIS : LE TEMPLE D'UN LIEU QUI CHOISIT SES SACREMENTS ET SES PRIX.
##
## Deux demandes de l'auteur tiennent dans cette capture :
##   • « la liste des services disponibles dans la ficheSite (benedition, shield, soins, poison, etc…) »
##     — avec le soin des maladies, qui est neuf ;
##   • « mettre un réglage comme pour l'auberge pour les prix ».
##
## ⭐ On donne à Cendregarde une COPIE d'elle-même, réglée comme un village : trois sacrements et 50 %
## plus cher. Rien n'est écrit dans les ressources du projet (voir FicheSite.duplicate).
##
## `village = false` montre le temple complet au prix normal, pour comparer les deux d'un coup d'œil.

## Le temple d'un village (restreint et majoré) ou celui de la grande ville (tout, au prix des règles).
var village := true

## Le roster dont on duplique un fidèle : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais temple"

	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Fidèle"
	fiche.pv_actuels = maxi(1, fiche.pv_max - 4) # de quoi avoir un soin à demander
	GameState.guilde_personnages.append(fiche)
	var equipe := GameState.creer_equipe("Les Fidèles")
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	var ville: FicheSite = (DefinitionsSites.get_site("cendregarde") as FicheSite).duplicate(true)
	if village:
		ville.services_temple = ["soin", "benediction", "maladie"] as Array[String]
		ville.majoration_prix_temple = 1.5
	GameState.site_actuel = ville
	GameState.definir_site_equipe(equipe, ville)

	var temple := (load(GameConstants.TEMPLE_HUB) as PackedScene).instantiate()
	add_child(temple)
	await get_tree().process_frame
	await get_tree().process_frame

	_dire_ce_qu_on_voit(temple, ville)


## Un harnais de regard dit ce qu'il a trouvé plutôt que de rester muet : sans cela, une capture ne
## montrerait qu'un écran, sans la donnée qui explique pourquoi il est celui-là.
func _dire_ce_qu_on_voit(temple: Node, ville: FicheSite) -> void:
	print("Lieu : ", ville.nom, " | sacrements déclarés : ", ville.services_temple,
		" | majoration : ", ville.majoration_prix_temple)
	var boutons := temple.find_children("Service_*", "Button", true, false)
	print("Sacrements proposés : ", boutons.size())
	for enfant in boutons:
		var bouton := enfant as Button
		if bouton != null:
			print("  ", bouton.name, " → « ", bouton.text, " »")
