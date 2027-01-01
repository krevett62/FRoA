extends Node

## ⭐⭐⭐ LA FICHE TERRAIN → MISSION (21 déc. 2026, refonte du 9 jan. 2027 : « la ficheMission d'un niveau doit maintenant
## se lier à la ficheTerrainsCombat, c'est elle qui contient tout désormais »). Une fiche de terrain stratÉgique
## (`FicheTerrainCombat`) porte TOUT le champ de bataille — mode, dimensions, murs, coûts, types, dessin — et sa
## scène peinte (`scene_peinte`) porte ses camps ; `CarteStrategique.mission_de` en fait une `FicheMission` sans
## script, et `mission_complete` recouvre cette base de ce que la mission a écrit.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET C'EST LE CŒUR :
##   1. LA FICHE EST LA SEULE SOURCE DU TERRAIN : une fiche de 4 × 3 avec ses murs et ses coûts, dont la scène peinte
##      n'est peinte que sur 2 × 1 dans un coin, rend un plateau de 4 × 3 avec les murs et coûts de la FICHE ;
##   2. LE DÉCALAGE : une carte dessinée à partir d'une autre case que (0, 0) rend des cases RAMENÉES à l'origine du
##      plateau — places, zone, ennemis ;
##   3. chaque ennemi posé sur une carte donne UNE créature, à SA case, avec son chemin (c'est ce que l'arène lit pour
##      pré-remplir ses rangées) ;
##   4. une fiche sans équipe ne prête personne, une fiche nulle ne rend rien, et une mission liée à une fiche garde
##      ses champs (identité, script, camps) par-dessus la base ;
##   5. les FICHES DU PROJET se lisent : chacune a un plateau, et quand elle porte une scène peinte, ses places sont
##      exactement le nombre de slots qu'elle déclare et ses ennemis tiennent dans le plateau.
##
## ⚠️ AUCUNE DONNÉE DE L'AUTEUR N'EST RECOPIÉE : les fiches et scènes d'essai sont MONTÉES ICI, et ce qu'on vérifie
## sur les siennes, ce sont des INVARIANTS — jamais ses cases à elle.

## Les scènes et fiches d'essai s'écrivent ICI, et nulle part ailleurs : le dossier temporaire des essais du projet.
const DOSSIER_D_ESSAI := "user://test_tmp"
const CARTE_D_ESSAI := "user://test_tmp/carte_d_essai.tscn"
const TERRAIN_D_ESSAI := "user://test_tmp/terrain_d_essai.tres"
## Une texture du projet, pour faire un TileSet d'essai sans en inventer un.
const TEXTURE_DE_TUILES := "res://Assets/Textures/Tilesets/FE-Sets/FE_Set12.png"

var echecs: Array[String] = []


func _rediriger_les_ecritures() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_D_ESSAI)
	GameState.dossier_sauvegardes = "user://test_tmp/sauvegardes"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://test_tmp/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://test_tmp/regions"


func _debut(nom_test: String) -> void:
	_rediriger_les_ecritures()
	echecs.clear()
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
		echecs.append("%s (attendu %s, obtenu %s)" % [message, str(attendu), str(valeur)])


## Écrit la scène d'essai dans `CARTE_D_ESSAI`, puis la fiche terrain qui la désigne dans `TERRAIN_D_ESSAI`, et rend
## la fiche RELUE DU DISQUE : c'est elle que `CarteStrategique` lira, exactement comme une fiche de l'auteur.
##
## `largeur` et `hauteur` sont ceux de la FICHE, volontairement plus grands que le dessin (2 × 1) : c'est ce qui
## prouve que la fiche est la seule source du terrain.
func _ecrire_la_fiche_d_essai(carte: PackedScene, largeur: int = 4, hauteur: int = 3) -> FicheTerrainCombat:
	_egal(ResourceSaver.save(carte, CARTE_D_ESSAI), OK, "La carte d'essai s'écrit (%s)" % CARTE_D_ESSAI)
	var fiche := FicheTerrainCombat.new()
	fiche.id = "fiche_d_essai"
	fiche.nom = "Fiche d'essai"
	fiche.mode = FicheTerrainCombat.Mode.STRATEGIQUE
	fiche.scene_peinte = load(CARTE_D_ESSAI) as PackedScene
	fiche.largeur = largeur
	fiche.hauteur = hauteur
	fiche.murs.append(Vector2i(0, 2))
	fiche.couts[Vector2i(1, 2)] = 3
	_egal(ResourceSaver.save(fiche, TERRAIN_D_ESSAI), OK, "La fiche d'essai s'écrit (%s)" % TERRAIN_D_ESSAI)
	var relue := ResourceLoader.load(TERRAIN_D_ESSAI, "", ResourceLoader.CACHE_MODE_IGNORE)
	_verifier(relue is FicheTerrainCombat, "La fiche d'essai se relit comme une FicheTerrainCombat")
	return relue as FicheTerrainCombat


