class_name MenuCamp
extends Control

## Le camp, dans le donjon : s'y reposer, y préparer ses sorts, y consulter ses fiches.
##
## Il ne décide de RIEN : le repos vient de `Repos` (QualiteRepos.camp()) et la préparation
## des sorts de `FicheEntite.memoriser()`. Comme un camp de donjon doit rester risqué,
## c'est le donjon qui décide d'attaquer — sur le signal `camp_termine`.

signal camp_termine(rencontre: bool)
signal fiche_demandee(perso: FicheEntite)
## ⭐⭐⭐ ÉMIS APRÈS UN GESTE DE GESTION (transférer, séparer, retirer un membre) : l'écran qui nous a ouverts
## se rafraîchit — sa liste, ses marqueurs, son panneau de la partie. C'est le MÊME signal, au même mot, que
## `GestionEquipe.equipe_modifiee` : depuis le 24 déc. 2026 le camp fait le geste lui-même (voir _on_gerer),
## et il doit donc le dire comme le fait l'écran de gestion.
signal equipe_modifiee

const COULEUR_INFO := Color(0.82, 0.79, 0.72)
const COULEUR_SUCCES := Color(0.6, 0.95, 0.65)
const COULEUR_ECHEC := Color(1.0, 0.55, 0.5)
const COULEUR_TITRE := Color(1, 0.85, 0.35)

## ⭐⭐⭐ LES NŒUDS DU MILIEU DU CAMP — ceux qui DÉFILENT quand la fenêtre est trop courte (voir
## _tenir_dans_l_ecran). Ce qui n'est pas ici reste en place : l'EN-TÊTE (le titre, où l'on se trouve, ce
## que le camp rend, « Camper ») et le PIED (le message, « Fermer le camp ») — ce dernier doit toujours
## être atteignable, sinon on ne sortirait plus du camp sur un petit écran.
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
## ⭐⭐⭐ LE BOUTON « SAUVEGARDER » DU CAMP (demande de l'auteur, 7 déc. 2026 : « on peut sauvegarder
## manuellement soit à la taverne, soit dans le menu de camp en mode manuel »). Il n'est VISIBLE qu'en mode
## manuel : en hardcore le camp écrit déjà tout seul (voir les appels à GameState.sauvegarder_partie plus
## bas), et un bouton de plus ne dirait rien de vrai.
@onready var btn_sauvegarder: Button = find_child("BtnSauvegarder", true, false)

## Le rang du prochain bouton d'objet, remis à zéro à chaque rafraîchissement : c'est ce qui donne
## aux boutons des noms uniques (Utiliser_0, Utiliser_1...) — l'écran s'y retrouve, et un test aussi.
var _compteur_objets: int = 0
## ⭐⭐⭐ LE RANG DE LA PROCHAINE LIGNE D'OBJET (Objet_0, Objet_1…) et de sa boîte de cibles (Cibles_0…).
## Comme `_compteur_objets`, il repart de zéro à chaque rafraîchissement : les noms sont donc stables, et
## un test peut retrouver la ligne, l'ouvrir et cliquer une cible.
var _compteur_lignes: int = 0
## ⭐⭐⭐ LA LIGNE D'OBJET DÉROULÉE (demande de l'auteur, 9 déc. 2026 : « pour les objets utilisables de
## l'inventaire tu peux reprendre le même principe (un bouton pour l'objet -> clic ouvre la liste des
## cibles) également ? »). C'est le geste du ciblage des sorts de la fiche de personnage, à la lettre.
##
## ⚠️⚠️ LA CLÉ EST UNE CHAÎNE — porteur | objet | pouvoir — ET NON L'OBJET LUI-MÊME : deux potions du même
## modèle portées par deux personnages partagent leur ressource, donc leur pouvoir (le catalogue est
## partagé) ; une clé d'objet ouvrirait les deux lignes d'un seul coup. Et une chaîne survit au
## rafraîchissement, qui rebâtit tout : c'est ce qui permet de boire deux fois de suite.
var _objet_deroule: String = ""

## ⭐⭐⭐ LE MENU DES GESTES, DANS LE CAMP (24 déc. 2026). Demande de l'auteur, devant les deux menus de la
## carte du monde : « le menu camp et gestion d'équipe peuvent être combinés dans le même menu (Camp) — le
## menu gestion d'équipe n'apporte que le bouton Gérer qui pourrait être transféré sur le menu camp (en
## élargissant un peu la fenêtre) ». C'est donc LE MÊME MENU que la taverne, le donjon et la gestion d'équipe :
## `GestionEquipe.remplir_menu` le remplit, `GestionEquipe.appliquer` l'exécute. Le camp n'ajoute AUCUNE règle
## — il apporte la place, et le geste se lit au même mot partout.
var _menu_gestion: PopupMenu = null


func _ready() -> void:
	# ⭐ Le camp est un PANNEAU PAR-DESSUS le donjon (ou la carte) : il prend rang au-dessus de l'écran
	# qu'il recouvre, et laisse la fiche de personnage (z_index 100) devant lui.
	# ⭐⭐⭐ LE CAMP PASSE DEVANT TOUT CE QUE LA CARTE POSE (défaut signalé par l'auteur, capture à l'appui :
	# le drapeau de l'équipe et son cerne s'affichaient EN SURIMPRESSION du menu). Les marqueurs de la carte
	# sont à 50 (le pion) et 40 (le cerne) — voir Worldmap._construire_les_marqueurs : un panneau de menu doit
	# passer devant, sinon on lit l'ordre de l'équipe à travers une hampe de drapeau.
	# ⚠️ ET TOUJOURS DERRIÈRE LA FICHE DE PERSONNAGE (z_index 100), qu'on ouvre DEPUIS le camp.
	z_index = 60
	if btn_camper != null:
		btn_camper.pressed.connect(_on_camper_pressed)
		# ⭐⭐⭐ IL NE PREND PLUS TOUTE LA LARGEUR (demande de l'auteur, 9 déc. 2026 : « le bouton énorme
		# Camper qui occupe toute la largeur, ça peut être optimisé ») : il se rétrécit à la taille de son
		# texte et se range à DROITE. Un bouton large comme l'écran pour deux mots ne disait rien de plus,
		# et le haut du camp respire.
		# ⚠️ Ce n'est PAS la même chose que le cacher : tant qu'on n'a pas campé, c'est par là qu'on campe
		# (voir `_montrer_le_bloc_de_campement`, qui le fait disparaître APRÈS le camp).
		btn_camper.size_flags_horizontal = Control.SIZE_SHRINK_END

	# ⭐⭐⭐ LE MENU DES GESTES D'ÉQUIPE (voir _on_gerer et _menu_gestion) : il vit DANS le camp, et c'est ce
	# qui permet à la carte du monde de n'avoir qu'un seul menu au lieu de deux.
	_menu_gestion = PopupMenu.new()
	_menu_gestion.name = "MenuGestion"
	add_child(_menu_gestion)
	_menu_gestion.id_pressed.connect(_sur_choix_de_gestion)

	if btn_fermer != null:
		btn_fermer.pressed.connect(fermer)
	# ⭐⭐⭐ LE BOUTON « SAUVEGARDER » : il n'existe qu'en mode manuel, où c'est LE geste qui écrit dans le slot
	# du joueur (voir GameState.sauvegarder_manuellement et GameConstants.ModeSauvegarde). En hardcore, le
	# camp écrit déjà tout seul à chaque décision : on le CACHE plutôt que de le griser — un bouton caché ne
	# demande rien, et c'est la même règle qu'à la taverne.
	if btn_sauvegarder != null:
		btn_sauvegarder.visible = GameState.sauvegarde_manuelle()
		if btn_sauvegarder.visible:
			btn_sauvegarder.tooltip_text = "Écrire la partie dans son slot (%d)." % GameState.slot_actuel
			btn_sauvegarder.pressed.connect(_on_sauvegarder_pressed)
	visible = false
	# ⭐⭐⭐ LE CAMP TIENT DANS LA FENÊTRE (voir _tenir_dans_l_ecran) : l'auteur l'a vu « déborder un peu en
	# haut et en bas ».
	_tenir_dans_l_ecran()


