class_name CatalogueObjets

## Le catalogue des objets, indexé par identifiant.
##
## Une table de DONNÉES (les événements de route calme de `constants.gd`, etc.) nomme un objet par son
## identifiant — « potion_of_healing » — parce qu'une constante ne peut pas porter une ressource `.tres`
## sans lier le code au catalogue. Comme DefinitionsSites et DefinitionsRegions, le catalogue est LU SUR LE
## DISQUE, pas écrit ici.
##
## Le SYSTÈME filtre : un objet d'un dossier « d100 » n'a rien à faire dans une partie en d20 (règle de
## `GameConstants.systeme_du_chemin`) ; un fichier au chemin MUET est montré à tout le monde.
## Le catalogue est GARDÉ EN MÉMOIRE : un objet qu'on vient d'écrire n'apparaît qu'après `vider_le_cache`.

const DOSSIER: String = "res://Resources/Items"

## Les objets par identifiant ; le RANG de celui qu'on a gardé (0 = du système de la partie, 1 = chemin
## muet, qui répond si personne d'autre ne répond, 2 = d'un autre système) ; et TOUS les chemins qui portent
## un identifiant, pour pouvoir DIRE les doublons (voir get_doublons).
static var _par_id: Dictionary = {}
static var _rang: Dictionary = {}
static var _chemins_par_id: Dictionary = {}
static var _chemin_gagnant: Dictionary = {}


## Le chemin du FICHIER qui a répondu pour un identifiant (vide s'il est inconnu) : de quoi dire lequel des
## deux objets a gagné.
static func get_chemin(id_objet: String) -> String:
	var item := get_par_id(id_objet)
	if item == null:
		return ""
	return str(_chemin_gagnant.get(id_objet, ""))


## L'objet d'un identifiant, ou null s'il n'existe pas (ou pas pour ce système-là).
static func get_par_id(id_objet: String) -> FicheItem:
	if id_objet.is_empty():
		return null
	if _par_id.is_empty():
		_construire()
	var item: FicheItem = _par_id.get(id_objet, null)
	return item


## L'identifiant existe-t-il ? C'est la question que posent les tables, qui doivent dire un objet inconnu
## plutôt que le découvrir en pleine partie.
static func existe(id_objet: String) -> bool:
	return get_par_id(id_objet) != null


## Trouver un objet par ce qu'on a sous les yeux, et pas seulement par son identifiant exact : ce qu'on
## écrit à la main dans une fiche est souvent le NOM AFFICHÉ ou le chemin du fichier.
##
## Ce qui est accepté, dans cet ordre :
##   1. l'IDENTIFIANT exact — le cas normal, celui de toutes les tables du jeu ;
##   2. un CHEMIN `res://…` — le fichier lui-même ;
##   3. un identifiant écrit avec son extension ou son dossier (« d20_edited/potion_of_healing.tres ») ;
##   4. le NOM AFFICHÉ, sans tenir compte de la casse.
##
## C'est une TOLÉRANCE : rien n'est deviné. Si deux objets du même rang portent le nom demandé, on refuse
## (voir `_par_nom_affiche`). `get_par_id` reste la porte STRICTE, celle des tables du jeu.
static func trouver(designation: String) -> FicheItem:
	var texte := designation.strip_edges()
	if texte.is_empty():
		return null
	# 1. L'identifiant exact.
	var exact := get_par_id(texte)
	if exact != null:
		return exact
	# 2. Un chemin de fichier : on prend ce fichier-là.
	if texte.begins_with("res://"):
		var par_chemin: FicheItem = load(texte)
		return par_chemin
	# 3. Un identifiant écrit avec son extension, ou précédé de son dossier.
	var dernier := texte.get_file().trim_suffix(".tres")
	if dernier != texte:
		var par_fichier := get_par_id(dernier)
		if par_fichier != null:
			return par_fichier
	# 4. Le nom affiché.
	return _par_nom_affiche(texte)


## Le seul objet qui porte ce nom (insensible à la casse), en préférant celui du SYSTÈME DE LA PARTIE.
## DEUX OBJETS DU MÊME RANG ET L'ON REFUSE : c'est un défaut de données (voir get_doublons_ambigus).
static func _par_nom_affiche(texte: String) -> FicheItem:
	var cherche := texte.to_lower()
	var trouves: Array[FicheItem] = []
	for item: FicheItem in get_tous():
		if item == null:
			continue
		if item.get_nom_affiche().to_lower() == cherche or item.nom.to_lower() == cherche:
			trouves.append(item)
	if trouves.size() == 1:
		return trouves[0]
	if trouves.is_empty():
		return null
	var meilleur := 99
	var gagnants: Array[FicheItem] = []
	for item in trouves:
		# Le rang est celui que la construction a déjà calculé : pas besoin de redemander le système.
		var rang := int(_rang.get(item.id, 99))
		if rang < meilleur:
			meilleur = rang
			gagnants = [item]
		elif rang == meilleur:
			gagnants.append(item)
	return gagnants[0] if gagnants.size() == 1 else null


