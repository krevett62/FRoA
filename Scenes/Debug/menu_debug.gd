extends CanvasLayer

## Le menu de debug : la touche F10, par-dessus n'importe quel écran, combat compris.
##
## Il n'existe que si `GameConstants.DEBUG_ENABLED` est vrai. À `false`, l'autoload reste chargé mais ne
## construit rien et n'écoute aucune touche ; l'interrupteur est dans `constants.gd`.
##
## Autoload, pour être disponible dans toutes les scènes : `layer` le pose au-dessus de tout et
## `PROCESS_MODE_ALWAYS` le laisse répondre même quand le jeu est en pause.
##
## Le téléport passe par `GameState.teleporter_equipe`, le même chemin qu'un départ normal : un lieu
## atteint par le debug a les conséquences d'un lieu atteint normalement.
##
## Il porte les ressources de la partie, les éditeurs de données et de cartes, l'atelier du combattant
## (`Scenes/Debug/editeur_combattant.gd`) sur la vraie fiche, et le téléport de l'équipe active.

const CHEMIN_ATELIER := "res://Scenes/Debug/editeur_combattant.tscn"
## L'éditeur de données (`Scenes/Editor/`), outil du jeu qui écrit dans `res://Resources/` par
## `ResourceSaver` : il n'est proposé que quand `DEBUG_ENABLED` est vrai, comme tout ce menu.
const CHEMIN_EDITEUR := "res://Scenes/Editor/editeur_de_donnees.tscn"
## L'éditeur de cartes de donjon (`Scenes/Editor/map_creator.tscn`) : la grille d'un étage, la palette de
## ses placeables et les gestes qui écrivent l'étage. Il écrit dans `res://Resources/`, donc il n'est
## proposé que quand `DEBUG_ENABLED` est vrai.
const CHEMIN_EDITEUR_DE_CARTES := "res://Scenes/Editor/map_creator.tscn"
## L'éditeur de carte régionale (`Scenes/Editor/editeur_de_region.tscn`) : les biomes d'une région
## (`FicheRegion.biomes_cases`) peints à la souris sur son image `fond_carte`, puis enregistrés dans son .tres.
## Il écrit dans `res://Resources/` par `ResourceSaver`, donc il n'est proposé que quand `DEBUG_ENABLED` est vrai.
const CHEMIN_EDITEUR_DE_REGIONS := "res://Scenes/Editor/editeur_de_region.tscn"
## L'éditeur de terrain de combat (`Scenes/Editor/editeur_de_terrain_combat.tscn`) : les types de terrain, les murs
## et les coûts d'une `FicheTerrainCombat` peints à la souris sur son image `fond`, puis enregistrés dans son .tres.
## Il écrit dans `res://Resources/` par `ResourceSaver`, donc il n'est proposé que quand `DEBUG_ENABLED` est vrai.
const CHEMIN_EDITEUR_DE_TERRAINS_COMBAT := "res://Scenes/Editor/editeur_de_terrain_combat.tscn"
## La largeur du panneau : étroite à dessein, il ne doit pas masquer l'écran qu'on éprouve.
const LARGEUR := 320

## Lecteur des coordonnées de la carte, affichées en pixels sous la souris.
##
## Déclaré hors de `_construire` et faux par défaut : la variable existe même à
## `GameConstants.DEBUG_ENABLED == false`, et elle survit au changement d'écran.
var montrer_les_coordonnees: bool = false

var _panneau: PanelContainer = null
var _colonnes: VBoxContainer = null
var _atelier_ouvert: EditeurCombattant = null
var _editeur_ouvert: EditeurDeDonnees = null
var _editeur_de_cartes_ouvert: EditeurDeCarte = null
var _editeur_de_regions_ouvert: EditeurDeRegion = null
var _editeur_de_terrains_combat_ouvert: EditeurDeTerrainCombat = null


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameConstants.DEBUG_ENABLED:
		set_process_unhandled_key_input(false)
		return
	_construire()


## ==============================================================================
## LE PANNEAU
## ==============================================================================

