class_name SelecteurDePortrait
extends AcceptDialog

## ⭐⭐ LE CHOIX DU PORTRAIT D'UN PERSONNAGE (demande de l'auteur, 7 déc. 2026) : « un personnage créé au
## centre d'entraînement n'a pas de portrait, il faut pouvoir lui en assigner un, ce serait un moyen »
## — et les images sont cherchées dans les deux dossiers que balaie `Portraits` : celui du JEU et celui
## des DONNÉES de l'utilisateur (`user://portraits`, à côté des sauvegardes), où il peut en déposer.
##
## ⭐⭐⭐ ON CHOISIT EN DEUX TEMPS (demande de l'auteur, 8 déc. 2026 : « si tu peux revoir le changement de
## portrait que ce soit juste un aperçu quand on clique et un bouton valider ou annuler pour changer de
## portrait ou revenir en arrière »). Cliquer dans la liste ne change PLUS rien : ça MONTRE l'aperçu et
## retient le candidat (« Valider » l'applique, « Annuler » — ou la croix, ou Échap — referme en laissant
## la fiche exactement comme elle était).
##
## ⚠️ Ce qui attend d'être validé est un CHEMIN, jamais une texture : l'aperçu passe par
## `Portraits.charger`, et une annulation n'a donc rien à défaire — la fiche n'a pas bougé d'un pouce.
## C'est aussi ce qui rend le retour en arrière gratuit : on ne rétablit rien, on n'a rien changé.
##
## ⚠️ Il n'écrit RIEN lui-même : il annonce le chemin choisi (`portrait_choisi`) et la fiche, seule,
## décide quoi en faire. C'est la même séparation que partout ailleurs — l'écran ne tient pas la règle.
##
## ⚠️ « (aucun portrait) » est la première entrée : c'est ainsi qu'on RETIRE un portrait, et un
## personnage tout neuf commence par là.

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

	# ⭐ L'APERÇU ET SA LÉGENDE, DANS LA MÊME COLONNE : l'image montre ce qu'on regarde, la légende dit
	# son nom et rappelle que rien n'est encore appliqué. Sans elle, un aperçu ressemblerait à un choix
	# déjà fait — c'est exactement ce que l'auteur ne voulait plus.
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
	# ⭐ Un DOUBLE-CLIC vaut « Valider » : c'est le geste naturel quand on a déjà vu l'aperçu, et il ne
	# coûte rien à qui préfère le bouton (le simple clic, lui, ne fait toujours que montrer).
	_liste.item_activated.connect(_valider)
	volume.add_child(_liste)

	var aide := Label.new()
	aide.text = ("Cliquez un portrait pour l'APERÇU, puis « Valider » pour l'appliquer — « Annuler » "
		+ "laisse le personnage comme il est. Les images viennent de %s et de %s : déposez les vôtres "
		+ "dans le second dossier, elles y survivront à une mise à jour du jeu.") % [
		GameConstants.DOSSIER_PORTRAITS, GameConstants.DOSSIER_PORTRAITS_JOUEUR
	]
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# ⚠️⚠️ UN LABEL QUI SE REPLIE DOIT RECEVOIR UNE LARGEUR, SINON IL DÉVORE LA FENÊTRE. Sans minimum
	# horizontal, il se mesure comme s'il était large d'un pixel : le texte se replie alors sur une seule
	# colonne et réclame sa hauteur en milliers de pixels. MESURÉ AVANT CORRECTION : la fenêtre faisait
	# 6964 px de haut, la barre des boutons partait 7000 px sous l'écran, et « Valider » était introuvable
	# en jeu. La légende de l'aperçu, elle, portait déjà sa largeur (160) — d'où ses 25 px de haut.
	aide.custom_minimum_size = Vector2(560, 0)
	colonne.add_child(aide)


## ⭐⭐⭐ LES DEUX BOUTONS DU CHOIX, ET LEUR PLACE EST ICI — PAS DANS `_init`.
##
## « Valider » APPLIQUE (c'est le bouton natif de l'AcceptDialog : il ferme la fenêtre et émet
## `confirmed`), « Annuler » referme sans rien changer (le bouton du refus, `canceled` — qui couvre
## AUSSI la croix de la fenêtre et la touche Échap, donc aucune de ces trois sorties ne peut appliquer
## un portrait).
##
## ⚠️⚠️ CONSTATÉ EN JEU, et c'est le piège de cette classe : un `AcceptDialog` construit sa barre de
## boutons en ENTRANT DANS L'ARBRE, ce qui DÉTRUIT tout ce qu'un `_init` y aurait ajouté. La fenêtre
## s'ouvrait donc sans le moindre bouton (vérifié : `run_scene` ne trouvait aucun contrôle « Valider »).
## Les boutons se posent ici, après la construction, et ils restent.
func _ready() -> void:
	ok_button_text = "Valider"
	add_cancel_button("Annuler")
	if not confirmed.is_connected(_on_valide):
		confirmed.connect(_on_valide)
	# ⚠️⚠️ ET LA FENÊTRE GARDE UNE TAILLE RAISONNABLE : l'hôte appelle `popup_centered()` sans argument,
	# et cette méthode prend alors la taille COURANTE de la fenêtre. Or celle-ci se déduisait du contenu
	# et dépassait la hauteur de l'écran — la barre des boutons se retrouvait HORS du visible (constaté au
	# harnais : « Valider » introuvable, aucune retombée sur les captures). On la fixe donc ici, une fois
	# pour toutes : trois fois rien de plus que le minimum, et assez haute pour l'aperçu et la liste.
	size = Vector2i(600, 560)


