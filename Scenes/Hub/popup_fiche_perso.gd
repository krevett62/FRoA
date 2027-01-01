class_name PopupFichePerso
extends PanelContainer

## Fiche de personnage, ouverte depuis la taverna (nom cliqué), le donjon (carte d'équipe) ou le
## combat (portrait). Trois modes :
## - normal          : équiper / retirer, donner un objet, renommer, renvoyer, sorts de camp
## - lecture seule   : consultation uniquement ; le détail des objets reste consultable
## - équipement seul : équiper et retirer, rien d'autre — mode du tour de combat « Équipement »
##   (voir Combat._on_btn_equiper_pressed)

signal fiche_modifiee
signal personnage_renvoye(perso: FicheEntite) # Prévient la Taverne de retirer sa carte

## La palette vient de `DescriptionObjet` (qui écrit aussi la description des objets) : une couleur ne se
## règle qu'à un seul endroit. COULEUR_ATTENTION est l'orange de l'avertissement (une charge qui coûte).
const COULEUR_BONUS := DescriptionObjet.COULEUR_BONUS
const COULEUR_MALUS := DescriptionObjet.COULEUR_MALUS
const COULEUR_INFOS := DescriptionObjet.COULEUR_INFOS
const COULEUR_ATTENTION := DescriptionObjet.COULEUR_ATTENTION
## Une résistance jusqu'à 100 % est bleue : elle protège. Au-delà de 100 % elle devient verte (la cible
## absorbe l'élément), en dessous de zéro rouge.
const COULEUR_RESISTANCE := Color(0.55, 0.75, 1.0)
## Couleur du geste sans retour (« Jeter »).
const COULEUR_DANGER := Color(1.0, 0.5, 0.45)

## Nombre de NIVEAUX D'EMPLACEMENTS de sorts : dix, de 0 à 9, comme la taille de `spell_slots_max` sur
## une fiche. Décide du rangement par niveau dans l'onglet Sorts & Pouvoirs.
const NB_NIVEAUX_EMPLACEMENT := 10

## Part maximale de la colonne que l'équipement peut réclamer (voir _ajuster_la_hauteur_de_l_equipement).
## Basse à dessein : treize emplacements prendraient ~570 px et ne laisseraient au sac qu'un objet visible.
## Le bandeau est donc plafonné à un tiers de la colonne, montre environ huit lignes et DÉFILE (c'est un
## ScrollContainer), le sac prend le reste.
const PART_MAX_EQUIPEMENT := 0.35

## De combien on resserre une ligne d'objet, en pixels de chaque côté du texte (voir _resserrer).
const MARGE_ROGNEE := 3.0

# --- Noeuds de la scène ---
@onready var input_nom_perso: LineEdit = find_child("InputNomPerso", true, false)
@onready var btn_renommer_perso: Button = find_child("BtnRenommerPerso", true, false)
## Le bouton portrait du bandeau : il MONTRE le portrait du personnage et sert à le changer — voir
## _rafraichir_le_portrait.
@onready var btn_portrait: Button = find_child("BtnPortrait", true, false)
@onready var btn_renvoyer_perso: Button = find_child("BtnRenvoyerPerso", true, false)
@onready var vue_caracteristiques: RichTextLabel = find_child("LabelStats", true, false)
@onready var vue_status: RichTextLabel = find_child("LabelStatsSecondaires", true, false)
@onready var vue_sorts: RichTextLabel = find_child("LabelStatsEtats", true, false)
@onready var btn_caracteristiques: Button = find_child("BtnOngletFiche", true, false)
@onready var btn_status: Button = find_child("BtnOngletDefenses", true, false)
@onready var btn_sorts: Button = find_child("BtnOngletEtats", true, false)
@onready var liste_equip_perso: VBoxContainer = find_child("ListeEquipement", true, false)
@onready var liste_inv_perso: VBoxContainer = find_child("ListeInventaire", true, false)
## Les deux ascenseurs de la colonne du milieu (voir _ajuster_les_deux_listes) : celui de l'équipement ne
## sert que de secours, celui du sac est le vrai et prend la place qui reste.
@onready var scroll_equip_perso: ScrollContainer = find_child("ScrollEquip", true, false)
@onready var scroll_inv_perso: ScrollContainer = find_child("ScrollInv", true, false)
@onready var label_detail: RichTextLabel = find_child("LabelDetail", true, false)
@onready var label_titre_camp: Label = find_child("LabelTitreCamp", true, false)
@onready var scroll_sorts: ScrollContainer = find_child("ScrollSorts", true, false)
@onready var liste_sorts_hc: VBoxContainer = find_child("ListeSortsHorsCombat", true, false)
@onready var label_msg_equip: Label = find_child("LabelMessageEquip", true, false)
@onready var btn_fermer_fiche: Button = find_child("BtnFermerFiche", true, false)
@onready var confirm_renvoyer: ConfirmationDialog = find_child("ConfirmRenvoyer", true, false)

# --- État ---
var perso_actuel: FicheEntite = null
var mode_lecture_seule: bool = false
## Mode du tour de combat « ÉQUIPEMENT » : équiper et retirer, rien de plus. Les gestes de la taverne
## (montée de niveau, compétences, don, renommage, renvoi, sorts de camp) restent cachés. Les deux
## drapeaux sont indépendants : `mode_lecture_seule` interdit tout, celui-ci n'autorise que le matériel.
var mode_equipement_seul: bool = false
## Mode de l'ARÈNE DE MISE AU POINT : la fiche reste en lecture seule (équipement, sac,
## renommage et sorts de camp restent interdits), mais les boutons de MONTÉE DE NIVEAU et de
## CHOIX DES CAPACITÉS sont actifs et écrivent sur la fiche préparée réelle (voir
## `combat_debug._sur_fiche_choisie`). C'est le seul mode où `mode_lecture_seule` n'interdit
## pas la progression.
var mode_progression_seule: bool = false
## Objet décrit dans le panneau de détail (clic sur une ligne d'équipement ou de sac)
var objet_selectionne: FicheItem = null

## Les deux boutons de voisinage (◀ ▶) dans la ligne du nom : ils passent d'une fiche à l'autre parmi les
## membres de l'équipe (voir _creer_boutons_de_voisinage).
var _btn_perso_precedent: Button = null
var _btn_perso_suivant: Button = null

## Les sorts de camp (voir _ajouter_lignes_sort_de_camp) : la boîte des cibles de chaque sort, et celui dont
## on regarde les cibles — un seul à la fois. Les boutons « Lancer sur … » ne s'affichent qu'une fois le sort
## choisi.
var _sorts_de_camp: Dictionary = {}
var _sort_de_camp_choisi: FicheCapacite = null

## Colonne de gauche : trois vues du même personnage.
##   • Caractéristiques : identité, PV et réserve, défenses, caractéristiques ;
##   • Status           : résistances par type, dons et compétences ;
##   • Sorts & Pouvoirs : tout ce qu'il peut lancer, avec le coût réel de chaque capacité.
## Les noms des nœuds de la scène sont restés ceux d'origine (LabelStats, BtnOngletFiche...).
enum OngletStats { CARACTERISTIQUES, STATUS, SORTS }
var onglet_stats: OngletStats = OngletStats.CARACTERISTIQUES

# Dialogue de don, construit dans le code (la liste des destinataires est dynamique)
var _dialogue_don: AcceptDialog
var _liste_destinataires: VBoxContainer

## La BOURSE D'ÉQUIPE : son bouton (visible là où le lieu offre une auberge), son dialogue et sa liste,
## construits en code comme le dialogue de don — la liste change à chaque geste.
##
## Elle ne s'ouvre qu'à la TAVERNE, et c'est l'APPELANT qui le dit (`bourse_autorisee`) : lui seul sait où
## il est. La règle de `GameState` (« le lieu offre une auberge ET l'équipe y est ») ne suffisait pas, sur la
## carte l'équipe qui vient de quitter la ville étant encore « en ville ». Les deux conditions se cumulent.
var bourse_autorisee: bool = false
var _bouton_bourse: Button
var _dialogue_bourse: AcceptDialog
var _liste_bourse: VBoxContainer

# La MONTÉE DE NIVEAU : un bouton pour la faire, un pour trancher ce qu'elle ouvre. Construits dans le code
# parce que leur VISIBILITÉ est une règle (le MODE DE MONTÉE de la partie, voir GameConstants.ModeMontee).
var _bouton_montee: Button
var _bouton_choix: Button
var _dialogue_choix: AcceptDialog
var _liste_choix: VBoxContainer
## Le bouton « Compétences » et sa fenêtre : ils n'apparaissent que s'il reste quelque chose à
## distribuer (des points de 3e, des compétences à choisir de 4e/5e).
var _bouton_competences: Button
var _selecteur_competences: SelecteurCompetences


func _ready() -> void:
	# Le bouton du portrait : il MONTRE le portrait et l'ouvre au clic (voir _rafraichir_le_portrait).
	if btn_portrait != null and not btn_portrait.pressed.is_connected(_on_btn_portrait_pressed):
		btn_portrait.pressed.connect(_on_btn_portrait_pressed)
	hide()
	if btn_renommer_perso != null:
		btn_renommer_perso.pressed.connect(_on_renommer_perso_pressed)
	if btn_fermer_fiche != null:
		btn_fermer_fiche.pressed.connect(hide)
	if btn_renvoyer_perso != null:
		btn_renvoyer_perso.pressed.connect(_on_btn_renvoyer_pressed)
	if confirm_renvoyer != null:
		confirm_renvoyer.confirmed.connect(_on_confirmation_renvoi)
	if btn_caracteristiques != null:
		btn_caracteristiques.pressed.connect(_on_onglet_stats_pressed.bind(OngletStats.CARACTERISTIQUES))
	if btn_status != null:
		btn_status.pressed.connect(_on_onglet_stats_pressed.bind(OngletStats.STATUS))
	if btn_sorts != null:
		btn_sorts.pressed.connect(_on_onglet_stats_pressed.bind(OngletStats.SORTS))
	# La fiche passe au-dessus de tout, partout où elle s'ouvre (auberge, taverne, donjon, carte, camp).
	z_index = 100
	_creer_dialogue_don()
	_creer_boutons_de_montee()
	_creer_bouton_bourse()
	_creer_dialogue_bourse()
	_creer_boutons_de_voisinage()
	_ajuster_les_deux_listes()


## L'équipement entier, l'inventaire qui défile : les emplacements forment une LISTE FERMÉE, le sac grandit
## sans fin et se parcourt debout.
##
## L'équipement était EXPAND_FILL avec 250 de minimum dans la scène et se faisait rogner au huitième
## emplacement : il prend donc sa HAUTEUR NATURELLE, et l'inventaire garde tout le reste — c'est LUI qui a
## un ascenseur.
##
## La hauteur de l'équipement se règle à chaque REMPLISSAGE (voir _rafraichir_equipement), pas ici : elle suit
## le nombre d'emplacements et la hauteur des lignes du thème.
func _ajuster_les_deux_listes() -> void:
	if vue_caracteristiques != null:
		# Pas de ligne pointillée au survol ; l'info-bulle des paliers de charge reste.
		vue_caracteristiques.hint_underlined = false
	if scroll_equip_perso != null:
		scroll_equip_perso.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# Le cadre suit son contenu à chaque changement : `minimum_size_changed` arrive quand le contenu sait sa
	# taille, et revient chaque fois qu'on équipe ou qu'on retire. Ajusté une seule fois en différé, la
	# première ouverture gardait les 250 px de la scène, les métriques de police n'étant pas encore là.
	if liste_equip_perso != null:
		liste_equip_perso.minimum_size_changed.connect(_ajuster_la_hauteur_de_l_equipement)
	# Il suit aussi la colonne : le plafond du garde-fou dépend de sa hauteur, qui change avec la fenêtre.
	var colonne := scroll_equip_perso.get_parent() as Control
	if colonne != null:
		colonne.resized.connect(_ajuster_la_hauteur_de_l_equipement)
	# Et quand la fenêtre s'affiche : les métriques de police arrivent au premier affichage.
	visibility_changed.connect(_ajuster_la_hauteur_de_l_equipement)
	# Lignes presque jointives (la scène disait 4) : six pixels de moins par emplacement pour le sac.
	if liste_equip_perso != null:
		liste_equip_perso.add_theme_constant_override("separation", 2)
	if scroll_inv_perso != null:
		# Minimum modeste : de quoi lire quelques objets sans manger la colonne.
		scroll_inv_perso.custom_minimum_size.y = 60.0

	# La bande vide en bas de la colonne reste : le corps de la fiche s'arrête avec son contenu.
	# `HBoxContenu.size_flags_vertical = SIZE_EXPAND_FILL` n'y changeait rien à l'écran.


## Passer d'une fiche à l'autre dans l'équipe. L'ORDRE est celui de l'équipe (voir GameState.equipes), le
## même que règle la gestion d'équipe (ses boutons ▲▼). Les boutons se posent dans la ligne du NOM, de part
## et d'autre du champ, sans toucher à la scène.
func _creer_boutons_de_voisinage() -> void:
	if input_nom_perso == null:
		return
	var parent := input_nom_perso.get_parent()
	if parent == null:
		return
	_btn_perso_precedent = _bouton_de_voisinage("◀", -1, Traduction.texte("FICHE_PERSO_BOUTONS_DE_VOISINAGE_TEXT_PRECEDENT"))
	parent.add_child(_btn_perso_precedent)
	parent.move_child(_btn_perso_precedent, input_nom_perso.get_index())
	_btn_perso_suivant = _bouton_de_voisinage("▶", 1, Traduction.texte("FICHE_PERSO_BOUTONS_DE_VOISINAGE_TEXT_SUIVANT"))
	parent.add_child(_btn_perso_suivant)
	parent.move_child(_btn_perso_suivant, input_nom_perso.get_index() + 1)


func _bouton_de_voisinage(texte: String, pas: int, mot: String) -> Button:
	var bouton := Button.new()
	bouton.name = "BtnPerso%s" % ("Precedent" if pas < 0 else "Suivant")
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.tooltip_text = Traduction.texte("FICHE_PERSO_BOUTON_DE_VOISINAGE_TIP") % mot
	bouton.pressed.connect(_fiche_voisine.bind(pas))
	return bouton


## L'équipe dont ce personnage est membre — nulle s'il n'en a aucune, et les deux boutons se cachent alors.
func _equipe_de(perso: FicheEntite) -> PartyData:
	if perso == null:
		return null
	for candidate in GameState.equipes:
		if candidate != null and candidate.membres.has(perso):
			return candidate
	return null


## Montre ou cache les deux boutons, et leur dit QUI ils ouvriront : un bouton muet ne dit pas où il mène.
func _rafraichir_le_voisinage() -> void:
	if _btn_perso_precedent == null or _btn_perso_suivant == null:
		return
	var equipe := _equipe_de(perso_actuel)
	var possible := equipe != null and equipe.membres.size() > 1
	_btn_perso_precedent.visible = possible
	_btn_perso_suivant.visible = possible
	if not possible:
		return
	var rang := equipe.membres.find(perso_actuel)
	if rang < 0:
		return
	_btn_perso_precedent.tooltip_text = Traduction.texte("FICHE_PERSO_BOUTON_DE_VOISINAGE_TIP") % equipe.membres[
		posmod(rang - 1, equipe.membres.size())
	].nom
	_btn_perso_suivant.tooltip_text = Traduction.texte("FICHE_PERSO_BOUTON_DE_VOISINAGE_TIP") % equipe.membres[
		posmod(rang + 1, equipe.membres.size())
	].nom


