class_name MenuCamp
extends Control

## Le camp, dans le donjon : s'y reposer, y préparer ses sorts, y consulter ses fiches.
##
## Il ne décide de RIEN : le repos vient de `Repos` (QualiteRepos.camp()) et la préparation
## des sorts de `FicheEntite.memoriser()`. Comme un camp de donjon doit rester risqué,
## c'est le donjon qui décide d'attaquer — sur le signal `camp_termine`.

signal camp_termine(rencontre: bool)
signal fiche_demandee(perso: FicheEntite)
## Émis après un geste de gestion (transférer, séparer, retirer un membre) : l'écran qui nous a ouverts se
## rafraîchit. Même nom que `GestionEquipe.equipe_modifiee`, puisque le camp fait le geste lui-même (voir _on_gerer).
signal equipe_modifiee

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
const COULEUR_TITRE := Color(1, 0.85, 0.35)

## Les nœuds du milieu du camp : ceux qui défilent quand la fenêtre est trop courte (voir `_tenir_dans_l_ecran`).
## Le reste ne bouge pas — l'en-tête (titre, où l'on se trouve, ce que le camp rend, « Camper ») et le pied (le
## message, « Fermer le camp »), qui doit rester atteignable.
const NOEUDS_DU_MILIEU: Array[String] = [
	"Separateur", "LabelSortsTitre", "ScrollSorts",
	"SeparateurObjets", "LabelObjetsTitre", "ScrollObjets",
	"Separateur2", "LabelOrdreTitre", "ListeOrdre",
]

@onready var label_contexte: Label = find_child("LabelContexte", true, false)
@onready var label_repos: Label = find_child("LabelRepos", true, false)
@onready var btn_camper: Button = find_child("BtnCamper", true, false)
@onready var liste_sorts: VBoxContainer = find_child("ListeSorts", true, false)
@onready var liste_objets: VBoxContainer = find_child("ListeObjets", true, false)
@onready var liste_ordre: VBoxContainer = find_child("ListeOrdre", true, false)
@onready var label_message: Label = find_child("LabelMessage", true, false)
@onready var btn_fermer: Button = find_child("BtnFermer", true, false)
## Le bouton « Sauvegarder » du camp, visible en mode manuel seulement : en hardcore le camp écrit déjà tout seul
## (voir les appels à `GameState.sauvegarder_partie` plus bas).
@onready var btn_sauvegarder: Button = find_child("BtnSauvegarder", true, false)

## Le rang du prochain bouton d'objet, remis à zéro à chaque rafraîchissement : il donne aux boutons des noms
## uniques (Utiliser_0, Utiliser_1…).
var _compteur_objets: int = 0
## Le rang de la prochaine ligne d'objet (Objet_0, Objet_1…) et de sa boîte de cibles (Cibles_0…), remis à zéro
## comme `_compteur_objets` : les noms restent stables d'un rafraîchissement à l'autre.
var _compteur_lignes: int = 0
## La ligne d'objet déroulée : un bouton pour l'objet, le clic ouvre la liste des cibles, comme le ciblage des
## sorts de la fiche de personnage.
##
## La clé est une CHAÎNE — porteur | objet | pouvoir — et non l'objet lui-même : deux potions du même modèle
## portées par deux personnages partagent leur ressource et donc leur pouvoir, une clé d'objet ouvrirait les deux
## lignes à la fois. Une chaîne survit en outre au rafraîchissement, qui rebâtit tout.
var _objet_deroule: String = ""

## Le menu des gestes, dans le camp : le même que celui de la taverne, du donjon et de la gestion d'équipe.
## `GestionEquipe.remplir_menu` le remplit et `GestionEquipe.appliquer` l'exécute ; le camp n'ajoute aucune règle.
var _menu_gestion: PopupMenu = null


func _ready() -> void:
	# Le camp est un panneau par-dessus le donjon ou la carte : il passe devant les marqueurs de la carte (50 pour
	# le pion, 40 pour le cerne — voir Worldmap._construire_les_marqueurs) et reste derrière la fiche de
	# personnage (z_index 100), qu'on ouvre depuis le camp.
	z_index = 60
	if btn_camper != null:
		btn_camper.pressed.connect(_on_camper_pressed)
		# Le bouton se rétrécit à la taille de son texte et se range à droite.
		# Ce n'est pas la même chose que le cacher : tant qu'on n'a pas campé, c'est par là qu'on campe (voir
		# `_montrer_le_bloc_de_campement`, qui le fait disparaître après le camp).
		btn_camper.size_flags_horizontal = Control.SIZE_SHRINK_END

	# Le menu des gestes d'équipe (voir _on_gerer et _menu_gestion) vit dans le camp : la carte du monde n'a
	# ainsi qu'un seul menu au lieu de deux.
	_menu_gestion = PopupMenu.new()
	_menu_gestion.name = "MenuGestion"
	add_child(_menu_gestion)
	_menu_gestion.id_pressed.connect(_sur_choix_de_gestion)

	if btn_fermer != null:
		btn_fermer.pressed.connect(fermer)
	# Le bouton n'existe qu'en mode manuel, où c'est lui qui écrit dans le slot du joueur (voir
	# GameState.sauvegarder_manuellement et GameConstants.ModeSauvegarde). En hardcore il est caché plutôt que
	# grisé, comme à la taverne.
	if btn_sauvegarder != null:
		btn_sauvegarder.visible = GameState.sauvegarde_manuelle()
		if btn_sauvegarder.visible:
			btn_sauvegarder.tooltip_text = Traduction.texte("CAMP_SAUVEGARDER_TIP") % GameState.slot_actuel
			btn_sauvegarder.pressed.connect(_on_sauvegarder_pressed)
	visible = false
	# Le camp tient dans la fenêtre (voir _tenir_dans_l_ecran).
	_tenir_dans_l_ecran()


## Sauvegarder depuis le camp, en mode manuel seulement (voir btn_sauvegarder).
##
## `sauvegarder_manuellement` et non `sauvegarder_partie` : le premier écrit dans le slot du joueur, l'autre
## obéit au mode et n'alimenterait que la sauvegarde automatique.
func _on_sauvegarder_pressed() -> void:
	if GameState.sauvegarder_manuellement():
		_ecrire_message(Traduction.texte("CAMP_SAUVEGARDER_TEXT_PARTIE_SAUVEGARDEE") % GameState.slot_actuel, true)
	else:
		_ecrire_message(Traduction.texte("CAMP_SAUVEGARDER_TEXT_SINON"), false)


