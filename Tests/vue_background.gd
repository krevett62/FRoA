extends Node

## ⭐⭐⭐⭐⭐ VUE DE CONTRÔLE — LE PASSÉ DANS L'ÉCRAN DE CRÉATION (6 janv. 2027).
##
## Elle INSTANCIE le vrai écran du centre d'entraînement (`Scenes/Hub/training_grounds.tscn`) et le laisse vivre :
## c'est donc le VRAI chemin du joueur qui est éprouvé — le sélecteur construit en code par l'écran, sa description,
## et le bouton « Recruter » qui appelle `CreationPersonnage.creer` avec l'identifiant choisi.
##
## ⚠️⚠️ ET C'EST POUR ÇA QU'ELLE REDIRIGE LES ÉCRITURES AVANT DE L'INSTANCIER : ce bouton appelle
## `GameState.sauvegarder_partie()`, et sans ces lignes il écrirait dans la PARTIE DE L'AUTEUR. Le dossier de test et
## le slot 8 sont la convention du projet (voir Tests/test_backgrounds.gd).
##
## ⭐⭐ ELLE JOUE LES DEUX GESTES QUE L'ÉCRAN ATTEND, PARCE QU'UN TIRAGE FRAIS NE LES DONNE PAS : aucune classe n'est
## d'abord « ouverte » pour les caractéristiques tirées (le bouton reste alors grisé), et il reste des points de bonus
## à répartir. Elle RELANCE donc le tirage jusqu'à ce qu'une classe s'ouvre, puis distribue les points par les boutons
## « + » de l'écran — les gestes du joueur, avec LEURS gardes (le plafond, les points restants).
##
## Le clic sur « Recruter », lui, vient de l'outil (voir les entrées de la vue) : c'est le geste qu'on veut voir
## passer par le vrai bouton.

const ECRAN := "res://Scenes/Hub/training_grounds.tscn"

## Combien de tirages on accepte avant de renoncer — un tirage qui n'ouvre aucune classe est possible, et on veut le
## DIRE plutôt que de tourner sans fin.
const RELANCES_MAX: int = 300


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test")
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"

	var ecran: Control = load(ECRAN).instantiate()
	add_child(ecran)
	await get_tree().process_frame
	await get_tree().process_frame

	_montrer_le_selecteur(ecran)
	_preparer_le_personnage(ecran)

	# ⚠️ ON ATTEND LE GESTE DU JOUEUR (le clic arrive par les entrées de l'outil) : c'est ce clic-là qui doit passer
	# par le vrai bouton, et c'est SON effet qu'on lit ensuite.
	ecran.btn_valider.pressed.connect(_sur_le_clic, CONNECT_DEFERRED)


func _montrer_le_selecteur(ecran: Control) -> void:
	print("[vue] sélecteur de passé : ", ecran.option_background)
	if ecran.option_background == null:
		print("[vue] AUCUN sélecteur de passé : le catalogue n'en propose aucun")
		return
	print("[vue] passé proposé (%d) :" % ecran.option_background.item_count)
	for i in range(ecran.option_background.item_count):
		print("      %d. %s → %s" % [
			i, ecran.option_background.get_item_text(i), ecran.option_background.get_item_metadata(i)
		])
	print("[vue] description affichée : ", ecran.label_desc_background.text)
	print("[vue] passé choisi : « %s »" % ecran._background_choisi())


