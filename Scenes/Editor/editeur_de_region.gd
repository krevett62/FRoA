class_name EditeurDeRegion
extends Control

## L'ÉDITEUR DE CARTE RÉGIONALE — LE PENDANT DE L'ÉDITEUR DE CARTES DE DONJON (`map_creator.gd`) POUR LES
## RÉGIONS : il ouvre le `.tres` d'une `FicheRegion`, affiche son image `fond_carte` sous la grille hexagonale,
## et laisse PEINDRE LES BIOMES À LA SOURIS dans `biomes_cases` — plus besoin de taper des coordonnées dans un
## grand tableau.
##
## ⭐ CE QUI EST ÉCRIT EST EXACTEMENT CE QUE LE JEU LIT : une case peinte est `region.biomes_cases[case] = index`
## dans `region.biomes`, la donnée de `FicheRegion.get_biome` (coût d'entrée, franchise, décors de combat). Rien
## d'autre n'est touché : les lieux, les portes, les événements, la grille et l'image de la région restent tels
## quels. « Ajouter un terrain… » ajoute une fiche du catalogue (`TypesDeTerrain`) à la fin de `biomes` — les
## index déjà peints ne bougent pas.
##
## RIEN N'EST ÉCRIT SANS GESTE : peindre marque « modifié », et seul « Enregistrer » (ou Ctrl+S) écrit le `.tres`
## par `ResourceSaver.save` — le même geste que l'éditeur de cartes de donjon et l'éditeur de données (F10).
##
## ⚠️ UNE CASE RESTE DANS LA GRILLE : on ne peint que `0 ≤ colonne < largeur_grille` et
## `0 ≤ rangée < hauteur_grille` ; cliquer hors de la carte ne fait rien.
##
## Il se lance comme une scène (`res://Scenes/Editor/editeur_de_region.tscn`) ou depuis le menu de debug (F10).

## Le dossier lu pour la liste des régions. C'est une VARIABLE pour que les essais le redirigent vers leur
## propre dossier — la règle du projet : aucun essai n'écrit un octet dans `res://Resources/`.
var dossier_des_regions: String = DefinitionsRegions.DOSSIER_REGIONS

## La région ouverte (null si aucune).
var _region: FicheRegion = null
## Le chemin du `.tres` ouvert : là qu'« Enregistrer » écrit.
var _chemin: String = ""
## Y a-t-il des modifications non enregistrées ?
var _modifie: bool = false
## L'index du terrain choisi dans `region.biomes` (-1 = aucune brosse : clic gauche sans effet).
var _brosse: int = -1
## Les chemins des régions du dossier, dans l'ordre du menu (même index que lui).
var _chemins: Array[String] = []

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
	_selectionner_la_region_courante()
	_rafraichir_tout()
	return true


## Choisir une brosse : l'index d'un terrain de `region.biomes`. Un index invalide n'est pas pris (la brosse
## reste où elle était).
func choisir_brosse(index: int) -> void:
	if _region == null or index < 0 or index >= _region.biomes.size():
		return
	_brosse = index
	_rafraichir_le_choix_de_brosse()


## Peindre une case avec le terrain choisi — ou `index` s'il est donné (défaut : la brosse courante). Rend vrai
## si la case a changé : hors grille, brosse invalide, ou case déjà peinte de ce terrain rendent faux.
func peindre(coord: Vector2i, index: int = -2) -> bool:
	if _region == null:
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
	if _region == null or not _region.est_dans_la_grille(coord) or not _region.biomes_cases.has(coord):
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
		if touche.pressed and touche.keycode == KEY_S and (touche.ctrl_pressed or touche.meta_pressed):
			enregistrer()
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

	# LE CORPS : le canevas à gauche (il prend la place), la palette à droite.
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
	for index in range(_boutons_palette.size()):
		_boutons_palette[index].set_pressed_no_signal(index == _brosse)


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


## ==============================================================================
## LES RAFRAÎCHISSEMENTS
## ==============================================================================

func _marquer_modifie() -> void:
	_modifie = true
	_rafraichir_le_dessin()
	_rafraichir_l_etat()
	_rafraichir_le_compte()
	_rafraichir_l_info_case()


func _rafraichir_le_dessin() -> void:
	if _canevas == null:
		return
	_canevas.region = _region
	_canevas.rafraichir()


func _rafraichir_tout() -> void:
	_rafraichir_le_dessin()
	_rafraichir_la_palette()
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
