class_name CarteStrategique
extends RefCounted

## ⭐⭐⭐ UNE CARTE DE NIVEAU DEVIENT UNE MISSION (21 déc. 2026, réponse de l'auteur : « oui on devrait pouvoir y
## aller »). C'est le pont entre la carte qu'il PEINT (`Scenes/Maps/Strategiques/*.tscn` : une couche de tuiles, une
## `EquipeDeNiveau`, des `Ennemis`) et l'écran du plateau, qui ne connaît que des `FicheMission`.
##
## ⚠️⚠️ ELLE NE MODIFIE RIEN, NE POSSÈDE RIEN, ET NE PASSE PAS PAR L'ARBRE : elle instancie la carte, la lit, et la
## libère aussitôt. Rien de ce qu'elle lit n'a besoin d'entrer dans l'arbre — ni les tuiles, ni les unités, dont
## `unite()` fabrique la fiche à la demande. C'est une LECTURE, pas une partie : la carte est identique avant et
## après, et les fiches rendues sont des copies (le modèle du disque n'est jamais touché).
##
## ⭐⭐ LE DÉCALAGE EST TENU ICI, ET NULLE PART AILLEURS : une carte peut être DESSINÉE à partir de n'importe quelle
## case (le rectangle utilisé de sa couche de tuiles), alors qu'un plateau commence toujours à (0, 0). Toutes les
## cases rendues — les murs, les ennemis, les places de la troupe — sont donc ramenées à l'origine du plateau. Une
## carte dessinée au diable se joue quand même au bon endroit, et c'est la seule chose que ce fichier calcule.
##
## ⚠️ CE QU'ELLE NE FAIT PAS : aucun fond (la scène du plateau demande le sien, voir `FondsDeCombat`), aucun prix de
## terrain (franchir une tuile coûte 1 tant que la carte ne le dit pas — `FicheTerrainCombat.couts` reste vide), et
## aucune règle. Elle ne fait que TRANSPORTER ce que la carte déclare.

## LE DOSSIER DES CARTES DE NIVEAU, celui que l'arène propose. ⚠️ Un dossier absent n'est pas une erreur : il n'y a
## simplement aucune carte à essayer, et l'arène garde ses plafonds de jeu.
const DOSSIER_DES_CARTES := "res://Scenes/Maps/Strategiques"

## La taille d'une case quand la carte n'a aucune couche de tuiles — 16 est la taille de tous les jeux du projet.
const TAILLE_DE_CASE_PAR_DEFAUT: Vector2i = Vector2i(16, 16)


## ==============================================================================
## LES DEUX PORTES
## ==============================================================================

## ⭐⭐⭐ LA MISSION QUE CETTE CARTE PORTE, ou nulle quand le fichier ne se charge pas.
##
## ⚠️ ELLE EST TOUJOURS COMPLÈTE — un terrain (celui de la carte, ou celui du jeu si elle n'en dessine aucun),
## l'équipe qu'elle prévoit, les ennemis qu'elle a posés. Un appelant qui veut savoir ce que la carte déclare regarde
## donc CE QU'ELLE A REMPLI, jamais un compte qu'il demanderait à part.
static func charger(chemin: String) -> FicheMission:
	if chemin.is_empty() or not ResourceLoader.exists(chemin):
		return null
	var scene: PackedScene = load(chemin)
	if scene == null:
		return null
	var carte := scene.instantiate()
	if carte == null:
		return null
	var mission := _lire(carte)
	carte.free()
	# ⭐⭐⭐ LA MISSION SE SOUVIENT DE SA CARTE (21 déc. 2026) : c'est ce qui permettra à l'écran de combat de PEINDRE
	# ses tuiles sous son plateau, sans rien relire ni deviner. ⚠️ Le chemin est posé ICI et pas dans `_lire`, qui
	# travaille sur une scène et ne sait rien du disque.
	mission.carte_de_niveau = chemin
	return mission


