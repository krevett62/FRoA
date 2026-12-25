class_name FormulaireDeRessource
extends VBoxContainer

## ⭐⭐⭐⭐⭐ LE FORMULAIRE D'UNE RESSOURCE, FABRIQUÉ À PARTIR DE SA CLASSE (24 déc. 2026).
##
## Demande de l'auteur : « un écran piloté par la classe sélectionnée ça me paraît super ». Ce fichier EST cette idée :
## on lui donne n'importe quelle ressource (`poser(ressource)`), et il construit les champs tout seul en lisant
## `get_property_list()` — les groupes, les types, les plages, les listes de choix et les références.
##
## ⚠️⚠️ CE QUI REND CECI UTILE MÊME EN AJOUTANT DES CHAMPS : il n'y a ICI aucune liste de champs, aucun nom de propriété
## — SAUF DEUX CHOSES, ET LES DEUX SONT DITES PLUS BAS : celles qu'on ÉCARTE (`PROPRIETES_ECARTEES`, les propriétés de
## `Resource` lui-même) et les LEXIQUES que le CATALOGUE complète (`LEXIQUES_DU_CATALOGUE`, les champs dont la moitié du
## vocabulaire vit en DONNÉES). L'essai de l'auteur peut ajouter dix champs à `FicheEntite` demain : ils apparaîtront
## dans l'écran sans qu'une ligne de ce fichier change. C'est exactement l'inverse d'un écran par famille.
##
## ⚠️ ET SI UN TYPE EST TROP RICHE POUR UN CHAMP, ON LE DIT AU LIEU DE LE CASSER : un `Dictionary` (les cartes de donjon,
## les tables de butin) s'affiche en lecture seule avec son nombre d'entrées, et un tableau de dictionnaires aussi. On ne
## propose pas de le saisir à moitié — l'inspecteur de Godot, lui, sait le faire.
##
## ⚠️⚠️ ON N'ÉCRIT JAMAIS TOUT SEUL : `ecrire()` (et ses amies pour les tableaux) sont les SEULES portes, elles signalent
## `champ_modifie`, et c'est l'écran qui décide d'enregistrer. Le formulaire ne touche à aucun fichier.
##
## ⚠️ LA PHRASE FRANÇAISE D'UN CHAMP EST LUE DANS LE SCRIPT (`##` juste au-dessus de la déclaration) : les fiches du
## projet documentent chaque champ en français, et c'est ce texte-là qui s'affiche en infobulle. Il est lu UNE fois par
## classe, à la première demande, et l'absence de commentaire n'est pas une erreur (on n'affiche simplement rien).

## Émis à chaque écriture, avec le nom du champ — l'écran s'en sert pour marquer « modifié ».
signal champ_modifie(propriete: String)

## ⚠️⚠️ CES PROPRIÉTÉS NE SONT PAS DES DONNÉES DU JEU : ce sont celles de `Resource` lui-même (`resource_name`,
## `resource_local_to_scene`…) et le script. Les montrer inviterait à les modifier, et un `resource_name` changé ne
## change RIEN au jeu tout en donnant l'illusion d'avoir renommé la fiche. On les écarte, et on les écarte par leur NOM
## (il n'existe pas de drapeau `usage` qui les distingue).
const PROPRIETES_ECARTEES: Array[String] = [
	"script",
	"resource_path",
	"resource_name",
	"resource_local_to_scene",
	"resource_scene_unique_id",
]

## ⭐⭐⭐⭐⭐ LES MENUS QUI RÉUNISSENT DEUX MOITIÉS (25 déc. 2026) : leur vocabulaire vient à la fois du CODE (les types de
## dégâts de `GameConstants.TYPES_D_EFFET`, recopiés dans l'annotation de la fiche) et des DONNÉES (les identifiants
## d'états de `Resources/Statuts`).
##
## ⚠️⚠️ LES MOTS NE SONT PAS RECOPIÉS ICI, ET LES CHAMPS NON PLUS : ils sont écrits dans l'ANNOTATION de la fiche
## (`FicheCapacite.types`, `EffetCapacite.types`, `DefinitionClasse.types_sauvegarde`, `DefinitionRace.types_sauvegarde`,
## `FicheItem.types_sauvegarde`), la SEULE chose que l'inspecteur de Godot sache lire — une fiche ne peut pas calculer son
## menu, le moteur ne construisant pas d'instance d'un script sans `@tool` (voir la doc de ces champs). Cet écran lit le
## même `hint_string`, donc les deux surfaces montrent la même liste, et c'est `_separer_les_deux_moities` qui reconnaît
## un menu à deux moitiés SUR CE QU'IL PROPOSE — aucune liste de noms de champs n'est tenue ici.

## LE TITRE QUI SÉPARE LES DEUX MOITIÉS DU MENU : soixante cases d'affilée ne se lisent pas, et l'auteur doit voir d'un
## coup d'œil où finissent les mots du moteur et où commencent ceux du catalogue.
const TITRE_DES_MOTS_DU_CATALOGUE: String = "— identifiants d'états du catalogue —"

## La largeur de la colonne des noms de champ : étroite à dessein, la valeur doit avoir la place.
const LARGEUR_DU_NOM: int = 260

## LES DEUX FLÈCHES D'UN GROUPE REPLIABLE, écrites en clair : le titre d'un groupe doit dire tout de suite s'il est ouvert
## ou fermé, et c'est ce caractère-là qui le dit (le thème du projet ne dessine pas d'icône de développement).
const FLECHE_OUVERTE: String = "▾"
const FLECHE_REPLIEE: String = "▸"
## Le décalage des champs sous leur titre : c'est lui qui fait lire une arborescence plutôt qu'une suite de sections.
const INDENTATION: int = 18

var _ressource: Resource = null
## nom de propriété → le contrôle de sa ligne (l'essai s'en sert pour vérifier la couverture).
var _controles: Dictionary = {}
## nom de propriété → le conteneur à rebâtir quand un tableau change (références, listes de choix).
var _listes: Dictionary = {}
## nom de propriété → la phrase française lue dans le script.
var _docs: Dictionary = {}
## nom de classe → les chemins candidats (un choix de référence), mis en cache : on ne balaie pas 1 400 fichiers à
## chaque clic sur un champ.
var _candidats: Dictionary = {}
## nom de groupe → {"bouton": le titre cliquable, "contenu": les champs, "champs": combien}. Voir `_ajouter_un_titre`.
var _sections: Dictionary = {}
## OÙ LES LIGNES SE POSENT : le conteneur du groupe courant (ou celui des champs sans groupe, en tête).
var _conteneur_courant: VBoxContainer = null
## LE GROUPE EN COURS DE REMPLISSAGE, vide tant qu'aucun titre n'a été posé : c'est par lui qu'une ligne ajoutée sait à
## quel groupe elle appartient (et donc quel compteur faire monter).
var _groupe_courant: String = ""
## nom de groupe → ouvert ou replié. ⚠️ Il SURVIT au changement de fiche : replier « Bonus passifs » sur une arme le laisse
## replié sur la suivante, ce qui est exactement ce qu'on veut en corrigeant une série.
var _ouverts: Dictionary = {}
## La dernière demande de « tout déplier » : elle s'applique aussi aux fiches ouvertes ENSUITE.
var _tout_ouvert: bool = false
## Les phrases d'une classe, lues une fois : nom de classe → {propriété: phrase}.
static var _docs_par_classe: Dictionary = {}


