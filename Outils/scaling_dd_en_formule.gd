class_name ScalingDDEnFormule
extends RefCounted

## ⭐⭐⭐⭐⭐ LA CROISSANCE DU DD PASSE DE L'INDEX D'ÉNUMÉRÉ À LA FORMULE (5 janv. 2027).
##
## POURQUOI : `scaling_dd` était un énuméré (`GameConstants.ScalingDD`), écrit dans les `.tres` par son
## INDEX — quatre cas figés, et l'interdiction de jamais insérer une option au milieu sans mentir à toutes
## les données d'un coup. C'est désormais une FORMULE, une simple chaîne que l'on règle sur l'effet, la
## fiche ou la classe (voir `GameConstants.CROISSANCES_DE_DD`).
##
## CE QU'IL FAIT : il remplace, dans chaque `.tres` sous `res://Resources`, la ligne `scaling_dd = <index>`
## par `scaling_dd = "<la formule>"`. C'est une substitution TEXTUELLE, ligne à ligne — rien n'est chargé ni
## réécrit par le moteur, aucun `ResourceSaver` : l'ordre des champs, les UID et les commentaires du fichier
## restent donc exactement ce qu'ils étaient.
##
## ⚠️ À BLANC PAR DÉFAUT (`executer(true)`) : il ne fait que COMPTER et MONTRER. La passe réelle s'écrit
## `executer(false)`, et chaque fichier touché est d'abord recopié dans `user://test_tmp/avant_scaling_dd_en_formule/`
## — ⚠️ et JAMAIS écrasé si la sauvegarde existe déjà : une seconde passe ne peut pas détruire l'original.

const RACINE := "res://Resources"
const SAUVEGARDES := "user://test_tmp/avant_scaling_dd_en_formule/"
const CHAMP := "scaling_dd"

## ⚠️⚠️ LA CORRESPONDANCE DE L'ÉNUMÉRÉ DISPARU, FIGÉE ICI POUR LA PASSE — et c'est la SEULE raison pour
## laquelle cette table existe : elle dit ce que l'index valait dans `GameConstants.ScalingDD` (AUCUNE,
## DEMI_NIVEAU, NIVEAU, BONUS_DE_MAITRISE). Après la passe, plus aucune donnée ne porte d'index, et cette
## table ne servira plus jamais.
## ⭐ Les deux formules qui portent un nom sont LUES à leur constante, jamais recopiées.
## ⚠️ Un index hors de cette table est un OBSTACLE (il est signalé), jamais une supposition.
const ANCIEN_INDEX: Dictionary = {
	0: "",
	1: GameConstants.TERME_DEMI_NIVEAU,
	2: "niveau",
	3: GameConstants.DD_BONUS_DE_MAITRISE,
}


## LA PASSE. `a_blanc` vrai par défaut : on compte, on montre, on n'écrit rien.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"lignes_reecrites": 0,
		"deja_en_formule": 0,
		"obstacles": [],
		"sauvegardes": [],
	}
	for chemin in _les_fichiers(RACINE):
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		_reecrire_un_fichier(chemin, a_blanc, rapport)
	return rapport


## TOUS LES `.tres` SOUS UNE RACINE, récursivement (l'ordre du système de fichiers n'importe pas : chaque
## fichier est traité seul).
static func _les_fichiers(racine: String) -> Array[String]:
	var sortie: Array[String] = []
	var dossier := DirAccess.open(racine)
	if dossier == null:
		return sortie
	dossier.list_dir_begin()
	var nom: String = dossier.get_next()
	while nom != "":
		var chemin: String = racine.path_join(nom)
		if dossier.current_is_dir():
			sortie.append_array(_les_fichiers(chemin))
		elif nom.ends_with(".tres"):
			sortie.append(chemin)
		nom = dossier.get_next()
	dossier.list_dir_end()
	return sortie


static func _reecrire_un_fichier(chemin: String, a_blanc: bool, rapport: Dictionary) -> void:
	var texte := FileAccess.get_file_as_string(chemin)
	if texte.is_empty():
		return
	var lignes := Array(texte.split("\n"))
	var touchees := 0
	for i in lignes.size():
		var ligne := String(lignes[i])
		var depouillee := ligne.strip_edges()
		if not depouillee.begins_with(CHAMP + " ="):
			continue
		var valeur := depouillee.substr((CHAMP + " =").length()).strip_edges()
		# ⚠️ DÉJÀ EN FORMULE : c'est le cas d'une seconde passe, ou d'une fiche que l'auteur a réglée à la
		# main après la migration. On n'y touche pas — et on le DIT, pour que le rapport ne fasse pas croire
		# à une ligne oubliée.
		if valeur.begins_with("\""):
			rapport["deja_en_formule"] = int(rapport["deja_en_formule"]) + 1
			continue
		if not valeur.is_valid_int():
			(rapport["obstacles"] as Array).append(
				"%s : « %s » n'est ni un index ni une formule" % [chemin, depouillee])
			continue
		var index := int(valeur)
		if not ANCIEN_INDEX.has(index):
			(rapport["obstacles"] as Array).append(
				"%s : index %d inconnu de l'ancien énuméré" % [chemin, index])
			continue
		var formule := String(ANCIEN_INDEX[index])
		var indentation := ligne.substr(0, ligne.length() - ligne.lstrip(" \t").length())
		lignes[i] = "%s%s = \"%s\"" % [indentation, CHAMP, formule]
		touchees += 1
	if touchees == 0:
		return
	(rapport["fichiers_modifies"] as Array).append(chemin)
	rapport["lignes_reecrites"] = int(rapport["lignes_reecrites"]) + touchees
	if a_blanc:
		return
	_sauvegarder(chemin, rapport)
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		(rapport["obstacles"] as Array).append("%s : ouverture en écriture impossible" % chemin)
		return
	fichier.store_string("\n".join(lignes))
	fichier.close()


## ⚠️⚠️ UNE SAUVEGARDE NE S'ÉCRASE JAMAIS (la leçon des passes précédentes) : si le fichier de sauvegarde
## existe, c'est qu'il porte l'état d'AVANT une passe antérieure — c'est lui l'original, et le remplacer par
## l'état d'aujourd'hui perdrait ce à quoi on veut pouvoir revenir.
static func _sauvegarder(chemin: String, rapport: Dictionary) -> void:
	var nom := String(chemin).replace("res://", "").replace("/", "__")
	var destination := SAUVEGARDES + nom
	if FileAccess.file_exists(destination):
		return
	DirAccess.make_dir_recursive_absolute(SAUVEGARDES)
	var contenu := FileAccess.get_file_as_string(chemin)
	var fichier := FileAccess.open(destination, FileAccess.WRITE)
	if fichier == null:
		(rapport["obstacles"] as Array).append("%s : sauvegarde impossible" % chemin)
		return
	fichier.store_string(contenu)
	fichier.close()
	(rapport["sauvegardes"] as Array).append(destination)
