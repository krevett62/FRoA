class_name FicheAffixe
extends Resource

## UN PRÉFIXE OU UN SUFFIXE D'OBJET — le mot qu'on accole à un nom, et les propriétés qu'il ajoute.
##
## ⭐⭐⭐ CE QUE L'AUTEUR EN DEMANDE (12 déc. 2026) : « un système de génération de suffixes et préfixes
## permettant de créer des objets avec des propriétés aléatoires ». Une fiche décrit donc DEUX choses :
##
##   • LE NOM À POSER — `nom` est le mot, et `type` dit de quel côté il va (« Flamboyante Épée longue » /
##     « Épée longue de la Furie ») ;
##   • CE QU'IL DONNE — `modificateurs`, une liste de modifications appliquées à une COPIE de l'objet.
##
## ⚠️⚠️ CETTE FICHE NE TOUCHE JAMAIS L'OBJET QU'ELLE ENRICHIT : celui du catalogue est partagé par tout le
## jeu, et y écrire un bonus le rendrait définitif — pour tous les monstres, tous les marchands et toutes les
## sauvegardes. C'est `Affixes` qui copie (voir `Affixes.enrichir`), et lui seul.
##
## ⭐ RIEN DANS LE JEU NE LIT LES AFFIXES AUJOURD'HUI : c'est une PRÉPARATION, tournée vers un action-RPG
## éventuel. Les fiches vivent dans `Affixes.dossier` (res://Resources/Affixes) et l'auteur les remplit comme
## ses autres catalogues — une fiche par fichier, l'identifiant étant le nom du fichier.

@export_group("Identité")
## L'identifiant : c'est lui qu'on écrit dans un journal ou dans une table de butin.
@export var id: String = ""
## ⭐ LE MOT, tel qu'il s'écrit dans le nom — pas une phrase : « Flamboyante », « de la Furie », « Ancienne ».
@export var nom: String = ""
## ⭐⭐⭐ DE QUEL CÔTÉ DU NOM IL SE POSE (voir GameConstants.TypeAffixe) : un PREFIXE passe devant, un SUFFIXE
## derrière. C'est la seule chose que ce champ décide — et c'est `nommer()` qui l'applique.
@export var type: GameConstants.TypeAffixe = GameConstants.TypeAffixe.PREFIXE
## Une phrase pour le joueur : ce que l'affixe apporte. Aucune règle ne la lit.
@export_multiline var description: String = ""


@export_group("Quand il peut tomber")
## ⭐⭐ SA RARETÉ (voir GameConstants.Rarete, l'échelle UNIQUE du jeu) : un butin qui se tire par rareté ne pose que
## les affixes jusqu'à son plafond (voir `Affixes.enrichir`), ce qui garde les mots les plus forts aux objets les
## plus rares. C'est le pendant, côté affixe, des tables commune / rare / légendaire de l'auteur.
## ⚠️ C'est la MÊME échelle que celle d'un effet, d'une arme ou d'une protection (7 janv. 2027 : les deux échelles
## n'en font plus qu'une). « Aucun » n'y a pas de sens — un affixe se range toujours quelque part — et vaut donc
## COMMUN.
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.COMMUN
## Le POIDS relatif, entre affixes d'une même rareté : un 30 sort trois fois plus souvent qu'un 10.
## ⚠️ « 0 » = JAMAIS, la règle des butins du projet — et c'est le FILTRE qui l'applique
## (`peut_tomber_sur`), jamais le tirage, qui remonterait un 0 à 1.
@export var poids: int = 10
## Le niveau MINIMUM pour qu'il tombe. ⚠️ « 0 » (le défaut) veut dire « rien à voir » — la convention du
## projet : une donnée muette ne restreint rien.
@export var niveau_minimum: int = 0
## ⭐⭐⭐ SUR QUOI IL PEUT TOMBER : les types d'objet (GameConstants.TypeItem — ARME, ARMURE, BOUCLIER,
## ACCESSOIRE…). ⚠️ VIDE VEUT DIRE « PARTOUT », comme toujours ici : une fiche qui ne dit rien ne restreint
## rien. Un affixe d'arme n'a qu'à écrire ARME.
@export var s_applique_a: Array[GameConstants.TypeItem] = []


@export_group("Ce qu'il donne")
## ⭐⭐⭐ LES PROPRIÉTÉS QU'IL AJOUTE, une entrée par propriété :
##
##     `{ "champ": "bonus_attaque", "valeur": "1d3" }`
##     `{ "champ": "bonus_resistances", "cle": "feu", "valeur": "1d6" }`
##
##   • « champ »   — le nom d'un champ de la FicheItem (`bonus_attaque`, `bonus_degats`, `bonus_classe_armure`,
##     `valeur_or`…). ⚠️ Un champ qui n'existe pas est une FAUTE DE DONNÉE : elle est signalée, jamais ignorée
##     en silence (voir `Affixes._poser`).
##   • « cle »     — pour un champ DICTIONNAIRE (`bonus_resistances`, `bonus_reductions`) : la clé à modifier.
##   • « valeur »  — une EXPRESSION de dés (« 1d3 », « 2d6+1 », « -1d2 ») lue par DiceUtils. ⭐⭐ C'EST ELLE qui
##     rend la propriété ALÉATOIRE — et un nombre écrit en clair (« 2 ») la rend fixe, ce qui est permis.
##
## ⭐ Les valeurs S'AJOUTENT à ce que l'objet portait déjà : deux affixes qui donnent des dégâts se cumulent.
@export var modificateurs: Array[Dictionary] = []


## ==============================================================================
## LECTURES
## ==============================================================================

## ⭐⭐⭐ CET AFFIXE PEUT-IL TOMBER SUR CET OBJET ? Les trois questions, dans l'ordre : son type d'objet (vide
## = partout), son niveau minimum, et son poids (0 = jamais, donc « non »).
##
## ⚠️ ELLE VIT ICI, et pas dans le générateur : c'est LE filtre des affixes, et il n'y en a qu'un.
func peut_tomber_sur(item: FicheItem, niveau: int) -> bool:
	if item == null or poids <= 0:
		return false
	if niveau < niveau_minimum:
		return false
	if s_applique_a.is_empty():
		return true
	return s_applique_a.has(item.type)


## ⭐⭐⭐ LE NOM DE L'OBJET, CET AFFIXE POSÉ : « Flamboyante Épée longue » pour un préfixe, « Épée longue de la
## Furie » pour un suffixe. La règle du côté est écrite ICI, et nulle part ailleurs.
func nommer(nom_de_base: String) -> String:
	if nom.is_empty():
		return nom_de_base
	if type == GameConstants.TypeAffixe.SUFFIXE:
		return "%s %s" % [nom_de_base, nom]
	return "%s %s" % [nom, nom_de_base]


## ⭐ CE QU'IL APPORTE, EN UNE PHRASE — pour un journal, une info-bulle, un écran de butin :
## « bonus_attaque +1d3, bonus_resistances[feu] +1d6 ».
##
## ⚠️ Les valeurs gardent leur EXPRESSION : une fiche annonce ce qu'elle fera, elle ne tire rien. C'est ce qui
## permet de la montrer avant de fabriquer l'objet.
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