## ⭐⭐⭐ SAUVEGARDER DEPUIS LE CAMP — le geste du joueur, en mode manuel seulement (voir btn_sauvegarder).
##
## ⚠️⚠️ `sauvegarder_manuellement` ET NON `sauvegarder_partie` : le premier écrit dans le SLOT du joueur,
## l'autre obéit au mode et n'alimenterait que la sauvegarde automatique — le joueur croirait avoir gardé sa
## partie alors que son slot n'aurait pas bougé d'un octet.
func _on_sauvegarder_pressed() -> void:
	if GameState.sauvegarder_manuellement():
		_ecrire_message("Partie sauvegardée dans le slot %d." % GameState.slot_actuel, true)
	else:
		_ecrire_message("La sauvegarde a échoué.", false)


## Ouvre le camp. `contexte` : où l'on se trouve (affiché sous le titre).
func ouvrir(contexte: String = "") -> void:
	if label_contexte != null:
		label_contexte.text = contexte
	_ecrire_message("", true)
	# La fenêtre a pu changer de taille entre deux camps : on reprend la place disponible.
	_tenir_dans_l_ecran()
	# ⭐⭐⭐ ON REND SON BLOC AU CAMPEMENT À CHAQUE OUVERTURE (voir `_montrer_le_bloc_de_campement`) : il
	# s'efface une fois le camp pris, et un camp peut se reprendre ailleurs, plus tard dans la partie.
	_montrer_le_bloc_de_campement(true)
	# ⭐⭐⭐ ON S'ASSIED SANS RIEN DE DÉROULÉ (même main que `PopupFichePerso.ouvrir`, qui remet son sort de
	# camp choisi à zéro) : le camp est un écran qu'on rouvre souvent, et retrouver une liste ouverte d'il y
	# a dix minutes n'apprendrait rien. Les DEUX listes déroulantes de cet écran sont ici — l'objet, et le
	# fabricant.
	# ⚠️ C'est la SEULE remise à zéro : après une potion bue ou une fabrication, la ligne choisie reste
	# ouverte — c'est ce qui permet d'enchaîner deux soins sans recliquer.
	_fabricant_choisi = null
	_objet_deroule = ""
	_rafraichir()
	visible = true


## ⭐⭐⭐ LE BLOC QUI INITIE LE CAMPEMENT — le mot d'explication du repos, et le bouton « Camper ».
##
## Demande de l'auteur (8 déc. 2026) : « en haut il s'agit juste de l'option pour initier le campement
## normalement on peut le cacher ça pour que ça prenne moins de place et laisser plus de place aux objets
## utilisables ». ⇒ Il s'efface dès que le camp est PRIS (voir `_on_camper_pressed`) et revient à chaque
## ouverture de l'écran : tant qu'on n'a pas campé, c'est par là qu'on campe.
## ⚠️ LE TITRE ET « OÙ L'ON SE TROUVE » RESTENT : ils disent dans QUEL camp on est, et ce n'est pas une
## option — l'en-tête du découpage de `_tenir_dans_l_ecran` les garde en haut de l'écran.
func _montrer_le_bloc_de_campement(montrer: bool) -> void:
	if btn_camper != null:
		btn_camper.visible = montrer
	if label_repos != null:
		label_repos.visible = montrer


## ⭐⭐⭐ LE CAMP DOIT TENIR DANS LA FENÊTRE. L'auteur l'a vu « déborder un peu en haut et en bas », parce que
## le panneau prend la hauteur de son CONTENU — et un camp complet (les sorts, les objets, quatre lignes
## d'ordre, un message de plusieurs lignes) dépasse un écran de 1080, centré de surcroît : il débordait donc
## des DEUX côtés, comme sur sa capture.
##
## ⭐ ON NE TOUCHE NI À LA POLICE NI AU TEXTE : la règle de l'auteur est d'AGRANDIR l'écran, jamais de
## rétrécir ce qu'il dit. Le camp est donc DÉCOUPÉ EN TROIS, comme une boîte de dialogue :
##   • l'EN-TÊTE reste en haut — le titre, où l'on se trouve, ce que le camp rend, « Camper » ;
##   • le MILIEU défile — les sorts, les objets, l'ordre de l'équipe, les fiches ;
##   • le PIED reste en bas — le message et « Fermer le camp », qui doivent TOUJOURS être atteignables.
##
## ⚠️ Le découpage ne se pose qu'UNE fois (l'écran n'est pas reconstruit) : on le reconnaît à la présence du
## défilement. Le reste — la hauteur disponible, et la part que se partagent les deux listes — se repose à
## chaque ouverture, puisqu'une fenêtre peut changer de taille entre deux camps.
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
	# ⭐ LES DEUX LISTES SE PARTAGENT LA PLACE LIBRE, et leur minimum est PETIT : c'est ce qui garantit qu'un
	# camp trop chargé fait défiler son milieu au lieu de déborder — le panneau ne peut plus être forcé à
	# grandir par son contenu.
	for nom_liste in ["ScrollSorts", "ScrollObjets"]:
		var liste := find_child(nom_liste, true, false) as ScrollContainer
		if liste != null:
			# ⭐⭐⭐ LE CAMP N'A QU'UNE BARRE DE DÉFILEMENT, CELLE DU MILIEU (l'auteur, 9 déc. 2026 : « j'ai
			# toujours plusieurs défilements (différents ascenseurs) »).
			# ⚠️⚠️ MA PREMIÈRE CORRECTION ÉTAIT INSUFFISANTE, et pour une raison qui ne se voyait pas dans le
			# code : dans un conteneur, un enfant qui ne s'étend pas reçoit sa taille MINIMALE, jamais celle de
			# son contenu. Ces deux zones restaient donc hautes de 60 px, et dès qu'une liste de sorts ou
			# d'objets dépassait — ce qui arrive tout de suite — SA barre apparaissait dedans. Mesuré par
			# sonde : deux barres visibles, à 60 px de haut, contenu plus grand.
			# ⭐ EN DÉSACTIVANT LE DÉFILEMENT VERTICAL, la même règle joue dans l'autre sens : c'est la hauteur
			# du CONTENU qui devient leur minimum. Elles grandissent donc avec lui, comme toutes les autres
			# sections de cet écran — et c'est le camp, une seule fois, qui défile.
			# ⚠️ La place du milieu garde son minimum à ZÉRO (un défilement n'a jamais forcé personne) : c'est
			# LUI qui garantit qu'un camp trop chargé ne pousse pas le panneau hors de la fenêtre.
			liste.custom_minimum_size = Vector2(liste.custom_minimum_size.x, 0.0)
			liste.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	# La place disponible, moins de quoi respirer : le panneau est CENTRÉ, donc il ne touche aucun bord.
	var place_libre := get_viewport_rect().size.y - 48.0
	panneau.custom_minimum_size = Vector2(
		panneau.custom_minimum_size.x, maxf(panneau.custom_minimum_size.y, place_libre)
	)


