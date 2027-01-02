class_name PopupFicheAdversaire
extends PanelContainer

## La fiche d'un adversaire — la petite sœur de celle du personnage.
##
## Ce qu'il y a : le titre (le nom, ou « ??? » tant qu'on ne l'a pas identifié), les ÉTATS EN COURS, puis les
## sections de `DescriptionAdversaire` — avec « ??? » pour ce qu'on ignore.
## Ce qu'il n'y a pas, et c'est voulu : ni portrait, ni renommage, ni objet, ni équipement, ni sort, ni
## bascule d'onglets. Un adversaire ne se soigne pas, ne s'équipe pas et ne se renomme pas.
##
## Les états sont toujours là, même au rang 0 : un poison qu'on vient de lui inoculer, une bénédiction qu'il
## porte, la fatigue de sa marche se VOIENT, parce que c'est arrivé devant le joueur.
##
## Il n'écrit rien, il ne lance rien : le rang lui est donné (ou lu dans la mémoire de la partie, voir
## `Identification`). `DescriptionAdversaire` tient la règle du texte, la fiche celle des états.

var _label_titre: Label = null
var _label_etats: RichTextLabel = null
var _label_corps: RichTextLabel = null
## La créature montrée — gardée pour pouvoir se rafraîchir sans qu'on nous la redonne.
var _adversaire: FicheEntite = null
var _rang: int = 0
## Le nom d'origine de la créature, quand l'appelant le connaît (voir `ouvrir`). Les groupes d'ennemis
## renomment leurs instances « Acolyte A », « Acolyte B » pour qu'on puisse les distinguer en combat — la
## fiche, elle, parle de l'espèce, et c'est `GroupeEnnemis.nom_groupe` qui garde ce nom-là.
var _nom_origine: String = ""


func _init() -> void:
	name = "PopupFicheAdversaire"
	# La taille : un peu moins grande que la fiche de personnage (qui prend tout l'écran, 1080 de haut). 660 ×
	# 700 fait tenir les quatre sections entières (section des caractéristiques étoffée comprise) et reste les
	# deux tiers d'un écran 1080.
	custom_minimum_size = Vector2(660, 700)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 18)
	marge.add_theme_constant_override("margin_right", 18)
	marge.add_theme_constant_override("margin_top", 14)
	marge.add_theme_constant_override("margin_bottom", 14)
	add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)

	# Le titre est un label À PART du corps : c'est lui qui passe de « ??? » au nom quand l'identité s'ouvre, et
	# il doit rester lisible même quand tout le reste est caché.
	_label_titre = Label.new()
	_label_titre.name = "LabelTitreAdversaire"
	_label_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_titre.add_theme_font_size_override("font_size", 22)
	colonne.add_child(_label_titre)

	# Les états, sous le titre et au-dessus de tout : c'est la mémoire du joueur, elle ne se cache pas.
	_label_etats = RichTextLabel.new()
	_label_etats.name = "LabelEtatsAdversaire"
	_label_etats.bbcode_enabled = true
	_label_etats.fit_content = true
	_label_etats.scroll_active = false
	# Sans largeur minimale, un RichTextLabel qui se replie réclame sa hauteur en milliers de pixels (piège
	# déjà vu sur le sélecteur de portrait) : on la lui donne.
	_label_etats.custom_minimum_size = Vector2(620, 0)
	colonne.add_child(_label_etats)

	var separateur := HSeparator.new()
	colonne.add_child(separateur)

	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(620, 430)
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)

	_label_corps = RichTextLabel.new()
	_label_corps.name = "LabelCorpsAdversaire"
	_label_corps.bbcode_enabled = true
	_label_corps.fit_content = true
	_label_corps.scroll_active = false
	_label_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label_corps.custom_minimum_size = Vector2(620, 0)
	defilement.add_child(_label_corps)

	var bouton := Button.new()
	bouton.name = "BtnFermerAdversaire"
	bouton.text = Traduction.texte("COMMON_FERMER_TEXT")
	bouton.pressed.connect(fermer)
	colonne.add_child(bouton)


## ==============================================================================
## OUVRIR / FERMER
## ==============================================================================

## Ouvre la fiche sur une créature. `rang` vaut -1 par défaut : on lit alors ce que la partie sait déjà d'elle
## (voir `Identification.get_rang_connu`), ce qui est le cas du combat CLASSIQUE. Un appelant qui veut montrer
## autre chose donne son rang : les plateaux tactique et stratégique, où l'identification n'existe pas, passent
## `DescriptionAdversaire.get_rang_maximal()` pour ouvrir la fiche entière.
##
## `nom_origine` : le nom de la CRÉATURE, sans la lettre du groupe (« Acolyte », et non « Acolyte A »). Vide,
## on affiche le nom de l'instance.
func ouvrir(adversaire: FicheEntite, rang: int = -1, nom_origine: String = "") -> void:
	_adversaire = adversaire
	_rang = Identification.get_rang_connu(adversaire) if rang < 0 else rang
	_nom_origine = nom_origine
	rafraichir()
	show()
	# On se recentre à chaque ouverture : posé dans un écran (le combat), le panneau n'a pas encore la taille de
	# son hôte au moment où il est bâti, et se retrouverait collé dans un coin. `KEEP_SIZE` conserve la taille
	# qu'on lui a donnée et ne déplace que la position.
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func fermer() -> void:
	hide()


## ÉCHAP referme la fiche de l'adversaire, comme son bouton « Fermer ». La touche est consommée : le combat
## ou l'écran derrière ne la reçoit pas.
func _unhandled_input(evenement: InputEvent) -> void:
	if visible and Touches.est(evenement, Touches.FERMER):
		get_viewport().set_input_as_handled()
		fermer()


func get_rang_affiche() -> int:
	return _rang


## ==============================================================================
## LE CONTENU
## ==============================================================================

func rafraichir() -> void:
	if _adversaire == null:
		return
	_label_titre.text = DescriptionAdversaire.get_titre(_adversaire, _rang, _nom_origine)
	_label_etats.text = get_texte_des_etats(_adversaire)
	# Le corps, pas le texte : le titre a son propre label juste au-dessus — lui donner `get_texte` affichait le
	# nom de la créature DEUX FOIS.
	_label_corps.text = DescriptionAdversaire.get_corps(_adversaire, _rang)


## Les états en cours, toujours montrés — même sur une créature qu'on n'a pas identifiée. On lit les états
## ACTIFS de la fiche et on les nomme par le catalogue, comme la fiche de personnage : le nom, puis le sigle
## des pastilles de la carte de combat.
##
## Une créature sans état n'affiche RIEN plutôt qu'une ligne vide : c'est l'absence d'information.
static func get_texte_des_etats(adversaire: FicheEntite) -> String:
	if adversaire == null:
		return ""
	var morceaux := PackedStringArray()
	# `get_statuts_actifs()` rend des identifiants (`Array[String]`) : c'est donc le CATALOGUE qui donne le nom
	# et le sigle, et rien d'autre.
	for entree in adversaire.get_statuts_actifs():
		var statut: Statut = Statuts.get_statut(str(entree))
		if statut == null:
			morceaux.append(str(entree))
			continue
		morceaux.append("%s [%s]" % [statut.nom, statut.sigle])
	if morceaux.is_empty():
		return ""
	return Traduction.texte("ADVERSAIRE_ETATS_TEXT") + "  ·  ".join(morceaux)
