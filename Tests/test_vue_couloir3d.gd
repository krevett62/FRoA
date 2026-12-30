extends Node
## ⭐⭐⭐⭐⭐ LA VUE DU DONJON (`VueCouloir3D`) — une vraie scène 3D bâtie À PARTIR DE LA GRILLE ASCII de
## l'étage (`DonjonEtage.carte_grille`). C'est ELLE que montrent le donjon et le fond du combat.
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE :
##   • la géométrie naît de la grille : un sol et un plafond par case où l'on marche, une face de mur sur
##     chaque bord qui donne sur une case qui bouche la vue — nulle part ailleurs ;
##   • la caméra se pose au centre de la case du joueur, à hauteur d'œil, et tourne avec la direction ;
##   • l'image d'une face vient de la TABLE DES MATÉRIAUX : mur carré tuilé, image portrait = panneau posé
##     au sol devant le mur de fond (à la taille réelle du pack : taille d'image / PIXELS_PAR_METRE) ;
##   • un mur « #T » sans matériau allume une torche (une lumière chaude), un « #T » avec matériau n'en
##     allume pas ;
##   • la géométrie n'est construite QU'UNE FOIS par étage ; les listes de la partie (coffres ouverts,
##     cases révélées) changent l'allure des objets sans rien reconstruire ; un BOSS ne pose aucun objet.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les codes se lisent sur `CodesDonjon`, les tailles sur
## les constantes de `VueCouloir3D`. Les seuls mots écrits ici sont ceux que l'essai invente.

var echecs: Array[String] = []


## ==============================================================================
## LA GÉOMÉTRIE — bâtie à partir de la grille ASCII
## ==============================================================================

func test_la_vue_batit_le_monde_a_partir_de_la_grille_ascii() -> void:
	var titre := "La vue 3D bâtit sol, plafond et faces uniquement à partir de la grille ASCII"
	_debut(titre)
	# Une pièce d'UNE case où l'on marche, entourée de quatre murs : toutes les autres cases bouchent la vue.
	var etage := _etage_en_pierre(["# # #", "# . #", "# # #"])
	etage.id_etage = "essai_grille"
	var vue := _monter_la_vue()
	_verifier(vue != null, "La vue 3D se monte dans un arbre")
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 0)

	_verifier(vue.geometrie() != null, "⭐⭐ La géométrie est construite")
	_egal(_compter_les_faces(vue), 4, "⭐⭐ Une case ouverte entourée de murs donne QUATRE faces (une par bord)")
	# Le sol et le plafond : deux plans par case ouverte, avec les images des matériaux SOL et PLAFOND.
	var sol := _materiau_de_code(etage, CodesDonjon.SOL)
	var plafond := _materiau_de_code(etage, CodesDonjon.PLAFOND)
	var images_planes: Array[Texture2D] = []
	for noeud in _meshes(vue.geometrie()):
		var plan := noeud.mesh as PlaneMesh
		if plan == null:
			continue
		var materiau := noeud.material_override as StandardMaterial3D
		if materiau != null and materiau.albedo_texture != null:
			images_planes.append(materiau.albedo_texture)
	_verifier(images_planes.has(sol.texture), "⭐⭐ Le SOL vient du matériau du code SOL (« . »)")
	_verifier(images_planes.has(plafond.texture), "⭐⭐ Le PLAFOND vient du matériau du code PLAFOND (« ^ »)")
	# Le mur de fond : une face porte l'image du matériau MUR (« # »).
	var mur := _materiau_de_code(etage, CodesDonjon.MUR)
	var trouve_mur := false
	for noeud in _meshes(vue.geometrie()):
		if noeud.mesh is QuadMesh and _texture_du_noeud(noeud) == mur.texture:
			trouve_mur = true
	_verifier(trouve_mur, "⭐⭐ Une face de mur porte l'image du matériau MUR (« # »)")

	# ⭐⭐ LA CAMÉRA : au centre de la case, à hauteur d'œil, tournée selon la direction.
	var pose := VueCouloir3D.pose_de_la_camera(Vector2i(1, 1), 0)
	var centre := VueCouloir3D.centre_de_case(Vector2i(1, 1))
	_egal(vue.camera().position, pose["position"], "⭐⭐ La caméra se pose à la position de la case")
	_egal(centre.x, (1.0 + 0.5) * VueCouloir3D.CASE, "…le centre d'une case suit CASE (x)")
	_egal(centre.z, (1.0 + 0.5) * VueCouloir3D.CASE, "…le centre d'une case suit CASE (z)")
	_egal(vue.camera().position.y, VueCouloir3D.HAUTEUR_OEUIL, "…à hauteur d'œil")
	_egal(vue.camera().rotation.y, 0.0, "…et regarde vers le Nord (rotation 0) pour la direction 0")
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	_verifier(absf(vue.camera().rotation.y + PI * 0.5) < 0.001, "⭐⭐ La direction 1 (Est) tourne la caméra d'un quart de tour vers l'Est")
	vue.actualiser_vue(etage, Vector2i(1, 1), 3)
	_verifier(absf(vue.camera().rotation.y - PI * 0.5) < 0.001, "…et la direction 3 (Ouest) dans l'autre sens")

	# ⭐⭐ ON NE RECONSTRUIT PAS : changer de case ou de direction garde la même géométrie.
	var premier := vue.geometrie().get_child(0) if vue.geometrie().get_child_count() > 0 else null
	var nombre := vue.geometrie().get_child_count()
	vue.actualiser_vue(etage, Vector2i(1, 1), 2)
	_verifier(vue.geometrie().get_child_count() == nombre, "⭐⭐ Bouger ou tourner ne reconstruit pas la géométrie")
	if premier != null and vue.geometrie().get_child_count() > 0:
		_verifier(vue.geometrie().get_child(0) == premier, "…les nœuds sont les mêmes instances")
	# Un AUTRE étage, lui, remplace la géométrie.
	var autre := _etage_en_pierre(["# # # #", "# . . #", "# # # #"])
	autre.id_etage = "essai_autre"
	vue.actualiser_vue(autre, Vector2i(1, 1), 0)
	_egal(_compter_les_faces(vue), 6, "⭐⭐ Changer d'étage reconstruit ses faces (deux cases ouvertes : six faces)")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LES IMAGES DE FACE — mur tuilé, panneau posé au sol, mur de fond derrière
## ==============================================================================

func test_une_image_portrait_est_un_panneau_pose_au_sol_devant_le_mur_de_fond() -> void:
	var titre := "Un matériau portrait pose un PANNEAU à sa taille réelle devant le mur de fond"
	_debut(titre)
	var etage := _etage_en_pierre(["# # #", "# . P", "# # #"])
	etage.id_etage = "essai_panneau"
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)

	# La face du code PORTE (« P ») est celle que voit la case (1,1) vers l'Est (direction 1).
	var face := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face != null, "La face de la porte existe")
	var porte := _materiau_de_code(etage, CodesDonjon.PORTE)
	var mur := _materiau_de_code(etage, CodesDonjon.MUR)
	var panneau: MeshInstance3D = null
	var fond: MeshInstance3D = null
	if face != null:
		for noeud in _meshes(face):
			if _texture_du_noeud(noeud) == porte.texture:
				panneau = noeud
			elif _texture_du_noeud(noeud) == mur.texture:
				fond = noeud
	_verifier(panneau != null, "⭐⭐ L'image du matériau PORTE est posée sur la face")
	_verifier(fond != null, "⭐⭐ Le mur de fond de l'étage est derrière elle")
	if panneau != null:
		var taille_attendue: Vector2 = porte.texture.get_size() / VueCouloir3D.PIXELS_PAR_METRE
		var quad := panneau.mesh as QuadMesh
		_verifier(quad != null, "…sur un quad")
		if quad != null:
			_verifier(
				quad.size.is_equal_approx(taille_attendue),
				"⭐⭐⭐ Un panneau portrait garde sa taille réelle du pack (image / PIXELS_PAR_METRE) : attendu %s, obtenu %s"
				% [str(taille_attendue), str(quad.size)]
			)
			_verifier(
				absf(panneau.position.y - quad.size.y * 0.5) < 0.001,
				"⭐⭐ Le panneau est POSÉ AU SOL (son centre est à la moitié de sa hauteur)"
			)
		var materiau := panneau.material_override as StandardMaterial3D
		if materiau != null:
			_egal(materiau.uv1_scale, Vector3.ONE, "…et son image n'est pas tuilée (uv1_scale = 1)")
	# Le panneau doit être plus PRÈS du joueur que le mur de fond (la face est à l'Est : on mesure la
	# distance au centre de la case, pas un axe en particulier).
	var centre_joueur := VueCouloir3D.centre_de_case(Vector2i(1, 1))
	_verifier(
		fond == null or panneau == null or panneau.global_position.distance_to(centre_joueur) < fond.global_position.distance_to(centre_joueur),
		"…le panneau est devant le mur de fond (du côté du joueur)"
	)

	# Un mur CARRÉ de matériau, lui, est TUILÉ sur toute la face (échelle d'UV > 1).
	var face_mur := _face_de(vue, Vector2i(1, 2), 2)
	_verifier(face_mur != null, "La face du mur du fond existe")
	if face_mur != null:
		var tuile: MeshInstance3D = null
		for noeud in _meshes(face_mur):
			if _texture_du_noeud(noeud) == mur.texture:
				tuile = noeud
		_verifier(tuile != null, "Le mur du fond porte l'image du matériau MUR")
		if tuile != null:
			var materiau_mur := tuile.material_override as StandardMaterial3D
			if materiau_mur != null:
				_verifier(
					materiau_mur.uv1_scale.x > 1.0,
					"⭐⭐ Un mur carré est TUILÉ (son échelle d'UV vaut CASE / largeur d'une tuile en mètres)"
				)
	_liberer_la_vue(vue)
	_fin(titre)


