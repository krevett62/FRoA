extends Node

## PLUSIEURS ÉQUIPES, PLUSIEURS LIEUX.
##
## Chaque équipe a SON lieu dans la région : c'est ce qui permet d'en laisser une camper au
## donjon pendant qu'on en gère une autre en ville. L'interface (le hub, la carte) n'est
## qu'un affichage : quitter un écran ne ramène personne, ça GARE l'équipe sur place.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Un GameState neutre : ces tests sauvegardent, ils ne doivent pas écraser une vraie partie
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test équipes"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## Une équipe jouable, posée au lieu demandé (vide = lieu inconnu, cas des vieilles parties)
func _equipe(nom: String, site_id := "") -> PartyData:
	var membre := FicheEntite.new()
	membre.nom = "%sard" % nom
	membre.pv_max = 12
	membre.pv_actuels = 12
	var equipe := GameState.creer_equipe(nom)
	GameState.ajouter_membre(equipe, membre)
	equipe.site_id = site_id
	return equipe


## ==============================================================================
## 1. CHAQUE ÉQUIPE A SON LIEU
## ==============================================================================

func test_lieux_des_equipes() -> void:
	_debut("Chaque équipe a son propre lieu")
	_isoler_sauvegardes()

	var ville := DefinitionsSites.get_site("cendregarde")
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(ville != null and donjon != null, "Les deux lieux du projet existent")
	if ville == null or donjon == null:
		_fin("Chaque équipe a son propre lieu")
		return

	var loups := _equipe("Les Loups", "cryptes_cendregarde")
	var rats := _equipe("Les Rats") # sans lieu connu

	_egal(GameState.get_site_equipe(loups).id, "cryptes_cendregarde", "Une équipe est là où on l'a laissée")
	_egal(GameState.get_site_equipe(rats).id, ville.id, "Une équipe sans lieu connu est au site de départ")
	_egal(GameState.get_site_equipe(null), null, "Sans équipe, pas de lieu")

	# Deux équipes ne partagent pas leur lieu
	rats.site_id = donjon.id
	GameState.definir_site_equipe(rats, ville)
	_egal(GameState.get_site_equipe(loups).id, donjon.id, "Déplacer une équipe ne bouge pas l'autre")
	_egal(GameState.get_site_equipe(rats).id, ville.id, "Chacune reste où elle est")

	GameState.definir_site_equipe(rats, null)
	_egal(rats.site_id, "", "Un lieu nul vide le champ")
	_egal(GameState.get_site_equipe(rats).id, ville.id, "…et l'équipe retombe au site de départ")

	# Et le lieu survit à une sauvegarde : c'est tout l'intérêt
	loups.dans_donjon = true
	loups.map = "res://une_chose_qui_n_existe_pas.tres"
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_egal(GameState.equipes.size(), 0, "Après remise à zéro, la partie ne contient plus d'équipe")
	_verifier(GameState.charger_partie(), "La partie se recharge")

	var retrouves := 0
	for equipe in GameState.equipes:
		if equipe.nom_equipe == "Les Loups":
			retrouves += 1
			_egal(equipe.site_id, "cryptes_cendregarde", "Le lieu de l'équipe est sauvegardé")
			_verifier(equipe.dans_donjon, "…avec le fait qu'elle est dans le donjon")
			_egal(equipe.map, "res://une_chose_qui_n_existe_pas.tres", "…et l'étage où elle en est")
	_egal(retrouves, 1, "L'équipe est bien revenue de la sauvegarde")

	_rendre_les_sauvegardes()
	_fin("Chaque équipe a son propre lieu")


## ==============================================================================
## 2. GARER UNE ÉQUIPE ET EN JOUER UNE AUTRE
## ==============================================================================

func test_garer_et_reprendre() -> void:
	_debut("Garer une équipe libère le hub, la reprendre la remet en jeu")
	_isoler_sauvegardes()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var loups := _equipe("Les Loups", donjon.id)
	var rats := _equipe("Les Rats", "cendregarde")

	_verifier(GameState.definir_equipe_active(loups), "On joue les Loups")
	loups.dans_donjon = true

	# GARER : l'équipe reste sur place, le hub se libère
	GameState.parker_equipe(loups)
	_egal(loups.statut, PartyData.Status.EXPLORATION, "L'équipe garée part en exploration")
	_egal(GameState.equipe_active, null, "Le slot actif est libéré pour une autre équipe")
	_egal(GameState.get_site_equipe(loups).id, donjon.id, "Elle n'a pas bougé d'un pouce")
	_verifier(GameState.est_dans_un_donjon(loups), "Elle est toujours à l'intérieur du donjon")

	# On peut donc jouer quelqu'un d'autre…
	_verifier(GameState.definir_equipe_active(rats), "On sélectionne maintenant les Rats au hub")
	_egal(rats.statut, PartyData.Status.ACTIVE, "Les Rats sont l'équipe active")
	_egal(GameState.get_site_equipe(rats).id, "cendregarde", "Et ils sont restés en ville")
	# Une équipe garée ne se sélectionne pas : elle se REPREND (reprendre_equipe ci-dessous).
	# On ne l'essaie pas ici : definir_equipe_active refuserait en poussant un avertissement,
	# et un test qui produit un avertissement est compté comme en échec.

	# REPRENDRE : on retrouve les Loups là où ils étaient
	_verifier(GameState.reprendre_equipe(loups), "On reprend les Loups")
	_egal(GameState.equipe_active, loups, "Les Loups rejouent")
	_egal(loups.statut, PartyData.Status.ACTIVE, "Ils sont de nouveau actifs")
	_egal(rats.statut, PartyData.Status.AUBERGE, "Les Rats retournent à l'auberge")
	_verifier(GameState.est_dans_un_donjon(loups), "…et les Loups sont toujours dans le donjon")

	_verifier(not GameState.reprendre_equipe(null), "On ne reprend pas rien")
	var vide := PartyData.new()
	_verifier(not GameState.reprendre_equipe(vide), "Ni une équipe sans membre")

	_rendre_les_sauvegardes()
	_fin("Garer une équipe libère le hub, la reprendre la remet en jeu")


## ==============================================================================
## 3. LE HUB EST TOUJOURS UNE VILLE
## ==============================================================================

