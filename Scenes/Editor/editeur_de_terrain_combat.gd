class_name EditeurDeTerrainCombat
extends Control

## L'ÉDITEUR DE TERRAIN DE COMBAT — le pendant, pour les `FicheTerrainCombat`, de l'éditeur de carte régionale
## (`editeur_de_region.gd`) : il ouvre le `.tres` d'un terrain de combat (`res://Resources/TerrainsCombat`),
## affiche son DESSIN (la scène peinte `scene_peinte` si elle existe, sinon l'image `fond`) sous la grille de son
## MODE (CARRÉE pour un terrain stratégique, HEXAGONALE pour un terrain tactique) et laisse PEINDRE À LA SOURIS :
##   • les TYPES DE TERRAIN (`cases` : `Vector2i` → `FicheTypeDeTerrain`, la palette du catalogue `TypesDeTerrain`) ;
##   • les MURS (`murs`, cases infranchissables) ;
##   • les COÛTS (`couts`, terrains difficiles à 2, 3…).
##
## ⭐ CE QUI EST ÉCRIT EST EXACTEMENT CE QUE LE JEU LIT : `FicheTerrainCombat.creer_plateau()` verse `murs` dans les
## obstacles, `couts` dans les prix et `cases` dans `PlateauTactique.types` (effets, prix, interdits de passage).
##
## ⭐ LE DESSIN EST À PART (comme pour les régions) : l'éditeur MONTRE la scène peinte (`scene_peinte`, de simples
## `TileMapLayer`) ou, à défaut, l'image `fond` — mais il ne touche ni à l'une ni à l'autre (inspecteur). Le sélecteur
## `mode` (stratégique / tactique) donne la grille et le type de combat de la fiche.
##
## RIEN N'EST ÉCRIT SANS GESTE : peindre ou modifier un champ marque « modifié », et seul « Enregistrer » (ou
## Ctrl+S) écrit le `.tres` par `ResourceSaver.save`.
##
## Il se lance comme une scène (`res://Scenes/Editor/editeur_de_terrain_combat.tscn`) ou depuis le menu de debug (F10).

## Les outils de la souris : peindre un type de terrain, un mur, ou un coût.
const OUTIL_TYPE: int = 0
const OUTIL_MUR: int = 1
const OUTIL_COUT: int = 2
## Les variables de la fiche que le panneau écrit (les dimensions passent par `redimensionner`, le mode par le
## sélecteur `MenuMode`).
const CHAMPS_EDITABLES: PackedStringArray = ["id", "nom", "mode", "largeur", "hauteur"]
## Les bornes de `largeur` / `hauteur` pour `redimensionner` (le plateau reste peignable et raisonnable).
const TAILLE_DE_GRILLE_MAX: int = 60
## Le prix proposé par défaut à l'outil « Coût », et ses bornes.
const COUT_PAR_DEFAUT: int = 2
const COUT_MIN: int = 1
const COUT_MAX: int = 9
## Le zoom du canevas (côté d'une case en pixels) — les mêmes bornes et le même pas que l'éditeur de cartes.
const ZOOM_MIN: int = 20
const ZOOM_MAX: int = 72
const ZOOM_PAS: int = 8
const ZOOM_DEFAUT: int = 40

## Le dossier lu pour la liste des terrains de combat. C'est une VARIABLE pour que les essais le redirigent vers
## leur propre dossier — la règle du projet : aucun essai n'écrit un octet dans `res://Resources/`.
var dossier_des_terrains: String = TerrainsDeCombat.DOSSIER_TERRAINS

## Le terrain ouvert (null si aucun).
var _terrain: FicheTerrainCombat = null
## Le chemin du `.tres` ouvert : là qu'« Enregistrer » écrit.
var _chemin: String = ""
## Y a-t-il des modifications non enregistrées ?
var _modifie: bool = false
## Les chemins des terrains du dossier, dans l'ordre du menu (même index que lui).
var _chemins: Array[String] = []
## L'outil armé : `OUTIL_TYPE`, `OUTIL_MUR` ou `OUTIL_COUT`.
var _outil: int = OUTIL_TYPE
## Le type de terrain que la brosse pose (`OUTIL_TYPE`), ou null.
var _type_choisi: FicheTypeDeTerrain = null
## Le prix que l'outil « Coût » pose sur une case.
var _cout_de_la_brosse: int = COUT_PAR_DEFAUT
## Le zoom du canevas (côté d'une case en pixels, borné à `ZOOM_MIN`..`ZOOM_MAX`).
var _taille_case: int = ZOOM_DEFAUT
## Pendant un rafraîchissement des champs, leurs signaux ne doivent pas réécrire la fiche.
var _en_rafraichissement: bool = false

