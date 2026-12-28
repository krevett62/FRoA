class_name PopupFichePerso
extends PanelContainer

## Fiche de personnage, ouverte depuis la taverna (nom cliqué), le donjon (carte
## d'équipe) ou le combat (portrait). Trois modes :
## - normal         : équiper / retirer, donner un objet, renommer, renvoyer, sorts de camp
## - lecture seule  : consultation uniquement (combat, portrait). Le détail des objets reste
##   consultable, c'est justement là qu'on veut savoir ce que fait une potion.
## - équipement seul : équiper et retirer, rien d'autre. C'est le mode du tour de combat
##   « Équipement » (voir Combat._on_btn_equiper_pressed) : on paie son tour pour changer son
##   matériel, pas pour monter de niveau au milieu d'une mêlée.

signal fiche_modifiee
signal personnage_renvoye(perso: FicheEntite) # Prévient la Taverne de retirer sa carte

## ⭐ LA PALETTE VIENT DE `DescriptionObjet` : c'est lui qui écrit la description des objets, et le
## marchand s'en sert aussi. Une couleur ne se règle donc qu'à un seul endroit.
const COULEUR_BONUS := DescriptionObjet.COULEUR_BONUS
const COULEUR_MALUS := DescriptionObjet.COULEUR_MALUS
const COULEUR_INFOS := DescriptionObjet.COULEUR_INFOS
## ⭐ L'ORANGE DE L'AVERTISSEMENT (une charge qui coûte, sans encore clouer sur place) vient de la même
## palette : la fiche ne règle aucune couleur pour son compte.
const COULEUR_ATTENTION := DescriptionObjet.COULEUR_ATTENTION
## Une résistance (jusqu'à 100 %) est bleue : elle protège, sans être remarquable. Au-delà de
## 100 % elle devient verte (la cible absorbe l'élément), en dessous de zéro rouge.
const COULEUR_RESISTANCE := Color(0.55, 0.75, 1.0)
## ⭐ LA COULEUR DU GESTE SANS RETOUR (« Jeter ») : chaude pour qu'on la lise avant de cliquer.
const COULEUR_DANGER := Color(1.0, 0.5, 0.45)

## Le nombre de NIVEAUX D'EMPLACEMENTS de sorts : dix, de 0 à 9. C'est aussi la taille de
## `spell_slots_max` sur une fiche. C'est ce nombre qui décide du rangement par niveau des
## sorts à emplacement, dans l'onglet Sorts & Pouvoirs.
const NB_NIVEAUX_EMPLACEMENT := 10

## ⭐⭐⭐ LA PART MAXIMALE DE LA COLONNE QUE L'ÉQUIPEMENT PEUT RÉCLAMER (voir
## _ajuster_la_hauteur_de_l_equipement). ⚠️⚠️ ELLE EST BASSE À DESSEIN (demande de l'auteur, 8 déc.
## 2026 : « pour l'écran d'inventaire c'est difficile quand on a beaucoup d'objets… on réduit le bandeau
## des objets équipés (et on le remet avec un défilement) pour laisser plus de place à l'inventaire »).
##
## MESURÉ sur le harnais (Tests/vue_fiche.tscn, fenêtre 1920x1080) : les treize emplacements réclamaient
## ~570 px — dont DOUZE lignes « [VIDE] » — et le sac se retrouvait avec ~90 px, soit UN objet visible.
## Le bandeau est donc plafonné à un tiers de la colonne : il en montre environ huit et DÉFILE (c'est un
## ScrollContainer, ses treize emplacements restent atteignables), et le sac prend tout le reste.
## ⚠️ Le plancher de 60 px de _ajuster_la_hauteur_de_l_equipement protège les fenêtres très basses.
const PART_MAX_EQUIPEMENT := 0.35

## ⭐⭐ DE COMBIEN ON RESSERRE UNE LIGNE D'OBJET, en pixels de chaque côté du texte (voir _resserrer,
## demande de l'auteur : « tu peux resserrer les lignes d'emplacement même s'il n'y a que quelques
## pixels, les lignes sont assez grandes pour qu'un clic ne se trompe pas »). Mesuré : treize
## emplacements qui perdent six pixels chacun rendent une soixantaine de pixels au sac.
const MARGE_ROGNEE := 3.0

# --- Noeuds de la scène ---
@onready var input_nom_perso: LineEdit = find_child("InputNomPerso", true, false)
@onready var btn_renommer_perso: Button = find_child("BtnRenommerPerso", true, false)
## ⭐⭐ LE PORTRAIT (demande de l'auteur, 7 déc. 2026) : le bouton du bandeau, en tête de la fiche. Il
## MONTRE le portrait du personnage et sert à le changer — voir _rafraichir_le_portrait.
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
## ⭐⭐⭐ LES DEUX ASCENSEURS DE LA COLONNE DU MILIEU (voir _ajuster_les_deux_listes) : celui de
## l'équipement ne sert que de secours — il doit montrer ses treize emplacements d'un coup —, celui du
## sac est le vrai, et c'est lui qui prend la place qui reste.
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
## ⭐ LE MODE DU TOUR DE COMBAT « ÉQUIPEMENT » : équiper et retirer, rien de plus. Les gestes de la
## taverne (monter de niveau, distribuer des compétences, donner un objet, renommer, renvoyer,
## préparer ses sorts de camp) restent cachés — on ne monte pas de niveau au milieu d'une mêlée.
## Les deux drapeaux sont indépendants : `mode_lecture_seule` interdit tout, celui-ci n'autorise que
## le matériel. Faux partout ailleurs : les appelants existants ne voient aucune différence.
var mode_equipement_seul: bool = false
## Objet décrit dans le panneau de détail (clic sur une ligne d'équipement ou de sac)
var objet_selectionne: FicheItem = null

## ⭐⭐⭐ LES DEUX BOUTONS DE VOISINAGE (◀ ▶), dans la ligne du nom : ils passent d'une fiche à l'autre
## parmi les membres de l'équipe (voir _creer_boutons_de_voisinage).
var _btn_perso_precedent: Button = null
var _btn_perso_suivant: Button = null

## ⭐⭐⭐ LES SORTS DE CAMP (voir _ajouter_lignes_sort_de_camp) : la boîte des cibles de chaque sort, et
## celui dont on regarde les cibles — un seul à la fois. Les boutons « Lancer sur … » ne s'affichent
## qu'une fois le sort choisi : c'est ce qui fait une liste propre au lieu d'un mur de boutons.
var _sorts_de_camp: Dictionary = {}
var _sort_de_camp_choisi: FicheCapacite = null

## Colonne de gauche : trois vues du même personnage.
##   • Caractéristiques : qui il est, ses PV et sa réserve, ses défenses, ses caractéristiques ;
##   • Status           : ce qui encaisse (résistances par type), ses dons et ses compétences ;
##   • Sorts & Pouvoirs : TOUT ce qu'il peut lancer, avec le coût réel de chaque capacité.
## Les noms des nœuds de la scène sont restés ceux d'origine (LabelStats, BtnOngletFiche...) :
## ce sont les VUES qui ont été renommées, pas la scène.
enum OngletStats { CARACTERISTIQUES, STATUS, SORTS }
var onglet_stats: OngletStats = OngletStats.CARACTERISTIQUES

# Dialogue de don, construit dans le code (la liste des destinataires est dynamique)
var _dialogue_don: AcceptDialog
var _liste_destinataires: VBoxContainer

## LA BOURSE D'ÉQUIPE : le bouton (visible là où le lieu offre une auberge), son dialogue et sa
## liste. Construits en code comme le dialogue de don : la liste change à chaque geste.
##
## ⭐⭐⭐ ET LA BOURSE NE S'OUVRE QU'À LA TAVERNE (demande de l'auteur, 8 déc. 2026 : « le bouton bourse
## d'équipe est accessible même sur la carte. Il ne doit être accessible qu'à la taverne ! »).
## ⚠️⚠️ C'EST L'APPELANT QUI LE DIT, PARCE QUE LUI SEUL SAIT OÙ IL EST (`bourse_autorisee`) : la fiche
## s'ouvre de partout — hub, carte, donjon, camp — et la règle de `GameState` (« le lieu offre une
## auberge ET l'équipe y est ») ne suffisait pas : SUR LA CARTE, l'équipe qui vient de quitter la ville
## est encore « en ville », et son site est encore celui de la ville. Le bouton apparaissait donc en
## pleine route — c'est le défaut signalé.
## ⚠️ Le TÉMOIN de l'ancienne règle est conservé (il dit pourquoi le donjon ferme la porte, et il
## servira si l'on rouvre un jour la bourse à l'auberge ou au hub) : les deux conditions se cumulent.
var bourse_autorisee: bool = false
var _bouton_bourse: Button
var _dialogue_bourse: AcceptDialog
var _liste_bourse: VBoxContainer

# La MONTÉE DE NIVEAU : un bouton pour la faire, un pour trancher ce qu'elle ouvre. Construits dans
# le code eux aussi, parce que leur VISIBILITÉ est une règle (le MODE DE MONTÉE de la partie, voir
# GameConstants.ModeMontee) et qu'un nœud caché dans une scène ne dit pas pourquoi il est caché.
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
	# ⭐⭐⭐ LA FICHE PASSE AU-DESSUS DE TOUT, et c'est mesuré : ouverte depuis le menu de camp, elle
	# s'affichait « en partie » par-dessus — les deux se mélangeaient (défaut signalé par l'auteur).
	# Elle est le dernier mot de l'écran : elle doit donc être entièrement devant, partout où elle
	# s'ouvre (l'auberge, la taverne, le donjon, la carte, le camp).
	z_index = 100
	_creer_dialogue_don()
	_creer_boutons_de_montee()
	_creer_bouton_bourse()
	_creer_dialogue_bourse()
	_creer_boutons_de_voisinage()
	_ajuster_les_deux_listes()


## ⭐⭐⭐ L'ÉQUIPEMENT ENTIER, L'INVENTAIRE QUI DÉFILE (demande de l'auteur, 7 déc. 2026) : les
## emplacements forment une LISTE FERMÉE — on ne la coupe pas, on ne cherche pas ses bottes à la moitié
## d'un écran — tandis que le sac, lui, grandit sans fin et se parcourt debout.
##
## ⚠️ Les deux listes étaient EXPAND_FILL, avec 250 et 190 de minimum déclarés dans la scène : dans une
## fenêtre ordinaire la colonne donnait à chacune son minimum, et l'équipement se faisait rogner au
## huitième emplacement (« Jambes » à moitié visible — défaut signalé par l'auteur). L'équipement prend
## donc sa HAUTEUR NATURELLE, et l'inventaire garde tout le reste : c'est LUI qui a un ascenseur.
##
## ⚠️ La hauteur de l'équipement, elle, se règle à chaque REMPLISSAGE (voir _rafraichir_equipement) et
## non ici : elle suit le nombre d'emplacements et la hauteur des lignes du thème. Une valeur écrite
## ici serait fausse dès qu'on change de police ou qu'on ajoute un emplacement.
func _ajuster_les_deux_listes() -> void:
	if vue_caracteristiques != null:
		# ⭐ La ligne pointillée du survol annonçait « il y a quelque chose ici » : l'auteur la refuse.
		# L'info-bulle des paliers de charge reste — seule la ligne s'en va.
		vue_caracteristiques.hint_underlined = false
	if scroll_equip_perso != null:
		scroll_equip_perso.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	# ⭐⭐⭐ LE CADRE SUIT SON CONTENU, À CHAQUE FOIS QUE LE CONTENU CHANGE (défaut signalé par l'auteur :
	# « à la première ouverture de la fenêtre la liste est défilante, toutes les autres par la suite sont
	# ok »). ⚠️ Le réglage se faisait UNE seule fois, en différé après le remplissage : à la toute première
	# ouverture, la fenêtre n'a pas encore ses métriques de police, l'ajustement tombait à côté, et la
	# liste gardait les 250 px écrits dans la scène — il fallait faire défiler les treize emplacements.
	# `minimum_size_changed` arrive quand le contenu sait ENFIN sa taille : c'est le bon moment, et il
	# revient aussi chaque fois qu'on équipe ou qu'on retire quelque chose.
	if liste_equip_perso != null:
		liste_equip_perso.minimum_size_changed.connect(_ajuster_la_hauteur_de_l_equipement)
	# ⭐ Et il suit AUSSI la colonne : le plafond du garde-fou dépend de la hauteur qu'elle fait, laquelle
	# change quand la fenêtre change de taille.
	var colonne := scroll_equip_perso.get_parent() as Control
	if colonne != null:
		colonne.resized.connect(_ajuster_la_hauteur_de_l_equipement)
	# ⭐ ET QUAND LA FENÊTRE S'AFFICHE (défaut signalé par l'auteur : « à la première ouverture de la
	# fenêtre la liste est défilante, toutes les autres par la suite sont ok »). Le tout premier
	# affichage est le moment où les métriques de police arrivent pour de bon : c'est là qu'il faut
	# repasser, et nulle part ailleurs.
	visibility_changed.connect(_ajuster_la_hauteur_de_l_equipement)
	# ⭐ Et les lignes se touchent presque (la scène disait 4) : six pixels de moins par emplacement, pour
	# le sac, sans que deux lignes se confondent.
	if liste_equip_perso != null:
		liste_equip_perso.add_theme_constant_override("separation", 2)
	if scroll_inv_perso != null:
		# ⭐ Un minimum modeste : de quoi lire quelques objets, et surtout ne pas manger la colonne.
		scroll_inv_perso.custom_minimum_size.y = 60.0

	# ⚠️⚠️ LA BANDE VIDE EN BAS DE LA COLONNE, ELLE, RESTE (constatée au harnais, 8 déc. 2026) : le corps
	# de la fiche s'arrête avec son contenu et laisse trois cents pixels libres SOUS le sac, au-dessus du
	# pied de la fenêtre. Une tentative d'`HBoxContenu.size_flags_vertical = SIZE_EXPAND_FILL` n'a RIEN
	# changé à l'écran (capture identique) : elle a donc été RETIRÉE, plutôt que laissée là avec un
	# commentaire qui prétendrait le contraire. ⭐ Les pixels rendus par le bandeau, eux, vont bien au sac :
	# sa zone est passée d'UN objet visible à QUATRE (voir PART_MAX_EQUIPEMENT).


## ⭐⭐⭐ PASSER D'UNE FICHE À L'AUTRE DANS L'ÉQUIPE (demande de l'auteur : « on a de la place au niveau de
## l'intitulé du nom (qui permet de renommer le personnage) sur la feuille de personnage : on pourrait
## rajouter des boutons quand le personnage est dans une équipe pour passer de la fiche de l'un à l'autre »).
##
## ⚠️ L'ORDRE EST CELUI DE L'ÉQUIPE (voir GameState.equipes) : c'est exactement l'ordre que règle la gestion
## d'équipe (ses boutons ▲▼), donc les deux écrans racontent la même chose. Les boutons se posent dans la
## ligne du NOM, de part et d'autre du champ : là où il y a de la place, et sans toucher à la scène.
func _creer_boutons_de_voisinage() -> void:
	if input_nom_perso == null:
		return
	var parent := input_nom_perso.get_parent()
	if parent == null:
		return
	_btn_perso_precedent = _bouton_de_voisinage("◀", -1, "le précédent")
	parent.add_child(_btn_perso_precedent)
	parent.move_child(_btn_perso_precedent, input_nom_perso.get_index())
	_btn_perso_suivant = _bouton_de_voisinage("▶", 1, "le suivant")
	parent.add_child(_btn_perso_suivant)
	parent.move_child(_btn_perso_suivant, input_nom_perso.get_index() + 1)


func _bouton_de_voisinage(texte: String, pas: int, mot: String) -> Button:
	var bouton := Button.new()
	bouton.name = "BtnPerso%s" % ("Precedent" if pas < 0 else "Suivant")
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.tooltip_text = "Ouvrir la fiche de %s" % mot
	bouton.pressed.connect(_fiche_voisine.bind(pas))
	return bouton


## L'équipe dont ce personnage est membre — nulle s'il n'en a aucune (c'est alors que les deux boutons se
## cachent : on ne passe pas d'une fiche à l'autre quand il n'y a personne à côté).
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
	_btn_perso_precedent.tooltip_text = "Ouvrir la fiche de %s" % equipe.membres[
		posmod(rang - 1, equipe.membres.size())
	].nom
	_btn_perso_suivant.tooltip_text = "Ouvrir la fiche de %s" % equipe.membres[
		posmod(rang + 1, equipe.membres.size())
	].nom


## Le geste : on ouvre la fiche du VOISIN, dans le MÊME mode — on ne se met pas à pouvoir renommer depuis un
## portrait de combat en changeant de personnage. L'ordre est celui de l'équipe, et il BOUCLE : le dernier
## mène au premier (une équipe se lit comme un anneau, pas comme une ligne qui s'arrête).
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
		mode_equipement_seul
	)