func test_la_carte_de_normales_du_materiau_habille_le_materiau_3d_de_la_face() -> void:
	var titre := "La carte de normales d'un matériau est portée par le matériau 3D de la face (et s'oublie sans elle)"
	_debut(titre)
	var etage := _etage_en_pierre(["# # #", "# . P", "# # #"])
	etage.id_etage = "essai_normale"
	var porte := _materiau_de_code(etage, CodesDonjon.PORTE)
	porte.normale = _texture_d_essai(3, 4, Color(0.5, 0.5, 1.0))
	var mur := _materiau_de_code(etage, CodesDonjon.MUR)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	var face := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face != null, "La face de la porte existe")
	var materiau_porte: StandardMaterial3D = null
	var materiau_mur: StandardMaterial3D = null
	if face != null:
		for noeud in _meshes(face):
			var m := noeud.material_override as StandardMaterial3D
			if m == null or m.albedo_texture == null:
				continue
			if m.albedo_texture == porte.texture:
				materiau_porte = m
			elif m.albedo_texture == mur.texture:
				materiau_mur = m
	_verifier(materiau_porte != null, "⭐ Le panneau de la porte a bien un matériau 3D à image")
	if materiau_porte != null:
		_verifier(
			materiau_porte.normal_enabled and materiau_porte.normal_texture == porte.normale,
			"⭐⭐⭐ Avec une carte de normales, le matériau 3D de la face la porte (normal_enabled + normal_texture)"
		)
	if materiau_mur != null:
		_verifier(
			not (materiau_mur.normal_enabled and materiau_mur.normal_texture != null),
			"⭐⭐ Sans carte de normales, le mur de fond reste plat (aucune normale inventée)"
		)
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LA TORCHE — un mur « #T » sans matériau allume une lumière chaude
## ==============================================================================

func test_un_mur_a_torche_sans_materiau_allume_une_torche() -> void:
	var titre := "Un « #T » sans matériau allume une torche ; un « #T » qui a son image n'en allume pas"
	_debut(titre)
	var etage := _etage_en_pierre(["# # #", "# . " + CodesDonjon.MUR_TORCHE, "# # #"])
	etage.id_etage = "essai_torche"
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	var lumiere := _lumiere_de_torche(vue)
	_verifier(lumiere != null, "⭐⭐ Un mur « #T » sans matériau porte une lumière de torche")
	if lumiere != null:
		_egal(lumiere.light_color, VueCouloir3D.COULEUR_TORCHE, "…de la couleur chaude de la vue")
		_verifier(lumiere.light_energy > 0.0, "…et allumée")

	# Le même mur avec un matériau dédié : c'est SON image qui parle, plus de torche dessinée.
	var torche := Materiau.new()
	torche.code = CodesDonjon.MUR_TORCHE
	torche.texture = _texture_d_essai(4, 4, Color(0.9, 0.6, 0.2))
	etage.materiaux.append(torche)
	var autre := _etage_en_pierre(["# # #", "# . " + CodesDonjon.MUR_TORCHE, "# # #"])
	autre.id_etage = "essai_torche_image"
	autre.materiaux.append(torche)
	vue.actualiser_vue(autre, Vector2i(1, 1), 1)
	_verifier(_lumiere_de_torche(vue) == null, "⭐ Un « #T » qui a son propre matériau n'allume plus de torche")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## CE QUI CHANGE EN JEU — coffre ouvert, case révélée, aucun objet pour le boss
## ==============================================================================

func test_les_listes_de_la_partie_changent_les_objets_sans_reconstruire() -> void:
	var titre := "Coffre ouvert, case révélée : les objets changent, la géométrie reste ; un BOSS n'affiche rien"
	_debut(titre)
	var etage := _etage_en_pierre(["# # # # #", "# . C B #", "# # # # #"])
	etage.id_etage = "essai_dynamique"
	# Une porte dérobée CACHÉE sur le mur du Nord (1,0) : elle ne se montre qu'une fois révélée.
	var cachee := FichePlaceable.new()
	cachee.id = "essai_cachee"
	cachee.code = "ESSAI_CACHE"
	cachee.est_face = true
	cachee.is_hidden = true
	cachee.texture_face = _texture_d_essai(3, 4, Color(0.4, 0.3, 0.2))
	etage.evenements_cases[Vector2i(1, 0)] = { "type": "PLACEABLE", "placeable": cachee }

	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var cle_coffre := "%s:%d,%d" % [etage.id_etage, 2, 1]
	var cle_boss := "%s:%d,%d" % [etage.id_etage, 3, 1]
	var cle_cachee := "%s:%d,%d" % [etage.id_etage, 1, 0]

	vue.actualiser_vue(etage, Vector2i(1, 1), 0)
	var coffre := _dynamique_de_genre(vue, "coffre", Vector2i(2, 1))
	var boss := _dynamique_de_genre(vue, "boss", Vector2i(3, 1))
	var face_cachee := _dynamique_de_genre(vue, "face_placeable", Vector2i(1, 0))
	_verifier(coffre != null, "⭐⭐ Un code COFFRE pose un coffre")
	_verifier(boss == null, "⭐⭐ Un code BOSS ne pose AUCUN objet : la rencontre se joue à l'arrivée sur la case")
	_verifier(face_cachee != null, "⭐⭐ Un placeable de face est enregistré sur sa face")
	if coffre != null:
		_verifier(_coffre_montre(coffre, false),
			"⭐ Le coffre fermé montre son état fermé (modèle du pack, ou boîte entière)")
		_verifier(absf(coffre.rotation.y - wrapf(-float(0) * PI / 2.0, -PI, PI)) < 0.001,
			"⭐ Le coffre fait face au joueur quand il le regarde")
	if face_cachee != null:
		_verifier(not face_cachee.visible, "⭐⭐⭐ Un placeable CACHÉ n'est pas montré avant d'être révélé")

	var nombre := vue.geometrie().get_child_count()
	var premier := vue.geometrie().get_child(0)
	vue.actualiser_vue(etage, Vector2i(1, 1), 0, [cle_coffre], [cle_boss], [cle_cachee])
	_verifier(vue.geometrie().get_child_count() == nombre and vue.geometrie().get_child(0) == premier,
		"⭐⭐ Les listes de la partie ne reconstruisent PAS la géométrie")
	if coffre != null:
		_verifier(_coffre_montre(coffre, true),
			"⭐⭐ Un coffre OUVERT montre son état ouvert (modèle du pack, ou boîte aplatie)")
	if face_cachee != null:
		_verifier(face_cachee.visible, "⭐⭐⭐ Une case RÉVÉLÉE montre sa porte dérobée")
	# Le coffre se retourne avec le joueur : vu du Sud, il montre encore sa face.
	vue.actualiser_vue(etage, Vector2i(1, 1), 2, [cle_coffre], [cle_boss], [cle_cachee])
	if coffre != null:
		_verifier(absf(coffre.rotation.y - wrapf(-float(2) * PI / 2.0, -PI, PI)) < 0.001,
			"⭐ Vu d'un autre côté, le coffre se retourne pour rester de face")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## SANS AUCUN MATÉRIAU — la vue tient debout (aplats) et ne lève pas d'erreur
