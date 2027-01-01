class_name CarteStrategique
extends RefCounted

## Une fiche de terrain devient une mission : c'est le pont entre la `FicheTerrainCombat` — qui CONTIENT TOUT le
## champ de bataille (mode, dimensions, murs, coûts, types de terrain, image ou scène peinte) — et l'écran du
## plateau, qui ne connaît que des `FicheMission`.
##
## ⭐ LA FICHE PORTE TOUT, LA SCÈNE PEINTE PORTE SES CAMPS. Pour un terrain STRATÉGIQUE, la scène désignée par la
## fiche (`FicheTerrainCombat.scene_peinte`, une scène de `Scenes/Maps/Strategiques` sans script) dessine le plateau
## et ses nœuds `EquipeDeNiveau`, ennemis et zones de déploiement donnent les deux camps. La fiche ne livre JAMAIS
## son terrain à la scène : les dimensions, les murs, les coûts et les types qui font le plateau sont ceux de la
## fiche, la scène ne donne que ses camps, ses places, ses zones et son décalage. Un terrain TACTIQUE dont la scène
## peinte est un simple dessin ne pose aucun camp.
##
## Elle instancie la scène, la lit et la libère aussitôt, hors de l'arbre ; les fiches rendues sont des copies et
## le modèle du disque n'est jamais touché. Elle ne fabrique ni fond (voir `FondsDeCombat`) ni prix de terrain.
## Les nœuds `ZoneDeTerrain` d'une scène ne sont pas lus.
##
## Le décalage est tenu ici, et nulle part ailleurs : une carte peut être DESSINÉE à partir de n'importe quelle
## case (le rectangle utilisé de sa couche de tuiles) alors qu'un plateau commence à (0, 0) ; toutes les cases
## rendues — murs, ennemis, places de la troupe — sont donc ramenées à l'origine du plateau, et l'écran décale le
## dessin d'autant (`FicheMission.origine_de_la_carte`).

## La taille d'une case quand la carte n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)


## ==============================================================================
## LES DEUX PORTES
## ==============================================================================

## La mission que cette fiche de terrain porte, ou nulle quand la fiche est nulle.
##
## Elle est TOUJOURS COMPLÈTE — un terrain (copie de la fiche), l'équipe que prévoit sa scène peinte, les ennemis
## qu'elle a posés, ses places et ses zones. La mission rendue n'a AUCUN script : c'est ce que joue l'arène quand on
## choisit une simple fiche de terrain, un combat de test sans événements.
static func mission_de(terrain: FicheTerrainCombat) -> FicheMission:
	if terrain == null:
		return null
	var mission := FicheMission.new()
	mission.id = terrain.id
	mission.nom = terrain.nom
	mission.terrain = _copie_du_terrain(terrain)
	# Une scène peinte porte les camps quand c'est une carte de niveau (EquipeDeNiveau, ennemis, zones) ; un simple
	# dessin n'en pose aucun et ne donne que le décalage de son rectangle de tuiles.
	if terrain.scene_peinte != null:
		var carte := terrain.scene_peinte.instantiate()
		if carte != null:
			var de_la_scene := _lire(carte)
			carte.free()
			mission.unites = de_la_scene.unites
			mission.ennemis = de_la_scene.ennemis
			mission.cases_de_la_troupe = de_la_scene.cases_de_la_troupe
			mission.zone_de_la_troupe = de_la_scene.zone_de_la_troupe
			mission.cases_des_ennemis = de_la_scene.cases_des_ennemis
			mission.origine_de_la_carte = de_la_scene.origine_de_la_carte
			# ⭐ `de_la_scene.terrain` n'est PAS repris : la fiche est la seule source du terrain.
	return mission


