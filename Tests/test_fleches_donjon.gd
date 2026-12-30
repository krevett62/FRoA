extends Node

## ⭐ LES QUATRE FLÈCHES DE DIRECTION DE LA VUE DONJON + LE PETIT MOUVEMENT DE MARCHE.
##
## Demande de l'auteur : « placer 4 flèches de direction discrètes (semi-transparentes, contour doré ?)
## permettant de diriger le groupe (en plus des touches clavier classiques) » et « un petit mouvement de
## caméra à chaque pas vers l'avant/arrière simulant la marche ».
##
## Ce que ce fichier verrouille, c'est la MÉCANIQUE de Scenes/Dungeon/dungeon.gd :
##   • quatre boutons fléchés existent AU-DESSUS de la vue 3D, semi-transparents, à contour doré, sans focus ;
##   • ▲ avance, ▼ recule, ◀ et ▶ tournent (sans avancer) — le même geste que le clavier ;
##   • un pas réussi anime la caméra dans son sens puis la rend exactement à sa pose ; un pas bloqué par un
##     mur, ou un camp ouvert, ne déplace ni l'équipe ni la caméra ;
##   • quand le blocage disparaît (camp refermé), les flèches fonctionnent de nouveau.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE NI COORDONNÉE D'UN NIVEAU DE L'AUTEUR N'EST RECOPIÉE : l'étage d'essai est
## fabriqué ici et écrit dans `user://test_tmp/fleches_donjon/`.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde à chaque
## pas, un essai ne doit jamais écrire dans la partie de l'auteur.

