extends Control
signal _choix_reset_effectue(valide: bool)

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
@onready var btn_reinitialiser: Button = $MarginContainer/MainHBox/ColLibres/BtnReinitialiser
@onready var btn_retour: Button = $MarginContainer/MainHBox/ColLibres/BtnRetour
@onready var confirm_reset: ConfirmationDialog = find_child("ConfirmReinitialiser", true, false)

# --- RÉFÉRENCES DE LA POPUP ---
@onready var popup_fiche: PopupFichePerso = $PopupFichePerso
## L'équipe choisie dans la liste : c'est elle que les gestes visent (transférer, renommer, déplacer).
var equipe_selectionnee: PartyData = null
## ⭐ Le message du dernier geste (un transfert, un refus) : la Gestion d'équipe n'avait aucun
## journal, et un bouton qui ne dit rien laisse croire qu'il n'a pas marché.
var label_message: Label = null
## ⭐⭐⭐ LES GESTES SUR UN MEMBRE, DANS UN SEUL MENU — il vit dans `GestionEquipe` (Scenes/Commun),
## avec l'écran qui les propose partout : la taverne, le donjon et la carte partagent ainsi le même
## menu, et il n'y a qu'un seul endroit où le lire. Voir GestionEquipe.GESTE_TRANSFERER.
var _menu_gestion: PopupMenu = null
## ⭐⭐⭐ LE JOURNAL DES QUÊTES, INSTALLÉ PAR L'ÉCRAN (demande de l'auteur : « un bouton au niveau de la
## guilde/taverne ») : la taverne est l'écran de la guilde, et ce qui est arrivé à ses équipes se relit ici.
var journal_quetes: JournalDesQuetes = null

func _ready() -> void:
	# ⭐⭐⭐ LE BOUTON « SAUVEGARDER » NE SERT QU'EN MODE MANUEL (demande de l'auteur, 7 déc. 2026 : « le
	# bouton sauvegarder tu peux le rendre invisible (pas le retirer), car avec le système actuel on
	# sauvegarde automatiquement à chaque changement d'écran et chaque début/fin de combat »). En mode
	# hardcore la partie s'écrit toute seule : le bouton est CACHÉ, jamais retiré — il n'y a donc qu'un seul
	# interrupteur à basculer, et c'est le MODE DE LA PARTIE qui le bascule (voir GameConstants.ModeSauvegarde).
	btn_sauvegarder.visible = GameState.sauvegarde_manuelle()

	# Connexion des boutons fixes
	btn_creer_equipe.pressed.connect(_on_creer_equipe_pressed)
	btn_activer.pressed.connect(_on_activer_equipe_pressed)
	btn_renommer.pressed.connect(_on_renommer_equipe_pressed)
	btn_supprimer.pressed.connect(_on_supprimer_equipe_pressed)
	# ⭐⭐⭐ L'OR DE L'ÉQUIPE, EN TÊTE DE LA TAVERNE (demande de l'auteur, 8 déc. 2026 : « On peut le
	# mentionner en tête à la taverne »). ⚠️ C'EST LA SEULE DES ÉCRANS DE VILLE QUI NE LE DISAIT PAS : le
	# hub, l'auberge, le temple et le marché l'ont dans leur en-tête ; la taverne, elle, n'en avait aucun.
	# ⭐ Elle passe par `GameState.get_texte_bourse()` comme les autres — la phrase est donc la même partout,
	# et c'est ce qui permet de la préciser (« Or de l'équipe ») en un seul endroit.
	_placer_l_or_en_tete()
	# ⭐⭐⭐ LA BOURSE D'ÉQUIPE S'OUVRE ICI, ET NULLE PART AILLEURS (demande de l'auteur, 8 déc. 2026 : « le
	# bouton bourse d'équipe est accessible même sur la carte. Il ne doit être accessible qu'à la taverne ! »).
	# ⚠️ C'EST L'ÉCRAN QUI LE DIT, ET LUI SEUL PEUT LE DIRE : la fiche s'ouvre de partout — hub, carte,
	# donjon, camp — et la règle de GameState (« le lieu offre une auberge ET l'équipe y est ») ne suffisait
	# pas, parce que sur la CARTE l'équipe qui vient de quitter la ville y est encore, et son site aussi.
	# La taverne est le lieu où l'on gère la réserve commune : son popup l'autorise, les autres non.
	popup_fiche.bourse_autorisee = true
	btn_sauvegarder.pressed.connect(_on_sauvegarder_pressed)
	btn_reinitialiser.pressed.connect(_on_reinitialiser_pressed)
	btn_retour.pressed.connect(_on_retour_pressed)

	# ⭐⭐⭐ LE BOUTON DU JOURNAL, POSÉ À CÔTÉ DE « SAUVEGARDER » (voir JournalDesQuetes.poser_le_bouton) :
	# l'écran et son bouton se construisent d'un coup, et la taverne n'a rien d'autre à en savoir.
	# ⚠️ « Sauvegarder » est CACHÉ en mode hardcore : le journal prend alors sa place tout seul, et rien
	# n'est cassé — un voisin invisible reste un voisin, l'ordre des boutons ne bouge pas.
	journal_quetes = JournalDesQuetes.new()
	add_child(journal_quetes)
	JournalDesQuetes.poser_le_bouton(btn_sauvegarder, journal_quetes.ouvrir)
	popup_fiche.hide()
	# Quand la popup signale un changement, on rafraîchit l'écran derrière
	popup_fiche.fiche_modifiee.connect(rafraichir_interface)

	# ⭐ LE MESSAGE ET LE MENU DES GESTES sont construits dans le code : leur contenu change à chaque
	# geste et à chaque équipe, comme le dialogue de don de la fiche de personnage.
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

	# ⭐⭐⭐ LA PRÉPARATION DES SORTS SE FAIT AUSSI À LA TAVERNE (demande de l'auteur, 9 déc. 2026 :
	# « auberge, taverne (hub) et camp ») : c'est ici qu'on gère l'équipe, donc ici qu'on prépare celle
	# qu'on regarde. ⚠️ AVANT le premier rafraîchissement, pour que la visibilité du bouton soit déjà
	# juste.
	_installer_la_preparation()
	rafraichir_interface()