## La mission telle que l'écran doit la jouer : LA FICHE DE TERRAIN EST LA BASE, ET LA MISSION SE POSE PAR-DESSUS.
##
## Le sens du pont, dans cet ordre : une mission ne porte presque rien — son identifiant, sa description, ses
## événements (`script_de_mission`) et parfois ses propres camps — et tout le champ de bataille vit dans la fiche
## de terrain qu'elle cite (`FicheMission.terrain`). La fiche est donc lue d'abord (scène peinte comprise), et la
## mission ne recouvre que ce qu'elle a RÉELLEMENT écrit : un champ laissé vide garde la valeur de la fiche.
##
## Sans fiche de terrain, la mission est rendue telle quelle. `mission_de` fabrique une mission NEUVE à chaque
## appel : c'est cette copie qu'on recouvre, le fichier du disque n'est jamais modifié.
static func mission_complete(mission: FicheMission) -> FicheMission:
	if mission == null:
		return null
	if mission.terrain == null:
		return mission
	var base := mission_de(mission.terrain)
	if base == null:
		return mission

	# L'IDENTITÉ PASSE TOUJOURS : c'est bien la mission qu'on a choisie, et le journal doit dire SON nom.
	if not mission.id.is_empty():
		base.id = mission.id
	if not mission.nom.is_empty():
		base.nom = mission.nom
	if not mission.description.is_empty():
		base.description = mission.description
	# Le fond de la mission, qui habille le plateau ET la fenêtre d'un coup (voir CombatTactique._la_chaine_des_fonds).
	if mission.fond != null:
		base.fond = mission.fond
	if not mission.script_de_mission.is_empty():
		base.script_de_mission = mission.script_de_mission

	# Les plans ne recouvrent que s'ils parlent : un tableau vide veut dire « je ne dis rien » — convention de TOUS
	# ces champs (voir FicheMission), qui laisse une mission vierge intacte.
	if not mission.unites.is_empty():
		base.unites = mission.unites
	if not mission.ennemis.is_empty():
		base.ennemis = mission.ennemis
	if not mission.cases_de_la_troupe.is_empty():
		base.cases_de_la_troupe = mission.cases_de_la_troupe
	if not mission.zone_de_la_troupe.is_empty():
		base.zone_de_la_troupe = mission.zone_de_la_troupe
	if not mission.cases_des_ennemis.is_empty():
		base.cases_des_ennemis = mission.cases_des_ennemis
	if mission.origine_de_la_carte != Vector2i.ZERO:
		base.origine_de_la_carte = mission.origine_de_la_carte
	base.objectif = mission.objectif
	# `la_troupe_participe` EST UN BOOLÉEN, DONC IL N'A PAS DE « VIDE » : il se copie TOUJOURS (vrai par défaut).
	# Sans cette ligne, une fiche qui ne le déclare pas l'écraserait en silence.
	base.la_troupe_participe = mission.la_troupe_participe
	return base


## La copie d'une fiche de terrain : le disque n'est jamais touché, et les listes et dictionnaires sont recopiés pour
## qu'un combat qui y ajoute un mur ou un prix ne salisse pas la fiche de l'appelant.
static func _copie_du_terrain(fiche: FicheTerrainCombat) -> FicheTerrainCombat:
	var copie := FicheTerrainCombat.new()
	copie.id = fiche.id
	copie.nom = fiche.nom
	copie.mode = fiche.mode
	copie.largeur = fiche.largeur
	copie.hauteur = fiche.hauteur
	copie.fond = fiche.fond
	copie.scene_peinte = fiche.scene_peinte
	var murs_copies: Array[Vector2i] = []
	murs_copies.assign(fiche.murs)
	copie.murs = murs_copies
	copie.couts = fiche.couts.duplicate()
	copie.cases = fiche.cases.duplicate()
	return copie


## ==============================================================================
## LA LECTURE D'UNE SCÈNE
## ==============================================================================

