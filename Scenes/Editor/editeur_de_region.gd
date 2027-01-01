class_name EditeurDeRegion
extends Control

## L'ÉDITEUR DE CARTE RÉGIONALE — LE PENDANT DE L'ÉDITEUR DE CARTES DE DONJON (`map_creator.gd`) POUR LES
## RÉGIONS : il ouvre le `.tres` d'une `FicheRegion`, affiche son image `fond_carte` sous la grille hexagonale,
## et laisse PEINDRE LES BIOMES À LA SOURIS dans `biomes_cases` — plus besoin de taper des coordonnées dans un
## grand tableau.
##
## ⭐ CE QUI EST ÉCRIT EST EXACTEMENT CE QUE LE JEU LIT : une case peinte est `region.biomes_cases[case] = index`
## dans `region.biomes`, la donnée de `FicheRegion.get_biome` (coût d'entrée, franchise, décors de combat). « Ajouter
## un terrain… » ajoute une fiche du catalogue (`TypesDeTerrain`) à la fin de `biomes` — les index déjà peints ne
## bougent pas.
##
## ⭐ LE PANNEAU « LA FICHE DE LA RÉGION » (comme la fiche de l'étage du `map_creator`) règle les VARIABLES
## PRINCIPALES de la fiche sans ouvrir l'inspecteur : identité (`id`, `nom`, `description`), grille hexagonale
## (`largeur_grille`, `hauteur_grille`, `taille_hex`, `cout_heures_par_case`), événements de voyage (créneau et
## chances du jour et de la nuit) et `terrain_combat` (la RÉFÉRENCE `FicheTerrainCombat` elle-même, choisie dans
## le catalogue `TerrainsDeCombat`).
##
## ⭐ LES LIEUX SE PLACENT À LA SOURIS : la section « Lieux de la région » liste les `sites` de la fiche ; on
## choisit un lieu, puis un clic sur la carte écrit sa case (`FicheSite.case_carte`) — le canevas dessine chaque
## lieu à sa case. « Ajouter un lieu… » prend un lieu du catalogue (`DefinitionsSites`, absent de la région) et
## l'ajoute à la fin de `sites`. ⚠️ UN LIEU VIT DANS SON PROPRE `.tres` (`Resources/Sites/<id>.tres`) : les lieux
## déplacés sont enregistrés eux aussi par « Enregistrer » (sur leur propre `resource_path`), en plus de la région ;
## un lieu resté à sa place n'est jamais réécrit.
##
## ⭐ LES ZONES DE VOYAGE SE PEIGNENT COMME LES ZONES DE RENCONTRE DU `map_creator` : la section « Zones de voyage »
## liste les `zones` de la fiche (leurs `FicheZoneDeVoyage`). « ＋ Ajouter une zone » en crée une à la fin, on
## l'arme, et le clic gauche peint ses cases (`zones_cases[case] = index`), le clic droit les efface — sans
## jamais toucher au biome ni au lieu de la case. Le canevas teinte et numérote les cases peintes (« Z1 », « Z2 »…).
## Le nom, l'identifiant et la chance propre d'une zone s'éditent sur sa ligne ; sa table d'événements reste dans
## la fiche, à l'inspecteur ou à l'éditeur de données (F10).
##
## ⭐ LES PORTES VERS D'AUTRES RÉGIONS S'ÉDITENT SUR PLACE : la section « Portes vers d'autres régions » liste les
## `liaisons` de la fiche. « ＋ Ajouter une porte » en crée une ; on règle son identifiant, son nom, sa région
## d'arrivée (`region_cible`, choisie parmi les régions du dossier), son lieu d'arrivée (`site_arrivee`) ou sa
## porte d'arrivée (`porte_arrivee`, une autre porte de la région visée — l'un efface l'autre), ses heures de
## traversée, puis on l'arme pour poser sa case de départ (`LiaisonRegion.case_depart`) d'un clic gauche sur la
## carte — clic droit ou Échap : annuler.
##
## ⭐ LE ZOOM DE LA CARTE (comme le `map_creator`) se règle à la molette au-dessus du canevas ou par les boutons
## « Zoom − » / « Zoom + » : `ZOOM_MIN`..`ZOOM_MAX` pixels par hexagone, la carte défile alors dans son conteneur.
## Le bouton du milieu maintenu (ou Espace + clic gauche) la déplace dans sa fenêtre (`defiler_la_carte`).
##
## ⚠️ RÉDUIRE LA GRILLE (`redimensionner`) GARDE CE QUI RENTRE ET ABANDONNE CE QUI DÉPASSE, comme le
## « Redimensionner » de l'éditeur de cartes : les cases de `biomes_cases` et `zones_cases` hors de la nouvelle
## grille sont effacées ; les lieux et les portes hors grille, eux, ne sont PAS supprimés — ils sont signalés dans
## les avertissements du panneau pour que l'auteur les replace.
##
## RIEN N'EST ÉCRIT SANS GESTE : peindre ou modifier un champ marque « modifié », et seul « Enregistrer » (ou
## Ctrl+S) écrit le `.tres` par `ResourceSaver.save` — le même geste que l'éditeur de cartes de donjon et
## l'éditeur de données (F10).
##
## ⚠️ UNE CASE RESTE DANS LA GRILLE : on ne peint que `0 ≤ colonne < largeur_grille` et
## `0 ≤ rangée < hauteur_grille` ; cliquer hors de la carte ne fait rien.
##
## Il se lance comme une scène (`res://Scenes/Editor/editeur_de_region.tscn`) ou depuis le menu de debug (F10).

## Les variables de `FicheRegion` que le panneau « La fiche de la région » sait écrire : les variables PRINCIPALES
## seulement (identité, grille, cadence et chances d'événements, terrain de combat). Aucune liste n'est ici.
const CHAMPS_EDITABLES: PackedStringArray = [
	"id", "nom", "description",
	"largeur_grille", "hauteur_grille", "taille_hex", "cout_heures_par_case",
	"heures_entre_evenements", "heures_entre_evenements_nuit",
	"chance_evenement_par_heure", "chance_evenement_par_heure_nuit",
	"terrain_combat",
]
## Les bornes de `FicheRegion.largeur_grille` / `hauteur_grille` (l'`@export_range(0, 80)` de la fiche).
const TAILLE_DE_GRILLE_MAX: int = 80
## Le zoom de la carte (largeur d'un hexagone à l'écran, en pixels) — les mêmes bornes et le même pas que
## l'éditeur de cartes de donjon (`map_creator.gd`).
const ZOOM_MIN: int = 20
const ZOOM_MAX: int = 72
const ZOOM_PAS: int = 8
const ZOOM_DEFAUT: int = 40
## La chance propre d'une zone de voyage : -1 veut dire « la chance de la région décide », et l'échelle va
## jusqu'à 100 (voir `FicheZoneDeVoyage.chance_evenement_par_heure`).
const CHANCE_DE_ZONE_MIN: int = -1
const CHANCE_DE_ZONE_MAX: int = 100

## Le dossier lu pour la liste des régions. C'est une VARIABLE pour que les essais le redirigent vers leur
## propre dossier — la règle du projet : aucun essai n'écrit un octet dans `res://Resources/`.
var dossier_des_regions: String = DefinitionsRegions.DOSSIER_REGIONS

## La région ouverte (null si aucune).
var _region: FicheRegion = null
## Le chemin du `.tres` ouvert : là qu'« Enregistrer » écrit.
var _chemin: String = ""
## Y a-t-il des modifications non enregistrées ?
var _modifie: bool = false
## L'index du terrain choisi dans `region.biomes` (-1 = aucune brosse : clic gauche sans effet). C'est la brosse
## MÉMORISÉE : tant qu'un lieu est choisi (`_lieu_choisi`), le clic gauche place ce lieu au lieu de peindre.
var _brosse: int = -1
## Le lieu que le prochain clic gauche va poser sur la carte (null = mode peinture : on peint les biomes).
var _lieu_choisi: FicheSite = null
## L'index de la ZONE DE VOYAGE armée (dans `region.zones`) : le clic gauche peint cette zone, le clic droit
## l'efface — le biome, le lieu et le code de la case ne bougent pas. -1 = aucune zone armée.
var _zone_choisie: int = -1
## La PORTE dont le prochain clic gauche écrit la case de départ (`LiaisonRegion.case_depart`), ou null.
var _liaison_choisie: LiaisonRegion = null
## Les lieux dont la case a été changée depuis l'ouverture : eux seuls sont réécrits par « Enregistrer ».
var _sites_deplaces: Array[FicheSite] = []
## Le zoom de la carte, en pixels par hexagone (borné à `ZOOM_MIN`..`ZOOM_MAX`).
var _taille_case: int = ZOOM_DEFAUT
## Les chemins des régions du dossier, dans l'ordre du menu (même index que lui).
var _chemins: Array[String] = []
## Pendant un rafraîchissement des champs, leurs signaux ne doivent pas réécrire la fiche.
var _en_rafraichissement: bool = false

var _choix_region: OptionButton = null
var _etat: Label = null
var _btn_enregistrer: Button = null
var _defilement_carte: ScrollContainer = null
var _canevas: CanevasDeRegion = null
var _palette: VBoxContainer = null
var _boutons_palette: Array[Button] = []
var _menu_ajout: OptionButton = null
var _types_ajoutables: Array[FicheTypeDeTerrain] = []
var _compte: Label = null
var _info_case: Label = null
var _liste_lieux: VBoxContainer = null
var _boutons_lieux: Array[Button] = []
var _menu_ajouter_lieu: OptionButton = null
var _sites_proposes: Array[FicheSite] = []
var _aide_lieu: Label = null
# Les zones de voyage : la liste des lignes éditables, le bouton d'ajout, l'aide sous la liste.
var _liste_zones: VBoxContainer = null
var _btn_zone_neuve: Button = null
var _aide_zone: Label = null
var _lignes_zones: Array[Dictionary] = []
# Les portes vers d'autres régions : la liste des lignes éditables, le bouton d'ajout, l'aide.
var _liste_liaisons: VBoxContainer = null
var _btn_liaison_neuve: Button = null
var _aide_liaison: Label = null
var _lignes_liaisons: Array[Dictionary] = []
## Les régions du dossier, chargées une fois par rafraîchissement des portes (nom + id + fiche) pour les menus
## de région cible : jamais les régions du projet global si `dossier_des_regions` est redirigé par un essai.
var _regions_du_dossier: Array[FicheRegion] = []

# Le panneau « La fiche de la région » : ses champs, et les ids proposés par le menu du terrain de combat (même
# index que ses items ; l'item 0 est « aucun »).
var _champ_id: LineEdit = null
var _champ_nom: LineEdit = null
var _champ_description: TextEdit = null
var _spin_largeur: SpinBox = null
var _spin_hauteur: SpinBox = null
var _btn_redimensionner: Button = null
var _spin_taille_hex: SpinBox = null
var _spin_cout: SpinBox = null
var _spin_heures_jour: SpinBox = null
var _spin_heures_nuit: SpinBox = null
var _spin_chance_jour: SpinBox = null
var _spin_chance_nuit: SpinBox = null
var _menu_terrain_combat: OptionButton = null
var _terrains_combat_proposes: Array[FicheTerrainCombat] = []
var _avertissements: Label = null


func _ready() -> void:
	_construire_l_interface()
	_remplir_les_regions()
	if not _chemins.is_empty():
		charger(_chemins[0])
	else:
		_rafraichir_tout()


## ==============================================================================
## LA PORTE PUBLIQUE — ce que les boutons et les essais appellent
## ==============================================================================

## La région ouverte (null si aucune).
func region() -> FicheRegion:
	return _region


## Le chemin du `.tres` ouvert (vide si aucun).
func chemin_courant() -> String:
	return _chemin


