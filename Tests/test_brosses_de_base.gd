extends Node
## ⭐⭐⭐ LES BROSSES DE CODE DE BASE DE L'ÉDITEUR DE CARTES — un code qui a déjà son MATÉRIAU (section
## « Matériaux ») ou son PLACEABLE (palette de l'étage) n'est plus proposé une troisième fois dans
## « Autres codes ». La liste se relit sur l'étage : retirer le matériau fait revenir le code.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE ICI : les codes se lisent sur `CodesDonjon` et sur
## `EditeurDeCarte.CODES_DE_BASE`, l'image d'essai sur `chemins_de_textures()`.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/brosses"

var echecs: Array[String] = []


func test_un_code_couvert_par_un_materiau_ou_un_placeable_n_est_plus_une_brosse_de_base() -> void:
	var titre := "Un code qui a son matériau ou son placeable quitte les brosses de base (et y revient sans lui)"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	ecran.dossier_des_materiaux = DOSSIER_DES_ESSAIS
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	_egal(ecran.nouveau("niveau brosses", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# 1. Un étage neuf (aucun matériau, aucune palette) propose TOUS les codes de base.
	_egal(
		ecran.codes_de_base_montres().size(), EditeurDeCarte.CODES_DE_BASE.size(),
		"⭐ Un étage neuf propose tous les codes de base"
	)

	# 2. Un MATÉRIAU du code MUR : le code MUR n'est plus une brosse de base, les autres restent.
	var images := ecran.chemins_de_textures()
	_verifier(not images.is_empty(), "Le dossier des textures propose des images")
	if not images.is_empty():
		var materiau := ecran.creer_materiau("Mur d'essai brosses", CodesDonjon.MUR, images[0])
		_verifier(materiau != null, "Le matériau d'essai se fabrique")
		if materiau != null:
			var montres := ecran.codes_de_base_montres()
			_verifier(
				not montres.has(CodesDonjon.MUR),
				"⭐⭐ Un code qui a son matériau n'est plus proposé dans les brosses de base"
			)
			_verifier(
				montres.has(CodesDonjon.SOL),
				"…mais un code sans matériau ni placeable y reste"
			)
			_verifier(
				montres.has(CodesDonjon.ESCALIER_BAS),
				"…et les codes sans autre brosse (escaliers) y restent"
			)
			# Retirer le matériau fait revenir le code de base.
			ecran.retirer_materiau(materiau)
			_verifier(
				ecran.codes_de_base_montres().has(CodesDonjon.MUR),
				"⭐⭐ Sans matériau, le code MUR redevient une brosse de base"
			)

	# 3. Un PLACEABLE du code COFFRE dans la palette : même règle.
	var fiche := FichePlaceable.new()
	fiche.id = "essai_coffre_brosses"
	fiche.nom = "Coffre d'essai"
	fiche.code = CodesDonjon.COFFRE
	_verifier(ecran.ajouter_placeable_a_la_palette(fiche), "Le placeable d'essai entre dans la palette")
	var apres_placeable := ecran.codes_de_base_montres()
	_verifier(
		not apres_placeable.has(CodesDonjon.COFFRE),
		"⭐⭐ Un code qui a son placeable dans la palette n'est plus proposé dans les brosses de base"
	)
	_verifier(
		apres_placeable.has(CodesDonjon.TELEPORTEUR) or apres_placeable.has(CodesDonjon.SORTIE),
		"…les codes sans placeable ni matériau restent des brosses de base"
	)

	# 4. Tous les codes couverts : plus aucune brosse de base.
	for entree in EditeurDeCarte.CODES_DE_BASE:
		var code := str(entree["code"])
		if ecran.codes_de_base_montres().has(code):
			var autre := FichePlaceable.new()
			autre.id = "essai_" + code
			autre.nom = "Essai " + code
			autre.code = code
			ecran.ajouter_placeable_a_la_palette(autre)
	_verifier(
		ecran.codes_de_base_montres().is_empty(),
		"⭐⭐ Quand chaque code a son matériau ou son placeable, il ne reste aucune brosse de base"
	)

	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func _preparer_le_dossier_de_test() -> void:
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)


## ⚠️ ON NE VIDE QUE LE DOSSIER DE CET ESSAI, jamais `user://test_tmp/` en entier.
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