func fermer() -> void:
	visible = false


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
## ⭐⭐⭐ LA LISTE SE DÉROULE PAR FABRICANT (demande de l'auteur, 9 déc. 2026 : « plutôt que d'avoir tous les
## objets possibles à fabriquer dans la liste des fabrications, ne serait-il pas plutôt possible d'afficher
## uniquement les boutons des personnages en mesure de fabriquer quelque chose et d'ensuite dérouler un menu
## (un peu comme le ciblage des sorts sur la fiche de personnage) ? »).
##
## ⭐ C'EST LE GESTE DU CIBLAGE DES SORTS DE CAMP, à la lettre (voir
## `PopupFichePerso._ajouter_lignes_sort_de_camp`) : le NOM est un bouton, et sous celui qu'on a choisi
## s'ouvre SA boîte — ses recettes, et seulement les siennes. Une liste de recettes mélangées ne disait pas
## QUI allait s'y mettre ; ici, on choisit d'abord l'artisan, et ses recettes apparaissent dessous.
##
## ⚠️⚠️ AVANT, C'ÉTAIT LA RÈGLE QUI CHOISISSAIT (Artisanat.get_fabricant, « le meilleur total ») et le
## bouton disait « Fabriquer (X) ». Le joueur choisit maintenant — c'est ce que la demande décrit, et un
## personnage moins doué peut donc s'y mettre. La règle, elle, n'a pas bougé : elle vit dans `Artisanat`,
## le camp ne fait que la montrer.
##
## ⭐⭐⭐ L'OPTION APPARAÎT QUAND ELLE SERT (demande de l'auteur, 8 déc. 2026 : « débloquer un crafting doit
## ouvrir une option dans le menu camp ») : tant que personne de l'équipe n'atteint le total de compétence
## qu'une recette demande, il n'y a RIEN — pas un bouton grisé, rien à expliquer.
##
## ⚠️ ELLE SE CONSTRUIT EN CODE et vient JUSTE APRÈS le bloc des objets (l'ordre d'ajout des enfants EST
## l'ordre visuel) : le camp reste un écran de code, il n'y a pas de scène à retoucher pour l'enrichir.
var _section_fabrication: VBoxContainer = null
var _liste_fabrication: VBoxContainer = null
## ⭐⭐⭐ LE FABRICANT DÉROULÉ — un seul à la fois, et son choix SURVIT au rafraîchissement : l'écran se
## rebâtit après chaque fabrication, et refermer la liste à chaque objet fabriqué obligerait à recliquer
## pour le suivant. C'est la même main que `PopupFichePerso._sort_de_camp_choisi`.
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
	# ⚠️ Le fabricant déroulé a pu quitter l'équipe — ou l'équipe a changé : sa boîte ne serait alors jamais
	# bâtie, et on ne garde donc pas la mémoire d'un personnage absent.
	if _fabricant_choisi != null and not fabricants.has(_fabricant_choisi):
		_fabricant_choisi = null
	_section_fabrication.visible = true
	for enfant in _liste_fabrication.get_children():
		_liste_fabrication.remove_child(enfant)
		enfant.queue_free()
	# ⭐ L'ORDRE EST CELUI DE L'ÉQUIPE (c'est celui des lignes d'ordre, plus bas) : l'écran ne retrie pas.
	for index in range(fabricants.size()):
		_ajouter_fabricant(fabricants[index], index, membres)


## LA SECTION, posée une seule fois : un titre, un mot d'explication, et la liste des fabricants.
func _construire_la_section_fabrication() -> bool:
	if liste_objets == null or liste_objets.get_parent() == null:
		return false
	# ⚠️⚠️ DEUX NIVEAUX AU-DESSUS, PAS UN : `ListeObjets` vit dans un `ScrollObjets`, qui vit dans le
	# `VBox` du panneau. Prendre `get_parent()` rendait donc le SCROLL — et la section de fabrication se
	# posait PAR-DESSUS la liste des objets, son titre collé au message « le sac ne porte aucun pouvoir »
	# (défaut vu sur la capture de l'auteur). ⭐ Et c'est la même faute qui empêchait le déplacement plus
	# bas de fonctionner : `Separateur2` est un enfant du VBox, on ne le trouvait pas depuis le scroll.
	var colonne := liste_objets.get_parent().get_parent()
	_section_fabrication = VBoxContainer.new()
	_section_fabrication.name = "SectionFabrication"
	colonne.add_child(_section_fabrication)

	var titre := Label.new()
	titre.text = "FABRICATION"
	titre.modulate = COULEUR_TITRE
	_section_fabrication.add_child(titre)

	var explication := Label.new()
	explication.text = (
		"Un jet de compétence, et le matériel est consommé — réussi ou non.\n"
		+ "Choisis qui s'y met : ses recettes se déroulent sous son nom."
	)
	explication.modulate = COULEUR_INFO
	explication.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# ⚠️ UNE ÉTIQUETTE QUI SE PLIE A BESOIN D'UNE LARGEUR MINIMALE (règle du projet) : sans elle, un parent
	# en ligne lui laisse la place qu'il veut et le texte se plie en un mot par ligne.
	explication.custom_minimum_size = Vector2(320, 0)
	_section_fabrication.add_child(explication)

	_liste_fabrication = VBoxContainer.new()
	_section_fabrication.add_child(_liste_fabrication)

	# ⚠️ L'ORDRE VISUEL : on se glisse juste après le bloc des objets, donc avant « Separateur2 ».
	var suivant := colonne.find_child("Separateur2", true, false)
	if suivant != null:
		colonne.move_child(_section_fabrication, suivant.get_index())
	return true


## UN FABRICANT À L'ÉCRAN : son nom en bouton (il s'ouvre au clic), et sa boîte de recettes juste dessous,
## cachée tant que ce n'est pas lui qu'on regarde.
##
## ⚠️ Le nom du nœud est un RANG (`Fabricant_0`, `Fabricant_1`), comme les lignes d'ordre et les boutons
## d'objet de cet écran : deux personnages pourraient porter le même nom, un rang ne le peut pas.
func _ajouter_fabricant(fabricant: FicheEntite, index: int, membres: Array) -> void:
	var recettes := Artisanat.get_recettes_de(fabricant)

	var titre := Button.new()
	titre.name = "Fabricant_%d" % index
	# ⭐⭐⭐ SON BONUS EST SUR LE BOUTON (demande de l'auteur, 9 déc. 2026 : « afficher le modificateur de la
	# compétence associée à côté du bouton du personnage pour la fabrication avec son bonus, comme ça le
	# joueur voit tout de suite le meilleur disponible ») : plus besoin d'ouvrir chaque liste pour savoir qui
	# est le plus doué — les chiffres sont côte à côte, sur les boutons.
	titre.text = "%s — %d recette%s%s" % [
		fabricant.nom, recettes.size(), "s" if recettes.size() > 1 else "",
		_texte_des_competences(recettes, fabricant),
	]
	titre.alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.focus_mode = Control.FOCUS_NONE
	# ⭐ L'INFO-BULLE DIT D'OÙ VIENT LE CHIFFRE, comme la fiche du héros (get_explication_competence) : c'est
	# le seul endroit où l'on apprend que le modificateur de la caractéristique y est déjà compté. Elle
	# reste courte quand il n'y a rien à expliquer — le bouton se suffit alors à lui-même.
	titre.tooltip_text = "Voir ce que %s sait fabriquer.%s" % [
		fabricant.nom, _origine_des_competences(recettes, fabricant)
	]
	titre.pressed.connect(_choisir_fabricant.bind(fabricant))
	_liste_fabrication.add_child(titre)

	# ⭐ LA BOÎTE DE CE FABRICANT : c'est elle qu'on montre ou qu'on cache, et elle naît cachée tant que ce
	# fabricant n'est pas celui qu'on regarde — la même boîte que les cibles d'un sort de camp.
	var boite := VBoxContainer.new()
	boite.name = "Recettes_%d" % index
	boite.add_theme_constant_override("separation", 2)
	boite.visible = fabricant == _fabricant_choisi
	_liste_fabrication.add_child(boite)

	for recette in recettes:
		_ajouter_recette(recette, fabricant, membres, boite)