var _choix_terrain: OptionButton = null
var _etat: Label = null
var _btn_enregistrer: Button = null
var _defilement_carte: ScrollContainer = null
var _canevas: CanevasDeTerrainCombat = null
var _champ_id: LineEdit = null
var _champ_nom: LineEdit = null
var _menu_mode: OptionButton = null
var _spin_largeur: SpinBox = null
var _spin_hauteur: SpinBox = null
var _btn_redimensionner: Button = null
var _palette: VBoxContainer = null
var _boutons_types: Array[Button] = []
var _btn_mur: Button = null
var _btn_cout: Button = null
var _spin_cout: SpinBox = null
var _compte: Label = null
var _info_case: Label = null


func _ready() -> void:
	_construire_l_interface()
	_remplir_les_terrains()
	if not _chemins.is_empty():
		charger(_chemins[0])
	else:
		_rafraichir_tout()


## ==============================================================================
## LA PORTE PUBLIQUE — ce que les boutons et les essais appellent
## ==============================================================================

## Le terrain ouvert (null si aucun).
func terrain() -> FicheTerrainCombat:
	return _terrain


## Le chemin du `.tres` ouvert (vide si aucun).
func chemin_courant() -> String:
	return _chemin


## Y a-t-il des modifications non enregistrées ?
func est_modifie() -> bool:
	return _modifie


## Le canevas qui montre le plateau et reçoit la souris.
func canevas() -> CanevasDeTerrainCombat:
	return _canevas


## L'outil armé (`OUTIL_TYPE`, `OUTIL_MUR`, `OUTIL_COUT`).
func outil() -> int:
	return _outil


## Le type de terrain que la brosse pose (outil `OUTIL_TYPE`), ou null.
func type_choisi() -> FicheTypeDeTerrain:
	return _type_choisi


## Le prix que l'outil « Coût » pose.
func cout_de_la_brosse() -> int:
	return _cout_de_la_brosse


## Le zoom du canevas, en pixels par case.
func zoom() -> int:
	return _taille_case


## Règle le zoom du canevas (pixels par case), borné à `ZOOM_MIN`..`ZOOM_MAX`, et redessine.
func regler_le_zoom(taille: int) -> void:
	_taille_case = clampi(taille, ZOOM_MIN, ZOOM_MAX)
	_rafraichir_le_dessin()


## DÉPLACE LE PLATEAU DANS SA FENÊTRE : ajoute `delta` au défilement du conteneur (bouton du milieu maintenu, ou
## Espace + clic gauche sur le canevas). Un delta positif va vers la droite ou le bas.
func defiler_la_carte(delta: Vector2) -> void:
	if _defilement_carte == null:
		return
	_defilement_carte.scroll_horizontal += int(round(delta.x))
	_defilement_carte.scroll_vertical += int(round(delta.y))


## Les terrains d'un dossier : les `.tres` qui sont bien des `FicheTerrainCombat`, SOUS-DOSSIERS COMPRIS — le
## même lister que le catalogue `TerrainsDeCombat` (`chemins`), pour que le menu de l'éditeur montre exactement ce
## que le jeu lit.
static func fichiers_de_terrains(dossier: String = TerrainsDeCombat.DOSSIER_TERRAINS) -> Array[String]:
	return TerrainsDeCombat.chemins(dossier)


## Ouvrir un terrain de combat par son `.tres`. Rend faux si le fichier n'est pas un `FicheTerrainCombat`.
func charger(chemin: String) -> bool:
	if not ResourceLoader.exists(chemin):
		_ecrire_etat(Traduction.texte("EDITEUR_TERRAIN_COMBAT_ECHEC_TEXT") % chemin)
		return false
	var charge := load(chemin)
	if not (charge is FicheTerrainCombat):
		_ecrire_etat(Traduction.texte("EDITEUR_TERRAIN_COMBAT_ECHEC_TEXT") % chemin)
		return false
	_terrain = charge as FicheTerrainCombat
	_chemin = chemin
	_modifie = false
	_outil = OUTIL_TYPE
	_type_choisi = null
	var types := TypesDeTerrain.get_tous()
	if not types.is_empty():
		_type_choisi = types[0]
	_selectionner_le_terrain_courant()
	_rafraichir_tout()
	return true


## Choisir le type de terrain que la brosse pose (`OUTIL_TYPE`).
func choisir_type(type_de_terrain: FicheTypeDeTerrain) -> void:
	if type_de_terrain == null:
		return
	_type_choisi = type_de_terrain
	_outil = OUTIL_TYPE
	_rafraichir_le_choix_des_outils()
	_rafraichir_l_info_case()


