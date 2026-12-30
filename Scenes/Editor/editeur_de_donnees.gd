class_name EditeurDeDonnees
extends Control

## L'éditeur de données du jeu — fabriqué autour de la CLASSE choisie.
##
## Il choisit une FAMILLE (`CatalogueDeDonnees` dit quelle classe, quels dossiers, quel script), il en LISTE
## les fichiers (des chemins, pas des ressources chargées — 1 400 objets s'énumèrent en un instant), et il
## monte sur la fiche choisie le FORMULAIRE GÉNÉRIQUE (`FormulaireDeRessource`), qui se fabrique à partir de
## la classe. Il n'y a donc ici aucune liste de champs : ajouter un champ à `FicheItem` le fait apparaître
## dans cet écran sans qu'on y touche.
##
## Il ne renomme ni ne déplace jamais rien : renommer un `.tres` change son UID et casse les fiches qui
## pointent dessus. Il écrit le CONTENU d'un fichier existant, il en crée un neuf à côté, il en duplique un.
##
## Il n'écrit que sur demande : « Enregistrer » (ou Ctrl+S). Une fiche ouverte puis abandonnée ne touche pas
## au disque, et changer de fichier avec des modifications en attente demande confirmation.
##
## `res://` est en lecture seule dans un jeu exporté : cet écran est un outil de DÉVELOPPEMENT, à ouvrir par
## F6 dans l'éditeur ou par le menu F10 en jeu (lui-même derrière `GameConstants.DEBUG_ENABLED`), donc
## seulement quand le debug est allumé.

## La largeur de la colonne des fichiers : assez pour lire « SRPG_FE/iron_sword », pas plus.
const LARGEUR_DE_LA_LISTE: int = 420

var _familles: Array[Dictionary] = []
var _famille: Dictionary = {}
var _fichiers: Array[String] = []
var _chemin: String = ""
var _modifie: bool = false

var _choix_famille: OptionButton = null
var _recherche: LineEdit = null
var _tout_deplier: CheckButton = null
var _liste: ItemList = null
var _compte: Label = null
var _etat: Label = null
var _defilement: ScrollContainer = null
var _formulaire: FormulaireDeRessource = null


func _ready() -> void:
	_construire_l_interface()
	_remplir_les_familles()
	lister()


## ==============================================================================
## LA PORTE PUBLIQUE — ce que les essais et la fenêtre appellent
## ==============================================================================

## LA FAMILLE MONTÉE (un dictionnaire de `CatalogueDeDonnees`).
func famille_courante() -> Dictionary:
	return _famille


## LES FICHIERS DE LA FAMILLE, filtrés par la recherche en cours.
func fichiers() -> Array[String]:
	var liste: Array[String] = []
	for chemin in _fichiers:
		if _correspond(chemin):
			liste.append(chemin)
	return liste


## LE CHEMIN DE LA FICHE OUVERTE (vide si aucune).
func chemin_courant() -> String:
	return _chemin


## Y A-T-IL DES MODIFICATIONS NON ENREGISTRÉES ?
func est_modifie() -> bool:
	return _modifie


## Le formulaire monté.
func formulaire() -> FormulaireDeRessource:
	return _formulaire


## CHOISIR UNE FAMILLE PAR SON NOM. Rend faux si ce nom n'existe pas dans la table.
func choisir_famille(nom: String) -> bool:
	for i in range(_familles.size()):
		if str(_familles[i]["nom"]) != nom:
			continue
		_choix_famille.selected = i
		_changer_de_famille(i)
		return true
	return false


## La recherche, telle que la barre du haut la remplit.
func chercher(texte: String) -> void:
	_recherche.text = texte
	lister()


## Lister la famille courante : on ramasse des CHEMINS (voir `CatalogueDeDonnees.fichiers`), on applique le
## filtre, et on garde l'ordre alphabétique du disque. La fiche ouverte reste sélectionnée si elle est là.
func lister() -> void:
	_fichiers = CatalogueDeDonnees.fichiers(_famille.get("dossiers", []))
	_liste.clear()
	var montres := 0
	for chemin in _fichiers:
		if not _correspond(chemin):
			continue
		_liste.add_item(_libelle(chemin))
		_liste.set_item_metadata(_liste.item_count - 1, chemin)
		if chemin == _chemin:
			_liste.select(_liste.item_count - 1)
		montres += 1
	_compte.text = Traduction.texte("EDITEUR_DONNEES_LISTER_TEXT") % [montres, _fichiers.size()]