## ==============================================================================

func test_un_etage_sans_materiau_se_dessine_quand_meme() -> void:
	var titre := "Un étage sans aucun matériau se construit avec des aplats de repli"
	_debut(titre)
	var etage := DonjonEtage.new()
	etage.id_etage = "essai_sans_materiau"
	var grille: Array[String] = []
	grille.append("# # #")
	grille.append("# . #")
	grille.append("# # #")
	etage.carte_grille = grille
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 0)
	_egal(_compter_les_faces(vue), 4, "⭐⭐ Sans matériau, la géométrie naît quand même de la grille")
	_verifier(_meshes(vue.geometrie()).size() > 0, "…avec des surfaces (aplats de couleur)")
	_verifier(vue.camera() != null and vue.camera().current, "…et une caméra active")
	_liberer_la_vue(vue)
	_fin(titre)


func test_rien_de_la_case_du_joueur_ne_se_montre_devant_la_camera() -> void:
	var titre := "Les objets de la case où se tient l'équipe restent cachés, même caméra reculée au combat"
	_debut(titre)
	# Une SORTIE dans la case (1,1) et une autre case ouverte à l'Est : la caméra du combat, reculée au bord
	# arrière de la case du joueur, se retrouverait juste devant l'arche si elle restait montrée.
	var etage := _etage_en_pierre(["# # # #", "# E . #", "# # # #"])
	etage.id_etage = "essai_case_joueur"
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	var arche := _dynamique_de_genre(vue, "decor", Vector2i(1, 1))
	_verifier(arche != null, "⭐⭐ Un code SORTIE pose une arche de sortie")
	if arche != null:
		_verifier(not arche.visible,
			"⭐⭐⭐ La sortie de la case où se tient l'équipe ne se montre pas (elle serait sous la caméra)")
		# La sortie a son ARCHE de pierre bâtie par la vue — et rien ne dépasse le plafond.
		var modele_arche := arche.get_node_or_null("Arche") as Node3D
		var sprite_ancien := arche.get_node_or_null("Arche") as Sprite3D
		_verifier(modele_arche != null and sprite_ancien == null and _meshes(modele_arche).size() > 0,
			"…elle a bien son arche de pierre (des blocs, plus le sprite d'autrefois)")
		_verifier(_hauteur_reelle(arche) <= VueCouloir3D.HAUTEUR_MUR + 0.05,
			"…et l'arche de la sortie tient sous le plafond")
	vue.actualiser_vue(etage, Vector2i(2, 1), 3)
	if arche != null:
		_verifier(arche.visible, "⭐⭐ Vue depuis une AUTRE case, la sortie se montre de nouveau")
	# Le cas du combat : la caméra recule d'une demi-case dans la case d'entrée — rien de cette case devant elle.
	vue.recul_camera = VueCouloir3D.RECUL_COMBAT
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	if arche != null:
		_verifier(not arche.visible, "⭐⭐⭐ Caméra reculée au combat : la sortie de MA case reste cachée")
	vue.recul_camera = 0.0
	# Un coffre dans la case du joueur se cache aussi, et reparaît quand on le regarde d'ailleurs.
	var avec_coffre := _etage_en_pierre(["# # # #", "# C . #", "# # # #"])
	avec_coffre.id_etage = "essai_coffre_case"
	vue.actualiser_vue(avec_coffre, Vector2i(1, 1), 1)
	var coffre := _dynamique_de_genre(vue, "coffre", Vector2i(1, 1))
	_verifier(coffre != null and not coffre.visible, "⭐ Le coffre de la case du joueur reste caché")
	vue.actualiser_vue(avec_coffre, Vector2i(2, 1), 3)
	_verifier(coffre != null and coffre.visible, "…et se montre vu d'une autre case")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LA CAMÉRA DU COMBAT — recul derrière la case, et distance au premier mur
## ==============================================================================

func test_la_camera_recule_et_la_distance_au_premier_mur() -> void:
	var titre := "Le recul de la caméra du combat et la distance au premier mur se lisent sur la grille"
	_debut(titre)
	# Une case ouverte, avec UNE case ouverte devant elle au Nord puis un mur.
	var etage := _etage_en_pierre(["# . #", "# . #", "# # #"])
	etage.id_etage = "essai_recul"
	var depart := Vector2i(1, 1)
	var recul := VueCouloir3D.RECUL_COMBAT

	# 1. Sans recul, la caméra est au centre de la case ; avec recul, elle recule le long de l'axe du regard.
	var centre := VueCouloir3D.centre_de_case(depart)
	var sans := VueCouloir3D.pose_de_la_camera(depart, 0)
	var avec := VueCouloir3D.pose_de_la_camera(depart, 0, recul)
	_egal(sans["position"], Vector3(centre.x, VueCouloir3D.HAUTEUR_OEUIL, centre.z),
		"⭐ Sans recul, la caméra est au centre de la case, à hauteur d'œil")
	_verifier(
		avec["position"].z > sans["position"].z,
		"⭐⭐ Vers le Nord (-Z), reculer ÉLOIGNE la caméra (z augmente)"
	)
	_verifier(
		absf((avec["position"].z - sans["position"].z) - recul) < 0.001,
		"⭐ Le recul vaut exactement recul_camera"
	)
	_egal(avec["yaw"], sans["yaw"], "…et la caméra regarde toujours dans la même direction")

	# 2. La DISTANCE AU PREMIER MUR : une case ouverte devant (1,0) puis le bord de la grille (« # »).
	_verifier(
		absf(VueCouloir3D.distance_du_mur(etage, depart, 0, recul) - (recul + 1.5 * VueCouloir3D.CASE)) < 0.001,
		"⭐⭐ Une case ouverte devant : le mur est à recul + 1,5 × CASE"
	)
	_verifier(
		absf(VueCouloir3D.distance_du_mur(etage, depart, 2, recul) - (recul + 0.5 * VueCouloir3D.CASE)) < 0.001,
		"⭐⭐ Un mur juste devant (le Sud) : le mur est à recul + 0,5 × CASE"
	)
	_egal(VueCouloir3D.distance_du_mur(null, depart, 0, recul), 999.0, "Sans étage, aucune limite")

	# 3. Le RECUL sur la vraie vue : la caméra du contrôle se pose à la position reculée.
	var vue := _monter_la_vue()
	if vue != null:
		vue.recul_camera = recul
		vue.actualiser_vue(etage, depart, 0)
		_egal(vue.camera().position, VueCouloir3D.pose_de_la_camera(depart, 0, recul)["position"],
			"⭐⭐ La vue règle sa caméra avec son recul_camera")
		vue.recul_camera = 0.0
		vue.actualiser_vue(etage, depart, 0)
		_egal(vue.camera().position, VueCouloir3D.pose_de_la_camera(depart, 0)["position"],
			"…et revient au centre quand le recul est nul (donjon)")
		_liberer_la_vue(vue)
	_fin(titre)