## Choisir l'outil armé : `OUTIL_TYPE`, `OUTIL_MUR` ou `OUTIL_COUT`.
func choisir_outil(nouvel_outil: int) -> void:
	if nouvel_outil != OUTIL_TYPE and nouvel_outil != OUTIL_MUR and nouvel_outil != OUTIL_COUT:
		return
	_outil = nouvel_outil
	_rafraichir_le_choix_des_outils()
	_rafraichir_l_info_case()


## Régler le prix que l'outil « Coût » pose (borné à `COUT_MIN`..`COUT_MAX`).
func choisir_cout(cout: int) -> void:
	_cout_de_la_brosse = clampi(cout, COUT_MIN, COUT_MAX)
	_rafraichir_le_choix_des_outils()


## Peindre une case avec l'outil armé (clic gauche). Rend vrai si la case a changé.
func peindre(coord: Vector2i) -> bool:
	match _outil:
		OUTIL_MUR:
			return poser_un_mur(coord)
		OUTIL_COUT:
			return poser_un_cout(coord, _cout_de_la_brosse)
		_:
			return peindre_type(coord, _type_choisi)


## Effacer ce que l'outil armé a posé sur une case (clic droit). Rend vrai si la case a changé.
func effacer_case(coord: Vector2i) -> bool:
	match _outil:
		OUTIL_MUR:
			return effacer_le_mur(coord)
		OUTIL_COUT:
			return effacer_le_cout(coord)
		_:
			return effacer_type(coord)


## Poser un type de terrain sur une case (`cases` du plateau). `type` par défaut = la brosse `_type_choisie`.
## Rend faux hors grille, sans type, ou si la case porte déjà ce type.
func peindre_type(coord: Vector2i, type_de_terrain: FicheTypeDeTerrain = null) -> bool:
	if _terrain == null or not _dans_la_grille(coord):
		return false
	var type := type_de_terrain if type_de_terrain != null else _type_choisi
	if type == null:
		return false
	if _terrain.cases.get(coord, null) == type:
		return false
	_terrain.cases[coord] = type
	_marquer_modifie()
	return true


## Effacer le type de terrain d'une case. Rend vrai si la case portait un type.
func effacer_type(coord: Vector2i) -> bool:
	if _terrain == null or not _dans_la_grille(coord) or not _terrain.cases.has(coord):
		return false
	_terrain.cases.erase(coord)
	_marquer_modifie()
	return true


## Poser un mur sur une case (case infranchissable). Rend faux hors grille ou si elle porte déjà un mur.
func poser_un_mur(coord: Vector2i) -> bool:
	if _terrain == null or not _dans_la_grille(coord) or _terrain.murs.has(coord):
		return false
	_terrain.murs.append(coord)
	_marquer_modifie()
	return true


## Effacer le mur d'une case. Rend vrai si la case portait un mur.
func effacer_le_mur(coord: Vector2i) -> bool:
	if _terrain == null or not _terrain.murs.has(coord):
		return false
	_terrain.murs.erase(coord)
	_marquer_modifie()
	return true


## Poser un terrain difficile sur une case : le prix d'entrée `cout` (par défaut la brosse `_cout_de_la_brosse`).
## Rend faux hors grille, pour un prix nul ou si la case a déjà ce prix.
func poser_un_cout(coord: Vector2i, cout: int = -1) -> bool:
	if _terrain == null or not _dans_la_grille(coord):
		return false
	var prix := cout if cout >= 0 else _cout_de_la_brosse
	if prix <= 0 or (_terrain.couts.has(coord) and int(_terrain.couts[coord]) == prix):
		return false
	_terrain.couts[coord] = prix
	_marquer_modifie()
	return true


## Effacer le prix d'une case. Rend vrai si la case portait un prix.
func effacer_le_cout(coord: Vector2i) -> bool:
	if _terrain == null or not _dans_la_grille(coord) or not _terrain.couts.has(coord):
		return false
	_terrain.couts.erase(coord)
	_marquer_modifie()
	return true


## ÉCRIRE UNE VARIABLE DE LA FICHE (`CHAMPS_EDITABLES`) — `id`, `nom`, `mode`, `largeur`, `hauteur` (les dimensions
## passent par `redimensionner`). Rend vrai si la valeur a changé.
func modifier_le_champ(propriete: String, valeur: Variant) -> bool:
	if _terrain == null or not CHAMPS_EDITABLES.has(propriete):
		return false
	if propriete == "largeur":
		return redimensionner(int(valeur), _terrain.get_hauteur())
	if propriete == "hauteur":
		return redimensionner(_terrain.get_largeur(), int(valeur))
	if propriete == "mode":
		var mode_vise := int(valeur)
		if mode_vise != FicheTerrainCombat.Mode.STRATEGIQUE and mode_vise != FicheTerrainCombat.Mode.TACTIQUE:
			return false
		if int(_terrain.mode) == mode_vise:
			return false
		if mode_vise == FicheTerrainCombat.Mode.TACTIQUE:
			_terrain.mode = FicheTerrainCombat.Mode.TACTIQUE
		else:
			_terrain.mode = FicheTerrainCombat.Mode.STRATEGIQUE
		_marquer_modifie()
		_rafraichir_les_champs()
		return true
	var ecrite := str(valeur)
	if str(_terrain.get(propriete)) == ecrite:
		return false
	_terrain.set(propriete, ecrite)
	_marquer_modifie()
	if propriete == "id" or propriete == "nom":
		_rafraichir_le_libelle_du_terrain()
	return true


