extends Control

# --- RÉFÉRENCES VERS LES NŒUDS ---
@onready var input_nom_equipe: LineEdit = $MarginContainer/MainHBox/ColEquipes/HBoxNouvelleEquipe/InputNomEquipe
@onready var btn_creer_equipe: Button = $MarginContainer/MainHBox/ColEquipes/HBoxNouvelleEquipe/BtnCreerEquipe
@onready var liste_equipes: VBoxContainer = $MarginContainer/MainHBox/ColEquipes/ListeEquipes
@onready var label_equipe_sel: Label = $MarginContainer/MainHBox/ColMembresEquipe/LabelEquipeSelectionnee
@onready var btn_activer: Button = $MarginContainer/MainHBox/ColMembresEquipe/HBoxActionsEquipe/BtnActiverEquipe
@onready var input_renommer: LineEdit = $MarginContainer/MainHBox/ColMembresEquipe/HBoxActionsEquipe/InputRenommerEquipe
@onready var btn_renommer: Button = $MarginContainer/MainHBox/ColMembresEquipe/HBoxActionsEquipe/BtnRenommer
@onready var btn_supprimer: Button = $MarginContainer/MainHBox/ColMembresEquipe/HBoxActionsEquipe/BtnSupprimer
@onready var liste_membres: VBoxContainer = $MarginContainer/MainHBox/ColMembresEquipe/ListeMembres
@onready var liste_libres: VBoxContainer = $MarginContainer/MainHBox/ColLibres/ListeLibres
@onready var btn_sauvegarder: Button = $MarginContainer/MainHBox/ColLibres/BtnSauvegarder
@onready var btn_retour: Button = $MarginContainer/MainHBox/ColLibres/BtnRetour

# --- RÉFÉRENCES DE LA POPUP ---
@onready var popup_fiche: PopupFichePerso = $PopupFichePerso
## L'équipe choisie dans la liste : c'est elle que les gestes visent (transférer, renommer, déplacer).
var equipe_selectionnee: PartyData = null
## Le message du dernier geste (un transfert, un refus) : sans lui, un bouton qui ne dit rien laisse
## croire qu'il n'a pas marché.
var label_message: Label = null
## Les gestes sur un membre, dans un seul menu : il vit dans `GestionEquipe` (Scenes/Commun), partagé
## par la taverne, le donjon et la carte. Voir GestionEquipe.GESTE_TRANSFERER.
var _menu_gestion: PopupMenu = null
## Le journal des quêtes, installé par l'écran : la taverne est l'écran de la guilde, et ce qui est
## arrivé à ses équipes se relit ici.
var journal_quetes: JournalDesQuetes = null

func _ready() -> void:
	# La musique de la ville continue depuis le hub (même site, même flux : voir `Son.musique_du_site_actuel`).
	Son.musique_du_site_actuel()
	# Le bouton « Sauvegarder » ne sert qu'en mode manuel : en mode hardcore la partie s'écrit toute
	# seule, le bouton est donc CACHÉ, jamais retiré — un seul interrupteur à basculer, le MODE DE LA
	# PARTIE (voir GameConstants.ModeSauvegarde).
	btn_sauvegarder.visible = GameState.sauvegarde_manuelle()

	# Connexion des boutons fixes
	btn_creer_equipe.pressed.connect(_on_creer_equipe_pressed)
	btn_activer.pressed.connect(_on_activer_equipe_pressed)
	btn_renommer.pressed.connect(_on_renommer_equipe_pressed)
	btn_supprimer.pressed.connect(_on_supprimer_equipe_pressed)
	# L'or de l'équipe, en tête de la taverne : il passe par `GameState.get_texte_bourse()` comme sur
	# les autres écrans de ville, la phrase est donc la même partout.
	_placer_l_or_en_tete()
	# La bourse d'équipe ne s'ouvre qu'à la taverne : la fiche s'ouvre de partout (hub, carte, donjon,
	# camp) et la règle de GameState (« le lieu offre une auberge ET l'équipe y est ») ne suffisait pas,
	# l'équipe qui vient de quitter la ville étant encore sur la carte, et son site aussi. C'est donc
	# l'écran qui l'autorise : la taverne gère la réserve commune.
	popup_fiche.bourse_autorisee = true
	btn_sauvegarder.pressed.connect(_on_sauvegarder_pressed)
	btn_retour.pressed.connect(_on_retour_pressed)

	# Le bouton du journal se pose à côté de « Sauvegarder » (voir JournalDesQuetes.poser_le_bouton) ;
	# ce dernier étant caché en mode hardcore, le journal prend sa place sans changer l'ordre.
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	JournalDesQuetes.poser_le_bouton(btn_sauvegarder, journal_quetes.ouvrir)
	popup_fiche.hide()
	# Quand la popup signale un changement, on rafraîchit l'écran derrière
	popup_fiche.fiche_modifiee.connect(rafraichir_interface)

	# Le message et le menu des gestes sont construits dans le code : leur contenu change à chaque geste
	# et à chaque équipe.
	label_message = Label.new()
	label_message.name = "LabelMessageEquipe"
	label_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_message.custom_minimum_size = Vector2(360, 0)
	label_message.add_theme_color_override("font_color", Color(0.82, 0.79, 0.72))
	liste_membres.get_parent().add_child(label_message)

	_menu_gestion = PopupMenu.new()
	_menu_gestion.name = "MenuGestionMembre"
	_menu_gestion.id_pressed.connect(_sur_gestion)
	add_child(_menu_gestion)
	
	if GameState.equipe_active != null:
		equipe_selectionnee = GameState.equipe_active
	elif not GameState.equipes.is_empty():
		equipe_selectionnee = GameState.equipes[0]

	# La préparation des sorts se fait aussi à la taverne : on y gère l'équipe qu'on regarde. Installée
	# AVANT le premier rafraîchissement, pour que la visibilité du bouton soit déjà juste.
	_installer_la_preparation()
	rafraichir_interface()