## LE FORMULAIRE D'UNE RESSOURCE. ⚠️ Rappeler `poser` avec la même ressource rebâtit tout (c'est ainsi que l'écran
## repart d'une fiche rechargée du disque après un « annuler les modifications »).
func poser(la_ressource: Resource) -> void:
	_ressource = la_ressource
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_controles.clear()
	_listes.clear()
	_sections.clear()
	if _ressource == null:
		return
	_lire_les_phrases()
	# ⚠️ LES CHAMPS QUI N'APPARTIENNENT À AUCUN GROUPE SE POSENT EN TÊTE, sans titre : c'est le cas de `Statut`, dont les
	# vingt-cinq champs suivent celui de `Resource` — il ne faut donc pas exiger un groupe pour commencer à remplir.
	_conteneur_courant = VBoxContainer.new()
	add_child(_conteneur_courant)
	_groupe_courant = ""
	for propriete in _proprietes_editables():
		var usage: int = propriete["usage"]
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_SUBGROUP:
			# ⚠️ `_ajouter_un_titre` POSE AUSSI `_groupe_courant` : c'est lui qui décide où tombent les lignes suivantes,
			# et le titre est le seul endroit qui connaît le nom du groupe.
			_ajouter_un_titre(str(propriete["name"]))
			continue
		_ajouter_une_ligne(propriete)
	# ⚠️⚠️ UN GROUPE SANS AUCUN CHAMP DE DONNÉES N'A RIEN À MONTRER : le groupe « Resource » de Godot en est toujours un
	# (il ne porte que `resource_name`, `script`…, que ce formulaire écarte). On le retire donc À LA FIN plutôt que
	# d'afficher un titre qui s'ouvrirait sur du vide.
	for groupe in _sections.keys():
		if int(_sections[groupe]["champs"]) > 0:
			continue
		var section: Dictionary = _sections[groupe]
		section["bouton"].get_parent().queue_free()
		_sections.erase(groupe)
	_conteneur_courant = null


## LA RESSOURCE MONTÉE (l'écran la lit pour connaître sa classe et son chemin).
func ressource() -> Resource:
	return _ressource


## LES CONTRÔLES PAR NOM DE PROPRIÉTÉ — la porte que l'essai interroge pour vérifier qu'aucun champ n'est oublié.
func controles() -> Dictionary:
	return _controles


## LA PHRASE FRANÇAISE D'UN CHAMP, telle qu'elle est écrite dans le script (vide s'il n'y en a pas).
func phrase_de(propriete: String) -> String:
	return str(_docs.get(propriete, ""))


## LES GROUPES REPLIABLES, par nom → {"bouton", "contenu", "champs"} : l'essai s'en sert pour vérifier qu'un groupe se
## replie vraiment, et que son contenu est toujours là quand il est fermé.
func sections() -> Dictionary:
	return _sections


## OUVRIR OU REFERMER TOUS LES GROUPES D'UN COUP. ⚠️ La demande est RETENUE (`_tout_ouvert`) : elle s'appliquera aussi aux
## fiches qu'on ouvrira ensuite, sinon il faudrait recliquer le bouton à chaque fiche — ce qui est exactement ce que ce
## bouton doit éviter.
func deplier_tout(ouvert: bool) -> void:
	_tout_ouvert = ouvert
	for groupe in _sections:
		var bouton: Button = _sections[groupe]["bouton"]
		if bouton.button_pressed != ouvert:
			# ⚠️ POSER `button_pressed` ÉMET `toggled` : c'est donc `_basculer_le_groupe` qui ouvre la section et remet le
			# titre à jour. Une seule porte pour l'état, jamais deux façons de le poser qui finiraient par diverger.
			bouton.button_pressed = ouvert
		else:
			_ouverts[groupe] = ouvert


## ==============================================================================
## LES PORTES D'ÉCRITURE — les seules, et elles signalent ce qu'elles changent.
## ==============================================================================

func ecrire(propriete: String, valeur: Variant) -> void:
	if _ressource == null:
		return
	_ressource.set(propriete, valeur)
	champ_modifie.emit(propriete)


