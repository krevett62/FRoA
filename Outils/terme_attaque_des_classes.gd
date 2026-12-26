class_name TermeAttaqueDesClasses
extends RefCounted

## ⭐⭐⭐⭐⭐ LE TERME D'ATTAQUE DES CLASSES DU d20 (5 janv. 2027, décision de l'auteur : « j'aurais plutôt posé le
## terme_attaque_edition comme on a fait pour le scaling_DD (sur la definition de classe ET la ficheEntite) avec
## un défaut à "" […] plutôt que d'avoir les termes enregistrés dans constant.gd avec des calculs compliqués,
## faire comme le DD »).
##
## POURQUOI CETTE PASSE EST INDISPENSABLE : le terme d'attaque ne se calcule plus dans le code — il se LIT, sur
## le champ `terme_attaque` de la classe ou de la fiche. Une classe qui n'écrit rien ne donne donc plus RIEN à
## l'attaque de ses personnages, alors que la 5e leur donnait la maîtrise. Ces deux dossiers sont des classes de
## 5e : elles doivent porter `DD_BONUS_DE_MAITRISE` pour que rien ne change pour leurs héros.
##
## ⚠️⚠️ LES AUTRES DOSSIERS NE SONT PAS TOUCHÉS, ET C'EST VOULU : un d100 et un SRPG ne passent pas par le terme
## d'édition du tout (voir `FicheEntite.get_stat_totale` : il n'ajoute le terme qu'en d20), et leurs classes ne
## déclarent aucune table d'attaque (mesuré) : leur attaque part de la Force et du champ `bonus_attaque`, qu'ils
## continuent de graver. Leur écrire un terme n'aurait aucun effet — et leur en écrire un faux en aurait un.
##
## ⚠️ À BLANC PAR DÉFAUT (`executer(true)`) : il ne fait que COMPTER et MONTRER. La passe réelle s'écrit
## `executer(false)`, et chaque fichier touché est d'abord recopié dans `user://test_tmp/avant_terme_attaque/`
## — ⚠️ et JAMAIS écrasé si la sauvegarde existe déjà : une seconde passe ne peut pas détruire l'original.

## ⚠️ LES SEULS DOSSIERS VISÉS : les classes du d20. Ce sont celles dont les héros passent par le terme.
const RACINES: Array[String] = [
	"res://Resources/Classes/d20_custom",
	"res://Resources/Classes/d20_DD5",
]
const SAUVEGARDES := "user://test_tmp/avant_terme_attaque/"
const CHAMP := "terme_attaque"

## ⭐ LA FORMULE ÉCRITE EST CELLE DE LA 5e, ET ELLE EST LUE À SA CONSTANTE : la table qui donnait autrefois ce
## terme aux personnages lisait exactement la même (`GameConstants.ATTAQUE_PAR_EDITION`, disparue le jour même).
## ⇒ Les attaques de tous les personnages et de tous les monstres du d20 sont donc INCHANGÉES.
const TERME: String = GameConstants.DD_BONUS_DE_MAITRISE


## LA PASSE. `a_blanc` vrai par défaut : on compte, on montre, on n'écrit rien.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"deja_ecrit": 0,
		"obstacles": [],
		"sauvegardes": [],
	}
	for racine in RACINES:
		for chemin in _les_fichiers(racine):
			rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
			_ecrire_dans_un_fichier(chemin, a_blanc, rapport)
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


static func _ecrire_dans_un_fichier(chemin: String, a_blanc: bool, rapport: Dictionary) -> void:
	var texte := FileAccess.get_file_as_string(chemin)
	if texte.is_empty():
		(rapport["obstacles"] as Array).append("%s : illisible" % chemin)
		return
	# ⚠️ DÉJÀ ÉCRIT : c'est le cas d'une seconde passe, ou d'une classe réglée à la main. On n'y touche pas —
	# une classe qui dit AUTRE CHOSE que la 5e (une classe de 3e, par exemple) doit le garder.
	if texte.contains(CHAMP + " ="):
		rapport["deja_ecrit"] = int(rapport["deja_ecrit"]) + 1
		return
	# LA LIGNE EST POSÉE APRÈS LE NOM, qui est la seule ligne présente dans TOUTES les classes du projet — et
	# la seule dont l'absence serait une vraie anomalie, donc elle sert aussi de contrôle.
	var lignes := texte.split("\n")
	var sortie: Array[String] = []
	var pose := false
	for ligne in lignes:
		sortie.append(ligne)
		if not pose and String(ligne).begins_with("nom = "):
			sortie.append("%s = \"%s\"" % [CHAMP, TERME])
			pose = true
	if not pose:
		(rapport["obstacles"] as Array).append("%s : aucune ligne « nom = » pour poser le champ" % chemin)
		return
	(rapport["fichiers_modifies"] as Array).append(chemin)
	if a_blanc:
		return
	_sauvegarder(chemin, rapport)
	var fichier := FileAccess.open(chemin, FileAccess.WRITE)
	if fichier == null:
		(rapport["obstacles"] as Array).append("%s : ouverture en écriture impossible" % chemin)
		return
	fichier.store_string("\n".join(sortie))
	fichier.close()


## ⚠️⚠️ UNE SAUVEGARDE NE S'ÉCRASE JAMAIS : si le fichier de sauvegarde existe, c'est qu'il porte l'état d'AVANT
## une passe antérieure — c'est lui l'original, et le remplacer perdrait ce à quoi on veut revenir.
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