## Point d'entrée unique, depuis n'importe quelle scène
func ouvrir(perso: FicheEntite, lecture_seule: bool = false, equipement_seul: bool = false) -> void:
	perso_actuel = perso
	mode_lecture_seule = lecture_seule
	mode_equipement_seul = equipement_seul
	objet_selectionne = null
	# ⭐ Un personnage neuf n'hérite pas du sort de camp qu'on regardait sur le précédent.
	_sort_de_camp_choisi = null
	_sorts_de_camp.clear()
	onglet_stats = OngletStats.CARACTERISTIQUES
	label_msg_equip.text = ""

	if perso == null:
		return

	# Renommer et renvoyer sont des gestes de la taverne : le mode « équipement seul » les cache
	# aussi (voir mode_equipement_seul).
	var taverne := not lecture_seule and not equipement_seul
	input_nom_perso.text = perso.nom
	input_nom_perso.editable = taverne
	# ⭐ ET LES DEUX BOUTONS DE VOISINAGE : ils n'apparaissent que si le personnage est dans une équipe d'au
	# moins deux membres, et leur info-bulle dit QUI ils ouvriront (voir _rafraichir_le_voisinage).
	_rafraichir_le_voisinage()
	btn_renommer_perso.visible = taverne

	# ⭐⭐ RENVOYER VAUT AUSSI EN EXPÉDITION (l'auteur : « on peut l'activer en expédition mais il faut
	# bien préciser les conséquences par un message (définitif, tout l'équipement/inventaire du
	# personnage perdu !) »). Le geste reste celui de la taverne, mais on ne le cache plus, et les
	# conséquences sont au survol puis dans la confirmation.
	if btn_renvoyer_perso != null:
		btn_renvoyer_perso.visible = taverne
		if taverne:
			var en_exploration := _est_en_exploration(perso)
			btn_renvoyer_perso.disabled = false
			btn_renvoyer_perso.tooltip_text = "Renvoyer définitivement de la guilde" \
				+ (". ⚠️ En expédition : son équipement et son sac partent avec lui." if en_exploration else "")

	_passer_devant()
	rafraichir()
	show()


## ⭐⭐⭐ LA FICHE PASSE DEVANT — ET C'EST L'ORDRE DES ENFANTS QUI LE DÉCIDE, PAS LE z_index.
##
## ⚠️ MESURÉ (harnais `Tests/vue_fiche.gd`, clic RÉEL sur « Fermer ») : la fiche ouverte depuis la
## gestion d'équipe était DESSINÉE devant (z_index 100 contre 20 — la capture le confirme, elle couvre tout)
## mais le clic était ramassé par la gestion d'équipe : `GestionEquipe.new()` est ajoutée par son hôte APRÈS
## la scène (voir Worldmap et Dungeon), elle est donc la DERNIÈRE enfant, et c'est cet ordre qui décide qui
## reçoit un clic. Le z_index, lui, ne décide que du dessin.
##
## Défaut signalé par l'auteur : « ce n'est pas un freeze ! C'est l'équipe gestion d'équipe qui absorbe les
## clics et du coup la fiche popup ne les reçoit pas, on ne peut plus interagir avec ! »
##
## On se remet donc en dernière position À CHAQUE OUVERTURE : un écran qui s'ouvre est celui qui reçoit le
## geste, par construction, chez tous ses hôtes (la taverne, le donjon, la carte, le camp, l'auberge).
func _passer_devant() -> void:
	var hote := get_parent()
	if hote != null and get_index() != hote.get_child_count() - 1:
		hote.move_child(self, -1)


