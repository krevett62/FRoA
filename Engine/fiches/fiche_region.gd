class_name FicheRegion
extends Resource

## ⭐⭐⭐ UNE RÉGION — et non un « monde » : le mot juste est celui de l'auteur, qui a tranché le 7 déc. 2026
## (« le fichier monde est plutôt une zone qu'un monde, le monde étant représenté par un ensemble de
## fichierMonde liées entre elles »). La classe s'appelle donc FicheRegion, et le dossier Regions.
##
##   • LA RÉGION (ce fichier) porte sa carte (`fond_carte`), son échelle (`pixels_par_heure`), ses événements
##     de voyage et ses fonds de combat — ET, ce qui la rend modulaire :
##       – SES LIEUX (`sites`, des `FicheSite`), chacun avec sa position sur SA carte ;
##       – SES PORTES (`liaisons`, des `LiaisonRegion`), chacune avec sa position sur SA carte et son
##         arrivée dans une AUTRE région (`region_cible` + `site_arrivee`).
##   • LE MONDE, c'est l'ensemble des régions reliées : il n'a pas de fiche à lui, il EST le graphe.
##
## C'est une **donnée pure** — le moteur (Voyage) lit ces valeurs, l'écran de carte les affiche.
## Une région = un fichier .tres déposé dans res://Resources/Regions.

@export_group("Identité")
## L'identifiant de la région (le slug) : celui que les liaisons entre régions et les sauvegardes citent.
@export var id: String = ""
## Le nom que le joueur lit sur la carte.
@export var nom: String = "Les Terres Oubliées"
## Une phrase pour l'auteur : ce qu'on trouve ici. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Image de fond de la carte. Les positions des sites (FicheSite.position_carte) sont
## exprimées dans SES pixels : 0,0 = coin haut-gauche de l'image.
@export var fond_carte: Texture2D

@export_group("Échelle des distances")
## NOMBRE DE PIXELS DE LA CARTE PARCOURUS EN UNE HEURE DE MARCHE. C'est LE réglage qui
## change la taille de la région : 60 px/h = 600 pixels = 10 heures de route.
## Une valeur plus petite = une région plus vaste (on met plus de temps à tout traverser).
## ⭐ L'échelle du jeu par défaut vit dans GameConstants (REGION_PIXELS_PAR_HEURE) : c'est là qu'on
## la règle. Un région qui veut la sienne l'écrit ici, et c'est la sienne qui l'emporte.
@export_range(1.0, 500.0, 1.0) var pixels_par_heure: float = GameConstants.REGION_PIXELS_PAR_HEURE

