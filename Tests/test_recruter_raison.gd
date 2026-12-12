extends Node

## ⭐⭐⭐ LA LIGNE ROUGE DU BOUTON « RECRUTER » (demande de l'auteur, 12 déc. 2026 : « une ligne de texte rouge
## tant que le bouton Recruter est grisé précisant la raison »).
##
## ⚠️⚠️ RIEN N'EST RECOPIÉ ICI : la phrase vient de l'ÉCRAN (`_raison_de_ne_pas_recruter`), la place et la
## couleur de la ligne de la SCÈNE, et les seuils des FICHES. Un seuil recopié ferait échouer ce fichier le
## jour où l'auteur ajuste son catalogue, au lieu de le protéger.

const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_recruter.cfg"
const CHEMIN_SCENE: String = "res://Scenes/Hub/training_grounds.tscn"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_isoler_sauvegardes()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	_rendre_les_sauvegardes()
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


## ⚠️⚠️ L'ÉCRAN SAUVEGARDE (il le fait à chaque recrue) ET LIT LE FICHIER D'OPTIONS : les deux sont redirigés,
## sans quoi le test écrirait dans le dossier du joueur.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test recruter"
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	DefinitionsRegions.dossier_regions = "user://regions_test"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## L'écran monté, prêt à être interrogé — c'est LUI qui porte la règle, pas une copie.
func _ecran() -> Control:
	var ecran := (load(CHEMIN_SCENE) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


func _fermer(ecran: Control) -> void:
	remove_child(ecran)
	ecran.free()


## ==============================================================================
## DES CARACTÉRISTIQUES QUI OUVRENT LE CATALOGUE
## ==============================================================================

## La plus haute exigence du catalogue PAR CARACTÉRISTIQUE, plus une marge : un modificateur de race peut
## descendre une valeur, et les classes du catalogue ont donc toutes de quoi être ouvertes. ⚠️ On écrit le
## dictionnaire, on ne le répartit pas : le plafond de la création n'entre pas en jeu.
func _stats_ouvertes() -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = 10
	for def_classe in CreationPersonnage.get_classes_jouables():
		for cle in def_classe.exigences:
			stats[cle] = maxi(int(stats[cle]), int(def_classe.exigences[cle]) + 3)
	return stats


## ==============================================================================
## 1. LA LIGNE EST DANS LA SCÈNE, ET ELLE EST ROUGE
## ==============================================================================

func test_la_ligne_est_dans_la_scene() -> void:
	_debut("La ligne de raison est dans la scène, au-dessus du bouton, et rouge")

	var ecran := _ecran()
	var label: Label = ecran.find_child("LabelRaisonRecruter", true, false)
	_verifier(label != null, "La ligne de raison est dans la scène" % [])
	if label == null:
		_fermer(ecran)
		_fin("La ligne de raison est dans la scène, au-dessus du bouton, et rouge")
		return

	# ⭐ ELLE EST ROUGE : on lit la couleur que la scène pose sur l'étiquette (l'auteur l'a demandée rouge, et
	# « rouge » veut dire ici plus de rouge que de vert et de bleu).
	var couleur := label.get_theme_color("font_color")
	_verifier(
		couleur.r > couleur.g and couleur.r > couleur.b,
		"La ligne est rouge (%s)" % str(couleur)
	)

	# ⭐ ET ELLE EST AU-DESSUS DU BOUTON : même parent que le pied de page, et avant lui.
	var pied: Control = ecran.find_child("Footer", true, false)
	_verifier(pied != null, "Le pied de page (qui porte le bouton) est là")
	if pied != null:
		_egal(label.get_parent(), pied.get_parent(), "La ligne est posée dans la même colonne que le bouton")
		_verifier(
			label.get_index() < pied.get_index(),
			"Elle vient au-dessus de lui (elle est en %d, le pied en %d)" % [label.get_index(), pied.get_index()]
		)

	_fermer(ecran)
	_fin("La ligne de raison est dans la scène, au-dessus du bouton, et rouge")


## ==============================================================================
## 2. LA LIGNE DIT LA RAISON, ET LE BOUTON LA SUIT
## ==============================================================================

func test_les_trois_raisons() -> void:
	_debut("Les trois raisons de ne pas recruter, et le bouton qui les suit")

	var ecran := _ecran()
	var label: Label = ecran.find_child("LabelRaisonRecruter", true, false)
	var bouton: Button = ecran.find_child("BtnValider", true, false)
	_verifier(label != null and bouton != null, "La ligne et le bouton sont dans la scène")
	if label == null or bouton == null:
		_fermer(ecran)
		_fin("Les trois raisons de ne pas recruter, et le bouton qui les suit")
		return

	# --- 0. RIEN NE BLOQUE : des caractéristiques qui ouvrent tout, aucun point en attente, la guilde vide ---
	ecran.stats_actuelles = _stats_ouvertes()
	ecran.points_bonus_restants = 0
	ecran._actualiser_ui()
	_verifier(
		not bouton.disabled,
		"Avec de quoi ouvrir une classe et rien à répartir, le bouton est actif (la ligne dit : « %s »)" % label.text
	)
	_egal(label.text, "", "…et la ligne se tait : une phrase vide veut dire qu'on peut recruter")

	# --- 1. LES POINTS EN ATTENTE : le geste qu'il reste à faire ---
	ecran.points_bonus_restants = 1
	ecran._actualiser_ui()
	_verifier(bouton.disabled, "Un point en attente grise le bouton")
	_verifier(label.text.contains("point"), "…et la ligne dit lequel (%s)" % label.text)

	# --- 2. LA CLASSE QU'AUCUNE EXIGENCE N'OUVRE : le cas du tirage malheureux ---
	ecran.points_bonus_restants = 0
	ecran.stats_actuelles = {}
	for cle in CreationPersonnage.get_stats_cles():
		ecran.stats_actuelles[cle] = 1
	ecran._actualiser_ui()
	_verifier(bouton.disabled, "Sans aucune classe ouverte, le bouton est grisé")
	_verifier(
		label.text.contains("Aucune classe"),
		"…et la ligne le dit (%s)" % label.text
	)
	# ⭐ Elle ne se contente pas de refuser : elle CITE la classe choisie et ce qu'elle demande, et les deux
	# viennent des fiches (voir CreationPersonnage.get_manque_classe).
	var id_classe: int = ecran.option_classe.get_selected_id()
	var manque := CreationPersonnage.get_manque_classe(
		id_classe as GameConstants.Classes,
		CreationPersonnage.get_stats_finales(ecran.stats_actuelles, ecran._race_choisie(), id_classe)
	)
	_verifier(
		not manque.is_empty() and label.text.contains(manque),
		"…en citant ce qui manque à la classe choisie (« %s » dans « %s »)" % [manque, label.text]
	)

	# --- 3. LA GUILDE PLEINE : la raison qui ne dépend pas du personnage, et qui passe en premier ---
	ecran.stats_actuelles = _stats_ouvertes()
	for i in range(GameConstants.MAX_CHARACTERS):
		GameState.guilde_personnages.append(FicheEntite.new())
	ecran._actualiser_ui()
	_verifier(bouton.disabled, "La guilde pleine grise le bouton")
	_verifier(
		label.text.contains("complète"),
		"…et c'est ce qu'elle annonce en premier (%s)" % label.text
	)
	GameState.guilde_personnages.clear()

	# ⚠️ ET LE BOUTON SUIT LA LIGNE, dans les deux sens : c'est la phrase qui décide, jamais l'inverse.
	ecran._actualiser_ui()
	_egal(label.text, "", "La guilde vidée, la ligne se tait de nouveau")
	_verifier(not bouton.disabled, "…et le bouton redevient actif")

	_fermer(ecran)
	_fin("Les trois raisons de ne pas recruter, et le bouton qui les suit")
