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


## ==============================================================================
## 7. LES VARIABLES PRINCIPALES DE LA FICHE S'ÉDITENT ET S'ENREGISTRENT
## ==============================================================================

func test_les_variables_principales_de_la_fiche_s_editent_et_s_enregistrent() -> void:
	_debut("Les variables principales de la fiche s'éditent et s'enregistrent")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	var chemin := ecran.chemin_courant()

	# Le panneau de la fiche est monté, avec ses champs nommés.
	for nom in ["ChampId", "ChampNom", "ChampDescription", "SpinLargeur", "SpinHauteur",
			"BtnRedimensionner", "SpinTailleHex", "SpinCout", "SpinHeuresJour", "SpinHeuresNuit",
			"SpinChanceJour", "SpinChanceNuit", "MenuTerrainCombat", "Avertissements"]:
		_verifier(ecran.find_child(nom, true, false) != null, "Le panneau de la fiche montre %s" % nom)
	_egal(ecran.avertissements().size(), 0, "Une fiche d'essai complète n'a pas d'avertissement")

	# Un curseur du panneau écrit SON champ de la fiche quand on bouge sa valeur.
	var spin_cout := ecran.find_child("SpinCout", true, false) as SpinBox
	_verifier(spin_cout != null, "Le curseur du coût d'une case vide est là")
	if spin_cout != null:
		var cout_vise := region.cout_heures_par_case + 0.25
		spin_cout.value = cout_vise
		_egal(region.cout_heures_par_case, cout_vise, "Bouger le curseur du coût écrit le coût sur la fiche")
		_verifier(ecran.est_modifie(), "…et marque la fiche comme modifiée")

	# Chaque variable principale : écrite sur la fiche EN MÉMOIRE, rien sur le disque.
	var champs := {
		"id": "region_renommee",
		"nom": "Région renommée",
		"description": "Une description neuve.",
		"taille_hex": 48.0,
		"heures_entre_evenements": 2.5,
		"heures_entre_evenements_nuit": 1.75,
		"chance_evenement_par_heure": 42,
		"chance_evenement_par_heure_nuit": 57,
	}
	for propriete in champs.keys():
		_verifier(ecran.modifier_le_champ(propriete, champs[propriete]),
			"Modifier %s rend vrai" % propriete)
		_egal(region.get(propriete), champs[propriete], "…et %s est écrit sur la fiche" % propriete)
	# Le coût d'une case vide a déjà été réglé par le curseur ci-dessus : on le relit pour l'enregistrement.
	champs["cout_heures_par_case"] = region.cout_heures_par_case

	# Le menu des régions suit le nom neuf.
	var choix := ecran.find_child("ChoixRegion", true, false) as OptionButton
	_verifier(choix != null, "Le menu des régions est là")
	if choix != null:
		_egal(choix.get_item_text(choix.selected), "Région renommée", "Le menu des régions montre le nom neuf")

	# Un champ inconnu ou une valeur identique ne change rien.
	_verifier(not ecran.modifier_le_champ("champ_qui_n_existe_pas", 3), "Un champ inconnu est refusé")
	_verifier(not ecran.modifier_le_champ("nom", "Région renommée"), "Réécrire la même valeur ne change rien")

	# Le terrain de combat : une RÉFÉRENCE de `FicheTerrainCombat` (celle du catalogue s'il y en a une, jamais
	# recopiée), écrite telle quelle sur la fiche.
	var terrains_de_combat := TerrainsDeCombat.get_tous()
	var terrain_choisi: FicheTerrainCombat = null
	if not terrains_de_combat.is_empty() and terrains_de_combat[0] != null:
		terrain_choisi = terrains_de_combat[0]
	else:
		terrain_choisi = FicheTerrainCombat.new()
		terrain_choisi.id = "terrain_d_essai"
	_verifier(ecran.modifier_le_champ("terrain_combat", terrain_choisi),
		"On choisit un terrain de combat")
	_egal(region.terrain_combat, terrain_choisi,
		"…la RESSOURCE elle-même est écrite dans terrain_combat")
	champs["terrain_combat"] = terrain_choisi

	# RIEN N'EST ENCORE ÉCRIT SUR LE DISQUE : sans « Enregistrer », le fichier garde l'ancienne fiche.
	var avant := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(avant != null, "Le fichier se relit avant l'enregistrement")
	if avant != null:
		_egal(avant.id, "region_d_essai", "Sans « Enregistrer », le fichier garde son ancien identifiant")
		_verifier(avant.nom != "Région renommée", "…et son ancien nom")

	# « Enregistrer » écrit tout, et le fichier relu porte chaque variable.
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit la fiche")
	_verifier(not ecran.est_modifie(), "…et la fiche n'est plus modifiée")
	var relue := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(relue != null, "La fiche enregistrée se relit")
	if relue != null:
		for propriete in champs.keys():
			_egal(relue.get(propriete), champs[propriete], "La fiche relue garde %s" % propriete)
	_verifier(not ecran.modifier_le_champ("nom", "Région renommée"),
		"Réécrire la valeur enregistrée ne change rien")
	_verifier(not ecran.est_modifie(), "…et la fiche reste enregistrée")

	ecran.free()
	_fin("Les variables principales de la fiche s'éditent et s'enregistrent")


## ==============================================================================
## 8. REDIMENSIONNER LA GRILLE GARDE CE QUI RENTRE ET SIGNALE CE QUI DÉPASSE
## ==============================================================================

