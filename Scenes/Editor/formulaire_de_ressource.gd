class_name FormulaireDeRessource
extends VBoxContainer

## Formulaire d'une ressource, fabriqué à partir de sa classe.
##
## `poser(ressource)` construit les champs en lisant `get_property_list()` : groupes, types, plages, listes de
## choix et références. Aucune liste de champs ici, sauf `PROPRIETES_ECARTEES` (les propriétés de `Resource`
## lui-même) : ajouter un champ à une fiche l'affiche sans toucher à ce fichier.
##
## Un dictionnaire simple se saisit en lignes « clé : valeur » — clé prise dans le menu que la fiche calcule
## (`bonus_sauvegarde_contre`…), valeur dans un champ numérique où le signe est permis. Un dictionnaire dont les
## valeurs sont des RESSOURCES (`FicheEntite.equipement` : un emplacement → un objet) se règle aussi en lignes,
## chaque valeur étant un bouton qui ouvre le choix d'un fichier de sa classe. Un type trop riche pour un champ
## s'affiche en lecture seule avec son nombre d'entrées ; l'infobulle renvoie à l'inspecteur de Godot.
##
## Une LISTE DE DICTIONNAIRES (`Array[Dictionary]` : le butin d'un monstre, le stock d'une boutique, les
## modificateurs d'un affixe…) se règle entrée par entrée : chaque entrée est un bloc « clé : valeur », ses valeurs
## se règlent selon leur type réel, et l'on ajoute une entrée sur le modèle des clés de la première. C'est ce que
## le jeu appelle partout des « entrées » ; aucune liste de noms de champs n'est tenue ici, la forme d'une entrée
## est dans ses données.
##
## L'écriture passe seulement par `ecrire()` et ses fonctions de tableau : seules portes, elles émettent
## `champ_modifie`, et c'est l'écran qui décide d'enregistrer.
##
## L'infobulle d'un champ est le `##` placé juste au-dessus de sa déclaration dans le script de la fiche, lu une
## fois par classe à la première demande (absent, on n'affiche rien).

## Émis à chaque écriture, avec le nom du champ — l'écran s'en sert pour marquer « modifié ».
signal champ_modifie(propriete: String)

## Propriétés de `Resource` lui-même et le script : pas des données du jeu, on les écarte par leur NOM
## (aucun drapeau `usage` ne les distingue).
const PROPRIETES_ECARTEES: Array[String] = [
	"script",
	"resource_path",
	"resource_name",
	"resource_local_to_scene",
	"resource_scene_unique_id",
]

## Menus qui réunissent deux moitiés : les mots du CODE (types de dégâts de `GameConstants.TYPES_D_EFFET`) et les
## DONNÉES (identifiants d'états de `Resources/Statuts`).
##
## Chaque fiche calcule son menu dans `_validate_property` depuis son catalogue (`FicheCapacite.types`,
## `EffetCapacite.types` et `.types_vises`, `DefinitionClasse.bonus_sauvegarde_contre`…) et cet écran lit le
## `hint_string` qu'elle rend — les mêmes mots et le même ordre que l'inspecteur de Godot (voir
## `MenusDeLInspecteur`). `_separer_les_deux_moities` reconnaît un menu à deux moitiés sur ce qu'il propose.

## Titre qui sépare les deux moitiés d'un menu : où finissent les mots du moteur et où commencent ceux du catalogue.
const TITRE_DES_MOTS_DU_CATALOGUE: String = "EDITEUR_FORMULAIRE_TITRE_DES_MOTS_DU_CATALOGUE"

## La largeur de la colonne des noms de champ : étroite à dessein, la valeur doit avoir la place.
const LARGEUR_DU_NOM: int = 260

## Flèches d'un groupe repliable, écrites en clair : le thème du projet ne dessine pas d'icône de développement.
const FLECHE_OUVERTE: String = "▾"
const FLECHE_REPLIEE: String = "▸"
## Le décalage des champs sous leur titre : c'est lui qui fait lire une arborescence plutôt qu'une suite de sections.
const INDENTATION: int = 18

## À partir de combien de mots une liste de cases reçoit son champ de filtre : en dessous le champ serait du bruit.
const MENU_LONG: int = 12

## Largeurs d'une ligne de dictionnaire : la clé (un menu ou un mot), le montant, un texte. Un ressort prend le
## reste de la place pour que le bloc reste à gauche et que le ✕ ne se détache pas de sa ligne.
const LARGEUR_D_UNE_CLE: int = 160
const LARGEUR_D_UN_MONTANT: int = 120
const LARGEUR_D_UN_TEXTE: int = 240

var _ressource: Resource = null
## nom de propriété → le contrôle de sa ligne.
var _controles: Dictionary = {}
## nom de propriété → le conteneur à rebâtir quand un tableau change (références, listes de choix).
var _listes: Dictionary = {}
## nom de propriété → la phrase française lue dans le script.
var _docs: Dictionary = {}
## nom de classe → les chemins candidats d'un choix de référence, mis en cache (pas de balayage du projet à
## chaque clic sur un champ).
var _candidats: Dictionary = {}
## nom de groupe → {"bouton": le titre cliquable, "contenu": les champs, "champs": combien}. Voir `_ajouter_un_titre`.
var _sections: Dictionary = {}
## OÙ LES LIGNES SE POSENT : le conteneur du groupe courant (ou celui des champs sans groupe, en tête).
var _conteneur_courant: VBoxContainer = null
## Groupe en cours de remplissage, vide tant qu'aucun titre n'a été posé : une ligne ajoutée y lit son groupe
## (et donc le compteur à faire monter).
var _groupe_courant: String = ""
## nom de groupe → ouvert ou replié. Survit au changement de fiche : replier « Bonus passifs » sur une arme le
## laisse replié sur la suivante.
var _ouverts: Dictionary = {}
## La dernière demande de « tout déplier » : elle s'applique aussi aux fiches ouvertes ENSUITE.
var _tout_ouvert: bool = false
## Les phrases d'une classe, lues une fois : nom de classe → {propriété: phrase}.
static var _docs_par_classe: Dictionary = {}


## Monter le formulaire d'une ressource. Rappeler `poser` avec la même ressource rebâtit tout : l'écran repart
## ainsi d'une fiche rechargée du disque.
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
	# Les champs hors de tout groupe se posent en tête, sans titre (cas de `Statut`) : un groupe n'est pas
	# obligatoire pour commencer à remplir.
	_conteneur_courant = VBoxContainer.new()
	add_child(_conteneur_courant)
	_groupe_courant = ""
	for propriete in _proprietes_editables():
		var usage: int = propriete["usage"]
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_SUBGROUP:
			# `_ajouter_un_titre` pose aussi `_groupe_courant`, qui décide où tombent les lignes suivantes.
			_ajouter_un_titre(str(propriete["name"]))
			continue
		_ajouter_une_ligne(propriete)
	# Un groupe sans aucun champ de données n'a rien à montrer (le groupe « Resource » de Godot n'en porte que
	# des propriétés écartées) : on le retire à la fin plutôt que d'afficher un titre qui s'ouvrirait sur du vide.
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


## Les contrôles par nom de propriété.
func controles() -> Dictionary:
	return _controles


## LA PHRASE FRANÇAISE D'UN CHAMP, telle qu'elle est écrite dans le script (vide s'il n'y en a pas).
func phrase_de(propriete: String) -> String:
	return str(_docs.get(propriete, ""))


## Les groupes repliables, par nom → {"bouton", "contenu", "champs"}.
func sections() -> Dictionary:
	return _sections


## Ouvrir ou refermer tous les groupes d'un coup. La demande est retenue dans `_tout_ouvert` : elle s'applique
## aussi aux fiches ouvertes ensuite.
func deplier_tout(ouvert: bool) -> void:
	_tout_ouvert = ouvert
	for groupe in _sections:
		var bouton: Button = _sections[groupe]["bouton"]
		if bouton.button_pressed != ouvert:
			# Poser `button_pressed` émet `toggled` : c'est `_basculer_le_groupe` qui ouvre la section et remet le
			# titre à jour, une seule porte pour l'état.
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