## OUVRIR UNE FICHE : c'est la seule porte qui charge un fichier, et elle ne l'écrit jamais.
func charger(chemin: String) -> bool:
	var ressource: Resource = load(chemin) as Resource
	if ressource == null:
		_etat.text = Traduction.texte("EDITEUR_DONNEES_CHARGER_TEXT") % chemin
		return false
	_chemin = chemin
	_modifie = false
	_formulaire.poser(ressource)
	# ⭐ Une fiche neuve s'ouvre EN HAUT : sans cela, un long formulaire laissé défilé tout en bas rouvrirait la
	# suivante par son milieu, loin de son nom et de son identité.
	_defilement_courant_a_zero()
	_rafraichir_l_etat()
	return true


## Enregistrer la fiche ouverte, dans SON fichier (jamais ailleurs). Rend l'erreur de Godot : `OK` quand tout
## va bien.
func enregistrer() -> int:
	var ressource := _formulaire.ressource()
	if ressource == null or _chemin.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(ressource, _chemin)
	if erreur == OK:
		_modifie = false
	_rafraichir_l_etat(erreur)
	return erreur


## Fabriquer une fiche neuve dans un dossier, sous un nom de fichier. Deux choses y sont posées d'office : l'`id`
## (toutes les fiches en ont un, et c'est la clé par laquelle le jeu les retrouve — l'identifiant du fichier est
## le choix le plus sûr), et rien d'autre.
func nouvelle(nom_du_fichier: String, dossier: String) -> int:
	var nom := nom_du_fichier.strip_edges()
	if nom.is_empty() or dossier.is_empty():
		return ERR_INVALID_PARAMETER
	var script := load(CatalogueDeDonnees.script_pour(str(_famille["classe"]))) as Script
	if script == null:
		return ERR_CANT_CREATE
	var neuve: Variant = script.new()
	if not (neuve is Resource):
		return ERR_CANT_CREATE
	var ressource := neuve as Resource
	if _a_la_propriete(ressource, "id"):
		ressource.set("id", nom)
	var chemin := dossier.path_join(nom + ".tres")
	if FileAccess.file_exists(chemin):
		return ERR_ALREADY_EXISTS
	var erreur := ResourceSaver.save(ressource, chemin)
	if erreur != OK:
		_rafraichir_l_etat(erreur)
		return erreur
	# Le fichier existe pour le jeu tout de suite, mais l'éditeur de Godot ne le verra qu'au prochain balayage :
	# c'est sa règle à lui (un fichier écrit par un programme lui est annoncé au retour de la fenêtre).
	lister()
	charger(chemin)
	_selectionner(chemin)
	return OK


## Dupliquer la fiche ouverte à côté d'elle-même, sous un autre nom : c'est ainsi qu'on part d'une fiche qui
## ressemble au lieu de tout retaper. La copie est PROFONDE (`duplicate(true)`) : ses listes de références ne
## sont pas partagées avec l'originale.
func dupliquer_sous(nom_du_fichier: String) -> int:
	var ressource := _formulaire.ressource()
	var nom := nom_du_fichier.strip_edges()
	if ressource == null or nom.is_empty() or _chemin.is_empty():
		return ERR_INVALID_PARAMETER
	var copie := ressource.duplicate(true) as Resource
	if copie == null:
		return ERR_CANT_CREATE
	if _a_la_propriete(copie, "id"):
		copie.set("id", nom)
	var chemin := _chemin.get_base_dir().path_join(nom + ".tres")
	if FileAccess.file_exists(chemin):
		return ERR_ALREADY_EXISTS
	var erreur := ResourceSaver.save(copie, chemin)
	if erreur != OK:
		_rafraichir_l_etat(erreur)
		return erreur
	lister()
	charger(chemin)
	_selectionner(chemin)
	return OK


## ==============================================================================
## L'INTERFACE — bâtie en code : aucune scène à tenir à jour, et l'écran s'ouvre aussi bien dans l'éditeur (F6)
## qu'au milieu d'une partie (F10).
## ==============================================================================

