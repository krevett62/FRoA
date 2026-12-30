class_name PopupPreparationSorts
extends PanelContainer

## La préparation des sorts, en popup — pour les écrans de VILLE (l'auberge, la taverne), où la place
## manque : le camp du donjon, lui, garde la sienne en clair (voir menu_camp.gd).
##
## Les deux montrent la MÊME LISTE, celle de `ListeDePreparation` : qui prépare, quoi, et combien de places.
## Il n'y a ici que du spectacle — un titre, la liste, un message, un bouton pour fermer.
##
## `ouvrir` refuse de s'ouvrir s'il n'y a personne à qui proposer la préparation (voir
## ListeDePreparation.a_preparer_quelqu_un) : c'est ce que les écrans vérifient AVANT d'afficher leur bouton,
## sinon ils n'obtiendraient qu'une fenêtre vide.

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
		# L'introduction dit la règle en clair : compte GLOBAL (niveau + modificateur d'incantation), les
		# emplacements bornant l'INCANTATION, et une liste qui ne change qu'au repos suivant. Le moment du
		# repos se dit dans la liste elle-même (`ListeDePreparation.AVIS_DU_REPOS`), partagée avec le camp.
		label_intro.text = (Traduction.texte("Prépare autant de sorts que ton niveau plus ton modificateur d'incantation. "
			+ "Préparer ne coûte aucun emplacement : c'est l'incantation qui en dépense un, et un sort "
			+ "préparé se lance autant de fois qu'il reste d'emplacements de son niveau."))


## Ouvre la préparation de l'équipe montrée, et rend FAUX — sans rien ouvrir — s'il n'y a personne qui
## doive préparer ses sorts.
func ouvrir(membres: Array[FicheEntite], lieu: String = "") -> bool:
	if not ListeDePreparation.a_preparer_quelqu_un(membres):
		return false
	_membres = membres
	if label_titre != null:
		label_titre.text = Traduction.texte("Sorts à préparer%s") % ("" if lieu.is_empty() else " — %s" % lieu)
	if label_message != null:
		label_message.text = ""
	show()
	_rafraichir()
	return true


func fermer() -> void:
	hide()


## ÉCHAP referme la préparation, comme son bouton « Fermer ».
func _unhandled_input(evenement: InputEvent) -> void:
	if visible and Touches.est(evenement, Touches.FERMER):
		get_viewport().set_input_as_handled()
		fermer()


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
