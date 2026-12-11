class_name TableauDesContrats
extends Control

## LE TABLEAU DES CONTRATS — prendre une quête, la suivre, la rendre.
##
## ⭐⭐⭐ TOUTES LES RÈGLES SONT DANS `Quetes` : ce qu'on peut prendre (`raison_de_ne_pas_accepter`), ce
## qu'on peut abandonner (`raison_de_ne_pas_abandonner`), ce qu'on peut rendre (`raison_de_ne_pas_rendre`),
## et ce qu'une remise rend (`remettre`). Cet écran MET EN MENU : il n'a aucune règle à lui, et un bouton
## qu'il grise dit POURQUOI dans son info-bulle — la même politesse que les menus du hub.
##
## ⭐⭐⭐ RENDRE UNE QUÊTE NE DONNE RIEN EN SOI (voir l'avertissement en tête de `Quetes`) : c'est ICI, et
## nulle part ailleurs, que la récompense est POSÉE —
##   • l'OR à la bourse de la partie (GameState.gold) ;
##   • les OBJETS à la RÉSERVE DE LA GUILDE (GameState.ajouter_item_guilde), parce qu'un trésor de quête
##     appartient à la guilde : personne ne l'a ramassé sur un corps, et il n'y a donc pas de trouveur ;
##   • les RESSOURCES au camp (GameState.ajouter_ressource) ;
##   • l'XP À CHACUN DES MEMBRES PRÉSENTS, le chiffre de la fiche — le même mot que le bilan d'un combat,
##     « +N XP chacun ». Une montée de niveau qui en découle est annoncée.
## Une remise SAUVEGARDE : la récompense est dans la réserve, elle doit survivre à un plantage.
##
## ⭐ LE DONNEUR : un tableau de site ne montre QUE les contrats de ce lieu (`ouvrir("cendregarde")`) ;
## sans donneur — un harnais, un écran qui n'est pas dans un site — il montre tout. C'est la règle des
## listes vides (« vide = tout »), celle du temple et de ses sacrements.
##
## Il prend rang entre le camp (10) et la fiche de personnage (100), comme le journal et la gestion
## d'équipe.

## Émis après un geste qui change les quêtes : l'écran qui nous a ouverts se rafraîchit (s'il en a besoin).
signal contrats_modifies

const TEXTE_BOUTON := "Contrats…"

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
const COULEUR_TITRE := Color(0.68, 0.66, 0.60)

const TITRE_A_PRENDRE := "À PRENDRE"
const TITRE_EN_COURS := "EN COURS"
const TITRE_FINIES := "ACCOMPLIES ET MANQUÉES"
const TEXTE_AUCUNE_PROPOSITION := "Aucun contrat ne vous attend ici."
const TEXTE_RIEN_EN_COURS := "Aucune quête en cours."
const TEXTE_RIEN_FINI := "Rien d'accompli ni de manqué pour l'instant."
## L'indentation des lignes qui détaillent une quête (ses objectifs, ce qu'elle annonce) : elles se
## lisent comme appartenant au titre au-dessus d'elles.
const INDENTATION := "     "

## L'identifiant du site dont on montre les contrats ("" = tous).
var donneur: String = ""

var _label_titre: Label = null
var _label_compte: Label = null
var _liste: VBoxContainer = null
var _defilement: ScrollContainer = null
var _label_message: Label = null


func _ready() -> void:
	name = "TableauDesContrats"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	_construire()


## ==============================================================================
## OUVRIR / FERMER
## ==============================================================================

## Ouvre le tableau. Sans donneur, on prend celui du LIEU où l'on se trouve : un tableau posé dans une
## ville propose donc naturellement ses contrats, et la question n'est posée qu'une fois.
func ouvrir(donneur_id: String = "") -> void:
	donneur = donneur_id
	if donneur.is_empty() and GameState.site_actuel != null:
		donneur = GameState.site_actuel.id
	_message("")
	rafraichir()
	show()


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
## LES TROIS GESTES
## ==============================================================================

func _prendre(quete: FicheQuete) -> void:
	if quete == null:
		return
	var phrases := Quetes.accepter(quete, _membres_presents())
	# ⚠️ Un refus est AUSSI une phrase (voir Quetes.accepter) : l'écran la montre telle quelle.
	_message("\n".join(phrases))
	if Quetes.est_acceptee(quete.id):
		GameState.sauvegarder_partie()
		contrats_modifies.emit()
	rafraichir()


