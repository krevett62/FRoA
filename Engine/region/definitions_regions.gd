class_name DefinitionsRegions

## Le catalogue des régions : chaque région est une fiche (`FicheRegion`) déposée dans
## `res://Resources/Regions`, comme DefinitionsSites pour les lieux et FicheItem pour les marchandises.
##
## Le monde n'est pas ici : il n'a pas de fiche à lui, il EST l'ensemble des régions reliées entre elles
## par leurs portes (voir LiaisonRegion). Ce fichier ne fait que les LIRE sur le disque.

const DOSSIER_REGIONS: String = "res://Resources/Regions"

## Le dossier réellement lu. Modifiable, comme `GameState.dossier_sauvegardes` et `Options.chemin` : un
## appelant peut ainsi lire ses propres régions dans un dossier à lui.
static var dossier_regions: String = DOSSIER_REGIONS


## Toutes les régions du projet, par ordre de nom
static func get_tous() -> Array[FicheRegion]:
	var regions: Array[FicheRegion] = []
	for chemin in FileUtils.get_files_in_dir(dossier_regions, ["tres"]):
		# On ignore ce qui n'est pas une région, sans erreur : le dossier peut contenir autre chose. Une
		# affectation typée ferait une erreur d'exécution qui ferait tomber toute la liste — donc disparaître
		# les portes, qui ne trouvent plus leur région.
		var charge := load(chemin)
		if charge is FicheRegion:
			regions.append(charge)
	regions.sort_custom(func(a, b): return a.nom < b.nom)
	return regions


## Une région, par son identifiant — null si elle n'existe pas (une porte qui la viserait ne se dessine pas).
static func get_region(id: String) -> FicheRegion:
	if id.is_empty():
		return null
	for region in get_tous():
		if region.id == id:
			return region
	return null


## La région par défaut : CELLE QUI PORTE LE LIEU DE DÉPART DU JEU, où commence une nouvelle partie. Elle
## reçoit aussi une sauvegarde dont la région a disparu.
##
## Et non la première par ordre alphabétique : où l'on commence, c'est le LIEU DE DÉPART qui le dit (voir
## `FicheSite.site_de_depart`), pas l'alphabet. On interroge donc le catalogue des lieux, puis on cherche
## la région qui DÉCLARE ce lieu. Si aucune ne le déclare, on retombe sur la première par ordre de nom
## (filet, pas règle).
static func get_region_par_defaut() -> FicheRegion:
	var depart := DefinitionsSites.get_site_de_depart()
	if depart != null:
		for region in get_tous():
			if region.get_site(depart.id) != null:
				return region
	var regions := get_tous()
	return regions[0] if not regions.is_empty() else null


## Une porte d'une région, par son identifiant — null si elle n'y est pas (porte supprimée entre deux
## parties). Pendant de `FicheRegion.get_site` pour les lieux : il permet à une équipe de SE TENIR sur une
## porte (voir `PartyData.porte_id`) ou d'en viser une (`voyage_porte_id`) sans recopier un point de carte.
static func get_liaison(region: FicheRegion, id: String) -> LiaisonRegion:
	if region == null or id.is_empty():
		return null
	for liaison in region.liaisons:
		if liaison != null and liaison.id == id:
			return liaison
	return null


## Les portes utilisables d'une région (voir LiaisonRegion) : celles dont la région d'arrivée existe
## vraiment. Une porte qui pointe vers une région pas encore écrite ne se dessine pas.
##
## La résolution se fait ici et pas dans FicheRegion : ce fichier est le seul qui connaît les régions entre
## elles, et FicheRegion se citer lui-même ferait une boucle de ressources
## (FicheRegion → LiaisonRegion → DefinitionsRegions → FicheRegion).
static func get_liaisons_utilisables(region: FicheRegion) -> Array[LiaisonRegion]:
	var liste: Array[LiaisonRegion] = []
	if region == null:
		return liste
	for liaison in region.liaisons:
		if liaison != null and get_region(liaison.region_cible) != null:
			liste.append(liaison)
	return liste
