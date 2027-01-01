extends Node

## ⭐⭐⭐ LE TERRAIN D'UN COMBAT TACTIQUE (13 déc. 2026) : la ressource qui porte à la fois le fond et la
## grille, le catalogue qui lit le dossier, et LA RÈGLE qui dit quel terrain sert à quel lieu.
##
## C'est la réponse de l'auteur à la question « d'où vient la grille ? » : « une ressource de terrain, avec un
## défaut ». Ce fichier éprouve les deux moitiés de cette réponse — la ressource qui devient un plateau, et le
## défaut qui rattrape tout ce qui n'est pas déclaré.
##
## ⚠️⚠️ CE FICHIER FABRIQUE SON PROPRE CATALOGUE (voir `TerrainsDeCombat.dossier`, redirectible comme celui
## des affixes et des régions) : il n'a besoin d'aucun terrain du jeu, il n'en modifie aucun, et tout ce
## qu'il écrit va dans `user://sauvegardes_test` — jamais dans le projet.
## ⚠️ AUCUNE VALEUR N'EST RECOPIÉE : la taille d'arène et le prix d'une case se LISENT (GameConstants,
## PlateauTactique.COUT_PAR_DEFAUT), et les attentes en découlent.

const DOSSIER_DU_TEST: String = "user://sauvegardes_test/terrains_du_test"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_ecrire_le_catalogue()
	TerrainsDeCombat.dossier = DOSSIER_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	TerrainsDeCombat.dossier = TerrainsDeCombat.DOSSIER_TERRAINS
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


## Vide le dossier d'essai de ses fichiers ET de ses sous-dossiers : ce dossier n'appartient qu'à cette suite.
func _vider_le_dossier(dossier: String) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute(dossier.path_join(fichier))
	for sous_dossier in DirAccess.get_directories_at(dossier):
		var chemin_sous := dossier.path_join(sous_dossier)
		_vider_le_dossier(chemin_sous)
		DirAccess.remove_absolute(chemin_sous)


## Le catalogue du test : un terrain à la racine, un terrain dans un SOUS-DOSSIER, et des fichiers qui n'en sont pas.
func _ecrire_le_catalogue() -> void:
	_vider_le_dossier(DOSSIER_DU_TEST)
	DirAccess.make_dir_recursive_absolute(DOSSIER_DU_TEST)

	var cavernes := FicheTerrainCombat.new()
	cavernes.id = "cavernes"
	cavernes.nom = "Cavernes"
	cavernes.largeur = 9
	cavernes.hauteur = 5
	cavernes.murs.append(Vector2i(4, 0))
	cavernes.murs.append(Vector2i(4, 1))
	cavernes.couts[Vector2i(0, 4)] = 3
	_egal(
		ResourceSaver.save(cavernes, DOSSIER_DU_TEST.path_join("cavernes.tres")),
		OK,
		"Le terrain du test s'écrit dans le dossier du test"
	)

	# ⭐ UN TERRAIN DANS UN SOUS-DOSSIER : l'auteur range ses terrains de combat par mode (Strategiques/, Tactiques/) —
	# le catalogue descend le chercher, comme l'éditeur.
	var sous_dossier := DOSSIER_DU_TEST.path_join("SousDossier")
	DirAccess.make_dir_recursive_absolute(sous_dossier)
	var gouffre := FicheTerrainCombat.new()
	gouffre.id = "gouffre"
	gouffre.nom = "Gouffre"
	_egal(
		ResourceSaver.save(gouffre, sous_dossier.path_join("gouffre.tres")),
		OK,
		"Le terrain rangé dans un sous-dossier s'écrit dans le dossier du test"
	)

	# ⚠️ UN FICHIER QUI N'EST PAS UN TERRAIN, POSÉ LÀ (à la racine ET dans le sous-dossier) : le catalogue doit
	# l'ignorer sans crier — c'est la défense contre un essai égaré ou une ressource mal rangée, et sans elle toute
	# la liste sauterait.
	_egal(
		ResourceSaver.save(FicheTresor.new(), DOSSIER_DU_TEST.path_join("pas_un_terrain.tres")),
		OK,
		"Un fichier étranger au catalogue s'écrit à côté"
	)
	_egal(
		ResourceSaver.save(FicheTresor.new(), sous_dossier.path_join("pas_un_terrain_non_plus.tres")),
		OK,
		"Un fichier étranger s'écrit aussi dans le sous-dossier"
	)


