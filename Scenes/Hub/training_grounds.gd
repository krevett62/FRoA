extends Control

## Centre d'entraînement : ENGAGER un nouvel aventurier et ENTRAÎNER (monter de niveau) ceux de la guilde.
##
## Toute la logique vient du moteur : CreationPersonnage (règles de création et d'entraînement),
## DefinitionsPersonnage (catalogue des classes et des races), FicheEntite (application des tables de classe).
## Cet écran ne fait que présenter et appeler — aucune règle de jeu n'est écrite ici.
##
## Il n'est pas le lieu de la règle de montée : c'est ConfigurationPartie.mode_montee qui la porte (IMMEDIATE /
## REPOS / ENTRAINEMENT), et l'écran ne fait que l'appliquer — le bouton « Entraîner » n'a de sens qu'en mode
## ENTRAINEMENT.

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)

## --- RÉFÉRENCES UI : CRÉATION (déjà dans la scène) ---
@onready var label_titre: Label = find_child("LabelTitre", true, false)
@onready var label_places: Label = find_child("LabelPlaces", true, false)
@onready var input_nom: LineEdit = find_child("InputNom", true, false)
@onready var option_race: OptionButton = find_child("OptionRace", true, false)
@onready var option_classe: OptionButton = find_child("OptionClasse", true, false)
@onready var label_desc_classe: Label = find_child("LabelDescClasse", true, false)
@onready var btn_relancer: Button = find_child("BtnRelancer", true, false)
@onready var label_points_bonus: Label = find_child("LabelPointsBonus", true, false)
@onready var grid_stats: GridContainer = find_child("GridStats", true, false)
@onready var btn_valider: Button = find_child("BtnValider", true, false)
@onready var btn_retour: Button = find_child("BtnRetour", true, false)
@onready var label_raison_recruter: Label = find_child("LabelRaisonRecruter", true, false)
@onready var corps: HBoxContainer = find_child("Corps", true, false)

## --- RÉFÉRENCES UI : ENTRAÎNEMENT (construites dans le code) ---
var liste_guilde: VBoxContainer
var label_detail_guilde: Label
var btn_entrainer: Button
var label_message: Label

## --- RÉFÉRENCES UI : LE PASSÉ (construites dans le code, voir _construire_le_selecteur_de_background) ---
## Elles restent nulles quand le jeu n'a aucun background (le d100) : l'écran est alors celui d'avant.
var label_background: Label
var option_background: OptionButton
var label_desc_background: Label

## --- DONNÉES DE CRÉATION ---
## Tirage de départ (sans les modificateurs raciaux : ils sont appliqués à la création)
var stats_tirage: Dictionary = {}
## Valeurs affichées et réparties par le joueur (tirage + points bonus)
var stats_actuelles: Dictionary = {}
var points_bonus_restants: int = 0
var labels_valeurs_stats: Dictionary = {}
var boutons_moins: Dictionary = {}
var boutons_plus: Dictionary = {}

## Aventurier sélectionné pour l'entraînement
var perso_selectionne: FicheEntite = null
## Le sélecteur de compétences, construit au PREMIER besoin : tant qu'un personnage n'a ni points
## à répartir (3e) ni compétences à choisir (4e/5e), il n'y a rien à ouvrir et la fenêtre
## n'existe pas.
var _selecteur_competences: SelecteurCompetences = null


func _ready() -> void:
	# La musique de la ville continue depuis le hub (même site, même flux : voir `Son.musique_du_site_actuel`).
	Son.musique_du_site_actuel()
	if label_titre != null:
		label_titre.text = Traduction.texte("COMMON_CENTRE_D_ENTRAINEMENT_TEXT")
	_appliquer_marges()
	_initialiser_selecteurs()
	_construire_grille_stats()
	_construire_panneau_guilde()
	_tirer_nouvelles_stats()
	_connecter_signaux()
	_rafraichir_guilde()


func _appliquer_marges() -> void:
	var marge := find_child("MarginContainer", true, false)
	if marge == null:
		return
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 24)


## ==============================================================================
## SÉLECTEURS ET GRILLE DE CARACTÉRISTIQUES
## ==============================================================================

func _initialiser_selecteurs() -> void:
	if option_race != null:
		option_race.clear()
		for def_race in CreationPersonnage.get_races_jouables():
			option_race.add_item(def_race.nom, def_race.id)

	if option_classe != null:
		option_classe.clear()
		for def_classe in CreationPersonnage.get_classes_jouables():
			option_classe.add_item(def_classe.nom, def_classe.id)

	_construire_le_selecteur_de_background()