## Y a-t-il des modifications non enregistrées ?
func est_modifie() -> bool:
	return _modifie


## Le canevas qui montre la carte et reçoit la souris.
func canevas() -> CanevasDeRegion:
	return _canevas


## L'index du terrain choisi dans `region.biomes`, ou -1 (aucune brosse).
func brosse() -> int:
	return _brosse


## Le lieu que le prochain clic gauche pose sur la carte, ou null (mode peinture des biomes).
func lieu_choisi() -> FicheSite:
	return _lieu_choisi


## L'index de la zone de voyage armée, ou -1 (aucune : le clic gauche peint les biomes).
func zone_choisie() -> int:
	return _zone_choisie


## La porte dont le prochain clic gauche pose la case de départ, ou null.
func liaison_choisie() -> LiaisonRegion:
	return _liaison_choisie


## Le zoom de la carte, en pixels par hexagone.
func zoom() -> int:
	return _taille_case


## Règle le zoom de la carte (pixels par hexagone), borné à `ZOOM_MIN`..`ZOOM_MAX`, et redessine.
func regler_le_zoom(taille: int) -> void:
	_taille_case = clampi(taille, ZOOM_MIN, ZOOM_MAX)
	_rafraichir_le_dessin()


## DÉPLACE LA CARTE DANS SA FENÊTRE : ajoute `delta` au défilement du conteneur (bouton du milieu maintenu, ou
## Espace + clic gauche sur le canevas). Un delta positif va vers la droite ou le bas.
func defiler_la_carte(delta: Vector2) -> void:
	if _defilement_carte == null:
		return
	_defilement_carte.scroll_horizontal += int(round(delta.x))
	_defilement_carte.scroll_vertical += int(round(delta.y))


## Les régions d'un dossier : les `.tres` qui sont bien des `FicheRegion` (le dossier peut contenir autre chose).
static func fichiers_de_regions(dossier: String = DefinitionsRegions.DOSSIER_REGIONS) -> Array[String]:
	var trouves: Array[String] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		if load(chemin) is FicheRegion:
			trouves.append(chemin)
	return trouves


## Ouvrir une région par son `.tres`. Rend faux si le fichier n'est pas une `FicheRegion` (rien n'est changé).
func charger(chemin: String) -> bool:
	if not ResourceLoader.exists(chemin):
		_ecrire_etat(Traduction.texte("EDITEUR_REGION_ECHEC_TEXT") % chemin)
		return false
	var chargee: Resource = load(chemin)
	if not (chargee is FicheRegion):
		_ecrire_etat(Traduction.texte("EDITEUR_REGION_ECHEC_TEXT") % chemin)
		return false
	_region = chargee as FicheRegion
	_chemin = chemin
	_modifie = false
	_brosse = 0 if not _region.biomes.is_empty() else -1
	_lieu_choisi = null
	_zone_choisie = -1
	_liaison_choisie = null
	_sites_deplaces.clear()
	_selectionner_la_region_courante()
	_rafraichir_tout()
	return true


## Choisir une brosse : l'index d'un terrain de `region.biomes`. Un index invalide n'est pas pris (la brosse
## reste où elle était). Choisir un terrain quitte le placement de lieu : le clic gauche repeint.
func choisir_brosse(index: int) -> void:
	if _region == null or index < 0 or index >= _region.biomes.size():
		return
	_brosse = index
	# Repeindre un biome laisse le placement de lieu, la zone armée et la porte armée de côté : une seule brosse
	# à la fois.
	var change := false
	if _lieu_choisi != null:
		_lieu_choisi = null
		change = true
	if _zone_choisie >= 0:
		_zone_choisie = -1
		change = true
	if _liaison_choisie != null:
		_liaison_choisie = null
		change = true
	if change:
		_rafraichir_le_choix_de_lieu()
		_rafraichir_le_choix_de_zone()
		_rafraichir_le_choix_de_liaison()
		_rafraichir_le_dessin()
	_rafraichir_le_choix_de_brosse()


## Peindre une case avec le terrain choisi — ou `index` s'il est donné (défaut : la brosse courante). Rend vrai
## si la case a changé : hors grille, brosse invalide, ou case déjà peinte de ce terrain rendent faux.
func peindre(coord: Vector2i, index: int = -2) -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var terrain_index := index if index != -2 else _brosse
	if terrain_index < 0 or terrain_index >= _region.biomes.size():
		return false
	if not _region.est_dans_la_grille(coord):
		return false
	if _region.biomes_cases.has(coord) and int(_region.biomes_cases[coord]) == terrain_index:
		return false
	_region.biomes_cases[coord] = terrain_index
	_marquer_modifie()
	return true


## Effacer le terrain d'une case (retour à la case sans biome : coût neutre `cout_heures_par_case`). Rend vrai
## si la case portait bien un terrain.
func effacer_case(coord: Vector2i) -> bool:
	if _region == null or not _region.est_bornee() or not _region.est_dans_la_grille(coord) \
			or not _region.biomes_cases.has(coord):
		return false
	_region.biomes_cases.erase(coord)
	_marquer_modifie()
	return true


## Remplir TOUTE la grille du terrain choisi (ou de `index`). Rend vrai si au moins une case a changé.
func remplir_tout(index: int = -2) -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var terrain_index := index if index != -2 else _brosse
	if terrain_index < 0 or terrain_index >= _region.biomes.size():
		return false
	var change := false
	for rangee in range(_region.hauteur_grille):
		for colonne in range(_region.largeur_grille):
			var coord := Vector2i(colonne, rangee)
			if _region.biomes_cases.has(coord) and int(_region.biomes_cases[coord]) == terrain_index:
				continue
			_region.biomes_cases[coord] = terrain_index
			change = true
	if change:
		_marquer_modifie()
	return change


## Vider toute la grille de ses terrains peints. Rend vrai si au moins une case a été effacée.
func effacer_tout() -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var change := false
	for rangee in range(_region.hauteur_grille):
		for colonne in range(_region.largeur_grille):
			var coord := Vector2i(colonne, rangee)
			if _region.biomes_cases.has(coord):
				_region.biomes_cases.erase(coord)
				change = true
	if change:
		_marquer_modifie()
	return change


## Ajouter un terrain à `region.biomes` (s'il n'y est pas déjà) et rendre son index — celui que la brosse prend
## aussitôt (`choisir_brosse`). Les index déjà peints ne bougent pas : le terrain neuf va à la FIN de la liste.
func ajouter_un_terrain(type_de_terrain: FicheTypeDeTerrain) -> int:
	if _region == null or type_de_terrain == null:
		return -1
	var existant := _region.biomes.find(type_de_terrain)
	if existant >= 0:
		return existant
	_region.biomes.append(type_de_terrain)
	_marquer_modifie()
	_rafraichir_la_palette()
	return _region.biomes.size() - 1


## CHOISIR UN LIEU À PLACER : le prochain clic gauche sur la carte écrit sa case (`FicheSite.case_carte`). Le lieu
## doit être déclaré par la région ouverte (`region.sites`). Choisir un lieu laisse la brosse de terrain de côté
## (le mode peinture reprend dès qu'on choisit un terrain ou qu'on annule). Rend faux si le lieu est étranger à la
## région ou si aucune région n'est ouverte.
func choisir_lieu(site: FicheSite) -> bool:
	if _region == null or site == null or not _region.sites.has(site):
		return false
	_lieu_choisi = site
	_zone_choisie = -1
	_liaison_choisie = null
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_choix_de_zone()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	_rafraichir_l_info_case()
	return true


## ANNULER LE PLACEMENT DE LIEU : le clic gauche redevient la brosse de terrain (celle qui était choisie).
func deselectionner_lieu() -> void:
	if _lieu_choisi == null:
		return
	_lieu_choisi = null
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_dessin()
	_rafraichir_l_info_case()


## POSER UN LIEU SUR UNE CASE de la grille : écrit `FicheSite.case_carte` et retient le lieu pour qu'« Enregistrer »
## réécrive son propre `.tres` s'il en a un. `site` par défaut = le lieu choisi. Rend vrai si la case a changé :
## hors grille, région sans grille, lieu étranger à la région ou case déjà occupée par ce lieu rendent faux.
func placer_le_lieu(coord: Vector2i, site: FicheSite = null) -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var lieu := site if site != null else _lieu_choisi
	if lieu == null or not _region.sites.has(lieu):
		return false
	if not _region.est_dans_la_grille(coord) or lieu.case_carte == coord:
		return false
	lieu.case_carte = coord
	if not _sites_deplaces.has(lieu):
		_sites_deplaces.append(lieu)
	_marquer_modifie()
	_rafraichir_le_choix_de_lieu()
	return true


## Ajouter un lieu à `region.sites` (s'il n'y est pas déjà) — un lieu du catalogue (`DefinitionsSites`), à placer
## ensuite avec `choisir_lieu`/`placer_le_lieu`. Le lieu neuf va à la FIN de la liste. Rend vrai s'il a été ajouté.
func ajouter_un_lieu(site: FicheSite) -> bool:
	if _region == null or site == null or _region.sites.has(site):
		return false
	_region.sites.append(site)
	_marquer_modifie()
	_rafraichir_les_lieux()
	return true


## ==============================================================================
## LES ZONES DE VOYAGE — des `FicheZoneDeVoyage` PEINTES sur la grille
## ==============================================================================

## AJOUTER UNE ZONE DE VOYAGE à la région, avec son identifiant et son nom (par défaut dérivés du rang) et la
## rendre armée pour la peinture. Rend son index (0 = la première zone), ou -1 sans région ouverte.
func ajouter_une_zone(identifiant: String = "", nom: String = "") -> int:
	if _region == null:
		return -1
	var zone := FicheZoneDeVoyage.new()
	var rang := _region.zones.size() + 1
	zone.id = identifiant.strip_edges() if not identifiant.strip_edges().is_empty() else "zone_%d" % rang
	zone.nom = nom.strip_edges() if not nom.strip_edges().is_empty() else "Zone %d" % rang
	_region.zones.append(zone)
	_zone_choisie = _region.zones.size() - 1
	_lieu_choisi = null
	_liaison_choisie = null
	_marquer_modifie()
	_rafraichir_les_zones()
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	return _zone_choisie


## CHOISIR LA ZONE À PEINDRE : le clic gauche peint cette zone sur la grille, le clic droit efface la zone de la
## case. Index -1 = quitter le mode zone (la brosse de biome reprend la main). Rend faux hors bornes.
func choisir_zone(index: int) -> bool:
	if index < -1:
		return false
	if index >= 0 and (_region == null or index >= _region.zones.size()):
		return false
	_zone_choisie = index
	if index >= 0:
		_lieu_choisi = null
		_liaison_choisie = null
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_choix_de_zone()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	_rafraichir_l_info_case()
	return true


## PEINDRE UNE ZONE SUR UNE CASE (celle de la zone armée si `index` est absent). Le biome, le lieu et le code de
## la case ne bougent pas : la zone se range à côté (`FicheRegion.zones_cases`). Rend vrai si la case a changé.
func peindre_zone(coord: Vector2i, index: int = -1) -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var cible := index if index >= 0 else _zone_choisie
	if cible < 0 or cible >= _region.zones.size():
		return false
	if not _region.est_dans_la_grille(coord):
		return false
	if _region.zones_cases.has(coord) and int(_region.zones_cases[coord]) == cible:
		return false
	_region.zones_cases[coord] = cible
	_marquer_modifie()
	return true


## EFFACER LA ZONE D'UNE CASE (le clic droit en mode zone) : la case redevient sans zone, son biome et son lieu ne
## bougent pas. Rend vrai si la case portait une zone.
func effacer_zone(coord: Vector2i) -> bool:
	if _region == null or not _region.zones_cases.has(coord):
		return false
	_region.zones_cases.erase(coord)
	_marquer_modifie()
	return true