func test_redimensionner_la_grille_garde_ce_qui_rentre_et_signale_le_reste() -> void:
	_debut("Redimensionner la grille garde ce qui rentre et signale ce qui dépasse")

	# La région d'essai reçoit un lieu et une porte (dans la grille), plus des zones peintes.
	var region := _region_d_essai()
	var lieu_dedans := FicheSite.new()
	lieu_dedans.id = "lieu_dedans"
	lieu_dedans.nom = "Lieu dedans"
	lieu_dedans.case_carte = Vector2i(0, 0)
	var lieu_dehors := FicheSite.new()
	lieu_dehors.id = "lieu_dehors"
	lieu_dehors.nom = "Lieu dehors"
	lieu_dehors.case_carte = Vector2i(4, 3)
	var lieux: Array[FicheSite] = [lieu_dedans, lieu_dehors]
	region.sites = lieux
	var porte := LiaisonRegion.new()
	porte.id = "porte_dehors"
	porte.nom = "Porte dehors"
	porte.case_depart = Vector2i(4, 3)
	porte.region_cible = "region_d_essai"
	var portes: Array[LiaisonRegion] = [porte]
	region.liaisons = portes
	region.zones_cases = {Vector2i(0, 0): 0, Vector2i(4, 3): 0}

	var ecran := _monter_l_ecran(region)
	region = ecran.region()
	_egal(ecran.avertissements().size(), 0, "Tant que tout tient dans la grille, aucun avertissement")

	# Un identifiant vide est signalé, et disparaît quand on le remplit.
	_verifier(ecran.modifier_le_champ("id", ""), "On peut vider l'identifiant")
	_verifier(ecran.avertissements().has(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_ID_TEXT")),
		"Un identifiant vide est signalé")
	_verifier(ecran.modifier_le_champ("id", "region_d_essai"), "On remet l'identifiant")
	_egal(ecran.avertissements().size(), 0, "…et l'avertissement disparaît")

	# Un terrain de combat que le catalogue ne contient pas est signalé (fiche fabriquée hors dossier du
	# catalogue, trouvée par sa référence — jamais par un identifiant en chaîne).
	var terrain_inconnu := FicheTerrainCombat.new()
	terrain_inconnu.id = "terrain_qui_n_existe_pas"
	_verifier(ecran.modifier_le_champ("terrain_combat", terrain_inconnu),
		"On référence un terrain de combat hors catalogue")
	_verifier(_contient_avertissement(ecran.avertissements(), "terrain_qui_n_existe_pas"),
		"Un terrain de combat hors catalogue est signalé")
	_verifier(ecran.modifier_le_champ("terrain_combat", null),
		"On remet le terrain de combat à aucun (null)")
	_egal(region.terrain_combat, null, "…la fiche ne référence plus aucun terrain")
	_egal(ecran.avertissements().size(), 0, "…et l'avertissement disparaît")

	# Rétrécir à 3 × 2 : ce qui rentre reste, ce qui dépasse est abandonné.
	_verifier(ecran.redimensionner(3, 2), "Rétrécir la grille rend vrai")
	_egal(region.largeur_grille, 3, "La largeur de la grille est la nouvelle")
	_egal(region.hauteur_grille, 2, "La hauteur de la grille est la nouvelle")
	_verifier(ecran.est_modifie(), "Redimensionner marque la fiche comme modifiée")
	_verifier(region.biomes_cases.has(Vector2i(0, 0)), "La case (0, 0) reste peinte")
	_verifier(region.biomes_cases.has(Vector2i(1, 1)), "La case (1, 1) reste peinte")
	_verifier(not region.biomes_cases.has(Vector2i(4, 3)), "La case (4, 3) hors grille est abandonnée")
	_verifier(not region.zones_cases.has(Vector2i(4, 3)), "La zone hors grille est abandonnée aussi")
	_verifier(region.zones_cases.has(Vector2i(0, 0)), "…la zone restée dans la grille est gardée")
	_egal(region.sites.size(), 2, "Les lieux ne sont jamais supprimés par le redimensionnement")

	# Le compte suit la grille neuve (2 cases peintes sur 3 × 2).
	var compte := ecran.find_child("Compte", true, false) as Label
	_verifier(compte != null, "Le compte des cases peintes est là")
	if compte != null:
		_egal(compte.text, Traduction.texte("EDITEUR_REGION_COMPTE_TEXT") % [2, 6],
			"Le compte suit la grille neuve")

	# Le lieu et la porte tombés hors grille sont signalés, pas effacés.
	_verifier(_contient_avertissement(ecran.avertissements(), "Lieu dehors"),
		"Un lieu hors grille est signalé dans les avertissements")
	_verifier(_contient_avertissement(ecran.avertissements(), "Porte dehors"),
		"Une porte hors grille est signalée dans les avertissements")
	var avertissements_label := ecran.find_child("Avertissements", true, false) as Label
	if avertissements_label != null:
		_verifier(avertissements_label.visible, "Le libellé des avertissements s'affiche quand il y en a")

	# Les curseurs du panneau montrent la taille neuve.
	var spin_largeur := ecran.find_child("SpinLargeur", true, false) as SpinBox
	_verifier(spin_largeur != null, "Le curseur de largeur est là")
	if spin_largeur != null:
		_egal(int(spin_largeur.value), 3, "Le curseur de largeur montre la nouvelle taille")

	# Redimensionner à la même taille ne change rien.
	_verifier(not ecran.redimensionner(3, 2), "Redimensionner à la même taille ne change rien")

	# Agrandir à 5 × 4 : les avertissements disparaissent et on peut repeindre.
	_verifier(ecran.redimensionner(5, 4), "Agrandir la grille rend vrai")
	_verifier(not _contient_avertissement(ecran.avertissements(), "Lieu dehors"),
		"Le lieu revenu dans la grille n'est plus signalé")
	_verifier(ecran.peindre(Vector2i(4, 3), 0), "On peut repeindre une case de la grille agrandie")

	# Ramener la grille à 0 × 0 : la région redevient une plaine ouverte, sans case à peindre.
	_verifier(ecran.redimensionner(0, 0), "On peut retirer la grille")
	_verifier(not region.est_bornee(), "La région redevient une plaine ouverte")
	_verifier(not ecran.peindre(Vector2i(0, 0), 0), "Une région sans grille n'offre plus de case à peindre")
	_verifier(not ecran.effacer_case(Vector2i(0, 0)), "…ni à effacer")

	# La largeur et la hauteur passent aussi par le champ : la grille se retaille de la même façon.
	_verifier(ecran.modifier_le_champ("largeur_grille", 3), "La largeur s'écrit par le champ")
	_verifier(ecran.modifier_le_champ("hauteur_grille", 2), "La hauteur s'écrit par le champ")
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit la grille retaillée")
	var relue := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(relue != null, "La fiche enregistrée se relit")
	if relue != null:
		_egal(relue.largeur_grille, 3, "Le fichier relu garde la largeur")
		_egal(relue.hauteur_grille, 2, "…et la hauteur")
		_verifier(relue.biomes_cases.has(Vector2i(0, 0)), "…avec les cases qui tenaient dans la grille")
		_verifier(not relue.biomes_cases.has(Vector2i(4, 3)), "…sans celles qui en dépassaient")

	ecran.free()
	_fin("Redimensionner la grille garde ce qui rentre et signale ce qui dépasse")


## Vrai si l'un des avertissements contient `extrait`.
func _contient_avertissement(liste: Array[String], extrait: String) -> bool:
	for message in liste:
		if message.contains(extrait):
			return true
	return false


## ==============================================================================
## 9. PLACER UN LIEU SUR LA CARTE
## ==============================================================================

func test_placer_un_lieu_sur_la_carte() -> void:
	_debut("Placer un lieu sur la carte et l'enregistrer")

	# Deux lieux d'essai : l'un dans son propre .tres (comme Resources/Sites/<id>.tres), l'autre intégré à la région.
	var chemin_lieu := DOSSIER_DES_ESSAIS.path_join("lieu_externe.tres")
	var chemin_lieu_ajoute := DOSSIER_DES_ESSAIS.path_join("lieu_ajoute.tres")
	var region := _region_d_essai()
	var lieu_externe := _un_lieu("lieu_externe", "Lieu externe", Vector2i(4, 3), chemin_lieu)
	var lieu_integre := _un_lieu("lieu_integre", "Lieu intégré", Vector2i(0, 0))
	var lieux: Array[FicheSite] = [lieu_externe, lieu_integre]
	region.sites = lieux

	var ecran := _monter_l_ecran(region)
	region = ecran.region()
	var canevas := ecran.canevas()
	lieu_externe = region.get_site("lieu_externe")
	_verifier(lieu_externe != null, "Le lieu externe est dans la région relue")
	if lieu_externe != null:
		_egal(lieu_externe.resource_path, chemin_lieu, "…et il pointe sur son propre .tres")
		_egal(lieu_externe.case_carte, Vector2i(4, 3), "Le lieu externe part de sa case")
	else:
		ecran.free()
		_fin("Placer un lieu sur la carte et l'enregistrer")
		return

	# La section des lieux est montée.
	for nom in ["ListeLieux", "MenuAjouterLieu", "AideLieu", "Lieu_0", "Lieu_1"]:
		_verifier(ecran.find_child(nom, true, false) != null, "La section des lieux montre %s" % nom)

	# Choisir un lieu n'écrit rien tant qu'on ne clique pas sur la carte.
	_verifier(ecran.choisir_lieu(lieu_externe), "On choisit le lieu externe")
	_egal(ecran.lieu_choisi(), lieu_externe, "…il est le lieu choisi")
	_egal(canevas.lieu_choisi, lieu_externe, "…le canevas le sait (anneau doré)")
	_verifier(not ecran.est_modifie(), "Choisir un lieu ne modifie pas la fiche")
	_verifier(not ecran.choisir_lieu(FicheSite.new()), "Un lieu étranger à la région n'est pas choisi")

	# Un clic gauche sur le canevas pose le lieu sur la case — et ne peint PAS de terrain au passage.
	_verifier(not region.biomes_cases.has(Vector2i(2, 2)), "La case (2, 2) n'a pas de biome avant le clic")
	canevas.case_cliquee.emit(Vector2i(2, 2), MOUSE_BUTTON_LEFT)
	_egal(lieu_externe.case_carte, Vector2i(2, 2), "Le clic gauche pose le lieu choisi sur la case")
	_verifier(region.get_site("lieu_externe").case_carte == Vector2i(2, 2), "…ce que lit FicheRegion.get_site")
	_verifier(ecran.est_modifie(), "Poser un lieu marque la fiche comme modifiée")
	_verifier(not region.biomes_cases.has(Vector2i(2, 2)),
		"…et la case n'a pas reçu de biome : le clic place le lieu, il ne peint pas")
	_verifier(not ecran.placer_le_lieu(Vector2i(9, 9)), "Hors grille, le lieu ne bouge pas")
	_egal(lieu_externe.case_carte, Vector2i(2, 2), "…il reste sur sa case")
	_verifier(not ecran.placer_le_lieu(Vector2i(2, 2)), "Re-poser le lieu sur sa case ne change rien")

	# Le clic droit annule le placement sans gommer le terrain de la case cliquée.
	_verifier(region.biomes_cases.has(Vector2i(1, 1)), "La case (1, 1) porte un biome avant le clic droit")
	canevas.case_cliquee.emit(Vector2i(1, 1), MOUSE_BUTTON_RIGHT)
	_egal(ecran.lieu_choisi(), null, "Le clic droit annule le placement du lieu")
	_egal(canevas.lieu_choisi, null, "…le canevas n'encadre plus personne")
	_verifier(region.biomes_cases.has(Vector2i(1, 1)), "…et le terrain de la case (1, 1) n'a pas été effacé")
	_egal(lieu_externe.case_carte, Vector2i(2, 2), "Le lieu annulé reste sur sa case")

	# Hors mode lieu, le clic gauche repeint normalement.
	ecran.choisir_brosse(0)
	canevas.case_cliquee.emit(Vector2i(2, 2), MOUSE_BUTTON_LEFT)
	_egal(region.biomes_cases.get(Vector2i(2, 2), -1), 0, "Sans lieu choisi, le clic gauche peint le biome")
	_egal(lieu_externe.case_carte, Vector2i(2, 2), "…et ne déplace plus le lieu")

	# Choisir un lieu met la brosse de côté ; choisir un terrain annule le placement.
	_verifier(ecran.choisir_lieu(lieu_externe), "On choisit de nouveau le lieu")
	ecran.choisir_brosse(1)
	_egal(ecran.lieu_choisi(), null, "Choisir un terrain annule le placement du lieu")
	_egal(ecran.brosse(), 1, "…et la brosse est le terrain choisi")

	# Poser le lieu intégré, et en ajouter un du catalogue d'essai.
	var lieu_integre_lu := region.get_site("lieu_integre")
	_verifier(lieu_integre_lu != null, "Le lieu intégré est dans la région")
	if lieu_integre_lu != null:
		_verifier(ecran.placer_le_lieu(Vector2i(3, 2), lieu_integre_lu), "On pose le lieu intégré par placer_le_lieu")
		_egal(lieu_integre_lu.case_carte, Vector2i(3, 2), "…à sa nouvelle case")
	var lieu_ajoute := _un_lieu("lieu_ajoute", "Lieu ajouté", Vector2i(1, 3), chemin_lieu_ajoute)
	_verifier(ecran.ajouter_un_lieu(lieu_ajoute), "Ajouter un lieu à la région rend vrai")
	_verifier(region.sites.has(lieu_ajoute), "…et il est déclaré par la région")
	_verifier(not ecran.ajouter_un_lieu(lieu_ajoute), "Ajouter deux fois le même lieu ne le duplique pas")
	_verifier(ecran.find_child("Lieu_2", true, false) != null, "La liste montre le lieu ajouté")
	_verifier(ecran.choisir_lieu(lieu_ajoute), "On choisit le lieu ajouté pour le placer")
	_verifier(ecran.placer_le_lieu(Vector2i(4, 1)), "…et on le pose sur la carte")

	# RIEN N'EST ENCORE ÉCRIT SUR LE DISQUE (ni la région, ni le .tres du lieu déplacé).
	var lieu_avant := ResourceLoader.load(chemin_lieu, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheSite
	_verifier(lieu_avant != null, "Le lieu externe se relit avant l'enregistrement")
	if lieu_avant != null:
		_egal(lieu_avant.case_carte, Vector2i(4, 3), "Sans « Enregistrer », le .tres du lieu garde son ancienne case")

	# « Enregistrer » écrit la région ET le .tres de chaque lieu déplacé.
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit la région et ses lieux déplacés")
	_verifier(not ecran.est_modifie(), "…et la fiche n'est plus modifiée")
	var lieu_relu := ResourceLoader.load(chemin_lieu, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheSite
	_verifier(lieu_relu != null, "Le .tres du lieu déplacé se relit")
	if lieu_relu != null:
		_egal(lieu_relu.case_carte, Vector2i(2, 2), "Le fichier du lieu porte sa nouvelle case")
	var region_relue := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(region_relue != null, "La région enregistrée se relit")
	if region_relue != null:
		_egal(region_relue.sites.size(), 3, "La région relue déclare les trois lieux")
		var ajoute_relu := region_relue.get_site("lieu_ajoute")
		_verifier(ajoute_relu != null, "…dont le lieu ajouté")
		if ajoute_relu != null:
			_egal(ajoute_relu.case_carte, Vector2i(4, 1), "…à la case où on l'a posé")
		var integre_relu := region_relue.get_site("lieu_integre")
		_verifier(integre_relu != null, "…et le lieu intégré (enregistré avec la région)")
		if integre_relu != null:
			_egal(integre_relu.case_carte, Vector2i(3, 2), "…à sa nouvelle case")

	ecran.free()
	_fin("Placer un lieu sur la carte et l'enregistrer")


## Un lieu d'essai ; avec un chemin, il vit dans son propre .tres (comme un lieu du catalogue), sinon il reste
## intégré à la région d'essai.
func _un_lieu(id: String, nom: String, case_carte: Vector2i, chemin: String = "") -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = nom
	site.case_carte = case_carte
	if chemin.is_empty():
		return site
	_egal(ResourceSaver.save(site, chemin), OK, "Le lieu d'essai s'écrit dans le dossier d'essai")
	return load(chemin) as FicheSite


## ==============================================================================
## 10. LE ZOOM DE LA CARTE (MOLETTE ET BOUTONS, COMME LE MAP_CREATOR)
## ==============================================================================

func test_le_zoom_se_regle_a_la_molette_et_aux_boutons() -> void:
	_debut("Le zoom de la carte se règle à la molette et aux boutons")

	var ecran := _monter_l_ecran()
	var canevas := ecran.canevas()
	for nom in ["LigneZoom", "BtnZoomMoins", "BtnZoomPlus"]:
		_verifier(ecran.find_child(nom, true, false) != null, "L'éditeur montre %s" % nom)

	# Les bornes sont celles du map_creator : impossible de perdre la carte hors de l'écran.
	ecran.regler_le_zoom(EditeurDeRegion.ZOOM_MAX + 500)
	_egal(ecran.zoom(), EditeurDeRegion.ZOOM_MAX, "Le zoom est plafonné à ZOOM_MAX")
	var dessin_grand: Vector2 = canevas.taille_du_dessin()
	_egal(int(canevas.taille_case), EditeurDeRegion.ZOOM_MAX, "…et le canevas reçoit ce zoom")
	ecran.regler_le_zoom(EditeurDeRegion.ZOOM_MIN - 500)
	_egal(ecran.zoom(), EditeurDeRegion.ZOOM_MIN, "Le zoom est plancher à ZOOM_MIN")
	var dessin_petit: Vector2 = canevas.taille_du_dessin()
	_verifier(dessin_grand.x > dessin_petit.x and dessin_grand.y > dessin_petit.y,
		"Agrandir le zoom agrandit le dessin demandé par le canevas")

	# La molette du canevas fait le même geste (signal émis par la grille, branché par l'éditeur).
	ecran.regler_le_zoom(40)
	canevas.molette.emit(1)
	_verifier(ecran.zoom() > 40, "La molette vers le haut grossit la carte")
	ecran.regler_le_zoom(40)
	canevas.molette.emit(-1)
	_verifier(ecran.zoom() < 40, "La molette vers le bas rétrécit la carte")

	# Les boutons aussi.
	ecran.regler_le_zoom(40)
	var btn_plus := ecran.find_child("BtnZoomPlus", true, false) as Button
	var btn_moins := ecran.find_child("BtnZoomMoins", true, false) as Button
	if btn_plus != null and btn_moins != null:
		btn_plus.pressed.emit()
		_egal(ecran.zoom(), 40 + EditeurDeRegion.ZOOM_PAS, "« Zoom + » ajoute ZOOM_PAS")
		btn_moins.pressed.emit()
		_egal(ecran.zoom(), 40, "« Zoom − » retire ZOOM_PAS")

	# Au zoom réglé, un clic sur le centre d'une case tombe toujours sur cette case (mêmes calculs que le jeu).
	ecran.regler_le_zoom(52)
	var region := ecran.region()
	for case_visee in [Vector2i(0, 0), Vector2i(2, 2), Vector2i(region.largeur_grille - 1, region.hauteur_grille - 1)]:
		var centre: Vector2 = canevas.coord_vers_centre(case_visee)
		_egal(canevas.position_vers_coord(centre), case_visee,
			"Au zoom 52, le centre de %s retombe sur elle" % str(case_visee))

	ecran.free()
	_fin("Le zoom de la carte se règle à la molette et aux boutons")


func test_deplacer_la_carte_au_bouton_du_milieu() -> void:
	_debut("Déplacer la carte agrandie au bouton du milieu")
	var grande := _region_d_essai()
	grande.largeur_grille = 40
	grande.hauteur_grille = 40
	var ecran := _monter_l_ecran(grande)
	var canevas := ecran.canevas()
	var defilement := ecran.find_child("DefilementCarte", true, false) as ScrollContainer
	_verifier(defilement != null, "Le canevas vit dans un conteneur à défilement")
	if defilement == null or canevas == null:
		ecran.free()
		_fin("Déplacer la carte agrandie au bouton du milieu")
		return
	ecran.regler_le_zoom(EditeurDeRegion.ZOOM_MAX)
	await get_tree().process_frame
	await get_tree().process_frame
	_verifier(
		canevas.size.x > defilement.size.x or canevas.size.y > defilement.size.y,
		"Au zoom maximal, la carte déborde de la fenêtre"
	)
	var avant_h := defilement.scroll_horizontal
	var avant_v := defilement.scroll_vertical
	var appui := InputEventMouseButton.new()
	appui.button_index = MOUSE_BUTTON_MIDDLE
	appui.pressed = true
	appui.position = Vector2(120, 120)
	canevas._gui_input(appui)
	var glisser := InputEventMouseMotion.new()
	glisser.position = Vector2(60, 80)
	glisser.relative = Vector2(-60, -40)
	canevas._gui_input(glisser)
	_egal(defilement.scroll_horizontal, avant_h + 60, "Glisser vers la gauche fait défiler vers la droite")
	_egal(defilement.scroll_vertical, avant_v + 40, "Glisser vers le haut fait défiler vers le bas")
	var relache := InputEventMouseButton.new()
	relache.button_index = MOUSE_BUTTON_MIDDLE
	relache.pressed = false
	relache.position = Vector2(60, 80)
	canevas._gui_input(relache)
	var apres_h := defilement.scroll_horizontal
	var apres_v := defilement.scroll_vertical
	var apres := InputEventMouseMotion.new()
	apres.position = Vector2(20, 40)
	apres.relative = Vector2(-40, -40)
	canevas._gui_input(apres)
	_egal(defilement.scroll_horizontal, apres_h, "Bouton relâché, la carte ne glisse plus (horizontal)")
	_egal(defilement.scroll_vertical, apres_v, "Bouton relâché, la carte ne glisse plus (vertical)")
	ecran.free()
	_fin("Déplacer la carte agrandie au bouton du milieu")


## ==============================================================================
## 11. LES ZONES DE VOYAGE SE PEIGNENT ET S'ÉDITENT COMME LES ZONES DU MAP_CREATOR
## ==============================================================================

func test_peindre_et_editer_les_zones_de_voyage() -> void:
	_debut("Peindre et éditer les zones de voyage")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	var canevas := ecran.canevas()
	for nom in ["ListeZones", "BtnZoneNeuve", "AideZone"]:
		_verifier(ecran.find_child(nom, true, false) != null, "La section des zones montre %s" % nom)
	_egal(ecran.zone_choisie(), -1, "Aucune zone n'est armée à l'ouverture")

	# Ajouter une zone : elle est déclarée par la région, armée, et la fiche est marquée modifiée.
	var index := ecran.ajouter_une_zone("bois_d_essai", "Les bois d'essai")
	_egal(index, 0, "La première zone prend l'index 0")
	_egal(region.zones.size(), 1, "La zone est déclarée par FicheRegion.zones")
	var zone := region.zones[0]
	_egal(zone.id, "bois_d_essai", "…avec son identifiant")
	_egal(zone.nom, "Les bois d'essai", "…et son nom")
	_egal(ecran.zone_choisie(), 0, "La zone neuve est armée pour la peinture")
	_verifier(ecran.est_modifie(), "Ajouter une zone marque la fiche comme modifiée")
	_verifier(ecran.find_child("BoutonZone_0", true, false) != null, "La liste montre la brosse de la zone")
	_verifier(ecran.find_child("ChampZoneId_0", true, false) != null, "…son champ d'identifiant")
	_verifier(ecran.find_child("ChampZoneNom_0", true, false) != null, "…son champ de nom")
	_verifier(ecran.find_child("SpinZoneChance_0", true, false) != null, "…son curseur de chance")

	# Le clic gauche peint la zone — SANS TOUCHER AU BIOME. Le clic droit l'efface.
	var dans_la_zone := Vector2i(2, 1)
	_verifier(not region.biomes_cases.has(dans_la_zone), "La case (2, 1) n'a pas de biome au départ")
	canevas.case_cliquee.emit(dans_la_zone, MOUSE_BUTTON_LEFT)
	_egal(region.zones_cases.get(dans_la_zone, -1), 0, "Le clic gauche écrit l'index de la zone armée")
	_egal(region.get_zone(dans_la_zone), zone, "…ce que le jeu lit par FicheRegion.get_zone")
	_verifier(not region.biomes_cases.has(dans_la_zone),
		"…et le biome de la case n'a pas été touché")
	_verifier(not ecran.peindre_zone(dans_la_zone, 0), "Repeindre la même zone ne change rien")
	_verifier(ecran.peindre_zone(dans_la_zone, 0) == false, "…toujours rien")

	# La zone armée se retire d'un clic sur son bouton (ou en choisissant un terrain).
	ecran.choisir_brosse(0)
	_egal(ecran.zone_choisie(), -1, "Choisir un terrain désarme la zone")
	_verifier(ecran.choisir_zone(0), "On réarme la zone")
	canevas.case_cliquee.emit(dans_la_zone, MOUSE_BUTTON_RIGHT)
	_verifier(not region.zones_cases.has(dans_la_zone), "Le clic droit efface la zone de la case")
	_verifier(not region.biomes_cases.has(dans_la_zone), "…et le biome reste intact")
	_egal(ecran.zone_choisie(), 0, "…la zone reste armée après le clic droit")

	# Éditer les champs d'une zone (nom, identifiant, chance bornée).
	_verifier(ecran.modifier_la_zone(0, "nom", "Les bois renommés"), "Le nom de la zone s'édite")
	_egal(zone.nom, "Les bois renommés", "…et s'écrit sur la FicheZoneDeVoyage")
	_verifier(ecran.modifier_la_zone(0, "id", "bois_renomme"), "L'identifiant de la zone s'édite")
	_egal(zone.id, "bois_renomme", "…sur la fiche")
	_verifier(ecran.modifier_la_zone(0, "chance_evenement_par_heure", 150), "La chance s'édite")
	_egal(zone.chance_evenement_par_heure, EditeurDeRegion.CHANCE_DE_ZONE_MAX,
		"…et reste plafonnée à CHANCE_DE_ZONE_MAX")
	_verifier(ecran.modifier_la_zone(0, "chance_evenement_par_heure", -20), "On peut la remettre en négatif")
	_egal(zone.chance_evenement_par_heure, EditeurDeRegion.CHANCE_DE_ZONE_MIN,
		"…plancher à CHANCE_DE_ZONE_MIN (la région décide)")
	_verifier(not ecran.modifier_la_zone(0, "propriete_inconnue", 1), "Un champ inconnu de zone est refusé")

	# Une deuxième zone : retirer la première fait glisser sa voisine d'un cran, et ses cases avec.
	_verifier(ecran.peindre_zone(Vector2i(1, 1), 0), "On peint une case de la zone 0")
	var index2 := ecran.ajouter_une_zone("foret_d_essai", "La forêt")
	_egal(index2, 1, "La deuxième zone prend l'index 1")
	var zone2 := region.zones[1]
	_egal(ecran.zone_choisie(), 1, "La zone neuve est armée")
	var case_zone2 := Vector2i(3, 2)
	_verifier(ecran.peindre_zone(case_zone2), "On peint une case de la zone 1")
	_egal(region.zones_cases.get(case_zone2, -1), 1, "…avec l'index 1")
	_verifier(ecran.retirer_la_zone(0), "Retirer la zone 0 rend vrai")
	_egal(region.zones.size(), 1, "Il reste une seule zone")
	_egal(region.zones[0], zone2, "…qui est l'ancienne zone 1")
	_verifier(not region.zones_cases.has(Vector2i(1, 1)), "Les cases de la zone retirée redeviennent sans zone")
	_egal(region.zones_cases.get(case_zone2, -1), 0, "Les cases de la voisine suivent le glissement d'index")
	_egal(ecran.zone_choisie(), 0, "La zone armée suit aussi le glissement")
	_verifier(ecran.retirer_la_zone(0), "On retire la dernière zone")
	_egal(region.zones.size(), 0, "…la région n'a plus de zone")
	_verifier(region.zones_cases.is_empty(), "…ni de case peinte de zone")
	_egal(ecran.zone_choisie(), -1, "Plus aucune zone n'est armée")
	_verifier(not ecran.retirer_la_zone(0), "Retirer une zone inexistante ne change rien")

	# Enregistrement : les zones et leurs cases se relisent sur le disque.
	ecran.ajouter_une_zone("zone_enregistree", "Zone enregistrée")
	ecran.modifier_la_zone(0, "chance_evenement_par_heure", 42)
	_verifier(ecran.peindre_zone(Vector2i(0, 3), 0), "On peint une case de la zone enregistrée")
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit la région avec ses zones")
	var relue := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(relue != null, "La région enregistrée se relit")
	if relue != null:
		_egal(relue.zones.size(), 1, "La région relue garde sa zone")
		if not relue.zones.is_empty():
			_egal(relue.zones[0].id, "zone_enregistree", "…son identifiant")
			_egal(relue.zones[0].nom, "Zone enregistrée", "…son nom")
			_egal(relue.zones[0].chance_evenement_par_heure, 42, "…sa chance propre")
		_egal(relue.zones_cases.get(Vector2i(0, 3), -1), 0, "…et sa case peinte")

	ecran.free()
	_fin("Peindre et éditer les zones de voyage")


## ==============================================================================
## 12. LES PORTES VERS D'AUTRES RÉGIONS S'ÉDITENT ET SE PLACENT SUR LA CARTE
## ==============================================================================

func test_editer_et_placer_les_portes_vers_d_autres_regions() -> void:
	_debut("Éditer et placer les portes vers d'autre régions")

	var ecran := _monter_l_ecran()
	var region := ecran.region()
	var canevas := ecran.canevas()
	# Une région voisine dans le MÊME dossier d'essai, avec un lieu d'arrivée — jamais le catalogue réel.
	var voisine := FicheRegion.new()
	voisine.id = "region_voisine"
	voisine.nom = "Région voisine"
	var site_voisin := FicheSite.new()
	site_voisin.id = "ville_voisine"
	site_voisin.nom = "Ville voisine"
	site_voisin.case_carte = Vector2i(0, 0)
	var sites_voisins: Array[FicheSite] = [site_voisin]
	voisine.sites = sites_voisins
	var porte_voisine := LiaisonRegion.new()
	porte_voisine.id = "porte_voisine"
	porte_voisine.nom = "Porte voisine"
	var portes_voisines: Array[LiaisonRegion] = [porte_voisine]
	voisine.liaisons = portes_voisines
	_egal(ResourceSaver.save(voisine, DOSSIER_DES_ESSAIS.path_join("region_voisine.tres")), OK,
		"La région voisine d'essai s'écrit dans le dossier d'essai")

	for nom in ["ListeLiaisons", "BtnLiaisonNeuve", "AideLiaison"]:
		_verifier(ecran.find_child(nom, true, false) != null, "La section des portes montre %s" % nom)
	_egal(ecran.liaison_choisie(), null, "Aucune porte n'est armée à l'ouverture")

	# Ajouter une porte : elle est déclarée, armée pour poser sa case de départ, la fiche est modifiée.
	var index := ecran.ajouter_une_liaison("porte_d_essai", "Porte d'essai")
	_egal(index, 0, "La première porte prend l'index 0")
	_egal(region.liaisons.size(), 1, "La porte est déclarée par FicheRegion.liaisons")
	var porte := region.liaisons[0]
	_egal(porte.id, "porte_d_essai", "…avec son identifiant")
	_egal(porte.nom, "Porte d'essai", "…et son nom")
	_egal(ecran.liaison_choisie(), porte, "La porte neuve est armée pour le placement")
	_verifier(ecran.est_modifie(), "Ajouter une porte marque la fiche comme modifiée")
	for nom in ["BoutonLiaison_0", "ChampLiaisonId_0", "ChampLiaisonNom_0",
			"MenuLiaisonRegion_0", "MenuLiaisonSite_0", "MenuLiaisonPorte_0", "SpinLiaisonHeures_0"]:
		_verifier(ecran.find_child(nom, true, false) != null, "La ligne de porte montre %s" % nom)

	# Un identifiant vide et une cible vide sont signalés, puis disparaissent quand on les remplit.
	ecran.modifier_la_liaison(0, "region_cible", "")
	_verifier(_contient_avertissement(ecran.avertissements(), "inconnue"),
		"Une porte sans région d'arrivée est signalée")
	_verifier(ecran.modifier_la_liaison(0, "region_cible", "region_voisine"),
		"On choisit la région d'arrivée dans le dossier")
	_egal(porte.region_cible, "region_voisine", "…écrite sur la LiaisonRegion")
	_egal(porte.site_arrivee, "", "Changer de région laisse le lieu d'arrivée vide")
	_verifier(not _contient_avertissement(ecran.avertissements(), "inconnue"),
		"Une région d'arrivée connue n'est plus signalée")
	_verifier(ecran.modifier_la_liaison(0, "site_arrivee", "ville_voisine"),
		"On choisit le lieu d'arrivée parmi les lieux de la région visée")
	_egal(porte.site_arrivee, "ville_voisine", "…écrit sur la LiaisonRegion")

	# Une autre porte de la région visée peut servir de destination : elle efface le lieu d'arrivée.
	var menu_porte := ecran.find_child("MenuLiaisonPorte_0", true, false) as OptionButton
	_verifier(menu_porte != null, "La ligne de porte montre le menu de la porte d'arrivée")
	var rang_porte := -1
	if menu_porte != null:
		for i in range(menu_porte.item_count):
			if str(menu_porte.get_item_metadata(i)) == "porte_voisine":
				rang_porte = i
	_verifier(rang_porte >= 0, "Le menu des portes propose les portes de la région visée")
	if rang_porte >= 0 and menu_porte != null:
		menu_porte.select(rang_porte)
		menu_porte.item_selected.emit(rang_porte)
	_egal(porte.porte_arrivee, "porte_voisine", "Choisir une porte d'arrivée l'écrit sur la LiaisonRegion")
	_egal(porte.site_arrivee, "", "…et efface le lieu d'arrivée")
	ecran.modifier_la_liaison(0, "porte_arrivee", "porte_inconnue")
	_verifier(_contient_avertissement(ecran.avertissements(), "porte d'arrivée inconnue"),
		"Une porte d'arrivée absente de la région visée est signalée")
	ecran.modifier_la_liaison(0, "porte_arrivee", "porte_voisine")
	_verifier(not _contient_avertissement(ecran.avertissements(), "porte d'arrivée inconnue"),
		"…et le reproche tombe quand la porte existe")
	ecran.modifier_la_liaison(0, "site_arrivee", "ville_voisine")
	_egal(porte.porte_arrivee, "", "Choisir un lieu d'arrivée efface la porte d'arrivée")
	ecran.modifier_la_liaison(0, "porte_arrivee", "porte_voisine")

	_verifier(ecran.modifier_la_liaison(0, "heures", 6.5), "On règle les heures de traversée")
	_egal(porte.heures, 6.5, "…écrites sur la LiaisonRegion")
	ecran.modifier_la_liaison(0, "heures", 999.0)
	_egal(porte.heures, 240.0, "Les heures restent bornées")
	ecran.modifier_la_liaison(0, "heures", 6.5)

	# Un lieu d'arrivée inconnu est signalé quand on change de région vers une région qui ne l'a pas.
	var autre_voisine := FicheRegion.new()
	autre_voisine.id = "autre_voisine"
	autre_voisine.nom = "Autre voisine"
	_egal(ResourceSaver.save(autre_voisine, DOSSIER_DES_ESSAIS.path_join("autre_voisine.tres")), OK,
		"Une seconde région voisine sans lieu d'essai s'écrit")
	ecran.modifier_la_liaison(0, "region_cible", "autre_voisine")
	_egal(porte.region_cible, "autre_voisine", "Changer de région met la cible à jour")
	_egal(porte.site_arrivee, "", "…et efface un lieu d'arrivée qui n'appartient plus à la cible")
	_egal(porte.porte_arrivee, "", "…ainsi qu'une porte d'arrivée absente de la nouvelle cible")
	ecran.modifier_la_liaison(0, "region_cible", "region_voisine")
	ecran.modifier_la_liaison(0, "site_arrivee", "ville_voisine")
	ecran.modifier_la_liaison(0, "porte_arrivee", "porte_voisine")

	# La porte armée pose sa case de départ au clic gauche ; le clic droit annule sans effacer le biome.
	_verifier(region.biomes_cases.has(Vector2i(1, 1)), "La case (1, 1) porte un biome avant le clic droit")
	canevas.case_cliquee.emit(Vector2i(3, 2), MOUSE_BUTTON_LEFT)
	_egal(porte.case_depart, Vector2i(3, 2), "Le clic gauche pose la case de départ de la porte armée")
	_verifier(region.biomes_cases.has(Vector2i(3, 2)) == false,
		"…sur une case sans biome, le biome n'est pas touché")
	canevas.case_cliquee.emit(Vector2i(1, 1), MOUSE_BUTTON_RIGHT)
	_egal(ecran.liaison_choisie(), null, "Le clic droit annule le placement de la porte")
	_egal(canevas.liaison_choisie, null, "…le canevas ne l'encadre plus")
	_verifier(region.biomes_cases.has(Vector2i(1, 1)),
		"…et le biome de la case (1, 1) n'a pas été effacé")
	_verifier(not ecran.placer_la_liaison(Vector2i(9, 9), porte), "Hors grille, la porte ne bouge pas")
	_egal(porte.case_depart, Vector2i(3, 2), "…elle reste sur sa case")
	_verifier(not ecran.placer_la_liaison(Vector2i(3, 2), porte),
		"Re-poser la porte sur sa case ne change rien")

	# Une deuxième porte, puis retirer la première : la liste suit.
	var index2 := ecran.ajouter_une_liaison("porte_2", "Deuxième porte")
	_egal(index2, 1, "La deuxième porte prend l'index 1")
	var porte2 := region.liaisons[1]
	_egal(ecran.liaison_choisie(), porte2, "La porte neuve est armée")
	_verifier(ecran.retirer_la_liaison(0), "Retirer la première porte rend vrai")
	_egal(region.liaisons.size(), 1, "Il reste une porte")
	_egal(region.liaisons[0], porte2, "…la deuxième")
	_egal(ecran.liaison_choisie(), porte2, "La porte armée reste la bonne")
	_verifier(not ecran.retirer_la_liaison(1), "Retirer un index hors liste ne change rien")

	# Enregistrement : la porte et ses champs se relisent sur le disque.
	ecran.modifier_la_liaison(0, "region_cible", "region_voisine")
	ecran.modifier_la_liaison(0, "porte_arrivee", "porte_voisine")
	ecran.modifier_la_liaison(0, "heures", 4.5)
	_verifier(ecran.placer_la_liaison(Vector2i(2, 3), porte2), "On pose la porte restante")
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit la région avec ses portes")
	var relue := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRegion
	_verifier(relue != null, "La région enregistrée se relit")
	if relue != null:
		_egal(relue.liaisons.size(), 1, "La région relue garde sa porte")
		if not relue.liaisons.is_empty():
			var porte_relue := relue.liaisons[0]
			_egal(porte_relue.id, "porte_2", "…son identifiant")
			_egal(porte_relue.nom, "Deuxième porte", "…son nom")
			_egal(porte_relue.region_cible, "region_voisine", "…sa région d'arrivée")
			_egal(porte_relue.porte_arrivee, "porte_voisine", "…sa porte d'arrivée")
			_egal(porte_relue.site_arrivee, "", "…et pas de lieu d'arrivée")
			_egal(porte_relue.heures, 4.5, "…ses heures")
			_egal(porte_relue.case_depart, Vector2i(2, 3), "…sa case de départ")

	ecran.free()
	_fin("Éditer et placer les portes vers d'autre régions")