## ==============================================================================
## 1. LA FICHE PORTE TOUT, ET SA SCÈNE DONNE LE DÉCALAGE
## ==============================================================================

## UNE CARTE MONTÉE DANS UN COIN : ses tuiles commencent à (5, 5), sa zone et ses unités aussi. Une carte dessinée là
## doit pourtant se jouer à partir de (0, 0) sur le plateau, sinon tout serait décalé de cinq cases en bas à droite —
## et c'est exactement ce que ce montage met sous le nez.
##
## ⚠️ Les tuiles de la carte d'essai sont VOLONTAIREMENT sans collision : ce que ce test mesure, c'est le décalage des
## CASES, pas la lecture des murs.
func test_une_fiche_porte_tout_et_sa_scene_donne_le_decalage() -> void:
	_debut("une fiche porte tout le terrain, et sa scène peinte donne le décalage")

	var fiche := _ecrire_la_fiche_d_essai(_une_carte_de_montage(Vector2i(5, 5)))
	_verifier(fiche != null, "La fiche d'essai se relit")
	if fiche == null:
		_fin("une fiche porte tout le terrain, et sa scène peinte donne le décalage")
		return

	var mission := CarteStrategique.mission_de(fiche)
	_verifier(mission != null, "La fiche rend une mission")
	if mission == null or mission.terrain == null:
		echecs.append("La mission rendue doit porter un terrain")
		_fin("une fiche porte tout le terrain, et sa scène peinte donne le décalage")
		return

	# ⭐⭐ LA FICHE EST LA SEULE SOURCE DU TERRAIN : 4 × 3, ses murs, ses coûts — le dessin ne fait que 2 × 1.
	_verifier(mission.terrain != fiche, "La mission rend une COPIE du terrain : la fiche du disque n'est jamais touchée")
	_egal(Vector2i(mission.terrain.largeur, mission.terrain.hauteur), Vector2i(4, 3),
		"Le plateau prend les dimensions de la FICHE, pas celles du dessin")
	_egal(mission.terrain.mode, FicheTerrainCombat.Mode.STRATEGIQUE, "…et son mode")
	_egal(mission.terrain.murs, fiche.murs, "…et les murs de la fiche")
	_egal(mission.terrain.couts.get(Vector2i(1, 2), 0), 3, "…et les coûts de la fiche")
	_verifier(mission.script_de_mission.is_empty(), "Une mission venue d'une simple fiche n'a aucun script")
	_egal(mission.origine_de_la_carte, Vector2i(5, 5), "Le décalage vient du rectangle utilisé de la scène peinte")

	# ⭐⭐⭐ LES PLACES DE LA TROUPE RESTENT CELLES DES SLOTS : les deux slots étaient à (5,5) et (6,5) ⇒ (0,0) et
	# (1,0) sur le plateau. ⚠️⚠️ LA ZONE PEINTE EST UNE AUTRE CHOSE, ET ELLE A SON PROPRE CHAMP.
	_egal(mission.cases_de_la_troupe, _des_cases([Vector2i(0, 0), Vector2i(1, 0)]),
		"Les places de la troupe sont celles des slots, ramenées à l'origine du plateau")
	_egal(mission.zone_de_la_troupe, _des_cases([Vector2i(0, 0)]),
		"La zone de déploiement peinte est ramenée à l'origine du plateau")

	# Et les ennemis : celui de la carte est posé sur la case (6,5) du dessin ⇒ (1,0) sur le plateau.
	_egal(mission.ennemis.size(), 1, "La fiche d'essai porte un ennemi")
	if mission.ennemis.size() == 1:
		var entree: Dictionary = mission.ennemis[0]
		_egal(_case_de(entree), Vector2i(1, 0), "…posé sur SA case, ramenée elle aussi")
		_egal(int(entree.get("quantite", 0)), 1, "…et c'est une créature, pas un groupe")
		_verifier(not str(entree.get("chemin", "")).is_empty(),
			"…et elle dit d'où vient sa fiche (c'est ce que l'arène met dans ses listes)")

	# ⭐⭐⭐ LA ZONE DU CAMP D'EN FACE, RAMENÉE ELLE AUSSI : la carte porte DEUX zones de déploiement, la même case
	# pour toutes les deux — une sous l'équipe, une sous les ennemis. Une seule doit sortir ici, et c'est la règle du
	# CAMPEMENT qui le dit : sous l'équipe c'est le joueur, ailleurs c'est d'en face.
	_egal(mission.cases_des_ennemis, _des_cases([Vector2i(1, 0)]),
		"Seule la zone posée HORS de l'équipe est une zone ennemie, ramenée à l'origine")
	_fin("une fiche porte tout le terrain, et sa scène peinte donne le décalage")