## UNE RECETTE, DANS LA BOÎTE DE SON FABRICANT : ce qu'elle coûte, sa compétence, sa difficulté, son temps
## — et le bouton qui la tente, qui dit POURQUOI il est grisé (la maison le fait toujours ainsi, voir le
## bouton « Camper »).
func _ajouter_recette(recette: Dictionary, fabricant: FicheEntite, membres: Array, boite: VBoxContainer) -> void:
	var ligne := HBoxContainer.new()

	var nom := Label.new()
	nom.text = "%s — %s ; %s, DD %s (%.0f h)" % [
		str(recette.get("nom", "")),
		Artisanat.get_texte_couts(recette),
		GameConstants.get_nom_competence(Artisanat.get_competence(recette)),
		str(recette.get("dd", 0)),
		float(recette.get("heures", 0.0)),
	]
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# ⚠️ La largeur minimale : la recette se lit en entier, jamais en un mot par ligne (règle du projet).
	nom.custom_minimum_size = Vector2(300, 0)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(nom)

	# ⚠️ Le bouton s'appelle « Fabriquer » ET NON « Fabriquer (X) » : le nom du fabricant est au-dessus, sur
	# son bouton — c'est justement lui qu'on vient de cliquer.
	var bouton := Button.new()
	bouton.text = "Fabriquer"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.name = "Fabriquer_%s" % str(recette.get("id", ""))
	# ⚠️ Un fabricant qui débloque la recette l'a, par définition (c'est `est_debloquee`) : ce qui peut
	# manquer, c'est de quoi la PAYER — les ressources du camp et les objets des sacs.
	var payable := Artisanat.peut_payer(recette, membres)
	bouton.disabled = not payable
	if not payable:
		bouton.tooltip_text = "Il manque de quoi payer : %s." % Artisanat.get_texte_couts(recette)
	else:
		bouton.tooltip_text = (
			"Tenter « %s » : le matériel sera consommé MÊME en cas d'échec." % str(recette.get("nom", ""))
		)
	bouton.pressed.connect(_on_fabriquer.bind(str(recette.get("id", "")), fabricant))
	ligne.add_child(bouton)

	boite.add_child(ligne)


## Les compétences que CES recettes emploient, sans doublon, dans l'ordre où le catalogue les emploie.
func _competences_de(recettes: Array) -> Array[String]:
	var vues: Array[String] = []
	for recette in recettes:
		var competence := Artisanat.get_competence(recette)
		if not competence.is_empty() and not vues.has(competence):
			vues.append(competence)
	return vues


## ⭐⭐⭐ LES COMPÉTENCES D'UN FABRICANT ET LEUR BONUS, prêts à écrire (demande de l'auteur, 9 déc. 2026 :
## « afficher le modificateur de la compétence associée à côté du bouton du personnage pour la fabrication
## avec son bonus, comme ça le joueur voit tout de suite le meilleur disponible »).
##
## ⚠️⚠️ C'EST `get_total_competence` — LE MÊME NOMBRE QUE LA FICHE DU HÉROS, c'est-à-dire celui que le
## personnage jettera vraiment : la part de la compétence PLUS le modificateur de sa caractéristique (d20),
## ou le bonus que le classeur donne d'un bloc (d100). L'écrire autrement donnerait deux chiffres pour une
## seule chose, et le joueur ne saurait plus lequel croire.
##
## ⚠️ Un fabricant peut avoir des recettes dans DEUX compétences (un clerc aux potions ET aux parchemins) :
## on les nomme toutes les deux, séparées par un point médian.
func _texte_des_competences(recettes: Array, fabricant: FicheEntite) -> String:
	var textes := PackedStringArray()
	for competence in _competences_de(recettes):
		textes.append("%s %s" % [
			GameConstants.get_nom_competence(competence),
			GameConstants.formater_modificateur(fabricant.get_total_competence(competence)),
		])
	return "" if textes.is_empty() else " · " + " · ".join(textes)


## D'OÙ VIENT LE CHIFFRE DU BOUTON (« Médecine : INT +2 »), pour l'info-bulle — la fiche du héros dit
## exactement la même chose (voir `FicheEntite.get_explication_competence`).
##
## ⚠️⚠️ VIDE QUAND LA CARACTÉRISTIQUE N'APPORTE RIEN (modificateur nul, ou système d100 dont le classeur
## donne le bonus d'un bloc) : sans ça, l'info-bulle RÉPÉTERAIT le bouton au lieu de l'expliquer — et une
## bulle qui redit ce qu'on lit déjà ne mérite pas d'être ouverte.
func _origine_des_competences(recettes: Array, fabricant: FicheEntite) -> String:
	var textes := PackedStringArray()
	for competence in _competences_de(recettes):
		var origine := fabricant.get_explication_competence(competence)
		if not origine.is_empty():
			textes.append("%s : %s" % [GameConstants.get_nom_competence(competence), origine])
	return "" if textes.is_empty() else " " + " · ".join(textes)


## OUVRIR OU REFERMER les recettes d'un fabricant — un seul à la fois : c'est la même main que le ciblage
## des sorts de camp (`PopupFichePerso._choisir_sort_de_camp`).
##
## ⚠️ ON REBÂTIT LA LISTE AU LIEU DE TOURNER UN DRAPEAU SUR DES BOÎTES GARDÉES : la section est petite et
## refaite en entier à chaque rafraîchissement, alors qu'un dictionnaire de boîtes devrait se garder des
## nœuds déjà libérés (voir la garde `is_instance_valid` côté fiche). Le clic est rare, le rafraîchissement
## est déjà là.
func _choisir_fabricant(fabricant: FicheEntite) -> void:
	_fabricant_choisi = null if _fabricant_choisi == fabricant else fabricant
	_rafraichir_fabrication()


## ⭐⭐⭐ LE CLIC QUI FABRIQUE : c'est LE PERSONNAGE CHOISI qui s'y met (`Artisanat.tenter`), et non plus le
## meilleur de l'équipe — c'est le sens de la liste déroulée (voir le commentaire de section).
func _on_fabriquer(id_recette: String, fabricant: FicheEntite) -> void:
	var recette := Artisanat.get_recette(id_recette)
	var membres := _get_membres()
	if recette.is_empty() or fabricant == null:
		return
	var fabrication := Artisanat.tenter(fabricant, recette, membres)
	if label_message != null:
		label_message.text = str(fabrication["texte"])
	# ⭐⭐⭐ ON ENREGISTRE APRÈS AVOIR FABRIQUÉ (règle de l'auteur, 8 déc. 2026 : « si on est en hardcore
	# oui il faut sauvegarder »). ⚠️ `sauvegarder_partie` OBÉIT AU MODE : en hardcore elle écrit, en
	# manuel elle ne fait rien — c'est exactement le comportement des autres écritures du camp, et il
	# n'y a donc aucune condition à écrire ici.
	GameState.sauvegarder_partie()
	# ⭐ `_rafraichir` et non la seule section : la fabrication a pu vider une réserve, sortir un objet du
	# sac, et faire avancer l'horloge — les trois se lisent ailleurs sur cet écran.
	_rafraichir()


