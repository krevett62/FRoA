class_name SelecteurDePortrait
extends AcceptDialog

## Le choix du portrait d'un personnage — les images sont cherchées dans les deux dossiers que balaie
## `Portraits` : celui du JEU et celui des DONNÉES de l'utilisateur (`user://portraits`, à côté des
## sauvegardes).
##
## On choisit en deux temps : cliquer dans la liste ne change rien, ça MONTRE l'aperçu et retient le
## candidat ; « Valider » l'applique, « Annuler » (ou la croix, ou Échap) referme en laissant la fiche
## exactement comme elle était.
##
## Ce qui attend d'être validé est un CHEMIN, jamais une texture : l'aperçu passe par `Portraits.charger`, et
## une annulation n'a donc rien à défaire.
##
## Il n'écrit rien lui-même : il annonce le chemin choisi (`portrait_choisi`) et la fiche, seule, décide quoi
## en faire.
##
## « (aucun portrait) » est la première entrée : c'est ainsi qu'on RETIRE un portrait, et un personnage tout
## neuf commence par là.

signal portrait_choisi(chemin: String)

const AUCUN := "(aucun portrait)"

var fiche: FicheEntite = null

var _liste: ItemList
var _apercu: TextureRect
var _legende: Label
## Le portrait que la liste propose, EN ATTENTE de validation. Vide = « (aucun portrait) ».
var _en_attente: String = ""


func _init() -> void:
	title = "Portrait"
	min_size = Vector2i(560, 520)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	add_child(colonne)

	var volume := HBoxContainer.new()
	volume.add_theme_constant_override("separation", 12)
	colonne.add_child(volume)

	# L'aperçu et sa légende, dans la même colonne : l'image montre ce qu'on regarde, la légende dit son nom et
	# rappelle que rien n'est encore appliqué — sans elle, un aperçu ressemblerait à un choix déjà fait.
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 6)
	volume.add_child(gauche)

	_apercu = TextureRect.new()
	_apercu.name = "ApercuPortrait"
	_apercu.custom_minimum_size = Vector2(160, 160)
	_apercu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_apercu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gauche.add_child(_apercu)

	_legende = Label.new()
	_legende.name = "LegendePortrait"
	_legende.custom_minimum_size = Vector2(160, 0)
	_legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legende.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gauche.add_child(_legende)

	_liste = ItemList.new()
	_liste.name = "ListePortraits"
	_liste.custom_minimum_size = Vector2(340, 360)
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.item_selected.connect(_on_item_selected)
	# Un double-clic vaut « Valider » : le geste naturel quand on a déjà vu l'aperçu, alors que le simple clic
	# ne fait toujours que montrer.
	_liste.item_activated.connect(_valider)
	volume.add_child(_liste)

	var aide := Label.new()
	aide.text = (Traduction.texte("Cliquez un portrait pour l'APERÇU, puis « Valider » pour l'appliquer — « Annuler » "
		+ "laisse le personnage comme il est. Les images viennent de %s et de %s : déposez les vôtres "
		+ "dans le second dossier, elles y survivront à une mise à jour du jeu.")) % [
		GameConstants.DOSSIER_PORTRAITS, GameConstants.DOSSIER_PORTRAITS_JOUEUR
	]
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Un label qui se replie doit recevoir une largeur, sinon il dévore la fenêtre : sans minimum horizontal il
	# se mesure comme large d'un pixel, se replie sur une seule colonne et réclame des milliers de pixels de
	# haut (la fenêtre faisait 6964 px, la barre des boutons partait hors de l'écran).
	aide.custom_minimum_size = Vector2(560, 0)
	colonne.add_child(aide)


