extends Node
## UN ESSAI D'ARÈNE NE S'ENREGISTRE JAMAIS — et le jeu normal, lui, s'enregistre toujours.
##
## ⭐⭐⭐ POURQUOI CET ESSAI EXISTE (22 déc. 2026). Les deux écrans de combat enregistraient la partie sur le
## CHEMIN DU RETOUR (combat.gd, combat_tactical.gd) sans regarder d'où le combat venait : un essai de l'arène
## écrivait l'essai PAR-DESSUS la partie en cours. Relevé chez l'auteur : son `slot_1` portait
## `nom_equipe = "Essai (mise au point)"` — sa partie avait été remplacée par un essai. Et comme l'écran neuf
## de l'arène relit ensuite l'état de la PARTIE, le système avait changé, donc la LISTE DES MONSTRES aussi :
## les fiches mémorisées n'y étaient plus, la reprise ne posait plus rien, et l'auteur retrouvait « tout vide
## sauf la configuration ».
##
## ⚠️ CE QUE CET ESSAI NE FAIT PAS, ET C'EST VOULU : il n'instancie aucun écran de combat (une fin de combat
## ne se monte pas sans écran), et il ne recopie AUCUNE donnée du catalogue — la règle se lit dans
## `FinDeCombat.faut_enregistrer`, qui est précisément ce que les quatre boutons de retour appellent.
##
## ⚠️⚠️ ÉCRITURES REDIRIGÉES : un essai d'arène est capable d'enregistrer une partie (c'est le bug d'origine),
## donc tout ce qui pourrait écrire part dans un dossier de test — jamais dans les sauvegardes du joueur.

const CHEMIN_ARENE := "res://Scenes/Debug/combat_debug.tscn"


## Une fiche terrain du catalogue, trouvée par sa seule PRÉSENCE : de préférence une qui porte une scène peinte (elle
## donne alors ses camps), sinon la première venue.
func _une_fiche_terrain() -> String:
	var premiere := ""
	for terrain in TerrainsDeCombat.get_tous():
		if terrain == null or terrain.resource_path.is_empty():
			continue
		if terrain.scene_peinte != null:
			return terrain.resource_path
		if premiere.is_empty():
			premiere = terrain.resource_path
	return premiere

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## Les trois chemins par lesquels une partie peut s'écrire pendant un test partent ailleurs (règle de
## maison, voir les autres suites qui touchent l'arène) : le dossier des sauvegardes, le fichier d'options
## — il porte le mode de sauvegarde — et le dossier des régions que la suite pourrait fabriquer.
func _rediriger_les_ecritures() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


## ==============================================================================
## 1. LA RÈGLE
## ==============================================================================

## La table de vérité, les quatre cas qui comptent : où l'on va (la scène de retour) et à qui l'on
## appartient (le slot). Un donjon enregistre ; l'arène jamais ; et un état sans partie non plus, même si
## un jour un essai revenait par un autre chemin que l'arène.
func test_la_regle_dit_qui_enregistre() -> void:
	_debut("la règle : qui a le droit d'enregistrer")
	_rediriger_les_ecritures()

	GameState.slot_actuel = 8
	_egal(FinDeCombat.faut_enregistrer("res://Scenes/Maps/donjon.tscn"), true,
		"un combat de donjon, dans une partie : il faut enregistrer")
	_egal(FinDeCombat.faut_enregistrer(GameConstants.TOWN_HUB), true,
		"une défaite en ville, dans une partie : il faut enregistrer")
	_egal(FinDeCombat.faut_enregistrer(GameConstants.DEBUG_COMBAT), false,
		"un combat de l'arène : on n'enregistre JAMAIS")

	GameState.slot_actuel = GameState.SLOT_AUCUN
	_egal(FinDeCombat.faut_enregistrer("res://Scenes/Maps/donjon.tscn"), false,
		"sans partie en cours, même un donjon n'enregistre pas")
	_egal(FinDeCombat.faut_enregistrer(GameConstants.DEBUG_COMBAT), false,
		"l'arène sans partie : on n'enregistre pas non plus")

	_fin("la règle : qui a le droit d'enregistrer")


## ==============================================================================
## 2. LE PARCOURS RÉEL — un essai monté, puis lancé
## ==============================================================================

## ⭐⭐⭐ C'EST ICI QUE LE BUG VIVAIT : on monte un essai comme l'auteur (une carte, un héros) et on le LANCE.
## À cet instant précis, `_mettre_de_cote` a posé l'état d'un essai, et c'est ce que les quatre boutons de
## retour interrogent. La règle doit répondre NON.
func test_un_essai_lance_ne_s_enregistre_pas() -> void:
	_debut("un essai lancé depuis une carte")
	_rediriger_les_ecritures()
	GameState.equipe_active = null
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()

	var arene: Control = (load(CHEMIN_ARENE) as PackedScene).instantiate()
	add_child(arene)
	arene.call("_poser_le_terrain", _une_fiche_terrain())
	arene._terrain_a_preter = true
	arene.call("_preter_le_terrain")
	if arene._choix_joueur[0].item_count > 1:
		arene._choix_joueur[0].selected = 1

	var parti: bool = arene.call("preparer_l_essai")
	# ⭐⭐ ET ELLE DIT POURQUOI (24 déc. 2026) : « l'essai n'est pas parti » a plusieurs causes possibles, et
	# l'arène les annonce elle-même dans `_message` (« choisissez au moins un personnage », « trop d'équipes »…).
	# Sans cette phrase, un rouge en suite ne dit rien de plus que « non », et il faut tout remonter à la main.
	var raison := ""
	if not parti:
		raison = " — l'arène n'a rien dit" if arene._message == null else " — l'arène dit : « %s »" % arene._message.text
	_verifier(parti, "l'essai aurait dû partir (un héros et une carte sont choisis)%s" % raison)

	# Ce que le lancement a posé : c'est la seule chose que les boutons de retour regardent.
	_egal(GameState.slot_actuel, GameState.SLOT_AUCUN,
		"un essai lancé met la partie de côté (aucun slot à écrire)")
	_egal(FinDeCombat.faut_enregistrer(GameState.scene_retour_combat), false,
		"le retour d'un essai ne doit RIEN enregistrer")

	# Et la ceinture tient même si la scène de retour n'a pas été remplie par le lancement.
	_egal(FinDeCombat.faut_enregistrer(""), false,
		"le slot d'un essai suffit à lui seul à interdire l'enregistrement")

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	arene.free()
	# ⚠️ `_fin` est ce qui SIGNALE les échecs : l'oublier rendrait cet essai aveugle (il passerait au vert
	# quoi qu'il arrive). Le nettoyage ci-dessus se fait donc AVANT elle, jamais à sa place.
	_fin("un essai lancé depuis une carte")
