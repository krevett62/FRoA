class_name MenusDeLInspecteur
extends RefCounted

## Les menus de l'inspecteur, calculés depuis leur catalogue.
##
## Ce que fait ce fichier, et rien d'autre : écrire le `hint_string` d'une propriété, c'est-à-dire la
## LISTE que l'inspecteur de Godot propose dans un menu déroulant ou en cases à cocher.
##
## Une annotation `@export_enum` ne sait pas lire une constante ni une donnée — mais une fiche le peut
## si elle est `@tool` : l'éditeur CONSTRUIT alors son instance et appelle son `_validate_property`
## avant d'afficher chaque propriété.
##
## Ces mots ne sont donc écrits nulle part ailleurs que dans leur catalogue : élargir
## `GameConstants.CATEGORIES_D20`, `CATEGORIES_SRPG`, `NOMS_DES_PALETTES` ou déposer un état dans
## `Resources/Statuts` suffit. C'est une aide à la saisie, jamais un verrou : la valeur rangée reste une
## chaîne, et un mot hors menu se range tel quel.
##
## Le jeu s'en sert aussi : `_validate_property` n'est pas réservé à l'éditeur — l'éditeur de données du
## jeu (F10) lit le même `get_property_list()` et reçoit donc ces menus lui aussi.

## « 4/2: » dit à Godot que ce sont des chaînes dans un tableau : le préfixe qu'une annotation
## `@export_enum` écrirait elle-même, et celui que lit l'éditeur de données pour en faire des cases.
const PREFIXE_D_UN_TABLEAU_DE_CHAINES: String = "4/2:"
## « 2/2: » dit que ce sont des entiers — les énumérés du moteur, comme les types de dégâts : préfixe
## d'une annotation `@export_enum` posée sur un `Array[int]`, chaque mot y portant son rang (« Feu:3 »).
const PREFIXE_D_UN_TABLEAU_D_ENTIERS: String = "2/2:"


## Complète le menu d'une propriété — à appeler depuis un `_validate_property`.
##
## Ne fait rien si la liste est vide : une source muette (un catalogue qui ne répond pas) ne doit pas
## effacer un menu.
##
## La forme dépend du type de la propriété :
##   • TABLEAU de chaînes (`Array[String]`) ou `PackedStringArray` → « 4/2:mot1,mot2 » (cases à cocher,
##     même texte pour les deux) ;
##   • CHAÎNE → `PROPERTY_HINT_ENUM_SUGGESTION` par défaut : le menu PROPOSE ses mots et le champ accepte
##     encore le sien ; `ouverte = false` rend l'ancienne forme fermée (`PROPERTY_HINT_ENUM`) ;
##   • ENTIER → une énumération ordinaire (`PROPERTY_HINT_ENUM`) : un nombre n'a pas de mot libre ;
##   • DICTIONNAIRE → la liste est celle de ses CLÉS, avec `PROPERTY_HINT_DICTIONARY_TYPE`, dont le
##     `hint_string` vaut « <type des clés>;<type des valeurs> » ;
##   • clés ENTIÈRES (les types de dégâts d'une résistance, écrits `{ 5: -50 }` dans les fiches) → les clés
##     sont NOMMÉES et portent leur rang : « 2/2:tranchant:0,perforant:1,…;<valeurs> » ; pour des clés de
##     texte, la forme ordinaire reste « 4/2:feu,froid;<valeurs> ». La forme se déduit du type des clés de
##     la propriété, jamais du nom du champ.
static func completer_le_menu(propriete: Dictionary, mots: Array, ouverte: bool = true) -> void:
	if mots.is_empty():
		return
	# Une propriété déjà entière numérote ses mots elle-même (« Feu:3 », jamais « Feu »), comme le ferait
	# une annotation `@export_enum` posée sur un entier. On ne lit donc pas son `hint_string` : sur un
	# export de type énuméré, Godot y écrit les NOMS de ses membres, que `type_annonce` ne sait pas lire.
	var en_entiers := true
	if int(propriete.get("type", TYPE_NIL)) != TYPE_INT:
		en_entiers = type_annonce(_cles_du_hint_string(str(propriete.get("hint_string", "")))) == TYPE_INT
	# Les tables du catalogue portent des clés sémantiques : l'inspecteur et l'éditeur de données
	# montrent leur texte traduit. Un mot déjà en clair (une catégorie, un identifiant) revient tel quel.
	var mots_affiches: Array = []
	for mot in mots:
		if mot is String or mot is StringName:
			mots_affiches.append(Traduction.texte(str(mot)))
		else:
			mots_affiches.append(mot)
	var liste := ",".join(_mots_du_menu(mots_affiches, en_entiers))
	match int(propriete.get("type", TYPE_NIL)):
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			if en_entiers:
				propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_D_ENTIERS + liste
			else:
				propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_DE_CHAINES + liste
		TYPE_DICTIONARY:
			# On n'écrit un menu de clés que si la fiche annonce ses deux moitiés (« <clés>;<valeurs> ») :
			# un dictionnaire LIBRE n'annonce rien et lui écrire un menu ferait refuser à l'inspecteur les
			# tables et les formules qui y vivent. `Dictionary[String, Variant]` annonce « String;Variant » :
			# ses clés ont leur menu, ses valeurs restent libres.
			if str(propriete.get("hint_string", "")).split(";", false).size() != 2:
				return
			propriete["hint"] = PROPERTY_HINT_DICTIONARY_TYPE
			var prefixe: String = PREFIXE_D_UN_TABLEAU_D_ENTIERS if en_entiers else PREFIXE_D_UN_TABLEAU_DE_CHAINES
			propriete["hint_string"] = prefixe + liste + ";" \
				+ _type_des_valeurs(str(propriete.get("hint_string", "")))
		TYPE_INT:
			# Un entier ne s'écrit pas librement : un mot n'a pas de place dans un nombre, son menu reste fermé.
			propriete["hint"] = PROPERTY_HINT_ENUM
			propriete["hint_string"] = liste
		_:
			propriete["hint"] = PROPERTY_HINT_ENUM_SUGGESTION if ouverte else PROPERTY_HINT_ENUM
			propriete["hint_string"] = liste


