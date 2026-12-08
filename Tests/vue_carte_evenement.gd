extends Control

## LE HARNAIS DE L'ÉVÉNEMENT DE ROUTE — ce que le joueur PEUT FAIRE pendant une embuscade.
##
## ⚠️⚠️ Défaut signalé par l'auteur : « quand un évènement arrive, les boutons doivent être désactivés tant
## que le message n'est pas validé dans le log […] je peux apparemment retourner à Cendregarde ou me
## reposer alors que je suis attaqué, d'ailleurs le bouton "entrer dans cendregarde" ne devrait pas
## apparaître je suis en plein voyage ! Le bouton "retour" devrait être bloqué aussi au moment de
## l'évènement ».
##
## La cause était double : l'écran OUBLIAIT le trajet en proposant le combat (il croyait le voyage fini, et
## retombait donc sur les commandes du lieu), et rien ne bloquait les commandes pendant l'attente. Ce
## harnais monte la carte du monde avec une équipe EN ROUTE, provoque l'embuscade, et IMPRIME l'état de
## chaque bouton — avant, puis pendant. Vérifier à l'œil ne suffit pas : les trois attentes de l'auteur
## sont contrôlées ici, et un échec le dit (push_error).
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, la partie va dans
## user://sauvegardes_test (slot 8).

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais évènement"
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Routiers")
	for i in range(4):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routier %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, GameState.site_actuel)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	await get_tree().process_frame

	# ⭐ ON PART VRAIMENT : une étape de faite, l'équipe est EN CHEMIN (le trajet vit sur PartyData).
	carte.call("commencer_le_voyage", DefinitionsSites.get_site("cryptes_cendregarde"))
	await get_tree().process_frame
	_mesurer(carte, "1. EN ROUTE — le trajet est en cours")
	_verifier(
		_bouton(carte, "bouton_entrer").disabled,
		"En chemin, on n'entre nulle part : « Entrer » doit être désactivé"
	)
	_verifier(
		not _bouton(carte, "bouton_entrer").text.contains("Entrer dans"),
		"…et il ne doit plus annoncer une ville : « %s »" % _bouton(carte, "bouton_entrer").text
	)

	# Un lieu cliqué pendant le voyage : c'est LE geste qui réécrit la route. Le bouton « Changer de
	# destination » n'existe plus (voir worldmap._reviser_la_route_si_l_on_marche) — cliquer une destination la
	# mémorise, et « Continuer la route » repart vers elle.
	carte.call("_on_marqueur_presse", DefinitionsSites.get_site("cendregarde"))
	await get_tree().process_frame
	_mesurer(carte, "2. EN ROUTE — le joueur a cliqué une autre destination")
	var vise: FicheSite = carte.get("_voyage_destination")
	_verifier(vise != null, "Cliquer un lieu pendant un voyage le vise : la route est réécrite aussitôt")
	if vise != null:
		_verifier(vise.id == "cendregarde", "…et c'est bien le lieu cliqué (lu : « %s »)" % vise.nom)
	_verifier(
		not _bouton(carte, "bouton_voyager").disabled,
		"« Continuer la route » reste actif : on repart vers la nouvelle destination"
	)

	# ⭐⭐ L'EMBUSCADE : le message est au journal, et le combat ATTEND qu'on le lance.
	var embuscade: EvenementVoyage = load("res://Resources/EvenementsVoyage/embuscade.tres")
	carte.call("_proposer_le_combat", embuscade.rencontre)
	await get_tree().process_frame
	_mesurer(carte, "3. PENDANT L'ÉVÈNEMENT — seule « Combattre » doit rester")

	_verifier(_bouton(carte, "bouton_combattre").visible, "« Combattre » est là, et c'est le seul geste")
	_verifier(_bouton(carte, "bouton_voyager").disabled, "On ne repart pas sur la route avant d'avoir lu")
	_verifier(_bouton(carte, "bouton_camper").disabled, "On ne campe pas EN PLEINE EMBUSCADE")
	_verifier(_bouton(carte, "bouton_gerer").disabled, "On ne réorganise pas l'équipe non plus")
	_verifier(_bouton(carte, "bouton_entrer").disabled, "« Entrer dans Cendregarde » reste fermé")
	var retour := carte.get_node_or_null("Panneau/Marge/Colonne/BtnRetour") as Button
	if retour == null:
		push_error("Harnais évènement : le bouton de retour est introuvable sur la carte.")
	else:
		_verifier(retour.disabled, "« Retour au hub » est bloqué tant que le message n'est pas validé")
		_verifier(
			retour.text == "Retour au hub",
			"Le bouton s'appelle « Retour au hub » (lu : « %s »)" % retour.text
		)