func test_hub_est_une_ville() -> void:
	_debut("Le hub se replace en ville et voit les équipes sur le terrain")
	_isoler_sauvegardes()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.ville_guilde_id = "" # la ville de la guilde = le site de départ
	GameState.site_actuel = donjon # l'interface vient du donjon

	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)

	_verifier(GameState.site_actuel != null and GameState.site_actuel.est_une_ville(), "Le hub est dans une ville (%s)" % (GameState.site_actuel.nom if GameState.site_actuel != null else "-"))
	_egal(GameState.site_actuel.id, "cendregarde", "…dans la ville de la guilde")
	# ⭐⭐ LES SERVICES DE LA VILLE NE SE FERMENT PLUS : ce ne sont plus les murs qui décident, c'est la
	# LISTE DES MEMBRES — et elle vient du moteur, pas de l'écran (GameState.get_personnages_a_l_auberge).
	# L'auteur : « il ne faut pas verrouiller le centre d'entraînement », sans quoi on ne pourrait plus
	# engager une recrue après un massacre.
	var auberge: Button = hub.find_child("Auberge", true, false)
	var marchand: Button = hub.find_child("Marchand", true, false)
	var temple: Button = hub.find_child("Temple", true, false)
	var entrainement: Button = hub.find_child("TrainingGrounds", true, false)
	_verifier(auberge != null and not auberge.disabled, "L'auberge reste ouverte : c'est la liste qui filtre")
	_verifier(temple != null and not temple.disabled, "Le temple aussi")
	_verifier(entrainement != null and not entrainement.disabled, "Et l'entraînement")
	# ⚠️ Le MARCHAND, lui, n'a jamais eu de garde-fou : la vente passe par le coffre de l'équipe.
	_verifier(marchand != null and not marchand.disabled, "Le marchand, comme toujours")

	# Sans équipe : un personnage sans équipe attend à la guilde, il est donc LÀ.
	var recrue := FicheEntite.new()
	recrue.nom = "Recrue"
	GameState.guilde_personnages.append(recrue)
	_verifier(GameState.personnage_est_a_l_auberge(recrue), "Un personnage sans équipe attend à la guilde : il est là")

	# Une équipe RENTRÉE EN VILLE : elle et ses membres sont LÀ.
	var rentres := _equipe("Les Rentrés", "cendregarde")
	GameState.guilde_personnages.append(rentres.membres[0])
	GameState.definir_equipe_active(rentres)
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	hub.call("_actualiser_etat_hub")
	_verifier(GameState.equipe_est_a_l_auberge(rentres), "L'équipe active rentrée en ville est à l'auberge")
	_verifier(
		GameState.get_equipes_a_l_auberge().has(rentres),
		"…elle est donc dans la liste des hébergeables, tout de suite"
	)
	_verifier(
		GameState.get_personnages_a_l_auberge().has(rentres.membres[0]),
		"…et ses membres dans celle du temple et de l'entraînement"
	)

	# Une équipe garée au donjon : le hub la voit et sait où la retrouver
	var loups := _equipe("Les Loups", donjon.id)
	# ⚠️ On l'inscrit à la guilde EXPRÈS : c'est ce qui rend l'assertion plus bas concluante — il est
	# bien dans le roster, et pourtant absent de la liste de l'auberge parce qu'il campe dehors.
	GameState.guilde_personnages.append(loups.membres[0])
	GameState.parker_equipe(loups)
	hub.call("_actualiser_etat_hub")

	var btn_out: Button = hub.find_child("BtnExploreResume", true, false)
	_verifier(btn_out != null and not btn_out.disabled, "Le hub signale une équipe sur le terrain")
	_verifier(btn_out != null and btn_out.text.contains("1"), "…et dit combien : %s" % (btn_out.text if btn_out != null else "-"))

	# ⭐⭐ UNE ÉQUIPE GARÉE AUX CRYPTES APPARTIENT AUX CRYPTES, qu'elle soit descendue ou restée à
	# l'entrée : c'est la NATURE DE SON LIEU qui décide, plus son `dans_donjon` (défaut signalé par
	# l'auteur : « je suis obligé de cliquer sur entrer dans… pour me retrouver là où j'étais »).
	_egal(
		hub.call("scene_pour_equipe", loups),
		GameConstants.DUNGEON_SCENE,
		"Une équipe garée devant le donjon rouvre le donjon"
	)
	_verifier(hub.call("_texte_equipe_garee", loups).contains(donjon.nom), "Le libellé dit où elle est : %s" % hub.call("_texte_equipe_garee", loups))
	loups.dans_donjon = true
	_egal(hub.call("scene_pour_equipe", loups), GameConstants.DUNGEON_SCENE, "Une équipe dans le donjon se retrouve dans le donjon")
	_verifier(hub.call("_texte_equipe_garee", loups).contains("dans le donjon"), "…et le libellé le précise")

	# ⭐⭐ ET UNE ÉQUIPE GARÉE DANS UNE VILLE ROUVRE LE HUB, pas la carte : reprendre une équipe doit
	# nous mener LÀ OÙ ELLE EST (défaut signalé par l'auteur : « quand je choisis une équipe déjà en
	# exploration depuis le hub, plutôt que de m'envoyer directement où elle se trouve je passe par la
	# carte du monde »).
	loups.dans_donjon = false
	loups.site_id = "cendregarde"
	_egal(
		hub.call("scene_pour_equipe", loups),
		GameConstants.TOWN_HUB,
		"Une équipe garée dans une ville rouvre le HUB"
	)
	loups.site_id = donjon.id
	loups.dans_donjon = true
	_egal(
		hub.call("scene_pour_equipe", loups),
		GameConstants.DUNGEON_SCENE,
		"…et celle qui est dans le donjon, le donjon"
	)
	loups.dans_donjon = false
	_egal(
		hub.call("scene_pour_equipe", loups),
		GameConstants.DUNGEON_SCENE,
		"…et celle qui campe DEVANT un donjon, le donjon aussi"
	)

	# ⭐⭐ ET UNE ÉQUIPE EN ROUTE RETOURNE SUR LA ROUTE : c'est son trajet (PartyData) qui le dit, et la
	# carte le reprend là où il en était — ce que « Continuer la route » attend.
	Voyage.commencer(loups, GameState.region, donjon, DefinitionsSites.get_site("cendregarde"))
	_egal(
		hub.call("scene_pour_equipe", loups),
		GameConstants.WORLDMAP,
		"Une équipe EN CHEMIN rouvre la carte, pour continuer sa route"
	)
	Voyage.terminer(loups)

	# ⭐⭐ ET UNE ÉQUIPE GARÉE N'EST PAS À L'AU BERGE, même quand l'interface, elle, est au hub : c'est
	# l'ENDROIT DU PERSONNAGE qui décide, pas l'écran affiché. C'est ce qui manquait quand une équipe
	# campait devant un donjon avec l'auberge, le temple et le coffre de la ville sous la main.
	_verifier(not GameState.equipe_est_a_l_auberge(loups), "Une équipe garée au donjon n'est pas à l'auberge")
	_verifier(not GameState.personnage_est_a_l_auberge(loups.membres[0]), "…ni le personnage qui la suit")
	_verifier(
		not GameState.get_personnages_a_l_auberge().has(loups.membres[0]),
		"…donc il n'est pas dans la liste du temple"
	)
	_verifier(
		GameState.get_personnages_a_l_auberge().has(recrue),
		"…alors que la recrue restée à la guilde y est toujours"
	)
	# Le hub, lui, ne ferme rien : les quatre portes restent ouvertes.
	hub.call("_actualiser_etat_hub")
	_verifier(auberge != null and not auberge.disabled, "L'auberge reste ouverte même sans personne à héberger")
	_verifier(entrainement != null and not entrainement.disabled, "…et l'entraînement reste ouvert : on peut y engager une recrue")

	remove_child(hub)
	hub.free()
	_rendre_les_sauvegardes()
	_fin("Le hub se replace en ville et voit les équipes sur le terrain")