# --- RAFRAÎCHISSEMENT COMPLET DE L'ÉCRAN ---

func rafraichir_interface() -> void:
	rafraichir_liste_equipes()
	rafraichir_detail_equipe()
	rafraichir_aventuriers_libres()
	# ⭐ Le bouton de préparation ne s'affiche QUE si l'équipe REGARDÉE a quelqu'un à qui proposer la
	# préparation (voir ListeDePreparation.a_preparer_quelqu_un).
	if btn_preparation != null:
		# ⚠️ Deux temps plutôt qu'un ternaire : un `[] if … else membres` rend un Array NON TYPÉ, que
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
	input_nom_equipe.placeholder_text = "Maximum atteint (" + str(GameConstants.MAX_EQUIPES) + ")" if limite_atteinte else "Nom de l'équipe..."
	
	for eq in GameState.equipes:
		var btn := Button.new()
		var tag_statut: String = ""
		
		match eq.statut:
			PartyData.Status.ACTIVE:
				tag_statut = " [ACTIVE]"
			PartyData.Status.AUBERGE:
				tag_statut = " [Auberge]"
			PartyData.Status.EXPLORATION:
				# ⭐ OÙ elle est, pas ce qu'elle a dans `map` : c'est un chemin de ressource depuis que
				# le donjon y écrit son étage (« res://Resources/Levels/… », illisible).
				tag_statut = " [Sur le terrain : %s]" % GameState.get_texte_endroit(eq)
				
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
		label_equipe_sel.text = "Aucune équipe sélectionnée"
		btn_activer.disabled = true
		input_renommer.editable = false
		btn_renommer.disabled = true
		btn_supprimer.disabled = true
		btn_supprimer.tooltip_text = ""
		return
		
	label_equipe_sel.text = "Équipe : " + equipe_selectionnee.nom_equipe
	
	var est_en_explo := (equipe_selectionnee.statut == PartyData.Status.EXPLORATION)
	var a_des_membres := not equipe_selectionnee.membres.is_empty()
	
	btn_activer.disabled = est_en_explo or not a_des_membres or (equipe_selectionnee == GameState.equipe_active)
	
	# On autorise le renommage à tout moment, mais la suppression uniquement hors exploration
	input_renommer.editable = true
	btn_renommer.disabled = false
	# ⭐⭐ LA SUPPRESSION SE JUGE AU LIEU, PAS AU STATUT (voir GameState.raison_de_ne_pas_supprimer) :
	# dissoudre une équipe renvoie ses membres à la guilde, donc EN VILLE — la supprimer depuis un donjon
	# faisait rentrer tout le monde d'un coup (défaut signalé par l'auteur). Un bouton grisé ne dit pas
	# pourquoi : la raison est au survol, et le gestionnaire la vérifie de nouveau avant d'agir.
	var refus_suppression := GameState.raison_de_ne_pas_supprimer(equipe_selectionnee)
	btn_supprimer.disabled = not refus_suppression.is_empty()
	btn_supprimer.tooltip_text = refus_suppression
	
	# ⭐ LE TABLEAU DES MEMBRES (voir TableauPersonnages, partagé avec l'auberge et le temple) : une
	# ligne d'en-tête, puis une ligne par membre aux colonnes du SYSTÈME de la partie. C'est ici
	# qu'on a la place de tout montrer — attaque, dégâts, CA et PV, ou les dérivées et les deux
	# réserves du d100.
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
			# ⭐ La même INFO-BULLE qu'à l'auberge (TableauPersonnages.resume : les colonnes, les
			# réserves, le palier de fatigue), puis le geste que ce bouton fait.
			btn_perso.tooltip_text = "%s\nOuvrir la fiche de %s" % [TableauPersonnages.resume(perso), perso.nom]
			btn_perso.pressed.connect(func(): ouvrir_fiche_perso(perso))

		# ⭐⭐⭐ LES GESTES SUR UN MEMBRE — c'est ici que se fait la RÉORGANISATION DES ÉQUIPES (demande de
		# l'auteur : « on doit pouvoir aussi bien séparer des membres qu'en récupérer »). Tout passe par
		# le moteur, qui vérifie la règle du même endroit (GameState.raison_de_ne_pas_rejoindre) : on ne
		# fait pas voyager un héros par la Gestion d'équipe.
		#
		# ⚠️ LE BOUTON EST LÀ POUR TOUTE ÉQUIPE, y compris une équipe GARÉE SUR LE TERRAIN (défaut
		# signalé par l'auteur : « je n'ai aucun bouton pour gérer l'équipe en exploration, et donc je ne
		# peux gérer le regroupement des deux équipes »). C'étaient les boutons qui se cachaient pour les
		# équipes en exploration ; c'est le MENU qui décide maintenant, geste par geste, et il dit
		# pourquoi : « Transférer » vers une équipe du même endroit, « Séparer » ici même, « Retirer »
		# seulement depuis l'auberge.
		#
		# ⚠️ UN SEUL BOUTON, ET C'EST VOULU : la ligne est étroite (le tableau des membres la remplit
		# déjà), et trois boutons s'y écrasaient — « Retirer » ne s'affichait plus du tout.
		# ⭐⭐⭐ LES FLÈCHES D'ORDRE (demande de l'auteur : « tu peux aussi me rajouter les flèches haut/bas sur
		# les équipes pour gérer l'ordre des membres à la taverne ? »). ⚠️ L'ORDRE DES MEMBRES N'EST PAS UN
		# DÉTAIL D'AFFICHAGE : c'est celui de la marche, et celui des fiches qu'on feuillette avec les ◀ ▶
		# (voir PopupFichePerso._fiche_voisine). Elles se posent AVANT « Gérer… », qui reste le dernier mot
		# de la ligne.
		#
		# ⚠️⚠️ PAS DE COLONNE DE RANG ICI, contrairement à la Gestion d'équipe : `TableauPersonnages` remplit
		# la ligne à partir de l'indice 0, et ce fichier lit `get_child(0)` pour le bouton du nom — glisser un
		# libellé devant casserait les deux (l'ordre se lit dans les lignes elles-mêmes).
		var rang := equipe_selectionnee.membres.find(perso)
		var dernier := equipe_selectionnee.membres.size() - 1
		var btn_haut := _bouton_d_ordre(
			"▲", rang <= 0,
			"Monter %s d'un rang" % perso.nom,
			"%s est déjà en tête de l'équipe" % perso.nom
		)
		btn_haut.pressed.connect(_deplacer_membre.bind(perso, -1))
		ligne.add_child(btn_haut)

		var btn_bas := _bouton_d_ordre(
			"▼", rang < 0 or rang >= dernier,
			"Descendre %s d'un rang" % perso.nom,
			"%s est déjà en dernier" % perso.nom
		)
		btn_bas.pressed.connect(_deplacer_membre.bind(perso, 1))
		ligne.add_child(btn_bas)

		var btn_gerer := Button.new()
		btn_gerer.text = "Gérer…"
		btn_gerer.tooltip_text = "Transférer %s vers une équipe du même endroit, le séparer, ou le remettre à la guilde." % perso.nom
		btn_gerer.pressed.connect(_demander_gestion.bind(perso))
		ligne.add_child(btn_gerer)

		liste_membres.add_child(ligne)


