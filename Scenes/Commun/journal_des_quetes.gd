class_name JournalDesQuetes
extends Control

## Le journal des quêtes : ce qu'elles ont raconté, dans l'ordre où c'est arrivé.
##
## Aucune règle ici : il lit `GameState.journal_des_quetes`, que le GUICHET du jeu remplit lui-même
## (voir `Quetes._noter`) — « Objectif accompli : … », « Quête accomplie : … », « Quête échouée : … ».
## Il se pose partout (il habite Scenes/Commun, comme la gestion d'équipe) : `poser_le_bouton` le place à
## côté d'un bouton existant, `ouvrir()` le montre, et l'écran qui a provoqué le fait n'a rien à écrire.
## Il prend rang entre le camp (10) et la fiche de personnage (100) : une fiche ouverte reste lisible
## par-dessus.

const TEXTE_BOUTON := "JOURNAL_QUETE_TEXTE_BOUTON"

## Texte affiché quand le journal est vide : un écran vide ne doit pas laisser croire à un bug.
const TEXTE_VIDE := "JOURNAL_QUETE_TEXTE_VIDE"

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)

## Les deux mots qui teintent une ligne, repris des phrases de `Quetes` (« Objectif accompli »,
## « Quête échouée ») : c'est donc la règle qui décide de la couleur.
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
	# On arrive en bas du journal : c'est la dernière ligne qui vient de s'écrire. Différé d'une image,
	# parce que le défilement n'a de sens qu'une fois la place calculée.
	call_deferred("_defiler_en_bas")


func fermer() -> void:
	hide()


func _unhandled_input(evenement: InputEvent) -> void:
	# Modal tant qu'il est ouvert : Échap ou la touche du journal (J) le referment, et rien d'autre ne passe
	# à l'écran du dessous.
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if Touches.est(evenement, Touches.FERMER) or Touches.est(evenement, Touches.JOURNAL):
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
			_label_compte.text = Traduction.texte("JOURNAL_QUETE_LABEL_COMPTE_TEXT_EMPTY")
		else:
			_label_compte.text = Traduction.texte("JOURNAL_QUETE_LABEL_COMPTE_TEXT_SINON") % [
				lignes.size(),
				"" if lignes.size() == 1 else Traduction.texte("COMMON_PLURIEL_TEXT")
			]

	if lignes.is_empty():
		_liste.add_child(_une_ligne(Traduction.texte(TEXTE_VIDE), COULEUR_TITRE))
		return
	for ligne in lignes:
		_liste.add_child(_une_ligne(ligne, _teinte(ligne)))


## La teinte d'une ligne : « accompli » en vert, « échoué » en rouge, le reste en clair.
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

## Pose le bouton qui ouvre le journal, à côté d'un bouton existant : un écran n'a qu'une ligne à écrire
## pour l'avoir, et le mot est le même partout. Rend le bouton créé.
static func poser_le_bouton(voisin: Button, appui: Callable) -> Button:
	if voisin == null or voisin.get_parent() == null:
		return null
	var parent := voisin.get_parent()
	var bouton := Button.new()
	bouton.name = "BtnJournalQuetes"
	bouton.text = Traduction.texte(TEXTE_BOUTON)
	bouton.tooltip_text = Traduction.texte("JOURNAL_QUETE_BOUTON_TIP")
	bouton.pressed.connect(appui)
	parent.add_child(bouton)
	# `add_child` pose le bouton EN DERNIER : on le remonte juste après son voisin, pour qu'il se lise à sa
	# suite (une colonne de boutons est un ordre).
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
	# On agrandit l'écran, on ne réduit jamais la police : le panneau prend la place qu'il faut.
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
	_label_titre.text = Traduction.texte("COMMON_JOURNAL_DES_QUETES_TEXT")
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

	# La variable ne s'appelle PAS `fermer` : elle masquerait la méthode `fermer()` du même nom.
	var btn_fermer := Button.new()
	btn_fermer.name = "BtnFermerJournal"
	btn_fermer.text = Traduction.texte("COMMON_FERMER_TEXT")
	btn_fermer.pressed.connect(fermer)
	bas.add_child(btn_fermer)