func _rafraichir_repos() -> void:
	var membres := _get_membres()

	if label_repos != null:
		# ⭐⭐⭐ RESSERRÉ (demande de l'auteur, 9 déc. 2026 : « essayer de resserrer un peu le haut. Le texte
		# sous camp prend 5 lignes avec le bouton énorme Camper qui occupe toute la largeur, ça peut être
		# optimisé, car il nous reste peu de place pour le reste »). TROIS LIGNES AU LIEU DE CINQ, et rien
		# n'est perdu : la phrase de la règle reste intacte, et les trois renseignements — les soins refusés,
		# le coût, le risque — tiennent chacun sur la sienne. Le mot du danger nocturne rejoint la ligne du
		# risque, qui parle de la même chose.
		label_repos.text = (
			"Un camp de fortune rend %s.\n"
			+ "Il ne soigne ni les états ni la mort : pour les blessures, l'auberge ; pour le reste, un temple.\n"
			+ "Coût : %d ressource(s) de camp — une par membre vivant — et il y en a %d en réserve."
			+ " Risque de rencontre : %d %%.%s"
		) % [
			Repos.get_texte_services(QualiteRepos.camp()),
			Repos.cout_en_ressources(membres),
			GameState.get_ressource(GameConstants.RESSOURCE_CAMP),
			get_chance_rencontre(),
			" La nuit, le danger redouble." if GameState.get_facteur_risque_nuit() > 1.0 else "",
		]

	if btn_camper != null:
		# ⭐⭐⭐ LE CAMP COÛTE DES RESSOURCES (demande de l'auteur) : le bouton le dit AVANT le clic, plutôt
		# que de laisser le joueur découvrir le refus après coup.
		var besoin := Repos.cout_en_ressources(membres)
		var en_reserve := GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
		var pret := not membres.is_empty() and en_reserve >= besoin
		btn_camper.disabled = not pret
		if membres.is_empty():
			btn_camper.tooltip_text = "Aucune équipe active."
		elif pret:
			btn_camper.tooltip_text = "Coûte %d ressource(s) de camp (%d en réserve)." % [besoin, en_reserve]
		else:
			btn_camper.tooltip_text = "Il manque %d ressource(s) de camp : %d vivant(s) à coucher, %d en réserve." % [
				besoin - en_reserve, besoin, en_reserve
			]


## La chance d'être surpris pendant le camp : celle du camp (Repos), multipliée la nuit
## (FicheRegion.multiplicateur_nuit). C'est la règle, ici, et non dans l'écran.
func get_chance_rencontre() -> int:
	return mini(100, roundi(float(Repos.CHANCE_RENCONTRE_CAMP) * GameState.get_facteur_risque_nuit()))


## ⭐⭐⭐ LES SORTS À PRÉPARER POUR LA SORTIE : la liste vient de `ListeDePreparation`, et c'est EXACTEMENT
## la même que celle de l'auberge et de la taverne (demande de l'auteur, 9 déc. 2026 : « auberge,
## taverne (hub) et camp »). Ici elle s'affiche EN CLAIR — le camp a la place — et là-bas en popup.
## ⚠️ Une liste vide le DIT et dit pourquoi : une section vide passerait pour un défaut du jeu, et c'est
## ce que l'auteur a signalé avant que son roster ne suive la règle de sa classe.
func _rafraichir_sorts() -> void:
	if liste_sorts == null:
		return

	if ListeDePreparation.remplir(liste_sorts, _get_membres(), _sur_geste_de_preparation):
		return

	var vide := Label.new()
	vide.text = "Personne n'a de sorts à préparer (aucun lanceur qui doive les mémoriser)."
	vide.modulate = COULEUR_INFO
	vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	liste_sorts.add_child(vide)


## Le geste de préparation raconte ce qu'il a fait (voir ListeDePreparation, qui tient la règle), puis
## la liste se refait : les boutons d'un sort qui vient de partir ou d'arriver ne sont plus les mêmes.
func _sur_geste_de_preparation(phrase: String) -> void:
	_ecrire_message(phrase, true)
	_rafraichir_sorts()


## ⭐ L'ORDRE DE L'ÉQUIPE : une ligne par membre, avec de quoi le monter ou le descendre d'un cran.
##
## L'ordre vient de `GameState.equipe_active.membres`, et c'est LUI qui décide de la place de chacun
## dans la disposition du combat — comme les monstres visent d'abord les premières lignes
## (`Combat.choisir_cible_equipe_ponderee` les pèse `MAX_EQUIPES - i`), se mettre en tête est un choix.
## Le déplacement lui-même appartient à `GameState.deplacer_membre` : l'écran ne réordonne rien.
func _rafraichir_ordre() -> void:
	if liste_ordre == null:
		return

	for enfant in liste_ordre.get_children():
		liste_ordre.remove_child(enfant)
		enfant.queue_free()

	var membres := _get_membres()
	if membres.is_empty():
		return

	# ⭐⭐⭐ LE TABLEAU PARTAGÉ (voir TableauPersonnages) — la ligne d'en-tête et les mêmes colonnes que la
	# taverne, l'auberge, le temple et la Gestion d'équipe. C'est la demande de l'auteur (10 déc. 2026) :
	# « si tu parviens à rajouter le tableau pourquoi pas — ça unifie les modèles et ça donne un bon résumé
	# de chaque personnage ». Son camp ne disait qu'un nom : il fallait ouvrir la fiche pour savoir où en
	# était le héros qu'on s'apprête à envoyer sous terre.
	# ⚠️ C'est la ligne d'en-tête qui NOMME les colonnes — « PV » en d20, « HP » en d100 — donc c'est elle
	# qui apprend ce que les nombres sont.
	liste_ordre.add_child(TableauPersonnages.ligne_d_entete())

	for i in range(membres.size()):
		var perso := membres[i]
		var ligne := TableauPersonnages.construire_ligne(
			TableauPersonnages.colonnes(),
			TableauPersonnages.valeurs(perso),
			i,
			perso
		)

		# ⭐⭐⭐ LE RANG DANS SA PROPRE COLONNE, DEVANT LE TABLEAU — comme la Gestion d'équipe, et pour la même
		# raison : collé devant le nom il le faisait TRONQUER (la première colonne du tableau est à largeur
		# fixe), « 2e Guerrier de test » ne s'y lisait plus.
		var rang := Label.new()
		rang.name = "RangMembre%d" % (i + 1)
		rang.text = _rang(i)
		rang.custom_minimum_size = Vector2(26, 0)
		rang.modulate = Color(0.72, 0.70, 0.66)
		ligne.add_child(rang)
		ligne.move_child(rang, 0)

		# ⭐⭐⭐ LE NOM RESTE CLIQUABLE (demande de l'auteur, 8 déc. 2026 : « on remplace les noms des
		# personnages par des noms qu'on peut cliquer pour ouvrir la fiche ») : dans le tableau c'est un
		# bouton plat, et il émet le MÊME signal au même mot que ce camp — `fiche_demandee`, celui que le
		# donjon écoute. ⭐ Son info-bulle est celle des autres écrans (TableauPersonnages.resume) : elle dit
		# ce que les colonnes serrées ne peuvent pas dire — le palier de fatigue, les réserves, « TOMBÉ ».
		var nom := ligne.find_child("Membre_%d" % i, true, false) as Button
		if nom != null:
			nom.tooltip_text = "%s\nVoir la fiche de %s" % [TableauPersonnages.resume(perso), perso.nom]
			nom.pressed.connect(func(): fiche_demandee.emit(perso))

		# ⭐⭐⭐ ET LES DEUX FLÈCHES, au lieu des mots « Monter » / « Descendre » (même demande : « les
		# boutons monter/descendre remplacés par des flèches haut/bas comme sur les autres écrans »). Elles
		# se posent APRÈS le tableau, comme à la taverne : la ligne se lit nom, chiffres, gestes.
		ligne.add_child(_bouton_d_ordre("▲", perso, i, -1, i > 0))
		ligne.add_child(_bouton_d_ordre("▼", perso, i, 1, i < membres.size() - 1))

		# ⭐⭐⭐ ET « GÉRER… », LE GESTE DE LA GESTION D'ÉQUIPE (demande de l'auteur, 24 déc. 2026) : transférer
		# un membre vers une équipe du même endroit, le séparer, ou le rendre à la guilde. ⚠️ Le libellé et le
		# menu sont CEUX DE `GestionEquipe` — le camp ne réécrit ni les mots ni les règles, il pose le bouton
		# au bout de sa ligne, après les flèches d'ordre (nom, chiffres, gestes : la même lecture partout).
		var gerer := Button.new()
		gerer.name = "Gerer_%d" % i
		gerer.text = "Gérer…"
		gerer.focus_mode = Control.FOCUS_NONE
		gerer.tooltip_text = "Transférer %s vers une équipe du même endroit, le séparer, ou le remettre à la guilde." % perso.nom
		gerer.pressed.connect(_on_gerer.bind(perso))
		ligne.add_child(gerer)

		liste_ordre.add_child(ligne)