## ==============================================================================
## 4. LA CARTE DU MONDE SUIT L'ÉQUIPE JOUÉE
## ==============================================================================

func test_carte_suit_l_equipe() -> void:
	_debut("La carte montre l'équipe jouée, et la quitter la gare sur place")
	_isoler_sauvegardes()
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # un trajet de test doit être calme

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var loups := _equipe("Les Loups", "cendregarde")
	_verifier(GameState.definir_equipe_active(loups), "On joue les Loups")
	GameState.site_actuel = donjon # une interface restée ailleurs

	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	_egal(GameState.site_actuel.id, "cendregarde", "La carte se place au lieu de l'équipe jouée")

	# Voyager déplace l'ÉQUIPE, pas seulement l'écran
	var trajet: Dictionary = carte.call("voyager_vers", donjon)
	_verifier(trajet.get("logs", []).size() > 0, "Le voyage est raconté")
	_egal(GameState.site_actuel.id, donjon.id, "La carte suit le voyage")
	_egal(loups.site_id, donjon.id, "C'est l'équipe qui a bougé")

	# Devant un donjon, on peut y descendre — c'est le MÊME bouton qui propose d'entrer (voir
	# worldmap._etat_du_bouton_d_action : rien de choisi, donc la cible est le lieu sous les pieds).
	var bouton_action: Button = carte.find_child("BtnAction", true, false)
	_verifier(bouton_action != null, "La carte propose d'entrer dans le donjon")
	carte.call("_rafraichir")
	_verifier(bouton_action != null and not bouton_action.disabled, "L'entrée est ouverte devant un donjon")
	_verifier(carte.call("entrer_dans_le_donjon"), "On entre dans le donjon")
	_verifier(loups.dans_donjon, "L'équipe est maintenant à l'intérieur")

	# Quitter la carte GARE l'équipe : elle reste où elle est
	carte.call("quitter_vers_le_hub")
	_egal(loups.statut, PartyData.Status.EXPLORATION, "Quitter la carte gare l'équipe sur place")
	_egal(GameState.equipe_active, null, "…et rend le hub libre pour une autre équipe")
	_egal(loups.site_id, donjon.id, "…sans la déplacer")
	_verifier(GameState.est_dans_un_donjon(loups), "Elle reste dans le donjon, prête à reprendre")

	# Sans équipe jouée, l'entrée se referme
	_egal(carte.call("peut_entrer_dans_le_donjon"), false, "Sans équipe active, on n'entre nulle part")

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()
	_fin("La carte montre l'équipe jouée, et la quitter la gare sur place")


## ==============================================================================
## 5. LE MÊME ENDROIT : CE QUI AUTORISE UNE RÉORGANISATION
## ==============================================================================

## ⭐⭐ Demande de l'auteur : « si elles se trouvent exactement au même endroit (soit sur la carte, soit
## aux mêmes coordonnées dans un donjon), on doit pouvoir les réorganiser ».
func test_le_meme_endroit() -> void:
	_debut("Deux équipes ne sont réunissables qu'au même endroit")
	_isoler_sauvegardes()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")

	# Deux équipes devant la MÊME ville : c'est le même endroit.
	var a := _equipe("Les Uns", "cendregarde")
	var b := _equipe("Les Autres", "cendregarde")
	_verifier(GameState.equipes_au_meme_endroit(a, b), "Devant la même ville, c'est le même endroit")
	_verifier(GameState.get_equipes_au_meme_endroit(a).has(b), "…et chacune voit l'autre")
	_verifier(not GameState.equipes_au_meme_endroit(a, a), "…mais une équipe n'est pas « avec » elle-même")

	# L'une s'en va : ce n'est plus le même endroit.
	b.site_id = donjon.id
	_verifier(not GameState.equipes_au_meme_endroit(a, b), "À deux lieux différents, plus de réunion")

	# ⭐⭐ DANS UN DONJON, L'ENDROIT SE MESURE À L'ÉTAGE **ET** À LA CASE : (3, 7) du premier sous-sol
	# n'est pas (3, 7) du second — c'est ce que `map` porte, et pourquoi la case seule ne suffirait pas.
	a.site_id = donjon.id
	a.dans_donjon = true
	a.map = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
	a.position_donjon = Vector2i(3, 7)
	b.dans_donjon = true
	b.map = a.map
	b.position_donjon = Vector2i(3, 7)
	_verifier(GameState.equipes_au_meme_endroit(a, b), "Même donjon, même étage, même case : même endroit")

	b.position_donjon = Vector2i(4, 7)
	_verifier(not GameState.equipes_au_meme_endroit(a, b), "Une case plus loin, ce n'est plus le même endroit")
	b.position_donjon = Vector2i(3, 7)
	b.map = "res://Resources/Levels/cryptes_cendregarde_N2.tres"
	_verifier(not GameState.equipes_au_meme_endroit(a, b), "…ni à la même case d'un AUTRE étage")

	# ⭐⭐ DEDANS ET DEHORS, C'EST LE MÊME ENDROIT QUAND C'EST LE MÊME DONJON. C'est la précision que
	# l'auteur a apportée après avoir vu le menu ne rien proposer (« il ne semble toujours pas
	# fonctionner ») : l'équipe qu'il jouait était descendue, l'autre campait à l'entrée, et il ne
	# pouvait donc rien réunir alors que les deux marqueurs se touchaient sur le radar.
	b.dans_donjon = false
	_verifier(
		GameState.equipes_au_meme_endroit(a, b),
		"À l'entrée et une case plus bas, même donjon : c'est le même endroit"
	)

	# …mais deux équipes DESCENDUES, à deux cases l'une de l'autre, ne se réunissent pas : dans un donjon,
	# il faut la même case (et le même étage — c'est ce que vérifie le début de ce test).
	b.dans_donjon = true
	b.map = a.map
	b.position_donjon = Vector2i(4, 7)
	_verifier(
		not GameState.equipes_au_meme_endroit(a, b),
		"Deux équipes descendues, à deux cases l'une de l'autre : pas de réunion"
	)

	_rendre_les_sauvegardes()
	_fin("Deux équipes ne sont réunissables qu'au même endroit")