# --- RAFRAÎCHISSEMENT COMPLET DE L'ÉCRAN ---

func rafraichir_interface() -> void:
	rafraichir_liste_equipes()
	rafraichir_detail_equipe()
	rafraichir_aventuriers_libres()
	# Le bouton de préparation ne s'affiche QUE si l'équipe REGARDÉE a quelqu'un à qui la proposer (voir
	# ListeDePreparation.a_preparer_quelqu_un).
	if btn_preparation != null:
		# Deux temps plutôt qu'un ternaire : un `[] if … else membres` rend un Array NON TYPÉ, que
		# GDScript refuse de ranger dans un Array[FicheEntite].
		var membres: Array[FicheEntite] = []
		if equipe_selectionnee != null:
			membres = equipe_selectionnee.membres
		btn_preparation.visible = ListeDePreparation.a_preparer_quelqu_un(membres)


func rafraichir_liste_equipes() -> void:
	vider_conteneur(liste_equipes)
	
	# Gestion de la limite maximale d'équipes
	var limite_atteinte := GameState.equipes.size() >= GameConstants.MAX_EQUIPES
	btn_creer_equipe.disabled = limite_atteinte
	input_nom_equipe.editable = not limite_atteinte
	input_nom_equipe.placeholder_text = Traduction.texte("TAVERNE_LISTE_EQUIPES_PLACEHOLDER_MAXIMUM_ATTEINT") + str(GameConstants.MAX_EQUIPES) + ")" if limite_atteinte else Traduction.texte("COMMON_NOM_DE_L_EQUIPE_TEXT")
	
	for eq in GameState.equipes:
		var btn := Button.new()
		var tag_statut: String = ""
		
		match eq.statut:
			PartyData.Status.ACTIVE:
				tag_statut = Traduction.texte("TAVERNE_LISTE_EQUIPES_TEXT_ACTIVE")
			PartyData.Status.AUBERGE:
				tag_statut = Traduction.texte("TAVERNE_LISTE_EQUIPES_TEXT_AUBERGE")
			PartyData.Status.EXPLORATION:
				# OÙ elle est, pas ce qu'elle a dans `map` : depuis que le donjon y écrit son étage,
				# c'est un chemin de ressource (« res://Resources/Levels/… », illisible).
				tag_statut = Traduction.texte("TAVERNE_LISTE_EQUIPES_TEXT_EXPLORATION") % GameState.get_texte_endroit(eq)
				
		btn.text = eq.nom_equipe + " (%d/%d)" % [
			eq.membres.size(), GameState.MAX_MEMBRES_PAR_EQUIPE
		] + tag_statut
		btn.pressed.connect(func():
			equipe_selectionnee = eq
			input_renommer.clear()
			rafraichir_interface()
		)
		liste_equipes.add_child(btn)