func _abandonner(quete: FicheQuete) -> void:
	if quete == null:
		return
	_message("\n".join(Quetes.abandonner(quete)))
	# ⭐ UN ABANDON ANNULE : il n'y a rien à sauvegarder — mais la quête n'est plus en cours, donc l'écran
	# du dessous doit le savoir.
	contrats_modifies.emit()
	rafraichir()


func _rendre(quete: FicheQuete) -> void:
	if quete == null:
		return
	var membres := _membres_presents()
	var remise := Quetes.remettre(quete, membres)
	if not bool(remise["reussi"]):
		_message(str(remise["raison"]))
		rafraichir()
		return

	var phrases: Array[String] = []
	phrases.assign(remise["logs"])
	_poser_la_recompense(remise, membres, phrases)
	_message("\n".join(phrases))
	GameState.sauvegarder_partie()
	contrats_modifies.emit()
	rafraichir()


## ⭐⭐⭐ CE QU'UNE QUÊTE PAIE, ET À QUI : le seul endroit de tout le système qui DONNE quelque chose (voir
## l'avertissement en tête de fichier). Les phrases de plus — une montée de niveau — s'ajoutent à `phrases`,
## qui est déjà celui que l'écran montrera.
func _poser_la_recompense(remise: Dictionary, membres: Array[FicheEntite], phrases: Array[String]) -> void:
	var or_gagne := int(remise["or"])
	if or_gagne > 0:
		GameState.gold += or_gagne
	for objet in remise["objets"]:
		if objet != null:
			GameState.ajouter_item_guilde(objet)
	var ressources: Dictionary = remise["ressources"]
	for cle in ressources:
		GameState.ajouter_ressource(str(cle), int(ressources[cle]))
	var xp := int(remise["xp"])
	if xp <= 0:
		return
	for membre in membres:
		if membre != null and membre.gagner_xp(xp):
			phrases.append("★ %s passe au niveau %d !" % [membre.nom, membre.level])


## ⭐ LES MEMBRES PRÉSENTS : ceux de l'équipe active, sinon ceux de la guilde (une remise faite en ville,
## sans équipe sur le terrain, paie quand même la guilde qui a pris le contrat). ⚠️ Le MÊME tableau sert à
## l'événement scénarisé d'achèvement et à l'XP : une remise ne s'adresse pas à deux publics.
func _membres_presents() -> Array[FicheEntite]:
	var presents: Array[FicheEntite] = []
	if GameState.equipe_active != null:
		presents.assign(GameState.equipe_active.membres)
		return presents
	for perso in GameState.guilde_personnages:
		if perso != null:
			presents.append(perso)
	return presents


func _message(texte: String) -> void:
	if _label_message != null:
		_label_message.text = texte


## ==============================================================================
## L'AFFICHAGE
## ==============================================================================

func rafraichir() -> void:
	if _liste == null:
		return
	for enfant in _liste.get_children():
		_liste.remove_child(enfant)
		enfant.queue_free()

	var propositions: Array[FicheQuete] = Quetes.get_propositions(donneur)
	var en_cours: Array[FicheQuete] = Quetes.get_en_cours()
	var finies: Array[FicheQuete] = Quetes.get_hors_cours()

	if _label_titre != null:
		_label_titre.text = "Contrats"
		if not donneur.is_empty():
			var site := DefinitionsSites.get_site(donneur)
			_label_titre.text = "Contrats — %s" % (site.nom if site != null else donneur)
	if _label_compte != null:
		_label_compte.text = "%d en cours · %d à prendre · %d au passé" % [
			en_cours.size(), propositions.size(), finies.size()
		]

	_liste.add_child(_titre_de_section(TITRE_A_PRENDRE))
	if propositions.is_empty():
		_liste.add_child(_une_ligne(TEXTE_AUCUNE_PROPOSITION, COULEUR_TITRE))
	for quete in propositions:
		_liste.add_child(_ligne_d_une_proposition(quete))

	_liste.add_child(_titre_de_section(TITRE_EN_COURS))
	if en_cours.is_empty():
		_liste.add_child(_une_ligne(TEXTE_RIEN_EN_COURS, COULEUR_TITRE))
	for quete in en_cours:
		_liste.add_child(_bloc_d_une_quete(quete))

	_liste.add_child(_titre_de_section(TITRE_FINIES))
	if finies.is_empty():
		_liste.add_child(_une_ligne(TEXTE_RIEN_FINI, COULEUR_TITRE))
	for quete in finies:
		_liste.add_child(_une_ligne_finie(quete))