## RETIRER UNE ZONE DE LA RÉGION : les cases qu'elle peignait redeviennent sans zone, et les zones suivantes
## glissent d'un cran (leurs cases suivent). Rend vrai si la zone existait.
func retirer_la_zone(index: int) -> bool:
	if _region == null or index < 0 or index >= _region.zones.size():
		return false
	_region.zones.remove_at(index)
	var restantes: Dictionary = {}
	for coord in _region.zones_cases:
		var z := int(_region.zones_cases[coord])
		if z == index:
			continue
		if z > index:
			z -= 1
		restantes[coord] = z
	_region.zones_cases = restantes
	if _zone_choisie == index:
		_zone_choisie = -1
	elif _zone_choisie > index:
		_zone_choisie -= 1
	_marquer_modifie()
	_rafraichir_les_zones()
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_dessin()
	return true


## ÉCRIRE UN CHAMP D'UNE ZONE DE VOYAGE : `id`, `nom` ou `chance_evenement_par_heure` (bornée à
## `CHANCE_DE_ZONE_MIN`..`CHANCE_DE_ZONE_MAX`). Rend vrai si la valeur a changé.
func modifier_la_zone(index: int, propriete: String, valeur: Variant) -> bool:
	if _region == null or index < 0 or index >= _region.zones.size():
		return false
	var zone := _region.zones[index]
	if zone == null:
		return false
	var ecrite: Variant = valeur
	match propriete:
		"id", "nom":
			ecrite = str(valeur)
		"chance_evenement_par_heure":
			ecrite = clampi(int(valeur), CHANCE_DE_ZONE_MIN, CHANCE_DE_ZONE_MAX)
		_:
			return false
	if zone.get(propriete) == ecrite:
		return false
	zone.set(propriete, ecrite)
	_marquer_modifie()
	_rafraichir_les_zones()
	return true


## ==============================================================================
## LES PORTES VERS D'AUTRES RÉGIONS — des `LiaisonRegion` éditables et plaçables
## ==============================================================================

## AJOUTER UNE PORTE à la région (identifiant et nom par défaut dérivés du rang, case sur (0, 0)) et la rendre
## armée pour poser sa case de départ. Rend son index, ou -1 sans région ouverte.
func ajouter_une_liaison(identifiant: String = "", nom: String = "") -> int:
	if _region == null:
		return -1
	var liaison := LiaisonRegion.new()
	var rang := _region.liaisons.size() + 1
	liaison.id = identifiant.strip_edges() if not identifiant.strip_edges().is_empty() else "porte_%d" % rang
	liaison.nom = nom.strip_edges() if not nom.strip_edges().is_empty() else "Porte %d" % rang
	_region.liaisons.append(liaison)
	_liaison_choisie = liaison
	_lieu_choisi = null
	_zone_choisie = -1
	_marquer_modifie()
	_rafraichir_les_liaisons()
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_choix_de_zone()
	_rafraichir_le_dessin()
	return _region.liaisons.size() - 1


## CHOISIR LA PORTE DONT ON POSE LA CASE DE DÉPART : le prochain clic gauche sur la carte écrit
## `LiaisonRegion.case_depart`. Index invalide refusé. Un index -1 annule le placement.
func choisir_liaison(index: int) -> bool:
	if index < -1:
		return false
	if index >= 0 and (_region == null or index >= _region.liaisons.size()):
		return false
	_liaison_choisie = null if index < 0 else _region.liaisons[index]
	if _liaison_choisie != null:
		_lieu_choisi = null
		_zone_choisie = -1
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
	_rafraichir_le_choix_de_zone()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	_rafraichir_l_info_case()
	return true


## ANNULER LE PLACEMENT DE PORTE.
func deselectionner_liaison() -> void:
	if _liaison_choisie == null:
		return
	_liaison_choisie = null
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	_rafraichir_l_info_case()


## POSER LA CASE DE DÉPART D'UNE PORTE : écrit `LiaisonRegion.case_depart`. Sans `liaison`, la porte armée sert.
## Rend vrai si la case a changé (hors grille, région sans grille ou même case rendent faux).
func placer_la_liaison(coord: Vector2i, liaison: LiaisonRegion = null) -> bool:
	if _region == null or not _region.est_bornee():
		return false
	var porte := liaison if liaison != null else _liaison_choisie
	if porte == null or not _region.liaisons.has(porte):
		return false
	if not _region.est_dans_la_grille(coord) or porte.case_depart == coord:
		return false
	porte.case_depart = coord
	_marquer_modifie()
	_rafraichir_les_liaisons()
	_rafraichir_le_dessin()
	return true


## RETIRER UNE PORTE DE LA RÉGION. Rend vrai si elle existait.
func retirer_la_liaison(index: int) -> bool:
	if _region == null or index < 0 or index >= _region.liaisons.size():
		return false
	var porte := _region.liaisons[index]
	if _liaison_choisie == porte:
		_liaison_choisie = null
	_region.liaisons.remove_at(index)
	_marquer_modifie()
	_rafraichir_les_liaisons()
	_rafraichir_le_choix_de_liaison()
	_rafraichir_le_dessin()
	return true


## ÉCRIRE UN CHAMP D'UNE PORTE : `id`, `nom`, `region_cible`, `site_arrivee`, `porte_arrivee`, `heures` ou
## `case_depart`. Choisir un lieu (`site_arrivee` non vide) efface la porte d'arrivée, et choisir une porte
## (`porte_arrivee` non vide) efface le lieu d'arrivée : une arrivée est l'un OU l'autre. Changer la région
## d'arrivée remet à vide ce qui n'appartient pas à la nouvelle région (sinon cela reste, pour ne pas perdre un
## choix valable quand on revient sur la même région). Rend vrai si quelque chose a changé.
func modifier_la_liaison(index: int, propriete: String, valeur: Variant) -> bool:
	if _region == null or index < 0 or index >= _region.liaisons.size():
		return false
	var porte := _region.liaisons[index]
	if porte == null:
		return false
	var ecrite: Variant = valeur
	match propriete:
		"id", "nom", "region_cible", "site_arrivee", "porte_arrivee":
			ecrite = str(valeur)
		"heures":
			ecrite = clampf(float(valeur), 0.0, 240.0)
		"case_depart":
			if not (valeur is Vector2i) or not _region.est_dans_la_grille(valeur as Vector2i):
				return false
			ecrite = valeur
		_:
			return false
	var change := false
	if propriete == "site_arrivee" and not str(ecrite).strip_edges().is_empty() \
			and not porte.porte_arrivee.is_empty():
		porte.porte_arrivee = ""
		change = true
	if propriete == "porte_arrivee" and not str(ecrite).strip_edges().is_empty() \
			and not porte.site_arrivee.is_empty():
		porte.site_arrivee = ""
		change = true
	if porte.get(propriete) != ecrite:
		porte.set(propriete, ecrite)
		change = true
	if not change:
		return false
	if propriete == "region_cible":
		var cible := _region_visee_du_dossier(porte.region_cible)
		if cible == null or cible.get_site(porte.site_arrivee) == null:
			porte.site_arrivee = ""
		if cible == null or DefinitionsRegions.get_liaison(cible, porte.porte_arrivee) == null:
			porte.porte_arrivee = ""
	_marquer_modifie()
	if propriete == "region_cible":
		# Les menus d'arrivée dépendent de la région visée : toute la ligne se relit.
		_rafraichir_les_liaisons()
	elif propriete == "id" or propriete == "nom":
		_rafraichir_le_texte_d_un_bouton_de_liaison(index)
	_rafraichir_le_dessin()
	return true


## ÉCRIRE UNE VARIABLE PRINCIPALE DE LA FICHE (`CHAMPS_EDITABLES`) — la porte unique des champs du panneau, et
## celle des essais. `largeur_grille` et `hauteur_grille` passent par `redimensionner` (qui retaille la grille).
## Rend vrai si la valeur a changé (même valeur, champ inconnu ou aucune région ouverte rendent faux).
func modifier_le_champ(propriete: String, valeur: Variant) -> bool:
	if _region == null or not CHAMPS_EDITABLES.has(propriete):
		return false
	if propriete == "largeur_grille":
		return redimensionner(int(valeur), _region.hauteur_grille)
	if propriete == "hauteur_grille":
		return redimensionner(_region.largeur_grille, int(valeur))
	var ecrite: Variant = valeur
	match propriete:
		"terrain_combat":
			# Une RÉFÉRENCE de `FicheTerrainCombat`, ou null pour « aucun » (arène par défaut).
			if valeur != null and not (valeur is FicheTerrainCombat):
				return false
			ecrite = valeur
		"id", "nom", "description":
			ecrite = str(valeur)
		"chance_evenement_par_heure", "chance_evenement_par_heure_nuit":
			ecrite = int(valeur)
		"taille_hex", "cout_heures_par_case", "heures_entre_evenements", "heures_entre_evenements_nuit":
			ecrite = float(valeur)
	if _region.get(propriete) == ecrite:
		return false
	_region.set(propriete, ecrite)
	_marquer_modifie()
	if propriete == "id" or propriete == "nom":
		_rafraichir_le_libelle_de_la_region()
	if propriete == "terrain_combat":
		_rafraichir_le_menu_de_terrain_combat()
	return true


## CHANGER LA TAILLE DE LA GRILLE HEXAGONALE. Ce qui rentre dans la nouvelle grille est gardé ; les cases de
## `biomes_cases` et de `zones_cases` qui en dépassent sont abandonnées (comme le « Redimensionner » de l'éditeur
## de cartes de donjon). Les lieux (`sites`) et les portes (`liaisons`) ne sont jamais supprimés : ce qui tombe
## hors grille est signalé par `avertissements()`. 0 × 0 rend la région à sa plaine ouverte (aucune case peinte
## possible, aucune donnée effacée). Rend vrai si la taille a changé.
func redimensionner(largeur: int, hauteur: int) -> bool:
	if _region == null:
		return false
	var nouvelle_largeur := clampi(largeur, 0, TAILLE_DE_GRILLE_MAX)
	var nouvelle_hauteur := clampi(hauteur, 0, TAILLE_DE_GRILLE_MAX)
	if nouvelle_largeur == _region.largeur_grille and nouvelle_hauteur == _region.hauteur_grille:
		return false
	_region.largeur_grille = nouvelle_largeur
	_region.hauteur_grille = nouvelle_hauteur
	if _region.est_bornee():
		for coord in _region.biomes_cases.keys():
			if not (coord is Vector2i) or not _region.est_dans_la_grille(coord as Vector2i):
				_region.biomes_cases.erase(coord)
		for coord in _region.zones_cases.keys():
			if not (coord is Vector2i) or not _region.est_dans_la_grille(coord as Vector2i):
				_region.zones_cases.erase(coord)
	_marquer_modifie()
	_rafraichir_les_champs()
	return true