## Le passé du personnage, construit ici et non dans la scène : la scène est celle de l'auteur, y ajouter un
## troisième sélecteur l'aurait modifiée pour tout le monde, y compris pour un jeu sans backgrounds. Les trois
## nœuds sont posés entre « OptionClasse » et « LabelDescClasse », et aucun n'est créé quand la liste est vide.
##
## Le métier du joueur est une CHAÎNE (voir FicheEntite.background), alors qu'OptionButton ne porte que des
## identifiants ENTIERS : l'identifiant du passé voyage dans la MÉTADONNÉE de l'article (`set_item_metadata`),
## relue par `_background_choisi()`. Ni l'index (il change avec le tri) ni le libellé (deux passés peuvent porter
## le même nom) ne comptent.
func _construire_le_selecteur_de_background() -> void:
	if option_classe == null:
		return
	var jouables := CreationPersonnage.get_backgrounds_jouables()
	if jouables.is_empty():
		return
	var colonne := option_classe.get_parent()
	if colonne == null:
		return

	label_background = Label.new()
	label_background.text = Traduction.texte("ENTRAINEMENT_SELECTEUR_DE_BACKGROUND_TEXT")

	option_background = OptionButton.new()
	for def_background in jouables:
		option_background.add_item(def_background.nom)
		option_background.set_item_metadata(option_background.item_count - 1, def_background.id)
	option_background.item_selected.connect(func(_index: int): _afficher_infos_background())

	label_desc_background = Label.new()
	label_desc_background.custom_minimum_size = Vector2(480, 0)
	label_desc_background.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_desc_background.add_theme_color_override("font_color", COULEUR_INFO)

	# On insère après la classe, dans cet ordre, en décalant la place à chaque fois : `move_child` sur le même
	# index inverserait les trois (le dernier posé passerait devant).
	var place := option_classe.get_index() + 1
	for nœud: Control in [label_background, option_background, label_desc_background]:
		colonne.add_child(nœud)
		colonne.move_child(nœud, place)
		place += 1


## L'identifiant du passé choisi, ou "" quand l'écran n'en propose aucun — la valeur que `creer` reçoit.
func _background_choisi() -> String:
	if option_background == null or option_background.selected < 0:
		return ""
	return str(option_background.get_item_metadata(option_background.selected))


func _construire_grille_stats() -> void:
	if grid_stats == null:
		return
	grid_stats.columns = 4

	for i in range(CreationPersonnage.get_stats_cles().size()):
		var cle: String = CreationPersonnage.get_stats_cles()[i]

		var lbl_nom := Label.new()
		lbl_nom.text = CreationPersonnage.get_stats_noms()[i]
		lbl_nom.custom_minimum_size = Vector2(130, 0)
		# Le nom absorbe la largeur en trop : la grille est plus étroite que sa colonne, et ce qui reste doit
		# aller au TEXTE (qui se lit à gauche), jamais aux boutons — sans quoi « − » et « + » s'étirent en
		# rectangles et la ligne perd son dessin d'origine.
		lbl_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_stats.add_child(lbl_nom)

		var btn_moins := Button.new()
		btn_moins.text = "-"
		btn_moins.custom_minimum_size = Vector2(36, 32)
		# Compacts, jamais étirés : ces deux boutons sont dessinés pour rester carrés. Un bouton qui remplit sa
		# cellule double de largeur dès que la colonne s'élargit.
		btn_moins.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_moins.pressed.connect(_modifier_stat.bind(cle, -1))
		grid_stats.add_child(btn_moins)
		boutons_moins[cle] = btn_moins

		var lbl_val := Label.new()
		lbl_val.text = str(CreationPersonnage.get_base())
		lbl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_val.custom_minimum_size = Vector2(44, 0)
		grid_stats.add_child(lbl_val)
		labels_valeurs_stats[cle] = lbl_val

		var btn_plus := Button.new()
		btn_plus.text = "+"
		btn_plus.custom_minimum_size = Vector2(36, 32)
		btn_plus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_plus.pressed.connect(_modifier_stat.bind(cle, 1))
		grid_stats.add_child(btn_plus)
		boutons_plus[cle] = btn_plus