## ==============================================================================
## 1. UN TERRAIN DEVIENT UN PLATEAU
## ==============================================================================

func test_un_terrain_devient_un_plateau() -> void:
	_debut("Un terrain donne un plateau à ses dimensions, avec ses murs et ses prix")

	var terrain := FicheTerrainCombat.new()
	terrain.id = "salle_aux_piliers"
	terrain.largeur = 9
	terrain.hauteur = 5
	terrain.murs.append(Vector2i(4, 0))
	terrain.murs.append(Vector2i(4, 1))
	terrain.couts[Vector2i(0, 4)] = 3

	var plateau := terrain.creer_plateau()
	_egal(plateau.largeur, 9, "Le plateau a la largeur du terrain")
	_egal(plateau.hauteur, 5, "…et sa hauteur")
	_verifier(plateau.est_obstacle(Vector2i(4, 0)), "Un mur du terrain est un mur du plateau")
	_verifier(plateau.est_obstacle(Vector2i(4, 1)), "…et le second aussi")
	_verifier(not plateau.est_obstacle(Vector2i(4, 2)), "Une case que le terrain ne déclare pas reste libre")
	_egal(plateau.cout_de(Vector2i(0, 4)), 3, "Un terrain difficile du terrain coûte le prix qu'il annonce")
	_egal(
		plateau.cout_de(Vector2i(1, 4)),
		PlateauTactique.COUT_PAR_DEFAUT,
		"…et une case muette se traverse normalement"
	)

	# ⭐ C'EST BIEN LE MÊME PLATEAU QUE CELUI MONTÉ À LA MAIN : il se parcourt, et le prix se paie en chemin.
	_verifier(
		not plateau.chemin_vers(Vector2i(0, 0), Vector2i(8, 0)).is_empty(),
		"On traverse le plateau d'un bout à l'autre, en passant sous le mur"
	)
	var dans_le_bourbier := plateau.chemin_vers(Vector2i(0, 3), Vector2i(0, 4))
	_egal(plateau.cout_du_chemin(dans_le_bourbier), 3, "Entrer sur un terrain difficile coûte son prix")

	# ⚠️ ET UN TERRAIN MUET JOUE QUAND MÊME : ni taille, ni mur, ni prix — il prend l'arène du jeu.
	var arene := FicheTerrainCombat.new().creer_plateau()
	_egal(arene.largeur, GameConstants.LARGEUR_ARENE_PAR_DEFAUT, "Un terrain sans taille prend celle du jeu")
	_egal(arene.hauteur, GameConstants.HAUTEUR_ARENE_PAR_DEFAUT, "…dans les deux sens")
	_egal(arene.obstacles.size(), 0, "…et son plateau est ouvert, sans un mur")

	_fin("Un terrain donne un plateau à ses dimensions, avec ses murs et ses prix")


## ==============================================================================
## 2. LE CATALOGUE DU DOSSIER
## ==============================================================================