func _construire() -> void:
	_panneau = PanelContainer.new()
	_panneau.name = "PanneauDebug"
	_panneau.position = Vector2(12, 12)
	_panneau.custom_minimum_size = Vector2(LARGEUR, 0)
	_panneau.visible = false
	add_child(_panneau)

	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(LARGEUR, 520)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panneau.add_child(defilement)

	_colonnes = VBoxContainer.new()
	_colonnes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_colonnes.add_theme_constant_override("separation", 6)
	defilement.add_child(_colonnes)


## Le contenu est rebâti à chaque ouverture : l'équipe active, ses membres et les lieux de la région
## changent d'une scène à l'autre.
func _rafraichir() -> void:
	if _colonnes == null:
		return
	for enfant in _colonnes.get_children():
		_colonnes.remove_child(enfant)
		enfant.queue_free()

	_titre(
		Traduction.texte("DEBUG_RAFRAICHIR_TEXT_DEBUG_FERMER")
		% Touches.nom_de_touche(Touches.touche_de(Touches.DEBUG))
	)
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_MENU_DEVELOPPEMENT"))

	# Outil de la carte, en tête du panneau pour ne pas avoir à le faire défiler (voir
	# worldmap._creer_le_lecteur).
	_titre(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_COORDONNEES_CARTE"))
	var bascule := CheckButton.new()
	bascule.name = "BasculeCoordonnees"
	bascule.text = Traduction.texte("DEBUG_BASCULE_TEXT")
	bascule.button_pressed = montrer_les_coordonnees
	bascule.focus_mode = Control.FOCUS_NONE
	bascule.tooltip_text = (
		Traduction.texte("DEBUG_BASCULE_TIP")
	)
	bascule.toggled.connect(func(actif: bool) -> void: montrer_les_coordonnees = actif)
	_colonnes.add_child(bascule)

	# Ressources de la PARTIE, posées avant le retour « aucune équipe » : elles n'appartiennent pas à une
	# équipe. La liste vient du catalogue `Ressources`.
	_titre(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_RESSOURCES_PARTIE"))
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_COMPTEUR_RESSOURCE"))
	for fiche in Ressources.get_toutes():
		_placer_une_ressource(fiche.id)

	# Éditeur de données : les ressources du jeu, pas un combattant — donc posé avant le retour « aucune
	# équipe ».
	_titre(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_DONNEES_JEU"))
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_CREER_CORRIGER"))
	_bouton(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_EDITEUR_DONNEES"), _ouvrir_l_editeur)
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_9"))
	_bouton(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_10"), _ouvrir_editeur_de_cartes)
	_texte(Traduction.texte("DEBUG_EDITEUR_DE_REGIONS_SERT_TEXT"))
	_bouton(Traduction.texte("DEBUG_EDITEUR_DE_REGIONS_TEXT"), _ouvrir_editeur_de_regions)
	_texte(Traduction.texte("DEBUG_EDITEUR_DE_TERRAINS_COMBAT_SERT_TEXT"))
	_bouton(Traduction.texte("DEBUG_EDITEUR_DE_TERRAINS_COMBAT_TEXT"), _ouvrir_editeur_de_terrains_combat)

	var equipe := GameState.equipe_active
	if equipe == null or equipe.membres.is_empty():
		_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_AUCUNE_EQUIPE"))
		_bouton(Traduction.texte("COMMON_FERMER_TEXT"), func() -> void: _basculer(false))
		return

	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_EQUIPE") % [equipe.nom_equipe, equipe.membres.size()])
	# Ce menu ne porte que ce que le jeu ne donne pas : l'ATELIER, qui règle ce qu'aucun écran n'expose.
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_ATELIER_SERT"))
	for membre in equipe.membres:
		if membre != null:
			_bouton(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_ATELIER_REGLER") % membre.nom, _ouvrir_l_atelier.bind(membre))

	_titre(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_TELEPORTER_EQUIPE"))
	_texte(Traduction.texte("DEBUG_RAFRAICHIR_TEXT_16") % GameState.get_texte_endroit(equipe))
	for site in DefinitionsSites.get_tous():
		if site.est_un_donjon():
			_donjon(site)
		else:
			_bouton("%s (%s)" % [site.nom, site.get_type_texte()], _teleporter.bind(site))
	_bouton(Traduction.texte("COMMON_CARTE_DU_MONDE_TEXT"), _aller_sur_la_carte)

	_titre("")
	_bouton(Traduction.texte("COMMON_FERMER_TEXT"), func() -> void: _basculer(false))


func _titre(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_colonnes.add_child(label)


## Une ressource réglable : son nom et un compteur qui l'écrit.
##
## On écrit par `GameState.ajouter_ressource` en donnant l'ÉCART entre le compteur et ce que la partie
## possède : cette API tient la règle du zéro, alors qu'une écriture directe du dictionnaire pourrait
## poser un négatif que le jeu n'autorise pas.
func _placer_une_ressource(cle: String) -> void:
	var ligne := HBoxContainer.new()

	var etiquette := Label.new()
	# Le nom court en étiquette, le long en info-bulle : le panneau est étroit. La fiche porte les deux
	# formes — `nom_court` pour une ligne, `nom` pour une phrase.
	var fiche := Ressources.get_par_id(cle)
	var nom_long := Ressources.get_nom(cle)
	etiquette.text = fiche.get_nom_court_affiche() if fiche != null else nom_long
	etiquette.tooltip_text = nom_long
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.add_theme_color_override("font_color", Color(0.78, 0.80, 0.86))
	ligne.add_child(etiquette)

	var compte := SpinBox.new()
	compte.name = "Ressource_%s" % cle
	compte.min_value = 0.0
	compte.max_value = 9999.0
	compte.step = 1.0
	compte.custom_arrow_step = 1.0
	compte.value = float(GameState.get_ressource(cle))
	compte.tooltip_text = Traduction.texte("DEBUG_PLACER_UNE_RESSOURCE_TIP") \
		% nom_long
	compte.value_changed.connect(_sur_une_ressource.bind(cle))
	ligne.add_child(compte)

	_colonnes.add_child(ligne)


## Le compteur a bougé : on n'écrit que l'ÉCART (voir `_placer_une_ressource`).
## L'argument lié vient en dernier : `value_changed` passe la valeur, `bind` ajoute la clé après.
func _sur_une_ressource(valeur: float, cle: String) -> void:
	var ecart := int(round(valeur)) - GameState.get_ressource(cle)
	if ecart != 0:
		GameState.ajouter_ressource(cle, ecart)


func _texte(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(LARGEUR - 24, 0)
	label.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	_colonnes.add_child(label)


func _bouton(texte: String, action: Callable) -> void:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(action)
	_colonnes.add_child(bouton)


func _etiquette(texte: String) -> Label:
	var label := Label.new()
	label.text = texte
	return label


func _nombre(valeur: int, mini_valeur: int, maxi_valeur: int) -> SpinBox:
	var boite := SpinBox.new()
	boite.min_value = mini_valeur
	boite.max_value = maxi_valeur
	boite.value = valeur
	boite.custom_minimum_size = Vector2(58, 0)
	return boite


## Un donjon ne s'ouvre pas « quelque part » : on choisit son ÉTAGE et sa CASE. Sans cela, le téléport
## pose l'équipe devant le lieu sans rien ouvrir de précis.
func _donjon(site: FicheSite) -> void:
	var etages := site.get_etages()
	_texte(Traduction.texte("DEBUG_DONJON_TEXT_DONJON_ETAGE") % [site.nom, etages.size()])
	if etages.is_empty():
		_texte(Traduction.texte("DEBUG_DONJON_TEXT_EMPTY"))
		return

	_bouton(Traduction.texte("DEBUG_DONJON_TEXT_ENTREE") % etages[0].nom_affiche, _aller_dans_le_donjon.bind(site, 0, Vector2i.ZERO))

	# Les bornes sont celles du PREMIER étage : elles sont resserrées sur l'étage demandé au moment du clic
	# (les sous-sols n'ont pas tous la même taille).
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)
	ligne.add_child(_etiquette("x"))
	var x := _nombre(1, 0, maxi(0, etages[0].get_largeur() - 1))
	ligne.add_child(x)
	ligne.add_child(_etiquette("y"))
	var y := _nombre(1, 0, maxi(0, etages[0].get_hauteur() - 1))
	ligne.add_child(y)
	ligne.add_child(_etiquette(Traduction.texte("DEBUG_DONJON_TEXT_ETAGE_ABREGE")))
	var etage := _nombre(1, 1, etages.size())
	ligne.add_child(etage)
	_colonnes.add_child(ligne)
	_bouton(Traduction.texte("DEBUG_DONJON_TEXT_ALLER_ETAGE"), _aller_a_ces_coordonnees.bind(site, x, y, etage))


## ==============================================================================
## LA TOUCHE
## ==============================================================================

## `_unhandled_key_input` plutôt que `_input` : on ne prend la touche que si personne ne l'a voulue (le
## donjon et la carte lisent déjà les leurs, toutes dans `Touches`). `Touches.DEBUG` vaut F10 par défaut ;
## Échap referme le panneau, comme son bouton « Fermer ».
##
## ⚠️ Le menu n'écoute QUE si `GameConstants.DEBUG_ENABLED` est vrai : sinon l'autoload ne répond à aucune
## touche (voir `_ready`).
func _unhandled_key_input(event: InputEvent) -> void:
	if not GameConstants.DEBUG_ENABLED:
		return
	var touche := event as InputEventKey
	if touche == null or not touche.pressed or touche.echo:
		return
	if Touches.est(touche, Touches.DEBUG):
		_basculer(not _panneau.visible)
		get_viewport().set_input_as_handled()
	elif Touches.est(touche, Touches.FERMER) and _panneau.visible:
		_basculer(false)
		get_viewport().set_input_as_handled()


func _basculer(ouvert: bool) -> void:
	if _panneau == null:
		return
	_panneau.visible = ouvert
	if ouvert:
		_rafraichir()


## ==============================================================================
## LES GESTES
## ==============================================================================

## L'atelier du combattant sur une vraie fiche : il règle ce qu'aucun écran de jeu ne règle — RM,
## dissimulation, chance de l'IA, poids de chaque pouvoir, coût des capacités.
##
## On lui donne la fiche telle qu'elle est dans la partie (un membre de l'équipe active) : l'atelier
## n'écrit aucun fichier `.tres`, mais tout ce qu'on y règle est écrit sur cette fiche, tout de suite.
##
## Le panneau se referme en l'ouvrant : l'atelier est large (1420 px) et centré, il recouvrirait le menu.
## L'atelier a son propre bouton « Fermer ».
func _ouvrir_l_atelier(perso: FicheEntite) -> void:
	if perso == null:
		return
	if _atelier_ouvert != null:
		_atelier_ouvert.queue_free()
		_atelier_ouvert = null
	_atelier_ouvert = (load(CHEMIN_ATELIER) as PackedScene).instantiate() as EditeurCombattant
	add_child(_atelier_ouvert)
	# Au-dessus de tout, comme la fiche (z_index 100) : en combat, l'atelier doit être devant.
	_atelier_ouvert.z_index = 100
	_atelier_ouvert.ouvrir(perso, Traduction.texte("DEBUG_ATELIER_TEXT") % perso.nom)
	_basculer(false)


## Ouvre l'éditeur de données par-dessus tout. Il prend tout l'écran et arrête la souris (le `Control`
## racine est en `MOUSE_FILTER_STOP` par défaut) : sans cela, un clic tomberait sur les boutons du jeu
## posés derrière.
func _ouvrir_l_editeur() -> void:
	if _editeur_ouvert != null:
		_editeur_ouvert.queue_free()
		_editeur_ouvert = null
	_editeur_ouvert = (load(CHEMIN_EDITEUR) as PackedScene).instantiate() as EditeurDeDonnees
	add_child(_editeur_ouvert)
	_editeur_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_ouvert.z_index = 100
	_basculer(false)


## Ouvre l'éditeur de cartes par-dessus tout, comme l'éditeur de données : plein écran, au-dessus du jeu,
## la souris arrêtée pour ne rien cliquer derrière.
func _ouvrir_editeur_de_cartes() -> void:
	if _editeur_de_cartes_ouvert != null:
		_editeur_de_cartes_ouvert.queue_free()
		_editeur_de_cartes_ouvert = null
	_editeur_de_cartes_ouvert = (load(CHEMIN_EDITEUR_DE_CARTES) as PackedScene).instantiate() as EditeurDeCarte
	add_child(_editeur_de_cartes_ouvert)
	_editeur_de_cartes_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_de_cartes_ouvert.z_index = 100
	_basculer(false)


## Ouvre l'éditeur de carte régionale par-dessus tout, comme les deux autres : plein écran, au-dessus du jeu,
## la souris arrêtée pour ne rien cliquer derrière.
func _ouvrir_editeur_de_regions() -> void:
	if _editeur_de_regions_ouvert != null:
		_editeur_de_regions_ouvert.queue_free()
		_editeur_de_regions_ouvert = null
	_editeur_de_regions_ouvert = (
		load(CHEMIN_EDITEUR_DE_REGIONS) as PackedScene
	).instantiate() as EditeurDeRegion
	add_child(_editeur_de_regions_ouvert)
	_editeur_de_regions_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_de_regions_ouvert.z_index = 100
	_basculer(false)


## Ouvre l'éditeur de terrain de combat par-dessus tout, comme les autres : plein écran, au-dessus du jeu, la souris
## arrêtée pour ne rien cliquer derrière.
func _ouvrir_editeur_de_terrains_combat() -> void:
	if _editeur_de_terrains_combat_ouvert != null:
		_editeur_de_terrains_combat_ouvert.queue_free()
		_editeur_de_terrains_combat_ouvert = null
	_editeur_de_terrains_combat_ouvert = (
		load(CHEMIN_EDITEUR_DE_TERRAINS_COMBAT) as PackedScene
	).instantiate() as EditeurDeTerrainCombat
	add_child(_editeur_de_terrains_combat_ouvert)
	_editeur_de_terrains_combat_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_de_terrains_combat_ouvert.z_index = 100
	_basculer(false)


## Téléporte l'équipe active : `GameState.teleporter_equipe` pose l'état et rend l'écran qui le montre
## (le hub d'une ville, le donjon, la carte).
func _teleporter(site: FicheSite) -> void:
	_changer_pour(GameState.teleporter_equipe(GameState.equipe_active, site))


## Dans un donjon, à l'étage et à la case voulus : seul chemin qui remplit `PartyData.map` (l'étage) —
## sans lui, le donjon n'a rien à ouvrir et retombe sur son entrée.
func _aller_dans_le_donjon(site: FicheSite, index_etage: int, position: Vector2i) -> void:
	var etages := site.get_etages()
	if index_etage < 0 or index_etage >= etages.size():
		return
	var etage := etages[index_etage]
	var borne := position
	if borne != Vector2i.ZERO:
		borne.x = clampi(borne.x, 0, maxi(0, etage.get_largeur() - 1))
		borne.y = clampi(borne.y, 0, maxi(0, etage.get_hauteur() - 1))
	_changer_pour(
		GameState.placer_equipe_dans_le_donjon(GameState.equipe_active, site, etage, borne)
	)


func _aller_a_ces_coordonnees(site: FicheSite, x: SpinBox, y: SpinBox, etage: SpinBox) -> void:
	_aller_dans_le_donjon(site, int(etage.value) - 1, Vector2i(int(x.value), int(y.value)))


## La carte du monde, sans déplacer l'équipe : on regarde où elle en est, et on continue de là.
func _aller_sur_la_carte() -> void:
	_changer_pour(GameConstants.WORLDMAP)


## Ne change rien si l'état n'a pas rendu de scène (équipe absente, lieu inconnu) : on reste devant le
## menu, qui dit déjà ce qu'il en est.
func _changer_pour(scene: String) -> void:
	if scene.is_empty():
		return
	_basculer(false)
	get_tree().change_scene_to_file(scene)
