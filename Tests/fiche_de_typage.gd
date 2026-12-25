@tool
class_name FicheDeTypage
extends Resource

## FICHE D'ESSAI (dans le dossier `Tests/`, le mien) : elle sert à MESURER ce que devient un dictionnaire écrit à la
## façon d'aujourd'hui — un littéral non typé — quand on le relit dans un champ TYPÉ.
##
## ⚠️ AUCUNE FICHE DU CATALOGUE N'EST TOUCHÉE : c'est un essai de laboratoire, et l'exécutable de mesure n'écrit que dans
## `user://test_tmp/`.

@export var libre: Dictionary = {}
@export var type_dic: Dictionary[String, int] = {}