func _connecter_signaux() -> void:
	if option_race != null:
		option_race.item_selected.connect(func(_idx): _actualiser_ui())
	if option_classe != null:
		option_classe.item_selected.connect(func(_idx): _actualiser_ui())
	# Le passé, lui, ne change ni les caractéristiques ni les classes ouvertes : il n'a donc pas besoin de refaire
	# tout l'écran, seulement sa propre description.
	if btn_relancer != null:
		btn_relancer.pressed.connect(_tirer_nouvelles_stats)
	if btn_valider != null:
		btn_valider.pressed.connect(_on_valider_creation)
	if btn_retour != null:
		btn_retour.pressed.connect(func(): get_tree().change_scene_to_file(GameState.get_ecran_de_retour_d_un_service()))
		btn_retour.text = GameState.get_texte_du_retour_d_un_service()


## ==============================================================================
## TIRAGE ET RÉPARTITION (le tirage vient de CreationPersonnage)
## ==============================================================================

func _tirer_nouvelles_stats() -> void:
	var tirage := CreationPersonnage.rouler_caracteristiques()
	stats_tirage = tirage.base
	stats_actuelles = tirage.stats
	points_bonus_restants = int(tirage.points)
	_actualiser_ui()


func _modifier_stat(cle: String, delta: int) -> void:
	# Le PLAFOND de la création (18 en d20, aucun en d100) ne vaut QUE pour ce geste : plus tard, la
	# montée de niveau ne limite rien.
	var plafond := CreationPersonnage.get_plafond()
	var valeur: int = int(stats_actuelles.get(cle, CreationPersonnage.get_base()))
	if delta > 0 and (points_bonus_restants <= 0 or (plafond > 0 and valeur >= plafond)):
		return
	if delta < 0 and valeur <= int(stats_tirage.get(cle, CreationPersonnage.get_base())):
		return

	stats_actuelles[cle] = valeur + delta
	points_bonus_restants -= delta
	_actualiser_ui()


func _actualiser_ui() -> void:
	if label_points_bonus != null:
		# Ce que la ligne annonce dépend de la MÉTHODE de la partie : le d20 répartit des
		# points, un tirage ou une création sans répartition n'en donne aucun.
		match CreationPersonnage.get_methode():
			GameConstants.MethodeCaracteristiques.REPARTITION:
				label_points_bonus.text = Traduction.texte("ENTRAINEMENT_ACTUALISER_UI_TEXT_REPARTITION") % points_bonus_restants
			GameConstants.MethodeCaracteristiques.TIRAGE:
				label_points_bonus.text = Traduction.texte("ENTRAINEMENT_ACTUALISER_UI_TEXT_TIRAGE") % CreationPersonnage.get_jet()
			_:
				label_points_bonus.text = Traduction.texte("ENTRAINEMENT_ACTUALISER_UI_TEXT_DEFAUT")

	var id_race := _race_choisie()
	var id_classe := option_classe.get_selected_id() if option_classe != null else GameConstants.Classes.ALL

	# Caractéristiques : on affiche la valeur FINALE (tirage + modificateurs de la race ET de
	# la classe choisie), c'est ce que la fiche aura vraiment.
	var finales := CreationPersonnage.get_stats_finales(stats_actuelles, id_race, id_classe)
	for cle in CreationPersonnage.get_stats_cles():
		if not labels_valeurs_stats.has(cle):
			continue
		var valeur: int = int(stats_actuelles.get(cle, CreationPersonnage.get_base()))
		labels_valeurs_stats[cle].text = str(int(finales.get(cle, valeur)))
		boutons_moins[cle].disabled = (valeur <= int(stats_tirage.get(cle, valeur)))
		boutons_plus[cle].disabled = (
			points_bonus_restants <= 0
			or (CreationPersonnage.get_plafond() > 0 and valeur >= CreationPersonnage.get_plafond())
		)

	# Classes : la règle est dans CreationPersonnage.est_classe_ouverte — les restrictions que la RACE écrit dans
	# son fichier, puis les exigences de la CLASSE jugées sur les caractéristiques qu'ELLE donnera. L'écran ne
	# fait que la LIRE : il ne grise jamais autre chose que ce que le moteur refuse.
	var classe_valide := false
	if option_classe != null:
		for i in range(option_classe.item_count):
			var id_candidat := option_classe.get_item_id(i)
			var eligible := CreationPersonnage.est_classe_ouverte(id_race, id_candidat, stats_actuelles)
			option_classe.set_item_disabled(i, not eligible)
			if i == option_classe.selected and eligible:
				classe_valide = true

		if not classe_valide:
			for i in range(option_classe.item_count):
				if not option_classe.is_item_disabled(i):
					option_classe.select(i)
					classe_valide = true
					break

		_afficher_infos_classe(option_classe.get_selected_id())
	_afficher_infos_background()

	var roster_plein := GameState.guilde_personnages.size() >= GameConstants.MAX_CHARACTERS
	# C'est la raison qui commande le bouton, et pas l'inverse : une phrase vide veut dire qu'on peut recruter.
	# Elle s'affiche en rouge au-dessus du bouton, tant qu'il est grisé.
	var raison := _raison_de_ne_pas_recruter(classe_valide, roster_plein)
	if btn_valider != null:
		btn_valider.disabled = not raison.is_empty()
	if label_raison_recruter != null:
		label_raison_recruter.text = raison