@export_group("Événements de voyage")
## Chances sur 100 qu'il arrive quelque chose pendant UNE ÉTAPE de marche (une étape vaut
## GameConstants.HEURES_PAR_ETAPE heures : c'est cette constante qui règle la longueur du pas, pas ce champ).
## ⚠️⚠️ LE NOM DU CHAMP RESTE « par heure » POUR NE PAS PERDRE LES VALEURS DES .tres (renommer un @export fait
## oublier la clé qui y est écrite, silencieusement) : c'est bien PAR ÉTAPE qu'il se lit — Voyage.tirer_evenements
## juge une fois par créneau d'une étape, et jamais une fois par heure. Plus le trajet est long, plus on a de
## créneaux : les longs voyages sont donc plus risqués, sans qu'il y ait besoin d'une table par distance.
@export_range(0, 100) var chance_evenement_par_heure: int = 6
## Ce que devient cette chance LA NUIT (21 h → 6 h) : 2.0 = deux fois plus de rencontres.
## C'est le seul réglage à toucher pour rendre une région plus ou moins dangereux de nuit.
@export_range(0.0, 10.0, 0.1) var multiplicateur_nuit: float = 2.0
## ⭐⭐ LA CHANCE DE LA NUIT, EN POUR CENT — ⚠️ **0 (le défaut) VEUT DIRE « NON RENSEIGNÉE »** : la chance du
## jour multipliée par `multiplicateur_nuit` s'applique alors, exactement comme avant, et rien ne bouge tant
## qu'on n'y touche pas. Renseigner cette valeur donne une chance ABSOLUE : la nuit, c'est elle qui décide, et
## le multiplicateur n'est plus lu.
## ⚠️ Comme celle du jour, elle se lit PAR ÉTAPE : le mot « heure » de son nom est le nom du champ, pas l'unité
## du jet (voir `chance_evenement_par_heure`).
@export_range(0, 100) var chance_evenement_par_heure_nuit: int = 0
## La table des événements possibles, avec leur poids (fréquence relative).
## Poids 0 = jamais tiré (pratique pour désactiver sans supprimer).
@export var evenements: Array[EvenementVoyage] = []
## ⭐⭐ LA TABLE DE LA NUIT — demande de l'auteur (10 déc. 2026) : « pour les régions mettre une table pour les
## évènements nocturnes (ainsi on peut non seulement avoir une chance différente mais aussi une table
## différente la nuit!) ».
##
## Entre le crépuscule et l'aube, c'est CETTE table qui est tirée : ses poids, ses rencontres, ses gains, tout
## est à elle — on peut donc faire sortir les loups la nuit et les marchands le jour, avec les mêmes
## `EvenementVoyage`.
## ⚠️ VIDE (le défaut) = la table du JOUR : une région qui n'en déclare pas se comporte exactement comme avant.
@export var evenements_nuit: Array[EvenementVoyage] = []

@export_group("Combats de la route")
## ⭐⭐ LES FONDS DE COMBAT DE LA ROUTE, comme un étage de donjon a les siens (DonjonEtage.battle_backgrounds).
## Une embuscade sur la carte les tire au hasard ; si cette liste est VIDE, l'écran retombe sur la
## capture de son propre écran (voir Worldmap._lancer_combat) — ce qui ne donnait rien de bon.
## Demande de l'auteur : « il a utilisé le même mécanisme qu'en donjon, il faudra voir pour définir des
## backgrounds sur la worldmap ».
@export var backgrounds_combat: Array[Texture2D] = []
## ⭐⭐⭐ LE TERRAIN DU COMBAT TACTIQUE DE CETTE RÉGION (13 déc. 2026) : l'identifiant d'une
## `FicheTerrainCombat` du catalogue (`res://Resources/TerrainsCombat`) — le fond ET la grille du combat.
##
## ⚠️ VIDE (le défaut) = « je ne dis rien » : une embuscade sur la route se joue sur l'arène par défaut,
## exactement comme aujourd'hui. Voir `TerrainsDeCombat.pour_le_lieu`, la seule règle de choix.
@export var terrain_combat: String = ""

@export_group("Cette région — ses lieux")
## ⭐⭐⭐ LES LIEUX DE CETTE RÉGION (demande de l'auteur, 7 déc. 2026 : « qu'elle puisse contenir ses "sites"
## directement avec leur coordonnées, les boutons permettant d'y voyager seraient alors créés dynamiquement
## depuis la fiche »). La carte fait ses boutons d'ICI : ajouter une ville ou un donjon à une région, c'est
## l'ajouter là, et nulle part ailleurs.
##
## ⚠️ UN LIEU APPARTIENT À UNE SEULA RÉGION : sa `position_carte` est exprimée dans les pixels de CE
## `fond_carte` (voir FicheSite.position_carte) et n'aurait aucun sens sur une autre carte. Le même .tres
## dans deux régions afficherait donc le même lieu au même endroit sur deux images différentes.
##
## ⚠️⚠️ LISTE VIDE = AUCUN LIEU (décision de l'auteur : « on peut faire que liste vide = pas de site ») :
## une région montre EXACTEMENT ce qu'elle déclare, et rien d'autre. Le repli sur le catalogue global a été
## retiré — il faisait apparaître des lieux qui ne venaient pas de la fiche, ce qui inquiétait à juste titre.
@export var sites: Array[FicheSite] = []

