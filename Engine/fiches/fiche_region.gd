class_name FicheRegion
extends Resource

## La case « aucune » : ce qu'on passe à `get_evenements_du_moment` pour demander les tables de la RÉGION
## (sans zone). Aucune case réelle n'a jamais ces coordonnées.
const AUCUNE_CASE: Vector2i = Vector2i(-2147483647, -2147483647)

## Une région — et non un « monde » : le monde est l'ensemble des régions reliées entre elles, il n'a pas de
## fiche à lui, il EST le graphe.
##
##   • la région (ce fichier) porte sa GRILLE HEXAGONALE (`largeur_grille`, `hauteur_grille`, ses biomes), son
##     image de fond facultative (`fond_carte`), ses événements de voyage et ses fonds de combat, et ce qui la
##     rend modulaire :
##       – ses lieux (`sites`, des `FicheSite`), chacun avec sa CASE sur la grille (`FicheSite.case_carte`) ;
##       – ses portes (`liaisons`, des `LiaisonRegion`), chacune avec sa CASE sur la grille
##         (`LiaisonRegion.case_depart`) et son arrivée dans une AUTRE région (`region_cible` + `site_arrivee`).
##
## LE VOYAGE EST HEXAGONAL : une case = un hexagone (`GrilleHexagonale`, pointy-top odd-r, la même convention
## que le `TileSet` hexagone du projet). Chaque case peinte d'un TERRAIN (`FicheTypeDeTerrain`, celui du plateau
## tactique : sa section Hexcrawl porte `cout_heures`, `est_franchissable_en_hexcrawl()` et les décors de combat
## jour/nuit) coûte `cout_heures` heures à traverser ; une case non peinte coûte `cout_heures_par_case`. Le
## chemin le moins coûteux se demande à `Voyage.chemin`.
##
## LES TERRAINS SONT UNE DONNÉE, PAS UN DESSIN : ils viennent de la grille interne (`biomes` + `biomes_cases`)
## tant que la région n'a pas de carte peinte, puis des `ZoneDeTerrain` de sa carte peinte (`carte_peinte`, lue
## par `CarteRegionale`). Le DESSIN de la carte, lui, est peint séparément : les `TileMapLayer` de la scène
## peinte quand il y en a une, sinon l'image `fond_carte` qui reste le fond d'affichage.
##
## Une région sans grille déclarée (`largeur_grille` ou `hauteur_grille` à 0) est une PLAINE OUVERTE : toutes
## ses cases existent, aucune n'a de biome, et chacune coûte `cout_heures_par_case` heures. C'est le filet des
## fiches écrites avant la grille (et des essais qui n'en ont pas besoin).
##
## Donnée pure : le moteur (Voyage) lit ces valeurs, l'écran de carte les affiche. Une région = un fichier .tres
## dans res://Resources/Regions.

@export_group("Identité")
## L'identifiant de la région (le slug) : celui que les liaisons entre régions et les sauvegardes citent.
@export var id: String = ""
## Le nom que le joueur lit sur la carte.
@export var nom: String = Traduction.texte("REGION_STRING_TEXT")
## Une phrase pour l'auteur : ce qu'on trouve ici. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Image de fond FACULTATIVE de la carte, purement décorative : elle est étirée sur le rectangle de la grille
## (voir `get_taille_carte`) et ne porte plus aucune coordonnée. Les lieux et les portes vivent sur les cases de
## la grille hexagonale (`FicheSite.case_carte`, `LiaisonRegion.case_depart`).
##
## Elle est le FOND D'AFFICHAGE tant que la région n'a pas de carte peinte (`carte_peinte`) : dès qu'une scène
## peinte est déclarée, c'est son dessin qui s'affiche et l'image s'efface.
@export var fond_carte: Texture2D