func rafraichir_detail_equipe() -> void:
	vider_conteneur(liste_membres)
	
	if equipe_selectionnee == null:
		label_equipe_sel.text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_AUCUNE_EQUIPE")
		btn_activer.disabled = true
		input_renommer.editable = false
		btn_renommer.disabled = true
		btn_supprimer.disabled = true
		btn_supprimer.tooltip_text = ""
		return
		
	label_equipe_sel.text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_EQUIPE") + equipe_selectionnee.nom_equipe
	
	var est_en_explo := (equipe_selectionnee.statut == PartyData.Status.EXPLORATION)
	var a_des_membres := not equipe_selectionnee.membres.is_empty()
	
	btn_activer.disabled = est_en_explo or not a_des_membres or (equipe_selectionnee == GameState.equipe_active)
	
	# On autorise le renommage à tout moment, mais la suppression uniquement hors exploration
	input_renommer.editable = true
	btn_renommer.disabled = false
	# La suppression se juge au LIEU, pas au statut (voir GameState.raison_de_ne_pas_supprimer) :
	# dissoudre une équipe renvoie ses membres à la guilde, donc EN VILLE. Le bouton grisé ne dit pas
	# pourquoi : la raison est au survol, et le gestionnaire la vérifie de nouveau avant d'agir.
	var refus_suppression := GameState.raison_de_ne_pas_supprimer(equipe_selectionnee)
	btn_supprimer.disabled = not refus_suppression.is_empty()
	btn_supprimer.tooltip_text = refus_suppression
	
	# Le tableau des membres (voir TableauPersonnages, partagé avec l'auberge et le temple) : une ligne
	# d'en-tête, puis une ligne par membre aux colonnes du SYSTÈME de la partie.
	if a_des_membres:
		liste_membres.add_child(TableauPersonnages.ligne_d_entete())
	for perso in equipe_selectionnee.membres:
		var ligne := TableauPersonnages.construire_ligne(
			TableauPersonnages.colonnes(),
			TableauPersonnages.valeurs(perso),
			equipe_selectionnee.membres.find(perso),
			perso
		)
		# Le nom est un bouton plat : c'est le chemin vers la fiche complète.
		var btn_perso := ligne.get_child(0) as Button
		if btn_perso != null:
			# La même INFO-BULLE qu'à l'auberge (TableauPersonnages.resume), puis le geste du bouton.
			btn_perso.tooltip_text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TIP_OUVRIR_FICHE") % [TableauPersonnages.resume(perso), perso.nom]
			btn_perso.pressed.connect(func(): ouvrir_fiche_perso(perso))

		# Les gestes sur un membre : c'est ici que se fait la RÉORGANISATION DES ÉQUIPES, et tout passe
		# par le moteur, qui vérifie la règle (GameState.raison_de_ne_pas_rejoindre).
		#
		# Le bouton est là pour TOUTE équipe, y compris garée sur le terrain : c'est le MENU qui décide
		# geste par geste, et il dit pourquoi (« Transférer » vers une équipe du même endroit, « Séparer »
		# ici même, « Retirer » seulement depuis l'auberge). Un seul bouton, la ligne étant étroite.
		#
		# Les flèches d'ordre : l'ORDRE DES MEMBRES est celui de la marche et celui des fiches qu'on
		# feuillette avec les ◀ ▶ (voir PopupFichePerso._fiche_voisine). Elles se posent AVANT « Gérer… ».
		#
		# PAS de colonne de rang ici, contrairement à la Gestion d'équipe : `TableauPersonnages` remplit la
		# ligne depuis l'indice 0, et ce fichier lit `get_child(0)` pour le bouton du nom.
		var rang := equipe_selectionnee.membres.find(perso)
		var dernier := equipe_selectionnee.membres.size() - 1
		var btn_haut := _bouton_d_ordre(
			"▲", rang <= 0,
			Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_MONTER_RANG") % perso.nom,
			Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DEJA_TETE") % perso.nom
		)
		btn_haut.pressed.connect(_deplacer_membre.bind(perso, -1))
		ligne.add_child(btn_haut)

		var btn_bas := _bouton_d_ordre(
			"▼", rang < 0 or rang >= dernier,
			Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DESCENDRE_RANG") % perso.nom,
			Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DEJA_DERNIER") % perso.nom
		)
		btn_bas.pressed.connect(_deplacer_membre.bind(perso, 1))
		ligne.add_child(btn_bas)

		var btn_gerer := Button.new()
		btn_gerer.text = Traduction.texte("COMMON_GERER_TEXT")
		btn_gerer.tooltip_text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TIP_TRANSFERER_VERS") % perso.nom
		btn_gerer.pressed.connect(_demander_gestion.bind(perso))
		ligne.add_child(btn_gerer)

		liste_membres.add_child(ligne)