## CHANGER LA TAILLE DU PLATEAU. Ce qui rentre dans la nouvelle grille est gardé ; les murs, coûts et types hors
## grille sont abandonnés. Rend vrai si la taille visible a changé (même grille → faux).
func redimensionner(largeur: int, hauteur: int) -> bool:
	if _terrain == null:
		return false
	var nouvelle_largeur := clampi(largeur, 1, TAILLE_DE_GRILLE_MAX)
	var nouvelle_hauteur := clampi(hauteur, 1, TAILLE_DE_GRILLE_MAX)
	if nouvelle_largeur == _terrain.get_largeur() and nouvelle_hauteur == _terrain.get_hauteur():
		return false
	_terrain.largeur = nouvelle_largeur
	_terrain.hauteur = nouvelle_hauteur
	for mur in _terrain.murs.duplicate():
		if not _dans_la_grille(mur):
			_terrain.murs.erase(mur)
	for coord in _terrain.couts.keys():
		if not (coord is Vector2i) or not _dans_la_grille(coord as Vector2i):
			_terrain.couts.erase(coord)
	for coord in _terrain.cases.keys():
		if not (coord is Vector2i) or not _dans_la_grille(coord as Vector2i):
			_terrain.cases.erase(coord)
	_marquer_modifie()
	_rafraichir_les_champs()
	return true


## Enregistrer le terrain ouvert dans son `.tres` (ou dans `chemin` s'il est donné). Rend l'erreur de Godot.
func enregistrer(chemin: String = "") -> int:
	if _terrain == null:
		return ERR_UNCONFIGURED
	var cible := chemin if not chemin.is_empty() else _chemin
	if cible.is_empty():
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_terrain, cible)
	if erreur != OK:
		_ecrire_etat(Traduction.texte("EDITEUR_TERRAIN_COMBAT_ECHEC_TEXT") % str(erreur))
		return erreur
	if _chemin != cible:
		_terrain.take_over_path(cible)
	_chemin = cible
	_modifie = false
	_selectionner_le_terrain_courant()
	_rafraichir_l_etat()
	return OK


## ==============================================================================
## LES GESTES DE L'ÉCRAN
## ==============================================================================

func _sur_clic_de_case(coord: Vector2i, bouton: int) -> void:
	if bouton == MOUSE_BUTTON_RIGHT:
		effacer_case(coord)
	elif bouton == MOUSE_BUTTON_LEFT:
		peindre(coord)


func _sur_survol_de_case(_coord: Vector2i) -> void:
	_rafraichir_l_info_case()


func _sur_type_presse(type_de_terrain: FicheTypeDeTerrain) -> void:
	choisir_type(type_de_terrain)


func _on_mur_presse() -> void:
	choisir_outil(OUTIL_MUR)


func _on_cout_presse() -> void:
	choisir_outil(OUTIL_COUT)


func _sur_cout_change(valeur: float) -> void:
	if not _en_rafraichissement:
		choisir_cout(int(valeur))


func _on_redimensionner_presse() -> void:
	if _terrain == null:
		return
	redimensionner(int(_spin_largeur.value), int(_spin_hauteur.value))


func _sur_mode_choisi(index: int) -> void:
	if _en_rafraichissement or _menu_mode == null or index < 0 or index >= _menu_mode.item_count:
		return
	modifier_le_champ("mode", int(_menu_mode.get_item_metadata(index)))


func _on_enregistrer_presse() -> void:
	enregistrer()


func _choisir_terrain(index: int) -> void:
	if index < 0 or index >= _chemins.size():
		return
	charger(_chemins[index])