## LES AVERTISSEMENTS DE LA FICHE OUVERTE, affichés en bas du panneau (comme ceux de l'éditeur de cartes) :
## identifiant vide, terrain de combat inconnu du catalogue, lieux ou portes tombés hors de la grille.
func avertissements() -> Array[String]:
	var liste: Array[String] = []
	if _region == null:
		return liste
	if _region.id.strip_edges().is_empty():
		liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_ID_TEXT"))
	var terrain_de_combat: FicheTerrainCombat = _region.terrain_combat
	if terrain_de_combat != null and TerrainsDeCombat.get_par_id(terrain_de_combat.id) != terrain_de_combat:
		liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_TERRAIN_TEXT")
			% _nom_du_terrain_combat(terrain_de_combat))
	for liaison in _region.liaisons:
		if liaison == null:
			continue
		if liaison.id.strip_edges().is_empty():
			liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_PORTE_SANS_ID_TEXT")
				% _nom_de_la_porte(liaison))
		var region_visee := _region_visee_du_dossier(liaison.region_cible)
		if region_visee == null:
			liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_PORTE_CIBLE_TEXT") % [
				_nom_de_la_porte(liaison),
				liaison.region_cible if not liaison.region_cible.strip_edges().is_empty() else "?",
			])
		else:
			if not liaison.site_arrivee.strip_edges().is_empty() \
					and region_visee.get_site(liaison.site_arrivee) == null:
				liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_PORTE_ARRIVEE_TEXT") % [
					_nom_de_la_porte(liaison), liaison.site_arrivee
				])
			if not liaison.porte_arrivee.strip_edges().is_empty() \
					and DefinitionsRegions.get_liaison(region_visee, liaison.porte_arrivee) == null:
				liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_PORTE_ARRIVEE_PORTE_TEXT") % [
					_nom_de_la_porte(liaison), liaison.porte_arrivee
				])
	if _region.est_bornee():
		for site in _region.sites:
			if site == null or _region.est_dans_la_grille(site.case_carte):
				continue
			liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_LIEU_TEXT") % [
				_nom_du_lieu(site), site.case_carte.x, site.case_carte.y
			])
		for liaison in _region.liaisons:
			if liaison == null or _region.est_dans_la_grille(liaison.case_depart):
				continue
			liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_PORTE_TEXT") % [
				_nom_de_la_porte(liaison), liaison.case_depart.x, liaison.case_depart.y
			])
	return liste


## Enregistrer la région ouverte dans son `.tres` (ou dans `chemin` s'il est donné — les essais s'en servent pour
## écrire hors de `res://Resources/`). Rend l'erreur de Godot.
func enregistrer(chemin: String = "") -> int:
	if _region == null:
		return ERR_UNCONFIGURED
	var cible := chemin if not chemin.is_empty() else _chemin
	if cible.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_region, cible)
	if erreur != OK:
		_ecrire_etat(Traduction.texte("EDITEUR_REGION_ECHEC_TEXT") % str(erreur))
		return erreur
	# LES LIEUX DÉPLACÉS : `case_carte` vit dans le `.tres` du lieu (`Resources/Sites/<id>.tres`), pas dans la
	# région — chaque lieu déplacé est donc réécrit sur SON chemin. Un lieu sans chemin (intégré à la région) est
	# déjà enregistré avec elle ; un lieu resté à sa place n'est jamais réécrit.
	for site in _sites_deplaces:
		# Un lieu intégré à la région a un chemin « ...tres::Resource_xxx » : il part avec la région, pas tout seul.
		if site == null or site.resource_path.is_empty() or site.resource_path.contains("::"):
			continue
		var erreur_du_lieu := ResourceSaver.save(site, site.resource_path)
		if erreur_du_lieu != OK:
			_ecrire_etat(Traduction.texte("EDITEUR_REGION_ECHEC_TEXT")
				% ("%s : %s" % [site.resource_path, str(erreur_du_lieu)]))
			return erreur_du_lieu
	_sites_deplaces.clear()
	if _chemin != cible:
		_region.take_over_path(cible)
	_chemin = cible
	_modifie = false
	_selectionner_la_region_courante()
	_rafraichir_l_etat()
	return OK


## ==============================================================================
## LES GESTES DE L'ÉCRAN
## ==============================================================================

func _sur_clic_de_case(coord: Vector2i, bouton: int) -> void:
	# MODE PLACEMENT DE PORTE : le clic gauche pose sa case de départ, le clic droit annule (sans toucher au
	# terrain : le glissement est arrêté).
	if _liaison_choisie != null:
		if bouton == MOUSE_BUTTON_RIGHT:
			deselectionner_liaison()
			if _canevas != null:
				_canevas.arreter_le_glissement()
		elif bouton == MOUSE_BUTTON_LEFT:
			placer_la_liaison(coord)
		return
	# MODE PLACEMENT DE LIEU : le clic gauche pose le lieu choisi, le clic droit annule le placement (et n'efface
	# pas le terrain : le glissement est arrêté pour que la suite du geste ne gomme rien).
	if _lieu_choisi != null:
		if bouton == MOUSE_BUTTON_RIGHT:
			deselectionner_lieu()
			if _canevas != null:
				_canevas.arreter_le_glissement()
		elif bouton == MOUSE_BUTTON_LEFT:
			placer_le_lieu(coord)
		return
	# MODE ZONE : le clic ne touche QUE la zone de voyage — le biome, le lieu et l'événement de la case restent
	# tels quels. Le clic droit efface la zone de la case.
	if _zone_choisie >= 0:
		if bouton == MOUSE_BUTTON_RIGHT:
			effacer_zone(coord)
		elif bouton == MOUSE_BUTTON_LEFT:
			peindre_zone(coord, _zone_choisie)
		return
	if bouton == MOUSE_BUTTON_RIGHT:
		effacer_case(coord)
	elif bouton == MOUSE_BUTTON_LEFT:
		peindre(coord)


func _sur_survol_de_case(_coord: Vector2i) -> void:
	_rafraichir_l_info_case()


func _sur_bouton_de_palette(index: int) -> void:
	choisir_brosse(index)


func _sur_ajout_de_terrain(index: int) -> void:
	# L'item 0 est le titre du menu : les terrains ajoutables commencent à 1.
	var rang := index - 1
	if rang < 0 or rang >= _types_ajoutables.size():
		return
	var type_du_sol := _types_ajoutables[rang]
	var nouvel_index := ajouter_un_terrain(type_du_sol)
	choisir_brosse(nouvel_index)
	_rafraichir_le_menu_d_ajout()


func _sur_bouton_de_lieu(site: FicheSite) -> void:
	if _lieu_choisi == site:
		deselectionner_lieu()
	else:
		choisir_lieu(site)


func _sur_ajout_de_lieu(index: int) -> void:
	# L'item 0 est le titre du menu : les lieux ajoutables commencent à 1.
	var rang := index - 1
	if rang < 0 or rang >= _sites_proposes.size():
		return
	var site := _sites_proposes[rang]
	if ajouter_un_lieu(site):
		choisir_lieu(site)


func _sur_bouton_de_zone(index: int) -> void:
	if _zone_choisie == index:
		choisir_zone(-1)
	else:
		choisir_zone(index)


func _on_zone_neuve_presse() -> void:
	ajouter_une_zone()


func _sur_bouton_de_liaison(liaison: LiaisonRegion) -> void:
	if _liaison_choisie == liaison:
		deselectionner_liaison()
		return
	var index := _region.liaisons.find(liaison) if _region != null else -1
	if index >= 0:
		choisir_liaison(index)


func _on_liaison_neuve_presse() -> void:
	ajouter_une_liaison()


func _sur_terrain_combat_choisi(index: int) -> void:
	if _en_rafraichissement or index < 0 or index >= _terrains_combat_proposes.size():
		return
	modifier_le_champ("terrain_combat", _terrains_combat_proposes[index])


func _on_redimensionner_presse() -> void:
	if _region == null:
		return
	redimensionner(int(_spin_largeur.value), int(_spin_hauteur.value))


func _on_enregistrer_presse() -> void:
	enregistrer()


func _on_tout_remplir_presse() -> void:
	remplir_tout()


func _on_tout_effacer_presse() -> void:
	effacer_tout()


func _choisir_region(index: int) -> void:
	if index < 0 or index >= _chemins.size():
		return
	charger(_chemins[index])


