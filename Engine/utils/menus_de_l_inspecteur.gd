class_name MenusDeLInspecteur
extends RefCounted

## ⭐⭐⭐⭐⭐ LES MENUS DE L'INSPECTEUR, CALCULÉS DEPUIS LEUR CATALOGUE (25 déc. 2026).
##
## CE QUE FAIT CE FICHIER, ET RIEN D'AUTRE : écrire le `hint_string` d'une propriété — c'est-à-dire la LISTE que
## l'inspecteur de Godot propose dans un menu déroulant ou en cases à cocher.
##
## ⚠️⚠️ POURQUOI ÇA MARCHE, ET POURQUOI ÇA A REMPLACÉ TOUTES LES RECOPIES : une annotation `@export_enum` ne sait pas
## lire une constante ni une donnée — mais une FICHE le peut, si elle est `@tool` : l'éditeur CONSTRUIT alors son
## instance et appelle son `_validate_property` avant d'afficher chaque propriété. ⭐ L'auteur l'a mesuré et demandé le
## 25 déc. 2026 (« Le @tool fonctionne! Tu peux généraliser et également l'appliquer aux autres fonctions qui utilisent
## des listes recopiées (types d'armes, etc...) ;) »), après l'essai concluant sur `EffetCapacite`.
##
## ⚠️ LA CONSÉQUENCE EST QUE CES MOTS NE SONT PLUS ÉCRITS NULLE PART AILLEURS QUE DANS LEUR CATALOGUE : élargir
## `GameConstants.CATEGORIES_D20`, `CATEGORIES_SRPG`, `NOMS_DES_PALETTES` ou déposer un état dans `Resources/Statuts`
## suffit — les TREIZE champs qui proposaient ces listes suivent TOUS SEULS. Les essais-gardiens, eux, sont restés :
## ils n'éprouvent plus une recopie mais le MÉCANISME (la fiche est-elle encore `@tool`, son `_validate_property`
## est-il en place et branché sur le bon catalogue ?).
##
## ⚠️ ET C'EST UNE AIDE À LA SAISIE, JAMAIS UN VERROU : la valeur rangée reste une chaîne, et un mot hors menu se range
## tel quel — c'est ce qui permet à une fiche de citer un mot que le catalogue ne connaît plus.
##
## ⚠️⚠️ LE JEU S'EN SERT AUSSI, ET C'EST VOULU : `_validate_property` n'est pas réservé à l'éditeur — l'ÉDITEUR DE
## DONNÉES du jeu (F10) lit le MÊME `get_property_list()`, et il reçoit donc ces menus LUI AUSSI.

## « 4/2: » DIT À GODOT QUE CE SONT DES CHAÎNES DANS UN TABLEAU : c'est le préfixe qu'une annotation `@export_enum`
## écrirait elle-même, et celui que lit l'éditeur de données pour en faire des cases à cocher. Il est écrit UNE fois.
const PREFIXE_D_UN_TABLEAU_DE_CHAINES: String = "4/2:"
## ⭐ « 2/2: » DIT QUE CE SONT DES ENTIERS — les énumérés du moteur, comme les types de dégâts (« Feu » vaut 3). C'est le
## préfixe d'une annotation `@export_enum` posée sur un `Array[int]`, et chaque mot y porte son rang (« Feu:3 »).
const PREFIXE_D_UN_TABLEAU_D_ENTIERS: String = "2/2:"