func test_le_catalogue_du_dossier() -> void:
	_debut("Le catalogue lit le dossier, range par identifiant, et n'y prend que des terrains")

	var terrains := TerrainsDeCombat.get_tous()
	_egal(terrains.size(), 2,
		"Le dossier du test contient DEUX terrains (racine et sous-dossier) : les fichiers qui n'en sont pas sont ignorés")
	_egal(terrains[0].id, "cavernes", "Le catalogue lit le terrain de la racine et son identifiant")
	_egal(terrains[1].id, "gouffre",
		"…et celui rangé dans un sous-dossier, sans casser le tri par identifiant")
	_egal(TerrainsDeCombat.get_par_id("cavernes"), terrains[0], "On le retrouve par son identifiant")
	_egal(TerrainsDeCombat.get_par_id("gouffre"), terrains[1], "…et le terrain du sous-dossier aussi")

	# Le lister de chemins descend de la même façon : c'est lui que l'éditeur de terrain de combat interroge.
	var chemins := TerrainsDeCombat.chemins(DOSSIER_DU_TEST)
	_egal(chemins.size(), 2, "chemins() rend les deux terrains, sous-dossier compris")
	_verifier(chemins.has(DOSSIER_DU_TEST.path_join("SousDossier").path_join("gouffre.tres")),
		"…dont celui du sous-dossier, par son chemin complet")
	_egal(TerrainsDeCombat.chemins(DOSSIER_DU_TEST.path_join("absent")).size(), 0,
		"Un dossier absent rend une liste vide, sans erreur")

	# ⚠️ UN IDENTIFIANT QUI NE NOMME RIEN NE REND RIEN : un inconnu, et le silence — y compris écrit en
	# espaces, ce qu'un champ d'éditeur laisse facilement passer.
	_egal(TerrainsDeCombat.get_par_id("un_terrain_qui_n_existe_pas"), null, "Un identifiant inconnu ne nomme rien")
	_egal(TerrainsDeCombat.get_par_id(""), null, "…et le silence non plus")
	_egal(TerrainsDeCombat.get_par_id("   "), null, "…même écrit en espaces")

	_fin("Le catalogue lit le dossier, range par identifiant, et n'y prend que des terrains")


## ==============================================================================
## 3. LA RÈGLE DU LIEU
## ==============================================================================

func test_la_regle_du_lieu() -> void:
	_debut("Un lieu nomme son terrain, et tout le reste tombe sur l'arène par défaut")

	_egal(TerrainsDeCombat.pour_le_lieu("cavernes").id, "cavernes", "Un lieu qui nomme un terrain du dossier le reçoit")

	# ⭐⭐ LA PROMESSE FAITE AU JEU D'AUJOURD'HUI : ce qui n'est pas déclaré — ou déclaré de travers — joue sur
	# l'arène par défaut, exactement comme les étages et les régions actuels. C'est ce qui doit échouer si la
	# règle se mettait à rendre un terrain du dossier au hasard, ou rien du tout.
	var identifiants_muets: Array[String] = ["", "un_terrain_qui_n_existe_pas"]
	for identifiant in identifiants_muets:
		var terrain := TerrainsDeCombat.pour_le_lieu(identifiant)
		_egal(
			terrain.id,
			"",
			"Rien de valable déclaré (« %s ») donne l'arène par défaut, dont l'identifiant est vide" % identifiant
		)
		var plateau := terrain.creer_plateau()
		_egal(plateau.largeur, GameConstants.LARGEUR_ARENE_PAR_DEFAUT, "…à la taille d'arène du jeu")
		_egal(plateau.hauteur, GameConstants.HAUTEUR_ARENE_PAR_DEFAUT, "…dans les deux sens")
		_egal(plateau.obstacles.size(), 0, "…et ouverte, sans un mur")

	_fin("Un lieu nomme son terrain, et tout le reste tombe sur l'arène par défaut")


## ==============================================================================
## 4. LES CHAMPS MUETS DES LIEUX (ÉTAGES ET RÉGIONS)
## ==============================================================================