func _unhandled_key_input(evenement: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evenement is InputEventKey:
		var touche := evenement as InputEventKey
		if not touche.pressed:
			return
		if touche.keycode == KEY_S and (touche.ctrl_pressed or touche.meta_pressed):
			enregistrer()
			get_viewport().set_input_as_handled()
		elif touche.keycode == KEY_ESCAPE:
			if _liaison_choisie != null:
				deselectionner_liaison()
				get_viewport().set_input_as_handled()
			elif _lieu_choisi != null:
				deselectionner_lieu()
				get_viewport().set_input_as_handled()
			elif _zone_choisie >= 0:
				choisir_zone(-1)
				get_viewport().set_input_as_handled()


## ==============================================================================
## L'INTERFACE
## ==============================================================================

func _construire_l_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Fond sombre : l'éditeur est autonome, il n'a pas le décor d'un écran de jeu.
	var fond := ColorRect.new()
	fond.name = "Fond"
	fond.color = CanevasDeRegion.COULEUR_FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.name = "Marge"
	marge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 12)
	add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.name = "Colonne"
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)

	# LA BARRE DU HAUT : le titre, le choix de la région, l'état du fichier, « Enregistrer ».
	var barre := HBoxContainer.new()
	barre.name = "Barre"
	barre.add_theme_constant_override("separation", 8)
	colonne.add_child(barre)
	barre.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_TITRE_TEXT")))
	_choix_region = OptionButton.new()
	_choix_region.name = "ChoixRegion"
	_choix_region.focus_mode = Control.FOCUS_NONE
	_choix_region.custom_minimum_size = Vector2(260, 0)
	_choix_region.item_selected.connect(_choisir_region)
	barre.add_child(_choix_region)
	_etat = UiDEdition.texte_d_aide("")
	_etat.name = "Etat"
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre.add_child(_etat)
	_btn_enregistrer = UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_ENREGISTRER_TEXT"),
		_on_enregistrer_presse,
		Traduction.texte("EDITEUR_REGION_ENREGISTRER_TIP_TEXT")
	)
	_btn_enregistrer.name = "BtnEnregistrer"
	barre.add_child(_btn_enregistrer)

	colonne.add_child(UiDEdition.texte_d_aide(Traduction.texte("EDITEUR_REGION_AIDE_TEXT")))

	# LE CORPS : le canevas à gauche (il prend la place), la palette des biomes, puis la fiche de la région.
	var corps := HBoxContainer.new()
	corps.name = "Corps"
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_theme_constant_override("separation", 10)
	colonne.add_child(corps)

	# LE CANEVAS DANS UN CONTENEUR À DÉFILEMENT (comme la grille du `map_creator`), pour que le zoom agrandisse
	# la carte au lieu de l'écraser : au-delà de la place disponible, on fait défiler.
	_defilement_carte = ScrollContainer.new()
	_defilement_carte.name = "DefilementCarte"
	_defilement_carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement_carte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_child(_defilement_carte)
	_canevas = CanevasDeRegion.new()
	_canevas.name = "Canevas"
	_canevas.case_cliquee.connect(_sur_clic_de_case)
	_canevas.case_survolee.connect(_sur_survol_de_case)
	_canevas.molette.connect(func(tournee: int) -> void:
		regler_le_zoom(_taille_case + tournee * 6)
	)
	_canevas.deplacement.connect(defiler_la_carte)
	_defilement_carte.add_child(_canevas)

	var panneau := PanelContainer.new()
	panneau.name = "Panneau"
	panneau.custom_minimum_size = Vector2(340, 0)
	corps.add_child(panneau)
	var panneau_marge := MarginContainer.new()
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		panneau_marge.add_theme_constant_override(cote, 8)
	panneau.add_child(panneau_marge)
	var panneau_colonne := VBoxContainer.new()
	panneau_colonne.add_theme_constant_override("separation", 6)
	panneau_marge.add_child(panneau_colonne)

	# LE ZOOM DE LA CARTE : à la molette sur le canevas, ou par ces deux boutons (mêmes bornes que le map_creator).
	var ligne_zoom := HBoxContainer.new()
	ligne_zoom.name = "LigneZoom"
	ligne_zoom.add_theme_constant_override("separation", 6)
	panneau_colonne.add_child(ligne_zoom)
	var btn_zoom_moins := UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_ZOOM_MOINS_TEXT"),
		func() -> void: regler_le_zoom(_taille_case - ZOOM_PAS),
		Traduction.texte("EDITEUR_REGION_ZOOM_TIP_TEXT")
	)
	btn_zoom_moins.name = "BtnZoomMoins"
	ligne_zoom.add_child(btn_zoom_moins)
	var btn_zoom_plus := UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_ZOOM_PLUS_TEXT"),
		func() -> void: regler_le_zoom(_taille_case + ZOOM_PAS),
		Traduction.texte("EDITEUR_REGION_ZOOM_TIP_TEXT")
	)
	btn_zoom_plus.name = "BtnZoomPlus"
	ligne_zoom.add_child(btn_zoom_plus)

	panneau_colonne.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_PALETTE_TEXT")))
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panneau_colonne.add_child(defilement)
	var panneau_contenu := VBoxContainer.new()
	panneau_contenu.name = "ContenuPanneau"
	panneau_contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panneau_contenu.add_theme_constant_override("separation", 6)
	defilement.add_child(panneau_contenu)
	_palette = VBoxContainer.new()
	_palette.name = "Palette"
	_palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette.add_theme_constant_override("separation", 4)
	panneau_contenu.add_child(_palette)

	_menu_ajout = OptionButton.new()
	_menu_ajout.name = "MenuAjouterTerrain"
	_menu_ajout.focus_mode = Control.FOCUS_NONE
	_menu_ajout.item_selected.connect(_sur_ajout_de_terrain)
	panneau_contenu.add_child(_menu_ajout)

	var barre_outils := HBoxContainer.new()
	barre_outils.name = "Outils"
	barre_outils.add_theme_constant_override("separation", 6)
	panneau_contenu.add_child(barre_outils)
	barre_outils.add_child(UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_TOUT_REMPLIR_TEXT"), _on_tout_remplir_presse
	))
	barre_outils.add_child(UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_EFFACER_TOUT_TEXT"), _on_tout_effacer_presse
	))

	# LES ZONES DE VOYAGE : le pendant des zones de rencontre du map_creator — une liste de zones éditables et un
	# bouton d'ajout, la zone armée se peint au clic gauche sur la carte.
	panneau_contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_ZONES_TEXT")))
	_liste_zones = VBoxContainer.new()
	_liste_zones.name = "ListeZones"
	_liste_zones.add_theme_constant_override("separation", 4)
	panneau_contenu.add_child(_liste_zones)
	_btn_zone_neuve = UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_AJOUTER_ZONE_TEXT"), _on_zone_neuve_presse,
		Traduction.texte("EDITEUR_REGION_AJOUTER_ZONE_TIP_TEXT")
	)
	_btn_zone_neuve.name = "BtnZoneNeuve"
	panneau_contenu.add_child(_btn_zone_neuve)
	_aide_zone = UiDEdition.texte_d_aide("")
	_aide_zone.name = "AideZone"
	panneau_contenu.add_child(_aide_zone)

	# LES LIEUX : ce que la souris POSE sur la carte, à côté des terrains. Un lieu choisi prend le clic gauche.
	panneau_contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_LIEUX_TEXT")))
	_liste_lieux = VBoxContainer.new()
	_liste_lieux.name = "ListeLieux"
	_liste_lieux.add_theme_constant_override("separation", 4)
	panneau_contenu.add_child(_liste_lieux)
	_menu_ajouter_lieu = OptionButton.new()
	_menu_ajouter_lieu.name = "MenuAjouterLieu"
	_menu_ajouter_lieu.focus_mode = Control.FOCUS_NONE
	_menu_ajouter_lieu.item_selected.connect(_sur_ajout_de_lieu)
	panneau_contenu.add_child(_menu_ajouter_lieu)
	_aide_lieu = UiDEdition.texte_d_aide("")
	_aide_lieu.name = "AideLieu"
	panneau_contenu.add_child(_aide_lieu)

	# LES PORTES VERS D'AUTRES RÉGIONS : leurs champs s'éditent sur place, la case de départ se pose d'un clic.
	panneau_contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_LIAISONS_TEXT")))
	_liste_liaisons = VBoxContainer.new()
	_liste_liaisons.name = "ListeLiaisons"
	_liste_liaisons.add_theme_constant_override("separation", 4)
	panneau_contenu.add_child(_liste_liaisons)
	_btn_liaison_neuve = UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_AJOUTER_LIAISON_TEXT"), _on_liaison_neuve_presse,
		Traduction.texte("EDITEUR_REGION_AJOUTER_LIAISON_TIP_TEXT")
	)
	_btn_liaison_neuve.name = "BtnLiaisonNeuve"
	panneau_contenu.add_child(_btn_liaison_neuve)
	_aide_liaison = UiDEdition.texte_d_aide("")
	_aide_liaison.name = "AideLiaison"
	panneau_contenu.add_child(_aide_liaison)

	_compte = UiDEdition.texte_d_aide("")
	_compte.name = "Compte"
	panneau_contenu.add_child(_compte)
	_info_case = UiDEdition.texte_d_aide("")
	_info_case.name = "InfoCase"
	panneau_contenu.add_child(_info_case)

	corps.add_child(_construire_le_panneau_de_la_fiche())


## LE PANNEAU DE LA FICHE : les variables principales de `FicheRegion`, ligne par ligne (comme la fiche de
## l'étage du `map_creator`). Chaque champ écrit par `modifier_le_champ` ; les curseurs de taille de la grille,
## eux, ne retaillent qu'au clic sur « Redimensionner » (rétrécir abandonne ce qui dépasse).
func _construire_le_panneau_de_la_fiche() -> PanelContainer:
	var panneau := PanelContainer.new()
	panneau.name = "PanneauFiche"
	panneau.custom_minimum_size = Vector2(380, 0)
	var marge := MarginContainer.new()
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 8)
	panneau.add_child(marge)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 6)
	marge.add_child(colonne)
	colonne.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_FICHE_TEXT")))
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	var fiche := VBoxContainer.new()
	fiche.name = "Fiche"
	fiche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fiche.add_theme_constant_override("separation", 5)
	defilement.add_child(fiche)

	# --- L'IDENTITÉ ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_CHAMP_IDENTITE_TEXT")))
	_champ_id = LineEdit.new()
	_champ_id.name = "ChampId"
	_champ_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_id.tooltip_text = Traduction.texte("EDITEUR_REGION_CHAMP_ID_TIP_TEXT")
	_champ_id.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_le_champ("id", texte)
	)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_REGION_CHAMP_ID_TEXT"), _champ_id))
	_champ_nom = LineEdit.new()
	_champ_nom.name = "ChampNom"
	_champ_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_nom.tooltip_text = Traduction.texte("EDITEUR_REGION_CHAMP_NOM_TIP_TEXT")
	_champ_nom.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_le_champ("nom", texte)
	)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_REGION_CHAMP_NOM_TEXT"), _champ_nom))
	var etiquette_description := _etiquette_de_champ(
		Traduction.texte("EDITEUR_REGION_CHAMP_DESCRIPTION_TEXT"),
		Traduction.texte("EDITEUR_REGION_CHAMP_DESCRIPTION_TIP_TEXT")
	)
	fiche.add_child(etiquette_description)
	_champ_description = TextEdit.new()
	_champ_description.name = "ChampDescription"
	_champ_description.custom_minimum_size = Vector2(0, 92)
	_champ_description.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_champ_description.tooltip_text = Traduction.texte("EDITEUR_REGION_CHAMP_DESCRIPTION_TIP_TEXT")
	_champ_description.text_changed.connect(func() -> void:
		if not _en_rafraichissement:
			modifier_le_champ("description", _champ_description.text)
	)
	fiche.add_child(_champ_description)

	# --- LA GRILLE HEXAGONALE ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_CHAMP_GRILLE_TEXT")))
	var infobulle_grille := Traduction.texte("EDITEUR_REGION_CHAMP_TAILLE_GRILLE_TIP_TEXT")
	_spin_largeur = UiDEdition.spin(0, TAILLE_DE_GRILLE_MAX, infobulle_grille)
	_spin_largeur.name = "SpinLargeur"
	_spin_largeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spin_hauteur = UiDEdition.spin(0, TAILLE_DE_GRILLE_MAX, infobulle_grille)
	_spin_hauteur.name = "SpinHauteur"
	_spin_hauteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ligne_taille := HBoxContainer.new()
	ligne_taille.add_theme_constant_override("separation", 6)
	ligne_taille.add_child(_etiquette_de_champ(Traduction.texte("EDITEUR_REGION_CHAMP_LARGEUR_TEXT"), infobulle_grille))
	ligne_taille.add_child(_spin_largeur)
	ligne_taille.add_child(_etiquette_de_champ(Traduction.texte("EDITEUR_REGION_CHAMP_HAUTEUR_TEXT"), infobulle_grille))
	ligne_taille.add_child(_spin_hauteur)
	fiche.add_child(ligne_taille)
	_btn_redimensionner = UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_CHAMP_REDIMENSIONNER_TEXT"),
		_on_redimensionner_presse,
		Traduction.texte("EDITEUR_REGION_CHAMP_REDIMENSIONNER_TIP_TEXT")
	)
	_btn_redimensionner.name = "BtnRedimensionner"
	fiche.add_child(_btn_redimensionner)
	_spin_taille_hex = _spin_de_fiche(
		"SpinTailleHex", "taille_hex", 8.0, 256.0, 1.0, false,
		Traduction.texte("EDITEUR_REGION_CHAMP_TAILLE_HEX_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_TAILLE_HEX_TEXT"), _spin_taille_hex
	))
	_spin_cout = _spin_de_fiche(
		"SpinCout", "cout_heures_par_case", 0.0, 24.0, 0.25, false,
		Traduction.texte("EDITEUR_REGION_CHAMP_COUT_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_REGION_CHAMP_COUT_TEXT"), _spin_cout))

	# --- LES ÉVÉNEMENTS DE VOYAGE ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_CHAMP_EVENEMENTS_TEXT")))
	_spin_heures_jour = _spin_de_fiche(
		"SpinHeuresJour", "heures_entre_evenements", 0.25, 24.0, 0.25, false,
		Traduction.texte("EDITEUR_REGION_CHAMP_HEURES_JOUR_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_HEURES_JOUR_TEXT"), _spin_heures_jour
	))
	_spin_heures_nuit = _spin_de_fiche(
		"SpinHeuresNuit", "heures_entre_evenements_nuit", 0.0, 24.0, 0.25, false,
		Traduction.texte("EDITEUR_REGION_CHAMP_HEURES_NUIT_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_HEURES_NUIT_TEXT"), _spin_heures_nuit
	))
	_spin_chance_jour = _spin_de_fiche(
		"SpinChanceJour", "chance_evenement_par_heure", 0.0, 100.0, 1.0, true,
		Traduction.texte("EDITEUR_REGION_CHAMP_CHANCE_JOUR_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_CHANCE_JOUR_TEXT"), _spin_chance_jour
	))
	_spin_chance_nuit = _spin_de_fiche(
		"SpinChanceNuit", "chance_evenement_par_heure_nuit", 0.0, 100.0, 1.0, true,
		Traduction.texte("EDITEUR_REGION_CHAMP_CHANCE_NUIT_TIP_TEXT")
	)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_CHANCE_NUIT_TEXT"), _spin_chance_nuit
	))

	# --- LES COMBATS DE LA ROUTE ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_CHAMP_COMBATS_TEXT")))
	_menu_terrain_combat = OptionButton.new()
	_menu_terrain_combat.name = "MenuTerrainCombat"
	_menu_terrain_combat.focus_mode = Control.FOCUS_NONE
	_menu_terrain_combat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_terrain_combat.tooltip_text = Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_TIP_TEXT")
	_menu_terrain_combat.item_selected.connect(_sur_terrain_combat_choisi)
	fiche.add_child(_ligne_de_fiche(
		Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_TEXT"), _menu_terrain_combat
	))

	# --- LES AVERTISSEMENTS ---
	_avertissements = UiDEdition.texte_d_aide("")
	_avertissements.name = "Avertissements"
	_avertissements.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AVERTISSEMENT)
	_avertissements.visible = false
	fiche.add_child(_avertissements)
	return panneau