## ⭐⭐⭐ LA MISSION TELLE QUE L'ÉCRAN DOIT LA JOUER : LA CARTE EST LA BASE, ET LA MISSION SE POSE PAR-DESSUS
## (21 déc. 2026, réponse de l'auteur : « la carte EST la base, la mission complète si des paramètres y sont mais en
## général une mission liée à une carte en tscn reste vierge sauf pour sa description et son background »).
##
## ⚠️⚠️ LE SENS DU PONT, DANS CET ORDRE EXACT, ET C'EST LUI QUI COMPTE : une mission ne porte presque rien — son
## identifiant, sa description, son fond — et TOUT LE RESTE vit dans la carte : son plateau, ses murs, ses zones, ses
## places, ses ennemis. On charge donc la CARTE d'abord, et la mission ne recouvre que ce qu'elle a RÉELLEMENT écrit :
## un champ qu'elle laisse vide garde la valeur de la carte.
##
## ⚠️⚠️ LE DÉFAUT QUE CE DÉTOUR RÉPARE (retour de l'auteur : « quand je lance la mission depuis le fichier mission et pas
## depuis la map, les unités ne démarrent pas là où elles doivent être et leur zone ressemble à une bande ») : sa mission
## ne porte QUE le chemin de sa carte, donc son terrain était NUL — l'écran prenait le plateau d'arène par défaut, dont
## les maisons ne sont pas des murs, et la bande du mode, faute de zone peinte.
##
## ⚠️ SANS CARTE, ELLE REND LA MISSION TELLE QUELLE, mot pour mot : une mission écrite à la main ne croise jamais ce
## chemin, et rien ne change pour elle.
##
## ⚠️ ELLE NE TOUCHE NI À LA DONNÉE DE L'AUTEUR NI À SA CARTE : `charger` fabrique une mission NEUVE à chaque appel, et
## c'est cette copie qu'on recouvre. Le fichier du disque n'est jamais modifié.
static func mission_complete(mission: FicheMission) -> FicheMission:
	if mission == null:
		return null
	if mission.carte_de_niveau.is_empty():
		return mission
	var de_la_carte := charger(mission.carte_de_niveau)
	if de_la_carte == null:
		return mission

	# L'IDENTITÉ PASSE TOUJOURS : c'est bien la mission qu'on a choisie, et le journal doit dire SON nom.
	if not mission.id.is_empty():
		de_la_carte.id = mission.id
	if not mission.nom.is_empty():
		de_la_carte.nom = mission.nom
	if not mission.description.is_empty():
		de_la_carte.description = mission.description
	# ⭐ LE FOND DE LA MISSION, qui habille le plateau ET la fenêtre d'un coup (voir CombatTactique._la_chaine_des_fonds).
	if mission.fond != null:
		de_la_carte.fond = mission.fond
	if not mission.script_de_mission.is_empty():
		de_la_carte.script_de_mission = mission.script_de_mission

	# ⚠️⚠️ LES PLANS NE RECOUVRENT QUE S'ILS PARLENT : un tableau vide veut dire « je ne dis rien » — c'est la convention
	# de TOUS ces champs (voir FicheMission), et c'est elle qui fait qu'une mission vierge laisse la carte intacte.
	if mission.terrain != null:
		de_la_carte.terrain = mission.terrain
	if not mission.unites.is_empty():
		de_la_carte.unites = mission.unites
	if not mission.ennemis.is_empty():
		de_la_carte.ennemis = mission.ennemis
	if not mission.cases_de_la_troupe.is_empty():
		de_la_carte.cases_de_la_troupe = mission.cases_de_la_troupe
	if not mission.zone_de_la_troupe.is_empty():
		de_la_carte.zone_de_la_troupe = mission.zone_de_la_troupe
	if not mission.cases_des_ennemis.is_empty():
		de_la_carte.cases_des_ennemis = mission.cases_des_ennemis
	de_la_carte.objectif = mission.objectif
	# ⚠️ `la_troupe_participe` EST UN BOOLÉEN, DONC IL N'A PAS DE « VIDE » : il se copie TOUJOURS (vrai par défaut, le cas
	# du jeu d'aujourd'hui). Sans cette ligne, une carte qui ne le déclare pas l'écraserait en silence.
	de_la_carte.la_troupe_participe = mission.la_troupe_participe
	return de_la_carte


## LES CARTES DISPONIBLES, celles que l'arène liste, récursivement comme partout ailleurs dans ce projet.
##
## ⚠️⚠️ ON LIT PAR `FileUtils.get_files_in_dir`, et PAS par `GameConstants.fichiers_de` : ce dernier ne rend que des
## `.tres`, or une carte est une SCÈNE. C'est le même lister que tous les catalogues du projet (il connaît la règle
## de l'export, `.remap`), simplement avec l'extension des scènes — mesuré : avec `.tres`, la liste des cartes était
## VIDE alors que la carte existait.
static func cartes_disponibles() -> PackedStringArray:
	var trouvees := PackedStringArray()
	_ramasser_les_cartes(DOSSIER_DES_CARTES, trouvees)
	return trouvees


