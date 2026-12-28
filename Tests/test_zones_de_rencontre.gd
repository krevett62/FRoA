extends Node

## ⭐⭐⭐ LES ZONES DE RENCONTRE (13 janv. 2027) : chaque zone peinte sur la grille d'un niveau porte SA
## table (rencontres ET trésors), et une case sans zone garde la table de l'étage.
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT EST LA MÉCANIQUE, JAMAIS UN CONTENU : qu'une case peinte soit lue
## par le jeu (`DonjonEtage.table_de_rencontre_pour`), que le donjon demande la table de la case où se tient
## l'équipe (`Dungeon.table_de_rencontre_ici`), que peindre une zone ne touche PAS le code de la case, que
## le clic droit en mode zone n'efface que la zone, que retirer une zone rende ses cases à l'étage, et que
## l'enregistrement écrive le tout dans le fichier du niveau.
##
## ⚠️⚠️⚠️ RIEN D'ICI N'ÉCRIT UN OCTET DANS `res://Resources/` : tout naît dans
## `user://test_tmp/zones_de_rencontre/`, et l'empreinte des dossiers du projet est comparée avant/après.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const CHEMIN_DONJON: String = "res://Scenes/Dungeon/dungeon.gd"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/zones_de_rencontre"

var echecs: Array[String] = []


func _init() -> void:
	# ⚠️ Cette suite n'appelle jamais GameState.sauvegarder_partie et ne lit ni Options ni les régions :
	# tout ce qu'elle écrit passe par DOSSIER_DES_ESSAIS.
	pass


## ==============================================================================
## 1. LA RÈGLE DU NIVEAU — une seule porte, lue par le jeu
## ==============================================================================

func test_la_table_d_une_case_suit_sa_zone_puis_la_table_de_l_etage() -> void:
	var titre := "Une case peinte tire dans la table de sa zone ; une case sans zone, dans celle de l'étage"
	_debut(titre)

	var defaut := FicheRencontre.new()
	var zone := FicheRencontre.new()
	var etage := DonjonEtage.new()
	etage.table_rencontre = defaut
	etage.tables_rencontres.append(zone)

	var case_peinte := Vector2i(3, 2)
	var case_libre := Vector2i(1, 1)
	etage.zones_rencontres[case_peinte] = 0

	_egal(etage.index_de_zone(case_peinte), 0, "La case peinte porte la zone 0")
	_egal(etage.index_de_zone(case_libre), -1, "Une case non peinte n'appartient à aucune zone")
	_egal(
		etage.table_de_rencontre_pour(case_peinte), zone,
		"⭐⭐⭐ La case peinte tire dans la table de SA zone"
	)
	_egal(
		etage.table_de_rencontre_pour(case_libre), defaut,
		"⭐⭐ Une case sans zone garde la table de l'étage"
	)

	# Une zone dont l'index ne désigne plus rien (ou dont la table est nulle) rend la main à l'étage :
	# une donnée abîmée à la main ne doit jamais faire tomber le tirage.
	var case_orpheline := Vector2i(4, 4)
	etage.zones_rencontres[case_orpheline] = 7
	_egal(
		etage.table_de_rencontre_pour(case_orpheline), defaut,
		"⚠️ Un index de zone hors du tableau retombe sur la table de l'étage"
	)
	etage.tables_rencontres.append(null)
	var case_sans_table := Vector2i(5, 5)
	etage.zones_rencontres[case_sans_table] = 1
	_egal(
		etage.table_de_rencontre_pour(case_sans_table), defaut,
		"⚠️ Une zone sans table retombe sur la table de l'étage"
	)

	# Sans table de repli, une case sans zone ne rend RIEN (l'étage ne tire pas).
	etage.table_rencontre = null
	_verifier(
		etage.table_de_rencontre_pour(case_libre) == null,
		"Sans table d'étage, une case sans zone ne rend aucune table"
	)
	_egal(
		etage.table_de_rencontre_pour(case_peinte), zone,
		"…mais une case peinte tire toujours dans sa zone"
	)

	_fin(titre)