## Tout le catalogue, trié par nom affiché.
static func get_tous() -> Array[FicheItem]:
	if _par_id.is_empty():
		_construire()
	var tous: Array[FicheItem] = []
	for item: FicheItem in _par_id.values():
		if item != null:
			tous.append(item)
	tous.sort_custom(func(a: FicheItem, b: FicheItem) -> bool:
		return a.get_nom_affiche() < b.get_nom_affiche()
	)
	return tous


## Les doublons : tous les identifiants portés par PLUSIEURS fichiers, avec leurs chemins. Un doublon n'est
## pas toujours une faute — un « dagger » du d100 et un du d20 cohabitent, c'est le SYSTÈME qui tranche.
## Voir `get_doublons_ambigus` pour ceux qui posent vraiment problème.
static func get_doublons() -> Dictionary:
	if _chemins_par_id.is_empty():
		_construire()
	var doublons: Dictionary = {}
	for id in _chemins_par_id:
		var liste: Array = _chemins_par_id[id]
		if liste.size() > 1:
			doublons[id] = liste.duplicate()
	return doublons


## Les doublons AMBIGUS : ceux que le SYSTÈME NE PEUT PAS départager, deux fichiers DU MÊME RANG (en
## pratique deux objets du même dossier logique). Là c'est le tri des chemins qui tranche : un DÉFAUT DE
## DONNÉES (un fichier recopié, ou un import qui recrée un objet déplacé).
static func get_doublons_ambigus() -> Dictionary:
	if _chemins_par_id.is_empty():
		_construire()
	var systeme := int(GameState.systeme_de_regles)
	var ambigus: Dictionary = {}
	for id in get_doublons():
		var rangs_vus := {}
		for chemin in (_chemins_par_id[id] as Array):
			var rang := _rang_de(str(chemin), systeme)
			if rangs_vus.has(rang):
				ambigus[id] = (_chemins_par_id[id] as Array).duplicate()
				break
			rangs_vus[rang] = true
	return ambigus


## Les chemins qui portent un identifiant (vide s'il est inconnu) : de quoi écrire un rapport lisible.
static func get_chemins(id_objet: String) -> Array:
	if _chemins_par_id.is_empty():
		_construire()
	return (_chemins_par_id.get(id_objet, []) as Array).duplicate()


## À appeler après avoir écrit un objet (l'éditeur, l'arène) : le prochain accès relira le disque.
static func vider_le_cache() -> void:
	_par_id = {}
	_rang = {}
	_chemins_par_id = {}
	_chemin_gagnant = {}


## Le rang d'un chemin : 0 = le système de la partie, 1 = chemin muet (il répond si personne d'autre ne
## répond), 2 = un autre système.
static func _rang_de(chemin: String, systeme: int) -> int:
	var du_chemin := GameConstants.systeme_du_chemin(chemin)
	if du_chemin == -1:
		return 1
	return 0 if du_chemin == systeme else 2


## ==============================================================================
## LA RÈGLE DU DOUBLON — ÉCRITE ICI, ET PAS LAISSÉE AU HASARD DU DISQUE
## ==============================================================================
## Deux objets peuvent porter le même identifiant (un objet DÉPLACÉ de `d20_custom` vers `d20_edited` et
## recréé dans son dossier d'origine par un import). Ce qui gagne, dans cet ordre :
##   1. L'OBJET DU SYSTÈME DE LA PARTIE : un « dagger » du d100 ne répond pas à la place du d20 ;
##   2. À RANG ÉGAL, LE DERNIER CHEMIN DANS L'ORDRE ALPHABÉTIQUE : `d20_edited/` bat `d20_custom/`, donc un
##      objet retouché à la main l'emporte sur le même objet recréé par un import.
##
## L'ORDRE DU DISQUE N'EST PAS DÉTERMINISTE d'une machine à l'autre : on TRIE les chemins avant de
## construire. Les références d'une ressource à une autre passent par l'UID, et une sauvegarde écrit l'objet
## EN ENTIER : seul ce qui cherche un objet PAR IDENTIFIANT est concerné, ce catalogue.
static func _construire() -> void:
	_par_id = {}
	_rang = {}
	_chemins_par_id = {}
	_chemin_gagnant = {}
	var systeme := int(GameState.systeme_de_regles)
	var chemins := GameConstants.fichiers_de(DOSSIER)
	chemins.sort()
	for chemin in chemins:
		var item: FicheItem = load(chemin)
		if item == null or item.id.is_empty():
			continue
		if not _chemins_par_id.has(item.id):
			_chemins_par_id[item.id] = []
		(_chemins_par_id[item.id] as Array).append(chemin)
		var rang := _rang_de(chemin, systeme)
		# À RANG ÉGAL, LE DERNIER CHEMIN L'EMPORTE : on ne remplace que si le nouveau est au moins aussi
		# bon — « strictement meilleur » est le seul cas où l'on garde celui d'avant.
		if _par_id.has(item.id) and int(_rang[item.id]) < rang:
			continue
		_par_id[item.id] = item
		_rang[item.id] = rang
		_chemin_gagnant[item.id] = chemin
