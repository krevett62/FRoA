extends Node
## ⭐⭐⭐⭐⭐ LES MATÉRIAUX DE FACE (Materiau, DonjonEtage.materiaux) — demande de l'auteur : « ça pose juste
## le problème de la variété au niveau des textures que l'on veut appliquer. Difficile d'avoir plusieurs
## styles de murs ou portes, sans parler de détails de décor ».
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE :
##   • la table d'un étage est la SEULE source des images : un matériau habille un CODE (exact, puis sa
##     famille) ; un code sans matériau n'a AUCUNE image (le mur de l'étage, ou la forme dessinée de repli) ;
##   • les SURFACES de l'étage — le mur « # », le sol « . », le plafond « ^ » — sont des matériaux comme les
##     autres, lus par `texture_du_mur`, `texture_du_sol`, `texture_du_plafond` ;
##   • la surcouche, la lueur et les normales suivent le matériau ;
##   • `Lueurs.pret()` transforme une carte émissive (fond noir) en texture à alpha ;
##   • la TAILLE d'un PANNEAU (image portrait) : ses texels à l'échelle du pack (`PIXELS_PAR_METRE`),
##     rapetissée sans déformation si elle dépasse la face (carré = tuilé, pas un panneau) ;
##   • l'éditeur de cartes écrit ses matériaux dans le dossier donné (jamais `res://Resources/`), les
##     ajoute à la table, peint leur code — et ne peint PAS le code de surface du plafond.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les codes se lisent sur `CodesDonjon`, l'image d'essai
## sur `EditeurDeCarte.chemins_de_textures()`. Les seuls mots écrits ici sont ceux que l'essai invente.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/materiaux"

var echecs: Array[String] = []


## ==============================================================================
## LA TABLE DE L'ÉTAGE — code exact, famille, et les surfaces (mur, sol, plafond)
## ==============================================================================

func test_un_materiau_habille_son_code_et_sa_famille() -> void:
	var titre := "Un matériau habille son code exact, puis sa famille (P2 hérite de P)"
	_debut(titre)
	var etage := DonjonEtage.new()
	var porte := Materiau.new()
	porte.code = CodesDonjon.PORTE
	porte.nom = "Porte d'essai"
	porte.texture = _texture_d_essai(4, 4, Color(0.8, 0.2, 0.1))
	etage.materiaux.append(porte)

	_egal(etage.materiau_de_case(CodesDonjon.PORTE), porte, "⭐⭐⭐ Le matériau du code exact habille la case")
	var variante := CodesDonjon.PORTE + "2"
	_egal(
		etage.materiau_de_case(variante), porte,
		"⭐⭐⭐ Un code NUMÉROTÉ hérite du matériau de sa famille (« P2 » → « P »)"
	)
	# ⚠️ VRAIE DE TOUT LE CATALOGUE : une autre famille ne doit PAS hériter (« PV » n'est pas « P »).
	_verifier(
		etage.materiau_de_case(CodesDonjon.PORTE_VERROUILLEE) == null,
		"⚠ Le matériau d'une famille n'habille pas une autre famille"
	)
	# Le code exact l'emporte sur la famille.
	var porte2 := Materiau.new()
	porte2.code = variante
	porte2.nom = "Porte variante"
	porte2.texture = _texture_d_essai(4, 4, Color(0.2, 0.8, 0.1))
	etage.materiaux.append(porte2)
	_egal(etage.materiau_de_case(variante), porte2, "⭐⭐ Le matériau du code EXACT l'emporte sur la famille")
	_egal(etage.materiau_de_case(CodesDonjon.PORTE), porte, "…et la famille garde le sien pour les autres codes")
	_fin(titre)