## ==============================================================================
## 4. UNE ÉQUIPE VIDE N'EXISTE PLUS
## ==============================================================================

## ⭐⭐ Demande de l'auteur : « si on transfère tous les membres vers une équipe et qu'une équipe se
## retrouve à (0) il faut supprimer l'équipe sinon elle reste dans la liste et ne peut plus être choisie
## (forcément il n'y a personne dedans) ». Et le relais, dans ses mots : « s'il y a eu transfert de A vers
## B supprimer A. S'il y a eu transfert de B vers A juste supprimer B (quand il n'y a plus personne
## évidemment) ».
##
## Les trois portes qui vident une équipe passent toutes par `retirer_membre` : transférer, séparer, et
## « Retirer » depuis la taverne ou le donjon. Une seule règle les couvre.
func test_une_equipe_vide_disparait() -> void:
	_debut("Une équipe vidée est supprimée, et celle qui reçoit prend la main")

	_isoler_sauvegardes()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.site_actuel = donjon

	# --- 1. TRANSFÉRER (A → B) : A se vide, A disparaît, et B devient celle que l'on joue. ---
	var a := _equipe("Les A", donjon.id)
	var b := _equipe("Les B", donjon.id)
	GameState.definir_equipe_active(a)
	var partant: FicheEntite = a.membres[0]
	_egal(GameState.equipes.size(), 2, "Deux équipes au départ")
	_verifier(GameState.transferer_membre(partant, b), "Le transfert de A vers B se fait")
	_egal(GameState.equipes.size(), 1, "L'équipe vidée est retirée de la liste")
	_verifier(not GameState.equipes.has(a), "…c'est bien celle de départ")
	_egal(a.membres.size(), 0, "…parce qu'elle n'a plus personne")
	_egal(GameState.equipe_active, b, "Et l'équipe qui reçoit prend la main, puisqu'on jouait la vidée")
	_egal(b.statut, PartyData.Status.ACTIVE, "…avec le statut qui va avec")

	# --- 2. « RETIRER » : le dernier membre repart à la guilde, l'équipe suit. ---
	var seule := _equipe("Les Seuls", donjon.id)
	var dernier: FicheEntite = seule.membres[0]
	GameState.retirer_membre(seule, dernier)
	_verifier(not GameState.equipes.has(seule), "Retirer le dernier membre emporte l'équipe")

	# --- 3. SÉPARER : d'une équipe d'un seul membre. Et même au plafond, puisque la place se libère. ---
	while GameState.equipes.size() < GameConstants.MAX_EQUIPES:
		var bouche_trou := GameState.creer_equipe("Bouchon %d" % GameState.equipes.size())
		bouche_trou.site_id = donjon.id
	_egal(GameState.equipes.size(), GameConstants.MAX_EQUIPES, "On est au maximum d'équipes")
	var dernier_membre: FicheEntite = null
	while b.membres.size() > 1:
		GameState.retirer_membre(b, b.membres[0])
	_egal(b.membres.size(), 1, "L'équipe n'a plus qu'un membre")
	# ⚠️ ON LE PREND APRÈS : le membre gardé au début de la boucle aurait été l'un de ceux qu'elle vient
	# de retirer, et séparer quelqu'un qui n'est plus dans l'équipe rend null (justement).
	dernier_membre = b.membres[0]
	var detachement := GameState.separer_membre(dernier_membre)
	_verifier(detachement != null, "Séparer le dernier membre est permis, même au plafond")
	_verifier(not GameState.equipes.has(b), "…et l'équipe qu'il quitte disparaît")
	_egal(GameState.equipes.size(), GameConstants.MAX_EQUIPES, "…sans dépasser le maximum")

	_rendre_les_sauvegardes()
	_fin("Une équipe vidée est supprimée, et celle qui reçoit prend la main")


## ==============================================================================
## 6. TRANSFÉRER ET SÉPARER (la Gestion de l'équipe)
## ==============================================================================