## Ouvre la fiche du VOISIN, dans le MÊME mode : changer de personnage ne donne pas de nouveaux droits.
## L'ordre est celui de l'équipe, et il BOUCLE : le dernier mène au premier.
func _fiche_voisine(pas: int) -> void:
	if perso_actuel == null:
		return
	var equipe := _equipe_de(perso_actuel)
	if equipe == null or equipe.membres.is_empty():
		return
	var rang := equipe.membres.find(perso_actuel)
	if rang < 0:
		return
	ouvrir(
		equipe.membres[posmod(rang + pas, equipe.membres.size())],
		mode_lecture_seule,
		mode_equipement_seul,
		mode_progression_seule
	)


## Point d'entrée unique, depuis n'importe quelle scène
func ouvrir(
		perso: FicheEntite, lecture_seule: bool = false, equipement_seul: bool = false,
		progression_seule: bool = false
) -> void:
	perso_actuel = perso
	mode_lecture_seule = lecture_seule
	mode_equipement_seul = equipement_seul
	mode_progression_seule = progression_seule
	objet_selectionne = null
	# Un personnage neuf n'hérite pas du sort de camp qu'on regardait sur le précédent.
	_sort_de_camp_choisi = null
	_sorts_de_camp.clear()
	onglet_stats = OngletStats.CARACTERISTIQUES
	label_msg_equip.text = ""

	if perso == null:
		return

	# Renommer et renvoyer sont des gestes de la taverne : le mode « équipement seul » les cache
	# aussi (voir mode_equipement_seul).
	var taverne := not lecture_seule and not equipement_seul and not progression_seule
	input_nom_perso.text = perso.nom
	input_nom_perso.editable = taverne
	# ET LES DEUX BOUTONS DE VOISINAGE : ils n'apparaissent que si le personnage est dans une équipe d'au
	# moins deux membres, et leur info-bulle dit QUI ils ouvriront (voir _rafraichir_le_voisinage).
	_rafraichir_le_voisinage()
	btn_renommer_perso.visible = taverne

	# RENVOYER VAUT AUSSI EN EXPÉDITION : le geste reste celui de la taverne, mais il est disponible en
	# expédition et ses conséquences (définitif, tout l'équipement et l'inventaire du personnage
	# perdu) sont au survol puis dans la confirmation.
	if btn_renvoyer_perso != null:
		btn_renvoyer_perso.visible = taverne
		if taverne:
			var en_exploration := _est_en_exploration(perso)
			btn_renvoyer_perso.disabled = false
			btn_renvoyer_perso.tooltip_text = Traduction.texte("FICHE_PERSO_OUVRIR_TIP_TAVERNE") \
				+ (Traduction.texte("FICHE_PERSO_OUVRIR_TIP_EXPEDITION_EQUIPEMEN") if en_exploration else "")

	_passer_devant()
	rafraichir()
	show()


## La fiche passe devant — et c'est l'ORDRE DES ENFANTS qui le décide, pas le z_index : le z_index ne décide
## que du dessin, un hôte ajouté après la scène (GestionEquipe, voir Worldmap et Dungeon) reste le dernier
## enfant et ramasse les clics. On se remet donc en dernière position À CHAQUE OUVERTURE.
func _passer_devant() -> void:
	var hote := get_parent()
	if hote != null and get_index() != hote.get_child_count() - 1:
		hote.move_child(self, -1)


## ÉCHAP (la touche `Touches.FERMER`) referme la fiche ET consomme la touche : sinon l'écran resté ouvert
## derrière (la gestion d'équipe, le camp) se refermerait aussi.
func _unhandled_input(evenement: InputEvent) -> void:
	if not visible:
		return
	if Touches.est(evenement, Touches.FERMER):
		get_viewport().set_input_as_handled()
		hide()


func rafraichir() -> void:
	if perso_actuel == null:
		return
	# Sa charge AVANT de l'afficher : son sac a pu changer ailleurs (butin, commerce, transfert), et le
	# palier d'encombrement pose les malus (voir Charge, et la ligne de charge de l'en-tête).
	perso_actuel.rafraichir_charge()
	_rafraichir_montee()
	_rafraichir_competences()
	_rafraichir_stats()
	_rafraichir_equipement()
	_rafraichir_inventaire()
	_rafraichir_detail()
	_rafraichir_sorts_de_camp()
	_rafraichir_bourse_d_equipe()


## ==============================================================================
## LA MONTÉE DE NIVEAU : le bouton, et les choix qu'elle ouvre
## ==============================================================================
## Deux boutons greffés sur la fiche : la MONTÉE près du nom (c'est le personnage qui monte), les CHOIX à
## faire près de Fermer. En lecture seule, ils n'apparaissent pas.

func _creer_boutons_de_montee() -> void:
	var ligne_nom := find_child("HBoxNom", true, false) as HBoxContainer
	if ligne_nom != null:
		_bouton_montee = Button.new()
		_bouton_montee.focus_mode = Control.FOCUS_NONE
		_bouton_montee.pressed.connect(_on_monter_de_niveau)
		ligne_nom.add_child(_bouton_montee)

	var ligne_bas := find_child("HBoxBas", true, false) as HBoxContainer
	if ligne_bas != null:
		_bouton_choix = Button.new()
		_bouton_choix.focus_mode = Control.FOCUS_NONE
		_bouton_choix.pressed.connect(_ouvrir_dialogue_choix)
		ligne_bas.add_child(_bouton_choix)

		# Le bouton des compétences vit à côté : même genre d'attente, même endroit.
		_bouton_competences = Button.new()
		_bouton_competences.focus_mode = Control.FOCUS_NONE
		_bouton_competences.pressed.connect(_on_competences_pressed)
		ligne_bas.add_child(_bouton_competences)

	_dialogue_choix = AcceptDialog.new()
	_dialogue_choix.title = Traduction.texte("FICHE_PERSO_BOUTONS_DE_MONTEE_TEXT")
	_dialogue_choix.min_size = Vector2i(560, 480)
	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(540, 440)
	_dialogue_choix.add_child(defilement)
	_liste_choix = VBoxContainer.new()
	_liste_choix.custom_minimum_size = Vector2(530, 0)
	_liste_choix.add_theme_constant_override("separation", 8)
	defilement.add_child(_liste_choix)
	_dialogue_choix.confirmed.connect(rafraichir)
	_dialogue_choix.canceled.connect(rafraichir)
	add_child(_dialogue_choix)


## La fiche autorise-t-elle la PROGRESSION (montée, choix, compétences) ? En mode normal oui ;
## en mode ÉQUIPEMENT non ; en lecture seule uniquement quand l'arène l'a demandé
## (`mode_progression_seule`), où le reste de la fiche demeure verrouillé.
func _peut_progresser() -> bool:
	return not mode_equipement_seul and (not mode_lecture_seule or mode_progression_seule)


## Ce que la fiche propose à chaque rafraîchissement : monter (si la classe, le mode de la PARTIE et l'XP le
## permettent) et trancher les choix en attente.
func _rafraichir_montee() -> void:
	var perso := perso_actuel
	if _bouton_montee != null:
		var possible := perso != null and _peut_progresser() and perso.peut_monter_maintenant()
		_bouton_montee.visible = possible
		if possible:
			_bouton_montee.text = Traduction.texte("FICHE_PERSO_MONTEE_TEXT_POSSIBLE") % (perso.level + 1)
			_bouton_montee.tooltip_text = Traduction.texte("FICHE_PERSO_MONTEE_TIP_POSSIBLE") % [
				perso.xp_actuelle, perso.xp_requis_prochain_niveau()
			]
	if _bouton_choix != null:
		var nombre := perso.choix_en_attente.size() if perso != null else 0
		_bouton_choix.visible = perso != null and _peut_progresser() and nombre > 0
		_bouton_choix.text = Traduction.texte("FICHE_PERSO_MONTEE_TEXT_CHOIX_FAIRE") % nombre
		_bouton_choix.tooltip_text = Traduction.texte("FICHE_PERSO_MONTEE_TIP_DONS_SORTS")


func _on_monter_de_niveau() -> void:
	if perso_actuel == null or not _peut_progresser():
		return
	var logs := perso_actuel.augmenter_niveau()
	label_msg_equip.text = "  ·  ".join(PackedStringArray(logs))
	rafraichir()
	# Une montée ouvre souvent des choix : présentés tout de suite, sans les IMPOSER — le dialogue peut être
	# fermé, et le bouton « Choix à faire » les rouvre tant qu'il en reste.
	if perso_actuel.a_des_choix_en_attente():
		_ouvrir_dialogue_choix()
	elif perso_actuel.utilise_des_points_de_competence() \
			and perso_actuel.get_points_competences_disponibles() > 0:
		# En d100, chaque niveau apporte des points de compétence : la montée les propose tout de suite.
		_on_competences_pressed()


func _ouvrir_dialogue_choix() -> void:
	if _dialogue_choix == null or perso_actuel == null:
		return
	_remplir_dialogue_choix()
	_dialogue_choix.popup_centered()


func _remplir_dialogue_choix() -> void:
	if _liste_choix == null:
		return
	for enfant in _liste_choix.get_children():
		_liste_choix.remove_child(enfant)
		enfant.queue_free()
	if perso_actuel == null or perso_actuel.choix_en_attente.is_empty():
		_titre_de_choix(Traduction.texte("FICHE_PERSO_DIALOGUE_CHOIX_TEXT"))
		return
	for index in range(perso_actuel.choix_en_attente.size()):
		_remplir_un_choix(index)


## Un choix : ce qu'il faut en choisir, puis les candidats — une liste que le MOTEUR a déjà filtrée (ni ce
## qu'on possède déjà, ni ce qui demande un niveau plus haut : voir get_candidats_choix).
func _remplir_un_choix(index: int) -> void:
	var choix: Dictionary = perso_actuel.choix_en_attente[index]
	var type := str(choix.get("type", ""))
	var nombre := int(choix.get("nombre", 1))
	# Les POINTS À RÉPARTIR listent les caractéristiques : mise en forme à part.
	if type == "caracteristique":
		_remplir_choix_de_points(index, nombre)
		return
	# LA VOIE : ses candidats sont des semi-classes, pas des CAPACITÉS, et son clic passe par
	# `choisir_sous_classe`.
	if type == "sous_classe":
		_remplir_choix_de_voie(index)
		return
	var nom_type := (
		Traduction.texte("COMMON_DON_TEXT") if type == "don" else Traduction.texte("COMMON_SORT_TEXT")
	)
	_titre_de_choix(Traduction.texte("FICHE_PERSO_CHOIX_TEXT_CHOISIR") % [
		nom_type,
		Traduction.texte("COMMON_PLURIEL_TEXT") if nombre > 1 else "",
		nombre
	])

	var candidats := perso_actuel.get_candidats_choix(index)
	if candidats.is_empty():
		_titre_de_choix(Traduction.texte("FICHE_PERSO_CHOIX_TEXT_EMPTY"))
		return
	for cap in candidats:
		var bouton := Button.new()
		bouton.text = cap.nom
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.tooltip_text = _description_candidat(cap)
		bouton.pressed.connect(_on_candidat_choisi.bind(index, cap.get_identifiant()))
		_liste_choix.add_child(bouton)


func _description_candidat(cap: FicheCapacite) -> String:
	var morceaux := PackedStringArray()
	morceaux.append(GameConstants.get_nom_categorie_capacite(cap.categorie))
	morceaux.append(Traduction.texte("FICHE_PERSO_DESCRIPTION_CANDIDAT_TEXT") % cap.niveau_requis)
	if cap.cout_mana > 0:
		morceaux.append("%d %s" % [cap.cout_mana, GameConstants.get_nom_reserve_magie()])
	if not cap.description.is_empty():
		morceaux.append(cap.description)
	return " · ".join(morceaux)


## Le moteur range la capacité et décrémente le choix ; le dialogue se redessine et se referme quand il ne
## reste plus rien.
func _on_candidat_choisi(index: int, identifiant: String) -> void:
	if perso_actuel == null:
		return
	var capacite := perso_actuel.choisir_capacite(index, identifiant)
	if capacite == null:
		return
	# En mode PROGRESSION de l'arène, on retient ce qui vient d'un CHOIX DE MONTÉE : si le niveau
	# redescend ensuite, ces capacités sont annulées et les choix se refont au niveau neuf (voir
	# combat_debug._rejouer_la_preparation). Une capacité posée par l'atelier n'entre pas dans
	# cette liste et reste, elle, reportée.
	if mode_progression_seule:
		var choisies: Array = perso_actuel.get_meta(&"capacites_choisies_par_montee", [])
		var cle := capacite.get_identifiant()
		if not choisies.has(cle):
			choisies.append(cle)
		perso_actuel.set_meta(&"capacites_choisies_par_montee", choisies)
	rafraichir()
	if perso_actuel.a_des_choix_en_attente():
		_remplir_dialogue_choix()
	else:
		_dialogue_choix.hide()


## Un CHOIX DE POINTS (voir CroissanceParPoints) : les caractéristiques, leur valeur du moment, un clic par
## point. La liste vient du MOTEUR (FicheEntite.get_stats_choisissables) — les caractéristiques du système de
## la classe, figées au moment de la montée — et le clic passe par le moteur aussi.
func _remplir_choix_de_points(index: int, nombre: int) -> void:
	_titre_de_choix(Traduction.texte("FICHE_PERSO_CHOIX_DE_POINTS_TEXT") % [
		Traduction.texte("COMMON_PLURIEL_TEXT") if nombre > 1 else "", nombre
	])
	for nom_stat in perso_actuel.get_stats_choisissables(index):
		var bouton := Button.new()
		bouton.text = "%s : %d" % [
			GameConstants.get_nom_caracteristique(nom_stat), perso_actuel.get_stat_totale(nom_stat),
		]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.tooltip_text = Traduction.texte("FICHE_PERSO_CHOIX_DE_POINTS_TIP")
		bouton.pressed.connect(_on_caracteristique_choisie.bind(index, nom_stat))
		_liste_choix.add_child(bouton)


## Le CHOIX DE LA VOIE : les semi-classes que la CLASSE ouvre, au niveau de la fiche. Le moteur filtre la liste
## (`get_candidats_sous_classes`) ; le clic passe par `choisir_sous_classe`, qui écrit la voie, donne tout ce
## qu'elle apporte et retire le choix.
func _remplir_choix_de_voie(index: int) -> void:
	_titre_de_choix(Traduction.texte("FICHE_PERSO_CHOIX_DE_VOIE_TEXT_TA_VOIE"))
	var candidats := perso_actuel.get_candidats_sous_classes(index)
	if candidats.is_empty():
		_titre_de_choix(Traduction.texte("FICHE_PERSO_CHOIX_DE_VOIE_TEXT_EMPTY"))
		return
	for def_sous_classe in candidats:
		var bouton := Button.new()
		bouton.text = def_sous_classe.nom
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.tooltip_text = _description_de_voie(def_sous_classe)
		bouton.pressed.connect(_on_voie_choisie.bind(index, def_sous_classe.id))
		_liste_choix.add_child(bouton)


## Ce qu'on lit d'une voie avant de la prendre : ce qu'elle apporte (voir DefinitionSousClasse.get_resume) et
## sa description.
func _description_de_voie(def_sous_classe: DefinitionSousClasse) -> String:
	var morceaux := PackedStringArray()
	morceaux.append(def_sous_classe.get_resume())
	if not def_sous_classe.description.strip_edges().is_empty():
		morceaux.append(def_sous_classe.description.strip_edges())
	return " · ".join(morceaux)