## ==============================================================================
## 2. LE DONJON — la table de la case où se tient l'équipe
## ==============================================================================

func test_le_donjon_choisit_la_table_de_la_case_ou_se_tient_l_equipe() -> void:
	var titre := "Le donjon demande la table de la case où se tient l'équipe"
	_debut(titre)

	var defaut := FicheRencontre.new()
	var zone := FicheRencontre.new()
	var etage := DonjonEtage.new()
	etage.table_rencontre = defaut
	etage.tables_rencontres.append(zone)
	etage.zones_rencontres[Vector2i(3, 2)] = 0

	# ⚠️ Le donjon est monté NU (sans `_ready`) : la porte `table_de_rencontre_ici` ne lit que
	# `etage_actuel` et `pos_joueur`, c'est ce qui la rend vérifiable sans lancer de scène.
	var donjon: Node = (load(CHEMIN_DONJON) as GDScript).new()
	donjon.set("etage_actuel", etage)
	donjon.set("pos_joueur", Vector2i(1, 1))
	_egal(
		donjon.call("table_de_rencontre_ici"), defaut,
		"⭐⭐ Sur une case sans zone, le donjon tire dans la table de l'étage"
	)
	donjon.set("pos_joueur", Vector2i(3, 2))
	_egal(
		donjon.call("table_de_rencontre_ici"), zone,
		"⭐⭐⭐ En passant sur une case peinte, le donjon tire dans la table de la zone"
	)
	donjon.set("etage_actuel", null)
	_verifier(
		donjon.call("table_de_rencontre_ici") == null,
		"Sans étage ouvert, le donjon ne demande aucune table"
	)
	donjon.free()
	_fin(titre)


## ==============================================================================
## 3. L'ÉDITEUR — peindre, effacer, retirer, enregistrer, redimensionner
## ==============================================================================