## ⚠️ Un dossier absent n'est pas une erreur, c'est une liste vide — la règle du projet.
static func _ramasser_les_cartes(dossier: String, trouvees: PackedStringArray) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for chemin in FileUtils.get_files_in_dir(dossier, ["tscn"]):
		trouvees.append(chemin)
	for sous_dossier in DirAccess.get_directories_at(dossier):
		_ramasser_les_cartes("%s/%s" % [dossier, sous_dossier], trouvees)


## ==============================================================================
## LA LECTURE
## ==============================================================================

## ⚠️ L'ORDRE COMPTE : la taille de case et le décalage se lisent sur la COUCHE DE TUILES, et ils servent ensuite à
## toutes les cases de la carte — murs, unités, places. Une carte sans couche de tuiles n'est donc pas illisible :
## c'est un plateau aux dimensions du jeu, dont on lit quand même l'équipe et les ennemis.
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

	# ⭐⭐⭐⭐⭐ LES ZONES DE TERRAIN PEINTES, VERSÉES DANS LE TERRAIN DE LA MISSION (23 déc. 2026). ⚠️⚠️ C'EST ICI
	# QUE LA PEINTURE DEVIENT UNE DONNÉE DE JEU, ET NULLE PART AILLEURS : la zone ne connaît que ses cases et son
	# type, le terrain ne connaît que des cases, et cette ligne est le seul endroit qui les regarde ensemble.
	#
	# ⚠️ ET ELLE NE FABRIQUE UN TERRAIN QUE SI QUELQUE CHOSE LE REMPLIT : une carte sans tuiles ET sans zone reste
	# SANS terrain, exactement comme avant cette ouverture (le silence d'aujourd'hui, mesuré par `test_missions`).
	var terrain_a_peindre := mission.terrain if mission.terrain != null else FicheTerrainCombat.new()
	_peindre_les_types_de_terrain(carte, terrain_a_peindre, decalage, cote)
	if not terrain_a_peindre.cases.is_empty():
		mission.terrain = terrain_a_peindre

	var equipe := _l_equipe(carte)
	if equipe != null:
		mission.unites = _les_unites_de_l_equipe(equipe, decalage, cote)
		# ⭐⭐⭐ LES PLACES SONT CELLES DES SLOTS, ET LA ZONE PEINTE EST À PART (21 déc. 2026) : deux champs, parce que ce
		# sont DEUX CHOSES. `cases_de_la_troupe` dit d'où la troupe PART — « selon le positionnement des nodes unite1,
		# unite2, etc. », la pré-disposition demandée par l'auteur ; `zone_de_la_troupe` dit OÙ ELLE PEUT ALLER, le
		# rectangle du nœud « Zone de déploiement ».
		#
		# ⚠️⚠️ LES AVOIR CONFONDUES A COÛTÉ LES DEUX DÉFAUTS SUCCESSIFS DE L'AUTEUR : sa zone d'abord ignorée (le bleu
		# caché sous ses trois sprites), puis ses unités posées n'importe où dans le rectangle au lieu de leurs trois
		# points. Le pont ramasse donc les deux, chacun pour ce qu'il est, et c'est l'écran qui décide de ce qu'il en fait.
		mission.cases_de_la_troupe = _les_places_de_la_troupe(equipe, decalage, cote)
		mission.zone_de_la_troupe = _la_zone_de_l_equipe(equipe, decalage, cote)
	_ramasser_les_ennemis(carte, equipe, decalage, cote, mission.ennemis)
	# ⭐⭐⭐ ET LA ZONE DU CAMP D'EN FACE (21 déc. 2026, demande de l'auteur : « il faut du coup rajouter une zone ennemie
	# comme on a fait pour la zone équipe ») : le pendant de `cases_de_la_troupe`, lu par la même règle que les ennemis.
	mission.cases_des_ennemis = _les_cases_des_ennemis(carte, equipe, decalage, cote)
	# ⭐⭐⭐ ET LE DÉCALAGE PART AVEC LA MISSION (21 déc. 2026) : l'écran de combat en a besoin pour peindre les tuiles
	# au bon endroit — tout ce que cette fonction ramène à l'origine du plateau doit pouvoir l'être aussi à l'écran.
	mission.origine_de_la_carte = decalage
	return mission