func _unhandled_key_input(evenement: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evenement is InputEventKey:
		var touche := evenement as InputEventKey
		if touche.pressed and touche.keycode == KEY_S and (touche.ctrl_pressed or touche.meta_pressed):
			enregistrer()
			get_viewport().set_input_as_handled()


## ==============================================================================
## L'INTERFACE
## ==============================================================================

func _construire_l_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var fond := ColorRect.new()
	fond.name = "Fond"
	fond.color = CanevasDeTerrainCombat.COULEUR_FOND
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

	# LA BARRE DU HAUT : le titre, le choix du terrain, l'état du fichier, « Enregistrer ».
	var barre := HBoxContainer.new()
	barre.name = "Barre"
	barre.add_theme_constant_override("separation", 8)
	colonne.add_child(barre)
	barre.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_TERRAIN_COMBAT_TITRE_TEXT")))
	_choix_terrain = OptionButton.new()
	_choix_terrain.name = "ChoixTerrain"
	_choix_terrain.focus_mode = Control.FOCUS_NONE
	_choix_terrain.custom_minimum_size = Vector2(260, 0)
	_choix_terrain.item_selected.connect(_choisir_terrain)
	barre.add_child(_choix_terrain)
	_etat = UiDEdition.texte_d_aide("")
	_etat.name = "Etat"
	_etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre.add_child(_etat)
	_btn_enregistrer = UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ENREGISTRER_TEXT"),
		_on_enregistrer_presse,
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ENREGISTRER_TIP_TEXT")
	)
	_btn_enregistrer.name = "BtnEnregistrer"
	barre.add_child(_btn_enregistrer)

	colonne.add_child(UiDEdition.texte_d_aide(Traduction.texte("EDITEUR_TERRAIN_COMBAT_AIDE_TEXT")))

	# LE CORPS : le canevas à gauche (il prend la place), la fiche et la palette à droite.
	var corps := HBoxContainer.new()
	corps.name = "Corps"
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_theme_constant_override("separation", 10)
	colonne.add_child(corps)

	# Le canevas vit dans un conteneur à défilement, comme la grille du `map_creator` : zoomé au-delà de la place
	# disponible, on fait défiler la carte au lieu de l'écraser.
	_defilement_carte = ScrollContainer.new()
	_defilement_carte.name = "DefilementCarte"
	_defilement_carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defilement_carte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corps.add_child(_defilement_carte)
	_canevas = CanevasDeTerrainCombat.new()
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
	panneau.custom_minimum_size = Vector2(360, 0)
	corps.add_child(panneau)
	var panneau_marge := MarginContainer.new()
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		panneau_marge.add_theme_constant_override(cote, 8)
	panneau.add_child(panneau_marge)
	var panneau_colonne := VBoxContainer.new()
	panneau_colonne.add_theme_constant_override("separation", 6)
	panneau_marge.add_child(panneau_colonne)
	panneau_colonne.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_TERRAIN_COMBAT_FICHE_TEXT")))

	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panneau_colonne.add_child(defilement)
	var fiche := VBoxContainer.new()
	fiche.name = "Fiche"
	fiche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fiche.add_theme_constant_override("separation", 5)
	defilement.add_child(fiche)

	# --- L'IDENTITÉ ---
	_champ_id = LineEdit.new()
	_champ_id.name = "ChampId"
	_champ_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_id.tooltip_text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_ID_TIP_TEXT")
	_champ_id.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_le_champ("id", texte)
	)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_ID_TEXT"), _champ_id))
	_champ_nom = LineEdit.new()
	_champ_nom.name = "ChampNom"
	_champ_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_nom.tooltip_text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_NOM_TIP_TEXT")
	_champ_nom.text_changed.connect(func(texte: String) -> void:
		if not _en_rafraichissement:
			modifier_le_champ("nom", texte)
	)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_NOM_TEXT"), _champ_nom))

	# --- LA GRILLE ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_GRILLE_TEXT")))
	_menu_mode = OptionButton.new()
	_menu_mode.name = "MenuMode"
	_menu_mode.focus_mode = Control.FOCUS_NONE
	_menu_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var infobulle_mode := Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_MODE_TIP_TEXT")
	_menu_mode.tooltip_text = infobulle_mode
	_menu_mode.add_item(Traduction.texte("EDITEUR_TERRAIN_COMBAT_MODE_STRATEGIQUE_TEXT"))
	_menu_mode.set_item_metadata(0, FicheTerrainCombat.Mode.STRATEGIQUE)
	_menu_mode.add_item(Traduction.texte("EDITEUR_TERRAIN_COMBAT_MODE_TACTIQUE_TEXT"))
	_menu_mode.set_item_metadata(1, FicheTerrainCombat.Mode.TACTIQUE)
	_menu_mode.item_selected.connect(_sur_mode_choisi)
	fiche.add_child(_ligne_de_fiche(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_MODE_TEXT"), _menu_mode))
	var infobulle_grille := Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_TAILLE_TIP_TEXT")
	_spin_largeur = UiDEdition.spin(1, TAILLE_DE_GRILLE_MAX, infobulle_grille)
	_spin_largeur.name = "SpinLargeur"
	_spin_largeur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spin_hauteur = UiDEdition.spin(1, TAILLE_DE_GRILLE_MAX, infobulle_grille)
	_spin_hauteur.name = "SpinHauteur"
	_spin_hauteur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ligne_taille := HBoxContainer.new()
	ligne_taille.add_theme_constant_override("separation", 6)
	ligne_taille.add_child(_etiquette_de_champ(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_LARGEUR_TEXT"), infobulle_grille
	))
	ligne_taille.add_child(_spin_largeur)
	ligne_taille.add_child(_etiquette_de_champ(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_HAUTEUR_TEXT"), infobulle_grille
	))
	ligne_taille.add_child(_spin_hauteur)
	fiche.add_child(ligne_taille)
	_btn_redimensionner = UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_REDIMENSIONNER_TEXT"),
		_on_redimensionner_presse,
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_CHAMP_REDIMENSIONNER_TIP_TEXT")
	)
	_btn_redimensionner.name = "BtnRedimensionner"
	fiche.add_child(_btn_redimensionner)

	# --- LES OUTILS (mur, coût) — posés AVANT la longue palette : ils restent visibles sans faire défiler ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_TERRAIN_COMBAT_OUTILS_TEXT")))
	var ligne_outils := HBoxContainer.new()
	ligne_outils.name = "Outils"
	ligne_outils.add_theme_constant_override("separation", 6)
	fiche.add_child(ligne_outils)
	_btn_mur = UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_OUTIL_MUR_TEXT"), _on_mur_presse,
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_OUTIL_MUR_TIP_TEXT")
	)
	_btn_mur.name = "BtnMur"
	_btn_mur.toggle_mode = true
	ligne_outils.add_child(_btn_mur)
	_btn_cout = UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_OUTIL_COUT_TEXT"), _on_cout_presse,
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_OUTIL_COUT_TIP_TEXT")
	)
	_btn_cout.name = "BtnCout"
	_btn_cout.toggle_mode = true
	ligne_outils.add_child(_btn_cout)
	var etiquette_cout := _etiquette_de_champ(Traduction.texte("EDITEUR_TERRAIN_COMBAT_COUT_LIBELLE_TEXT"))
	ligne_outils.add_child(etiquette_cout)
	_spin_cout = UiDEdition.spin(COUT_MIN, COUT_MAX)
	_spin_cout.name = "SpinCout"
	_spin_cout.value = float(COUT_PAR_DEFAUT)
	_spin_cout.value_changed.connect(_sur_cout_change)
	ligne_outils.add_child(_spin_cout)

	# --- LE ZOOM du canevas (molette sur la grille, ou ces deux boutons) ---
	var ligne_zoom := HBoxContainer.new()
	ligne_zoom.name = "LigneZoom"
	ligne_zoom.add_theme_constant_override("separation", 6)
	fiche.add_child(ligne_zoom)
	var btn_zoom_moins := UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ZOOM_MOINS_TEXT"),
		func() -> void: regler_le_zoom(_taille_case - ZOOM_PAS),
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ZOOM_TIP_TEXT")
	)
	btn_zoom_moins.name = "BtnZoomMoins"
	ligne_zoom.add_child(btn_zoom_moins)
	var btn_zoom_plus := UiDEdition.bouton(
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ZOOM_PLUS_TEXT"),
		func() -> void: regler_le_zoom(_taille_case + ZOOM_PAS),
		Traduction.texte("EDITEUR_TERRAIN_COMBAT_ZOOM_TIP_TEXT")
	)
	btn_zoom_plus.name = "BtnZoomPlus"
	ligne_zoom.add_child(btn_zoom_plus)

	_compte = UiDEdition.texte_d_aide("")
	_compte.name = "Compte"
	fiche.add_child(_compte)
	_info_case = UiDEdition.texte_d_aide("")
	_info_case.name = "InfoCase"
	fiche.add_child(_info_case)

	# --- LES TYPES DE TERRAIN (la palette du catalogue, en dernier : elle défile) ---
	fiche.add_child(UiDEdition.titre_de_section(Traduction.texte("EDITEUR_TERRAIN_COMBAT_TYPES_TEXT")))
	_palette = VBoxContainer.new()
	_palette.name = "Palette"
	_palette.add_theme_constant_override("separation", 4)
	fiche.add_child(_palette)