@export_group("Carte hexagonale")
## Taille de la grille en hexagones. 0 = aucune grille (plaine ouverte : voir l'en-tête du fichier).
@export_range(0, 80) var largeur_grille: int = 0
@export_range(0, 80) var hauteur_grille: int = 0
## Largeur plat-à-plat d'un hexagone en pixels, telle qu'elle est dessinée sur la carte et lue par le lecteur
## de coordonnées. C'est aussi l'échelle du TileSet hexagone (176 px rescalés) : le monde est en `taille_hex`.
@export_range(8.0, 256.0, 1.0) var taille_hex: float = 64.0
## Coût d'entrée d'une case SANS biome peint, en heures de marche. 0 ou moins = infranchissable.
@export_range(0.0, 24.0, 0.25) var cout_heures_par_case: float = 0.5
## La GRILLE INTERNE des terrains de la région : les `FicheTypeDeTerrain` du catalogue
## (`res://Resources/Terrains`, les mêmes fiches que le plateau tactique) que `biomes_cases` cite par leur
## index. Elle porte les CARACTÉRISTIQUES du terrain (coût d'entrée en heures, franchise, décors de combat) et
## ne dessine RIEN.
##
## Elle répond TANT QUE la région n'a pas de carte peinte, ou quand sa carte peinte ne pose aucune zone (voir
## `get_biome`) : c'est le repli « image 2D en fond d'affichage, valeurs calculées sur la grille ».
## Le nom du champ reste « biomes » pour ne pas perdre un calque déjà écrit dans un .tres.
@export var biomes: Array[FicheTypeDeTerrain] = []
## Le calque PEINT de la grille interne : `Vector2i` → index dans `biomes`. Une case absente prend
## `cout_heures_par_case`.
@export var biomes_cases: Dictionary = {}
## La CARTE PEINTE de la région, facultative : une scène de `res://Scenes/Maps/Regions` (un `TileMapLayer`
## hexagone peint à la main + des `ZoneDeTerrain` qui posent les terrains — voir `CarteRegionale`).
##
## NULLE (le défaut) = rien n'est peint encore : l'écran montre l'image `fond_carte` en fond d'affichage et
## calcule les valeurs de terrain sur la grille interne (`biomes_cases`). Une scène déclarée remplace l'image
## par son DESSIN (ses couches de tuiles), et ses zones remplacent `biomes_cases` comme source des terrains —
## une scène qui ne pose aucune zone laisse la grille interne répondre.
@export var carte_peinte: PackedScene = null

@export_group("Zones de voyage")
## Les zones peintes sur la carte (les mêmes cases qu'un donjon : une table d'événements par zone).
@export var zones: Array[FicheZoneDeVoyage] = []
## Le calque PEINT des zones : `Vector2i` → index dans `zones`. Une case absente tire dans les tables de la
## région (`evenements` / `evenements_nuit`).
@export var zones_cases: Dictionary = {}

@export_group("Événements de voyage")
## Nombre d'heures de marche avant chaque tirage d'événement, LE JOUR : c'est le « créneau » de la route. Le
## déplacement est continu, mais les événements ne se tirent qu'à cette cadence (un tirage par créneau, voir
## `Voyage.tirer_evenements` et worldmap._boucler_le_creneau). Plus il est court, plus la route est bavarde.
## 0 ou moins rend la main au défaut du jeu (`GameConstants.HEURES_PAR_CRENEAU`).
@export_range(0.25, 24.0, 0.25) var heures_entre_evenements: float = GameConstants.HEURES_PAR_CRENEAU
## Le même réglage LA NUIT (21 h → 6 h) : un nombre d'heures, pas un pourcentage. 0 ou moins = comme le jour.
@export_range(0.0, 24.0, 0.25) var heures_entre_evenements_nuit: float = GameConstants.HEURES_PAR_CRENEAU
## Chances sur 100 qu'il arrive quelque chose pendant UN CRÉNEAU de marche, LE JOUR.
## Le nom du champ reste « par heure » pour ne pas perdre les valeurs des .tres (renommer un @export fait
## oublier la clé qui y est écrite, silencieusement) : c'est bien PAR CRÉNEAU que `Voyage.tirer_evenements` le lit.
## Plus le trajet est long, plus il y a de créneaux : les longs voyages sont plus risqués.
@export_range(0, 100) var chance_evenement_par_heure: int = 20
## La chance LA NUIT (21 h → 6 h), en pour cent, ABSOLUE : elle remplace celle du jour, sans multiplicateur.
@export_range(0, 100) var chance_evenement_par_heure_nuit: int = 30
## La table des événements possibles, avec leur poids (fréquence relative).
## Poids 0 = jamais tiré (pratique pour désactiver sans supprimer).
@export var evenements: Array[EvenementVoyage] = []
## La table de la nuit : entre le crépuscule et l'aube, c'est elle qui est tirée — ses poids, ses rencontres,
## ses gains, tout est à elle, avec les mêmes `EvenementVoyage`. VIDE (le défaut) = la table du JOUR.
@export var evenements_nuit: Array[EvenementVoyage] = []