@export_group("Cette région — ses portes vers d'autres régions")
## ⭐⭐⭐ LES PORTES DE CETTE RÉGION. Chacune se dessine sur CETTE carte, à sa position, et mène à une AUTRE
## région par son identifiant (voir LiaisonRegion) : c'est le découpage de la région en régions — chacune a sa
## carte, son échelle, ses événements, ses combats de route et ses lieux.
##
## ⚠️ Les régions visées se lisent par DefinitionsRegions.get_liaisons_utilisables() : une liaison dont la
## région n'existe pas encore ne se dessine pas, plutôt que de mener nulle part.
@export var liaisons: Array[LiaisonRegion] = []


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


## Distance, en pixels de la carte, parcourue en `heures` heures de marche : c'est l'INVERSE EXACT de
## get_heures.
## ⭐ Les deux conversions vivent ici, côte à côte, pour que `pixels_par_heure` ne soit lu qu'à un seul
## endroit du projet — le trajet d'une équipe (PartyData.voyage_distance_parcourue) se compte en pixels,
## et c'est cette fonction qui dit combien de pixels vaut une étape.
func get_distance(heures: float) -> float:
	return maxf(0.0, heures) * maxf(0.0, pixels_par_heure)


## La table utilisée quand quelque chose vous tombe dessus sur la route (un camp troublé,
## par exemple) : c'est la première rencontre déclarée dans les événements de la région.
## Aucun chemin de fichier n'est codé en dur : tout vient de la table de la région.
## ⚠️ LES DEUX TABLES SONT LUES, la nuit servant de repli : une région qui ne déclare ses rencontres que la
## nuit doit quand même avoir la sienne, sans quoi « quelque chose vous tombe dessus » n'aurait pas de table.
func get_table_de_rencontre() -> TableDonjon:
	var du_jour := _table_de_rencontre_dans(evenements)
	if du_jour != null:
		return du_jour
	return _table_de_rencontre_dans(evenements_nuit)


## La première rencontre déclarée dans une table d'événements — la règle ci-dessus, écrite UNE fois pour les
## deux tables (celle du jour et celle de la nuit).
func _table_de_rencontre_dans(table: Array[EvenementVoyage]) -> TableDonjon:
	for evenement in table:
		if evenement != null and evenement.rencontre != null:
			return evenement.rencontre
	return null


## ⭐⭐ LES ÉVÉNEMENTS TIRABLES À CE MOMENT DE LA JOURNÉE : ceux de la NUIT si elle en déclare une et qu'il fait
## nuit, sinon ceux du JOUR. C'est le SEUL endroit qui décide laquelle des deux tables sert — `Voyage` et les
## écrans le lui demandent, ils ne choisissent pas eux-mêmes (même esprit que la palette des placeables).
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

## Les lieux de cette région — EXACTEMENT ceux qu'elle déclare, et rien d'autre.
## ⚠️⚠️ LISTE VIDE = AUCUN LIEU (décision de l'auteur, 7 déc. 2026 : « on peut faire que liste vide = pas de
## site »). Le repli sur le catalogue global a été retiré : il faisait apparaître des lieux qui ne venaient
## pas de la fiche — on croyait alors que la fiche était vide alors que la carte se remplissait toute seule.
func get_sites() -> Array[FicheSite]:
	return sites


## Un lieu de CE région, par son identifiant — null s'il n'y figure pas (un lieu d'une autre région n'est pas
## trouvable ici : c'est voulu, sa position n'aurait aucun sens sur cette carte).
## ⚠️ Le paramètre ne s'appelle pas « id » : FicheRegion porte déjà un `id` (le sien), et le nommer pareil
## masquerait le champ de la région — GDScript le signale.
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