func rafraichir_aventuriers_libres() -> void:
	vider_conteneur(liste_libres)
	
	var libres := GameState.get_personnages_disponibles()

	for perso in libres:
		var hbox := HBoxContainer.new()

		var btn_perso := Button.new()
		# ⚠️ La colonne des libres est ÉTROITE (280 px, voir la scène) : elle ne peut pas recevoir le
		# tableau des membres. On y garde donc la forme courte, avec la MÊME classe et le même niveau
		# en abrégé (« Guerrier1 · Gue N1 »).
		btn_perso.text = "%s · %s" % [perso.nom, perso.get_classe_et_niveau()]
		btn_perso.flat = true
		btn_perso.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# ⚠️⚠️ CES DEUX LIGNES SONT LE CORRECTIF D'UN DÉBORDEMENT, et c'est la taille MINIMUM d'un Button qui
		# en était la cause : sans elles, il réclame TOUTE LA LARGEUR DE SON TEXTE. Mesuré sur un nom long :
		# la ligne demandait 396 px — et 558 px pour un nom très long — dans une colonne de 280 px, si bien
		# que la colonne s'élargissait et que les « + Ajouter » sortaient de l'écran. Défaut signalé par
		# l'auteur : « quand on débute, la première fois qu'on entre dans la taverne les boutons ajouter à
		# côté des personnages sortent légèrement de l'écran en fonction des personnages libres ».
		# ⭐ C'est `text_overrun_behavior` qui RETIRE cette largeur minimum (mesuré : 396 → 218 px) ; `clip_text`
		# ne fait que couper le dessin. Les deux ensemble, donc : la ligne tient, et la coupe se voit.
		# ⭐ Et le nom entier reste lisible dans l'infobulle, juste en dessous.
		btn_perso.clip_text = true
		btn_perso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn_perso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_perso.tooltip_text = "Ouvrir la fiche de %s" % perso.nom
		btn_perso.pressed.connect(func(): ouvrir_fiche_perso(perso))
		hbox.add_child(btn_perso)

		# ⭐⭐ UN PERSONNAGE SANS ÉQUIPE EST À LA GUILDE (voir GameState.personnage_est_a_l_auberge) : il
		# ne peut donc rejoindre qu'une équipe qui y est. C'est la même règle que pour un transfert, et
		# c'est elle qui empêche d'envoyer une recrue fraîche au fond d'un donjon en deux clics.
		var refus := GameState.raison_de_ne_pas_rejoindre(perso, equipe_selectionnee)
		var btn_ajouter := Button.new()
		btn_ajouter.text = "+ Ajouter"
		btn_ajouter.disabled = not refus.is_empty()
		btn_ajouter.tooltip_text = "" if refus.is_empty() else refus
		btn_ajouter.pressed.connect(func():
			if GameState.transferer_membre(perso, equipe_selectionnee):
				_message("%s rejoint %s." % [perso.nom, equipe_selectionnee.nom_equipe])
			rafraichir_interface()
		)
		hbox.add_child(btn_ajouter)
		
		liste_libres.add_child(hbox)