func _afficher_infos_background() -> void:
	if label_desc_background == null:
		return
	var def_background := DefinitionsPersonnage.get_background(_background_choisi())
	label_desc_background.text = "" if def_background == null else def_background.description.strip_edges()


func _afficher_infos_classe(id_classe: int) -> void:
	if label_desc_classe == null:
		return

	var id_race := _race_choisie()
	var morceaux := PackedStringArray()

	var mods := CreationPersonnage.get_texte_modificateurs_race(id_race)
	morceaux.append("%s%s" % [
		DefinitionsPersonnage.nom_de_race(id_race),
		" (" + mods + ")" if not mods.is_empty() else ""
	])
	# Le profil que la CLASSE impose (le d100 n'a pas de répartition : c'est lui qui décide).
	var profil := CreationPersonnage.get_texte_modificateurs_classe(id_classe)
	if not profil.is_empty():
		morceaux.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_EMPTY") % profil)
	morceaux.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_PREREQUIS") % CreationPersonnage.get_texte_exigences(id_classe))
	if not DefinitionsPersonnage.peut_embrasser(id_race, id_classe):
		morceaux.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_INTERDIT_RACE"))
	morceaux.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_PROGRESSION") % _texte_mode_montee())
	label_desc_classe.text = "\n".join(morceaux)


func _texte_mode_montee() -> String:
	return GameConstants.get_nom_mode_montee(DefinitionsPersonnage.get_mode_montee())


func _race_choisie() -> GameConstants.Races:
	if option_race == null:
		return GameConstants.Races.HUMAIN
	return option_race.get_selected_id() as GameConstants.Races


func _modificateur_race(cle: String) -> int:
	var def_race := DefinitionsPersonnage.get_race(_race_choisie())
	return def_race.get_modificateur(cle) if def_race != null else 0


func _verifier_limite_roster() -> void:
	if label_places != null:
		label_places.text = Traduction.texte("ENTRAINEMENT_LIMITE_ROSTER_TEXT") % [
			GameState.guilde_personnages.size(), GameConstants.MAX_CHARACTERS
		]


## ==============================================================================
## PANNEAU DE LA GUILDE ET ENTRAÎNEMENT (construit dans le code)
## ==============================================================================

func _construire_panneau_guilde() -> void:
	if corps == null:
		return

	var colonne := VBoxContainer.new()
	colonne.name = "ColonneGuilde"
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("separation", 6)
	corps.add_child(colonne)

	var titre := Label.new()
	titre.text = Traduction.texte("ENTRAINEMENT_PANNEAU_GUILDE_TITLE")
	colonne.add_child(titre)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(340, 260)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(scroll)

	liste_guilde = VBoxContainer.new()
	liste_guilde.name = "ListeGuilde"
	liste_guilde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(liste_guilde)

	label_detail_guilde = Label.new()
	label_detail_guilde.name = "LabelDetailGuilde"
	label_detail_guilde.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_detail_guilde.custom_minimum_size = Vector2(340, 0)
	colonne.add_child(label_detail_guilde)

	btn_entrainer = Button.new()
	btn_entrainer.name = "BtnEntrainer"
	btn_entrainer.text = Traduction.texte("ENTRAINEMENT_PANNEAU_GUILDE_TEXT")
	btn_entrainer.pressed.connect(_on_entrainer_pressed)
	colonne.add_child(btn_entrainer)

	label_message = Label.new()
	label_message.name = "LabelMessage"
	label_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_message.custom_minimum_size = Vector2(340, 0)
	colonne.add_child(label_message)


