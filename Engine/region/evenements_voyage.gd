class_name EvenementsVoyage
extends RefCounted

## LE CATALOGUE DES ÉVÉNEMENTS DE VOYAGE — les `.tres` d'un dossier choisi par la partie.
##
## La partie nomme son dossier racine (`ConfigurationPartie.dossier_evenements_voyage`), et il porte deux
## sous-dossiers :
##   • `Major/` — les événements automatiques (effets, or, objets, combat) que les régions déclarent ;
##   • `Minor/` — les événements de « route calme » (épreuve de compétence et gain), tirés quand une étape
##     ne déclenche rien.
## Un jeu peut ainsi ranger SES événements dans son propre dossier et n'en voir que ceux-là. VIDE = le
## dossier d20 du projet (`DOSSIER_DEFAUT`), qui est aussi celui de toutes les configurations livrées.
##
## On ne copie aucune liste à tenir : le dossier fait le catalogue, comme pour les régions (`DefinitionsRegions`)
## et les quêtes (`Quetes`). Les sous-dossiers sont lus dans l'ordre trié des chemins : le résultat est le même
## d'une machine à l'autre.

const DOSSIER: String = "res://Resources/EvenementsVoyage"
const DOSSIER_DEFAUT: String = "res://Resources/EvenementsVoyage/d20"
const SOUS_DOSSIER_MAJEURS: String = "Major"
const SOUS_DOSSIER_MINEURS: String = "Minor"

static var _dossier_charge: String = ""
static var _cache_valide: bool = false
static var _majeurs: Array[EvenementVoyage] = []
static var _mineurs: Array[EvenementVoyage] = []


## Le dossier racine réellement lu : celui que la partie déclare, ou le dossier d20 du projet s'il est vide.
static func get_dossier() -> String:
	var dossier := ConfigurationPartie.get_active().dossier_evenements_voyage.strip_edges()
	return dossier if not dossier.is_empty() else DOSSIER_DEFAUT


## Oublie le catalogue lu : à appeler après avoir écrit ou changé les fichiers d'un dossier d'essai.
static func vider_le_cache() -> void:
	_majeurs.clear()
	_mineurs.clear()
	_dossier_charge = ""
	_cache_valide = false


## Les événements automatiques (`Major/`), triés par chemin de fichier.
static func get_majeurs() -> Array[EvenementVoyage]:
	_charger()
	var liste: Array[EvenementVoyage] = []
	for evenement in _majeurs:
		liste.append(evenement)
	return liste


## Les événements de route calme (`Minor/`), triés par chemin de fichier : c'est cette table que tire
## `Voyage.tirer_evenement_de_route_calme`.
static func get_mineurs() -> Array[EvenementVoyage]:
	_charger()
	var liste: Array[EvenementVoyage] = []
	for evenement in _mineurs:
		liste.append(evenement)
	return liste


## Un événement par son identifiant, qu'il soit majeur ou mineur. null s'il n'existe pas dans le dossier lu.
static func get_par_id(id: String) -> EvenementVoyage:
	if id.is_empty():
		return null
	_charger()
	for evenement in _majeurs:
		if evenement.id == id:
			return evenement
	for evenement in _mineurs:
		if evenement.id == id:
			return evenement
	return null


static func _charger() -> void:
	var dossier := get_dossier()
	if _cache_valide and _dossier_charge == dossier:
		return
	_cache_valide = true
	_dossier_charge = dossier
	_majeurs.clear()
	_mineurs.clear()
	_majeurs = _lire(dossier.path_join(SOUS_DOSSIER_MAJEURS))
	_mineurs = _lire(dossier.path_join(SOUS_DOSSIER_MINEURS))


## Les événements d'un dossier, triés : un fichier d'un autre genre est ignoré sans erreur (comme dans
## `DefinitionsRegions`, le dossier peut contenir autre chose).
static func _lire(sous_dossier: String) -> Array[EvenementVoyage]:
	var liste: Array[EvenementVoyage] = []
	if not DirAccess.dir_exists_absolute(sous_dossier):
		return liste
	var chemins := GameConstants.fichiers_de(sous_dossier)
	chemins.sort()
	for chemin in chemins:
		var charge := load(chemin)
		if charge is EvenementVoyage:
			liste.append(charge as EvenementVoyage)
	return liste