## Lit une scène de carte instanciée : ses camps, ses places, ses zones, le décalage de son dessin — et, pour un
## appelant qui n'a pas de fiche (les essais de zones), un terrain bâti sur les tuiles.
##
## L'ORDRE COMPTE : la taille de case et le décalage se lisent sur la COUCHE DE TUILES, et servent ensuite à toutes
## les cases de la carte — murs, unités, places. Une carte sans couche de tuiles n'est pas illisible : c'est un
## plateau aux dimensions du jeu, dont on lit quand même l'équipe et les ennemis.
##
## ⭐ `mission_de` ne reprend PAS le terrain rendu ici : la fiche est la seule source du terrain. `_lire` ne connaît
## que la scène, et sert les essais qui montent une scène nue sans fiche.
static func _lire(carte: Node) -> FicheMission:
	var mission := FicheMission.new()
	mission.id = carte.name
	mission.nom = carte.name

	var couche := _la_couche(carte)
	var decalage := Vector2i.ZERO
	var cote := TAILLE_DE_CASE_PAR_DEFAUT
	if couche != null:
		var rect := couche.get_used_rect()
		decalage = rect.position
		cote = _la_taille_de_case(couche)
		mission.terrain = _le_terrain(couche, rect)

	var equipe := _l_equipe(carte)
	if equipe != null:
		mission.unites = _les_unites_de_l_equipe(equipe, decalage, cote)
		# Les places sont celles des slots, et la zone peinte est à part : deux champs, parce que ce sont DEUX
		# CHOSES. `cases_de_la_troupe` dit d'où la troupe PART (« selon le positionnement des nodes unite1, unite2,
		# etc. ») ; `zone_de_la_troupe` dit OÙ ELLE PEUT ALLER, le rectangle du nœud « Zone de déploiement ». Le pont
		# ramasse donc les deux séparément, et c'est l'écran qui décide de ce qu'il en fait.
		mission.cases_de_la_troupe = _les_places_de_la_troupe(equipe, decalage, cote)
		mission.zone_de_la_troupe = _la_zone_de_l_equipe(equipe, decalage, cote)
	_ramasser_les_ennemis(carte, equipe, decalage, cote, mission.ennemis)
	# La zone du camp d'en face : le pendant de `cases_de_la_troupe`, lu par la même règle que les ennemis.
	mission.cases_des_ennemis = _les_cases_des_ennemis(carte, equipe, decalage, cote)
	# Le décalage part avec la mission : l'écran de combat en a besoin pour peindre les tuiles au bon endroit.
	mission.origine_de_la_carte = decalage
	return mission


## Le terrain de la carte : ses dimensions, et ses murs — les tuiles qui BOUCHENT (celles qui portent un polygone de
## collision sur le premier calque), ce que le moteur interroge pour savoir où l'on passe.
##
## Les dimensions sont celles du DESSIN (le rectangle utilisé de la couche), et zéro quand la carte est vide : un
## terrain à zéro vaut la taille d'arène du jeu (voir `FicheTerrainCombat.creer_plateau`).
static func _le_terrain(couche: TileMapLayer, rect: Rect2i) -> FicheTerrainCombat:
	var terrain := FicheTerrainCombat.new()
	terrain.largeur = rect.size.x
	terrain.hauteur = rect.size.y
	var murs: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var case := Vector2i(x, y)
			if _est_un_mur(couche, case):
				murs.append(case - rect.position)
	terrain.murs = murs
	return terrain


## Les places de la troupe : une par nœud d'unité de l'équipe, dans l'ordre de l'arbre — la première unité sur la
## première place.
##
## Elles sont données telles quelles, sans filtrer les murs ni les bords : `DeploiementTactique.placer_un_camp` les
## contrôle déjà une par une, et une place impossible doit se rabattre sur la zone.
static func _les_places_de_la_troupe(equipe: EquipeDeNiveau, decalage: Vector2i,
		cote: Vector2i) -> Array[Vector2i]:
	var places: Array[Vector2i] = []
	for slot in equipe.slots():
		places.append(_la_case_de(slot, decalage, cote))
	return places