func rafraichir_aventuriers_libres() -> void:
	vider_conteneur(liste_libres)
	
	var libres := GameState.get_personnages_disponibles()

	for perso in libres:
		var hbox := HBoxContainer.new()

		var btn_perso := Button.new()
		# La colonne des libres est ÉTROITE (280 px, voir la scène) : elle ne peut pas recevoir le tableau
		# des membres, on y garde la forme courte (« Guerrier1 · Gue N1 »).
		btn_perso.text = "%s · %s" % [perso.nom, perso.get_classe_et_niveau()]
		btn_perso.flat = true
		btn_perso.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Ces deux lignes corrigent un débordement : la taille MINIMUM d'un Button le fait réclamer TOUTE
		# LA LARGEUR DE SON TEXTE, si bien que la colonne s'élargissait et que les « + Ajouter »
		# sortaient de l'écran. C'est `text_overrun_behavior` qui RETIRE cette largeur minimum ;
		# `clip_text` ne fait que couper le dessin. Le nom entier reste dans l'infobulle.
		btn_perso.clip_text = true
		btn_perso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn_perso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_perso.tooltip_text = Traduction.texte("FICHE_PERSO_BOUTON_DE_VOISINAGE_TIP") % perso.nom
		btn_perso.pressed.connect(func(): ouvrir_fiche_perso(perso))
		hbox.add_child(btn_perso)

		# Un personnage sans équipe est à la guilde (voir GameState.personnage_est_a_l_auberge) : il ne
		# peut rejoindre qu'une équipe qui y est. Même règle que pour un transfert, et c'est elle qui
		# empêche d'envoyer une recrue fraîche au fond d'un donjon en deux clics.
		var refus := GameState.raison_de_ne_pas_rejoindre(perso, equipe_selectionnee)
		var btn_ajouter := Button.new()
		btn_ajouter.text = Traduction.texte("TAVERNE_AVENTURIERS_LIBRES_TEXT_AJOUTER")
		btn_ajouter.disabled = not refus.is_empty()
		btn_ajouter.tooltip_text = "" if refus.is_empty() else refus
		btn_ajouter.pressed.connect(func():
			if GameState.transferer_membre(perso, equipe_selectionnee):
				_message(Traduction.texte("TAVERNE_AVENTURIERS_LIBRES_TEXT_REJOINT") % [perso.nom, equipe_selectionnee.nom_equipe])
			rafraichir_interface()
		)
		hbox.add_child(btn_ajouter)
		
		liste_libres.add_child(hbox)


func vider_conteneur(conteneur: Node) -> void:
	for enfant in conteneur.get_children():
		enfant.queue_free()