## Ouvre le camp. `contexte` : où l'on se trouve (affiché sous le titre).
func ouvrir(contexte: String = "") -> void:
	if label_contexte != null:
		label_contexte.text = contexte
	_ecrire_message("", true)
	# La fenêtre a pu changer de taille entre deux camps : on reprend la place disponible.
	_tenir_dans_l_ecran()
	# Le bloc de campement revient à chaque ouverture (voir `_montrer_le_bloc_de_campement`) : il s'efface une
	# fois le camp pris, et un camp peut se reprendre ailleurs plus tard.
	_montrer_le_bloc_de_campement(true)
	# On s'assied sans rien de déroulé (même main que `PopupFichePerso.ouvrir`) : les deux listes déroulantes de
	# l'écran, l'objet et le fabricant, repartent fermées. C'est la seule remise à zéro — après une potion bue ou
	# une fabrication, la ligne choisie reste ouverte, ce qui permet d'enchaîner deux soins sans recliquer.
	_fabricant_choisi = null
	_objet_deroule = ""
	_rafraichir()
	visible = true


## Le bloc qui initie le campement : le mot d'explication du repos et le bouton « Camper ». Il s'efface dès que
## le camp est pris (voir `_on_camper_pressed`) et revient à chaque ouverture de l'écran.
##
## Le titre et « où l'on se trouve » restent : ils disent dans quel camp on est, et l'en-tête du découpage de
## `_tenir_dans_l_ecran` les garde en haut de l'écran.
func _montrer_le_bloc_de_campement(montrer: bool) -> void:
	if btn_camper != null:
		btn_camper.visible = montrer
	if label_repos != null:
		label_repos.visible = montrer


## Le camp doit tenir dans la fenêtre : le panneau prend la hauteur de son contenu, qu'un camp complet dépasse
## un écran de 1080. La police et le texte ne changent pas ; le camp est découpé en trois, comme une boîte de
## dialogue :
##   • l'EN-TÊTE reste en haut — le titre, où l'on se trouve, ce que le camp rend, « Camper » ;
##   • le MILIEU défile — les sorts, les objets, l'ordre de l'équipe, les fiches ;
##   • le PIED reste en bas — le message et « Fermer le camp », toujours atteignables.
##
## Le découpage ne se pose qu'une fois (on le reconnaît à la présence du défilement) ; la hauteur disponible et
## la part que se partagent les deux listes se reposent à chaque ouverture.
func _tenir_dans_l_ecran() -> void:
	var panneau := find_child("Panneau", true, false) as PanelContainer
	if panneau == null:
		return
	var colonne := panneau.get_child(0) as VBoxContainer
	if colonne == null:
		return

	if colonne.get_node_or_null("DefilementCamp") == null:
		var place := colonne.get_child_count()
		var contenu := VBoxContainer.new()
		contenu.name = "ContenuCamp"
		contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		contenu.size_flags_vertical = Control.SIZE_EXPAND_FILL
		contenu.add_theme_constant_override("separation", 8)
		var defilement := ScrollContainer.new()
		defilement.name = "DefilementCamp"
		defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
		defilement.add_child(contenu)
		for nom_noeud in NOEUDS_DU_MILIEU:
			var enfant := colonne.get_node_or_null(nom_noeud)
			if enfant == null:
				continue
			# Le défilement se glissera à la place du PREMIER nœud du milieu : l'en-tête reste devant lui, le
			# pied derrière.
			if place == colonne.get_child_count():
				place = enfant.get_index()
			colonne.remove_child(enfant)
			contenu.add_child(enfant)
		colonne.add_child(defilement)
		colonne.move_child(defilement, place)

	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Les deux listes se partagent la place libre, avec un minimum petit : un camp trop chargé fait défiler son
	# milieu au lieu de déborder.
	for nom_liste in ["ScrollSorts", "ScrollObjets"]:
		var liste := find_child(nom_liste, true, false) as ScrollContainer
		if liste != null:
			# Le camp n'a qu'une barre de défilement, celle du milieu. Dans un conteneur, un enfant qui ne
			# s'étend pas reçoit sa taille minimale, jamais celle de son contenu : ces deux zones restaient
			# hautes de 60 px et leur propre barre apparaissait dès qu'une liste dépassait.
			# En désactivant le défilement vertical, la hauteur du CONTENU devient leur minimum : elles
			# grandissent avec lui, et c'est le camp, une seule fois, qui défile.
			# La place du milieu garde un minimum à zéro : c'est elle qui garantit qu'un camp trop chargé ne
			# pousse pas le panneau hors de la fenêtre.
			liste.custom_minimum_size = Vector2(liste.custom_minimum_size.x, 0.0)
			liste.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	# La place disponible, moins de quoi respirer : le panneau est CENTRÉ, donc il ne touche aucun bord.
	var place_libre := get_viewport_rect().size.y - 48.0
	panneau.custom_minimum_size = Vector2(
		panneau.custom_minimum_size.x, maxf(panneau.custom_minimum_size.y, place_libre)
	)


func fermer() -> void:
	visible = false


## ÉCHAP referme le camp, comme son bouton « Fermer le camp » : la règle vaut dans le donjon comme sur la
## carte du monde, où c'est le MÊME menu. La touche est consommée pour que l'écran du dessous (le donjon, la
## carte) ne la reçoive pas — et les touches 1 à 6, elles, n'atteignent jamais une fiche cachée derrière.
func _unhandled_input(evenement: InputEvent) -> void:
	if not visible:
		return
	if Touches.est(evenement, Touches.FERMER):
		get_viewport().set_input_as_handled()
		fermer()


## ==============================================================================
## RAFRAÎCHISSEMENT
## ==============================================================================

func _rafraichir() -> void:
	_rafraichir_repos()
	_rafraichir_sorts()
	_rafraichir_objets()
	_rafraichir_ordre()
	_rafraichir_fabrication()


## ==============================================================================
## LA FABRICATION (l'artisanat)
## ==============================================================================
## La liste se déroule par fabricant : le nom est un bouton (le geste du ciblage des sorts de camp, voir
## `PopupFichePerso._ajouter_lignes_sort_de_camp`), et sous celui qu'on a choisi s'ouvrent ses recettes, et
## seulement les siennes. C'est le joueur qui choisit l'artisan — un personnage moins doué peut donc s'y mettre ;
## la règle, elle, vit dans `Artisanat`.
##
## L'option n'apparaît que si quelqu'un de l'équipe atteint le total de compétence qu'une recette demande : en
## dessous, il n'y a rien — pas un bouton grisé.
##
## Elle se construit en code et vient juste après le bloc des objets (l'ordre d'ajout des enfants est l'ordre
## visuel).
var _section_fabrication: VBoxContainer = null
var _liste_fabrication: VBoxContainer = null
## Le fabricant déroulé : un seul à la fois, et son choix survit au rafraîchissement — l'écran se rebâtit après
## chaque fabrication, refermer la liste obligerait à recliquer pour l'objet suivant. Même main que
## `PopupFichePerso._sort_de_camp_choisi`.
var _fabricant_choisi: FicheEntite = null


