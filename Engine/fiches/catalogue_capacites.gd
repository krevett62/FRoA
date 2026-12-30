class_name CatalogueCapacites
extends RefCounted

## Le catalogue des capacités du projet : un IDENTIFIANT → une FicheCapacite.
##
## Une classe ne retient que des identifiants (DefinitionClasse.capacites, dons_disponibles,
## sorts_disponibles, les choix de niveau) : ce catalogue les transforme en ressources, où qu'elles soient
## rangées. Les dossiers sont organisés par système (d100_ps4, d20_custom) et réorganisés librement :
## aucun chemin n'est figé ici, la fouille est RÉCURSIVE.
##
## L'identifiant d'un pouvoir EST le nom de son fichier (`FicheCapacite.id` = `_slug` du nom : « Black
## Wave » → black_wave). On indexe donc les fichiers sans les CHARGER, on ne charge que ce qu'on demande.
##
## Les fonctions sont STATIQUES et l'index est gardé en mémoire (static var), partagé par tout le jeu.

## Les racines du catalogue : les pouvoirs du classeur (`Resources/Powers`) et les sorts du d20
## (`Resources/Spells`). Les deux arbres doivent être fouillés, sinon les sorts rangés dans `Spells`
## n'existent pour personne.
##
## Quand deux fichiers se disputent un identifiant (les noms de fichiers sont uniques, pas les arbres), le
## DERNIER chemin alphabétique l'emporte : `Spells/d20_edited` bat `Spells/d20_custom`, qui bat `Powers/…`,
## ce qui fait survivre à un ré-import ce qui a été retouché à la main. La liste est TRIÉE avant d'être
## indexée, et l'écrasement est SIGNALÉ.
const DOSSIERS_RACINES: PackedStringArray = [
	"res://Resources/Powers",
	"res://Resources/Spells",
]

## identifiant (nom de fichier sans extension) → chemin
static var _chemins: Dictionary = {}
## identifiant → FicheCapacite déjà chargée
static var _chargees: Dictionary = {}
## nom « simplifié » (sans casse, sans accent, sans espace) → identifiant
static var _index_noms: Dictionary = {}
static var _toutes: Array[FicheCapacite] = []
## La catégorie et le système d'un fichier, lus sans le charger — chemin → { categorie, systeme }.
## Voir `_identite` : de quoi filtrer par catégorie sans ouvrir tout le catalogue et ses VFX.
static var _identites: Dictionary = {}


## ==============================================================================
## LECTURE
## ==============================================================================

## La capacité d'un identifiant : « black_wave ». Accepte aussi le NOM affiché (« Black Wave ») et
## n'importe quelle graphie approchante, pour qu'une faute de frappe dans une classe ne se traduise pas par
## un silence. Renvoie null si elle n'existe pas.
static func get_capacite(identifiant: String) -> FicheCapacite:
	if identifiant.is_empty():
		return null
	if _chargees.has(identifiant):
		return _chargees[identifiant]
	_resoudre()
	var id := identifiant
	if not _chemins.has(id):
		# Le nom du pouvoir a pu être écrit plutôt que son identifiant de fichier : on charge tout,
		# et les noms se rangent dans _index_noms au passage.
		get_toutes()
		id = str(_index_noms.get(_cle(identifiant), ""))
	if id.is_empty() or not _chemins.has(id):
		return null
	var ressource: Resource = load(str(_chemins[id]))
	if ressource is FicheCapacite:
		_chargees[id] = ressource
		return ressource
	return null


## Toutes les capacités du catalogue (chargées une fois). Seul chemin qui charge tout : les listes de choix
## en ont besoin pour filtrer par catégorie, par système ou par niveau.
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
## `systeme` < 0 = tous les systèmes (à n'utiliser que pour lister, jamais pour proposer un choix : les deux
## systèmes ne se mélangent pas dans une partie).
##
## ON NE CHARGE QUE LES FICHIERS QUI CORRESPONDENT : la catégorie et le système se lisent dans le texte du
## `.tres` sans ouvrir la ressource (voir `_identite`), ce qui évite d'emporter les scènes VFX et les
## textures de chaque fiche. `get_toutes()` reste la seule porte qui charge tout.
static func get_par_categorie(categorie: String, systeme: int = -1) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	_resoudre()
	for id in _chemins:
		if not _correspond_au_filtre(str(_chemins[id]), categorie, systeme):
			continue
		var cap := get_capacite(str(id))
		if cap != null:
			liste.append(cap)
	return liste


## Les identifiants d'une catégorie, SANS CHARGER AUCUNE FICHE : ce qu'un MENU de l'inspecteur demande
## (`DefinitionClasse`, `DefinitionBackground`, `DefinitionSousClasse` proposent les dons). Même ordre et
## même résultat que `get_par_categorie(categorie, systeme)` filtré sur les seuls `id`.
static func get_identifiants_par_categorie(categorie: String, systeme: int = -1) -> Array[String]:
	var ids: Array[String] = []
	_resoudre()
	for id in _chemins:
		if _correspond_au_filtre(str(_chemins[id]), categorie, systeme):
			ids.append(str(id))
	return ids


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
	_identites.clear()


## ==============================================================================
## INDEX (interne)
## ==============================================================================