const DOSSIER_ESSAI: String = "user://test_tmp/fleches_donjon"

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
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	# ⚠️ Les écritures d'abord : le donjon sauvegarde à chaque pas.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test fleches donjon"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Fleches")
	var fiche: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_des_fleches"
	etage.nom_affiche = "Étage des flèches"
	etage.carte_grille = EditeurDeCarte.grille_neuve(9, 7)
	# Le coin d'entrée de `grille_neuve` porte une SORTIE : on le repasse en SOL pour que marcher dessus
	# n'ouvre pas la question de sortie automatique pendant l'essai des flèches.
	etage.set_code_case(Vector2i(1, 1), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0
	var chemin := DOSSIER_ESSAI.path_join("etage_des_fleches.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))


## Avance l'animation de pas en cours d'une fraction de sa durée. L'animation est mise en pause et avancée
## à la main : un essai ne dépend pas du temps réel de la machine (l'image suivante peut être très longue).
func _avancer_le_pas(vue: VueCouloir3D, fraction: float) -> void:
	var tween := vue.get("_tween_pas") as Tween
	if tween == null:
		return
	tween.pause()
	tween.custom_step(VueCouloir3D.DUREE_PAS * fraction)


## Même geste pour une rotation : avance l'animation de rotation en cours d'une fraction de sa durée.
func _avancer_la_rotation(vue: VueCouloir3D, fraction: float) -> void:
	var tween := vue.get("_tween_pas") as Tween
	if tween == null:
		return
	tween.pause()
	tween.custom_step(VueCouloir3D.DUREE_ROTATION * fraction)


# ==============================================================================
# LES FLÈCHES ET LE PAS
# ==============================================================================

func test_les_fleches_dirigent_le_groupe_et_le_pas_anime_la_camera() -> void:
	var titre := "Les quatre flèches dirigent le groupe ; un pas anime la caméra, un mur non"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	_verifier(source != null, "L'étage d'essai se relit sur le disque")
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var site := FicheSite.new()
	site.id = "donjon_fleches_essai"
	site.nom = "Donjon des flèches"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)

	# --- 1. LES QUATRE BOUTONS : posés sur la vue 3D, semi-transparents, contour doré, sans focus. ---
	var vue := donjon.get("vue_couloir") as VueCouloir3D
	_verifier(vue != null, "La vue 3D du donjon est montée")
	var support := donjon.find_child("FlechesDeDirection", true, false) as Control
	_verifier(
		support != null and vue != null and support.get_parent() == vue,
		"⭐⭐ Les quatre flèches sont posées AU-DESSUS de la vue 3D du donjon"
	)
	var croix := donjon.find_child("Croix", true, false) as Control
	_verifier(
		croix != null and croix.anchor_left >= 0.99 and croix.anchor_right >= 0.99
			and croix.anchor_top >= 0.99 and croix.anchor_bottom >= 0.99,
		"⭐⭐ Le pavé est ancré en bas à DROITE de la vue 3D, contre le panneau latéral"
	)
	if croix != null:
		_verifier(
			croix.offset_right <= 0.0 and croix.offset_left < croix.offset_right,
			"…son bord droit longe le bord droit de la vue (collé sur la gauche du menu/journal)"
		)
	var boutons: Dictionary = {}
	for nom in ["FlecheAvant", "FlecheReculer", "FlecheGauche", "FlecheDroite"]:
		var bouton := donjon.find_child(nom, true, false) as Button
		boutons[nom] = bouton
		_verifier(bouton != null, "⭐ La flèche « %s » existe" % nom)
		if bouton == null:
			continue
		_verifier(bouton.text.strip_edges() != "", "…elle montre une flèche")
		_verifier(bouton.focus_mode == Control.FOCUS_NONE, "…et ne prend pas le focus clavier")
		var style := bouton.get_theme_stylebox("normal") as StyleBoxFlat
		_verifier(style != null, "…avec un habillage StyleBoxFlat")
		if style != null:
			_verifier(style.border_width_left > 0 and style.border_width_top > 0, "…et un contour visible")
			_verifier(
				style.border_color.a < 1.0 and style.bg_color.a < 1.0,
				"⭐⭐ Le bouton et son contour sont SEMI-TRANSPARENTS"
			)
			_verifier(
				style.border_color.r > style.border_color.b,
				"⭐⭐ Le contour tire sur l'or (rouge > bleu) — « %s »" % str(style.border_color)
			)
	var avant := boutons.get("FlecheAvant") as Button
	var reculer := boutons.get("FlecheReculer") as Button
	var gauche := boutons.get("FlecheGauche") as Button
	var droite := boutons.get("FlecheDroite") as Button
	if avant == null or reculer == null or gauche == null or droite == null or vue == null:
		remove_child(donjon)
		donjon.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# --- 2. ▲ AVANCE : l'équipe change de case et la caméra GLISSE de la case quittée à la case d'arrivée. ---
	donjon.call("charger_etage", source, true, Vector2i(3, 3))
	donjon.set("dir_joueur", 1) # Est
	donjon.call("_actualiser_vue")
	var base_depart: Vector3 = VueCouloir3D.pose_de_la_camera(Vector2i(3, 3), 1)["position"]
	var base_avant: Vector3 = VueCouloir3D.pose_de_la_camera(Vector2i(4, 3), 1)["position"]
	avant.pressed.emit()
	_egal(donjon.get("pos_joueur"), Vector2i(4, 3), "⭐⭐ ▲ fait avancer l'équipe dans la direction du regard")
	_egal(donjon.get("dir_joueur"), 1, "…sans changer le regard")
	_egal(
		vue.camera().position, base_depart,
		"⭐⭐ Le pas démarre visuellement à la case quittée (plus de saut instantané)"
	)
	_verifier(vue.get("_tween_pas") != null, "⭐⭐ Un pas réussi démarre l'animation de marche")
	_avancer_le_pas(vue, 0.5)
	var milieu := vue.camera().position
	_verifier(
		milieu.x > base_depart.x and milieu.x < base_avant.x,
		"⭐⭐ En avançant vers l'Est, la caméra est à mi-chemin entre les deux cases"
	)
	_verifier(
		absf(milieu.y - base_avant.y) > 0.001 \
			and signf(milieu.y - base_avant.y) == -signf(VueCouloir3D.AMPLITUDE_HAUT_PAS),
		"⭐⭐ …et la hauteur de l'œil varie (bond ou plongée) : le pas se voit"
	)
	_avancer_le_pas(vue, 0.5)
	_egal(vue.camera().position, base_avant, "⭐⭐ Après le pas, la caméra arrive exactement à la case suivante")

	# --- 3. ▼ RECULE : la caméra glisse de la case quittée vers la précédente, dans l'autre sens. ---
	reculer.pressed.emit()
	_egal(donjon.get("pos_joueur"), Vector2i(3, 3), "⭐⭐ ▼ fait reculer l'équipe")
	_egal(vue.camera().position, base_avant, "⭐⭐ En reculant, le pas repart de la case quittée")
	var base_arriere: Vector3 = VueCouloir3D.pose_de_la_camera(Vector2i(3, 3), 1)["position"]
	_avancer_le_pas(vue, 0.5)
	var milieu_arriere := vue.camera().position
	_verifier(
		milieu_arriere.x < base_avant.x and milieu_arriere.x > base_arriere.x,
		"⭐⭐ En reculant, la caméra repart vers -X, entre les deux cases"
	)
	_verifier(
		absf(milieu_arriere.y - base_arriere.y) > 0.001 \
			and signf(milieu_arriere.y - base_arriere.y) == -signf(VueCouloir3D.AMPLITUDE_HAUT_PAS),
		"…et la hauteur varie aussi en reculant"
	)
	_avancer_le_pas(vue, 0.5)
	_egal(vue.camera().position, base_arriere, "…puis arrive exactement à la case précédente")

	# --- 4. ◀ ET ▶ TOURNENT sans avancer, fluidement et SANS bond. ---
	var pos_avant_tour: Vector2i = donjon.get("pos_joueur")
	var base_tour: Vector3 = VueCouloir3D.pose_de_la_camera(pos_avant_tour, 1)["position"]
	var lacet_est: float = VueCouloir3D.pose_de_la_camera(pos_avant_tour, 1)["yaw"]
	gauche.pressed.emit()
	_egal(donjon.get("dir_joueur"), 0, "⭐⭐ ◀ tourne le groupe vers la gauche (Est → Nord)")
	_egal(donjon.get("pos_joueur"), pos_avant_tour, "…sans faire un pas")
	_verifier(
		absf(vue.camera().rotation.y - lacet_est) < 0.001,
		"⭐⭐ La rotation démarre sur l'ancien regard"
	)
	_egal(vue.camera().position, base_tour, "⭐⭐ Rotation sans bond : la position ne bouge pas")
	_avancer_la_rotation(vue, 0.5)
	_verifier(
		vue.camera().rotation.y > lacet_est and vue.camera().rotation.y < 0.0,
		"⭐⭐ À mi-chemin, la caméra tourne progressivement"
	)
	_egal(vue.camera().position, base_tour, "⭐ …toujours sans bond ni plongée")
	_avancer_la_rotation(vue, 0.5)
	_verifier(absf(vue.camera().rotation.y) < 0.001, "⭐⭐ La rotation s'achève sur le nouveau regard")
	_egal(vue.camera().position, base_tour, "…sans avoir quitté la case")
	droite.pressed.emit()
	_egal(donjon.get("dir_joueur"), 1, "⭐⭐ ▶ tourne dans l'autre sens (Nord → Est)")
	_egal(donjon.get("pos_joueur"), pos_avant_tour, "…toujours sans avancer")
	_avancer_la_rotation(vue, 0.5)
	_avancer_la_rotation(vue, 0.5)
	_verifier(
		absf(vue.camera().rotation.y - lacet_est) < 0.001,
		"…et revient au regard de l'Est"
	)
	_egal(vue.camera().position, base_tour, "…sans bond là non plus")

	# --- 5. FACE À UN MUR : la flèche ne déplace rien et la caméra ne fait AUCUN mouvement de pas. ---
	donjon.call("charger_etage", source, true, Vector2i(1, 2))
	donjon.set("dir_joueur", 3) # Ouest : le bord de la grille est un mur
	donjon.call("_actualiser_vue")
	var base_mur := vue.camera().position
	avant.pressed.emit()
	_egal(donjon.get("pos_joueur"), Vector2i(1, 2), "⚠ Face à un mur, ▲ ne fait pas avancer")
	_verifier(vue.get("_tween_pas") == null, "⭐⭐ Un pas refusé ne démarre aucune animation")
	_avancer_le_pas(vue, 0.5)
	_egal(vue.camera().position, base_mur, "⭐⭐ Un pas refusé n'anime pas la caméra")

	# --- 6. LE CAMP OUVERT bloque les flèches ; refermé, elles remarchent. ---
	var menu_camp := donjon.get("menu_camp") as Control
	if menu_camp != null:
		donjon.set("dir_joueur", 1)
		donjon.call("_actualiser_vue")
		menu_camp.visible = true
		avant.pressed.emit()
		_egal(donjon.get("pos_joueur"), Vector2i(1, 2), "⚠ Camp ouvert : ▲ ne fait pas bouger le groupe")
		gauche.pressed.emit()
		_egal(donjon.get("dir_joueur"), 1, "…et ◀ ne le tourne pas non plus")
		menu_camp.visible = false
		avant.pressed.emit()
		_egal(donjon.get("pos_joueur"), Vector2i(2, 2), "⭐⭐ Camp refermé : les flèches remarchent")

	remove_child(donjon)
	donjon.free()
	_vider_le_dossier_de_test()
	_fin(titre)