## UNE PROPOSITION : le nom, ce que la fiche annonce, et le bouton qui la prend. ⚠️ Une quête qu'on ne peut
## PAS prendre reste à sa place, avec sa raison dans l'info-bulle : la cacher ferait croire qu'elle
## n'existe pas, alors que c'est justement celle qu'on veut atteindre (le niveau, la quête préalable).
func _ligne_d_une_proposition(quete: FicheQuete) -> Control:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var refus := Quetes.raison_de_ne_pas_accepter(quete)
	var texte := _une_ligne(quete.get_nom_affiche(), COULEUR_INFO)
	texte.tooltip_text = refus if not refus.is_empty() else _annonce(quete)
	ligne.add_child(texte)

	# ⭐⭐ CE QUE LA FICHE ANNONCE SE COLLE AU NOM, et c'est ELLE qui prend la place qui reste : c'est ce qui
	# garde le bouton au bord droit sans laisser un grand vide entre le nom et son annonce (mesuré à l'écran).
	var annonce := _une_ligne(_annonce(quete), COULEUR_TITRE)
	annonce.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(annonce)

	var bouton := Button.new()
	bouton.name = "BtnPrendre_%s" % quete.id
	bouton.text = "Prendre"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.disabled = not refus.is_empty()
	bouton.tooltip_text = refus if not refus.is_empty() else "Prendre ce contrat."
	bouton.pressed.connect(_prendre.bind(quete))
	ligne.add_child(bouton)
	return ligne


## ⭐ CE QUE LA FICHE ANNONCE SUR SA LIGNE, et rien d'autre : son donneur, le niveau qu'elle demande, le
## temps qu'elle laisse, et ce qu'elle paie (voir FicheQuete.get_recompense_texte). L'écran n'invente rien.
func _annonce(quete: FicheQuete) -> String:
	var morceaux := PackedStringArray()
	if not quete.donneur.is_empty():
		var site := DefinitionsSites.get_site(quete.donneur)
		morceaux.append(site.nom if site != null else quete.donneur)
	if quete.niveau_requis > 0:
		morceaux.append("niveau %d" % quete.niveau_requis)
	if quete.duree_heures > 0.0:
		morceaux.append("%d h de délai" % int(quete.duree_heures))
	var recompense := quete.get_recompense_texte()
	if not recompense.is_empty():
		morceaux.append(recompense)
	return "    ".join(morceaux)


## UNE QUÊTE EN COURS : son nom et ses deux gestes sur une ligne, puis ses objectifs en clair avec leur
## compte de la partie (« Tuer cinq gobelins — 2/5 », « … — fait »).
func _bloc_d_une_quete(quete: FicheQuete) -> Control:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 2)
	bloc.add_child(_entete_d_une_quete(quete))

	var annonce := _annonce(quete)
	if not annonce.is_empty():
		bloc.add_child(_une_ligne(INDENTATION + annonce, COULEUR_TITRE))

	var objectifs := Quetes.get_objectifs_en_clair(quete)
	if objectifs.is_empty():
		bloc.add_child(_une_ligne(INDENTATION + "Aucun objectif à cet contrat.", COULEUR_ECHEC))
	for i in range(objectifs.size()):
		var fait := Quetes.est_objectif_fini(quete, i)
		bloc.add_child(_une_ligne(INDENTATION + objectifs[i], COULEUR_SUCCES if fait else COULEUR_INFO))
	return bloc


func _entete_d_une_quete(quete: FicheQuete) -> Control:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var etat := Quetes.nom_de_l_etat(Quetes.get_etat(quete.id))
	var nom := _une_ligne("%s — %s" % [quete.get_nom_affiche(), etat], COULEUR_INFO)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(nom)

	# RENDRE : grisé tant qu'il reste des objectifs — la RÈGLE le dit, l'écran ne le devine pas.
	var refus_rendre := Quetes.raison_de_ne_pas_rendre(quete)
	var rendre := Button.new()
	rendre.name = "BtnRendre_%s" % quete.id
	rendre.text = "Rendre"
	rendre.focus_mode = Control.FOCUS_NONE
	rendre.disabled = not refus_rendre.is_empty()
	rendre.tooltip_text = refus_rendre if not refus_rendre.is_empty() \
		else "Rendre la quête et recevoir ce qu'elle paie."
	rendre.pressed.connect(_rendre.bind(quete))
	ligne.add_child(rendre)

	# ABANDONNER : « annule la quête », donc grisé pour ce qui ne s'abandonne pas (l'histoire).
	var refus_abandon := Quetes.raison_de_ne_pas_abandonner(quete)
	var abandonner := Button.new()
	abandonner.name = "BtnAbandonner_%s" % quete.id
	abandonner.text = "Abandonner"
	abandonner.focus_mode = Control.FOCUS_NONE
	abandonner.disabled = not refus_abandon.is_empty()
	abandonner.tooltip_text = refus_abandon if not refus_abandon.is_empty() \
		else "Abandonner : la quête retourne au tableau, sa progression est perdue."
	abandonner.pressed.connect(_abandonner.bind(quete))
	ligne.add_child(abandonner)
	return ligne