## ⚠️⚠️ UN TABLEAU TYPÉ SE MODIFIE PUIS SE REPOSE : `get` rend une référence, et un tableau partagé se COPIE au premier
## `append` (comportement « copie à l'écriture » de Godot) — sans le `set` qui suit, la ressource garderait l'ancien
## tableau et le clic n'aurait servi à rien. C'est la seule raison d'être de ces trois fonctions.
func ajouter_dans(propriete: String, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and _ressource != null and not (_ressource.get(propriete) is Array):
		return
	tableau.append(element)
	ecrire(propriete, tableau)
	_rebatir_la_liste(propriete)


func retirer_de(propriete: String, index: int) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau.remove_at(index)
	ecrire(propriete, tableau)
	_rebatir_la_liste(propriete)


func remplacer_dans(propriete: String, index: int, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau[index] = element
	ecrire(propriete, tableau)
	_rebatir_la_liste(propriete)


## ⚠️ POUR LES LISTES DE CHOIX (des tableaux de valeurs d'énumération) : cocher range la valeur, décocher la retire.
func cocher_dans(propriete: String, valeur: Variant, actif: bool) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and _ressource != null and not (_ressource.get(propriete) is Array):
		return
	var rang: int = tableau.find(valeur)
	if actif and rang < 0:
		tableau.append(valeur)
	elif not actif and rang >= 0:
		tableau.remove_at(rang)
	ecrire(propriete, tableau)


## ==============================================================================
## LA FABRICATION DU FORMULAIRE
## ==============================================================================

## LES PROPRIÉTÉS QU'ON MONTRE, dans l'ordre de la classe : celles que l'inspecteur montre ET qui se sauvegardent, et que
## ce formulaire sait tenir. Les groupes sont gardés (ils deviennent des titres).
func _proprietes_editables() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if _ressource == null:
		return liste
	for propriete in _ressource.get_property_list():
		var nom: String = str(propriete["name"])
		var usage: int = propriete["usage"]
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_SUBGROUP:
			liste.append(propriete)
			continue
		if usage & PROPERTY_USAGE_CATEGORY:
			continue
		if not (usage & PROPERTY_USAGE_EDITOR) or not (usage & PROPERTY_USAGE_STORAGE):
			continue
		if PROPRIETES_ECARTEES.has(nom) or nom.begins_with("metadata/"):
			continue
		liste.append(propriete)
	return liste


## ⭐⭐⭐⭐⭐ UN GROUPE SE REPLIE COMME UNE BRANCHE D'ARBORESCENCE (24 déc. 2026, demande de l'auteur : « tu peux faire en
## sorte que les "groupes" des différentes valeurs à l'export soit dans un groupement masqué au début (comme une
## arborescence) »).
##
## ⚠️⚠️ TOUS LES GROUPES SONT REPLIÉS À L'OUVERTURE, ET C'EST TOUT L'INTÉRÊT : une `FicheItem` porte plus de cent champs
## répartis en dix-sept groupes — tout déployé, on ne voit ni la structure ni la fin, et il faut faire défiler longtemps
## pour trouver un champ dont on connaît pourtant le groupe. Replié, l'écran montre d'abord la CARTE de la fiche : ses
## groupes, et combien de champs chacun porte.
##
## ⚠️⚠️ ET REPLIER NE RETIRE RIEN : les champs restent construits, modifiables et listés par `controles()` — ils sont
## seulement invisibles. Un formulaire qui ne construirait que le groupe ouvert aurait l'air plus simple, mais il perdrait
## en silence tout ce qu'on ne regarde pas, et enregistrer une fiche sur laquelle on a ouvert un seul groupe écraserait
## le reste. C'est la raison pour laquelle les vingt essais de l'éditeur continuent de voir tous les champs.
func _ajouter_un_titre(groupe: String) -> void:
	var section := VBoxContainer.new()
	add_child(section)

	var bouton := Button.new()
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.tooltip_text = "Replier ou déplier ce groupe"
	bouton.toggled.connect(_basculer_le_groupe.bind(groupe))
	section.add_child(bouton)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", INDENTATION)
	section.add_child(marge)
	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 2)
	marge.add_child(contenu)

	# ⚠️ L'ÉTAT EST RELU DANS `_ouverts`, PAS REMIS À ZÉRO : un groupe qu'on a déplié sur une arme reste déplié sur la
	# suivante — c'est ce qu'on veut quand on corrige une série d'objets, et ça évite de recliquer vingt fois.
	var ouvert: bool = bool(_ouverts.get(groupe, _tout_ouvert))
	_ouverts[groupe] = ouvert
	bouton.button_pressed = ouvert
	contenu.visible = ouvert

	_sections[groupe] = {"bouton": bouton, "contenu": contenu, "champs": 0}
	_conteneur_courant = contenu
	_groupe_courant = groupe
	_rafraichir_le_titre(groupe)


## LE TITRE D'UN GROUPE : sa flèche (ouverte ou fermée) et son nombre de champs. ⚠️ Le nombre est remis à jour à chaque
## ligne ajoutée, donc le compte final est juste — et un groupe vide se voit tout de suite.
func _rafraichir_le_titre(groupe: String) -> void:
	var section: Variant = _sections.get(groupe, null)
	if section == null:
		return
	var bouton: Button = section["bouton"]
	var fleche: String = FLECHE_OUVERTE if bouton.button_pressed else FLECHE_REPLIEE
	bouton.text = "%s  %s  (%d)" % [fleche, groupe.to_upper(), int(section["champs"])]


func _basculer_le_groupe(ouvert: bool, groupe: String) -> void:
	_ouverts[groupe] = ouvert
	var section: Variant = _sections.get(groupe, null)
	if section != null:
		(section["contenu"] as Control).visible = ouvert
	_rafraichir_le_titre(groupe)


func _ajouter_une_ligne(propriete: Dictionary) -> void:
	var nom: String = str(propriete["name"])
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	var etiquette := Label.new()
	etiquette.text = nom
	etiquette.custom_minimum_size = Vector2(LARGEUR_DU_NOM, 0)
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.tooltip_text = _infobulle(nom, propriete)
	ligne.add_child(etiquette)
	var valeur: Variant = _ressource.get(nom)
	var champ := _champ_pour(nom, propriete, valeur)
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(champ)
	if _conteneur_courant != null:
		_conteneur_courant.add_child(ligne)
	else:
		add_child(ligne)
	_controles[nom] = champ
	if not _groupe_courant.is_empty() and _sections.has(_groupe_courant):
		var section: Dictionary = _sections[_groupe_courant]
		section["champs"] = int(section["champs"]) + 1
		_rafraichir_le_titre(_groupe_courant)


## L'INFOBULLE D'UN CHAMP : la phrase française du script d'abord (c'est elle qui explique), puis la contrainte technique
## (plage, liste de choix, classe attendue) — parce qu'on ne peut pas tout dire dans la phrase.
func _infobulle(nom: String, propriete: Dictionary) -> String:
	var morceaux: Array[String] = []
	var phrase: String = phrase_de(nom)
	if not phrase.is_empty():
		morceaux.append(phrase)
	var technique: String = _contrainte(propriete)
	if not technique.is_empty():
		morceaux.append(technique)
	return "\n\n".join(morceaux)


func _contrainte(propriete: Dictionary) -> String:
	var hint: int = propriete["hint"]
	var indices: String = str(propriete["hint_string"])
	var classe: String = str(propriete["class_name"])
	match hint:
		PROPERTY_HINT_RANGE:
			return "Valeurs permises : %s" % indices
		PROPERTY_HINT_ENUM:
			return "Un choix parmi : %s" % indices
		PROPERTY_HINT_RESOURCE_TYPE:
			return "Une ressource de type %s" % classe
		PROPERTY_HINT_FILE:
			return "Un fichier du projet (filtre : %s)" % indices
		PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING:
			var sous_type: int = _sous_type(indices)
			if sous_type == TYPE_OBJECT:
				return "Une liste de ressources de type %s" % _classe_du_tableau(indices)
			return "Une liste de valeurs (%s)" % type_string(sous_type)
		_:
			pass
	if propriete["type"] == TYPE_DICTIONARY:
		return "Un dictionnaire : à régler dans l'inspecteur de Godot"
	return ""


## ==============================================================================
## UNE VALEUR SIMPLE
## ==============================================================================

func _champ_pour(nom: String, propriete: Dictionary, valeur: Variant) -> Control:
	var type: int = propriete["type"]
	var hint: int = propriete["hint"]
	if type == TYPE_BOOL:
		return _case_a_cocher(nom, bool(valeur))
	match hint:
		PROPERTY_HINT_ENUM:
			return _liste_de_choix(nom, propriete, valeur)
		PROPERTY_HINT_RANGE:
			return _nombre(nom, type, valeur, str(propriete["hint_string"]))
		PROPERTY_HINT_MULTILINE_TEXT:
			return _texte_long(nom, str(valeur))
		PROPERTY_HINT_FILE:
			return _chemin_de_fichier(nom, str(valeur), str(propriete["hint_string"]))
		PROPERTY_HINT_RESOURCE_TYPE:
			return _bouton_reference(nom, valeur, str(propriete["class_name"]))
		PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING:
			return _tableau(nom, valeur, str(propriete["hint_string"]))
		_:
			pass
	match type:
		TYPE_STRING, TYPE_STRING_NAME:
			return _texte(nom, str(valeur))
		TYPE_INT:
			return _nombre(nom, type, valeur, "")
		TYPE_FLOAT:
			return _nombre(nom, type, valeur, "")
		TYPE_COLOR:
			return _couleur(nom, valeur)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return _vecteur(nom, 2, type, valeur)
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return _vecteur(nom, 3, type, valeur)
		TYPE_OBJECT:
			if not str(propriete["class_name"]).is_empty():
				return _bouton_reference(nom, valeur, str(propriete["class_name"]))
			return _lecture_seule("objet non modifiable ici")
		TYPE_ARRAY:
			return _tableau(nom, valeur, "")
		TYPE_DICTIONARY:
			return _lecture_seule("%d entrées" % (valeur as Dictionary).size() if valeur is Dictionary else "—")
		_:
			return _lecture_seule(type_string(type))


func _case_a_cocher(nom: String, valeur: bool) -> CheckBox:
	var case := CheckBox.new()
	case.button_pressed = valeur
	case.toggled.connect(func(actif: bool) -> void: ecrire(nom, actif))
	return case


func _texte(nom: String, valeur: String) -> LineEdit:
	var champ := LineEdit.new()
	champ.text = valeur
	champ.text_changed.connect(func(texte: String) -> void: ecrire(nom, texte))
	return champ


func _texte_long(nom: String, valeur: String) -> TextEdit:
	var champ := TextEdit.new()
	champ.text = valeur
	champ.custom_minimum_size = Vector2(0, 76)
	champ.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	champ.text_changed.connect(func() -> void: ecrire(nom, champ.text))
	return champ


## UN CHEMIN DE FICHIER DU PROJET (le champ `ecran` d'un site, par exemple) : le texte à la main, ou le choix dans le
## projet. ⚠️ Le filtre vient du `hint_string` de la fiche (« *.tscn ») et n'est pas inventé ici.
func _chemin_de_fichier(nom: String, valeur: String, filtre: String) -> Control:
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	var champ := LineEdit.new()
	champ.text = valeur
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ.text_changed.connect(func(texte: String) -> void: ecrire(nom, texte))
	boite.add_child(champ)
	var parcourir := Button.new()
	parcourir.text = "…"
	parcourir.tooltip_text = "Choisir un fichier du projet"
	parcourir.pressed.connect(_ouvrir_le_fichier.bind(nom, filtre, champ))
	boite.add_child(parcourir)
	return boite


func _ouvrir_le_fichier(nom: String, filtre: String, champ: LineEdit) -> void:
	var dialogue := FileDialog.new()
	dialogue.access = FileDialog.ACCESS_RESOURCES
	dialogue.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	if not filtre.is_empty():
		dialogue.filters = PackedStringArray([filtre])
	dialogue.file_selected.connect(
		func(chemin: String) -> void:
			champ.text = chemin
			ecrire(nom, chemin)
	)
	add_child(dialogue)
	dialogue.popup_centered_ratio(0.7)


func _nombre(nom: String, type: int, valeur: Variant, plage: String) -> SpinBox:
	var champ := SpinBox.new()
	var est_entier: bool = type == TYPE_INT
	champ.step = 1.0 if est_entier else 0.05
	champ.min_value = -1000000.0
	champ.max_value = 1000000.0
	if not plage.is_empty():
		var bornes := plage.split(",")
		if bornes.size() >= 1 and bornes[0].is_valid_float():
			champ.min_value = bornes[0].to_float()
		if bornes.size() >= 2 and bornes[1].is_valid_float():
			champ.max_value = bornes[1].to_float()
		if bornes.size() >= 3 and bornes[2].is_valid_float() and bornes[2].to_float() > 0.0:
			champ.step = bornes[2].to_float()
	# ⚠️ ON DIT LE TYPE À CHAQUE FOIS (plutôt qu'un `? :` qui mélange un entier et un décimal, ce que Godot signale) : une
	# valeur entière posée dans un `SpinBox` doit en ressortir entière, sinon un `2` devient `2.0` dans la fiche.
	if valeur == null:
		champ.value = 0.0
	elif est_entier:
		champ.value = float(int(valeur))
	else:
		champ.value = float(valeur)
	champ.value_changed.connect(
		func(nouvelle: float) -> void:
			if est_entier:
				ecrire(nom, int(nouvelle))
			else:
				ecrire(nom, nouvelle)
	)
	return champ


func _couleur(nom: String, valeur: Variant) -> ColorPickerButton:
	var champ := ColorPickerButton.new()
	champ.color = valeur as Color if valeur is Color else Color.WHITE
	champ.custom_minimum_size = Vector2(64, 28)
	champ.color_changed.connect(func(nouvelle: Color) -> void: ecrire(nom, nouvelle))
	return champ


func _vecteur(nom: String, dimensions: int, type: int, valeur: Variant) -> Control:
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	var composantes: Array[float] = []
	for i in range(dimensions):
		composantes.append(float(valeur[i]) if valeur != null else 0.0)
	for i in range(dimensions):
		var champ := SpinBox.new()
		champ.min_value = -100000.0
		champ.max_value = 100000.0
		champ.step = 1.0
		champ.value = composantes[i]
		champ.custom_minimum_size = Vector2(110, 0)
		champ.value_changed.connect(_changer_une_composante.bind(nom, type, i))
		boite.add_child(champ)
	return boite


## ⚠️ UN VECTEUR SE RECONSTRUIT ENTIER : on relit la valeur courante et on remplace la seule composante touchée, puis on
## réécrit le vecteur complet (poser un `float` à la place d'un `Vector2i` ferait échouer l'écriture).
func _changer_une_composante(nouvelle: float, nom: String, type: int, index: int) -> void:
	var actuel: Variant = _ressource.get(nom)
	var valeurs: Array[float] = []
	for i in range(2 if type == TYPE_VECTOR2 or type == TYPE_VECTOR2I else 3):
		valeurs.append(float(actuel[i]) if actuel != null else 0.0)
	valeurs[index] = nouvelle
	if type == TYPE_VECTOR2I:
		ecrire(nom, Vector2i(int(valeurs[0]), int(valeurs[1])))
	elif type == TYPE_VECTOR3I:
		ecrire(nom, Vector3i(int(valeurs[0]), int(valeurs[1]), int(valeurs[2])))
	elif type == TYPE_VECTOR2:
		ecrire(nom, Vector2(valeurs[0], valeurs[1]))
	else:
		ecrire(nom, Vector3(valeurs[0], valeurs[1], valeurs[2]))


func _lecture_seule(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_color_override("font_color", Color(0.62, 0.64, 0.72))
	return etiquette


## ==============================================================================
## LES LISTES DE CHOIX (les énumérations)
## ==============================================================================

## UNE ÉNUMÉRATION SE LIT DANS SON `hint_string`, ET ELLE A DEUX FORMES :
##   • « Aucune,Rouge,Brun » — des noms seuls ; la valeur rangée est alors soit l'INDEX (un entier), soit le NOM (une
##     chaîne, quand le champ est un String — c'est le cas des catégories d'arme du SRPG) ;
##   • « Town:0,Donjon:1 » ou « Arme:0,Armure:1 » — un nom ET sa valeur, ce que Godot écrit pour les énumérations.
## ⚠️⚠️ ET SI LA VALEUR ACTUELLE N'EST PAS DANS LA LISTE, ON L'AJOUTE AU MENU plutôt que de la remplacer : ouvrir une fiche
## ne doit JAMAIS réécrire une donnée (une catégorie vidée à la main, une valeur ajoutée au catalogue après coup).
func _liste_de_choix(nom: String, propriete: Dictionary, valeur: Variant) -> OptionButton:
	var menu := OptionButton.new()
	var choix := _choix(str(propriete["hint_string"]))
	var rang_actuel: int = -1
	for i in range(choix.size()):
		menu.add_item(str(choix[i]["libelle"]))
		menu.set_item_metadata(i, choix[i]["valeur"])
		menu.set_item_tooltip(i, str(choix[i]["libelle"]))
		if _memes(choix[i]["valeur"], valeur):
			rang_actuel = i
	if rang_actuel < 0:
		menu.add_item("(valeur actuelle : %s)" % str(valeur))
		menu.set_item_metadata(menu.item_count - 1, valeur)
		rang_actuel = menu.item_count - 1
	menu.selected = rang_actuel
	menu.item_selected.connect(
		func(index: int) -> void: ecrire(nom, menu.get_item_metadata(index))
	)
	return menu


## Les choix d'une énumération, dans l'ordre, avec leur libellé et la valeur qu'ils rangent.
##
## ⚠️ `en_texte` DÉCIDE DE CE QUI SE RANGE, et c'est toute la différence entre les deux familles de listes : un
## énuméré d'ENTIERS range le RANG de chaque mot (sa valeur), tandis qu'une liste de MOTS (`Array[String]` avec un
## `@export_enum`) range le mot lui-même — c'est elle que le jeu relit (`DefinitionClasse.armes_maitrisees`).
func _choix(indices: String, en_texte: bool = false) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var parties := indices.split(",", false)
	for i in range(parties.size()):
		var partie := parties[i]
		# ⚠️ PAS DE VARIABLE NOMMÉE « position » ICI : c'est une propriété de `Control`, et la masquer fait taire Godot
		# d'un avertissement à chaque exécution de l'écran.
		var rang := partie.rfind(":")
		if rang > 0:
			var valeur_txt := partie.substr(rang + 1)
			if valeur_txt.is_valid_int():
				liste.append({"libelle": partie.substr(0, rang), "valeur": valeur_txt.to_int()})
				continue
		var rangee: Variant = partie if en_texte else i
		liste.append({"libelle": partie, "valeur": rangee})
	return liste


func _memes(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == b
	if typeof(a) == typeof(b):
		return a == b
	# ⚠️ Un entier rangé et une valeur écrite en texte sont la même chose aux yeux du jeu (voir `Statut.categorie`).
	return str(a) == str(b)


## ==============================================================================
## LES RÉFÉRENCES (le gain le plus visible : choisir par son NOM, sans glisser un fichier)
## ==============================================================================

func _bouton_reference(nom: String, valeur: Variant, classe: String) -> Button:
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.text = _libelle_de(valeur)
	bouton.tooltip_text = "Choisir une ressource de type %s" % classe
	bouton.pressed.connect(_ouvrir_le_choix.bind(nom, classe, bouton))
	return bouton


## ⚠️⚠️ ON MONTRE LE CHEMIN COURT, COMME L'ÉCRAN LE FAIT DANS SA LISTE (« Shops/cendregarde_marchand », et non
## « res://Resources/Shops/cendregarde_marchand.tres ») : une liste de dix boutiques doit se lire d'un coup d'œil.
func _libelle_de(valeur: Variant) -> String:
	if valeur == null:
		return "— aucun —"
	if valeur is Resource:
		var chemin: String = (valeur as Resource).resource_path
		if not chemin.is_empty():
			return chemin.trim_prefix("res://Resources/").trim_prefix("res://").trim_suffix(".tres")
		return "%s (sans fichier)" % (valeur as Resource).get_class()
	return str(valeur)


func _ouvrir_le_choix(nom: String, classe: String, bouton: Button) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	var chemins := _candidats_pour(classe)
	menu.add_item("— aucun —", 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item("(aucune ressource de ce type dans la table)", -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(_choisir.bind(nom, chemins, menu))
	menu.position = bouton.global_position + Vector2(0, bouton.size.y)
	menu.popup()


func _choisir(identifiant: int, nom: String, chemins: Array[String], menu: PopupMenu) -> void:
	menu.queue_free()
	if identifiant == 0:
		ecrire(nom, null)
		return
	if identifiant > 0 and identifiant <= chemins.size():
		var charge: Resource = load(chemins[identifiant - 1]) as Resource
		if charge != null:
			ecrire(nom, charge)


## LES CANDIDATS D'UNE CLASSE : tous les `.tres` de tous les dossiers que la table lui connaît, balayés une fois puis
## gardés. ⚠️ Un type que la table ne connaît pas (une texture, une scène) n'a pas de dossier : la liste est vide, et on
## le DIT à l'écran plutôt que de faire semblant.
func _candidats_pour(classe: String) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves: Array[String] = CatalogueDeDonnees.fichiers(CatalogueDeDonnees.dossiers_pour(classe))
	_candidats[classe] = trouves
	return trouves


## ==============================================================================
## LES TABLEAUX
## ==============================================================================

## ⚠️⚠️ TROIS SORTS POUR UN TABLEAU, SELON CE QU'IL CONTIENT :
##   • des RÉFÉRENCES (des `.tres`) — le cas qu'on venait chercher : la liste des boutiques d'un lieu, le stock d'une
##     boutique. Chaque ligne se remplace par le choix d'une autre ressource, et se retire ;
##   • des VALEURS D'ÉNUMÉRATION (les classes autorisées d'un objet, les types rachetés d'une boutique) — une case à
##     cocher par valeur possible, ce qui évite d'écrire « 0, 2, 4 » à la main ;
##   • des valeurs SIMPLES (des textes, des nombres) — une ligne par valeur, dans un champ de texte.
## Le reste (tableaux de dictionnaires, tableaux d'objets sans classe) s'affiche en LECTURE SEULE avec son compte.
## ⚠️⚠️ LES TABLEAUX SONT ANNONCÉS PAR `PROPERTY_HINT_TYPE_STRING` (23), ET NON PAR `PROPERTY_HINT_ARRAY_TYPE` (31) —
## mesuré le 24 déc. 2026, parce que la liste des propriétés les donnait d'abord en TEXTE BRUT : « res://…/boutique.tres
## <Resource#-9223…> ». `ARRAY_TYPE` est le drapeau d'une ANNOTATION (`@export`), pas celui qu'une fiche rapportée porte ;
## les deux sont acceptés ici, mais c'est le 23 qui arrive vraiment.
## ⚠️⚠️ `hint_string` D'UN TABLEAU EST « type_élément/type_contrainte:classe » (« 24/17:FicheBoutique » = une liste
## d'objets, contraints à une ressource de classe FicheBoutique ; « 2/2:Arme:0,… » = une liste d'entiers, avec les
## libellés d'une énumération). Le type du PREMIER nombre décide de tout.
func _tableau(nom: String, valeur: Variant, indices: String) -> Control:
	if valeur == null or not (valeur is Array):
		return _lecture_seule("—")
	var tableau := valeur as Array
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	_listes[nom] = boite
	var sous_type: int = TYPE_NIL if indices.is_empty() else _sous_type(indices)
	# ⚠️⚠️ LE TYPE EST DÉCLARÉ À LA MAIN, ET C'EST NÉCESSAIRE : un `var choix := … if condition else []` fait inférer le
	# type de la PREMIÈRE branche (`Array[Dictionary]`) et la seconde (`[]`, une `Array` nue) le fait échouer à
	# l'exécution — la fabrication du formulaire s'arrêtait là, et tous les champs suivants manquaient à l'appel.
	var choix: Array[Dictionary] = []
	# ⭐⭐⭐⭐ UNE ÉNUMÉRATION SE PROPOSE AUSSI SUR UNE CHAÎNE (25 déc. 2026). `@export_enum` posé sur un `Array[String]`
	# annonce ses mots dans le `hint_string` du tableau — « 4/2:épée,hache,masse,… » —, et la valeur à ranger est alors LE
	# MOT, pas son rang. C'est le cas de `DefinitionClasse.armes_maitrisees` (les familles d'armes qu'une classe sait
	# manier), que l'auteur cochait jusqu'ici dans un champ de texte libre alors qu'un menu peut les proposer.
	# ⚠️⚠️ LE RISQUE DE SE TROMPER DE VALEUR EST RÉEL : `_choix` rend le RANG pour les énumérés d'entiers, et le ranger
	# dans une liste de chaînes ne planterait pas — la classe ne maîtriserait simplement plus jamais rien. D'où le second
	# paramètre, et l'essai qui coche pour de vrai.
	if sous_type == TYPE_STRING and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices), true)
		# ⭐⭐⭐⭐⭐ LES DEUX MOITIÉS DU MENU (25 déc. 2026) : les mots sont DÉJÀ tous là — c'est la FICHE qui complète son
		# `hint_string` avec les états du catalogue, et l'inspecteur de Godot lit le même. Il ne reste donc à l'écran
		# qu'à SÉPARER ce qui vient du code de ce qui vient des données.
		_separer_les_deux_moities(choix)
	elif sous_type == TYPE_INT and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices))
	if sous_type == TYPE_OBJECT:
		_remplir_les_references(boite, tableau, nom)
	elif not choix.is_empty():
		_remplir_les_choix(boite, tableau, nom, choix)
	elif sous_type == TYPE_DICTIONARY or sous_type == TYPE_ARRAY or sous_type == TYPE_OBJECT:
		boite.add_child(_lecture_seule("%d entrées — à régler dans l'inspecteur de Godot" % tableau.size()))
	else:
		_remplir_les_valeurs(boite, tableau, nom, sous_type)
	return boite


func _remplir_les_references(boite: VBoxContainer, tableau: Array, nom: String) -> void:
	if tableau.is_empty():
		boite.add_child(_lecture_seule("— aucune —"))
	for i in range(tableau.size()):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.text = _libelle_de(tableau[i])
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.tooltip_text = "Choisir une autre ressource de ce type"
		bouton.pressed.connect(_remplacer_depuis_un_choix.bind(nom, i))
		ligne.add_child(bouton)
		var retirer := Button.new()
		retirer.text = "✕"
		retirer.tooltip_text = "Retirer cette entrée de la liste"
		retirer.pressed.connect(func() -> void: retirer_de(nom, i))
		ligne.add_child(retirer)
		boite.add_child(ligne)
	var ajouter := Button.new()
	ajouter.text = "＋ Ajouter une entrée"
	ajouter.pressed.connect(_ajouter_depuis_un_choix.bind(nom))
	boite.add_child(ajouter)


## ⭐⭐⭐⭐⭐ LE TITRE QUI SÉPARE LES DEUX MOITIÉS D'UN MENU (25 déc. 2026). Soixante cases d'affilée ne se lisent pas : le
## titre se pose donc devant le premier mot qui NE VIENT PAS DU CODE — c'est-à-dire juste après `GameConstants.
## TYPES_D_EFFET`, dont le compte est connu.
##
## ⚠️⚠️ CE QUI REND CECI POSSIBLE EST L'ORDRE DE `Statuts.get_vocabulaire_des_types_d_effet` : les mots du moteur
## d'abord (dans l'ordre de la constante), puis ceux du catalogue. `Tests/test_types_d_effet.gd` le vérifie — sans quoi
## le titre se poserait au mauvais endroit, au milieu des types de dégâts.
##
## ⭐⭐⭐⭐⭐ ET LE CHAMP SE RECONNAÎT TOUT SEUL, SUR CE QU'IL PROPOSE (25 déc. 2026 — remarque de l'auteur, devant le
## nombre de recopies à tenir : « ça ferait deux listes de plus à maintenir et éprouver dans le test »). Un menu a deux
## moitiés QUAND IL COMMENCE PAR LES MOTS DU MOTEUR, dans l'ordre de `GameConstants.TYPES_D_EFFET` : c'est le cas des
## CINQ champs qui parlent cette langue (les `types` d'une capacité et d'un effet, les `types_sauvegarde` d'une classe,
## d'une race et d'un objet), et d'aucun autre — les familles d'armes, elles, commencent par « épée ».
##
## ⚠️⚠️ ON NE TIENT DONC AUCUNE LISTE DE NOMS DE CHAMPS : un champ de plus qui parlera cette langue aura son titre tout
## seul, et RENOMMER un champ ne le fera pas disparaître de l'écran.
##
## ⭐ Et un mot HORS MENU, ajouté après par `_remplir_les_choix` (une fiche qui cite un état disparu), n'est pas marqué :
## le titre ne bouge pas de place.
func _separer_les_deux_moities(choix: Array[Dictionary]) -> void:
	# ⚠️ LE COMPTE SE LIT SUR LA CONSTANTE, jamais écrit en clair : c'est elle qui décide où finit le code.
	var du_code := GameConstants.TYPES_D_EFFET.size()
	if choix.size() <= du_code:
		return
	for i in range(du_code):
		if not _memes(choix[i]["valeur"], GameConstants.TYPES_D_EFFET[i]):
			return
	choix[du_code]["bloc"] = TITRE_DES_MOTS_DU_CATALOGUE


func _remplir_les_choix(boite: VBoxContainer, tableau: Array, nom: String, choix: Array[Dictionary]) -> void:
	# ⚠️ LES CHOIX PEUVENT VENIR DE DEUX MOITIÉS (le moteur, puis le catalogue) : un dictionnaire qui porte un `bloc`
	# annonce le titre à poser AVANT ses cases, et le titre n'apparaît qu'une fois, au premier d'entre eux.
	var bloc_courant := ""
	for i in range(choix.size()):
		var bloc := str(choix[i].get("bloc", ""))
		if bloc != bloc_courant:
			bloc_courant = bloc
			if not bloc.is_empty():
				boite.add_child(_titre_du_bloc(bloc))
		_ajouter_une_case(boite, nom, str(choix[i]["libelle"]), choix[i]["valeur"], tableau.has(choix[i]["valeur"]))
	# ⚠️⚠️ ET TOUT CE QUE LA LISTE NE CONNAÎT PAS SE MONTRE AUSSI, COCHÉ (25 déc. 2026). C'est la règle déjà écrite pour
	# les choix d'une valeur simple (« si la valeur actuelle n'est pas dans la liste, on l'AJOUTE au menu plutôt que de la
	# remplacer »), et ici elle est vitale : AUCUNE liste n'est fermée. Depuis que le catalogue complète le menu des
	# `types`, ce qui reste dehors est un mot qu'une fiche PORTE ENCORE alors qu'il a quitté le catalogue (un état
	# renommé ou retiré, une valeur d'une autre version) — et c'est justement celui que l'auteur doit voir : sans cette
	# ligne, ouvrir la fiche CACHERAIT ce mot, l'auteur croirait l'avoir perdu, et un formulaire qui ne montre pas ce
	# qu'il enregistre est pire qu'un champ libre.
	for valeur in tableau:
		var connue := false
		for i in range(choix.size()):
			if _memes(choix[i]["valeur"], valeur):
				connue = true
				break
		if not connue:
			_ajouter_une_case(boite, nom, str(valeur), valeur, true)


## UNE CASE À COCHER, avec ce qu'elle écrit : c'est le seul geste de ces listes, et il est ici pour les deux familles
## de cases (celles du menu, et celles des mots hors menu).
func _ajouter_une_case(boite: VBoxContainer, nom: String, libelle: String, valeur: Variant, cochee: bool) -> void:
	var case := CheckBox.new()
	case.text = libelle
	case.button_pressed = cochee
	case.toggled.connect(
		func(actif: bool) -> void: cocher_dans(nom, valeur, actif)
	)
	boite.add_child(case)


## LE TITRE D'UNE MOITIÉ DU MENU (les mots qui viennent des DONNÉES). ⚠️ Il est grisé pour se lire comme une SÉPARATION et
## non comme un mot à cocher, et son infobulle dit d'où il vient : sans cela, l'auteur verrait deux fois « poison » dans
## un menu déroulant de soixante cases sans comprendre pourquoi.
func _titre_du_bloc(texte: String) -> Label:
	var titre := Label.new()
	titre.text = texte
	titre.modulate = Color(1, 1, 1, 0.65)
	titre.tooltip_text = "Ces mots viennent des DONNÉES du catalogue (Resources/Statuts) : ils s'écrivent dans le même "
	titre.tooltip_text += "champ, et un état nouveau apparaît ici tout seul."
	return titre


func _remplir_les_valeurs(boite: VBoxContainer, tableau: Array, nom: String, sous_type: int) -> void:
	var champ := TextEdit.new()
	var lignes: Array[String] = []
	for element in tableau:
		lignes.append(str(element))
	champ.text = "\n".join(lignes)
	champ.custom_minimum_size = Vector2(0, 24 + 20 * clampi(tableau.size(), 2, 8))
	champ.wrap_mode = TextEdit.LINE_WRAPPING_NONE
	champ.tooltip_text = "Une valeur par ligne"
	champ.text_changed.connect(_ecrire_les_valeurs.bind(nom, sous_type, champ))
	boite.add_child(champ)


func _ecrire_les_valeurs(nom: String, sous_type: int, champ: TextEdit) -> void:
	var valeurs: Array = []
	for ligne in champ.text.split("\n"):
		var texte := ligne.strip_edges()
		if texte.is_empty():
			continue
		if sous_type == TYPE_INT and texte.is_valid_int():
			valeurs.append(texte.to_int())
		elif sous_type == TYPE_FLOAT and texte.is_valid_float():
			valeurs.append(texte.to_float())
		else:
			valeurs.append(texte)
	ecrire(nom, valeurs)


func _ajouter_depuis_un_choix(nom: String) -> void:
	var classe: String = _classe_du_champ(nom)
	var chemins := _candidats_pour(classe)
	_choisir_pour_une_liste(nom, chemins, -1, classe)


func _remplacer_depuis_un_choix(nom: String, index: int) -> void:
	var classe: String = _classe_du_champ(nom)
	var chemins := _candidats_pour(classe)
	_choisir_pour_une_liste(nom, chemins, index, classe)


func _choisir_pour_une_liste(nom: String, chemins: Array[String], index: int, classe: String) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i)
	if chemins.is_empty():
		menu.add_item("(aucune ressource de type %s dans la table)" % classe, -1)
		menu.set_item_disabled(0, true)
	menu.id_pressed.connect(_prendre_pour_la_liste.bind(nom, chemins, index, menu))
	menu.popup()
	menu.position = get_global_mouse_position()


