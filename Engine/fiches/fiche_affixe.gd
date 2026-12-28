class_name FicheAffixe
extends Resource

## Un préfixe ou un suffixe d'objet — le mot qu'on accole à un nom, et les propriétés qu'il ajoute. Une fiche
## décrit donc DEUX choses :
##
##   • LE NOM À POSER — `nom` est le mot, et `type` dit de quel côté il va (« Flamboyante Épée longue » /
##     « Épée longue de la Furie ») ;
##   • CE QU'IL DONNE — `modificateurs`, une liste de modifications appliquées à une COPIE de l'objet.
##
## Cette fiche ne touche jamais l'objet qu'elle enrichit : celui du catalogue est partagé par tout le jeu, et
## y écrire un bonus le rendrait définitif. C'est `Affixes` qui copie (voir `Affixes.enrichir`), et lui seul.
##
## Rien dans le jeu ne lit les affixes aujourd'hui : c'est une PRÉPARATION. Les fiches vivent dans
## `Affixes.dossier` (res://Resources/Affixes), une fiche par fichier, l'identifiant étant le nom du fichier.

@export_group("Identité")
## L'identifiant : c'est lui qu'on écrit dans un journal ou dans une table de butin.
@export var id: String = ""
## Le mot, tel qu'il s'écrit dans le nom — pas une phrase : « Flamboyante », « de la Furie », « Ancienne ».
@export var nom: String = ""
## De quel côté du nom il se pose (voir GameConstants.TypeAffixe) : un PREFIXE passe devant, un SUFFIXE
## derrière. C'est `nommer()` qui l'applique.
@export var type: GameConstants.TypeAffixe = GameConstants.TypeAffixe.PREFIXE
## Une phrase pour le joueur : ce que l'affixe apporte. Aucune règle ne la lit.
@export_multiline var description: String = ""


@export_group("Quand il peut tomber")
## Sa rareté (voir GameConstants.Rarete, l'échelle UNIQUE du jeu) : un butin qui se tire par rareté ne pose que
## les affixes jusqu'à son plafond (voir `Affixes.enrichir`), ce qui garde les mots les plus forts aux objets
## les plus rares. C'est la même échelle que celle d'un effet, d'une arme ou d'une protection.
## « Aucun » n'y a pas de sens — un affixe se range toujours quelque part — et vaut donc COMMUN.
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.COMMUN
## Le POIDS relatif, entre affixes d'une même rareté : un 30 sort trois fois plus souvent qu'un 10.
## « 0 » = JAMAIS, la règle des butins du projet — et c'est le FILTRE qui l'applique (`peut_tomber_sur`),
## jamais le tirage, qui remonterait un 0 à 1.
@export var poids: int = 10
## Le niveau MINIMUM pour qu'il tombe. « 0 » (le défaut) veut dire « rien à voir » : une donnée muette ne
## restreint rien.
@export var niveau_minimum: int = 0
## Sur quoi il peut tomber : les types d'objet (GameConstants.TypeItem — ARME, ARMURE, BOUCLIER, ACCESSOIRE…).
## VIDE veut dire « PARTOUT » : une fiche qui ne dit rien ne restreint rien. Un affixe d'arme n'a qu'à
## écrire ARME.
@export var s_applique_a: Array[GameConstants.TypeItem] = []


@export_group("Ce qu'il donne")
## Les propriétés qu'il ajoute, une entrée par propriété :
##
##     `{ "champ": "bonus_attaque", "valeur": "1d3" }`
##     `{ "champ": "bonus_resistances", "cle": "feu", "valeur": "1d6" }`
##
##   • « champ »   — le nom d'un champ de la FicheItem (`bonus_attaque`, `bonus_degats`, `bonus_classe_armure`,
##     `valeur_or`…). Un champ qui n'existe pas est une FAUTE DE DONNÉE : elle est signalée, jamais ignorée
##     en silence (voir `Affixes._poser`).
##   • « cle »     — pour un champ DICTIONNAIRE (`bonus_resistances`, `bonus_reductions`) : la clé à modifier.
##   • « valeur »  — une EXPRESSION de dés (« 1d3 », « 2d6+1 », « -1d2 ») lue par DiceUtils. C'est elle qui rend
##     la propriété ALÉATOIRE ; un nombre écrit en clair (« 2 ») la rend fixe.
##
## Les valeurs S'AJOUTENT à ce que l'objet portait déjà : deux affixes qui donnent des dégâts se cumulent.
@export var modificateurs: Array[Dictionary] = []


## ==============================================================================
## LECTURES
## ==============================================================================

## Cet affixe peut-il tomber sur cet objet ? Les trois questions, dans l'ordre : son type d'objet (vide =
## partout), son niveau minimum, et son poids (0 = jamais, donc « non »).
## C'est le seul filtre des affixes, et il vit ici plutôt que dans le générateur.
func peut_tomber_sur(item: FicheItem, niveau: int) -> bool:
	if item == null or poids <= 0:
		return false
	if niveau < niveau_minimum:
		return false
	if s_applique_a.is_empty():
		return true
	return s_applique_a.has(item.type)


## Le nom de l'objet, cet affixe posé : « Flamboyante Épée longue » pour un préfixe, « Épée longue de la
## Furie » pour un suffixe. La règle du côté est écrite ici, et nulle part ailleurs.
func nommer(nom_de_base: String) -> String:
	if nom.is_empty():
		return nom_de_base
	if type == GameConstants.TypeAffixe.SUFFIXE:
		return "%s %s" % [nom_de_base, nom]
	return "%s %s" % [nom, nom_de_base]


## Ce qu'il apporte, en une phrase — pour un journal, une info-bulle, un écran de butin :
## « bonus_attaque +1d3, bonus_resistances[feu] +1d6 ».
##
## Les valeurs gardent leur EXPRESSION : une fiche annonce ce qu'elle fera, elle ne tire rien, ce qui permet de
## la montrer avant de fabriquer l'objet.
func get_texte_modificateurs() -> String:
	var morceaux := PackedStringArray()
	for modificateur in modificateurs:
		var champ := str(modificateur.get("champ", ""))
		if champ.is_empty():
			continue
		var cle := str(modificateur.get("cle", ""))
		var etiquette := champ if cle.is_empty() else "%s[%s]" % [champ, cle]
		morceaux.append("%s +%s" % [etiquette, str(modificateur.get("valeur", "0"))])
	return ", ".join(morceaux)