@export_group("Combats de la route")
## Les fonds de combat GÉNÉRIQUES de la route, comme un étage de donjon a les siens
## (DonjonEtage.battle_backgrounds). Une embuscade sur la carte les tire au hasard — mais seulement quand le
## TERRAIN peint sous l'équipe n'a rien déclaré pour ce moment du jour (voir FicheTypeDeTerrain.fonds_combat_jour
## / fonds_combat_nuit et Worldmap._fonds_de_combat_de_la_case). Si cette liste est VIDE elle aussi, l'écran
## retombe sur la capture de son propre écran.
@export var backgrounds_combat: Array[Texture2D] = []
## Le terrain du combat tactique de cette région : l'identifiant d'une `FicheTerrainCombat` du catalogue
## (`res://Resources/TerrainsCombat`) — le fond ET la grille du combat.
##
## VIDE (le défaut) = « je ne dis rien » : une embuscade sur la route se joue sur l'arène par défaut. Voir
## `TerrainsDeCombat.pour_le_lieu`, la seule règle de choix.
@export var terrain_combat: String = ""

@export_group("Cette région — ses lieux")
## Les lieux de cette région : la carte fait ses boutons d'ICI. Ajouter une ville ou un donjon à une région,
## c'est l'ajouter là, et nulle part ailleurs.
##
## Un lieu appartient à UNE SEULE région : sa `case_carte` est une case de la grille de CELLE-CI (voir
## FicheSite.case_carte) et n'aurait aucun sens sur une autre carte.
##
## LISTE VIDE = AUCUN LIEU : une région montre EXACTEMENT ce qu'elle déclare, sans repli sur un catalogue global.
@export var sites: Array[FicheSite] = []

@export_group("Cette région — ses portes vers d'autres régions")
## Les portes de cette région : chacune se dessine sur CETTE carte, à sa position, et mène à une AUTRE région
## par son identifiant (voir LiaisonRegion).
##
## Les régions visées se lisent par DefinitionsRegions.get_liaisons_utilisables() : une liaison dont la région
## n'existe pas encore ne se dessine pas, plutôt que de mener nulle part.
@export var liaisons: Array[LiaisonRegion] = []

@export_group("Audio")
## La MUSIQUE de la carte de cette région, jouée par l'écran de carte tant qu'on y voyage (voir
## `worldmap.gd::_appliquer_la_region`). VIDE (le défaut) = silence sur cette carte : sans donnée, rien n'est
## joué. La musique de combat, elle, n'est pas ici : c'est la rencontre qui la porte (`FicheRencontre.musique`),
## ou la réserve du dossier des musiques de combat (`MusiquesDeCombat`).
@export var musique: AudioStream = null

## Les terrains lus dans la carte peinte (voir `_les_terrains_peints`) : la scène est lue UNE fois par fiche,
## parce que `get_biome` est appelé des centaines de fois par trajet (`Voyage.chemin`, la grille, les combats).
var _terrains_peints: Dictionary = {}
## La scène dont `_terrains_peints` a été lue : changer `carte_peinte` relance la lecture.
var _carte_peinte_lue: PackedScene = null


## Taille de la carte, en pixels : celle de la GRILLE HEXAGONALE (voir `GrilleHexagonale.taille_en_pixels`).
## Une région sans grille retombe sur son image de fond, puis sur le format de repli.
func get_taille_carte() -> Vector2:
	if est_bornee():
		return GrilleHexagonale.taille_en_pixels(largeur_grille, hauteur_grille, taille_hex)
	if fond_carte != null:
		return fond_carte.get_size()
	return Vector2(1280, 720)


