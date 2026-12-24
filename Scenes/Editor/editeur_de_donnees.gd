class_name EditeurDeDonnees
extends Control

## ⭐⭐⭐⭐⭐ L'ÉDITEUR DE DONNÉES DU JEU — FABRIQUÉ AUTOUR DE LA CLASSE CHOISIE (24 déc. 2026).
##
## Demande de l'auteur : « une scène (dans "Scenes/Editor" si jamais on la crée) qui permettrait de créer/éditer/
## sauvegarder les ressources utilisées dans le jeu (je pense notamment à nos définitions/fiches). Ce serait simplement
## une interface plus agréable pour la création/édition de data dans le jeu » — puis, sur la forme : « je voyais plutôt A
## en effet un écran piloté par la classe sélectionnée ça me paraît super. Pour le lieu une scène que je peux ouvrir par
## F6 ici ou le fameux F10 en jeu (sur un bouton de la fenêtre peut-être) ».
##
## ⚠️⚠️ CE QU'IL EST, ET CE QU'IL N'EST PAS : il choisit une FAMILLE (`CatalogueDeDonnees` dit quelle classe, quels
## dossiers, quel script), il en LISTE les fichiers (des chemins, pas des ressources chargées — 1 400 objets s'énumèrent
## en un instant), et il monte sur la fiche choisie le FORMULAIRE GÉNÉRIQUE (`FormulaireDeRessource`), qui se fabrique à
## partir de la classe. **Il n'y a donc ici aucune liste de champs, aucune fiche connue par son nom** : ajouter un champ à
## `FicheItem` demain le fait apparaître dans cet écran sans qu'on y touche.
##
## ⚠️⚠️ IL NE RENOMME NI NE DÉPLACE JAMAIS RIEN (décision de l'auteur : « pas de déplacement ou de renommage comme tu le
## dis on évite ce qui peut casser les autres ressources »). Il écrit le CONTENU d'un fichier existant, il en crée un
## neuf à côté, il en duplique un — c'est tout. Renommer un `.tres` change son UID et casse les fiches qui pointent
## dessus ; rien ici ne peut le faire.
##
## ⚠️ ET IL N'ÉCRIT QUE SUR DEMANDE : « Enregistrer » (ou Ctrl+S). Une fiche ouverte puis abandonnée ne touche pas au
## disque, et changer de fichier avec des modifications en attente demande confirmation.
##
## ⚠️ `res://` EST EN LECTURE SEULE DANS UN JEU EXPORTÉ : cet écran est un outil de DÉVELOPPEMENT, à ouvrir par F6 dans
## l'éditeur ou par le menu F10 en jeu (lui-même derrière `GameConstants.DEBUG_ENABLED`). Il n'a rien à faire dans une
## version livrée, et `MenuDebug` ne le propose donc que quand le debug est allumé.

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


## LE FORMULAIRE MONTÉ (l'essai y lit ses contrôles).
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


## LA RECHERCHE, telle que la barre du haut la remplit (l'essai s'en sert aussi).
func chercher(texte: String) -> void:
	_recherche.text = texte
	lister()


## LISTER LA FAMILLE COURANTE : on ramasse des CHEMINS (voir `CatalogueDeDonnees.fichiers`), on applique le filtre, et on
## garde l'ordre alphabétique du disque. La fiche ouverte reste sélectionnée si elle est toujours là.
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
	_compte.text = "%d sur %d" % [montres, _fichiers.size()]


## OUVRIR UNE FICHE : c'est la seule porte qui charge un fichier, et elle ne l'écrit jamais.
func charger(chemin: String) -> bool:
	var ressource: Resource = load(chemin) as Resource
	if ressource == null:
		_etat.text = "ILLISIBLE : %s" % chemin
		return false
	_chemin = chemin
	_modifie = false
	_formulaire.poser(ressource)
	_rafraichir_l_etat()
	return true


## ENREGISTRER LA FICHE OUVERTE, dans SON fichier (jamais ailleurs). Rend l'erreur de Godot, pour que l'essai puisse la
## regarder : `OK` quand tout va bien.
func enregistrer() -> int:
	var ressource := _formulaire.ressource()
	if ressource == null or _chemin.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(ressource, _chemin)
	if erreur == OK:
		_modifie = false
	_rafraichir_l_etat(erreur)
	return erreur


## FABRIQUER UNE FICHE NEUVE dans un dossier, sous un nom de fichier. ⚠️ Deux choses y sont posées d'office : l'`id`
## (toutes les fiches en ont un, et c'est la clé par laquelle le jeu les retrouve — l'identifiant du fichier est le choix
## le plus sûr), et rien d'autre : le nom, les valeurs, c'est l'auteur qui les écrit.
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
	# ⚠️ LE FICHIER EXISTE POUR LE JEU TOUT DE SUITE, MAIS L'ÉDITEUR DE GODOT NE LE VERRA QU'AU PROCHAIN BALAYAGE : c'est sa
	# règle à lui (un fichier écrit par un programme lui est annoncé au retour de la fenêtre), et rien ici n'y peut rien.
	lister()
	charger(chemin)
	_selectionner(chemin)
	return OK