func _on_voie_choisie(index: int, id_sous_classe: String) -> void:
	if perso_actuel == null or not perso_actuel.choisir_sous_classe(index, id_sous_classe):
		return
	rafraichir()
	if perso_actuel.a_des_choix_en_attente():
		_remplir_dialogue_choix()
	else:
		_dialogue_choix.hide()


## Le moteur monte la caractéristique de BASE et décrémente le choix ; le dialogue se redessine et se referme
## quand il ne reste plus rien à répartir.
func _on_caracteristique_choisie(index: int, nom_stat: String) -> void:
	if perso_actuel == null or not perso_actuel.choisir_caracteristique(index, nom_stat):
		return
	rafraichir()
	if perso_actuel.a_des_choix_en_attente():
		_remplir_dialogue_choix()
	else:
		_dialogue_choix.hide()


func _titre_de_choix(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_liste_choix.add_child(label)


## ==============================================================================
## COLONNE 1 : STATISTIQUES
## ==============================================================================

## Le portrait du personnage : le bouton du bandeau le montre et ouvre le choix. Lit
## `FicheEntite.get_portrait()` — le chemin choisi en jeu d'abord, l'icône de la fiche ensuite — et c'est la
## FICHE qui charge.
func _rafraichir_le_portrait() -> void:
	if btn_portrait == null or perso_actuel == null:
		return
	# En LECTURE SEULE, le portrait ne se change pas : le changer ÉCRIT sur la fiche et émet `fiche_modifiee`,
	# qui en combat tactique fait PAYER L'ACTION au héros (voir _sur_equipement_modifie). Le bouton reste
	# visible — il MONTRE le portrait — mais éteint, et un bouton éteint n'émet aucun `pressed`.
	btn_portrait.disabled = mode_lecture_seule
	# Typé : `:=` ne peut rien inférer d'une méthode appelée sur une fiche.
	var portrait: Texture2D = perso_actuel.get_portrait()
	btn_portrait.icon = portrait
	# Un bouton sans icône n'a que son texte : « Portrait… » dit alors ce que le clic fera.
	btn_portrait.text = "" if portrait != null else Traduction.texte("FICHE_PERSO_PORTRAIT_TEXT")


## Ouvre le choix du portrait. La fenêtre n'écrit rien : elle ANNONCE le chemin choisi, rangé ici sur la
## fiche (voir _on_portrait_choisi).
func _on_btn_portrait_pressed() -> void:
	if perso_actuel == null:
		return
	var selecteur := SelecteurDePortrait.new()
	selecteur.fiche = perso_actuel
	selecteur.portrait_choisi.connect(_on_portrait_choisi)
	add_child(selecteur)
	selecteur.popup_centered()
	selecteur.remplir()


func _on_portrait_choisi(chemin: String) -> void:
	if perso_actuel == null:
		return
	perso_actuel.chemin_du_portrait = chemin
	_rafraichir_le_portrait()
	# L'écran qui a ouvert la fiche doit savoir qu'elle a changé (la carte de combat, la taverne).
	fiche_modifiee.emit()


func _rafraichir_stats() -> void:
	_rafraichir_le_portrait()
	if vue_caracteristiques == null:
		return
	# LES INFO-BULLES DES COMPÉTENCES : les lignes de compétences portent un `[hint=…]` du BBCode —
	# voir _texte_onglet_caracteristiques. Godot SOULIGNE les
	# « hint » par défaut : on l'éteint ici, sinon la liste changerait d'aspect alors qu'elle ne gagne
	# qu'une info-bulle.
	vue_caracteristiques.hint_underlined = false
	vue_caracteristiques.text = _texte_onglet_caracteristiques()
	if vue_status != null:
		vue_status.text = _texte_onglet_status()
	if vue_sorts != null:
		vue_sorts.text = _texte_onglet_sorts()
	_actualiser_onglets()


func _on_onglet_stats_pressed(onglet: int) -> void:
	onglet_stats = onglet as OngletStats
	_actualiser_onglets()


## Un onglet actif est un bouton désactivé : le clic ne relance rien, et le repère reste lisible sans couleur.
func _actualiser_onglets() -> void:
	if vue_caracteristiques != null:
		vue_caracteristiques.visible = onglet_stats == OngletStats.CARACTERISTIQUES
	if vue_status != null:
		vue_status.visible = onglet_stats == OngletStats.STATUS
	if vue_sorts != null:
		vue_sorts.visible = onglet_stats == OngletStats.SORTS
	if btn_caracteristiques != null:
		btn_caracteristiques.disabled = onglet_stats == OngletStats.CARACTERISTIQUES
	if btn_status != null:
		btn_status.disabled = onglet_stats == OngletStats.STATUS
	if btn_sorts != null:
		btn_sorts.disabled = onglet_stats == OngletStats.SORTS


## Onglet « Caractéristiques » : le personnage et ce qui le définit — PV, réserve, défenses, caractéristiques.
##
## Les défenses s'écrivent comme le jeu les lit : la CA du d20, les TROIS DÉFENSES DE SAUVEGARDE juste
## après (10 + la sauvegarde, comme la CA vaut 10 + l'armure), et la RM en POURCENTAGE. Le d100 n'a ni CA
## ni sauvegardes : il a ses quatre dérivées.
func _texte_onglet_caracteristiques() -> String:
	var p := perso_actuel
	var lignes := PackedStringArray()
	# Les noms de classe et de race viennent de leurs RESSOURCES, via le catalogue
	# (`DefinitionsPersonnage.nom_de_classe` / `.nom_de_race`) : une ressource sans nom rend une chaîne vide,
	# et la fiche n'écrit alors rien — ni identifiant de repli, ni espace en trop. Si les deux se taisent,
	# la ligne disparaît.
	var identite := PackedStringArray()
	var nom_de_la_classe := DefinitionsPersonnage.nom_de_classe(p.classe)
	if not nom_de_la_classe.is_empty():
		identite.append(nom_de_la_classe)
	var nom_de_la_race := DefinitionsPersonnage.nom_de_race(p.race)
	if not nom_de_la_race.is_empty():
		identite.append(nom_de_la_race)
	if not identite.is_empty():
		lignes.append(" ".join(identite))
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_NIVEAU") % p.level)
	# L'XP : le total ACQUIS, puis le palier du niveau suivant — une XP TOTALE, pas un reste (« 300/900 »
	# se lit « 300 en tout, le niveau suivant à 900 »). Au plafond on le dit au lieu du dernier chiffre.
	# Un MONSTRE n'a pas de classe : pas de ligne du tout, sinon il annoncerait « 0/0 ».
	if p.get_definition_classe() != null:
		if p.plafond_atteint():
			lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_XP_NIVEAU") % p.xp_actuelle)
		else:
			lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_XP_COMPTE") % [
				p.xp_actuelle, p.xp_requis_prochain_niveau()
			])
	lignes.append("")
	# Les PV EMPRUNTÉS se disent : une réserve au-dessus du maximum (« 27/20 ») passerait sinon pour un bug
	# (voir FicheEntite.ajouter_pv_temporaires).
	var emprunt := p.get_pv_temporaires()
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_PV_COMPTE") % [
		p.pv_actuels, p.get_pv_max_totale(),
		"" if emprunt <= 0 else Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_TEMPORAIRES") % emprunt,
	])
	if p.get_mp_max_totale() > 0:
		# La réserve de magie change de nom selon le jeu : TP en d100, MP en d20.
		lignes.append("%s : %d / %d" % [
			GameConstants.get_nom_reserve_magie(), p.mp_actuels, p.get_mp_max_totale(),
		])
	if p.get_sp_max_totale() > 0:
		lignes.append("%s : %d / %d" % [
			GameConstants.get_nom_reserve_sp(), p.sp_actuels, p.get_sp_max_totale()
		])
	# LE DÉPLACEMENT, dans tous les systèmes : lu sur la fiche — `get_vitesse_cases_totale` — et jamais
	# recomposé ici, c'est la même porte que le plateau (`ReglesTactiques.points_de_mouvement`).
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_DEPLACEMENT_CASES") % p.get_vitesse_cases_totale())
	# CE QUI TOUCHE ET CE QUI ENCAISSE, PAR SYSTÈME : le d20 a une classe d'armure et un bonus d'attaque ; le
	# d100 — ET LE SRPG, QUI EN DESCEND — a quatre valeurs dérivées (Att/Mag/Def/Mdf) et aucune classe d'armure.
	if not est_le_d20():
		# Les quatre abrégés se lisent dans le catalogue
		# (GameConstants.ABREVIATIONS_STATS_DERIVEES_D100 / _SRPG).
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("attaque"), p.get_stat_totale("attaque"),
			GameConstants.get_abrege_stat_derivee("magie"), p.get_stat_totale("magie")
		])
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("defense"), p.get_stat_totale("defense"),
			GameConstants.get_abrege_stat_derivee("mdf"), p.get_stat_totale("mdf")
		])
	else:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_CA") % p.get_stat_totale("classe_armure"))
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ATTAQUE") % GameConstants.formater_modificateur(p.get_bonus_attaque_arme()))
		var regles_d20 := ReglesD20.new()
		# LES DÉGÂTS DE L'ARME TENUE, sous l'attaque : ce qu'on touche, puis ce qu'on fait mal. La seconde
		# ligne n'existe que s'il y a une arme en main gauche. Le calcul n'est PAS écrit ici : c'est celui
		# du système de règles (ReglesD20.texte_degats_arme), celui que le combat joue.
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ARME") % regles_d20.texte_degats_arme(p))
		if p.get_arme_secondaire() != null:
			lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ARME_GAUCHE") % regles_d20.texte_degats_arme(p, true))
		# L'INITIATIVE : le bonus TOTAL, modificateur de Dextérité compris, calculé par le système de règles
		# (ReglesD20.bonus_initiative), celui que le combat ajoute à son d20. Le d100 ne la lit pas ici : sa
		# formule est celle de ReglesD100.jet_initiative, sur l'Agilité.
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_INITIATIVE") % GameConstants.formater_modificateur(
			regles_d20.bonus_initiative(p)
		))
		# LES DÉGÂTS : ce que le personnage ajoute à tout ce qu'il inflige, coup d'épée comme sort. Affiché
		# même à zéro, comme l'initiative : une ligne qu'on cherche ne doit pas apparaître selon la valeur.
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_DEGATS") % GameConstants.formater_modificateur(p.get_stat_totale("degats")))
		# Les trois défenses de sauvegarde viennent juste après la CA, sous la forme « le modificateur, puis
		# la valeur » : VIG +3 (13) se lit « 10 + 3 ».
		for entree in get_defenses_de_sauvegarde():
			lignes.append("%s %s (%d)" % [
				entree[0],
				GameConstants.formater_modificateur(p.get_stat_totale(entree[1])),
				regles_d20.valeur_defense_de_sauvegarde(p, entree[1]),
			])
	# Le SRPG n'annonce pas de NOMBRE d'attaques : ses coups viennent de l'écart de Speed (voir
	# ReglesStrategiques). « Attaques : n » (le nombre de coups) et « Attaque : +n » (ce qui TOUCHE, en d20)
	# sont deux choses différentes.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.SRPG:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ATTAQUES") % p.get_nb_attaques())
	# La FATIGUE n'existe pas en d100 (le système l'ignore, voir Fatigue) et est toujours là en d20, même à zéro.
	if Fatigue.est_geree():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_GEREE") % Fatigue.get_texte(p.fatigue))
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_ETATS") % _texte_etats(p))
	lignes.append("")
	# Les caractéristiques du système, puis la RM : c'est un POURCENTAGE de chances de résister, pas un
	# modificateur — d'où son signe « % ». La forme de chaque caractéristique est écrite dans
	# _valeur_avec_bonus. Ce qui suit la boucle est de la même FAMILLE : la RM, la dissimulation, puis les
	# résistances de sorts du d20 — des défenses de la personne, pas par type de dégâts (onglet Status).
	for entree in get_caracteristiques_affichees():
		var cle: String = entree[1]
		lignes.append("%s : %s" % [entree[0], _valeur_avec_bonus(p, cle)])
	# LES SIX VALEURS DE COMBAT DU SRPG, juste sous ses sept caractéristiques : PRE, ESQ, CRT, EVI, PWR,
	# RFL. Elles se calculent DANS LES RÈGLES (voir ReglesStrategiques), pas ici, et remplacent la RM et la
	# DIS. Les sigles se lisent dans le catalogue (GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG).
	if est_le_srpg():
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("precision"), ReglesStrategiques.precision(p),
			GameConstants.get_sigle_valeur_de_combat("esquive"), ReglesStrategiques.esquive(p)
		])
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("critique"), ReglesStrategiques.critique(p),
			GameConstants.get_sigle_valeur_de_combat("evitement"), ReglesStrategiques.evitement(p)
		])
		lignes.append("%s : %d   %s : %d" % [
			GameConstants.get_sigle_valeur_de_combat("puissance_magique"), ReglesStrategiques.puissance_magique(p),
			GameConstants.get_sigle_valeur_de_combat("reflet_magique"), ReglesStrategiques.reflet_magique(p)
		])
	# RM, RM états et DIS sont MASQUÉES EN SRPG : ce système ne résiste pas à la magie par un pourcentage,
	# il l'esquive par sa Résistance (voir RFL et les six valeurs de combat). Hors SRPG elles s'écrivent
	# TOUJOURS : « RM états : 0 % » dit quelque chose, là où une ligne absente laisse un doute. RM états
	# vise les sorts qui INFLIGENT un état (voir FicheEntite.statuts_resistance).
	if not est_le_srpg():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_RM") % p.get_stat_totale("mr"))
	if not est_le_srpg():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_RM_ETATS") % p.get_stat_totale("statuts_resistance"))
	if not est_le_srpg():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_DIS") % p.get_stat_totale("dissimulation"))
	# LES RÉSISTANCES DE SORTS, du d20 SEUL : SR/PEN puis DR/ER, comme le moteur les porte (PEN est le
	# pendant OFFENSIF de SR). Le d100 et le SRPG ne les ont pas.
	if est_le_d20():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_SR_PEN") % [
			p.get_stat_totale("sr"), p.get_stat_totale("penetration_sorts")
		])
		# Le niveau et la matière s'écrivent ENTRE PARENTHÈSES sur la même ligne, et seulement s'ils sont
		# renseignés (voir `FicheEntite.drlevel`, `.drmatiere`, `.erlevel`) : « DR : 5 (Magique, Argentée) ».
		# L'ER s'écrit en POURCENTAGE (elle prend une PART des cinq éléments, la DR retire des POINTS aux
		# trois physiques) et n'a pas de matière.
		var morceaux_de_la_dr := PackedStringArray()
		if p.drlevel > 0:
			morceaux_de_la_dr.append(GameConstants.get_nom_rarete(p.drlevel))
		if p.drmatiere != GameConstants.Matiere.AUCUNE:
			morceaux_de_la_dr.append(GameConstants.get_nom_matiere(p.drmatiere))
		var niveau_dr := "" if morceaux_de_la_dr.is_empty() else " (%s)" % ", ".join(morceaux_de_la_dr)
		var niveau_er := "" if p.erlevel <= 0 else " (%s)" % GameConstants.get_nom_rarete(p.erlevel)
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_DR_ER") % [
			p.get_stat_totale("dr"), niveau_dr, p.get_stat_totale("er"), niveau_er
		])
	lignes.append("")
	# LA LIGNE DE CHARGE, colorée et outillée : le second chiffre est celui de la SURCHARGE (voir
	# Charge.get_texte), la COULEUR crie le palier, et le SURVOL détaille les seuils, malus et rythme de marche.
	# En SRPG elle s'appelle « INVENTAIRE » : ce jeu n'a ni fatigue ni charge, seulement une limite d'objets
	# (GameConstants.INVENTAIRE_MAX_SRPG), et la couleur ne s'allume que sur un dépassement.
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.SRPG:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_INVENTAIRE") % _l_inventaire_en_couleur(p))
	else:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_CHARGE") % [
			Charge.get_detail_des_paliers(p), _charge_en_couleur(p)
		])
	# L'or de la PARTIE (`GameState.gold`) n'est pas affiché ici : il l'est sur le bandeau principal, à
	# l'auberge, au temple, au marché et en tête de la taverne.

	return "\n".join(lignes)


