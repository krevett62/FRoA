extends Control

## ⭐⭐⭐⭐⭐ LE HARNAIS DU CHOIX DES SORTS (6 janv. 2027) — pour VOIR, sur la vraie fiche, la liste qu'un MAGE se voit
## proposer à sa naissance : ses sorts à choisir, tels que le MOTEUR les filtre — l'édition de la classe, le niveau
## d'emplacement qu'il reste, les coquilles du compendium, et ce qui n'est PAS un sort.
##
## ⚠️⚠️ C'EST LUI QUI MONTRE LES DEUX SENTINELLES DE LA FICHE, parce qu'elles ne se voient nulle part ailleurs :
## `cout_mana` à 0 (un pouvoir à mana qui ne dit rien est gratuit) et `niveau_slot` à -1 (« ceci n'est pas un sort »).
## Un effet qu'une POTION porte ne doit donc plus figurer dans la liste des sorts d'un mage, et un sort d'une autre
## édition que la sienne non plus.
##
## ⚠️ UN HARNAIS N'ÉCRIT JAMAIS DANS LES FICHES DU PROJET : la partie n'est pas touchée (dossier de sauvegardes
## détourné, slot d'essai, comme tous les harnais), et le personnage est fabriqué sur place. Les candidats sont aussi
## ÉCRITS DANS LA CONSOLE, pour qu'un coup d'œil au journal suffise (voir `_ouvrir_le_dialogue_des_choix`).

const CHEMIN_FICHE := "res://Scenes/Hub/popup_fiche_perso.tscn"
const CLASSE := GameConstants.Classes.MAGE


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais choix des sorts"

	var perso := _un_mage()
	GameState.guilde_personnages.append(perso)
	var equipe := GameState.creer_equipe("Le grimoire")
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)

	var fiche: PopupFichePerso = (load(CHEMIN_FICHE) as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	_ouvrir_le_dialogue_des_choix(fiche, perso)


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