## LA MARCHE : à chaque pas, la caméra GLISSE de la case quittée jusqu'à la case d'arrivée (au lieu de sauter
## d'un coup), en poussant dans le sens du pas et en plongeant légèrement au milieu. Un rafraîchissement de la
## vue coupe le mouvement.
## ⚠️ L'animation est avancée à la main (`pause` + `custom_step`) : un essai ne dépend pas du temps réel
## de la machine (en headless, la première image peut avaler toute la durée d'un tween).
func test_un_pas_fait_glisser_la_camera_entre_les_cases() -> void:
	var titre := "Un pas fait GLISSER la caméra de la case quittée à la case d'arrivée, avec la plongée du pas"
	_debut(titre)
	var etage := _etage_en_pierre(["# # # #", "# . . #", "# # # #"])
	etage.id_etage = "essai_pas"
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var depart := Vector2i(1, 1)
	var arrivee := Vector2i(2, 1)
	var direction := 1
	var pos_depart: Vector3 = VueCouloir3D.pose_de_la_camera(depart, direction)["position"]
	var pos_arrivee: Vector3 = VueCouloir3D.pose_de_la_camera(arrivee, direction)["position"]
	var avant := Vector3(
		float(VueCouloir3D.VECTEURS_AVANT[direction].x), 0.0, float(VueCouloir3D.VECTEURS_AVANT[direction].y)
	)
	_egal(
		VueCouloir3D.position_du_pas(pos_depart, pos_arrivee, avant, 1, 0.0), pos_depart,
		"Au départ du pas, la caméra est à la case quittée"
	)
	_egal(
		VueCouloir3D.position_du_pas(pos_depart, pos_arrivee, avant, 1, 1.0), pos_arrivee,
		"À la fin du pas, la caméra est à la case d'arrivée"
	)
	# La vue est déjà sur la case d'arrivée (l'état du jeu est instantané) ; le pas la ramène d'abord à la case
	# quittée pour glisser ensuite jusqu'à sa pose de repos.
	vue.actualiser_vue(etage, arrivee, direction)
	_egal(vue.camera().position, pos_arrivee, "Au repos, la caméra est posée sur la case d'arrivée")
	vue.animer_le_deplacement(depart, direction, 1)
	_egal(vue.camera().position, pos_depart, "⭐⭐ Le pas démarre visuellement à la case quittée")
	var pas := vue.get("_tween_pas") as Tween
	_verifier(pas != null, "⭐⭐ Un pas démarre bien une animation de caméra")
	if pas != null:
		pas.pause()
		pas.custom_step(VueCouloir3D.DUREE_PAS * 0.5)
	var milieu := vue.camera().position
	_verifier(
		milieu.x > pos_depart.x and milieu.x < pos_arrivee.x,
		"⭐⭐ Pendant le pas, la caméra est ENTRE les deux cases (plus de saut instantané)"
	)
	_verifier((milieu - pos_depart).dot(avant) > 0.001, "⭐⭐ Vers l'avant, elle progresse dans le sens du regard")
	_verifier(
		absf(milieu.y - pos_arrivee.y) > 0.001 \
			and signf(milieu.y - pos_arrivee.y) == -signf(VueCouloir3D.AMPLITUDE_HAUT_PAS),
		"⭐ …et le pas fait varier la hauteur de l'œil (bond ou plongée selon AMPLITUDE_HAUT_PAS)"
	)
	if pas != null:
		pas.custom_step(VueCouloir3D.DUREE_PAS * 0.5)
	_egal(vue.camera().position, pos_arrivee, "⭐⭐ Après le pas, la caméra arrive exactement à la case suivante")
	# Vers l'arrière : la vue est sur la nouvelle case (depart), le pas repart de l'ancienne (arrivee).
	vue.actualiser_vue(etage, depart, direction)
	vue.animer_le_deplacement(arrivee, direction, -1)
	_egal(vue.camera().position, pos_arrivee, "⭐⭐ En reculant, le pas repart de la case quittée")
	var recul := vue.get("_tween_pas") as Tween
	if recul != null:
		recul.pause()
		recul.custom_step(VueCouloir3D.DUREE_PAS * 0.5)
	var arriere := vue.camera().position
	_verifier(
		arriere.x < pos_arrivee.x and arriere.x > pos_depart.x,
		"⭐⭐ Vers l'arrière, elle revient vers la case précédente, entre les deux"
	)
	_verifier(
		absf(arriere.y - pos_depart.y) > 0.001 \
			and signf(arriere.y - pos_depart.y) == -signf(VueCouloir3D.AMPLITUDE_HAUT_PAS),
		"…et la hauteur varie aussi, dans le même sens"
	)
	# Un rafraîchissement de la vue (demi-tour, chargement d'étage) coupe le pas et repose la pose exacte.
	vue.actualiser_vue(etage, arrivee, direction)
	_egal(vue.camera().position, pos_arrivee, "⭐ actualiser_vue coupe le glissement et pose la caméra sur sa case")
	_verifier(vue.get("_tween_pas") == null, "…l'animation de pas est bien arrêtée, plus rien ne bouge ensuite")
	_liberer_la_vue(vue)
	_fin(titre)


## LA ROTATION : fluide, SANS bond ni plongée — la caméra tourne sur place, sa position ne change pas.
func test_une_rotation_tourne_fluidement_sans_bond() -> void:
	var titre := "Une rotation fait tourner la caméra sur place, fluidement et sans bond"
	_debut(titre)
	var etage := _etage_en_pierre(["# # # #", "# . . #", "# # # #"])
	etage.id_etage = "essai_rotation"
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var depart := Vector2i(1, 1)
	var direction_depart := 1 # Est (lacet -PI/2)
	var direction_arrivee := 0 # Nord (lacet 0)
	vue.actualiser_vue(etage, depart, direction_arrivee)
	var pose: Vector3 = VueCouloir3D.pose_de_la_camera(depart, direction_arrivee)["position"]
	var lacet_depart: float = VueCouloir3D.pose_de_la_camera(depart, direction_depart)["yaw"]
	_egal(vue.camera().position, pose, "Au repos, la caméra est posée sur la case")
	_verifier(absf(vue.camera().rotation.y) < 0.001, "…et regarde déjà vers la nouvelle direction")
	vue.animer_la_rotation(direction_depart)
	_verifier(
		absf(vue.camera().rotation.y - lacet_depart) < 0.001,
		"⭐⭐ La rotation démarre visuellement sur l'ancien regard"
	)
	_egal(vue.camera().position, pose, "⭐⭐ Pas de bond : la position ne bouge pas d'un poil")
	var rotation := vue.get("_tween_pas") as Tween
	_verifier(rotation != null, "⭐⭐ Une rotation démarre bien une animation de caméra")
	if rotation != null:
		rotation.pause()
		rotation.custom_step(VueCouloir3D.DUREE_ROTATION * 0.5)
	_verifier(
		vue.camera().rotation.y > lacet_depart and vue.camera().rotation.y < 0.0,
		"⭐⭐ À mi-chemin, le lacet est entre l'ancien et le nouveau regard"
	)
	_egal(vue.camera().position, pose, "⭐ …et la caméra n'a toujours ni bondi ni plongé")
	if rotation != null:
		rotation.custom_step(VueCouloir3D.DUREE_ROTATION * 0.5)
	_egal(vue.camera().position, pose, "⭐ À la fin, la caméra est toujours exactement sur sa case")
	_verifier(absf(vue.camera().rotation.y) < 0.001, "⭐⭐ …et regarde exactement vers la nouvelle direction")
	# Une rotation en cours est coupée nette par un rafraîchissement de la vue (chargement, changement de case).
	vue.animer_la_rotation(direction_arrivee) # revenue vers l'Est (lacet -PI/2)
	vue.actualiser_vue(etage, depart, direction_depart)
	_verifier(vue.get("_tween_pas") == null, "⭐ actualiser_vue coupe la rotation en cours")
	_verifier(
		absf(vue.camera().rotation.y - (-PI / 2.0)) < 0.001,
		"…et repose la caméra sur la direction demandée"
	)
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LES MODÈLES DU PACK — chaque objet du code pose son modèle (ou son repli dessiné sans modèle)
## ==============================================================================