func _rafraichir_fabrication() -> void:
	var membres := _get_membres()
	var fabricants := Artisanat.get_fabricants(membres)
	if fabricants.is_empty():
		if _section_fabrication != null:
			_section_fabrication.visible = false
		return
	if _section_fabrication == null and not _construire_la_section_fabrication():
		return
	# Le fabricant déroulé a pu quitter l'équipe — ou l'équipe a changé : sa boîte ne serait jamais bâtie, on ne
	# garde donc pas la mémoire d'un personnage absent.
	if _fabricant_choisi != null and not fabricants.has(_fabricant_choisi):
		_fabricant_choisi = null
	_section_fabrication.visible = true
	for enfant in _liste_fabrication.get_children():
		_liste_fabrication.remove_child(enfant)
		enfant.queue_free()
	# L'ordre est celui de l'équipe (celui des lignes d'ordre, plus bas) : l'écran ne retrie pas.
	for index in range(fabricants.size()):
		_ajouter_fabricant(fabricants[index], index, membres)


## La section, posée une seule fois : un titre, un mot d'explication, et la liste des fabricants.
func _construire_la_section_fabrication() -> bool:
	if liste_objets == null or liste_objets.get_parent() == null:
		return false
	# Deux niveaux au-dessus, pas un : `ListeObjets` vit dans un `ScrollObjets`, qui vit dans le `VBox` du panneau.
	# `get_parent()` rendrait le scroll, et `Separateur2`, enfant du VBox, ne se trouverait pas depuis lui.
	var colonne := liste_objets.get_parent().get_parent()
	_section_fabrication = VBoxContainer.new()
	_section_fabrication.name = "SectionFabrication"
	colonne.add_child(_section_fabrication)

	var titre := Label.new()
	titre.text = Traduction.texte("CAMP_SECTION_FABRICATION_TITLE")
	titre.modulate = COULEUR_TITRE
	_section_fabrication.add_child(titre)

	var explication := Label.new()
	explication.text = (
		Traduction.texte("CAMP_SECTION_FABRICATION_TEXT")
	)
	explication.modulate = COULEUR_INFO
	explication.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Une étiquette qui se plie a besoin d'une largeur minimale (règle du projet) : sans elle, le texte se plie
	# en un mot par ligne.
	explication.custom_minimum_size = Vector2(320, 0)
	_section_fabrication.add_child(explication)

	_liste_fabrication = VBoxContainer.new()
	_section_fabrication.add_child(_liste_fabrication)

	# Ordre visuel : on se glisse juste après le bloc des objets, donc avant « Separateur2 ».
	var suivant := colonne.find_child("Separateur2", true, false)
	if suivant != null:
		colonne.move_child(_section_fabrication, suivant.get_index())
	return true


## Un fabricant à l'écran : son nom en bouton (il s'ouvre au clic), et sa boîte de recettes juste dessous,
## cachée tant que ce n'est pas lui qu'on regarde.
##
## Le nom du nœud est un RANG (`Fabricant_0`, `Fabricant_1`), comme les lignes d'ordre et les boutons d'objet :
## deux personnages pourraient porter le même nom, un rang ne le peut pas.
func _ajouter_fabricant(fabricant: FicheEntite, index: int, membres: Array) -> void:
	var recettes := Artisanat.get_recettes_de(fabricant)

	var titre := Button.new()
	titre.name = "Fabricant_%d" % index
	# Son bonus est sur le bouton : les chiffres sont côte à côte, sans ouvrir chaque liste pour savoir qui est
	# le plus doué.
	titre.text = Traduction.texte("CAMP_FABRICANT_TITLE") % [
		fabricant.nom, recettes.size(), Traduction.texte("COMMON_PLURIEL_TEXT") if recettes.size() > 1 else "",
		_texte_des_competences(recettes, fabricant),
	]
	titre.alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.focus_mode = Control.FOCUS_NONE
	# L'info-bulle dit d'où vient le chiffre, comme la fiche du héros (`get_explication_competence`) : c'est là
	# qu'on apprend que le modificateur de la caractéristique y est déjà compté.
	titre.tooltip_text = Traduction.texte("CAMP_FABRICANT_TIP") % [
		fabricant.nom, _origine_des_competences(recettes, fabricant)
	]
	titre.pressed.connect(_choisir_fabricant.bind(fabricant))
	_liste_fabrication.add_child(titre)

	# La boîte de ce fabricant : c'est elle qu'on montre ou qu'on cache, et elle naît cachée (même boîte que les
	# cibles d'un sort de camp).
	var boite := VBoxContainer.new()
	boite.name = "Recettes_%d" % index
	boite.add_theme_constant_override("separation", 2)
	boite.visible = fabricant == _fabricant_choisi
	_liste_fabrication.add_child(boite)

	for recette in recettes:
		_ajouter_recette(recette, fabricant, membres, boite)


## Une recette, dans la boîte de son fabricant : ce qu'elle coûte, sa compétence, sa difficulté, son temps — et
## le bouton qui la tente, dont l'infobulle dit pourquoi il est grisé (comme le bouton « Camper »).
func _ajouter_recette(recette: FicheArtisanat, fabricant: FicheEntite, membres: Array, boite: VBoxContainer) -> void:
	var ligne := HBoxContainer.new()

	var nom := Label.new()
	nom.text = Traduction.texte("CAMP_RECETTE_TEXT_DD") % [
		Artisanat.get_nom(recette),
		Artisanat.get_texte_couts(recette),
		GameConstants.get_nom_competence(Artisanat.get_competence(recette)),
		str(recette.dd),
		recette.heures,
	]
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Largeur minimale : la recette se lit en entier, jamais en un mot par ligne (règle du projet).
	nom.custom_minimum_size = Vector2(300, 0)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(nom)

	# Le bouton s'appelle « Fabriquer » et non « Fabriquer (X) » : le nom du fabricant est au-dessus, sur son
	# bouton.
	var bouton := Button.new()
	bouton.text = Traduction.texte("COMMON_FABRIQUER_TEXT")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.name = "Fabriquer_%s" % recette.id
	# Un fabricant qui débloque la recette l'a par définition (`est_debloquee`) : ce qui peut manquer, c'est de
	# quoi la payer — les ressources du camp et les objets des sacs.
	var payable := Artisanat.peut_payer(recette, membres)
	bouton.disabled = not payable
	if not payable:
		bouton.tooltip_text = Traduction.texte("CAMP_RECETTE_TIP_MANQUE_QUOI") % Artisanat.get_texte_couts(recette)
	else:
		bouton.tooltip_text = (
			Traduction.texte("CAMP_RECETTE_TIP_TENTER_MATERIEL") % Artisanat.get_nom(recette)
		)
	bouton.pressed.connect(_on_fabriquer.bind(recette.id, fabricant))
	ligne.add_child(bouton)

	boite.add_child(ligne)


