extends Node

## ⭐⭐⭐ L'ÉDITEUR DE CARTE RÉGIONALE (9 jan. 2027, demande de l'auteur : « à la façon dont on a fait le
## map_creator pour les donjons, tu penses qu'on pourrait faire le même pour lire le tres de la région et
## pouvoir "peindre" les zones biome dessus pour ne pas avoir à taper les coordonnées manuellement dans un array
## énorme ? »).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE : qu'un clic sur l'image de la
## région tombe sur la BONNE case hexagonale (`CanevasDeRegion.position_vers_coord`), qu'une case peinte soit
## écrite dans `FicheRegion.biomes_cases` — la donnée que lit `FicheRegion.get_biome` —, que la gomme efface, que
## « Tout remplir » et « Tout effacer » fassent ce qu'ils promettent, qu'un terrain ajouté ne change pas l'index
## des terrains déjà peints, et qu'« Enregistrer » écrive vraiment le `.tres` et se relise sur le disque.
##
## ⚠️⚠️⚠️ RIEN D'ICI N'ÉCRIT UN OCTET DANS `res://Resources/` : la région d'essai est montée EN CODE et son
## `.tres` vit dans `user://test_tmp/editeur_de_region/`. L'éditeur lit son dossier par `dossier_des_regions`,
## une variable — la règle du projet pour que les essais n'écrivent jamais chez l'auteur.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : la région d'essai a ses propres terrains, ses dimensions et ses
## cases ; le catalogue réel n'est lu qu'en LECTURE par le menu « Ajouter un terrain… ».

const CHEMIN_ECRAN: String = "res://Scenes/Editor/editeur_de_region.tscn"
const CHEMIN_MENU: String = "res://Scenes/Debug/menu_debug.gd"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/editeur_de_region"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_preparer_le_dossier()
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


## Le dossier d'essai, vidé de ses fichiers précédents (et de lui seul : jamais `user://`).
func _preparer_le_dossier() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)
	for fichier in DirAccess.get_files_at(DOSSIER_DES_ESSAIS):
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))


## Un terrain d'essai — id, nom et couleur, rien du catalogue.
func _un_terrain(id: String, couleur: Color) -> FicheTypeDeTerrain:
	var terrain := FicheTypeDeTerrain.new()
	terrain.id = id
	terrain.nom = id.capitalize()
	terrain.couleur = couleur
	return terrain


## Une région d'essai : 5 × 4 cases, deux terrains, quelques cases déjà peintes.
func _region_d_essai() -> FicheRegion:
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.nom = "Région d'essai"
	region.largeur_grille = 5
	region.hauteur_grille = 4
	region.biomes = [
		_un_terrain("essai_plaine", Color(0.45, 0.70, 0.35)),
		_un_terrain("essai_foret", Color(0.20, 0.45, 0.25)),
	] as Array[FicheTypeDeTerrain]
	region.biomes_cases = {Vector2i(0, 0): 0, Vector2i(1, 1): 1, Vector2i(4, 3): 0}
	# Une image factice : on éprouve le canevas (rect, conversion pixel → case), pas le contenu d'une illustration.
	region.fond_carte = GradientTexture2D.new()
	return region


## Écrit la région d'essai dans le dossier d'essai et rend son chemin : c'est le `.tres` que l'éditeur va ouvrir.
func _ecrire_la_region_d_essai(region: FicheRegion, nom_fichier: String = "region_d_essai.tres") -> String:
	var chemin := DOSSIER_DES_ESSAIS.path_join(nom_fichier)
	_egal(ResourceSaver.save(region, chemin), OK, "La région d'essai s'écrit dans le dossier d'essai")
	return chemin


## L'ÉCRAN, MONTÉ POUR DE VRAI : son `_ready` construit l'interface et ouvre la première région de SON dossier
## (`dossier_des_regions` est posé AVANT `add_child` : c'est lui que le `_ready` lit).
func _monter_l_ecran(region: FicheRegion = null) -> EditeurDeRegion:
	var vraie := region if region != null else _region_d_essai()
	_ecrire_la_region_d_essai(vraie)
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeRegion
	ecran.dossier_des_regions = DOSSIER_DES_ESSAIS
	add_child(ecran)
	return ecran


## ==============================================================================
## 1. L'ÉCRAN OUVRE LA RÉGION ET SA GRILLE
## ==============================================================================