func test_un_code_sans_materiau_n_a_pas_d_image_et_les_surfaces_sont_des_materiaux() -> void:
	var titre := "La table des matériaux est la seule source : sans matériau, aucune image — sol, plafond et mur compris"
	_debut(titre)
	var etage := DonjonEtage.new()
	# ⚠️ Il n'existe PLUS d'emplacements tex_* : un étage sans matériau n'a AUCUNE image à montrer.
	_egal(etage.texture_de_case(CodesDonjon.PORTE), null, "⭐ Sans matériau, un code n'a pas d'image")
	_egal(etage.texture_du_mur(), null, "⭐ …ni mur de fond")
	_egal(etage.texture_du_sol(), null, "⭐ …ni sol")
	_egal(etage.texture_du_plafond(), null, "⭐ …ni plafond")
	_verifier(
		not (CodesDonjon.PLAFOND in [CodesDonjon.MUR, CodesDonjon.SOL, CodesDonjon.PORTE]),
		"⚠ Le code de surface du plafond est à lui : aucune case de la grille ne le porte"
	)

	var porte := Materiau.new()
	porte.code = CodesDonjon.PORTE
	porte.texture = _texture_d_essai(4, 4, Color(0.8, 0.2, 0.1))
	etage.materiaux.append(porte)
	_egal(etage.texture_de_case(CodesDonjon.PORTE), porte.texture, "⭐⭐ Le matériau du code donne son image")
	_egal(
		etage.texture_de_case(CodesDonjon.PORTE + "3"), porte.texture,
		"…y compris pour un code numéroté de la même famille"
	)
	# Un matériau sans texture ne donne rien : la face retombe sur le mur de l'étage.
	var vide := Materiau.new()
	vide.code = CodesDonjon.PORTE_VERROUILLEE
	etage.materiaux.append(vide)
	_egal(
		etage.texture_de_case(CodesDonjon.PORTE_VERROUILLEE), null,
		"Un matériau sans image ne donne pas d'image"
	)

	var mur := Materiau.new()
	mur.code = CodesDonjon.MUR
	mur.texture = _texture_d_essai(4, 4, Color(0.3, 0.3, 0.4))
	etage.materiaux.append(mur)
	_egal(etage.texture_du_mur(), mur.texture, "⭐⭐ Le matériau du code MUR est le fond des faces de l'étage")
	_verifier(etage.texture_de_case(CodesDonjon.MUR) == mur.texture, "…et le code MUR lui-même porte cette image")

	var sol := Materiau.new()
	sol.code = CodesDonjon.SOL
	sol.texture = _texture_d_essai(4, 4, Color(0.2, 0.2, 0.15))
	etage.materiaux.append(sol)
	_egal(etage.texture_du_sol(), sol.texture, "⭐⭐ Le matériau du code SOL est le sol de l'étage")

	var plafond := Materiau.new()
	plafond.code = CodesDonjon.PLAFOND
	plafond.texture = _texture_d_essai(4, 4, Color(0.1, 0.1, 0.15))
	etage.materiaux.append(plafond)
	_egal(etage.texture_du_plafond(), plafond.texture, "⭐⭐ Le matériau du code PLAFOND est le plafond de l'étage")
	_fin(titre)


func test_surcouche_et_lueur_suivent_le_materiau() -> void:
	var titre := "La surcouche et la lueur d'un matériau se lisent par son code"
	_debut(titre)
	var etage := DonjonEtage.new()
	_verifier(etage.surcouche_de_case(CodesDonjon.PORTE) == null, "Sans matériau : aucune surcouche")
	_verifier(etage.emissive_de_case(CodesDonjon.PORTE) == null, "Sans matériau : aucune lueur")

	var materiau := Materiau.new()
	materiau.code = CodesDonjon.PORTE
	materiau.texture = _texture_d_essai(4, 6, Color(0.4, 0.3, 0.2))
	materiau.surcouche = _texture_d_essai(4, 6, Color(0.1, 0.1, 0.1, 0.4))
	materiau.emissive = _texture_d_essai(4, 6, Color(0.9, 0.6, 0.1))
	materiau.emissive_surcouche = _texture_d_essai(4, 6, Color(0.1, 0.8, 0.9))
	etage.materiaux.append(materiau)
	_egal(etage.surcouche_de_case(CodesDonjon.PORTE), materiau.surcouche, "⭐⭐ La surcouche suit le code")
	_egal(etage.emissive_de_case(CodesDonjon.PORTE), materiau.emissive, "…et la lueur du fond")
	_egal(
		etage.emissive_surcouche_de_case(CodesDonjon.PORTE), materiau.emissive_surcouche,
		"…et la lueur de la surcouche"
	)
	_verifier(etage.surcouche_de_case(CodesDonjon.SOL) == null, "Un code sans matériau n'hérite de rien")
	_fin(titre)


## ==============================================================================
## LES NORMALES — elles suivent le matériau (leur portage dans la face 3D est vérifié par test_vue_couloir3d)
## ==============================================================================