## ⭐⭐ L'auteur : « on doit pouvoir aussi bien séparer des membres qu'en récupérer : séparer crée une
## nouvelle équipe si on n'a pas atteint la limite. le bouton gestion d'équipe sert aussi bien pour
## équipe en cours que le regroupement avec une autre équipe ».
func test_transferer_et_separer() -> void:
	_debut("On réorganise ses équipes au même endroit, et nulle part ailleurs")
	_isoler_sauvegardes()

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var a := _equipe("Les Uns", "cendregarde")
	var b := _equipe("Les Autres", "cendregarde")
	var partant := a.membres[0]

	# ⚠️ Un personnage SANS ÉQUIPE est à la guilde : il ne rejoint qu'une équipe qui y est.
	var recrue := FicheEntite.new()
	recrue.nom = "Recrue"
	GameState.guilde_personnages.append(recrue)

	# Les deux équipes sont devant la même ville : on transfère.
	_verifier(GameState.peut_rejoindre(partant, b), "Au même endroit, on peut transférer")
	_verifier(GameState.transferer_membre(partant, b), "Le transfert se fait")
	_verifier(partant in b.membres and not partant in a.membres, "…et le personnage a changé d'équipe")
	_verifier(GameState.get_equipe_de(partant) == b, "…l'équipe retrouvée est la bonne")

	# Maintenant que Les Autres sont à la guilde, la recrue peut les rejoindre.
	_verifier(GameState.peut_rejoindre(recrue, b), "Une recrue rejoint une équipe qui est à la guilde")

	# Une équipe au donjon, elle, n'accueille plus personne depuis la ville — et elle le DIT.
	var lointains := _equipe("Les Lointains", donjon.id)
	lointains.dans_donjon = true
	_verifier(not GameState.peut_rejoindre(partant, lointains), "On ne rejoint pas une équipe restée sous terre")
	_verifier(
		not GameState.peut_rejoindre(recrue, lointains),
		"…ni une recrue fraîche, qu'on enverrait au fond d'un donjon en deux clics"
	)
	var refus := GameState.raison_de_ne_pas_rejoindre(partant, lointains)
	_verifier(refus.contains("même endroit"), "…et la raison est dite : « %s »" % refus)

	# ⭐⭐ SÉPARER : une équipe TOUTE NEUVE, au même endroit, avec le séparé dedans.
	var avant := GameState.equipes.size()
	var nouvelle := GameState.separer_membre(partant)
	_verifier(nouvelle != null, "Séparer crée une équipe")
	if nouvelle != null:
		_egal(GameState.equipes.size(), avant + 1, "…elle entre dans la liste")
		_verifier(partant in nouvelle.membres and not partant in b.membres, "…avec le séparé dedans")
		_verifier(
			GameState.equipes_au_meme_endroit(nouvelle, b),
			"…et elle naît AU MÊME ENDROIT que celle qu'il quitte"
		)
		_egal(
			GameState.get_texte_endroit(nouvelle),
			GameState.get_texte_endroit(b),
			"…ce qui se lit de la même façon"
		)

	# ⚠️ SÉPARER COMPTE DANS LA LIMITE : ce n'est pas un remplacement, c'est une équipe DE PLUS
	# (l'auteur : « séparer crée une nouvelle équipe si on n'a pas atteint la limite »). Au maximum, le
	# moteur refuse au lieu d'inventer une place — et voici la preuve, puis on libère la sienne.
	#
	# ⚠️ LA SEULE EXCEPTION, depuis la règle « une équipe vide n'existe plus » : séparer le DERNIER
	# membre d'une équipe libère sa place, puisque cette équipe disparaît dans le même geste (voir
	# test_une_equipe_vide_disparait). Pour éprouver la limite, on garnit donc l'équipe d'un second
	# membre : celui qu'on sépare laissera de la région derrière lui.
	var sienne := GameState.get_equipe_de(partant)
	if sienne != null and sienne.membres.size() < 2:
		var renfort := FicheEntite.new()
		renfort.nom = "Renfort de la limite"
		renfort.classe = GameConstants.Classes.GUERRIER
		GameState.guilde_personnages.append(renfort)
		GameState.ajouter_membre(sienne, renfort)
	var bouchons: Array[PartyData] = []
	while GameState.equipes.size() < GameConstants.MAX_EQUIPES:
		bouchons.append(GameState.creer_equipe("Bouchon"))
	_egal(GameState.equipes.size(), GameConstants.MAX_EQUIPES, "On est bien au maximum d'équipes")
	_verifier(
		GameState.separer_membre(partant) == null,
		"…et là, séparer refuse au lieu de dépasser la limite"
	)
	for bouchon in bouchons:
		GameState.equipes.erase(bouchon)

	# ⚠️ Une équipe séparée au fond d'un donjon y reste GARÉE, et n'est pas à l'auberge : on ne fait pas
	# apparaître au chaud une équipe restée sous terre.
	#
	# ⚠️ On libère d'abord de la place, et on le fait NOMMÉMENT : une équipe d'essai qui a fini son
	# rôle part (« Les Lointains » a servi à refuser le transfert, « Les Uns » est vide depuis que son
	# membre est parti). Le test ne vit pas au-dessus des règles du jeu.
	GameState.equipes.erase(a)
	GameState.equipes.erase(lointains)
	var sous_terre := _equipe("Les Sous-terre", donjon.id)
	_verifier(
		GameState.equipes.size() < GameConstants.MAX_EQUIPES,
		"Il reste de la place pour séparer sous terre (%d < %d)" % [
			GameState.equipes.size(), GameConstants.MAX_EQUIPES
		]
	)
	sous_terre.dans_donjon = true
	sous_terre.map = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
	sous_terre.position_donjon = Vector2i(5, 5)
	_verifier(not GameState.equipe_est_a_l_auberge(sous_terre), "Une équipe sous terre n'est pas à l'auberge")
	var detache := GameState.separer_membre(sous_terre.membres[0])
	_verifier(detache != null, "On peut aussi séparer sous terre")
	if detache != null:
		_egal(detache.statut, PartyData.Status.EXPLORATION, "…et la nouvelle équipe y reste garée")
		_verifier(detache.dans_donjon, "…dans le donjon")
		_egal(detache.position_donjon, Vector2i(5, 5), "…sur la même case")
		_egal(detache.map, sous_terre.map, "…au même étage")
		_verifier(not GameState.equipe_est_a_l_auberge(detache), "…donc elle n'a pas droit aux services de la ville")

	_rendre_les_sauvegardes()
	_fin("On réorganise ses équipes au même endroit, et nulle part ailleurs")


## ==============================================================================
## 8. DISSOUDRE UNE ÉQUIPE : SEULEMENT RENTRÉE EN VILLE
## ==============================================================================