## Les compétences que CES recettes emploient, sans doublon, dans l'ordre où le catalogue les emploie.
func _competences_de(recettes: Array[FicheArtisanat]) -> Array[String]:
	var vues: Array[String] = []
	for recette in recettes:
		var competence := Artisanat.get_competence(recette)
		if not competence.is_empty() and not vues.has(competence):
			vues.append(competence)
	return vues


## Les compétences d'un fabricant et leur bonus, prêts à écrire.
##
## C'est `get_total_competence`, le même nombre que la fiche du héros et celui que le personnage jettera
## vraiment : la part de la compétence plus le modificateur de sa caractéristique (d20), ou « stat + compétence
## + bonus » (d100, valeur brute sans signe).
##
## Un fabricant peut avoir des recettes dans DEUX compétences (un clerc aux potions ET aux parchemins) : on les
## nomme toutes les deux, séparées par un point médian.
func _texte_des_competences(recettes: Array[FicheArtisanat], fabricant: FicheEntite) -> String:
	var textes := PackedStringArray()
	for competence in _competences_de(recettes):
		var total := fabricant.get_total_competence(competence)
		textes.append("%s %s" % [
			GameConstants.get_nom_competence(competence),
			(
				GameConstants.formater_modificateur(total)
				if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20
				else str(total)
			),
		])
	return "" if textes.is_empty() else " · " + " · ".join(textes)


## D'où vient le chiffre du bouton (« Médecine : INT +2 » en d20, « Médecine : INT 12 » en d100), pour
## l'info-bulle — la fiche du héros dit la même chose (voir `FicheEntite.get_explication_competence`).
##
## Vide quand la caractéristique n'apporte rien (modificateur nul en d20) : l'info-bulle ne répète pas le bouton.
func _origine_des_competences(recettes: Array[FicheArtisanat], fabricant: FicheEntite) -> String:
	var textes := PackedStringArray()
	for competence in _competences_de(recettes):
		var origine := fabricant.get_explication_competence(competence)
		if not origine.is_empty():
			textes.append("%s : %s" % [GameConstants.get_nom_competence(competence), origine])
	return "" if textes.is_empty() else " " + " · ".join(textes)


## Ouvrir ou refermer les recettes d'un fabricant — un seul à la fois, comme le ciblage des sorts de camp
## (`PopupFichePerso._choisir_sort_de_camp`).
##
## La liste est rebâtie au lieu de tourner un drapeau sur des boîtes gardées : la section est petite et refaite
## en entier à chaque rafraîchissement, un dictionnaire de boîtes devrait se garder des nœuds déjà libérés
## (voir la garde `is_instance_valid` côté fiche).
func _choisir_fabricant(fabricant: FicheEntite) -> void:
	_fabricant_choisi = null if _fabricant_choisi == fabricant else fabricant
	_rafraichir_fabrication()


## Le clic qui fabrique : c'est le personnage choisi qui s'y met (`Artisanat.tenter`), et non le meilleur de
## l'équipe — c'est le sens de la liste déroulée.
func _on_fabriquer(id_recette: String, fabricant: FicheEntite) -> void:
	var recette := Artisanat.get_recette(id_recette)
	var membres := _get_membres()
	if recette == null or fabricant == null:
		return
	var fabrication := Artisanat.tenter(fabricant, recette, membres)
	if label_message != null:
		label_message.text = str(fabrication["texte"])
	# Le SON GÉNÉRIQUE DE LA FABRICATION (configuration du jeu, voir `ConfigurationPartie.son_fabrication`) : une
	# recette ratée est déjà annoncée par son texte, elle ne sonne pas la réussite.
	if bool(fabrication.get("reussi", false)):
		Son.jouer_son(ConfigurationPartie.get_active().son_fabrication)
	# On enregistre après avoir fabriqué. `sauvegarder_partie` obéit au mode : en hardcore elle écrit, en manuel
	# elle ne fait rien — comme les autres écritures du camp, d'où l'absence de condition ici.
	GameState.sauvegarder_partie()
	# `_rafraichir` et non la seule section : la fabrication a pu vider une réserve, sortir un objet du sac et
	# faire avancer l'horloge, qui se lisent ailleurs sur cet écran.
	_rafraichir()


func _rafraichir_repos() -> void:
	var membres := _get_membres()

	if label_repos != null:
		# Trois lignes : la phrase de la règle reste intacte, et les trois renseignements — les soins refusés, le
		# coût, le risque — tiennent chacun sur la sienne. Le mot du danger nocturne rejoint la ligne du risque.
		label_repos.text = (
			Traduction.texte("CAMP_REPOS_TEXT_CAMP_FORTUNE")
		) % [
			Repos.get_texte_services(QualiteRepos.camp()),
			Repos.cout_en_ressources(membres),
			GameState.get_ressource(GameConstants.RESSOURCE_CAMP),
			get_chance_rencontre(),
			Traduction.texte("CAMP_REPOS_TEXT_NUIT_DANGER") if GameState.get_facteur_risque_nuit() > 1.0 else "",
		]

	if btn_camper != null:
		# Le camp coûte des ressources : le bouton le dit avant le clic, plutôt que de laisser découvrir le refus
		# après coup.
		var besoin := Repos.cout_en_ressources(membres)
		var en_reserve := GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
		var pret := not membres.is_empty() and en_reserve >= besoin
		btn_camper.disabled = not pret
		if membres.is_empty():
			btn_camper.tooltip_text = Traduction.texte("COMMON_AUCUNE_EQUIPE_ACTIVE_TIP")
		elif pret:
			btn_camper.tooltip_text = Traduction.texte("CAMP_REPOS_TIP_PRET") % [besoin, en_reserve]
		else:
			btn_camper.tooltip_text = Traduction.texte("CAMP_REPOS_TIP_SINON") % [
				besoin - en_reserve, besoin, en_reserve
			]


## La chance d'être surpris pendant le camp : celle du camp (Repos), multipliée la nuit
## (FicheRegion.multiplicateur_nuit). C'est la règle, ici, et non dans l'écran.
func get_chance_rencontre() -> int:
	return mini(100, roundi(float(Repos.CHANCE_RENCONTRE_CAMP) * GameState.get_facteur_risque_nuit()))