func vider_conteneur(conteneur: Node) -> void:
	for enfant in conteneur.get_children():
		enfant.queue_free()


## ⭐⭐⭐ LA LIGNE D'OR DE LA TAVERNE, AU-DESSUS DES TROIS COLONNES.
##
## ⚠️⚠️ ELLE ÉTAIT « EN TÊTE DE LA COLONNE DES ÉQUIPES », ET C'ÉTAIT UNE FAUTE DE MISE EN PAGE (défaut
## signalé par l'auteur : « l'écriture avec le nom de l'équipe et les ressources se chevauchent »). Le bandeau
## n'est pas une ligne du tableau, c'est une ligne de l'ÉCRAN : rangé dans la première colonne, il la faisait
## déborder et s'écrivait par-dessus le nom de l'équipe sélectionnée, dans la colonne du milieu.
## Il vit donc à sa place — au-dessus de tout — et les trois colonnes descendent d'autant, par la marge du
## tableau : un seul réglage à lire, et aucune colonne décalée à la main.
##
## ⚠️ Construite en code, comme le reste de cet écran : il n'y a pas de nœud à tenir dans la scène, et la
## phrase vient de `GameState.get_texte_bourse()` (l'or ET les ressources, la même partout).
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
	# ⚠️ Le bandeau ne prend pas la souris : il est posé au-dessus de la scène, et les clics doivent
	# continuer d'aller aux colonnes qu'il surplombe.
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var hauteur := maxf(28.0, label.get_minimum_size().y)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 8.0
	label.offset_bottom = 8.0 + hauteur
	# ⭐ LA MARGE DU HAUT DU TABLEAU EST CE QUI LE FAIT COMMENCER SOUS LE BANDEAU — la même pour les trois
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
		nom = "Équipe " + str(GameState.equipes.size() + 1)
	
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
	# ⭐⭐ LA RÈGLE EST DANS LE MOTEUR, ET ON LA REDIT ICI (GameState.raison_de_ne_pas_supprimer) : griser
	# le bouton ne suffit pas — un geste appelé sans passer par l'écran ne se verrait rien refuser, et
	# c'est exactement ce qui laissait dissoudre une équipe restée dehors (« ce qui a renvoyé tout le monde
	# en ville », l'auteur).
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