func _prendre_pour_la_liste(identifiant: int, nom: String, chemins: Array[String], index: int, menu: PopupMenu) -> void:
	menu.queue_free()
	if identifiant < 0 or identifiant >= chemins.size():
		return
	var charge: Resource = load(chemins[identifiant]) as Resource
	if charge == null:
		return
	if index < 0:
		ajouter_dans(nom, charge)
	else:
		remplacer_dans(nom, index, charge)


## LA CLASSE ATTENDUE PAR LE TABLEAU D'UN CHAMP, relue sur la propriété : c'est elle qui décide quels candidats proposer.
func _classe_du_champ(nom: String) -> String:
	for propriete in _ressource.get_property_list():
		if str(propriete["name"]) == nom:
			return _classe_du_tableau(str(propriete["hint_string"]))
	return ""


func _tableau_de(propriete: String) -> Array:
	if _ressource == null:
		return []
	var valeur: Variant = _ressource.get(propriete)
	return valeur as Array if valeur is Array else []


## LA LISTE D'UN TABLEAU SE REBÂTIT APRÈS CHAQUE CHANGEMENT : c'est le prix pour que la ligne ajoutée apparaisse tout de
## suite, et pour que le retrait ne laisse pas une ligne morte à l'écran.
func _rebatir_la_liste(propriete: String) -> void:
	var boite: Variant = _listes.get(propriete, null)
	if boite == null or not (boite is VBoxContainer):
		return
	var conteneur := boite as VBoxContainer
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()
	var valeur: Variant = _ressource.get(propriete)
	if valeur is Array:
		# On repasse par le constructeur de tableaux : la même règle décide, une seule fois, comment montrer ce tableau.
		var neuf := _tableau(propriete, valeur, _indices_de(propriete))
		for enfant in neuf.get_children():
			neuf.remove_child(enfant)
			conteneur.add_child(enfant)
		neuf.queue_free()