## Les sorts à préparer pour la sortie : la liste vient de `ListeDePreparation`, exactement la même que celle de
## l'auberge et de la taverne. Ici elle s'affiche en clair — le camp a la place — et là-bas en popup.
## Une liste vide le dit et dit pourquoi : une section vide passerait pour un défaut du jeu.
func _rafraichir_sorts() -> void:
	if liste_sorts == null:
		return

	if ListeDePreparation.remplir(liste_sorts, _get_membres(), _sur_geste_de_preparation):
		return

	var vide := Label.new()
	vide.text = Traduction.texte("CAMP_SORTS_TEXT")
	vide.modulate = COULEUR_INFO
	vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	liste_sorts.add_child(vide)


## Le geste de préparation raconte ce qu'il a fait (voir ListeDePreparation, qui tient la règle), puis
## la liste se refait : les boutons d'un sort qui vient de partir ou d'arriver ne sont plus les mêmes.
func _sur_geste_de_preparation(phrase: String) -> void:
	_ecrire_message(phrase, true)
	_rafraichir_sorts()


## L'ordre de l'équipe : une ligne par membre, avec de quoi le monter ou le descendre d'un cran.
##
## L'ordre vient de `GameState.equipe_active.membres` et décide de la place de chacun dans la disposition du
## combat : les monstres visent d'abord les premières lignes (`Combat.choisir_cible_equipe_ponderee` les pèse
## `MAX_EQUIPES - i`), se mettre en tête est donc un choix. Le déplacement appartient à `GameState.deplacer_membre`.
func _rafraichir_ordre() -> void:
	if liste_ordre == null:
		return

	for enfant in liste_ordre.get_children():
		liste_ordre.remove_child(enfant)
		enfant.queue_free()

	var membres := _get_membres()
	if membres.is_empty():
		return

	# Le tableau partagé (voir TableauPersonnages) : la ligne d'en-tête et les mêmes colonnes que la taverne,
	# l'auberge, le temple et la Gestion d'équipe.
	# C'est la ligne d'en-tête qui nomme les colonnes — « PV » en d20, « HP » en d100 — donc c'est elle qui
	# apprend ce que les nombres sont.
	liste_ordre.add_child(TableauPersonnages.ligne_d_entete())

	for i in range(membres.size()):
		var perso := membres[i]
		var ligne := TableauPersonnages.construire_ligne(
			TableauPersonnages.colonnes(),
			TableauPersonnages.valeurs(perso),
			i,
			perso
		)

		# Le rang dans sa propre colonne, devant le tableau, comme dans la Gestion d'équipe : collé devant le nom
		# il le faisait tronquer (la première colonne du tableau est à largeur fixe).
		var rang := Label.new()
		rang.name = "RangMembre%d" % (i + 1)
		rang.text = _rang(i)
		rang.custom_minimum_size = Vector2(26, 0)
		rang.modulate = Color(0.72, 0.70, 0.66)
		ligne.add_child(rang)
		ligne.move_child(rang, 0)

		# Le nom reste cliquable : dans le tableau c'est un bouton plat, qui émet le même signal que le camp —
		# `fiche_demandee`, celui que le donjon écoute. Son info-bulle est celle des autres écrans
		# (`TableauPersonnages.resume`) : elle dit ce que les colonnes serrées ne peuvent pas dire — palier de
		# fatigue, réserves, « TOMBÉ ».
		var nom := ligne.find_child("Membre_%d" % i, true, false) as Button
		if nom != null:
			nom.tooltip_text = Traduction.texte("CAMP_ORDRE_TIP_VOIR_FICHE") % [TableauPersonnages.resume(perso), perso.nom]
			nom.pressed.connect(func(): fiche_demandee.emit(perso))

		# Deux flèches au lieu des mots « Monter » / « Descendre », posées après le tableau comme à la taverne :
		# la ligne se lit nom, chiffres, gestes.
		ligne.add_child(_bouton_d_ordre("▲", perso, i, -1, i > 0))
		ligne.add_child(_bouton_d_ordre("▼", perso, i, 1, i < membres.size() - 1))

		# « Gérer… », le geste de la gestion d'équipe : transférer un membre vers une équipe du même endroit, le
		# séparer, ou le rendre à la guilde. Le libellé et le menu sont ceux de `GestionEquipe` — le camp ne
		# réécrit ni les mots ni les règles, il pose le bouton après les flèches d'ordre.
		var gerer := Button.new()
		gerer.name = "Gerer_%d" % i
		gerer.text = Traduction.texte("COMMON_GERER_TEXT")
		gerer.focus_mode = Control.FOCUS_NONE
		gerer.tooltip_text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TIP_TRANSFERER_VERS") % perso.nom
		gerer.pressed.connect(_on_gerer.bind(perso))
		ligne.add_child(gerer)

		liste_ordre.add_child(ligne)


## Un des deux boutons d'ordre de ce camp. Même dessin que les flèches de la taverne : 34 pixels de large,
## désactivé aux extrémités plutôt qu'absent (la ligne garde sa forme), et une info-bulle qui dit pourquoi il n'y
## a rien à faire de ce côté-là. Le geste, lui, est `_on_deplacer`, le déplacement du camp.
func _bouton_d_ordre(texte: String, perso: FicheEntite, index: int, pas: int, possible: bool) -> Button:
	var bouton := Button.new()
	bouton.name = "%s_%d" % ["Monter" if pas < 0 else "Descendre", index]
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.disabled = not possible
	if possible:
		bouton.tooltip_text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_MONTER_RANG") % perso.nom if pas < 0 \
			else Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DESCENDRE_RANG") % perso.nom
	else:
		bouton.tooltip_text = Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DEJA_TETE") % perso.nom if pas < 0 \
			else Traduction.texte("TAVERNE_DETAIL_EQUIPE_TEXT_DEJA_DERNIER") % perso.nom
	bouton.pressed.connect(_on_deplacer.bind(perso, pas))
	return bouton


## Les objets qu'on peut utiliser au camp : une potion, un remède, un parchemin de soin.
##
## La liste vient de ce qu'on a sur soi (`FicheEntite.get_utilisations_disponibles(true)` : le sac ET les objets
## portés) et non des sorts connus : un consommable ne s'équipe pas, son pouvoir n'apparaît donc nulle part
## ailleurs. C'est le pendant, au camp, du bouton « Objets » du combat.
##
## Une potion de combat ne figure pas ici, et un remède de camp ne figure pas au combat : les deux listes sont le
## même filtre, lu dans l'autre sens. Les cibles sont celles de `LancementsDeCamp`.
func _rafraichir_objets() -> void:
	if liste_objets == null:
		return

	for enfant in liste_objets.get_children():
		liste_objets.remove_child(enfant)
		enfant.queue_free()

	# Les deux compteurs repartent de zéro : les noms des lignes (Objet_0, Cibles_0…) et des boutons de cible
	# (Utiliser_0…) restent les mêmes d'un rafraîchissement à l'autre.
	_compteur_objets = 0
	_compteur_lignes = 0
	var proposes := 0
	for perso in _get_membres():
		proposes += _ajouter_objets_du_membre(perso)

	if proposes == 0:
		var vide := Label.new()
		vide.text = Traduction.texte("CAMP_OBJETS_TEXT")
		vide.modulate = COULEUR_INFO
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		liste_objets.add_child(vide)