## Une ligne du panneau : l'étiquette du champ à gauche, son contrôle à droite (qui prend la place).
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


## Remplit le menu des terrains depuis `dossier_des_terrains` — chaque item porte le nom du terrain (ou son id).
func _remplir_les_terrains() -> void:
	_chemins.clear()
	if _choix_terrain == null:
		return
	_choix_terrain.clear()
	for chemin in fichiers_de_terrains(dossier_des_terrains):
		var terrain_lu := load(chemin) as FicheTerrainCombat
		if terrain_lu == null:
			continue
		_chemins.append(chemin)
		_choix_terrain.add_item(_nom_du_terrain(terrain_lu))
	if _choix_terrain.item_count == 0:
		_choix_terrain.add_item(Traduction.texte("EDITEUR_TERRAIN_COMBAT_AUCUN_TERRAIN_TEXT"))
		_choix_terrain.set_item_disabled(0, true)
		_choix_terrain.select(-1)


func _selectionner_le_terrain_courant() -> void:
	if _choix_terrain == null:
		return
	var rang := _chemins.find(_chemin)
	if rang >= 0:
		_choix_terrain.select(rang)


## Remet le nom du terrain ouvert à jour dans le menu quand on vient d'éditer son `nom` ou son `id`.
func _rafraichir_le_libelle_du_terrain() -> void:
	if _choix_terrain != null and _terrain != null:
		var rang := _chemins.find(_chemin)
		if rang >= 0 and rang < _choix_terrain.item_count:
			_choix_terrain.set_item_text(rang, _nom_du_terrain(_terrain))
	_rafraichir_l_etat()


