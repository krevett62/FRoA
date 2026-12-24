class_name PopupFicheAdversaire
extends PanelContainer

## ⭐⭐⭐ LA FICHE D'UN ADVERSAIRE — LA PETITE SŒUR DE CELLE DU PERSONNAGE.
##
## Demande de l'auteur (8 déc. 2026) : « tu peux reprendre une structure à partir de popup fiche perso mais
## en réduisant la taille et les infos (on a pas objets/équipements, etc…) ni tout le côté portrait, bouton
## pour renommer, jeter des sorts, etc… tu peux malgré tout afficher les états (même sur un monstre non
## identifié) ça peut servir de mémoire ».
##
## ⇒ CE QU'IL Y A : le titre (le nom, ou « ??? » tant qu'on ne l'a pas identifié), LES ÉTATS EN COURS,
## puis les sections de `DescriptionAdversaire` — avec « ??? » pour ce qu'on ignore.
## ⇒ CE QU'IL N'Y A PAS, ET C'EST VOULU : ni portrait, ni renommage, ni objet, ni équipement, ni sort, ni
## bascule d'onglets. Un adversaire ne se soigne pas, ne s'équipe pas et ne se renomme pas.
##
## ⚠️⚠️ LES ÉTATS SONT TOUJOURS LÀ, même au rang 0 : c'est ce que l'auteur appelle « une mémoire ». Un
## poison qu'on vient de lui inoculer, une bénédiction qu'il porte, la fatigue de sa marche — tout cela se
## VOIT, parce que c'est arrivé DEVANT le joueur. La connaissance, elle, décide du reste.
##
## ⚠️ IL N'ÉCRIT RIEN, IL NE LANCE RIEN : le rang lui est donné (ou lu dans la mémoire de la partie, voir
## `Identification`). C'est `DescriptionAdversaire` qui tient la règle du texte, et la fiche qui tient
## celle des états.

var _label_titre: Label = null
var _label_etats: RichTextLabel = null
var _label_corps: RichTextLabel = null
## La créature montrée — gardée pour pouvoir se rafraîchir sans qu'on nous la redonne.
var _adversaire: FicheEntite = null
var _rang: int = 0
## ⭐⭐ LE NOM D'ORIGINE DE LA CRÉATURE, quand l'appelant le connaît (voir `ouvrir`). Les groupes d'ennemis
## renomment leurs instances « Acolyte A », « Acolyte B » pour qu'on puisse les distinguer en combat — la
## fiche, elle, parle de l'espèce, et c'est `GroupeEnnemis.nom_groupe` qui garde ce nom-là.
var _nom_origine: String = ""


func _init() -> void:
	name = "PopupFicheAdversaire"
	# ⭐ LA TAILLE : « un peu moins grand » que la fiche de personnage (qui, elle, prend tout l'écran, 1080
	# de haut). ⚠️ MESURÉ À L'ÉCRAN : à 480, la quatrième section était coupée par le bouton Fermer — les
	# quatre titres, leurs « ??? » et l'air entre les sections demandent une soixantaine de pixels de plus.
	#
	# ⚠️⚠️ ET ELLE A GRANDI ENCORE LE 24 DÉC. 2026, quand la section des caractéristiques s'est ÉTOFFÉE (déplacement,
	# quatre dérivées, les six valeurs de toucher du SRPG, l'arme tenue) : elle est passée d'UNE ligne à sept, et
	# MESURÉ à l'écran, « ATTAQUES & CAPACITÉS » se faisait couper et les RÉSISTANCES sortaient du cadre. 660 × 700
	# fait tenir les quatre sections entières — et reste les deux tiers d'un écran 1080, donc « un peu moins
	# grand » que la fiche de personnage, comme demandé.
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

	# ⚠️ Le titre est un label À PART du corps : c'est LUI qui passe de « ??? » au nom quand l'identité
	# s'ouvre, et il doit rester lisible même quand tout le reste est caché.
	_label_titre = Label.new()
	_label_titre.name = "LabelTitreAdversaire"
	_label_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_titre.add_theme_font_size_override("font_size", 22)
	colonne.add_child(_label_titre)

	# ⭐ LES ÉTATS, SOUS LE TITRE ET AU-DESSUS DE TOUT : c'est la mémoire du joueur, elle ne se cache pas.
	_label_etats = RichTextLabel.new()
	_label_etats.name = "LabelEtatsAdversaire"
	_label_etats.bbcode_enabled = true
	_label_etats.fit_content = true
	_label_etats.scroll_active = false
	# ⚠️ SANS LARGEUR MINIMALE, un RichTextLabel qui se replie réclame sa hauteur en milliers de pixels (on
	# a payé ce piège sur le sélecteur de portrait) : on la lui donne.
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
	bouton.text = "Fermer"
	bouton.pressed.connect(fermer)
	colonne.add_child(bouton)