## Un des deux boutons d'ordre de ce camp. ⚠️⚠️ C'EST LE MÊME DESSIN QUE `GestionEquipe._bouton_d_ordre`,
## À DESSEIN : 34 pixels de large, désactivé aux extrémités plutôt qu'absent (la ligne garde sa forme), et
## une info-bulle qui dit POURQUOI il n'y a rien à faire de ce côté-là. Le dessin ne se partage pas — mais
## les gestes, si : ici c'est `_on_deplacer`, le déplacement du camp.
func _bouton_d_ordre(texte: String, perso: FicheEntite, index: int, pas: int, possible: bool) -> Button:
	var bouton := Button.new()
	bouton.name = "%s_%d" % ["Monter" if pas < 0 else "Descendre", index]
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.disabled = not possible
	if possible:
		bouton.tooltip_text = "Monter %s d'un rang" % perso.nom if pas < 0 \
			else "Descendre %s d'un rang" % perso.nom
	else:
		bouton.tooltip_text = "%s est déjà en tête de l'équipe" % perso.nom if pas < 0 \
			else "%s est déjà en dernier" % perso.nom
	bouton.pressed.connect(_on_deplacer.bind(perso, pas))
	return bouton


## ⭐ LES OBJETS QU'ON PEUT UTILISER AU CAMP : une potion, un remède, un parchemin de soin.
##
## La liste vient de CE QU'ON A SUR SOI (« FicheEntite.get_utilisations_disponibles(true) » : le sac ET les
## objets portés) et non des sorts connus : un
## consommable ne s'équipe pas, donc son pouvoir n'apparaît nulle part ailleurs — pas même dans la
## fiche, qui ne regarde que les objets portés. C'est le pendant, au camp, du bouton « Objets » du
## combat.
##
## ⚠️ Une potion de combat ne figure PAS ici (et un remède de camp ne figure pas au combat) : les deux
## listes sont le même filtre, lu dans l'autre sens. Les cibles, elles, sont celles de
## LancementsDeCamp — les mêmes que la fiche de personnage.
func _rafraichir_objets() -> void:
	if liste_objets == null:
		return

	for enfant in liste_objets.get_children():
		liste_objets.remove_child(enfant)
		enfant.queue_free()

	# ⚠️ LES DEUX COMPTEURS REPARTENT DE ZÉRO : les noms des lignes (Objet_0, Cibles_0…) et ceux des boutons
	# de cible (Utiliser_0…) doivent être les mêmes d'un rafraîchissement à l'autre.
	_compteur_objets = 0
	_compteur_lignes = 0
	var proposes := 0
	for perso in _get_membres():
		proposes += _ajouter_objets_du_membre(perso)

	if proposes == 0:
		var vide := Label.new()
		vide.text = "Rien à utiliser au camp : le sac ne porte aucun pouvoir qui se lance ici."
		vide.modulate = COULEUR_INFO
		vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		liste_objets.add_child(vide)


## Les objets d'UN membre : une ligne par couple (objet, pouvoir), avec un bouton par cible possible.
## Rend le nombre de pouvoirs proposés (0 : ce membre n'a rien à utiliser au camp).
func _ajouter_objets_du_membre(perso: FicheEntite) -> int:
	var utilisations := perso.get_utilisations_disponibles(true)
	# ⭐⭐⭐ LES PARCHEMINS À RECOPIER (voir Parchemins) : ils ne se LANCENT pas, ils s'ÉTUDIENT — la liste des
	# pouvoirs du sac ne les voit donc pas, et c'est ici qu'ils se montrent. ⚠️ Un membre qui n'a QUE ça doit
	# quand même avoir sa ligne : le titre et le compte se calculent sur les deux.
	var parchemins := _parchemins_a_recopier(perso)
	# ⭐⭐⭐ ET CEUX QU'IL A RATÉS, QUI ATTENDENT LEUR DÉLAI (voir Parchemins.get_delai_restant) : l'objet est
	# encore au sac et le sort reste à apprendre, mais il faut laisser passer les heures. Ils ne font pas
	# moins partie de ce membre : sans eux, un membre qui n'a QUE ça n'aurait aucune ligne.
	var en_attente := _parchemins_en_attente(perso)
	if utilisations.is_empty() and parchemins.is_empty() and en_attente.is_empty():
		return 0

	var titre := Label.new()
	titre.text = perso.nom
	titre.modulate = COULEUR_TITRE
	liste_objets.add_child(titre)

	# ⭐⭐⭐ LES MÊMES CIBLES QU'À LA FICHE DE PERSONNAGE (voir LancementsDeCamp.cibles_pour, règle de
	# l'auteur : « il ne peut cibler que les membres de son équipe ou lui-même […] s'il ne fait partie
	# d'aucune équipe, il ne cible que lui-même »). On demande la règle au lieu de la refaire.
	var membres := LancementsDeCamp.cibles_pour(perso)
	for utilisation in utilisations:
		var objet: FicheItem = utilisation["objet"]
		var cap: FicheCapacite = utilisation["capacite"]
		var cle := _cle_d_objet(perso, objet, cap)

		# ⭐⭐⭐ LE NOM DE L'OBJET EST UN BOUTON, ET SES CIBLES S'OUVRENT DESSOUS (demande de l'auteur,
		# 9 déc. 2026 : « un bouton pour l'objet -> clic ouvre la liste des cibles »). C'est le geste du
		# ciblage des sorts de camp de la fiche (`PopupFichePerso._ajouter_lignes_sort_de_camp`), et celui du
		# fabricant juste en dessous : une seule main pour les trois.
		# ⚠️ AVANT, les cinq boutons « Lancer sur… » s'étalaient côte à côte sur toute la largeur, tous
		# ensemble — c'était la ligne la plus encombrée du camp, et elle ne disait pas quel objet on visait.
		var bouton_objet := Button.new()
		bouton_objet.name = "Objet_%d" % _compteur_lignes
		bouton_objet.text = "     %s — %s" % [_libelle_objet(perso, objet), cap.nom]
		bouton_objet.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton_objet.focus_mode = Control.FOCUS_NONE
		bouton_objet.tooltip_text = "Voir sur qui %s peut être utilisé au camp." % objet.nom
		# ⭐ La réserve de l'objet se lit au survol, comme au combat : la liste du camp est étroite.
		var charges := objet.get_charges_texte()
		if not charges.is_empty():
			bouton_objet.tooltip_text += "\n" + charges
		bouton_objet.pressed.connect(_choisir_objet.bind(cle))
		liste_objets.add_child(bouton_objet)

		# ⭐ LA BOÎTE DES CIBLES DE CETTE LIGNE : c'est elle qu'on montre ou qu'on cache, et elle naît cachée
		# tant que cette ligne n'est pas celle qu'on regarde — la même boîte que les cibles d'un sort.
		var boite := VBoxContainer.new()
		boite.name = "Cibles_%d" % _compteur_lignes
		boite.add_theme_constant_override("separation", 2)
		boite.visible = cle == _objet_deroule
		liste_objets.add_child(boite)
		_compteur_lignes += 1

		var lancements := LancementsDeCamp.cibles_possibles(cap, perso, membres)
		if lancements.is_empty():
			var aucune := Label.new()
			aucune.text = "     aucune cible hors combat"
			aucune.modulate = COULEUR_INFO
			boite.add_child(aucune)

		for lancement in lancements:
			var bouton := Button.new()
			bouton.name = "Utiliser_%d" % _compteur_objets
			_compteur_objets += 1
			bouton.text = lancement["libelle"]
			bouton.focus_mode = Control.FOCUS_NONE
			# Le bouton reste visible même si la réserve manque : au camp, on peut camper et le
			# reprendre. C'est la même main que la fiche de personnage (voir _ajouter_lignes_sort_de_camp).
			bouton.disabled = not perso.peut_lancer(cap)
			bouton.tooltip_text = "Utiliser %s (porté par %s)" % [objet.nom, perso.nom]
			# ⭐⭐⭐ UN OBJET QUI TOUCHE TOUT LE MONDE PASSE PAR UNE CONFIRMATION (demande de l'auteur :
			# « tu peux le faire aussi pour les objets, c'est important qu'il y ait une confirmation pour
			# éviter une erreur de clic ! »). Un objet à cible simple part au clic : on vient d'en nommer
			# le porteur soigné, il n'y a rien de plus à confirmer. ⭐ C'est la règle des sorts de camp de
			# la fiche (voir _confirmer_sort_de_camp), appliquée aux objets du sac.
			if int(cap.cible) == int(GameConstants.Target.ALL_ALLY):
				bouton.pressed.connect(_confirmer_puis_utiliser.bind(perso, cap, objet, lancement["cibles"]))
			else:
				bouton.pressed.connect(_on_utiliser_objet.bind(perso, cap, objet, lancement["cibles"]))
			# ⚠️ La cible se range DANS LA BOÎTE de sa ligne, pas dans la ligne elle-même : c'est ce qui la
			# fait apparaître et disparaître avec elle.
			boite.add_child(bouton)

	# ⭐⭐⭐ ET SES PARCHEMINS : une ligne, un bouton — « on peut soit utiliser, soit recopier un parchemin »
	# (règle de l'auteur, 9 déc. 2026). ⚠️ Le geste est celui de la RÈGLE (Parchemins.recopier) : l'écran ne
	# fait que le dire, et il ne propose la ligne QUE si elle a une chance d'aboutir (classe autorisée à
	# enrichir son grimoire, et un sort encore inconnu — c'est `Parchemins.peut_recopier` qui en décide).
	# ⚠️ Pas de boîte de cibles ici, contrairement aux pouvoirs : il n'y a qu'une chose à faire d'un
	# parchemin, et son sort part où il veut.
	for objet in parchemins:
		var a_recopier := Parchemins.sort_a_recopier(perso, objet)
		if a_recopier == null:
			continue
		var dd := objet.difficulte_de_parchemin()
		var bouton_recopie := Button.new()
		bouton_recopie.name = "Recopier_%d" % _compteur_objets
		_compteur_objets += 1
		bouton_recopie.text = "     Recopier %s — %s (%s)" % [
			_libelle_objet(perso, objet), a_recopier.nom,
			"sans jet" if dd <= 0 else "DD %d" % dd,
		]
		bouton_recopie.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton_recopie.focus_mode = Control.FOCUS_NONE
		# ⚠️ LA BULLE DIT VRAI (voir Options.get_parchemins_survivent_a_l_echec) : ce qu'un échec coûte dépend
		# du réglage, et l'écran ne le suppose donc pas.
		var cout_d_un_echec := "⚠️ Le parchemin est consommé, que la recopie réussisse ou non."
		if Options.get_parchemins_survivent_a_l_echec():
			cout_d_un_echec = "⚠️ Un échec laisse le parchemin, mais le sort attend %s." % (
				FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES))
		bouton_recopie.tooltip_text = ("Faire entrer %s dans le grimoire de %s. %s") % [
			a_recopier.nom, perso.nom, cout_d_un_echec
		]
		bouton_recopie.pressed.connect(_on_recopier_parchemin.bind(perso, objet))
		liste_objets.add_child(bouton_recopie)

	# ⭐⭐⭐ ET LES PARCHEMINS EN ATTENTE (voir _parchemins_en_attente) : une ligne, mais AUCUN bouton — il n'y
	# a rien à faire d'autre qu'attendre. Le mot est celui de la règle (`Parchemins.texte_de_l_attente`), et
	# la ligne existe pour que le parchemin ne semble pas avoir disparu du sac.
	for objet in en_attente:
		var sort := Parchemins.sort_a_recopier(perso, objet)
		if sort == null:
			continue
		var attente := Label.new()
		attente.name = "AttenteRecopie_%d" % _compteur_objets
		_compteur_objets += 1
		attente.text = "     Recopier %s — %s (%s)" % [
			_libelle_objet(perso, objet), sort.nom, Parchemins.texte_de_l_attente(perso, objet)
		]
		attente.modulate = COULEUR_INFO
		liste_objets.add_child(attente)

	return utilisations.size() + parchemins.size() + en_attente.size()