## Vrai quand la région a une grille BORNÉE (deux dimensions déclarées). Sinon elle est une plaine ouverte.
func est_bornee() -> bool:
	return largeur_grille > 0 and hauteur_grille > 0


## Cette case existe-t-elle sur la carte ? Toujours vrai pour une région sans grille (plaine ouverte).
func est_dans_la_grille(case_visee: Vector2i) -> bool:
	if not est_bornee():
		return true
	return case_visee.x >= 0 and case_visee.y >= 0 \
		and case_visee.x < largeur_grille and case_visee.y < hauteur_grille


## Le TERRAIN de cette case, ou null (case sans terrain). C'EST LA SEULE PORTE : coût, franchise, décors de
## combat et grille passent tous par ici.
##
## L'ordre est celui de la région :
##   1. la CARTE PEINTE (`carte_peinte`) quand elle pose au moins une `ZoneDeTerrain` : les zones décident de
##      TOUTE la carte — une case qu'aucune n'a peinte n'a pas de terrain (coût neutre `cout_heures_par_case`),
##      comme une case absente de `biomes_cases` ;
##   2. sinon la GRILLE INTERNE : `biomes_cases` → `biomes` (case non peinte ou index qui ne désigne plus rien
##      = null).
func get_biome(case_visee: Vector2i) -> FicheTypeDeTerrain:
	if carte_peinte != null:
		var peints := _les_terrains_peints()
		if not peints.is_empty():
			return peints.get(case_visee, null)
	if not biomes_cases.has(case_visee):
		return null
	var index := int(biomes_cases[case_visee])
	if index < 0 or index >= biomes.size():
		return null
	return biomes[index]


## Les terrains des `ZoneDeTerrain` de la carte peinte, lus une seule fois par scène (voir `get_biome`).
func _les_terrains_peints() -> Dictionary:
	if _carte_peinte_lue != carte_peinte:
		_carte_peinte_lue = carte_peinte
		_terrains_peints = CarteRegionale.lire_les_terrains(carte_peinte)
	return _terrains_peints


## Heures de marche pour ENTRER dans une case : le coût hexcrawl de son terrain (`cout_heures`), ou
## `cout_heures_par_case`. 0 ou moins = infranchissable.
func cout_de_case(case_visee: Vector2i) -> float:
	var biome := get_biome(case_visee)
	if biome != null:
		return biome.cout_heures
	return cout_heures_par_case


## Une case peut-elle être traversée ? (elle existe et son coût d'entrée est positif)
func est_franchissable(case_visee: Vector2i) -> bool:
	return est_dans_la_grille(case_visee) and cout_de_case(case_visee) > 0.0


## La zone de voyage peinte sur une case, ou null (la région parle alors).
func get_zone(case_visee: Vector2i) -> FicheZoneDeVoyage:
	if not zones_cases.has(case_visee):
		return null
	var index := int(zones_cases[case_visee])
	if index < 0 or index >= zones.size():
		return null
	return zones[index]


## La chance d'un événement PAR CRÉNEAU pour cette case et ce moment du jour (0..100) : la chance propre de la
## zone si elle en déclare une (>= 0), sinon la chance de la région — celle du JOUR, ou celle de la NUIT
## (`chance_evenement_par_heure_nuit`), qui est absolue et ne se multiplie plus par rien.
## `AUCUNE_CASE` = la règle de la région seule.
func get_chance_evenement_a(case_visee: Vector2i, la_nuit: bool) -> float:
	var zone := get_zone(case_visee)
	if zone != null and zone.chance_evenement_par_heure >= 0:
		return float(zone.chance_evenement_par_heure)
	return float(chance_evenement_par_heure_nuit if la_nuit else chance_evenement_par_heure)


## Le nombre d'heures de marche avant un tirage d'événement pour ce moment du jour (le créneau) :
## `heures_entre_evenements_nuit` la nuit si elle est réglée, sinon `heures_entre_evenements`. Un réglage nul ou
## négatif rend le défaut du jeu (`GameConstants.HEURES_PAR_CRENEAU`).
func get_heures_par_creneau(la_nuit: bool) -> float:
	var jour := heures_entre_evenements if heures_entre_evenements > 0.0 else GameConstants.HEURES_PAR_CRENEAU
	if la_nuit and heures_entre_evenements_nuit > 0.0:
		return heures_entre_evenements_nuit
	return jour


