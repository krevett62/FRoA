extends Control

## ⭐⭐⭐ VOIR LE COMBAT TACTIQUE SANS AVOIR À JOUER UN COMBAT (13 déc. 2026).
##
## Un harnais, comme ceux du reste du projet : il fabrique une partie — une troupe, un lieu qui déclare son
## terrain, une rencontre — installe tout cela dans `GameState`, et pose l'écran par-dessus. C'est la seule
## façon de regarder une scène qui attend des clics sans traverser un donjon.
##
## ⚠️ IL NE RECOPIE AUCUNE DONNÉE DE L'AUTEUR : il prend des portraits et des monstres DANS LEURS DOSSIERS,
## les premiers venus, dans un ordre fixe. L'auteur réorganise son bestiaire tant qu'il veut, ce harnais
## continue de montrer quelque chose.
## ⚠️ RIEN N'EST SAUVEGARDÉ : tout ce qu'il écrit dans `GameState` vit le temps du processus.

## ⚠️ LES DEUX DOSSIERS : l'import 5e écrit dans `d20_custom`, et l'auteur déplace dans `d20_edited`
## chaque fiche qu'il retouche (voir le sprite câblé). Ce harnais prend « les premiers venus » : il
## doit voir le catalogue tel qu'il est, sinon il ne montrerait plus rien.
const DOSSIERS_MONSTRES: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]
const DOSSIER_PORTRAITS: String = "res://Assets/Portraits/PSIV"
## Le terrain d'exemple déposé avec le chantier (voir Resources/TerrainsCombat) : il montre la chaîne
## complète — le LIEU déclare un terrain, le terrain donne sa grille.
const TERRAIN_DE_L_ESSAI: String = "salle_aux_piliers"
const COMBAT_TACTICAL: String = "res://Scenes/Battle/combat_tactical.tscn"

## Ce qu'on met sur le plateau : de quoi voir les trois bandes de déploiement (CLOSE, MEDIUM, LONG).
const PORTRAITS_DE_LA_TROUPE: int = 4
const GROUPES_DE_LA_RENCONTRE: int = 3
const PAR_GROUPE: int = 2

## ⭐ La graine de l'essai : les dés de l'initiative et des attaques sont de VRAIS jets (c'est le jeu), et
## sans graine deux essais ne montreraient pas la même chose. Avec elle, une capture se refait à l'identique
## et l'on peut cliquer au bon moment.
const GRAINE_DE_L_ESSAI: int = 20261213

## ⭐⭐ LA VUE JOUE UN DÉPLACEMENT ELLE-MÊME, une fois, au premier tour de héros : elle clique une case bleue par
## la VRAIE route de la souris (un événement poussé dans le viewport, comme le fait le joueur). Deux raisons :
## montrer le geste à qui regarde la vue, et prouver que le clic traverse bien les Controls de l'écran — le
## défaut du 13 décembre 2026, où le Control plein écran avalait tous les clics et l'auteur ne pouvait pas
## bouger ses héros. Le harnais continue de commander à la main après cette démonstration.
const DEMONTRER_UN_CLIC: bool = true
const ATTENTE_AVANT_LA_DEMONSTRATION: float = 1.5

## ⭐⭐⭐ LE PLACEMENT MANUEL DES UNITÉS, À L'ÉCRAN (21 déc. 2026). Vrai, le harnais monte une MISSION, pose le mode à
## zones, et laisse la bataille en attente : c'est la phase que l'auteur a demandée, regardable sans jouer une
## partie (voir Tests/vue_placement.tscn). Faux — le défaut —, il montre le combat tactique d'aujourd'hui.
##
## ⚠️ LE MODE EST MODIFIÉ DANS LA CONFIGURATION ACTIVE, EN MÉMOIRE SEULEMENT (comme l'écran de mise au point) : aucun
## .tres de l'auteur n'est écrit, et la valeur vit le temps du processus.
@export var montrer_le_placement: bool = false