func test_les_modeles_du_pack_remplacent_les_formes_dessinees() -> void:
	var titre := "Coffre, portes, escalier, torche, téléporteur et sortie prennent les modèles du pack"
	_debut(titre)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var dossier := VueCouloir3D.DOSSIER_MODELES

	# 1. Une PORTE « P » sans matériau : le battant du pack, sans lumière rapportée, en filtre NEAREST.
	var avec_porte := _etage_en_pierre(["# # # # #", "# . P # #", "# # # # #"])
	for materiau in avec_porte.materiaux:
		if materiau.code == CodesDonjon.PORTE:
			avec_porte.materiaux.erase(materiau)
			break
	vue.actualiser_vue(avec_porte, Vector2i(1, 1), 1)
	var face_porte := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face_porte != null, "Une porte ferme bien la vue")
	if face_porte != null:
		if ResourceLoader.exists("%s/door/door_studded.gltf" % dossier):
			_verifier(face_porte.get_node_or_null("Porte") != null,
				"⭐ Une porte « P » pose le battant du pack")
			_verifier(_lumiere_dans(face_porte) == null,
				"⭐ Les lumières du modèle (KHR_lights_punctual) sont retirées : la vue a les siennes")
			_verifier(_materiaux_au_plus_pres(face_porte),
				"⭐ Les matériaux du modèle sont forcés en filtre NEAREST (pixel art)")
		else:
			_verifier(_meshes(face_porte).size() > 0, "Sans modèle, la porte garde son battant dessiné")

	# 2. Un COFFRE : deux modèles (fermé, ouvert) dont un seul se montre à la fois.
	var avec_coffre := _etage_en_pierre(["# # # # #", "# . C . #", "# # # # #"])
	vue.actualiser_vue(avec_coffre, Vector2i(1, 1), 1)
	var coffre := _dynamique_de_genre(vue, "coffre", Vector2i(2, 1))
	_verifier(coffre != null, "Un code COFFRE pose son objet")
	if coffre != null and ResourceLoader.exists("%s/object/chest_closed.gltf" % dossier) \
			and ResourceLoader.exists("%s/object/chest_open_empty.gltf" % dossier):
		_verifier(coffre.get_node_or_null("Ferme") != null and coffre.get_node_or_null("Ouvert") != null,
			"⭐ Le coffre du pack a ses deux modèles, fermé et ouvert")
		_verifier(_materiaux_au_plus_pres(coffre), "…et ses matériaux sont en NEAREST")

	# 3. Les ESCALIERS : « S » (descente) perce le mur et y empile ses marches ; « M » (montée) pose le modèle
	#    du pack dans l'ouverture pratiquée au-dessus de son plateau.
	var avec_descente := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_BAS, "# # # # #"])
	vue.actualiser_vue(avec_descente, Vector2i(1, 1), 1)
	var face_descente := _face_de(vue, Vector2i(2, 1), 1)
	if face_descente != null:
		# Au moins les panneaux du mur percé et les cinq blocs de la volée (palier + quatre marches).
		_verifier(_meshes(face_descente).size() >= 5,
			"⭐ Un escalier « S » perce le mur et y empile ses marches descendantes")
	var avec_montee := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_HAUT, "# # # # #"])
	vue.actualiser_vue(avec_montee, Vector2i(1, 1), 1)
	var face_montee := _face_de(vue, Vector2i(2, 1), 1)
	if face_montee != null and ResourceLoader.exists("%s/transition/stairs_crypt_1m.gltf" % dossier):
		_verifier(face_montee.get_node_or_null("Escalier") != null,
			"⭐ Un escalier « M » pose le modèle du pack dans son ouverture")
	elif face_montee != null:
		_verifier(_meshes(face_montee).size() > 0, "Sans modèle, l'escalier garde ses blocs dessinés")

	# 4. Une TORCHE « #T » sans matériau : le modèle mural + UNE lumière chaude (celle de la vue).
	var avec_torche := _etage_en_pierre(["# # # # #", "# . #T # #", "# # # # #"])
	vue.actualiser_vue(avec_torche, Vector2i(1, 1), 1)
	var face_torche := _face_de(vue, Vector2i(2, 1), 1)
	if face_torche != null and ResourceLoader.exists("%s/object/torch_wall.gltf" % dossier):
		_verifier(face_torche.get_node_or_null("Torche") != null, "⭐ Un mur « #T » pose la torche murale du pack")
		var lumiere := _lumiere_de_torche(vue)
		_verifier(lumiere != null and _lumiere_dans(face_torche) == lumiere,
			"…et il n'y a qu'UNE lumière chaude sur la face, celle de la vue")

	# 5. Un TÉLÉPORTEUR « T » : le cercle gravé du pack, posé au sol ; la SORTIE « E » : une ARCHE de pierre
	#    intérieure (le modèle d'entrée extérieure du pack ne convenait pas dans un couloir).
	var avec_teleporteur := _etage_en_pierre(["# # # # #", "# . T . #", "# # # # #"])
	vue.actualiser_vue(avec_teleporteur, Vector2i(1, 1), 1)
	var teleporteur := _dynamique_de_genre(vue, "decor", Vector2i(2, 1))
	if teleporteur != null and ResourceLoader.exists("%s/ground/rune_circle_teal.gltf" % dossier):
		_verifier(_meshes(teleporteur).size() > 0, "⭐ Un téléporteur pose le cercle de runes du pack au sol")
	var avec_sortie := _etage_en_pierre(["# # # # #", "# . E . #", "# # # # #"])
	vue.actualiser_vue(avec_sortie, Vector2i(1, 1), 1)
	var sortie := _dynamique_de_genre(vue, "decor", Vector2i(2, 1))
	_verifier(sortie != null, "Une sortie pose son objet")
	if sortie != null:
		var arche := sortie.get_node_or_null("Arche") as Node3D
		_verifier(arche != null, "⭐⭐ Une sortie dresse une ARCHE de pierre intérieure dans sa case")
		_verifier(sortie.get_node_or_null("Porte") == null,
			"⭐ …et non le modèle d'entrée extérieure du donjon")
		_verifier(_hauteur_reelle(sortie) <= VueCouloir3D.HAUTEUR_MUR + 0.05,
			"…l'arche tient sous le plafond de nos couloirs")
		_verifier(_lumiere_dans(sortie) != null, "…et garde sa lueur de sortie")
		if arche != null:
			var mur := _materiau_de_code(avec_sortie, CodesDonjon.MUR).texture
			var en_pierre := false
			for maille in _meshes(arche):
				if _texture_du_noeud(maille) == mur:
					en_pierre = true
			_verifier(en_pierre, "⭐ L'arche est bâtie dans la matière du MUR de l'étage")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LES PORTES ET ESCALIERS — le joueur peut s'y tenir : sol, plafond et murs latéraux
## ==============================================================================

func test_les_portes_et_escaliers_ont_les_murs_lateraux_de_leur_section() -> void:
	var titre := "Une porte ou un escalier où le joueur se tient a son sol, son plafond et ses côtés texturés"
	_debut(titre)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	# 1. UNE PORTE « P » : la case se traverse. Le joueur qui s'y tient voit ses côtés (murs voisins) et
	#    son sol/plafond, comme dans une case ouverte.
	var etage_p := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.PORTE, "# # # # #"])
	etage_p.id_etage = "essai_porte_section"
	vue.actualiser_vue(etage_p, Vector2i(2, 1), 0)
	var face_nord_porte := _face_de(vue, Vector2i(2, 0), 0)
	_verifier(face_nord_porte != null, "⭐ La case d'une porte a des faces vers les cases qui la bordent")
	if face_nord_porte != null:
		var mur := _materiau_de_code(etage_p, CodesDonjon.MUR).texture
		var texturee := false
		for maille in _meshes(face_nord_porte):
			if _texture_du_noeud(maille) == mur:
				texturee = true
		_verifier(texturee, "⭐ Un côté de la porte porte la texture du MUR")
	var centre_p := VueCouloir3D.centre_de_case(Vector2i(2, 1))
	_verifier(_a_un_plan_a(vue, centre_p), "⭐ La case d'une porte a sa dalle de sol")
	_verifier(_a_un_plan_a(vue, centre_p + Vector3(0.0, VueCouloir3D.HAUTEUR_MUR, 0.0)),
		"⭐ …et son plafond")
	_egal(vue.camera().position, VueCouloir3D.pose_de_la_camera(Vector2i(2, 1), 0)["position"],
		"…la caméra peut s'y tenir")

	# 2. UN ESCALIER « S » (descente) : ses côtés et son plafond sont là, mais PAS de dalle au sol —
	#    elle cacherait la volée qui s'enfonce sous le sol derrière l'ouverture.
	var etage_s := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_BAS, "# # # # #"])
	etage_s.id_etage = "essai_escalier_section"
	vue.actualiser_vue(etage_s, Vector2i(2, 1), 0)
	var face_nord_s := _face_de(vue, Vector2i(2, 0), 0)
	_verifier(face_nord_s != null and _meshes(face_nord_s).size() > 0,
		"⭐ La case d'un escalier S a des côtés (faces vers les murs voisins)")
	var centre_s := VueCouloir3D.centre_de_case(Vector2i(2, 1))
	_verifier(not _a_un_plan_a(vue, centre_s),
		"⚠️ Une descente S n'a pas de dalle au sol : elle masquerait les marches")
	_verifier(_a_un_plan_a(vue, centre_s + Vector3(0.0, VueCouloir3D.HAUTEUR_MUR, 0.0)),
		"⭐ …mais elle a son plafond")

	# 3. UN ESCALIER « M » (montée) : sol, plafond et côtés, comme une porte.
	var etage_m := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_HAUT, "# # # # #"])
	etage_m.id_etage = "essai_escalier_m_section"
	vue.actualiser_vue(etage_m, Vector2i(2, 1), 0)
	var centre_m := VueCouloir3D.centre_de_case(Vector2i(2, 1))
	_verifier(_a_un_plan_a(vue, centre_m) and _a_un_plan_a(vue, centre_m + Vector3(0.0, VueCouloir3D.HAUTEUR_MUR, 0.0)),
		"⭐ Une montée M a son sol et son plafond")
	_verifier(_face_de(vue, Vector2i(2, 0), 0) != null,
		"⭐ …et ses côtés vers les murs voisins")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LES MODÈLES FOURNIS PAR LES FICHES — un matériau choisit le sien, un placeable le sien