## La valeur d'une statistique, telle qu'elle se lit — différente selon les systèmes.
##
## En d20 : « 17 (+3) [+1] ». Le TOTAL d'abord, puis deux nombres :
##   • (+3) — ce que la caractéristique APPORTE aux jets : (valeur − 10) / 2 ;
##   • [+1] — ce qui MODIFIE la valeur de base : objet équipé, état, don passif.
##
## En d100 — ET EN SRPG, qui en descend : « 17 [+1] ». Ces systèmes ne dérivent pas de modificateur de
## caractéristique (la valeur brute EST ce qu'on compare) : les crochets gardent ce qui la MODIFIE (objet
## équipé, état, don passif). La couleur suit le SIGNE de chaque nombre (vert quand ça ajoute, rouge quand
## ça retire, rien à zéro).
func _valeur_avec_bonus(p: FicheEntite, cle: String) -> String:
	var bonus := p.get_bonus_de_stat(cle)
	if not est_le_d20():
		return "%d %s" % [
			p.get_stat_totale(cle),
			_colorer("[%s]" % GameConstants.formater_modificateur(bonus), bonus),
		]
	var modificateur := p.get_modificateur(cle)
	return "%d %s %s" % [
		p.get_stat_totale(cle),
		_colorer("(%s)" % GameConstants.formater_modificateur(modificateur), modificateur),
		_colorer("[%s]" % GameConstants.formater_modificateur(bonus), bonus),
	]


## La ligne de charge colorée : VERT léger, ORANGE encombré, ROUGE surchargé.
##
## La couleur ne compte PAS les paliers : elle se DÉDUIT de ce qu'ils coûtent — celui qui cloue sur place
## est rouge, celui qui fait payer est orange, celui qui ne coûte rien est vert.
func _charge_en_couleur(p: FicheEntite) -> String:
	var palier := Charge.get_palier(p)
	var teinte := COULEUR_BONUS
	if palier.bloque_le_pas:
		teinte = COULEUR_MALUS
	elif not palier.effets.is_empty():
		teinte = COULEUR_ATTENTION
	return "[color=#%s]%s[/color]" % [teinte.to_html(false), Charge.get_texte(p)]


## Le sac du SRPG, en une ligne (voir la ligne d'inventaire de la colonne de gauche) : « 3 / 6 », rouge
## au-delà de la limite. Le compte vient de Charge.get_charge(), la fonction qui compte les objets dans tous
## les systèmes. Pas de paliers ici, donc pas d'info-bulle.
static func _l_inventaire_en_couleur(p: FicheEntite) -> String:
	var portes: int = int(Charge.get_charge(p))
	var texte: String = "%d / %d" % [portes, GameConstants.INVENTAIRE_MAX_SRPG]
	if portes <= GameConstants.INVENTAIRE_MAX_SRPG:
		return texte
	return "[color=#%s]%s[/color]" % [COULEUR_MALUS.to_html(false), texte]


## Colore une valeur et son signe : vert ce qui aide, rouge ce qui nuit, et rien du tout à zéro — c'est
## l'absence de couleur qui dit « rien à signaler ».
func _colorer(texte: String, valeur: int) -> String:
	if valeur > 0:
		return "[color=#%s]%s[/color]" % [COULEUR_BONUS.to_html(false), texte]
	if valeur < 0:
		return "[color=#%s]%s[/color]" % [COULEUR_MALUS.to_html(false), texte]
	return texte


## Onglet « Status » : ce qui encaisse par type de dégâts, et ce qui tient le personnage debout.
##
## Une SEULE liste par type, celle des résistances, colorée selon ce qu'elle dit et portant son mot sur
## chaque ligne (« vulnérable » sous zéro, « résistant » jusqu'à 100 %, « immunisé » à 100 %, « absorbe »
## au-delà). Les types parcourus sont ceux du SYSTÈME de la partie (15 en d20, 24 en d100).
##
## Les résistances de SORTS du d20 (SR/PEN, DR/ER) sont sur Caractéristiques. Ici : les états en cours,
## les immunités, les résistances par TYPE, les réductions, les dons et les compétences.
func _texte_onglet_status() -> String:
	var p := perso_actuel
	var lignes := PackedStringArray()
	var en_d100 := GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100

	# Les états en cours (Poison, Bénédiction...) : c'est ce qu'on veut voir en premier,
	# juste avant les tableaux de chiffres.
	var effets := p.get_effets_actifs()
	lignes.append(Traduction.texte("FICHE_PERSO_SECTION_ETATS_EN_COURS_TITLE"))
	if effets.is_empty():
		lignes.append(Traduction.texte("COMMON_AUCUN_MINUSCULE_TEXT"))
	else:
		for entree in effets:
			lignes.append("%s  %s — %s" % [
				entree.sigle, entree.texte,
				Traduction.texte("COMMON_FAVORABLE_TEXT") if entree.positif else Traduction.texte("COMMON_SUBI_TEXT")
			])
	lignes.append("")

	# LES IMMUNITÉS : les états que ses dons empêchent de prendre (le sommeil d'un elfe). La
	# section ne paraît que s'il y en a : c'est assez rare pour ne pas mériter un « aucune » sur
	# toutes les fiches du jeu.
	var immunites := p.get_immunites()
	if not immunites.is_empty():
		lignes.append(Traduction.texte("FICHE_PERSO_SECTION_IMMUNITES_TITLE"))
		for id_immunise in immunites:
			var statut_immunise := Statuts.get_statut(id_immunise)
			lignes.append(statut_immunise.nom if statut_immunise != null else id_immunise)
		lignes.append("")

	# Ce qui encaisse : une ligne par type qui a quelque chose à dire, les autres n'existent
	# pas pour ce personnage et n'encombrent pas la vue.
	lignes.append("[b]%s[/b]" % Traduction.texte("ADVERSAIRE_SECTION_RESISTANCES_TITLE"))
	var quelque_chose := false
	for type_degat in _types_de_defense(p):
		var ligne := _ligne_de_defense(p, type_degat)
		if not ligne.is_empty():
			lignes.append(ligne)
			quelque_chose = true
	# ET CE QU'ON N'A PAS PU LIRE se dit : une clé mal écrite (le NOM du type au lieu de sa clé)
	# ne compte pas pour le moteur, et la taire ferait croire à une résistance qui n'agit pas.
	for cle in _cles_de_type_inconnues(p):
		lignes.append(Traduction.texte("FICHE_PERSO_CLE_DE_TYPE_INCONNUE_TEXT") % cle)
		quelque_chose = true
	if not quelque_chose:
		lignes.append(Traduction.texte("COMMON_AUCUNE_MINUSCULE_TEXT"))
	lignes.append("")

	# Les réductions (des points retirés aux dégâts) : le d100 n'en utilise pas.
	if not en_d100:
		_ajouter_section_par_type(lignes, Traduction.texte("FICHE_PERSO_SECTION_REDUCTIONS_TITLE"), _totaux_reductions(p), "", true)
		lignes.append("")

	# Les dons s'écrivent sous « TRAITS & DONS », à la suite des sorts (voir _ajouter_les_traits_et_dons).
	# `_dons` reste dans le fichier mais n'est plus appelé ici.

	var competences_du_systeme := Competences.get_toutes(int(GameState.systeme_de_regles))
	if not competences_du_systeme.is_empty():
		lignes.append(Traduction.texte("FICHE_PERSO_SECTION_COMPETENCES_TITLE"))
		# On parcourt le CATALOGUE du système joué : en ajouter une ne touche pas cet écran. Chaque bonus se
		# lit par get_bonus_competence, le point UNIQUE du moteur — dons et états y sont comptés.
		for fiche_competence in competences_du_systeme:
			var id_competence := fiche_competence.id
			# Forme en d20 : « Athlétisme (FOR): +5 - M » — le nom, la CARACTÉRISTIQUE qui s'ajoute au dé, le
			# bonus total, puis le SIGLE du degré (voir get_marque_competence). En d100 la valeur de la
			# compétence EST son total (stat brute + compétence + bonus), sans signe : « Nom : 12 ».
			var ligne := ""
			if en_d100:
				ligne = "%s : %d" % [
					fiche_competence.get_nom_affiche(), p.get_total_competence(id_competence)
				]
			else:
				var abrege := GameConstants.get_abrege_stat(
					GameConstants.get_stat_caracteristique_competence(id_competence)
				)
				ligne = "%s (%s): %s" % [
					fiche_competence.get_nom_affiche(), abrege,
					GameConstants.formater_modificateur(p.get_total_competence(id_competence))
				]
			# Le SEUL sigle est le degré : D, M et E disent ce que le nombre VAUT (ils entrent dans son calcul),
			# alors que « hors classe » ne le change pas d'un point. Une compétence nue se dit tout court.
			var marque := p.get_marque_competence(id_competence)
			if not marque.is_empty():
				ligne += " - " + marque
			# L'INFO-BULLE : chaque ligne de compétence porte ce qu'elle SERT, au survol, par la balise
			# `[hint]` du BBCode. Le TEXTE VIENT DE LA FICHE (voir FicheCompetence.get_usages_affiches).
			# Pas de guillemet double dans un texte d'info-bulle : la balise ne sait pas les échapper.
			lignes.append(
				"[hint=\"%s\"]%s[/hint]" % [fiche_competence.get_usages_affiches(), ligne]
			)
		lignes.append(_etat_competences(p))

	return "\n".join(lignes)


## Comment on paie une compétence suit le SYSTÈME et l'ÉDITION DE LA FICHE, jamais ce que la CLASSE déclare :
## en d100 (et SRPG), toujours des POINTS (pas de maîtrise hors d20) ; en d20, la 3e paie en points et les
## 4e/5e choisissent des maîtrises. Même règle que le sélecteur (voir SelecteurCompetences._ecrire_etat).
##
## Rend { "nombre": int, "points": bool } — vide quand il n'y a rien à distribuer.
func _reste_a_distribuer(p: FicheEntite) -> Dictionary:
	if p.utilise_des_points_de_competence():
		var points := p.get_points_competences_disponibles()
		return {"nombre": points, "points": true} if points > 0 else {}
	var choix := p.get_competences_maitrisables_restantes()
	return {"nombre": choix, "points": false} if choix > 0 else {}


## Ce qu'il RESTE à distribuer, écrit tel quel. Le bouton « Compétences » qui apparaît à côté de « Fermer »
## ouvre le sélecteur.
func _etat_competences(p: FicheEntite) -> String:
	var reste := _reste_a_distribuer(p)
	if reste.is_empty():
		return ""
	var nombre: int = reste["nombre"]
	if bool(reste["points"]):
		return Traduction.texte("FICHE_PERSO_ETAT_COMPETENCES_TEXT_POINTS_REPARTIR") % nombre
	return Traduction.texte("FICHE_PERSO_ETAT_COMPETENCES_TEXT_COMPETENCES_CHOISIR") % nombre


## Le bouton « Compétences » : n'apparaît que s'il y a VRAIMENT quelque chose à faire, et dit combien. Le mot
## suit la même règle que la ligne de l'onglet Status (voir _reste_a_distribuer).
func _rafraichir_competences() -> void:
	if _bouton_competences == null or perso_actuel == null:
		return
	var reste := _reste_a_distribuer(perso_actuel)
	var a_faire := not reste.is_empty() and _peut_progresser()
	_bouton_competences.visible = a_faire
	if not a_faire:
		return
	var nombre: int = reste["nombre"]
	if bool(reste["points"]):
		_bouton_competences.text = Traduction.texte("FICHE_PERSO_COMPETENCES_TEXT_COMPETENCES_POINT") % [
			nombre, Traduction.texte("COMMON_PLURIEL_TEXT") if nombre > 1 else ""
		]
	else:
		_bouton_competences.text = Traduction.texte("FICHE_PERSO_COMPETENCES_TEXT_SINON") % nombre


func _on_competences_pressed() -> void:
	if perso_actuel == null or not _peut_progresser():
		return
	if _selecteur_competences == null:
		_selecteur_competences = SelecteurCompetences.new()
		add_child(_selecteur_competences)
		# La fiche se rafraîchit quand la fenêtre se ferme : bonus, onglet Status et bouton suivent.
		_selecteur_competences.termine.connect(rafraichir)
	_selecteur_competences.ouvrir(perso_actuel, Traduction.texte("FICHE_PERSO_COMPETENCES_TEXT_COMPETENCES") % perso_actuel.nom)


## La marque de préparation d'un sort :
##   • « †  » — préparé : il part aujourd'hui (voir FicheEntite.est_memorise) ;
##   • « ›  » — écrit pour le prochain repos, pas encore actif (voir est_prevu) ;
##   • rien — connu et non préparé : la liste garde TOUT, seule la marque dit ce qui part.
##
## Rien pour un lanceur qui ne prépare pas ses sorts. Les deux glyphes (U+2020 et U+203A) sont DANS la police
## du jeu, contrairement aux coches et formes géométriques (U+2713, U+2714, U+2717, U+25CF, U+25B2, U+2605),
## que le moteur tire de sa POLICE DE SECOURS : un `has_char` faux ne veut pas dire « ça ne s'affichera pas »,
## mais « ce ne sera pas la police du jeu ».
const MARQUE_PREPARE := "†  "
const MARQUE_A_PREPARER := "›  "
## La légende tient en deux lignes courtes, la coupure est écrite : plus longue, elle se casserait au milieu
## de la parenthèse sur la colonne étroite.
const LEGENDE_DES_MARQUES := "FICHE_PERSO_LEGENDE_DES_MARQUES_TEXT"


func _marque_de_preparation(p: FicheEntite, cap: FicheCapacite) -> String:
	if p == null or not p.memorisation_requise:
		return ""
	if p.est_memorise(cap):
		return MARQUE_PREPARE
	if p.est_prevu(cap):
		return MARQUE_A_PREPARER
	return ""