## ⭐⭐ Défaut signalé par l'auteur : « j'ai pu supprimer une équipe active qui n'était pas en ville en
## passant par la taverne ce qui a renvoyé tout le monde en ville ».
##
## Le pourquoi, en une phrase : **dissoudre une équipe renvoie ses membres à la guilde — c'est-à-dire EN
## VILLE** (un personnage sans équipe est réputé y attendre, voir `personnage_est_a_l_auberge`). La taverne
## ne testait que le STATUT (« pas en exploration »), jamais le LIEU : l'équipe que l'on joue, elle, est
## ACTIVE — elle passait donc, même au fond d'un donjon.
##
## Ce test mesure les trois situations par la règle du MOTEUR (`GameState.raison_de_ne_pas_supprimer`),
## puis le bouton de la taverne — parce qu'un bouton grisé sans raison est un bouton muet.
func test_on_ne_dissout_pas_une_equipe_dehors() -> void:
	_debut("Une équipe ne se dissout que rentrée en ville")

	_isoler_sauvegardes()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var ville := DefinitionsSites.get_site("cendregarde")

	# --- 1. EN VILLE : le geste est permis, et c'est le cas normal. ---
	var citadine := _equipe("Les Citadins", ville.id)
	GameState.definir_equipe_active(citadine)
	_egal(GameState.raison_de_ne_pas_supprimer(citadine), "", "Une équipe en ville se dissout")
	_verifier(GameState.equipe_est_a_l_auberge(citadine), "…c'est bien une équipe de la ville")

	# --- 2. GARÉE DEHORS : refusée, et la phrase dit GESTE À FAIRE (on la rappelle). ---
	var garee := _equipe("Les Garés", donjon.id)
	GameState.parker_equipe(garee)
	_egal(garee.statut, PartyData.Status.EXPLORATION, "L'équipe garée est en exploration")
	var refus_garee := GameState.raison_de_ne_pas_supprimer(garee)
	_verifier(not refus_garee.is_empty(), "Une équipe garée dehors ne se dissout pas")
	_verifier(refus_garee.contains("rappelez"), "…et le refus dit quoi faire : « %s »" % refus_garee)

	# --- 3. ⭐ CELLE QUE L'ON JOUE, DEHORS : c'est le défaut signalé. Elle est ACTIVE, pas en
	# exploration — le statut seul la laissait donc passer. ---
	var jouee := _equipe("Les Joués", donjon.id)
	jouee.dans_donjon = true
	GameState.definir_equipe_active(jouee)
	_egal(jouee.statut, PartyData.Status.ACTIVE, "L'équipe que l'on joue est ACTIVE, pas en exploration")
	_verifier(not GameState.equipe_est_a_l_auberge(jouee), "…et elle n'est pas à l'auberge : elle est sous terre")
	var refus_jouee := GameState.raison_de_ne_pas_supprimer(jouee)
	_verifier(not refus_jouee.is_empty(), "…et pourtant elle ne doit pas se dissoudre non plus")
	_verifier(refus_jouee.contains("dehors"), "…le refus dit où elle est : « %s »" % refus_jouee)

	# --- 4. LE BOUTON DE LA TAVERNE suit la règle, et porte la raison au survol. ---
	var taverne := (load(GameConstants.TAVERN_HUB) as PackedScene).instantiate()
	add_child(taverne)
	var btn_supprimer: Button = taverne.find_child("BtnSupprimer", true, false)
	if btn_supprimer == null:
		# Le nom du bouton dans la scène : on le retrouve par son texte, comme le ferait l'auteur.
		for enfant in taverne.find_children("*", "Button", true, false):
			var bouton := enfant as Button
			if bouton != null and bouton.text.to_lower().contains("supprim"):
				btn_supprimer = bouton
				break
	_verifier(btn_supprimer != null, "La taverne a son bouton de suppression")
	if btn_supprimer != null:
		# En ville : actif. On sélectionne l'équipe de la ville par le même chemin que l'interface.
		taverne.set("equipe_selectionnee", citadine)
		taverne.call("rafraichir_detail_equipe")
		_verifier(not btn_supprimer.disabled, "En ville, le bouton est actif")
		# Dehors : grisé, et la raison est ÉCRITE au survol.
		taverne.set("equipe_selectionnee", jouee)
		taverne.call("rafraichir_detail_equipe")
		_verifier(btn_supprimer.disabled, "Dehors, il est grisé")
		_verifier(
			btn_supprimer.tooltip_text.contains("dehors"),
			"…et il dit pourquoi : « %s »" % btn_supprimer.tooltip_text
		)
		# ⚠️ ET LE GESTE DIRECT EST REFUSÉ AUSSI : griser ne suffit pas, un appel qui ne passe pas par le
		# bouton doit se voir refuser — et l'équipe rester entière.
		var avant := GameState.equipes.size()
		taverne.call("_on_supprimer_equipe_pressed")
		_egal(GameState.equipes.size(), avant, "Le geste direct ne supprime rien")
		_verifier(GameState.equipes.has(jouee), "…et l'équipe est toujours là, ses membres avec elle")

	remove_child(taverne)
	taverne.free()
	_rendre_les_sauvegardes()
	_fin("Une équipe ne se dissout que rentrée en ville")


## ==============================================================================
## 11. DEVANT UNE VILLE, ON EST SUR LA CARTE — PAS DANS LA VILLE
## ==============================================================================