func test_les_normales_suivent_le_materiau_et_se_composent_en_canvas_texture() -> void:
	var titre := "Les cartes de normales suivent le matériau (le fond et la surcouche)"
	_debut(titre)
	var etage := DonjonEtage.new()
	_verifier(etage.normale_de_case(CodesDonjon.MUR) == null, "Sans matériau : aucune normale")
	var materiau := Materiau.new()
	materiau.code = CodesDonjon.MUR
	materiau.texture = _texture_d_essai(4, 4, Color(0.4, 0.4, 0.4))
	materiau.normale = _texture_d_essai(4, 4, Color(0.5, 0.5, 1.0))
	materiau.surcouche = _texture_d_essai(4, 4, Color(0.1, 0.1, 0.1, 0.4))
	materiau.normale_surcouche = _texture_d_essai(4, 4, Color(0.5, 0.5, 1.0))
	etage.materiaux.append(materiau)
	_egal(etage.normale_de_case(CodesDonjon.MUR), materiau.normale, "⭐⭐ La normale du fond suit le matériau")
	_egal(
		etage.normale_surcouche_de_case(CodesDonjon.MUR), materiau.normale_surcouche,
		"…et celle de la surcouche aussi"
	)

	# Sans carte de normales, le matériau n'en porte pas : la face reste plate.
	var plat := Materiau.new()
	plat.code = CodesDonjon.MUR + "SANS_RELIEF"
	plat.texture = _texture_d_essai(4, 4, Color(0.4, 0.4, 0.4))
	etage.materiaux.append(plat)
	_egal(etage.normale_de_case(plat.code), null, "⭐⭐ Sans carte de normales, le matériau n'en porte pas (face plate)")
	_fin(titre)


## ==============================================================================
## LA LUEUR — la carte émissive (fond noir) devient une texture à alpha
## ==============================================================================

func test_une_carte_emissive_devient_une_texture_a_alpha() -> void:
	var titre := "Lueurs.pret() efface le noir d'une carte émissive et garde la couleur des pixels vifs"
	_debut(titre)
	var carte := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	carte.set_pixel(0, 0, Color(0.0, 0.0, 0.0, 1.0))
	carte.set_pixel(1, 0, Color(1.0, 0.5, 0.0, 1.0))
	var source := ImageTexture.create_from_image(carte)
	var lueur := Lueurs.pret(source)
	_verifier(lueur != null, "⭐⭐ La carte émissive donne une lueur exploitable")
	if lueur != null:
		var image := lueur.get_image()
		_egal(image.get_pixel(0, 0).a, 0.0, "⭐⭐⭐ Le pixel NOIR devient transparent (il ne masque plus le mur)")
		_verifier(image.get_pixel(1, 0).a > 0.9, "⭐⭐⭐ Le pixel VIF reste opaque")
		_verifier(image.get_pixel(1, 0).r > image.get_pixel(1, 0).b, "…et garde sa teinte (le orange reste orange)")
	_verifier(Lueurs.pret(source) == lueur, "⭐ La lueur est calculée une fois, puis gardée")
	_verifier(Lueurs.pret(null) == null, "⚠ Sans image, pas de lueur — et pas d'erreur")
	_fin(titre)


## ==============================================================================
## LA TAILLE D'UN PANNEAU — ses texels à l'échelle du pack (32 px/m), rapetissé pour tenir dans la face
## ==============================================================================

func test_la_taille_d_un_panneau_a_l_echelle_du_pack() -> void:
	var titre := "Un panneau portrait prend sa taille réelle du pack (texels / PIXELS_PAR_METRE), sans dépasser la face"
	_debut(titre)
	var carre := _texture_d_essai(8, 8, Color(0.5, 0.5, 0.5))
	var panneau := _texture_d_essai(6, 9, Color(0.5, 0.5, 0.5))
	_verifier(not VueCouloir3D.est_panneau(carre), "⭐ Un mur carré n'est pas un panneau (il se répète)")
	_verifier(VueCouloir3D.est_panneau(panneau), "⭐ Une image portrait est un panneau")
	_egal(VueCouloir3D.taille_du_panneau(carre), Vector2.ZERO, "⚠ Un mur carré n'a pas de taille de panneau (il tuile la face)")

	# ⭐⭐ L'ÉCHELLE : chaque texel du panneau vaut 1 / PIXELS_PAR_METRE mètre (64×96 = 2 m × 3 m).
	var taille := VueCouloir3D.taille_du_panneau(panneau)
	var attendue: Vector2 = Vector2(6.0, 9.0) / VueCouloir3D.PIXELS_PAR_METRE
	_verifier(
		taille.is_equal_approx(attendue),
		"⭐⭐⭐ Le panneau prend ses texels à l'échelle du pack (attendu %s, obtenu %s)" % [str(attendue), str(taille)]
	)
	_verifier(
		absf(taille.x / taille.y - 6.0 / 9.0) < 0.001,
		"…et sa largeur suit le rapport de l'image, sans la déformer"
	)
	_verifier(
		taille.x <= VueCouloir3D.CASE + 0.001 and taille.y <= VueCouloir3D.HAUTEUR_MUR + 0.001,
		"⭐⭐ Un panneau du pack tient dans la face (CASE × HAUTEUR_MUR)"
	)
	# Une image démesurée n'en déborde jamais : elle est rapetissée SANS déformation jusqu'à la face.
	var enorme := _texture_d_essai(4000, 6000, Color(0.5, 0.5, 0.5))
	var taille_enorme := VueCouloir3D.taille_du_panneau(enorme)
	_verifier(
		taille_enorme.x <= VueCouloir3D.CASE + 0.001 and taille_enorme.y <= VueCouloir3D.HAUTEUR_MUR + 0.001,
		"⚠ Le panneau ne déborde jamais de sa face (%.2f × %.2f m)" % [taille_enorme.x, taille_enorme.y]
	)
	_verifier(
		absf(taille_enorme.x / taille_enorme.y - 4000.0 / 6000.0) < 0.001,
		"⚠ …et garde le rapport de son image (aucune déformation)"
	)
	_egal(VueCouloir3D.taille_du_panneau(null), Vector2.ZERO, "⚠ Sans image, aucune taille (la face reste la face)")
	_fin(titre)


