extends Node

## ⭐⭐⭐ LES TOUCHES PAR DÉFAUT, LEUR RÉGLAGE DANS LES OPTIONS, ET LE MENU « AUTRES ACTIONS » DU DONJON.
##
## Demande de l'auteur (nouvelle conversation sur les options) :
##   • « j'aimerais qu'on paramètre les touches par défaut » — chaque geste a une action nommée dans `Touches`,
##     une touche par défaut dans `Touches.DEFAUTS`, et le joueur peut la remplacer dans `user://options.cfg`
##     (section `touches`, voir `Options.get_touche` / `Options.set_touche`) ;
##   • « groupe les boutons désamorcer, crocheter et enfoncer dans un menu sous un autre bouton "autres actions" ».
##
## ⚠️ AUCUNE VALEUR DE TOUCHE N'EST RECOPIÉE ICI : les essais lisent `Touches.DEFAUTS` et `Touches.touche_de(...)`.
## Ce qu'ils éprouvent, c'est le MÉCANISME : un défaut répond tant que le joueur n'a rien choisi, un réglage
## remplace le défaut tout de suite, et le donjon / la carte répondent à la touche ainsi lue.
##
## ⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT REDIRIGÉS : sauvegardes de test (slot 8), fichier d'options de test, et
## les scènes d'essai vivent sous user://test_tmp/touches_du_jeu.

const DOSSIER_ESSAI: String = "user://test_tmp/touches_du_jeu"
## Des touches « de rechange » pour éprouver un réglage : aucune n'est un chiffre de fiche, ni Échap.
const TOUCHES_DE_RECHANGE: Array[Key] = [
	KEY_W, KEY_X, KEY_K, KEY_L, KEY_M, KEY_P, KEY_Y, KEY_U, KEY_I, KEY_O,
	KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F11, KEY_F12,
]

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _isoler() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	# ⚠️ Les chemins d'écriture D'ABORD : le donjon et la carte sauvegardent, et nos essais écrivent des options.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	# Un fichier d'options neuf : aucun choix du joueur ne doit traîner d'un essai à l'autre.
	if FileAccess.file_exists(Options.chemin):
		DirAccess.remove_absolute(Options.chemin)
	SocleDuProjet.rendre()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test touches"
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0
	GameState.site_actuel = DefinitionsSites.get_site_de_depart()


func _nettoyer() -> void:
	# Les réglages de touches rendent leur défaut, et le fichier d'essai disparaît.
	for action in Touches.DEFAUTS:
		Options.effacer_touche(action)
	if FileAccess.file_exists(Options.chemin):
		DirAccess.remove_absolute(Options.chemin)
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces != null:
		for fichier in acces.get_files():
			DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
		for sous_dossier in acces.get_directories():
			DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))
	Options.chemin = Options.CHEMIN_DEFAUT
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	SocleDuProjet.rendre()


func _touche(code: Key) -> InputEventKey:
	var evenement := InputEventKey.new()
	evenement.keycode = code
	evenement.pressed = true
	return evenement


## Une touche qui n'est pas le défaut de l'action : le réglage doit s'en apercevoir.
func _autre_touche(defaut: Key) -> Key:
	for candidate in TOUCHES_DE_RECHANGE:
		if candidate != defaut:
			return candidate
	return KEY_W


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Témoins")
	for chemin in [
		"res://Resources/Characters/Roster_d20/fighter1.tres",
		"res://Resources/Characters/Roster_d20/fighter2.tres",
	]:
		var fiche: FicheEntite = (load(chemin) as FicheEntite).duplicate()
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


