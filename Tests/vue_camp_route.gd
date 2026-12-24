extends Control

## LE HARNAIS DU CAMP SUR LA ROUTE — pour regarder les COUCHES.
##
## ⭐⭐ Défaut signalé par l'auteur : « les fiches de personnage passent en partie au-dessus du menu
## camp ». Le camp (z_index 10) et la fiche (z_index 100) sont maintenant classés une fois pour toutes :
## la fiche est ENTIÈREMENT devant, jamais coupée en deux par le camp. Ce harnais ouvre les deux en même
## temps pour le vérifier à l'œil : la carte au fond, le camp au milieu, la fiche devant.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, et les sauvegardes vont dans
## user://sauvegardes_test.

## Le roster dont on duplique les combattants : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Ouvrir aussi une fiche par-dessus ? C'est le sujet d'origine de ce harnais (les couches). Le mettre à
## FAUX montre le camp SEUL — ce qu'il faut pour vérifier qu'il tient dans la fenêtre, sans être recouvert.
var avec_fiche := true

## ⭐⭐ OUVRIR LE CAMP ? (24 déc. 2026) Le camp (940 × 1032, centré) recouvre la CARTE entière, et la fiche
## recouvre le reste : pour regarder le PANNEAU DE LA PARTIE tel qu'il est en exploration — le lieu, l'heure, la
## bourse de l'équipe (`PanneauRessources`, demande de l'auteur) — il faut les mettre TOUS LES DEUX à FAUX.
var avec_camp := true


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais camp"
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Routiers")
	# ⚠️ QUATRE MEMBRES, comme sur la capture de l'auteur (« déborde un peu en haut et en bas ») : c'est le
	# nombre qui remplit l'écran — avec deux Routiers, le camp tenait déjà, et le harnais ne montrerait rien.
	for i in range(4):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routier %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	await get_tree().process_frame

	carte.call("commencer_le_voyage", DefinitionsSites.get_site("cryptes_cendregarde"))
	if avec_camp:
		carte.call("_on_bouton_camper_presse")
	else:
		# ⚠️ SANS LE CAMP, ON MONTRE LE PANNEAU DE LA PARTIE : c'est là que vivent la bourse et l'équipe active —
		# le MÊME panneau que celui du hub (demande de l'auteur, 24 déc. 2026), avec le lieu et l'heure au-dessus.
		var panneau := carte.find_child("PanneauRessources", true, false) as PanelContainer
		if panneau == null:
			push_error("Harnais carte : le panneau de la partie est introuvable sur la carte.")
		else:
			var ligne_or := panneau.find_child("LabelGold", true, false) as Label
			var ligne_equipe := panneau.find_child("LabelEquipeActive", true, false) as Label
			print("PanneauRessources : visible=%s, taille=%s" % [panneau.visible, panneau.size])
			print("  LabelGold : « %s »" % ("ABSENT" if ligne_or == null else ligne_or.text))
			print("  LabelEquipeActive : « %s »" % ("ABSENT" if ligne_equipe == null else ligne_equipe.text))
	# ⚠️ ON LAISSE LA MISE EN PAGE SE POSER AVANT DE MESURER : ouverte dans la même image, elle porte encore
	# la taille de son passage de construction (mesuré 6000 px, alors que le rendu était déjà juste).
	await get_tree().process_frame

	# La fiche demandée passe par le MÊME chemin qu'un clic dans la liste du camp : c'est la région qui
	# l'ouvre (worldmap._on_fiche_demandee).
	var camp: MenuCamp = carte.find_child("MenuCamp", true, false)
	_verifier_le_camp(camp, carte)
	if avec_fiche and camp != null and not equipe.membres.is_empty():
		camp.fiche_demandee.emit(equipe.membres[0])


## Un harnais de regard doit dire ce qu'il a trouvé plutôt que de rester muet : le camp doit exister et
## être ouvert, sinon la capture ne montrerait rien.
func _verifier_le_camp(camp: MenuCamp, carte: Control) -> void:
	if camp == null:
		push_error("Harnais camp : le menu de camp est introuvable sur la carte.")
		return
	print("MenuCamp : visible=", camp.visible, " z_index=", camp.z_index)
	# ⭐⭐ LA MESURE QUI COMPTE POUR LE DÉBORDEMENT : le panneau doit tenir dans la fenêtre, et son contenu
	# vivre dans un défilement. L'auteur l'a vu « déborder un peu en haut et en bas » — on le lit ici en
	# clair plutôt que de le deviner sur une capture.
	var panneau: PanelContainer = camp.find_child("Panneau", true, false)
	var fenetre := camp.get_viewport_rect().size
	var deplie := camp.find_child("DefilementCamp", true, false) != null
	if panneau != null:
		print("Panneau du camp : taille=", panneau.size, " minimum=", panneau.custom_minimum_size,
			" fenêtre=", fenetre, " haut=", panneau.get_rect().position.y)
		print("Contenu défilant : ", deplie)
		print("Tient dans la fenêtre : ", panneau.size.y <= fenetre.y and panneau.get_rect().position.y >= 0.0)
	var popup: PopupFichePerso = carte.find_child("PopupFichePerso", true, false) as PopupFichePerso
	if popup != null:
		print("PopupFichePerso : z_index=", popup.z_index, " visible=", popup.visible)
