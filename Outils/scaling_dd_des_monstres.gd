class_name ScalingDDDesMonstres
extends RefCounted

## ⭐⭐⭐⭐⭐ LA CROISSANCE DU DD DES MONSTRES REMONTE DANS LEUR CLASSE (5 janv. 2027, demande de l'auteur :
## « pour les entites du d20_custom/d20_edited tu enleves la valeur de scalingDD […] et tu passe cette
## constante dans la classe "monstre" du d20_custom »).
##
## POURQUOI : la passe d'incantation du 24 déc. 2026 avait écrit la formule de maîtrise SUR CHAQUE FICHE
## (et sur chacun de leurs effets), parce que la classe `Monstre` ne déclarait alors aucune croissance.
## Résultat : 476 lignes de données à régler une par une le jour où la règle change, alors qu'un seul
## champ de la classe suffit — et une fiche garde toujours le droit de dire autre chose elle-même.
##
## CE QU'IL FAIT : il remplace, dans chaque `.tres` des deux dossiers de monstres du d20, la ligne
## `scaling_dd = "<formule>"` par `scaling_dd = ""`. Le champ vide n'est pas un oubli : la lecture
## (`FicheEntite.get_scaling_dd`) remonte alors à la CLASSE de la créature (`Monstre`), exactement comme
## elle le fait déjà pour la caractéristique d'incantation. C'est une substitution TEXTUELLE, ligne à
## ligne : rien n'est chargé ni réécrit par le moteur, aucun `ResourceSaver`, donc l'ordre des champs et
## les UID restent ce qu'ils étaient.
##
## ⚠️ LES DEUX NIVEAUX SONT TRAITÉS : la fiche de l'entité ET les effets qu'elle embarque (`capacites_innées`
## → `EffetCapacite.scaling_dd`). C'est le deuxième qui porte le plus de lignes, et il est lu EN PREMIER
## par `EffetCapacite.get_dd` : n'en vider qu'un laisserait le levier à moitié en place.
##
## ⚠️ À BLANC PAR DÉFAUT (`executer(true)`) : il ne fait que COMPTER et MONTRER. La passe réelle s'écrit
## `executer(false)`, et chaque fichier touché est d'abord recopié dans
## `user://test_tmp/avant_scaling_dd_vide/` — ⚠️ et JAMAIS écrasé si la sauvegarde existe déjà.

## ⚠️ LES SEULS DOSSIERS VISÉS : les monstres du d20. Les dossiers d100, wizardry et SRPG ont leur
## propre vocabulaire, et la classe `Monstre` que l'on vise n'est lue que par une partie en d20.
const RACINES: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]
const SAUVEGARDES := "user://test_tmp/avant_scaling_dd_vide/"
const CHAMP := "scaling_dd"


## LA PASSE. `a_blanc` vrai par défaut : on compte, on montre, on n'écrit rien.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"lignes_videes": 0,
		"deja_vide": 0,
		"obstacles": [],
		"sauvegardes": [],
	}
	for racine in RACINES:
		for chemin in _les_fichiers(racine):
			rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
			_vider_un_fichier(chemin, a_blanc, rapport)
	return rapport


## TOUS LES `.tres` SOUS UNE RACINE, récursivement.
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


static func _vider_un_fichier(chemin: String, a_blanc: bool, rapport: Dictionary) -> void:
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
		# DÉJÀ VIDE : c'est le cas d'une seconde passe, ou d'une fiche écrite à la main. On n'y touche pas,
		# et on le DIT pour que le rapport ne fasse pas croire à une ligne oubliée.
		if valeur == "\"\"":
			rapport["deja_vide"] = int(rapport["deja_vide"]) + 1
			continue
		# ⚠️ UNE FORMULE ATTENDUE : une valeur qui n'est pas entre guillemets est un obstacle (l'ancien index
		# d'énuméré, par exemple, s'il restait une fiche non migrée) — on la signale, on ne la devine pas.
		if not valeur.begins_with("\""):
			(rapport["obstacles"] as Array).append(
				"%s : « %s » n'est pas une formule entre guillemets" % [chemin, depouillee])
			continue
		var indentation := ligne.substr(0, ligne.length() - ligne.lstrip(" \t").length())
		lignes[i] = "%s%s = \"\"" % [indentation, CHAMP]
		touchees += 1
	if touchees == 0:
		return
	(rapport["fichiers_modifies"] as Array).append(chemin)
	rapport["lignes_videes"] = int(rapport["lignes_videes"]) + touchees
	if a_blanc:
		return
	_sauvegarder(chemin, rapport)
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		(rapport["obstacles"] as Array).append("%s : ouverture en écriture impossible" % chemin)
		return
	fichier.store_string("\n".join(lignes))
	fichier.close()


## ⚠️⚠️ UNE SAUVEGARDE NE S'ÉCRASE JAMAIS : si le fichier de sauvegarde existe, c'est qu'il porte l'état
## d'AVANT une passe antérieure — c'est lui l'original, et le remplacer perdrait ce à quoi on veut revenir.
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
