class_name FicheRegion
extends Resource

## Une région — et non un « monde » : le monde est l'ensemble des régions reliées entre elles, il n'a pas de
## fiche à lui, il EST le graphe.
##
##   • la région (ce fichier) porte sa carte (`fond_carte`), son échelle (`pixels_par_heure`), ses événements de
##     voyage et ses fonds de combat, et ce qui la rend modulaire :
##       – ses lieux (`sites`, des `FicheSite`), chacun avec sa position sur sa carte ;
##       – ses portes (`liaisons`, des `LiaisonRegion`), chacune avec sa position sur sa carte et son arrivée
##         dans une AUTRE région (`region_cible` + `site_arrivee`).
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
## Image de fond de la carte. Les positions des sites (FicheSite.position_carte) sont
## exprimées dans SES pixels : 0,0 = coin haut-gauche de l'image.
@export var fond_carte: Texture2D

@export_group("Échelle des distances")
## Nombre de pixels de la carte parcourus en une heure de marche : c'est LE réglage qui change la taille de la
## région (60 px/h = 600 pixels = 10 heures de route). Une valeur plus petite = une région plus vaste.
## L'échelle par défaut vit dans `GameConstants.REGION_PIXELS_PAR_HEURE` ; une région qui veut la sienne
## l'écrit ici, et c'est la sienne qui l'emporte.
@export_range(1.0, 500.0, 1.0) var pixels_par_heure: float = GameConstants.REGION_PIXELS_PAR_HEURE

@export_group("Événements de voyage")
## Chances sur 100 qu'il arrive quelque chose pendant UNE ÉTAPE de marche (une étape vaut
## `GameConstants.HEURES_PAR_ETAPE` heures).
## Le nom du champ reste « par heure » pour ne pas perdre les valeurs des .tres (renommer un @export fait
## oublier la clé qui y est écrite, silencieusement) : c'est bien PAR ÉTAPE que `Voyage.tirer_evenements` le lit.
## Plus le trajet est long, plus il y a de créneaux : les longs voyages sont plus risqués.
@export_range(0, 100) var chance_evenement_par_heure: int = 6
## Ce que devient cette chance LA NUIT (21 h → 6 h) : 2.0 = deux fois plus de rencontres.
## C'est le seul réglage à toucher pour rendre une région plus ou moins dangereux de nuit.
@export_range(0.0, 10.0, 0.1) var multiplicateur_nuit: float = 2.0
## La chance de la nuit, en pour cent — 0 (le défaut) veut dire « non renseignée » : la chance du jour multipliée
## par `multiplicateur_nuit` s'applique alors. Renseigner cette valeur donne une chance ABSOLUE : la nuit, c'est
## elle qui décide et le multiplicateur n'est plus lu. Comme celle du jour, elle se lit PAR ÉTAPE.
@export_range(0, 100) var chance_evenement_par_heure_nuit: int = 0
## La table des événements possibles, avec leur poids (fréquence relative).
## Poids 0 = jamais tiré (pratique pour désactiver sans supprimer).
@export var evenements: Array[EvenementVoyage] = []
## La table de la nuit : entre le crépuscule et l'aube, c'est elle qui est tirée — ses poids, ses rencontres,
## ses gains, tout est à elle, avec les mêmes `EvenementVoyage`. VIDE (le défaut) = la table du JOUR.
@export var evenements_nuit: Array[EvenementVoyage] = []

@export_group("Combats de la route")
## Les fonds de combat de la route, comme un étage de donjon a les siens (DonjonEtage.battle_backgrounds). Une
## embuscade sur la carte les tire au hasard ; si la liste est VIDE, l'écran retombe sur la capture de son
## propre écran (voir Worldmap._lancer_combat).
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
## Un lieu appartient à UNE SEULE région : sa `position_carte` est exprimée dans les pixels de CE `fond_carte`
## (voir FicheSite.position_carte) et n'aurait aucun sens sur une autre carte.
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


## Taille de la carte, en pixels (celle de l'image, ou un format par défaut)
func get_taille_carte() -> Vector2:
	if fond_carte != null:
		return fond_carte.get_size()
	return Vector2(1280, 720)


## Durée en heures d'un trajet de cette distance sur cette région
func get_heures(distance_pixels: float) -> float:
	if pixels_par_heure <= 0.0:
		return 0.0
	return distance_pixels / pixels_par_heure


## Distance, en pixels de la carte, parcourue en `heures` heures de marche : l'INVERSE EXACT de get_heures.
## Les deux conversions vivent ici côte à côte pour que `pixels_par_heure` ne soit lu qu'à un seul endroit du
## projet : le trajet d'une équipe (PartyData.voyage_distance_parcourue) se compte en pixels.
func get_distance(heures: float) -> float:
	return maxf(0.0, heures) * maxf(0.0, pixels_par_heure)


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
func get_evenements_du_moment(la_nuit: bool) -> Array[EvenementVoyage]:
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