## ⭐ LES DEUX GESTES DU JOUEUR. On ne recopie aucune règle : « une classe est ouverte » se lit sur les articles que
## l'ÉCRAN a grisés, et la répartition passe par les boutons « + » (dont la garde arrête d'elle-même au plafond et
## quand il n'y a plus de points).
func _preparer_le_personnage(ecran: Control) -> void:
	var relances := 0
	while not _une_classe_ouverte(ecran) and relances < RELANCES_MAX:
		var cible := _classe_la_plus_proche(ecran)
		var cle := "" if cible == null else _cle_a_combler(ecran, cible)
		if cle.is_empty():
			# Rien à viser (aucune classe ne se rapproche, ou ses exigences sont déjà comblées sans qu'elle
			# s'ouvre) : le joueur relancerait le tirage, on fait pareil.
			ecran._tirer_nouvelles_stats()
			relances += 1
			continue
		var avant := int(ecran.stats_actuelles.get(cle, 0))
		var bouton: Button = ecran.boutons_plus.get(cle, null)
		if bouton != null:
			bouton.pressed.emit()
		if int(ecran.stats_actuelles.get(cle, 0)) == avant:
			# ⚠️ LE BOUTON N'A RIEN PU (plus de points, ou plafond atteint) : c'est le moment de relancer le tirage.
			ecran._tirer_nouvelles_stats()
			relances += 1
	if not _une_classe_ouverte(ecran):
		print("[vue] %d tirages, et AUCUNE classe ouverte : le bouton restera grisé" % relances)
		return
	print("[vue] %d relance(s) du tirage avant qu'une classe s'ouvre" % relances)
	print("[vue] classe retenue : %s" % ecran.option_classe.get_item_text(ecran.option_classe.selected))

	# ⭐⭐ ET LES POINTS QUI RESTENT SE RÉPARTISSENT ENSUITE, où le joueur veut : tant qu'il en reste, l'écran refuse
	# la création (« Il reste N point(s) de caractéristiques à répartir »), même avec une classe ouverte.
	var tours := 0
	while int(ecran.points_bonus_restants) > 0 and tours < RELANCES_MAX:
		for cle in CreationPersonnage.get_stats_cles():
			var bouton: Button = ecran.boutons_plus.get(cle, null)
			if bouton != null:
				bouton.pressed.emit()
		tours += 1
	print("[vue] points de bonus restants : %d" % int(ecran.points_bonus_restants))
	print("[vue] « Recruter » désactivé : %s — raison : « %s »" % [
		ecran.btn_valider.disabled, ecran.label_raison_recruter.text
	])


## ⭐ LA CLASSE LA PLUS PROCHE DE CE TIRAGE : celle dont les exigences demandent le MOINS de points. Les exigences sont
## LUES dans la définition (`DefinitionClasse.exigences`) et jaugées sur les caractéristiques FINALES, exactement
## comme le fait l'écran — aucune règle n'est recopiée ici.
func _classe_la_plus_proche(ecran: Control) -> DefinitionClasse:
	var meilleure: DefinitionClasse = null
	var manque_min := -1
	for def_classe in CreationPersonnage.get_classes_jouables():
		if not DefinitionsPersonnage.peut_embrasser(_race_du_tirage(ecran), def_classe.id):
			continue
		var manque := _manque(def_classe, ecran)
		if manque_min < 0 or manque < manque_min:
			manque_min = manque
			meilleure = def_classe
	return meilleure


func _manque(def_classe: DefinitionClasse, ecran: Control) -> int:
	var finales := CreationPersonnage.get_stats_finales(
		ecran.stats_actuelles, _race_du_tirage(ecran), def_classe.id
	)
	var manque := 0
	for cle in def_classe.exigences:
		manque += maxi(0, int(def_classe.exigences[cle]) - int(finales.get(cle, 0)))
	return manque


## La première exigence que ce tirage ne remplit pas encore : c'est là qu'un point doit aller.
func _cle_a_combler(ecran: Control, cible: DefinitionClasse) -> String:
	var finales := CreationPersonnage.get_stats_finales(
		ecran.stats_actuelles, _race_du_tirage(ecran), cible.id
	)
	for cle in cible.exigences:
		if int(finales.get(cle, 0)) < int(cible.exigences[cle]):
			return cle
	return ""


func _race_du_tirage(ecran: Control) -> GameConstants.Races:
	return ecran.option_race.get_selected_id() as GameConstants.Races


func _une_classe_ouverte(ecran: Control) -> bool:
	if ecran.option_classe == null:
		return false
	for i in range(ecran.option_classe.item_count):
		if not ecran.option_classe.is_item_disabled(i):
			return true
	return false


func _sur_le_clic() -> void:
	await get_tree().process_frame
	if GameState.guilde_personnages.is_empty():
		print("[vue] le clic n'a créé personne")
		return
	var perso: FicheEntite = GameState.guilde_personnages[GameState.guilde_personnages.size() - 1]
	print("[vue] créé : %s — passé « %s » (définition : %s)" % [
		perso.nom, perso.background, perso.get_definition_background()
	])
	for cle in GameConstants.get_ids_des_competences():
		var bonus := perso.get_bonus_competence(cle)
		if bonus != 0:
			print("      %s %s" % [
				GameConstants.get_nom_competence(cle), GameConstants.formater_modificateur(bonus)
			])
	print("[vue] sac (%d) :" % perso.inventaire.size())
	for item in perso.inventaire:
		print("      %s (vendable : %s)" % [item.get_nom_affiche(), item.sellable])
	for capacite in perso.get_toutes_capacites():
		print("      capacité : %s (de %s)" % [
			capacite.nom, DefinitionsPersonnage.nom_de_classe(perso.classe)
		])
	print("[vue] sauvegardes écrites dans : %s (slot %d)" % [
		GameState.dossier_sauvegardes, GameState.slot_actuel
	])
