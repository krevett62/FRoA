extends Control

## ⭐⭐⭐ LA LIGNE ROUGE DU BOUTON « RECRUTER » — un harnais de vérification à l'œil (demande de l'auteur,
## 12 déc. 2026 : « une ligne de texte rouge tant que le bouton Recruter est grisé précisant la raison »).
##
## ⚠️ IL NE VÉRIFIE RIEN : les tests s'en chargent (Tests/test_recruter_raison.gd). Il MONTE le vrai écran, le
## met dans les trois états où le bouton se grise, et dit ce que la ligne affiche pour chacun — une capture ne
## montrerait qu'un état à la fois.
##
## ⚠️⚠️ ET L'ÉTAT « AUCUNE CLASSE » SE FORCE : depuis la relance du tirage (voir
## CreationPersonnage.rouler_caracteristiques), un tirage ouvre TOUJOURS au moins une classe — c'est ce que
## l'auteur a demandé. Il n'y a donc plus de tirage malheureux qui l'afficherait tout seul.
##
## ⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ : regarder un écran ne doit ni lire les réglages du joueur ni les
## écrire.

const CHEMIN_OPTIONS_DU_HARNAIS: String = "user://sauvegardes_test/options_harnais_raison.cfg"


func _ready() -> void:
	Options.chemin = CHEMIN_OPTIONS_DU_HARNAIS
	var ecran := (load("res://Scenes/Hub/training_grounds.tscn") as PackedScene).instantiate()
	add_child(ecran)

	# ⚠️ ON ATTEND UNE IMAGE : l'écran tire ses caractéristiques et remplit ses listes dans _ready, et les
	# conteneurs répartissent leurs enfants à la fin de la première.
	await get_tree().process_frame

	# --- 1. DES POINTS EN ATTENTE (le cas ordinaire d'une répartition) ---
	ecran.stats_actuelles = _stats_ouvertes()
	ecran.points_bonus_restants = 3
	ecran._actualiser_ui()
	await get_tree().process_frame
	_dire(ecran, "Quelques points à répartir")

	# --- 2. LA GUILDE PLEINE ---
	ecran.points_bonus_restants = 0
	for i in range(GameConstants.MAX_CHARACTERS):
		GameState.guilde_personnages.append(FicheEntite.new())
	ecran._actualiser_ui()
	await get_tree().process_frame
	_dire(ecran, "La guilde pleine")
	GameState.guilde_personnages.clear()

	# --- 3. AUCUNE CLASSE OUVERTE (l'état que la relance empêche désormais : on le force pour le regarder) ---
	# ⚠️ On laisse l'écran DANS CET ÉTAT : c'est celui qui mérite la capture, puisqu'il n'arrive plus.
	for cle in CreationPersonnage.get_stats_cles():
		ecran.stats_actuelles[cle] = 1
	ecran._actualiser_ui()
	await get_tree().process_frame
	_dire(ecran, "Aucune classe ouverte (forcé)")


func _dire(ecran: Control, titre: String) -> void:
	var ligne: Label = ecran.find_child("LabelRaisonRecruter", true, false)
	var bouton: Button = ecran.find_child("BtnValider", true, false)
	if ligne == null or bouton == null:
		print("%s : la ligne ou le bouton est absent de la scène" % titre)
		return
	print("%s -> bouton %s, ligne : « %s »" % [
		titre,
		"grisé" if bouton.disabled else "actif",
		ligne.text,
	])


## La plus haute exigence du catalogue PAR CARACTÉRISTIQUE, plus une marge : de quoi ouvrir une classe même
## après un modificateur de race. Lu dans les fiches, jamais écrit ici.
func _stats_ouvertes() -> Dictionary:
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = 10
	for def_classe in CreationPersonnage.get_classes_jouables():
		for cle in def_classe.exigences:
			stats[cle] = maxi(int(stats[cle]), int(def_classe.exigences[cle]) + 3)
	return stats
