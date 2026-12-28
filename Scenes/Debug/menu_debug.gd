extends CanvasLayer

## ⭐⭐ LE MENU DE DEBUG — la touche F10, PAR-DESSUS n'importe quel écran, combat compris.
##
## Demande de l'auteur : « un menu "caché" activable avec une constante (DEBUG_ENABLED) qui doit
## permettre d'éditer les personnages à n'importe quel moment (même en combat) et de téléporter
## l'équipe active au niveau de n'importe quelle ficheSite ou de la worldmap (si une équipe est
## active) ».
##
## ⭐ IL N'EXISTE QUE SI `GameConstants.DEBUG_ENABLED` EST VRAI. À `false`, l'autoload reste chargé
## (c'est un autoload, on ne le retire pas d'une partie à l'autre) mais il ne construit RIEN et
## n'écoute AUCUNE touche : le jeu est exactement celui d'avant. C'est l'interrupteur, et il est dans
## constants.gd avec les autres réglages.
##
## ⭐ IL EST AUTOLOAD, et c'est la seule façon de tenir la demande : « à n'importe quel moment, même en
## combat » veut dire dans TOUTES les scènes, y compris celles qu'on ne modifie pas pour l'occasion.
## `layer` le pose au-dessus de tout, et `PROCESS_MODE_ALWAYS` le laisse répondre même quand le jeu
## est en pause (un menu de camp, une fenêtre ouverte).
##
## ⚠️ LE TÉLÉPORT PASSE PAR `GameState.teleporter_equipe` — le MÊME chemin que le bouton « Entrer »
## et le départ en exploration : un lieu atteint par le debug est un lieu atteint normalement, avec
## ses conséquences (une ville où l'équipe rentre à l'auberge, un donjon où elle est « dedans »).
##
## ⭐⭐ IL PORTE TROIS CHOSES, et il faut savoir laquelle on prend :
##   • « Fiche de X » — la fiche DU JEU, ouverte en écriture : elle dit ce qu'un personnage EST et
##     laisse régler ce qu'elle montre (points, équipement, capacités, états) ;
##   • « Atelier — régler X » — l'ATELIER DU COMBATTANT (`Scenes/Debug/editeur_combattant.gd`) sur la
##     VRAIE fiche, pour ce qu'aucun écran de jeu ne règle : RM, dissimulation, chance de l'IA, poids de
##     chaque pouvoir, coût des capacités (demande de l'auteur : « dans le menu debug en jeu (F10) il me
##     donne les fiches de personnage et pas l'éditeur de combattant, je ne peux donc rien modifier si
##     nécessaire en test ») ;
##   • et le TÉLÉPORT de l'équipe active.

const CHEMIN_ATELIER := "res://Scenes/Debug/editeur_combattant.tscn"
## ⭐⭐⭐⭐ L'ÉDITEUR DE DONNÉES (24 déc. 2026, demande de l'auteur : « une scène que je peux ouvrir par F6 ici ou le
## fameux F10 en jeu (sur un bouton de la fenêtre peut-être) »). ⚠️⚠️ C'est un outil DU JEU (`Scenes/Editor/`), pas un
## harnais : il écrit dans `res://Resources/` par `ResourceSaver`, donc il n'a rien à faire dans un jeu exporté — et il
## n'est justement proposé QUE quand `DEBUG_ENABLED` est vrai, comme tout ce menu.
const CHEMIN_EDITEUR := "res://Scenes/Editor/editeur_de_donnees.tscn"
## ⭐⭐⭐ L'ÉDITEUR DE CARTES DE DONJON (28 déc. 2026) — la scène `Scenes/Editor/map_creator.tscn` refaite en
## éditeur visuel : la grille d'un étage, la palette de ses placeables, et les gestes qui écrivent
## l'étage. Ouvert par F6 sur la scène, ou ici par-dessus le jeu ; ⚠️ comme l'Éditeur de données, il
## écrit dans `res://Resources/`, donc il n'est proposé que quand `DEBUG_ENABLED` est vrai.
const CHEMIN_EDITEUR_DE_CARTES := "res://Scenes/Editor/map_creator.tscn"
const TOUCHE := KEY_F10
## La largeur du panneau : étroite à dessein, il ne doit pas masquer l'écran qu'on éprouve.
const LARGEUR := 320