## ⭐⭐ ÉCHAP REFERME LA FICHE — ET ELLE CONSOMME LA TOUCHE. Elle est le dernier mot de l'écran (voir
## _passer_devant) : la touche lui revient donc d'abord, et elle ne doit pas continuer sa route — sans quoi
## l'écran resté ouvert derrière (la gestion d'équipe) se refermerait tout seul sous ses pieds.
func _unhandled_input(evenement: InputEvent) -> void:
	if not visible:
		return
	if evenement is InputEventKey and evenement.is_pressed() and not evenement.is_echo():
		if (evenement as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			hide()


func rafraichir() -> void:
	if perso_actuel == null:
		return
	# ⭐ SA CHARGE, AVANT DE L'AFFICHER : son sac a pu changer ailleurs (butin, commerce, transfert), et
	# le palier d'encombrement doit être le bon — c'est lui qui pose les malus et qui décide si l'on
	# peut encore marcher (voir Charge, et la ligne de charge de l'en-tête).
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
## Deux boutons greffés sur la fiche, à côté de ce qu'ils concernent : la MONTÉE près du nom (c'est
## le personnage qui monte), les CHOIX à faire près de Fermer (c'est ce qui attend le joueur).
##
## ⚠️ En lecture seule (l'arène de debug, une fiche qu'on consulte en combat), on ne touche à rien :
## le bouton n'apparaît pas.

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

		# Le bouton des compétences vit à côté : c'est le même genre d'attente (« il te reste
		# quelque chose à trancher »), donc le même endroit.
		_bouton_competences = Button.new()
		_bouton_competences.focus_mode = Control.FOCUS_NONE
		_bouton_competences.pressed.connect(_on_competences_pressed)
		ligne_bas.add_child(_bouton_competences)

	_dialogue_choix = AcceptDialog.new()
	_dialogue_choix.title = "Choix à faire"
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


## Ce que la fiche propose, à chaque rafraîchissement : monter (si la classe, le mode de la PARTIE
## et l'XP le permettent) et trancher les choix en attente.
func _rafraichir_montee() -> void:
	var perso := perso_actuel
	if _bouton_montee != null:
		var possible := perso != null and not mode_lecture_seule and not mode_equipement_seul and perso.peut_monter_maintenant()
		_bouton_montee.visible = possible
		if possible:
			_bouton_montee.text = "Monter au niveau %d" % (perso.level + 1)
			_bouton_montee.tooltip_text = "%d XP acquise sur %d demandées." % [
				perso.xp_actuelle, perso.xp_requis_prochain_niveau()
			]
	if _bouton_choix != null:
		var nombre := perso.choix_en_attente.size() if perso != null else 0
		_bouton_choix.visible = perso != null and not mode_lecture_seule and not mode_equipement_seul and nombre > 0
		_bouton_choix.text = "Choix à faire (%d)" % nombre
		_bouton_choix.tooltip_text = "Dons, sorts ou points de caractéristique à répartir : la montée les a ouverts"


func _on_monter_de_niveau() -> void:
	if perso_actuel == null:
		return
	var logs := perso_actuel.augmenter_niveau()
	label_msg_equip.text = "  ·  ".join(PackedStringArray(logs))
	rafraichir()
	# Une montée ouvre souvent des choix : on les présente tout de suite, sans les IMPOSER — le
	# dialogue peut être fermé, et le bouton « Choix à faire » les rouvre tant qu'il en reste.
	if perso_actuel.a_des_choix_en_attente():
		_ouvrir_dialogue_choix()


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
		_titre_de_choix("Plus rien à choisir.")
		return
	for index in range(perso_actuel.choix_en_attente.size()):
		_remplir_un_choix(index)


## Un choix : ce qu'il faut en choisir, puis les candidats — une liste que le MOTEUR a déjà filtrée
## (ni ce qu'on possède déjà, ni ce qui demande un niveau plus haut : voir get_candidats_choix).
func _remplir_un_choix(index: int) -> void:
	var choix: Dictionary = perso_actuel.choix_en_attente[index]
	var type := str(choix.get("type", ""))
	var nombre := int(choix.get("nombre", 1))
	# Les POINTS À RÉPARTIR se présentent comme les autres choix, mais ce sont les caractéristiques
	# qui s'y listent : ils ont leur propre mise en forme.
	if type == "caracteristique":
		_remplir_choix_de_points(index, nombre)
		return
	# ⭐⭐⭐⭐⭐ LA VOIE (6 janv. 2027) : ses candidats ne sont pas des CAPACITÉS mais des semi-classes, donc elle se liste
	# à part — avec son nom et ce qu'elle apporte, et son clic passe par `choisir_sous_classe`.
	if type == "sous_classe":
		_remplir_choix_de_voie(index)
		return
	var nom_type := "Don" if type == "don" else "Sort"
	_titre_de_choix("%s%s à choisir : %d" % [nom_type, "s" if nombre > 1 else "", nombre])

	var candidats := perso_actuel.get_candidats_choix(index)
	if candidats.is_empty():
		_titre_de_choix("Aucun candidat : tout est déjà connu, ou le niveau requis manque.")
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
	morceaux.append(cap.categorie)
	morceaux.append("niveau %d" % cap.niveau_requis)
	if cap.cout_mana > 0:
		morceaux.append("%d %s" % [cap.cout_mana, GameConstants.get_nom_reserve_magie()])
	if not cap.description.is_empty():
		morceaux.append(cap.description)
	return " · ".join(morceaux)


## Trancher : le moteur range la capacité et décrémente le choix ; le dialogue se redessine, et se
## referme de lui-même quand il ne reste plus rien.
func _on_candidat_choisi(index: int, identifiant: String) -> void:
	if perso_actuel == null or perso_actuel.choisir_capacite(index, identifiant) == null:
		return
	rafraichir()
	if perso_actuel.a_des_choix_en_attente():
		_remplir_dialogue_choix()
	else:
		_dialogue_choix.hide()


## ⭐ UN CHOIX DE POINTS (voir CroissanceParPoints) : les caractéristiques du personnage, avec leur
## valeur du moment, et un clic par point. Le dialogue se redessine après chaque clic, donc le
## joueur voit son point atterrir — et il en reste d'autant moins.
##
## ⚠️ La liste vient du MOTEUR (FicheEntite.get_stats_choisissables) : ce sont les caractéristiques
## du système de la classe, figées au moment de la montée, et le clic passe par le moteur lui aussi.
func _remplir_choix_de_points(index: int, nombre: int) -> void:
	_titre_de_choix("Point%s à répartir : %d" % ["s" if nombre > 1 else "", nombre])
	for nom_stat in perso_actuel.get_stats_choisissables(index):
		var bouton := Button.new()
		bouton.text = "%s : %d" % [
			GameConstants.get_nom_caracteristique(nom_stat), perso_actuel.get_stat_totale(nom_stat),
		]
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.tooltip_text = "Ajouter 1 point (les objets et les dons de la fiche ne bougent pas)"
		bouton.pressed.connect(_on_caracteristique_choisie.bind(index, nom_stat))
		_liste_choix.add_child(bouton)


## ⭐⭐⭐⭐⭐ LE CHOIX DE LA VOIE (6 janv. 2027) : les semi-classes que la CLASSE ouvre, à ce que la fiche a le niveau
## de prendre. C'est le moteur qui a filtré la liste (`get_candidats_sous_classes`), l'écran ne fait que la montrer — et
## le clic passe par le moteur (`choisir_sous_classe`), qui écrit la voie, donne tout ce qu'elle apporte et retire le choix.
func _remplir_choix_de_voie(index: int) -> void:
	_titre_de_choix("Ta voie à choisir")
	var candidats := perso_actuel.get_candidats_sous_classes(index)
	if candidats.is_empty():
		_titre_de_choix("Aucune voie disponible : le catalogue n'en propose plus.")
		return
	for def_sous_classe in candidats:
		var bouton := Button.new()
		bouton.text = def_sous_classe.nom
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.focus_mode = Control.FOCUS_NONE
		bouton.tooltip_text = _description_de_voie(def_sous_classe)
		bouton.pressed.connect(_on_voie_choisie.bind(index, def_sous_classe.id))
		_liste_choix.add_child(bouton)


## Ce qu'on lit d'une voie avant de la prendre : ce qu'elle apporte (composé par la définition elle-même, voir
## DefinitionSousClasse.get_resume) et ce que son auteur en dit.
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


## Un point placé : le moteur monte la caractéristique de BASE et décrémente le choix. Le dialogue
## se redessine, et se referme de lui-même quand il ne reste plus rien à répartir.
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

## ⭐⭐ LE PORTRAIT DU PERSONNAGE (demande de l'auteur, 7 déc. 2026) : le bouton du bandeau montre le
## portrait et ouvre le choix. Il lit `FicheEntite.get_portrait()` — le chemin choisi en jeu d'abord,
## l'icône écrite dans la fiche ensuite — et c'est la FICHE qui sait charger, pas l'écran.
func _rafraichir_le_portrait() -> void:
	if btn_portrait == null or perso_actuel == null:
		return
	# ⭐⭐⭐ EN LECTURE SEULE, LE PORTRAIT NE SE CHANGE PAS (16 déc. 2026, défaut signalé par l'auteur : « quand on
	# ouvre la feuille en lecture seule on a quand même la possibilité de changer le portrait »). ⚠️⚠️ CE N'ÉTAIT PAS
	# QU'UN DÉFAUT D'ÉCRAN : changer le portrait ÉCRIT sur la fiche, donc le signal `fiche_modifiee` partait — et en
	# combat tactique, ce signal fait PAYER L'ACTION au héros (voir _sur_equipement_modifie). Regarder la fiche d'un
	# personnage pouvait donc lui coûter son tour, et c'est la vraie gravité de cette histoire.
	# ⭐ Le bouton RESTE VISIBLE — il MONTRE le portrait, ce qui est justement l'intérêt d'une fiche en lecture seule
	# — mais il est éteint, et un bouton éteint n'émet aucun `pressed` : la porte est fermée là où elle s'ouvre.
	btn_portrait.disabled = mode_lecture_seule
	# ⚠️ Typé : `:=` ne peut rien inférer d'une méthode appelée sur une fiche.
	var portrait: Texture2D = perso_actuel.get_portrait()
	btn_portrait.icon = portrait
	# ⚠️ Un bouton sans icône n'a que son texte : « Portrait… » dit alors ce que le clic fera.
	btn_portrait.text = "" if portrait != null else "Portrait…"


## Ouvre le choix du portrait. ⚠️ La fenêtre n'écrit rien : elle ANNONCE le chemin choisi, et c'est
## ici qu'on le range sur la fiche (voir _on_portrait_choisi).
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
	# ⭐⭐⭐ LES INFO-BULLES DES COMPÉTENCES (demande de l'auteur, 8 déc. 2026 : « il faudra leur rajouter
	# un tooltip en jeu pour préciser leurs différentes utilisations ») : les lignes de compétences
	# portent un `[hint=…]` du BBCode — voir _texte_onglet_caracteristiques. ⚠️ Godot SOULIGNE les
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


## Un onglet actif est un bouton désactivé (le clic ne relance rien) : c'est le repère
## visuel le plus simple, et il reste lisible sans couleur.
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


## Onglet « Caractéristiques » : le personnage, et ce qui le définit tout de suite — PV, réserve,
## ses valeurs de défense, ses caractéristiques. C'est ce qu'on regarde en premier.
##
## ⚠️ Les défenses y sont écrites comme le jeu les lit : la CA du d20, les TROIS DÉFENSES DE
## SAUVEGARDE juste après elle (elles valent 10 + la sauvegarde, comme la CA vaut 10 + l'armure),
## et la RM en POURCENTAGE. Le d100 n'a ni CA ni sauvegardes : il a ses quatre dérivées.
func _texte_onglet_caracteristiques() -> String:
	var p := perso_actuel
	var lignes := PackedStringArray()
	# ⭐⭐⭐ LE NOM DE LA CLASSE ET DE LA RACE VIENNENT DE LEURS RESSOURCES (16 déc. 2026, décision de l'auteur :
	# « ça doit DEGAGER ! On utilise une ressource et point »). ⚠️ C'était ICI que le code parlait à la place de la
	# donnée : la ligne affichait « Chaz (chasseur force) » — le nom écrit en dur dans constants.gd — pendant que la
	# ressource de la classe disait « Protecteur ». L'auteur changeait sa donnée et ne voyait rien bouger.
	# ⭐⭐⭐ ET UN NOM QUI SE TAIT NE S'ÉCRIT PAS (21 déc. 2026, demande de l'auteur : « si une race n'a pas de nom dans
	# son champ c'est possible de laisser l'affichage vide sur la fiche plutôt que l'ID […] j'ai laissé le nom vide
	# dans la définition du coup mais cela affiche l'ID en repli je suppose »).
	# ⚠️⚠️ C'EST LE CATALOGUE QUI DÉCIDE (`DefinitionsPersonnage.nom_de_race` / `.nom_de_classe` : une ressource sans
	# nom rend une chaîne vide), et la fiche se contente de NE PAS ÉCRIRE ce qui est vide : ni identifiant de repli, ni
	# espace en trop. Si les deux se taisent — une créature sans classe et sans nom de race — la ligne disparaît
	# plutôt que de laisser une ligne blanche.
	var identite := PackedStringArray()
	var nom_de_la_classe := DefinitionsPersonnage.nom_de_classe(p.classe)
	if not nom_de_la_classe.is_empty():
		identite.append(nom_de_la_classe)
	var nom_de_la_race := DefinitionsPersonnage.nom_de_race(p.race)
	if not nom_de_la_race.is_empty():
		identite.append(nom_de_la_race)
	if not identite.is_empty():
		lignes.append(" ".join(identite))
	lignes.append("Niveau %d" % p.level)
	# L'XP : le total ACQUIS, puis le palier du niveau suivant — une XP TOTALE, pas un reste
	# (le classeur donne « XP totale nécessaire pour ÊTRE à ce niveau » : 300/900 se lit donc
	# « 300 en tout, le niveau suivant à 900 »). Au plafond il n'y a plus de palier : on le dit,
	# plutôt que d'afficher le dernier chiffre de la table comme s'il restait à atteindre.
	# ⚠️ Un MONSTRE n'a pas de classe : pas de ligne du tout, sinon il annoncerait « 0/0 ».
	if p.get_definition_classe() != null:
		if p.plafond_atteint():
			lignes.append("XP : %d  ·  niveau maximum" % p.xp_actuelle)
		else:
			lignes.append("XP : %d / %d" % [p.xp_actuelle, p.xp_requis_prochain_niveau()])
	lignes.append("")
	# ⭐ Les PV EMPRUNTÉS se disent : une réserve au-dessus du maximum (« 27/20 ») passerait sinon
	# pour un bug, et l'échéance qui la reprend pour un vol (voir FicheEntite.ajouter_pv_temporaires).
	var emprunt := p.get_pv_temporaires()
	lignes.append("PV : %d / %d%s" % [
		p.pv_actuels, p.get_pv_max_totale(),
		"" if emprunt <= 0 else "  (+%d temporaires)" % emprunt,
	])
	if p.get_mp_max_totale() > 0:
		# La réserve de magie ne porte pas le même nom selon le jeu : le d100 l'appelle TP
		# (les points de technique du classeur), le d20 MP. C'est de l'affichage pur.
		lignes.append("%s : %d / %d" % [
			GameConstants.get_nom_reserve_magie(), p.mp_actuels, p.get_mp_max_totale(),
		])
	if p.get_sp_max_totale() > 0:
		lignes.append("%s : %d / %d" % [
			GameConstants.get_nom_reserve_sp(), p.sp_actuels, p.get_sp_max_totale()
		])
	# ⭐⭐⭐ LE DÉPLACEMENT, DANS TOUS LES SYSTÈMES (21 déc. 2026, demande de l'auteur : « afficher le déplacement total
	# (base + tous les modificateurs: classe + objet + effets actifs) dans la fiche personnage (tous les modes
	# d20/d100/srpg) ça reste une valeur importante (sauf en mode couloir, mais ça ne coute rien de l'afficher malgré
	# tout) »).
	# ⚠️⚠️ IL SE LIT SUR LA FICHE — `get_vitesse_cases_totale` — et JAMAIS recomposé ici : c'est la même porte que le
	# plateau tactique et stratégique (`ReglesTactiques.points_de_mouvement`), donc ce que la fiche annonce est ce que le
	# combat jouera. Le mode couloir ne s'en sert pas, et la ligne s'écrit quand même : c'est une caractéristique du
	# personnage, pas une règle d'un mode.
	lignes.append("Déplacement : %d cases" % p.get_vitesse_cases_totale())
	# ⭐⭐⭐ CE QUI TOUCHE ET CE QUI ENCAISSE, PAR SYSTÈME (21 déc. 2026) : le d20 a une classe d'armure et un bonus
	# d'attaque ; le d100 — ET LE SRPG, QUI EN DESCEND — a quatre valeurs dérivées (Att/Mag/Def/Mdf) et AUCUNE
	# classe d'armure. C'est exactement la feuille SRPG demandée par l'auteur : « les 4 valeurs dérivées comme elles
	# sont écrites déjà pour le d100 ».
	if not est_le_d20():
		# ⚠️ LES QUATRE ABRÉGÉS SE LISENT DANS LE CATALOGUE (24 déc. 2026, demande de l'auteur : « les abrégés de stats
		# secondaires du d100 et du srpg, j'aimerais les modifier ») : ils étaient écrits ICI, en dur, et les mêmes
		# pour les deux systèmes — les changer demandait de toucher à l'affichage, et jamais pour un seul des deux.
		# Ils vivent maintenant dans GameConstants.ABREVIATIONS_STATS_DERIVEES_D100 / _SRPG.
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("attaque"), p.get_stat_totale("attaque"),
			GameConstants.get_abrege_stat_derivee("magie"), p.get_stat_totale("magie")
		])
		lignes.append("%s : %d      %s : %d" % [
			GameConstants.get_abrege_stat_derivee("defense"), p.get_stat_totale("defense"),
			GameConstants.get_abrege_stat_derivee("mdf"), p.get_stat_totale("mdf")
		])
	else:
		lignes.append("CA : %d" % p.get_stat_totale("classe_armure"))
		lignes.append("Attaque : %s" % GameConstants.formater_modificateur(p.get_bonus_attaque_arme()))
		var regles_d20 := ReglesD20.new()
		# ⭐⭐ LES DÉGÂTS DE L'ARME TENUE — demande de l'auteur (10 déc. 2026) : « une ligne indiquant les dégâts
		# de l'arme actuellement équipée sous forme dé + bonus/malus total (et une seconde ligne en dessous si on
		# tient une arme en main gauche aussi) ». Elles se lisent JUSTE SOUS l'attaque : ce qu'on touche, puis ce
		# qu'on fait mal — et la seconde n'existe que s'il y a vraiment une arme à gauche.
		# ⚠️⚠️ LE CALCUL N'EST PAS ÉCRIT ICI : c'est celui du système de règles (ReglesD20.texte_degats_arme),
		# celui-là même que le combat joue (FicheEntite.attaquer_avec_arme) — la fiche et le coup ne peuvent
		# donc pas se contredire sans que `test_attaque_arme` ne tombe.
		lignes.append("Arme : %s" % regles_d20.texte_degats_arme(p))
		if p.get_arme_secondaire() != null:
			lignes.append("Arme (gauche) : %s" % regles_d20.texte_degats_arme(p, true))
		# ⭐⭐⭐ L'INITIATIVE : LE BONUS TOTAL, MODIFICATEUR DE DEXTÉRITÉ COMPRIS — demande de l'auteur :
		# « au niveau de l'initiative peux-tu indiquer le bonus total de celle-ci en incluant le
		# modificateur de dextérité (comme elle est calculée en combat) ».
		# ⚠️⚠️ LE CALCUL N'EST PAS ÉCRIT ICI : c'est celui du système de règles (ReglesD20.bonus_initiative),
		# celui-là même que le combat ajoute à son d20. Afficher `get_stat_totale("initiative")` seul — le
		# champ de la fiche et ses dons — annonçait +2 là où le combat jouait +5 : la part de la Dextérité
		# manquait, et c'est exactement ce que l'auteur a remarqué.
		# ⚠️ Le d100 ne la lit pas ici : sa formule est celle de ReglesD100.jet_initiative, sur l'Agilité.
		lignes.append("Initiative : %s" % GameConstants.formater_modificateur(
			regles_d20.bonus_initiative(p)
		))
		# ⭐ LES DÉGÂTS : ce que le personnage ajoute à TOUT ce qu'il inflige, coup d'épée comme
		# sort. Affiché même à zéro, comme l'initiative au-dessus : une ligne qu'on cherche ne doit
		# pas apparaître et disparaître selon la valeur.
		lignes.append("Dégâts : %s" % GameConstants.formater_modificateur(p.get_stat_totale("degats")))
		# Les trois défenses de sauvegarde SONT des défenses, au même titre que la CA : elles
		# viennent donc juste après, sous la forme « le modificateur, puis la valeur » — VIG +3
		# (13) se lit « 10 + 3 », exactement comme la CA se lit « 10 + l'armure ».
		for entree in get_defenses_de_sauvegarde():
			lignes.append("%s %s (%d)" % [
				entree[0],
				GameConstants.formater_modificateur(p.get_stat_totale(entree[1])),
				regles_d20.valeur_defense_de_sauvegarde(p, entree[1]),
			])
	# ⭐⭐⭐ LE SRPG N'ANNONCE PAS DE NOMBRE D'ATTAQUES (demande de l'auteur, 21 déc. 2026 : « enlever "attaque" ») :
	# ses coups ne se comptent pas par attaque, ils viennent de l'écart de Speed (voir ReglesStrategiques) — « Attaques :
	# 1 » n'y dirait donc rien de ce que le combat joue. Les deux autres systèmes la gardent.
	# ⚠️ « Attaques » (cette ligne-ci, le NOMBRE de coups) et « Attaque : +n » (la ligne du d20, plus haut, ce qui
	# TOUCHE) sont deux choses différentes : seule la première s'en va.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.SRPG:
		lignes.append("Attaques : %d" % p.get_nb_attaques())
	# ⭐ LA FATIGUE N'EST PAS AU PROGRAMME EN d100 : la ligne disparaît entièrement (le système l'ignore
	# complètement, voir Fatigue). En d20, elle est TOUJOURS là, même à zéro — une ligne qu'on cherche
	# ne doit pas apparaître et disparaître selon sa valeur.
	if Fatigue.est_geree():
		lignes.append("Fatigue : %s" % Fatigue.get_texte(p.fatigue))
	lignes.append("États : %s" % _texte_etats(p))
	lignes.append("")
	# Les caractéristiques du système, puis la RM : c'est un POURCENTAGE de chances de résister,
	# pas un modificateur — d'où son signe « % », dans les deux systèmes.
	#
	# ⭐ LA FORME de chaque caractéristique est écrite dans _valeur_avec_bonus (le total, ce que la
	# caractéristique apporte aux jets, puis ce qui modifie la valeur de base — ou, en d100, le total
	# et son renfort). Ce qui suit la boucle est de la même FAMILLE et se lit dans le même souffle :
	# la RM, la dissimulation, puis les résistances de sorts du d20. Ce sont des défenses de la
	# personne, pas des résistances par type de dégâts (celles-là vivent sur l'onglet Status).
	for entree in get_caracteristiques_affichees():
		var cle: String = entree[1]
		lignes.append("%s : %s" % [entree[0], _valeur_avec_bonus(p, cle)])
	# ⭐⭐⭐ LES SIX VALEURS DE COMBAT DU SRPG, JUSTE SOUS SES SEPT CARACTÉRISTIQUES (demande de l'auteur, 21 déc.
	# 2026) : PRE, ESQ, CRT, EVI, PWR, RFL — les deux moitiés de ses deux formules de toucher, mises à plat.
	# ⚠️⚠️ ELLES SE CALCULENT DANS LES RÈGLES (voir ReglesStrategiques), PAS ICI : la fiche affiche ce que le
	# combat juge, exactement comme la RM ou l'initiative — un écran qui referait le calcul pourrait annoncer
	# autre chose que le dé.
	# ⚠️ ELLES REMPLACENT LA RM ET LA DIS (voir plus bas) : ce système ne juge pas la magie sur un pourcentage de
	# résistance, mais sur la Résistance elle-même — les six disent donc tout ce qu'on peut dire d'un coup.
	if est_le_srpg():
		# ⚠️ LES SIX SIGLES SE LISENT DANS LE CATALOGUE (24 déc. 2026, demande de l'auteur : « les 6 valeurs (PRE,
		# CRT, ESQ, etc…) en constante éditable si je souhaite modifier les sigles utilisés ») : ils étaient écrits
		# ICI, en dur, et l'essai les recopiait. Ils vivent maintenant dans
		# GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG — les VALEURS, elles, se calculent toujours dans les règles.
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
	# ⚠️⚠️ MASQUÉE EN SRPG (demande de l'auteur, 21 déc. 2026 : « RM et DIS tu peux les masquer ») : ce système
	# ne résiste pas à la magie par un pourcentage, il l'esquive par sa Résistance (voir RFL, et les six valeurs
	# de combat juste au-dessus). Un « RM : 0 %» y serait une ligne morte.
	if not est_le_srpg():
		lignes.append("RM : %d %%" % p.get_stat_totale("mr"))
	# ⭐⭐ LA RÉSISTANCE AUX ÉTATS, juste entre les deux : c'est le second chiffre « MagicResist% » de
	# Wizardry, un pourcentage comme la RM — mais pour les sorts qui INFLIGENT un état (sommeil,
	# pétrification, mort subite) au lieu de ceux qui frappent. Les deux se touchent parce qu'elles
	# sont la même famille, dans l'ordre des champs de la fiche (voir FicheEntite.statuts_resistance).
	# ⚠️ ELLE S'ÉCRIT TOUJOURS, comme « DIS » : « RM états : 0 % » dit quelque chose (cette personne
	# n'esquive aucun état), là où une ligne absente laisserait un doute sur la valeur.
	# ⚠️ MASQUÉE EN SRPG, AVEC LA RM ET LA DIS (elles sont de la même famille : des défenses en pourcentage que
	# ce système n'a pas).
	if not est_le_srpg():
		lignes.append("RM états : %d %%" % p.get_stat_totale("statuts_resistance"))
	# ⭐ La DISSIMULATION est de la même famille — un pourcentage de chances, pas un modificateur —
	# donc elle s'écrit pareil, sous son SIGLE : « DIS », comme la RM, SR, PEN, DR et ER. Et elle
	# s'écrit TOUJOURS : cacher une seule ligne parmi celles-là n'aurait aucun sens, et « DIS : 0 % »
	# dit quelque chose (cette personne ne se cache pas), là où une ligne absente laisse un doute.
	# ⚠️ MASQUÉE EN SRPG (voir RFL) : la dissimulation est une défense en pourcentage du d100.
	if not est_le_srpg():
		lignes.append("DIS : %d %%" % p.get_stat_totale("dissimulation"))
	# ⭐ LES RÉSISTANCES DE SORTS (d20 seulement) SONT DE LA FAMILLE de la RM et de la dissimulation :
	# des défenses de la personne, pas des résistances par type de dégâts. Elles vivent donc ICI,
	# juste sous elles — SR/PEN puis DR/ER, comme le moteur les porte (PEN est le pendant OFFENSIF
	# de SR). Le d100 n'en a pas : sa RM en pourcentage joue ce rôle.
	# ⚠️ CE SONT DES DÉFENSES DU d20, ET DE LUI SEUL : le d100 ne les a pas (sa RM en pourcentage joue ce rôle), et
	# le SRPG, qui en descend, pas davantage — « SR : 0  PEN : 0 » n'y dirait rien. La question est donc « est-ce le
	# d20 ? », et non « est-ce autre chose que le d100 ? » : les deux se confondaient tant qu'ils n'étaient que deux.
	if est_le_d20():
		lignes.append("SR : %d   PEN : %d" % [
			p.get_stat_totale("sr"), p.get_stat_totale("penetration_sorts")
		])
		# ⭐⭐⭐⭐⭐ LE NIVEAU SE LIT SUR LA MÊME LIGNE (8 janv. 2027, l'auteur : « dr/er apparaissent déjà dans la fiche
		# en d20, seul le niveau » — et « ne soit pas trop verbeux ») : le nom de la catégorie entre parenthèses, tel
		# quel, sans phrase. C'est le « DR n/magie » d'un bloc de statistiques (voir `FicheEntite.drlevel` et
		# `FicheEntite.erlevel`), et il ne s'écrit QUE s'il est renseigné : un « (Aucune) » sur chaque fiche du jeu ne
		# dirait rien, et ces deux champs valent zéro partout aujourd'hui.
		# ⭐ L'ER S'ÉCRIT EN POURCENTAGE, comme la RM et la DIS au-dessus : elle prend une PART des cinq éléments, là
		# où la DR retire des POINTS aux trois physiques — la ligne le dit, sinon les deux chiffres se liraient pareil.
		# ⭐⭐⭐⭐⭐ ET SA MATIÈRE À CÔTÉ DE SON NIVEAU (10 janv. 2027 — voir `FicheEntite.drmatiere`) : « DR : 5 (Magique,
		# Argentée) », ou l'un des deux seulement s'il n'y a que lui. Même règle de silence : rien de renseigné, rien
		# d'écrit. ⚠️ L'ER, elle, n'a PAS de matière (décision de l'auteur).
		var morceaux_de_la_dr := PackedStringArray()
		if p.drlevel > 0:
			morceaux_de_la_dr.append(GameConstants.get_nom_rarete(p.drlevel))
		if p.drmatiere != GameConstants.Matiere.AUCUNE:
			morceaux_de_la_dr.append(GameConstants.get_nom_matiere(p.drmatiere))
		var niveau_dr := "" if morceaux_de_la_dr.is_empty() else " (%s)" % ", ".join(morceaux_de_la_dr)
		var niveau_er := "" if p.erlevel <= 0 else " (%s)" % GameConstants.get_nom_rarete(p.erlevel)
		lignes.append("DR : %d%s   ER : %d %%%s" % [
			p.get_stat_totale("dr"), niveau_dr, p.get_stat_totale("er"), niveau_er
		])
	lignes.append("")
	# ⭐⭐⭐ LA LIGNE DE CHARGE, COLORÉE ET OUTILLÉE (demande de l'auteur) : le second chiffre est celui de
	# la SURCHARGE (voir Charge.get_texte), le mot dit le palier, et la COULEUR le crie — vert tant qu'on
	# est léger, orange encombré, rouge surchargé. Le SURVOL détaille les paliers (l'info-bulle ne tient
	# pas sur une ligne : c'est là que se lisent le seuil d'encombrement, les malus et le rythme de marche).
	# ⭐⭐⭐ LA LIGNE DU SRPG S'APPELLE « INVENTAIRE » (demande de l'auteur, 21 déc. 2026 : « renommer charge en
	# inventaire et mettre une valeur maxi d'inventaire à 6 ») : ce jeu n'a ni fatigue ni charge, seulement une
	# limite d'objets (GameConstants.INVENTAIRE_MAX_SRPG). La ligne ne dit donc ni palier, ni seuil, ni malus —
	# seulement ce qu'il porte et ce qu'il peut porter — et sa couleur ne s'allume QUE sur un dépassement, le seul
	# cas qui demande un geste.
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.SRPG:
		lignes.append("Inventaire : %s" % _l_inventaire_en_couleur(p))
	else:
		lignes.append("[hint=\"%s\"]Charge : %s[/hint]" % [
			Charge.get_detail_des_paliers(p), _charge_en_couleur(p)
		])
	# ⭐⭐⭐ PLUS D'OR SUR LA FICHE (demande de l'auteur, 8 déc. 2026 : « on peut retirer la mention "Or: 100"
	# sur les feuilles de personnage »). ⚠️ C'était `GameState.gold` — l'or de la PARTIE, pas celui du
	# personnage — affiché sur chaque fiche : on croyait lire la bourse de quelqu'un, et c'était celle de
	# tous. Il est déjà là où il doit l'être (le bandeau de l'écran principal, l'auberge, le temple, le
	# marché), et la taverne le dit en tête depuis le même jour.

	return "\n".join(lignes)