## Onglet « Sorts & Pouvoirs » : tout ce que le personnage peut LANCER, avec son coût réel. Le coût ÉCRIT et
## rien d'autre ; la description d'un sort s'ouvre en INFO-BULLE au survol du nom (voir
## _nom_avec_sa_description).
##
## Les sorts à EMPLACEMENT sont rangés PAR NIVEAU, de 0 à 9 (les dix niveaux d'emplacements du personnage) ;
## les autres (TP, « à volonté », « 3/jour ») suivent, par catégorie.
##
## Les capacités ACTIVES et les TRAITS passifs (trait de race ou de classe, immunités d'un monstre importé)
## s'écrivent ici ; les DONS passifs vivent sous « TRAITS & DONS » (voir _ajouter_les_traits_et_dons).
func _texte_onglet_sorts() -> String:
	var p := perso_actuel
	var sorts := _capacites_actives(p)
	var passifs := _capacites_passives(p)
	var lignes := PackedStringArray()

	# Le compte est celui de ce qu'on montre : l'onglet liste les actives ET les passives.
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_TITLE") % (sorts.size() + passifs.size()))
	if sorts.is_empty():
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_TEXT"))
		# La seconde catégorie s'écrit TOUJOURS, même vide : c'est ce qui en fait une vraie catégorie.
		_ajouter_les_traits_et_dons(lignes, passifs)
		return "\n".join(lignes)

	# L'EN-TÊTE DU LANCEUR : ce qui est COMMUN à tous ses sorts — attaque magique et difficulté. La
	# caractéristique d'incantation vient de la CLASSE, seul le niveau du sort s'y ajoute, d'où « + niveau du
	# sort ». Il ne s'affiche que pour un personnage qui a des sorts, et sur DEUX lignes (la colonne est
	# étroite), et n'existe QU'EN d20 : le d100 ne jette pas d'attaque magique contre une défense.
	lignes.append("")
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_ATTAQUE_MAGIQUE") % GameConstants.formater_modificateur(p.get_attaque_magique()))
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_DD") % p.get_dd_de_base())
	# CE QU'IL RESTE À LANCER, juste sous le DD : « N1 : X/Y, N2 : X/Y ». Le nombre d'emplacements est celui
	# du personnage, pas du sort. Un personnage sans emplacement n'écrit rien du tout.
	var emplacements := _texte_des_emplacements(p)
	if not emplacements.is_empty():
		lignes.append(emplacements)

	# LA LÉGENDE DES MARQUES (voir _marque_de_preparation), pour un lanceur qui PRÉPARE ses sorts seulement.
	# Elle se bâtit AVEC LES MÊMES CONSTANTES que les marques.
	if p.memorisation_requise:
		lignes.append(Traduction.texte(LEGENDE_DES_MARQUES) % [
			MARQUE_PREPARE.strip_edges(), MARQUE_A_PREPARER.strip_edges()
		])

	for niveau in range(NB_NIVEAUX_EMPLACEMENT):
		var du_niveau: Array[FicheCapacite] = []
		for cap in sorts:
			if _est_a_emplacement(p, cap) and clampi(cap.niveau_slot, 0, NB_NIVEAUX_EMPLACEMENT - 1) == niveau:
				du_niveau.append(cap)
		if du_niveau.is_empty():
			continue
		lignes.append("")
		lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_NIVEAU") % niveau)
		for cap in du_niveau:
			lignes.append("%s%s  ·  [b]%s[/b]" % [
				_marque_de_preparation(p, cap), _nom_avec_sa_description(cap), p.get_cout_texte(cap)
			])

	# Ceux qui NE COÛTENT PAS D'EMPLACEMENT sont rangés PAR CATÉGORIE. Les niveaux d'emplacement gardent leur
	# présentation : c'est la même liste, sectionnée selon deux critères qui ne se recouvrent pas.
	var autres: Array[FicheCapacite] = []
	for cap in sorts:
		if not _est_a_emplacement(p, cap):
			autres.append(cap)
	# On FILTRE section par section, on ne trie pas : cela garde l'ordre de la fiche À L'INTÉRIEUR d'une section.
	# La section `None` existe pour qu'aucune capacité ne disparaisse de la liste.
	for section in SECTIONS_DES_SORTS:
		if (section["costs"] as Array).has(GameConstants.AbilityCost.SLOT):
			continue
		var de_la_section: Array[FicheCapacite] = []
		for cap in autres:
			if (section["costs"] as Array).has(_cost_de(cap)):
				de_la_section.append(cap)
		if de_la_section.is_empty():
			continue
		lignes.append("")
		lignes.append("[b]%s[/b]" % Traduction.texte(str(section["titre"])).strip_edges().trim_prefix("— ").trim_suffix(" —"))
		for cap in de_la_section:
			lignes.append("%s%s  ·  [b]%s[/b]" % [
				_marque_de_preparation(p, cap), _nom_avec_sa_description(cap), p.get_cout_texte(cap)
			])

	_ajouter_les_traits_et_dons(lignes, passifs)

	return "\n".join(lignes)


## Les emplacements de sorts d'un lanceur, en une ligne : « N1 : X/Y, N2 : X/Y ». X est ce qu'il RESTE, Y le
## MAXIMUM (voir get_slots_libres et get_slots_max).
##
## Un niveau sans emplacement ne s'écrit pas (pas de « N3 : 0/0 »), et un personnage sans aucun emplacement
## n'écrit pas de ligne du tout. Le niveau 0 n'existe pas ici : les tours de magie ne consomment rien.
## La ligne reste NUE — pas de préfixe, pas de gras : la colonne est étroite.
func _texte_des_emplacements(p: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for niveau in range(1, NB_NIVEAUX_EMPLACEMENT):
		var maximum := p.get_slots_max(niveau)
		if maximum <= 0:
			continue
		morceaux.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_EMPLACEMENTS") % [
			niveau, p.get_slots_libres(niveau), maximum
		])
	return "  ·  ".join(morceaux)


## Le nom d'un sort porte sa description en INFO-BULLE, par la balise `[hint=…]` (le pendant de
## push_hint) : la bulle s'ajoute, le nom reste écrit tel quel, et le nom se souligne (ce qui annonce qu'il
## y a quelque chose à lire).
##
## La valeur est ENTRE GUILLEMETS : Godot accepte de quoter l'attribut d'une balise, donc une valeur non
## quotée contenant un nombre IMPAIR de guillemets ou d'apostrophes n'a plus de fermeture, et la balise
## avale tout ce qu'elle devait contenir. La forme quotée reste sûre parce que `_texte_pour_une_bulle` a
## DÉJÀ remplacé les guillemets droits par des apostrophes.
func _nom_avec_sa_description(cap: FicheCapacite) -> String:
	var bulle := _texte_pour_une_bulle(cap.description)
	if bulle.is_empty():
		return cap.nom
	return "[hint=\"%s\"]%s[/hint]" % [bulle, _pour_le_bbcode(cap.nom)]


## Le texte d'une info-bulle. Une bulle est du texte SIMPLE, mais elle vit dans un ATTRIBUT de balise :
## une description contenant « ] » fermerait le `[hint=…]` au milieu de la phrase.
##
## On réécrit donc les crochets et les guillemets, puis on PLIE les lignes à la largeur de la bulle (voir
## GameConstants.LARGEUR_INFO_BULLE) : Godot ne coupe pas le texte d'une bulle. Les paragraphes que la
## description porte déjà sont gardés.
##
## On ne RETIRE PAS les balises BBCode d'une description : le motif qui les reconnaît emporterait aussi les
## notations du jeu — « frappe [1d6] » perdrait ses dés.
func _texte_pour_une_bulle(texte: String) -> String:
	var propre := texte.replace("[", "(").replace("]", ")").replace("\"", "'")
	propre = propre.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	var lignes := PackedStringArray()
	for paragraphe in propre.split("\n"):
		lignes.append_array(_plier_aux_mots(paragraphe.strip_edges()))
	return "\n".join(lignes)


## Plie une phrase aux mots : des lignes d'au plus GameConstants.LARGEUR_INFO_BULLE caractères, coupées au
## dernier espace qui tient. Un mot PLUS LONG que la largeur est laissé entier — mieux vaut une ligne qui
## dépasse qu'un mot tronqué, et la boucle s'arrête ainsi toujours.
func _plier_aux_mots(phrase: String) -> PackedStringArray:
	var lignes := PackedStringArray()
	var reste := phrase.strip_edges()
	while reste.length() > GameConstants.LARGEUR_INFO_BULLE:
		# `rfind` rend −1 pour un `from` hors bornes : on lui donne la dernière place possible.
		var coupe := reste.rfind(" ", mini(GameConstants.LARGEUR_INFO_BULLE, reste.length() - 1))
		if coupe <= 0:
			break
		lignes.append(reste.substr(0, coupe).strip_edges())
		reste = reste.substr(coupe).strip_edges()
	lignes.append(reste)
	return lignes


## Le nom, lui, est DANS le BBCode : ses crochets s'écrivent [lb] et [rb], la façon dont Godot demande un
## crochet LITTÉRAL. En deux temps par un jeton, car `replace` revoit ce qu'il vient d'écrire : le « ] » d'un
## [lb] fraîchement posé serait repris par le passage suivant.
func _pour_le_bbcode(texte: String) -> String:
	return (
		texte
		.replace("[", "\u0001")
		.replace("]", "\u0002")
		.replace("\u0001", "[lb]")
		.replace("\u0002", "[rb]")
	)


## Vrai si la capacité se paie avec un EMPLACEMENT de sort : c'est le seul coût qui range les sorts par
## niveau. Le coût EFFECTIF est lu sur la FICHE : une même capacité se paie en emplacement pour un
## personnage et à volonté pour un autre (voir FicheEntite.cout_capacites).
func _est_a_emplacement(p: FicheEntite, cap: FicheCapacite) -> bool:
	return p.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT


## Toutes les capacités passives, sans exception : un don passif y figure comme un trait de race. La source
## est la même que celle des actives (`get_capacites_connues`) — c'est le `type` qui décide, pas le
## conteneur où la capacité est rangée (voir _capacites_actives).
func _capacites_passives(p: FicheEntite) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in p.get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.PASSIF:
			liste.append(cap)
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## La seconde catégorie de l'onglet : « TRAITS & DONS ». Elle s'écrit TOUJOURS, même vide — c'est ce qui fait
## deux catégories distinctes. Le nom porte sa description en info-bulle, comme un sort.
func _ajouter_les_traits_et_dons(lignes: PackedStringArray, passifs: Array[FicheCapacite]) -> void:
	lignes.append("")
	lignes.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_PASSIFS_TITLE") % passifs.size())
	if passifs.is_empty():
		lignes.append(Traduction.texte("FICHE_PERSO_TRAITS_ET_DONS_TEXT"))
		return
	for cap in passifs:
		lignes.append("%s  ·  %s" % [_nom_avec_sa_description(cap), Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_SORTS_PASSIF")])


## Les capacités qui se LANCENT : c'est leur `type` qui décide, PAS le conteneur où elles sont rangées. Un don
## ACTIF — le souffle d'un dragonborn — est ici comme un sort, avec son coût ; un don PASSIF n'y figure pas.
## Triées par nom, pour ne pas bouger d'un affichage à l'autre.
func _capacites_actives(p: FicheEntite) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in p.get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.ACTIF:
			liste.append(cap)
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## Les DONS et TALENTS du personnage, tels que le MOTEUR les voit (get_dons_et_talents). Ceux qui sont ACTIFS
## figurent aussi dans « Sorts & Pouvoirs » : l'un dit d'où ils viennent, l'autre ce qu'on en fait.
func _dons(p: FicheEntite) -> Array[FicheCapacite]:
	var liste := p.get_dons_et_talents()
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## Les états en cours, en une ligne : « Poison (3 tours), Bénédiction » ou « aucun ».
func _texte_etats(p: FicheEntite) -> String:
	var effets := p.get_effets_actifs()
	if effets.is_empty():
		return Traduction.texte("COMMON_AUCUN_MINUSCULE_TEXT")
	var morceaux := PackedStringArray()
	for entree in effets:
		morceaux.append(str(entree.texte))
	return ", ".join(morceaux)


## Les types de dégâts à parcourir : d'abord ceux du SYSTÈME de la partie (ordre et vocabulaire du jeu joué),
## puis ceux que la fiche déclare en plus — on ne cache jamais une donnée.
func _types_de_defense(p: FicheEntite) -> Array:
	var types: Array = []
	for type_degat in GameConstants.get_types_du_systeme(GameState.systeme_de_regles):
		types.append(type_degat)
	var hors_systeme: Array = []
	for dictionnaire in [p.resistances, p.reduction]:
		for type_degat in dictionnaire:
			# Une clé ÉCRITE À LA MAIN peut être le NOM du type (« Poison ») au lieu de sa clé dans
			# l'énuméré : le moteur cherche la clé exacte et la passer ici ferait planter l'écran. On ne
			# garde donc que de VRAIS types — les autres sont montrés à part (voir _cles_de_type_inconnues).
			if typeof(type_degat) != TYPE_INT:
				continue
			if not types.has(type_degat) and not hors_systeme.has(type_degat):
				hors_systeme.append(type_degat)
	hors_systeme.sort()
	return types + hors_systeme


## Les clés de type que le moteur ne peut PAS lire : une fiche écrite à la main porte parfois le NOM du type
## (« Poison ») au lieu de sa clé dans l'énuméré (`GameConstants.TypeDegats.POISON`), et la résistance ne
## compterait alors jamais. Rendues à charge pour l'écran de les MONTRER.
func _cles_de_type_inconnues(p: FicheEntite) -> Array:
	var inconnues: Array = []
	for dictionnaire in [p.resistances, p.reduction]:
		for cle in dictionnaire:
			if typeof(cle) != TYPE_INT and not inconnues.has(str(cle)):
				inconnues.append(str(cle))
	inconnues.sort()
	return inconnues


## Une ligne de défense pour un type de dégâts, colorée selon ce qu'elle dit, et qui porte son MOT :
## « Froid : -50 %  ·  vulnérable » (rouge), « Tranchant : 25 %  ·  résistant » (bleu), « Mécanique : 100 %
## ·  immunisé » (bleu), « Feu : 150 %  ·  absorbe » (vert). Vide si ce type ne dit rien.
##
## Une seule grandeur décide du mot et de la couleur :
##   • sous zéro, elle AGGRAVE                    → vulnérable
##   • jusqu'à 100 %, elle RÉDUIT                 → résistant
##   • à 100 % pile, elle arrête tout             → immunisé
##   • au-delà, la cible se nourrit de l'élément  → absorbe
func _ligne_de_defense(p: FicheEntite, type_degat: GameConstants.TypeDegats) -> String:
	var resistance := p.get_resistance_totale(type_degat)
	if resistance == 0:
		return ""

	var morceaux := PackedStringArray()
	var couleur := COULEUR_BONUS # une défense, par défaut, protège
	morceaux.append("%d %%" % resistance)
	if resistance > 100:
		couleur = COULEUR_BONUS
		morceaux.append(Traduction.texte("FICHE_PERSO_LIGNE_DE_DEFENSE_TEXT_ABSORBE"))
	elif resistance > 0:
		couleur = COULEUR_RESISTANCE
		# 100 % est le maximum avant l'absorption : une résistance totale est une IMMUNITÉ, et
		# le mot le dit plutôt que de laisser lire un pourcentage tout seul.
		morceaux.append(Traduction.texte("FICHE_PERSO_LIGNE_DE_DEFENSE_TEXT_IMMUNISE") if resistance == 100 else Traduction.texte("FICHE_PERSO_LIGNE_DE_DEFENSE_TEXT_RESISTANT"))
	else:
		couleur = COULEUR_MALUS
		morceaux.append(Traduction.texte("FICHE_PERSO_LIGNE_DE_DEFENSE_TEXT_SINON"))

	return "[color=#%s]%s : %s[/color]" % [
		couleur.to_html(false),
		GameConstants.get_nom_type_degats(type_degat),
		"  ·  ".join(morceaux),
	]


## Les réductions (valeurs fixes retirées aux dégâts), en totaux (base + équipement + états).
func _totaux_reductions(p: FicheEntite) -> Dictionary:
	var totaux := {}
	for type_degat in p.reduction:
		totaux[type_degat] = p.get_reduction_totale(type_degat)
	return totaux


## Ajoute une section « une ligne par type de dégâts ». Les libellés viennent de
## GameConstants : ils sont donc les mêmes partout dans le jeu. À `sauter_zeros`, les types
## qui ne valent rien sont tus (une fiche qui n'a rien à dire ne fait pas douze lignes de 0).
func _ajouter_section_par_type(
	lignes: PackedStringArray, titre: String, valeurs: Dictionary, suffixe: String,
	sauter_zeros: bool = false
) -> void:
	lignes.append(titre)
	var ecrit := false
	for type_degat in valeurs:
		if sauter_zeros and valeurs[type_degat] == 0:
			continue
		lignes.append("%s : %d%s" % [GameConstants.get_nom_type_degats(type_degat), valeurs[type_degat], suffixe])
		ecrit = true
	if not ecrit:
		# SANS PARENTHÈSES, comme la liste des résistances : sous un titre, « aucune » se lit seul. Cette
		# fonction n'a qu'un appelant (les RÉDUCTIONS).
		lignes.append(Traduction.texte("COMMON_AUCUNE_MINUSCULE_TEXT"))


## Le SYSTÈME de la partie, et la SEULE question que cette fiche lui pose : « est-ce le d20 ? ». Le SRPG se lit
## comme le d100, dont il descend : mêmes quatre valeurs dérivées (Att/Mag/Def/Mdf), même RM en pourcentage,
## mêmes sigles (voir GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME).
static func est_le_d20() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20


## L'autre question de cette fiche : « est-ce le SRPG ? » — les lignes que ce système n'a pas (RM, RM états,
## DIS) et les six valeurs de combat qu'il a en plus (PRE, ESQ, CRT, EVI, PWR, RFL, voir ReglesStrategiques).
static func est_le_srpg() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.SRPG


## Caractéristiques affichées dans la colonne de gauche : [libellé, nom pour get_stat_totale()]. Ce sont celles
## du SYSTÈME DE LA PARTIE (le d100 n'a ni Sagesse ni Chance, il a Mental et Agilité ; le SRPG les a toutes les
## sept, Chance comprise).
##
## Les DÉFENSES n'y sont pas : elles ne se lisent pas comme un nombre nu (voir
## _texte_onglet_caracteristiques). Les SIGLES et l'ORDRE sont ceux du système — la feuille SRPG écrit FOR,
## DEF, SKL, SPD, MAG, RES, LCK là où le d100 écrit FOR, CON, DEX, AGI, INT, MEN — et viennent de la LISTE du
## système (voir GameConstants.STATS_SYSTEME_SRPG, GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME).
static func get_caracteristiques_affichees() -> Array:
	var lignes: Array = []
	var systeme: GameConstants.SystemeRegles = GameState.get_systeme_de_regles()
	for cle in GameConstants.get_stats_du_systeme(systeme):
		lignes.append([GameConstants.get_abrege_stat(cle, systeme), cle])
	return lignes

## Les trois défenses de sauvegarde du d20 : [abrégé, nom pour get_stat_totale()]. Ce sont des DÉFENSES : elles
## valent 10 + la sauvegarde, et s'affichent donc avec la classe d'armure.
##
## L'ordre vient des RÈGLES (`ReglesD20.DEFENSES_DE_SAUVEGARDE`) et les abréviations du CATALOGUE
## (`GameConstants.get_abrege_defense_de_sauvegarde`) : la fiche d'ADVERSAIRE écrit ces mêmes lignes, et un
## fichier du moteur ne peut pas lire une constante d'écran.
static func get_defenses_de_sauvegarde() -> Array:
	var lignes: Array = []
	for cle in ReglesD20.DEFENSES_DE_SAUVEGARDE:
		lignes.append([GameConstants.get_abrege_defense_de_sauvegarde(cle), cle])
	return lignes


## ==============================================================================
## COLONNE 2 : ÉQUIPEMENT ET INVENTAIRE
## ==============================================================================

func _rafraichir_equipement() -> void:
	if liste_equip_perso == null:
		return
	_vider_conteneur(liste_equip_perso)

	for slot in perso_actuel.equipement.keys():
		var item: FicheItem = perso_actuel.equipement[slot]
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)

		var bouton := _creer_bouton_objet(item, GameConstants.get_nom_slot(slot))
		ligne.add_child(bouton)

		if item != null and not mode_lecture_seule:
			var btn_retirer := Button.new()
			btn_retirer.text = Traduction.texte("COMMON_RETIRER_TEXT")
			btn_retirer.focus_mode = Control.FOCUS_NONE
			btn_retirer.pressed.connect(_on_retirer_pressed.bind(item, slot))
			ligne.add_child(btn_retirer)

		# La ligne est resserrée de quelques pixels (voir _resserrer) : treize emplacements rendent la place
		# au sac, sans que deux lignes se confondent au clic.
		for enfant in ligne.get_children():
			if enfant is Control:
				_resserrer(enfant as Control)
		liste_equip_perso.add_child(ligne)

	# L'équipement redit sa hauteur à chaque fois, deux fois : `minimum_size_changed` ne se déclenche que si
	# la hauteur CHANGE, or rebâtir les mêmes treize lignes la laisse identique. Tout de suite, puis à la fin
	# de l'image — le seul moment où un premier remplissage connaît la hauteur de ses lignes.
	_ajuster_la_hauteur_de_l_equipement()
	_ajuster_la_hauteur_de_l_equipement.call_deferred()


## La hauteur de l'équipement, mesurée sur ses propres lignes : il réclame exactement ce que ses treize
## emplacements occupent, le reste de la colonne va au sac, qui défile.
func _ajuster_la_hauteur_de_l_equipement() -> void:
	if scroll_equip_perso == null or liste_equip_perso == null:
		return
	var naturel := liste_equip_perso.get_combined_minimum_size().y
	# Un contenu qui ne sait pas encore sa taille ne dit rien : lui donner zéro comme hauteur ferait
	# disparaître la liste. On attend le prochain `minimum_size_changed` (voir _ajuster_les_deux_listes).
	if naturel <= 0.0:
		return
	var plafond := naturel
	var colonne: Control = scroll_equip_perso.get_parent() as Control
	if colonne != null and colonne.size.y > 0.0:
		plafond = maxf(60.0, colonne.size.y * PART_MAX_EQUIPEMENT)
	scroll_equip_perso.custom_minimum_size.y = minf(naturel, plafond)


func _rafraichir_inventaire() -> void:
	if liste_inv_perso == null:
		return
	_vider_conteneur(liste_inv_perso)

	if perso_actuel.inventaire.is_empty():
		var vide := Label.new()
		vide.text = Traduction.texte("FICHE_PERSO_INVENTAIRE_TEXT_EMPTY")
		vide.modulate = COULEUR_INFOS
		liste_inv_perso.add_child(vide)
		return

	for item in perso_actuel.inventaire:
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)

		var bouton := _creer_bouton_objet(item, "")
		ligne.add_child(bouton)

		if not mode_lecture_seule:
			if item.emplacement != GameConstants.SlotType.AUCUN:
				var btn_equiper := Button.new()
				btn_equiper.text = Traduction.texte("COMMON_EQUIPER_TEXT")
				btn_equiper.focus_mode = Control.FOCUS_NONE
				btn_equiper.pressed.connect(_on_equiper_pressed.bind(item))
				ligne.add_child(btn_equiper)

			# Donner un objet est un geste de la taverne : caché au combat (voir mode_equipement_seul)
			if not mode_equipement_seul:
				var btn_donner := Button.new()
				btn_donner.text = Traduction.texte("COMMON_DONNER_TEXT")
				btn_donner.focus_mode = Control.FOCUS_NONE
				btn_donner.tooltip_text = Traduction.texte("FICHE_PERSO_INVENTAIRE_TIP_DONNER_CET")
				btn_donner.pressed.connect(_on_donner_pressed.bind(item))
				ligne.add_child(btn_donner)

				# JETER L'OBJET, dans la liste du sac à côté d'Équiper et Donner : même geste que celui du
				# dialogue de bourse (voir _jeter_un_objet : confirmation, jamais pour un objet de quête).
				if item.type != GameConstants.TypeItem.OBJET_QUETE:
					var btn_jeter := Button.new()
					btn_jeter.text = Traduction.texte("COMMON_JETER_TEXT")
					btn_jeter.focus_mode = Control.FOCUS_NONE
					btn_jeter.tooltip_text = Traduction.texte("FICHE_PERSO_INVENTAIRE_TIP_OBJET_QUETE")
					btn_jeter.add_theme_color_override("font_color", COULEUR_DANGER)
					btn_jeter.pressed.connect(_jeter_un_objet.bind(item, false))
					ligne.add_child(btn_jeter)

		# La ligne du sac se resserre comme celles de l'équipement (voir _resserrer).
		for enfant in ligne.get_children():
			if enfant is Control:
				_resserrer(enfant as Control)
		liste_inv_perso.add_child(ligne)


## Resserre une ligne d'objet de quelques pixels : on reprend le style du thème et on rogne ses seules marges
## INTÉRIEURES. Le bouton garde son cadre, sa couleur et sa police.
func _resserrer(bouton: Control) -> void:
	if not (bouton is Button):
		return
	var style := bouton.get_theme_stylebox("normal")
	if style == null:
		return
	var serre := style.duplicate() as StyleBox
	if serre == null:
		return
	# Une marge à -1 veut dire « prends la valeur du thème » : la rogner donnerait un nombre négatif.
	if serre.content_margin_top > 0.0:
		serre.content_margin_top = maxf(0.0, serre.content_margin_top - MARGE_ROGNEE)
	if serre.content_margin_bottom > 0.0:
		serre.content_margin_bottom = maxf(0.0, serre.content_margin_bottom - MARGE_ROGNEE)
	bouton.add_theme_stylebox_override("normal", serre)


## Couleur du nom d'un objet que le héros a RECONNU : `FicheItem.get_nom_affiche()` rend le vrai nom dès que
## `est_identifie` est vrai, mais le joueur ne se souvient pas quel objet était « Épée étrange ».
## Réglage : changer la teinte ici suffit (voir `_creer_bouton_objet`).
const COULEUR_OBJET_IDENTIFIE := Color(0.95, 0.82, 0.42)

## Seuls les objets qui avaient quelque chose à cacher se soulignent : `dd_identification > 0` est la marque
## de ceux-là (voir FicheItem). Une potion de soin reste dans la teinte ordinaire.
static func est_un_objet_reconnu(item: FicheItem) -> bool:
	return item != null and item.est_identifie and item.dd_identification > 0


## Ligne d'objet cliquable : le clic remplit le panneau de détail
func _creer_bouton_objet(item: FicheItem, nom_slot: String) -> Button:
	var bouton := Button.new()
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.focus_mode = Control.FOCUS_NONE
	# PAS de `clip_text` : un nom long doit s'AFFICHER en entier (« Greatsword of the Fallen Kings ») — la
	# colonne du milieu est large, et la ligne défile au besoin.

	if item == null:
		bouton.text = Traduction.texte("FICHE_PERSO_BOUTON_OBJET_TEXT") % nom_slot
		bouton.disabled = true
		bouton.add_theme_color_override("font_color", COULEUR_INFOS)
		return bouton

	var libelle := item.get_nom_affiche()
	if nom_slot.is_empty():
		libelle = item.get_nom_affiche()
	else:
		libelle = "%s : %s" % [nom_slot, item.get_nom_affiche()]
	# La RÉSERVE de l'objet se lit sur sa ligne (voir FicheItem.get_charges_texte) : une baguette qui
	# n'annonce pas son compte est une règle invisible. Un objet sans réserve ne dit rien de plus.
	var charges := item.get_charges_texte()
	if not charges.is_empty():
		libelle = "%s (%s)" % [libelle, charges]
	if item == objet_selectionne:
		libelle = "▶ " + libelle
	bouton.text = libelle

	# Le NOM SURLIGNÉ d'un objet reconnu (voir COULEUR_OBJET_IDENTIFIE) : seule la teinte du texte change.
	if est_un_objet_reconnu(item):
		bouton.add_theme_color_override("font_color", COULEUR_OBJET_IDENTIFIE)

	# Aperçu rapide des modificateurs dans l'info-bulle. Une arme du d100 n'y met pas de dégâts :
	# get_degats_texte() rend alors une chaîne vide.
	var resume := item.get_bonus_texte()
	var degats := item.get_degats_texte()
	if not degats.is_empty():
		resume = degats if resume.is_empty() else "%s | %s" % [degats, resume]
	# L'info-bulle porte le NOM ENTIER en tête (sans le repère « ▶ » de la sélection) : le nom complet reste
	# lisible au survol même si la ligne manque de place.
	var infobulle := item.get_nom_affiche()
	if not nom_slot.is_empty():
		infobulle = "%s : %s" % [nom_slot, item.get_nom_affiche()]
	if not resume.is_empty():
		infobulle += "\n" + resume
	if not charges.is_empty():
		infobulle += "\n" + charges
	bouton.tooltip_text = infobulle

	bouton.pressed.connect(_selectionner.bind(item))
	return bouton


## ==============================================================================
## COLONNE 3 : DÉTAIL DE L'OBJET SÉLECTIONNÉ
## ==============================================================================

func _selectionner(item: FicheItem) -> void:
	objet_selectionne = item
	_rafraichir_equipement()
	_rafraichir_inventaire()
	_rafraichir_detail()
	# Le jet d'IDENTIFICATION part au clic sur l'objet. `peut_tenter` répond aux DEUX questions : l'objet
	# cache-t-il encore quelque chose (DD > 0, pas encore reconnu) et les 24 h sont-elles écoulées.
	# APRÈS `_rafraichir_detail` et non avant : le détail se reconstruit entièrement et effacerait le verdict.
	if Identification.peut_tenter(item):
		_tenter_identification(item)


## L'identification d'un objet mystérieux : on jette, on le raconte, et on redessine — un succès change le NOM
## de l'objet (voir FicheItem.get_nom_affiche), donc sa ligne. Le message sort de la règle
## (`Identification.tenter_d_identifier`) : l'écran ne décide de rien.
func _tenter_identification(item: FicheItem) -> void:
	var rapport := Identification.tenter_d_identifier(perso_actuel, item)
	if rapport.is_empty():
		return
	# Le verdict s'écrit SOUS le détail de l'objet : c'est là que le joueur regarde, et une tentative
	# manquée doit se voir autant qu'une réussie.
	if label_detail != null and not str(rapport.get("message", "")).is_empty():
		var teinte := COULEUR_OBJET_IDENTIFIE if bool(rapport.get("reussi", false)) else COULEUR_INFOS
		label_detail.text += "\n\n[color=#%s]%s[/color]" % [
			teinte.to_html(false), str(rapport["message"])
		]
	_rafraichir_equipement()
	_rafraichir_inventaire()