## UNE QUÊTE DU PASSÉ : son nom et son état. Pas de bouton — une quête accomplie l'est, et une quête
## échouée ne se reprend pas (l'échec est définitif, voir Quetes.verifier_les_echeances).
func _une_ligne_finie(quete: FicheQuete) -> Control:
	var teinte := COULEUR_ECHEC if Quetes.a_echoue(quete.id) else COULEUR_SUCCES
	return _une_ligne("%s — %s" % [quete.get_nom_affiche(), Quetes.nom_de_l_etat(Quetes.get_etat(quete.id))], teinte)


func _titre_de_section(texte: String) -> Label:
	var etiquette := _une_ligne(texte, COULEUR_TITRE)
	etiquette.name = "Titre_%s" % texte.validate_node_name()
	return etiquette


## ⚠️⚠️ UNE ÉTIQUETTE DE LIGNE NE S'ENROULE JAMAIS : dans une ligne horizontale, un texte qui s'enroule
## n'a plus de largeur et se replie UN CARACTÈRE PAR LIGNE — mesuré à l'écran (le 11 déc. 2026) : la ligne
## d'une proposition devenait une colonne verticale de lettres, et poussait le nom de la quête hors de sa
## ligne. Seul le MESSAGE du bas s'enroule : il est seul sur toute la largeur.
func _une_ligne(texte: String, teinte: Color) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.modulate = teinte
	return etiquette


## ==============================================================================
## POSER LE BOUTON QUI OUVRE CET ÉCRAN (le même geste que la gestion d'équipe)
## ==============================================================================

## ⭐ POSER LE BOUTON QUI OUVRE LE TABLEAU, à côté d'un bouton existant : un site n'a donc qu'une ligne à
## écrire pour avoir son tableau. Rend le bouton créé.
static func poser_le_bouton(voisin: Button, appui: Callable) -> Button:
	if voisin == null or voisin.get_parent() == null:
		return null
	var parent := voisin.get_parent()
	var bouton := Button.new()
	bouton.name = "BtnContrats"
	bouton.text = TEXTE_BOUTON
	bouton.tooltip_text = "Les contrats du lieu : ce qu'on peut prendre, ce qui est en cours."
	bouton.pressed.connect(appui)
	parent.add_child(bouton)
	parent.move_child(bouton, voisin.get_index() + 1)
	return bouton


## ==============================================================================
## LA CONSTRUCTION DE L'ÉCRAN (tout en code : aucun fichier de scène à tenir)
## ==============================================================================

func _construire() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.0, 0.0, 0.0, 0.6)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)

	var panneau := PanelContainer.new()
	panneau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# ⭐ ON AGRANDIT L'ÉCRAN, on ne réduit jamais la police.
	panneau.offset_left = 180.0
	panneau.offset_top = 80.0
	panneau.offset_right = -180.0
	panneau.offset_bottom = -80.0
	add_child(panneau)

	var marge := MarginContainer.new()
	for cote in ["left", "top", "right", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 24)
	panneau.add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marge.add_child(colonne)

	_label_titre = Label.new()
	_label_titre.name = "LabelTitreContrats"
	colonne.add_child(_label_titre)

	_label_compte = Label.new()
	_label_compte.name = "LabelCompteContrats"
	_label_compte.modulate = COULEUR_TITRE
	colonne.add_child(_label_compte)

	colonne.add_child(HSeparator.new())

	_defilement = ScrollContainer.new()
	_defilement.name = "DefilementContrats"
	_defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonne.add_child(_defilement)

	_liste = VBoxContainer.new()
	_liste.name = "ListeContrats"
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 8)
	_defilement.add_child(_liste)

	_label_message = Label.new()
	_label_message.name = "LabelMessageContrats"
	_label_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_label_message)

	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	colonne.add_child(bas)

	# ⚠️ La variable ne s'appelle PAS `fermer` : elle masquerait la méthode `fermer()` du même nom.
	var btn_fermer := Button.new()
	btn_fermer.name = "BtnFermerContrats"
	btn_fermer.text = "Fermer"
	btn_fermer.pressed.connect(fermer)
	bas.add_child(btn_fermer)
