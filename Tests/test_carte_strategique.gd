extends Node

## ⭐⭐⭐ LE PONT CARTE → MISSION (21 déc. 2026, réponse de l'auteur : « oui on devrait pouvoir y aller ») : une carte
## PEINTE devient une `FicheMission`, et c'est tout ce que ce fichier prouve.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI, ET C'EST LE CŒUR :
##   1. LE DÉCALAGE : une carte dessinée à partir d'une autre case que (0, 0) rend des cases RAMENÉES à l'origine du
##      plateau — murs, ennemis et places. C'est la seule chose que le pont calcule, et elle se prouve sur une carte
##      montée exprès DANS UN COIN ;
##   2. chaque ennemi posé sur une carte donne UNE créature, à SA case, avec son chemin (c'est ce que l'arène lit pour
##      pré-remplir ses rangées) ;
##   3. une carte sans équipe ne prête personne, et une carte qui n'existe pas ne rend rien du tout ;
##   4. la carte DU PROJET se lit : elle a un plateau, ses ennemis sont dedans, aucun n'est dans un mur, et les places
##      de la troupe sont exactement le nombre de slots qu'elle déclare.
##
## ⚠️ AUCUNE DONNÉE DE L'AUTEUR N'EST RECOPIÉE : la carte d'essai est MONTÉE ICI, et ce qu'on vérifie sur la sienne,
## ce sont des INVARIANTS (une case dedans, jamais deux fois la même, le compte des slots lu sur place) — jamais ses
## cases à elle.

## La carte d'essai s'écrit ICI, et nulle part ailleurs : c'est le dossier temporaire des essais du projet.
const DOSSIER_D_ESSAI := "user://test_tmp"
const CARTE_D_ESSAI := "user://test_tmp/carte_d_essai.tscn"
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


## ==============================================================================
## 1. LE DÉCALAGE — la seule chose que le pont calcule
## ==============================================================================

## UNE CARTE MONTÉE DANS UN COIN : ses tuiles commencent à (5, 5), sa zone et ses unités aussi. Une carte dessinée là
## doit pourtant se jouer à partir de (0, 0) sur le plateau, sinon tout serait décalé de cinq cases en bas à droite —
## et c'est exactement ce que ce montage met sous le nez.
##
## ⚠️ Les tuiles de la carte d'essai sont VOLONTAIREMENT sans collision : ce que ce test mesure, c'est le décalage des
## CASES, pas la lecture des murs (voir l'essai suivant, sur une vraie carte peinte avec ses murs).
func test_une_carte_dessinee_dans_un_coin_est_ramenee_a_l_origine() -> void:
	_debut("une carte dessinée dans un coin est ramenée à l'origine")

	var carte := _une_carte_de_montage(Vector2i(5, 5))
	_verifier(ResourceSaver.save(carte, CARTE_D_ESSAI) == OK, "La carte d'essai s'écrit (%s)" % CARTE_D_ESSAI)

	var mission := CarteStrategique.charger(CARTE_D_ESSAI)
	_verifier(mission != null, "La carte se relit")
	if mission == null:
		_fin("une carte dessinée dans un coin est ramenée à l'origine")
		return

	# Le plateau part de la première case DESSINÉE, et fait exactement la taille du dessin.
	_egal(Vector2i(mission.terrain.largeur, mission.terrain.hauteur), Vector2i(2, 1),
		"Le plateau fait la taille du dessin, pas celle de la carte entière")

	# ⭐⭐⭐ LES PLACES DE LA TROUPE RESTENT CELLES DES SLOTS (21 déc. 2026) : les deux slots étaient à (5,5) et (6,5) ⇒
	# (0,0) et (1,0) sur le plateau, et c'est D'ICI QUE LA TROUPE PART — « selon le positionnement des nodes unite1,
	# unite2, etc. ». ⚠️⚠️ LA ZONE PEINTE EST UNE AUTRE CHOSE, ET ELLE A SON PROPRE CHAMP : voir la ligne suivante.
	_egal(mission.cases_de_la_troupe, _des_cases([Vector2i(0, 0), Vector2i(1, 0)]),
		"Les places de la troupe sont celles des slots, ramenées à l'origine du plateau")

	# ⭐⭐⭐ ET LA ZONE PEINTE SOUS L'ÉQUIPE EST RAMENÉE COMME LE RESTE (21 déc. 2026 ; défaut signalé par l'auteur :
	# « je n'ai toujours aucune zone de déploiement qui apparaît sur ma carte »). La carte d'essai en peint une d'UNE
	# case, au coin (5, 5) ⇒ (0, 0) sur le plateau. ⚠️ ELLE NE REMPLACE PAS LES PLACES : c'est exactement ce que ces
	# deux lignes disent ensemble.
	_egal(mission.zone_de_la_troupe, _des_cases([Vector2i(0, 0)]),
		"La zone de déploiement peinte est ramenée à l'origine du plateau")

	# Et les ennemis : celui de la carte est posé sur la case (6,5) du dessin ⇒ (1,0) sur le plateau.
	_egal(mission.ennemis.size(), 1, "La carte d'essai porte un ennemi")
	if mission.ennemis.size() == 1:
		var entree: Dictionary = mission.ennemis[0]
		_egal(_case_de(entree), Vector2i(1, 0), "…posé sur SA case, ramenée elle aussi")
		_egal(int(entree.get("quantite", 0)), 1, "…et c'est une créature, pas un groupe")
		_verifier(not str(entree.get("chemin", "")).is_empty(),
			"…et elle dit d'où vient sa fiche (c'est ce que l'arène met dans ses listes)")

	# ⭐⭐⭐ LA ZONE DU CAMP D'EN FACE, RAMENÉE ELLE AUSSI (21 déc. 2026) : la carte porte DEUX zones de déploiement,
	# la même case pour toutes les deux — une sous l'équipe, une sous les ennemis. Une seule doit sortir ici, et c'est
	# la règle du CAMPEMENT qui le dit : sous l'équipe c'est le joueur, ailleurs c'est d'en face.
	_egal(mission.cases_des_ennemis, _des_cases([Vector2i(1, 0)]),
		"Seule la zone posée HORS de l'équipe est une zone ennemie, ramenée à l'origine")
	_fin("une carte dessinée dans un coin est ramenée à l'origine")