## DUPLIQUER LA FICHE OUVERTE À CÔTÉ D'ELLE-MÊME, sous un autre nom : c'est ainsi qu'on part d'une fiche qui ressemble
## au lieu de tout retaper. ⚠️ La copie est PROFONDE (`duplicate(true)`) : ses listes de références ne sont pas partagées
## avec l'originale.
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
## L'INTERFACE — bâtie en code, comme les écrans d'essai du projet : aucune scène à tenir à jour, et l'écran s'ouvre
## aussi bien dans l'éditeur (F6) qu'au milieu d'une partie (F10).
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
	titre.text = "ÉDITEUR DE DONNÉES"
	barre.add_child(titre)
	barre.add_child(VSeparator.new())
	barre.add_child(_etiquette("Famille"))
	_choix_famille = OptionButton.new()
	_choix_famille.custom_minimum_size = Vector2(240, 0)
	_choix_famille.item_selected.connect(_changer_de_famille)
	barre.add_child(_choix_famille)
	_recherche = LineEdit.new()
	_recherche.placeholder_text = "Chercher dans cette famille…"
	_recherche.clear_button_enabled = true
	_recherche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recherche.text_changed.connect(func(_texte: String) -> void: lister())
	barre.add_child(_recherche)
	# ⭐ LES GROUPES SONT REPLIÉS À L'OUVERTURE (voir `FormulaireDeRessource._ajouter_un_titre`) : ce bouton offre l'inverse
	# d'un clic — tout voir d'un coup quand on cherche un champ dont on ne connaît pas le groupe, ou tout refermer pour
	# retrouver la carte de la fiche. ⚠️ Il NE VAUT QUE POUR LE FORMULAIRE, et le formulaire retient la demande.
	_tout_deplier = CheckButton.new()
	_tout_deplier.text = "Tout déplier"
	_tout_deplier.focus_mode = Control.FOCUS_NONE
	_tout_deplier.tooltip_text = "Ouvrir ou refermer tous les groupes de la fiche"
	_tout_deplier.toggled.connect(func(actif: bool) -> void: _formulaire.deplier_tout(actif))
	barre.add_child(_tout_deplier)
	barre.add_child(_bouton("Nouvelle fiche", _demander_une_fiche_neuve))
	barre.add_child(_bouton("Dupliquer", _demander_une_copie))
	barre.add_child(_bouton("Annuler", _abandonner))
	barre.add_child(_bouton("Enregistrer", func() -> void:
		enregistrer()
	))

	_etat = _etiquette("Aucune fiche ouverte.")
	_etat.tooltip_text = (
		"Écrit dans le projet (res://) : cet écran est un outil de développement, à ouvrir par F6 ou par le menu F10."
	)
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

	var defilement := ScrollContainer.new()
	defilement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corps.add_child(defilement)
	_formulaire = FormulaireDeRessource.new()
	_formulaire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_formulaire.champ_modifie.connect(func(_propriete: String) -> void:
		_modifie = true
		_rafraichir_l_etat()
	)
	defilement.add_child(_formulaire)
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


## ⚠️ CTRL+S ENREGISTRE, COMME PARTOUT AILLEURS — et rien d'autre ne réagit au clavier, pour ne pas voler une touche au
## reste : l'écran ne consomme que ce raccourci.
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
		_etat.text = "AUCUNE FAMILLE dans CatalogueDeDonnees."
		return
	_choix_famille.selected = 0
	_changer_de_famille(0)


func _changer_de_famille(index: int) -> void:
	if index < 0 or index >= _familles.size():
		return
	_famille = _familles[index]
	_chemin = ""
	_modifie = false
	_formulaire.poser(null)
	_recherche.text = ""
	lister()
	_rafraichir_l_etat()


func _correspond(chemin: String) -> bool:
	var filtre := _recherche.text.strip_edges().to_lower()
	return filtre.is_empty() or chemin.to_lower().contains(filtre)


## LE LIBELLÉ COURT D'UN CHEMIN : « res://Resources/Items/SRPG_FE/hand_axe.tres » s'affiche « Items/SRPG_FE/hand_axe ».
## ⚠️ On garde le DOSSIER (il distingue deux homonymes d'un même jeu de règles) et on laisse tomber ce qui est le même
## partout : le préfixe du projet et l'extension. Un dossier passe par la même fonction sans dommage.
func _libelle(chemin: String) -> String:
	var court := chemin.trim_prefix("res://Resources/").trim_prefix("res://")
	return court.trim_suffix(".tres")


func _rang_de(chemin: String) -> int:
	for i in range(_liste.item_count):
		if str(_liste.get_item_metadata(i)) == chemin:
			return i
	return -1