func _rafraichir_detail() -> void:
	if label_detail == null:
		return

	if objet_selectionne == null:
		label_detail.text = Traduction.texte("FICHE_PERSO_DETAIL_TEXT") % COULEUR_INFOS.to_html(false)
		return

	# La DESCRIPTION est écrite ailleurs (`DescriptionObjet`), partagée avec le marchand. On lui donne le
	# PERSONNAGE pour qu'il ajoute la comparaison « Sur Torse : … » — sauf en lecture seule.
	var pour_comparer := perso_actuel if not mode_lecture_seule else null
	label_detail.text = DescriptionObjet.get_texte(objet_selectionne, pour_comparer)


## ==============================================================================
## ACTIONS SUR L'INVENTAIRE
## ==============================================================================

func _on_equiper_pressed(item: FicheItem) -> void:
	if perso_actuel == null or item == null:
		return
	var resultat: Dictionary = perso_actuel.equiper_item(item)
	_ecrire_message(resultat.message, resultat.succes)
	objet_selectionne = item
	rafraichir()
	if resultat.succes:
		fiche_modifiee.emit()


func _on_retirer_pressed(item: FicheItem, slot: GameConstants.SlotType) -> void:
	if perso_actuel == null:
		return
	var resultat: Dictionary = perso_actuel.desequiper_slot(slot)
	_ecrire_message(resultat.message, resultat.succes)
	objet_selectionne = item
	rafraichir()
	if resultat.succes:
		fiche_modifiee.emit()


func _on_donner_pressed(item: FicheItem) -> void:
	if perso_actuel == null or item == null or _dialogue_don == null:
		return

	_vider_conteneur(_liste_destinataires)

	var titre := Label.new()
	titre.text = Traduction.texte("FICHE_PERSO_DONNER_TITLE") % item.get_nom_affiche()
	titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_liste_destinataires.add_child(titre)

	var destinataires := _destinataires_possibles()
	if destinataires.is_empty():
		var aucun := Label.new()
		aucun.text = Traduction.texte("FICHE_PERSO_DONNER_TEXT_EMPTY")
		aucun.modulate = COULEUR_INFOS
		_liste_destinataires.add_child(aucun)
	else:
		for cible in destinataires:
			var btn := Button.new()
			btn.text = Traduction.texte("FICHE_PERSO_DONNER_TEXT_OBJETS_KG") % [cible.nom, cible.inventaire.size(), cible.get_poids_total()]
			btn.pressed.connect(_transferer.bind(item, cible))
			_liste_destinataires.add_child(btn)

	_dialogue_don.popup_centered()


## Tous les personnages de la guilde sauf celui-ci : on peut donner un objet aussi bien
## à un compagnon de donjon qu'à un personnage au repos, depuis la taverne.
func _destinataires_possibles() -> Array[FicheEntite]:
	var liste: Array[FicheEntite] = []
	for autre in GameState.guilde_personnages:
		if autre != null and autre != perso_actuel:
			liste.append(autre)
	return liste


func _transferer(item: FicheItem, destinataire: FicheEntite) -> void:
	if _dialogue_don != null:
		_dialogue_don.hide()

	var resultat: Dictionary = perso_actuel.donner_item(item, destinataire)
	_ecrire_message(resultat.message, resultat.succes)
	if resultat.succes:
		objet_selectionne = null
		rafraichir()
		fiche_modifiee.emit()


func _creer_dialogue_don() -> void:
	_dialogue_don = AcceptDialog.new()
	_dialogue_don.title = Traduction.texte("FICHE_PERSO_DIALOGUE_DON_TEXT_DONNER_OBJET")
	_dialogue_don.ok_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	_dialogue_don.min_size = Vector2i(420, 320)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 10)
	marge.add_theme_constant_override("margin_right", 10)
	marge.add_theme_constant_override("margin_top", 10)
	marge.add_theme_constant_override("margin_bottom", 10)
	_dialogue_don.add_child(marge)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 240)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marge.add_child(scroll)

	_liste_destinataires = VBoxContainer.new()
	_liste_destinataires.name = "ListeDestinataires"
	_liste_destinataires.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_destinataires.add_theme_constant_override("separation", 6)
	scroll.add_child(_liste_destinataires)

	add_child(_dialogue_don)


## ==============================================================================
## LA BOURSE D'ÉQUIPE (déposer et reprendre)
## ==============================================================================
## C'est le sac que le marchand appelle « VOTRE BOURSE » : `GameState.inventaire_guilde`, où tombe le butin
## des coffres (voir dungeon.gd, _donner_le_butin).
##
## Service de LIEU : on y touche à l'AUBERGE, et nulle part ailleurs. La règle se lit sur le SITE où l'on se
## trouve (`FicheSite.has_inn`, via `a_un_service`), pas sur l'écran qui a ouvert la fiche.
##
## Seul le SAC est proposé, jamais l'équipement : un objet porté se retire d'abord (bouton « Retirer »).

## Le bouton n'est pas grisé mais CACHÉ : un bouton grisé ne dirait pas pourquoi.
func _rafraichir_bourse_d_equipe() -> void:
	if _bouton_bourse == null:
		return
	_bouton_bourse.visible = _a_acces_a_la_bourse()


## A-t-on le droit de toucher à la bourse commune ? Il faut y être invité par le LIEU, et avoir la main
## libre (ni consultation, ni tour de combat).
func _a_acces_a_la_bourse() -> bool:
	if mode_lecture_seule or mode_equipement_seul:
		return false
	# D'ABORD LA TAVERNE : seul endroit d'où l'on gère la réserve commune. Sans ce drapeau, la fiche ouverte
	# depuis la CARTE laissait le bouton visible — l'équipe partie en voyage est encore « en ville ».
	if not bourse_autorisee:
		return false
	# Et il faut y être, à l'AUBERGE. On interroge LE PERSONNAGE dont on regarde la fiche, pas l'équipe
	# active : un personnage garé au fond d'un donjon n'a pas le coffre de la ville. Le MARCHAND n'a pas
	# cette garde : la vente passe par le coffre de l'équipe.
	if not GameState.personnage_est_a_l_auberge(perso_actuel):
		return false
	return GameState.site_actuel != null and GameState.site_actuel.a_un_service("auberge")


func _creer_bouton_bourse() -> void:
	var ligne_bas := find_child("HBoxBas", true, false) as HBoxContainer
	if ligne_bas == null:
		return
	_bouton_bourse = Button.new()
	_bouton_bourse.name = "BtnBourseEquipe"
	_bouton_bourse.text = Traduction.texte("FICHE_PERSO_BOUTON_BOURSE_TEXT")
	_bouton_bourse.focus_mode = Control.FOCUS_NONE
	_bouton_bourse.tooltip_text = Traduction.texte("FICHE_PERSO_BOUTON_BOURSE_TIP")
	_bouton_bourse.pressed.connect(_ouvrir_bourse_d_equipe)
	_bouton_bourse.visible = false
	ligne_bas.add_child(_bouton_bourse)


func _creer_dialogue_bourse() -> void:
	_dialogue_bourse = AcceptDialog.new()
	_dialogue_bourse.title = Traduction.texte("FICHE_PERSO_BOUTON_BOURSE_TEXT")
	_dialogue_bourse.ok_button_text = Traduction.texte("COMMON_FERMER_TEXT")
	_dialogue_bourse.min_size = Vector2i(560, 440)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", 10)
	marge.add_theme_constant_override("margin_right", 10)
	marge.add_theme_constant_override("margin_top", 10)
	marge.add_theme_constant_override("margin_bottom", 10)
	_dialogue_bourse.add_child(marge)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marge.add_child(scroll)

	_liste_bourse = VBoxContainer.new()
	_liste_bourse.name = "ListeBourseEquipe"
	_liste_bourse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste_bourse.add_theme_constant_override("separation", 6)
	scroll.add_child(_liste_bourse)

	add_child(_dialogue_bourse)


func _ouvrir_bourse_d_equipe() -> void:
	if perso_actuel == null or _dialogue_bourse == null:
		return
	_remplir_dialogue_bourse()
	_dialogue_bourse.popup_centered()


## Les deux listes, dans l'ordre où l'on s'en sert : ce qu'on REPREND, puis ce qu'on DÉPOSE.
func _remplir_dialogue_bourse() -> void:
	_vider_conteneur(_liste_bourse)

	_ajouter_titre_bourse(Traduction.texte("FICHE_PERSO_DIALOGUE_BOURSE_TEXT_PRENDRE_RESERVE"))
	var reserve: Array[FicheItem] = []
	for item in GameState.inventaire_guilde:
		if item != null:
			reserve.append(item)
	if reserve.is_empty():
		_ajouter_vide_bourse(Traduction.texte("FICHE_PERSO_DIALOGUE_BOURSE_TEXT_RESERVE_VIDE"))
	else:
		for item in reserve:
			_ajouter_ligne_bourse(item, Traduction.texte("COMMON_PRENDRE_TEXT"), _prendre_de_la_bourse.bind(item),
				Traduction.texte("COMMON_JETER_TEXT") if item.type != GameConstants.TypeItem.OBJET_QUETE else "",
				_jeter_un_objet.bind(item, true))

	_ajouter_titre_bourse(Traduction.texte("FICHE_PERSO_DIALOGUE_BOURSE_TEXT_DEPOSER_SAC") % perso_actuel.nom)
	if perso_actuel.inventaire.is_empty():
		_ajouter_vide_bourse(Traduction.texte("FICHE_PERSO_DIALOGUE_BOURSE_TEXT_SAC_VIDE"))
	else:
		for item in perso_actuel.inventaire:
			if item != null:
				_ajouter_ligne_bourse(item, Traduction.texte("FICHE_PERSO_DIALOGUE_BOURSE_TEXT_DEPOSER"), _deposer_dans_la_bourse.bind(item),
					Traduction.texte("COMMON_JETER_TEXT") if item.type != GameConstants.TypeItem.OBJET_QUETE else "",
					_jeter_un_objet.bind(item, false))


## Jeter un objet — le geste qui s'en débarrasse POUR TOUJOURS, depuis l'inventaire ou le coffre de la ville.
##
## Un objet de QUÊTE ne se jette pas : la règle est dans la DONNÉE (`TypeItem.OBJET_QUETE`), et le bouton
## n'est même pas construit pour lui (voir _ajouter_ligne_bourse). Une confirmation est demandée.
## Le sac change : la CHARGE du porteur est recalculée, elle ne se stocke pas (voir Charge).
func _jeter_un_objet(item: FicheItem, depuis_la_reserve: bool) -> void:
	if item == null:
		return
	if item.type == GameConstants.TypeItem.OBJET_QUETE:
		return
	var ou := Traduction.texte("FICHE_PERSO_JETER_UN_OBJET_TEXT_RESERVE_GUILDE") if depuis_la_reserve else Traduction.texte("FICHE_PERSO_JETER_UN_OBJET_TEXT_SAC") % (
		perso_actuel.nom if perso_actuel != null else Traduction.texte("FICHE_PERSO_JETER_UN_OBJET_TEXT_PERSONNAGE")
	)
	_confirmer(
		Traduction.texte("FICHE_PERSO_JETER_UN_OBJET_TEXT_JETER") % item.get_nom_affiche(),
		Traduction.texte("FICHE_PERSO_JETER_UN_OBJET_TEXT_QUITTERA_TOUJOURS") % [item.get_nom_affiche(), ou],
		_jeter_pour_de_bon.bind(item, depuis_la_reserve)
	)


## La confirmation : une boîte créée pour la circonstance, qui se libère elle-même. Le bouton qui confirme
## porte le mot du geste (« Jeter »).
func _confirmer(titre: String, texte: String, action: Callable) -> void:
	var boite := ConfirmationDialog.new()
	boite.title = titre
	boite.dialog_text = texte
	boite.ok_button_text = Traduction.texte("COMMON_JETER_TEXT")
	boite.cancel_button_text = Traduction.texte("COMMON_ANNULER_TEXT")
	# NON EXCLUSIVE : la bourse est déjà une fenêtre exclusive fille de la même racine, et Godot refuse une
	# seconde fenêtre exclusive (« the parent window already has another exclusive child »).
	boite.exclusive = false
	boite.confirmed.connect(action)
	boite.confirmed.connect(boite.queue_free)
	boite.canceled.connect(boite.queue_free)
	add_child(boite)
	boite.popup_centered()


## Le geste lui-même, une fois confirmé : l'exemplaire désigné quitte son propriétaire, et les listes se
## redessinent aussitôt.
func _jeter_pour_de_bon(item: FicheItem, depuis_la_reserve: bool) -> void:
	if item == null:
		return
	if depuis_la_reserve:
		GameState.retirer_item_guilde(item)
	else:
		if perso_actuel == null:
			return
		perso_actuel.inventaire.erase(item)
		perso_actuel.rafraichir_charge()
	# Les deux listes se redessinent : celle du sac de la fiche, et celle de la bourse quand elle est ouverte.
	if _liste_bourse != null:
		_remplir_dialogue_bourse()
	rafraichir()


func _ajouter_titre_bourse(texte: String) -> void:
	if _liste_bourse.get_child_count() > 0:
		var espace := Control.new()
		espace.custom_minimum_size = Vector2(0, 10)
		_liste_bourse.add_child(espace)
	var titre := Label.new()
	titre.text = texte
	titre.add_theme_font_size_override("font_size", 18)
	_liste_bourse.add_child(titre)


func _ajouter_vide_bourse(texte: String) -> void:
	var vide := Label.new()
	vide.text = texte
	vide.modulate = COULEUR_INFOS
	vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_liste_bourse.add_child(vide)


## Une ligne : le nom de l'objet (avec son poids) et le geste, à droite. L'info-bulle porte le NOM ENTIER et
## la description complète, le même texte que la fiche de personnage.
func _ajouter_ligne_bourse(item: FicheItem, action: String, rappel: Callable,
		action_de_jet: String = "", rappel_de_jet: Callable = Callable()) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var nom := Label.new()
	nom.text = Traduction.texte("FICHE_PERSO_LIGNE_BOURSE_TEXT") % [item.get_nom_affiche(), item.poids]
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nom.tooltip_text = DescriptionObjet.get_texte(item)
	ligne.add_child(nom)

	var bouton := Button.new()
	bouton.text = action
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(rappel)

	# Et le geste de s'en débarrasser : il n'est PAS bâti quand son libellé est vide — c'est ainsi qu'un objet
	# de QUÊTE n'a pas de bouton du tout, plutôt que d'en avoir un qui refuse. La couleur prévient : jeter ne
	# se défait pas (une confirmation le demande avant d'agir).
	# ET IL SE POSE APRÈS LE GESTE PRINCIPAL : l'ordre d'ajout EST l'ordre des enfants, et le PREMIER bouton
	# d'une ligne est le geste de la ligne — « Prendre » ou « Déposer ».
	var bouton_de_jet: Button = null
	if not action_de_jet.is_empty() and rappel_de_jet.is_valid():
		bouton_de_jet = Button.new()
		bouton_de_jet.text = action_de_jet
		bouton_de_jet.focus_mode = Control.FOCUS_NONE
		bouton_de_jet.tooltip_text = Traduction.texte("FICHE_PERSO_INVENTAIRE_TIP_OBJET_QUETE")
		bouton_de_jet.add_theme_color_override("font_color", COULEUR_DANGER)
		bouton_de_jet.pressed.connect(rappel_de_jet)

	ligne.add_child(bouton)
	if bouton_de_jet != null:
		ligne.add_child(bouton_de_jet)

	_liste_bourse.add_child(ligne)


