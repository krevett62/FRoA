class_name JournalDesQuetes
extends Control

## LE JOURNAL DES QUÊTES — ce qu'elles ont raconté, dans l'ordre où c'est arrivé.
##
## ⭐⭐ AUCUNE RÈGLE ICI : il lit `GameState.journal_des_quetes`, que le GUICHET du jeu remplit lui-même
## (voir `Quetes._noter`) — « Objectif accompli : … », « Quête accomplie : … », « Quête échouée : … ».
## L'écran qui a provoqué le fait n'a donc jamais rien eu à écrire : le journal se remplit tout seul, et
## cet écran ne fait que le MONTRER.
##
## ⭐ IL SE POSE PARTOUT (il habite Scenes/Commun, comme la gestion d'équipe) : `poser_le_bouton` le place
## à côté d'un bouton existant, `ouvrir()` le montre. Tant qu'aucun écran du jeu ne l'appelle, il ne change
## RIEN — c'est voulu : le journal arrive avant les boutons qui l'ouvrent, et il est déjà fini.
##
## Il prend rang entre le camp (10) et la fiche de personnage (100) : une fiche ouverte reste lisible
## par-dessus, comme partout ailleurs.

const TEXTE_BOUTON := "Journal des quêtes…"

## ⚠️ Un écran vide ne doit pas laisser croire à un bug : la première heure de jeu n'a rien à raconter.
const TEXTE_VIDE := "Rien à raconter pour l'instant.\nLes quêtes rempliront ce journal en avançant."

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)

## ⭐ LES DEUX MOTS QUI TEINTENT UNE LIGNE — et ils ne sont pas CHOISIS ici : ce sont ceux des phrases de
## `Quetes` (« Objectif accompli », « Quête échouée »). C'est donc la règle qui décide de la couleur.
const MOT_SUCCES := "accompli"
const MOT_ECHEC := "échoué"

var _label_titre: Label = null
var _label_compte: Label = null
var _liste: VBoxContainer = null
var _defilement: ScrollContainer = null


func _ready() -> void:
	name = "JournalDesQuetes"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	_construire()


## ==============================================================================
## OUVRIR / FERMER
## ==============================================================================

func ouvrir() -> void:
	rafraichir()
	show()
	# ⭐ ON ARRIVE EN BAS DU JOURNAL : c'est la dernière ligne qui vient de s'écrire, et c'est elle qu'on
	# vient lire. Différé d'une image, parce que le défilement n'a de sens qu'une fois la place calculée.
	call_deferred("_defiler_en_bas")


func fermer() -> void:
	hide()


func _unhandled_input(evenement: InputEvent) -> void:
	# ⚠️ Modal tant qu'il est ouvert : Échap le referme, et rien d'autre ne passe à l'écran du dessous.
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if evenement is InputEventKey and evenement.is_pressed() and not evenement.is_echo():
		if (evenement as InputEventKey).keycode == KEY_ESCAPE:
			fermer()


## ==============================================================================
## L'AFFICHAGE
## ==============================================================================

func rafraichir() -> void:
	if _liste == null:
		return
	for enfant in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()

	var lignes: Array[String] = GameState.journal_des_quetes
	if _label_compte != null:
		if lignes.is_empty():
			_label_compte.text = "Rien pour l'instant."
		else:
			_label_compte.text = "%d ligne%s" % [lignes.size(), "" if lignes.size() == 1 else "s"]

	if lignes.is_empty():
		_liste.add_child(_une_ligne(TEXTE_VIDE, COULEUR_TITRE))
		return
	for ligne in lignes:
		_liste.add_child(_une_ligne(ligne, _teinte(ligne)))


## ⭐ LA TEINTE D'UNE LIGNE : « accompli » en vert, « échoué » en rouge, le reste en clair. Un camp
## d'objectifs accomplis se lit donc d'un coup d'œil dans un journal qui grossit.
func _teinte(ligne: String) -> Color:
	if ligne.contains(MOT_ECHEC):
		return COULEUR_ECHEC
	if ligne.contains(MOT_SUCCES):
		return COULEUR_SUCCES
	return COULEUR_INFO


func _une_ligne(texte: String, teinte: Color) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.modulate = teinte
	return etiquette


func _defiler_en_bas() -> void:
	if _defilement != null:
		_defilement.scroll_vertical = int(_defilement.get_v_scroll_bar().max_value)


## ==============================================================================
## POSER LE BOUTON QUI OUVRE CET ÉCRAN (le même geste que la gestion d'équipe)
## ==============================================================================

## ⭐ POSER LE BOUTON QUI OUVRE LE JOURNAL, à côté d'un bouton existant : un écran n'a donc qu'une ligne à
## écrire pour l'avoir, et le mot est le même partout. Rend le bouton créé.
static func poser_le_bouton(voisin: Button, appui: Callable) -> Button:
	if voisin == null or voisin.get_parent() == null:
		return null
	var parent := voisin.get_parent()
	var bouton := Button.new()
	bouton.name = "BtnJournalQuetes"
	bouton.text = TEXTE_BOUTON
	bouton.tooltip_text = "Tout ce que les quêtes ont raconté, de la première à la dernière."
	bouton.pressed.connect(appui)
	parent.add_child(bouton)
	# ⚠️ `add_child` pose le bouton EN DERNIER : on le remonte juste après son voisin, pour qu'il se lise
	# à sa suite (une colonne de boutons est un ordre, pas un sac).
	parent.move_child(bouton, voisin.get_index() + 1)
	return bouton


## ==============================================================================
## LA CONSTRUCTION DE L'ÉCRAN (tout en code : aucun fichier de scène à tenir)
## ==============================================================================

func _construire() -> void:
	# Le fond assombri : il attrape la souris, donc on ne clique pas dans l'écran du dessous au travers.
	var fond := ColorRect.new()
	fond.color = Color(0.0, 0.0, 0.0, 0.6)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)

	var panneau := PanelContainer.new()
	panneau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# ⭐ ON AGRANDIT L'ÉCRAN, on ne réduit jamais la police : le panneau prend la place qu'il faut.
	panneau.offset_left = 240.0
	panneau.offset_top = 90.0
	panneau.offset_right = -240.0
	panneau.offset_bottom = -90.0
	add_child(panneau)

	var marge := MarginContainer.new()
	for cote in ["left", "top", "right", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 24)
	panneau.add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marge.add_child(colonne)

	_label_titre = Label.new()
	_label_titre.name = "LabelTitreJournal"
	_label_titre.text = "Journal des quêtes"
	colonne.add_child(_label_titre)

	_label_compte = Label.new()
	_label_compte.name = "LabelCompteJournal"
	_label_compte.modulate = COULEUR_TITRE
	colonne.add_child(_label_compte)

	colonne.add_child(HSeparator.new())

	_defilement = ScrollContainer.new()
	_defilement.name = "DefilementJournal"
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonne.add_child(_defilement)

	_liste = VBoxContainer.new()
	_liste.name = "ListeJournal"
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 6)
	_defilement.add_child(_liste)

	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	colonne.add_child(bas)

	# ⚠️ La variable ne s'appelle PAS `fermer` : elle masquerait la méthode `fermer()` du même nom.
	var btn_fermer := Button.new()
	btn_fermer.name = "BtnFermerJournal"
	btn_fermer.text = "Fermer"
	btn_fermer.pressed.connect(fermer)
	bas.add_child(btn_fermer)