## Les cases de la zone de déploiement du joueur : les `ZoneDeDeploiement` posées SOUS le nœud « Equipe » — le
## pendant exact de la zone du camp d'en face (voir `_les_cases_des_ennemis`).
##
## Le CAMPEMENT décide ici aussi : sous l'équipe, c'est le joueur ; ailleurs, c'est l'adversaire. Une zone se lit
## donc par sa PLACE DANS L'ARBRE, jamais par son nom.
##
## Plusieurs zones se suivent dans l'ordre de l'arbre et s'additionnent ; une équipe qui n'en peint aucune rend une
## liste vide, et c'est `_lire` qui décide alors du repli.
static func _la_zone_de_l_equipe(equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	_ramasser_les_zones_de_l_equipe(equipe, decalage, cote, cases)
	return cases


## On descend seulement dans l'équipe — le contraire de `_ramasser_les_zones` — et on s'arrête sur une zone : ses
## enfants sont son dessin, jamais une autre zone (même règle que pour une unité, voir `_ramasser_les_ennemis`).
static func _ramasser_les_zones_de_l_equipe(noeud: Node, decalage: Vector2i, cote: Vector2i,
		cases: Array[Vector2i]) -> void:
	if noeud is ZoneDeDeploiement:
		var coin := _la_case_de(noeud as Node2D, decalage, cote)
		for case in (noeud as ZoneDeDeploiement).cases_depuis(coin):
			cases.append(case)
		return
	for enfant in noeud.get_children():
		_ramasser_les_zones_de_l_equipe(enfant, decalage, cote, cases)


## LES UNITÉS QUE L'ÉQUIPE DE LA CARTE PRÊTE : celles de ses slots qui portent un modèle, une par place. Un slot vide
## ne donne rien — il compte, il ne joue pas (voir `EquipeDeNiveau.unites_remplies`).
static func _les_unites_de_l_equipe(equipe: EquipeDeNiveau, decalage: Vector2i,
		cote: Vector2i) -> Array[Dictionary]:
	var unites: Array[Dictionary] = []
	for slot in equipe.slots():
		var fiche := slot.unite()
		if fiche == null:
			continue
		var une_case: Array[Vector2i] = [_la_case_de(slot, decalage, cote)]
		unites.append({
			"fiche": fiche,
			"quantite": 1,
			"positions": une_case,
			"chemin": _le_chemin_du_modele(slot),
			# La couleur de cette unité : elle vit sur la copie de la fiche (`UniteStrategique.unite()` a déjà appliqué
			# la palette de son placement) et on la RECOPIE ici pour que la mission se lise sans fouiller sa fiche —
			# c'est ce que fait un appelant qui remplit ses rangées par CHEMIN (voir l'arène).
			"palette": fiche.palette,
		})
	return unites


## Le chemin du modèle d'une unité, pour l'ARÈNE, qui remplit ses listes par CHEMINS : une fiche qu'on vient de
## fabriquer ne sait plus d'où elle vient (`duplicate()` ne garde pas `resource_path`). On lit donc le chemin sur
## le MODÈLE, avant la copie.
##
## Vide quand l'unité n'a pas de modèle (un ennemi bâti à la main) : une entrée sans chemin reste jouable, elle ne se
## propose simplement pas dans une liste.
static func _le_chemin_du_modele(unite: UniteStrategique) -> String:
	var modele := unite.modele
	if modele == null:
		return ""
	return modele.resource_path


## Les ennemis de la carte : CHAQUE NŒUD D'UNITÉ QUI N'EST PAS SOUS L'ÉQUIPE, un par case — la carte les a posés un
## par un, donc chacun est une créature de plus, à SA case. C'est la forme de toute rencontre du jeu
## (`{ fiche, quantite, distance }`, plus le plan) ; une carte qui n'a rien posé n'en donne aucune.
##
## La règle est le CAMPEMENT : sous l'équipe, c'est le joueur (les places) ; ailleurs, c'est d'en face. Aucun nom de
## conteneur n'est donc cherché.
static func _ramasser_les_ennemis(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i,
		ennemis: Array[Dictionary]) -> void:
	# On ne descend pas dans l'équipe : tout ce qu'elle contient est au joueur (voir ci-dessus).
	if noeud == equipe:
		return
	if noeud is UniteStrategique:
		var unite := noeud as UniteStrategique
		var fiche: FicheEntite = unite.unite()
		if fiche != null:
			var une_case: Array[Vector2i] = [_la_case_de(unite, decalage, cote)]
			ennemis.append({
				"fiche": fiche,
				"quantite": 1,
				"positions": une_case,
				"chemin": _le_chemin_du_modele(unite),
				# Et sa couleur : écrite ICI en clair, parce que l'arène et tout appelant qui remplit ses rangées par
				# chemin de modèle n'ont que cette entrée sous les yeux.
				"palette": fiche.palette,
			})
		# On ne descend pas dans une unité : ses enfants sont son DESSIN (un AnimatedSprite2D), jamais une autre
		# unité — sans cette ligne, on ferait le tour du décor pour rien à chaque créature.
		return
	for enfant in noeud.get_children():
		_ramasser_les_ennemis(enfant, equipe, decalage, cote, ennemis)


## Les cases de la zone ennemie : la ou les « Zone de déploiement » posées AILLEURS que sous l'équipe — le pendant
## exact de `cases_de_la_troupe`, pour le camp d'en face.
##
## Même règle que pour les ennemis eux-mêmes : le campement décide (voir `_ramasser_les_ennemis`), donc aucun nom de
## nœud n'est cherché, et plusieurs zones se suivent dans l'ordre de l'arbre et s'additionnent.
##
## Le rectangle se calcule SANS `global_position` : cette lecture se fait hors de l'arbre, où une position globale
## n'existe pas. On compose donc la position à la main (`_la_case_de`), puis la zone donne son rectangle
## (`cases_depuis`).
static func _les_cases_des_ennemis(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i,
		cote: Vector2i) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	_ramasser_les_zones(noeud, equipe, decalage, cote, cases)
	return cases


static func _ramasser_les_zones(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i,
		cases: Array[Vector2i]) -> void:
	# On ne descend pas dans l'équipe : tout ce qu'elle contient est au joueur (voir `_ramasser_les_ennemis`).
	if noeud == equipe:
		return
	if noeud is ZoneDeDeploiement:
		var coin := _la_case_de(noeud as Node2D, decalage, cote)
		for case in (noeud as ZoneDeDeploiement).cases_depuis(coin):
			cases.append(case)
		# Et on ne descend pas DANS une zone : ses enfants sont son dessin, jamais une autre zone.
		return
	for enfant in noeud.get_children():
		_ramasser_les_zones(enfant, equipe, decalage, cote, cases)


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

## La couche de tuiles de la carte, la première trouvée depuis la racine : on cherche par le TYPE, jamais par le nom.
static func _la_couche(noeud: Node) -> TileMapLayer:
	if noeud is TileMapLayer:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _la_couche(enfant)
		if trouvee != null:
			return trouvee
	return null


## L'équipe du joueur déclarée par la carte, la première trouvée — même règle : par le type.
static func _l_equipe(noeud: Node) -> EquipeDeNiveau:
	if noeud is EquipeDeNiveau:
		return noeud
	for enfant in noeud.get_children():
		var trouvee := _l_equipe(enfant)
		if trouvee != null:
			return trouvee
	return null


static func _la_taille_de_case(couche: TileMapLayer) -> Vector2i:
	if couche.tile_set == null:
		return TAILLE_DE_CASE_PAR_DEFAUT
	return couche.tile_set.tile_size


## Cette case de la carte est-elle bouchée ? On lit la TUILE, jamais la couche : une tuile sans polygone de collision
## est du sol, même si elle est peinte.
##
## Le calque physique est vérifié avant d'être interrogé : un TileSet qui n'en déclare aucun n'a pas de calque 0, et
## le demander fait ÉCHOUER l'appel (« Index p_layer_id = 0 is out of bounds »). Un jeu sans collision sur ses tuiles
## est une carte ouverte, pas une erreur.
static func _est_un_mur(couche: TileMapLayer, case: Vector2i) -> bool:
	if couche.tile_set == null or couche.tile_set.get_physics_layers_count() == 0:
		return false
	if couche.get_cell_source_id(case) == -1:
		return false
	var data := couche.get_cell_tile_data(case)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0


## La case d'une unité sur le plateau : sa position sur la carte, ramenée à la case du dessin et re-décalée à
## l'origine du plateau.
##
## `floori` ET NON UN ARRONDI : une unité se pose au CENTRE de sa case (x · 16 + 8), et arrondir 8/16 la mettrait sur
## la case SUIVANTE. Le sol de la division est la seule lecture juste pour un point ; l'arrondi d'un RECTANGLE
## (celui de la zone de déploiement) se calcule ailleurs.
static func _la_case_de(noeud: Node2D, decalage: Vector2i, cote: Vector2i) -> Vector2i:
	var position := _position_sur_la_carte(noeud)
	return Vector2i(floori(position.x / cote.x), floori(position.y / cote.y)) - decalage


## La position se compose à la main, parent par parent, jusqu'à la RACINE : `global_position` n'est PAS lue ici,
## parce qu'une scène qu'on vient d'instancier n'est pas dans l'arbre (ce fichier n'a donc aucun `add_child` à
## demander).
static func _position_sur_la_carte(noeud: Node2D) -> Vector2:
	var racine := _la_racine(noeud)
	var total := Vector2.ZERO
	var courant: Node = noeud
	while courant != null and courant != racine:
		if courant is Node2D:
			total += (courant as Node2D).position
		courant = courant.get_parent()
	return total


## La racine d'une scène instanciée : son plus vieux parent.
static func _la_racine(noeud: Node) -> Node:
	var courant: Node = noeud
	while courant.get_parent() != null:
		courant = courant.get_parent()
	return courant