## Reconstruit la palette des types de terrain depuis `TypesDeTerrain.get_tous()` : une pastille de couleur et un
## bouton bascule par type.
func _rafraichir_la_palette() -> void:
	if _palette == null:
		return
	for enfant in _palette.get_children():
		_palette.remove_child(enfant)
		enfant.queue_free()
	_boutons_types.clear()
	var types := TypesDeTerrain.get_tous()
	if types.is_empty():
		_palette.add_child(UiDEdition.texte_d_aide(Traduction.texte("EDITEUR_TERRAIN_COMBAT_AUCUN_TYPE_TEXT")))
		return
	for index in range(types.size()):
		var type_du_sol := types[index]
		if type_du_sol == null:
			continue
		_palette.add_child(_ligne_de_palette(index, type_du_sol))


func _ligne_de_palette(index: int, type_du_sol: FicheTypeDeTerrain) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.name = "Type_%d" % index
	ligne.add_theme_constant_override("separation", 6)
	var pastille := ColorRect.new()
	pastille.name = "Pastille"
	pastille.custom_minimum_size = Vector2(18, 18)
	pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pastille.color = type_du_sol.couleur
	ligne.add_child(pastille)
	var bouton := Button.new()
	bouton.name = "Bouton_%d" % index
	bouton.text = _nom_du_type(type_du_sol)
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.tooltip_text = str(type_du_sol.description).strip_edges()
	bouton.set_meta("type", type_du_sol)
	bouton.pressed.connect(_sur_type_presse.bind(type_du_sol))
	ligne.add_child(bouton)
	_boutons_types.append(bouton)
	return ligne


## Met les boutons en accord avec l'outil armé : la palette pour `OUTIL_TYPE`, « Mur » ou « Coût » sinon.
func _rafraichir_le_choix_des_outils() -> void:
	for bouton in _boutons_types:
		bouton.set_pressed_no_signal(_outil == OUTIL_TYPE and bouton.get_meta("type") == _type_choisi)
	if _btn_mur != null:
		_btn_mur.set_pressed_no_signal(_outil == OUTIL_MUR)
	if _btn_cout != null:
		_btn_cout.set_pressed_no_signal(_outil == OUTIL_COUT)
	if _spin_cout != null:
		_en_rafraichissement = true
		_spin_cout.set_value_no_signal(float(_cout_de_la_brosse))
		_en_rafraichissement = false


## Les champs de la fiche montrent le terrain ouvert (ou se vident et se désactivent sans terrain).
func _rafraichir_les_champs() -> void:
	if _champ_id == null:
		return
	var ouverte := _terrain != null
	_en_rafraichissement = true
	_champ_id.editable = ouverte
	_champ_nom.editable = ouverte
	if _menu_mode != null:
		_menu_mode.disabled = not ouverte
	_spin_largeur.editable = ouverte
	_spin_hauteur.editable = ouverte
	_btn_redimensionner.disabled = not ouverte
	if ouverte:
		UiDEdition.ecrire_texte(_champ_id, str(_terrain.id))
		UiDEdition.ecrire_texte(_champ_nom, str(_terrain.nom))
		if _menu_mode != null:
			for index in range(_menu_mode.item_count):
				if int(_menu_mode.get_item_metadata(index)) == int(_terrain.mode):
					_menu_mode.select(index)
					break
		_spin_largeur.set_value_no_signal(float(_terrain.get_largeur()))
		_spin_hauteur.set_value_no_signal(float(_terrain.get_hauteur()))
	else:
		UiDEdition.ecrire_texte(_champ_id, "")
		UiDEdition.ecrire_texte(_champ_nom, "")
		if _menu_mode != null:
			_menu_mode.select(0)
		_spin_largeur.set_value_no_signal(_spin_largeur.min_value)
		_spin_hauteur.set_value_no_signal(_spin_hauteur.min_value)
		_spin_cout.set_value_no_signal(float(COUT_PAR_DEFAUT))
	_en_rafraichissement = false