## Un niveau minuscule écrit dans le dossier d'essai : une salle de 9×7, et deux cases particulières
## déclarées par l'appelant. On ne lit AUCUN niveau du projet : ses coordonnées ne sont pas à nous.
func _ecrire_un_etage_source(particularites: Dictionary) -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_des_touches"
	etage.nom_affiche = "Étage des touches"
	etage.carte_grille = EditeurDeCarte.grille_neuve(9, 7)
	# Le coin d'entrée de `grille_neuve` porte une SORTIE : on le repasse en SOL pour marcher dessus sans
	# ouvrir la question de sortie automatique.
	etage.set_code_case(Vector2i(1, 1), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0
	for coord in particularites:
		etage.set_code_case(coord, str(particularites[coord]))
	var chemin := DOSSIER_ESSAI.path_join("etage_des_touches.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _bouton(ecran: Node, nom: String) -> Button:
	return ecran.find_child(nom, true, false) as Button


## ==============================================================================
## 1. LES TOUCHES PAR DÉFAUT ET LEUR RÉGLAGE DANS LES OPTIONS
## ==============================================================================

func test_les_touches_par_defaut_sont_reglables() -> void:
	var titre := "Chaque geste a une touche par défaut, et le joueur peut la changer dans les options"
	_debut(titre)
	_isoler()

	# --- 1. Un défaut pour CHAQUE action, et aucun choix du joueur au départ ---
	_verifier(
		not Touches.DEFAUTS.is_empty(),
		"`Touches.DEFAUTS` déclare les touches par défaut des gestes"
	)
	for action in Touches.DEFAUTS:
		var defaut: Key = int(Touches.DEFAUTS[action]) as Key
		_verifier(defaut != KEY_NONE, "L'action « %s » a une vraie touche par défaut" % action)
		_egal(Touches.touche_de(action), defaut, "Sans choix du joueur, « %s » rend son défaut" % action)
		_verifier(not Options.a_choisi_la_touche(action), "…et aucun réglage n'est encore écrit pour elle")

	# --- 2. Régler une touche : le fichier d'options la garde, et c'est elle qui répond ---
	for action in Touches.DEFAUTS:
		var defaut: Key = int(Touches.DEFAUTS[action]) as Key
		var autre := _autre_touche(defaut)
		Options.set_touche(action, autre)
		_egal(Touches.touche_de(action), autre, "Réglée, « %s » rend la touche du joueur" % action)
		_verifier(Options.a_choisi_la_touche(action), "…et le fichier dit que le joueur a choisi")
		_verifier(
			Touches.est(_touche(autre), action),
			"L'appui sur la touche réglée répond bien à « %s »" % action
		)
		_verifier(
			not Touches.est(_touche(defaut), action),
			"…et l'ancienne touche ne répond plus pour « %s »" % action
		)
		# Un maintien répété (echo) ou un relâchement n'est pas un appui.
		var relache := InputEventKey.new()
		relache.keycode = autre
		relache.pressed = false
		_verifier(not Touches.est(relache, action), "Le relâchement n'est pas un appui (« %s »)" % action)
		Options.effacer_touche(action)
		_egal(Touches.touche_de(action), defaut, "Effacé, « %s » reprend son défaut" % action)
		_verifier(not Options.a_choisi_la_touche(action), "…et le choix du joueur n'est plus là")

	# --- 3. Les six fiches : chaque touche de fiche rend son rang, une autre touche n'en ouvre aucune ---
	for i in range(Touches.FICHES.size()):
		var code := Touches.touche_de(Touches.FICHES[i])
		_egal(
			Touches.fiche_demandee(_touche(code)), i + 1,
			"La touche de la fiche %d ouvre bien le rang %d" % [i + 1, i + 1]
		)
	_egal(Touches.fiche_demandee(_touche(KEY_F12)), 0, "Une touche sans rapport n'ouvre aucune fiche")

	# --- 4. Le libellé d'un rappel suit lui aussi la touche réglée ---
	var code_camp := Touches.touche_de(Touches.CAMP)
	_egal(Touches.rappel(Touches.CAMP), "(%s)" % Touches.nom_de_touche(code_camp), "Le rappel écrit la touche réglée")
	Options.set_touche(Touches.CAMP, KEY_K)
	_egal(Touches.rappel(Touches.CAMP), "(%s)" % Touches.nom_de_touche(KEY_K), "…et il la suit quand elle change")
	Options.effacer_touche(Touches.CAMP)

	_nettoyer()
	_fin(titre)


## ==============================================================================
## 2. LE DONJON RÉPOND AUX TOUCHES (ZQSD, 1-6, C, J, E, G, ÉCHAP)
## ==============================================================================

func test_le_donjon_repond_aux_touches() -> void:
	var titre := "Le donjon suit les touches : ZQSD, 1-6, C, J, E, G et Échap"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source({
		Vector2i(4, 3): CodesDonjon.PORTE_VERROUILLEE, # la porte regardée depuis (3, 3) vers l'Est
		Vector2i(2, 3): CodesDonjon.COFFRE,           # un coffre sous les pieds, pour le geste E
	})
	_verifier(source != null, "L'étage d'essai se relit sur le disque")
	if source == null:
		_nettoyer()
		_fin(titre)
		return
	source.evenements_cases[Vector2i(4, 3)] = {"type": "PORTE_VERROUILLEE", "difficulte": 15}
	source.evenements_cases[Vector2i(2, 3)] = {"type": "COFFRE"}

	var site := FicheSite.new()
	site.id = "donjon_des_touches"
	site.nom = "Donjon des touches"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")

	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	donjon.call("charger_etage", source, true, Vector2i(2, 2))
	donjon.set("dir_joueur", 1) # Est
	donjon.call("_actualiser_vue")

	# --- 1. Z Q S D : déplacement et rotation, lus dans `Touches` ---
	var pos_depart: Vector2i = donjon.get("pos_joueur")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AVANCER)))
	_egal(
		donjon.get("pos_joueur"), pos_depart + Vector2i(1, 0),
		"La touche AVANCER fait avancer d'une case dans le regard"
	)
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.RECULER)))
	_egal(donjon.get("pos_joueur"), pos_depart, "La touche RECULER fait reculer d'une case")
	var dir_depart: int = donjon.get("dir_joueur")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.TOURNER_GAUCHE)))
	_egal(donjon.get("dir_joueur"), (dir_depart + 3) % 4, "La touche TOURNER_GAUCHE tourne à gauche")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.TOURNER_DROITE)))
	_egal(donjon.get("dir_joueur"), dir_depart, "La touche TOURNER_DROITE tourne à droite")

	# --- 2. E : Activer / Ouvrir dans le donjon (ici, un coffre sous les pieds) ---
	donjon.set("pos_joueur", Vector2i(2, 3))
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")
	var cle_coffre: String = str(donjon.call("_cle_de_case", Vector2i(2, 3)))
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.ENTRER)))
	_verifier(
		GameState.coffres_ouverts.has(cle_coffre),
		"La touche ENTRER (E) active / ouvre ce qu'on a sous la main : le coffre est ouvert"
	)

	# --- 3. G : le menu « Autres actions », grisé loin de tout, ouvert devant la porte verrouillée ---
	var btn_autres := _bouton(donjon, "BtnAutresActions")
	var menu_autres := donjon.find_child("MenuAutresActions", true, false) as Control
	var btn_desamorcer := _bouton(donjon, "BtnDesamorcer")
	var btn_crocheter := _bouton(donjon, "BtnCrocheter")
	var btn_enfoncer := _bouton(donjon, "BtnEnfoncer")
	_verifier(btn_autres != null, "Le bouton « Autres actions » est dans la scène")
	_verifier(menu_autres != null, "Le menu « Autres actions » est dans la scène")
	_verifier(
		menu_autres != null and menu_autres.get_parent() == btn_autres.get_parent()
			and menu_autres.get_index() == btn_autres.get_index() + 1,
		"Le menu est posé JUSTE SOUS le bouton « Autres actions »"
	)
	_verifier(
		btn_desamorcer != null and btn_crocheter != null and btn_enfoncer != null
			and menu_autres != null and menu_autres.is_ancestor_of(btn_desamorcer)
			and menu_autres.is_ancestor_of(btn_crocheter) and menu_autres.is_ancestor_of(btn_enfoncer),
		"Les trois gestes (désamorcer, crocheter, enfoncer) sont rangés DANS le menu"
	)
	if btn_autres == null or menu_autres == null or btn_desamorcer == null or btn_crocheter == null or btn_enfoncer == null:
		remove_child(donjon)
		donjon.free()
		_nettoyer()
		_fin(titre)
		return
	_verifier(not menu_autres.visible, "Le menu est refermé au départ")

	# Loin de tout : les trois gestes sont grisés, le bouton du menu aussi, et G ne l'ouvre pas.
	donjon.set("pos_joueur", Vector2i(2, 2))
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")
	_verifier(btn_desamorcer.disabled and btn_crocheter.disabled and btn_enfoncer.disabled, "Loin de tout, les trois gestes sont grisés")
	_verifier(btn_autres.disabled, "…et le bouton « Autres actions » est grisé lui aussi")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AUTRES_ACTIONS)))
	_verifier(not menu_autres.visible, "G n'ouvre pas un menu dont tous les gestes sont grisés")

	# Devant la porte verrouillée : crocheter et enfoncer s'allument, le menu s'ouvre avec G.
	donjon.set("pos_joueur", Vector2i(3, 3))
	donjon.set("dir_joueur", 1) # regarde la porte en (4, 3)
	donjon.call("_actualiser_vue")
	_verifier(not btn_autres.disabled, "Devant la porte verrouillée, le bouton « Autres actions » s'allume")
	_verifier(not btn_crocheter.disabled, "…le crochetage a quelque chose à faire")
	_verifier(not btn_enfoncer.disabled, "…l'enfoncement aussi")
	_verifier(btn_desamorcer.disabled, "…mais pas le désamorçage : aucun piège repéré à portée")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AUTRES_ACTIONS)))
	_verifier(menu_autres.visible, "La touche AUTRES_ACTIONS (G) ouvre le menu")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AUTRES_ACTIONS)))
	_verifier(not menu_autres.visible, "…et la même touche le referme")
	btn_autres.pressed.emit()
	_verifier(menu_autres.visible, "Le clic sur « Autres actions » ouvre le menu aussi")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AUTRES_ACTIONS)))
	_verifier(not menu_autres.visible, "G referme de nouveau")

	# Choisir un geste referme le menu : ici un crochetage sans matériel, qui refusera le geste.
	GameState.ajouter_ressource(
		GameConstants.RESSOURCE_BRICOLAGE, -GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE)
	)
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AUTRES_ACTIONS)))
	_verifier(menu_autres.visible, "Le menu est rouvert pour choisir un geste")
	btn_crocheter.pressed.emit()
	_verifier(not menu_autres.visible, "Cliquer un geste du menu le referme")
	_verifier(
		not GameState.serrures_ouvertes.has(str(donjon.call("_cle_de_case", Vector2i(4, 3)))),
		"…et sans matériel, la porte reste verrouillée (rien n'a été tenté)"
	)

	# --- 4. C : le camp s'ouvre, bloque le pas, et Échap le referme ---
	var menu_camp := donjon.get("menu_camp") as Control
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.CAMP)))
	_verifier(menu_camp != null and menu_camp.visible, "La touche CAMP (C) ouvre le camp")
	var pos_avant_camp: Vector2i = donjon.get("pos_joueur")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.AVANCER)))
	_egal(donjon.get("pos_joueur"), pos_avant_camp, "Pendant le camp, aucune touche ne déplace l'équipe")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.FERMER)))
	_verifier(menu_camp != null and not menu_camp.visible, "Échap referme le camp")

	# --- 5. J : le journal des quêtes s'ouvre, et Échap (ou J) le referme ---
	var journal_quetes := donjon.get("journal_quetes") as JournalDesQuetes
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.JOURNAL)))
	_verifier(journal_quetes != null and journal_quetes.visible, "La touche JOURNAL (J) ouvre le journal des quêtes")
	journal_quetes._unhandled_input(_touche(Touches.touche_de(Touches.JOURNAL)))
	_verifier(not journal_quetes.visible, "…et J, comme le dit le journal, le referme")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.JOURNAL)))
	_verifier(journal_quetes.visible, "Le journal se rouvre depuis le donjon")
	journal_quetes._unhandled_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not journal_quetes.visible, "Échap referme le journal des quêtes")

	# --- 6. 1 à 6 : la fiche du membre de l'équipe, Échap la referme ---
	var popup_fiche := donjon.get("popup_fiche_perso") as PopupFichePerso
	var membres: Array[FicheEntite] = equipe.membres
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[0])))
	_verifier(
		popup_fiche != null and popup_fiche.visible and popup_fiche.perso_actuel == membres[0],
		"La touche de la fiche 1 ouvre la fiche du premier membre"
	)
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[1])))
	_verifier(popup_fiche != null and popup_fiche.perso_actuel == membres[1], "…et la touche 2 passe au deuxième membre")
	popup_fiche._unhandled_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not popup_fiche.visible, "Échap referme la fiche")
	donjon.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[5])))
	_verifier(
		not popup_fiche.visible,
		"Aucune fiche ne s'ouvre pour un sixième membre qui n'existe pas"
	)

	# --- 7. Une touche réglée dans les options vaut TOUT DE SUITE dans le donjon ---
	Options.set_touche(Touches.CAMP, KEY_K)
	donjon.call("_unhandled_input", _touche(Touches.DEFAUTS[Touches.CAMP]))
	_verifier(not menu_camp.visible, "Une fois CAMP réglé ailleurs, l'ancienne touche n'ouvre plus le camp")
	donjon.call("_unhandled_input", _touche(KEY_K))
	_verifier(menu_camp.visible, "La touche choisie dans les options ouvre le camp")
	menu_camp.fermer()
	Options.effacer_touche(Touches.CAMP)

	remove_child(donjon)
	donjon.free()
	_nettoyer()
	_fin(titre)