## La ligne d'or de la taverne, au-dessus des trois colonnes.
##
## Le bandeau est une ligne de l'ÉCRAN, pas une ligne du tableau : rangé dans la première colonne, il la
## faisait déborder et s'écrivait par-dessus le nom de l'équipe sélectionnée. Les trois colonnes
## descendent donc d'autant, par la marge du tableau — aucun décalage à la main.
##
## Construite en code : aucun nœud à tenir dans la scène, et la phrase vient de
## `GameState.get_texte_bourse()` (l'or ET les ressources, la même partout).
func _placer_l_or_en_tete() -> void:
	var tableau := find_child("MainHBox", true, false) as HBoxContainer
	if tableau == null:
		return
	var label := Label.new()
	label.name = "LabelOr"
	label.text = GameState.get_texte_bourse()
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	label.add_theme_font_size_override("font_size", 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Le bandeau ne prend pas la souris : les clics doivent continuer d'aller aux colonnes qu'il surplombe.
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var hauteur := maxf(28.0, label.get_minimum_size().y)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 8.0
	label.offset_bottom = 8.0 + hauteur
	# La marge du haut du tableau est ce qui le fait commencer sous le bandeau — la même pour les trois
	# colonnes, puisqu'elles vivent dans le même tableau.
	var marge := tableau.get_parent() as MarginContainer
	if marge != null:
		marge.add_theme_constant_override("margin_top", int(8.0 + hauteur) + 8)


# --- ACTIONS DES BOUTONS ---

func _on_creer_equipe_pressed() -> void:
	if GameState.equipes.size() >= GameConstants.MAX_EQUIPES:
		return
		
	var nom := input_nom_equipe.text.strip_edges()
	if nom.is_empty():
		nom = Traduction.texte("TAVERNE_EQUIPE_TEXT") + str(GameState.equipes.size() + 1)
	
	equipe_selectionnee = GameState.creer_equipe(nom)
	input_nom_equipe.clear()
	rafraichir_interface()


func _on_renommer_equipe_pressed() -> void:
	if equipe_selectionnee == null:
		return
		
	var nouveau_nom := input_renommer.text.strip_edges()
	if not nouveau_nom.is_empty():
		equipe_selectionnee.nom_equipe = nouveau_nom
		input_renommer.clear()
		rafraichir_interface()


func _on_supprimer_equipe_pressed() -> void:
	# La règle est dans le moteur, et on la redit ici (GameState.raison_de_ne_pas_supprimer) : griser le
	# bouton ne suffit pas — un geste appelé sans passer par l'écran ne se verrait rien refuser.
	var refus := GameState.raison_de_ne_pas_supprimer(equipe_selectionnee)
	if not refus.is_empty():
		_message(refus)
		return

	# 1. On retire tous les membres pour qu'ils redeviennent libres dans GameState
	for perso in equipe_selectionnee.membres.duplicate():
		GameState.retirer_membre(equipe_selectionnee, perso)
		
	# 2. Si c'était l'équipe active, on réinitialise la référence
	if GameState.equipe_active == equipe_selectionnee:
		GameState.equipe_active = null
		
	# 3. On supprime l'équipe de la liste (ou appelle GameState.supprimer_equipe si tu as une méthode dédiée)
	GameState.equipes.erase(equipe_selectionnee)
	
	# 4. On sélectionne la première équipe restante s'il y en a une
	equipe_selectionnee = GameState.equipes[0] if not GameState.equipes.is_empty() else null
	
	input_renommer.clear()
	rafraichir_interface()


func _on_activer_equipe_pressed() -> void:
	if equipe_selectionnee != null:
		GameState.definir_equipe_active(equipe_selectionnee)
		rafraichir_interface()


## Deux boutons ont été retirés de la taverne : « Explorer » et « Rappeler », invisibles dans la scène et
## jamais réaffichés. C'est le HUB qui porte ces deux gestes, et lui seul — « Commencer l'exploration » et
## « Reprendre l'équipe » (voir town_hub.gd), qui appellent `GameState.partir_en_exploration` et
## `GameState.teleporter_equipe`.


## ==============================================================================
## LA RÉORGANISATION (transférer, séparer) — voir GameState, qui en tient la règle
## ==============================================================================

func _message(texte: String) -> void:
	if label_message != null:
		label_message.text = texte


## Le menu des gestes d'un membre vit dans `GestionEquipe`, avec l'écran qui les propose partout ailleurs
## (le donjon, la carte) : la taverne n'en garde que l'ouverture.
## Une flèche d'ordre, dessinée comme celle du camp (voir MenuCamp._bouton_d_ordre) : même largeur, même
## refus de prendre le focus, et la même façon de dire POURQUOI un côté est grisé — une flèche morte sans
## explication laisse le joueur croire à un bug.
func _bouton_d_ordre(
	texte: String, impossible: bool, quand_on_peut: String, quand_on_ne_peut_pas: String
) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.disabled = impossible
	bouton.tooltip_text = quand_on_ne_peut_pas if impossible else quand_on_peut
	return bouton


## Monter ou descendre un membre d'un rang dans son équipe (voir les flèches ▲▼ de
## rafraichir_detail_equipe). On ne touche QU'À l'ordre : ni le lieu, ni le statut, ni la sauvegarde —
## c'est le bouton « Sauvegarder » qui l'écrit (voir _on_sauvegarder_pressed).
func _deplacer_membre(perso: FicheEntite, pas: int) -> void:
	# La règle est celle du moteur : `GameState.deplacer_membre` fait l'échange, avec ses refus, et c'est
	# déjà lui que le camp et la gestion d'équipe appellent.
	if equipe_selectionnee == null or perso == null:
		return
	if not GameState.deplacer_membre(equipe_selectionnee, perso, pas):
		return
	rafraichir_interface()


func _demander_gestion(perso: FicheEntite) -> void:
	if _menu_gestion == null or equipe_selectionnee == null:
		return
	GestionEquipe.remplir_menu(_menu_gestion, equipe_selectionnee, perso)
	_menu_gestion.position = Vector2i(get_viewport().get_mouse_position())
	_menu_gestion.popup()


func _sur_gestion(id: int) -> void:
	if _menu_gestion == null or equipe_selectionnee == null:
		return
	var perso: FicheEntite = _menu_gestion.get_meta("perso", null)
	# La règle est redite par le moteur, dans GestionEquipe.appliquer : le menu ne propose que le
	# possible, mais rien ne se fait sans elle.
	var phrase := GestionEquipe.appliquer(_menu_gestion.get_item_metadata(id), equipe_selectionnee, perso)
	if not phrase.is_empty():
		_message(phrase)
	# Le geste peut avoir emporté l'équipe : son dernier membre vient de partir, et une équipe vide
	# n'existe plus (voir GameState.supprimer_equipe_si_vide). La sélection retombe alors à zéro, sans
	# quoi la colonne des membres afficherait une équipe qui n'est plus dans la liste.
	if not GameState.equipes.has(equipe_selectionnee):
		equipe_selectionnee = null
	rafraichir_interface()

## Le bouton dit ce qu'il a fait : un geste qui écrit la partie sans rien dire laisse le joueur dans le
## doute, et c'est le seul bouton par lequel il peut la garder lui-même.
##
## `sauvegarder_manuellement`, PAS `sauvegarder_partie` : c'est LE GESTE DU JOUEUR, le seul qui écrive
## dans son slot en mode manuel (voir GameState).
##
## L'échec se dit aussi : la fonction rend vrai ou faux, on ne promet donc pas ce qui n'a pas eu lieu.
func _on_sauvegarder_pressed() -> void:
	if not GameState.sauvegarder_manuellement():
		_message(Traduction.texte("TAVERNE_SAUVEGARDER_TEXT_SAUVEGARDE_ECHOUE"))
		return
	var quand: String = GameState.temps.get_texte() if GameState.temps != null else ""
	_message(Traduction.texte("TAVERNE_SAUVEGARDER_TEXT_PARTIE_SAUVEGARDEE") % [
		GameState.slot_actuel,
		"" if quand.is_empty() else " — %s" % quand,
	])

func _on_retour_pressed() -> void:
	#GameState.sauvegarder_partie()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)

# --- GESTION DE LA FICHE PERSONNAGE (POPUP) ---

func ouvrir_fiche_perso(perso: FicheEntite) -> void:
	popup_fiche.ouvrir(perso)


## ==============================================================================
## LA PRÉPARATION DES SORTS (voir ListeDePreparation, partagée avec l'auberge et le camp)
## ==============================================================================

## Tout est construit en code : la scène de la taverne n'a pas à connaître la préparation. Le bouton se
## pose SOUS le tableau des membres (dans la colonne de l'équipe, jamais dans `ListeMembres`, que chaque
## rafraîchissement vide), et la popup est celle des trois écrans.
var popup_preparation: PopupPreparationSorts = null
var btn_preparation: Button = null


func _installer_la_preparation() -> void:
	popup_preparation = preload(
		"res://Scenes/Commun/popup_preparation_sort.tscn"
	).instantiate()
	add_child(popup_preparation)

	if liste_membres == null or liste_membres.get_parent() == null:
		return
	var colonne := liste_membres.get_parent()
	btn_preparation = Button.new()
	btn_preparation.name = "BtnPreparerSorts"
	btn_preparation.text = Traduction.texte("COMMON_PREPARER_LES_SORTS_TEXT")
	btn_preparation.tooltip_text = Traduction.texte("TAVERNE_INSTALLER_LA_PREPARATION_TIP")
	btn_preparation.focus_mode = Control.FOCUS_NONE
	btn_preparation.pressed.connect(_on_preparer_les_sorts)
	colonne.add_child(btn_preparation)
	colonne.move_child(btn_preparation, liste_membres.get_index() + 1)


func _on_preparer_les_sorts() -> void:
	if popup_preparation == null or equipe_selectionnee == null:
		return
	var membres: Array[FicheEntite] = equipe_selectionnee.membres
	if not popup_preparation.ouvrir(membres, equipe_selectionnee.nom_equipe):
		_message(Traduction.texte("AUBERGE_SORTS_TEXT"))
