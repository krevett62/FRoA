class_name Ressources
extends RefCounted

## LE CATALOGUE DES RESSOURCES DU CAMP — lu dans le dossier déclaré par la partie
## (`ConfigurationPartie.dossier_ressources`, vide = `Resources/Ressources`).
##
## Une partie lit un seul dossier à la fois, comme pour les classes ou les événements de voyage. Un dossier
## nommé mais vide donne un catalogue vide ; un champ vide retombe sur celui du projet.

const DOSSIER: String = "res://Resources/Ressources"

static var _cache_par_dossier: Dictionary = {}


static func get_dossier() -> String:
	var dossier := ConfigurationPartie.get_active().dossier_ressources.strip_edges()
	return dossier if not dossier.is_empty() else DOSSIER


static func vider_le_cache() -> void:
	_cache_par_dossier.clear()


static func _charger() -> Array[FicheRessource]:
	var dossier := get_dossier()
	if _cache_par_dossier.has(dossier):
		return _cache_par_dossier[dossier]
	var liste: Array[FicheRessource] = []
	for chemin in GameConstants.fichiers_de(dossier):
		var fiche := load(chemin) as FicheRessource
		if fiche == null:
			push_warning("Ressource illisible : %s" % chemin)
			continue
		if fiche.id.is_empty():
			push_warning("Ressource sans identifiant : %s" % chemin)
			continue
		liste.append(fiche)
	liste.sort_custom(func(a: FicheRessource, b: FicheRessource) -> bool:
		if a.ordre != b.ordre:
			return a.ordre < b.ordre
		return a.id < b.id
	)
	_cache_par_dossier[dossier] = liste
	return liste


## Toutes les ressources du dossier, dans leur ordre d'affichage.
static func get_toutes() -> Array[FicheRessource]:
	var copie: Array[FicheRessource] = []
	copie.assign(_charger())
	return copie


static func get_par_id(id: String) -> FicheRessource:
	if id.is_empty():
		return null
	for fiche in _charger():
		if fiche.id == id:
			return fiche
	return null


static func existe(id: String) -> bool:
	return get_par_id(id) != null


static func get_ids() -> Array[String]:
	var ids: Array[String] = []
	for fiche in _charger():
		ids.append(fiche.id)
	return ids


static func get_nom(id: String) -> String:
	var fiche := get_par_id(id)
	return fiche.get_nom_affiche() if fiche != null else id


static func get_nom_court(id: String) -> String:
	var fiche := get_par_id(id)
	return fiche.get_nom_court_affiche() if fiche != null else id


static func get_prix(id: String) -> int:
	var fiche := get_par_id(id)
	return fiche.prix if fiche != null else 0


static func get_depart(id: String) -> int:
	var fiche := get_par_id(id)
	return fiche.depart if fiche != null else 0


## Ce que la guilde possède au début, ressource par ressource, dans l'ordre du catalogue. C'est la seule
## façon de lire un départ : `GameState.reinitialiser_les_ressources` et le chargement passent par ici.
static func get_ressources_depart() -> Dictionary:
	var depart: Dictionary = {}
	for fiche in _charger():
		depart[fiche.id] = fiche.depart
	return depart
