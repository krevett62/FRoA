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
##   • un TABLEAU de chaînes → on garde son type et l'on écrit « 4/2:mot1,mot2 » (des cases à cocher) ;
##   • une CHAÎNE ou un ENTIER → c'est une énumération ordinaire, donc `hint` = `PROPERTY_HINT_ENUM` (un menu déroulant).
##     ⚠️ C'est exactement ce qu'une annotation `@export_enum` aurait fait, et l'oublier laisserait un champ de texte nu.
static func completer_le_menu(propriete: Dictionary, mots: Array) -> void:
	if mots.is_empty():
		return
	var liste := ",".join(mots)
	if int(propriete.get("type", TYPE_NIL)) == TYPE_ARRAY:
		propriete["hint_string"] = PREFIXE_D_UN_TABLEAU_DE_CHAINES + liste
		return
	propriete["hint"] = PROPERTY_HINT_ENUM
	propriete["hint_string"] = liste
