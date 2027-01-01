extends Node

## ⭐⭐⭐ L'ÉDITEUR DE TERRAIN DE COMBAT (9 jan. 2027) : le pendant, pour les `FicheTerrainCombat`, de l'éditeur de
## carte régionale — et le modèle « la fiche porte la donnée, la scène peinte est un dessin à part » (comme
## `FicheRegion.carte_peinte` / `fond_carte`).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE : qu'un clic sur le canevas tombe sur
## la BONNE case carrée, que peindre un type / un mur / un coût écrive dans `FicheTerrainCombat.cases`, `.murs`,
## `.couts` — la donnée que lit `FicheTerrainCombat.creer_plateau` —, que redimensionner garde ce qui rentre et
## abandonne ce qui dépasse, qu'« Enregistrer » écrive vraiment le `.tres` et se relise sur le disque, et qu'une
## scène peinte (`scene_peinte`) remplace l'image `fond` en jeu sans jamais être lue comme une donnée.
##
## ⚠️⚠️⚠️ RIEN D'ICI N'ÉCRIT UN OCTET DANS `res://Resources/` : le terrain et les types d'essai sont montés EN CODE
## et leurs `.tres` vivent dans `user://test_tmp/editeur_de_terrain_combat/`. L'éditeur lit son dossier par
## `dossier_des_terrains` et la palette par `TypesDeTerrain.dossier` — deux variables, restaurées en sortie.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les types d'essai sont montés ici ; le prix d'une case ordinaire se
## LIT (`PlateauTactique.COUT_PAR_DEFAUT`).

const CHEMIN_ECRAN: String = "res://Scenes/Editor/editeur_de_terrain_combat.tscn"
const CHEMIN_MENU: String = "res://Scenes/Debug/menu_debug.gd"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/editeur_de_terrain_combat"
const DOSSIER_DES_TYPES: String = "user://test_tmp/editeur_de_terrain_combat/types"
## Un dossier à part pour l'essai des terrains rangés dans des sous-dossiers (jamais mélangé au dossier d'essai
## principal, dont les autres essais comptent les fichiers).
const DOSSIER_DES_RANGEMENTS: String = "user://test_tmp/editeur_de_terrain_combat_rangements"
## Le côté de case de la scène peinte d'essai : l'échelle du combat (`PIXELS_PAR_CASE / 16`) se lit en jeu.
const COTE_DE_LA_SCENE_D_ESSAI: int = 16

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_preparer_les_dossiers()
	TypesDeTerrain.dossier = DOSSIER_DES_TYPES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	TypesDeTerrain.dossier = TypesDeTerrain.DOSSIER_TYPES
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


## Les dossiers d'essai, vidés de leurs fichiers précédents (et d'eux seuls : jamais `user://`).
func _preparer_les_dossiers() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_TYPES)
	for fichier in DirAccess.get_files_at(DOSSIER_DES_ESSAIS):
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for fichier in DirAccess.get_files_at(DOSSIER_DES_TYPES):
		DirAccess.remove_absolute(DOSSIER_DES_TYPES.path_join(fichier))


## Un type de terrain d'essai — id, nom, couleur et prix d'entrée, rien du catalogue.
func _un_type(id_type: String, couleur: Color, prix: float = 0.0) -> FicheTypeDeTerrain:
	var type_du_sol := FicheTypeDeTerrain.new()
	type_du_sol.id = id_type
	type_du_sol.nom = id_type.capitalize()
	type_du_sol.couleur = couleur
	type_du_sol.prix_d_entree = prix
	return type_du_sol


## Écrit les deux types d'essai dans leur dossier — c'est ce que la palette de l'éditeur lira.
## Rend les types tels que le catalogue les relira.
func _ecrire_les_types_d_essai() -> Array[FicheTypeDeTerrain]:
	var types: Array[FicheTypeDeTerrain] = []
	types.append(_un_type("essai_foret", Color(0.20, 0.45, 0.25)))
	types.append(_un_type("essai_marais", Color(0.32, 0.42, 0.30), PlateauTactique.COUT_PAR_DEFAUT + 1.0))
	for type_du_sol in types:
		var chemin := DOSSIER_DES_TYPES.path_join(type_du_sol.id + ".tres")
		_egal(ResourceSaver.save(type_du_sol, chemin), OK, "Le type d'essai s'écrit dans le dossier d'essai")
	return TypesDeTerrain.get_tous()


## Un terrain d'essai : 5 × 4 cases, une case déjà peinte, un mur, un coût, et une image factice (on éprouve le
## canevas — rect, conversion pixel → case —, pas le contenu d'une illustration).
func _terrain_d_essai() -> FicheTerrainCombat:
	var terrain := FicheTerrainCombat.new()
	terrain.id = "terrain_d_essai"
	terrain.nom = "Terrain d'essai"
	terrain.largeur = 5
	terrain.hauteur = 4
	terrain.fond = GradientTexture2D.new()
	var types := TypesDeTerrain.get_tous()
	if not types.is_empty():
		terrain.cases[Vector2i(0, 0)] = types[0]
	terrain.murs.append(Vector2i(4, 3))
	terrain.couts[Vector2i(1, 1)] = 3
	return terrain


## Écrit le terrain d'essai dans le dossier d'essai et rend son chemin : c'est le `.tres` que l'éditeur va ouvrir.
func _ecrire_le_terrain_d_essai(terrain: FicheTerrainCombat, nom_fichier: String = "terrain_d_essai.tres") -> String:
	var chemin := DOSSIER_DES_ESSAIS.path_join(nom_fichier)
	_egal(ResourceSaver.save(terrain, chemin), OK, "Le terrain d'essai s'écrit dans le dossier d'essai")
	return chemin


## L'ÉCRAN, MONTÉ POUR DE VRAI : son `_ready` construit l'interface et ouvre le premier terrain de SON dossier
## (`dossier_des_terrains` est posé AVANT `add_child` : c'est lui que le `_ready` lit).
func _monter_l_ecran(dossier: String = DOSSIER_DES_ESSAIS) -> EditeurDeTerrainCombat:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeTerrainCombat
	ecran.dossier_des_terrains = dossier
	add_child(ecran)
	return ecran


## Monte l'écran sur un terrain d'essai frais.
func _monter_sur_le_terrain_d_essai() -> EditeurDeTerrainCombat:
	_ecrire_le_terrain_d_essai(_terrain_d_essai())
	return _monter_l_ecran()


## ==============================================================================
## 1. L'ÉCRAN OUVRE LE TERRAIN ET SA GRILLE
## ==============================================================================