func _rafraichir_guilde() -> void:
	_verifier_limite_roster()

	if liste_guilde == null:
		return

	for enfant in liste_guilde.get_children():
		liste_guilde.remove_child(enfant)
		enfant.queue_free()

	# La liste des membres est celle de la ville (voir GameState.get_personnages_a_l_auberge) : on n'entraîne que
	# ceux qui SONT LÀ. La CRÉATION, elle, n'est jamais fermée : on peut engager une recrue même l'équipe décimée
	# au fond d'un donjon.
	var roster := GameState.get_personnages_a_l_auberge()
	if roster.is_empty():
		var vide := Label.new()
		# Le vide ne dit pas la même chose selon la cause : guilde vide, ou tout le monde dehors.
		vide.text = Traduction.texte("ENTRAINEMENT_GUILDE_TEXT_EMPTY") \
			if GameState.guilde_personnages.is_empty() \
			else Traduction.texte("ENTRAINEMENT_GUILDE_TEXT_PERSONNE_ENTRAINER")
		vide.modulate = COULEUR_INFO
		liste_guilde.add_child(vide)
		_rafraichir_detail_guilde()
		return

	for perso in roster:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = Traduction.texte("ENTRAINEMENT_GUILDE_TEXT_NIV") % [perso.nom, DefinitionsPersonnage.nom_de_classe(perso.classe), perso.level]
		if perso == perso_selectionne:
			btn.text = "▶ " + btn.text
		btn.pressed.connect(_on_membre_selectionne.bind(perso))
		liste_guilde.add_child(btn)

	_rafraichir_detail_guilde()


func _on_membre_selectionne(perso: FicheEntite) -> void:
	perso_selectionne = perso
	_rafraichir_guilde()


func _rafraichir_detail_guilde() -> void:
	if label_detail_guilde == null:
		return

	if perso_selectionne == null:
		label_detail_guilde.text = Traduction.texte("ENTRAINEMENT_DETAIL_GUILDE_TEXT_SELECTIONNE_AVENTURI")
		if btn_entrainer != null:
			btn_entrainer.disabled = true
			btn_entrainer.tooltip_text = ""
		return

	# La montée ne s'achète ici que si la PARTIE le demande (mode ENTRAINEMENT) : ailleurs elle passe par la
	# fiche — tout de suite (IMMEDIATE) ou après un repos (REPOS).
	var possible := DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT \
		and perso_selectionne.peut_monter_niveau(GameState.gold)
	var etat := Traduction.texte("ENTRAINEMENT_DETAIL_GUILDE_TEXT_PRET_ENTRAINER") if possible else _raison_de_ne_pas_entrainer(perso_selectionne)
	label_detail_guilde.text = Traduction.texte("ENTRAINEMENT_DETAIL_GUILDE_TEXT_OR_PO") % [
		perso_selectionne.get_progression_texte(), GameState.gold, etat
	]

	if btn_entrainer != null:
		btn_entrainer.disabled = not possible
		btn_entrainer.tooltip_text = "" if possible else etat


## Pourquoi ce bouton ne fait rien : D'ABORD la règle de la partie (la montée ne se fait pas ici),
## ensuite ce que le moteur refuse (l'XP, ou l'or du centre d'entraînement).
func _raison_de_ne_pas_entrainer(perso: FicheEntite) -> String:
	if DefinitionsPersonnage.get_mode_montee() != GameConstants.ModeMontee.ENTRAINEMENT:
		return Traduction.texte("ENTRAINEMENT_RAISON_DE_NE_PAS_ENTRAINER_TEXT") % _texte_mode_montee()
	return CreationPersonnage.raison_refus(perso, GameState.gold)