func test_le_map_creator_peint_et_efface_les_zones() -> void:
	var titre := "L'éditeur de cartes peint des zones sans toucher au code, les efface, les enregistre"
	_debut(titre)
	var avant := _empreinte_des_donnees_du_projet()
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(
		ecran.nouveau("niveau zones", DOSSIER_DES_ESSAIS), OK,
		"Un niveau neuf s'écrit dans le dossier d'essai"
	)
	var etage := ecran.etage()
	if etage == null:
		ecran.free()
		_fin(titre)
		return

	# Deux tables d'essai, chacune dans son fichier (comme en vrai).
	var table_a := _table_d_essai("table_a")
	var table_b := _table_d_essai("table_b")
	_verifier(table_a != null and table_b != null, "Les deux tables d'essai se sont écrites")

	# 1. Ajouter des zones, leur donner une table.
	_egal(ecran.ajouter_une_zone(table_a), 0, "⭐ La première zone ajoutée porte l'index 0")
	_egal(ecran.ajouter_une_zone(table_b), 1, "…la suivante l'index 1")
	_egal(ecran.etage().tables_rencontres.size(), 2, "L'étage porte les deux zones")

	# 2. Choisir une zone comme brosse, et peindre : le CODE NE BOUGE PAS.
	var case_peinte := Vector2i(3, 3)
	_egal(etage.get_code_case(case_peinte), CodesDonjon.SOL, "La case d'essai est du sol au départ")
	ecran.choisir_zone(0)
	_egal(ecran.brosse_zone(), 0, "⭐⭐ Choisir la zone 0 allume sa brosse")
	_verifier(ecran.peindre_zone(case_peinte), "⭐⭐ Peindre une zone change quelque chose")
	_egal(etage.zones_rencontres.get(case_peinte, -1), 0, "⭐⭐⭐ La case porte la zone 0")
	_egal(
		etage.get_code_case(case_peinte), CodesDonjon.SOL,
		"⭐⭐⭐ PEINDRE UNE ZONE NE CHANGE PAS LE CODE DE LA CASE"
	)
	_verifier(ecran.est_modifie(), "Peindre une zone marque le niveau MODIFIÉ")
	_verifier(not ecran.peindre_zone(case_peinte), "Repeindre la même zone ne change rien")
	_verifier(not ecran.peindre_zone(Vector2i(-1, 0)), "⚠️ Hors de la grille, la brosse de zone ne peint rien")

	# 3. Le clic gauche / droit en mode zone : gauche peint, droit n'efface QUE la zone.
	var case_clic := Vector2i(4, 3)
	etage.evenements_cases[case_clic] = {"type": "TEXTE", "message": "Essai"}
	ecran._sur_clic_de_case(case_clic, MOUSE_BUTTON_LEFT)
	_egal(etage.zones_rencontres.get(case_clic, -1), 0, "⭐⭐ Le clic gauche en mode zone peint la zone")
	ecran._sur_clic_de_case(case_clic, MOUSE_BUTTON_RIGHT)
	_verifier(
		not etage.zones_rencontres.has(case_clic),
		"⭐⭐ Le clic droit en mode zone EFFACE la zone de la case"
	)
	_verifier(
		etage.evenements_cases.has(case_clic),
		"⭐⭐ …et ne touche NI à l'événement NI au code de la case"
	)
	_egal(etage.get_code_case(case_clic), CodesDonjon.SOL, "…le code reste du sol")

	# 4. Choisir un code de base quitte le mode zone : le clic peint le code, pas une zone.
	ecran.choisir_brosse(CodesDonjon.COFFRE)
	_egal(ecran.brosse_zone(), -1, "⭐⭐ Choisir une brosse de base quitte le mode zone")
	ecran._sur_clic_de_case(Vector2i(5, 3), MOUSE_BUTTON_LEFT)
	_egal(etage.get_code_case(Vector2i(5, 3)), CodesDonjon.COFFRE, "Le clic peint le code de la brosse")
	_verifier(
		not etage.zones_rencontres.has(Vector2i(5, 3)),
		"…et n'ajoute aucune zone"
	)

	# 5. Chaque case peinte tire bien dans la table de SA zone (la lecture du jeu).
	ecran.choisir_zone(1)
	ecran.peindre_zone(Vector2i(6, 3), 1)
	_egal(
		etage.table_de_rencontre_pour(Vector2i(6, 3)), table_b,
		"⭐⭐ Une case de la zone 1 tire dans la table de la zone 1"
	)
	_egal(
		etage.table_de_rencontre_pour(Vector2i(1, 1)), etage.table_rencontre,
		"…et une case sans zone, dans celle de l'étage"
	)

	# 6. Retirer la zone 0 : ses cases retombent sur l'étage, la zone 1 glisse à l'index 0.
	_verifier(ecran.retirer_la_zone(0), "⭐⭐ Retirer une zone marche")
	_verifier(
		not etage.zones_rencontres.has(case_peinte),
		"⭐⭐ Les cases de la zone retirée redeviennent sans zone"
	)
	_egal(
		etage.zones_rencontres.get(Vector2i(6, 3), -1), 0,
		"⭐ La zone suivante glisse d'un cran (l'ancienne zone 1 devient la zone 0)"
	)
	_egal(
		etage.table_de_rencontre_pour(Vector2i(6, 3)), table_b,
		"…et garde sa table"
	)
	_verifier(
		etage.tables_rencontres.size() == 1,
		"…le tableau des tables n'en garde qu'une"
	)

	# 7. Enregistrer : la zone et sa table sont dans le FICHIER, relu sur le disque.
	_egal(ecran.enregistrer(), OK, "⭐⭐ « Enregistrer » écrit le fichier du niveau")
	var relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(relu != null, "Le fichier se relit comme un DonjonEtage")
	if relu != null:
		_egal(relu.tables_rencontres.size(), 1, "⭐ Le fichier porte la table de zone")
		_verifier(
			relu.tables_rencontres[0] != null and relu.tables_rencontres[0].resource_path == table_b.resource_path,
			"⭐ …la même, relue depuis son fichier"
		)
		_egal(
			relu.zones_rencontres.get(Vector2i(6, 3), -1), 0,
			"⭐ Le fichier porte la case peinte et sa zone"
		)
		_verifier(
			not relu.zones_rencontres.has(case_peinte),
			"…et pas la case de la zone retirée"
		)

	# 8. Redimensionner : une zone peinte hors de la grille retaillée s'en va comme les événements.
	ecran.choisir_zone(0)
	var case_loin := Vector2i(etage.get_largeur() - 2, etage.get_hauteur() - 2)
	ecran.peindre_zone(case_loin, 0)
	_verifier(etage.zones_rencontres.has(case_loin), "Une case de bord porte la zone avant le retaillage")
	ecran.redimensionner(5, 5)
	_verifier(
		not ecran.etage().zones_rencontres.has(case_loin),
		"⭐⭐ Redimensionner retire les zones peintes hors de la nouvelle grille"
	)

	# ⚠️⚠️⚠️ LA PREUVE QUI COMPTE : aucun fichier de res://Resources/ n'a bougé d'un octet.
	_egal(_empreinte_des_donnees_du_projet(), avant, "⚠️⚠️⚠️ LES DONNÉES DU PROJET N'ONT PAS BOUGÉ")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## 4. LES REPROCHES — ce qui coince se dit