## LES PARCHEMINS QU'UN MEMBRE PEUT RECOPIER : ceux de son sac qui ont un sort à lui apprendre, et
## seulement s'il en a le droit (voir Parchemins.peut_recopier, qui interroge la CLASSE).
##
## ⚠️ UN MODÈLE, UNE LIGNE : deux exemplaires du même parchemin se suivent dans le sac (c'est ainsi que le
## moteur compte les piles), et ils ne font qu'un choix à l'écran — sinon deux boutons identiques
## proposeraient le même geste, et le second échouerait sur un objet déjà consommé.
func _parchemins_a_recopier(perso: FicheEntite) -> Array[FicheItem]:
	var liste: Array[FicheItem] = []
	for objet in perso.inventaire:
		if objet == null or not Parchemins.peut_recopier(perso, objet):
			continue
		if not liste.has(objet):
			liste.append(objet)
	return liste


## LES PARCHEMINS QU'IL A RATÉS ET QUI ATTENDENT LEUR DÉLAI (voir Parchemins.get_delai_restant) : l'objet est
## encore au sac et le sort reste à apprendre, mais les heures n'ont pas passé. ⚠️ ILS NE SE COPIENT PAS :
## ce sont des lignes muettes, qui disent seulement pourquoi elles ne proposent rien.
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


## LA CLÉ D'UNE LIGNE D'OBJET : porteur | objet | pouvoir. ⚠️ Les trois, parce que le même modèle porté par
## deux personnages partage sa ressource — et donc son pouvoir : sans le porteur, ouvrir l'un ouvrirait
## l'autre.
func _cle_d_objet(perso: FicheEntite, objet: FicheItem, cap: FicheCapacite) -> String:
	return "%s|%s|%s" % [perso.nom, str(objet.id), str(cap.id)]


## OUVRIR OU REFERMER les cibles d'un objet — un seul à la fois, et son choix survit au rafraîchissement.
## Même main que `_choisir_fabricant` : on rebâtit la liste plutôt que de garder des nœuds qui viennent
## d'être libérés.
func _choisir_objet(cle: String) -> void:
	_objet_deroule = "" if _objet_deroule == cle else cle
	_rafraichir_objets()


## Le nom d'un objet, suivi de sa pile quand il y en a plusieurs (« Potion de soin ×3 ») : c'est la
## MÊME règle que le combat (voir Combat._libelle_objet), car une pile ne se lit pas autrement.
func _libelle_objet(perso: FicheEntite, objet: FicheItem) -> String:
	var exemplaires := perso.get_exemplaires_de(objet)
	if exemplaires > 1:
		return "%s ×%d" % [objet.nom, exemplaires]
	return objet.nom


## Un rang écrit comme on le dit : « 1er », « 2e », « 3e »...
func _rang(index: int) -> String:
	return "1er" if index == 0 else "%de" % (index + 1)


## ⭐⭐⭐ OUVRIR LE MENU DES GESTES D'UN MEMBRE (voir `_menu_gestion`) : c'est le menu de la taverne, du donjon
## et de la gestion d'équipe — le même appel, donc les mêmes mots. Il s'ouvre SOUS LE CURSEUR, comme partout
## ailleurs (une liste qui s'ouvre au coin de l'écran oblige à chercher où elle est).
func _on_gerer(perso: FicheEntite) -> void:
	if _menu_gestion == null or GameState.equipe_active == null:
		return
	GestionEquipe.remplir_menu(_menu_gestion, GameState.equipe_active, perso)
	_menu_gestion.position = Vector2i(get_viewport().get_mouse_position())
	_menu_gestion.popup()


