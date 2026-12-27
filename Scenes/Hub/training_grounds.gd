extends Control

## Centre d'entraînement : ENGAGER un nouvel aventurier et ENTRAÎNER (monter de niveau)
## ceux de la guilde.
##
## Toute la logique vient du moteur : CreationPersonnage (règles de création et
## d'entraînement), DefinitionsPersonnage (le catalogue des classes et des races),
## FicheEntite (application des tables de classe). Cet écran ne fait que présenter et
## appeler — aucune règle de jeu n'est écrite ici.
##
## ⚠️ IL N'EST PAS LE LIEU DE LA RÈGLE DE MONTÉE : c'est ConfigurationPartie.mode_montee qui la
## porte (IMMEDIATE / REPOS / ENTRAINEMENT), et l'écran ne fait que L'APPLIQUER — le bouton
## « Entraîner » n'a de sens qu'en mode ENTRAINEMENT, où le centre est justement le seul chemin.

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
## ⚠️ ELLES RESTENT NULLES QUAND LE JEU N'A AUCUN BACKGROUND : c'est le cas normal d'un jeu qui n'en déclare
## aucun (le d100), et l'écran est alors celui d'avant, au pixel près.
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
	if label_titre != null:
		label_titre.text = "Centre d'entraînement"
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


## ⭐⭐⭐⭐⭐ LE PASSÉ DU PERSONNAGE (6 janv. 2027), ET IL EST CONSTRUIT ICI, PAS DANS LA SCÈNE.
##
## ⚠️⚠️ LA SCÈNE EST CELLE DE L'AUTEUR : y ajouter un troisième sélecteur à la main l'aurait modifiée pour TOUT LE
## MONDE, y compris pour un jeu sans backgrounds — où il n'a rien à faire. Les trois nœuds sont donc posés ici, entre
## « OptionClasse » et « LabelDescClasse » (l'ordre où le joueur les lit), et AUCUN n'est créé quand la liste est
## vide : l'écran reste alors exactement celui d'avant, et rien ne dit au joueur qu'il manque quelque chose.
##
## ⚠️ LE MÉTIER DU JOUEUR EST UNE **CHAÎNE** (voir FicheEntite.background), alors qu'OptionButton ne sait porter que
## des identifiants ENTIERS : l'identifiant du passé voyage donc dans la MÉTADONNÉE de l'article
## (`set_item_metadata`), et c'est elle que `_background_choisi()` relit. L'index de l'article ne compte pas (il
## change avec le tri) et son libellé non plus (deux passés peuvent porter le même nom).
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
	label_background.text = "Passé"

	option_background = OptionButton.new()
	for def_background in jouables:
		option_background.add_item(def_background.nom)
		option_background.set_item_metadata(option_background.item_count - 1, def_background.id)
	option_background.item_selected.connect(func(_index: int): _afficher_infos_background())

	label_desc_background = Label.new()
	label_desc_background.custom_minimum_size = Vector2(480, 0)
	label_desc_background.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_desc_background.add_theme_color_override("font_color", COULEUR_INFO)

	# ⚠️ ON INSÈRE APRÈS LA CLASSE, dans cet ordre, en DÉCALANT la place à chaque fois : `move_child` sur le même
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
		# ⭐ LE NOM ABSORBE LA LARGEUR EN TROP : la grille est plus étroite que sa colonne, et ce qui
		# reste doit aller au TEXTE (qui se lit à gauche), jamais aux boutons — sans quoi « − » et « + »
		# s'étirent en rectangles (72 px au lieu de 36) et la ligne perd son dessin d'origine.
		lbl_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_stats.add_child(lbl_nom)

		var btn_moins := Button.new()
		btn_moins.text = "-"
		btn_moins.custom_minimum_size = Vector2(36, 32)
		# ⚠️ COMPACTS, JAMAIS ÉTIRÉS : ces deux boutons sont dessinés pour rester carrés. Un bouton qui
		# remplit sa cellule double de largeur dès que la colonne s'élargit — c'est ce qui arrivait
		# quand la colonne des statistiques est passée à 480 px.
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
	# ⚠️ Le passé, lui, ne change NI les caractéristiques, NI les classes ouvertes : il n'a donc pas besoin de
	# refaire tout l'écran, seulement sa propre description (voir _construire_le_selecteur_de_background).
	if btn_relancer != null:
		btn_relancer.pressed.connect(_tirer_nouvelles_stats)
	if btn_valider != null:
		btn_valider.pressed.connect(_on_valider_creation)
	if btn_retour != null:
		btn_retour.pressed.connect(func(): get_tree().change_scene_to_file(GameConstants.TOWN_HUB))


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
				label_points_bonus.text = "Points bonus à répartir : %d" % points_bonus_restants
			GameConstants.MethodeCaracteristiques.TIRAGE:
				label_points_bonus.text = "Caractéristiques tirées (%s) : aucune répartition" % CreationPersonnage.get_jet()
			_:
				label_points_bonus.text = "Caractéristiques fixées par la classe : aucune répartition"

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

	# Classes : la règle est dans CreationPersonnage.est_classe_ouverte — les restrictions que la RACE
	# écrit dans son fichier, puis les exigences de la CLASSE jugées sur les caractéristiques qu'ELLE
	# donnera (son propre profil compte). L'écran ne fait que la LIRE, pour ne jamais griser autre chose
	# que ce que le moteur refuse — et le TIRAGE se sert de la même règle pour relancer (voir
	# CreationPersonnage.rouler_caracteristiques).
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
	# ⭐⭐⭐ C'EST LA RAISON QUI COMMANDE LE BOUTON, et pas l'inverse : une phrase vide veut dire qu'on peut
	# recruter. Elle s'affiche en rouge au-dessus du bouton, tant qu'il est grisé.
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
		morceaux.append("Caractéristiques de la classe : %s" % profil)
	morceaux.append("Prérequis : %s" % CreationPersonnage.get_texte_exigences(id_classe))
	if not DefinitionsPersonnage.peut_embrasser(id_race, id_classe):
		morceaux.append("Interdit à cette race (règle de sa race)")
	morceaux.append("Progression : %s" % _texte_mode_montee())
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
		label_places.text = "Aventuriers dans la guilde : %d / %d" % [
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
	titre.text = "Aventuriers de la guilde"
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
	btn_entrainer.text = "Entraîner (monter de niveau)"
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

	# ⭐⭐ LA LISTE DES MEMBRES, C'EST CELLE DE LA VILLE (voir GameState.get_personnages_a_l_auberge) :
	# on n'entraîne que ceux qui SONT LÀ. ⚠️ La CRÉATION, elle, n'est jamais fermée : c'est ce qui
	# permet d'engager une recrue quand l'équipe a été décimée au fond d'un donjon (l'auteur : « il ne
	# faut pas verrouiller le centre d'entraînement ») — elle n'a besoin d'aucune liste.
	var roster := GameState.get_personnages_a_l_auberge()
	if roster.is_empty():
		var vide := Label.new()
		# Le vide ne dit pas la même chose selon la cause : guilde vide, ou tout le monde dehors.
		vide.text = "Aucun aventurier : engage la première recrue." \
			if GameState.guilde_personnages.is_empty() \
			else "Personne à entraîner : les équipes sur le terrain ne sont pas ici."
		vide.modulate = COULEUR_INFO
		liste_guilde.add_child(vide)
		_rafraichir_detail_guilde()
		return

	for perso in roster:
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s — %s niv. %d" % [perso.nom, DefinitionsPersonnage.nom_de_classe(perso.classe), perso.level]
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
		label_detail_guilde.text = "Sélectionne un aventurier pour l'entraîner."
		if btn_entrainer != null:
			btn_entrainer.disabled = true
			btn_entrainer.tooltip_text = ""
		return

	# ⭐ LA MONTÉE NE S'ACHÈTE ICI que si la PARTIE le demande (mode ENTRAINEMENT) : ailleurs elle
	# passe par la fiche — tout de suite (IMMEDIATE) ou après un repos (REPOS) — et ce bouton n'a
	# donc rien à y faire.
	var possible := DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT \
		and perso_selectionne.peut_monter_niveau(GameState.gold)
	var etat := "Prêt à s'entraîner." if possible else _raison_de_ne_pas_entrainer(perso_selectionne)
	label_detail_guilde.text = "%s\nOr : %d po — %s" % [
		perso_selectionne.get_progression_texte(), GameState.gold, etat
	]

	if btn_entrainer != null:
		btn_entrainer.disabled = not possible
		btn_entrainer.tooltip_text = "" if possible else etat


## Pourquoi ce bouton ne fait rien : D'ABORD la règle de la partie (la montée ne se fait pas ici),
## ensuite ce que le moteur refuse (l'XP, ou l'or du centre d'entraînement).
func _raison_de_ne_pas_entrainer(perso: FicheEntite) -> String:
	if DefinitionsPersonnage.get_mode_montee() != GameConstants.ModeMontee.ENTRAINEMENT:
		return "La montée ne se fait pas ici : %s." % _texte_mode_montee()
	return CreationPersonnage.raison_refus(perso, GameState.gold)


## ⭐⭐⭐ POURQUOI ON NE PEUT PAS RECRUTER — les trois raisons de cet écran, et une phrase VIDE veut dire
## qu'on peut (même idiome que _raison_de_ne_pas_entrainer, juste au-dessus).
##
## ⚠️ L'ORDRE COMPTE : les deux empêchements d'abord — la guilde pleine, qui ne dépend pas du personnage,
## puis la classe qu'aucune de ses exigences n'ouvre — et le geste qui reste à faire en dernier (les points
## à répartir), parce que c'est celui qu'on veut lire quand tout le reste est bon.
func _raison_de_ne_pas_recruter(classe_valide: bool, roster_plein: bool) -> String:
	if roster_plein:
		return "La guilde est complète (%d aventuriers) : libérez une place." % GameConstants.MAX_CHARACTERS

	if not classe_valide:
		if option_classe == null:
			return "Aucune classe n'est proposée par ce style de jeu."
		var id_classe := option_classe.get_selected_id() as GameConstants.Classes
		# ⚠️ L'ÉCRAN NE CALCULE RIEN, IL CITE : le manque vient du moteur (« il faut Intelligence 13,
		# actuel 9 »), qui juge la classe sur les caractéristiques qu'ELLE donnera.
		return "Aucune classe n'est ouverte à ce personnage — %s : %s" % [
			DefinitionsPersonnage.nom_de_classe(id_classe),
			CreationPersonnage.get_manque_classe(
				id_classe, CreationPersonnage.get_stats_finales(stats_actuelles, _race_choisie(), id_classe)
			)
		]

	if points_bonus_restants > 0:
		return "Il reste %d point(s) de caractéristiques à répartir." % points_bonus_restants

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
	GameState.sauvegarder_partie()
	_rafraichir_guilde()
	# ⭐ En 3e, CHAQUE niveau apporte des points de compétence : c'est la montée qui les ouvre, donc
	# c'est ici qu'on les propose. En 4e et 5e les compétences se choisissent une fois pour toutes :
	# il n'y aura rien à ouvrir, et _proposer_competences ne fera rien.
	_proposer_competences(perso_selectionne, "Points de compétence")


## ⭐ Ouvre le sélecteur de compétences SI (et seulement si) le personnage a quelque chose à y faire :
## des points à répartir (3e), ou des compétences à choisir (4e/5e). Un personnage à jour ne voit
## rien s'ouvrir — et l'appelant n'a donc pas à savoir quelle édition se joue.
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
	# ⭐⭐⭐ LE PASSÉ, EN DERNIER ARGUMENT (voir CreationPersonnage.creer) : "" quand l'écran n'en propose aucun, ce
	# qui est exactement ce que faisait la création avant lui.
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
	# ⭐ Un personnage fraîchement engagé n'a pas encore ses compétences : la 3e lui a donné des
	# POINTS, la 4e et la 5e des compétences à CHOISIR. On ouvre donc le sélecteur tout de suite —
	# c'est le moment où le joueur a la classe sous les yeux.
	_proposer_competences(nouveau, "Tes compétences de classe")


## ==============================================================================
## MESSAGES
## ==============================================================================

func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