## ==============================================================================

func test_un_materiau_peut_fournir_son_propre_modele_3d() -> void:
	var titre := "Le modèle d'un matériau remplace celui du pack pour escalier S/M, porte P et torche #T"
	_debut(titre)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var couleur := Color(1.0, 0.2, 0.9, 1.0)
	var modele_marque := _scene_d_essai(couleur, Vector3(1.0, 1.0, 1.0), true)

	# 1. ESCALIER « S » : le modèle du matériau est posé (retourné et enfoncé), pas la volée dessinée.
	var etage_s := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_BAS, "# # # # #"])
	var mat_s := Materiau.new()
	mat_s.code = CodesDonjon.ESCALIER_BAS
	mat_s.modele = modele_marque
	etage_s.materiaux.append(mat_s)
	vue.actualiser_vue(etage_s, Vector2i(1, 1), 1)
	var face_s := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face_s != null, "La face d'escalier S existe")
	if face_s != null:
		var escalier := face_s.get_node_or_null("Escalier") as Node3D
		_verifier(escalier != null, "⭐ Un escalier S prend le modèle fourni par son matériau")
		_verifier(_a_la_couleur(face_s, couleur), "…le modèle affiché est bien celui du matériau")
		_verifier(_lumiere_dans(face_s) == null or _lumiere_dans(face_s) == _lumiere_de_torche(vue),
			"⭐ Les lumières du modèle fourni sont retirées (la vue garde les siennes)")
		_verifier(_materiaux_au_plus_pres(face_s), "…et ses matériaux sont forcés en filtre NEAREST")

	# 2. ESCALIER « M » : même chose, pose montante.
	var etage_m := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.ESCALIER_HAUT, "# # # # #"])
	var mat_m := Materiau.new()
	mat_m.code = CodesDonjon.ESCALIER_HAUT
	mat_m.modele = modele_marque
	etage_m.materiaux.append(mat_m)
	vue.actualiser_vue(etage_m, Vector2i(1, 1), 1)
	var face_m := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face_m != null and face_m.get_node_or_null("Escalier") != null,
		"⭐ Un escalier M prend le modèle fourni par son matériau")
	_verifier(face_m != null and _a_la_couleur(face_m, couleur),
		"…le modèle affiché est bien celui du matériau")

	# 3. PORTE « P » : sans image, le matériau fournit le battant lui-même.
	var etage_p := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.PORTE, "# # # # #"])
	var mat_p := etage_p.materiau_de_case(CodesDonjon.PORTE)
	if mat_p != null:
		mat_p.texture = null
		mat_p.modele = modele_marque
	vue.actualiser_vue(etage_p, Vector2i(1, 1), 1)
	var face_p := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face_p != null and face_p.get_node_or_null("Porte") != null,
		"⭐ Une porte P dont le matériau porte un modèle pose ce modèle")
	_verifier(face_p != null and _a_la_couleur(face_p, couleur),
		"…le modèle affiché est bien celui du matériau")

	# 4. TORCHE « #T » : le modèle du matériau remplace la torche murale du pack, la vue garde SA lumière.
	var etage_t := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.MUR_TORCHE, "# # # # #"])
	var mat_t := Materiau.new()
	mat_t.code = CodesDonjon.MUR_TORCHE
	mat_t.modele = modele_marque
	etage_t.materiaux.append(mat_t)
	vue.actualiser_vue(etage_t, Vector2i(1, 1), 1)
	var face_t := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face_t != null and face_t.get_node_or_null("Torche") != null,
		"⭐ Un mur #T prend le modèle fourni par son matériau")
	_verifier(face_t != null and _a_la_couleur(face_t, couleur),
		"…le modèle affiché est bien celui du matériau")
	_verifier(face_t != null and _lumiere_dans(face_t) == _lumiere_de_torche(vue),
		"…et seule la lumière de la vue éclaire la face")

	# 5. SORTIE « E » : le modèle du matériau remplace l'arche de pierre par défaut.
	var etage_e := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.SORTIE, "# # # # #"])
	var mat_e := Materiau.new()
	mat_e.code = CodesDonjon.SORTIE
	mat_e.modele = modele_marque
	etage_e.materiaux.append(mat_e)
	vue.actualiser_vue(etage_e, Vector2i(1, 1), 1)
	var sortie_e := _dynamique_de_genre(vue, "decor", Vector2i(2, 1))
	_verifier(
		sortie_e != null and sortie_e.get_node_or_null("Modele") != null and sortie_e.get_node_or_null("Arche") == null,
		"⭐ Une case E dont le matériau porte un modèle affiche ce modèle à la place de l'arche"
	)
	_verifier(sortie_e != null and _a_la_couleur(sortie_e, couleur),
		"…et c'est bien le modèle fourni par le matériau")

	# 6. TÉLÉPORTEUR « T » : le modèle du matériau a la même priorité que pour E.
	var etage_tp := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.TELEPORTEUR, "# # # # #"])
	var mat_tp := Materiau.new()
	mat_tp.code = CodesDonjon.TELEPORTEUR
	mat_tp.modele = modele_marque
	etage_tp.materiaux.append(mat_tp)
	vue.actualiser_vue(etage_tp, Vector2i(1, 1), 1)
	var tp := _dynamique_de_genre(vue, "decor", Vector2i(2, 1))
	_verifier(tp != null and tp.name == "Teleporteur",
		"⭐ Un T dont le matériau porte un modèle pose ce modèle")
	_verifier(tp != null and _a_la_couleur(tp, couleur),
		"…et c'est bien le modèle fourni par le matériau")
	_liberer_la_vue(vue)
	_fin(titre)