## Les mots du menu, avec leur rang quand ce sont des entiers : un mot qui porte déjà son rang (« Feu:3 »)
## le garde, ce qui permet à un appelant de désigner une valeur hors de sa position.
static func _mots_du_menu(mots: Array, en_entiers: bool) -> Array[String]:
	var morceaux: Array[String] = []
	for i in range(mots.size()):
		var mot := str(mots[i])
		if en_entiers and not mot.contains(":"):
			morceaux.append("%s:%d" % [mot, i])
		else:
			morceaux.append(mot)
	return morceaux


## Les identifiants d'une liste de capacités, dans l'ordre et sans doublon : deux listes citent souvent le
## même pouvoir (un sort préparé ET dans le grimoire).
##
## C'est la liste de la ressource, pas celle du catalogue : le menu d'un « nombre d'usages propre à cette
## créature » propose les pouvoirs qu'elle a, nommés par `FicheCapacite.get_identifiant()` (l'identifiant
## du catalogue, ou son NOM pour une capacité écrite dans la fiche elle-même).
##
## Une liste vide rend une liste vide, et `completer_le_menu` ne touche alors à rien : le champ reste
## libre.
static func identifiants_des_capacites(capacites: Array) -> Array[String]:
	var identifiants: Array[String] = []
	for element: Variant in capacites:
		var identifiant := ""
		if element is String:
			identifiant = element
		elif element is FicheCapacite:
			identifiant = (element as FicheCapacite).get_identifiant()
		if identifiant.is_empty() or identifiants.has(identifiant):
			continue
		identifiants.append(identifiant)
	return identifiants


## La première moitié d'un `hint_string` de dictionnaire, celle qui décrit les CLÉS :
## « 4/2:feu,froid;2: » → « 4/2:feu,froid » (la seconde décrit les valeurs).
static func _cles_du_hint_string(indices: String) -> String:
	var moities := indices.split(";", false)
	return "" if moities.is_empty() else moities[0]


## Le type annoncé par un `hint_string`, tel que Godot l'écrit : « 24/17:FicheBoutique » → 24 (un objet),
## « 2/2:Feu:0,… » → 2 (un entier), « 4: » → 4 (une chaîne). C'est le PREMIER nombre qui compte : celui
## qui suit la barre oblique décrit la contrainte, pas les éléments.
##
## Quand une des deux moitiés d'un dictionnaire est LIBRE, Godot écrit des NOMS : « String;Variant »,
## « int;Array »… Le nom est relu ici en le comparant à ce que `type_string` donne pour chaque code —
## aucun nom recopié —, et « Variant » (pas un type à code) rend 0, c'est-à-dire « libre ».
##
## Une seule lecture pour tout le projet : l'éditeur de données s'en sert aussi
## (`FormulaireDeRessource._sous_type`).
static func type_annonce(indices: String) -> int:
	if indices.is_empty():
		return TYPE_NIL
	var avant := indices.split(":")[0]
	var morceaux := avant.split("/")
	var premier := morceaux[0]
	if premier.is_valid_int():
		return premier.to_int()
	# Jusqu'à `TYPE_MAX` exclu : `type_string(TYPE_MAX)` lève une erreur de moteur (« Invalid type argument
	# to type_string(), use the TYPE_* constants ») alors que les codes 0 à 38 se lisent sans broncher.
	for code in range(TYPE_MAX):
		if type_string(code) == premier:
			return code
	return TYPE_NIL


## Le type des valeurs d'un dictionnaire, tel que l'éditeur l'écrit déjà dans « 4:;2: » : on GARDE ce
## qu'il dit, un dictionnaire de nombres restant un dictionnaire de nombres. « 2: » (des entiers) est le
## cas courant, celui d'un bonus par type.
static func _type_des_valeurs(hint_string: String) -> String:
	var morceaux := hint_string.split(";", false)
	if morceaux.size() == 2 and not morceaux[1].is_empty():
		return morceaux[1]
	return TYPE_DES_VALEURS_PAR_DEFAUT


## Ce qu'un dictionnaire sans type écrit contient : des entiers (le montant d'un bonus).
const TYPE_DES_VALEURS_PAR_DEFAUT: String = "2:"