## LA VALEUR D'UNE STATISTIQUE, TELLE QU'ELLE SE LIT — et elle ne se lit pas pareil dans les deux
## systèmes.
##
## ⭐ EN d20 : « 17 (+3) [+1] ». Le TOTAL d'abord (c'est lui qu'on jette), puis DEUX nombres qui
## disent deux choses différentes :
##   • (+3) — ce que la caractéristique APPORTE aux jets, sa règle du d20 : (valeur − 10) / 2. C'est
##     le modificateur des tests, des sauvegardes, des compétences ;
##   • [+1] — ce qui MODIFIE la valeur de base : un objet équipé, un état (une bénédiction), un don
##     passif. Le 17 vaut donc 16 en base, plus 1.
## Les confondre ferait croire qu'une Force de 12 donne +1 aux jets — alors qu'elle les influence par
## son seul modificateur.
##
## EN d100 — ET EN SRPG, qui en descend : « 17 (+1) », comme avant — ces systèmes ne dérivent pas de modificateur de caractéristique,
## sa valeur EST ce qu'on compare.
##
## La couleur suit le SIGNE de chaque nombre (vert quand ça ajoute, rouge quand ça retire, rien à
## zéro), avec les deux couleurs de toute la fiche : un renfort se lit donc vert partout, au même
## vert que l'aperçu d'un objet.
func _valeur_avec_bonus(p: FicheEntite, cle: String) -> String:
	var bonus := p.get_bonus_de_stat(cle)
	if not est_le_d20():
		return "%d %s" % [
			p.get_stat_totale(cle),
			_colorer("(%s)" % GameConstants.formater_modificateur(bonus), bonus),
		]
	var modificateur := p.get_modificateur(cle)
	return "%d %s %s" % [
		p.get_stat_totale(cle),
		_colorer("(%s)" % GameConstants.formater_modificateur(modificateur), modificateur),
		_colorer("[%s]" % GameConstants.formater_modificateur(bonus), bonus),
	]


## Un fragment de texte coloré selon le SIGNE d'une valeur : VERT quand ça ajoute, ROUGE quand ça
## retire, et **rien du tout** quand il n'y a rien à dire — une fiche sans renfort ne change donc pas
## d'aspect.
## ⭐⭐⭐ LA COULEUR DE LA LIGNE DE CHARGE (demande de l'auteur) : VERT tant qu'on est léger, ORANGE encombré,
## ROUGE surchargé.
##
## ⚠️ La couleur ne compte PAS les paliers : elle se DÉDUIT de ce qu'ils coûtent. Celui qui cloue sur
## place est rouge, celui qui fait payer est orange, celui qui ne coûte rien est vert. Un palier ajouté
## demain se colore donc tout seul — et le jour où l'auteur déplace un seuil, c'est toujours le bon
## palier qui change de couleur.
func _charge_en_couleur(p: FicheEntite) -> String:
	var palier := Charge.get_palier(p)
	var teinte := COULEUR_BONUS
	if palier.bloque_le_pas:
		teinte = COULEUR_MALUS
	elif not palier.effets.is_empty():
		teinte = COULEUR_ATTENTION
	return "[color=#%s]%s[/color]" % [teinte.to_html(false), Charge.get_texte(p)]


## ⭐⭐⭐ LE SAC DU SRPG, EN UNE LIGNE (voir la ligne d'inventaire de la colonne de gauche) : « 3 / 6 », et rouge
## au-delà de la limite — c'est le seul cas qui demande un geste. Le compte vient de Charge.get_charge(), LA
## fonction qui compte les objets dans tous les systèmes : la fiche et la règle ne peuvent donc pas se contredire.
## ⚠️ Il n'y a pas de paliers ici, et c'est voulu : rien à déplier, donc pas d'info-bulle.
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
## Une SEULE liste par type, celle des résistances, colorée selon ce qu'elle DIT et portant son mot
## sur chaque ligne (« vulnérable » sous zéro, « résistant » jusqu'à 100 %, « immunisé » à 100 %,
## « absorbe » au-delà). Les types parcourus sont ceux du SYSTÈME de la partie (15 en d20, 24 en
## d100) : la liste parle donc le vocabulaire du jeu joué.
##
## ⚠️ Les résistances de SORTS du d20 (SR/PEN puis DR/ER) ne sont PLUS ici : elles ont rejoint la RM
## et la dissimulation sur Caractéristiques, dont elles sont la famille. Ce qui reste sur cet onglet :
## les états en cours, les immunités, les résistances par TYPE, les réductions, les dons et les
## compétences.
func _texte_onglet_status() -> String:
	var p := perso_actuel
	var lignes := PackedStringArray()
	var en_d100 := GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100

	# Les états en cours (Poison, Bénédiction...) : c'est ce qu'on veut voir en premier,
	# juste avant les tableaux de chiffres.
	var effets := p.get_effets_actifs()
	lignes.append("[b]ÉTATS EN COURS[/b]")
	if effets.is_empty():
		lignes.append("aucun")
	else:
		for entree in effets:
			lignes.append("%s  %s — %s" % [
				entree.sigle, entree.texte, "favorable" if entree.positif else "subi"
			])
	lignes.append("")

	# LES IMMUNITÉS : les états que ses dons empêchent de prendre (le sommeil d'un elfe). La
	# section ne paraît que s'il y en a : c'est assez rare pour ne pas mériter un « aucune » sur
	# toutes les fiches du jeu.
	var immunites := p.get_immunites()
	if not immunites.is_empty():
		lignes.append("[b]IMMUNITÉS[/b]")
		for id_immunise in immunites:
			var statut_immunise := Statuts.get_statut(id_immunise)
			lignes.append(statut_immunise.nom if statut_immunise != null else id_immunise)
		lignes.append("")

	# Ce qui encaisse : une ligne par type qui a quelque chose à dire, les autres n'existent
	# pas pour ce personnage et n'encombrent pas la vue.
	lignes.append("[b]RÉSISTANCES[/b]")
	var quelque_chose := false
	for type_degat in _types_de_defense(p):
		var ligne := _ligne_de_defense(p, type_degat)
		if not ligne.is_empty():
			lignes.append(ligne)
			quelque_chose = true
	# ⚠️ ET CE QU'ON N'A PAS PU LIRE se dit : une clé mal écrite (le NOM du type au lieu de sa clé)
	# ne compte pas pour le moteur, et la taire ferait croire à une résistance qui n'agit pas.
	for cle in _cles_de_type_inconnues(p):
		lignes.append(
			"[color=#d08a8a]« %s » : clé de type inconnue — écrire le type de l'énuméré (FEU, POISON…)[/color]" % cle
		)
		quelque_chose = true
	if not quelque_chose:
		lignes.append("aucune")
	lignes.append("")

	# Les réductions fixes (des points retirés aux dégâts) : le d100 n'en utilise pas. « fixes » est
	# parti : les réductions le sont toutes, le préciser n'apprenait rien.
	if not en_d100:
		_ajouter_section_par_type(lignes, "[b]RÉDUCTIONS[/b]", _totaux_reductions(p), "", true)
		lignes.append("")

	# ⭐⭐⭐ LES DONS ONT QUITTÉ CET ONGLET (demande de l'auteur : « déplace les dons dans le dernier onglet
	# sous les "Sorts & Pouvoirs (X)" ») : ils s'écrivent désormais sous le titre « TRAITS & DONS », à la
	# suite des sorts — là où l'on cherche ce que le personnage peut faire. ⚠️ `_dons` reste dans le fichier
	# (le geste est réversible) mais n'est plus appelé ici.

	lignes.append("[b]COMPÉTENCES[/b]")
	# On parcourt le CATALOGUE (GameConstants.COMPETENCES) : en ajouter une ne touche donc pas cet
	# écran. Et chaque bonus se lit par get_bonus_competence, le point UNIQUE du moteur — les dons
	# et les états y sont déjà comptés, exactement comme en jeu.
	for entree in GameConstants.COMPETENCES:
		var id_competence := str(entree["id"])
		var total := GameConstants.formater_modificateur(p.get_total_competence(id_competence))
		# ⭐ LA FORME DEMANDÉE : « Athlétisme (FOR): +5 - M ». Le nom, la CARACTÉRISTIQUE qui porte la
		# compétence (en d20 c'est elle qui s'ajoute au dé : la nommer dit d'où vient le nombre), le
		# bonus total, puis le SIGLE du degré — voir get_marque_competence. En d100, la
		# caractéristique ne s'ajoute pas au jet (la feuille donne le bonus d'un bloc) : la ligne
		# reste donc « Nom : +5 », et le classeur garde son écriture.
		var ligne := ""
		if en_d100:
			ligne = "%s : %s" % [str(entree["nom"]), total]
		else:
			var abrege := GameConstants.get_abrege_stat(
				GameConstants.get_stat_caracteristique_competence(id_competence)
			)
			ligne = "%s (%s): %s" % [str(entree["nom"]), abrege, total]
		# ⚠️ LE SEUL SIGLE EST LE DEGRÉ, et c'est voulu : D, M et E disent ce que le nombre VAUT (ils
		# entrent dans son calcul), alors que « hors classe » ne le change pas d'un point — l'écrire à
		# côté des autres ferait croire à un quatrième degré (retiré à la demande de l'auteur).
		# « Rien si rien à préciser » : une compétence nue se dit donc tout court.
		var marque := p.get_marque_competence(id_competence)
		if not marque.is_empty():
			ligne += " - " + marque
		# ⭐⭐⭐ L'INFO-BULLE (demande de l'auteur, 8 déc. 2026 : « il faudra leur rajouter un tooltip en
		# jeu pour préciser leurs différentes utilisations ») : chaque ligne de compétence porte ce
		# qu'elle SERT, au survol. Le mécanisme est celui de la zone de texte elle-même — la balise
		# `[hint]` du BBCode — et LE TEXTE VIENT DU CATALOGUE, jamais d'ici : une seule version pour
		# tous les écrans (voir GameConstants.get_utilisation_competence).
		# ⚠️ Pas de guillemet double dans un texte d'info-bulle : la balise ne sait pas les échapper.
		lignes.append(
			"[hint=\"%s\"]%s[/hint]" % [GameConstants.get_utilisation_competence(id_competence), ligne]
		)
	lignes.append(_etat_competences(p))

	return "\n".join(lignes)


## ⭐ COMMENT ON PAIE UNE COMPÉTENCE SUIT L'ÉDITION DE LA FICHE, jamais ce que la CLASSE déclare :
## une même liste de classe porte les DEUX (les points de la 3e, le nombre de choix de la 4e/5e —
## voir COMPETENCES_DE_CLASSE_PAR_ARCHETYPE), et c'est le personnage qui est en 3e ou en 5e. C'est
## déjà la règle du sélecteur (voir SelecteurCompetences._ecrire_etat) ; la lire autrement annonçait
## « 36 points » à un personnage de 5e, dont aucune case ne permet d'en dépenser un seul.
##
## Rend { "nombre": int, "points": bool } — vide quand il n'y a rien à distribuer du tout.
func _reste_a_distribuer(p: FicheEntite) -> Dictionary:
	if p.get_edition() == GameConstants.EditionD20.EDITION_3:
		var points := p.get_points_competences_disponibles()
		return {"nombre": points, "points": true} if points > 0 else {}
	var choix := p.get_competences_maitrisables_restantes()
	return {"nombre": choix, "points": false} if choix > 0 else {}


## Ce qu'il RESTE à distribuer, écrit tel quel : c'est ce qui prévient le joueur qu'il doit revenir
## (le bouton « Compétences » qui apparaît à côté de « Fermer » ouvre le sélecteur).
func _etat_competences(p: FicheEntite) -> String:
	var reste := _reste_a_distribuer(p)
	if reste.is_empty():
		return ""
	var nombre: int = reste["nombre"]
	if bool(reste["points"]):
		return "→ Points à répartir : %d" % nombre
	return "→ Compétences à choisir : %d" % nombre


## Le bouton « Compétences » : il n'apparaît que s'il y a VRAIMENT quelque chose à faire, et il dit
## combien — un point de la 3e à répartir, ou une compétence de la 4e/5e à choisir. ⚠️ Le mot suit
## la même règle que la ligne de l'onglet Status (voir _reste_a_distribuer) : annoncer des points
## quand le sélecteur ne propose que des cases serait un mensonge d'écran.
func _rafraichir_competences() -> void:
	if _bouton_competences == null or perso_actuel == null:
		return
	var reste := _reste_a_distribuer(perso_actuel)
	var a_faire := not reste.is_empty() and not mode_lecture_seule and not mode_equipement_seul
	_bouton_competences.visible = a_faire
	if not a_faire:
		return
	var nombre: int = reste["nombre"]
	if bool(reste["points"]):
		_bouton_competences.text = "Compétences (%d point%s)" % [nombre, "s" if nombre > 1 else ""]
	else:
		_bouton_competences.text = "Compétences (%d à choisir)" % nombre


func _on_competences_pressed() -> void:
	if perso_actuel == null or mode_lecture_seule or mode_equipement_seul:
		return
	if _selecteur_competences == null:
		_selecteur_competences = SelecteurCompetences.new()
		add_child(_selecteur_competences)
		# La fiche se rafraîchit quand la fenêtre se ferme : les bonus, l'onglet Status et le
		# bouton lui-même disent alors ce que le joueur vient de distribuer.
		_selecteur_competences.termine.connect(rafraichir)
	_selecteur_competences.ouvrir(perso_actuel, "Compétences de %s" % perso_actuel.nom)