## ⭐⭐⭐ LE LECTEUR DE COORDONNÉES DE LA CARTE — demande de l'auteur (7 déc. 2026 : « je n'ai pas d'outil
## pour mesurer les coordonnées en pixel », alors qu'il place ses villes et ses portes sur sa carte).
##
## ⚠️⚠️ IL EST DÉCLARÉ ICI, HORS DE `_construire`, ET VAUT FAUX : à `GameConstants.DEBUG_ENABLED == false`,
## ce menu ne construit rien — mais la variable existe quand même, et la carte reste celle d'avant. C'est
## aussi ce qui la fait SURVIVRE au changement d'écran : on règle une carte, puis on va la voir en jeu.
var montrer_les_coordonnees: bool = false

var _panneau: PanelContainer = null
var _colonnes: VBoxContainer = null
var _atelier_ouvert: EditeurCombattant = null
var _editeur_ouvert: EditeurDeDonnees = null
var _editeur_de_cartes_ouvert: EditeurDeCarte = null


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


## Le contenu est rebâti À CHAQUE OUVERTURE : l'équipe active, ses membres et les lieux de la région
## changent d'une scène à l'autre, et un menu figé mentirait.
func _rafraichir() -> void:
	if _colonnes == null:
		return
	for enfant in _colonnes.get_children():
		_colonnes.remove_child(enfant)
		enfant.queue_free()

	_titre("DEBUG — F10 pour fermer")
	_texte("Le menu de développement (GameConstants.DEBUG_ENABLED).")

	# ⭐⭐⭐ L'OUTIL DE LA CARTE — EN TÊTE, parce qu'on s'en sert en réglant une carte, et qu'il ne doit pas
	# falloir faire défiler le panneau pour le trouver (voir worldmap._creer_le_lecteur).
	_titre("COORDONNÉES DE LA CARTE")
	var bascule := CheckButton.new()
	bascule.name = "BasculeCoordonnees"
	bascule.text = "Afficher sous la souris"
	bascule.button_pressed = montrer_les_coordonnees
	bascule.focus_mode = Control.FOCUS_NONE
	bascule.tooltip_text = (
		"Affiche les coordonnées de la carte, en pixels, sous la souris. Un clic sur la carte les copie : "
		+ "c'est le couple à coller dans position_carte (un lieu) ou depart (une porte)."
	)
	bascule.toggled.connect(func(actif: bool) -> void: montrer_les_coordonnees = actif)
	_colonnes.add_child(bascule)

	# ⭐⭐⭐ LES RESSOURCES DE LA PARTIE (demande de l'auteur, 8 déc. 2026 : « avec le debug tu pourrais faire
	# en sorte que je puisse régler les "ressources" à ma disposition pour tester le crafting ? »).
	# ⚠️⚠️ EN TÊTE, AVANT LE RETOUR « aucune équipe » : les ressources appartiennent à la PARTIE, pas à une
	# équipe — on doit pouvoir les régler sans personne dehors, et c'est justement ce qu'on fait pour
	# éprouver l'artisanat.
	# ⭐ ET LA LISTE VIENT DU CATALOGUE (`GameConstants.RESSOURCES`) : ajouter une ressource au jeu la fait
	# apparaître ici toute seule, sans toucher à ce menu.
	_titre("RESSOURCES DE LA PARTIE")
	_texte("Un compteur par ressource : ce que la guilde a en réserve (le camp, l'artisanat, les trousses, "
		+ "l'alchimie). C'est l'outil pour éprouver le crafting.")
	for cle in GameConstants.RESSOURCES:
		_placer_une_ressource(str(cle))

	# ⭐⭐⭐⭐ L'ÉDITEUR DE DONNÉES — les RESSOURCES du jeu, pas un combattant. Il se pose donc AVANT le retour « aucune
	# équipe » : on corrige un objet ou une boutique sans avoir à sortir une troupe.
	_titre("DONNÉES DU JEU")
	_texte("Créer, corriger et enregistrer les fiches du catalogue (objets, créatures, sorts, lieux, boutiques…) dans un "
		+ "écran piloté par la classe. ⚠️ Il réécrit le CONTENU d'un fichier ; il ne le renomme ni ne le déplace jamais.")
	_bouton("Éditeur de données", _ouvrir_l_editeur)
	_texte("L'éditeur de cartes de donjon : la grille d'un étage à la souris (codes de base et placeables de sa "
		+ "palette), redimensionnement, point d'arrivée, création et enregistrement des niveaux.")
	_bouton("Éditeur de cartes", _ouvrir_editeur_de_cartes)

	var equipe := GameState.equipe_active
	if equipe == null or equipe.membres.is_empty():
		_texte("Aucune équipe active : rien à éditer ni à téléporter.")
		_bouton("Fermer", func() -> void: _basculer(false))
		return

	_texte("Équipe : %s (%d)" % [equipe.nom_equipe, equipe.membres.size()])
	# ⭐ LES FICHES NE SONT PLUS ICI (demande de l'auteur, 7 déc. 2026 : « dans le menu de debug tu peux
	# enlever les boutons fiche vu que j'ai déjà accès aux fiches de personnage de façon standard, je n'ai
	# besoin que de l'accès à l'éditeur et téléportation »). Ce menu ne porte donc plus que ce que le jeu
	# ne donne pas : l'ATELIER, qui règle ce qu'aucun écran n'expose.
	_texte("« Atelier » sert à TOUT régler — RM, dissimulation, IA, poids des pouvoirs, coût des "
		+ "capacités —, ce qu'aucune fiche n'a de commande pour faire.")
	for membre in equipe.membres:
		if membre != null:
			_bouton("Atelier — régler %s" % membre.nom, _ouvrir_l_atelier.bind(membre))

	_titre("TÉLÉPORTER L'ÉQUIPE")
	_texte("Elle est à %s." % GameState.get_texte_endroit(equipe))
	for site in DefinitionsSites.get_tous():
		if site.est_un_donjon():
			_donjon(site)
		else:
			_bouton("%s (%s)" % [site.nom, site.get_type_texte()], _teleporter.bind(site))
	_bouton("Carte du monde", _aller_sur_la_carte)

	_titre("")
	_bouton("Fermer", func() -> void: _basculer(false))