## Un tableau typé se modifie puis se repose : `get` rend une référence, et un tableau partagé se copie au
## premier `append` (copie à l'écriture) — sans le `set` qui suit, la ressource garderait l'ancien tableau.
##
## Ces portes passent par `_reposer_la_liste`, qui rend le type de la ressource : elles servent donc aussi les
## `PackedStringArray` (`statuts_immunises`, `statuts_soignes`, `categories_dispel`).
func ajouter_dans(propriete: String, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and not _est_une_liste(_valeur_de(propriete)):
		return
	tableau.append(element)
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


func retirer_de(propriete: String, index: int) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau.remove_at(index)
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


func remplacer_dans(propriete: String, index: int, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau[index] = element
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


## Pour les listes de choix (tableaux de valeurs d'énumération) : cocher range la valeur, décocher la retire.
## La liste n'est pas rebâtie après une coche : la case cliquée garde le curseur et l'ordre du menu n'a pas changé.
func cocher_dans(propriete: String, valeur: Variant, actif: bool) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and not _est_une_liste(_valeur_de(propriete)):
		return
	var rang: int = tableau.find(valeur)
	if actif and rang < 0:
		tableau.append(valeur)
	elif not actif and rang >= 0:
		tableau.remove_at(rang)
	_reposer_la_liste(propriete, tableau)


## Portes d'écriture d'une LISTE DE DICTIONNAIRES (`Array[Dictionary]`) : régler une valeur dans une entrée, et
## ajouter une entrée sur le modèle de la première.
##
## L'entrée touchée est recopiée puis reposée dans le tableau : modifier le dictionnaire en place changerait la
## fiche SANS passer par `ecrire()`, donc sans que l'écran sache qu'il y a à enregistrer. On ne rebâtit PAS la
## liste après un réglage de valeur (le curseur reste dans son champ) ; l'ajout, lui, la rebâtit.
func regler_dans_une_entree(propriete: String, index: int, cle: Variant, valeur: Variant) -> void:
	var tableau := _tableau_de(propriete)
	if index < 0 or index >= tableau.size() or not (tableau[index] is Dictionary):
		return
	var entree: Dictionary = (tableau[index] as Dictionary).duplicate()
	entree[cle] = valeur
	tableau[index] = entree
	_reposer_la_liste(propriete, tableau)


## Ajoute une entrée à la fin : elle reprend les CLÉS de la première, avec des valeurs neutres (0, 0.0, faux, texte
## vide, aucune ressource, liste ou table vide du même type). Rend son rang, ou -1 quand la liste n'a rien à imiter.
func ajouter_une_entree_dans(propriete: String) -> int:
	var tableau := _tableau_de(propriete)
	if tableau.is_empty() or not (tableau[0] is Dictionary):
		return -1
	var modele: Dictionary = tableau[0] as Dictionary
	var neuve: Dictionary = {}
	for cle in modele.keys():
		neuve[cle] = _valeur_neutre_d_une_entree(modele[cle])
	tableau.append(neuve)
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)
	return tableau.size() - 1


## Ce qu'une entrée neuve porte : la valeur neutre du TYPE de celle du modèle, pour que la forme de la liste soit
## respectée à la lettre (un nombre reste un nombre, une liste reste une liste — vidée, mais de son type).
func _valeur_neutre_d_une_entree(modele: Variant) -> Variant:
	if modele is Resource or modele == null:
		return null
	if modele is Array:
		var liste_vide: Array = (modele as Array).duplicate()
		liste_vide.clear()
		return liste_vide
	if modele is Dictionary:
		var table_vide: Dictionary = (modele as Dictionary).duplicate()
		table_vide.clear()
		return table_vide
	match typeof(modele):
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		_:
			return ""


## Portes d'écriture d'un dictionnaire : les trois gestes d'une entrée — la poser, la renommer, la retirer.

## Un dictionnaire se copie puis se repose : `get` rend une référence, la modifier en place changerait la
## ressource SANS passer par `ecrire()`, donc sans que l'écran sache qu'il y a à enregistrer. `_dictionnaire_de`
## rend toujours une copie.
func poser_dans(propriete: String, cle: Variant, valeur: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if dico.is_empty() and not (_valeur_de(propriete) is Dictionary):
		return
	dico[cle] = valeur
	ecrire(propriete, dico)


## Renommer une clé garde l'ordre : le dictionnaire est rebâti entrée par entrée. Un nom DÉJÀ PRIS ne remplace
## rien — retour sans rien écrire, pour ne pas écraser une entrée existante.
##
## C'est le seul des trois gestes qui rebâtit les lignes : renommer change les libellés et parfois l'ordre, alors
## qu'un montant modifié ne touche pas au curseur de son `SpinBox`.
##
## On repart d'une copie typée de la fiche, vidée puis remplie, et non d'un `{}` neuf : un dictionnaire typé
## (`Dictionary[String, int]`) refuse une `Dictionary` nue (`set()` n'écrit rien, sans erreur). `duplicate()` et
## `clear()` gardent ce type.
func renommer_dans(propriete: String, ancienne: Variant, nouvelle: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if not dico.has(ancienne) or _memes(ancienne, nouvelle) or dico.has(nouvelle):
		return
	var refait := _dictionnaire_de(propriete)
	refait.clear()
	for cle in dico.keys():
		if _memes(cle, ancienne):
			refait[nouvelle] = dico[cle]
		else:
			refait[cle] = dico[cle]
	ecrire(propriete, refait)
	_rebatir_la_liste(propriete)


func retirer_du_dictionnaire(propriete: String, cle: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if not dico.has(cle):
		return
	dico.erase(cle)
	ecrire(propriete, dico)
	_rebatir_la_liste(propriete)


## ==============================================================================
## LA FABRICATION DU FORMULAIRE
## ==============================================================================

## Les propriétés montrées, dans l'ordre de la classe : celles que l'inspecteur montre ET qui se sauvegardent.
## Les groupes sont gardés (ils deviennent des titres).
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


## Un groupe se replie comme une branche d'arborescence : tous sont repliés à l'ouverture (une `FicheItem` porte
## plus de cent champs en dix-sept groupes), l'écran montre d'abord la carte de la fiche et le nombre de champs de
## chaque groupe.
##
## Replier ne retire rien : les champs restent construits, modifiables et listés par `controles()`, seulement
## invisibles — sinon un enregistrement depuis un groupe ouvert écraserait tout ce qu'on n'a pas regardé.
func _ajouter_un_titre(groupe: String) -> void:
	var section := VBoxContainer.new()
	add_child(section)

	var bouton := Button.new()
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_AJOUTER_UN_TITRE_TIP")
	bouton.toggled.connect(_basculer_le_groupe.bind(groupe))
	section.add_child(bouton)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", INDENTATION)
	section.add_child(marge)
	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 2)
	marge.add_child(contenu)

	# L'état est relu dans `_ouverts`, pas remis à zéro : un groupe déplié sur une arme reste déplié sur la suivante.
	var ouvert: bool = bool(_ouverts.get(groupe, _tout_ouvert))
	_ouverts[groupe] = ouvert
	bouton.button_pressed = ouvert
	contenu.visible = ouvert

	_sections[groupe] = {"bouton": bouton, "contenu": contenu, "champs": 0}
	_conteneur_courant = contenu
	_groupe_courant = groupe
	_rafraichir_le_titre(groupe)


## Le titre d'un groupe : sa flèche (ouverte ou fermée) et son nombre de champs, remis à jour à chaque ligne ajoutée.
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


## L'infobulle d'un champ : la phrase française du script d'abord, puis la contrainte technique (plage, liste de
## choix, classe attendue).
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
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_VALEURS_PERMISES") % indices
		PROPERTY_HINT_ENUM:
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_CHOIX_PARMI") % indices
		PROPERTY_HINT_ENUM_SUGGESTION:
			# Menu ouvert : la liste propose, et le champ accepte le mot écrit à côté (voir `_menu_ouvert`).
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_MOT_LISTE") % indices
		PROPERTY_HINT_RESOURCE_TYPE:
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_RESSOURCE_TYPE") % classe
		PROPERTY_HINT_FILE:
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_FICHIER_PROJET") % indices
		PROPERTY_HINT_DICTIONARY_TYPE:
			return _contrainte_du_dictionnaire(indices)
		PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING:
			var sous_type: int = _sous_type(indices)
			if sous_type == TYPE_OBJECT:
				return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_TYPE_OBJECT") % _classe_du_tableau(indices)
			if sous_type == TYPE_DICTIONARY:
				return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_TYPE_DICTIONARY")
			if sous_type == TYPE_ARRAY:
				return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_TYPE_ARRAY")
			return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_TEXT_LISTE_VALEURS") % type_string(sous_type)
		_:
			pass
	if propriete["type"] == TYPE_DICTIONARY:
		return _contrainte_du_dictionnaire(indices)
	return ""


## Ce qu'un dictionnaire accepte : d'où viennent ses clés (un menu, ou sa propre écriture) et de quel genre sont
## ses montants. Quand le formulaire refuse de l'éditer, il le dit au lieu d'inventer les types.
func _contrainte_du_dictionnaire(indices: String) -> String:
	if not _type_du_dictionnaire_est_simple(indices):
		return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_DICTIONNAIRE_REGLER")
	var ou := Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_CLE_LIBRE")
	if not _cles_du_dictionnaire(indices).is_empty():
		ou = Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_EMPTY")
	elif _type_des_cles_du_dictionnaire(indices) != TYPE_STRING:
		ou = Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_TYPE_STRING")
	var type_des_valeurs := _type_des_valeurs_du_dictionnaire(indices)
	var genre := Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_LIBRE_NOMBRE")
	if type_des_valeurs == TYPE_OBJECT:
		genre = Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_TYPE_OBJECT") % _classe_des_valeurs_du_dictionnaire(indices)
	elif not _valeur_est_libre(type_des_valeurs):
		genre = Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_TYPE_NOMBRE") % type_string(type_des_valeurs)
	return Traduction.texte("EDITEUR_FORMULAIRE_CONTRAINTE_DU_DICTIONNAIRE_TEXT_DICTIONNAIRE_VALEUR") % [ou, genre]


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
		PROPERTY_HINT_ENUM_SUGGESTION:
			return _menu_ouvert(nom, propriete, valeur)
		PROPERTY_HINT_RANGE:
			return _nombre(nom, type, valeur, str(propriete["hint_string"]))
		PROPERTY_HINT_MULTILINE_TEXT:
			return _texte_long(nom, str(valeur))
		PROPERTY_HINT_FILE:
			return _chemin_de_fichier(nom, str(valeur), str(propriete["hint_string"]))
		PROPERTY_HINT_RESOURCE_TYPE:
			return _bouton_reference(nom, valeur, str(propriete["class_name"]))
		PROPERTY_HINT_DICTIONARY_TYPE:
			return _dictionnaire(nom, valeur, str(propriete["hint_string"]))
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
			return _lecture_seule(Traduction.texte("EDITEUR_FORMULAIRE_CHAMP_POUR_TEXT"))
		TYPE_ARRAY:
			return _tableau(nom, valeur, "")
		TYPE_DICTIONARY:
			return _dictionnaire(nom, valeur, "")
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


## Un chemin de fichier du projet (le champ `ecran` d'un site, par exemple) : texte à la main ou choix dans le
## projet. Le filtre vient du `hint_string` de la fiche (« *.tscn »).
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
	parcourir.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_CHEMIN_DE_FICHIER_TIP")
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
	# Le type est donné à chaque fois (un `? :` mélangerait entier et décimal) : une valeur entière doit
	# ressortir entière, sinon un `2` devient `2.0` dans la fiche.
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


## Un vecteur se reconstruit entier : on relit la valeur courante, on remplace la seule composante touchée et on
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

## Le menu ouvert : une liste qui propose et un champ libre qui accepte tout le reste, côte à côte, pour
## `PROPERTY_HINT_ENUM_SUGGESTION` (catégories de levée, caractéristique d'un jet de sauvegarde, identifiant d'état…).
##
## Les deux contrôles écrivent la même propriété : la liste à la sélection, le champ à la frappe — le dernier geste
## gagne, comme dans l'inspecteur de Godot.
func _menu_ouvert(nom: String, propriete: Dictionary, valeur: Variant) -> HBoxContainer:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	var proposition := _liste_de_choix(nom, propriete, valeur)
	proposition.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rangee.add_child(proposition)
	var libre := _texte(nom, str(valeur))
	libre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	libre.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_MENU_OUVERT_TIP")
	rangee.add_child(libre)
	return rangee

## Une énumération se lit dans son `hint_string`, sous deux formes : « Aucune,Rouge,Brun » (des noms seuls ; la
## valeur rangée est alors l'INDEX, ou le NOM quand le champ est un String) ou « Town:0,Donjon:1 » (nom ET valeur).
##
## Si la valeur actuelle n'est pas dans la liste, on l'ajoute au menu plutôt que de la remplacer : ouvrir une fiche
## ne doit pas réécrire une donnée.
func _liste_de_choix(nom: String, propriete: Dictionary, valeur: Variant) -> OptionButton:
	var menu := OptionButton.new()
	var choix := _choix(str(propriete["hint_string"]))
	# Ce qu'un choix range dépend du type du champ : `_choix` donne des RANGS aux libellés d'un menu de mots
	# (« boost,curse,drain »), justes pour un `int` mais faux pour un String, qui doit recevoir le mot lui-même
	# (catégories de levée, caractéristique d'un jet, statistiques du classeur d100, palettes).
	var en_chaine: bool = int(propriete["type"]) in [TYPE_STRING, TYPE_STRING_NAME]
	var rang_actuel: int = -1
	for i in range(choix.size()):
		# « valeur_rangee » et non « range » : ce nom est celui de la fonction native du langage.
		var valeur_rangee: Variant = str(choix[i]["libelle"]) if en_chaine else choix[i]["valeur"]
		menu.add_item(str(choix[i]["libelle"]))
		menu.set_item_metadata(i, valeur_rangee)
		menu.set_item_tooltip(i, str(choix[i]["libelle"]))
		if _memes(valeur_rangee, valeur):
			rang_actuel = i
	if rang_actuel < 0:
		menu.add_item(Traduction.texte("EDITEUR_FORMULAIRE_LISTE_DE_CHOIX_TEXT") % str(valeur))
		menu.set_item_metadata(menu.item_count - 1, valeur)
		rang_actuel = menu.item_count - 1
	menu.selected = rang_actuel
	menu.item_selected.connect(
		func(index: int) -> void: ecrire(nom, menu.get_item_metadata(index))
	)
	return menu


## Les choix d'une énumération, dans l'ordre, avec leur libellé et la valeur qu'ils rangent.
##
## `en_texte` décide de ce qui se range : un énuméré d'ENTIERS range le rang de chaque mot (sa valeur), une liste
## de MOTS (`Array[String]` avec un `@export_enum`, comme `DefinitionClasse.armes_maitrisees`) range le mot.
func _choix(indices: String, en_texte: bool = false) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var parties := indices.split(",", false)
	for i in range(parties.size()):
		var partie := parties[i]
		# Pas de variable nommée « position » ici : c'est une propriété de `Control`, la masquer déclenche un
		# avertissement à chaque exécution de l'écran.
		var rang := partie.rfind(":")
		if rang > 0:
			var valeur_txt := partie.substr(rang + 1)
			if valeur_txt.is_valid_int():
				liste.append({"libelle": partie.substr(0, rang), "valeur": valeur_txt.to_int()})
				continue
		# Écrit en deux temps, non en ternaire : les deux branches n'ont pas le même type (le MOT d'une liste de
		# chaînes, le RANG d'une énumération d'entiers), ce que ce projet traite en avertissement.
		var rangee: Variant = i
		if en_texte:
			rangee = partie
		liste.append({"libelle": partie, "valeur": rangee})
	return liste


func _memes(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == b
	if typeof(a) == typeof(b):
		return a == b
	# Un entier rangé et une valeur écrite en texte sont la même chose aux yeux du jeu (voir `Statut.categorie`).
	return str(a) == str(b)


## ==============================================================================
## LES RÉFÉRENCES (choisir une ressource par son nom, sans glisser un fichier)
## ==============================================================================

func _bouton_reference(nom: String, valeur: Variant, classe: String) -> Button:
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.text = _libelle_de(valeur)
	bouton.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_BOUTON_REFERENCE_TIP") % classe
	bouton.pressed.connect(_ouvrir_le_choix.bind(nom, classe, bouton))
	return bouton


## Libellé d'une ressource : son chemin court dans le catalogue quand elle vient d'un FICHIER
## (« Shops/cendregarde_marchand »), son nom et son identifiant quand elle est INTÉGRÉE à la fiche
## (« Aura de protection (abjurer_aura) ») — une `sub_resource` écrite dans la fiche mère n'a aucun chemin, et
## c'est le cas ordinaire du bestiaire.
func _libelle_de(valeur: Variant) -> String:
	if valeur == null:
		return Traduction.texte("COMMON_AUCUN_TIRET_TEXT")
	if valeur is Resource:
		# La variable ne s'appelle pas `ressource` : ce nom est celui de la fonction `ressource()`, le masquer
		# déclenche un avertissement, traité en erreur dans ce projet.
		var fiche := valeur as Resource
		var chemin: String = fiche.resource_path
		if not chemin.is_empty():
			return chemin.trim_prefix("res://Resources/").trim_prefix("res://").trim_suffix(".tres")
		return _libelle_d_une_ressource_integree(fiche)
	return str(valeur)


## `nom` et `id` se lisent s'ils existent ; l'`id` d'une `DefinitionClasse` est un ÉNUMÉRÉ, on ne le garde donc que
## s'il est du texte. Le suffixe « intégrée » signale que la ressource n'a pas de fichier à elle, et que la
## remplacer par une du catalogue la détacherait de la fiche. Sans nom ni id, on retombe sur sa classe.
func _libelle_d_une_ressource_integree(fiche: Resource) -> String:
	var nom := ""
	var valeur_nom: Variant = fiche.get("nom")
	if valeur_nom != null:
		nom = str(valeur_nom)
	var identifiant := ""
	var valeur_id: Variant = fiche.get("id")
	if typeof(valeur_id) == TYPE_STRING:
		identifiant = str(valeur_id)
	var libelle := nom
	if not identifiant.is_empty() and identifiant != nom:
		libelle = identifiant if libelle.is_empty() else "%s (%s)" % [libelle, identifiant]
	if libelle.is_empty():
		libelle = fiche.get_class()
	return Traduction.texte("EDITEUR_FORMULAIRE_LIBELLE_D_UNE_RESSOURCE_INTEGREE_TEXT") % libelle


## Infobulle d'une ligne de référence : le geste du bouton, et pour une ressource INTÉGRÉE ce que le geste change
## — remplacée par une du catalogue, elle quitte la fiche.
func _infobulle_d_une_reference(valeur: Variant) -> String:
	if valeur is Resource and (valeur as Resource).resource_path.is_empty():
		return (
			Traduction.texte("EDITEUR_FORMULAIRE_INFOBULLE_D_UNE_REFERENCE_TIP_RESSOURCE_INTEGREE")
		)
	return Traduction.texte("EDITEUR_FORMULAIRE_INFOBULLE_D_UNE_REFERENCE_TIP_CHOISIR_AUTRE")


func _ouvrir_le_choix(nom: String, classe: String, bouton: Button) -> void:
	# Le champ d'une RESSOURCE écrit par `ecrire` ; les autres (valeur d'un dictionnaire, d'une entrée de liste)
	# passent par `_choix_de_reference` avec leur propre porte d'écriture.
	_choix_de_reference(classe, bouton, func(valeur: Variant) -> void: ecrire(nom, valeur))


## Le menu des fichiers d'une classe : « — aucun — » puis les chemins du catalogue. Ce que l'on choisit est remis à
## la PORTE DONNÉE (une écriture directe, une entrée de dictionnaire, une entrée de liste…).
func _choix_de_reference(classe: String, bouton: Button, ecrire_valeur: Callable) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	var chemins := _candidats_pour(classe)
	menu.add_item(Traduction.texte("COMMON_AUCUN_TIRET_TEXT"), 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item(Traduction.texte("EDITEUR_FORMULAIRE_CHOIX_DE_REFERENCE_TEXT_EMPTY"), -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(_choisir.bind(chemins, menu, ecrire_valeur))
	menu.position = bouton.global_position + Vector2(0, bouton.size.y)
	menu.popup()


func _choisir(identifiant: int, chemins: Array[String], menu: PopupMenu, ecrire_valeur: Callable) -> void:
	menu.queue_free()
	if identifiant < 0:
		return
	if identifiant == 0:
		ecrire_valeur.call(null)
		return
	if identifiant <= chemins.size():
		var charge: Resource = load(chemins[identifiant - 1]) as Resource
		if charge != null:
			ecrire_valeur.call(charge)


## Les candidats d'une classe : tous les `.tres` des dossiers que la table lui connaît, balayés une fois puis
## gardés. Un type inconnu de la table (texture, scène) n'a pas de dossier : la liste est vide et l'écran le dit.
func _candidats_pour(classe: String) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves: Array[String] = CatalogueDeDonnees.fichiers(CatalogueDeDonnees.dossiers_pour(classe))
	_candidats[classe] = trouves
	return trouves


## ==============================================================================
## LES TABLEAUX
## ==============================================================================

## Trois sorts pour un tableau, selon ce qu'il contient :
##   • des RÉFÉRENCES (des `.tres`, boutiques d'un lieu, stock d'une boutique) : chaque ligne se remplace par le
##     choix d'une autre ressource, et se retire ;
##   • des VALEURS D'ÉNUMÉRATION (classes autorisées d'un objet, types rachetés d'une boutique) : une case à cocher
##     par valeur possible ;
##   • des valeurs SIMPLES (textes, nombres) : une ligne par valeur, dans un champ de texte.
## Le reste (tableaux de dictionnaires, objets sans classe) s'affiche en lecture seule avec son compte.
##
## Les tableaux arrivent par `PROPERTY_HINT_TYPE_STRING` (23) : `PROPERTY_HINT_ARRAY_TYPE` (31) est le drapeau d'une
## annotation `@export`, pas celui d'une fiche rapportée. Les deux sont acceptés ici.
##
## `hint_string` d'un tableau vaut « type_élément/type_contrainte:classe » (« 24/17:FicheBoutique » = liste
## d'objets contraints à `FicheBoutique` ; « 2/2:Arme:0,… » = liste d'entiers avec les libellés d'une
## énumération) : le type du PREMIER nombre décide de tout.
func _tableau(nom: String, valeur: Variant, indices: String) -> Control:
	if not _est_une_liste(valeur):
		return _lecture_seule("—")
	var tableau := _tableau_de(nom)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	_listes[nom] = boite
	var sous_type: int = TYPE_NIL if indices.is_empty() else _sous_type(indices)
	# Type déclaré à la main : un `var choix := … if condition else []` infère `Array[Dictionary]` depuis la
	# première branche et échoue à l'exécution sur une `Array` nue, interrompant la fabrication du formulaire.
	var choix: Array[Dictionary] = []
	# Une énumération se propose aussi sur une chaîne : `@export_enum` posé sur un `Array[String]` annonce ses mots
	# dans le `hint_string` du tableau (« 4/2:épée,hache,masse,… ») et la valeur à ranger est le MOT, pas son rang
	# — cas de `DefinitionClasse.armes_maitrisees`. Ranger le rang dans une liste de chaînes ne planterait pas, la
	# classe ne maîtriserait simplement plus rien : d'où le second paramètre de `_choix`.
	if sous_type == TYPE_STRING and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices), true)
		# Les mots sont déjà tous là : la fiche complète son `hint_string` avec les états du catalogue, comme
		# l'inspecteur de Godot. L'écran n'a plus qu'à séparer les mots du code de ceux des données.
		_separer_les_deux_moities(choix)
	elif sous_type == TYPE_INT and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices))
	if sous_type == TYPE_OBJECT:
		_remplir_les_references(boite, tableau, nom)
	elif sous_type == TYPE_DICTIONARY:
		# Une liste de dictionnaires : chaque entrée porte ses clés et ses valeurs (voir `_remplir_les_entrees`).
		_remplir_les_entrees(boite, tableau, nom)
	elif not choix.is_empty():
		_remplir_les_choix(boite, tableau, nom, choix)
	elif sous_type == TYPE_ARRAY or sous_type == TYPE_OBJECT:
		# Une liste de listes (le « bloc IA » est fabriqué par un programme, pas à la main) : rien à régler ici.
		boite.add_child(_lecture_seule(Traduction.texte("EDITEUR_FORMULAIRE_TABLEAU_TEXT_TYPE_ARRAY") % tableau.size()))
	else:
		# ⚠️ Un tableau NON TYPÉ (aucun type annoncé : « @export var attaques: Variant = [1, 1, …] ») ne dit pas ce
		# qu'il contient : c'est son PREMIER élément qui le dit. Sans cela, le champ de texte écrirait des CHAÎNES
		# dans une liste de nombres — la fiche serait cassée en silence. Et si ce premier élément n'est pas simple
		# (une liste de listes : les emplacements de sorts d'une classe), on n'y touche pas du tout.
		var genre: int = sous_type
		if genre == TYPE_NIL and not tableau.is_empty():
			genre = typeof(tableau[0])
		if genre == TYPE_NIL or _valeur_est_simple(genre):
			_remplir_les_valeurs(boite, tableau, nom, genre)
		else:
			boite.add_child(_lecture_seule(
				Traduction.texte("EDITEUR_FORMULAIRE_TABLEAU_TEXT_TYPE_ARRAY") % tableau.size()
			))
	return boite


func _remplir_les_references(boite: VBoxContainer, tableau: Array, nom: String) -> void:
	if tableau.is_empty():
		boite.add_child(_lecture_seule(Traduction.texte("COMMON_AUCUNE_TIRET_TEXT")))
	for i in range(tableau.size()):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.text = _libelle_de(tableau[i])
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.tooltip_text = _infobulle_d_une_reference(tableau[i])
		bouton.pressed.connect(_remplacer_depuis_un_choix.bind(nom, i))
		ligne.add_child(bouton)
		var retirer := Button.new()
		retirer.text = "✕"
		retirer.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_REFERENCES_TIP")
		retirer.pressed.connect(func() -> void: retirer_de(nom, i))
		ligne.add_child(retirer)
		boite.add_child(ligne)
	var ajouter := Button.new()
	ajouter.text = Traduction.texte("EDITEUR_FORMULAIRE_REFERENCES_TEXT_AJOUTER_ENTREE")
	ajouter.pressed.connect(_ajouter_depuis_un_choix.bind(nom))
	boite.add_child(ajouter)


## Pose le titre qui sépare les deux moitiés d'un menu, devant le premier mot qui ne vient pas du code — juste
## après `GameConstants.TYPES_D_EFFET`, dont le compte est connu. C'est possible parce que
## `Statuts.get_vocabulaire_des_types_d_effet` rend les mots du moteur d'abord, ceux du catalogue ensuite.
##
## Le champ se reconnaît seul, sur ce qu'il propose : un menu a deux moitiés quand il commence par les mots du
## moteur dans l'ordre de `GameConstants.TYPES_D_EFFET` (les trois champs `types` et `types_vises`, les clés des
## trois dictionnaires de `bonus_sauvegarde_contre` ; les familles d'armes, elles, commencent par « épée »).
## Aucune liste de noms de champs n'est tenue ici. Un mot hors menu ajouté ensuite par `_remplir_les_choix` n'est
## pas marqué : le titre ne bouge pas de place.
func _separer_les_deux_moities(choix: Array[Dictionary]) -> void:
	# Le compte se lit sur la constante, jamais écrit en clair : c'est elle qui décide où finit le code.
	var du_code := GameConstants.TYPES_D_EFFET.size()
	if choix.size() <= du_code:
		return
	for i in range(du_code):
		if not _memes(choix[i]["valeur"], GameConstants.TYPES_D_EFFET[i]):
			return
	choix[du_code]["bloc"] = Traduction.texte(TITRE_DES_MOTS_DU_CATALOGUE)


## Un menu long se filtre : au-delà de `MENU_LONG` cases (les `types` en comptent une soixantaine), un champ de
## filtre apparaît au-dessus. Il ne retire rien, il cache les cases qui ne contiennent pas le texte (voir
## `_filtrer_les_cases`).
func _remplir_les_choix(boite: VBoxContainer, tableau: Array, nom: String, choix: Array[Dictionary]) -> void:
	if choix.size() >= MENU_LONG:
		var filtre := LineEdit.new()
		filtre.placeholder_text = Traduction.texte("EDITEUR_FORMULAIRE_CHOIX_PLACEHOLDER") % choix.size()
		filtre.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_CHOIX_TIP_TAPE_QUELQUES")
		filtre.tooltip_text += Traduction.texte("EDITEUR_FORMULAIRE_CHOIX_TIP_NOTE")
		filtre.text_changed.connect(_filtrer_les_cases.bind(boite))
		boite.add_child(filtre)
	# Les choix peuvent venir de deux moitiés (le moteur, puis le catalogue) : un dictionnaire qui porte un `bloc`
	# annonce le titre à poser avant ses cases, posé une seule fois, au premier d'entre eux.
	var bloc_courant := ""
	for i in range(choix.size()):
		var bloc := str(choix[i].get("bloc", ""))
		if bloc != bloc_courant:
			bloc_courant = bloc
			if not bloc.is_empty():
				boite.add_child(_titre_du_bloc(bloc))
		_ajouter_une_case(boite, nom, str(choix[i]["libelle"]), choix[i]["valeur"], tableau.has(choix[i]["valeur"]))
	# Tout ce que la liste ne connaît pas se montre aussi, coché : aucune liste n'est fermée. Ce qui reste dehors
	# est un mot que la fiche porte encore alors qu'il a quitté le catalogue (état renommé ou retiré) — sans cette
	# ligne, ouvrir la fiche le cacherait, et un formulaire qui ne montre pas ce qu'il enregistre est pire qu'un
	# champ libre.
	for valeur in tableau:
		var connue := false
		for i in range(choix.size()):
			if _memes(choix[i]["valeur"], valeur):
				connue = true
				break
		if not connue:
			_ajouter_une_case(boite, nom, str(valeur), valeur, true)


## Une case à cocher, avec ce qu'elle écrit : le seul geste de ces listes, pour les cases du menu comme pour
## celles des mots hors menu.
func _ajouter_une_case(boite: VBoxContainer, nom: String, libelle: String, valeur: Variant, cochee: bool) -> void:
	var case := CheckBox.new()
	case.text = libelle
	case.button_pressed = cochee
	case.toggled.connect(
		func(actif: bool) -> void: cocher_dans(nom, valeur, actif)
	)
	boite.add_child(case)


## Le titre d'une moitié du menu (les mots qui viennent des DONNÉES). Grisé pour se lire comme une séparation et non
## comme un mot à cocher ; son infobulle dit d'où il vient.
func _titre_du_bloc(texte: String) -> Label:
	var titre := Label.new()
	titre.text = texte
	titre.modulate = Color(1, 1, 1, 0.65)
	titre.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_TITRE_DU_BLOC_TIP_MOTS_VIENNENT")
	titre.tooltip_text += Traduction.texte("EDITEUR_FORMULAIRE_TITRE_DU_BLOC_TIP_NOTE")
	return titre


## Les valeurs simples, une par ligne. `sous_type` est le genre des éléments : celui que la fiche annonce, ou celui
## du premier élément d'un tableau non typé (voir `_tableau`). C'est lui qui décide de ce que la frappe écrit.
func _remplir_les_valeurs(boite: VBoxContainer, tableau: Array, nom: String, sous_type: int) -> void:
	var champ := TextEdit.new()
	var lignes: Array[String] = []
	for element in tableau:
		lignes.append(str(element))
	champ.text = "\n".join(lignes)
	champ.custom_minimum_size = Vector2(0, 24 + 20 * clampi(tableau.size(), 2, 8))
	champ.wrap_mode = TextEdit.LINE_WRAPPING_NONE
	champ.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_VALEURS_TIP")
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
	# Par la porte des listes, et non par `ecrire` : un champ `PackedStringArray` réglé ici doit rester un
	# `PackedStringArray` (voir `_reposer_la_liste`).
	_reposer_la_liste(nom, valeurs)


## ==============================================================================
## LES LISTES D'ENTRÉES (Array[Dictionary])
## ==============================================================================
##
## Une liste de dictionnaires (le butin d'un monstre, le stock d'une boutique, les modificateurs d'un affixe…) ne
## dit pas ses clés dans la classe : c'est la DONNÉE qui les porte. Chaque entrée devient donc un bloc de lignes
## « clé : valeur », et la valeur se règle selon son TYPE RÉEL — un nombre, un texte, une case, une RESSOURCE.
## L'entrée neuve reprend les clés de la première, avec des valeurs neutres : c'est la forme de la liste qui la
## dicte, jamais une liste de noms écrite ici.
##
## ⚠️ Une liste VIDE ne dit pas quelles clés elle attend : l'écran le dit au lieu d'inventer une entrée sans clé.

func _remplir_les_entrees(boite: VBoxContainer, tableau: Array, nom: String) -> void:
	if tableau.is_empty():
		boite.add_child(_lecture_seule(Traduction.texte(
			"EDITEUR_FORMULAIRE_ENTREES_TEXT_AUCUNE_ENTREE"
		)))
		return
	for i in range(tableau.size()):
		if i > 0:
			boite.add_child(HSeparator.new())
		if not (tableau[i] is Dictionary):
			boite.add_child(_lecture_seule(str(tableau[i])))
			continue
		boite.add_child(_bloc_d_une_entree(nom, i, tableau[i] as Dictionary, tableau))
	var ajouter := Button.new()
	ajouter.text = Traduction.texte("EDITEUR_FORMULAIRE_REFERENCES_TEXT_AJOUTER_ENTREE")
	ajouter.tooltip_text = Traduction.texte(
		"EDITEUR_FORMULAIRE_ENTREES_TIP"
	)
	ajouter.pressed.connect(func() -> void: ajouter_une_entree_dans(nom))
	boite.add_child(ajouter)


## Le bloc d'UNE entrée : son titre numéroté, son ✕, et une ligne par clé.
func _bloc_d_une_entree(nom: String, index: int, entree: Dictionary, tableau: Array) -> VBoxContainer:
	var bloc := VBoxContainer.new()
	bloc.add_theme_constant_override("separation", 2)
	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 6)
	var titre := Label.new()
	titre.text = Traduction.texte("EDITEUR_FORMULAIRE_BLOC_D_UNE_ENTREE_TITLE") % (index + 1)
	titre.modulate = Color(1, 1, 1, 0.75)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entete.add_child(titre)
	var retirer := Button.new()
	retirer.text = "✕"
	retirer.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_REFERENCES_TIP")
	retirer.pressed.connect(func() -> void: retirer_de(nom, index))
	entete.add_child(retirer)
	bloc.add_child(entete)
	if entree.is_empty():
		bloc.add_child(_lecture_seule(Traduction.texte("EDITEUR_FORMULAIRE_BLOC_D_UNE_ENTREE_TIP_EMPTY")))
	for cle in entree.keys():
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		var etiquette := Label.new()
		etiquette.text = str(cle)
		etiquette.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
		ligne.add_child(etiquette)
		var valeur: Variant = entree[cle]
		var ecrire_valeur := func(neuve: Variant) -> void: regler_dans_une_entree(nom, index, cle, neuve)
		var commande: Control = null
		if valeur is Resource or valeur == null:
			# Le type attendu se lit sur la valeur, ou sur les autres entrées de la liste (une entrée neuve a des
			# valeurs vides : sans ce regard, son bouton ne saurait pas quel catalogue proposer).
			commande = _bouton_de_valeur_de_reference(valeur, _classe_pour_la_cle(tableau, cle), ecrire_valeur)
		else:
			commande = _valeur_d_une_entree(nom, cle, valeur, ecrire_valeur)
		commande.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ligne.add_child(commande)
		bloc.add_child(ligne)
	return bloc


## La classe des ressources que porte une clé, lue sur la PREMIÈRE entrée qui en a une (FicheItem pour le « item »
## d'un butin). Vide quand aucune entrée n'en porte : on ne devine pas un type.
func _classe_pour_la_cle(tableau: Array, cle: Variant) -> String:
	for element in tableau:
		if not (element is Dictionary):
			continue
		var valeur: Variant = (element as Dictionary).get(cle, null)
		if valeur is Resource:
			return _classe_d_une_valeur(valeur)
	return ""


## Le nom de classe d'une ressource : celui de son SCRIPT quand il en a un (c'est lui qui dit « FicheItem », là où
## `get_class()` répond « Resource »), sinon celui de sa classe Godot (Texture2D, SpriteFrames…).
func _classe_d_une_valeur(valeur: Variant) -> String:
	if not (valeur is Resource):
		return ""
	# « fiche » et non « ressource » : ce nom est celui de la fonction `ressource()`, le masquer est un avertissement.
	var fiche := valeur as Resource
	# « le_script » et non « script » : ce nom est celui de la propriété de tout Node, même règle.
	var le_script := fiche.get_script() as Script
	if le_script != null:
		var nom := le_script.get_global_name()
		if not nom.is_empty():
			return nom
	return fiche.get_class()


## La valeur d'une entrée est une RESSOURCE : un bouton qui l'écrit par la PORTE DONNÉE (poser dans un dictionnaire,
## régler une entrée de liste…) et qui se relit tout seul. Sans classe connue, on montre la valeur sans y toucher.
func _bouton_de_valeur_de_reference(valeur: Variant, classe: String, ecrire_valeur: Callable) -> Control:
	if classe.is_empty():
		var fixe := _lecture_seule(_libelle_de(valeur))
		fixe.tooltip_text = Traduction.texte(
			"EDITEUR_FORMULAIRE_BOUTON_DE_VALEUR_DE_REFERENCE_TIP"
		)
		return fixe
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.text = _libelle_de(valeur)
	bouton.tooltip_text = "%s\n%s" % [
		Traduction.texte("EDITEUR_FORMULAIRE_BOUTON_REFERENCE_TIP") % classe, _infobulle_d_une_reference(valeur)
	]
	bouton.pressed.connect(func() -> void:
		_choix_de_reference(classe, bouton, func(choisie: Variant) -> void:
			ecrire_valeur.call(choisie)
			bouton.text = _libelle_de(choisie)
		)
	)
	return bouton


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
		menu.add_item(Traduction.texte("EDITEUR_FORMULAIRE_POUR_UNE_LISTE_TEXT") % classe, -1)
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


## La classe attendue par le tableau d'un champ, relue sur la propriété : elle décide des candidats proposés.
func _classe_du_champ(nom: String) -> String:
	for propriete in _ressource.get_property_list():
		if str(propriete["name"]) == nom:
			return _classe_du_tableau(str(propriete["hint_string"]))
	return ""


func _tableau_de(propriete: String) -> Array:
	var valeur: Variant = _valeur_de(propriete)
	if valeur is Array:
		return valeur as Array
	if _est_une_liste(valeur):
		return Array(valeur)
	return []


## La valeur brute d'un champ dans la ressource — `null` quand il n'y a pas de ressource, jamais une exception :
## toutes les portes d'écriture commencent par là.
func _valeur_de(propriete: String) -> Variant:
	return null if _ressource == null else _ressource.get(propriete)


## Tout ce qui se conduit comme une liste : le `Array` ordinaire et les tableaux COMPACTÉS de Godot
## (`PackedStringArray`, `PackedInt32Array`, `PackedVector2Array`…), très présents dans les fiches — sans ce test,
## `statuts_immunises` s'affichait « — » et rien n'était cochable.
##
## Les types compactés se suivent dans l'énumération de Godot (`TYPE_PACKED_BYTE_ARRAY` … `TYPE_PACKED_COLOR_ARRAY`,
## sans trou entre eux) : ce test le vérifie plutôt que d'énumérer neuf noms.
func _est_une_liste(valeur: Variant) -> bool:
	var type := typeof(valeur)
	if type == TYPE_ARRAY:
		return true
	return type >= TYPE_PACKED_BYTE_ARRAY and type <= TYPE_PACKED_COLOR_ARRAY


## Repose une liste dans le type où elle a été prise : une fiche qui déclare `PackedStringArray` ne doit pas se
## retrouver avec un `Array` à l'enregistrement. Le type se relit sur la valeur actuelle de la ressource.
##
## Un tableau ordinaire se repose tel quel, sans `type_convert` : celui-ci lui ferait perdre le type de ses
## éléments (`Array[String]` deviendrait une `Array` nue).
func _reposer_la_liste(propriete: String, valeurs: Array) -> void:
	var actuel: Variant = _valeur_de(propriete)
	var type: int = typeof(actuel)
	if actuel == null or type == TYPE_ARRAY:
		ecrire(propriete, valeurs)
		return
	ecrire(propriete, type_convert(valeurs, type))


## La liste d'un tableau se rebâtit après chaque changement, pour que la ligne ajoutée apparaisse tout de suite et
## que le retrait ne laisse pas de ligne morte. Sert aussi aux dictionnaires (ajout, renommage, retrait) : le bloc
## est refabriqué par son constructeur (`_tableau` ou `_dictionnaire`) et ses enfants transplantés.
func _rebatir_la_liste(propriete: String) -> void:
	var boite: Variant = _listes.get(propriete, null)
	if boite == null or not (boite is VBoxContainer):
		return
	var conteneur := boite as VBoxContainer
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()
	var valeur: Variant = _valeur_de(propriete)
	var neuf: Control = null
	if _est_une_liste(valeur):
		neuf = _tableau(propriete, valeur, _indices_de(propriete))
	elif valeur is Dictionary:
		neuf = _dictionnaire(propriete, valeur, _indices_de(propriete))
	if neuf == null:
		return
	for enfant in neuf.get_children():
		neuf.remove_child(enfant)
		conteneur.add_child(enfant)
	# On remet la case du formulaire en place après avoir transplanté : le constructeur vient d'inscrire son bloc
	# neuf dans `_listes`, et ce bloc va être libéré. Sans cette ligne, le rebâtissage suivant (ajout puis retrait)
	# parlerait à un nœud déjà mort. Les enfants, eux, sont reparentés dans `conteneur`, qui vit avec l'écran.
	_listes[propriete] = conteneur
	neuf.queue_free()


## Cache ce qui ne contient pas le texte : seule action du filtre, qui ne retire rien — une case cachée garde sa
## coche, et l'écran montre toujours ce qu'il enregistre. Le titre des deux moitiés se cache aussi pendant qu'on
## filtre : la liste n'est plus celle du catalogue.
func _filtrer_les_cases(texte: String, boite: VBoxContainer) -> void:
	var cherche := texte.strip_edges().to_lower()
	for enfant in boite.get_children():
		if enfant is CheckBox:
			var case := enfant as CheckBox
			case.visible = cherche.is_empty() or case.text.to_lower().contains(cherche)
		elif enfant is Label:
			(enfant as Label).visible = cherche.is_empty()


## ==============================================================================
## LES DICTIONNAIRES
## ==============================================================================

## Un dictionnaire se saisit en lignes « clé : valeur » (`bonus_sauvegarde_contre` est un `Dictionary[String, int]` :
## « +2 contre le feu, -1 contre le froid »).
##
## La règle est celle des types de Godot, pas une liste de noms de champs : un dictionnaire s'édite quand son `hint`
## annonce ses types (`PROPERTY_HINT_DICTIONARY_TYPE`, ce qu'écrit `@export var d: Dictionary[String, int]`) ET
## qu'ils sont simples — clé de texte, valeur nombre, texte, booléen ou RESSOURCE de classe connue (voir
## `_type_du_dictionnaire_est_simple`). Le reste s'affiche en lecture seule avec son compte d'entrées, et l'infobulle
## dit où aller.
func _dictionnaire(nom: String, valeur: Variant, indices: String) -> Control:
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	_listes[nom] = boite
	if _type_du_dictionnaire_est_simple(indices) and valeur is Dictionary:
		_remplir_le_dictionnaire(boite, nom)
	else:
		var compte: int = (valeur as Dictionary).size() if valeur is Dictionary else 0
		boite.add_child(_lecture_seule(Traduction.texte("EDITEUR_FORMULAIRE_TABLEAU_TEXT_TYPE_ARRAY") % compte))
	return boite


## Les lignes d'un dictionnaire, relues sur la ressource : une entrée ajoutée apparaît tout de suite, une entrée
## retirée disparaît (même mécanique que les tableaux, voir `_rebatir_la_liste`).
func _remplir_le_dictionnaire(boite: VBoxContainer, nom: String) -> void:
	var dico := _dictionnaire_de(nom)
	var indices := _indices_de(nom)
	var choix := _choix(_cles_du_dictionnaire(indices), _type_des_cles_du_dictionnaire(indices) != TYPE_INT)
	if dico.is_empty():
		boite.add_child(_lecture_seule(Traduction.texte("EDITEUR_FORMULAIRE_DICTIONNAIRE_TEXT_EMPTY")))
	var type_des_valeurs := _type_des_valeurs_du_dictionnaire(indices)
	var classe_des_valeurs := _classe_des_valeurs_du_dictionnaire(indices)
	for cle in dico.keys():
		boite.add_child(_ligne_du_dictionnaire(nom, cle, dico[cle], choix, type_des_valeurs, classe_des_valeurs))
	var ajouter := Button.new()
	ajouter.text = Traduction.texte("EDITEUR_FORMULAIRE_REFERENCES_TEXT_AJOUTER_ENTREE")
	ajouter.tooltip_text = Traduction.texte(
		"EDITEUR_FORMULAIRE_DICTIONNAIRE_TIP_AJOUTE_ENTREE"
	)
	var type_de_la_cle := _type_des_cles_du_dictionnaire(indices)
	# Menu des clés épuisé, ou clé qui ne s'écrit pas ici (le NIVEAU d'une expertise est un entier, la CASE d'un
	# terrain de combat vaut `(3, 4)`) : le bouton se grise au lieu de créer une entrée au hasard qui écraserait
	# une clé existante, et l'infobulle dit où aller. On n'ajoute que ce dont on sait écrire la clé — un mot du menu,
	# ou un mot tapé.
	ajouter.disabled = (
		(not choix.is_empty() and _cle_libre(choix, dico) == null)
		or (choix.is_empty() and type_de_la_cle != TYPE_STRING)
	)
	if ajouter.disabled:
		ajouter.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_DICTIONNAIRE_TIP_SA_CLE")
	ajouter.pressed.connect(_ajouter_une_entree.bind(nom))
	boite.add_child(ajouter)


func _ligne_du_dictionnaire(
	nom: String, cle: Variant, valeur: Variant, choix: Array[Dictionary], type_des_valeurs: int, classe_des_valeurs: String
) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	ligne.add_child(_cle_du_dictionnaire(nom, cle, choix))
	ligne.add_child(_valeur_d_une_entree(nom, cle, valeur, Callable(), type_des_valeurs, classe_des_valeurs))
	var retirer := Button.new()
	retirer.text = "✕"
	retirer.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_LIGNE_DU_DICTIONNAIRE_TIP")
	retirer.pressed.connect(func() -> void: retirer_du_dictionnaire(nom, cle))
	ligne.add_child(retirer)
	# Le reste de la largeur : une ligne « clé : valeur » se lit à gauche, sous la colonne des noms de champs (voir
	# les largeurs du haut).
	var ressort := Control.new()
	ressort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ressort.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_child(ressort)
	return ligne


## La clé : un menu quand la fiche en calcule un (le vocabulaire des types, pour un bonus de sauvegarde), un champ de
## texte sinon. Une clé absente du menu reste visible et se garde, marquée « hors menu » : ouvrir une fiche ne réécrit
## jamais une donnée (même règle que pour une case hors menu, voir `_remplir_les_choix`).
##
## Seules les clés de TEXTE se renomment : la case d'un terrain de combat s'écrit `(3, 4)` et les types de dégâts sont
## des ENTIERS — les convertir écrirait une clé que la fiche refuserait. Ces clés sont montrées telles quelles et seul
## leur montant se règle.
func _cle_du_dictionnaire(nom: String, cle: Variant, choix: Array[Dictionary]) -> Control:
	if choix.is_empty():
		if typeof(cle) != TYPE_STRING:
			var fixe := Label.new()
			fixe.text = str(cle)
			fixe.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
			fixe.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_CLE_DU_DICTIONNAIRE_TIP_TYPE_STRING")
			return fixe
		var champ := LineEdit.new()
		champ.text = str(cle)
		champ.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
		champ.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_CLE_DU_DICTIONNAIRE_TIP_EMPTY")
		champ.text_submitted.connect(func(texte: String) -> void: renommer_dans(nom, cle, texte))
		# Le renommage se fait aussi en quittant le champ : taper puis cliquer ailleurs est le geste le plus courant,
		# et sans cela la clé serait perdue sans un mot.
		champ.focus_exited.connect(func() -> void:
			if champ.text != str(cle):
				renommer_dans(nom, cle, champ.text)
		)
		return champ
	var menu := OptionButton.new()
	menu.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
	var rang := -1
	for i in range(choix.size()):
		menu.add_item(str(choix[i]["libelle"]))
		menu.set_item_metadata(i, choix[i]["valeur"])
		if _memes(choix[i]["valeur"], cle):
			rang = i
	if rang < 0:
		menu.add_item(Traduction.texte("EDITEUR_FORMULAIRE_CLE_DU_DICTIONNAIRE_TEXT") % str(cle))
		menu.set_item_metadata(menu.item_count - 1, cle)
		rang = menu.item_count - 1
	menu.selected = rang
	menu.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_CLE_DU_DICTIONNAIRE_TIP_MOT_ENTREE")
	menu.item_selected.connect(func(index: int) -> void: renommer_dans(nom, cle, menu.get_item_metadata(index)))
	return menu


## La valeur d'une entrée : un nombre, un texte, un booléen ou une RESSOURCE — c'est le TYPE DE LA VALEUR ACTUELLE
## qui décide, pas le `hint` : une entrée écrite en texte depuis l'inspecteur se règle en texte, sans conversion en
## douce.
##
## `ecrire_valeur` est la PORTE D'ÉCRITURE : une entrée de dictionnaire (`poser_dans`), une entrée de liste
## (`regler_dans_une_entree`). Sans elle, la valeur va dans la propriété elle-même.
##
## `type_attendu` et `classe_attendue` viennent de la fiche quand elle les annonce (`Dictionary[int, FicheItem]`) :
## un emplacement VIDE sait alors quel catalogue proposer, ce que sa valeur `null` ne dit pas.
##
## Une valeur qui n'est ni un nombre, ni un texte, ni un booléen, ni une ressource reste en lecture seule : une TABLE
## (les sauvegardes d'une classe rangent « un montant par niveau », `(3, 4)`) éditée ici serait remplacée par du texte.
func _valeur_d_une_entree(
	nom: String, cle: Variant, valeur: Variant, ecrire_valeur: Callable = Callable(),
	type_attendu: int = TYPE_NIL, classe_attendue: String = ""
) -> Control:
	if not ecrire_valeur.is_valid():
		ecrire_valeur = func(neuve: Variant) -> void: poser_dans(nom, cle, neuve)
	if valeur is Resource or type_attendu == TYPE_OBJECT:
		var classe := classe_attendue
		if classe.is_empty():
			classe = _classe_d_une_valeur(valeur)
		return _bouton_de_valeur_de_reference(valeur, classe, ecrire_valeur)
	if not _valeur_est_simple(typeof(valeur)):
		var fixe := _lecture_seule(_compte_d_une_valeur(valeur))
		fixe.custom_minimum_size = Vector2(LARGEUR_D_UN_TEXTE, 0)
		if not (valeur is Array) and not (valeur is Dictionary):
			fixe.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_VALEUR_D_UNE_ENTREE_TIP_VALEUR_SIMPLE")
		return fixe
	match typeof(valeur):
		TYPE_INT, TYPE_FLOAT:
			var nombre := SpinBox.new()
			# Plage large et symétrique : un bonus de sauvegarde peut être un MALUS (« +2 contre le feu, -1 contre
			# le froid »).
			nombre.min_value = -1000
			nombre.max_value = 1000
			# `1.0` et non `1` : un ternaire dont les branches n'ont pas le même type déclenche un avertissement, et
			# les avertissements sont traités en erreurs dans ce projet.
			nombre.step = 1.0 if typeof(valeur) == TYPE_INT else 0.1
			nombre.custom_minimum_size = Vector2(LARGEUR_D_UN_MONTANT, 0)
			nombre.value = float(valeur)
			nombre.tooltip_text = Traduction.texte("EDITEUR_FORMULAIRE_VALEUR_D_UNE_ENTREE_TIP_MONTANT_NOMBRE")
			nombre.value_changed.connect(
				func(nouvelle: float) -> void:
					# Le type de l'entrée est relu ici : ranger un flottant dans un entier ferait basculer le type
					# du dictionnaire entier. D'où un `if` plutôt qu'un ternaire aux branches de types différents.
					if typeof(valeur) == TYPE_INT:
						ecrire_valeur.call(int(nouvelle))
					else:
						ecrire_valeur.call(nouvelle)
			)
			return nombre
		TYPE_BOOL:
			var case := CheckBox.new()
			case.button_pressed = bool(valeur)
			case.toggled.connect(func(actif: bool) -> void: ecrire_valeur.call(actif))
			return case
		_:
			var champ := LineEdit.new()
			champ.text = str(valeur)
			champ.custom_minimum_size = Vector2(LARGEUR_D_UN_TEXTE, 0)
			champ.text_changed.connect(func(texte: String) -> void: ecrire_valeur.call(texte))
			return champ


## Ce qu'une valeur qui n'est ni un nombre ni un texte laisse voir : son compte, quand c'est une liste ou une table.
func _compte_d_une_valeur(valeur: Variant) -> String:
	if valeur is Array:
		return Traduction.texte("EDITEUR_FORMULAIRE_COMPTE_D_UNE_VALEUR_TEXT_LISTE_ELEMENT") % (valeur as Array).size()
	if valeur is Dictionary:
		return Traduction.texte("EDITEUR_FORMULAIRE_COMPTE_D_UNE_VALEUR_TEXT_TABLE_ENTREE") % (valeur as Dictionary).size()
	return str(valeur)


## Ajouter une entrée : le premier mot LIBRE du menu reçoit la valeur neutre de son type, puis les lignes se
## rebâtissent (l'entrée neuve apparaît en bas, prête à régler).
func _ajouter_une_entree(nom: String) -> void:
	var indices := _indices_de(nom)
	var choix := _choix(_cles_du_dictionnaire(indices), _type_des_cles_du_dictionnaire(indices) != TYPE_INT)
	var dico := _dictionnaire_de(nom)
	var cle: Variant = _cle_libre(choix, dico)
	if not choix.is_empty() and cle == null:
		return
	dico[cle] = _valeur_neutre(_type_des_valeurs_du_dictionnaire(indices))
	ecrire(nom, dico)
	_rebatir_la_liste(nom)


## La première clé du menu qui n'est pas déjà prise — `null` quand il n'y en a plus (ou pas de menu : la clé est alors
## tapée dans le champ de texte).
##
## Elle rend la valeur du menu telle quelle, et non son texte : les clés d'un dictionnaire de types de dégâts sont des
## ENTIERS (« 3 » est Feu), et rendre la chaîne ferait écrire une clé que la fiche refuse sans un mot.
func _cle_libre(choix: Array[Dictionary], dico: Dictionary) -> Variant:
	for i in range(choix.size()):
		if not dico.has(choix[i]["valeur"]):
			return choix[i]["valeur"]
	return null


## Ce qu'une entrée neuve porte, selon le type annoncé par la fiche : zéro, texte vide, faux. Une valeur libre reçoit
## le texte vide — une formule vide vaut 0 (`Formules.valeur`).
func _valeur_neutre(type: int) -> Variant:
	match type:
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		TYPE_OBJECT:
			# Une entrée neuve n'a encore aucune ressource : « aucun », exactement comme un emplacement vide.
			return null
		_:
			return ""


## Le dictionnaire de la ressource, toujours rendu en copie : `get` rend une référence, la modifier en place
## changerait la fiche sans prévenir l'écran (voir `poser_dans`).
func _dictionnaire_de(propriete: String) -> Dictionary:
	var valeur: Variant = _valeur_de(propriete)
	if not (valeur is Dictionary):
		return {}
	return (valeur as Dictionary).duplicate()


## La moitié « clés » du `hint_string` d'un dictionnaire : « 4/2:feu,froid;2: » → « feu,froid ». C'est la PREMIÈRE des
## deux moitiés que `PROPERTY_HINT_DICTIONARY_TYPE` sépare d'un point-virgule.
func _cles_du_dictionnaire(indices: String) -> String:
	var parties := indices.split(";", false)
	if parties.is_empty():
		return ""
	return _noms_du_sous_type(parties[0])


## Le type des clés — la PREMIÈRE moitié : « 4/2:feu,froid;2: » → 4 (du texte), « 2/2:Tranchant:0,…;2: » → 2 (des
## entiers). Il décide si une entrée neuve reçoit un mot ou un rang, et sous quelle forme se lit le menu des clés.
func _type_des_cles_du_dictionnaire(indices: String) -> int:
	var parties := indices.split(";", false)
	if parties.is_empty():
		return TYPE_NIL
	return _sous_type(parties[0])


## Le type des valeurs — la SECONDE moitié : « 4/2:feu,froid;2: » → 2 (un entier). Il décide si le dictionnaire est
## éditable ici, et quelle valeur neutre une entrée neuve reçoit.
func _type_des_valeurs_du_dictionnaire(indices: String) -> int:
	var parties := indices.split(";", false)
	if parties.size() < 2:
		return TYPE_NIL
	return _sous_type(parties[1])


## La CLASSE des valeurs, quand le dictionnaire en porte (`FicheEntite.equipement` : « …;24/17:FicheItem » → FicheItem).
## C'est elle qui décide du catalogue proposé par le bouton d'une valeur vide.
func _classe_des_valeurs_du_dictionnaire(indices: String) -> String:
	var parties := indices.split(";", false)
	if parties.size() < 2:
		return ""
	return _classe_du_tableau(parties[1])


## Sait-on éditer ce dictionnaire ? Il faut que la fiche annonce ses types — les DEUX moitiés du `hint_string` — et
## que ses valeurs soient simples (nombre, texte, booléen), LIBRES, ou des RESSOURCES de classe connue. `Dictionary[String, Variant]` annonce
## « String;Variant » : les CLÉS ont leur menu, les VALEURS peuvent être un nombre, une formule, une table, et
## chaque entrée est éditée par son type réel (voir `_valeur_d_une_entree`).
##
## Un `Dictionary` NU (aucune moitié annoncée, « ») rend FAUX : personne ne sait quels types il porte. Rend FAUX
## aussi un dictionnaire dont les valeurs sont des ressources — `FicheEntite.equipement` (`[int, FicheItem]`) et ses
## deux tables de séries (`[String, SpriteFrames]`) : leurs clés se nomment dans l'inspecteur, et l'infobulle dit
## ici où aller. Restent vraiment nus les dictionnaires imbriqués de `FicheNiveau`.
func _type_du_dictionnaire_est_simple(indices: String) -> bool:
	if indices.split(";", false).size() != 2:
		return false
	var type_des_valeurs := _type_des_valeurs_du_dictionnaire(indices)
	# Une valeur RESSOURCE (`Dictionary[int, FicheItem]` : FicheEntite.equipement) s'édite aussi : chaque ligne
	# porte un bouton qui ouvre le choix des fichiers de sa classe.
	return _valeur_est_simple(type_des_valeurs) or _valeur_est_libre(type_des_valeurs) \
		or type_des_valeurs == TYPE_OBJECT


## Une valeur « libre » : la fiche n'en annonce aucun type. Godot l'écrit « Variant », ce que
## `_type_des_valeurs_du_dictionnaire` rend 0 comme pour un type inconnu : dans les deux cas on ne sait rien de la
## valeur, donc on la montre sans y toucher dès qu'elle n'est pas un simple nombre.
func _valeur_est_libre(type: int) -> bool:
	return type == TYPE_NIL


func _valeur_est_simple(type: int) -> bool:
	return type == TYPE_INT or type == TYPE_FLOAT or type == TYPE_STRING or type == TYPE_BOOL


func _indices_de(propriete: String) -> String:
	for info in _ressource.get_property_list():
		if str(info["name"]) == propriete:
			return str(info["hint_string"])
	return ""


## ==============================================================================
## LA LECTURE DE LA TABLE D'INDICES (`hint_string` D'UN TABLEAU)
## ==============================================================================

## Le type des éléments d'un tableau : « 24/17:FicheBoutique » → 24 (un objet), « 2/2:Arme:0,… » → 2 (un entier),
## « 4: » → 4 (une chaîne). Le nombre qui suit la barre oblique est celui de la CONTRAINTE (une ressource), pas
## celui des éléments : ce qui compte ici est celui d'AVANT.
##
## La lecture vit dans `MenusDeLInspecteur` : l'aide à la saisie a besoin de la même réponse pour les clés d'un
## dictionnaire, et une seule lecture n'a qu'un endroit où être corrigée.
func _sous_type(indices: String) -> int:
	return MenusDeLInspecteur.type_annonce(indices)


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

## La source du script est lue, et seulement ses lignes de première colonne : c'est ce qui distingue un champ exporté
## d'une variable locale du même nom ou d'un commentaire écrit dans une fonction. Les déclarations des fiches sont
## toutes en colonne zéro, même quand l'annotation s'étale sur plusieurs lignes (on cherche la ligne du `var`).
##
## Le motif couvre les deux formes de déclaration présentes dans le projet : `var nom` nu et `@export var nom`.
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