## ==============================================================================
## 2. SANS FICHE, RIEN NE TOMBE — ET UNE MISSION RECOUVRE SA BASE
## ==============================================================================

func test_sans_fiche_rien_ne_tombe_et_la_mission_recouvre_sa_base() -> void:
	_debut("Sans fiche rien ne tombe, et une mission recouvre la base de sa fiche")

	_egal(CarteStrategique.mission_de(null), null, "Une fiche nulle ne rend pas de mission")
	_egal(CarteStrategique.mission_complete(null), null, "Une mission nulle ne rend rien")
	var nue := Node2D.new()
	_egal(CarteStrategique._lire(nue).terrain, null,
		"Une scène sans tuiles ne donne pas de terrain par elle-même")
	nue.free()
	# La mission sans fiche de terrain est rendue TELLE QUELLE : rien à compléter.
	var libre := FicheMission.new()
	libre.id = "ecrite_a_la_main"
	_verifier(CarteStrategique.mission_complete(libre) == libre,
		"Une mission sans fiche terrain est rendue telle quelle")

	# Une mission LIÉE à une fiche : la fiche (et sa scène) est la base, la mission pose SES champs par-dessus.
	var fiche := _ecrire_la_fiche_d_essai(_une_carte_de_montage(Vector2i(5, 5)))
	if fiche == null:
		_fin("Sans fiche rien ne tombe, et une mission recouvre la base de sa fiche")
		return
	var mission := FicheMission.new()
	mission.id = "mission_d_essai"
	mission.nom = "Mission d'essai"
	mission.description = "Un scénario écrit sur la mission."
	mission.terrain = fiche
	mission.script_de_mission = [{ "declencheur": 0, "script": "un_script_d_essai" }]
	mission.ennemis = [{ "fiche": _un_modele_du_catalogue(), "quantite": 2 }] as Array[Dictionary]
	var complete := CarteStrategique.mission_complete(mission)
	_verifier(complete != null, "La mission liée à une fiche se complète")
	if complete != null and complete.terrain != null:
		_egal(complete.id, "mission_d_essai", "La mission garde son identité par-dessus la fiche")
		_egal(complete.nom, "Mission d'essai", "…et son nom")
		_egal(complete.description, "Un scénario écrit sur la mission.", "…et sa description")
		_egal(complete.script_de_mission.size(), 1, "…et ses événements (`script_de_mission`)")
		_egal(complete.ennemis.size(), 1, "La mission garde ses propres camps quand elle en écrit")
		_egal(int((complete.ennemis[0] as Dictionary).get("quantite", 0)), 2, "…avec leurs quantités")
		_egal(complete.cases_de_la_troupe, _des_cases([Vector2i(0, 0), Vector2i(1, 0)]),
			"Ce que la mission ne dit pas vient de la scène de sa fiche (les places)")
		_egal(complete.origine_de_la_carte, Vector2i(5, 5), "…et son décalage aussi")
		_egal(Vector2i(complete.terrain.largeur, complete.terrain.hauteur), Vector2i(4, 3),
			"…et le terrain reste celui de la fiche")
	else:
		echecs.append("La mission complétée doit porter un terrain")

	_fin("Sans fiche rien ne tombe, et une mission recouvre la base de sa fiche")