## ==============================================================================
## L'ÉDITEUR DE CARTES — créer, peindre, retirer un matériau (dans le dossier d'essai)
## ==============================================================================

func test_l_editeur_cree_peint_et_retire_un_materiau() -> void:
	var titre := "L'éditeur de cartes fabrique un matériau dans le dossier d'essai, le peint et le retire"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	# ⚠️⚠️ AUCUN FICHIER DANS res://Resources/ : le matériau d'essai naît dans DOSSIER_DES_ESSAIS.
	ecran.dossier_des_materiaux = DOSSIER_DES_ESSAIS
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	_egal(ecran.nouveau("niveau materiaux", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var images := ecran.chemins_de_textures()
	# ⚠️ ON LIT UNE IMAGE DU DOSSIER (jamais un chemin écrit en dur) : sans image importée, l'essai s'arrête là.
	_verifier(not images.is_empty(), "⭐ Le dossier des textures du donjon propose des images")
	if images.is_empty():
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var image := images[0]
	_verifier(
		not image.get_file().get_basename().ends_with("_n") and not image.get_file().get_basename().ends_with("_e"),
		"⭐ Les cartes _n (normales) et _e (lueur) ne sont pas proposées comme images"
	)
	var code_invente := "#ESSAI_MATERIAU"
	var chemin_attendu := DOSSIER_DES_ESSAIS.path_join("mur_d_essai.tres")
	_verifier(not FileAccess.file_exists(chemin_attendu), "Le fichier d'essai n'existe pas encore")

	var materiau := ecran.creer_materiau("Mur d'essai", code_invente, image)
	_verifier(materiau != null, "⭐⭐ « creer_materiau » fabrique un Materiau")
	if materiau == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(FileAccess.file_exists(chemin_attendu), "⭐⭐ …et l'écrit dans le dossier donné (pas dans res://Resources)")
	_verifier(
		not FileAccess.file_exists(Materiau.DOSSIER_MATERIAUX.path_join("mur_d_essai.tres")),
		"⚠️⚠️⚠️ RIEN N'A ÉTÉ ÉCRIT DANS res://Resources/Materiaux"
	)
	_egal(materiau.code, code_invente, "…avec son code")
	_egal(materiau.nom, "Mur d'essai", "…et son nom")
	_egal(materiau.texture, load(image), "…et l'image choisie")
	_verifier(ecran.materiaux().has(materiau), "⭐⭐⭐ Le matériau entre tout seul dans la table de l'étage")
	_verifier(ecran.est_modifie(), "…et le niveau est marqué MODIFIÉ")
	_verifier(ecran.materiau_pour(code_invente) == materiau, "⭐ La lecture par code retrouve le matériau créé")
	# Un second matériau du même nom, un code avec espace, un code déjà pris : refusés.
	_verifier(ecran.creer_materiau("Mur d'essai", "#AUTRE", image) == null, "⚠ Deux fichiers du même nom : le second est refusé")
	_verifier(ecran.creer_materiau("Fiche refusée", "DEUX MOTS", image) == null, "⚠ Un code avec espace est refusé")
	_verifier(ecran.creer_materiau("Doublon de code", code_invente, image) == null, "⚠ Un code déjà porté par un matériau est refusé")

	# ⭐⭐⭐ LE GESTE : la brosse du matériau, un clic sur une case.
	ecran.choisir_materiau(materiau)
	_egal(ecran.brosse(), code_invente, "⭐ Choisir un matériau prend son code pour brosse")
	var case_peinte := Vector2i(3, 3)
	# Le curseur est posé sur la case avant de peindre : le rafraîchissement qui suit relit la ligne de survol.
	if ecran.grille() != null:
		ecran.grille().coord_survolee = case_peinte
	_verifier(ecran.peindre(case_peinte), "⭐⭐ Peindre une case avec un matériau change quelque chose")
	_egal(ecran.etage().get_code_case(case_peinte), code_invente, "⭐⭐⭐ La case porte le code du matériau")
	_verifier(
		not _a_un_reproche(ecran.avertissements(), code_invente),
		"⭐⭐⭐ Le code d'un matériau n'est plus compté comme « inconnu » par les reproches"
	)
	_verifier(
		_texte_du_survol(ecran).contains("Mur d'essai"),
		"⭐ Le survol de la case nomme le matériau qui l'habille"
	)

	# ⭐⭐ UNE SURFACE NE SE PEINT PAS : un matériau du code PLAFOND reste dans la table, la brosse ne change pas.
	var avant_surface := ecran.brosse()
	var plafond := ecran.creer_materiau("Plafond d'essai", CodesDonjon.PLAFOND, image)
	_verifier(plafond != null, "Un matériau de surface (plafond) se crée comme un autre")
	if plafond != null:
		ecran.choisir_materiau(plafond)
		_egal(
			ecran.brosse(), avant_surface,
			"⭐⭐⭐ Choisir le matériau du PLAFOND ne prend pas son code pour brosse (il ne se peint pas)"
		)

	# ⭐ UN MATÉRIAU PEUT N'AVOIR QU'UN MODÈLE 3D, SANS IMAGE (escalier, porte, torche).
	var modeles := ecran.chemins_de_modeles()
	_verifier(not modeles.is_empty(), "⭐ Le dossier des modèles propose des .gltf")
	_verifier(ecran.creer_materiau("Sans art", "#SANS_ART", "") == null,
		"⚠ Sans image NI modèle, le matériau est refusé")
	if not modeles.is_empty():
		var modele_seul := ecran.creer_materiau(
			"Escalier d'essai", "#MODELE_ESSAI", "", "", "", modeles[0]
		)
		_verifier(modele_seul != null, "⭐⭐ Un matériau peut se créer avec un seul modèle 3D")
		if modele_seul != null:
			_verifier(modele_seul.texture == null, "…sans image")
			_egal(modele_seul.modele, load(modeles[0]), "…et avec le modèle choisi")
			_verifier(FileAccess.file_exists(DOSSIER_DES_ESSAIS.path_join("escalier_d_essai.tres")),
				"…écrit dans le dossier redirigé de l'essai")
			_egal(ecran.materiau_pour("#MODELE_ESSAI"), modele_seul,
				"…et retrouvé dans la table par son code")

	# ⭐ RETIRER LE MATÉRIAU : la table le perd, le code reste dans la grille (il retombe sur le mur de l'étage).
	_verifier(ecran.retirer_materiau(materiau), "⭐⭐ Retirer un matériau de la table marche")
	_verifier(not ecran.materiaux().has(materiau), "…et il n'y figure plus")
	_egal(ecran.etage().get_code_case(case_peinte), code_invente, "⚠ Le code de la case, lui, n'a pas bougé")
	_verifier(not ecran.retirer_materiau(materiau), "…sans le matériau dans la table, il n'y a plus rien à retirer")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

func _texture_d_essai(largeur: int, hauteur: int, couleur: Color) -> Texture2D:
	var image := Image.create(largeur, hauteur, false, Image.FORMAT_RGBA8)
	image.fill(couleur)
	return ImageTexture.create_from_image(image)


func _monter_l_ecran() -> EditeurDeCarte:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	ecran.dossier_des_materiaux = DOSSIER_DES_ESSAIS
	return ecran


func _a_un_reproche(liste: Array[String], sujet: String) -> bool:
	for phrase in liste:
		if phrase.contains(sujet):
			return true
	return false


func _texte_du_survol(noeud: Node) -> String:
	if noeud is Label and (noeud as Label).text.begins_with("Survol"):
		return (noeud as Label).text
	for enfant in noeud.get_children():
		var texte := _texte_du_survol(enfant)
		if not texte.is_empty():
			return texte
	return ""


func _preparer_le_dossier_de_test() -> void:
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)


## ⚠️ ON NE VIDE QUE LE DOSSIER DE CET ESSAI (`user://test_tmp/materiaux`), jamais `user://test_tmp/` en entier.
func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_DES_ESSAIS)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(sous_dossier))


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


