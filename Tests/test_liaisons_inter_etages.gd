extends Node

## ⭐⭐⭐ LES LIAISONS INTER-ÉTAGES PROPRES À UNE CASE (escalier à débouchés multiples / monte-charge).
##
## Demande de l'auteur : « Oui tu peux ajouter et s'il est même possible de proposer plusieurs destinations
## (je pense à un monte charge par exemple ?) ».
##
## Ce que ce fichier verrouille, c'est la MÉCANIQUE du donjon (Scenes/Dungeon/dungeon.gd) :
##   • une case qui porte SES destinations (DonjonEtage.connexions_cases) PRIME sur les Connexions
##     (Escaliers) globales de l'étage ;
##   • une seule destination = l'équipe y va directement, à la case d'arrivée configurée ;
##   • plusieurs destinations = une fenêtre propose un bouton par destination ; le déplacement est bloqué
##     tant qu'elle est ouverte ; « Renoncer » laisse l'équipe sur place et on peut revenir sur la case pour
##     que la question se repose ; choisir une destination transporte l'équipe ;
##   • une case SANS destination propre suit toujours les Connexions (Escaliers) de l'étage (repli).
##
## ⚠️ AUCUN NOM NI ÉQUILIBRAGE DU CATALOGUE N'EST RECOPIÉ : les étages d'essai sont fabriqués ici et écrits
## dans `user://test_tmp/liaisons_inter_etages/`, jamais dans `res://Resources/`.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde en
## changeant d'étage, un essai ne doit jamais écrire dans la partie de l'auteur.

const DOSSIER_ESSAI: String = "user://test_tmp/liaisons_inter_etages"

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		print("    ✗ %s" % message)
	push_error("%s : %d vérification(s) en échec" % [nom_test, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


# ==============================================================================
# LA MISE EN PLACE
# ==============================================================================

func _isoler() -> void:
	# ⚠️ Les écritures d'abord : le donjon et les téléports sauvegardent en s'ouvrant.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test liaisons inter-etages"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Monte-Chargeurs")
	var fiche: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _un_etage(id: String, nom: String, largeur: int, hauteur: int) -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = id
	etage.nom_affiche = nom
	etage.carte_grille = EditeurDeCarte.grille_neuve(largeur, hauteur)
	# Pas de rencontre aléatoire : l'essai suit un trajet, pas les hasards d'un pas sur du sol.
	etage.taux_rencontre_par_pas = 0
	return etage


func _ecrire_etage(etage: DonjonEtage, nom_fichier: String) -> String:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	var chemin := DOSSIER_ESSAI.path_join(nom_fichier + ".tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai « %s » s'écrit" % nom_fichier)
	return chemin


func _un_donjon() -> Node:
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


## Poser l'équipe sur une case de l'étage source, tournée dans un sens donné (0=N, 1=E, 2=S, 3=O).
func _poser_sur_le_donjon(donjon: Node, source: DonjonEtage, depart: Vector2i, direction: int) -> void:
	donjon.call("charger_etage", source, true, depart)
	donjon.set("dir_joueur", direction)


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))


# ==============================================================================
# LES LIAISONS DE CASE DANS LE DONJON
# ==============================================================================