## ==============================================================================
## 3. UNE FICHE SANS ÉQUIPE NE PRÊTE PERSONNE
## ==============================================================================

func test_une_fiche_sans_equipe_ne_prete_personne() -> void:
	_debut("une fiche sans équipe ne prête personne")

	var fiche := _ecrire_la_fiche_d_essai(_une_carte_de_montage(Vector2i(5, 5), false))
	_verifier(fiche != null, "La fiche d'essai se relit quand même")
	if fiche != null:
		var mission := CarteStrategique.mission_de(fiche)
		_verifier(mission != null, "La fiche se lit quand même")
		if mission != null:
			_egal(mission.cases_de_la_troupe.size(), 0, "Sans équipe, aucune place n'est imposée")
			_egal(mission.unites.size(), 0, "…et personne n'est prêté")
			_egal(mission.ennemis.size(), 1, "…mais l'ennemi posé reste un ennemi")

	_fin("une fiche sans équipe ne prête personne")


## ==============================================================================
## 4. LES FICHES DU PROJET — ce qu'elles portent, et RIEN sur ce qu'elles dessinent
## ==============================================================================

func test_les_fiches_du_projet_se_lisent() -> void:
	_debut("les fiches terrain du projet se lisent")

	var terrains := TerrainsDeCombat.get_tous()
	_verifier(not terrains.is_empty(), "Le catalogue des terrains du projet se lit")
	var avec_scene := 0

	for terrain in terrains:
		if terrain == null:
			continue
		var etiquette := terrain.id if not terrain.id.is_empty() else terrain.resource_path.get_file()
		var mission := CarteStrategique.mission_de(terrain)
		if mission == null or mission.terrain == null:
			echecs.append("La fiche %s ne rend pas de mission" % etiquette)
			continue

		# Les dimensions se LISENT comme le plateau les lit (`get_largeur()/get_hauteur()`) : une fiche muette vaut la
		# taille d'arène du jeu, jamais un plateau à zéro case.
		var plateau := Vector2i(mission.terrain.get_largeur(), mission.terrain.get_hauteur())
		_verifier(plateau.x > 0 and plateau.y > 0, "%s : la fiche donne un plateau" % etiquette)
		_egal(mission.terrain.id, terrain.id, "%s : la mission garde l'identité de sa fiche" % etiquette)

		# Une fiche sans scène peinte (terrain tactique de dessin, ou données seules) n'a aucun camp à lire : son
		# plateau vient déjà de la fiche.
		if terrain.scene_peinte == null:
			continue
		var chemin := terrain.scene_peinte.resource_path
		if chemin.is_empty():
			continue
		avec_scene += 1

		# ⭐⭐⭐ UNE PLACE PAR SLOT — « trois slots, trois places » — ET LA ZONE À PART : les deux se LISENT sur la
		# scène, jamais recopiés, donc une carte qui change de zone ou de nombre de slots ne fait pas rougir cet
		# essai. C'est ce que la mission dit à l'arène pour son nombre de rangées.
		var peinte := _ce_que_la_carte_peint(chemin)
		_egal(mission.cases_de_la_troupe.size(), int(peinte["slots"]),
			"%s : une place par slot, ni plus ni moins" % etiquette)
		_egal(mission.zone_de_la_troupe.size(), int(peinte["zone"]),
			"%s : la zone peinte arrive entière" % etiquette)

		# ⚠️ ET CHAQUE ENNEMI TIENT DANS LE PLATEAU, SANS DEUX FOIS LA MÊME CASE : ce sont des INVARIANTS du pont,
		# pas le dessin de l'auteur — un ennemi hors du plateau ou empilé ne serait jamais jouable.
		var vues := {}
		var dans_un_mur := 0
		var murs := {}
		for mur in mission.terrain.murs:
			murs[mur] = true
		for entree in mission.ennemis:
			var case := _case_de(entree)
			_verifier(case.x >= 0 and case.y >= 0 and case.x < plateau.x and case.y < plateau.y,
				"%s : un ennemi posé hors du plateau (%s)" % [etiquette, case])
			_verifier(not vues.has(case),
				"%s : deux ennemis sur la même case (%s)" % [etiquette, case])
			vues[case] = true
			if murs.has(case):
				dans_un_mur += 1
		# ⚠️ Un ennemi dans un mur, c'est une carte qui ne le posera jamais : on le DIT (une fois), sans faire tomber
		# tout le reste — c'est un défaut de dessin, pas de mécanique.
		if dans_un_mur > 0:
			print("!! %s : %d ennemi(s) posé(s) dans un mur — ils seront déployés ailleurs."
				% [etiquette, dans_un_mur])

		print("(%s : %d x %d, %d mur(s), %d place(s), %d ennemi(s) — dont %d dans un mur)"
			% [etiquette, plateau.x, plateau.y, mission.terrain.murs.size(),
				mission.cases_de_la_troupe.size(), mission.ennemis.size(), dans_un_mur])

	_verifier(avec_scene > 0, "Au moins une fiche du projet porte une scène peinte à lire")
	_fin("les fiches terrain du projet se lisent")