static func _resoudre() -> void:
	if not _chemins.is_empty():
		return
	var trouves: Array[String] = []
	for racine in DOSSIERS_RACINES:
		_lister(racine, trouves)
	# ON TRIE TOUT AVANT D'INDEXER (la convention du catalogue des objets) : l'ordre du disque n'est pas
	# déterministe d'une machine à l'autre, et c'est lui qui déciderait quel fichier gagne quand deux arbres
	# portent le même identifiant. Triés, c'est le DERNIER chemin alphabétique qui gagne, partout.
	trouves.sort()
	for chemin in trouves:
		var id := chemin.get_file().get_basename()
		if _chemins.has(id) and str(_chemins[id]) != chemin:
			push_warning(
				"CatalogueCapacites : « %s » existe en deux endroits — %s remplace %s." % [
					id, chemin, str(_chemins[id])
				]
			)
		_chemins[id] = chemin


## Fouille RÉCURSIVE d'une racine : le catalogue est rangé en sous-dossiers par système, et il peut
## changer. On ne charge RIEN ici — on ne retient que les chemins (voir l'en-tête du fichier).
static func _lister(dossier: String, trouves: Array[String]) -> void:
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
				_lister(chemin, trouves)
		else:
			# À l'export, Godot renomme les ressources en « .tres.remap » : on nettoie le suffixe
			# pour que load() marche aussi bien dans l'éditeur que dans un jeu exporté.
			var propre := entree.trim_suffix(".remap").trim_suffix(".import")
			if propre.get_extension().to_lower() == "tres":
				trouves.append(chemin.trim_suffix(".remap").trim_suffix(".import"))
		entree = dir.get_next()
	dir.list_dir_end()


## Vrai si ce fichier du catalogue répond au filtre (catégorie vide = toutes ; `systeme` < 0 = tous).
static func _correspond_au_filtre(chemin: String, categorie: String, systeme: int) -> bool:
	var infos := _identite(chemin)
	if not categorie.is_empty() and str(infos.get("categorie", "")) != categorie:
		return false
	if systeme >= 0 and int(infos.get("systeme", -1)) != systeme:
		return false
	return true


## La catégorie et le système d'une fiche, SANS LA CHARGER : lus dans la section `[resource]` du `.tres`,
## avec les DÉFAUTS du script quand la ligne est absente (`categorie = "Sort"`, `systeme = D20`). C'est ce
## que `load()` garnirait dans ces deux champs ; le texte du fichier suffit, et n'emporte ni la fiche, ni sa
## scène VFX, ni ses textures.
##
## On ne lit que la section `[resource]` et on ignore ce qui est À L'INTÉRIEUR d'une chaîne multiligne : une
## description de sort ne doit pas pouvoir fabriquer une fausse catégorie.
## À l'export, un `.tres` peut avoir été converti en binaire : le texte est alors vide et on retombe sur
## `load()`.
static func _identite(chemin: String) -> Dictionary:
	if _identites.has(chemin):
		return _identites[chemin]
	var categorie := "Sort"
	var systeme := int(GameConstants.SystemeRegles.D20)
	var texte := FileAccess.get_file_as_string(chemin)
	if not texte.is_empty():
		var debut := texte.rfind("[resource]")
		if debut < 0:
			debut = 0
		var dans_une_chaine := false
		for ligne in texte.substr(debut).split("\n"):
			if not dans_une_chaine:
				if ligne.begins_with(Traduction.texte("CATALOGUE_CAPACITE_IDENTITE_TEXT")):
					var valeur := ligne.substr(Traduction.texte("CATALOGUE_CAPACITE_IDENTITE_TEXT").length()).strip_edges()
					if valeur.begins_with("\"") and valeur.ends_with("\"") and valeur.length() >= 2:
						categorie = valeur.substr(1, valeur.length() - 2)
				elif ligne.begins_with(Traduction.texte("CATALOGUE_CAPACITE_IDENTITE_TEXT_3")):
					var brut := ligne.substr(Traduction.texte("CATALOGUE_CAPACITE_IDENTITE_TEXT_3").length()).strip_edges()
					if brut.is_valid_int():
						systeme = brut.to_int()
			var i := 0
			while i < ligne.length():
				if ligne[i] == "\"" and (i == 0 or ligne[i - 1] != "\\"):
					dans_une_chaine = not dans_une_chaine
				i += 1
	else:
		var ressource: Resource = load(chemin)
		if ressource is FicheCapacite:
			categorie = (ressource as FicheCapacite).categorie
			systeme = int((ressource as FicheCapacite).systeme)
	var infos := {"categorie": categorie, "systeme": systeme}
	_identites[chemin] = infos
	return infos


## La forme « simplifiée » d'un texte : minuscules, sans accent, espaces et tirets en souligné. Même
## transformation que le `_slug` de l'import, pour que « Black Wave », « black-wave » et « black_wave »
## désignent le même pouvoir.
static func _cle(texte: String) -> String:
	var propre := texte.strip_edges().to_lower()
	propre = propre.replace("é", "e").replace("è", "e").replace("ê", "e").replace("ë", "e")
	propre = propre.replace("à", "a").replace("â", "a").replace("ä", "a")
	propre = propre.replace("î", "i").replace("ï", "i").replace("ô", "o").replace("ö", "o")
	propre = propre.replace("û", "u").replace("ù", "u").replace("ü", "u").replace("ç", "c")
	propre = propre.replace("'", "").replace("’", "")
	propre = propre.replace("-", "_").replace(" ", "_")
	return propre