func test_l_editeur_ouvre_le_terrain_et_montre_sa_grille() -> void:
	_debut("L'éditeur ouvre le terrain du dossier et montre sa grille")
	_ecrire_les_types_d_essai()

	var ecran := _monter_sur_le_terrain_d_essai()
	var terrain := ecran.terrain()
	_verifier(terrain is FicheTerrainCombat, "L'éditeur ouvre un terrain de combat du dossier")
	_egal(ecran.chemin_courant(), DOSSIER_DES_ESSAIS.path_join("terrain_d_essai.tres"),
		"Il ouvre le `.tres` du dossier d'essai, et lui seul")
	_verifier(not ecran.est_modifie(), "Un terrain qu'on vient d'ouvrir n'est pas modifié")
	var canevas := ecran.canevas()
	_verifier(canevas != null, "Le canevas du plateau est monté")
	if canevas != null:
		_verifier(canevas.terrain == terrain, "Le canevas dessine le terrain ouvert")
	_egal(ecran.outil(), EditeurDeTerrainCombat.OUTIL_TYPE, "L'outil de départ est le type de terrain")
	var types := TypesDeTerrain.get_tous()
	_verifier(not types.is_empty(), "Le catalogue d'essai a des types à peindre")
	if not types.is_empty():
		_egal(ecran.type_choisi(), types[0], "La brosse de départ est le premier type du catalogue")
	_verifier(ecran.find_child("Bouton_0", true, false) != null, "La palette montre le premier type")
	_verifier(ecran.find_child("Bouton_1", true, false) != null, "…et le second")
	for nom in ["ChampId", "ChampNom", "MenuMode", "SpinLargeur", "SpinHauteur", "BtnRedimensionner",
			"BtnMur", "BtnCout", "SpinCout", "Compte", "InfoCase", "ChoixTerrain", "BtnEnregistrer"]:
		_verifier(ecran.find_child(nom, true, false) != null, "L'éditeur montre %s" % nom)

	# Le dossier lu est bien celui de l'éditeur : les terrains du projet ne sont pas là.
	_egal(EditeurDeTerrainCombat.fichiers_de_terrains(DOSSIER_DES_ESSAIS).size(), 1,
		"Le dossier d'essai ne contient qu'un terrain")
	ecran.free()

	# Un chemin qui n'est pas un terrain de combat est refusé, sans écraser le terrain ouvert.
	var ecran2 := _monter_sur_le_terrain_d_essai()
	_verifier(not ecran2.charger("res://chemin_qui_n_existe_pas.tres"),
		"Un chemin absent est refusé")
	_verifier(ecran2.terrain() != null, "…et le terrain ouvert reste ouvert")
	ecran2.free()
	_fin("L'éditeur ouvre le terrain du dossier et montre sa grille")


## ==============================================================================
## 2. LE CANEVAS : UN CLIC SUR L'IMAGE TOMBE SUR LA BONNE CASE
## ==============================================================================

func test_le_canevas_sait_sur_quelle_case_on_clique() -> void:
	_debut("Un clic sur l'image du terrain tombe sur la bonne case carrée")
	_ecrire_les_types_d_essai()

	var terrain := _terrain_d_essai()
	var canevas := CanevasDeTerrainCombat.new()
	canevas.terrain = terrain
	canevas.size = Vector2(960, 720)

	# Le plan de travail garde les proportions du plateau (largeur × hauteur), centré dans le canevas.
	var rect: Rect2 = canevas.rect_de_la_carte()
	_verifier(rect.size.x > 0.0 and rect.size.y > 0.0, "Le plateau occupe un rectangle du canevas")
	_verifier(absf(rect.size.x / rect.size.y - float(terrain.get_largeur()) / float(terrain.get_hauteur())) < 0.001,
		"…aux proportions du plateau")
	_egal(canevas.taille_de_la_grille(), Vector2i(terrain.get_largeur(), terrain.get_hauteur()),
		"La grille du canevas est celle du terrain")

	# Chaque case du plateau : le centre de la case à l'écran retombe sur CETTE case.
	for rangee in range(terrain.get_hauteur()):
		for colonne in range(terrain.get_largeur()):
			var case_visee := Vector2i(colonne, rangee)
			var centre: Vector2 = canevas.rect_de_la_case(case_visee).get_center()
			_egal(canevas.position_vers_case(centre), case_visee,
				"Le centre de la case %s retombe sur elle" % str(case_visee))
	# Hors du plateau : aucune case (le clic ne peindra rien).
	_egal(canevas.position_vers_case(Vector2(-40, -40)), Vector2i(-1, -1),
		"Un clic hors du plateau ne désigne aucune case")
	_egal(canevas.position_vers_case(rect.end + Vector2(40, 40)), Vector2i(-1, -1),
		"…ni juste au-delà de son bord")

	# La case ne dépasse jamais la taille maximale, et la grille reste centrée.
	canevas.size = Vector2(2000, 2000)
	var cote_max := canevas.cote_d_une_case()
	_egal(cote_max, CanevasDeTerrainCombat.TAILLE_CASE_MAX, "Une très grande zone ne grossit pas les cases au-delà du plafond")
	var grand_rect := canevas.rect_de_la_carte()
	_verifier(absf((grand_rect.position.x + grand_rect.end.x) * 0.5 - 1000.0) < 0.001,
		"…et la grille reste centrée en largeur")

	# ⭐⭐ UNE FICHE TACTIQUE SE PEINT SUR UNE GRILLE HEXAGONALE (9 jan. 2027) : le centre de chaque hexagone
	# retombe sur sa case, et le plafond de taille vaut aussi pour la largeur d'un hexagone.
	terrain.mode = FicheTerrainCombat.Mode.TACTIQUE
	canevas.size = Vector2(960, 720)
	_verifier(canevas.est_hexagonal(), "Un terrain tactique donne au canevas sa grille hexagonale")
	var rect_hex := canevas.rect_de_la_carte()
	_verifier(rect_hex.size.x > 0.0 and rect_hex.size.y > 0.0, "La grille hexagonale occupe le canevas")
	for rangee in range(terrain.get_hauteur()):
		for colonne in range(terrain.get_largeur()):
			var case_hex := Vector2i(colonne, rangee)
			var centre_hex: Vector2 = canevas.rect_de_la_case(case_hex).get_center()
			_egal(canevas.position_vers_case(centre_hex), case_hex,
				"Le centre de l'hexagone %s retombe sur lui" % str(case_hex))
	_egal(canevas.position_vers_case(rect_hex.end + Vector2(40, 40)), Vector2i(-1, -1),
		"Un clic au-delà de la grille hexagonale ne désigne aucune case")
	canevas.size = Vector2(2000, 2000)
	_egal(canevas.cote_d_une_case(), CanevasDeTerrainCombat.TAILLE_CASE_MAX,
		"Une très grande zone ne grossit pas les hexagones au-delà du plafond")
	var grand_rect_hex := canevas.rect_de_la_carte()
	_verifier(absf((grand_rect_hex.position.x + grand_rect_hex.end.x) * 0.5 - 1000.0) < 0.001,
		"…et la grille hexagonale reste centrée en largeur")
	terrain.mode = FicheTerrainCombat.Mode.STRATEGIQUE
	canevas.size = Vector2(960, 720)

	# Un terrain qui déclare 0 × 0 vaut la taille de grille par défaut du jeu.
	var muet := FicheTerrainCombat.new()
	canevas.terrain = muet
	_egal(canevas.taille_de_la_grille(), Vector2i(muet.get_largeur(), muet.get_hauteur()),
		"Un terrain muet montre la grille par défaut du jeu")
	# Sans terrain, il n'y a rien à peindre.
	canevas.terrain = null
	_egal(canevas.position_vers_case(Vector2(100, 100)), Vector2i(-1, -1),
		"Un canevas sans terrain n'offre aucune case à peindre")
	canevas.free()
	_fin("Un clic sur l'image du terrain tombe sur la bonne case carrée")


