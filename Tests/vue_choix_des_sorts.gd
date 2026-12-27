extends Control

## ⭐⭐⭐⭐⭐ LE HARNAIS DU CHOIX DES SORTS (6 janv. 2027) — pour VOIR, sur la vraie fiche, ce qu'un personnage
## se voit proposer : ses sorts à choisir, tels que le MOTEUR les filtre (l'édition de la classe, le niveau
## d'emplacement qu'il reste, les coquilles du compendium, et ce qui n'est PAS un sort).
##
## ⚠️⚠️ ET DEPUIS LE 6 JANVIER, IL MONTRE AUSSI LES DEUX DÉFAUTS QUE L'AUTEUR A SIGNALÉS CE JOUR-LÀ, en
## passant par la PORTE DU JEU (`GameState.charger_guilde_initiale`, donc `arriver_du_roster`) :
##   • un personnage de ROSTER qui n'a pas tout son dû se voit OUVRIR LE CHOIX DES SORTS QUI LUI MANQUENT
##     (« les personnages du roster devraient avoir un choix/ajout de sorts si leur liste actuelle est plus
##     petite que ce dont ils ont le droit ») ;
##   • une classe qui CONNAÎT TOUTE SA LISTE reçoit la sienne à l'ARRIVÉE (le clerc, qui « n'apprend aucun
##     sort »).
## La console DIT tout ce qu'il faut lire — ce que chacun connaît, ce que sa classe exige, ce qui l'attend —
## et l'écran ouvre la fiche du premier personnage qui a un choix.
##
## ⚠️ UN HARNAIS N'ÉCRIT JAMAIS DANS LES FICHES DU PROJET : la partie n'est pas touchée (dossier de sauvegardes,
## options et régions détournés vers le dossier d'essai, slot 8, comme tous les harnais du projet).

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"
const CLASSE := GameConstants.Classes.MAGE


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais choix des sorts"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"

	# 1. LE ROSTER DU JEU, PAR LA PORTE DU JEU : c'est le cas de l'auteur (ses cinq personnages de départ).
	var a_montrer := _le_roster_du_jeu()

	# 2. À DÉFAUT, un mage NEUF monté par la porte de la création : il montre ce que la NAISSANCE ouvre, et
	# la comparaison avec l'arrivée se lit dans la console.
	if a_montrer == null:
		a_montrer = _un_mage()
		GameState.guilde_personnages.append(a_montrer)

	var equipe := GameState.creer_equipe("Le grimoire")
	GameState.ajouter_membre(equipe, a_montrer)
	GameState.definir_equipe_active(equipe)

	var fiche: PopupFichePerso = (load(CHEMIN_FICHE) as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(a_montrer)
	_ouvrir_le_dialogue_des_choix(fiche, a_montrer)


## ⭐⭐⭐⭐⭐ CE QU'UN PERSONNAGE DE ROSTER REÇOIT EN ARRIVANT (6 janv. 2027) : le mage doit voir s'ouvrir les
## sorts qui lui manquent, le clerc recevoir sa liste entière. On charge donc la guilde par la porte du jeu, et
## l'on dit pour chacun ce que la fiche porte APRÈS son arrivée.
## Rend le premier personnage qui a un choix de sorts en attente — celui que l'écran montrera.
func _le_roster_du_jeu() -> FicheEntite:
	var charges := GameState.charger_guilde_initiale()
	print("=== ROSTER DU JEU : %d personnage(s), reçus par arriver_du_roster ===" % charges)
	var a_montrer: FicheEntite = null
	for perso_brut in GameState.guilde_personnages:
		var perso := perso_brut as FicheEntite
		if perso == null:
			continue
		var def_classe := perso.get_definition_classe()
		var nom_classe := "sans classe"
		var regle := "—"
		if def_classe != null:
			nom_classe = def_classe.nom
			regle = (
				"connaît toute sa liste"
				if def_classe.connait_toute_sa_liste
				else "%d sort(s) à connaître au niveau %d" % [def_classe.get_sorts_dus(perso.level), perso.level]
			)
		var attendant := _sorts_attendus(perso)
		print("  %-9s %-9s niveau %2d : %2d sort(s) au grimoire · %s · %d en attente d'un choix" % [
			perso.nom, nom_classe, perso.level, perso.get_nb_sorts_connus(), regle, attendant
		])
		if a_montrer == null and attendant > 0:
			a_montrer = perso
	return a_montrer


## Ce qu'un personnage attend encore AU CHOIX, en sorts seuls — la même lecture que la fiche.
func _sorts_attendus(perso: FicheEntite) -> int:
	var total := 0
	for choix in perso.choix_en_attente:
		if choix is Dictionary and str(choix.get("type", "")) == "sort":
			total += int(choix.get("nombre", 0))
	return total


## Un mage de niveau 1, monté par LA PORTE DU JEU (`appliquer_definition_classe`) : c'est elle qui reçoit la liste de
## sa classe, ses emplacements et ses choix de sorts — un personnage fabriqué à la main n'en ouvrirait aucun.
func _un_mage() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Sylvain"
	perso.classe = CLASSE
	perso.level = 1
	perso.intelligence = 16
	perso.constitution = 14
	perso.pv_max = 10
	perso.pv_actuels = 10
	perso.appliquer_definition_classe()
	return perso


## Le bouton des choix est FABRIQUÉ par l'écran (il n'est pas dans la scène) : on le trouve donc par ce qu'il dit, au
## lieu de l'appeler en douce. Et les candidats se lisent dans la console en même temps qu'à l'écran.
func _ouvrir_le_dialogue_des_choix(fiche: PopupFichePerso, perso: FicheEntite) -> void:
	print("--- %s, %s de niveau %d : %d choix en attente ---" % [
		perso.nom, GameConstants.get_nom_classe(perso.classe), perso.level, perso.choix_en_attente.size()
	])
	for index in range(perso.choix_en_attente.size()):
		var choix: Dictionary = perso.choix_en_attente[index]
		var candidats := perso.get_candidats_choix(index)
		print("  %s à choisir : %d — %d candidat(s)" % [
			str(choix.get("type", "")), int(choix.get("nombre", 1)), candidats.size()
		])
		for cap in candidats:
			print("     • %-34s niveau d'emplacement %2d · édition %d · catégorie %s" % [
				cap.nom, cap.niveau_slot, cap.edition, cap.categorie
			])
	for enfant in fiche.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text.begins_with("Choix à faire"):
			bouton.pressed.emit()
			return
	print("⚠️ Le bouton « Choix à faire » n'a pas été trouvé : rien à afficher (aucun choix en attente ?).")