func test_l_editeur_ouvre_la_region_et_montre_sa_grille() -> void:
	_debut("L'éditeur ouvre la région du dossier et montre sa grille")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	_verifier(region is FicheRegion, "L'éditeur ouvre une région du dossier")
	_egal(ecran.chemin_courant(), DOSSIER_DES_ESSAIS.path_join("region_d_essai.tres"),
		"Il ouvre le `.tres` du dossier d'essai, et lui seul")
	_verifier(not ecran.est_modifie(), "Une région qu'on vient d'ouvrir n'est pas modifiée")
	var canevas := ecran.canevas()
	_verifier(canevas != null, "Le canevas de la carte est monté")
	if canevas != null:
		_verifier(canevas.region == region, "Le canevas dessine la région ouverte")
	_egal(ecran.brosse(), 0, "La brosse de départ est le premier terrain de la région")
	_verifier(ecran.find_child("Bouton_0", true, false) != null, "La palette montre le premier terrain")
	_verifier(ecran.find_child("Bouton_1", true, false) != null, "…et le second")
	_verifier(ecran.find_child("MenuAjouterTerrain", true, false) != null, "…avec le menu d'ajout d'un terrain")

	# Le dossier lu est bien celui de l'éditeur : les régions du projet ne sont pas là.
	_egal(EditeurDeRegion.fichiers_de_regions(DOSSIER_DES_ESSAIS).size(), 1,
		"Le dossier d'essai ne contient qu'une région")
	ecran.free()

	# Un chemin qui n'est pas une région est refusé, sans écraser la région ouverte.
	var ecran2 := _monter_l_ecran()
	_verifier(not ecran2.charger("res://chemin_qui_n_existe_pas.tres"),
		"Un chemin absent est refusé")
	_verifier(ecran2.region() != null, "…et la région ouverte reste ouverte")
	ecran2.free()
	_fin("L'éditeur ouvre la région du dossier et montre sa grille")


## ==============================================================================
## 2. LE CANEVAS : UN CLIC SUR L'IMAGE TOMBE SUR LA BONNE CASE
## ==============================================================================

func test_le_canevas_sait_sur_quelle_case_on_clique() -> void:
	_debut("Un clic sur l'image de la région tombe sur la bonne case hexagonale")

	var region := _region_d_essai()
	var canevas := CanevasDeRegion.new()
	canevas.region = region
	canevas.size = Vector2(960, 720)

	# Le plan de travail garde les proportions de la carte (`get_taille_carte`), centré dans le canevas.
	var rect: Rect2 = canevas.rect_de_la_carte()
	var image := region.get_taille_carte()
	_verifier(rect.size.x > 0.0 and rect.size.y > 0.0, "La carte occupe un rectangle du canevas")
	_verifier(absf(rect.size.x / rect.size.y - image.x / image.y) < 0.001,
		"…aux proportions de la carte de la région")

	# Chaque case de la grille : le centre de la case à l'écran retombe sur CETTE case.
	for rangee in range(region.hauteur_grille):
		for colonne in range(region.largeur_grille):
			var case_visee := Vector2i(colonne, rangee)
			var centre: Vector2 = canevas.coord_vers_centre(case_visee)
			_egal(canevas.position_vers_coord(centre), case_visee,
				"Le centre de la case %s retombe sur elle" % str(case_visee))
	# Hors de la carte : aucune case (le clic ne peindra rien).
	_egal(canevas.position_vers_coord(Vector2(-40, -40)), Vector2i(-1, -1),
		"Un clic hors de la carte ne désigne aucune case")
	_egal(canevas.position_vers_coord(rect.end + Vector2(40, 40)), Vector2i(-1, -1),
		"…ni juste au-delà de son bord")

	# Sans grille (plaine ouverte), il n'y a rien à peindre.
	var ouverte := FicheRegion.new()
	canevas.region = ouverte
	_egal(canevas.position_vers_coord(Vector2(100, 100)), Vector2i(-1, -1),
		"Une région sans grille n'offre aucune case à peindre")
	canevas.free()
	_fin("Un clic sur l'image de la région tombe sur la bonne case hexagonale")


## ==============================================================================
## 3. PEINDRE, EFFACER, REMPLIR — DANS LA DONNÉE QUE LE JEU LIT
## ==============================================================================