## Une ligne du panneau de la fiche : l'étiquette du champ à gauche, son contrôle à droite (qui prend la place).
func _ligne_de_fiche(texte: String, controle: Control) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	var etiquette := UiDEdition.etiquette(texte)
	etiquette.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	etiquette.tooltip_text = controle.tooltip_text
	ligne.add_child(etiquette)
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(controle)
	return ligne


func _etiquette_de_champ(texte: String, infobulle: String = "") -> Label:
	var etiquette := UiDEdition.etiquette(texte)
	etiquette.tooltip_text = infobulle
	etiquette.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return etiquette


## Un curseur qui écrit SON champ de la fiche à chaque changement de valeur.
func _spin_de_fiche(
	nom: String, propriete: String, mini: float, maxi: float, pas: float, arrondi: bool, infobulle: String
) -> SpinBox:
	var spin := SpinBox.new()
	spin.name = nom
	spin.min_value = mini
	spin.max_value = maxi
	spin.step = pas
	spin.rounded = arrondi
	spin.tooltip_text = infobulle
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.value_changed.connect(func(valeur: float) -> void:
		if not _en_rafraichissement:
			modifier_le_champ(propriete, int(valeur) if arrondi else valeur)
	)
	return spin


## Remplit le menu des régions depuis `dossier_des_regions` — chaque item porte le nom de la région (ou son id).
func _remplir_les_regions() -> void:
	_chemins.clear()
	if _choix_region == null:
		return
	_choix_region.clear()
	for chemin in fichiers_de_regions(dossier_des_regions):
		var region_lue := load(chemin) as FicheRegion
		if region_lue == null:
			continue
		_chemins.append(chemin)
		_choix_region.add_item(_nom_de_region(region_lue))
	if _choix_region.item_count == 0:
		_choix_region.add_item(Traduction.texte("EDITEUR_REGION_AUCUNE_REGION_TEXT"))
		_choix_region.set_item_disabled(0, true)
		_choix_region.select(-1)


func _selectionner_la_region_courante() -> void:
	if _choix_region == null:
		return
	var rang := _chemins.find(_chemin)
	if rang >= 0:
		_choix_region.select(rang)


## Remet le nom de la région ouverte à jour dans le menu quand on vient d'éditer son `nom` ou son `id`.
func _rafraichir_le_libelle_de_la_region() -> void:
	if _choix_region != null and _region != null:
		var rang := _chemins.find(_chemin)
		if rang >= 0 and rang < _choix_region.item_count:
			_choix_region.set_item_text(rang, _nom_de_region(_region))
	_rafraichir_l_etat()


## Reconstruit la palette : une ligne par terrain de `region.biomes` (pastille de sa couleur + bouton) et le menu
## « Ajouter un terrain… » avec les types du catalogue qui n'y sont pas encore.
func _rafraichir_la_palette() -> void:
	if _palette == null:
		return
	for enfant in _palette.get_children():
		_palette.remove_child(enfant)
		enfant.queue_free()
	_boutons_palette.clear()
	if _region != null:
		if _region.biomes.is_empty():
			_palette.add_child(UiDEdition.texte_d_aide(
				Traduction.texte("EDITEUR_REGION_AUCUNE_PALETTE_TEXT")
			))
		for index in range(_region.biomes.size()):
			_palette.add_child(_ligne_de_palette(index, _region.biomes[index]))
	_rafraichir_le_menu_d_ajout()
	_rafraichir_le_choix_de_brosse()


func _ligne_de_palette(index: int, terrain: FicheTypeDeTerrain) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.name = "Terrain_%d" % index
	ligne.add_theme_constant_override("separation", 6)
	var pastille := ColorRect.new()
	pastille.name = "Pastille"
	pastille.custom_minimum_size = Vector2(18, 18)
	pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pastille.color = terrain.couleur if terrain != null else GameConstants.COULEUR_DU_TERRAIN_DIFFICILE
	ligne.add_child(pastille)
	var bouton := Button.new()
	bouton.name = "Bouton_%d" % index
	bouton.text = _nom_du_terrain(terrain)
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.tooltip_text = terrain.description if terrain != null else ""
	bouton.pressed.connect(_sur_bouton_de_palette.bind(index))
	ligne.add_child(bouton)
	_boutons_palette.append(bouton)
	return ligne


func _rafraichir_le_choix_de_brosse() -> void:
	# Tant qu'un lieu, une zone ou une porte est armé, aucun terrain ne se montre armé : le clic gauche pose
	# l'autre outil, pas la brosse de biome.
	var biome_actif := _lieu_choisi == null and _zone_choisie < 0 and _liaison_choisie == null
	for index in range(_boutons_palette.size()):
		_boutons_palette[index].set_pressed_no_signal(index == _brosse and biome_actif)


func _rafraichir_le_menu_d_ajout() -> void:
	if _menu_ajout == null:
		return
	_menu_ajout.clear()
	_types_ajoutables.clear()
	if _region == null:
		_menu_ajout.visible = false
		return
	for type_du_sol in TypesDeTerrain.get_tous():
		if type_du_sol != null and not _region.biomes.has(type_du_sol):
			_types_ajoutables.append(type_du_sol)
	_menu_ajout.visible = true
	_menu_ajout.add_item(Traduction.texte("EDITEUR_REGION_AJOUTER_TERRAIN_TEXT"))
	_menu_ajout.set_item_disabled(0, true)
	for type_du_sol in _types_ajoutables:
		_menu_ajout.add_item(_nom_du_terrain(type_du_sol))
	_menu_ajout.select(0)


## Reconstruit la liste des lieux de la région (un bouton bascule par `FicheSite`) et le menu « Ajouter un lieu… »
## avec les lieux du catalogue (`DefinitionsSites`) absents de la région.
func _rafraichir_les_lieux() -> void:
	if _liste_lieux == null:
		return
	for enfant in _liste_lieux.get_children():
		_liste_lieux.remove_child(enfant)
		enfant.queue_free()
	_boutons_lieux.clear()
	if _region != null:
		if _region.sites.is_empty():
			_liste_lieux.add_child(UiDEdition.texte_d_aide(
				Traduction.texte("EDITEUR_REGION_AUCUNE_LIEU_TEXT")
			))
		for site in _region.sites:
			if site != null:
				_liste_lieux.add_child(_bouton_de_lieu(site))
	_rafraichir_le_menu_d_ajout_de_lieu()
	_rafraichir_le_choix_de_lieu()


func _bouton_de_lieu(site: FicheSite) -> Button:
	var bouton := Button.new()
	bouton.name = "Lieu_%d" % _boutons_lieux.size()
	bouton.text = _nom_du_lieu(site)
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var description := str(site.description).strip_edges()
	bouton.tooltip_text = description if not description.is_empty() \
		else Traduction.texte("EDITEUR_REGION_LIEU_BOUTON_TIP_TEXT")
	bouton.set_meta("site", site)
	bouton.pressed.connect(_sur_bouton_de_lieu.bind(site))
	_boutons_lieux.append(bouton)
	return bouton


## Met l'anneau du bouton sur le lieu choisi et explique le geste en cours sous la liste.
func _rafraichir_le_choix_de_lieu() -> void:
	for bouton in _boutons_lieux:
		bouton.set_pressed_no_signal(bouton.get_meta("site") == _lieu_choisi)
	if _aide_lieu == null:
		return
	if _region == null:
		_aide_lieu.text = ""
	elif _lieu_choisi != null:
		_aide_lieu.text = Traduction.texte("EDITEUR_REGION_LIEU_PLACER_TEXT") % [
			_nom_du_lieu(_lieu_choisi), _lieu_choisi.case_carte.x, _lieu_choisi.case_carte.y
		]
	else:
		_aide_lieu.text = Traduction.texte("EDITEUR_REGION_LIEU_CHOISIR_TEXT")


## Reconstruit la liste des ZONES DE VOYAGE : une ligne éditable par `FicheZoneDeVoyage` (bouton-brosse, ✕,
## identifiant, nom, chance propre). La zone armée se peint ensuite sur la carte.
func _rafraichir_les_zones() -> void:
	if _liste_zones == null:
		return
	var ancien := _en_rafraichissement
	_en_rafraichissement = true
	for enfant in _liste_zones.get_children():
		_liste_zones.remove_child(enfant)
		enfant.queue_free()
	_lignes_zones.clear()
	if _btn_zone_neuve != null:
		_btn_zone_neuve.disabled = _region == null
	if _region != null:
		if _region.zones.is_empty():
			_liste_zones.add_child(UiDEdition.texte_d_aide(
				Traduction.texte("EDITEUR_REGION_AUCUNE_ZONE_TEXT")
			))
		for index in range(_region.zones.size()):
			if _region.zones[index] != null:
				_liste_zones.add_child(_ligne_de_zone(index))
	_en_rafraichissement = ancien
	_rafraichir_le_choix_de_zone()


## UNE LIGNE DE ZONE : la brosse « Zone n° » et son « ✕ », puis ses champs (identifiant, nom, chance propre).
func _ligne_de_zone(index: int) -> VBoxContainer:
	var zone := _region.zones[index]
	var bloc := VBoxContainer.new()
	bloc.name = "Zone_%d" % index
	bloc.add_theme_constant_override("separation", 2)
	var ligne_titre := HBoxContainer.new()
	ligne_titre.add_theme_constant_override("separation", 4)
	bloc.add_child(ligne_titre)
	var bouton := Button.new()
	bouton.name = "BoutonZone_%d" % index
	bouton.text = Traduction.texte("EDITEUR_REGION_ZONE_BOUTON_TEXT") % (index + 1)
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.tooltip_text = Traduction.texte("EDITEUR_REGION_ZONE_BOUTON_TIP_TEXT")
	bouton.set_pressed_no_signal(_zone_choisie == index)
	bouton.pressed.connect(_sur_bouton_de_zone.bind(index))
	ligne_titre.add_child(bouton)
	var retirer := UiDEdition.bouton(
		"✕", func() -> void: retirer_la_zone(index),
		Traduction.texte("EDITEUR_REGION_ZONE_RETIRER_TIP_TEXT")
	)
	retirer.name = "RetirerZone_%d" % index
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne_titre.add_child(retirer)
	_lignes_zones.append({"bouton": bouton, "zone": zone})

	var champ_id := LineEdit.new()
	champ_id.name = "ChampZoneId_%d" % index
	champ_id.text = str(zone.id)
	champ_id.tooltip_text = Traduction.texte("EDITEUR_REGION_ZONE_ID_TIP_TEXT")
	champ_id.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_la_zone(index, "id", texte)
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_ZONE_ID_TEXT"), champ_id))
	var champ_nom := LineEdit.new()
	champ_nom.name = "ChampZoneNom_%d" % index
	champ_nom.text = str(zone.nom)
	champ_nom.tooltip_text = Traduction.texte("EDITEUR_REGION_ZONE_NOM_TIP_TEXT")
	champ_nom.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_la_zone(index, "nom", texte)
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_ZONE_NOM_TEXT"), champ_nom))
	var spin_chance := SpinBox.new()
	spin_chance.name = "SpinZoneChance_%d" % index
	spin_chance.min_value = float(CHANCE_DE_ZONE_MIN)
	spin_chance.max_value = float(CHANCE_DE_ZONE_MAX)
	spin_chance.step = 1.0
	spin_chance.rounded = true
	spin_chance.value = float(zone.chance_evenement_par_heure)
	spin_chance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_chance.tooltip_text = Traduction.texte("EDITEUR_REGION_ZONE_CHANCE_TIP_TEXT")
	spin_chance.value_changed.connect(func(valeur: float) -> void:
		if not _en_rafraichissement:
			modifier_la_zone(index, "chance_evenement_par_heure", int(valeur))
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_ZONE_CHANCE_TEXT"), spin_chance))
	return bloc


## Une ligne compacte du panneau (étiquette courte à gauche, contrôle à droite) — pour les zones et les portes,
## où la place manque.
func _ligne_compacte(texte: String, controle: Control) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)
	var etiquette := UiDEdition.etiquette(texte)
	etiquette.custom_minimum_size = Vector2(74, 0)
	etiquette.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	etiquette.tooltip_text = controle.tooltip_text
	ligne.add_child(etiquette)
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(controle)
	return ligne