## COMPLÈTE LE MENU D'UNE PROPRIÉTÉ — à appeler depuis un `_validate_property`.
##
## ⚠️⚠️ ELLE NE FAIT RIEN SI LA LISTE EST VIDE : une source muette (un catalogue qui ne répond pas) ne doit pas EFFACER
## un menu, sans quoi l'auteur se retrouverait devant un champ nu sans savoir pourquoi.
##
## ⚠️ ELLE DÉCIDE DE LA FORME SELON LE TYPE DE LA PROPRIÉTÉ, et c'est la seule subtilité de tout ce fichier :
##   • un TABLEAU de chaînes (`Array[String]`) ou un `PackedStringArray` → on garde son type et l'on écrit
##     « 4/2:mot1,mot2 » (des cases à cocher, et c'est le MÊME texte pour les deux : mesuré, l'annotation d'un
##     `PackedStringArray` écrit « 4/2:… » comme celle d'un tableau) ;
##   • une CHAÎNE (25 déc. 2026, revu le 26) → `PROPERTY_HINT_ENUM_SUGGESTION` par défaut : le menu PROPOSE ses mots, et
##     le champ accepte encore le sien. ⚠️ `PROPERTY_HINT_ENUM` enfermerait la chaîne dans sa liste, ce qui contredisait
##     la ligne 21 de ce fichier (« une aide à la saisie, jamais un verrou ») — c'est la question que l'auteur a posée
##     le 26 déc. 2026 devant `Statut.categorie` : « comment je rajoute des éléments dans la liste désormais, vu
##     qu'avant c'était des string libres ? ». `ouverte = false` rend l'ancienne forme fermée ;
##   • un ENTIER → une énumération ordinaire (`PROPERTY_HINT_ENUM`) : un nombre n'a pas de mot libre à recevoir ;
##   • un DICTIONNAIRE (25 déc. 2026) → la liste est celle de ses CLÉS, et c'est `PROPERTY_HINT_DICTIONARY_TYPE` qui le
##     dit : le `hint_string` d'un dictionnaire est « <type des clés>;<type des valeurs> », donc le nôtre devient
##     « 4/2:mot1,mot2;2: » — les mots en menu, les valeurs restant des entiers.
## ⭐⭐⭐⭐⭐ UN DICTIONNAIRE PEUT AVOIR DES CLÉS ENTIÈRES, ET ON LE DIT (25 déc. 2026). Les types de dégâts d'une résistance
## s'écrivent en CHIFFRES dans les fiches — `{ 5: -50, 6: -50 }` — et un chiffre faux donne une résistance au mauvais
## élément, en silence. Le menu les propose donc NOMMÉS (« Feu »), et pour cela le `hint_string` prend deux formes :
##   • clé de TEXTE → « 4/2:feu,froid;<valeurs> » (la forme ordinaire, celle des états et des compétences) ;
##   • clé ENTIÈRE → « 2/2:tranchant:0,perforant:1,…;<valeurs> », chaque mot portant SON RANG, exactement ce qu'une
##     annotation `@export_enum` écrit sur un tableau d'entiers.
## ⚠️ La forme se déduit de la propriété ELLE-MÊME (le type de ses clés), jamais du nom du champ : rien à tenir à jour.
static func completer_le_menu(propriete: Dictionary, mots: Array, ouverte: bool = true) -> void:
	if mots.is_empty():
		return
	# ⚠️⚠️ UNE PROPRIÉTÉ DÉJÀ ENTIÈRE NUMÉROTE SES MOTS ELLE-MÊME (mesuré le 26 déc. 2026) : comme le ferait une
	# annotation `@export_enum` posée sur un entier — « Feu:3 », jamais « Feu ». On ne lit donc PAS son `hint_string`
	# pour le savoir : sur un export de type énuméré, Godot y écrit les NOMS de ses membres (« AUCUNE,PROTEGE,… »), que
	# `type_annonce` n'a rien à y trouver. ⭐ C'est ce qui a fait tomber 42 suites le 26 déc. 2026, sur le premier champ
	# énuméré du projet à demander un menu (`EffetCapacite.protection_magique`) : la lecture du `hint_string` levait une
	# erreur de moteur, et une erreur de processus suffit à faire échouer le test qui la traverse.
	var en_entiers := true
	if int(propriete.get("type", TYPE_NIL)) != TYPE_INT:
		en_entiers = type_annonce(_cles_du_hint_string(str(propriete.get("hint_string", "")))) == TYPE_INT
	var liste := ",".join(_mots_du_menu(mots, en_entiers))
	match int(propriete.get("type", TYPE_NIL)):
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			if en_entiers:
				propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_D_ENTIERS + liste
			else:
				propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_DE_CHAINES + liste
		TYPE_DICTIONARY:
			# ⚠️⚠️ ON N'ÉCRIT UN MENU DE CLÉS QUE SI LA FICHE ANNONCE SES DEUX MOITIÉS (25 déc. 2026) : le `hint_string`
			# d'un dictionnaire typé est « <type des clés>;<type des valeurs> ». Un dictionnaire LIBRE n'annonce RIEN
			# (« »), et lui écrire un menu ferait croire à l'inspecteur qu'il tient des mots et des entiers — il
			# REFUSERAIT alors les tables et les formules qui y vivent vraiment. ⭐ `Dictionary[String, Variant]` annonce
			# « String;Variant » : ses clés ont leur menu, et ses valeurs restent libres, ce qui est demandé.
			if str(propriete.get("hint_string", "")).split(";", false).size() != 2:
				return
			propriete["hint"] = PROPERTY_HINT_DICTIONARY_TYPE
			var prefixe: String = PREFIXE_D_UN_TABLEAU_D_ENTIERS if en_entiers else PREFIXE_D_UN_TABLEAU_DE_CHAINES
			propriete["hint_string"] = prefixe + liste + ";" \
				+ _type_des_valeurs(str(propriete.get("hint_string", "")))
		TYPE_INT:
			# ⚠️ UN ENTIER NE S'ÉCRIT PAS LIBREMENT — un mot n'a pas de place dans un nombre, donc son menu reste fermé.
			propriete["hint"] = PROPERTY_HINT_ENUM
			propriete["hint_string"] = liste
		_:
			propriete["hint"] = PROPERTY_HINT_ENUM_SUGGESTION if ouverte else PROPERTY_HINT_ENUM
			propriete["hint_string"] = liste


