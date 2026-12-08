extends Control

## LE HARNAIS DU MARCHAND.
##
## Il ouvre l'étal et appuie sur le NOM du premier objet — c'est exactement le geste qui manquait
## (« comment savoir ce que j'achète ? »). Comme le harnais de la fiche, il APPUIE sur le bouton au
## lieu de cliquer : `run_scene` ne fait pas toujours passer la souris, et l'appui passe de toute
## façon par le vrai chemin de code.
##
## ⚠️ Aucune ressource du projet n'est touchée. Le lieu (Cendregarde) donne son assortiment.

const CHEMIN_MARCHAND := "res://Scenes/Hub/market_screen.tscn"


func _ready() -> void:
	# ⭐ LE LIEU AVANT L'ÉCRAN : c'est lui qui décide de l'assortiment et de la bourse.
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.gold = 137

	var ecran: Control = (load(CHEMIN_MARCHAND) as PackedScene).instantiate()
	add_child(ecran)
	await get_tree().process_frame
	_appuyer_sur_le_premier_objet(ecran)


## Le premier nom d'objet de la VITRINE (voir `MarketScreen._creer_ligne_objet` : le premier enfant
## de la ligne est le bouton du nom, le second l'action).
func _appuyer_sur_le_premier_objet(ecran: Control) -> void:
	var liste := ecran.find_child("ListeBoutique", true, false) as VBoxContainer
	if liste == null or liste.get_child_count() == 0:
		return
	var ligne := liste.get_child(0) as HBoxContainer
	if ligne == null or ligne.get_child_count() == 0:
		return
	var bouton_nom := ligne.get_child(0) as Button
	if bouton_nom != null:
		bouton_nom.pressed.emit()