func _construire_l_interface() -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.075, 0.08, 0.105)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_%s" % cote, 12)
	add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)

	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 8)
	colonne.add_child(barre)
	var titre := Label.new()
	titre.text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_TITLE")
	barre.add_child(titre)
	barre.add_child(VSeparator.new())
	barre.add_child(_etiquette(Traduction.texte("EDITEUR_DONNEES_INTERFACE_TEXT_FAMILLE")))
	_choix_famille = OptionButton.new()
	_choix_famille.custom_minimum_size = Vector2(240, 0)
	_choix_famille.item_selected.connect(_changer_de_famille)
	barre.add_child(_choix_famille)
	_recherche = LineEdit.new()
	_recherche.placeholder_text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_PLACEHOLDER")
	_recherche.clear_button_enabled = true
	_recherche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recherche.text_changed.connect(func(_texte: String) -> void: lister())
	barre.add_child(_recherche)
	# Les groupes sont repliés à l'ouverture (voir `FormulaireDeRessource._ajouter_un_titre`) : ce bouton offre
	# l'inverse d'un clic — tout voir d'un coup, ou tout refermer pour retrouver la carte de la fiche. Il ne
	# vaut que pour le formulaire, et le formulaire retient la demande.
	_tout_deplier = CheckButton.new()
	_tout_deplier.text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_TEXT_DEPLIER")
	_tout_deplier.focus_mode = Control.FOCUS_NONE
	_tout_deplier.tooltip_text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_TIP_OUVRIR_REFERMER")
	_tout_deplier.toggled.connect(func(actif: bool) -> void: _formulaire.deplier_tout(actif))
	barre.add_child(_tout_deplier)
	barre.add_child(_bouton(Traduction.texte("EDITEUR_DONNEES_INTERFACE_TIP_NOUVELLE_FICHE"), _demander_une_fiche_neuve))
	barre.add_child(_bouton(Traduction.texte("EDITEUR_DONNEES_INTERFACE_TEXT_DUPLIQUER"), _demander_une_copie))
	barre.add_child(_bouton(Traduction.texte("COMMON_ANNULER_TEXT"), _abandonner))
	barre.add_child(_bouton(Traduction.texte("COMMON_ENREGISTRER_TEXT"), func() -> void:
		enregistrer()
	))

	_etat = _etiquette(Traduction.texte("EDITEUR_DONNEES_INTERFACE_TEXT_AUCUNE_FICHE"))
	_etat.tooltip_text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_TIP_OUTIL_DEV")
	colonne.add_child(_etat)

	var corps := HSplitContainer.new()
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonne.add_child(corps)

	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(LARGEUR_DE_LA_LISTE, 0)
	corps.add_child(gauche)
	_compte = _etiquette("")
	gauche.add_child(_compte)
	_liste = ItemList.new()
	_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_liste.item_selected.connect(_ouvrir_la_selection)
	gauche.add_child(_liste)

	_defilement = ScrollContainer.new()
	_defilement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corps.add_child(_defilement)
	_formulaire = FormulaireDeRessource.new()
	_formulaire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_formulaire.champ_modifie.connect(func(_propriete: String) -> void:
		_modifie = true
		_rafraichir_l_etat()
	)
	_defilement.add_child(_formulaire)
	corps.split_offset = LARGEUR_DE_LA_LISTE