## ==============================================================================
## LES RAFRAÎCHISSEMENTS
## ==============================================================================

func _dans_la_grille(coord: Vector2i) -> bool:
	if _terrain == null:
		return false
	return coord.x >= 0 and coord.y >= 0 and coord.x < _terrain.get_largeur() and coord.y < _terrain.get_hauteur()


func _marquer_modifie() -> void:
	_modifie = true
	_rafraichir_le_dessin()
	_rafraichir_l_etat()
	_rafraichir_le_compte()
	_rafraichir_l_info_case()


func _rafraichir_le_dessin() -> void:
	if _canevas == null:
		return
	_canevas.terrain = _terrain
	_canevas.taille_case = float(_taille_case)
	if _terrain != null:
		var taille := _canevas.taille_du_dessin()
		_canevas.custom_minimum_size = taille
		_canevas.size = taille
	else:
		_canevas.custom_minimum_size = Vector2(480, 360)
	_canevas.rafraichir()


func _rafraichir_tout() -> void:
	_rafraichir_le_dessin()
	_rafraichir_la_palette()
	_rafraichir_les_champs()
	_rafraichir_le_choix_des_outils()
	_rafraichir_l_etat()
	_rafraichir_le_compte()
	_rafraichir_l_info_case()


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	if _terrain == null:
		_etat.text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_AUCUN_TERRAIN_TEXT")
		return
	var etat := Traduction.texte("EDITEUR_TERRAIN_COMBAT_ETAT_MODIFIE_TEXT") if _modifie \
		else Traduction.texte("EDITEUR_TERRAIN_COMBAT_ETAT_ENREGISTRE_TEXT")
	var nom := _chemin.get_file() if not _chemin.is_empty() else _nom_du_terrain(_terrain)
	_etat.text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_ETAT_TEXT") % [nom, etat]


func _ecrire_etat(texte: String) -> void:
	if _etat != null:
		_etat.text = texte


func _rafraichir_le_compte() -> void:
	if _compte == null:
		return
	if _terrain == null:
		_compte.text = ""
		return
	var types_peints := 0
	for coord in _terrain.cases.keys():
		if coord is Vector2i and _dans_la_grille(coord as Vector2i) and _terrain.cases[coord] is FicheTypeDeTerrain:
			types_peints += 1
	var murs := 0
	for mur in _terrain.murs:
		if _dans_la_grille(mur):
			murs += 1
	var couts := 0
	for coord in _terrain.couts.keys():
		if coord is Vector2i and _dans_la_grille(coord as Vector2i):
			couts += 1
	_compte.text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_COMPTE_TEXT") % [types_peints, murs, couts]


func _rafraichir_l_info_case() -> void:
	if _info_case == null:
		return
	if _terrain == null or _canevas == null or not _dans_la_grille(_canevas.coord_survolee):
		_info_case.text = ""
		return
	var case_visee: Vector2i = _canevas.coord_survolee
	var morceaux := PackedStringArray()
	var type_du_sol: Variant = _terrain.cases.get(case_visee, null)
	if type_du_sol is FicheTypeDeTerrain:
		morceaux.append(_nom_du_type(type_du_sol as FicheTypeDeTerrain))
	if _terrain.murs.has(case_visee):
		morceaux.append(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CASE_MUR_TEXT"))
	if _terrain.couts.has(case_visee):
		morceaux.append(Traduction.texte("EDITEUR_TERRAIN_COMBAT_CASE_COUT_TEXT") % int(_terrain.couts[case_visee]))
	if morceaux.is_empty():
		_info_case.text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_CASE_VIDE_TEXT") % [case_visee.x, case_visee.y]
	else:
		_info_case.text = Traduction.texte("EDITEUR_TERRAIN_COMBAT_CASE_TEXT") % [
			case_visee.x, case_visee.y, " · ".join(morceaux)
		]


## ==============================================================================
## LES PETITES MAINS
## ==============================================================================

static func _nom_du_terrain(terrain_lu: FicheTerrainCombat) -> String:
	if terrain_lu == null:
		return ""
	var nom := str(terrain_lu.nom).strip_edges()
	if nom.is_empty():
		return terrain_lu.id
	return nom


static func _nom_du_type(type_du_sol: FicheTypeDeTerrain) -> String:
	if type_du_sol == null:
		return ""
	var nom := str(type_du_sol.nom).strip_edges()
	if nom.is_empty():
		return type_du_sol.id
	return nom