## LE TERRAIN DE LA CARTE : ses dimensions, et ses murs — les tuiles qui BOUCHENT (celles qui portent un polygone de
## collision sur le premier calque), exactement ce que le moteur interroge pour savoir où l'on passe.
##
## ⚠️ LES DIMENSIONS SONT CELLES DU DESSIN (le rectangle utilisé de la couche), et zéro quand la carte est vide : un
## terrain à zéro vaut la taille d'arène du jeu, comme partout ailleurs (voir `FicheTerrainCombat.creer_plateau`).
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


## ⭐⭐⭐ LES PLACES DE LA TROUPE : une par nœud d'unité de l'équipe, dans l'ordre de l'arbre — la première unité de la
## troupe sur la première place. C'est la pré-disposition demandée par l'auteur : « selon le positionnement des nodes
## unite1, unite2, etc. ».
##
## ⚠️ ELLES SONT DONNÉES TELLES QUELLES, sans filtrer les murs ni les bords : `DeploiementTactique.placer_un_camp` les
## contrôle déjà une par une, et une place impossible doit se rabattre sur la zone plutôt que de disparaître ici sans
## que personne ne le sache.
static func _les_places_de_la_troupe(equipe: EquipeDeNiveau, decalage: Vector2i,
		cote: Vector2i) -> Array[Vector2i]:
	var places: Array[Vector2i] = []
	for slot in equipe.slots():
		places.append(_la_case_de(slot, decalage, cote))
	return places


## ⭐⭐⭐ LES CASES DE LA ZONE DE DÉPLOIEMENT DU JOUEUR (21 déc. 2026) : les `ZoneDeDeploiement` posées SOUS le nœud
## « Equipe » — la place que leur propre classe leur donne, et le pendant exact de la zone du camp d'en face (voir
## `_les_cases_des_ennemis`).
##
## ⚠️⚠️ LE CAMPEMENT DÉCIDE ICI AUSSI, ET C'EST LA MÊME RÈGLE QUE PARTOUT : sous l'équipe, c'est le joueur ; ailleurs,
## c'est l'adversaire. Une zone se lit donc par sa PLACE DANS L'ARBRE, jamais par son nom — l'auteur appelle ses nœuds
## comme il veut (« Zone de déploiement » chez lui, « ZoneDeDeploiement » d'en face, et c'est le même script).
##
## ⚠️ PLUSIEURS ZONES SE SUIVENT, DANS L'ORDRE DE L'ARBRE : on les additionne, comme pour le camp d'en face. Et une
## équipe qui n'en peint aucune rend une liste vide — c'est `_lire` qui décide alors du repli.
static func _la_zone_de_l_equipe(equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	_ramasser_les_zones_de_l_equipe(equipe, decalage, cote, cases)
	return cases


## ⚠️⚠️ ON DESCEND SEULEMENT DANS L'ÉQUIPE — le contraire de `_ramasser_les_zones` —, ET ON S'ARRÊTE SUR UNE ZONE :
## ses enfants sont son dessin, jamais une autre zone (même règle que pour une unité, voir `_ramasser_les_ennemis`).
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
			# ⭐⭐⭐⭐⭐ LA COULEUR DE CETTE UNITÉ (22 déc. 2026) : elle vit sur la copie de la fiche (`UniteStrategique.unite()`
			# a déjà appliqué la palette de son placement), et on la RECOPIE ici pour que la mission se lise sans avoir à
			# fouiller sa fiche — c'est ce que fait un appelant qui remplit ses rangées par CHEMIN (voir l'arène).
			"palette": fiche.palette,
		})
	return unites


## ⭐⭐⭐ LE CHEMIN DU MODÈLE D'UNE UNITÉ — et c'est pour l'ARÈNE, qui remplit ses listes PAR CHEMINS : une fiche
## qu'on vient de fabriquer ne sait plus d'où elle vient (`duplicate()` ne garde pas `resource_path`), donc l'écran de
## mise au point ne pourrait pas la remettre dans un sélecteur. On lit donc le chemin sur le MODÈLE, avant la copie.
##
## ⚠️ Vide quand l'unité n'a pas de modèle (un ennemi bâti à la main) : une entrée sans chemin reste jouable, elle ne
## se propose simplement pas dans une liste.
static func _le_chemin_du_modele(unite: UniteStrategique) -> String:
	var modele := unite.modele
	if modele == null:
		return ""
	return modele.resource_path