## ⚠️⚠️ DEUX BOUTONS ONT ÉTÉ RETIRÉS DE LA TAVERNE (10 déc. 2026, autorisé par l'auteur : « d'anciens boutons
## qui peuvent être nettoyés ») : « Explorer » et « Rappeler ». ⚠️ Ils étaient INVISIBLES dans la scène
## (`visible = false`) et jamais réaffichés — le script ne faisait que les griser — donc leurs gestionnaires
## étaient branchés pour rien, et personne ne pouvait les atteindre. C'est le HUB qui porte ces deux gestes,
## et lui seul : « Commencer l'exploration » et « Reprendre l'équipe » (voir town_hub.gd). Les RÈGLES, elles,
## n'ont pas bougé d'un pouce — `GameState.partir_en_exploration` et `GameState.teleporter_equipe` sont
## toujours là, et c'est le hub qui les appelle.


## ==============================================================================
## LA RÉORGANISATION (transférer, séparer) — voir GameState, qui en tient la règle
## ==============================================================================

func _message(texte: String) -> void:
	if label_message != null:
		label_message.text = texte


## ⭐⭐⭐ LE MENU DES GESTES D'UN MEMBRE — et il vit maintenant dans `GestionEquipe`, avec l'écran qui
## les propose partout ailleurs (le donjon, la carte). La taverne n'en garde que l'ouverture : une
## seconde copie du menu finissait toujours par diverger de la première.
## ⭐⭐ UNE FLÈCHE D'ORDRE, DESSINÉE COMME CELLE DE LA GESTION D'ÉQUIPE (voir GestionEquipe._bouton_d_ordre) :
## même largeur, même refus de prendre le focus, et surtout la même façon de dire POURQUOI un côté est grisé.
## ⚠️ C'est la règle déjà écrite dans ce fichier pour le bouton « Supprimer » : « un bouton grisé ne dit pas
## pourquoi : la raison est au survol ». Une flèche morte sans explication laisse le joueur croire à un bug.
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