## ==============================================================================

func test_les_reproches_parlent_des_zones_en_peine() -> void:
	var titre := "Une zone sans table ou une case à zone orpheline se dit dans les reproches"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau reproches", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	var etage := ecran.etage()
	if etage == null:
		ecran.free()
		_fin(titre)
		return

	ecran.ajouter_une_zone(null)
	_verifier(
		_a_un_reproche(ecran.avertissements(), "zone de rencontre"),
		"⭐⭐ Une zone sans table est signalée"
	)
	etage.tables_rencontres[0] = _table_d_essai("table_reproche")
	etage.zones_rencontres[Vector2i(3, 3)] = 5
	_verifier(
		_a_un_reproche(ecran.avertissements(), "n'existe plus"),
		"⭐⭐ Une case peinte d'une zone qui n'existe plus est signalée"
	)

	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

func _monter_l_ecran() -> EditeurDeCarte:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	return ecran


## Une FicheRencontre d'essai écrite dans le dossier de test (son fichier, comme une vraie table du projet).
func _table_d_essai(nom: String) -> FicheRencontre:
	var table := FicheRencontre.new()
	var chemin := DOSSIER_DES_ESSAIS.path_join(nom + ".tres")
	if ResourceSaver.save(table, chemin) != OK:
		return null
	table.take_over_path(chemin)
	return table


func _a_un_reproche(liste: Array[String], sujet: String) -> bool:
	for phrase in liste:
		if phrase.contains(sujet):
			return true
	return false


func _preparer_le_dossier_de_test() -> void:
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)


## ⚠️ On ne vide que le dossier de CET essai, jamais user://test_tmp en entier.
func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_DES_ESSAIS)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(sous_dossier))


func _texte_du_fichier(chemin: String) -> String:
	var acces := FileAccess.open(chemin, FileAccess.READ)
	return "" if acces == null else acces.get_as_text()


## L'empreinte des dossiers que l'éditeur peut écrire : prouve qu'aucun essai n'y a touché.
func _empreinte_des_donnees_du_projet() -> String:
	var empreintes: Array[String] = []
	for dossier in [EditeurDeCarte.DOSSIER_DES_ETAGES, EditeurDeCarte.DOSSIER_DES_PLACEABLES]:
		for chemin in CatalogueDeDonnees.fichiers([dossier]):
			empreintes.append(chemin + ":" + str(_texte_du_fichier(chemin).hash()))
	return "\n".join(PackedStringArray(empreintes))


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