## Les deux boutons du choix, et leur place est ici — pas dans `_init`.
##
## « Valider » applique (bouton natif de l'AcceptDialog : il ferme la fenêtre et émet `confirmed`),
## « Annuler » referme sans rien changer (bouton du refus, `canceled` — qui couvre aussi la croix de la
## fenêtre et Échap).
##
## Un `AcceptDialog` construit sa barre de boutons en ENTRANT DANS L'ARBRE, ce qui détruit tout ce qu'un
## `_init` y aurait ajouté : la fenêtre s'ouvrirait sans le moindre bouton. Ils se posent donc ici.
func _ready() -> void:
	ok_button_text = "Valider"
	add_cancel_button("Annuler")
	if not confirmed.is_connected(_on_valide):
		confirmed.connect(_on_valide)
	# La fenêtre garde une taille raisonnable : l'hôte appelle `popup_centered()` sans argument, et cette
	# méthode prend alors la taille COURANTE de la fenêtre — or celle-ci se déduisait du contenu et dépassait
	# la hauteur de l'écran, laissant « Valider » hors du visible. On la fixe ici, une fois pour toutes.
	size = Vector2i(600, 560)


## Remplit la liste : d'abord « (aucun portrait) », puis tout ce que trouvent les deux dossiers. Rend
## le nombre d'images proposées, l'entrée « aucun » non comptée.
func remplir() -> int:
	if _liste == null:
		return 0
	_liste.clear()
	_liste.add_item(Traduction.texte(AUCUN))
	var chemins := Portraits.get_les_portraits()
	for chemin in chemins:
		_liste.add_item(Portraits.get_nom_du_portrait(chemin))
		_liste.set_item_tooltip(_liste.item_count - 1, chemin)
	# On montre ce que la fiche porte déjà : un personnage sans portrait ouvre la fenêtre sur « (aucun) », un
	# autre sur le sien, déjà surligné.
	var actuel := -1
	if fiche != null and not fiche.chemin_du_portrait.is_empty():
		actuel = chemins.find(fiche.chemin_du_portrait)
	# Le candidat de départ est celui de la fiche : valider sans avoir rien cliqué ne change donc rien.
	_en_attente = fiche.chemin_du_portrait if fiche != null else ""
	if actuel >= 0:
		_liste.select(actuel + 1)
		_liste.ensure_current_is_visible()
	_montrer_l_apercu(fiche.get_portrait() if fiche != null else null)
	_actualiser_la_legende()
	return chemins.size()


## Le clic sur une entrée : APERÇU et rien d'autre. Aucun signal n'est émis ici, ce qui rend « Annuler »
## possible.
func _on_item_selected(index: int) -> void:
	_en_attente = _chemin_de_l_entree(index)
	_montrer_l_apercu(Portraits.charger(_en_attente))
	_actualiser_la_legende()


## « Valider » : c'est ici, et nulle part ailleurs, que le choix part vers la fiche.
## `_index` n'est pas lu mais il est obligatoire : `ItemList.item_activated` (le double-clic) passe l'indice
## de l'entrée, et une méthode sans paramètre refuse l'appel (« Method expected 0 argument(s), but called with
## 1 »).
func _valider(_index: int = 0) -> void:
	portrait_choisi.emit(_en_attente)
	# Le bouton natif ferme la fenêtre tout seul ; le double-clic, non — d'où ce hide().
	hide()


func _on_valide() -> void:
	_valider()


## Le chemin que porte une entrée de la liste : la première est « (aucun portrait) », donc la chaîne vide —
## c'est ainsi qu'on retire un portrait.
func _chemin_de_l_entree(index: int) -> String:
	var chemins := Portraits.get_les_portraits()
	if index > 0 and index - 1 < chemins.size():
		return chemins[index - 1]
	return ""


func _actualiser_la_legende() -> void:
	if _legende == null:
		return
	# On dit les deux choses : ce que la liste propose, et que ce n'est pas encore fait. Un mot d'ordre
	# différent quand il n'y a rien à valider, sinon la phrase mentirait.
	if fiche != null and _en_attente == fiche.chemin_du_portrait:
		_legende.text = Traduction.texte("Portrait actuel.")
	else:
		_legende.text = Traduction.texte("Aperçu : « %s »\n(validez pour l'appliquer)") % (
			Portraits.get_nom_du_portrait(_en_attente) if not _en_attente.is_empty() else Traduction.texte(AUCUN)
		)


func _montrer_l_apercu(texture: Texture2D) -> void:
	if _apercu == null:
		return
	_apercu.texture = texture