## Ce qu'un joueur voit : chaque bouton, son libellé, sa visibilité, son verrou. Un harnais de regard doit
## DIRE ce qu'il a trouvé plutôt que de rester muet.
func _mesurer(carte: Control, titre: String) -> void:
	print("═══ %s" % titre)
	for nom in [
		"bouton_voyager", "bouton_entrer", "bouton_camper", "bouton_gerer", "bouton_combattre"
	]:
		var bouton: Button = carte.get(nom)
		if bouton == null:
			print("    %-18s ABSENT" % nom)
			continue
		print("    %-18s « %s »%s%s" % [
			nom,
			bouton.text,
			"" if bouton.visible else "   (caché)",
			"   DÉSACTIVÉ" if bouton.disabled else "   actif",
		])
	var retour := carte.get_node_or_null("Panneau/Marge/Colonne/BtnRetour") as Button
	if retour != null:
		print("    %-18s « %s »%s" % [
			"BtnRetour", retour.text, "   DÉSACTIVÉ" if retour.disabled else "   actif"
		])

	# ⭐⭐ LES TEXTES QU'ON LIT ET LE PION (demande de l'auteur : « si tu peux légèrement agrandir le log de
	# voyage sur la carte du monde la police est un poil trop petite » + « une icône qui représenterait la
	# position de l'équipe active sur la carte lors d'un déplacement »). Un harnais de regard DIT ce qu'il
	# a trouvé, et ces deux-là se relèvent comme les boutons.
	var journal := carte.get_node_or_null("Panneau/Marge/Colonne/Defilement/JournalVoyage") as Label
	if journal != null:
		var police := journal.get_theme_font_size("font_size")
		print("    %-18s police %d, %d ligne(s) de journal" % [
			"JournalVoyage", police, journal.text.split("\n").size()
		])
		_verifier(police >= 16, "Le journal de la route se lit à %d (au moins 16)" % police)
	var pion := carte.get_node_or_null("ZoneCarte/Marqueurs/PionEquipe") as Control
	if pion == null:
		_verifier(false, "Le pion de l'équipe existe dans la couche des marqueurs")
	else:
		print("    %-18s %s, %.0f x %.0f px" % [
			"PionEquipe", "visible" if pion.visible else "caché", pion.size.x, pion.size.y
		])
		# ⚠️ Le garde-fou du défaut rencontré : par défaut un TextureRect reprend la taille de sa texture
		# (512 px !), et le pion recouvrait la moitié de la carte. S'il redevient énorme, ce test le dit.
		_verifier(
			pion.size.x <= 200.0 and pion.size.y <= 200.0,
			"Le pion reste à taille humaine (%.0f x %.0f px, mesuré à l'écran) — penser à EXPAND_IGNORE_SIZE" % [
				pion.size.x, pion.size.y
			]
		)


func _bouton(carte: Control, nom: String) -> Button:
	return carte.get(nom) as Button


func _verifier(condition: bool, message: String) -> void:
	print("    %s %s" % ["OK  " if condition else "ÉCHEC", message])
	if not condition:
		push_error("Harnais évènement : %s" % message)