## ⭐⭐⭐ MONTER OU DESCENDRE UN MEMBRE D'UN RANG DANS SON ÉQUIPE (voir les flèches ▲▼ de
## rafraichir_detail_equipe). ⚠️ On ne touche QU'À l'ordre : ni le lieu, ni le statut, ni la sauvegarde —
## la taverne a son bouton « Sauvegarder » pour cela (voir _on_sauvegarder_pressed), et c'est la convention
## de cet écran (aucun autre geste de membre n'écrit une sauvegarde ici).
func _deplacer_membre(perso: FicheEntite, pas: int) -> void:
	# ⭐⭐ LA RÈGLE EST CELLE DU MOTEUR (nettoyage du 10 déc. 2026) : l'échange était réécrit ici à la main
	# (`remove_at` + `insert`) alors que `GameState.deplacer_membre` fait exactement cela — avec ses refus,
	# et c'est déjà lui que le camp et la gestion d'équipe appellent. Une règle, un seul endroit.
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
	# ⚠️ La règle est redite par le moteur, dans GestionEquipe.appliquer : le menu ne propose que le
	# possible, mais rien ne se fait sans elle.
	var phrase := GestionEquipe.appliquer(_menu_gestion.get_item_metadata(id), equipe_selectionnee, perso)
	if not phrase.is_empty():
		_message(phrase)
	# ⭐⭐⭐ LE GESTE PEUT AVOIR EMPORTÉ L'ÉQUIPE : son dernier membre vient de partir, et une équipe vide
	# n'existe plus (voir GameState.supprimer_equipe_si_vide). La sélection retombe alors à zéro —
	# sans quoi la colonne des membres afficherait une équipe qui n'est plus dans la liste.
	if not GameState.equipes.has(equipe_selectionnee):
		equipe_selectionnee = null
	rafraichir_interface()

## ⭐⭐⭐ ET LE BOUTON DIT CE QU'IL A FAIT — demande de l'auteur, 7 déc. 2026 : « peux-tu ajouter un message
## comme quoi la partie a bien été sauvegardée quand on clique sur le bouton de la taverne ? ». Un geste qui
## écrit la partie sans rien dire laisse le joueur dans le doute : c'est le seul bouton par lequel il peut la
## garder lui-même, il doit savoir que c'est fait.
##
## ⚠️⚠️ `sauvegarder_manuellement`, PAS `sauvegarder_partie` : c'est LE GESTE DU JOUEUR, le seul qui écrive
## dans son slot en mode manuel (voir GameState). Les deux portent le même nom trompeur de « sauvegarde » ;
## celui-ci est le seul du côté du joueur.
##
## ⭐ ET L'ÉCHEC SE DIT AUSSI : la fonction rend vrai ou faux, donc on ne promet pas ce qui n'a pas eu lieu —
## un dossier refusé laisserait sinon le joueur repartir tranquille, sa partie perdue.
func _on_sauvegarder_pressed() -> void:
	if not GameState.sauvegarder_manuellement():
		_message("⚠️ La sauvegarde a échoué — rien n'a été écrit.")
		return
	var quand: String = GameState.temps.get_texte() if GameState.temps != null else ""
	_message("Partie sauvegardée dans le slot %d%s." % [
		GameState.slot_actuel,
		"" if quand.is_empty() else " — %s" % quand,
	])

