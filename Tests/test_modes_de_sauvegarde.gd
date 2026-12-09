extends Node

## ⭐⭐⭐ LES DEUX MODES DE SAUVEGARDE (voir GameConstants.ModeSauvegarde) — demande de l'auteur, 7 déc. 2026.
##
##   • HARDCORE — la partie s'écrit toute seule, partout.
##   • MANUEL — l'écriture automatique va dans une SAUVEGARDE AUTOMATIQUE à part ; le slot du joueur ne
##     bouge que sur son geste (taverne, camp).
##
## ⚠️⚠️ ON ISOLE LES DEUX CHEMINS, sans quoi ces tests écriraient dans la partie du joueur : le dossier des
## sauvegardes (comme test_sauvegardes) ET le fichier des options, qui vit ailleurs dans user://.
##
## ⚠️ Aucune valeur n'est recopiée des constantes : les modes se lisent dans GameConstants.ModeSauvegarde, et
## les noms à l'écran dans GameConstants.get_nom_mode — c'est l'auteur qui les règle, pas ce fichier.

const DOSSIER_TEST := "user://sauvegardes_test"
const OPTIONS_TEST := "user://sauvegardes_test/options_test.cfg"
const SLOT := 8
## ⚠️ L'écran des options n'a pas de `class_name` (il vit dans une scène du menu) : on charge son script.
const ECRAN_OPTIONS := preload("res://Scenes/Menu/options_screen.gd")

var etat: Node = null
var echecs: Array[String] = []
var _options_du_joueur: String = ""


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)
	_nettoyer_dossier()
	# ⚠️ Les options du joueur : on retient où elles étaient, et on travaille dans le dossier de test.
	if _options_du_joueur.is_empty():
		_options_du_joueur = Options.chemin
	Options.chemin = OPTIONS_TEST


func _fin(nom_test: String) -> void:
	_nettoyer_dossier()
	Options.chemin = _options_du_joueur
	_options_du_joueur = ""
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


func _nettoyer_dossier() -> void:
	var dossier := DirAccess.open(DOSSIER_TEST)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		dossier.remove(fichier)


# Récupère GameState (autoload, sinon une instance neuve) et isole son dossier
func _etat_jeu() -> Node:
	if etat != null:
		return etat
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre != null and arbre.root != null:
		etat = arbre.root.get_node_or_null("GameState")
	if etat == null:
		etat = load("res://Engine/jeu/game_state.gd").new()
	etat.dossier_sauvegardes = DOSSIER_TEST
	return etat


func _lire_slot(slot: int) -> SaveData:
	var jeu := _etat_jeu()
	return ResourceLoader.load(jeu.chemin_slot(slot), "", ResourceLoader.CACHE_MODE_IGNORE) as SaveData


func _lire_autosave(slot: int) -> SaveData:
	var jeu := _etat_jeu()
	return ResourceLoader.load(jeu.chemin_autosave(slot), "", ResourceLoader.CACHE_MODE_IGNORE) as SaveData


## Une partie neuve dans le dossier de test, avec le mode voulu en option.
func _partie_neuve(mode: GameConstants.ModeSauvegarde) -> Node:
	var jeu := _etat_jeu()
	Options.set_mode_par_defaut(mode)
	jeu.slot_actuel = SLOT
	jeu.nouvelle_partie(SLOT)
	return jeu


## ==============================================================================
## 1. LE MODE D'UNE PARTIE VIENT DES OPTIONS, UNE SEULE FOIS
## ==============================================================================