## Pourquoi on ne peut pas recruter — les trois raisons de cet écran, et une phrase VIDE veut dire qu'on peut
## (même idiome que _raison_de_ne_pas_entrainer).
##
## L'ORDRE COMPTE : les deux empêchements d'abord — la guilde pleine, qui ne dépend pas du personnage, puis la
## classe qu'aucune de ses exigences n'ouvre — et le geste qui reste à faire en dernier (les points à répartir).
func _raison_de_ne_pas_recruter(classe_valide: bool, roster_plein: bool) -> String:
	if roster_plein:
		return Traduction.texte("ENTRAINEMENT_RAISON_DE_NE_PAS_RECRUTER_TEXT_ROSTER_PLEIN") % GameConstants.MAX_CHARACTERS

	if not classe_valide:
		if option_classe == null:
			return Traduction.texte("ENTRAINEMENT_RAISON_DE_NE_PAS_RECRUTER_TEXT")
		var id_classe := option_classe.get_selected_id() as GameConstants.Classes
		# L'écran ne calcule rien, il cite : le manque vient du moteur (« il faut Intelligence 13, actuel 9 »),
		# qui juge la classe sur les caractéristiques qu'ELLE donnera.
		return Traduction.texte("ENTRAINEMENT_RAISON_DE_NE_PAS_RECRUTER_TEXT_2") % [
			DefinitionsPersonnage.nom_de_classe(id_classe),
			CreationPersonnage.get_manque_classe(
				id_classe, CreationPersonnage.get_stats_finales(stats_actuelles, _race_choisie(), id_classe)
			)
		]

	if points_bonus_restants > 0:
		return Traduction.texte("ENTRAINEMENT_RAISON_DE_NE_PAS_RECRUTER_TEXT_POINTS_BONUS_RESTANTS") % points_bonus_restants

	return ""


func _on_entrainer_pressed() -> void:
	if perso_selectionne == null:
		return

	var resultat := CreationPersonnage.entrainer(perso_selectionne, GameState.gold)
	if not resultat.succes:
		_ecrire_message(resultat.message, false)
		_rafraichir_guilde()
		return

	var cout := int(resultat.cout)
	if cout > 0:
		GameState.gold = maxi(0, GameState.gold - cout)

	var logs: Array = resultat.logs
	_ecrire_message("%s %s" % [resultat.message, "  ".join(logs)], true)
	# La montée achetée au centre d'entraînement a le même son que celle de l'XP (configuration du jeu, voir
	# `ConfigurationPartie.son_montee_niveau`). Sans donnée, rien n'est joué.
	Son.jouer_son(ConfigurationPartie.get_active().son_montee_niveau)
	GameState.sauvegarder_partie()
	_rafraichir_guilde()
	# En 3e, chaque niveau apporte des points de compétence : c'est la montée qui les ouvre. En 4e et 5e les
	# compétences se choisissent une fois pour toutes, _proposer_competences ne fera donc rien.
	_proposer_competences(perso_selectionne, Traduction.texte("ENTRAINEMENT_ENTRAINER_TEXT"))


## Ouvre le sélecteur de compétences si le personnage a quelque chose à y faire : des points à répartir (3e) ou
## des compétences à choisir (4e/5e). Un personnage à jour ne voit rien s'ouvrir.
func _proposer_competences(perso: FicheEntite, titre: String) -> void:
	if perso == null:
		return
	if perso.get_points_competences_disponibles() <= 0 and perso.get_competences_maitrisables_restantes() <= 0:
		return
	if _selecteur_competences == null:
		_selecteur_competences = SelecteurCompetences.new()
		add_child(_selecteur_competences)
	_selecteur_competences.ouvrir(perso, titre)


## ==============================================================================
## CRÉATION (toute la règle est dans CreationPersonnage)
## ==============================================================================

func _on_valider_creation() -> void:
	if option_race == null or option_classe == null:
		return

	var id_classe := option_classe.get_selected_id() as GameConstants.Classes
	var id_race := option_race.get_selected_id() as GameConstants.Races
	# Le passé, en dernier argument (voir CreationPersonnage.creer) : "" quand l'écran n'en propose aucun.
	var resultat := CreationPersonnage.creer(
		input_nom.text if input_nom != null else "",
		id_classe,
		id_race,
		stats_actuelles,
		points_bonus_restants,
		_background_choisi()
	)

	if not resultat.succes:
		_ecrire_message(resultat.message, false)
		return

	var nouveau: FicheEntite = resultat.personnage
	GameState.guilde_personnages.append(nouveau)
	GameState.sauvegarder_partie()
	perso_selectionne = nouveau

	var logs: Array = resultat.logs
	_ecrire_message("%s %s" % [resultat.message, "  ".join(logs)], true)

	if input_nom != null:
		input_nom.text = ""
	_tirer_nouvelles_stats()
	_rafraichir_guilde()
	# Un personnage fraîchement engagé n'a pas encore ses compétences : la 3e lui a donné des POINTS, la 4e et la
	# 5e des compétences à CHOISIR. On ouvre le sélecteur tout de suite, la classe est encore sous les yeux.
	_proposer_competences(nouveau, Traduction.texte("ENTRAINEMENT_VALIDER_CREATION_TEXT"))


## ==============================================================================
## MESSAGES
## ==============================================================================

func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