## LES MOTS DU MENU, avec leur RANG quand ce sont des entiers : un mot qui porte DÉJÀ son rang (« Feu:3 ») le garde — c'est
## ainsi qu'un appelant peut désigner une valeur qui n'est pas le rang du mot dans sa liste.
static func _mots_du_menu(mots: Array, en_entiers: bool) -> Array[String]:
	var morceaux: Array[String] = []
	for i in range(mots.size()):
		var mot := str(mots[i])
		if en_entiers and not mot.contains(":"):
			morceaux.append("%s:%d" % [mot, i])
		else:
			morceaux.append(mot)
	return morceaux


## ⭐⭐⭐⭐⭐ LES IDENTIFIANTS D'UNE LISTE DE CAPACITÉS (25 déc. 2026 — demande de l'auteur : « regardes avec @tool si on peut
## avoir une liste qui découlerait de la liste des capacités connues de la ressource pour alimenter les dictionnaires qui
## les demandent comme usages_max_capacites ou attaque_de_base_capacites »).
##
## ⚠️⚠️ C'EST LA LISTE DE LA RESSOURCE, PAS CELLE DU CATALOGUE : le menu d'un « nombre d'usages propre à cette créature »
## propose les pouvoirs qu'ELLE a, nommés comme le jeu les nomme (`FicheCapacite.get_identifiant()` : l'identifiant du
## catalogue, ou son NOM pour une capacité écrite dans la fiche elle-même). Offrir les 219 capacités du catalogue serait un
## menu qu'on ne parcourt pas, et qui laisse écrire des usages pour un pouvoir qu'on n'a pas.
##
## ⚠️ L'ORDRE EST CELUI DES CAPACITÉS, SANS DOUBLON : deux listes citent souvent le même pouvoir (un sort préparé ET dans
## le grimoire), et une entrée proposée deux fois ferait croire à deux pouvoirs différents. ⭐ Une liste vide rend une liste
## vide — et `completer_le_menu` ne touche alors à RIEN : le champ reste libre, ce qui est dit.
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