func test_un_placeable_peut_porter_un_modele_3d_et_son_etat_ouvert() -> void:
	var titre := "Un placeable à modèle s'affiche par son modèle, bascule son état ouvert et suit le joueur"
	_debut(titre)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var couleur_ferme := Color(0.1, 0.6, 1.0, 1.0)
	var couleur_ouvert := Color(1.0, 0.9, 0.1, 1.0)
	var fiche := FichePlaceable.new()
	fiche.id = "essai_placeable_modele"
	fiche.code = CodesDonjon.COFFRE
	fiche.modele = _scene_d_essai(couleur_ferme, Vector3(0.6, 0.6, 0.6), true)
	fiche.modele_ouvert = _scene_d_essai(couleur_ouvert, Vector3(0.6, 0.6, 0.6), false)
	var etage := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.COFFRE, "# # # # #"])
	etage.id_etage = "essai_modele"
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": fiche }
	var cle := "%s:%d,%d" % [etage.id_etage, 2, 1]

	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	var noeud := _dynamique_de_genre(vue, "placeable_modele", Vector2i(2, 1))
	_verifier(noeud != null, "⭐⭐ Un placeable au sol qui porte un modèle est enregistré comme placeable à modèle")
	_verifier(_dynamique_de_genre(vue, "coffre", Vector2i(2, 1)) == null,
		"…et le dessin du code qui gardait son propre coffre est remplacé")
	if noeud != null:
		var ferme := noeud.get_node_or_null("Modele") as Node3D
		var ouvert := noeud.get_node_or_null("ModeleOuvert") as Node3D
		_verifier(ferme != null and ouvert != null, "⭐ Le placeable a ses deux modèles, fermé et ouvert")
		_verifier(ferme != null and ferme.visible and ouvert != null and not ouvert.visible,
			"⭐ Fermé : le modèle fermé se montre et le modèle ouvert reste caché")
		_verifier(absf(noeud.rotation.y - wrapf(-float(1) * PI / 2.0, -PI, PI)) < 0.001,
			"⭐ Le modèle fait face au joueur qui le regarde")
		_verifier(noeud.position.is_equal_approx(VueCouloir3D.centre_de_case(Vector2i(2, 1))),
			"…et il est posé au centre de sa case")
		_verifier(_lumiere_dans(noeud) == null, "⭐ La lumière apportée par le modèle est retirée")
		_verifier(_materiaux_au_plus_pres(noeud), "…et ses matériaux sont en NEAREST")

		var nombre := vue.geometrie().get_child_count()
		vue.actualiser_vue(etage, Vector2i(1, 1), 1, [cle])
		_verifier(vue.geometrie().get_child_count() == nombre, "⭐⭐ Ouvrir le placeable ne reconstruit pas la géométrie")
		if ferme != null and ouvert != null:
			_verifier(not ferme.visible and ouvert.visible,
				"⭐⭐ Ouvert : le modèle fermé s'efface et le modèle ouvert se montre")
		vue.actualiser_vue(etage, Vector2i(1, 1), 3, [cle])
		_verifier(absf(noeud.rotation.y - wrapf(-float(3) * PI / 2.0, -PI, PI)) < 0.001,
			"⭐ Vu d'un autre côté, le placeable se retourne pour rester de face")

		# Un placeable caché n'apparaît qu'une fois sa case révélée.
		fiche.is_hidden = true
		vue.actualiser_vue(etage, Vector2i(1, 1), 1)
		_verifier(not noeud.visible, "⭐⭐ Un placeable à modèle CACHÉ n'est pas montré avant d'être révélé")
		vue.actualiser_vue(etage, Vector2i(1, 1), 1, [], [], [cle])
		_verifier(noeud.visible, "⭐⭐ Une case révélée montre son placeable à modèle")

	# Un placeable de FACE à modèle : posé contre la face, à taille réelle, jamais plus haut que le mur.
	var sur_le_mur := FichePlaceable.new()
	sur_le_mur.id = "essai_face_modele"
	sur_le_mur.code = CodesDonjon.MUR
	sur_le_mur.est_face = true
	sur_le_mur.modele = _scene_d_essai(couleur_ferme, Vector3(1.0, VueCouloir3D.HAUTEUR_MUR * 2.0, 1.0), false)
	var etage_face := _etage_en_pierre(["# # # # #", "# . . # #", "# # # # #"])
	etage_face.id_etage = "essai_face_modele"
	etage_face.evenements_cases[Vector2i(1, 0)] = { "type": "PLACEABLE", "placeable": sur_le_mur }
	vue.actualiser_vue(etage_face, Vector2i(1, 1), 0)
	var sur_la_face := _face_de(vue, Vector2i(1, 0), 0)
	_verifier(sur_la_face != null and _a_la_couleur(sur_la_face, couleur_ferme),
		"⭐ Un placeable de face portant un modèle l'affiche contre la face")
	if sur_la_face != null:
		var pose := _face_placeable(vue)
		_verifier(pose != null, "…et il est enregistré comme placeable de face")
		if pose != null:
			_verifier(pose.scale.x < 1.0 and _hauteur_reelle(pose) <= VueCouloir3D.HAUTEUR_MUR + 0.05,
				"⭐ Un modèle de face plus haut que le mur est rapetissé pour tenir sous le plafond")
	_liberer_la_vue(vue)
	_fin(titre)


## ⭐⭐ UN PLACEABLE DE FACE À MODÈLE : `est_face` a bien un effet sur un modèle 3D (posé contre la face,
## la case bouche la vue, son code ne pose pas en plus son objet au centre) ; et son `modele_ouvert` suit
## l'état ouvert de la partie, sans reconstruire la géométrie.
func test_un_placeable_de_face_a_modele_bloque_la_vue_et_bascule_son_etat_ouvert() -> void:
	var titre := "Un placeable de face à modèle : posé contre la face, bouche la vue, et bascule fermé/ouvert"
	_debut(titre)
	var vue := _monter_la_vue()
	if vue == null:
		_fin(titre)
		return
	var couleur_ferme := Color(0.3, 0.5, 0.9, 1.0)
	var couleur_ouvert := Color(0.9, 0.7, 0.2, 1.0)
	var coffre := FichePlaceable.new()
	coffre.id = "essai_face_coffre"
	coffre.code = CodesDonjon.COFFRE
	coffre.est_face = true
	coffre.modele = _scene_d_essai(couleur_ferme, Vector3(0.6, 0.6, 0.6), false)
	coffre.modele_ouvert = _scene_d_essai(couleur_ouvert, Vector3(0.6, 0.6, 0.6), false)
	var etage := _etage_en_pierre(["# # # # #", "# . %s # #" % CodesDonjon.COFFRE, "# # # # #"])
	etage.id_etage = "essai_face_coffre"
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": coffre }
	var cle := "%s:%d,%d" % [etage.id_etage, 2, 1]

	_verifier(etage.bouche_la_vue(Vector2i(2, 1)),
		"⭐⭐ Un placeable `est_face` bouche la vue, même s'il porte un modèle 3D")
	vue.actualiser_vue(etage, Vector2i(1, 1), 1)
	var face := _face_de(vue, Vector2i(2, 1), 1)
	_verifier(face != null, "⭐⭐ Un placeable de face à modèle fait naître la face que voit le voisin")
	var pose := _dynamique_de_genre(vue, "face_placeable", Vector2i(2, 1))
	_verifier(pose != null and _a_la_couleur(pose, couleur_ferme),
		"⭐⭐ Le modèle 3D est posé CONTRE LA FACE (et pas oublié)")
	_verifier(_dynamique_de_genre(vue, "placeable_modele", Vector2i(2, 1)) == null,
		"…il n'est pas posé au sol au centre de la case")
	_verifier(_dynamique_de_genre(vue, "coffre", Vector2i(2, 1)) == null,
		"⭐⭐ Le code ne pose pas un second coffre au centre, caché derrière la face")
	if pose != null:
		var face_x: float = VueCouloir3D.centre_de_case(Vector2i(1, 1)).x + VueCouloir3D.CASE * 0.5
		var centre_x: float = VueCouloir3D.centre_de_case(Vector2i(2, 1)).x
		_verifier(absf(pose.position.x - face_x) < VueCouloir3D.CASE * 0.25,
			"⭐⭐ `est_face` place le modèle 3D sur la face (x = %.2f, face à %.2f)" % [pose.position.x, face_x])
		_verifier(absf(pose.position.x - centre_x) > VueCouloir3D.CASE * 0.25,
			"…et pas au centre de sa case (x = %.2f)" % centre_x)
		var ferme := pose.get_node_or_null("Modele") as Node3D
		var ouvert := pose.get_node_or_null("ModeleOuvert") as Node3D
		_verifier(ferme != null and ouvert != null,
			"⭐ Un placeable de face à modèle porte ses deux états (fermé et ouvert)")
		_verifier(ferme != null and ferme.visible and ouvert != null and not ouvert.visible,
			"⭐ Fermé : le modèle fermé se montre, le modèle ouvert reste caché")
		var nombre := vue.geometrie().get_child_count()
		vue.actualiser_vue(etage, Vector2i(1, 1), 1, [cle])
		_verifier(vue.geometrie().get_child_count() == nombre,
			"…et l'ouvrir ne reconstruit pas la géométrie")
		_verifier(ferme != null and not ferme.visible and ouvert != null and ouvert.visible,
			"⭐⭐ Ouvert : le modèle de face bascule sur son état ouvert (`modele_ouvert`)")
	_liberer_la_vue(vue)
	_fin(titre)


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