## ==============================================================================
## 3. LA CARTE DU MONDE : E, 1-6, C, J, ÉCHAP
## ==============================================================================

func test_la_carte_du_monde_repond_aux_touches() -> void:
	var titre := "La carte du monde suit les touches : E, 1-6, C, J et Échap"
	_debut(titre)
	_isoler()
	var depart := DefinitionsSites.get_site_de_depart()
	# Le lieu où aller : un autre lieu de la région, relié au départ par le chemin hexagonal (l'ancien graphe de
	# liens `DefinitionsSites.get_voisins` n'existe plus).
	var ailleurs: FicheSite = null
	if depart != null and GameState.region != null:
		for site in GameState.region.get_sites():
			if site == null or site.id == depart.id:
				continue
			if Voyage.est_joignable(GameState.region, depart.case_carte, site.case_carte):
				ailleurs = site
				break
	_verifier(depart != null and ailleurs != null, "Le lieu de départ a un autre lieu joignable où voyager")
	if depart == null or ailleurs == null:
		_nettoyer()
		_fin(titre)
		return

	var equipe := _une_equipe()
	GameState.site_actuel = depart
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	carte.call("_rafraichir")

	# --- 1. E : le bouton d'action de la carte ---
	# ⭐⭐⭐ Le déplacement est FLUIDE (8 jan. 2027 : plus d'étape à presser) : en marche, le bouton d'action
	# SUSPEND le trajet sur place (« S'arrêter ici », halte exacte), puis propose « Reprendre la marche ». La
	# touche ENTRER (E) fait le geste du bouton d'action dans les deux sens.
	carte.call("_on_marqueur_presse", ailleurs)
	var bouton_action := _bouton(carte, "BtnAction")
	if equipe.marche_en_cours() and carte.get("_combat_en_attente") == null:
		_verifier(
			bouton_action != null and not bouton_action.disabled,
			"En route vers un lieu, le bouton d'action est actif (il dit : « %s »)"
				% (bouton_action.text if bouton_action != null else "-")
		)
		var position_avant: Vector2 = carte.call("_position_de_l_equipe") as Vector2
		carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.ENTRER)))
		_verifier(equipe.est_en_halte(), "La touche ENTRER (E) suspend la marche (halte exacte)")
		var position_halte: Vector2 = carte.call("_position_de_l_equipe") as Vector2
		_verifier(
			position_halte.distance_to(position_avant) < 0.01,
			"…sans déplacer le pion d'un pixel (%.2f px)" % position_halte.distance_to(position_avant)
		)
		carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.ENTRER)))
		_verifier(equipe.marche_en_cours(), "Un second appui sur ENTRER reprend la marche là où elle s'était arrêtée")
	else:
		_verifier(
			(GameState.site_actuel != null and GameState.site_actuel == ailleurs)
				or carte.get("_combat_en_attente") != null,
			"Le clic sur le lieu met l'équipe en route (ou l'y amène, ou un combat l'attend)"
		)

	# --- 2. 1 à 6 : la fiche du membre, Échap la referme ---
	var popup_fiche := carte.get("popup_fiche") as PopupFichePerso
	var membres: Array[FicheEntite] = equipe.membres
	carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[0])))
	_verifier(
		popup_fiche != null and popup_fiche.visible and popup_fiche.perso_actuel == membres[0],
		"La touche de la fiche 1 ouvre la fiche du premier membre sur la carte"
	)
	carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[1])))
	_verifier(popup_fiche != null and popup_fiche.perso_actuel == membres[1], "…et la touche 2 passe au deuxième membre")
	popup_fiche._unhandled_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not popup_fiche.visible, "Échap referme la fiche de personnage")

	# --- 3. J : le journal des quêtes ; Échap le referme ---
	var journal_quetes := carte.get("journal_quetes") as JournalDesQuetes
	carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.JOURNAL)))
	_verifier(journal_quetes != null and journal_quetes.visible, "La touche JOURNAL (J) ouvre le journal des quêtes sur la carte")
	journal_quetes._unhandled_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not journal_quetes.visible, "Échap referme le journal des quêtes")

	# --- 4. C : le camp ; Échap le referme (MenuCamp lui-même, la carte ne le fait pas à sa place) ---
	var menu_camp := carte.get("menu_camp") as MenuCamp
	carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.CAMP)))
	_verifier(menu_camp != null and menu_camp.visible, "La touche CAMP (C) ouvre le camp sur la carte")
	carte.call("_unhandled_input", _touche(Touches.touche_de(Touches.FICHES[0])))
	_verifier(not popup_fiche.visible, "Le camp ouvert, les chiffres n'ouvrent pas de fiche derrière lui")
	menu_camp._unhandled_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not menu_camp.visible, "Échap referme le camp depuis la carte (son bouton « Fermer le camp » a le même geste)")

	remove_child(carte)
	carte.free()
	_nettoyer()
	_fin(titre)