## ==============================================================================
## LES PETITES MAINS DE L'ESSAI
## ==============================================================================

## LA CASE D'UNE ENTRÉE DE CARTE : le plan d'un ennemi n'a qu'un point, et c'est celui-là.
func _case_de(entree: Dictionary) -> Vector2i:
	var points := FicheMission.positions_du_groupe(entree)
	return points[0] if not points.is_empty() else Vector2i(-1, -1)


func _des_cases(cases: Array) -> Array[Vector2i]:
	var liste: Array[Vector2i] = []
	for case in cases:
		liste.append(case)
	return liste


## ⭐ LA CARTE D'ESSAI : deux tuiles dessinées à `coin` (donc un dessin de 2 x 1 qui COMMENCE là), une équipe de deux
## slots sur ces deux cases-là, et un ennemi sur la seconde. Tout est monté ici — la texture seule vient du projet.
##
## ⚠️ `avec_equipe` faux, c'est une carte qui ne dit RIEN de son camp : elle doit se lire quand même.
## ⚠️ ELLE EST EMPAQUETÉE (`PackedScene.pack`) parce qu'une carte est une SCÈNE : c'est cette scène-là qu'on écrit et
## qu'on relit, exactement comme celle de l'auteur.
func _une_carte_de_montage(coin: Vector2i, avec_equipe: bool = true) -> PackedScene:
	var racine := Node2D.new()
	racine.name = "CarteDEssai"

	var source := TileSetAtlasSource.new()
	source.texture = load(TEXTURE_DE_TUILES)
	source.texture_region_size = Vector2i(16, 16)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	var tuiles := TileSet.new()
	tuiles.tile_size = Vector2i(16, 16)
	tuiles.add_source(source, 0)

	var couche := TileMapLayer.new()
	couche.name = "Tuiles"
	couche.tile_set = tuiles
	couche.set_cell(coin, 0, Vector2i(0, 0))
	couche.set_cell(coin + Vector2i(1, 0), 0, Vector2i(1, 0))
	racine.add_child(couche)

	if avec_equipe:
		var equipe := EquipeDeNiveau.new()
		equipe.name = "Equipe"
		for i in range(2):
			var slot := UniteStrategique.new()
			slot.name = "Unite%d" % (i + 1)
			slot.position = Vector2(coin + Vector2i(i, 0)) * Vector2(16, 16) + Vector2(8, 8)
			equipe.add_child(slot)
		# ⭐⭐⭐ UNE ZONE SOUS L'ÉQUIPE EST AU JOUEUR, ET ELLE NE DOIT PAS COMPTER COMME ZONE ENNEMIE : c'est le
		# témoin de l'essai, et il est posé exprès sur la MÊME case que la zone d'en face — si la règle du campement
		# se trompait, les cases ennemies se retrouveraient avec cette case en plus.
		var zone_du_joueur := ZoneDeDeploiement.new()
		zone_du_joueur.name = "Zone de déploiement"
		zone_du_joueur.taille_en_cases = Vector2i(1, 1)
		zone_du_joueur.position = Vector2(coin) * Vector2(16, 16)
		equipe.add_child(zone_du_joueur)
		racine.add_child(equipe)

	var ennemis := Node2D.new()
	ennemis.name = "Ennemis"
	# ⭐⭐⭐ LA ZONE DU CAMP D'EN FACE : la MÊME classe, posée AILLEURS que sous l'équipe — c'est tout ce qui la
	# distingue, et c'est la règle du campement (voir `CarteStrategique`). ⚠️ Son coin, comme celui d'une zone de
	# l'éditeur, se pose sur une COIN de case : c'est ce que `cases()` lit.
	var zone_des_ennemis := ZoneDeDeploiement.new()
	zone_des_ennemis.name = "Zone de déploiement ennemie"
	zone_des_ennemis.taille_en_cases = Vector2i(1, 1)
	zone_des_ennemis.position = Vector2(coin + Vector2i(1, 0)) * Vector2(16, 16)
	ennemis.add_child(zone_des_ennemis)
	var ennemi := UniteStrategique.new()
	ennemi.name = "Ennemi1"
	# ⚠️ UN ENNEMI A BESOIN D'UN MODÈLE : une unité sans modèle ne donne RIEN (c'est la règle du pont). Le modèle est
	# pris dans le catalogue, par sa seule PRÉSENCE : aucun nom de fichier n'est écrit ici.
	ennemi.modele = _un_modele_du_catalogue()
	ennemi.position = Vector2(coin + Vector2i(1, 0)) * Vector2(16, 16) + Vector2(8, 8)
	ennemis.add_child(ennemi)
	racine.add_child(ennemis)

	var scene := PackedScene.new()
	# ⚠️⚠️ UNE SCÈNE NE CONTIENT QUE LES NŒUDS QU'ELLE POSSÈDE (`owner`) : un enfant ajouté à la main a un `owner`
	# NUL, et `PackedScene.pack` l'ignore. C'est ce que fait l'éditeur quand on glisse un nœud sous un autre.
	_posseder(racine, racine)
	scene.pack(racine)
	racine.free()
	return scene