## ⭐⭐⭐ LA MARQUE DE PRÉPARATION D'UN SORT (demande de l'auteur, 10 déc. 2026 : « mettre une croix à côté de
## leur nom dans la liste Sorts & Capacités lorsqu'ils sont préparés (cette liste garde la liste de tous les
## sorts du personnage) »).
##
##   • « †  » — préparé : il part aujourd'hui (voir FicheEntite.est_memorise) ;
##   • « ›  » — écrit pour le prochain repos, mais pas encore actif (voir est_prevu) ;
##   • rien — connu et non préparé : la liste garde TOUT (c'est la demande), seule la marque dit ce qui part.
##
## ⚠️ RIEN POUR UN LANCEUR QUI NE PRÉPARE PAS (un sorcier, un ensorceleur) : sa liste part telle quelle, et une
## marque devant chacun de ses sorts ne dirait rien de plus.
##
## ⚠️⚠️ LES DEUX CODES SONT CEUX DE L'AUTEUR (10 déc. 2026 : « tu as le code 2020 si tu veux pour signaler un
## sort préparé et 203A pour un sort "à préparer", cela fera plus propre ») — et il a raison, pour une raison
## MESURÉE et non supposée (harnais Tests/vue_marques_de_sorts.tscn, qui montre les candidats côte à côte sur
## la police du jeu) : les coches et les formes géométriques S'AFFICHENT quand même, mais le moteur les tire de
## sa POLICE DE SECOURS et non de Vecna — à l'écran, leur dessin ne ressemble pas au reste du texte (mesuré :
## `has_char` refuse U+2713 ✓, U+2714, U+2717, U+25CF, U+25B2, U+2605, dont les glyphes sont absents de Vecna).
## U+2020 † (glyphe 210) et U+203A › (glyphe 215) sont DANS la police du jeu : la ligne reste d'une seule main.
## ⭐ La leçon vaut pour tout signe décoratif : un `has_char` FAUX ne veut pas dire « ça ne s'affichera pas »,
## il veut dire « ce ne sera pas la police du jeu ».
const MARQUE_PREPARE := "†  "
const MARQUE_A_PREPARER := "›  "
## ⚠️ LA LÉGENDE TIENT EN DEUX LIGNES COURTES, ET LA COUPURE EST ÉCRITE — pas laissée au retour à la ligne de
## l'étiquette : mesuré à l'écran (harnais Tests/vue_entete_sorts.tscn), la version d'une seule ligne plus
## longue (« … à préparer (prochain repos) ») se cassait au milieu de la parenthèse, sur « (PROCHAIN / REPOS) ».
## Une explication coupée n'importe où se lit mal : on coupe là où on l'a décidé.
const LEGENDE_DES_MARQUES := "[i]%s préparé  ·  %s à préparer[/i]"


func _marque_de_preparation(p: FicheEntite, cap: FicheCapacite) -> String:
	if p == null or not p.memorisation_requise:
		return ""
	if p.est_memorise(cap):
		return MARQUE_PREPARE
	if p.est_prevu(cap):
		return MARQUE_A_PREPARER
	return ""


