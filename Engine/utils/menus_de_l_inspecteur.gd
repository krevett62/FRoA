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


## COMPLÈTE LE MENU D'UNE PROPRIÉTÉ — à appeler depuis un `_validate_property`.
##
## ⚠️⚠️ ELLE NE FAIT RIEN SI LA LISTE EST VIDE : une source muette (un catalogue qui ne répond pas) ne doit pas EFFACER
## un menu, sans quoi l'auteur se retrouverait devant un champ nu sans savoir pourquoi.
##
## ⚠️ ELLE DÉCIDE DE LA FORME SELON LE TYPE DE LA PROPRIÉTÉ, et c'est la seule subtilité de tout ce fichier :
##   • un TABLEAU de chaînes (`Array[String]`) ou un `PackedStringArray` → on garde son type et l'on écrit
##     « 4/2:mot1,mot2 » (des cases à cocher, et c'est le MÊME texte pour les deux : mesuré, l'annotation d'un
##     `PackedStringArray` écrit « 4/2:… » comme celle d'un tableau) ;
##   • une CHAÎNE ou un ENTIER → c'est une énumération ordinaire, donc `hint` = `PROPERTY_HINT_ENUM` (un menu déroulant).
##     ⚠️ C'est exactement ce qu'une annotation `@export_enum` aurait fait, et l'oublier laisserait un champ de texte nu ;
##   • un DICTIONNAIRE (25 déc. 2026) → la liste est celle de ses CLÉS, et c'est `PROPERTY_HINT_DICTIONARY_TYPE` qui le
##     dit : le `hint_string` d'un dictionnaire est « <type des clés>;<type des valeurs> », donc le nôtre devient
##     « 4/2:mot1,mot2;2: » — les mots en menu, les valeurs restant des entiers.
static func completer_le_menu(propriete: Dictionary, mots: Array) -> void:
	if mots.is_empty():
		return
	var liste := ",".join(mots)
	match int(propriete.get("type", TYPE_NIL)):
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY:
			propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_DE_CHAINES + liste
		TYPE_DICTIONARY:
			propriete["hint"] = PROPERTY_HINT_DICTIONARY_TYPE
			propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_DE_CHAINES + liste + ";" \
				+ _type_des_valeurs(str(propriete.get("hint_string", "")))
		_:
			propriete["hint"] = PROPERTY_HINT_ENUM
			propriete["hint_string"] = liste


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