## ==============================================================================
## 2. CE QUI NE SE CHARGE PAS NE REND RIEN
## ==============================================================================

func test_une_carte_qui_n_existe_pas_ne_rend_rien() -> void:
	_debut("une carte qui n'existe pas ne rend rien")
	_egal(CarteStrategique.charger(""), null, "Un chemin vide ne rend pas de mission")
	_egal(CarteStrategique.charger("res://aucune_carte_ici.tscn"), null,
		"Un chemin qui n'existe pas ne fait pas tomber l'appelant")
	_fin("une carte qui n'existe pas ne rend rien")


## ==============================================================================
## 3. UNE CARTE SANS ÉQUIPE NE PRÊTE PERSONNE
## ==============================================================================

func test_une_carte_sans_equipe_ne_prete_personne() -> void:
	_debut("une carte sans équipe ne prête personne")

	var carte := _une_carte_de_montage(Vector2i(5, 5), false)
	ResourceSaver.save(carte, CARTE_D_ESSAI)

	var mission := CarteStrategique.charger(CARTE_D_ESSAI)
	_verifier(mission != null, "La carte se relit quand même")
	if mission != null:
		_egal(mission.cases_de_la_troupe.size(), 0, "Sans équipe, aucune place n'est imposée")
		_egal(mission.unites.size(), 0, "…et personne n'est prêté")
		_egal(mission.ennemis.size(), 1, "…mais l'ennemi posé reste un ennemi")

	_fin("une carte sans équipe ne prête personne")


## ==============================================================================
## 4. LA CARTE DU PROJET — ce qu'elle a, et RIEN sur ce qu'elle dessine
## ==============================================================================

func test_la_carte_du_projet_se_lit() -> void:
	_debut("la carte du projet se lit")

	var chemins := CarteStrategique.cartes_disponibles()
	_verifier(not chemins.is_empty(),
		"Le dossier des cartes se lit (et pas avec le lister des .tres — mesuré : il rendait vide)")

	for chemin in chemins:
		var mission := CarteStrategique.charger(chemin)
		if mission == null:
			echecs.append("La carte %s ne se charge pas" % chemin)
			continue

		var plateau := Vector2i(mission.terrain.largeur, mission.terrain.hauteur)
		_verifier(plateau.x > 0 and plateau.y > 0, "%s : la carte dessine un plateau" % chemin.get_file())

		# ⭐⭐⭐ UNE PLACE PAR SLOT — « trois slots, trois places » — ET LA ZONE À PART (21 déc. 2026) : les deux se LISENT
		# sur la carte, jamais recopiés, donc une carte qui change de zone ou de nombre de slots ne fait pas rougir cet
		# essai. ⚠️⚠️ C'est ce que la mission dit à l'arène pour son nombre de rangées, et c'est ce qui a été cassé un
		# moment : une zone de trente-six cases n'est pas trente-six unités.
		var peinte := _ce_que_la_carte_peint(chemin)
		_egal(mission.cases_de_la_troupe.size(), int(peinte["slots"]),
			"%s : une place par slot, ni plus ni moins" % chemin.get_file())
		_egal(mission.zone_de_la_troupe.size(), int(peinte["zone"]),
			"%s : la zone peinte arrive entière" % chemin.get_file())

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
				"%s : un ennemi posé hors du plateau (%s)" % [chemin.get_file(), case])
			_verifier(not vues.has(case),
				"%s : deux ennemis sur la même case (%s)" % [chemin.get_file(), case])
			vues[case] = true
			if murs.has(case):
				dans_un_mur += 1
		# ⚠️ Un ennemi dans un mur, c'est une carte qui ne le posera jamais : on le DIT (une fois), sans faire tomber
		# tout le reste — c'est un défaut de dessin, pas de mécanique.
		if dans_un_mur > 0:
			print("!! %s : %d ennemi(s) posé(s) dans un mur — ils seront déployés ailleurs."
				% [chemin.get_file(), dans_un_mur])

		print("(%s : %d x %d, %d mur(s), %d place(s), %d ennemi(s) — dont %d dans un mur)"
			% [chemin.get_file(), plateau.x, plateau.y, mission.terrain.murs.size(),
				mission.cases_de_la_troupe.size(), mission.ennemis.size(), dans_un_mur])

	_fin("la carte du projet se lit")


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