## Onglet « Sorts & Pouvoirs » : TOUT ce que le personnage peut LANCER, avec son coût réel.
##
## ⭐ Le coût ÉCRIT, et rien d'autre — ni introduction, ni explication de la mécanique dans la liste.
## La DESCRIPTION d'un sort, elle, ne s'écrit pas non plus : elle s'ouvre en INFO-BULLE quand on
## survole son nom (voir _nom_avec_sa_description), donc sans encombrer la liste qu'on vient lire
## pour choisir un sort.
##
## ⚠️ Les sorts à EMPLACEMENT sont rangés PAR NIVEAU, de 0 à 9 — les dix niveaux d'emplacements
## du personnage. C'est ainsi qu'un lanceur les prépare, et c'est le seul rangement qui ait un
## sens pour eux ; les autres (TP, « à volonté », « 3/jour ») suivent, à la suite.
##
## Les capacités PASSIVES n'y sont pas : elles ne se lancent pas, elles vivent dans « Dons »,
## sur l'onglet Status.
## Les DONS passifs n'y sont pas : ils ne se lancent pas, ils vivent dans « Dons », sur l'onglet Status —
## c'est la règle de l'auteur, et Tests/test_fiche_perso.gd::test_sorts_et_dons la tient. ⭐ En revanche les
## TRAITS passifs qui ne sont pas des dons (un trait de race ou de classe, les immunités d'un monstre
## importé) n'étaient visibles NULLE PART : ils s'écrivent ici, sous leur propre titre (voir
## _capacites_passives).
func _texte_onglet_sorts() -> String:
	var p := perso_actuel
	var sorts := _capacites_actives(p)
	var passifs := _capacites_passives(p)
	var lignes := PackedStringArray()

	# ⚠️ LE COMPTE EST CELUI DE CE QU'ON MONTRE : l'onglet liste les actives ET les passives, un titre qui
	# n'en compterait qu'une moitié mentirait sur ce qu'on va trouver en dessous.
	lignes.append("[b]SORTS & POUVOIRS (%d)[/b]" % (sorts.size() + passifs.size()))
	if sorts.is_empty():
		lignes.append("aucune capacité active")
		# ⭐ ET LA SECONDE CATÉGORIE S'ÉCRIT TOUJOURS, MÊME VIDE : c'est ce qui en fait une vraie catégorie
		# (« aucune capacité passive »), et non une section qui apparaît et disparaît.
		_ajouter_les_traits_et_dons(lignes, passifs)
		return "\n".join(lignes)

	# ⭐⭐ L'EN-TÊTE DU LANCEUR, tout en haut : ce qui est COMMUN à tous ses sorts — son attaque
	# magique et la difficulté qu'il impose. Elle est là parce que c'est ce qu'on cherche avant de
	# choisir un sort, et parce qu'elle ne dépend d'AUCUN d'eux : la caractéristique d'incantation
	# vient de la CLASSE (un magicien lance à l'Intelligence), et seul le niveau du sort s'y ajoute,
	# sort par sort — c'est pourquoi il est écrit « + niveau du sort » et non un chiffre.
	#
	# ⚠️ Elle ne s'affiche que pour un personnage qui a des sorts : un guerrier, qui n'en lance
	# aucun, n'a rien à faire d'une attaque magique.
	# ⚠️ DEUX LIGNES, et pas une : la colonne de l'onglet est étroite, et « Attaque magique +6 ·
	# DD = 13 + niveau du sort » y passait à la ligne en coupant le dernier mot — mesuré à l'écran
	# (voir le harnais Tests/vue_entete_sorts.tscn).
	lignes.append("")
	# ⚠️⚠️ CET EN-TÊTE N'EXISTE QU'EN d20 (demande de l'auteur, 16 déc. 2026 : « en d100 tu peux retirer les
	# mentions attaque magique +XXX et DD = XX + niveau du sort, elles ne servent à rien »). C'est juste : le
	# d100 ne jette pas d'attaque magique contre une défense, et son DD n'a pas cette forme-là — deux nombres
	# qui n'y décident rien n'ont rien à faire en tête de la liste.
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		lignes.append("[b]Attaque magique %s[/b]" % GameConstants.formater_modificateur(p.get_attaque_magique()))
		lignes.append("[b]DD = %d[/b] + niveau du sort" % p.get_dd_de_base())
	# ⭐⭐⭐ CE QU'IL RESTE À LANCER, juste sous le DD (demande de l'auteur, 8 déc. 2026 : « une ligne
	# indiquant les emplacements si un lanceur en a, sous la forme N1 : X/Y, N2 : X/Y »). Elle est là
	# parce que c'est la question qu'on se pose AVANT de choisir un sort, et parce qu'elle ne dépend
	# d'aucun d'eux : le nombre d'emplacements est celui du personnage, pas du sort.
	# ⚠️ Un personnage sans emplacement (un guerrier, ou un lanceur du d100 qui paie en MP) n'écrit
	# rien du tout : `_texte_des_emplacements` rend une chaîne vide.
	var emplacements := _texte_des_emplacements(p)
	if not emplacements.is_empty():
		lignes.append(emplacements)

	# ⭐⭐⭐ LA LÉGENDE DES MARQUES (voir _marque_de_preparation) : sans elle, un « † » devant un sort est un
	# signe qu'on devine. ⚠️ Elle ne s'écrit que pour un lanceur qui PRÉPARE ses sorts : un sorcier lance tout
	# ce qu'il connaît, et une marque devant chacun de ses sorts ne dirait rien de plus.
	# ⚠️ ELLE SE BÂTIT AVEC LES MÊMES CONSTANTES que les marques : écrire les glyphes une seconde fois ici est
	# exactement la façon dont une légende se met à mentir sur ce qu'elle explique (voir le test qui la lit).
	if p.memorisation_requise:
		lignes.append(LEGENDE_DES_MARQUES % [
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
		lignes.append("[b]NIVEAU %d[/b]" % niveau)
		for cap in du_niveau:
			lignes.append("%s%s  ·  [b]%s[/b]" % [
				_marque_de_preparation(p, cap), _nom_avec_sa_description(cap), p.get_cout_texte(cap)
			])

	# ⭐⭐⭐ CEUX QUI NE COÛTENT PAS D'EMPLACEMENT SONT RANGÉS PAR CATÉGORIE (demande de l'auteur, 16 déc. 2026 :
	# « ordonner la liste des sorts & capacités en séparant dans la liste ceux de différentes catégories »).
	# ⚠️ Avant, ils tombaient tous dans un seul bloc « AUTRES », dans l'ordre où la fiche les rendait — donc
	# alphabétique, et l'auteur s'y perdait (« on est toujours mélangé »). Les niveaux d'emplacement gardent leur
	# présentation : c'est la même liste, sectionnée deux fois selon deux critères qui ne se recouvrent pas (un
	# sort à emplacement n'a pas d'autre coût, et l'énuméré le dit).
	var autres: Array[FicheCapacite] = []
	for cap in sorts:
		if not _est_a_emplacement(p, cap):
			autres.append(cap)
	# ⚠️ ON FILTRE SECTION PAR SECTION, on ne trie pas : c'est ce qui garde l'ordre de la fiche À L'INTÉRIEUR
	# d'une section. Et la section `None` existe pour qu'aucune capacité ne disparaisse de la liste.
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
		lignes.append("[b]%s[/b]" % str(section["titre"]).strip_edges().trim_prefix("— ").trim_suffix(" —"))
		for cap in de_la_section:
			lignes.append("%s%s  ·  [b]%s[/b]" % [
				_marque_de_preparation(p, cap), _nom_avec_sa_description(cap), p.get_cout_texte(cap)
			])

	_ajouter_les_traits_et_dons(lignes, passifs)

	return "\n".join(lignes)


## ⭐⭐⭐ LES EMPLACEMENTS DE SORTS D'UN LANCEUR, EN UNE LIGNE (demande de l'auteur, 8 déc. 2026) :
## « N1 : X/Y, N2 : X/Y — et si Y = 0 on n'affiche pas le niveau correspondant ».
##
## ⚠️ X EST CE QU'IL RESTE, Y LE MAXIMUM — la convention des feuilles de personnage (« 4/4 slots »),
## et la seule réponse utile au moment de lancer : c'est ce qui diminue quand on lance, et ce que le
## repos remplit (voir get_slots_libres et get_slots_max).
## ⚠️ UN NIVEAU SANS EMPLACEMENT NE S'ÉCRIT PAS : pas de « N3 : 0/0 » qui allonge la ligne pour rien,
## et surtout pas de ligne du tout pour un personnage qui n'a aucun emplacement.
## ⚠️ Le niveau 0 n'existe pas ici : les tours de magie ne consomment rien (voir get_slots_max, qui a
## le même garde-fou).
## ⚠️ La ligne reste NUE — pas de préfixe, pas de gras : la colonne est étroite (voir la note sur
## l'en-tête en deux lignes) et trois groupes « N1 : 4/4 · N2 : 3/3 » y tiennent déjà tout juste.
func _texte_des_emplacements(p: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for niveau in range(1, NB_NIVEAUX_EMPLACEMENT):
		var maximum := p.get_slots_max(niveau)
		if maximum <= 0:
			continue
		morceaux.append("N%d : %d/%d" % [niveau, p.get_slots_libres(niveau), maximum])
	return "  ·  ".join(morceaux)


## ⭐⭐ LE NOM D'UN SORT PORTE SA DESCRIPTION EN INFO-BULLE. Godot sait afficher un texte au survol
## d'un mot dans un RichTextLabel : c'est la balise `[hint=…]` (le pendant de push_hint), et le nom
## reste écrit tel quel — la bulle ne remplace rien, elle s'ajoute. Un sort sans description s'écrit
## exactement comme avant.
##
## ⭐ Et le nom se SOULIGNE (RichTextLabel.hint_underlined, vrai par défaut) : c'est ce qui annonce
## qu'il y a quelque chose à lire. Sans ce trait, personne ne songerait à survoler un nom de sort.
##
## ⚠️⚠️ LA VALEUR EST ENTRE GUILLEMETS, ET CE N'EST PAS COSMÉTIQUE (bug de la fiche, corrigé le 9 déc.
## 2026). Godot accepte de QUOTER l'attribut d'une balise — « ' » comme « " » — donc une valeur NON
## quotée qui contient un nombre IMPAIR de ces caractères n'a plus de fermeture : la balise ne se ferme
## jamais, et Godot avale alors TOUT ce qu'elle devait contenir — le nom du sort compris. C'est ce qui
## faisait disparaître une ligne de l'onglet des sorts, ou affichait la description entière à sa place,
## selon la longueur (l'auteur l'a vu sur un parchemin de Boule de feu, dont la description porte
## « aren't » : une apostrophe, donc impair).
## ⚠️ La valeur quotée reste sûre parce que `_texte_pour_une_bulle` a DÉJÀ remplacé les guillemets
## droits par des apostrophes : elle ne peut donc pas se fermer d'elle-même.
func _nom_avec_sa_description(cap: FicheCapacite) -> String:
	var bulle := _texte_pour_une_bulle(cap.description)
	if bulle.is_empty():
		return cap.nom
	return "[hint=\"%s\"]%s[/hint]" % [bulle, _pour_le_bbcode(cap.nom)]


## ⭐ LE TEXTE D'UNE INFO-BULLE. Une bulle est du texte SIMPLE — elle n'interprète pas le BBCode —
## mais elle vit dans un ATTRIBUT de balise : une description qui contiendrait « ] » fermerait le
## `[hint=…]` au milieu de la phrase, et tout le reste s'écrirait à la place du nom.
##
## On réécrit donc les crochets et les guillemets, puis on PLIE les lignes à la largeur de la bulle
## (voir GameConstants.LARGEUR_INFO_BULLE) : Godot ne coupe pas le texte d'une bulle, donc une
## description d'une seule longue phrase — ce que portent les sorts importés — sortirait de l'écran.
##
## ⚠️ Les paragraphes que la description porte DÉJÀ sont gardés : eux seuls sont un choix d'auteur,
## et c'est à ce signe qu'on reconnaît une description mise en forme d'une description brute.
##
## ⚠️ ON NE RETIRE PAS les balises BBCode d'une description, même si elles s'afficheraient telles
## quelles : le motif qui les reconnaît emporterait aussi les notations du jeu — « frappe [1d6] »
## perdrait ses dés. Entre deux lignes imparfaites, on garde celle qui ne perd rien.
func _texte_pour_une_bulle(texte: String) -> String:
	var propre := texte.replace("[", "(").replace("]", ")").replace("\"", "'")
	propre = propre.replace("\r\n", "\n").replace("\r", "\n").strip_edges()
	var lignes := PackedStringArray()
	for paragraphe in propre.split("\n"):
		lignes.append_array(_plier_aux_mots(paragraphe.strip_edges()))
	return "\n".join(lignes)


## ⭐ PLIER UNE PHRASE AUX MOTS : rend des lignes d'au plus GameConstants.LARGEUR_INFO_BULLE
## caractères, coupées au dernier espace qui tient — jamais au milieu d'un mot.
##
## ⚠️ Un mot PLUS LONG que la largeur est laissé entier : mieux vaut une ligne qui dépasse qu'un mot
## tronqué, et c'est aussi ce qui garantit que la boucle s'arrête (chaque tour raccourcit le reste).
func _plier_aux_mots(phrase: String) -> PackedStringArray:
	var lignes := PackedStringArray()
	var reste := phrase.strip_edges()
	while reste.length() > GameConstants.LARGEUR_INFO_BULLE:
		# ⚠️ `rfind` rend −1 pour un `from` hors bornes : on lui donne la dernière place possible.
		var coupe := reste.rfind(" ", mini(GameConstants.LARGEUR_INFO_BULLE, reste.length() - 1))
		if coupe <= 0:
			break
		lignes.append(reste.substr(0, coupe).strip_edges())
		reste = reste.substr(coupe).strip_edges()
	lignes.append(reste)
	return lignes


## ⭐ ET LE NOM, LUI, EST DANS le BBCode (entre les bornes de la balise) : ses crochets s'écrivent
## [lb] et [rb], la façon dont Godot demande un crochet LITTÉRAL. Sans cela, un sort nommé
## « Épée [magique] » casserait la ligne de l'onglet — et le nom s'afficherait, lui, tel quel.
##
## ⚠️ EN DEUX TEMPS, par un jeton : `replace` revoit ce qu'il vient d'écrire, et le « ] » d'un
## [lb] fraîchement posé serait repris par le passage suivant (« Épée [lb[rb]magique[rb] », mesuré).
func _pour_le_bbcode(texte: String) -> String:
	return (
		texte
		.replace("[", "\u0001")
		.replace("]", "\u0002")
		.replace("\u0001", "[lb]")
		.replace("\u0002", "[rb]")
	)


## Vrai si la capacité se paie avec un EMPLACEMENT de sort : c'est le seul coût qui range les
## sorts par niveau. NB_NIVEAUX_EMPLACEMENT est le nombre de niveaux déclarés par la fiche
## (`spell_slots_max`), et un niveau hors bornes est ramené dans la plage : il n'existe pas.
##
## ⚠️ Le coût EFFECTIF, donc la FICHE est de la partie : une même capacité se paie en emplacement
## pour un personnage et à volonté pour un autre (voir FicheEntite.cout_capacites).
func _est_a_emplacement(p: FicheEntite, cap: FicheCapacite) -> bool:
	return p.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT


## ⭐⭐⭐ TOUTES LES CAPACITÉS PASSIVES, SANS EXCEPTION (demande de l'auteur, 7 déc. 2026 : « mets toutes les
## capacités passives dedans »). Un don passif y figure donc comme un trait de race — les deux règles de
## l'auteur se REMPLACENT, elles ne se cumulent pas : sa demande précédente (« déplace les dons dans le
## dernier onglet ») annule celle qui réservait les dons à l'onglet Status, et son test a été mis à jour en
## conséquence (voir Tests/test_fiche_perso.gd::test_sorts_et_dons).
##
## ⚠️ La source est la même que celle des actives (`get_capacites_connues`) : c'est le `type` qui décide, pas
## le conteneur où la capacité est rangée (voir _capacites_actives).
func _capacites_passives(p: FicheEntite) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in p.get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.PASSIF:
			liste.append(cap)
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## ⭐⭐⭐ LA SECONDE CATÉGORIE DE L'ONGLET (demande de l'auteur, 7 déc. 2026 : « déplace les dons dans le
## dernier onglet sous les "Sorts & Pouvoirs (X)" et mets toutes les capacités passives dedans, tu nommes la
## catégorie "Traits & Dons (X)" ; s'il n'y a rien comme au-dessus tu affiches "aucune capacité passive" à la
## place de "aucune capacité active" — comme ça on a bien 2 catégories distinctes dans le même onglet »).
##
## ⚠️ ELLE S'ÉCRIT TOUJOURS, même vide : c'est ce qui fait deux catégories. Le nom porte sa description en
## info-bulle, exactement comme un sort.
func _ajouter_les_traits_et_dons(lignes: PackedStringArray, passifs: Array[FicheCapacite]) -> void:
	lignes.append("")
	lignes.append("[b]TRAITS & DONS (%d)[/b]" % passifs.size())
	if passifs.is_empty():
		lignes.append("aucune capacité passive")
		return
	for cap in passifs:
		lignes.append("%s  ·  [b]passif[/b]" % _nom_avec_sa_description(cap))


## Les capacités qui se LANCENT : c'est leur `type` qui décide, PAS le conteneur où elles sont
## rangées. Un don ACTIF — le souffle d'un dragonborn — est donc ici comme un sort, avec son
## coût ; un don PASSIF n'y figure pas, il modifie la fiche en silence (voir « Dons »).
## Triées par nom, pour ne pas bouger d'un affichage à l'autre.
func _capacites_actives(p: FicheEntite) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in p.get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.ACTIF:
			liste.append(cap)
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## Les DONS et TALENTS du personnage, tels que le MOTEUR les voit (get_dons_et_talents) : ce qu'il
## tient de son espèce ou de son métier. Ils peuvent être ACTIFS — ils figurent alors aussi dans
## « Sorts & Pouvoirs », et c'est normal : l'un dit d'où ils viennent, l'autre ce qu'on en fait.
func _dons(p: FicheEntite) -> Array[FicheCapacite]:
	var liste := p.get_dons_et_talents()
	liste.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool: return a.nom < b.nom)
	return liste


## Les états en cours, en une ligne : « Poison (3 tours), Bénédiction » ou « aucun ».
func _texte_etats(p: FicheEntite) -> String:
	var effets := p.get_effets_actifs()
	if effets.is_empty():
		return "aucun"
	var morceaux := PackedStringArray()
	for entree in effets:
		morceaux.append(str(entree.texte))
	return ", ".join(morceaux)


## Les types de dégâts à parcourir pour ce personnage : d'abord ceux du SYSTÈME de la partie
## (c'est l'ordre et le vocabulaire du jeu joué), puis ceux qu'il déclare en plus — une fiche
## peut porter un type hors système, et on ne cache jamais une donnée.
func _types_de_defense(p: FicheEntite) -> Array:
	var types: Array = []
	for type_degat in GameConstants.get_types_du_systeme(GameState.systeme_de_regles):
		types.append(type_degat)
	var hors_systeme: Array = []
	for dictionnaire in [p.resistances, p.reduction]:
		for type_degat in dictionnaire:
			# ⚠️ Une clé ÉCRITE À LA MAIN peut être le NOM du type (« Poison ») au lieu de sa clé
			# dans l'énuméré : le moteur cherche la clé exacte et ne trouverait rien, et la passer
			# ici ferait planter l'écran. On ne garde donc que de VRAIS types — les autres sont
			# montrés à part (voir _cles_de_type_inconnues), pour que rien ne disparaisse en silence.
			if typeof(type_degat) != TYPE_INT:
				continue
			if not types.has(type_degat) and not hors_systeme.has(type_degat):
				hors_systeme.append(type_degat)
	hors_systeme.sort()
	return types + hors_systeme


## Les clés de type que le moteur ne peut PAS lire : une fiche écrite à la main porte parfois le NOM
## du type (« Poison ») au lieu de sa clé dans l'énuméré (`GameConstants.TypeDegats.POISON`), et le
## moteur cherche la clé exacte — la résistance ne compterait alors jamais, sans rien dire.
## On rend ces noms fautifs, à charge de l'écran de les MONTRER : une donnée muette est un piège.
func _cles_de_type_inconnues(p: FicheEntite) -> Array:
	var inconnues: Array = []
	for dictionnaire in [p.resistances, p.reduction]:
		for cle in dictionnaire:
			if typeof(cle) != TYPE_INT and not inconnues.has(str(cle)):
				inconnues.append(str(cle))
	inconnues.sort()
	return inconnues


## Une ligne de défense pour un type de dégâts, colorée selon ce qu'elle dit, et qui porte son MOT :
## « Froid : -50 %  ·  vulnérable » (rouge), « Tranchant : 25 %  ·  résistant » (bleu),
## « Mécanique : 100 %  ·  immunisé » (bleu) et « Feu : 150 %  ·  absorbe » (vert).
## Vide si ce type ne dit rien pour ce personnage.
##
## Il n'y a qu'une grandeur par type, la résistance, et c'est elle qui décide du mot :
##   • sous zéro, elle AGGRAVE                    → vulnérable
##   • jusqu'à 100 %, elle RÉDUIT                 → résistant
##   • à 100 % pile, elle arrête tout             → immunisé
##   • au-delà, la cible se nourrit de l'élément  → absorbe
## La couleur suit la même échelle, et il n'y a pas deux mécaniques : l'absorption EST une
## résistance au-delà de 100 %.
func _ligne_de_defense(p: FicheEntite, type_degat: GameConstants.TypeDegats) -> String:
	var resistance := p.get_resistance_totale(type_degat)
	if resistance == 0:
		return ""

	var morceaux := PackedStringArray()
	var couleur := COULEUR_BONUS # une défense, par défaut, protège
	morceaux.append("%d %%" % resistance)
	if resistance > 100:
		couleur = COULEUR_BONUS
		morceaux.append("absorbe")
	elif resistance > 0:
		couleur = COULEUR_RESISTANCE
		# 100 % est le maximum avant l'absorption : une résistance totale est une IMMUNITÉ, et
		# le mot le dit plutôt que de laisser lire un pourcentage tout seul.
		morceaux.append("immunisé" if resistance == 100 else "résistant")
	else:
		couleur = COULEUR_MALUS
		morceaux.append("vulnérable")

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
		# ⚠️ SANS PARENTHÈSES (demande de l'auteur, 8 déc. 2026 : « j'ai toujours les parenthèses dans la
		# liste des réductions ça fait bizarre »). Une parenthèse est une INCISE, et elle a sa place dans
		# une phrase ; sous un titre, où elle est la seule chose écrite, elle ne dit rien de tel. La
		# fiche écrit déjà « aucune » tout court pour les résistances, quelques lignes plus haut : les
		# deux listes se lisent maintenant pareil. ⚠️ Cette fonction n'a qu'un appelant (les RÉDUCTIONS).
		lignes.append("aucune")


## Le SYSTÈME de la partie, et la SEULE question que cette fiche lui pose : « est-ce le d20 ? » (21 déc. 2026).
##
## ⭐⭐⭐ LE SRPG SE LIT COMME LE d100, ET LA FICHE N'A DONC RIEN DE PLUS À SAVOIR : ses quatre valeurs dérivées
## (Att/Mag/Def/Mdf), sa RM en pourcentage, ses sigles (voir GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME) sont
## ceux du d100 — il en descend. Écrit UNE fois, ici : deux `get_systeme_de_regles() == D100 or … == SRPG` dans la
## même colonne seraient deux occasions de n'en corriger qu'un.
static func est_le_d20() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20


## …et l'autre question de cette fiche : « est-ce le SRPG ? » (21 déc. 2026). Elle n'a que TROIS réponses à
## changer — les lignes que ce système n'a pas (RM, RM états, DIS) et les six valeurs de combat qu'il a en plus
## (PRE, ESQ, CRT, EVI, PWR, RFL, voir ReglesStrategiques) — et elle est écrite une fois pour la même raison.
static func est_le_srpg() -> bool:
	return GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.SRPG


## Caractéristiques affichées dans la colonne de gauche : [libellé, nom pour get_stat_totale()].
## Ce sont celles du SYSTÈME DE LA PARTIE (le d100 n'a ni Sagesse ni Chance, il a Mental et
## Agilité ; le SRPG les a toutes les sept, Chance comprise).
##
## ⚠️ Les DÉFENSES n'y sont pas, et c'est volontaire : elles ne se lisent pas comme un nombre nu.
## Les sauvegardes du d20 s'écrivent « +3 (13) » et la RM est un POURCENTAGE — la fiche les écrit
## donc à leur place, en clair (voir _texte_onglet_caracteristiques).
##
## ⭐⭐⭐ LES SIGLES SONT CEUX DU SYSTÈME (demande de l'auteur, 21 déc. 2026) : sa feuille SRPG écrit FOR, DEF,
## SKL, SPD, MAG, RES, LCK là où le d100 écrit FOR, CON, DEX, AGI, INT, MEN — mêmes clés, autre lecture.
## ⚠️ L'ORDRE AUSSI EST LE SIEN (« FOR, DEF, SKL, SPD, MAG, RES, LCK ») : il vient de la LISTE du système
## (voir GameConstants.STATS_SYSTEME_SRPG), pas d'ici — la création et la fiche lisent donc le même.
static func get_caracteristiques_affichees() -> Array:
	var lignes: Array = []
	var systeme: GameConstants.SystemeRegles = GameState.get_systeme_de_regles()
	for cle in GameConstants.get_stats_du_systeme(systeme):
		lignes.append([GameConstants.get_abrege_stat(cle, systeme), cle])
	return lignes

## Les trois défenses de sauvegarde du d20 : [abrégé, nom pour get_stat_totale()]. Ce sont des
## DÉFENSES : elles valent 10 + la sauvegarde, et s'affichent donc avec la classe d'armure.
##
## ⭐⭐⭐ LES MOTS ET L'ORDRE SONT LUS, PAS ÉCRITS ICI (24 déc. 2026) : l'ordre vient des RÈGLES
## (`ReglesD20.DEFENSES_DE_SAUVEGARDE`, « dans l'ordre où elles se déclarent partout ailleurs ») et les
## abréviations du CATALOGUE (`GameConstants.get_abrege_defense_de_sauvegarde`), parce que la fiche
## d'ADVERSAIRE écrit ces trois mêmes lignes depuis ce jour-là — et un fichier du moteur ne peut pas lire une
## constante d'écran. C'est ce qui leur vaut d'être ici toutes les deux, et non recopiées.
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
			btn_retirer.text = "Retirer"
			btn_retirer.focus_mode = Control.FOCUS_NONE
			btn_retirer.pressed.connect(_on_retirer_pressed.bind(item, slot))
			ligne.add_child(btn_retirer)

		# ⭐ LA LIGNE EST RESSERRÉE DE QUELQUES PIXELS (voir _resserrer) : treize emplacements en
		# rendent la place au sac, sans que deux lignes se confondent au clic.
		for enfant in ligne.get_children():
			if enfant is Control:
				_resserrer(enfant as Control)
		liste_equip_perso.add_child(ligne)

	# ⭐⭐⭐ L'ÉQUIPEMENT DIT SA HAUTEUR, ET ON LA LUI REDONNE À CHAQUE FOIS — deux fois, et c'est
	# nécessaire : ⚠️ le signal `minimum_size_changed` (voir _ajuster_les_deux_listes) ne se déclenche que
	# si la hauteur CHANGE, or rebâtir les mêmes treize lignes la laisse identique. On réaffirme donc ici :
	# tout de suite (le cas courant, où les métriques sont connues), et à la fin de l'image — le seul
	# moment où un tout premier remplissage connaît la hauteur de ses lignes, la fenêtre n'ayant pas
	# encore la sienne.
	_ajuster_la_hauteur_de_l_equipement()
	_ajuster_la_hauteur_de_l_equipement.call_deferred()


## ⭐ LA HAUTEUR DE L'ÉQUIPEMENT, MESURÉE SUR SES PROPRES LIGNES : il réclame exactement ce que ses
## treize emplacements occupent, et rien de plus — le reste de la colonne va au sac, qui défile.
func _ajuster_la_hauteur_de_l_equipement() -> void:
	if scroll_equip_perso == null or liste_equip_perso == null:
		return
	var naturel := liste_equip_perso.get_combined_minimum_size().y
	# ⚠️ UN CONTENU QUI NE SAIT PAS ENCORE SA TAILLE NE DIT RIEN : lui donner zéro comme hauteur ferait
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
		vide.text = "Sac vide."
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
				btn_equiper.text = "Équiper"
				btn_equiper.focus_mode = Control.FOCUS_NONE
				btn_equiper.pressed.connect(_on_equiper_pressed.bind(item))
				ligne.add_child(btn_equiper)

			# Donner un objet est un geste de la taverne : caché au combat (voir mode_equipement_seul)
			if not mode_equipement_seul:
				var btn_donner := Button.new()
				btn_donner.text = "Donner"
				btn_donner.focus_mode = Control.FOCUS_NONE
				btn_donner.tooltip_text = "Donner cet objet à un autre personnage de la guilde"
				btn_donner.pressed.connect(_on_donner_pressed.bind(item))
				ligne.add_child(btn_donner)

				# ⭐⭐ JETER L'OBJET (demande de l'auteur : « un bouton pour pouvoir jeter les objets depuis
				# l'inventaire et depuis le coffre de la ville »). C'est ICI qu'on le cherche — dans la liste
				# du sac, à côté d'Équiper et Donner — et il fait exactement le même geste que celui du
				# dialogue de bourse (voir _jeter_un_objet : confirmation, et jamais pour un objet de quête).
				if item.type != GameConstants.TypeItem.OBJET_QUETE:
					var btn_jeter := Button.new()
					btn_jeter.text = "Jeter"
					btn_jeter.focus_mode = Control.FOCUS_NONE
					btn_jeter.tooltip_text = "S'en débarrasser pour toujours (une confirmation est demandée)"
					btn_jeter.add_theme_color_override("font_color", COULEUR_DANGER)
					btn_jeter.pressed.connect(_jeter_un_objet.bind(item, false))
					ligne.add_child(btn_jeter)

		# ⭐ La ligne du sac se resserre comme celles de l'équipement (voir _resserrer) : on gagne des
		# objets visibles dans la place que le sac a reçue.
		for enfant in ligne.get_children():
			if enfant is Control:
				_resserrer(enfant as Control)
		liste_inv_perso.add_child(ligne)


## ⭐⭐ RESSERRER UNE LIGNE D'OBJET DE QUELQUES PIXELS (demande de l'auteur : « tu peux resserrer les
## lignes d'emplacement même s'il n'y a que quelques pixels »).
##
## ⚠️ ON NE TOUCHE NI À LA POLICE NI AU DESSIN DU BOUTON : on reprend le style du thème et on rogne ses
## seules marges INTÉRIEURES. Le bouton garde son cadre, sa couleur et sa police — il perd juste l'air
## qu'il avait autour de son texte. Un style écrit à la main l'aurait fait ressembler à autre chose.
func _resserrer(bouton: Control) -> void:
	if not (bouton is Button):
		return
	var style := bouton.get_theme_stylebox("normal")
	if style == null:
		return
	var serre := style.duplicate() as StyleBox
	if serre == null:
		return
	# ⚠️ Une marge à -1 veut dire « prends la valeur du thème » : la rogner donnerait un nombre négatif.
	if serre.content_margin_top > 0.0:
		serre.content_margin_top = maxf(0.0, serre.content_margin_top - MARGE_ROGNEE)
	if serre.content_margin_bottom > 0.0:
		serre.content_margin_bottom = maxf(0.0, serre.content_margin_bottom - MARGE_ROGNEE)
	bouton.add_theme_stylebox_override("normal", serre)


## ⭐⭐⭐ LA COULEUR D'UN OBJET QUE LE HÉROS A RECONNU (demande de l'auteur, 8 déc. 2026 : « on mettra le
## nom surligné d'une couleur? »). Le nom change déjà tout seul — `FicheItem.get_nom_affiche()` rend le
## vrai nom dès que `est_identifie` est vrai — mais le JOUEUR, lui, ne peut pas le savoir : il ne se
## souvient pas quel objet était « Épée étrange » il y a dix heures de jeu. La couleur est ce souvenir.
## ⚠️ C'EST UN RÉGLAGE : change la teinte ici, c'est la seule ligne à toucher. L'or doux dit « reconnu, et
## ça valait la peine de le savoir » — un objet ordinaire ne se souligne pas (voir `_creer_bouton_objet`).
const COULEUR_OBJET_IDENTIFIE := Color(0.95, 0.82, 0.42)

## ⭐⭐ ET SEULS LES OBJETS QUI AVAIENT QUELQUE CHOSE À CACHER SE SOULIGNENT : `dd_identification > 0` est
## la marque de ceux-là (voir FicheItem). Une potion de soin, que tout le monde reconnaît, reste dans la
## teinte ordinaire — sinon toute la fiche serait dorée et la couleur ne dirait plus rien.
static func est_un_objet_reconnu(item: FicheItem) -> bool:
	return item != null and item.est_identifie and item.dd_identification > 0


## Ligne d'objet cliquable : le clic remplit le panneau de détail
func _creer_bouton_objet(item: FicheItem, nom_slot: String) -> Button:
	var bouton := Button.new()
	bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.focus_mode = Control.FOCUS_NONE
	# ⚠️ PAS de `clip_text` : un nom long doit s'AFFICHER en entier (« Greataxe », « Greatsword of
	# the Fallen Kings ») — la colonne du milieu est large, et la ligne défile au besoin. C'était
	# la cause du nom tronqué signalé par l'auteur.

	if item == null:
		bouton.text = "%s : [Vide]" % nom_slot
		bouton.disabled = true
		bouton.add_theme_color_override("font_color", COULEUR_INFOS)
		return bouton

	var libelle := item.get_nom_affiche()
	if nom_slot.is_empty():
		libelle = item.get_nom_affiche()
	else:
		libelle = "%s : %s" % [nom_slot, item.get_nom_affiche()]
	# ⭐⭐⭐ LA RÉSERVE DE L'OBJET SE LIT SUR SA LIGNE (voir FicheItem.get_charges_texte) : une baguette à
	# charges qui n'annonce pas son compte est une règle invisible, et l'auteur croirait à un objet
	# cassé. ⚠️ Un objet SANS réserve ne dit rien de plus — c'est la retenue du reste de la fiche.
	var charges := item.get_charges_texte()
	if not charges.is_empty():
		libelle = "%s (%s)" % [libelle, charges]
	if item == objet_selectionne:
		libelle = "▶ " + libelle
	bouton.text = libelle

	# ⭐⭐⭐ LE NOM SURLIGNÉ D'UN OBJET RECONNU (voir COULEUR_OBJET_IDENTIFIE) : c'est le même geste que la
	# ligne « [Vide] » juste au-dessus, et il ne touche ni la police ni le cadre — seulement la teinte du
	# texte. Un objet ordinaire garde la sienne : si tout était doré, la couleur ne dirait plus rien.
	if est_un_objet_reconnu(item):
		bouton.add_theme_color_override("font_color", COULEUR_OBJET_IDENTIFIE)

	# Aperçu rapide des modificateurs directement dans l'info-bulle. ⚠️ Une arme du d100 n'y met
	# pas de dégâts : son système ne lance pas de dé pour frapper, et get_degats_texte() rend alors
	# une chaîne vide (un «  | Att +2 » en tête serait laid).
	var resume := item.get_bonus_texte()
	var degats := item.get_degats_texte()
	if not degats.is_empty():
		resume = degats if resume.is_empty() else "%s | %s" % [degats, resume]
	# L'info-bulle porte le NOM ENTIER en tête (sans le repère « ▶ » de la sélection) : même si la
	# ligne manque un jour de place, le nom complet reste lisible au survol.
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
	# ⭐⭐⭐ LE JET D'IDENTIFICATION PART AU CLIC SUR L'OBJET (demande de l'auteur, 8 déc. 2026 : « on lance
	# le jet quand on clique sur l'item mais on ne peut tenter qu'une identification toutes les 24h »).
	# ⚠️ `peut_tenter` répond aux DEUX questions d'un coup — l'objet cache-t-il encore quelque chose
	# (DD > 0, pas encore reconnu) et les 24 h sont-elles écoulées — donc un objet ordinaire ne déclenche
	# jamais rien, et un objet raté ne se relance pas avant demain.
	# ⚠️ APRÈS `_rafraichir_detail` ET NON AVANT : le détail se reconstruit entièrement, et le verdict
	# écrit juste après serait effacé par ce rafraîchissement.
	if Identification.peut_tenter(item):
		_tenter_identification(item)


## ⭐⭐⭐ CE QUI SE PASSE QUAND ON CLIQUE SUR UN OBJET MYSTÉRIEUX : on jette, on le raconte, et on
## redessine — parce qu'un succès change le NOM de l'objet (voir FicheItem.get_nom_affiche), donc sa ligne.
## ⚠️ Le message sort de la règle (`Identification.tenter_d_identifier`) : l'écran ne décide de rien.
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
		label_detail.text = "[color=#%s]Clique sur un objet de l'équipement ou du sac pour voir son détail.[/color]" % COULEUR_INFOS.to_html(false)
		return

	# ⭐ LA DESCRIPTION EST ÉCRITE AILLEURS (`DescriptionObjet`) : le marchand montre exactement la
	# même, et une ligne ajoutée là-bas profite aux deux écrans. Ici, on lui donne le PERSONNAGE
	# pour qu'il ajoute la comparaison « Sur Torse : … » — et seulement quand on peut agir dessus
	# (en lecture seule, on consulte l'objet, on ne compare pas des statistiques).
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
	titre.text = "Donner %s à :" % item.get_nom_affiche()
	titre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_liste_destinataires.add_child(titre)

	var destinataires := _destinataires_possibles()
	if destinataires.is_empty():
		var aucun := Label.new()
		aucun.text = "Aucun autre personnage dans la guilde."
		aucun.modulate = COULEUR_INFOS
		_liste_destinataires.add_child(aucun)
	else:
		for cible in destinataires:
			var btn := Button.new()
			btn.text = "%s  (%d objets, %.1f kg)" % [cible.nom, cible.inventaire.size(), cible.get_poids_total()]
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
	_dialogue_don.title = "Donner un objet"
	_dialogue_don.ok_button_text = "Annuler"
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
## ⭐ C'EST LE MÊME SAC QUE LE MARCHAND APPELLE « VOTRE BOURSE » : `GameState.inventaire_guilde`,
## celui où tombe le butin des coffres (voir dungeon.gd, _donner_le_butin). Sans cette fenêtre, un
## personnage n'avait AUCUN moyen d'y déposer ce qu'il porte ni d'y reprendre quoi que ce soit.
##
## ⭐ ELLE EST UN SERVICE DE LIEU : on y touche à l'AUBERGE, et nulle part ailleurs. La règle se lit
## sur le SITE où l'on se trouve (`FicheSite.has_inn`, via `a_un_service`) et non sur l'écran qui a
## ouvert la fiche — la taverne et l'auberge de la ville y donnent donc accès, un donjon non.
##
## ⚠️ On ne propose que le SAC, jamais l'équipement : un objet porté se retire d'abord (bouton
## « Retirer », colonne Équipement) — on ne se déshabille pas d'un clic dans une bourse.

## Le bouton n'est pas grisé mais CACHÉ : un bouton grisé ne dirait pas pourquoi, et il ne doit pas
## occuper la place dans un donjon où la bourse n'existe pas.
func _rafraichir_bourse_d_equipe() -> void:
	if _bouton_bourse == null:
		return
	_bouton_bourse.visible = _a_acces_a_la_bourse()


## A-t-on le droit de toucher à la bourse commune ? Il faut y être invité par le LIEU, et avoir la
## main libre (ni consultation, ni tour de combat).
func _a_acces_a_la_bourse() -> bool:
	if mode_lecture_seule or mode_equipement_seul:
		return false
	# ⭐⭐⭐ D'ABORD LA TAVERNE (demande de l'auteur, 8 déc. 2026) : c'est le seul endroit d'où l'on gère
	# la réserve commune. Sans ce drapeau, la fiche ouverte depuis la CARTE laissait le bouton visible
	# — l'équipe partie en voyage est encore « en ville » pour les deux conditions ci-dessous.
	if not bourse_autorisee:
		return false
	# ⭐⭐ ET IL FAUT Y ÊTRE, À L'AU BERGE. ⚠️ On interroge LE PERSONNAGE dont on regarde la fiche, pas
	# l'équipe active : celle d'un personnage au repos n'est pas la même, et l'écran peut très bien
	# être celui du hub, qui EST une ville. Un personnage garé au fond d'un donjon n'a donc pas le
	# coffre de la ville (l'auteur : « les personnages d'une équipe en exploration ne peuvent pas
	# bénéficier des options de la ville (coffre, auberge, temple) »).
	# ⚠️ Le MARCHAND n'a pas cette garde : la vente passe par le coffre de l'équipe (demande de
	# l'auteur) — lui seul décide de ce qu'on peut vendre d'ici.
	if not GameState.personnage_est_a_l_auberge(perso_actuel):
		return false
	return GameState.site_actuel != null and GameState.site_actuel.a_un_service("auberge")


func _creer_bouton_bourse() -> void:
	var ligne_bas := find_child("HBoxBas", true, false) as HBoxContainer
	if ligne_bas == null:
		return
	_bouton_bourse = Button.new()
	_bouton_bourse.name = "BtnBourseEquipe"
	_bouton_bourse.text = "Bourse d'équipe"
	_bouton_bourse.focus_mode = Control.FOCUS_NONE
	_bouton_bourse.tooltip_text = "Déposer et reprendre des objets de la réserve commune (à l'auberge)."
	_bouton_bourse.pressed.connect(_ouvrir_bourse_d_equipe)
	_bouton_bourse.visible = false
	ligne_bas.add_child(_bouton_bourse)


func _creer_dialogue_bourse() -> void:
	_dialogue_bourse = AcceptDialog.new()
	_dialogue_bourse.title = "Bourse d'équipe"
	_dialogue_bourse.ok_button_text = "Fermer"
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

	_ajouter_titre_bourse("Prendre dans la réserve de la guilde")
	var reserve: Array[FicheItem] = []
	for item in GameState.inventaire_guilde:
		if item != null:
			reserve.append(item)
	if reserve.is_empty():
		_ajouter_vide_bourse("La réserve est vide : le butin des coffres y arrivera.")
	else:
		for item in reserve:
			_ajouter_ligne_bourse(item, "Prendre", _prendre_de_la_bourse.bind(item),
				"Jeter" if item.type != GameConstants.TypeItem.OBJET_QUETE else "",
				_jeter_un_objet.bind(item, true))

	_ajouter_titre_bourse("Déposer — le sac de %s" % perso_actuel.nom)
	if perso_actuel.inventaire.is_empty():
		_ajouter_vide_bourse("Son sac est vide.")
	else:
		for item in perso_actuel.inventaire:
			if item != null:
				_ajouter_ligne_bourse(item, "Déposer", _deposer_dans_la_bourse.bind(item),
					"Jeter" if item.type != GameConstants.TypeItem.OBJET_QUETE else "",
					_jeter_un_objet.bind(item, false))


## ⭐⭐ JETER UN OBJET — le geste qui s'en débarrasse POUR TOUJOURS (demande de l'auteur : « un bouton pour
## pouvoir jeter les objets depuis l'inventaire et depuis le coffre de la ville (objets non-quête
## évidemment) »).
##
## ⚠️ UN OBJET DE QUÊTE NE SE JETTE PAS : la règle est dans la DONNÉE (`TypeItem.OBJET_QUETE`), pas dans
## l'écran — et le bouton n'est même pas construit pour lui (voir _ajouter_ligne_bourse).
## ⚠️ ON DEMANDE CONFIRMATION : un clic de trop ferait disparaître une relique sans retour.
## ⭐ Le sac a changé : la CHARGE du porteur est recalculée. C'est elle qui décide de son palier
## d'encombrement, et elle se recalcule, elle ne se stocke pas (voir Charge).
func _jeter_un_objet(item: FicheItem, depuis_la_reserve: bool) -> void:
	if item == null:
		return
	if item.type == GameConstants.TypeItem.OBJET_QUETE:
		return
	var ou := "la réserve de la guilde" if depuis_la_reserve else "le sac de %s" % (
		perso_actuel.nom if perso_actuel != null else "ce personnage"
	)
	_confirmer(
		"Jeter %s ?" % item.get_nom_affiche(),
		"%s quittera %s pour toujours. C'est sans retour." % [item.get_nom_affiche(), ou],
		_jeter_pour_de_bon.bind(item, depuis_la_reserve)
	)


## La confirmation : une boîte créée pour la circonstance, qui se libère elle-même. Le bouton qui confirme
## porte le mot du GESTE (« Jeter »), jamais un « OK » qui ne dit rien.
func _confirmer(titre: String, texte: String, action: Callable) -> void:
	var boite := ConfirmationDialog.new()
	boite.title = titre
	boite.dialog_text = texte
	boite.ok_button_text = "Jeter"
	boite.cancel_button_text = "Annuler"
	# ⚠️ NON EXCLUSIVE : la bourse est déjà une fenêtre exclusive ouverte par-dessus le jeu, et Godot
	# refuse une seconde fenêtre exclusive fille de la même racine (« the parent window already has
	# another exclusive child »). La confirmation se pose donc par-dessus, sans réclamer l'exclusivité.
	boite.exclusive = false
	boite.confirmed.connect(action)
	boite.confirmed.connect(boite.queue_free)
	boite.canceled.connect(boite.queue_free)
	add_child(boite)
	boite.popup_centered()


## Le geste lui-même, une fois confirmé : l'exemplaire désigné quitte son propriétaire, et la liste se
## redessine aussitôt — le joueur doit VOIR que c'est parti.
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
	# ⭐ LES DEUX LISTES SE REDESSINENT : celle du sac de la fiche, et celle de la bourse quand elle est
	# ouverte. Le geste part des deux endroits — le joueur doit voir l'objet disparaître de LÀ OÙ il l'a jeté.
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


## Une ligne : le nom de l'objet (avec son poids) et le geste, à droite. Le NOM ENTIER reste lisible
## dans l'info-bulle, avec la description complète — c'est le même texte que la fiche de personnage.
func _ajouter_ligne_bourse(item: FicheItem, action: String, rappel: Callable,
		action_de_jet: String = "", rappel_de_jet: Callable = Callable()) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)

	var nom := Label.new()
	nom.text = "%s  (%.1f kg)" % [item.get_nom_affiche(), item.poids]
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nom.tooltip_text = DescriptionObjet.get_texte(item)
	ligne.add_child(nom)

	var bouton := Button.new()
	bouton.text = action
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(rappel)

	# ⭐⭐ ET LE GESTE DE S'EN DÉBARRASSER (demande de l'auteur : « un bouton pour pouvoir jeter les objets
	# depuis l'inventaire et depuis le coffre de la ville »). Il n'est PAS bâti quand son libellé est vide :
	# c'est ainsi qu'un objet de QUÊTE n'a pas de bouton du tout, plutôt que d'en avoir un qui refuse.
	# ⚠️ La couleur prévient : jeter ne se défait pas (une confirmation le demande avant d'agir).
	# ⚠️⚠️ ET IL SE POSE APRÈS LE GESTE PRINCIPAL, jamais avant : l'ordre d'ajout EST l'ordre des enfants,
	# et c'est le PREMIER bouton d'une ligne qui est le geste de la ligne — « Prendre » ou « Déposer »
	# (voir Tests/test_bourse_equipe.gd, qui le prend ainsi).
	var bouton_de_jet: Button = null
	if not action_de_jet.is_empty() and rappel_de_jet.is_valid():
		bouton_de_jet = Button.new()
		bouton_de_jet.text = action_de_jet
		bouton_de_jet.focus_mode = Control.FOCUS_NONE
		bouton_de_jet.tooltip_text = "S'en débarrasser pour toujours (une confirmation est demandée)"
		bouton_de_jet.add_theme_color_override("font_color", COULEUR_DANGER)
		bouton_de_jet.pressed.connect(rappel_de_jet)

	ligne.add_child(bouton)
	if bouton_de_jet != null:
		ligne.add_child(bouton_de_jet)

	_liste_bourse.add_child(ligne)


## ⭐⭐⭐ LE SAC PLEIN SE REFUSE, ET SE DIT (21 déc. 2026, demande de l'auteur : « pas de transfert/achat dans un
## inventaire plein »).
##
## ⚠️⚠️ LA RÈGLE N'EST PAS ÉCRITE ICI : c'est `Charge.a_de_la_place_pour`, la seule à savoir ce que chaque système
## compte. Elle ne dit non que pour le SRPG — les deux autres pèsent ou s'encombrent, ils ne refusent rien, et le
## jeu d'aujourd'hui prend donc toujours ses objets comme avant.
##
## ⚠️ ET QUAND ELLE REFUSE, RIEN N'A BOUGÉ : l'objet reste dans la réserve, le sac est intact, aucune sauvegarde
## n'est demandée et la fiche ne signale aucune modification. C'est ce qu'un refus doit faire — rien, et le dire.
func _prendre_de_la_bourse(item: FicheItem) -> void:
	if perso_actuel == null or item == null:
		return
	if not GameState.inventaire_guilde.has(item):
		return
	if not Charge.a_de_la_place_pour(perso_actuel):
		_ecrire_message(
			"Le sac de %s est plein (%d objets au maximum) : déposez ou jetez quelque chose d'abord."
			% [perso_actuel.nom, GameConstants.INVENTAIRE_MAX_SRPG], false)
		return
	GameState.retirer_item_guilde(item)
	perso_actuel.inventaire.append(item)
	_ecrire_message("%s prend %s dans la réserve." % [perso_actuel.nom, item.get_nom_affiche()], true)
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
	# ⚠️ `ajouter_item_guilde` fait une COPIE propre de l'objet (voir GameState) : l'instance qui
	# entre dans la réserve est celle de la guilde, pas celle qu'on vient de retirer du sac.
	GameState.ajouter_item_guilde(item)
	_ecrire_message("%s dépose %s dans la réserve." % [perso_actuel.nom, item.get_nom_affiche()], true)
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

	# ⭐⭐⭐ LA LISTE DES SORTS DE CAMP SE MONTRE PARTOUT, MÊME EN LECTURE SEULE (défaut signalé par l'auteur :
	# « la liste de sorts de camp a disparu, pas de boutons ni de texte »). Elle est une INFORMATION — ce
	# que ce personnage sait lancer au camp — et la cacher entièrement faisait croire qu'il n'avait plus
	# rien à lancer. ⚠️ La règle qui protège passe donc au GESTE, pas à l'affichage : en lecture seule,
	# les cibles sont désactivées et _lancer_sort_de_camp refuse d'agir (voir les deux). Seul le mode
	# ÉQUIPEMENT du combat la cache vraiment : là, on ne vient que pour son sac (voir mode_equipement_seul).
	var affichable := not mode_equipement_seul and perso_actuel != null
	if label_titre_camp != null:
		label_titre_camp.visible = affichable
	if scroll_sorts != null:
		scroll_sorts.visible = affichable
	if not affichable:
		return

	# ⭐ Quels sorts se lancent au camp : la règle vit sur la CAPACITÉ, et c'est la fiche qui la
	# rassemble (voir FicheCapacite.est_utilisable_au_camp) — un sort de soin y figure parce qu'il se
	# lance AUSSI au camp, une capacité marquée « ne se lance qu'au camp » parce qu'elle n'a que cet
	# usage. Le popup ne décide donc rien : il demande la liste.
	var sorts: Array[FicheCapacite] = perso_actuel.get_capacites_de_camp()

	if sorts.is_empty():
		var aucun := Label.new()
		aucun.text = "Aucun sort de camp connu."
		aucun.modulate = COULEUR_INFOS
		liste_sorts_hc.add_child(aucun)
		return

	# ⭐⭐⭐ UNE SECTION PAR CATÉGORIE (demande de l'auteur, 16 déc. 2026 : « sur la feuille de personnage tu peux
	# ordonner la liste des sorts & capacités en séparant dans la liste ceux de différentes catégories — ceux qui
	# coûtent des TP, ceux qui ont des utilisations par rencontre, par jour, et enfin les slots » ; puis « j'ai
	# oublié les sorts at will »). L'ordre est celui de SECTIONS_DES_SORTS, et la catégorie vient de la CAPACITÉ
	# elle-même (`cost`, l'énuméré AbilityCost : Atwill / Mp / Sp / Slot / Encounter / Daily / Recharge).
	# ⚠️ ON NE TRIE PAS LA LISTE, ON LA FILTRE SECTION PAR SECTION : un tri par catégorie ne garantit pas l'ordre
	# à l'intérieur d'une section, et le hasard n'a rien à faire dans une feuille de personnage. Ici, chaque
	# section garde l'ordre que la fiche a rendu.
	for section in SECTIONS_DES_SORTS:
		var ceux_de_la_section: Array[FicheCapacite] = []
		for cap in sorts:
			if (section["costs"] as Array).has(_cost_de(cap)):
				ceux_de_la_section.append(cap)
		if ceux_de_la_section.is_empty():
			continue
		var titre_section := Label.new()
		titre_section.text = str(section["titre"])
		titre_section.modulate = COULEUR_INFOS
		liste_sorts_hc.add_child(titre_section)
		for cap in ceux_de_la_section:
			_ajouter_lignes_sort_de_camp(cap)


## ⭐⭐⭐ LES SECTIONS DE LA LISTE DES SORTS, DANS L'ORDRE DEMANDÉ PAR L'AUTEUR. `None` est en DERNIER parce que
## « aucune catégorie » ne se range nulle part ailleurs : ce qui n'est ni gratuit, ni à ressources, ni à
## emplacements, ni à usages limités finit là — et il figure pour qu'une capacité ne PUISSE PAS disparaître de
## la feuille : toute capacité a une section.
## ⚠️ `costs` est une LISTE : `Mp` et `Sp` sont la même catégorie pour l'auteur (« ceux qui coûtent des TP »),
## et deux sections qui porteraient le même titre seraient une faute d'affichage. `Recharge` vient après
## `Daily` : c'est un usage limité, comme elle, mais qui se recharge à sa façon.
const SECTIONS_DES_SORTS: Array[Dictionary] = [
	{ "costs": [GameConstants.AbilityCost.ATWILL], "titre": "— À VOLONTÉ —" },
	{
		"costs": [GameConstants.AbilityCost.MP, GameConstants.AbilityCost.SP],
		"titre": "— COÛTENT DES TP —",
	},
	{ "costs": [GameConstants.AbilityCost.ENCOUNTER], "titre": "— UTILISATIONS PAR RENCONTRE —" },
	{ "costs": [GameConstants.AbilityCost.DAILY], "titre": "— UTILISATIONS PAR JOUR —" },
	{ "costs": [GameConstants.AbilityCost.RECHARGE], "titre": "— À RECHARGER —" },
	{ "costs": [GameConstants.AbilityCost.SLOT], "titre": "— EMPLACEMENTS DE SORTS —" },
	{ "costs": [GameConstants.AbilityCost.NONE], "titre": "— SANS COÛT PARTICULIER —" },
]


## La catégorie d'une capacité, telle que LA FICHE LA PAIE. Rend `NONE` quand rien n'est renseigné : la
## capacité tombe alors dans la dernière section, jamais hors de la liste.
##
## ⚠️⚠️ ON LIT LE COÛT **EFFECTIF**, PAS CELUI DE LA CAPACITÉ. La fiche peut surcharger le coût d'un pouvoir
## (voir FicheEntite.cout_capacites) — c'est le cas des MONSTRES, où un pouvoir PARTAGÉ ne se paie pas pareil
## selon qui le lance : « à volonté » chez Lashiec, « 2 fois par jour » chez un autre. En lisant `cap.cost`,
## une capacité se rangeait dans une section que la fiche contredisait, et la ligne se contredisait
## elle-même : elle annonçait « à volonté » sous un titre « — UTILISATIONS PAR JOUR — », puisque
## `get_cout_texte` suit l'effectif depuis toujours. La règle est celle de `get_cout_effectif` : TOUT passe
## par lui — le moteur, la fiche, le camp et le combat, donc cet écran aussi.
func _cost_de(cap: FicheCapacite) -> int:
	if cap == null or perso_actuel == null:
		return int(GameConstants.AbilityCost.NONE)
	return int(perso_actuel.get_cout_effectif(cap))


## ⭐⭐⭐ LES CIBLES D'UN SORT DE CAMP N'APPARAISSENT QU'UNE FOIS LE SORT CHOISI (demande de l'auteur,
## 7 déc. 2026) : « dans la feuille de personnage au niveau des sorts de camp tu penses qu'on peut faire
## disparaître tous les boutons "lancer sur" et les faire apparaître quand on clique sur un sort dans la
## liste plutôt ? cela ferait plus propre ». La liste des sorts est donc une liste de BOUTONS — le sort
## se choisit —, et sous celui qu'on a choisi s'ouvrent ses cibles, et seulement les siennes.
##
## ⚠️ LE CHOIX SURVIT AU RAFRAÎCHISSEMENT (voir _sort_de_camp_choisi) : le popup se rebâtit après chaque
## lancement, et refermer la liste à chaque soin obligerait à recliquer pour le suivant.
func _ajouter_lignes_sort_de_camp(cap: FicheCapacite) -> void:
	var lanceable := perso_actuel.peut_lancer(cap)

	var titre := Button.new()
	titre.text = "%s  (%s)" % [cap.nom, perso_actuel.get_cout_texte(cap)]
	titre.tooltip_text = "%s\n%s" % [cap.description, perso_actuel.get_reserve_texte(cap)]
	titre.focus_mode = Control.FOCUS_NONE
	titre.alignment = HORIZONTAL_ALIGNMENT_LEFT
	titre.pressed.connect(_choisir_sort_de_camp.bind(cap))
	liste_sorts_hc.add_child(titre)

	# ⭐ LES CIBLES DE CE SORT, dans leur propre boîte : c'est elle qu'on montre ou qu'on cache, et elle
	# naît cachée tant que ce sort n'est pas celui qu'on regarde.
	var boite_des_cibles := VBoxContainer.new()
	boite_des_cibles.add_theme_constant_override("separation", 2)
	boite_des_cibles.visible = cap == _sort_de_camp_choisi
	liste_sorts_hc.add_child(boite_des_cibles)
	_sorts_de_camp[cap] = boite_des_cibles

	var lancements := LancementsDeCamp.cibles_possibles(cap, perso_actuel, _membres_de_l_equipe())
	if lancements.is_empty():
		var aucune_cible := Label.new()
		aucune_cible.text = "  (aucune cible valable hors combat)"
		aucune_cible.modulate = COULEUR_INFOS
		boite_des_cibles.add_child(aucune_cible)
		return

	for lancement in lancements:
		var btn := Button.new()
		btn.text = lancement.libelle
		btn.focus_mode = Control.FOCUS_NONE
		# ⭐ En lecture seule (la fiche d'un portrait, en combat), les cibles se LISENT mais ne se cliquent
		# pas : c'est le geste qui est protégé, pas l'information (voir _rafraichir_sorts_de_camp).
		btn.disabled = not lanceable or mode_lecture_seule
		# ⭐⭐⭐ UN SORT QUI VISE TOUTE L'ÉQUIPE PASSE PAR UNE CONFIRMATION (règle de l'auteur : « les sorts
		# avec ALL_ALLY en cible affectent toute son équipe sans avoir à choisir de cible — il faut juste
		# une confirmation "lancer X sur l'équipe ?" »). Les autres partent au clic : on vient d'en nommer
		# la cible, il n'y a rien de plus à confirmer.
		if int(cap.cible) == int(GameConstants.Target.ALL_ALLY):
			btn.pressed.connect(_confirmer_sort_de_camp.bind(cap, lancement.cibles))
		else:
			btn.pressed.connect(_lancer_sort_de_camp.bind(cap, lancement.cibles))
		boite_des_cibles.add_child(btn)
		_resserrer(btn)


## Le sort dont on regarde les cibles — un seul à la fois. Cliquer son nom l'ouvre, recliquer le referme.
##
## ⚠️ Les boîtes d'une liste rebâtie sont NEUVES : la garde `is_instance_valid` protège des anciennes,
## que le vidage de la liste a déjà libérées.
func _choisir_sort_de_camp(cap: FicheCapacite) -> void:
	_sort_de_camp_choisi = null if _sort_de_camp_choisi == cap else cap
	for sort in _sorts_de_camp:
		var boite: Control = _sorts_de_camp[sort]
		if boite != null and is_instance_valid(boite):
			boite.visible = sort == _sort_de_camp_choisi


## ⭐⭐⭐ LES CIBLES QU'UN PERSONNAGE PEUT SOIGNER AU CAMP (règle de l'auteur, 7 déc. 2026 : « il ne peut
## cibler que les membres de son équipe ou lui-même en fonction des sorts (SELF, ALLY, ALL_ALLY) […] s'il
## ne fait partie d'aucune équipe, il ne cible que lui-même ! »).
##
## ⚠️ La règle vit dans LancementsDeCamp.cibles_pour — le camp du donjon s'en sert aussi, et deux écrans qui
## répondraient différemment à « qui puis-je soigner, d'ici ? » seraient un défaut, pas une nuance.
func _membres_de_l_equipe() -> Array[FicheEntite]:
	return LancementsDeCamp.cibles_pour(perso_actuel)


## ⭐⭐⭐ LA QUESTION AVANT UN SORT QUI TOUCHE TOUT LE MONDE (règle de l'auteur : « il faut juste une
## confirmation "lancer X sur l'équipe ?" »). Elle NOMME les personnes concernées : une équipe ne se soigne
## pas à l'aveugle, et c'est le dernier moment où l'on voit qui va recevoir quoi.
##
## ⭐⭐ ELLE VIT DANS LancementsDeCamp (nettoyage du 10 déc. 2026) : le camp du donjon posait la même
## question mot pour mot. Ici on ne dit que SON titre, SON verbe et ce qui suit la confirmation —
## ⚠️ la fenêtre jetable et `exclusive = false` sont expliqués là-bas.
func _confirmer_sort_de_camp(cap: FicheCapacite, cibles: Array) -> void:
	if cap == null:
		return
	LancementsDeCamp.confirmer_sur_les_cibles(
		self, "Sort de camp", "Lancer", cap.nom, cibles, _lancer_sort_de_camp.bind(cap, cibles)
	)


## Lance un sort de camp. ⭐ LA RÈGLE EST AILLEURS (LancementsDeCamp) : elle est la même pour les
## potions qu'on boit au camp du donjon — ici, on ne fait que la raconter.
func _lancer_sort_de_camp(cap: FicheCapacite, cibles: Array) -> void:
	if perso_actuel == null or cap == null:
		return
	# ⭐ LE GESTE SE REFUSE EN LECTURE SEULE (voir _rafraichir_sorts_de_camp) : la fiche d'un portrait, au
	# combat, montre les sorts de camp du personnage — elle ne les lance pas. C'est un écran de lecture.
	if mode_lecture_seule or mode_equipement_seul:
		return

	var rapport := LancementsDeCamp.lancer(perso_actuel, cap, cibles, null, GameState.get_regles())
	if not rapport["succes"]:
		_ecrire_message("%s ne peut pas payer %s (%s)." % [
			perso_actuel.nom, cap.nom, perso_actuel.get_cout_texte(cap)
		], false)
		return

	var phrases: PackedStringArray = rapport["phrases"]
	_ecrire_message("%s lance %s ! %s" % [perso_actuel.nom, cap.nom, "  ".join(phrases)], true)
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
	_ecrire_message("%s a été renommé." % nouveau_nom, true)
	fiche_modifiee.emit()


func _on_btn_renvoyer_pressed() -> void:
	if perso_actuel == null or confirm_renvoyer == null:
		return
	confirm_renvoyer.title = "Renvoyer l'aventurier"
	# ⭐⭐ LES CONSÉQUENCES, DITES EN TOUTES LETTRES (demande de l'auteur). Elles valent partout, et
	# l'expédition ajoute la sienne : on ne retire pas seulement un nom du roster, on jette son
	# équipement et son sac — c'est ce que `_on_confirmation_renvoi` effacerait avec la fiche.
	var texte := "Voulez-vous vraiment renvoyer %s définitivement ?\nCette action est irréversible." \
		% perso_actuel.nom
	texte += "\n\n⚠️ Tout ce qu'il porte est perdu avec lui : équipement, sac et objets."
	if _est_en_exploration(perso_actuel):
		texte += "\n⚠️ Il est en expédition : il quitte l'équipe qui est sur le terrain."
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
