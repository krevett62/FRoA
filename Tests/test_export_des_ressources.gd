extends Node
## L'EXPORT : CE QUE DEVIENNENT LES CHEMINS DE RESSOURCES DANS UN BUILD (18 déc. 2026).
##
## ⚠️⚠️ L'AUTEUR A CONSTRUIT UN .EXE ET LE JEU NE DÉMARRAIT PAS : « aucune classe », « aucune race », puis
## « CONFIGURATION IMPOSSIBLE À JOUER ». La cause est MESURÉE sur un paquet réellement écrit : dans un
## build, Godot ne range pas `guerrier_classe.tres` dans son dossier mais **`guerrier_classe.tres.remap`**,
## et met le contenu binaire dans `res://.godot/exported/`. Un lister qui ne garde que ce qui finit par
## `.tres` ne trouve donc PLUS RIEN.
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI, C'EST LA RÈGLE : un dossier rangé comme un build se lit quand même, et
## il n'y a qu'UN lister de fichiers dans le projet (`FileUtils.get_files_in_dir`). C'est la DIVERGENCE
## entre ce lister (qui connaissait le renommage) et `GameConstants.fichiers_de` (qui l'ignorait) qui a
## cassé le build : les classes et les races passaient par le second.
##
## ⚠️ CE QUE CET ESSAI NE PEUT PAS PROUVER : que `load()` fonctionne sur ces chemins ensuite — c'est la
## table de remap du PCK qui s'en charge, et elle n'existe pas dans l'éditeur. La preuve de bout en bout
## se fait en lançant un vrai paquet.

## ⚠️ Dans le dossier d'essai du projet, et effacé en sortant : ce décor n'appartient à personne.
const DOSSIER_D_ESSAI := "user://test_tmp/export_essai"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## 1. LES DEUX LISTERS NE DIVERGENT PLUS
## ==============================================================================

## ⭐ L'UNIQUE LISTER : ce que `FileUtils` voit, `fichiers_de` doit le voir. Deux listers qui divergent,
## c'est exactement ce qui a cassé l'export — celui des classes ignorait le renommage, l'autre non.
func test_les_deux_listers_ne_divergent_plus() -> void:
	_debut("Les deux listers de fichiers disent la même chose sur les dossiers du projet")

	# ⚠️ Les dossiers sont ceux du JEU tel qu'il tourne (les catalogues vivants), pas un réglage inventé.
	var dossiers: Array[String] = [
		"res://Resources/Classes/d20_custom",
		"res://Resources/Races/d20_custom",
		"res://Resources/Items/d20_custom",
		"res://Resources/Monsters",
		GameConstants.DOSSIER_SIGNES_DE_CHANCE,
	]
	for dossier in dossiers:
		var par_fichiers := GameConstants.fichiers_de(dossier)
		var par_utils := FileUtils.get_files_in_dir(dossier, ["tres"])
		_verifier(not par_fichiers.is_empty(), "« %s » n'est pas vide" % dossier)
		# ⚠️ `fichiers_de` descend dans les sous-dossiers, `get_files_in_dir` non : c'est donc une INCLUSION
		# qu'on vérifie — et c'est ce qui compte, le fichier que l'un voit doit être vu par l'autre.
		for chemin in par_utils:
			_verifier(par_fichiers.has(chemin), "« %s », vu par FileUtils, l'est aussi par fichiers_de" % chemin)
		# ⚠️ ET RIEN QUE DES RESSOURCES : un catalogue ne doit pas se remplir d'images ni de scripts.
		for chemin in par_fichiers:
			_egal(chemin.get_extension().to_lower(), "tres", "« %s » est bien une ressource" % chemin)

	_fin("Les deux listers de fichiers disent la même chose sur les dossiers du projet")


## ==============================================================================
## 2. UN DOSSIER RANGÉ COMME DANS UN BUILD
## ==============================================================================

## ⭐⭐ CE QUE FAIT UN BUILD, REFABRIQUÉ À LA MAIN : les fichiers portent le suffixe `.remap` que Godot leur
## donne dans un PCK (mesuré sur un paquet réellement écrit, pas supposé). Le lister doit voir le `.tres`
## DERRIÈRE ce suffixe — sinon le build part sans classes, sans races, sans états et sans signes.
func test_un_dossier_range_comme_dans_un_build() -> void:
	_debut("Un dossier rangé comme dans un build se lit quand même")

	_nettoyer()
	var decors: Array[String] = [
		"un.tres.remap", "deux.tres.remap", "sous/trois.tres.remap",
		"image.png.import", "script.gd", "note.txt",
	]
	DirAccess.make_dir_recursive_absolute(DOSSIER_D_ESSAI + "/sous")
	for nom in decors:
		var fichier := FileAccess.open(DOSSIER_D_ESSAI + "/" + nom, FileAccess.WRITE)
		_verifier(fichier != null, "Le décor d'essai s'écrit : %s" % nom)
		if fichier != null:
			fichier.store_string("décor")
			fichier.close()

	# ⚠️⚠️ LE CŒUR DU DÉFAUT, ÉCRIT NOIR SUR BLANC : les noms tels qu'un build les donne NE FINISSENT PAS
	# par « .tres ». C'est cette évidence qui a coûté un build entier, alors on la garde ici.
	for nom in ["un.tres.remap", "deux.tres.remap"]:
		_verifier(not nom.ends_with(".tres"), "« %s » ne finit pas par .tres — d'où le filtre affamé" % nom)

	var trouves := GameConstants.fichiers_de(DOSSIER_D_ESSAI)
	var attendus: Array[String] = [
		DOSSIER_D_ESSAI + "/un.tres",
		DOSSIER_D_ESSAI + "/deux.tres",
		DOSSIER_D_ESSAI + "/sous/trois.tres",
	]
	for attendu in attendus:
		_verifier(trouves.has(attendu), "Le lister voit « %s »" % attendu)
	_egal(trouves.size(), attendus.size(), "Et RIEN d'autre : ni l'image, ni le script, ni le .txt")

	# ⚠️ LE MÊME DOSSIER PAR L'AUTRE LISTER : les deux doivent le lire, sinon la divergence est de retour.
	var par_utils := FileUtils.get_files_in_dir(DOSSIER_D_ESSAI, ["tres"])
	_egal(par_utils.size(), 2, "FileUtils voit les deux ressources de la racine")
	for attendu in [DOSSIER_D_ESSAI + "/un.tres", DOSSIER_D_ESSAI + "/deux.tres"]:
		_verifier(par_utils.has(attendu), "…dont « %s »" % attendu)

	_nettoyer()
	_fin("Un dossier rangé comme dans un build se lit quand même")


## Le décor d'essai s'efface : le dossier ne survit pas à la suite.
func _nettoyer() -> void:
	if not DirAccess.dir_exists_absolute(DOSSIER_D_ESSAI):
		return
	for fichier in DirAccess.get_files_at(DOSSIER_D_ESSAI):
		DirAccess.remove_absolute(DOSSIER_D_ESSAI + "/" + fichier)
	if DirAccess.dir_exists_absolute(DOSSIER_D_ESSAI + "/sous"):
		for fichier in DirAccess.get_files_at(DOSSIER_D_ESSAI + "/sous"):
			DirAccess.remove_absolute(DOSSIER_D_ESSAI + "/sous/" + fichier)
		DirAccess.remove_absolute(DOSSIER_D_ESSAI + "/sous")
	DirAccess.remove_absolute(DOSSIER_D_ESSAI)