## LA PREMIÈRE moitié d'un `hint_string` de dictionnaire : « 4/2:feu,froid;2: » → « 4/2:feu,froid ». ⚠️ C'est elle qui
## décrit les CLÉS ; la seconde décrit les valeurs (voir `PROPERTY_HINT_DICTIONARY_TYPE`).
static func _cles_du_hint_string(indices: String) -> String:
	var moities := indices.split(";", false)
	return "" if moities.is_empty() else moities[0]


## LE TYPE ANNONCÉ PAR UN `hint_string`, tel que Godot l'écrit : « 24/17:FicheBoutique » → 24 (un objet), « 2/2:Feu:0,… »
## → 2 (un entier), « 4: » → 4 (une chaîne). ⚠️ C'est le PREMIER nombre qui compte : celui qui suit la barre oblique
## décrit la contrainte (une ressource), pas les éléments.
##
## ⭐⭐⭐⭐⭐ GODOT ÉCRIT AUSSI DES NOMS, ET C'EST LE CAS DES DEMI-TYPÉS (25 déc. 2026, demande de l'auteur) : dès qu'une des
## deux moitiés d'un dictionnaire est LIBRE, son `hint_string` n'est plus « 4:;2: » mais « String;Variant »,
## « int;Array », « String;FicheCapacite »… ⚠️ Le nom se relit donc ici, en le comparant aux noms que Godot donne
## LUI-MÊME à ses types (`type_string`) : aucun nom n'est recopié, et « Variant » (qui n'est pas un type à code) rend 0,
## c'est-à-dire « libre » — exactement ce qu'on veut savoir d'une valeur.
##
## ⭐ Une seule lecture pour tout le projet : l'éditeur de données s'en sert aussi (`FormulaireDeRessource._sous_type`), et
## une faute de lecture se corrigerait donc ici, une fois.
static func type_annonce(indices: String) -> int:
	if indices.is_empty():
		return TYPE_NIL
	var avant := indices.split(":")[0]
	var morceaux := avant.split("/")
	var premier := morceaux[0]
	if premier.is_valid_int():
		return premier.to_int()
	# ⚠️⚠️ JUSQU'À `TYPE_MAX` EXCLU, ET C'EST MESURÉ (26 déc. 2026) : `type_string(TYPE_MAX)` LÈVE une erreur de
	# moteur (« Invalid type argument to type_string(), use the TYPE_* constants ») alors que les codes 0 à 38 se
	# lisent tous sans broncher. ⚠️⚠️ Une erreur de processus suffit à faire ÉCHOUER un essai qui la traverse : c'est
	# ainsi que 42 suites sont tombées ce jour-là, sur la simple lecture d'un `hint_string` d'énuméré.
	for code in range(TYPE_MAX):
		if type_string(code) == premier:
			return code
	return TYPE_NIL


## LE TYPE DES VALEURS D'UN DICTIONNAIRE, tel que l'éditeur l'écrit déjà dans « 4:;2: » — on GARDE ce qu'il dit pour ne
## rien lui imposer : un dictionnaire de nombres resterait un dictionnaire de nombres. « 2: » (des entiers) est le cas
## courant, celui d'un bonus par type.
static func _type_des_valeurs(hint_string: String) -> String:
	var morceaux := hint_string.split(";", false)
	if morceaux.size() == 2 and not morceaux[1].is_empty():
		return morceaux[1]
	return TYPE_DES_VALEURS_PAR_DEFAUT


## CE QU'UN DICTIONNAIRE SANS TYPE ÉCRIT CONTIENT : des entiers — le montant d'un bonus, jamais un mot.
const TYPE_DES_VALEURS_PAR_DEFAUT: String = "2:"