func _titre(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_colonnes.add_child(label)


## ⭐⭐⭐ UNE RESSOURCE, RÉGLABLE. Le nom, et un compteur qui l'écrit.
##
## ⚠️ ON ÉCRIT PAR LA MÊME PORTE QUE LE JEU (`GameState.ajouter_ressource`), en donnant l'ÉCART entre ce
## que le compteur affiche et ce que la partie possède : c'est l'API qui existe, et c'est elle qui tient la
## règle du zéro. Un outil de debug qui écrirait le dictionnaire à la main pourrait poser un négatif que le
## jeu n'autorise pas — et l'on éprouverait alors une situation impossible.
func _placer_une_ressource(cle: String) -> void:
	var ligne := HBoxContainer.new()

	var etiquette := Label.new()
	# ⚠️ LE NOM COURT, ET LE LONG EN INFO-BULLE : le panneau de debug est étroit par dessein (« il ne doit
	# pas masquer l'écran qu'on éprouve »), et « Ressources de camp » y prendrait toute la largeur. Le
	# catalogue porte les deux formes — c'est `court` qui est fait pour une ligne, `nom` pour une phrase.
	var fiche := GameConstants.RESSOURCES.get(cle, {}) as Dictionary
	var nom_long := GameConstants.get_nom_ressource(cle)
	etiquette.text = str(fiche.get("court", nom_long))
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
	compte.tooltip_text = "Ce que la guilde possède en « %s ». L'écart est écrit dans la partie." \
		% GameConstants.get_nom_ressource(cle)
	compte.value_changed.connect(_sur_une_ressource.bind(cle))
	ligne.add_child(compte)

	_colonnes.add_child(ligne)


## Le compteur a bougé : on n'écrit que l'ÉCART (voir `_placer_une_ressource`).
## ⚠️ L'ARGUMENT LIÉ VIENT EN DERNIER : `value_changed` passe la valeur, `bind` ajoute la clé après.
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


## ⭐⭐ UN DONJON NE S'OUVRE PAS « QUELQUE PART » : on choisit son ÉTAGE et sa CASE (demande de
## l'auteur : « le top serait même de pouvoir choisir entre "entrée" ou alors des coordonnées (x, y,
## étage) quand on sélectionne un site et envoi direct de l'équipe sur place avec changement
## d'écran »). Sans cela, le téléport posait l'équipe devant le lieu et n'ouvrait rien de précis.
func _donjon(site: FicheSite) -> void:
	var etages := site.get_etages()
	_texte("— %s (Donjon, %d étage·s)" % [site.nom, etages.size()])
	if etages.is_empty():
		_texte("  ⚠️ Aucun étage déclaré : il n'y a rien à ouvrir.")
		return

	_bouton("  Entrée — %s" % etages[0].nom_affiche, _aller_dans_le_donjon.bind(site, 0, Vector2i.ZERO))

	# ⚠️ Les bornes sont celles du PREMIER étage : elles seront resserrées sur l'étage vraiment
	# demandé au moment du clic (les sous-sols n'ont pas tous la même taille).
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)
	ligne.add_child(_etiquette("x"))
	var x := _nombre(1, 0, maxi(0, etages[0].get_largeur() - 1))
	ligne.add_child(x)
	ligne.add_child(_etiquette("y"))
	var y := _nombre(1, 0, maxi(0, etages[0].get_hauteur() - 1))
	ligne.add_child(y)
	ligne.add_child(_etiquette("ét."))
	var etage := _nombre(1, 1, etages.size())
	ligne.add_child(etage)
	_colonnes.add_child(ligne)
	_bouton("  Aller à (x, y, étage)", _aller_a_ces_coordonnees.bind(site, x, y, etage))