## Met l'anneau sur la zone armée et explique le geste en cours sous la liste.
func _rafraichir_le_choix_de_zone() -> void:
	for ligne in _lignes_zones:
		var bouton := ligne.get("bouton") as Button
		var zone := ligne.get("zone") as FicheZoneDeVoyage
		if bouton == null or zone == null:
			continue
		var index := _region.zones.find(zone) if _region != null else -1
		bouton.set_pressed_no_signal(index >= 0 and index == _zone_choisie)
	if _aide_zone == null:
		return
	if _region == null:
		_aide_zone.text = ""
	elif _zone_choisie >= 0 and _zone_choisie < _region.zones.size():
		_aide_zone.text = Traduction.texte("EDITEUR_REGION_ZONE_PEINDRE_TEXT") % [
			_nom_de_la_zone(_region.zones[_zone_choisie])
		]
	else:
		_aide_zone.text = Traduction.texte("EDITEUR_REGION_ZONE_CHOISIR_TEXT")


## Reconstruit les PORTES de la région et le cache des régions du dossier qui garnit leurs menus.
func _rafraichir_les_liaisons() -> void:
	if _liste_liaisons == null:
		return
	var ancien := _en_rafraichissement
	_en_rafraichissement = true
	_recharger_les_regions_du_dossier()
	for enfant in _liste_liaisons.get_children():
		_liste_liaisons.remove_child(enfant)
		enfant.queue_free()
	_lignes_liaisons.clear()
	if _btn_liaison_neuve != null:
		_btn_liaison_neuve.disabled = _region == null
	if _region != null:
		if _region.liaisons.is_empty():
			_liste_liaisons.add_child(UiDEdition.texte_d_aide(
				Traduction.texte("EDITEUR_REGION_AUCUNE_LIAISON_TEXT")
			))
		for index in range(_region.liaisons.size()):
			if _region.liaisons[index] != null:
				_liste_liaisons.add_child(_ligne_de_liaison(index))
	_en_rafraichissement = ancien
	_rafraichir_le_choix_de_liaison()


## UNE LIGNE DE PORTE : le bouton-brosse et son « ✕ », puis l'identifiant, le nom, la région d'arrivée, le lieu
## d'arrivée et les heures de traversée.
func _ligne_de_liaison(index: int) -> VBoxContainer:
	var porte := _region.liaisons[index]
	var bloc := VBoxContainer.new()
	bloc.name = "Liaison_%d" % index
	bloc.add_theme_constant_override("separation", 2)
	var ligne_titre := HBoxContainer.new()
	ligne_titre.add_theme_constant_override("separation", 4)
	bloc.add_child(ligne_titre)
	var bouton := Button.new()
	bouton.name = "BoutonLiaison_%d" % index
	bouton.text = _texte_du_bouton_de_liaison(index, porte)
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.clip_text = true
	bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bouton.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_BOUTON_TIP_TEXT")
	bouton.set_pressed_no_signal(_liaison_choisie == porte)
	bouton.pressed.connect(_sur_bouton_de_liaison.bind(porte))
	ligne_titre.add_child(bouton)
	var retirer := UiDEdition.bouton(
		"✕", func() -> void: retirer_la_liaison(index),
		Traduction.texte("EDITEUR_REGION_LIAISON_RETIRER_TIP_TEXT")
	)
	retirer.name = "RetirerLiaison_%d" % index
	retirer.custom_minimum_size = Vector2(34, 0)
	ligne_titre.add_child(retirer)
	_lignes_liaisons.append({"bouton": bouton, "liaison": porte})

	var champ_id := LineEdit.new()
	champ_id.name = "ChampLiaisonId_%d" % index
	champ_id.text = str(porte.id)
	champ_id.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_ID_TIP_TEXT")
	champ_id.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "id", texte)
			_rafraichir_le_texte_d_un_bouton_de_liaison(index)
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_ID_TEXT"), champ_id))
	var champ_nom := LineEdit.new()
	champ_nom.name = "ChampLiaisonNom_%d" % index
	champ_nom.text = str(porte.nom)
	champ_nom.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_NOM_TIP_TEXT")
	champ_nom.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "nom", texte)
			_rafraichir_le_texte_d_un_bouton_de_liaison(index)
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_NOM_TEXT"), champ_nom))

	var menu_region := OptionButton.new()
	menu_region.name = "MenuLiaisonRegion_%d" % index
	menu_region.focus_mode = Control.FOCUS_NONE
	menu_region.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_region.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_REGION_TIP_TEXT")
	menu_region.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_AUCUNE_REGION_TEXT"))
	menu_region.set_item_metadata(0, "")
	for region_lue in _regions_du_dossier:
		if region_lue == null:
			continue
		menu_region.add_item(_nom_de_region(region_lue))
		menu_region.set_item_metadata(menu_region.item_count - 1, str(region_lue.id))
	var rang_region := _index_de_metadata(menu_region, str(porte.region_cible))
	if rang_region < 0:
		menu_region.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_REGION_INCONNUE_TEXT")
			% str(porte.region_cible))
		menu_region.set_item_metadata(menu_region.item_count - 1, str(porte.region_cible))
		rang_region = menu_region.item_count - 1
	menu_region.select(rang_region)
	menu_region.item_selected.connect(func(rang: int) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "region_cible", str(menu_region.get_item_metadata(rang)))
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_REGION_TEXT"), menu_region))

	var menu_site := OptionButton.new()
	menu_site.name = "MenuLiaisonSite_%d" % index
	menu_site.focus_mode = Control.FOCUS_NONE
	menu_site.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_site.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_SITE_TIP_TEXT")
	menu_site.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_ARRIVEE_DEFAUT_TEXT"))
	menu_site.set_item_metadata(0, "")
	var region_cible := _region_visee_du_dossier(porte.region_cible)
	if region_cible != null:
		for site in region_cible.get_sites():
			if site == null:
				continue
			menu_site.add_item(_nom_du_lieu(site))
			menu_site.set_item_metadata(menu_site.item_count - 1, str(site.id))
	var rang_site := _index_de_metadata(menu_site, str(porte.site_arrivee))
	if rang_site < 0:
		menu_site.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_SITE_INCONNU_TEXT")
			% str(porte.site_arrivee))
		menu_site.set_item_metadata(menu_site.item_count - 1, str(porte.site_arrivee))
		rang_site = menu_site.item_count - 1
	menu_site.select(rang_site)
	menu_site.item_selected.connect(func(rang: int) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "site_arrivee", str(menu_site.get_item_metadata(rang)))
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_SITE_TEXT"), menu_site))

	# LA PORTE D'ARRIVÉE : une autre porte de la région visée, où l'équipe se pose en arrivant. Vide = la porte
	# de retour automatique, ou le lieu d'arrivée.
	var menu_porte := OptionButton.new()
	menu_porte.name = "MenuLiaisonPorte_%d" % index
	menu_porte.focus_mode = Control.FOCUS_NONE
	menu_porte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_porte.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_PORTE_TIP_TEXT")
	menu_porte.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_PORTE_AUCUNE_TEXT"))
	menu_porte.set_item_metadata(0, "")
	if region_cible != null:
		for autre in region_cible.liaisons:
			if autre == null or autre == porte or str(autre.id).strip_edges().is_empty():
				continue
			menu_porte.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_PORTE_OPTION_TEXT")
				% _nom_de_la_porte(autre))
			menu_porte.set_item_metadata(menu_porte.item_count - 1, str(autre.id))
	var rang_porte := _index_de_metadata(menu_porte, str(porte.porte_arrivee))
	if rang_porte < 0:
		menu_porte.add_item(Traduction.texte("EDITEUR_REGION_LIAISON_PORTE_INCONNUE_TEXT")
			% str(porte.porte_arrivee))
		menu_porte.set_item_metadata(menu_porte.item_count - 1, str(porte.porte_arrivee))
		rang_porte = menu_porte.item_count - 1
	menu_porte.select(rang_porte)
	menu_porte.item_selected.connect(func(rang: int) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "porte_arrivee", str(menu_porte.get_item_metadata(rang)))
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_PORTE_TEXT"), menu_porte))

	var spin_heures := SpinBox.new()
	spin_heures.name = "SpinLiaisonHeures_%d" % index
	spin_heures.min_value = 0.0
	spin_heures.max_value = 240.0
	spin_heures.step = 0.5
	spin_heures.value = float(porte.heures)
	spin_heures.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin_heures.tooltip_text = Traduction.texte("EDITEUR_REGION_LIAISON_HEURES_TIP_TEXT")
	spin_heures.value_changed.connect(func(valeur: float) -> void:
		if not _en_rafraichissement:
			modifier_la_liaison(index, "heures", valeur)
	)
	bloc.add_child(_ligne_compacte(Traduction.texte("EDITEUR_REGION_LIAISON_HEURES_TEXT"), spin_heures))
	return bloc


## Le texte du bouton-brosse d'une porte : son nom et sa case de départ.
func _texte_du_bouton_de_liaison(index: int, porte: LiaisonRegion) -> String:
	if porte == null:
		return ""
	return Traduction.texte("EDITEUR_REGION_LIAISON_BOUTON_TEXT") % [
		index + 1, _nom_de_la_porte(porte), porte.case_depart.x, porte.case_depart.y
	]


## Remet le libellé du bouton-brosse d'une porte à jour pendant qu'on tape son nom (sans reconstruire la ligne).
func _rafraichir_le_texte_d_un_bouton_de_liaison(index: int) -> void:
	if _region == null or index < 0 or index >= _region.liaisons.size():
		return
	for ligne in _lignes_liaisons:
		if ligne.get("liaison") == _region.liaisons[index]:
			var bouton := ligne.get("bouton") as Button
			if bouton != null:
				bouton.text = _texte_du_bouton_de_liaison(index, _region.liaisons[index])
			return


## Met l'anneau sur la porte armée et explique le geste en cours sous la liste.
func _rafraichir_le_choix_de_liaison() -> void:
	for ligne in _lignes_liaisons:
		var bouton := ligne.get("bouton") as Button
		var porte := ligne.get("liaison") as LiaisonRegion
		if bouton != null:
			bouton.set_pressed_no_signal(porte != null and porte == _liaison_choisie)
	if _aide_liaison == null:
		return
	if _region == null:
		_aide_liaison.text = ""
	elif _liaison_choisie != null:
		_aide_liaison.text = Traduction.texte("EDITEUR_REGION_LIAISON_PLACER_TEXT") % [
			_nom_de_la_porte(_liaison_choisie),
			_liaison_choisie.case_depart.x, _liaison_choisie.case_depart.y,
		]
	else:
		_aide_liaison.text = Traduction.texte("EDITEUR_REGION_LIAISON_CHOISIR_TEXT")