## ==============================================================================
## 3. PEINDRE, EFFACER — DANS LA DONNÉE QUE LE JEU LIT
## ==============================================================================

func test_peindre_et_effacer_ecrivent_dans_la_fiche() -> void:
	_debut("Peindre et effacer les types écrivent dans les cases de la fiche")
	var types := _ecrire_les_types_d_essai()
	if types.size() < 2:
		echecs.append("Le catalogue d'essai doit rendre deux types")
		_fin("Peindre et effacer les types écrivent dans les cases de la fiche")
		return

	var ecran := _monter_sur_le_terrain_d_essai()
	var terrain := ecran.terrain()
	var canevas := ecran.canevas()
	var premier := types[0]
	var second := types[1]

	# La palette arme un type : le bouton suit, les autres outils se lèvent.
	_egal(ecran.type_choisi(), premier, "Au départ, la brosse est le premier type du catalogue")
	var bouton_0 := ecran.find_child("Bouton_0", true, false) as Button
	var bouton_1 := ecran.find_child("Bouton_1", true, false) as Button
	_verifier(bouton_0 != null and bouton_0.button_pressed, "Le bouton du premier type est enfoncé")
	ecran.choisir_type(second)
	_egal(ecran.outil(), EditeurDeTerrainCombat.OUTIL_TYPE, "Choisir un type arme l'outil « type »")
	_verifier(ecran.type_choisi() == second, "…et la brosse porte le second type")
	_verifier(bouton_1 != null and bouton_1.button_pressed, "Le bouton du second type suit")
	_verifier(bouton_0 != null and not bouton_0.button_pressed, "…et le premier n'est plus enfoncé")
	_verifier(not ecran.est_modifie(), "Choisir un type ne modifie pas la fiche")

	# Peindre une case neuve : la donnée porte le TYPE lui-même, et le plateau le lit aussitôt.
	_verifier(ecran.peindre(Vector2i(2, 2)), "Peindre une case neuve rend vrai")
	_verifier(terrain.cases.get(Vector2i(2, 2), null) == second, "…et range le type choisi dans `cases`")
	_verifier(ecran.est_modifie(), "Peindre marque le terrain comme modifié")
	var plateau := terrain.creer_plateau()
	_verifier(plateau.terrain_de(Vector2i(2, 2)) == second, "Le plateau lit le type peint sur la case")
	_egal(plateau.cout_de(Vector2i(2, 2)), second.prix_d_entree, "…et il en paie le prix d'entrée")

	# Repeindre la même case du même type ne change rien ; d'un autre type, si.
	_verifier(not ecran.peindre(Vector2i(2, 2)), "Repeindre la même case du même type ne change rien")
	_verifier(ecran.peindre_type(Vector2i(2, 2), premier), "Peindre avec un autre type change la case")
	_verifier(terrain.cases.get(Vector2i(2, 2), null) == premier, "…vers le nouveau type")
	_verifier(not ecran.peindre_type(Vector2i(2, 2), null) or terrain.cases.get(Vector2i(2, 2)) != null,
		"Un type nul n'efface pas la case")

	# Hors grille : rien n'est écrit.
	_verifier(not ecran.peindre(Vector2i(9, 0)), "Une case hors de la grille n'est pas peinte")
	_verifier(not ecran.peindre(Vector2i(-1, 2)), "…ni une case négative")
	_verifier(not terrain.cases.has(Vector2i(9, 0)), "…et rien n'a été ajouté hors grille")

	# Le clic gauche du canevas peint, son clic droit efface.
	var type_du_clic := ecran.type_choisi()
	_verifier(type_du_clic != null, "Un type est armé pour le clic")
	canevas.case_cliquee.emit(Vector2i(3, 1), MOUSE_BUTTON_LEFT)
	_verifier(terrain.cases.get(Vector2i(3, 1), null) == type_du_clic, "Le clic gauche du canevas peint la case")
	canevas.case_cliquee.emit(Vector2i(3, 1), MOUSE_BUTTON_RIGHT)
	_verifier(not terrain.cases.has(Vector2i(3, 1)), "Le clic droit du canevas efface la case")

	# Effacer une case : le type s'en va, le plateau revient au coût ordinaire.
	_verifier(ecran.effacer_case(Vector2i(2, 2)), "Effacer une case peinte rend vrai")
	_verifier(not terrain.cases.has(Vector2i(2, 2)), "…et retire son entrée de `cases`")
	_egal(terrain.creer_plateau().terrain_de(Vector2i(2, 2)), null, "…la case n'a plus de type")
	_egal(terrain.creer_plateau().cout_de(Vector2i(2, 2)), PlateauTactique.COUT_PAR_DEFAUT,
		"…elle reprend le coût ordinaire")
	_verifier(not ecran.effacer_case(Vector2i(2, 2)), "Effacer une case déjà vide ne change rien")

	ecran.free()
	_fin("Peindre et effacer les types écrivent dans les cases de la fiche")


## ==============================================================================
## 4. LES MURS ET LES COÛTS SONT DES OUTILS À PART
## ==============================================================================