## Les objets d'UN membre : une ligne par couple (objet, pouvoir), avec un bouton par cible possible.
## Rend le nombre de pouvoirs proposés (0 : ce membre n'a rien à utiliser au camp).
func _ajouter_objets_du_membre(perso: FicheEntite) -> int:
	var utilisations := perso.get_utilisations_disponibles(true)
	# Les parchemins à recopier (voir Parchemins) ne se lancent pas, ils s'étudient : la liste des pouvoirs du sac
	# ne les voit donc pas, c'est ici qu'ils se montrent.
	var parchemins := _parchemins_a_recopier(perso)
	# Ceux qu'il a ratés attendent leur délai (voir Parchemins.get_delai_restant) : l'objet est encore au sac et le
	# sort reste à apprendre, mais il faut laisser passer les heures.
	var en_attente := _parchemins_en_attente(perso)
	if utilisations.is_empty() and parchemins.is_empty() and en_attente.is_empty():
		return 0

	var titre := Label.new()
	titre.text = perso.nom
	titre.modulate = COULEUR_TITRE
	liste_objets.add_child(titre)

	# Les mêmes cibles qu'à la fiche de personnage (voir LancementsDeCamp.cibles_pour : les membres de son équipe
	# ou lui-même, et lui seul hors équipe). La règle est demandée, pas refaite.
	var membres := LancementsDeCamp.cibles_pour(perso)
	for utilisation in utilisations:
		var objet: FicheItem = utilisation["objet"]
		var cap: FicheCapacite = utilisation["capacite"]
		var cle := _cle_d_objet(perso, objet, cap)

		# Le nom de l'objet est un bouton, et ses cibles s'ouvrent dessous : même geste que le ciblage des sorts de
		# camp (`PopupFichePerso._ajouter_lignes_sort_de_camp`) et que le fabricant plus bas.
		var bouton_objet := Button.new()
		bouton_objet.name = "Objet_%d" % _compteur_lignes
		bouton_objet.text = "     %s — %s" % [_libelle_objet(perso, objet), cap.nom]
		bouton_objet.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton_objet.focus_mode = Control.FOCUS_NONE
		bouton_objet.tooltip_text = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TIP_VOIR_PEUT") % objet.nom
		# La réserve de l'objet se lit au survol, comme au combat : la liste du camp est étroite.
		var charges := objet.get_charges_texte()
		if not charges.is_empty():
			bouton_objet.tooltip_text += "\n" + charges
		bouton_objet.pressed.connect(_choisir_objet.bind(cle))
		liste_objets.add_child(bouton_objet)

		# La boîte des cibles de cette ligne : c'est elle qu'on montre ou qu'on cache, et elle naît cachée — même
		# boîte que les cibles d'un sort.
		var boite := VBoxContainer.new()
		boite.name = "Cibles_%d" % _compteur_lignes
		boite.add_theme_constant_override("separation", 2)
		boite.visible = cle == _objet_deroule
		liste_objets.add_child(boite)
		_compteur_lignes += 1

		var lancements := LancementsDeCamp.cibles_possibles(cap, perso, membres)
		if lancements.is_empty():
			var aucune := Label.new()
			aucune.text = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT_EMPTY")
			aucune.modulate = COULEUR_INFO
			boite.add_child(aucune)

		for lancement in lancements:
			var bouton := Button.new()
			bouton.name = "Utiliser_%d" % _compteur_objets
			_compteur_objets += 1
			bouton.text = lancement["libelle"]
			bouton.focus_mode = Control.FOCUS_NONE
			# Le bouton reste visible même si la réserve manque : au camp, on peut camper et la reprendre. Même
			# main que la fiche de personnage (voir _ajouter_lignes_sort_de_camp).
			bouton.disabled = not perso.peut_lancer(cap)
			bouton.tooltip_text = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TIP_UTILISER_PORTE") % [objet.nom, perso.nom]
			# Un objet qui touche tout le monde passe par une confirmation, pour éviter une erreur de clic ; un
			# objet à cible simple part au clic, le porteur soigné est nommé. Même règle que les sorts de camp de
			# la fiche (voir _confirmer_sort_de_camp).
			if int(cap.cible) == int(GameConstants.Target.ALL_ALLY):
				bouton.pressed.connect(_confirmer_puis_utiliser.bind(perso, cap, objet, lancement["cibles"]))
			else:
				bouton.pressed.connect(_on_utiliser_objet.bind(perso, cap, objet, lancement["cibles"]))
			# La cible se range dans la boîte de sa ligne, pas dans la ligne : elle apparaît et disparaît avec
			# elle.
			boite.add_child(bouton)

	# Et ses parchemins : une ligne, un bouton. Le geste est celui de la règle (`Parchemins.recopier`), et la
	# ligne n'est proposée que si `Parchemins.peut_recopier` l'autorise (classe capable d'enrichir son grimoire,
	# sort encore inconnu). Pas de boîte de cibles ici, contrairement aux pouvoirs : un parchemin n'a qu'un geste.
	for objet in parchemins:
		var a_recopier := Parchemins.sort_a_recopier(perso, objet)
		if a_recopier == null:
			continue
		var dd := objet.difficulte_de_parchemin()
		var bouton_recopie := Button.new()
		bouton_recopie.name = "Recopier_%d" % _compteur_objets
		_compteur_objets += 1
		bouton_recopie.text = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT") % [
			_libelle_objet(perso, objet), a_recopier.nom,
			Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT_JET") if dd <= 0 else Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT_DD") % dd,
		]
		bouton_recopie.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton_recopie.focus_mode = Control.FOCUS_NONE
		# L'infobulle suit le réglage (voir Options.get_parchemins_survivent_a_l_echec) : ce qu'un échec coûte en
		# dépend, l'écran ne le suppose pas.
		var cout_d_un_echec := Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT_PARCHEMIN_CONSOMME")
		if Options.get_parchemins_survivent_a_l_echec():
			cout_d_un_echec = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT_PARCHEMINS_SURVIVENT_A_L_ECHEC") % (
				FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES))
		bouton_recopie.tooltip_text = (Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TIP_FAIRE_ENTRER")) % [
			a_recopier.nom, perso.nom, cout_d_un_echec
		]
		bouton_recopie.pressed.connect(_on_recopier_parchemin.bind(perso, objet))
		liste_objets.add_child(bouton_recopie)

	# Et les parchemins en attente (voir _parchemins_en_attente) : une ligne, mais aucun bouton — il n'y a qu'à
	# attendre. Le mot vient de la règle (`Parchemins.texte_de_l_attente`), et la ligne existe pour que le
	# parchemin ne semble pas avoir disparu du sac.
	for objet in en_attente:
		var sort := Parchemins.sort_a_recopier(perso, objet)
		if sort == null:
			continue
		var attente := Label.new()
		attente.name = "AttenteRecopie_%d" % _compteur_objets
		_compteur_objets += 1
		attente.text = Traduction.texte("CAMP_OBJETS_DU_MEMBRE_TEXT") % [
			_libelle_objet(perso, objet), sort.nom, Parchemins.texte_de_l_attente(perso, objet)
		]
		attente.modulate = COULEUR_INFO
		liste_objets.add_child(attente)

	return utilisations.size() + parchemins.size() + en_attente.size()


