extends Control

## ⭐⭐ HARNAIS : LE PORTRAIT SUR LA FICHE (demande de l'auteur, 8 déc. 2026 : « le portrait s'affiche en
## tout petit », puis « quand je clique dessus il m'ouvre une fenêtre de choix/édition mais je n'ai aucun
## contrôle ni choix »).
##
## Il MESURE et il MONTRE :
##   1. la TAILLE du bouton de portrait (le portrait doit se voir, pas se deviner) ;
##   2. le nombre de portraits proposés — le vrai défaut était là : les 344 images du projet vivent dans
##      `Assets/Portraits/Characters/`, et le dresseur ne descendait pas dans les sous-dossiers ;
##   3. le sélecteur OUVERT, à l'écran, pour que la capture le montre.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : la fiche est dupliquée, comme partout dans Tests/.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8

	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Cobaye"
	fiche.pv_max = 20
	fiche.pv_actuels = 20

	var trouves := Portraits.get_les_portraits()
	print("portraits proposés : ", trouves.size())
	if not trouves.is_empty():
		fiche.chemin_du_portrait = trouves[0]
		print("choisi : ", trouves[0], " → texture = ", fiche.get_portrait() != null)

	var fiche_popup := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche_popup)
	fiche_popup.ouvrir(fiche)
	await get_tree().process_frame
	await get_tree().process_frame

	var bouton := fiche_popup.find_child("BtnPortrait", true, false) as Button
	if bouton != null:
		print("bouton portrait : taille = ", bouton.size, " | icône = ", bouton.icon != null,
			" | texte = « ", bouton.text, " »")
		var champ := fiche_popup.find_child("InputNomPerso", true, false) as Control
		if champ != null:
			print("champ du nom    : taille = ", champ.size, " (il ne doit pas s'étirer avec le portrait)")
		bouton.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		var liste := get_tree().root.find_child("ListePortraits", true, false) as ItemList
		var apercu := get_tree().root.find_child("ApercuPortrait", true, false) as TextureRect
		print("sélecteur       : liste trouvée = ", liste != null,
			" | entrées = ", liste.item_count if liste != null else -1,
			" | aperçu = ", apercu != null)
