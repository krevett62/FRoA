extends Control

## ⭐⭐ HARNAIS : LA RM SE RÈGLE DANS L'ATELIER, À CÔTÉ DE LA DISSIMULATION — ET ON Y ARRIVE PAR F10.
##
## Deux demandes de l'auteur tiennent dans cette capture :
##   1. « peux-tu ajouter au même endroit que la dissimulation le réglage de la MR ? »
##   2. « dans le menu debug en jeu (F10) il me donne les fiches de personnage et pas l'éditeur de
##      combattant, je ne peux donc rien modifier si nécessaire en test ».
##
## Le harnais fait donc le parcours complet : le menu (`avec_menu`, ce que fait la touche F10), le bouton
## « Atelier — régler X », puis la section RAMENÉE À L'ÉCRAN — sans cela la capture ne montrerait que le
## haut de l'atelier, et ne dirait rien des deux demandes.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : la fiche est dupliquée.

## Ce que le harnais donne à voir, en trois temps :
##   • « atelier » — le parcours complet : le menu de F10, le bouton « Atelier — régler X », et l'atelier
##     descendu jusqu'à la RM ET à la dissimulation (c'est le « même endroit » de la demande) ;
##   • « menu » — le seul panneau de F10, avec ses deux boutons par membre ;
##   • « seul » — l'atelier sans le menu, au cas où c'est le MENU qui aurait un défaut : on le verrait ici.
var quoi := "atelier"

## Le roster dont on duplique un combattant : un harnais n'écrit JAMAIS dans les fiches du projet.
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	# Une fiche de la partie, avec des valeurs déjà posées : la capture doit montrer la RM là où elle est,
	# pas à zéro.
	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	fiche.nom = "Cobaye"
	fiche.mr = 25
	fiche.dissimulation = 15
	GameState.guilde_personnages.append(fiche)
	var equipe := GameState.creer_equipe("Les Cobayes")
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	var atelier: EditeurCombattant = null
	if quoi == "seul":
		atelier = (
			load("res://Scenes/Debug/editeur_combattant.tscn") as PackedScene
		).instantiate() as EditeurCombattant
		add_child(atelier)
		atelier.ouvrir(fiche, "Atelier — Cobaye (harnais)")
		await get_tree().process_frame
		_dire_ce_qu_on_voit(atelier, fiche)
		return

	var menu: Node = (load("res://Scenes/Debug/menu_debug.gd") as GDScript).new()
	add_child(menu)
	menu.call("_basculer", true) # F10
	if quoi == "menu":
		await get_tree().process_frame
		print("Panneau du menu : visible = ", (menu.get("_panneau") as Control).visible)
		print("Boutons par membre : fiche = ",
			_find_bouton(menu, "Fiche de Cobaye") != null, " | atelier = ",
			_find_bouton(menu, "Atelier — régler Cobaye") != null)
		return

	var bouton := _find_bouton(menu, "Atelier — régler Cobaye")
	if bouton == null:
		push_error("Harnais : le menu de debug ne propose pas l'atelier.")
		return
	# ⚠️ `pressed.emit()` est EXACTEMENT ce qu'un clic déclenche : on passe par le vrai chemin.
	print("Menu — on clique : « ", bouton.text, " »")
	bouton.pressed.emit()
	atelier = menu.get("_atelier_ouvert") as EditeurCombattant

	await get_tree().process_frame
	_dire_ce_qu_on_voit(atelier, fiche)


## Un bouton du menu, par le texte qu'il affiche : le panneau se construit à la volée.
func _find_bouton(noeud: Node, texte: String) -> Button:
	for enfant in noeud.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text == texte:
			return bouton
	return null


## Un harnais de regard dit ce qu'il a trouvé plutôt que de rester muet : sans cela, une capture ne
## montrerait qu'un écran, sans la donnée qui explique pourquoi il est celui-là.
func _dire_ce_qu_on_voit(atelier: EditeurCombattant, fiche: FicheEntite) -> void:
	if atelier == null:
		push_error("Harnais : l'atelier ne s'est pas ouvert.")
		return
	print("Atelier visible : ", atelier.visible, " | taille : ", atelier.size,
		" | position : ", atelier.get_rect().position, " | fenêtre : ", get_viewport_rect().size)
	print("Fiche réglée : la fiche de la partie = ", atelier.get("_fiche") == fiche, " (", fiche.nom, ")")

	var boite := atelier.find_child("Mr", true, false) as SpinBox
	var dis := atelier.find_child("Dissimulation", true, false) as SpinBox
	print("Compteur RM : ", boite != null, " | valeur : ", boite.value if boite != null else -1.0)
	print("Compteur dissimulation : ", dis != null, " | valeur : ", dis.value if dis != null else -1.0)
	print("Note de la RM : ", atelier.call("_texte_mr"))

	# ⭐ ON DESCEND JUSQU'À LA DISSIMULATION, et pas jusqu'à la RM : la RM est AU-DESSUS d'elle, si bien
	# que les deux sections tiennent dans la même vue — c'est tout le sujet (« au même endroit »). S'arrêter
	# à la RM ne montrerait qu'elle, la dissimulation tombant juste sous la ligne.
	var defilements := atelier.find_children("*", "ScrollContainer", true, false)
	var cible: Control = dis if dis != null else boite
	if cible != null and not defilements.is_empty():
		(defilements[0] as ScrollContainer).ensure_control_visible(cible)
	await get_tree().process_frame