## ==============================================================================
## OUVRIR / FERMER
## ==============================================================================

## Ouvre la fiche sur une créature. `rang` vaut -1 par défaut : on lit alors CE QUE LA PARTIE SAIT DÉJÀ
## d'elle (voir `Identification.get_rang_connu`) — c'est le cas normal, puisque la mémoire est celle de la
## partie. Un appelant qui veut montrer autre chose (un aperçu de scénario, un test) donne son rang.
##
## ⭐⭐ `nom_origine` : le nom de la CRÉATURE, sans la lettre du groupe (« Acolyte », et non « Acolyte A »).
## Vide, on affiche le nom de l'instance — c'est ce que fait un appelant qui n'a pas de groupe sous la main.
func ouvrir(adversaire: FicheEntite, rang: int = -1, nom_origine: String = "") -> void:
	_adversaire = adversaire
	_rang = Identification.get_rang_connu(adversaire) if rang < 0 else rang
	_nom_origine = nom_origine
	rafraichir()
	show()
	# ⚠️⚠️ ON SE RECENTRE À CHAQUE OUVERTURE : posé dans un écran (le combat), le panneau n'a pas encore la
	# taille de son hôte au moment où il est bâti — il se retrouverait collé dans un coin. `KEEP_SIZE`
	# conserve la taille qu'on lui a donnée et ne déplace que la position. MESURÉ au harnais : sans ce
	# recentrage, il fallait le refaire depuis l'appelant.
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


func fermer() -> void:
	hide()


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
	# ⚠️ LE CORPS, PAS LE TEXTE : le titre a son propre label juste au-dessus — lui donner `get_texte`
	# affichait le nom de la créature DEUX FOIS (constaté à l'écran, corrigé le 8 déc. 2026).
	_label_corps.text = DescriptionAdversaire.get_corps(_adversaire, _rang)


## ⭐⭐⭐ LES ÉTATS EN COURS, TOUJOURS MONTRÉS — même sur une créature qu'on n'a pas identifiée (demande de
## l'auteur : « ça peut servir de mémoire »). On lit les états ACTIFS de la fiche et on les nomme par le
## catalogue, comme la fiche de personnage : le nom, puis le sigle des pastilles de la carte de combat.
##
## ⚠️ UNE CRÉATURE SANS ÉTAT n'affiche RIEN plutôt qu'une ligne vide : ce n'est pas une information
## manquante, c'est l'absence d'information — et le titre reste seul, ce qui est plus lisible.
static func get_texte_des_etats(adversaire: FicheEntite) -> String:
	if adversaire == null:
		return ""
	var morceaux := PackedStringArray()
	# ⚠️⚠️ `get_statuts_actifs()` REND DES IDENTIFIANTS (`Array[String]`) — mesuré : le compilateur refuse
	# une branche « if entree is Statut », et c'est la meilleure réponse possible. C'est donc le CATALOGUE
	# qui donne le nom et le sigle, et rien d'autre.
	for entree in adversaire.get_statuts_actifs():
		var statut: Statut = Statuts.get_statut(str(entree))
		if statut == null:
			morceaux.append(str(entree))
			continue
		morceaux.append("%s [%s]" % [statut.nom, statut.sigle])
	if morceaux.is_empty():
		return ""
	return "[b]ÉTATS[/b]  " + "  ·  ".join(morceaux)