func _etiquette(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	return etiquette


func _bouton(texte: String, action: Callable) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(action)
	return bouton


## Ctrl+S enregistre, comme partout ailleurs — et rien d'autre ne réagit au clavier, pour ne pas voler une
## touche au reste : l'écran ne consomme que ce raccourci.
func _unhandled_key_input(evenement: InputEvent) -> void:
	var touche := evenement as InputEventKey
	if touche == null or not touche.pressed or not touche.ctrl_pressed:
		return
	if touche.keycode != KEY_S:
		return
	enregistrer()
	accept_event()


## ==============================================================================
## LES GESTES
## ==============================================================================

func _remplir_les_familles() -> void:
	_familles = CatalogueDeDonnees.familles()
	for i in range(_familles.size()):
		_choix_famille.add_item(str(_familles[i]["nom"]))
	if _familles.is_empty():
		_etat.text = Traduction.texte("EDITEUR_DONNEES_FAMILLES_TEXT")
		return
	_choix_famille.selected = 0
	_changer_de_famille(0)


## Changer de famille referme la fiche ouverte. Avec des modifications en attente, on demande d'abord — comme pour
## ouvrir un autre fichier : c'est la même règle, sinon le menu de famille serait la seule porte qui perd une saisie.
func _changer_de_famille(index: int) -> void:
	if index < 0 or index >= _familles.size():
		return
	if index == _rang_de_la_famille(_famille):
		return
	if _modifie and not _chemin.is_empty():
		_confirmer(
			Traduction.texte("EDITEUR_DONNEES_FAMILLE_TEXT"),
			Traduction.texte("EDITEUR_DONNEES_FAMILLE_TEXT_2") % [_chemin.get_file(), str(_familles[index].get("nom", ""))],
			func() -> void: _monter_la_famille(index),
			# ⚠️ Refuser remet le menu sur la famille RÉELLEMENT affichée : le menu, lui, a déjà coché la nouvelle.
			func() -> void: _choix_famille.selected = maxi(0, _rang_de_la_famille(_famille))
		)
		return
	_monter_la_famille(index)


func _monter_la_famille(index: int) -> void:
	_famille = _familles[index]
	_chemin = ""
	_modifie = false
	_formulaire.poser(null)
	_recherche.text = ""
	_defilement_courant_a_zero()
	lister()
	_rafraichir_l_etat()


## Le rang d'une famille dans le menu. On le retrouve par son NOM : c'est lui qui désigne une famille.
func _rang_de_la_famille(famille: Dictionary) -> int:
	for i in range(_familles.size()):
		if str(_familles[i].get("nom", "")) == str(famille.get("nom", "")):
			return i
	return -1


func _defilement_courant_a_zero() -> void:
	if _defilement != null:
		_defilement.scroll_vertical = 0


func _correspond(chemin: String) -> bool:
	var filtre := _recherche.text.strip_edges().to_lower()
	return filtre.is_empty() or chemin.to_lower().contains(filtre)


## Le libellé court d'un chemin : « res://Resources/Items/SRPG_FE/hand_axe.tres » s'affiche
## « Items/SRPG_FE/hand_axe ». On garde le DOSSIER (il distingue deux homonymes d'un même jeu de règles) et on
## laisse tomber ce qui est le même partout : le préfixe du projet et l'extension.
func _libelle(chemin: String) -> String:
	var court := chemin.trim_prefix("res://Resources/").trim_prefix("res://")
	return court.trim_suffix(".tres")


func _rang_de(chemin: String) -> int:
	for i in range(_liste.item_count):
		if str(_liste.get_item_metadata(i)) == chemin:
			return i
	return -1


## `ItemList.select(-1)` n'est pas une sélection vide, c'est un index hors liste : on ne le pose que si le
## fichier est vraiment là (une fiche neuve écrite ailleurs que dans le dossier de la famille n'y est pas).
func _selectionner(chemin: String) -> void:
	var rang := _rang_de(chemin)
	if rang >= 0:
		_liste.select(rang)


## Changer de fiche avec des modifications en attente demande confirmation : c'est la seule façon d'éviter
## qu'un clic perdu efface un quart d'heure de saisie.
func _ouvrir_la_selection(index: int) -> void:
	var chemin := str(_liste.get_item_metadata(index))
	if chemin == _chemin:
		return
	if _modifie:
		_confirmer(
			Traduction.texte("EDITEUR_DONNEES_FAMILLE_TEXT"),
			Traduction.texte("EDITEUR_DONNEES_SELECTION_TEXT_2") % [_chemin.get_file(), chemin.get_file()],
			func() -> void: charger(chemin)
		)
		return
	charger(chemin)


func _abandonner() -> void:
	if _chemin.is_empty():
		return
	charger(_chemin)


func _demander_une_fiche_neuve() -> void:
	var classe: String = str(_famille.get("classe", ""))
	var dossiers := CatalogueDeDonnees.dossiers_avec_fichiers(_famille.get("dossiers", []))
	if dossiers.is_empty():
		dossiers = _famille.get("dossiers", []) as Array[String]
	_demander_un_nom(Traduction.texte("EDITEUR_DONNEES_FICHE_NEUVE_TEXT") % _famille.get("nom", classe), dossiers, Callable())


func _demander_une_copie() -> void:
	if _formulaire.ressource() == null:
		return
	_demander_un_nom(
		Traduction.texte("EDITEUR_DONNEES_COPIE_TEXT") % _chemin.get_file(),
		[],
		func(nom: String) -> void:
			_signaler_le_resultat(dupliquer_sous(nom), "copie")
	)


## Une petite fenêtre qui demande un nom de fichier (et, quand il y a lieu, dans quel sous-dossier l'écrire —
## les objets vivent dans « Items/SRPG_FE », « Items/d20_custom »…).
func _demander_un_nom(titre: String, dossiers: Array, ensuite: Callable) -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = titre
	fenetre.ok_button_text = Traduction.texte("COMMON_CREER_TEXT")
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(520, 0)
	var champ := LineEdit.new()
	champ.placeholder_text = Traduction.texte("EDITEUR_DONNEES_CHAMP_PLACEHOLDER")
	colonne.add_child(champ)
	var choix: OptionButton = null
	if dossiers.size() > 1:
		colonne.add_child(_etiquette(Traduction.texte("EDITEUR_DONNEES_DEMANDER_UN_NOM_TEXT_DOSSIER")))
		choix = OptionButton.new()
		for dossier in dossiers:
			choix.add_item(_libelle(str(dossier)))
		colonne.add_child(choix)
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(
		func() -> void:
			var nom := champ.text
			var dossier: String = str(dossiers[0]) if dossiers.size() > 0 else ""
			if choix != null:
				dossier = str(dossiers[choix.selected])
			fenetre.queue_free()
			var ecrire := func() -> void:
				if ensuite.is_valid():
					ensuite.call(nom)
				else:
					_signaler_le_resultat(nouvelle(nom, dossier), "fiche")
			# ⚠️ Écrire une fiche neuve (ou une copie) referme la fiche ouverte : avec des modifications en attente, on
			# demande d'abord, comme pour en ouvrir une autre.
			if _modifie and not _chemin.is_empty():
				_confirmer(
					Traduction.texte("EDITEUR_DONNEES_FAMILLE_TEXT"),
					Traduction.texte("EDITEUR_DONNEES_DEMANDER_UN_NOM_TEXT_3") % [_chemin.get_file(), nom.strip_edges()],
					ecrire
				)
				return
			ecrire.call()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


## `annuler` (facultatif) : ce qu'il faut REMETTRE EN PLACE quand on refuse (le menu d'une famille, par exemple,
## que le clic a déjà déplacé avant que la question soit posée).
func _confirmer(titre: String, question: String, ensuite: Callable, annuler: Callable = Callable()) -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = titre
	fenetre.dialog_text = question
	fenetre.ok_button_text = Traduction.texte("COMMON_OUI_ABANDONNER_TEXT")
	fenetre.confirmed.connect(
		func() -> void:
			ensuite.call()
			fenetre.queue_free()
	)
	fenetre.canceled.connect(
		func() -> void:
			if annuler.is_valid():
				annuler.call()
			fenetre.queue_free()
	)
	add_child(fenetre)
	fenetre.popup_centered()


func _signaler_le_resultat(erreur: int, quoi: String) -> void:
	if erreur == OK:
		_rafraichir_l_etat()
	elif erreur == ERR_ALREADY_EXISTS:
		_etat.text = Traduction.texte("EDITEUR_DONNEES_SIGNALER_LE_RESULTAT_TEXT_ERR_ALREADY_EXISTS")
	else:
		_etat.text = Traduction.texte("EDITEUR_DONNEES_SIGNALER_LE_RESULTAT_TEXT_SINON") % [quoi, erreur]


func _rafraichir_l_etat(erreur: int = OK) -> void:
	if erreur != OK and erreur != ERR_ALREADY_EXISTS:
		return
	var ressource := _formulaire.ressource()
	if ressource == null or _chemin.is_empty():
		_etat.text = Traduction.texte("EDITEUR_DONNEES_INTERFACE_TEXT_AUCUNE_FICHE")
		return
	var marque := Traduction.texte("EDITEUR_DONNEES_ETAT_TEXT_MODIFIE_NON") if _modifie else Traduction.texte("EDITEUR_DONNEES_ETAT_TEXT_ENREGISTRE")
	# La classe vient du SCRIPT, pas de `get_class()` : celui-ci répond « Resource » pour toute ressource écrite
	# en GDScript. C'est le nom GLOBAL du script qui dit ce que la fiche est vraiment.
	var classe := ressource.get_class()
	if ressource.get_script() != null:
		classe = (ressource.get_script() as Script).get_global_name()
	_etat.text = "%s   —   %s%s" % [_libelle(_chemin), classe, marque]


## Une propriété existe-t-elle ? On le demande à la liste des propriétés, jamais à `get()` : celui-ci écrit
## une erreur dans la console pour un nom inconnu, et une table de données ne doit pas polluer le journal.
func _a_la_propriete(ressource: Resource, nom: String) -> bool:
	for info in ressource.get_property_list():
		if str(info["name"]) == nom:
			return true
	return false