## Pose le propriétaire sur TOUT le sous-arbre : sans cela, aucun enfant ne part dans la scène empaquetée.
func _posseder(racine: Node, noeud: Node) -> void:
	for enfant in noeud.get_children():
		enfant.owner = racine
		_posseder(racine, enfant)


## UN MODÈLE DU CATALOGUE, trouvé par sa seule PRÉSENCE — jamais par son nom : c'est tout ce dont un ennemi d'essai a
## besoin, et le catalogue du projet ne peut pas être vide.
func _un_modele_du_catalogue() -> FicheEntite:
	for chemin in GameConstants.fichiers_de("res://Resources/Monsters"):
		var fiche := load(chemin)
		if fiche is FicheEntite:
			return fiche
	return null


## ⭐⭐⭐ CE QU'UNE CARTE DU DISQUE PEINT POUR LE JOUEUR, en deux nombres : ses SLOTS (« trois slots, trois places ») et
## les CASES de sa zone de déploiement. ⚠️⚠️ LES DEUX SE LISENT SUR LA CARTE — aucun nombre n'est recopié ici, et une
## carte qui change de zone ou de slots ne fait pas rougir l'essai.
##
## ⚠️ ELLE REND DES NOMBRES, PAS DES NŒUDS : la carte est libérée avant de sortir.
func _ce_que_la_carte_peint(chemin: String) -> Dictionary:
	var carte := (load(chemin) as PackedScene).instantiate()
	var equipe := _chercher_equipe(carte)
	var slots := 0
	var zone := 0
	if equipe != null:
		for enfant in equipe.get_children():
			if enfant is ZoneDeDeploiement:
				var peinte := enfant as ZoneDeDeploiement
				zone += peinte.taille_en_cases.x * peinte.taille_en_cases.y
		slots = equipe.nombre_de_slots()
	carte.free()
	return { "slots": slots, "zone": zone }


func _chercher_equipe(noeud: Node) -> EquipeDeNiveau:
	if noeud is EquipeDeNiveau:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _chercher_equipe(enfant)
		if trouvee != null:
			return trouvee
	return null
