class_name PopupPreparationSorts
extends PanelContainer

## ⭐⭐ LA PRÉPARATION DES SORTS, EN POPUP — pour les écrans de VILLE (l'auberge, la taverne), où la place
## manque : le camp du donjon, lui, garde la sienne en clair (voir menu_camp.gd).
##
## ⚠️ LES DEUX MONTRENT LA MÊME LISTE, celle de `ListeDePreparation` : qui prépare, quoi, et combien de
## places. Il n'y a ici que du spectacle — un titre, la liste, un message, un bouton pour fermer.
##
## ⚠️ `ouvrir` REFUSE de s'ouvrir s'il n'y a personne à qui proposer la préparation (voir
## ListeDePreparation.a_preparer_quelqu_un) : c'est ce que les écrans testent AVANT d'afficher leur
## bouton. Un écran qui l'appellerait quand même n'obtiendrait qu'une fenêtre vide — et c'est exactement
## ce que l'auteur a signalé sur la section du camp, avant que son roster ne suive sa classe.

@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_intro: Label = find_child("LabelIntro", true, false)
@onready var liste: VBoxContainer = find_child("ListePreparation", true, false)
@onready var label_message: Label = find_child("LabelMessage", true, false)
@onready var btn_fermer: Button = find_child("BtnFermer", true, false)

## Les membres montrés : gardés pour refaire la liste après un geste.
var _membres: Array[FicheEntite] = []


func _ready() -> void:
	hide()
	if btn_fermer != null:
		btn_fermer.pressed.connect(fermer)
	if label_intro != null:
		label_intro.text = ("Autant de sorts préparés, par niveau, que d'emplacements. Préparer ne coûte "
			+ "rien : c'est l'incantation qui dépense l'emplacement, et un sort préparé le reste "
			+ "jusqu'à ce que vous le retiriez.")


## Ouvre la préparation de l'équipe montrée, et rend FAUX — sans rien ouvrir — s'il n'y a personne qui
## doive préparer ses sorts.
func ouvrir(membres: Array[FicheEntite], lieu: String = "") -> bool:
	if not ListeDePreparation.a_preparer_quelqu_un(membres):
		return false
	_membres = membres
	if label_titre != null:
		label_titre.text = "Sorts à préparer%s" % ("" if lieu.is_empty() else " — %s" % lieu)
	if label_message != null:
		label_message.text = ""
	show()
	_rafraichir()
	return true


func fermer() -> void:
	hide()


func _rafraichir() -> void:
	if liste == null:
		return
	ListeDePreparation.remplir(liste, _membres, _sur_geste)


## Le geste se DIT, puis la liste se refait : les boutons d'un sort qui vient de partir ou d'arriver ne
## sont plus les mêmes.
func _sur_geste(phrase: String) -> void:
	if label_message != null:
		label_message.text = phrase
	_rafraichir()