func test_une_partie_neuve_prend_le_mode_des_options() -> void:
	_debut("Le mode d'une partie neuve est celui des options")
	var jeu := _partie_neuve(GameConstants.ModeSauvegarde.MANUEL)
	_egal(jeu.mode_sauvegarde, GameConstants.ModeSauvegarde.MANUEL, "La partie naît en mode manuel")
	_verifier(jeu.sauvegarde_manuelle(), "…et elle le dit")

	var slot := _lire_slot(SLOT)
	_verifier(slot != null, "La partie neuve a bien écrit son slot")
	if slot != null:
		_egal(slot.mode_sauvegarde, GameConstants.ModeSauvegarde.MANUEL, "…et le mode part avec la sauvegarde")

	# ⭐⭐⭐ ON NE CHANGE PAS LE MODE D'UNE PARTIE COMMENCÉE, MÊME EN CHANGEANT L'OPTION : c'est la
	# sauvegarde qui décide, et c'est tout l'intérêt — sinon le mode hardcore ne serait qu'une promesse.
	Options.set_mode_par_defaut(GameConstants.ModeSauvegarde.HARDCORE)
	jeu.charger_partie(SLOT)
	_egal(
		jeu.mode_sauvegarde, GameConstants.ModeSauvegarde.MANUEL,
		"Une partie commencée garde son mode, quoi qu'on mette dans les options"
	)
	_fin("Le mode d'une partie neuve est celui des options")


## ==============================================================================
## 2. L'ÉCRITURE AUTOMATIQUE NE TOUCHE PAS LE SLOT EN MODE MANUEL
## ==============================================================================

func test_la_sauvegarde_automatique_va_dans_l_autosave() -> void:
	_debut("En mode manuel, l'écriture automatique va dans l'autosave")
	var jeu := _partie_neuve(GameConstants.ModeSauvegarde.MANUEL)
	var avant := _lire_slot(SLOT)
	_verifier(avant != null, "Le slot existe avant l'essai")

	jeu.gold = 4321
	_verifier(jeu.sauvegarder_partie(), "L'écriture automatique réussit")

	var apres := _lire_slot(SLOT)
	if avant != null and apres != null:
		_egal(apres.gold, avant.gold, "…et le slot n'a pas bougé d'un po")
	var auto := _lire_autosave(SLOT)
	_verifier(auto != null, "L'autosave a été écrite")
	if auto != null:
		_egal(auto.gold, 4321, "…avec l'état du moment")

	# ⚠️ Et le geste du joueur, lui, écrit bel et bien dans le slot.
	jeu.gold = 777
	_verifier(jeu.sauvegarder_manuellement(), "Le geste du joueur réussit")
	var apres_geste := _lire_slot(SLOT)
	if apres_geste != null:
		_egal(apres_geste.gold, 777, "…et cette fois le slot suit")
	var auto_apres := _lire_autosave(SLOT)
	if auto_apres != null:
		_egal(auto_apres.gold, 4321, "…sans que l'autosave efface ce qu'elle gardait")
	_fin("En mode manuel, l'écriture automatique va dans l'autosave")


## ==============================================================================
## 3. REPRENDRE L'AUTOSAVE LAISSE LE SLOT INTACT
## ==============================================================================

func test_reprendre_l_autosave_ne_touche_pas_au_slot() -> void:
	_debut("Reprendre l'autosave laisse le slot du joueur intact")
	var jeu := _partie_neuve(GameConstants.ModeSauvegarde.MANUEL)

	jeu.gold = 111
	jeu.sauvegarder_manuellement()
	jeu.gold = 222
	jeu.sauvegarder_partie()  # automatique : dans l'autosave

	jeu.gold = 0
	_verifier(jeu.charger_partie(SLOT, true), "On reprend la sauvegarde automatique")
	_egal(jeu.gold, 222, "…et on retrouve l'état qu'elle gardait")
	_egal(jeu.slot_actuel, SLOT, "…en jouant toujours SON slot")

	# ⚠️ Le slot, lui, contient encore ce que le joueur y avait mis.
	var slot := _lire_slot(SLOT)
	if slot != null:
		_egal(slot.gold, 111, "Le slot n'a pas été écrasé par la reprise")
	_fin("Reprendre l'autosave laisse le slot du joueur intact")


## ==============================================================================
## 4. EN HARDCORE, RIEN NE CHANGE — ET PAS D'AUTOSAVE
## ==============================================================================