func _indices_de(propriete: String) -> String:
	for info in _ressource.get_property_list():
		if str(info["name"]) == propriete:
			return str(info["hint_string"])
	return ""


## ==============================================================================
## LA LECTURE DE LA TABLE D'INDICES (`hint_string` D'UN TABLEAU)
## ==============================================================================

## Le type des éléments d'un tableau : « 24/17:FicheBoutique » → 24 (un objet), « 2/2:Arme:0,… » → 2 (un entier),
## « 4: » → 4 (une chaîne). ⚠️ Le nombre qui suit la barre oblique n'est pas le type des éléments mais celui de la
## CONTRAINTE (une ressource) — ce qui compte ici, c'est celui d'AVANT.
func _sous_type(indices: String) -> int:
	if indices.is_empty():
		return TYPE_NIL
	var avant := indices.split(":")[0]
	var morceaux := avant.split("/")
	var premier := morceaux[0]
	return premier.to_int() if premier.is_valid_int() else TYPE_NIL


## Ce qui suit les deux-points : le nom d'une classe pour un objet, les libellés d'une énumération pour un entier.
func _noms_du_sous_type(indices: String) -> String:
	var rang := indices.find(":")
	return "" if rang < 0 else indices.substr(rang + 1)


func _classe_du_tableau(indices: String) -> String:
	if _sous_type(indices) != TYPE_OBJECT:
		return ""
	return _noms_du_sous_type(indices)


