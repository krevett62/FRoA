class_name CatalogueCapacites
extends RefCounted

## LE CATALOGUE DES CAPACITÉS DU PROJET : un IDENTIFIANT → une FicheCapacite.
##
## Une classe ne retient que des identifiants (DefinitionClasse.capacites, dons_disponibles,
## sorts_disponibles, les choix de niveau) : c'est ce catalogue qui les transforme en ressources,
## où qu'elles soient rangées. L'auteur range son catalogue par système (d100_ps4, d20_custom)
## et le réorganise quand il veut : AUCUN chemin n'est donc figé ici, la fouille est RÉCURSIVE.
##
## L'identifiant d'un pouvoir EST le nom de son fichier — l'import le fabrique avec son `_slug`
## (« Black Wave » → black_wave.tres, et FicheCapacite.id vaut black_wave). On indexe donc les
## fichiers sans les CHARGER, et on ne charge que ce qu'on demande : un catalogue de 192 pouvoirs
## ne coûte rien au démarrage.
##
## Les fonctions sont STATIQUES et l'index est gardé en mémoire (static var) : le catalogue est
## partagé par tout le jeu, comme DefinitionClasse l'est par DefinitionsPersonnage.

const DOSSIER_RACINE: String = "res://Resources/Powers"

## identifiant (nom de fichier sans extension) → chemin
static var _chemins: Dictionary = {}
## identifiant → FicheCapacite déjà chargée
static var _chargees: Dictionary = {}
## nom « simplifié » (sans casse, sans accent, sans espace) → identifiant
static var _index_noms: Dictionary = {}
static var _toutes: Array[FicheCapacite] = []


## ==============================================================================
## LECTURE
## ==============================================================================

## La capacité d'un identifiant : « black_wave ». Accepte aussi le NOM affiché (« Black Wave »)
## et n'importe quelle graphie approchante, pour qu'une faute de frappe dans une classe ne se
## traduise pas par un silence. Renvoie null si elle n'existe pas.
static func get_capacite(identifiant: String) -> FicheCapacite:
	if identifiant.is_empty():
		return null
	if _chargees.has(identifiant):
		return _chargees[identifiant]
	_resoudre()
	var id := identifiant
	if not _chemins.has(id):
		# L'auteur a pu écrire le nom du pouvoir plutôt que son identifiant de fichier : on
		# charge tout, et les noms se rangent dans _index_noms au passage.
		get_toutes()
		id = str(_index_noms.get(_cle(identifiant), ""))
	if id.is_empty() or not _chemins.has(id):
		return null
	var ressource: Resource = load(str(_chemins[id]))
	if ressource is FicheCapacite:
		_chargees[id] = ressource
		return ressource
	return null


## TOUTES les capacités du catalogue (chargées une fois). C'est le seul chemin qui charge tout :
## les listes de choix en ont besoin pour filtrer par catégorie, par système ou par niveau.
static func get_toutes() -> Array[FicheCapacite]:
	if not _toutes.is_empty():
		return _toutes
	_resoudre()
	for id in _chemins:
		var cap := get_capacite(str(id))
		if cap == null:
			continue
		_toutes.append(cap)
		_index_noms[_cle(cap.nom)] = str(id)
	return _toutes


## Les capacités d'une CATÉGORIE (« Sort », « Don », « Compétence ») et d'un SYSTÈME de règles.
## `systeme` < 0 = tous les systèmes (à n'utiliser que pour lister, jamais pour proposer un
## choix : les deux systèmes ne se mélangent pas dans une partie).
static func get_par_categorie(categorie: String, systeme: int = -1) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in get_toutes():
		if not categorie.is_empty() and cap.categorie != categorie:
			continue
		if systeme >= 0 and int(cap.systeme) != systeme:
			continue
		liste.append(cap)
	return liste


## Le nombre de capacités connues, sans les charger : ce que l'index a trouvé sur le disque.
static func get_nombre_de_fichiers() -> int:
	_resoudre()
	return _chemins.size()


## Vide les caches. Utile à un TEST qui vient d'ajouter ou de retirer des fichiers.
static func vider_cache() -> void:
	_chemins.clear()
	_chargees.clear()
	_index_noms.clear()
	_toutes.clear()


## ==============================================================================
## INDEX (interne)
## ==============================================================================

static func _resoudre() -> void:
	if not _chemins.is_empty():
		return
	_fouiller(DOSSIER_RACINE)


## Fouille RÉCURSIVE : le catalogue est rangé en sous-dossiers par système, et il peut changer.
static func _fouiller(dossier: String) -> void:
	var dir := DirAccess.open(dossier)
	if dir == null:
		# Un dossier absent n'est pas une erreur : le catalogue peut être vide au début d'un
		# projet. On le signale sans casser quoi que ce soit.
		if not DirAccess.dir_exists_absolute(dossier):
			push_warning("CatalogueCapacites : dossier introuvable (%s)." % dossier)
		return
	dir.list_dir_begin()
	var entree := dir.get_next()
	while entree != "":
		var chemin := dossier.path_join(entree)
		if dir.current_is_dir():
			if not entree.begins_with("."):
				_fouiller(chemin)
		else:
			# À l'export, Godot renomme les ressources en « .tres.remap » : on nettoie le suffixe
			# pour que load() marche aussi bien dans l'éditeur que dans un jeu exporté.
			var propre := entree.trim_suffix(".remap").trim_suffix(".import")
			if propre.get_extension().to_lower() == "tres":
				_chemins[propre.get_basename()] = chemin.trim_suffix(".remap").trim_suffix(".import")
		entree = dir.get_next()
	dir.list_dir_end()


## La forme « simplifiée » d'un texte : minuscules, sans accent, espaces et tirets en souligné.
## C'est la même transformation que le `_slug` de l'import, pour que « Black Wave », « black-wave »
## et « black_wave » désignent le même pouvoir.
static func _cle(texte: String) -> String:
	var propre := texte.strip_edges().to_lower()
	propre = propre.replace("é", "e").replace("è", "e").replace("ê", "e").replace("ë", "e")
	propre = propre.replace("à", "a").replace("â", "a").replace("ä", "a")
	propre = propre.replace("î", "i").replace("ï", "i").replace("ô", "o").replace("ö", "o")
	propre = propre.replace("û", "u").replace("ù", "u").replace("ü", "u").replace("ç", "c")
	propre = propre.replace("'", "").replace("’", "")
	propre = propre.replace("-", "_").replace(" ", "_")
	return propre