## ⭐⭐⭐ Défaut signalé par l'auteur, 7 déc. 2026, sur SA sauvegarde : « ma sauvegarde n'a pas le bouton équipe
## en exploration à reprendre […] si je prends la sauvegarde auto j'ai bien le bouton équipe en exploration (1)
## mais quand je clique dessus il s'efface et l'équipe est dissoute ».
##
## ⚠️⚠️ ELLE N'ÉTAIT PAS DISSOUTE : elle était DEVENUE INATTEIGNABLE. Une équipe ARRÊTÉE DEVANT une ville et une
## équipe ENTRÉE dans cette ville portaient EXACTEMENT le même `site_id`, donc la même réponse de
## « où est-elle ? » — et `scene_pour_equipe` envoyait les deux au hub. Le joueur se retrouvait dans une ville
## où son équipe n'avait jamais mis les pieds, sans aucun bouton pour la rejoindre.
##
## ⭐ C'EST L'IDÉE DE L'AUTEUR (`PartyData.sur_la_carte`), et elle dit ce que la position ne dit pas : « niveau
## sauvegarde on a besoin des données suivantes sur l'équipe : est-elle sur la carte ? ».
##
## ⚠️⚠️ LE TEST FAIT L'ALLER **ET** LE RETOUR : ce n'est pas parce qu'on répare « devant la ville » qu'on doit
## casser « dans la ville » — entrer en ville ouvre bien le hub, et une sauvegarde ANCIENNE (sans ce champ) se
## charge comme avant.
func test_devant_une_ville_on_est_sur_la_carte() -> void:
	_debut("Une équipe arrêtée devant une ville est sur la carte, et non dans la ville")
	_isoler_sauvegardes()

	# Une ville quelconque, pour mesurer le trajet « devant → dedans → sur la carte » : la ville de la
	# guilde se comporte désormais comme les autres (voir le test 12).
	var ville := DefinitionsSites.get_site("le_haut_col")
	_verifier(ville != null, "La ville du catalogue existe")
	_verifier(ville != null and ville.est_une_ville(), "…et c'est bien une ville")
	if ville == null:
		_rendre_les_sauvegardes()
		_fin("Une équipe arrêtée devant une ville est sur la carte, et non dans la ville")
		return

	# 1. L'ÉQUIPE ARRIVE DEVANT LA VILLE, par le geste de la carte (voir worldmap._arriver_a_destination).
	var equipe := _equipe("Les Routards", ville.id)
	equipe.sur_la_carte = true
	_egal(
		GameState.scene_pour_equipe(equipe), GameConstants.WORLDMAP,
		"Devant la ville, on reprend LA CARTE — c'est le défaut de l'auteur"
	)

	# 2. ET L'ON ENTRE EN VILLE : le hub, comme avant — la réparation ne fige pas les villes.
	GameState.equipe_active = equipe
	_egal(GameState.teleporter_equipe(equipe, ville), GameConstants.TOWN_HUB, "Entrer dans la ville ouvre le hub")
	_verifier(not equipe.sur_la_carte, "…et l'équipe n'est plus « sur la carte » : elle est DEDANS")
	_egal(
		GameState.scene_pour_equipe(equipe), GameConstants.TOWN_HUB,
		"…donc on la reprend en ville"
	)

	# 3. ET L'ON REPART : « partir en exploration » la remet sur la carte (c'est le geste inverse, et c'est ce
	# qui répare une équipe que le jeu croyait dans une ville où elle n'était pas).
	_egal(GameState.partir_en_exploration(), GameConstants.WORLDMAP, "Partir en exploration rend la carte")
	_verifier(equipe.sur_la_carte, "…et l'équipe est de nouveau sur la carte")
	_egal(
		GameState.scene_pour_equipe(equipe), GameConstants.WORLDMAP,
		"…où on la reprend"
	)

	# 4. UNE SAUVEGARDE ANCIENNE n'a pas ce champ : elle garde le comportement d'avant (faux = en ville), sinon
	# les parties d'avant cette règle changeraient de sens en se rechargeant.
	var ancienne := _equipe("Les Anciens", ville.id)
	_egal(
		GameState.scene_pour_equipe(ancienne), GameConstants.TOWN_HUB,
		"Sans le champ (sauvegarde ancienne), une ville reste une ville"
	)

	# 5. UNE PARTIE SAUVEGARDÉE DEPUIS LA CARTE SAIT OÙ ÉTAIT L'ÉQUIPE : c'est la RÉPARATION des parties écrites
	# avant ce champ — dont celle de l'auteur, sauvée depuis la carte, son équipe devant Le Haut-Col. La scène
	# où l'on a sauvegardé est une PREUVE, pas une supposition.
	var campement := _equipe("Les Routards du Nord", ville.id)
	campement.sur_la_carte = false # ⚠️ l'état d'une sauvegarde ANCIENNE : le champ n'existait pas encore
	GameState.definir_equipe_active(campement)
	_verifier(GameState.sauvegarder_partie(), "La partie s'écrit")
	var chemins: Array[String] = [GameState.chemin_slot(GameState.slot_actuel), GameState.chemin_autosave(GameState.slot_actuel)]
	var reparations := 0
	for chemin in chemins:
		if not FileAccess.file_exists(chemin):
			continue
		var fichier: SaveData = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fichier == null:
			continue
		# On refait le fichier d'AVANT : pas de champ, et la scène de la carte.
		fichier.scene_courante = GameConstants.WORLDMAP
		for eq in fichier.equipes:
			eq.sur_la_carte = false
		_egal(ResourceSaver.save(fichier, chemin), OK, "Le fichier de reprise s'écrit")
		reparations += 1
	_verifier(reparations > 0, "Le fichier de sauvegarde existe bien")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et la partie se recharge")
	_verifier(GameState.equipe_active != null, "L'équipe active revient")
	if GameState.equipe_active != null:
		_verifier(GameState.equipe_active.sur_la_carte, "…et elle est reconnue SUR LA CARTE (la scène le disait)")
		_egal(
			GameState.scene_pour_equipe(GameState.equipe_active), GameConstants.WORLDMAP,
			"…donc on la reprend sur la carte, devant la ville, et non dedans"
		)

	# ⚠️ ET LA CONTRE-ÉPREUVE : une partie sauvée depuis le HUB ne dit rien de tel — la réparation ne doit
	# s'appliquer QU'À la carte, sinon on ne pourrait plus entrer dans une ville.
	for chemin in chemins:
		if not FileAccess.file_exists(chemin):
			continue
		var fichier: SaveData = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fichier == null:
			continue
		fichier.scene_courante = GameConstants.TOWN_HUB
		for eq in fichier.equipes:
			eq.sur_la_carte = false
		ResourceSaver.save(fichier, chemin)
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "La partie du hub se recharge")
	if GameState.equipe_active != null:
		_verifier(
			not GameState.equipe_active.sur_la_carte,
			"Sauvée depuis le hub, l'équipe reste dans la ville — la réparation ne s'applique pas"
		)
		_egal(
			GameState.scene_pour_equipe(GameState.equipe_active), GameConstants.TOWN_HUB,
			"…et l'on rentre bien en ville"
		)

	_rendre_les_sauvegardes()
	_fin("Une équipe arrêtée devant une ville est sur la carte, et non dans la ville")


## ==============================================================================
## 12. ENTRER DANS LA VILLE DE LA GUILDE NE DISSOUT PLUS L'ÉQUIPE ACTIVE
## ==============================================================================