## Le sac plein se refuse, et se dit.
##
## La RÈGLE N'EST PAS ÉCRITE ICI : c'est `Charge.a_de_la_place_pour`, la seule à savoir ce que chaque système
## compte. Elle ne dit non que pour le SRPG. Et quand elle refuse, rien n'a bougé : l'objet reste dans la
## réserve, le sac est intact, aucune sauvegarde n'est demandée.
func _prendre_de_la_bourse(item: FicheItem) -> void:
	if perso_actuel == null or item == null:
		return
	if not GameState.inventaire_guilde.has(item):
		return
	if not Charge.a_de_la_place_pour(perso_actuel):
		_ecrire_message(
			Traduction.texte("FICHE_PERSO_PRENDRE_DE_LA_BOURSE_TEXT_SAC_PLEIN")
			% [perso_actuel.nom, GameConstants.INVENTAIRE_MAX_SRPG], false)
		return
	if not perso_actuel.peut_recevoir_item(item):
		_ecrire_message(Traduction.texte("OBJET_PILE_PLEINE_TEXT") % [
			item.get_nom_affiche(), item.get_taille_de_pile_max()
		], false)
		return
	GameState.retirer_item_guilde(item)
	perso_actuel.inventaire.append(item)
	_ecrire_message(Traduction.texte("FICHE_PERSO_PRENDRE_DE_LA_BOURSE_TEXT_PREND_RESERVE") % [perso_actuel.nom, item.get_nom_affiche()], true)
	GameState.sauvegarder_partie()
	objet_selectionne = item
	rafraichir()
	_remplir_dialogue_bourse()
	fiche_modifiee.emit()


func _deposer_dans_la_bourse(item: FicheItem) -> void:
	if perso_actuel == null or item == null:
		return
	if not perso_actuel.inventaire.has(item):
		return
	perso_actuel.inventaire.erase(item)
	# `ajouter_item_guilde` fait une COPIE propre de l'objet (voir GameState) : l'instance qui entre dans la
	# réserve est celle de la guilde, pas celle qu'on vient de retirer du sac.
	GameState.ajouter_item_guilde(item)
	_ecrire_message(Traduction.texte("FICHE_PERSO_DEPOSER_DANS_LA_BOURSE_TEXT") % [perso_actuel.nom, item.get_nom_affiche()], true)
	GameState.sauvegarder_partie()
	objet_selectionne = null
	rafraichir()
	_remplir_dialogue_bourse()
	fiche_modifiee.emit()


## ==============================================================================
## SORTS DE CAMP (hors combat)
## ==============================================================================

func _rafraichir_sorts_de_camp() -> void:
	if liste_sorts_hc == null:
		return
	_vider_conteneur(liste_sorts_hc)

	# La liste des sorts de camp se montre PARTOUT, même en lecture seule : c'est une INFORMATION. La règle
	# protège le GESTE, pas l'affichage — en lecture seule les cibles sont désactivées et _lancer_sort_de_camp
	# refuse d'agir. Seul le mode ÉQUIPEMENT du combat la cache vraiment.
	var affichable := not mode_equipement_seul and perso_actuel != null
	if label_titre_camp != null:
		label_titre_camp.visible = affichable
	if scroll_sorts != null:
		scroll_sorts.visible = affichable
	if not affichable:
		return

	# Quels sorts se lancent au camp : la règle vit sur la CAPACITÉ, rassemblée par la fiche (voir
	# FicheCapacite.est_utilisable_au_camp). Le popup ne décide de rien : il demande la liste.
	var sorts: Array[FicheCapacite] = perso_actuel.get_capacites_de_camp()

	if sorts.is_empty():
		var aucun := Label.new()
		aucun.text = Traduction.texte("FICHE_PERSO_SORTS_DE_CAMP_TEXT")
		aucun.modulate = COULEUR_INFOS
		liste_sorts_hc.add_child(aucun)
		return

	# UNE SECTION PAR CATÉGORIE, dans l'ordre de SECTIONS_DES_SORTS ; la catégorie vient de la CAPACITÉ
	# elle-même (`cost`, l'énuméré AbilityCost).
	# On ne TRIE PAS la liste, on la filtre section par section : chaque section garde l'ordre que la fiche a rendu.
	for section in SECTIONS_DES_SORTS:
		var ceux_de_la_section: Array[FicheCapacite] = []
		for cap in sorts:
			if (section["costs"] as Array).has(_cost_de(cap)):
				ceux_de_la_section.append(cap)
		if ceux_de_la_section.is_empty():
			continue
		var titre_section := Label.new()
		titre_section.text = Traduction.texte(str(section["titre"]))
		titre_section.modulate = COULEUR_INFOS
		liste_sorts_hc.add_child(titre_section)
		for cap in ceux_de_la_section:
			_ajouter_lignes_sort_de_camp(cap)


## Les sections de la liste des sorts, dans l'ordre d'affichage. `NONE` est en DERNIER : ce qui n'est ni gratuit,
## ni à ressources, ni à emplacements, ni à usages limités finit là, et il figure pour qu'une capacité ne PUISSE
## PAS disparaître de la feuille — toute capacité a une section.
## `costs` est une LISTE : `MP` et `SP` sont la même catégorie (« ceux qui coûtent des TP »). `RECHARGE` vient
## après `DAILY` : c'est un usage limité, comme elle, mais qui se recharge à sa façon.
const SECTIONS_DES_SORTS: Array[Dictionary] = [
	{ "costs": [GameConstants.AbilityCost.ATWILL], "titre": "FICHE_SORTS_SECTION_ATWILL_TITLE" },
	{
		"costs": [GameConstants.AbilityCost.MP, GameConstants.AbilityCost.SP],
		"titre": "FICHE_SORTS_SECTION_MP_TITLE",
	},
	{ "costs": [GameConstants.AbilityCost.ENCOUNTER], "titre": "FICHE_SORTS_SECTION_ENCOUNTER_TITLE" },
	{ "costs": [GameConstants.AbilityCost.DAILY], "titre": "FICHE_SORTS_SECTION_DAILY_TITLE" },
	{ "costs": [GameConstants.AbilityCost.RECHARGE], "titre": "FICHE_SORTS_SECTION_RECHARGE_TITLE" },
	{ "costs": [GameConstants.AbilityCost.SLOT], "titre": "FICHE_SORTS_SECTION_SLOT_TITLE" },
	{ "costs": [GameConstants.AbilityCost.NONE], "titre": "FICHE_SORTS_SECTION_NONE_TITLE" },
]


## La catégorie d'une capacité, telle que LA FICHE LA PAIE. Rend `NONE` quand rien n'est renseigné : la
## capacité tombe alors dans la dernière section, jamais hors de la liste.
##
## On lit le coût EFFECTIF, PAS celui de la capacité : la fiche peut surcharger le coût d'un pouvoir (voir
## FicheEntite.cout_capacites) — un pouvoir PARTAGÉ ne se paie pas pareil selon qui le lance. TOUT passe par
## `get_cout_effectif` : le moteur, la fiche, le camp, le combat et cet écran.
func _cost_de(cap: FicheCapacite) -> int:
	if cap == null or perso_actuel == null:
		return int(GameConstants.AbilityCost.NONE)
	return int(perso_actuel.get_cout_effectif(cap))


## Les cibles d'un sort de camp n'apparaissent qu'une fois le sort CHOISI : la liste des sorts est une liste
## de boutons, et sous celui qu'on a choisi s'ouvrent ses cibles, et seulement les siennes.
##
## Le choix survit au rafraîchissement (voir _sort_de_camp_choisi) : le popup se rebâtit après chaque
## lancement.
func _ajouter_lignes_sort_de_camp(cap: FicheCapacite) -> void:
	var lanceable := perso_actuel.peut_lancer(cap)

	var titre := Button.new()
	titre.text = "%s  (%s)" % [cap.nom, perso_actuel.get_cout_texte(cap)]
	titre.tooltip_text = "%s\n%s" % [cap.description, perso_actuel.get_reserve_texte(cap)]
	titre.focus_mode = Control.FOCUS_NONE
	titre.alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.pressed.connect(_choisir_sort_de_camp.bind(cap))
	liste_sorts_hc.add_child(titre)

	# Les cibles de ce sort, dans leur propre boîte : c'est elle qu'on montre ou qu'on cache.
	var boite_des_cibles := VBoxContainer.new()
	boite_des_cibles.add_theme_constant_override("separation", 2)
	boite_des_cibles.visible = cap == _sort_de_camp_choisi
	liste_sorts_hc.add_child(boite_des_cibles)
	_sorts_de_camp[cap] = boite_des_cibles

	var lancements := LancementsDeCamp.cibles_possibles(cap, perso_actuel, _membres_de_l_equipe())
	if lancements.is_empty():
		var aucune_cible := Label.new()
		aucune_cible.text = Traduction.texte("FICHE_PERSO_LIGNES_SORT_DE_CAMP_TEXT")
		aucune_cible.modulate = COULEUR_INFOS
		boite_des_cibles.add_child(aucune_cible)
		return

	for lancement in lancements:
		var btn := Button.new()
		btn.text = lancement.libelle
		btn.focus_mode = Control.FOCUS_NONE
		# En lecture seule, les cibles se LISENT mais ne se cliquent pas (voir _rafraichir_sorts_de_camp).
		btn.disabled = not lanceable or mode_lecture_seule
		# Un sort qui vise toute l'ÉQUIPE (ALL_ALLY) passe par une confirmation ; les autres partent au clic.
		if int(cap.cible) == int(GameConstants.Target.ALL_ALLY):
			btn.pressed.connect(_confirmer_sort_de_camp.bind(cap, lancement.cibles))
		else:
			btn.pressed.connect(_lancer_sort_de_camp.bind(cap, lancement.cibles))
		boite_des_cibles.add_child(btn)
		_resserrer(btn)


## Le sort dont on regarde les cibles — un seul à la fois. Cliquer son nom l'ouvre, recliquer le referme.
##
## Les boîtes d'une liste rebâtie sont NEUVES : la garde `is_instance_valid` protège des anciennes, déjà
## libérées par le vidage de la liste.
func _choisir_sort_de_camp(cap: FicheCapacite) -> void:
	_sort_de_camp_choisi = null if _sort_de_camp_choisi == cap else cap
	for sort in _sorts_de_camp:
		var boite: Control = _sorts_de_camp[sort]
		if boite != null and is_instance_valid(boite):
			boite.visible = sort == _sort_de_camp_choisi


## Les cibles qu'un personnage peut soigner au camp : les membres de son équipe ou lui-même selon les sorts
## (SELF, ALLY, ALL_ALLY) ; sans équipe, il ne cible que lui-même.
##
## La règle vit dans LancementsDeCamp.cibles_pour, le camp du donjon s'en sert aussi.
func _membres_de_l_equipe() -> Array[FicheEntite]:
	return LancementsDeCamp.cibles_pour(perso_actuel)


## La question avant un sort qui touche tout le monde (ALL_ALLY) : elle NOMME les personnes concernées.
## Elle vit dans LancementsDeCamp, le camp du donjon pose la même question ; ici on ne dit que son titre, son
## verbe et ce qui suit la confirmation.
func _confirmer_sort_de_camp(cap: FicheCapacite, cibles: Array) -> void:
	if cap == null:
		return
	LancementsDeCamp.confirmer_sur_les_cibles(
		self, Traduction.texte("FICHE_PERSO_CONFIRMER_SORT_DE_CAMP_TEXT"), Traduction.texte("COMMON_LANCER_TEXT"),
		cap.nom, cibles, _lancer_sort_de_camp.bind(cap, cibles)
	)


## Lance un sort de camp. LA RÈGLE EST AILLEURS (LancementsDeCamp), la même que pour les potions du camp du
## donjon.
func _lancer_sort_de_camp(cap: FicheCapacite, cibles: Array) -> void:
	if perso_actuel == null or cap == null:
		return
	# Le geste se refuse en lecture seule (voir _rafraichir_sorts_de_camp).
	if mode_lecture_seule or mode_equipement_seul:
		return

	var rapport := LancementsDeCamp.lancer(perso_actuel, cap, cibles, null, GameState.get_regles())
	if not rapport["succes"]:
		_ecrire_message(Traduction.texte("FICHE_PERSO_SORT_DE_CAMP_TEXT_PEUT_PAYER") % [
			perso_actuel.nom, cap.nom, perso_actuel.get_cout_texte(cap)
		], false)
		return

	var phrases: PackedStringArray = rapport["phrases"]
	_ecrire_message(Traduction.texte("FICHE_PERSO_SORT_DE_CAMP_TEXT_LANCE") % [perso_actuel.nom, cap.nom, "  ".join(phrases)], true)
	rafraichir()
	fiche_modifiee.emit() # Rafraîchit aussitôt le bandeau d'équipe du donjon


## ==============================================================================
## NOM, RENVOI ET OUTILS
## ==============================================================================

func _on_renommer_perso_pressed() -> void:
	if perso_actuel == null:
		return
	var nouveau_nom := input_nom_perso.text.strip_edges()
	if nouveau_nom.is_empty():
		return
	perso_actuel.nom = nouveau_nom
	_ecrire_message(Traduction.texte("FICHE_PERSO_RENOMMER_PERSO_TEXT") % nouveau_nom, true)
	fiche_modifiee.emit()


func _on_btn_renvoyer_pressed() -> void:
	if perso_actuel == null or confirm_renvoyer == null:
		return
	confirm_renvoyer.title = Traduction.texte("FICHE_PERSO_BTN_RENVOYER_TEXT_RENVOYER_AVENTURIER")
	# Les CONSÉQUENCES en toutes lettres : on ne retire pas seulement un nom du roster, on jette son équipement
	# et son sac — c'est ce que `_on_confirmation_renvoi` effacerait avec la fiche.
	var texte := Traduction.texte("FICHE_PERSO_BTN_RENVOYER_TEXT_VOULEZ_VRAIMENT") \
		% perso_actuel.nom
	texte += Traduction.texte("FICHE_PERSO_BTN_RENVOYER_TEXT_QU_PORTE")
	if _est_en_exploration(perso_actuel):
		texte += Traduction.texte("FICHE_PERSO_BTN_RENVOYER_TEXT_EXPEDITION_QUITTE")
	confirm_renvoyer.dialog_text = texte
	confirm_renvoyer.popup_centered()


func _on_confirmation_renvoi() -> void:
	if perso_actuel == null:
		return

	var perso_a_supprimer := perso_actuel

	# 1. Le retirer de son équipe s'il appartient à une équipe
	for eq in GameState.equipes:
		if perso_a_supprimer in eq.membres:
			GameState.retirer_membre(eq, perso_a_supprimer)

	# 2. Le supprimer définitivement du roster de la guilde
	GameState.guilde_personnages.erase(perso_a_supprimer)
	GameState.sauvegarder_partie()

	# 3. Fermer la popup et prévenir la scène parente (Taverne / Gestion d'équipe)
	perso_actuel = null
	objet_selectionne = null
	hide()
	personnage_renvoye.emit(perso_a_supprimer)
	fiche_modifiee.emit()


func _est_en_exploration(perso: FicheEntite) -> bool:
	for eq in GameState.equipes:
		if perso in eq.membres and eq.statut == PartyData.Status.EXPLORATION:
			return true
	return false


func _ecrire_message(texte: String, succes: bool) -> void:
	if label_msg_equip == null:
		return
	label_msg_equip.text = texte
	label_msg_equip.modulate = Color.LIME_GREEN if succes else Color.TOMATO


func _vider_conteneur(conteneur: Node) -> void:
	if conteneur == null:
		return
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()