## Remplit la liste : d'abord « (aucun portrait) », puis tout ce que trouvent les deux dossiers. Rend
## le nombre d'images proposées, l'entrée « aucun » non comptée.
func remplir() -> int:
	if _liste == null:
		return 0
	_liste.clear()
	_liste.add_item(AUCUN)
	var chemins := Portraits.get_les_portraits()
	for chemin in chemins:
		_liste.add_item(Portraits.get_nom_du_portrait(chemin))
		_liste.set_item_tooltip(_liste.item_count - 1, chemin)
	# ⭐ ON MONTRE CE QUE LA FICHE PORTE DÉJÀ : un personnage sans portrait ouvre la fenêtre sur
	# « (aucun) », un autre sur le sien, déjà surligné.
	var actuel := -1
	if fiche != null and not fiche.chemin_du_portrait.is_empty():
		actuel = chemins.find(fiche.chemin_du_portrait)
	# ⚠️ LE CANDIDAT DE DÉPART EST CELUI DE LA FICHE : valider sans avoir rien cliqué ne change donc
	# rien, ce qui est le seul comportement honnête pour un bouton qui dit « Valider ».
	_en_attente = fiche.chemin_du_portrait if fiche != null else ""
	if actuel >= 0:
		_liste.select(actuel + 1)
		_liste.ensure_current_is_visible()
	_montrer_l_apercu(fiche.get_portrait() if fiche != null else null)
	_actualiser_la_legende()
	return chemins.size()


## Le clic sur une entrée : APERÇU et rien d'autre. ⚠️ Aucun signal n'est émis ici — c'est tout le
## changement demandé par l'auteur, et c'est ce qui rend « Annuler » possible.
func _on_item_selected(index: int) -> void:
	_en_attente = _chemin_de_l_entree(index)
	_montrer_l_apercu(Portraits.charger(_en_attente))
	_actualiser_la_legende()


## « Valider » : c'est ICI, et nulle part ailleurs, que le choix part vers la fiche.
## ⚠️ `_index` N'EST PAS LU, mais il est OBLIGATOIRE : `ItemList.item_activated` (le double-clic) passe
## l'indice de l'entrée, et une méthode sans paramètre REFUSAIT l'appel — mesuré en le déclenchant à la
## main : « Method expected 0 argument(s), but called with 1 ». Le double-clic ne validait donc rien.
func _valider(_index: int = 0) -> void:
	portrait_choisi.emit(_en_attente)
	# ⚠️ Le bouton natif ferme la fenêtre tout seul ; le DOUBLE-CLIC, non — d'où ce hide(), qui ne gêne
	# pas l'autre chemin (fermer deux fois la même fenêtre ne fait rien).
	hide()


func _on_valide() -> void:
	_valider()


## Le chemin que porte une entrée de la liste : la première est « (aucun portrait) », donc la chaîne
## vide — c'est ainsi qu'on retire un portrait.
func _chemin_de_l_entree(index: int) -> String:
	var chemins := Portraits.get_les_portraits()
	if index > 0 and index - 1 < chemins.size():
		return chemins[index - 1]
	return ""


func _actualiser_la_legende() -> void:
	if _legende == null:
		return
	# ⚠️ ON DIT LES DEUX CHOSES : ce que la liste propose, et que ce n'est pas encore fait. Un mot
	# d'ordre différent quand il n'y a rien à valider, sinon la phrase mentirait.
	if fiche != null and _en_attente == fiche.chemin_du_portrait:
		_legende.text = "Portrait actuel."
	else:
		_legende.text = "Aperçu : « %s »\n(validez pour l'appliquer)" % (
			Portraits.get_nom_du_portrait(_en_attente) if not _en_attente.is_empty() else AUCUN
		)


func _montrer_l_apercu(texture: Texture2D) -> void:
	if _apercu == null:
		return
	_apercu.texture = texture