func _ready() -> void:
	# ⚠️⚠️ LE HARNAIS EST LUI AUSSI UN CONTROL PLEIN ÉCRAN, et il est posé AU-DESSUS de la scène : sans cela il
	# avale les clics destinés au plateau, et l'écran ne les reçoit jamais. C'est le défaut du 13 déc. 2026 dans
	# toute sa laideur — l'auteur regardait CETTE vue et ne pouvait pas bouger ses héros.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	seed(GRAINE_DE_L_ESSAI)
	_preparer_la_partie()
	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	add_child(ecran)
	# ⚠️ PAS DE DÉMONSTRATION PENDANT LE PLACEMENT : elle clique une case bleue, et elle placerait donc un héros
	# toute seule — la phase qu'on vient REGARDER serait déjà entamée au moment de la capture.
	if DEMONTRER_UN_CLIC and not montrer_le_placement:
		_demontrer_un_deplacement(ecran)


## ⚠️ `push_input(event, true)` : le second argument dit que le clic est déjà dans les coordonnées de ce
## viewport. Avec le défaut (faux), l'événement est lu en coordonnées d'écran et un clic qui ne remplit que
## `position` atterrit au coin (0, 0).
func _demontrer_un_deplacement(ecran: Variant) -> void:
	await get_tree().create_timer(ATTENTE_AVANT_LA_DEMONSTRATION).timeout
	while is_instance_valid(ecran) and not ecran.combat_fini:
		if ecran.unite_active != null and ecran.positions_atteignables.size() > 0:
			var depart: Vector2i = ecran.plateau.origine_de(ecran.unite_active)
			# ⭐ On vise la case la PLUS LOINTAINE : c'est le trajet le plus long, donc le plus visible — et
			# c'est aussi celui qui a le plus de chances de devoir contourner quelque chose.
			var choisie := Vector2i(-1, -1)
			var meilleur_ecart: int = 0
			for cle in ecran.positions_atteignables.keys():
				if cle == depart:
					continue
				var ecart: int = absi(cle.x - depart.x) + absi(cle.y - depart.y)
				if ecart > meilleur_ecart:
					meilleur_ecart = ecart
					choisie = cle
			if choisie != Vector2i(-1, -1):
				var clic := InputEventMouseButton.new()
				clic.button_index = MOUSE_BUTTON_LEFT
				clic.pressed = true
				clic.position = (
					ecran.carte.position
					+ ecran.plateau.centre_du_corps_en_pixels(choisie, Vector2i(1, 1))
				)
				print("Démonstration : clic du joueur sur la case ", choisie, " à ", Time.get_ticks_msec(), " ms")
				get_viewport().push_input(clic, true)
				return
		await get_tree().create_timer(0.25).timeout


func _preparer_la_partie() -> void:
	var equipe := PartyData.new()
	equipe.nom_equipe = "L'essai du plateau"
	equipe.membres = _une_troupe()
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_tactique"
	etage.nom_affiche = "L'essai du plateau"
	etage.terrain_combat = TerrainsDeCombat.get_par_id(TERRAIN_DE_L_ESSAI)
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	GameState.rencontre_en_cours = _une_rencontre()

	# ⭐⭐⭐ LE PLACEMENT MANUEL (21 déc. 2026) : une mission, une zone de troupe large, un groupe d'en face — et
	# c'est la bataille qui ATTEND le joueur (voir `combat_tactical._ouvrir_le_placement`).
	if montrer_le_placement:
		var active := ConfigurationPartie.get_active()
		if active != null:
			active.mode_de_combat = GameConstants.ModeDeCombat.STRATEGIQUE
		GameState.mission_en_cours = _une_mission_de_placement()