## ⭐⭐⭐ LE GESTE CHOISI. ⚠️ IL PASSE TOUJOURS PAR `GestionEquipe.appliquer` — donc par `GameState`, qui redit
## la règle avant d'agir (voir sa documentation, et Tests/test_morts_et_retrait.gd) : le camp ne décide rien, et
## c'est ce qui l'autorise à proposer le même menu qu'un autre écran.
##
## Le camp fait ensuite ce qu'il fait de TOUT changement d'équipe : il le DIT, il SAUVEGARDE (c'est une décision
## de joueur, et le camp est l'endroit des décisions — comme pour l'ordre des rangs, voir _on_deplacer), il se
## redessine, et il PRÉVIENT son hôte (voir le signal `equipe_modifiee`).
##
## ⚠️⚠️ « GÉRER » PEUT EMPORTER L'ÉQUIPE ENTIÈRE : le dernier membre parti, elle n'existe plus
## (`GameState.supprimer_equipe_si_vide`). Le camp ne s'en plaint pas — ses listes se vident d'elles-mêmes au
## rafraîchissement —, et le geste est annoncé en clair.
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
		_ecrire_message("%s ne peut pas aller plus loin." % perso.nom, false)
		return

	var rang: int = equipe.membres.find(perso)
	if rang == 0:
		_ecrire_message("%s passe en tête de l'équipe." % perso.nom, true)
	else:
		_ecrire_message("%s passe en %de position." % [perso.nom, rang + 1], true)
	GameState.sauvegarder_partie()
	_rafraichir()


## ⭐ UTILISER UN OBJET AU CAMP : la règle est celle de LancementsDeCamp — exactement celle que la
## fiche de personnage suit pour ses sorts de camp. Un CONSOMMABLE quitte le sac en servant
## (FicheItem.est_consommable) ; un objet qui ne se consomme pas reste là et resservira.
##
## ⭐⭐⭐ LA QUESTION AVANT UN OBJET QUI TOUCHE TOUT LE MONDE (demande de l'auteur : « il est important qu'il
## y ait une confirmation pour éviter une erreur de clic ! »). Elle NOMME les personnes concernées — une
## potion de groupe ne se boit pas à l'aveugle, et c'est le dernier moment où l'on voit qui va recevoir quoi.
##
## ⭐⭐ ELLE VIT DANS LancementsDeCamp (nettoyage du 10 déc. 2026) : la fiche de personnage posait la même
## question mot pour mot, et les deux la bâtissaient chacune de son côté. Ici on ne dit que SON titre, SON
## verbe et ce qui suit la confirmation — ⚠️ la fenêtre jetable et `exclusive = false` sont expliqués là-bas.
func _confirmer_puis_utiliser(perso: FicheEntite, cap: FicheCapacite, objet: FicheItem, cibles: Array) -> void:
	if perso == null or objet == null:
		return
	LancementsDeCamp.confirmer_sur_les_cibles(
		self, "Utiliser un objet", "Utiliser", objet.get_nom_affiche(), cibles,
		_on_utiliser_objet.bind(perso, cap, objet, cibles)
	)


## L'équipe est sauvegardée aussitôt : ce qui vient d'être bu est un choix de joueur, et le camp est
## justement l'endroit où l'on prend ce genre de décision.
func _on_utiliser_objet(perso: FicheEntite, cap: FicheCapacite, objet: FicheItem, cibles: Array) -> void:
	var rapport := LancementsDeCamp.lancer(perso, cap, cibles, objet, GameState.get_regles())
	if not rapport["succes"]:
		# ⭐⭐ UN PARCHEMIN FORCÉ ET RATÉ (voir Parchemins.tenter_le_lancement) : ce n'est pas « il ne peut
		# pas » — il a essayé, le sort n'est pas parti, et le parchemin y est resté. C'est la règle qui a
		# parlé, on ne fait que le dire, et l'objet a bel et bien quitté le sac : on sauvegarde et on
		# redessine, comme après un usage réussi.
		if bool(rapport.get("rate_par_le_jet", false)):
			var phrases_ratees: PackedStringArray = rapport["phrases"]
			_ecrire_message(" ".join(phrases_ratees), false)
			GameState.sauvegarder_partie()
			_rafraichir_objets()
			return
		_ecrire_message("%s ne peut pas utiliser %s." % [perso.nom, objet.nom], false)
		return

	var texte := "%s utilise %s (%s) !" % [perso.nom, objet.nom, cap.nom]
	var phrases: PackedStringArray = rapport["phrases"]
	if not phrases.is_empty():
		texte += " " + "  ".join(phrases)
	if rapport["consomme"]:
		texte += "\n%s est consommé : il quitte le sac." % objet.nom
	_ecrire_message(texte, true)

	GameState.sauvegarder_partie()
	# Seule la section des objets a bougé (un exemplaire en moins, ou l'objet épuisé).
	_rafraichir_objets()


## ⭐⭐⭐ RECOPIER UN PARCHEMIN AU CAMP (règle de l'auteur, 9 déc. 2026 : « on peut soit utiliser, soit
## recopier un parchemin »). ⚠️ L'ÉCRAN NE DÉCIDE RIEN : c'est `Parchemins.recopier` qui jette le dé, qui
## fait entrer le sort au grimoire, et qui consomme le parchemin — réussi comme raté. Ici, on dit ce qu'elle
## a répondu, on sauvegarde (le camp est l'endroit des décisions), et on redessine la section : le
## parchemin a quitté le sac.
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

	# ⭐⭐⭐ LES RESSOURCES DE CAMP SONT CONSOMMÉES ICI (la règle les a comptées, l'écran les retire — comme
	# l'or d'une auberge) : une par membre vivant, et seulement si le camp a bien eu lieu.
	var consommees := int(resultat.get("cout_ressources", 0))
	GameState.ajouter_ressource(GameConstants.RESSOURCE_CAMP, -consommees)

	# Une nuit passe : le camp s'achève à l'aube, et les capacités du jour reviennent
	GameState.dormir_une_nuit()
	GameState.sauvegarder_partie()

	# ⭐⭐⭐ UNE FOIS CAMPÉ, LE BLOC DU CAMPEMENT S'EFFACE (demande de l'auteur, 8 déc. 2026 : « en haut il
	# s'agit juste de l'option pour initier le campement normalement on peut le cacher ça pour que ça
	# prenne moins de place et laisser plus de place aux objets utilisables »).
	# ⚠️ C'EST LE GESTE QUI LE FAIT DISPARAÎTRE, PAS L'OUVERTURE DE L'ÉCRAN : tant qu'on n'a pas campé, le
	# bouton ET son mot d'explication sont là — c'est par là qu'on campe. Après, ils n'ont plus rien à dire,
	# et la place revient à ce qu'on vient y faire : boire, préparer ses sorts, fabriquer.
	# ⭐ C'est `ouvrir()` qui les remet, en cas de nouveau campement plus tard dans la partie.
	_montrer_le_bloc_de_campement(false)

	var logs: Array = resultat.logs
	var texte := "Le camp s'installe pour la nuit."
	if consommees > 0:
		texte += "\n%d ressource(s) de camp consommée(s) — il en reste %d." % [
			consommees, GameState.get_ressource(GameConstants.RESSOURCE_CAMP)
		]
	if not logs.is_empty():
		texte += "\n" + "\n".join(logs)
	texte += "\nLe jour se lève : %s." % GameState.temps.get_texte()
	var rencontre := bool(resultat.get("rencontre", false))
	if rencontre:
		texte += "\n\nDes pas lourds se rapprochent du feu..."
	_ecrire_message(texte, not rencontre)

	_rafraichir()
	camp_termine.emit(rencontre)


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_message == null:
		return
	label_message.text = texte
	label_message.modulate = COULEUR_SUCCES if succes else COULEUR_ECHEC