func test_peindre_et_effacer_ecrivent_dans_biomes_cases() -> void:
	_debut("Peindre et effacer écrivent dans biomes_cases")

	var ecran := _monter_l_ecran()
	var region := ecran.region()

	# Choisir une brosse et peindre une case neuve.
	ecran.choisir_brosse(1)
	_egal(ecran.brosse(), 1, "La brosse choisie est le terrain 1")
	_verifier(ecran.peindre(Vector2i(2, 2)), "Peindre une case neuve rend vrai")
	_egal(region.biomes_cases.get(Vector2i(2, 2), -1), 1, "…et écrit l'index du terrain dans biomes_cases")
	_verifier(region.get_biome(Vector2i(2, 2)) == region.biomes[1],
		"…ce que le jeu lit aussitôt par FicheRegion.get_biome")
	_verifier(ecran.est_modifie(), "Peindre marque la région comme modifiée")

	# Repeindre la même case du même terrain ne change rien ; d'un autre terrain, si.
	_verifier(not ecran.peindre(Vector2i(2, 2)), "Repeindre la même case du même terrain ne change rien")
	_verifier(ecran.peindre(Vector2i(2, 2), 0), "Repeindre avec un autre terrain change la case")
	_egal(region.biomes_cases.get(Vector2i(2, 2), -1), 0, "…vers le nouveau terrain")

	# Hors grille ou brosse invalide : rien n'est écrit.
	_verifier(not ecran.peindre(Vector2i(9, 0)), "Une case hors de la grille n'est pas peinte")
	_verifier(not ecran.peindre(Vector2i(-1, 2)), "…ni une case négative")
	_verifier(not ecran.peindre(Vector2i(0, 1), 99), "Un index de terrain invalide ne peint rien")
	_verifier(not region.biomes_cases.has(Vector2i(9, 0)), "…et rien n'a été ajouté hors grille")

	# Effacer une case la rend au coût neutre de la région.
	_verifier(ecran.effacer_case(Vector2i(2, 2)), "Effacer une case peinte rend vrai")
	_verifier(not region.biomes_cases.has(Vector2i(2, 2)), "…et retire son entrée de biomes_cases")
	_egal(region.get_biome(Vector2i(2, 2)), null, "…elle n'a plus de terrain")
	_egal(region.cout_de_case(Vector2i(2, 2)), region.cout_heures_par_case,
		"…elle reprend le coût neutre de la région")
	_verifier(not ecran.effacer_case(Vector2i(2, 2)), "Effacer une case déjà vide ne change rien")

	# Tout remplir / tout effacer.
	ecran.choisir_brosse(0)
	_verifier(ecran.remplir_tout(), "« Tout remplir » remplit la grille")
	var pleines := 0
	for rangee in range(region.hauteur_grille):
		for colonne in range(region.largeur_grille):
			if region.get_biome(Vector2i(colonne, rangee)) == region.biomes[0]:
				pleines += 1
	_egal(pleines, region.largeur_grille * region.hauteur_grille,
		"Chaque case de la grille porte le terrain choisi")
	_verifier(not ecran.remplir_tout(), "Remplir à nouveau du même terrain ne change rien")
	_verifier(ecran.effacer_tout(), "« Tout effacer » vide la grille")
	_egal(region.biomes_cases.size(), 0, "…toutes les cases n'ont plus de terrain")
	_verifier(not ecran.effacer_tout(), "Effacer une grille déjà vide ne change rien")

	ecran.free()
	_fin("Peindre et effacer écrivent dans biomes_cases")


## ==============================================================================
## 4. AJOUTER UN TERRAIN NE DÉPLACE PAS LES INDEX DÉJÀ PEINTS
## ==============================================================================

func test_ajouter_un_terrain_ne_change_pas_les_index_deja_peints() -> void:
	_debut("Ajouter un terrain à la région ne change pas les terrains déjà peints")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	var avant_0 := region.get_biome(Vector2i(0, 0))
	var avant_1 := region.get_biome(Vector2i(1, 1))
	var taille_avant := region.biomes.size()

	var nouveau := _un_terrain("essai_montagne", Color(0.55, 0.55, 0.58))
	var index := ecran.ajouter_un_terrain(nouveau)
	_egal(index, taille_avant, "Le terrain ajouté prend le premier index libre, à la fin de biomes")
	_verifier(region.biomes.has(nouveau), "…et il est bien déclaré par la région")
	_verifier(ecran.est_modifie(), "Ajouter un terrain marque la région comme modifiée")
	_egal(ecran.ajouter_un_terrain(nouveau), index, "Ajouter deux fois le même terrain ne le duplique pas")
	_verifier(region.get_biome(Vector2i(0, 0)) == avant_0,
		"Les cases déjà peintes gardent leur terrain")
	_verifier(region.get_biome(Vector2i(1, 1)) == avant_1, "…toutes")
	_verifier(ecran.find_child("Bouton_%d" % index, true, false) != null,
		"La palette montre le terrain ajouté")

	# Et peindre avec lui écrit bien son index neuf.
	ecran.choisir_brosse(index)
	_verifier(ecran.peindre(Vector2i(3, 0)), "Peindre avec le terrain ajouté rend vrai")
	_verifier(region.get_biome(Vector2i(3, 0)) == nouveau, "…et la case porte ce terrain")

	ecran.free()
	_fin("Ajouter un terrain à la région ne change pas les terrains déjà peints")


