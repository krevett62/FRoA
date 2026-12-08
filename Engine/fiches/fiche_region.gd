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
@export var id: String = ""
@export var nom: String = "Les Terres Oubliées"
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
## Chances sur 100 qu'il arrive quelque chose pendant UNE heure de marche. Plus le trajet
## est long, plus on a de jets : les longs voyages sont donc plus risqués, sans qu'il y ait
## besoin d'une table par distance.
@export_range(0, 100) var chance_evenement_par_heure: int = 6
## Ce que devient cette chance LA NUIT (21 h → 6 h) : 2.0 = deux fois plus de rencontres.
## C'est le seul réglage à toucher pour rendre une région plus ou moins dangereux de nuit.
@export_range(0.0, 10.0, 0.1) var multiplicateur_nuit: float = 2.0
## La table des événements possibles, avec leur poids (fréquence relative).
## Poids 0 = jamais tiré (pratique pour désactiver sans supprimer).
@export var evenements: Array[EvenementVoyage] = []

@export_group("Combats de la route")
## ⭐⭐ LES FONDS DE COMBAT DE LA ROUTE, comme un étage de donjon a les siens (DonjonEtage.battle_backgrounds).
## Une embuscade sur la carte les tire au hasard ; si cette liste est VIDE, l'écran retombe sur la
## capture de son propre écran (voir Worldmap._lancer_combat) — ce qui ne donnait rien de bon.
## Demande de l'auteur : « il a utilisé le même mécanisme qu'en donjon, il faudra voir pour définir des
## backgrounds sur la worldmap ».
@export var backgrounds_combat: Array[Texture2D] = []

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
func get_table_de_rencontre() -> TableDonjon:
	for evenement in evenements:
		if evenement != null and evenement.rencontre != null:
			return evenement.rencontre
	return null


## Événements réellement tirables (les poids nuls servent à désactiver sans supprimer)
func get_evenements_actifs() -> Array[EvenementVoyage]:
	var actifs: Array[EvenementVoyage] = []
	for evenement in evenements:
		if evenement != null and evenement.est_actif():
			actifs.append(evenement)
	return actifs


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