## Recharge la liste des `FicheRegion` du dossier de l'éditeur (pour les menus de région cible des portes).
func _recharger_les_regions_du_dossier() -> void:
	_regions_du_dossier.clear()
	for chemin in fichiers_de_regions(dossier_des_regions):
		var region_lue := load(chemin) as FicheRegion
		if region_lue != null:
			_regions_du_dossier.append(region_lue)


## La région visée par une porte : la région ouverte elle-même si la cible est son identifiant, sinon celle du
## dossier de l'éditeur. (La région ouverte n'est pas forcément relue depuis le disque, ou peut avoir été modifiée.)
func _region_visee_du_dossier(identifiant: String) -> FicheRegion:
	var id_vise := identifiant.strip_edges()
	if not id_vise.is_empty() and _region != null and id_vise == str(_region.id).strip_edges():
		return _region
	return _region_du_dossier(id_vise)


## La région du dossier de l'éditeur qui porte cet identifiant, ou null.
func _region_du_dossier(identifiant: String) -> FicheRegion:
	var id_vise := identifiant.strip_edges()
	if id_vise.is_empty():
		return null
	for region_lue in _regions_du_dossier:
		if region_lue != null and str(region_lue.id) == id_vise:
			return region_lue
	_recharger_les_regions_du_dossier()
	for region_lue in _regions_du_dossier:
		if region_lue != null and str(region_lue.id) == id_vise:
			return region_lue
	return null


## L'index de l'item d'un menu dont la métadonnée vaut `valeur`, ou -1.
static func _index_de_metadata(menu: OptionButton, valeur: String) -> int:
	for i in range(menu.item_count):
		if str(menu.get_item_metadata(i)) == valeur:
			return i
	return -1


func _rafraichir_le_menu_d_ajout_de_lieu() -> void:
	if _menu_ajouter_lieu == null:
		return
	_menu_ajouter_lieu.clear()
	_sites_proposes.clear()
	if _region == null:
		_menu_ajouter_lieu.visible = false
		return
	for site_catalogue in DefinitionsSites.get_tous():
		if site_catalogue != null and not _region.sites.has(site_catalogue):
			_sites_proposes.append(site_catalogue)
	_menu_ajouter_lieu.visible = true
	_menu_ajouter_lieu.add_item(Traduction.texte("EDITEUR_REGION_AJOUTER_LIEU_TEXT"))
	_menu_ajouter_lieu.set_item_disabled(0, true)
	for site_catalogue in _sites_proposes:
		_menu_ajouter_lieu.add_item(_nom_du_lieu(site_catalogue))
	_menu_ajouter_lieu.disabled = _sites_proposes.is_empty()
	_menu_ajouter_lieu.select(0)


## Le menu du terrain de combat : « Aucun (arène par défaut) », puis les RESSOURCES `FicheTerrainCombat` du
## catalogue `TerrainsDeCombat` ; une fiche que le catalogue ne contient pas (créée en code, fichier hors dossier)
## est gardée en fin de liste sous son nom, pour ne pas la perdre.
func _rafraichir_le_menu_de_terrain_combat() -> void:
	if _menu_terrain_combat == null:
		return
	var ancien := _en_rafraichissement
	_en_rafraichissement = true
	_menu_terrain_combat.clear()
	_terrains_combat_proposes.clear()
	_menu_terrain_combat.add_item(Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_AUCUN_TEXT"))
	_terrains_combat_proposes.append(null)
	for terrain in TerrainsDeCombat.get_tous():
		if terrain == null:
			continue
		_menu_terrain_combat.add_item(_nom_du_terrain_combat(terrain))
		_terrains_combat_proposes.append(terrain)
	var choisi := 0
	if _region != null:
		var courant := _region.terrain_combat
		choisi = _terrains_combat_proposes.find(courant)
		if choisi < 0:
			_menu_terrain_combat.add_item(
				Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_INCONNU_TEXT")
				% _nom_du_terrain_combat(courant)
			)
			_terrains_combat_proposes.append(courant)
			choisi = _terrains_combat_proposes.size() - 1
		_menu_terrain_combat.disabled = false
	else:
		_menu_terrain_combat.disabled = true
	_menu_terrain_combat.select(choisi)
	_en_rafraichissement = ancien


## Les champs du panneau montrent l'état de la région ouverte (ou se vident et se désactivent sans région).
func _rafraichir_les_champs() -> void:
	if _champ_id == null:
		return
	var ouverte := _region != null
	_en_rafraichissement = true
	for champ in [_champ_id, _champ_nom]:
		(champ as LineEdit).editable = ouverte
	_champ_description.editable = ouverte
	_spin_largeur.editable = ouverte
	_spin_hauteur.editable = ouverte
	_spin_taille_hex.editable = ouverte
	_spin_cout.editable = ouverte
	_spin_heures_jour.editable = ouverte
	_spin_heures_nuit.editable = ouverte
	_spin_chance_jour.editable = ouverte
	_spin_chance_nuit.editable = ouverte
	_btn_redimensionner.disabled = not ouverte
	if ouverte:
		UiDEdition.ecrire_texte(_champ_id, str(_region.id))
		UiDEdition.ecrire_texte(_champ_nom, str(_region.nom))
		if _champ_description.text != _region.description:
			_champ_description.text = _region.description
		_spin_largeur.set_value_no_signal(float(_region.largeur_grille))
		_spin_hauteur.set_value_no_signal(float(_region.hauteur_grille))
		_spin_taille_hex.set_value_no_signal(_region.taille_hex)
		_spin_cout.set_value_no_signal(_region.cout_heures_par_case)
		_spin_heures_jour.set_value_no_signal(_region.heures_entre_evenements)
		_spin_heures_nuit.set_value_no_signal(_region.heures_entre_evenements_nuit)
		_spin_chance_jour.set_value_no_signal(float(_region.chance_evenement_par_heure))
		_spin_chance_nuit.set_value_no_signal(float(_region.chance_evenement_par_heure_nuit))
	else:
		UiDEdition.ecrire_texte(_champ_id, "")
		UiDEdition.ecrire_texte(_champ_nom, "")
		if _champ_description.text != "":
			_champ_description.text = ""
		for spin in [_spin_largeur, _spin_hauteur, _spin_taille_hex, _spin_cout, _spin_heures_jour,
				_spin_heures_nuit, _spin_chance_jour, _spin_chance_nuit]:
			var curseur := spin as SpinBox
			curseur.set_value_no_signal(curseur.min_value)
	_en_rafraichissement = false
	_rafraichir_le_menu_de_terrain_combat()
	_rafraichir_les_avertissements()


func _rafraichir_les_avertissements() -> void:
	if _avertissements == null:
		return
	var liste := avertissements()
	_avertissements.text = "\n".join(PackedStringArray(liste))
	_avertissements.visible = not liste.is_empty()


## ==============================================================================
## LES RAFRAÎCHISSEMENTS
## ==============================================================================

func _marquer_modifie() -> void:
	_modifie = true
	_rafraichir_le_dessin()
	_rafraichir_l_etat()
	_rafraichir_le_compte()
	_rafraichir_l_info_case()
	_rafraichir_les_avertissements()


func _rafraichir_le_dessin() -> void:
	if _canevas == null:
		return
	_canevas.region = _region
	_canevas.lieu_choisi = _lieu_choisi
	_canevas.liaison_choisie = _liaison_choisie
	_canevas.taille_case = float(_taille_case)
	if _region != null and _region.est_bornee():
		var taille := _canevas.taille_du_dessin()
		_canevas.custom_minimum_size = taille
		_canevas.size = taille
	else:
		_canevas.custom_minimum_size = Vector2(480, 360)
		_canevas.size = _canevas.custom_minimum_size
	_canevas.rafraichir()


func _rafraichir_tout() -> void:
	_rafraichir_le_dessin()
	_rafraichir_la_palette()
	_rafraichir_les_zones()
	_rafraichir_les_lieux()
	_rafraichir_les_liaisons()
	_rafraichir_les_champs()
	_rafraichir_l_etat()
	_rafraichir_le_compte()
	_rafraichir_l_info_case()


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	if _region == null:
		_etat.text = Traduction.texte("EDITEUR_REGION_AUCUNE_REGION_TEXT")
		return
	var etat := Traduction.texte("EDITEUR_REGION_ETAT_MODIFIE_TEXT") if _modifie \
		else Traduction.texte("EDITEUR_REGION_ETAT_ENREGISTRE_TEXT")
	var nom := _chemin.get_file() if not _chemin.is_empty() else _nom_de_region(_region)
	_etat.text = Traduction.texte("EDITEUR_REGION_ETAT_TEXT") % [nom, etat]


func _ecrire_etat(texte: String) -> void:
	if _etat != null:
		_etat.text = texte


func _rafraichir_le_compte() -> void:
	if _compte == null:
		return
	if _region == null or not _region.est_bornee():
		_compte.text = Traduction.texte("EDITEUR_REGION_SANS_GRILLE_TEXT")
		return
	var peintes := 0
	for rangee in range(_region.hauteur_grille):
		for colonne in range(_region.largeur_grille):
			if _region.get_biome(Vector2i(colonne, rangee)) != null:
				peintes += 1
	_compte.text = Traduction.texte("EDITEUR_REGION_COMPTE_TEXT") % [
		peintes, _region.largeur_grille * _region.hauteur_grille
	]


func _rafraichir_l_info_case() -> void:
	if _info_case == null:
		return
	if _region == null or _canevas == null or not _region.est_dans_la_grille(_canevas.coord_survolee):
		_info_case.text = ""
		return
	var case_visee: Vector2i = _canevas.coord_survolee
	var biome := _region.get_biome(case_visee)
	if biome == null:
		_info_case.text = Traduction.texte("EDITEUR_REGION_CASE_VIDE_TEXT") % [case_visee.x, case_visee.y]
	else:
		_info_case.text = Traduction.texte("EDITEUR_REGION_CASE_PEINTE_TEXT") % [
			case_visee.x, case_visee.y, _nom_du_terrain(biome)
		]
	var zone := _region.get_zone(case_visee)
	if zone != null:
		_info_case.text += "\n" + Traduction.texte("EDITEUR_REGION_CASE_ZONE_TEXT") % _nom_de_la_zone(zone)


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

static func _nom_de_region(region_lue: FicheRegion) -> String:
	if region_lue == null:
		return ""
	var nom := str(region_lue.nom).strip_edges()
	if nom.is_empty():
		return region_lue.id
	return nom


static func _nom_du_terrain(terrain: FicheTypeDeTerrain) -> String:
	if terrain == null:
		return ""
	var nom := str(terrain.nom).strip_edges()
	if nom.is_empty():
		return terrain.id
	return nom


static func _nom_du_lieu(site: FicheSite) -> String:
	if site == null:
		return ""
	var nom := str(site.nom_affiche).strip_edges()
	if nom.is_empty():
		nom = str(site.nom).strip_edges()
	if nom.is_empty():
		return site.id
	return nom


static func _nom_de_la_porte(liaison: LiaisonRegion) -> String:
	if liaison == null:
		return ""
	var nom := str(liaison.nom).strip_edges()
	if nom.is_empty():
		return liaison.id
	return nom


static func _nom_de_la_zone(zone: FicheZoneDeVoyage) -> String:
	if zone == null:
		return ""
	var nom := str(zone.nom).strip_edges()
	if nom.is_empty():
		return zone.id
	return nom


static func _nom_du_terrain_combat(terrain: FicheTerrainCombat) -> String:
	if terrain == null:
		return ""
	var nom := str(terrain.nom).strip_edges()
	if not nom.is_empty():
		return nom
	if not terrain.id.strip_edges().is_empty():
		return terrain.id
	if not terrain.resource_path.is_empty():
		return terrain.resource_path.get_file().get_basename()
	return Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_AUCUN_TEXT")