## ==============================================================================
## LES PHRASES FRANÇAISES DES CHAMPS (`##` JUSTE AU-DESSUS DE LA DÉCLARATION, LUES DANS LE SCRIPT)
## ==============================================================================

## ⚠️⚠️ ON LIT LA SOURCE DU SCRIPT, ET SEULEMENT SES LIGNES DE PREMIÈRE COLONNE : c'est ce qui distingue un champ exporté
## (`@export var nom: String`) d'une variable locale du même nom, ou d'un commentaire écrit dans une fonction. Les
## déclarations des fiches sont toutes en colonne zéro — y compris quand l'annotation s'étale sur plusieurs lignes, car
## c'est la ligne du `var` qu'on cherche.
##
## ⚠️ ET LE MOTIF COUVRE LES DEUX FORMES DE DÉCLARATION, parce que les deux existent dans le projet : le `var nom` nu et
## le très courant `@export var nom`. Un motif qui n'aurait cherché que la première (c'était le cas) ne trouvait aucune
## phrase sur les fiches, et l'infobulle restait vide partout.
func _lire_les_phrases() -> void:
	_docs.clear()
	var classe: String = ""
	if _ressource != null and _ressource.get_script() != null:
		classe = (_ressource.get_script() as Script).get_global_name()
	if classe.is_empty():
		return
	if _docs_par_classe.has(classe):
		_docs = _docs_par_classe[classe]
		return
	_docs_par_classe[classe] = _lire_un_script(_ressource.get_script() as Script)
	_docs = _docs_par_classe[classe]


func _lire_un_script(script: Script) -> Dictionary:
	var phrases: Dictionary = {}
	if script == null or script.resource_path.is_empty():
		return phrases
	var acces := FileAccess.open(script.resource_path, FileAccess.READ)
	if acces == null:
		return phrases
	var expression := RegEx.create_from_string("^(?:var|@export[^\\n]*\\bvar)\\s+([A-Za-z_][A-Za-z0-9_]*)")
	var bloc: Array[String] = []
	while not acces.eof_reached():
		var ligne := acces.get_line()
		var nue := ligne.strip_edges()
		if ligne != nue:
			bloc.clear()
			continue
		if ligne.begins_with("##"):
			bloc.append(ligne.trim_prefix("##").strip_edges())
			continue
		var resultat := expression.search(ligne)
		if resultat != null:
			var nom: String = resultat.get_string(1)
			if not phrases.has(nom) and not bloc.is_empty():
				phrases[nom] = " ".join(bloc)
		bloc.clear()
	acces.close()
	return phrases