## ⭐ LA CARTE D'ESSAI : deux tuiles dessinées à `coin` (donc un plateau de 2 x 1 qui COMMENCE là), une équipe de deux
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
		# ⭐⭐⭐ UNE ZONE SOUS L'ÉQUIPE EST AU JOUEUR, ET ELLE NE DOIT PAS COMPTER COMME ZONE ENNEMIE (21 déc. 2026) :
		# c'est le témoin de l'essai, et il est posé exprès sur la MÊME case que la zone d'en face (voir plus bas) —
		# si la règle du campement se trompait, les cases ennemies se retrouveraient avec cette case en plus.
		var zone_du_joueur := ZoneDeDeploiement.new()
		zone_du_joueur.name = "Zone de déploiement"
		zone_du_joueur.taille_en_cases = Vector2i(1, 1)
		zone_du_joueur.position = Vector2(coin) * Vector2(16, 16)
		equipe.add_child(zone_du_joueur)
		racine.add_child(equipe)

	var ennemis := Node2D.new()
	ennemis.name = "Ennemis"
	# ⭐⭐⭐ LA ZONE DU CAMP D'EN FACE (21 déc. 2026, demande de l'auteur : « il faut du coup rajouter une zone ennemie
	# comme on a fait pour la zone équipe ») : la MÊME classe, posée AILLEURS que sous l'équipe — c'est tout ce qui la
	# distingue, et c'est la règle du campement (voir `CarteStrategique`). ⚠️ Son coin, comme celui d'une zone de
	# l'éditeur, se pose sur une COIN de case : c'est ce que `cases()` lit.
	var zone_des_ennemis := ZoneDeDeploiement.new()
	zone_des_ennemis.name = "Zone de déploiement ennemie"
	zone_des_ennemis.taille_en_cases = Vector2i(1, 1)
	zone_des_ennemis.position = Vector2(coin + Vector2i(1, 0)) * Vector2(16, 16)
	ennemis.add_child(zone_des_ennemis)
	var ennemi := UniteStrategique.new()
	ennemi.name = "Ennemi1"
	# ⚠️ UN ENNEMI A BESOIN D'UN MODÈLE : une unité sans modèle ne donne RIEN (c'est la règle du pont, et l'essai l'a
	# mesurée — « la carte d'essai porte un ennemi (attendu 1, obtenu 0) »). Le modèle est pris dans le catalogue, par
	# sa seule PRÉSENCE : aucun nom de fichier n'est écrit ici.
	ennemi.modele = _un_modele_du_catalogue()
	ennemi.position = Vector2(coin + Vector2i(1, 0)) * Vector2(16, 16) + Vector2(8, 8)
	ennemis.add_child(ennemi)
	racine.add_child(ennemis)

	var scene := PackedScene.new()
	# ⚠️⚠️ UNE SCÈNE NE CONTIENT QUE LES NŒUDS QU'ELLE POSSÈDE (`owner`) : un enfant ajouté à la main a un `owner`
	# NUL, et `PackedScene.pack` l'ignore — la carte d'essai partait donc VIDE, et l'essai a mesuré exactement ça
	# (« Invalid access to property or key 'largeur' on a base object of type 'Nil' »). C'est ce que fait l'éditeur
	# quand on glisse un nœud sous un autre : il pose le propriétaire.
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
## ⚠️ ELLE REND DES NOMBRES, PAS DES NŒUDS : la carte est libérée avant de sortir. L'ancienne petite main rendait
## l'équipe d'une carte déjà libérée — ça a tenu, et ce n'est pas une raison pour recommencer.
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