## ⭐ Demande de l'auteur : « Quand on rentre dans la ville de départ, l'équipe active est défaite. Retirer
## ça et laisser comme partout ailleurs. » La ville de la guilde se comporte donc comme les autres villes :
## l'équipe active y reste ACTIVE, elle a droit à ses services, et les autres équipes comme la réserve
## (plus de MAX_MEMBRES_PAR_EQUIPE personnages) restent visibles et manipulables.
func test_entrer_dans_la_ville_de_la_guilde_ne_dissout_pas_l_equipe_active() -> void:
	_debut("Entrer dans la ville de la guilde ne dissout pas l'équipe active")
	_isoler_sauvegardes()

	var ville := DefinitionsSites.get_site("cendregarde")
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(ville != null and ville.est_une_ville(), "La ville de la guilde existe")
	_verifier(donjon != null and donjon.est_un_donjon(), "Le donjon d'essai existe")
	if ville == null or donjon == null:
		_rendre_les_sauvegardes()
		_fin("Entrer dans la ville de la guilde ne dissout pas l'équipe active")
		return
	GameState.definir_ville_guilde(ville)

	# --- L'ÉQUIPE ACTIVE EST PLEINE, et il y a d'autres équipes + une réserve de plus de 6 personnages. ---
	var active := _equipe("Les Actifs", donjon.id)
	GameState.guilde_personnages.append(active.membres[0])
	GameState.definir_equipe_active(active)
	active.sur_la_carte = true
	while active.membres.size() < GameState.MAX_MEMBRES_PAR_EQUIPE:
		var membre := FicheEntite.new()
		membre.nom = "Actif %d" % (active.membres.size() + 1)
		GameState.guilde_personnages.append(membre)
		GameState.ajouter_membre(active, membre)
	_egal(active.membres.size(), GameState.MAX_MEMBRES_PAR_EQUIPE, "L'équipe active est pleine")

	var autre_equipe := _equipe("Les Reposés", ville.id)
	GameState.guilde_personnages.append(autre_equipe.membres[0])
	autre_equipe.statut = PartyData.Status.AUBERGE
	var garee := _equipe("Les Garés", donjon.id)
	GameState.guilde_personnages.append(garee.membres[0])
	GameState.parker_equipe(garee)

	var reserve: Array[FicheEntite] = []
	for i in range(GameState.MAX_MEMBRES_PAR_EQUIPE + 1):
		var libre := FicheEntite.new()
		libre.nom = "Réserve %d" % (i + 1)
		GameState.guilde_personnages.append(libre)
		reserve.append(libre)
	_verifier(
		reserve.size() > GameState.MAX_MEMBRES_PAR_EQUIPE,
		"La réserve dépasse le plafond d'une équipe (%d personnages)" % reserve.size()
	)

	# --- ENTRÉE DANS LA VILLE DE LA GUILDE : même règle que partout ailleurs. ---
	_egal(
		GameState.teleporter_equipe(active, ville),
		GameConstants.TOWN_HUB,
		"Entrer dans la ville de la guilde ouvre le hub"
	)
	_egal(active.statut, PartyData.Status.ACTIVE, "L'équipe active reste ACTIVE")
	_egal(GameState.equipe_active, active, "…et reste l'équipe jouée")
	_verifier(
		not active.sur_la_carte and not active.dans_donjon,
		"…elle est dans la ville, ni sur la carte ni sous terre"
	)
	_verifier(GameState.equipe_active_est_en_ville(), "La ville la reçoit avec ses services")
	_verifier(GameState.equipe_est_a_l_auberge(active), "…elle est comptée à l'auberge")

	var equipes_auberge := GameState.get_equipes_a_l_auberge()
	_verifier(equipes_auberge.has(active), "…dans la liste des équipes hébergeables")
	_verifier(equipes_auberge.has(autre_equipe), "…avec l'autre équipe rentrée en ville")
	_verifier(not equipes_auberge.has(garee), "…mais pas celle qui campe dehors")

	var presents := GameState.get_personnages_a_l_auberge()
	for perso in active.membres:
		_verifier(presents.has(perso), "Chaque membre de l'équipe active est visible en ville (%s)" % perso.nom)
	_verifier(presents.has(autre_equipe.membres[0]), "Le membre de l'autre équipe en ville est visible")
	_verifier(not presents.has(garee.membres[0]), "Le membre garé dehors n'est pas visible")
	for perso in reserve:
		_verifier(
			presents.has(perso),
			"La réserve reste visible au-delà de %d (%s)" % [GameState.MAX_MEMBRES_PAR_EQUIPE, perso.nom]
		)
	_egal(
		presents.size(),
		active.membres.size() + autre_equipe.membres.size() + reserve.size(),
		"Tous les présents sont comptés, ni plus ni moins"
	)

	# --- LES GESTES DE LA VILLE RESTENT OUVERTS, comme pour une équipe AUBERGE en ville. ---
	_egal(
		GameState.raison_de_ne_pas_retirer(active.membres[0], active),
		"",
		"En ville, on peut retirer un membre de l'équipe active"
	)
	_egal(
		GameState.raison_de_ne_pas_supprimer(active),
		"",
		"En ville, l'équipe active se dissout par le geste de la taverne"
	)

	# --- AUTRES ÉQUIPES ET DÉPART : rien n'est coincé par l'équipe active restée en ville. ---
	_verifier(GameState.definir_equipe_active(autre_equipe), "On peut basculer sur l'autre équipe en ville")
	_egal(active.statut, PartyData.Status.AUBERGE, "L'ancienne équipe active retourne à l'auberge")
	_verifier(GameState.equipe_est_a_l_auberge(active), "…et reste comptée en ville")
	_verifier(GameState.reprendre_equipe(active), "On reprend l'équipe active initiale")
	_egal(autre_equipe.statut, PartyData.Status.AUBERGE, "L'autre équipe retourne à l'auberge")
	_egal(GameState.partir_en_exploration(), GameConstants.WORLDMAP, "On repart de la ville sur la carte")
	_verifier(active.sur_la_carte, "…l'équipe active est de nouveau sur la carte")
	_egal(active.statut, PartyData.Status.ACTIVE, "…toujours active")

	_rendre_les_sauvegardes()
	_fin("Entrer dans la ville de la guilde ne dissout pas l'équipe active")