## ⭐⭐⭐ LA MISSION DE L'ESSAI DU PLACEMENT : elle est MONTÉE ici, jamais lue dans les ressources de l'auteur (même
## promesse que le reste du harnais).
##
## ⚠️⚠️ ELLE DIT LES DEUX CHOSES, COMME LA CARTE DE L'AUTEUR (21 déc. 2026) : ses PLACES (`cases_de_la_troupe`, d'où la
## troupe PART — « selon le positionnement des nodes unite1, unite2… ») et sa ZONE (`zone_de_la_troupe`, le rectangle où
## elle a le droit d'aller, celui que peint le nœud « Zone de déploiement »). Le bleu se lit sur la ZONE ; les places ne
## décident que du départ, et les confondre a donné les deux défauts successifs de l'auteur.
##
## ⚠️ LA ZONE COMPTE DES CASES LIBRES AUTOUR DE LA TROUPE, exprès : c'est ainsi que le bleu se voit SANS se cacher sous
## les sprites. L'autre cas — une zone PLEINE, où deux héros échangent leur place — est verrouillé par l'essai (voir
## Tests/test_placement_manuel.gd, « une zone pleine se prend par échange »).
func _une_mission_de_placement() -> FicheMission:
	var terrain := FicheTerrainCombat.new()
	terrain.id = "champ_du_placement"
	terrain.largeur = 14
	terrain.hauteur = 9

	var mission := FicheMission.new()
	mission.id = "placement_de_l_essai"
	mission.nom = "Le placement de l'essai"
	mission.terrain = terrain
	mission.la_troupe_participe = true

	# LES PLACES : six cases au centre, deux colonnes sur trois lignes — c'est là que la troupe commence.
	var places: Array[Vector2i] = []
	for x in range(3, 5):
		for y in range(2, 5):
			places.append(Vector2i(x, y))
	mission.cases_de_la_troupe = places

	# LA ZONE : plus large, tout autour — c'est elle qu'on veut voir en bleu.
	var zone: Array[Vector2i] = []
	for x in range(1, 6):
		for y in range(1, 5):
			zone.append(Vector2i(x, y))
	mission.zone_de_la_troupe = zone

	# ⚠️ AVEC UNE MISSION, LES GROUPES D'EN FACE VIENNENT D'ELLE : sans cette ligne, le harnais n'aurait personne à
	# montrer de l'autre côté. On lui donne le premier groupe qu'il a déjà fabriqué pour sa rencontre.
	var groupes := _une_rencontre()
	if not groupes.is_empty():
		mission.ennemis = [groupes[0]]
	return mission


func _une_troupe() -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	var portraits := FileUtils.get_files_in_dir(DOSSIER_PORTRAITS, ["png"])
	for i in range(mini(PORTRAITS_DE_LA_TROUPE, portraits.size())):
		var heros := FicheEntite.new()
		heros.nom = "Héros %s" % char(65 + i)
		heros.icon = load(portraits[i])
		# Des PV de départ lisibles : le harnais n'a pas de classe ni de niveau à lire, et il ne teste rien.
		heros.pv_max = 24
		heros.pv_actuels = 24
		# ⭐⭐⭐ CHAQUE HÉROS PORTE LE MÊME POUVOIR D'ESSAI, POUR QUE LE HARNAIS MONTRE LA CHOSE : sans lui, le
		# bouton « Pouvoirs » resterait éteint et l'on ne verrait jamais la liste s'ouvrir. ⚠️ On le donne à TOUT
		# LE MONDE parce que l'initiative est un VRAI jet : la démonstration ne doit pas dépendre de quel héros
		# joue en premier. ⚠️ C'est un pouvoir d'ESSAI, monté ici et nullement pris dans le catalogue de
		# l'auteur — le harnais n'ouvre aucun de ses fichiers, et ce pouvoir ne survit pas à sa fermeture.
		var pouvoir := FicheCapacite.new()
		pouvoir.nom = "Le pouvoir de l'essai"
		pouvoir.cost = GameConstants.AbilityCost.ATWILL
		pouvoir.range_squares = 6
		pouvoir.cible = GameConstants.Target.ENEMY
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.DAMAGE
		effet.cible_stat = GameConstants.EffectTarget.HP
		effet.formule = "1d6"
		pouvoir.effets = ([effet] as Array[EffetCapacite])
		heros.capacites_innées.append(pouvoir)
		membres.append(heros)
	return membres


## ⭐ LES TROIS BANDES : un groupe au contact (CLOSE), un au milieu (MEDIUM), un au loin (LONG) — c'est ainsi
## qu'on voit si le déploiement fait bien ce que l'auteur a demandé.
func _une_rencontre() -> Array[Dictionary]:
	var chemins := PackedStringArray()
	for dossier in DOSSIERS_MONSTRES:
		chemins.append_array(GameConstants.fichiers_de(dossier))
	var distances: Array[int] = [
		GameConstants.Distance.CLOSE, GameConstants.Distance.MEDIUM, GameConstants.Distance.LONG
	]
	var rencontres: Array[Dictionary] = []
	for i in range(mini(GROUPES_DE_LA_RENCONTRE, chemins.size())):
		var monstre = load(chemins[i])
		if monstre is FicheEntite:
			rencontres.append({ "fiche": monstre, "quantite": PAR_GROUPE, "distance": distances[i] })
	return rencontres