## ⭐⭐⭐ LES ENNEMIS DE LA CARTE : CHAQUE NŒUD D'UNITÉ QUI N'EST PAS SOUS L'ÉQUIPE, un par case — la carte les a posés
## un par un, donc chacun est une créature de plus, à SA case. C'est la forme de toute rencontre du jeu
## (`{ fiche, quantite, distance }`, plus le plan), et une carte qui n'a rien posé n'en donne aucune.
##
## ⚠️⚠️ LA RÈGLE EST LE CAMPEMENT : sous l'équipe, c'est le joueur (les places) ; ailleurs, c'est d'en face. On ne
## cherche donc aucun nom de conteneur — l'auteur appelle ses nœuds comme il veut, et il range ses ennemis où il veut.
static func _ramasser_les_ennemis(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i,
		ennemis: Array[Dictionary]) -> void:
	# ⚠️ On ne descend pas dans l'équipe : tout ce qu'elle contient est au joueur (voir ci-dessus).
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
				# ⭐⭐⭐⭐⭐ ET SA COULEUR (22 déc. 2026, demande de l'auteur : « les ennemis de certaines missions peuvent
				# changer de couleur en partant du même "monstre" en tres ») : elle est écrite ICI en clair, parce que
				# l'arène et tout appelant qui remplit ses rangées par chemin de modèle n'ont que cette entrée sous les yeux.
				"palette": fiche.palette,
			})
		# ⚠️ ET ON NE DESCEND PAS DANS UNE UNITÉ : ses enfants sont son DESSIN (un AnimatedSprite2D), jamais une
		# autre unité. Sans cette ligne, on ferait le tour du décor pour rien à chaque créature.
		return
	for enfant in noeud.get_children():
		_ramasser_les_ennemis(enfant, equipe, decalage, cote, ennemis)


## ⭐⭐⭐ LES CASES DE LA ZONE ENNEMIE (21 déc. 2026) : la ou les « Zone de déploiement » posées AILLEURS que sous
## l'équipe — le pendant exact de `cases_de_la_troupe`, pour le camp d'en face.
##
## ⚠️⚠️ MÊME RÈGLE QUE POUR LES ENNEMIS EUX-MÊMES, ET C'EST VOLU : le campement décide (voir `_ramasser_les_ennemis`).
## Ce qui est sous l'équipe est au joueur ; une zone posée ailleurs est à l'adversaire. Aucun nom de nœud n'est donc
## cherché — l'auteur appelle ses nœuds comme il veut et range sa zone où il la voit.
##
## ⚠️⚠️ ET LE RECTANGLE SE CALCULE SANS `global_position` : cette lecture se fait HORS DE L'ARBRE (la carte est
## instanciée, lue, libérée), où une position globale n'existe pas. On compose donc la position à la main, comme pour
## chaque unité (`_la_case_de`), puis on demande le rectangle à la zone elle-même (`cases_depuis`).
##
## ⚠️ PLUSIEURS ZONES SE SUIVENT, DANS L'ORDRE DE L'ARBRE : on les additionne plutôt que d'en choisir une — l'auteur
## pose ses cases là où il les voit, exactement comme les unités.
static func _les_cases_des_ennemis(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i,
		cote: Vector2i) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	_ramasser_les_zones(noeud, equipe, decalage, cote, cases)
	return cases


static func _ramasser_les_zones(noeud: Node, equipe: EquipeDeNiveau, decalage: Vector2i, cote: Vector2i,
		cases: Array[Vector2i]) -> void:
	# ⚠️ On ne descend pas dans l'équipe : tout ce qu'elle contient est au joueur (voir `_ramasser_les_ennemis`).
	if noeud == equipe:
		return
	if noeud is ZoneDeDeploiement:
		var coin := _la_case_de(noeud as Node2D, decalage, cote)
		for case in (noeud as ZoneDeDeploiement).cases_depuis(coin):
			cases.append(case)
		# ⚠️ Et on ne descend pas DANS une zone : ses enfants sont son dessin, jamais une autre zone.
		return
	for enfant in noeud.get_children():
		_ramasser_les_zones(enfant, equipe, decalage, cote, cases)