## ==============================================================================
## LA TOUCHE
## ==============================================================================

## ⚠️ `_unhandled_key_input` plutôt que `_input` : on ne prend la touche que si personne ne l'a
## voulue (le donjon et la carte lisent déjà V, C, F, D, R, A, E et les chiffres) — et F10 n'est
## prise par aucun d'eux, c'est vérifié.
func _unhandled_key_input(event: InputEvent) -> void:
	if not GameConstants.DEBUG_ENABLED:
		return
	var touche := event as InputEventKey
	if touche == null or not touche.pressed or touche.echo:
		return
	if touche.keycode == TOUCHE:
		_basculer(not _panneau.visible)
		get_viewport().set_input_as_handled()
	elif touche.keycode == KEY_ESCAPE and _panneau.visible:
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

## ⭐⭐⭐ L'ATELIER DU COMBATTANT, SUR UNE VRAIE FICHE — demande de l'auteur : « dans le menu debug en jeu
## (F10) il me donne les fiches de personnage et pas l'éditeur de combattant, je ne peux donc rien
## modifier si nécessaire en test ».
##
## La fiche du jeu dit ce qu'un personnage EST, et elle laisse déjà régler ce qu'elle montre (points,
## équipement, capacités, états). L'ATELIER, lui, règle ce qu'aucun écran de jeu ne règle : la RM, la
## dissimulation, la chance de l'IA, le poids de chaque pouvoir, le coût des capacités. C'est l'outil de
## l'arène, et c'est exactement ce qu'on cherche quand on éprouve une mécanique.
##
## ⚠️ On lui donne la fiche TELLE QU'ELLE EST DANS LA PARTIE (un membre de l'équipe active) : l'atelier
## n'écrit aucun fichier `.tres`, mais tout ce qu'on y règle est écrit sur CETTE fiche, tout de suite —
## le prochain combat part avec le réglage. C'est un geste de développement, et c'est pour cela qu'il
## reste derrière `GameConstants.DEBUG_ENABLED`.
##
## ⚠️ Le panneau se referme en l'ouvrant : l'atelier est large (1420 px) et centré, il recouvrirait le
## menu. On le rappelle à F10 quand on a fini — l'atelier a son propre bouton « Fermer ».
func _ouvrir_l_atelier(perso: FicheEntite) -> void:
	if perso == null:
		return
	if _atelier_ouvert != null:
		_atelier_ouvert.queue_free()
		_atelier_ouvert = null
	_atelier_ouvert = (load(CHEMIN_ATELIER) as PackedScene).instantiate() as EditeurCombattant
	add_child(_atelier_ouvert)
	# ⭐ Au-dessus de tout, comme la fiche (z_index 100) : en combat, l'atelier doit être devant.
	_atelier_ouvert.z_index = 100
	_atelier_ouvert.ouvrir(perso, "Atelier — %s (debug)" % perso.nom)
	_basculer(false)