## Les parchemins qu'un membre peut recopier : ceux de son sac qui ont un sort à lui apprendre, et seulement
## s'il en a le droit (voir Parchemins.peut_recopier, qui interroge la CLASSE).
##
## Un modèle, une ligne : deux exemplaires du même parchemin se suivent dans le sac (c'est ainsi que le moteur
## compte les piles) et ne font qu'un choix à l'écran — sinon le second échouerait sur un objet déjà consommé.
func _parchemins_a_recopier(perso: FicheEntite) -> Array[FicheItem]:
	var liste: Array[FicheItem] = []
	for objet in perso.inventaire:
		if objet == null or not Parchemins.peut_recopier(perso, objet):
			continue
		if not liste.has(objet):
			liste.append(objet)
	return liste


## Les parchemins ratés qui attendent leur délai (voir Parchemins.get_delai_restant) : l'objet est encore au sac et
## le sort reste à apprendre, mais les heures n'ont pas passé. Ce sont des lignes muettes, qui ne proposent rien.
func _parchemins_en_attente(perso: FicheEntite) -> Array[FicheItem]:
	var liste: Array[FicheItem] = []
	for objet in perso.inventaire:
		if objet == null or not objet.est_parchemin():
			continue
		if Parchemins.sort_a_recopier(perso, objet) == null:
			continue
		if Parchemins.texte_de_l_attente(perso, objet).is_empty():
			continue
		if not liste.has(objet):
			liste.append(objet)
	return liste


## La clé d'une ligne d'objet : porteur | objet | pouvoir. Les trois, parce que le même modèle porté par deux
## personnages partage sa ressource — et donc son pouvoir : sans le porteur, ouvrir l'un ouvrirait l'autre.
func _cle_d_objet(perso: FicheEntite, objet: FicheItem, cap: FicheCapacite) -> String:
	return "%s|%s|%s" % [perso.nom, str(objet.id), str(cap.id)]


## Ouvrir ou refermer les cibles d'un objet — un seul à la fois, et son choix survit au rafraîchissement. Même
## main que `_choisir_fabricant` : la liste est rebâtie plutôt que de garder des nœuds déjà libérés.
func _choisir_objet(cle: String) -> void:
	_objet_deroule = "" if _objet_deroule == cle else cle
	_rafraichir_objets()


## Le nom d'un objet, suivi de sa pile quand il y en a plusieurs (« Potion de soin ×3 ») : même règle que le
## combat (voir Combat._libelle_objet).
func _libelle_objet(perso: FicheEntite, objet: FicheItem) -> String:
	var exemplaires := perso.get_exemplaires_de(objet)
	if exemplaires > 1:
		return "%s ×%d" % [objet.nom, exemplaires]
	return objet.nom


## Un rang écrit comme on le dit : « 1er », « 2e », « 3e »...
func _rang(index: int) -> String:
	return (
		Traduction.texte("COMMON_RANG_PREMIER_TEXT")
		if index == 0
		else Traduction.texte("COMMON_RANG_ORDINAL_TEXT") % (index + 1)
	)


## Ouvrir le menu des gestes d'un membre (voir `_menu_gestion`) : c'est le menu de la taverne, du donjon et de la
## gestion d'équipe — le même appel, donc les mêmes mots. Il s'ouvre sous le curseur, comme partout ailleurs.
func _on_gerer(perso: FicheEntite) -> void:
	if _menu_gestion == null or GameState.equipe_active == null:
		return
	GestionEquipe.remplir_menu(_menu_gestion, GameState.equipe_active, perso)
	_menu_gestion.position = Vector2i(get_viewport().get_mouse_position())
	_menu_gestion.popup()


## Le geste choisi passe toujours par `GestionEquipe.appliquer`, donc par `GameState`, qui redit la règle avant
## d'agir : le camp ne décide rien, c'est ce qui l'autorise à proposer le même menu qu'un autre écran.
##
## Le camp fait ensuite ce qu'il fait de tout changement d'équipe : il le dit, il sauvegarde, il se redessine et
## il prévient son hôte (voir le signal `equipe_modifiee`).
##
## « Gérer » peut emporter l'équipe entière : le dernier membre parti, elle n'existe plus
## (`GameState.supprimer_equipe_si_vide`). Le camp ne s'en plaint pas, ses listes se vident d'elles-mêmes au
## rafraîchissement.
func _sur_choix_de_gestion(id: int) -> void:
	if _menu_gestion == null or GameState.equipe_active == null:
		return
	var perso: FicheEntite = _menu_gestion.get_meta("perso", null)
	var phrase := GestionEquipe.appliquer(_menu_gestion.get_item_metadata(id), GameState.equipe_active, perso)
	if phrase.is_empty():
		return
	_ecrire_message(phrase, true)
	GameState.sauvegarder_partie()
	_rafraichir()
	equipe_modifiee.emit()


func _get_membres() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	if GameState.equipe_active == null:
		return liste
	for perso in GameState.equipe_active.membres:
		if perso != null:
			liste.append(perso)
	return liste


## ==============================================================================
## ACTIONS
## ==============================================================================