func test_le_mode_hardcore_n_a_pas_d_autosave() -> void:
	_debut("En hardcore, la partie s'écrit dans son slot et il n'y a pas d'autosave")
	var jeu := _partie_neuve(GameConstants.ModeSauvegarde.HARDCORE)
	_verifier(not jeu.sauvegarde_manuelle(), "La partie est bien en hardcore")

	jeu.gold = 850
	_verifier(jeu.sauvegarder_partie(), "L'écriture automatique réussit")
	var slot := _lire_slot(SLOT)
	if slot != null:
		_egal(slot.gold, 850, "…et elle va dans le slot, comme avant")
	_verifier(
		not FileAccess.file_exists(jeu.chemin_autosave(SLOT)),
		"Aucune sauvegarde automatique n'est écrite en hardcore : elle n'aurait rien de plus à dire"
	)

	# ⭐ Une sauvegarde SANS mode (une vieille partie) est HARDCORE : c'est ce qu'elle était.
	var ancienne := SaveData.new()
	ancienne.gold = 42
	_egal(
		ancienne.mode_sauvegarde, GameConstants.ModeSauvegarde.HARDCORE,
		"Une sauvegarde d'avant ce champ est hardcore"
	)
	_fin("En hardcore, la partie s'écrit dans son slot et il n'y a pas d'autosave")


## ==============================================================================
## 5. LES OPTIONS VIVENT À PART, ET LE MODE S'ANNONCE À L'ÉCRAN
## ==============================================================================

func test_les_options_vivent_hors_des_sauvegardes() -> void:
	_debut("Les options vivent dans leur fichier, et le mode s'annonce à l'écran")
	_etat_jeu()

	Options.set_mode_par_defaut(GameConstants.ModeSauvegarde.MANUEL)
	_egal(
		Options.get_mode_par_defaut(), GameConstants.ModeSauvegarde.MANUEL,
		"Le réglage se relit après avoir été écrit"
	)
	_verifier(FileAccess.file_exists(OPTIONS_TEST), "…dans SON fichier, à côté des sauvegardes")

	# ⭐⭐⭐ LE NOM DU MODE S'ÉCRIT À UN SEUL ENDROIT (GameConstants.get_nom_mode) : l'écran de chargement
	# le lit, il ne l'invente pas. Et la ligne du slot le porte, à la suite des infos de la partie.
	var ecran: SaveSlots = SaveSlots.new()
	var infos := {
		"slot": 3, "existe": true, "nom": "Essai", "date_texte": "01/01/2027 à 10:00",
		"personnages": 4, "niveau": 2, "or": 120,
		"mode": GameConstants.ModeSauvegarde.MANUEL, "autosave": false, "autosave_date_texte": "",
	}
	var texte: String = ecran.call("_texte_slot", infos)
	_verifier(
		texte.contains(GameConstants.get_nom_mode(GameConstants.ModeSauvegarde.MANUEL)),
		"La ligne du slot annonce le mode : %s" % texte
	)
	var infos_hardcore := infos.duplicate()
	infos_hardcore.mode = GameConstants.ModeSauvegarde.HARDCORE
	_verifier(
		(ecran.call("_texte_slot", infos_hardcore) as String).contains(
			GameConstants.get_nom_mode(GameConstants.ModeSauvegarde.HARDCORE)
		),
		"…et l'autre mode aussi"
	)
	ecran.free()

	# ⭐⭐⭐ ET L'ÉCRAN DES OPTIONS AUSSI (corrigé le 10 déc. 2026) : son menu recopiait les deux noms à la
	# main (« Manuel », « Hardcore »), donc rebaptiser un mode ne l'aurait pas changé là. Le mot vient
	# maintenant de la même source ; ce que ce menu écrit EN PLUS, c'est ce que le mode CHANGE.
	var options: Control = ECRAN_OPTIONS.new()
	var libelle_manuel: String = options.call("_libelle_mode", GameConstants.ModeSauvegarde.MANUEL)
	_verifier(
		libelle_manuel.contains(GameConstants.get_nom_mode(GameConstants.ModeSauvegarde.MANUEL)),
		"Le menu des options nomme le mode comme le jeu : %s" % libelle_manuel
	)
	var libelle_hardcore: String = options.call("_libelle_mode", GameConstants.ModeSauvegarde.HARDCORE)
	_verifier(
		libelle_hardcore.contains(GameConstants.get_nom_mode(GameConstants.ModeSauvegarde.HARDCORE)),
		"…et l'autre mode aussi : %s" % libelle_hardcore
	)
	options.free()

	_fin("Les options vivent dans leur fichier, et le mode s'annonce à l'écran")