## ==============================================================================
## LES ZONES DE TERRAIN PEINTES
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES `ZoneDeTerrain` DE LA CARTE, VERSÉES DANS LE TERRAIN DE LA MISSION (23 déc. 2026) — la forme RICHE
## que l'auteur peint : « ces six cases sont un marais, ces quatre-ci une eau ».
##
## ⚠️⚠️ ON CHERCHE DANS TOUTE LA CARTE, par le TYPE et JAMAIS par un nom : une zone de terrain n'appartient à aucun
## camp, elle se pose où l'auteur la voit. C'est la seule différence avec `ZoneDeDeploiement`, qui dit aussi À QUI
## elle est par l'endroit où on la range (sous l'équipe, ou ailleurs).
##
## ⚠️ DEUX ZONES QUI SE RECOUVRENT : la DERNIÈRE RENCONTRÉE DANS L'ARBRE GAGNE, case par case. C'est la règle la
## plus lisible dans l'éditeur (ce qui est dessiné par-dessus est ce qu'on voit), et elle évite de faire échouer le
## chargement d'une carte où l'auteur a simplement superposé deux rectangles.
##
## ⚠️ UNE ZONE SANS TYPE NE PEINT RIEN : elle ne dit pas « enlève le terrain d'en dessous », elle ne dit rien. C'est
## la règle du zéro du projet, et c'est aussi ce qui évite qu'un nœud à peine posé efface une zone terminée.
static func _peindre_les_types_de_terrain(carte: Node, terrain: FicheTerrainCombat, decalage: Vector2i,
		cote: Vector2i) -> void:
	_ramasser_les_zones_de_terrain(carte, terrain, decalage, cote)


static func _ramasser_les_zones_de_terrain(noeud: Node, terrain: FicheTerrainCombat, decalage: Vector2i,
		cote: Vector2i) -> void:
	if noeud is ZoneDeTerrain:
		var zone := noeud as ZoneDeTerrain
		# ⚠️⚠️ LE COIN SE CALCULE SANS `global_position`, comme celui d'une zone de déploiement : cette lecture se
		# fait HORS DE L'ARBRE, où une position globale n'existe pas (voir `_la_case_de` et `cases_depuis`).
		var coin := _la_case_de(zone, decalage, cote)
		if zone.type_de_terrain != null:
			for case in zone.cases_depuis(coin):
				terrain.cases[case] = zone.type_de_terrain
		# ⚠️ Et on ne descend pas DANS une zone : ses enfants sont son dessin, jamais une autre zone.
		return
	for enfant in noeud.get_children():
		_ramasser_les_zones_de_terrain(enfant, terrain, decalage, cote)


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


## Cette case de la carte est-elle bouchée ? ⚠️ On lit la TUILE, jamais la couche : une tuile sans polygone de
## collision est du sol, même si elle est peinte.
##
## ⚠️⚠️ ET ON VÉRIFIE QUE LE CALQUE EXISTE AVANT DE L'INTERROGER : un TileSet qui ne déclare aucun calque physique
## n'a pas de calque 0, et le demander fait ÉCHOUER l'appel (mesuré sur la carte d'essai :
## « Index p_layer_id = 0 is out of bounds (physics.size() = 0) »). Un jeu sans collision sur ses tuiles est une carte
## ouverte, pas une erreur.
static func _est_un_mur(couche: TileMapLayer, case: Vector2i) -> bool:
	if couche.tile_set == null or couche.tile_set.get_physics_layers_count() == 0:
		return false
	if couche.get_cell_source_id(case) == -1:
		return false
	var data := couche.get_cell_tile_data(case)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0


## ⭐⭐ LA CASE D'UNE UNITÉ SUR LE PLATEAU : sa position sur la carte, ramenée à la case du dessin et re-décalée à
## l'origine du plateau.
##
## ⚠️⚠️ `floori` ET NON UN ARRONDI : une unité se pose au CENTRE de sa case (x · 16 + 8), et arrondir 8/16 la
## mettrait sur la case SUIVANTE. Le sol de la division est la seule lecture juste pour un point — c'est l'arrondi
## d'un RECTANGLE (celui de la zone de déploiement) qui se calcule autrement, et il se calcule ailleurs.
static func _la_case_de(noeud: Node2D, decalage: Vector2i, cote: Vector2i) -> Vector2i:
	var position := _position_sur_la_carte(noeud)
	return Vector2i(floori(position.x / cote.x), floori(position.y / cote.y)) - decalage


## ⚠️ LA POSITION SE COMPOSE À LA MAIN, parent par parent, jusqu'à la RACINE : `global_position` n'est PAS lue ici,
## parce qu'une scène qu'on vient d'instancier n'est pas dans l'arbre — et une lecture qui dépendrait de l'arbre
## serait une lecture qui dépend d'un `add_child` dont ce fichier n'a pas besoin.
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