## ⚠️ `ItemList.select(-1)` N'EST PAS UNE SÉLECTION VIDE, c'est un index hors liste : on ne le pose que si le fichier est
## vraiment là (une fiche neuve écrite ailleurs que dans le dossier de la famille, ce que fait l'essai, n'y est pas).
func _selectionner(chemin: String) -> void:
	var rang := _rang_de(chemin)
	if rang >= 0:
		_liste.select(rang)


## ⚠️ CHANGER DE FICHE AVEC DES MODIFICATIONS EN ATTENTE DEMANDE CONFIRMATION : c'est la seule façon d'éviter qu'un clic
## perdu efface un quart d'heure de saisie.
func _ouvrir_la_selection(index: int) -> void:
	var chemin := str(_liste.get_item_metadata(index))
	if chemin == _chemin:
		return
	if _modifie:
		_confirmer(
			"Modifications non enregistrées",
			"« %s » a des modifications non enregistrées.\nLes abandonner pour ouvrir « %s » ?" % [_chemin.get_file(), chemin.get_file()],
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
	_demander_un_nom("Nouvelle fiche — %s" % _famille.get("nom", classe), dossiers, Callable())


func _demander_une_copie() -> void:
	if _formulaire.ressource() == null:
		return
	_demander_un_nom(
		"Dupliquer « %s »" % _chemin.get_file(),
		[],
		func(nom: String) -> void:
			_signaler_le_resultat(dupliquer_sous(nom), "copie")
	)


## UNE PETITE FENÊTRE QUI DEMANDE UN NOM DE FICHIER (et, quand il y a lieu, dans quel sous-dossier l'écrire — les objets
## vivent dans « Items/SRPG_FE », « Items/d20_custom »…, et c'est à l'auteur de dire où va la fiche neuve).
func _demander_un_nom(titre: String, dossiers: Array, ensuite: Callable) -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = titre
	fenetre.ok_button_text = "Créer"
	var colonne := VBoxContainer.new()
	colonne.custom_minimum_size = Vector2(520, 0)
	var champ := LineEdit.new()
	champ.placeholder_text = "nom du fichier, sans « .tres »"
	colonne.add_child(champ)
	var choix: OptionButton = null
	if dossiers.size() > 1:
		colonne.add_child(_etiquette("Dossier :"))
		choix = OptionButton.new()
		for dossier in dossiers:
			choix.add_item(_libelle(str(dossier)))
		colonne.add_child(choix)
	fenetre.add_child(colonne)
	fenetre.confirmed.connect(
		func() -> void:
			var dossier: String = str(dossiers[0]) if dossiers.size() > 0 else ""
			if choix != null:
				dossier = str(dossiers[choix.selected])
			if ensuite.is_valid():
				ensuite.call(champ.text)
			else:
				_signaler_le_resultat(nouvelle(champ.text, dossier), "fiche")
			fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


func _confirmer(titre: String, question: String, ensuite: Callable) -> void:
	var fenetre := ConfirmationDialog.new()
	fenetre.title = titre
	fenetre.dialog_text = question
	fenetre.ok_button_text = "Oui, abandonner"
	fenetre.confirmed.connect(
		func() -> void:
			ensuite.call()
			fenetre.queue_free()
	)
	fenetre.canceled.connect(fenetre.queue_free)
	add_child(fenetre)
	fenetre.popup_centered()


func _signaler_le_resultat(erreur: int, quoi: String) -> void:
	if erreur == OK:
		_rafraichir_l_etat()
	elif erreur == ERR_ALREADY_EXISTS:
		_etat.text = "Un fichier de ce nom existe déjà — rien n'a été écrit."
	else:
		_etat.text = "ÉCHEC de la %s (erreur %d) : rien n'a été écrit." % [quoi, erreur]


func _rafraichir_l_etat(erreur: int = OK) -> void:
	if erreur != OK and erreur != ERR_ALREADY_EXISTS:
		return
	var ressource := _formulaire.ressource()
	if ressource == null or _chemin.is_empty():
		_etat.text = "Aucune fiche ouverte."
		return
	var marque := "  ●  MODIFIÉ — non enregistré" if _modifie else "  ●  enregistré"
	# ⚠️⚠️ LA CLASSE VIENT DU SCRIPT, PAS DE `get_class()` : celui-ci répond « Resource » pour toute ressource écrite en
	# GDScript, donc l'écran annonçait « Resource » là où l'auteur attend « FicheItem ». C'est le NOM GLOBAL du script
	# qui dit ce que la fiche est vraiment.
	var classe := ressource.get_class()
	if ressource.get_script() != null:
		classe = (ressource.get_script() as Script).get_global_name()
	_etat.text = "%s   —   %s%s" % [_libelle(_chemin), classe, marque]


## ⚠️ UNE PROPRIÉTÉ EXISTE-T-ELLE ? On le demande à la liste des propriétés, jamais à `get()` : celui-ci écrit une erreur
## dans la console pour un nom inconnu, et une table de données ne doit pas polluer le journal du jeu.
func _a_la_propriete(ressource: Resource, nom: String) -> bool:
	for info in ressource.get_property_list():
		if str(info["name"]) == nom:
			return true
	return false