## ⭐⭐⭐⭐ OUVRIR L'ÉDITEUR DE DONNÉES PAR-DESSUS TOUT (24 déc. 2026). ⚠️ Il prend TOUT l'écran et arrête la souris
## (le `Control` racine est en `MOUSE_FILTER_STOP` par défaut) : sans cela, un clic dans l'éditeur tomberait sur les
## boutons du jeu posés derrière, et l'on réglerait une fiche à coups de « Entrer » involontaires.
func _ouvrir_l_editeur() -> void:
	if _editeur_ouvert != null:
		_editeur_ouvert.queue_free()
		_editeur_ouvert = null
	_editeur_ouvert = (load(CHEMIN_EDITEUR) as PackedScene).instantiate() as EditeurDeDonnees
	add_child(_editeur_ouvert)
	_editeur_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_ouvert.z_index = 100
	_basculer(false)


## ⭐⭐⭐ OUVRIR L'ÉDITEUR DE CARTES PAR-DESSUS TOUT (28 déc. 2026) — même geste que l'Éditeur de données :
## plein écran, au-dessus du jeu, qui arrête la souris (le Control racine) pour ne rien cliquer derrière.
func _ouvrir_editeur_de_cartes() -> void:
	if _editeur_de_cartes_ouvert != null:
		_editeur_de_cartes_ouvert.queue_free()
		_editeur_de_cartes_ouvert = null
	_editeur_de_cartes_ouvert = (load(CHEMIN_EDITEUR_DE_CARTES) as PackedScene).instantiate() as EditeurDeCarte
	add_child(_editeur_de_cartes_ouvert)
	_editeur_de_cartes_ouvert.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editeur_de_cartes_ouvert.z_index = 100
	_basculer(false)


## ⭐ TÉLÉPORTER L'ÉQUIPE ACTIVE : c'est GameState qui pose l'état et rend l'écran qui le montre
## (le hub d'une ville, le donjon, la carte) — voir GameState.teleporter_equipe.
func _teleporter(site: FicheSite) -> void:
	_changer_pour(GameState.teleporter_equipe(GameState.equipe_active, site))


## ⭐⭐ DANS UN DONJON, À L'ÉTAGE ET À LA CASE VOULUS : c'est le seul chemin qui remplit `PartyData.map`
## (l'étage) — sans lui, le donjon n'a rien à ouvrir et retombe sur son entrée.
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


## ⚠️ Rien ne se change si l'état n'a pas rendu de scène (équipe absente, lieu inconnu) : on reste
## devant le menu, qui dit déjà ce qu'il en est.
func _changer_pour(scene: String) -> void:
	if scene.is_empty():
		return
	_basculer(false)
	get_tree().change_scene_to_file(scene)