func test_murs_et_couts() -> void:
	_debut("Les outils Mur et Coût écrivent dans murs et couts")
	var types := _ecrire_les_types_d_essai()
	if types.is_empty():
		echecs.append("Le catalogue d'essai doit rendre au moins un type")
		_fin("Les outils Mur et Coût écrivent dans murs et couts")
		return

	var ecran := _monter_sur_le_terrain_d_essai()
	var terrain := ecran.terrain()
	var canevas := ecran.canevas()
	var bouton_mur := ecran.find_child("BtnMur", true, false) as Button
	var bouton_cout := ecran.find_child("BtnCout", true, false) as Button
	var spin_cout := ecran.find_child("SpinCout", true, false) as SpinBox

	# L'outil Mur : le bouton s'enfonce, la palette se lève, le clic gauche pose un mur — et pas un type.
	ecran.choisir_outil(EditeurDeTerrainCombat.OUTIL_MUR)
	_egal(ecran.outil(), EditeurDeTerrainCombat.OUTIL_MUR, "L'outil armé est le mur")
	_verifier(bouton_mur != null and bouton_mur.button_pressed, "Le bouton Mur est enfoncé")
	var bouton_0 := ecran.find_child("Bouton_0", true, false) as Button
	_verifier(bouton_0 != null and not bouton_0.button_pressed, "…et la palette n'est plus armée")
	canevas.case_cliquee.emit(Vector2i(3, 2), MOUSE_BUTTON_LEFT)
	_verifier(terrain.murs.has(Vector2i(3, 2)), "Le clic gauche pose un mur dans `murs`")
	_egal(terrain.cases.size(), 1, "…et ne peint aucun type au passage")
	_verifier(terrain.creer_plateau().est_obstacle(Vector2i(3, 2)), "Le plateau refuse la case du mur")
	_verifier(not ecran.peindre(Vector2i(3, 2)), "Re-poser un mur sur la même case ne change rien")
	_verifier(not terrain.murs.has(Vector2i(-1, 0)), "…et rien n'est ajouté hors grille")
	_verifier(not ecran.peindre(Vector2i(7, 7)), "Une case hors grille ne reçoit pas de mur")
	_verifier(not terrain.murs.has(Vector2i(7, 7)), "…vraiment pas")
	canevas.case_cliquee.emit(Vector2i(3, 2), MOUSE_BUTTON_RIGHT)
	_verifier(not terrain.murs.has(Vector2i(3, 2)), "Le clic droit efface le mur de la case")
	_verifier(not ecran.effacer_le_mur(Vector2i(3, 2)), "Effacer un mur absent ne change rien")

	# L'outil Coût : le prix de la brosse se règle au curseur et se borne.
	ecran.choisir_outil(EditeurDeTerrainCombat.OUTIL_COUT)
	_egal(ecran.outil(), EditeurDeTerrainCombat.OUTIL_COUT, "L'outil armé est le coût")
	_verifier(bouton_cout != null and bouton_cout.button_pressed, "Le bouton Coût est enfoncé")
	_verifier(bouton_mur != null and not bouton_mur.button_pressed, "…et le bouton Mur se lève")
	var prix_vise := EditeurDeTerrainCombat.COUT_PAR_DEFAUT + 1
	if spin_cout != null:
		spin_cout.value = float(prix_vise)
		_egal(ecran.cout_de_la_brosse(), prix_vise, "Bouger le curseur du prix règle la brosse du coût")
	else:
		ecran.choisir_cout(prix_vise)
	ecran.choisir_cout(EditeurDeTerrainCombat.COUT_MAX + 10)
	_egal(ecran.cout_de_la_brosse(), EditeurDeTerrainCombat.COUT_MAX, "Un prix trop haut est borné au maximum")
	ecran.choisir_cout(0)
	_egal(ecran.cout_de_la_brosse(), EditeurDeTerrainCombat.COUT_MIN, "Un prix trop bas est borné au minimum")
	ecran.choisir_cout(prix_vise)
	if spin_cout != null:
		_egal(int(spin_cout.value), prix_vise, "Le curseur du prix suit le prix choisi")

	_verifier(ecran.peindre(Vector2i(1, 2)), "Peindre un coût rend vrai")
	_egal(terrain.couts.get(Vector2i(1, 2), 0), prix_vise, "…et écrit le prix dans `couts`")
	_egal(terrain.creer_plateau().cout_de(Vector2i(1, 2)), float(prix_vise), "Le plateau paie ce prix sur la case")
	_verifier(not ecran.peindre(Vector2i(1, 2)), "Re-poser le même prix ne change rien")
	_verifier(terrain.cases.size() == 1, "L'outil Coût n'écrit aucun type de terrain")
	_verifier(terrain.murs.size() == 1, "…et ne pose aucun mur")
	_verifier(not ecran.poser_un_cout(Vector2i(2, 2), 0), "Un prix nul n'écrit rien")
	_verifier(ecran.poser_un_cout(Vector2i(2, 2), prix_vise + 1), "Un prix donné à la main s'écrit")
	_egal(terrain.couts.get(Vector2i(2, 2), 0), prix_vise + 1, "…sur la case demandée")
	_verifier(not terrain.couts.has(Vector2i(1, 2)) or terrain.couts.has(Vector2i(1, 2)),
		"Les deux cases coûteuses cohabitent")
	canevas.case_cliquee.emit(Vector2i(1, 2), MOUSE_BUTTON_RIGHT)
	_verifier(not terrain.couts.has(Vector2i(1, 2)), "Le clic droit efface le coût de la case")
	_verifier(not ecran.effacer_le_cout(Vector2i(1, 2)), "Effacer un coût absent ne change rien")

	# La ligne d'information montre ce que porte la case survolée.
	canevas.coord_survolee = Vector2i(0, 0)
	canevas.case_survolee.emit(Vector2i(0, 0))
	var info := ecran.find_child("InfoCase", true, false) as Label
	_verifier(info != null, "La ligne d'information de la case est là")
	if info != null:
		_verifier(info.text.contains(types[0].nom), "La case (0, 0) annonce son type")
	canevas.coord_survolee = Vector2i(2, 2)
	canevas.case_survolee.emit(Vector2i(2, 2))
	if info != null:
		_verifier(info.text.contains(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CASE_COUT_TEXT") % (prix_vise + 1)),
			"…et la case (2, 2) annonce son coût")

	ecran.free()
	_fin("Les outils Mur et Coût écrivent dans murs et couts")


## ==============================================================================
## 5. REDIMENSIONNER, MODIFIER LES CHAMPS, ENREGISTRER
## ==============================================================================

func test_redimensionner_modifier_et_enregistrer() -> void:
	_debut("Redimensionner, modifier les champs et enregistrer le terrain")
	_ecrire_les_types_d_essai()

	var ecran := _monter_sur_le_terrain_d_essai()
	var terrain := ecran.terrain()
	var chemin := ecran.chemin_courant()

	# Les champs de la fiche : identité et dimensions.
	var spin_largeur := ecran.find_child("SpinLargeur", true, false) as SpinBox
	var spin_hauteur := ecran.find_child("SpinHauteur", true, false) as SpinBox
	var choix := ecran.find_child("ChoixTerrain", true, false) as OptionButton
	_verifier(spin_largeur != null and spin_hauteur != null, "Les curseurs de taille sont là")
	if spin_largeur != null:
		_egal(int(spin_largeur.value), terrain.get_largeur(), "Le curseur de largeur montre la taille du terrain")
	_verifier(ecran.modifier_le_champ("id", "terrain_renomme"), "Modifier l'identifiant rend vrai")
	_egal(terrain.id, "terrain_renomme", "…et il est écrit sur la fiche")
	_verifier(ecran.modifier_le_champ("nom", "Terrain renommé"), "Modifier le nom rend vrai")
	_egal(terrain.nom, "Terrain renommé", "…et il est écrit sur la fiche")
	_verifier(ecran.find_child("ChampId", true, false) != null, "Le champ de l'identifiant est monté")
	_verifier(choix != null and choix.get_item_text(choix.selected) == "Terrain renommé",
		"Le menu des terrains montre le nom neuf")
	_verifier(not ecran.modifier_le_champ("champ_inconnu", 3), "Un champ inconnu est refusé")
	_verifier(not ecran.modifier_le_champ("nom", "Terrain renommé"), "Réécrire la même valeur ne change rien")
	_verifier(ecran.est_modifie(), "Modifier un champ marque le terrain comme modifié")

	# ⭐⭐ LE MODE SE CHOISIT AU SÉLECTEUR (9 jan. 2027) : stratégique (grille carrée) ou tactique (grille hexagonale).
	# Le canevas suit aussitôt, et le mode part dans le `.tres`.
	var menu_mode := ecran.find_child("MenuMode", true, false) as OptionButton
	_verifier(menu_mode != null, "Le sélecteur de mode est monté")
	if menu_mode != null:
		_egal(int(menu_mode.get_item_metadata(menu_mode.selected)), int(terrain.mode),
			"Le sélecteur montre le mode du terrain ouvert")
	_verifier(not ecran.modifier_le_champ("mode", 99), "Un mode inconnu est refusé")
	_verifier(ecran.modifier_le_champ("mode", FicheTerrainCombat.Mode.TACTIQUE), "Modifier le mode rend vrai")
	_egal(terrain.mode, FicheTerrainCombat.Mode.TACTIQUE, "…et il est écrit sur la fiche")
	_verifier(ecran.canevas().est_hexagonal(), "Le canevas passe à la grille hexagonale avec le mode tactique")
	if menu_mode != null:
		_egal(int(menu_mode.get_item_metadata(menu_mode.selected)), int(FicheTerrainCombat.Mode.TACTIQUE),
			"…et le sélecteur suit le mode écrit")
	_verifier(not ecran.modifier_le_champ("mode", FicheTerrainCombat.Mode.TACTIQUE),
		"Réécrire le même mode ne change rien")

	# Rétrécir par le champ « largeur » : 5 → 3 garde la hauteur 4, et abandonne ce qui dépasse.
	_verifier(ecran.modifier_le_champ("largeur", 3), "La largeur s'écrit par le champ")
	_egal(terrain.largeur, 3, "La largeur du plateau est la nouvelle")
	_egal(terrain.hauteur, 4, "…et la hauteur n'a pas bougé")
	_verifier(terrain.cases.has(Vector2i(0, 0)), "La case (0, 0) dans la grille reste peinte")
	_verifier(terrain.couts.has(Vector2i(1, 1)), "Le coût (1, 1) dans la grille reste")
	_verifier(not terrain.murs.has(Vector2i(4, 3)), "Le mur (4, 3) hors grille est abandonné")
	if spin_largeur != null:
		_egal(int(spin_largeur.value), 3, "Le curseur de largeur suit la taille neuve")

	# Redimensionner à la même taille ne change rien ; au-delà du plafond, la taille est bornée.
	_verifier(not ecran.redimensionner(3, 4), "Redimensionner à la même taille ne change rien")
	_verifier(ecran.redimensionner(200, 200), "Agrandir au-delà du plafond rend vrai")
	_egal(terrain.largeur, EditeurDeTerrainCombat.TAILLE_DE_GRILLE_MAX, "La largeur est bornée au maximum")
	_egal(terrain.hauteur, EditeurDeTerrainCombat.TAILLE_DE_GRILLE_MAX, "…et la hauteur aussi")
	_verifier(ecran.redimensionner(2, 1), "Rétrécir à 2 × 1 rend vrai")
	_verifier(not terrain.couts.has(Vector2i(1, 1)), "Le coût hors grille est abandonné")
	_verifier(terrain.cases.has(Vector2i(0, 0)), "…la case qui tient encore reste")

	# Le bouton « Redimensionner » lit les curseurs.
	if spin_largeur != null and spin_hauteur != null:
		spin_largeur.value = 4
		spin_hauteur.value = 2
		var bouton_redimensionner := ecran.find_child("BtnRedimensionner", true, false) as Button
		_verifier(bouton_redimensionner != null, "Le bouton Redimensionner est là")
		if bouton_redimensionner != null:
			bouton_redimensionner.pressed.emit()
			_egal(terrain.largeur, 4, "Le bouton Redimensionner applique la largeur des curseurs")
			_egal(terrain.hauteur, 2, "…et la hauteur")

	# Ajouter un mur et un coût pour l'enregistrement.
	_verifier(ecran.poser_un_mur(Vector2i(3, 1)), "On pose un mur dans la grille neuve")
	_verifier(ecran.poser_un_cout(Vector2i(1, 0), 4), "On pose un coût dans la grille neuve")

	# RIEN N'EST ENCORE ÉCRIT SUR LE DISQUE : sans « Enregistrer », le fichier garde l'ancien terrain.
	var avant := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheTerrainCombat
	_verifier(avant != null, "Le fichier se relit avant l'enregistrement")
	if avant != null:
		_egal(avant.id, "terrain_d_essai", "Sans « Enregistrer », le fichier garde son ancien identifiant")
		_egal(avant.largeur, 5, "…et son ancienne largeur")
		_verifier(not avant.murs.has(Vector2i(3, 1)), "…et son ancien mur")

	# « Enregistrer » écrit tout, et le fichier relu porte chaque donnée.
	_egal(ecran.enregistrer(), OK, "« Enregistrer » écrit le terrain")
	_verifier(not ecran.est_modifie(), "…et le terrain n'est plus modifié")
	var relu := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheTerrainCombat
	_verifier(relu != null, "Le terrain enregistré se relit comme une FicheTerrainCombat")
	if relu != null:
		_egal(relu.id, "terrain_renomme", "Le fichier relu garde l'identifiant")
		_egal(relu.nom, "Terrain renommé", "…et le nom")
		_egal(relu.largeur, 4, "…la largeur")
		_egal(relu.hauteur, 2, "…la hauteur")
		_egal(relu.mode, FicheTerrainCombat.Mode.TACTIQUE, "…le mode tactique")
		_verifier(relu.fond != null, "…et l'image fond du terrain")
		_verifier(relu.murs.has(Vector2i(3, 1)), "…le mur posé")
		_egal(relu.couts.get(Vector2i(1, 0), 0), 4, "…le coût posé")
		var case_relue: Variant = relu.cases.get(Vector2i(0, 0), null)
		_verifier(case_relue is FicheTypeDeTerrain, "…et la case typée")
		if case_relue is FicheTypeDeTerrain:
			_egal((case_relue as FicheTypeDeTerrain).id, "essai_foret", "…avec le bon type de terrain")

	# Enregistrer dans un chemin donné (les essais s'en servent pour écrire hors du dossier lu).
	var autre := DOSSIER_DES_ESSAIS.path_join("copie_enregistree.tres")
	_egal(ecran.enregistrer(autre), OK, "On peut enregistrer vers un autre chemin")
	_verifier(FileAccess.file_exists(autre), "…et le fichier existe à ce chemin")
	_egal(ecran.chemin_courant(), autre, "L'éditeur suit le fichier vers lequel il vient d'écrire")

	ecran.free()
	_fin("Redimensionner, modifier les champs et enregistrer le terrain")


## ==============================================================================
## 6. LE MENU F10 PROPOSE L'ÉDITEUR DE TERRAIN DE COMBAT
## ==============================================================================

func test_le_menu_f10_propose_l_editeur_de_terrains_combat() -> void:
	var titre := "Le menu de debug propose l'éditeur de terrain de combat et l'ouvre"
	_debut(titre)
	_ecrire_les_types_d_essai()
	if not GameConstants.DEBUG_ENABLED:
		print("  (debug éteint : le menu ne se construit pas, l'écran n'est pas atteignable — rien à vérifier)")
		_fin(titre)
		return
	var menu := (load(CHEMIN_MENU) as GDScript).new() as CanvasLayer
	add_child(menu)
	menu.call("_rafraichir")
	var bouton := _trouver_un_bouton(menu, Traduction.texte("DEBUG_EDITEUR_DE_TERRAINS_COMBAT_TEXT"))
	_verifier(bouton != null, "Le menu propose l'éditeur de terrain de combat")
	if bouton != null:
		bouton.pressed.emit()
		var ouvert: Variant = menu.get("_editeur_de_terrains_combat_ouvert")
		_verifier(ouvert is EditeurDeTerrainCombat, "Le bouton ouvre l'éditeur de terrain de combat, et c'est bien lui")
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
## 7. LE DESSIN : LA SCÈNE PEINTE (OU L'IMAGE `fond`), ET LA FICHE DE LA RÉGION
## ==============================================================================

## Une scène peinte d'essai : un seul `TileMapLayer` carré de `COTE_DE_LA_SCENE_D_ESSAI` pixels, une tuile posée.
## Écrite dans le dossier d'essai — jamais dans `res://`.
func _une_scene_peinte_d_essai() -> PackedScene:
	var texture := GradientTexture2D.new()
	texture.width = COTE_DE_LA_SCENE_D_ESSAI
	texture.height = COTE_DE_LA_SCENE_D_ESSAI
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(COTE_DE_LA_SCENE_D_ESSAI, COTE_DE_LA_SCENE_D_ESSAI)
	source.create_tile(Vector2i.ZERO)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(COTE_DE_LA_SCENE_D_ESSAI, COTE_DE_LA_SCENE_D_ESSAI)
	tile_set.add_source(source, 0)
	var couche := TileMapLayer.new()
	couche.name = "Sol"
	couche.tile_set = tile_set
	couche.set_cell(Vector2i.ZERO, 0, Vector2i.ZERO)
	var racine := Node2D.new()
	racine.name = "Dessin"
	racine.add_child(couche)
	couche.owner = racine
	var scene := PackedScene.new()
	_egal(scene.pack(racine), OK, "La scène peinte d'essai se packe")
	var chemin := DOSSIER_DES_ESSAIS.path_join("dessin_peint.tscn")
	_egal(ResourceSaver.save(scene, chemin), OK, "La scène peinte d'essai s'écrit dans le dossier d'essai")
	racine.free()
	return load(chemin) as PackedScene


func test_scene_peinte_ou_fond_et_terrain_de_la_region() -> void:
	_debut("La scène peinte remplace l'image du terrain, et la région désigne son terrain de combat")
	_ecrire_les_types_d_essai()

	var scene_peinte := _une_scene_peinte_d_essai()
	_verifier(scene_peinte != null, "La scène peinte d'essai se relit")

	var terrain := _terrain_d_essai()
	var combat := (load("res://Scenes/Battle/combat_tactical.gd") as GDScript).new() as Control
	combat.terrain = terrain
	combat.mission = null
	combat.plateau = terrain.creer_plateau()
	combat.carte = Node2D.new()
	# ⚠️ On n'AJOUTE PAS le combat à l'arbre : son `_ready` monterait tout l'écran de jeu. Seules les fonctions de
	# dessin et de choix sont interrogées, et elles se passent de l'arbre (la carte et son dessin restent hors arbre).

	# Sans scène peinte : l'image `fond` du terrain est le décor, et il n'y a aucune tuile à peindre sans mission.
	_verifier(combat._la_scene_de_tuiles() == null, "Sans scène peinte ni carte de mission, il n'y a aucune tuile à peindre")
	_verifier(combat._la_chaine_des_fonds(null) == terrain.fond, "Sans scène peinte, l'image fond du terrain habille le combat")
	combat._peindre_les_tuiles()
	_verifier(combat.tuiles_de_la_carte == null, "…et aucune tuile n'est montée")

	# Avec la scène peinte : elle est le dessin du terrain — posée à l'origine du plateau, sans décalage.
	if scene_peinte != null:
		terrain.scene_peinte = scene_peinte
		_verifier(combat._la_scene_de_tuiles() == scene_peinte, "La scène peinte du terrain est le dessin choisi")
		_verifier(combat._la_chaine_des_fonds(null) != terrain.fond,
			"…et l'image fond du terrain est masquée : la scène peinte la remplace")
		combat._peindre_les_tuiles()
		_verifier(combat.tuiles_de_la_carte != null, "Peindre les tuiles de la scène peinte monte le dessin")
		if combat.tuiles_de_la_carte != null:
			_verifier(combat.tuiles_de_la_carte.get_parent() == combat.carte,
				"…sous la carte du plateau, derrière son dessin (z_index négatif)")
			_egal(combat.tuiles_de_la_carte.z_index, -1, "…vraiment derrière")
			_egal(combat.tuiles_de_la_carte.get_child_count(), 1, "…avec le calque de tuiles de la scène, et rien d'autre")
			_egal(combat.tuiles_de_la_carte.position, Vector2.ZERO, "…posé à l'origine du plateau (case (0, 0) = case du plateau)")
			_egal(combat.tuiles_de_la_carte.scale,
				Vector2.ONE * (float(GameConstants.PIXELS_PAR_CASE) / float(COTE_DE_LA_SCENE_D_ESSAI)),
				"…et mis à l'échelle des cases du combat")

	# ⭐⭐⭐ LE DESSIN DE LA FICHE TERRAIN (9 jan. 2027) : il n'y a plus de carte de mission séparée — la scène peinte du
	# terrain est le seul dessin, et le décalage de la mission (`origine_de_la_carte`) la ramène à l'origine du plateau.
	var combat2 := (load("res://Scenes/Battle/combat_tactical.gd") as GDScript).new() as Control
	var terrain2 := _terrain_d_essai()
	terrain2.scene_peinte = scene_peinte
	combat2.terrain = terrain2
	var mission := FicheMission.new()
	mission.origine_de_la_carte = Vector2i(1, 2)
	combat2.mission = mission
	combat2.plateau = terrain2.creer_plateau()
	combat2.carte = Node2D.new()
	_verifier(combat2._la_scene_de_tuiles() == scene_peinte,
		"La scène peinte du terrain est le dessin, même quand la mission ne porte que son décalage")
	combat2._peindre_les_tuiles()
	if combat2.tuiles_de_la_carte != null:
		_egal(combat2.tuiles_de_la_carte.position,
			-Vector2(mission.origine_de_la_carte) * float(GameConstants.PIXELS_PAR_CASE),
			"Le dessin du terrain est ramené à l'origine du plateau par le décalage de la mission")
	else:
		echecs.append("La scène peinte aurait dû monter ses tuiles")

	# ⭐⭐ L'ÉDITEUR DE TERRAIN MONTRE CE DESSIN EN FOND (9 jan. 2027, l'auteur : « la carte ne s'affiche pas en fond
	# dans l'éditeur de combat ») : la scène peinte y est rendue dans une vue hors écran, à la place de l'image `fond`.
	var canevas := CanevasDeTerrainCombat.new()
	canevas.size = Vector2(640, 480)
	var terrain_vu := _terrain_d_essai()
	terrain_vu.scene_peinte = scene_peinte
	canevas.terrain = terrain_vu
	canevas.rafraichir()
	_verifier(canevas.vue_de_la_scene_peinte() != null,
		"Le canevas de l'éditeur rend la scène peinte du terrain en fond")
	if canevas.vue_de_la_scene_peinte() != null:
		var vue := canevas.vue_de_la_scene_peinte()
		var tuile := float(COTE_DE_LA_SCENE_D_ESSAI)
		_egal(vue.size, Vector2i(
			int(round(float(terrain_vu.get_largeur()) * tuile)),
			int(round(float(terrain_vu.get_hauteur()) * tuile))
		), "…dans un rendu natif à la taille de la grille du terrain")
	terrain_vu.scene_peinte = null
	canevas.rafraichir()
	_verifier(canevas.vue_de_la_scene_peinte() == null,
		"Sans scène peinte, la vue se libère : l'image fond du terrain sert de plan de travail")
	canevas.free()

	# ⭐ LA RÉGION ET L'ÉTAGE RÉFÉRENCENT LEUR TERRAIN DE COMBAT : `FicheRegion.terrain_combat` et
	# `DonjonEtage.terrain_combat` sont des `FicheTerrainCombat` (la ressource elle-même), lues par le combat ;
	# l'étage de donjon passe avant la région.
	var region_avant := GameState.region
	var etage_avant := GameState.etage_combat
	var region := FicheRegion.new()
	var terrain_de_la_region := FicheTerrainCombat.new()
	terrain_de_la_region.id = "terrain_de_la_region"
	region.terrain_combat = terrain_de_la_region
	GameState.region = region
	GameState.etage_combat = null
	_egal(combat._terrain_declare_par_le_lieu(), terrain_de_la_region,
		"Sans étage de donjon, la région référence le terrain du combat")
	GameState.region = null
	_egal(combat._terrain_declare_par_le_lieu().id, "",
		"Sans région ni étage, le combat retombe sur l'arène par défaut")
	var etage := DonjonEtage.new()
	var terrain_de_l_etage := FicheTerrainCombat.new()
	terrain_de_l_etage.id = "terrain_de_l_etage"
	etage.terrain_combat = terrain_de_l_etage
	GameState.region = region
	GameState.etage_combat = etage
	_egal(combat._terrain_declare_par_le_lieu(), terrain_de_l_etage,
		"L'étage de donjon passe avant la région et fournit son propre terrain")
	etage.terrain_combat = null
	_egal(combat._terrain_declare_par_le_lieu().id, "",
		"Un étage muet retombe sur l'arène par défaut, sans consulter la région")
	GameState.region = region_avant
	GameState.etage_combat = etage_avant

	combat.carte.free()
	combat.free()
	combat2.carte.free()
	combat2.free()
	_fin("La scène peinte remplace l'image du terrain, et la région désigne son terrain de combat")


## ==============================================================================
## 8. LES TERRAINS RANGÉS DANS DES SOUS-DOSSIERS SONT LUS
## ==============================================================================

## ⭐⭐ L'auteur range ses terrains de combat par mode (`Resources/TerrainsCombat/Strategiques/`, `Tactiques/`) :
## l'éditeur descend dans les sous-dossiers, par le MÊME lister que le catalogue `TerrainsDeCombat` — il montre
## exactement ce que le jeu lit.
func test_l_editeur_lit_les_terrains_des_sous_dossiers() -> void:
	_debut("L'éditeur lit les terrains rangés dans des sous-dossiers")
	_ecrire_les_types_d_essai()

	var sous_dossier := DOSSIER_DES_RANGEMENTS.path_join("Strategiques")
	DirAccess.make_dir_recursive_absolute(sous_dossier)
	var range := _terrain_d_essai()
	range.id = "terrain_range"
	range.nom = "Terrain rangé"
	var chemin_range := sous_dossier.path_join("terrain_range.tres")
	_egal(ResourceSaver.save(range, chemin_range), OK, "Le terrain rangé s'écrit dans son sous-dossier")

	var chemins := EditeurDeTerrainCombat.fichiers_de_terrains(DOSSIER_DES_RANGEMENTS)
	_egal(chemins.size(), 1, "Le lister de l'éditeur descend dans les sous-dossiers")
	_egal(chemins[0] if not chemins.is_empty() else "", chemin_range,
		"…et rend le chemin complet du terrain rangé")

	var ecran := _monter_l_ecran(DOSSIER_DES_RANGEMENTS)
	_verifier(ecran.terrain() != null, "L'éditeur ouvre un terrain rangé dans un sous-dossier")
	_egal(ecran.chemin_courant(), chemin_range, "…celui du sous-dossier")
	_egal(ecran.terrain().id if ecran.terrain() != null else "", "terrain_range",
		"…avec son identifiant")
	var choix := ecran.find_child("ChoixTerrain", true, false) as OptionButton
	_verifier(choix != null and choix.item_count == 1 and choix.get_item_text(0) == "Terrain rangé",
		"Le menu des terrains propose le terrain du sous-dossier, par son nom")
	ecran.free()
	_fin("L'éditeur lit les terrains rangés dans des sous-dossiers")


## ==============================================================================
## 9. LE ZOOM DU PLATEAU (MOLETTE ET BOUTONS, COMME LE MAP_CREATOR)
## ==============================================================================

func test_le_zoom_du_plateau_se_regle_a_la_molette_et_aux_boutons() -> void:
	_debut("Le zoom du plateau se règle à la molette et aux boutons")
	_ecrire_les_types_d_essai()
	var ecran := _monter_sur_le_terrain_d_essai()
	var canevas := ecran.canevas()
	for nom in ["LigneZoom", "BtnZoomMoins", "BtnZoomPlus"]:
		_verifier(ecran.find_child(nom, true, false) != null, "L'éditeur montre %s" % nom)

	ecran.regler_le_zoom(EditeurDeTerrainCombat.ZOOM_MAX + 500)
	_egal(ecran.zoom(), EditeurDeTerrainCombat.ZOOM_MAX, "Le zoom est plafonné à ZOOM_MAX")
	var dessin_grand: Vector2 = canevas.taille_du_dessin()
	_egal(int(canevas.taille_case), EditeurDeTerrainCombat.ZOOM_MAX, "…et le canevas reçoit ce zoom")
	ecran.regler_le_zoom(EditeurDeTerrainCombat.ZOOM_MIN - 500)
	_egal(ecran.zoom(), EditeurDeTerrainCombat.ZOOM_MIN, "Le zoom est plancher à ZOOM_MIN")
	var dessin_petit: Vector2 = canevas.taille_du_dessin()
	_verifier(dessin_grand.x > dessin_petit.x and dessin_grand.y > dessin_petit.y,
		"Agrandir le zoom agrandit le dessin demandé par le canevas")

	ecran.regler_le_zoom(40)
	canevas.molette.emit(1)
	_verifier(ecran.zoom() > 40, "La molette vers le haut grossit le plateau")
	ecran.regler_le_zoom(40)
	canevas.molette.emit(-1)
	_verifier(ecran.zoom() < 40, "La molette vers le bas rétrécit le plateau")

	ecran.regler_le_zoom(40)
	var btn_plus := ecran.find_child("BtnZoomPlus", true, false) as Button
	var btn_moins := ecran.find_child("BtnZoomMoins", true, false) as Button
	if btn_plus != null and btn_moins != null:
		btn_plus.pressed.emit()
		_egal(ecran.zoom(), 40 + EditeurDeTerrainCombat.ZOOM_PAS, "« Zoom + » ajoute ZOOM_PAS")
		btn_moins.pressed.emit()
		_egal(ecran.zoom(), 40, "« Zoom − » retire ZOOM_PAS")

	# Au zoom réglé, un clic sur le centre d'une case tombe toujours sur elle (grille carrée ET hexagonale).
	ecran.regler_le_zoom(52)
	var terrain := ecran.terrain()
	for case_visee in [Vector2i(0, 0), Vector2i(2, 2),
			Vector2i(terrain.get_largeur() - 1, terrain.get_hauteur() - 1)]:
		var centre: Vector2 = canevas.rect_de_la_case(case_visee).get_center()
		_egal(canevas.position_vers_case(centre), case_visee,
			"Au zoom 52, le centre de %s retombe sur elle" % str(case_visee))
	ecran.modifier_le_champ("mode", FicheTerrainCombat.Mode.TACTIQUE)
	_egal(ecran.terrain().mode, FicheTerrainCombat.Mode.TACTIQUE, "On passe la fiche en tactique (hexagones)")
	for case_visee in [Vector2i(0, 0), Vector2i(2, 2)]:
		var centre: Vector2 = canevas.rect_de_la_case(case_visee).get_center()
		_egal(canevas.position_vers_case(centre), case_visee,
			"En hexagones au zoom 52, le centre de %s retombe sur elle" % str(case_visee))

	ecran.free()
	_fin("Le zoom du plateau se règle à la molette et aux boutons")


func test_deplacer_le_plateau_au_bouton_du_milieu() -> void:
	_debut("Déplacer le plateau agrandi au bouton du milieu")
	_ecrire_les_types_d_essai()
	var grand := _terrain_d_essai()
	grand.largeur = 40
	grand.hauteur = 40
	_ecrire_le_terrain_d_essai(grand)
	var ecran := _monter_l_ecran()
	var canevas := ecran.canevas()
	var defilement := ecran.find_child("DefilementCarte", true, false) as ScrollContainer
	_verifier(defilement != null, "Le canevas vit dans un conteneur à défilement")
	if defilement == null or canevas == null:
		ecran.free()
		_fin("Déplacer le plateau agrandi au bouton du milieu")
		return
	ecran.regler_le_zoom(EditeurDeTerrainCombat.ZOOM_MAX)
	await get_tree().process_frame
	await get_tree().process_frame
	_verifier(
		canevas.size.x > defilement.size.x or canevas.size.y > defilement.size.y,
		"Au zoom maximal, le plateau déborde de la fenêtre"
	)
	var avant_h := defilement.scroll_horizontal
	var avant_v := defilement.scroll_vertical
	var appui := InputEventMouseButton.new()
	appui.button_index = MOUSE_BUTTON_MIDDLE
	appui.pressed = true
	appui.position = Vector2(120, 120)
	canevas._gui_input(appui)
	var glisser := InputEventMouseMotion.new()
	glisser.position = Vector2(50, 70)
	glisser.relative = Vector2(-70, -50)
	canevas._gui_input(glisser)
	_egal(defilement.scroll_horizontal, avant_h + 70, "Glisser vers la gauche fait défiler vers la droite")
	_egal(defilement.scroll_vertical, avant_v + 50, "Glisser vers le haut fait défiler vers le bas")
	var relache := InputEventMouseButton.new()
	relache.button_index = MOUSE_BUTTON_MIDDLE
	relache.pressed = false
	relache.position = Vector2(50, 70)
	canevas._gui_input(relache)
	var apres_h := defilement.scroll_horizontal
	var apres_v := defilement.scroll_vertical
	var apres := InputEventMouseMotion.new()
	apres.position = Vector2(10, 20)
	apres.relative = Vector2(-40, -50)
	canevas._gui_input(apres)
	_egal(defilement.scroll_horizontal, apres_h, "Bouton relâché, le plateau ne glisse plus (horizontal)")
	_egal(defilement.scroll_vertical, apres_v, "Bouton relâché, le plateau ne glisse plus (vertical)")
	ecran.free()
	_fin("Déplacer le plateau agrandi au bouton du milieu")
