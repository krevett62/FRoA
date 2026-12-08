class_name DefinitionsRegions

## ⭐⭐⭐ LE CATALOGUE DES RÉGIONS — chaque région est une fiche (FicheRegion) déposée dans
## **res://Resources/Regions**. Même principe que DefinitionsSites pour les lieux et FicheItem pour les
## marchandises.
##
## ⚠️ LE MONDE N'EST PAS ICI : il n'a pas de fiche à lui, il EST l'ensemble des régions reliées entre elles
## par leurs portes (voir LiaisonRegion). Ce fichier ne fait que les LIRE sur le disque.

const DOSSIER_REGIONS: String = "res://Resources/Regions"

## Le dossier réellement lu. ⚠️ Modifiable, exactement comme `GameState.dossier_sauvegardes` et
## `Options.chemin` : c'est ainsi qu'un TEST fabrique ses propres régions dans un dossier à lui, au lieu de
## lire celles du joueur (voir Tests/test_regions_et_liaisons.gd).
static var dossier_regions: String = DOSSIER_REGIONS


## Toutes les régions du projet, par ordre de nom
static func get_tous() -> Array[FicheRegion]:
	var regions: Array[FicheRegion] = []
	for chemin in FileUtils.get_files_in_dir(dossier_regions, ["tres"]):
		# ⚠️⚠️ ON IGNORE CE QUI N'EST PAS UNE RÉGION, SANS ERREUR : le dossier peut contenir autre chose — une
		# sauvegarde égarée, un essai, un fichier posé là par mégarde. `var region: FicheRegion = load(...)`
		# ferait une ERREUR d'exécution que le projet traite comme un échec (et qui, ici, fait tomber toute la
		# liste — donc disparaître les portes, qui ne trouvent plus leur région). On regarde avant de ranger.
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


## La région par défaut : CELLE QUI PORTE LE LIEU DE DÉPART DU JEU — c'est-à-dire la région où commence une
## nouvelle partie. C'est elle aussi qui reçoit une partie d'avant les régions, ou une sauvegarde dont la
## région a disparu.
##
## ⚠️⚠️ ET NON LA PREMIÈRE PAR ORDRE ALPHABÉTIQUE, comme c'était le cas jusqu'au 7 déc. 2026 — c'était un
## piège : ajouter une région dont le nom commence plus tôt (« Les Hautes Terres », à côté des « Terres
## Oubliées ») déplaçait SILENCIEUSEMENT le démarrage de toutes les parties, et celui d'une trentaine de
## suites de tests avec. Un catalogue se lit par ordre de nom, mais ce n'est pas une règle du jeu : où l'on
## commence, c'est le LIEU DE DÉPART qui le dit (voir FicheSite.site_de_depart), pas l'alphabet.
##
## ⭐ On interroge donc le catalogue des lieux, puis on cherche la région qui DÉCLARE ce lieu. Si aucune ne le
## déclare (un lieu du catalogue qui n'appartient à aucune région), on retombe sur la première par ordre de
## nom : c'est l'ancien comportement, gardé comme filet plutôt que comme règle.
static func get_region_par_defaut() -> FicheRegion:
	var depart := DefinitionsSites.get_site_de_depart()
	if depart != null:
		for region in get_tous():
			if region.get_site(depart.id) != null:
				return region
	var regions := get_tous()
	return regions[0] if not regions.is_empty() else null


## ⭐⭐⭐ UNE PORTE D'UNE RÉGION, PAR SON IDENTIFIANT — null si elle n'y est pas (une porte supprimée entre
## deux parties). C'est le pendant de `FicheRegion.get_site` pour les lieux, et c'est ce qui permet à une
## équipe de SE TENIR sur une porte (voir PartyData.porte_id) ou d'en viser une (voyage_porte_id) sans
## recopier un point de carte dans la partie.
static func get_liaison(region: FicheRegion, id: String) -> LiaisonRegion:
	if region == null or id.is_empty():
		return null
	for liaison in region.liaisons:
		if liaison != null and liaison.id == id:
			return liaison
	return null


## ⭐⭐⭐ LES PORTES UTILISABLES D'UNE RÉGION (voir LiaisonRegion) : celles dont la région d'arrivée existe
## vraiment. Une porte qui pointe vers une région pas encore écrite ne se dessine donc pas, au lieu de mener
## nulle part.
##
## ⚠️⚠️ C'EST ICI QUE LA RÉSOLUTION SE FAIT, et pas dans FicheRegion : ce fichier est le seul qui connaît les
## régions entre elles, et FicheRegion se citer lui-même ferait une boucle de ressources
## (FicheRegion → LiaisonRegion → DefinitionsRegions → FicheRegion). Un fichier de données reste une donnée.
static func get_liaisons_utilisables(region: FicheRegion) -> Array[LiaisonRegion]:
	var liste: Array[LiaisonRegion] = []
	if region == null:
		return liste
	for liaison in region.liaisons:
		if liaison != null and get_region(liaison.region_cible) != null:
			liste.append(liaison)
	return liste
