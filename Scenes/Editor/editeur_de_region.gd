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
## chances du jour et de la nuit) et `terrain_combat`. LES LISTES (lieux `sites`, portes `liaisons`, événements,
## zones) ne sont jamais touchées par l'éditeur : elles restent dans la fiche, à l'inspecteur ou à l'éditeur de
## données (F10).
##
## ⭐ LES LIEUX SE PLACENT À LA SOURIS : la section « Lieux de la région » liste les `sites` de la fiche ; on
## choisit un lieu, puis un clic sur la carte écrit sa case (`FicheSite.case_carte`) — le canevas dessine chaque
## lieu à sa case. « Ajouter un lieu… » prend un lieu du catalogue (`DefinitionsSites`, absent de la région) et
## l'ajoute à la fin de `sites`. ⚠️ UN LIEU VIT DANS SON PROPRE `.tres` (`Resources/Sites/<id>.tres`) : les lieux
## déplacés sont enregistrés eux aussi par « Enregistrer » (sur leur propre `resource_path`), en plus de la région ;
## un lieu resté à sa place n'est jamais réécrit.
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
## Les lieux dont la case a été changée depuis l'ouverture : eux seuls sont réécrits par « Enregistrer ».
var _sites_deplaces: Array[FicheSite] = []
## Les chemins des régions du dossier, dans l'ordre du menu (même index que lui).
var _chemins: Array[String] = []
## Pendant un rafraîchissement des champs, leurs signaux ne doivent pas réécrire la fiche.
var _en_rafraichissement: bool = false

var _choix_region: OptionButton = null
var _etat: Label = null
var _btn_enregistrer: Button = null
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
var _terrains_combat_proposes: Array[String] = []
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
	if _lieu_choisi != null:
		_lieu_choisi = null
		_rafraichir_le_choix_de_lieu()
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
	_rafraichir_le_choix_de_brosse()
	_rafraichir_le_choix_de_lieu()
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
		"id", "nom", "description", "terrain_combat":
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
	var terrain_de_combat := _region.terrain_combat.strip_edges()
	if not terrain_de_combat.is_empty() and TerrainsDeCombat.get_par_id(terrain_de_combat) == null:
		liste.append(Traduction.texte("EDITEUR_REGION_AVERTISSEMENT_TERRAIN_TEXT") % terrain_de_combat)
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
		elif touche.keycode == KEY_ESCAPE and _lieu_choisi != null:
			deselectionner_lieu()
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

	_canevas = CanevasDeRegion.new()
	_canevas.name = "Canevas"
	_canevas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canevas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canevas.custom_minimum_size = Vector2(480, 360)
	_canevas.case_cliquee.connect(_sur_clic_de_case)
	_canevas.case_survolee.connect(_sur_survol_de_case)
	corps.add_child(_canevas)

	var panneau := PanelContainer.new()
	panneau.name = "Panneau"
	panneau.custom_minimum_size = Vector2(300, 0)
	corps.add_child(panneau)
	var panneau_marge := MarginContainer.new()
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		panneau_marge.add_theme_constant_override(cote, 8)
	panneau.add_child(panneau_marge)
	var panneau_colonne := VBoxContainer.new()
	panneau_colonne.add_theme_constant_override("separation", 6)
	panneau_marge.add_child(panneau_colonne)

	panneau_colonne.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_PALETTE_TEXT")))
	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panneau_colonne.add_child(defilement)
	_palette = VBoxContainer.new()
	_palette.name = "Palette"
	_palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette.add_theme_constant_override("separation", 4)
	defilement.add_child(_palette)

	_menu_ajout = OptionButton.new()
	_menu_ajout.name = "MenuAjouterTerrain"
	_menu_ajout.focus_mode = Control.FOCUS_NONE
	_menu_ajout.item_selected.connect(_sur_ajout_de_terrain)
	panneau_colonne.add_child(_menu_ajout)

	var barre_outils := HBoxContainer.new()
	barre_outils.name = "Outils"
	barre_outils.add_theme_constant_override("separation", 6)
	panneau_colonne.add_child(barre_outils)
	barre_outils.add_child(UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_TOUT_REMPLIR_TEXT"), _on_tout_remplir_presse
	))
	barre_outils.add_child(UiDEdition.bouton(
		Traduction.texte("EDITEUR_REGION_EFFACER_TOUT_TEXT"), _on_tout_effacer_presse
	))

	_compte = UiDEdition.texte_d_aide("")
	_compte.name = "Compte"
	panneau_colonne.add_child(_compte)
	_info_case = UiDEdition.texte_d_aide("")
	_info_case.name = "InfoCase"
	panneau_colonne.add_child(_info_case)

	# LES LIEUX : ce que la souris POSE sur la carte, à côté des terrains. Un lieu choisi prend le clic gauche.
	panneau_colonne.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_REGION_LIEUX_TEXT")))
	_liste_lieux = VBoxContainer.new()
	_liste_lieux.name = "ListeLieux"
	_liste_lieux.add_theme_constant_override("separation", 4)
	panneau_colonne.add_child(_liste_lieux)
	_menu_ajouter_lieu = OptionButton.new()
	_menu_ajouter_lieu.name = "MenuAjouterLieu"
	_menu_ajouter_lieu.focus_mode = Control.FOCUS_NONE
	_menu_ajouter_lieu.item_selected.connect(_sur_ajout_de_lieu)
	panneau_colonne.add_child(_menu_ajouter_lieu)
	_aide_lieu = UiDEdition.texte_d_aide("")
	_aide_lieu.name = "AideLieu"
	panneau_colonne.add_child(_aide_lieu)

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
	# Tant qu'un lieu est choisi, aucun terrain ne se montre armé : le clic gauche pose le lieu, pas la brosse.
	for index in range(_boutons_palette.size()):
		_boutons_palette[index].set_pressed_no_signal(index == _brosse and _lieu_choisi == null)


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


## Le menu du terrain de combat : « Aucun (arène par défaut) », puis le catalogue `TerrainsDeCombat` ; un
## identifiant que le catalogue ne connaît pas est gardé en tête de liste sous son nom, pour ne pas le perdre.
func _rafraichir_le_menu_de_terrain_combat() -> void:
	if _menu_terrain_combat == null:
		return
	var ancien := _en_rafraichissement
	_en_rafraichissement = true
	_menu_terrain_combat.clear()
	_terrains_combat_proposes.clear()
	_menu_terrain_combat.add_item(Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_AUCUN_TEXT"))
	_terrains_combat_proposes.append("")
	for terrain in TerrainsDeCombat.get_tous():
		if terrain == null:
			continue
		var identifiant := str(terrain.id)
		if identifiant.is_empty():
			continue
		var nom := str(terrain.nom).strip_edges()
		_menu_terrain_combat.add_item(nom if not nom.is_empty() else identifiant)
		_terrains_combat_proposes.append(identifiant)
	var choisi := 0
	if _region != null:
		var courant := _region.terrain_combat
		choisi = _terrains_combat_proposes.find(courant)
		if choisi < 0:
			_menu_terrain_combat.add_item(
				Traduction.texte("EDITEUR_REGION_CHAMP_TERRAIN_COMBAT_INCONNU_TEXT") % courant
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
	_canevas.rafraichir()


func _rafraichir_tout() -> void:
	_rafraichir_le_dessin()
	_rafraichir_la_palette()
	_rafraichir_les_lieux()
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