func test_les_champs_muets_des_lieux() -> void:
	_debut("Un étage et une région ne déclarent rien : rien ne change pour eux")

	# ⚠️⚠️ C'EST LA VÉRIFICATION QUI PROTÈGE LES PARTIES D'AUJOURD'HUI : les deux champs qui vont chercher un
	# terrain sont MUETS au départ, donc les étages et les régions de l'auteur n'ont pas bougé.
	var etage := DonjonEtage.new()
	_egal(etage.terrain_combat, "", "Un étage neuf ne déclare aucun terrain")
	var region := FicheRegion.new()
	_egal(region.terrain_combat, "", "Une région neuve non plus")

	# Et la règle, interrogée avec ce silence-là, rend de quoi jouer.
	_egal(TerrainsDeCombat.pour_le_lieu(etage.terrain_combat).id, "", "Un étage muet joue sur l'arène par défaut")
	_egal(TerrainsDeCombat.pour_le_lieu(region.terrain_combat).id, "", "Une région muette aussi")

	_fin("Un étage et une région ne déclarent rien : rien ne change pour eux")


## ==============================================================================
## 5. LA FICHE DÉSIGNE SA CARTE STRATÉGIQUE
## ==============================================================================

## ⭐⭐ LE SENS DE LA LIAISON (9 jan. 2027) : comme `FicheRegion.carte_peinte` désigne la carte peinte d'une région,
## c'est la FICHE (`FicheTerrainCombat.carte_strategique`) qui désigne sa scène stratégique — la scène, elle, ne
## porte aucun script et ne connaît pas sa fiche. `pour_une_scene` est la lecture qui retrouve la fiche par le
## chemin de la scène.
func test_la_fiche_designe_sa_carte_strategique() -> void:
	_debut("Une fiche retrouve la scène stratégique qu'elle désigne")

	# Un terrain neuf ne désigne aucune scène : la règle du silence, comme pour un étage ou une région.
	var muet := FicheTerrainCombat.new()
	_egal(muet.carte_strategique, null, "Un terrain neuf ne désigne aucune carte stratégique")

	# Une scène stratégique d'essai — aucun script, aucune référence à une fiche — et la fiche qui la désigne.
	var dossier := DOSSIER_DU_TEST.path_join("avec_carte_strategique")
	DirAccess.make_dir_recursive_absolute(dossier)
	var racine := Node2D.new()
	racine.name = "CarteDEssai"
	var scene := PackedScene.new()
	_egal(scene.pack(racine), OK, "La scène stratégique d'essai se packe")
	racine.free()
	var chemin_scene := dossier.path_join("carte_d_essai.tscn")
	_egal(ResourceSaver.save(scene, chemin_scene), OK, "La scène stratégique d'essai s'écrit dans le dossier d'essai")

	var liee := FicheTerrainCombat.new()
	liee.id = "liee_a_une_carte"
	liee.carte_strategique = load(chemin_scene) as PackedScene
	_egal(ResourceSaver.save(liee, dossier.path_join("liee.tres")), OK, "La fiche liée s'écrit dans son dossier d'essai")

	var dossier_avant := TerrainsDeCombat.dossier
	TerrainsDeCombat.dossier = dossier
	var retrouvee := TerrainsDeCombat.pour_une_scene(chemin_scene)
	_verifier(retrouvee != null, "Le catalogue retrouve la fiche qui désigne cette scène")
	_egal(retrouvee.id if retrouvee != null else "", "liee_a_une_carte", "…et c'est la bonne")
	_egal(TerrainsDeCombat.pour_une_scene(""), null, "Un chemin vide ne nomme aucune fiche")
	_egal(TerrainsDeCombat.pour_une_scene("   "), null, "…ni des espaces")
	_egal(TerrainsDeCombat.pour_une_scene(dossier.path_join("autre_scene.tscn")), null,
		"Une scène qu'aucune fiche ne désigne ne trouve rien")
	TerrainsDeCombat.dossier = dossier_avant

	# Et la scène relue ne porte aucun script : c'est bien la fiche qui pointe vers elle, jamais l'inverse.
	var relue := (load(chemin_scene) as PackedScene).instantiate()
	_egal(relue.get_script(), null, "La scène stratégique ne porte aucun script")
	relue.free()

	_fin("Une fiche retrouve la scène stratégique qu'elle désigne")