## ==============================================================================
## 5. ENREGISTRER : LE FICHIER ÉCRIT SE RELIT
## ==============================================================================

func test_enregistrer_ecrit_le_tres_et_se_relit() -> void:
	_debut("Enregistrer écrit le .tres et se relit sur le disque")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	var chemin := ecran.chemin_courant()

	ecran.choisir_brosse(1)
	_verifier(ecran.peindre(Vector2i(3, 1)), "On peint une case neuve")
	_verifier(ecran.effacer_case(Vector2i(0, 0)), "On efface une case déjà peinte")
	_verifier(ecran.est_modifie(), "La région est modifiée avant d'enregistrer")
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit le .tres de la région")
	_verifier(not ecran.est_modifie(), "…et la région n'est plus modifiée")

	# Le fichier se relit SUR LE DISQUE (cache ignoré) : les cases peintes y sont.
	var relue := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(relue != null, "Le fichier enregistré se relit comme une FicheRegion")
	if relue != null:
		_egal(relue.biomes_cases.get(Vector2i(3, 1), -1), 1, "La case peinte est dans le fichier")
		_verifier(not relue.biomes_cases.has(Vector2i(0, 0)), "La case effacée n'y est plus")
		_egal(relue.biomes_cases.get(Vector2i(1, 1), -1), 1, "Les cases qu'on n'a pas touchées y sont toujours")
		_egal(relue.largeur_grille, region.largeur_grille, "…et la grille de la région n'a pas bougé")
		_egal(relue.biomes.size(), region.biomes.size(), "…ni sa liste de terrains")

	# Enregistrer dans un chemin donné (les essais s'en servent pour écrire hors du dossier de la région).
	var autre := DOSSIER_DES_ESSAIS.path_join("copie_enregistree.tres")
	_egal(ecran.enregistrer(autre), OK, "On peut enregistrer vers un autre chemin")
	_verifier(FileAccess.file_exists(autre), "…et le fichier existe à ce chemin")
	_egal(ecran.chemin_courant(), autre, "L'éditeur suit le fichier vers lequel il vient d'écrire")

	ecran.free()
	_fin("Enregistrer écrit le .tres et se relit sur le disque")


## ==============================================================================
## 6. LE MENU F10 PROPOSE L'ÉDITEUR DE CARTE RÉGIONALE
## ==============================================================================

func test_le_menu_f10_ouvre_l_editeur_de_regions() -> void:
	var titre := "Le menu de debug propose l'éditeur de carte régionale et l'ouvre"
	_debut(titre)
	if not GameConstants.DEBUG_ENABLED:
		print("  (debug éteint : le menu ne se construit pas, l'écran n'est pas atteignable — rien à vérifier)")
		_fin(titre)
		return
	var menu := (load(CHEMIN_MENU) as GDScript).new() as CanvasLayer
	add_child(menu)
	menu.call("_rafraichir")
	var bouton := _trouver_un_bouton(menu, Traduction.texte("DEBUG_EDITEUR_DE_REGIONS_TEXT"))
	_verifier(bouton != null, "Le menu propose l'éditeur de carte régionale")
	if bouton != null:
		bouton.pressed.emit()
		var ouvert: Variant = menu.get("_editeur_de_regions_ouvert")
		_verifier(ouvert is EditeurDeRegion, "Le bouton ouvre l'éditeur de carte régionale, et c'est bien lui")
		_verifier(ouvert is Control, "…devant tout (c'est un Control plein écran)")
	menu.free()
	_fin(titre)


## Le premier bouton du menu de debug dont le texte est `texte` (les boutons sont posés par `_bouton`).
func _trouver_un_bouton(racine: Node, texte: String) -> Button:
	for noeud in racine.find_children("*", "Button", true, false):
		if noeud is Button and (noeud as Button).text == texte:
			return noeud as Button
	return null