func test_une_case_porte_sa_propre_destination_et_le_monte_charge() -> void:
	var titre := "Une case porte ses destinations : elle primes sur l'étage, et plusieurs proposent un choix"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()

	# --- Trois étages d'essai : la cible A, la cible B, et l'étage source. ---
	var cible_a := _un_etage("cible_liaisons_a", "Cible A", 7, 5)
	var chemin_a := _ecrire_etage(cible_a, "cible_a")
	var cible_b := _un_etage("cible_liaisons_b", "Cible B", 7, 5)
	var chemin_b := _ecrire_etage(cible_b, "cible_b")
	var source := _un_etage("source_liaisons", "Source", 8, 6)
	# La grille de `grille_neuve` a des murs tout autour et du sol dedans (L × H).
	var case_liaison := Vector2i(3, 2)
	var case_monte_charge := Vector2i(3, 3)
	var case_repli := Vector2i(4, 2)
	source.set_code_case(case_liaison, CodesDonjon.ESCALIER_BAS)
	source.set_code_case(case_monte_charge, CodesDonjon.ESCALIER_HAUT)
	source.set_code_case(case_repli, CodesDonjon.ESCALIER_BAS)
	# Le repli GLOBAL de l'étage descend vers la cible B.
	source.chemin_etage_inferieur = chemin_b
	source.pos_arrivee_inferieur = Vector2i(4, 1)
	# La case (3, 2) a SA destination, vers la cible A — elle doit PRIMER sur le repli global.
	source.connexions_cases[case_liaison] = [
		{"chemin": chemin_a, "arrivee": Vector2i(2, 2)},
	]
	# La case (3, 3) est un monte-charge : DEUX destinations offertes.
	source.connexions_cases[case_monte_charge] = [
		{"chemin": chemin_a, "arrivee": Vector2i(2, 3)},
		{"chemin": chemin_b, "arrivee": Vector2i(3, 1)},
	]
	var chemin_source := _ecrire_etage(source, "source")
	var source_charge := ResourceLoader.load(chemin_source, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(source_charge != null, "L'étage source se relit sur le disque")

	# --- Le site d'essai et le vrai écran de donjon. ---
	var site := FicheSite.new()
	site.id = "donjon_liaisons_essai"
	site.nom = "Donjon des liaisons"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source_charge]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon := _un_donjon()
	_verifier(donjon.get("etage_actuel") == source_charge, "Le donjon ouvre l'étage source du site")
	if source_charge == null or donjon.get("etage_actuel") != source_charge:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# 1. UNE SEULE DESTINATION PROPRE À LA CASE : on y va directement, et elle PRIME sur le repli global.
	#    Case (3, 2) : on s'y rend depuis (2, 2) en regardant à l'Est.
	_poser_sur_le_donjon(donjon, source_charge, Vector2i(2, 2), 1)
	donjon.call("_deplacer", 1)
	var etage_actuel := donjon.get("etage_actuel") as DonjonEtage
	_verifier(
		etage_actuel != null and etage_actuel.id_etage == cible_a.id_etage,
		"⭐⭐⭐ La liaison propre à la case PRIME sur la Connexion (Escaliers) globale de l'étage"
	)
	_egal(donjon.get("pos_joueur"), Vector2i(2, 2), "⭐⭐ …et l'équipe arrive à la case d'arrivée configurée")
	if etage_actuel != null:
		_egal(
			donjon.get("dir_joueur"), etage_actuel.direction_arrivee_defaut,
			"…avec le regard d'arrivée par défaut de l'étage cible"
		)
		_egal(equipe.map, etage_actuel.resource_path, "…et l'étage enregistré sur l'équipe est le bon")
	# La sauvegarde a bien été faite dans le dossier de test, pas dans celui du joueur.
	_verifier(not GameState.dossier_sauvegardes.is_empty(), "Les sauvegardes restent redirigées")

	# 2. SANS DESTINATION PROPRE : la case suit la Connexion (Escaliers) globale (repli).
	#    Case (4, 2) : on y descend depuis (4, 1) en regardant au Sud.
	_poser_sur_le_donjon(donjon, source_charge, Vector2i(4, 1), 2)
	donjon.call("_deplacer", 1)
	etage_actuel = donjon.get("etage_actuel") as DonjonEtage
	_verifier(
		etage_actuel != null and etage_actuel.id_etage == cible_b.id_etage,
		"⭐⭐ Une case sans liaison propre suit toujours la Connexion (Escaliers) de l'étage"
	)
	_egal(
		donjon.get("pos_joueur"), source_charge.pos_arrivee_inferieur,
		"…et arrive à la case d'arrivée de cette Connexion globale"
	)

	# 3. PLUSIEURS DESTINATIONS (monte-charge) : la question se pose, le déplacement est bloqué.
	#    Case (3, 3) : on y arrive depuis (2, 3) en regardant à l'Est.
	_poser_sur_le_donjon(donjon, source_charge, Vector2i(2, 3), 1)
	donjon.call("_deplacer", 1)
	_verifier(
		(donjon.get("etage_actuel") as DonjonEtage).id_etage == source_charge.id_etage,
		"⭐⭐ Avec plusieurs destinations, l'équipe ne part pas toute seule : elle demande"
	)
	_verifier(bool(donjon.call("_choix_de_destination_ouvert")), "⭐⭐⭐ La fenêtre de choix des destinations s'ouvre")
	var dialogue := donjon.get("popup_choix_destination") as AcceptDialog
	_verifier(dialogue != null, "La fenêtre existe")
	if dialogue == null:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var boutons: Array[Button] = []
	for enfant in dialogue.find_children("*", "Button", true, false):
		if enfant is Button and enfant != dialogue.get_ok_button():
			boutons.append(enfant as Button)
	_egal(boutons.size(), 2, "⭐⭐ Un bouton par destination (deux ici pour le monte-charge)")
	var textes: Array[String] = []
	for bouton in boutons:
		textes.append(bouton.text)
	_verifier(
		textes.any(func(t: String) -> bool: return t.contains(cible_a.nom_affiche)),
		"…le premier nomme la cible A (« %s »)" % ", ".join(PackedStringArray(textes))
	)
	_verifier(
		textes.any(func(t: String) -> bool: return t.contains(cible_b.nom_affiche)),
		"…le second nomme la cible B"
	)
	# Tant que la question est ouverte, un pas de plus ne fait rien.
	donjon.call("_deplacer", 1)
	_egal(
		donjon.get("pos_joueur"), case_monte_charge,
		"⭐⭐⭐ Tant que la fenêtre est ouverte, l'équipe ne fait pas un pas de plus"
	)
	# « Renoncer » referme la fenêtre et laisse l'équipe sur la case.
	dialogue.get_ok_button().pressed.emit()
	_verifier(not bool(donjon.call("_choix_de_destination_ouvert")), "⭐⭐ « Renoncer » referme la fenêtre")
	_egal(
		(donjon.get("etage_actuel") as DonjonEtage).id_etage, source_charge.id_etage,
		"…et l'équipe reste sur l'étage source"
	)
	_egal(donjon.get("pos_joueur"), case_monte_charge, "…sur la case du monte-charge")
	# On s'écarte puis on revient sur la case : la question se repose (on peut réessayer).
	donjon.set("dir_joueur", 1) # Est : (3, 3) -> (4, 3), du sol
	donjon.call("_deplacer", 1)
	donjon.set("dir_joueur", 3) # Ouest : (4, 3) -> (3, 3), la case du monte-charge
	donjon.call("_deplacer", 1)
	var second := donjon.get("popup_choix_destination") as AcceptDialog
	_verifier(
		second != null and second != dialogue,
		"⭐⭐ Revenir sur la case repose la question, avec une nouvelle fenêtre"
	)
	if second != null:
		var bouton_b: Button = null
		for enfant in second.find_children("*", "Button", true, false):
			if enfant is Button and (enfant as Button).text.contains(cible_b.nom_affiche):
				bouton_b = enfant as Button
				break
		_verifier(bouton_b != null, "Le bouton de la cible B est proposé")
		if bouton_b != null:
			bouton_b.pressed.emit()
		var destination := donjon.get("etage_actuel") as DonjonEtage
		_verifier(
			destination != null and destination.id_etage == cible_b.id_etage,
			"⭐⭐⭐ Choisir la cible B y transporte l'équipe"
		)
		_egal(
			donjon.get("pos_joueur"), Vector2i(3, 1),
			"⭐⭐ …à la case d'arrivée propre à CETTE destination"
		)
		_verifier(not bool(donjon.call("_choix_de_destination_ouvert")), "…et la fenêtre se referme")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