## L'ÉVÉNEMENT qui porte la rencontre utilisée quand quelque chose vous tombe dessus sur la route (un camp
## troublé, par exemple) : le premier événement de la région qui déclare une `rencontre`. Les DEUX tables sont
## lues, la nuit servant de repli : une région qui ne déclare ses rencontres que la nuit a quand même la sienne.
##
## C'est LUI qu'il faut interroger pour les réglages du combat — `surprise_possible` et `fuite_possible` vivent
## sur l'événement, pas sur la fiche de rencontre (`FicheRencontre`). Null = la région n'a pas de rencontre.
func get_evenement_de_rencontre() -> EvenementVoyage:
	var du_jour := _evenement_de_rencontre_dans(evenements)
	if du_jour != null:
		return du_jour
	return _evenement_de_rencontre_dans(evenements_nuit)


## La table de rencontres de la région : la fiche de `get_evenement_de_rencontre`. Null = aucune rencontre.
func get_table_de_rencontre() -> FicheRencontre:
	var evenement := get_evenement_de_rencontre()
	return evenement.rencontre if evenement != null else null


## Le premier événement qui déclare une rencontre dans une table — la règle ci-dessus, écrite une fois pour la
## table du jour et celle de la nuit.
func _evenement_de_rencontre_dans(table: Array[EvenementVoyage]) -> EvenementVoyage:
	for evenement in table:
		if evenement != null and evenement.rencontre != null:
			return evenement
	return null


## Les événements tirables à ce moment de la journée : ceux de la NUIT si elle en déclare une et qu'il fait
## nuit, sinon ceux du JOUR. Seul endroit qui décide laquelle des deux tables sert : `Voyage` et les écrans le
## lui demandent.
##
## `case_visee` (facultatif) : la case où se trouve l'équipe. Si elle est peinte d'une ZONE DE VOYAGE qui a des
## événements à ce moment-là, ce sont les siens ; sinon (ou sans case) la table de la région s'applique.
func get_evenements_du_moment(la_nuit: bool, case_visee: Vector2i = AUCUNE_CASE) -> Array[EvenementVoyage]:
	var zone := get_zone(case_visee)
	if zone != null:
		var siens := zone.get_ses_evenements(la_nuit)
		if not siens.is_empty():
			return siens
	var source := evenements
	if la_nuit and not evenements_nuit.is_empty():
		source = evenements_nuit
	var actifs: Array[EvenementVoyage] = []
	for evenement in source:
		if evenement != null and evenement.est_actif():
			actifs.append(evenement)
	return actifs


## Événements réellement tirables (les poids nuls servent à désactiver sans supprimer)
func get_evenements_actifs() -> Array[EvenementVoyage]:
	return get_evenements_du_moment(false)


## ==============================================================================
## SES LIEUX ET SES PORTES
## ==============================================================================

## Les lieux de cette région — EXACTEMENT ceux qu'elle déclare, et rien d'autre. LISTE VIDE = AUCUN LIEU : le
## repli sur le catalogue global a été retiré, il faisait apparaître des lieux absents de la fiche.
func get_sites() -> Array[FicheSite]:
	return sites


## Un lieu de cette région, par son identifiant — null s'il n'y figure pas (un lieu d'une autre région n'est pas
## trouvable ici : c'est voulu, sa position n'aurait aucun sens sur cette carte).
## Le paramètre ne s'appelle pas « id » : FicheRegion porte déjà un `id`, et le nommer pareil masquerait le champ.
func get_site(identifiant: String) -> FicheSite:
	for site in get_sites():
		if site != null and site.id == identifiant:
			return site
	return null


## Le lieu de départ de cette région : celui qui le déclare, sinon le premier venu.
func get_site_de_depart() -> FicheSite:
	var lieux := get_sites()
	for site in lieux:
		if site != null and site.site_de_depart:
			return site
	return lieux[0] if not lieux.is_empty() else null