func _on_reinitialiser_pressed() -> void:
	if confirm_reset == null:
		return
	confirm_reset.always_on_top = true
	confirm_reset.title = "Réinitialiser la partie"
	confirm_reset.dialog_text = "Voulez-vous vraiment restaurer la partie à son état par défaut ?\nTous les groupes et personnages créés seront supprimés\nCette action est irréversible."
	# ⭐⭐ LES DEUX ISSUES, BRANCHÉES UNE SEULE FOIS (défaut corrigé le 10 déc. 2026). ⚠️ Avant, c'était un
	# LAMBDA NEUF à chaque ouverture, en ONE_SHOT : seul celui qui se déclenche se débranche, donc ANNULER
	# laissait le lambda de `confirmed` en place — et valider à la deuxième ouverture réveillait DEUX fois
	# l'`await` ci-dessous (deux réinitialisations enchaînées). Les gestionnaires sont désormais des
	# MÉTHODES NOMMÉES : elles se comparent, donc on peut vérifier qu'elles ne sont pas déjà branchées.
	if not confirm_reset.confirmed.is_connected(_on_reset_confirme):
		confirm_reset.confirmed.connect(_on_reset_confirme, CONNECT_ONE_SHOT)
	if not confirm_reset.canceled.is_connected(_on_reset_annule):
		confirm_reset.canceled.connect(_on_reset_annule, CONNECT_ONE_SHOT)
	confirm_reset.popup_centered()
	## Le script se met en pause ici exactement comme un MsgBox(..., vbYesNo) en VBA !
	var est_confirme: bool = await _choix_reset_effectue
	if not est_confirme:
		return # Le joueur a cliqué sur Annuler ou fermé la croix
	## --- Suite exécutée UNIQUEMENT si OK ---
	equipe_selectionnee = null
	GameState.guilde_personnages.clear()
	GameState.equipes.clear()
	GameState.equipe_active = null
	GameState.gold = GameConstants.OR_DEPART
	# ⭐⭐⭐ LES RESSOURCES AUSSI (défaut corrigé le 10 déc. 2026) : la fonction remettait l'or et les équipes,
	# mais LAISSAIT le camp, le bricolage et les composantes là où ils en étaient — « réinitialiser » ne
	# réinitialisait donc pas tout, et une partie neuve héritait des réserves de la précédente. C'est
	# `reinitialiser_les_ressources()` qui le fait (la même que `GameState.reinitialiser_partie` appelle).
	GameState.reinitialiser_les_ressources()
	GameState.inventaire_guilde = []
	GameState.coffres_ouverts = []
	GameState.boss_vaincus = []
	GameState.cases_explorees = []
	GameState.pieges_declenches = []
	GameState.cases_revelees = []
	GameState.pieges_desamorces = []
	GameState.serrures_ouvertes = []
	GameState.charger_guilde_initiale()
	rafraichir_interface()


## Les deux issues de la question de réinitialisation : elles ne font qu'ANNONCER le choix, que
## `_on_reinitialiser_pressed` attend (`_choix_reset_effectue`).
## ⚠️ Elles sont NOMMÉES plutôt qu'écrites en lambda pour une raison précise : deux lambdas ne se comparent
## pas, donc on ne peut pas savoir si elles sont déjà branchées — c'est ce qui laissait une connexion
## derrière une annulation (voir le commentaire de `_on_reinitialiser_pressed`).
func _on_reset_confirme() -> void:
	_choix_reset_effectue.emit(true)


func _on_reset_annule() -> void:
	_choix_reset_effectue.emit(false)


func _on_retour_pressed() -> void:
	#GameState.sauvegarder_partie()
	get_tree().change_scene_to_file(GameConstants.TOWN_HUB)

# --- GESTION DE LA FICHE PERSONNAGE (POPUP) ---

func ouvrir_fiche_perso(perso: FicheEntite) -> void:
	popup_fiche.ouvrir(perso)


## ==============================================================================
## LA PRÉPARATION DES SORTS (voir ListeDePreparation, partagée avec l'auberge et le camp)
## ==============================================================================

## ⚠️ TOUT EST CONSTRUIT EN CODE : la scène de la taverne n'a pas à connaître la préparation. Le bouton
## se pose SOUS le tableau des membres (dans la colonne de l'équipe, jamais dans `ListeMembres`, que
## chaque rafraîchissement vide), et la popup est celle des trois écrans.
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
	btn_preparation.text = "Préparer les sorts…"
	btn_preparation.tooltip_text = "Préparer les sorts de cette équipe pour la sortie."
	btn_preparation.focus_mode = Control.FOCUS_NONE
	btn_preparation.pressed.connect(_on_preparer_les_sorts)
	colonne.add_child(btn_preparation)
	colonne.move_child(btn_preparation, liste_membres.get_index() + 1)


func _on_preparer_les_sorts() -> void:
	if popup_preparation == null or equipe_selectionnee == null:
		return
	var membres: Array[FicheEntite] = equipe_selectionnee.membres
	if not popup_preparation.ouvrir(membres, equipe_selectionnee.nom_equipe):
		_message("Personne n'a de sorts à préparer dans cette équipe.")