## ==============================================================================
## 4. F10 : LE MENU DE DEBUG (SI ACTIVÉ) ET ÉCHAP QUI LE REFERME
## ==============================================================================

func test_f10_ouvre_le_menu_de_debug_et_echap_le_referme() -> void:
	var titre := "F10 (ou la touche réglée) ouvre le menu de debug quand il est activé ; Échap le referme"
	_debut(titre)
	_isoler()
	var panneau := MenuDebug.get("_panneau") as Control
	if not GameConstants.DEBUG_ENABLED or panneau == null:
		print("  · debug désactivé (GameConstants.DEBUG_ENABLED = %s) — rien à éprouver" % str(GameConstants.DEBUG_ENABLED))
		_nettoyer()
		_fin(titre)
		return
	MenuDebug.call("_basculer", false)
	MenuDebug._unhandled_key_input(_touche(Touches.touche_de(Touches.DEBUG)))
	_verifier(panneau.visible, "La touche DEBUG ouvre le panneau de debug")
	MenuDebug._unhandled_key_input(_touche(Touches.touche_de(Touches.FERMER)))
	_verifier(not panneau.visible, "Échap referme le panneau de debug, comme son bouton « Fermer »")
	MenuDebug._unhandled_key_input(_touche(Touches.touche_de(Touches.DEBUG)))
	MenuDebug._unhandled_key_input(_touche(Touches.touche_de(Touches.DEBUG)))
	_verifier(not panneau.visible, "La même touche rouvre puis referme (bascule)")
	_nettoyer()
	_fin(titre)