## Un modèle 3D d'essai : une boîte colorée (sa couleur sert de marqueur), avec ou sans lumière rapportée.
func _scene_d_essai(couleur: Color, taille: Vector3, avec_lumiere: bool) -> PackedScene:
	var racine := Node3D.new()
	var maille := MeshInstance3D.new()
	maille.name = "Maille"
	var boite := BoxMesh.new()
	boite.size = taille
	var mat := StandardMaterial3D.new()
	mat.albedo_color = couleur
	boite.material = mat
	maille.mesh = boite
	maille.material_override = mat
	racine.add_child(maille)
	maille.owner = racine
	if avec_lumiere:
		var lumiere := OmniLight3D.new()
		lumiere.name = "LumiereDuModele"
		lumiere.light_energy = 30.0
		racine.add_child(lumiere)
		lumiere.owner = racine
	var scene := PackedScene.new()
	scene.pack(racine)
	racine.free()
	return scene


func _a_un_plan_a(vue: VueCouloir3D, lieu: Vector3) -> bool:
	for maille in _meshes(vue.geometrie()):
		if maille.mesh is PlaneMesh and maille.position.is_equal_approx(lieu):
			return true
	return false


func _a_la_couleur(racine: Node, couleur: Color) -> bool:
	for maille in _meshes(racine):
		var materiau := maille.material_override as StandardMaterial3D
		if materiau == null and maille.mesh != null and maille.mesh.get_surface_count() > 0:
			materiau = maille.get_active_material(0) as StandardMaterial3D
		if materiau != null and materiau.albedo_color.is_equal_approx(couleur):
			return true
	return false


func _face_placeable(vue: VueCouloir3D) -> Node3D:
	for entree: Dictionary in vue.dynamiques():
		if str(entree.get("genre", "")) == "face_placeable":
			return entree.get("noeud", null) as Node3D
	return null


func _texture_d_essai(largeur: int, hauteur: int, couleur: Color) -> Texture2D:
	var image := Image.create(largeur, hauteur, false, Image.FORMAT_RGBA8)
	image.fill(couleur)
	return ImageTexture.create_from_image(image)


## Un étage de la grille donnée, avec une table de matériaux d'essai : MUR, SOL, PLAFOND (carrés) et PORTE
## (portrait, 3×4 : 3 texels de large sur 4 de haut).
func _etage_en_pierre(grille: Array[String]) -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "essai"
	etage.carte_grille = grille
	for code in [CodesDonjon.MUR, CodesDonjon.SOL, CodesDonjon.PLAFOND]:
		var materiau := Materiau.new()
		materiau.code = code
		materiau.texture = _texture_d_essai(8, 8, Color(0.5, 0.5, 0.5))
		etage.materiaux.append(materiau)
	var porte := Materiau.new()
	porte.code = CodesDonjon.PORTE
	porte.texture = _texture_d_essai(3, 4, Color(0.6, 0.4, 0.2))
	etage.materiaux.append(porte)
	return etage


func _materiau_de_code(etage: DonjonEtage, code: String) -> Materiau:
	return etage.materiau_de_case(code)


func _monter_la_vue() -> VueCouloir3D:
	var support := Control.new()
	support.size = Vector2(640, 360)
	add_child(support)
	var vue := VueCouloir3D.new()
	support.add_child(vue)
	vue.size = Vector2(640, 360)
	return vue


func _liberer_la_vue(vue: VueCouloir3D) -> void:
	var support := vue.get_parent()
	if support != null:
		support.remove_child(vue)
	vue.free()
	if support != null:
		remove_child(support)
		support.free()


## Vérifie qu'un coffre montre bien l'état demandé : avec les modèles du pack, les deux enfants `Ferme` et
## `Ouvert` basculent leur visibilité sans toucher à l'échelle ; sans modèle, une boîte qui s'aplatit.
func _coffre_montre(coffre: Node3D, ouvert: bool) -> bool:
	var ferme := coffre.get_node_or_null("Ferme") as Node3D
	var ouvert_noeud := coffre.get_node_or_null("Ouvert") as Node3D
	if ferme != null and ouvert_noeud != null:
		return ferme.visible != ouvert and ouvert_noeud.visible == ouvert
	return coffre.scale.y < 0.9 if ouvert else coffre.scale.y > 0.9


## La hauteur réelle d'un modèle une fois posé dans la scène (boîte englobante globale de ses mailles).
func _hauteur_reelle(racine: Node3D) -> float:
	var bas := INF
	var haut := -INF
	for maille in _meshes(racine):
		var boite: AABB = maille.global_transform * maille.get_aabb()
		bas = minf(bas, boite.position.y)
		haut = maxf(haut, boite.end.y)
	return 0.0 if bas == INF else haut - bas


func _meshes(racine: Node) -> Array[MeshInstance3D]:
	var liste: Array[MeshInstance3D] = []
	if racine == null:
		return liste
	if racine is MeshInstance3D:
		liste.append(racine as MeshInstance3D)
	for enfant in racine.get_children():
		liste.append_array(_meshes(enfant))
	return liste


func _texture_du_noeud(noeud: MeshInstance3D) -> Texture2D:
	var materiau := noeud.material_override as StandardMaterial3D
	return materiau.albedo_texture if materiau != null else null


func _compter_les_faces(vue: VueCouloir3D) -> int:
	var nombre: int = 0
	if vue.geometrie() == null:
		return 0
	for enfant in vue.geometrie().get_children():
		if str(enfant.name).begins_with("Face_"):
			nombre += 1
	return nombre


## La face que voit une case ouverte vers un voisin (le nœud `Face_x_y_direction`).
func _face_de(vue: VueCouloir3D, voisin: Vector2i, direction: int) -> Node3D:
	if vue.geometrie() == null:
		return null
	var nom := "Face_%d_%d_%d" % [voisin.x, voisin.y, direction]
	return vue.geometrie().get_node_or_null(nom) as Node3D


func _lumiere_dans(racine: Node) -> Light3D:
	for noeud in _tous_les_noeuds(racine):
		if noeud is Light3D:
			return noeud as Light3D
	return null


## Tous les matériaux 3D d'un modèle sont en filtre NEAREST (le pack est du pixel art).
func _materiaux_au_plus_pres(racine: Node) -> bool:
	for maille in _meshes(racine):
		for i in range(maille.mesh.get_surface_count()):
			var materiau := maille.get_active_material(i)
			if materiau is BaseMaterial3D \
					and (materiau as BaseMaterial3D).texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST:
				return false
	return true


func _lumiere_de_torche(vue: VueCouloir3D) -> OmniLight3D:
	for noeud in _tous_les_noeuds(vue.geometrie()):
		if noeud is OmniLight3D and (noeud as OmniLight3D).light_color == VueCouloir3D.COULEUR_TORCHE:
			return noeud as OmniLight3D
	return null


func _tous_les_noeuds(racine: Node) -> Array[Node]:
	var liste: Array[Node] = []
	if racine == null:
		return liste
	liste.append(racine)
	for enfant in racine.get_children():
		liste.append_array(_tous_les_noeuds(enfant))
	return liste


func _dynamique_de_genre(vue: VueCouloir3D, genre: String, coord: Vector2i) -> Node3D:
	for entree: Dictionary in vue.dynamiques():
		if str(entree.get("genre", "")) == genre and entree.get("coord", Vector2i(-1, -1)) == coord:
			return entree.get("noeud", null) as Node3D
	return null


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	for echec in echecs:
		print("    ✗ %s" % echec)
	push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])