## Monter ou descendre un membre d'un cran. La règle est celle de `GameState.deplacer_membre` ;
## ici, on ne fait que la raconter et rafraîchir l'écran. L'équipe est sauvegardée aussitôt : c'est
## un choix de joueur, et le camp est justement l'endroit où l'on prend ce genre de décision.
func _on_deplacer(perso: FicheEntite, delta: int) -> void:
	var equipe := GameState.equipe_active
	if not GameState.deplacer_membre(equipe, perso, delta):
		_ecrire_message(Traduction.texte("CAMP_DEPLACER_TEXT_PEUT_ALLER") % perso.nom, false)
		return

	var rang: int = equipe.membres.find(perso)
	if rang == 0:
		_ecrire_message(Traduction.texte("CAMP_DEPLACER_TEXT_PASSE_TETE") % perso.nom, true)
	else:
		_ecrire_message(Traduction.texte("CAMP_DEPLACER_TEXT_SINON") % [perso.nom, rang + 1], true)
	GameState.sauvegarder_partie()
	_rafraichir()


## Utiliser un objet au camp : la règle est celle de `LancementsDeCamp`, exactement celle que la fiche de
## personnage suit pour ses sorts de camp. Un CONSOMMABLE quitte le sac en servant (`FicheItem.est_consommable`),
## un objet qui ne se consomme pas reste là et resservira.
##
## La question avant un objet qui touche tout le monde nomme les personnes concernées : une potion de groupe ne se
## boit pas à l'aveugle. La fenêtre vit dans `LancementsDeCamp` (voir `confirmer_sur_les_cibles`, qui explique la
## fenêtre jetable et `exclusive = false`) ; ici on ne dit que son titre, son verbe et ce qui suit la confirmation.
func _confirmer_puis_utiliser(perso: FicheEntite, cap: FicheCapacite, objet: FicheItem, cibles: Array) -> void:
	if perso == null or objet == null:
		return
	LancementsDeCamp.confirmer_sur_les_cibles(
		self, Traduction.texte("CAMP_CONFIRMER_PUIS_UTILISER_TEXT"), Traduction.texte("COMMON_UTILISER_TEXT"),
		objet.get_nom_affiche(), cibles,
		_on_utiliser_objet.bind(perso, cap, objet, cibles)
	)


## L'équipe est sauvegardée aussitôt : ce qui vient d'être bu est un choix de joueur.
func _on_utiliser_objet(perso: FicheEntite, cap: FicheCapacite, objet: FicheItem, cibles: Array) -> void:
	var rapport := LancementsDeCamp.lancer(perso, cap, cibles, objet, GameState.get_regles())
	if not rapport["succes"]:
		# Un parchemin forcé et raté (voir Parchemins.tenter_le_lancement) : le sort n'est pas parti et le
		# parchemin y est resté. L'objet a bel et bien quitté le sac : on sauvegarde et on redessine, comme après
		# un usage réussi.
		if bool(rapport.get("rate_par_le_jet", false)):
			var phrases_ratees: PackedStringArray = rapport["phrases"]
			_ecrire_message(" ".join(phrases_ratees), false)
			GameState.sauvegarder_partie()
			_rafraichir_objets()
			return
		_ecrire_message(Traduction.texte("CAMP_OBJET_TEXT_PEUT_UTILISER") % [perso.nom, objet.nom], false)
		return

	var texte := Traduction.texte("CAMP_OBJET_TEXT_UTILISE") % [perso.nom, objet.nom, cap.nom]
	var phrases: PackedStringArray = rapport["phrases"]
	if not phrases.is_empty():
		texte += " " + "  ".join(phrases)
	if rapport["consomme"]:
		texte += Traduction.texte("CAMP_OBJET_TEXT_NOTE") % objet.nom
	_ecrire_message(texte, true)

	GameState.sauvegarder_partie()
	# Seule la section des objets a bougé (un exemplaire en moins, ou l'objet épuisé).
	_rafraichir_objets()


## Recopier un parchemin au camp. L'écran ne décide rien : `Parchemins.recopier` jette le dé, fait entrer le sort
## au grimoire et consomme le parchemin — réussi comme raté. Ici on dit ce qu'elle a répondu, on sauvegarde, et
## on redessine la section : le parchemin a quitté le sac.
func _on_recopier_parchemin(perso: FicheEntite, objet: FicheItem) -> void:
	if perso == null or objet == null:
		return
	var rapport := Parchemins.recopier(perso, objet)
	_ecrire_message(str(rapport["phrase"]), bool(rapport["reussi"]))
	GameState.sauvegarder_partie()
	_rafraichir_objets()


func _on_camper_pressed() -> void:
	var resultat := Repos.camper(
		_get_membres(), get_chance_rencontre(), GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
	)
	if not resultat.succes:
		_ecrire_message(str(resultat.message), false)
		_rafraichir()
		return

	# Les ressources de camp sont consommées ici (la règle les a comptées, l'écran les retire — comme l'or d'une
	# auberge) : une par membre vivant, et seulement si le camp a bien eu lieu.
	var consommees := int(resultat.get("cout_ressources", 0))
	GameState.ajouter_ressource(GameConstants.RESSOURCE_CAMP, -consommees)

	# Une nuit passe : le camp s'achève à l'aube, et les capacités du jour reviennent
	GameState.dormir_une_nuit()
	GameState.sauvegarder_partie()
	# Le SON GÉNÉRIQUE DU REPOS AU CAMPEMENT (configuration du jeu, voir `ConfigurationPartie.son_repos_campement`),
	# posé PAR-DESSUS la musique de l'étage : celle-ci baisse en fondu le temps qu'il joue, puis remonte
	# (voir `Son.jouer_son_sur_la_musique`), comme le repos de l'auberge.
	Son.jouer_son_sur_la_musique(ConfigurationPartie.get_active().son_repos_campement)

	# Une fois campé, le bloc de campement s'efface : c'est le geste qui le fait disparaître, pas l'ouverture de
	# l'écran, et la place revient à ce qu'on vient y faire (boire, préparer ses sorts, fabriquer). `ouvrir()`
	# le remet pour un campement ultérieur.
	_montrer_le_bloc_de_campement(false)

	var logs: Array = resultat.logs
	var texte := Traduction.texte("CAMP_CAMPER_TEXT_CAMP_INSTALLE")
	if consommees > 0:
		texte += Traduction.texte("CAMP_CAMPER_TEXT_CONSOMMEES") % [
			consommees, GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
		]
	if not logs.is_empty():
		texte += "\n" + "\n".join(logs)
	texte += Traduction.texte("CAMP_CAMPER_TEXT_NOTE") % GameState.temps.get_texte()
	var rencontre := bool(resultat.get("rencontre", false))
	if rencontre:
		texte += Traduction.texte("CAMP_CAMPER_TEXT_RENCONTRE")
	_ecrire_message(texte, not rencontre)

	_rafraichir()
	camp_termine.emit(rencontre)


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
