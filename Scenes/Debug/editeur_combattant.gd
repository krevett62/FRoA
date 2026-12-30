class_name EditeurCombattant
extends PanelContainer

## ==============================================================================
## L'ATELIER D'UN COMBATTANT (l'arène de mise au point)
## ==============================================================================
##
## Préparer un essai sans écrire un `.tres`. L'écran sert à DEUX choses : l'ARÈNE, qui en garde un
## modèle par emplacement, et — depuis le menu debug en jeu (F10, voir menu_debug.gd) — la VRAIE fiche
## d'un personnage de la partie, pour ce qu'aucun écran de jeu ne règle.
##
## Sept choses s'y règlent :
##   • L'ÉQUIPEMENT, emplacement par emplacement (`FicheItem.emplacement`), plus « — vide — » qui
##     déséquipe, en passant par les règles de la FICHE : une arme à deux mains libère les deux mains,
##     un objet maudit refuse de partir, une restriction de classe est refusée ;
##   • L'INVENTAIRE : un objet qu'on ne peut PAS équiper (une potion, une clé) s'y glisse et peut en
##     sortir ;
##   • LES CAPACITÉS, avec le COÛT et les USAGES du PORTEUR (`FicheEntite.cout_capacites`,
##     `usages_max_capacites` : la capacité donne le défaut, la fiche a le dernier mot) ;
##   • LES ÉTATS, posés par le chemin d'une vraie partie (`FicheEntite.appliquer_statut`) : l'immunité
##     d'une race ou d'un don est donc respectée ;
##   • LA RÉSISTANCE MAGIQUE : le compteur règle la BASE de la fiche, le total (objets, états, dons)
##     s'affiche à côté car c'est lui qui se jette (ReglesCombat.resister_par_rm) ;
##   • LA RÉSISTANCE AUX ÉTATS : la SECONDE RM, celle des sorts qui infligent un état (voir
##     FicheEntite.statuts_resistance, ReglesCombat.resister_aux_statuts) ;
##   • LA DISSIMULATION : le pendant offensif de la RM (voir ReglesCombat.dissimule).
##
## On travaille sur la fiche QU'ON NOUS DONNE : l'arène garde un modèle par emplacement, et cet écran
## ne charge ni n'écrit aucun fichier de ressource.

const DOSSIER_OBJETS := "res://Resources/Items"
const DOSSIER_POUVOIRS := "res://Resources/Powers"
const DOSSIER_SORTS := "res://Resources/Spells"

var _fiche: FicheEntite = null
var _entete: Label = null
var _corps: VBoxContainer = null
var _etat: Label = null
## Le catalogue du système de la fiche, chargé à l'ouverture : les objets à plat, triés par nom, et
## les capacités à plat. L'emplacement n'est PAS un rangement : c'est `FicheItem.peut_aller_dans` qui
## dit ce qui va où, et une arme à une main va dans les deux mains.
##
## LA MÉMOIRE DES CHOIX DES LISTES : l'atelier se rebâtit en entier à chaque geste (voir _rafraichir),
## ce qui ferait repartir chaque liste à sa première entrée. On retient donc ce qui était choisi et on
## le remet en place au rebâtissage. La mémoire vit tant que la fenêtre est ouverte — elle s'oublie à
## l'ouverture suivante (voir ouvrir).
##
## Les clés ci-dessous nomment chaque liste : c'est par elles qu'une valeur se retrouve.
const CLE_FILTRE_OBJETS := "objets_filtre"
const CLE_OBJET_A_AJOUTER := "objet_a_ajouter"
const CLE_CAPACITE := "capacite"
const CLE_COUT_CAPACITE := "capacite_cout"
const CLE_USAGES_CAPACITE := "capacite_usages"

## Ce qui était choisi, clé par clé (voir la mémoire des choix ci-dessus).
var _choix_gardes: Dictionary = {}


func _garder_au_changement(controle: OptionButton, cle: String) -> void:
	controle.item_selected.connect(func(choix: int) -> void: _choix_gardes[cle] = choix)


func _garder_la_valeur(boite: SpinBox, cle: String) -> void:
	boite.value_changed.connect(func(valeur: float) -> void: _choix_gardes[cle] = int(valeur))


## Remet une liste là où elle était. Sur une liste DÉJÀ REMPLIE : un rang hors de ses bornes (le
## catalogue a bougé, le filtre a changé) est ramené dedans plutôt que de planter.
## `select()` n'émet pas `item_selected` : la mémoire ne se nourrit pas de ce qu'elle replace.
func _rendre_le_choix(controle: OptionButton, cle: String) -> void:
	if controle.item_count == 0 or not _choix_gardes.has(cle):
		return
	controle.select(clampi(int(_choix_gardes[cle]), 0, controle.item_count - 1))


func _rendre_la_valeur(boite: SpinBox, cle: String) -> void:
	if not _choix_gardes.has(cle):
		return
	boite.value = clampf(float(int(_choix_gardes[cle])), boite.min_value, boite.max_value)


var _objets: Array[FicheItem] = []
var _capacites: Array[FicheCapacite] = []


## Le cadre est bâti UNE fois ; le CONTENU (les sections) est rebâti à chaque ouverture, parce qu'il
## suit la fiche qu'on nous donne.
## ÉCHAP referme l'atelier, comme son bouton « Fermer ». La touche est consommée pour que l'écran qui l'a
## ouvert (le menu debug, l'arène) ne la reçoive pas.
func _unhandled_input(evenement: InputEvent) -> void:
	if visible and Touches.est(evenement, Touches.FERMER):
		get_viewport().set_input_as_handled()
		hide()


func _ready() -> void:
	var marge := MarginContainer.new()
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 14)
	add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 8)
	marge.add_child(colonne)

	var barre := HBoxContainer.new()
	colonne.add_child(barre)
	_entete = Label.new()
	_entete.add_theme_font_size_override("font_size", 16)
	_entete.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_entete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barre.add_child(_entete)
	var fermer := Button.new()
	fermer.text = Traduction.texte("COMMON_FERMER_TEXT")
	fermer.focus_mode = Control.FOCUS_NONE
	fermer.pressed.connect(hide)
	barre.add_child(fermer)

	var defilement := ScrollContainer.new()
	defilement.custom_minimum_size = Vector2(1360, 560)
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defilement)
	_corps = VBoxContainer.new()
	_corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corps.add_theme_constant_override("separation", 10)
	defilement.add_child(_corps)

	_etat = Label.new()
	_etat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etat.custom_minimum_size = Vector2(1340, 0)
	_etat.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	colonne.add_child(_etat)

	hide()


## ==============================================================================
## L'OUVERTURE
## ==============================================================================

func ouvrir(fiche_a_regler: FicheEntite, titre: String = "") -> void:
	if fiche_a_regler == null:
		return
	_fiche = fiche_a_regler
	_entete.text = titre if not titre.is_empty() else Traduction.texte("DEBUG_EDITEUR_OUVRIR_TEXT") % _fiche.nom
	# La mémoire des listes est celle de CETTE ouverture (voir _choix_gardes) : on arrive sur un autre
	# personnage, on repart de ses propres listes.
	_choix_gardes.clear()
	_etat.text = ""
	_charger_les_catalogues()
	_rafraichir()
	show()


## Le catalogue se charge À L'OUVERTURE, et pas une fois pour toutes : un objet qu'on vient
## d'écrire doit être là au prochain essai, sans relancer le jeu.
##
## Filtré par le SYSTÈME de la fiche et par le CHEMIN (voir GameConstants.systeme_du_chemin) : un objet
## du classeur n'a rien à faire dans un essai en d20. Un fichier au chemin MUET est montré à tout le
## monde — un outil ne cache jamais ce qu'on vient d'écrire.
func _charger_les_catalogues() -> void:
	_objets = []
	for chemin in GameConstants.fichiers_de(DOSSIER_OBJETS):
		if not _du_systeme(chemin):
			continue
		var objet: FicheItem = load(chemin)
		if objet != null:
			_objets.append(objet)
	_objets.sort_custom(func(a: FicheItem, b: FicheItem) -> bool:
		return a.get_nom_affiche() < b.get_nom_affiche()
	)

	_capacites = []
	for dossier in [DOSSIER_POUVOIRS, DOSSIER_SORTS]:
		for chemin in GameConstants.fichiers_de(dossier):
			if not _du_systeme(chemin):
				continue
			var capacite: FicheCapacite = load(chemin)
			if capacite != null:
				_capacites.append(capacite)
	_capacites.sort_custom(func(a: FicheCapacite, b: FicheCapacite) -> bool:
		return a.nom < b.nom
	)


func _du_systeme(chemin: String) -> bool:
	var sien := GameConstants.systeme_du_chemin(chemin)
	return sien < 0 or sien == int(_fiche.systeme)


## Reconstruit les sections : c'est ce qui suit TOUTE modification, et c'est aussi ce qui maintient
## les listes d'accord avec la fiche (un objet équipé apparaît coché, un objet retiré ne l'est plus).
func _rafraichir() -> void:
	if _corps == null or _fiche == null:
		return
	for enfant in _corps.get_children():
		_corps.remove_child(enfant)
		enfant.queue_free()
	_section_niveau()
	_section_caracteristiques()
	_section_points_de_vie()
	_section_equipement()
	_section_inventaire()
	_section_capacites()
	_section_etats()
	_section_mr()
	_section_statuts_resistance()
	_section_dissimulation()
	_section_ia()
	_section_poids_ia()


## Les points de vie : le MAXIMUM d'abord — c'est lui qui donne la mesure — puis l'ACTUEL, borné par
## le maximum.
func _section_points_de_vie() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_POINTS_DE_VIE_TEXT_POINTS_VIE"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_POINTS_DE_VIE_TEXT_MAXIMUM_ABORD"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette_max := Label.new()
	etiquette_max.text = Traduction.texte("DEBUG_EDITEUR_SECTION_POINTS_DE_VIE_TEXT_PV_MAX")
	ligne.add_child(etiquette_max)
	var boite_max := SpinBox.new()
	# Un nom par compteur, comme la RM et la dissimulation : c'est ce qui permet de les retrouver
	# depuis un test, qui tourne alors le VRAI contrôle.
	boite_max.name = "PvMax"
	boite_max.min_value = 1
	boite_max.max_value = 999999999999
	# Ce contrôle parle du TOTAL, PAS DE LA BASE (le champ `pv_max` porte la somme des dés, et la
	# Constitution s'ajoute à la lecture). On montre ce que le JEU montre (`get_pv_max_totale`) et on
	# écrit la base correspondante — pour une créature sans classe la part de Constitution vaut zéro.
	boite_max.value = _fiche.get_pv_max_totale()
	boite_max.custom_minimum_size = Vector2(110, 0)
	ligne.add_child(boite_max)

	var etiquette := Label.new()
	etiquette.text = Traduction.texte("DEBUG_EDITEUR_SECTION_POINTS_DE_VIE_TEXT_PV")
	ligne.add_child(etiquette)
	var boite := SpinBox.new()
	boite.name = "Pv"
	boite.min_value = 0
	boite.max_value = _fiche.get_pv_max_totale()
	boite.value = _fiche.pv_actuels
	boite.custom_minimum_size = Vector2(110, 0)
	ligne.add_child(boite)

	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_points_de_vie()
	_corps.add_child(note)

	boite_max.value_changed.connect(func(valeur: float) -> void:
		# On écrit la BASE, PAS CE QU'ON A TAPÉ : le nombre de la boîte est le TOTAL voulu, et la
		# Constitution (niveau × modificateur) s'y ajoutera à la lecture.
		_fiche.pv_max = maxi(1, int(valeur) - _fiche.get_pv_de_constitution())
		# Le maximum borne l'actuel : on ne laisse pas une fiche porter plus de PV que son maximum.
		_fiche.pv_actuels = clampi(_fiche.pv_actuels, 0, _fiche.get_pv_max_totale())
		boite.max_value = _fiche.get_pv_max_totale()
		boite.value = _fiche.pv_actuels
		note.text = _texte_points_de_vie()
	)
	boite.value_changed.connect(func(valeur: float) -> void:
		_fiche.pv_actuels = clampi(int(valeur), 0, _fiche.get_pv_max_totale())
		note.text = _texte_points_de_vie()
	)


func _texte_points_de_vie() -> String:
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_POINTS_DE_VIE_COMPTE") % [
		_fiche.pv_actuels,
		_fiche.get_pv_max_totale(),
		Traduction.texte("DEBUG_EDITEUR_TEXTE_POINTS_DE_VIE_TEXT") if _fiche.pv_actuels <= 0 else "",
	]


## ==============================================================================
## 0 bis. LE NIVEAU
## ==============================================================================

## Régler le niveau d'un personnage : le menu F10 ouvre cet atelier sur la VRAIE fiche (voir
## menu_debug.gd), c'est donc ici qu'un personnage de la partie se met au niveau voulu.
##
## C'est `FicheEntite.passer_au_niveau` qui travaille — la MÊME règle que l'arène et que la partie :
## tables de la classe, croissance, réserves, capacités apprises et plafond de la classe (ou de la
## race). L'arène a son propre sélecteur par emplacement (voir combat_debug._selecteur_de_niveau).
##
## ÇA NE DESCEND JAMAIS : un PV gagné, une caractéristique montée, une capacité apprise ne se
## reprennent pas. (L'arène sait redescendre : elle repart d'un MODÈLE neuf — voir
## combat_debug._rejouer_la_preparation.)
func _section_niveau() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_NIVEAU_TEXT_NIVEAU_REGLER"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_NIVEAU_TEXT_NIVEAU_FAIT"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = Traduction.texte("COMMON_NIVEAU_TEXT")
	ligne.add_child(etiquette)

	var boite := SpinBox.new()
	# Un nom par compteur, comme les PV, la RM et la dissimulation : c'est ce qui permet de le retrouver
	# depuis un test, qui tourne alors le VRAI contrôle.
	boite.name = "Niveau"
	boite.min_value = 1
	boite.max_value = GameConstants.MAX_LEVEL
	boite.value = _fiche.level
	boite.custom_minimum_size = Vector2(110, 0)
	boite.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_NIVEAU_TIP")
	ligne.add_child(boite)

	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_du_niveau()
	_corps.add_child(note)

	boite.value_changed.connect(func(valeur: float) -> void: _mettre_au_niveau(int(valeur)))


## OÙ L'ON EST, et pourquoi ça n'a pas bougé : c'est ce qui évite de croire à un compteur cassé quand la
## classe refuse de monter — son plafond, ou celui de la race.
func _texte_du_niveau() -> String:
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_DU_NIVEAU_TEXT_NIVEAU") % [
		_fiche.level,
		Traduction.texte("DEBUG_EDITEUR_TEXTE_DU_NIVEAU_TEXT_PLAFOND_CLASSE") if _fiche.plafond_atteint() else "",
	]


## Le geste : on demande le niveau, et `passer_au_niveau` fait le reste — la même règle que l'arène.
## Après une montée on REBÂTIT tout : les caractéristiques, les PV maximum et les réserves ont changé.
##
## La montée fait suivre les PV courants du gain (le dé de vie, la part de Constitution du niveau et le
## bonus de race — voir augmenter_niveau), donc un combattant PLEIN le reste. Un combattant qu'on a
## volontairement blessé reste blessé : la boîte « PV » reste son seul juge.
func _mettre_au_niveau(niveau_vise: int) -> void:
	if _fiche == null:
		return
	var avant := _fiche.level
	if niveau_vise > avant:
		var etait_pleine := _fiche.pv_actuels >= _fiche.get_pv_max_totale()
		_fiche.passer_au_niveau(niveau_vise)
		if etait_pleine:
			# Le geste de l'arrivée, pour la même raison que dans les caractéristiques : le gain de la
			# montée suit le dé et la Constitution, mais un maximum qui grandit autrement (un bonus de
			# race relu, une table retouchée) laisserait la fiche à « 23 / 32 ». Un plein le reste (voir
			# FicheEntite.arriver_plein).
			_fiche.arriver_plein()
		_etat.text = Traduction.texte("DEBUG_EDITEUR_METTRE_AU_NIVEAU_TEXT_NIVEAU_VISE") % [_fiche.nom, avant, _fiche.level]
	else:
		_etat.text = Traduction.texte("DEBUG_EDITEUR_METTRE_AU_NIVEAU_TEXT_SINON") % [_fiche.nom, avant]
	_rafraichir()


## ==============================================================================
## 0. LES CARACTÉRISTIQUES
## ==============================================================================

## Régler les six caractéristiques : c'est la BASE qu'on écrit (voir FicheEntite._ajouter_stat_base),
## jamais un total — la mécanique des modificateurs doit rester lisible, comme pour l'équipement.
## Le modificateur se lit sous chaque valeur, et le TOTAL (race, classe, objets, états) quand il s'en
## écarte.
func _section_caracteristiques() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_CARACTERISTIQUES_TEXT_CARACTERISTIQUES_BAS"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_CARACTERISTIQUES_TEXT_ECRIVENT_BASE"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	_corps.add_child(ligne)

	for cle in CreationPersonnage.get_stats_cles():
		var colonne := VBoxContainer.new()
		colonne.add_theme_constant_override("separation", 2)
		ligne.add_child(colonne)

		var etiquette := Label.new()
		etiquette.text = GameConstants.get_abrege_stat(cle)
		etiquette.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		colonne.add_child(etiquette)

		var commandes := HBoxContainer.new()
		commandes.add_theme_constant_override("separation", 2)
		colonne.add_child(commandes)

		var moins := Button.new()
		moins.text = "−"
		moins.focus_mode = Control.FOCUS_NONE
		moins.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_CARACTERISTIQUES_TIP_CRAN_MOINS")
		moins.pressed.connect(_regler_caracteristique.bind(cle, -1))
		commandes.add_child(moins)

		var valeur := Label.new()
		valeur.text = str(int(_fiche.get(cle)))
		valeur.custom_minimum_size = Vector2(34, 0)
		valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		commandes.add_child(valeur)

		var plus := Button.new()
		plus.text = "+"
		plus.focus_mode = Control.FOCUS_NONE
		plus.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_CARACTERISTIQUES_TIP_CRAN")
		plus.pressed.connect(_regler_caracteristique.bind(cle, 1))
		commandes.add_child(plus)

		var note := Label.new()
		note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.text = _texte_caracteristique(cle)
		colonne.add_child(note)


## Le modificateur de la base, puis le TOTAL quand la fiche y ajoute quelque chose (race, classe,
## objets, états) : les deux chiffres qu'on vient lire ici.
func _texte_caracteristique(cle: String) -> String:
	var base := int(_fiche.get(cle))
	var total := _fiche.get_stat_totale(cle)
	var texte := GameConstants.formater_modificateur(_fiche.get_modificateur(cle))
	if total != base:
		texte += "  → %d" % total
	return texte


## Un cran, et on regarde la fiche : c'est elle qui écrit (`_ajouter_stat_base`), l'atelier ne pose
## jamais une valeur à la main — sinon il contournerait ce que la fiche fait ensuite de ses
## caractéristiques (réserves dérivées, plafonds, sauvegardes).
##
## Une caractéristique qui monte peut AGRANDIR LE MAXIMUM DES PV : la Constitution compte une fois par
## niveau (voir get_pv_de_constitution). On note donc ce qu'il valait AVANT, et un combattant PLEIN le
## reste.
##
## Un blessé VOLONTAIRE — la boîte « PV » juste au-dessus sert à ça — n'est jamais remonté par ce geste.
func _regler_caracteristique(cle: String, pas: int) -> void:
	var etait_pleine := _fiche.pv_actuels >= _fiche.get_pv_max_totale()
	_fiche._ajouter_stat_base(cle, pas)
	_dire("%s : %s %d." % [
		_fiche.nom, GameConstants.get_abrege_stat(cle), int(_fiche.get(cle))
	], true)
	if etait_pleine:
		_fiche.arriver_plein()
	_rafraichir()


## ==============================================================================
## 1. L'ÉQUIPEMENT
## ==============================================================================

func _section_equipement() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_EQUIPEMENT_TEXT_EQUIPEMENT_OBJET"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_EQUIPEMENT_TEXT_SEULS_OBJETS"))
	for slot in _fiche.equipement.keys():
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		_corps.add_child(ligne)

		var etiquette := Label.new()
		etiquette.text = GameConstants.get_nom_slot(slot)
		etiquette.custom_minimum_size = Vector2(120, 0)
		ligne.add_child(etiquette)

		var liste := OptionButton.new()
		liste.custom_minimum_size = Vector2(520, 26)
		liste.clip_text = true
		ligne.add_child(liste)
		var proposes := _objets_du_slot(slot)
		liste.add_item(Traduction.texte("COMMON_VIDE_TIRET_TEXT"))
		liste.set_item_metadata(0, "")
		for objet in proposes:
			liste.add_item(_libelle_objet(objet))
			liste.set_item_metadata(liste.item_count - 1, objet.resource_path)
		liste.selected = _index_de_l_objet(liste, _fiche.equipement.get(slot))
		liste.item_selected.connect(_sur_equipement.bind(slot, proposes))

		var apercu := Label.new()
		apercu.custom_minimum_size = Vector2(430, 0)
		apercu.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
		var equipe: FicheItem = _fiche.equipement.get(slot)
		apercu.text = "" if equipe == null else _resume(equipe)
		ligne.add_child(apercu)


## Les objets qu'on peut poser dans cet emplacement.
##
## La main DROITE accepte aussi les armes à DEUX MAINS : c'est là que `equiper_item` les range
## (« DEUX_MAINS » n'est pas un emplacement de la fiche, c'est une FAÇON de tenir une arme).
func _objets_du_slot(slot: Variant) -> Array[FicheItem]:
	var proposes: Array[FicheItem] = []
	# La règle est sur l'objet (`FicheItem.peut_aller_dans`) : elle seule sait qu'une arme à une main
	# se porte AUSSI à la gauche — deux armes à une main se portent ensemble — et qu'une arme à deux
	# mains se range dans la droite.
	for objet in _objets:
		if objet != null and objet.peut_aller_dans(slot as GameConstants.SlotType):
			proposes.append(objet)
	# Un objet équipé que le catalogue ne connaît pas (écrit à la main, chemin muet) est ajouté à la
	# liste : sinon la ligne afficherait « — vide — » sur une fiche qui porte bel et bien quelque chose.
	var equipe: FicheItem = _fiche.equipement.get(slot)
	if equipe != null and not proposes.has(equipe):
		proposes.append(equipe)
	return proposes


func _index_de_l_objet(liste: OptionButton, objet: FicheItem) -> int:
	if objet == null:
		return 0
	for i in range(1, liste.item_count):
		if str(liste.get_item_metadata(i)) == objet.resource_path:
			return i
	return 0


func _sur_equipement(index: int, slot: Variant, proposes: Array[FicheItem]) -> void:
	if index <= 0:
		# Le retrait passe par la règle de la fiche : un objet maudit refuse, et on le DIT (le
		# message de la fiche est écrit pour le joueur).
		var retrait := _fiche.desequiper_slot(slot)
		_dire(str(retrait.get("message", "")), bool(retrait.get("succes", false)))
	elif index - 1 < proposes.size():
		# L'emplacement est DEMANDÉ : l'atelier montre une ligne par emplacement, donc c'est lui qui
		# sait où l'objet doit aller — une arme à une main peut viser la GAUCHE (voir
		# FicheItem.peut_aller_dans). Sans ce paramètre, la fiche choisirait la droite et remplacerait
		# l'arme qui y est déjà.
		var pose := _fiche.equiper_item(proposes[index - 1], slot as GameConstants.SlotType)
		_dire(str(pose.get("message", "")), bool(pose.get("succes", false)))
	_rafraichir()


## ==============================================================================
## 2. L'INVENTAIRE
## ==============================================================================

func _section_inventaire() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_INVENTAIRE_OBJETS"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_OBJET_EQUIPABLE"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var filtre := OptionButton.new()
	filtre.custom_minimum_size = Vector2(240, 26)
	filtre.add_item(Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_OBJETS_DIVERS"))
	filtre.add_item(Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_CATALOGUE"))
	ligne.add_child(filtre)
	# Le filtre se souvient, et se place AVANT de remplir : c'est lui qui décide ce que la liste
	# contient, donc l'ordre compte (voir _choix_gardes).
	_rendre_le_choix(filtre, CLE_FILTRE_OBJETS)
	_garder_au_changement(filtre, CLE_FILTRE_OBJETS)

	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(520, 26)
	liste.clip_text = true
	ligne.add_child(liste)
	_remplir_objets_a_ajouter(liste, filtre.selected)
	_rendre_le_choix(liste, CLE_OBJET_A_AJOUTER)
	_garder_au_changement(liste, CLE_OBJET_A_AJOUTER)
	filtre.item_selected.connect(func(choix: int) -> void:
		_remplir_objets_a_ajouter(liste, choix)
	)

	var ajouter := Button.new()
	ajouter.text = Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_AJOUTER_SAC")
	ajouter.focus_mode = Control.FOCUS_NONE
	ajouter.pressed.connect(_sur_ajout_au_sac.bind(liste))
	ligne.add_child(ajouter)

	var ligne_du_sac := HBoxContainer.new()
	ligne_du_sac.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_du_sac)
	var etiquette := Label.new()
	etiquette.text = Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_SAC") % _fiche.inventaire.size()
	etiquette.custom_minimum_size = Vector2(120, 0)
	ligne_du_sac.add_child(etiquette)
	var sac := OptionButton.new()
	sac.custom_minimum_size = Vector2(520, 26)
	sac.clip_text = true
	ligne_du_sac.add_child(sac)
	if _fiche.inventaire.is_empty():
		sac.add_item(Traduction.texte("COMMON_VIDE_TIRET_TEXT"))
	else:
		for objet in _fiche.inventaire:
			sac.add_item(_libelle_objet(objet))
	var retirer := Button.new()
	retirer.text = Traduction.texte("DEBUG_EDITEUR_SECTION_INVENTAIRE_TEXT_RETIRER_SAC")
	retirer.focus_mode = Control.FOCUS_NONE
	retirer.pressed.connect(_sur_retrait_du_sac.bind(sac))
	ligne_du_sac.add_child(retirer)


func _remplir_objets_a_ajouter(liste: OptionButton, choix: int) -> void:
	liste.clear()
	for objet in _objets:
		if choix == 0 and objet.emplacement != GameConstants.SlotType.AUCUN:
			continue
		liste.add_item(_libelle_objet(objet))
		liste.set_item_metadata(liste.item_count - 1, objet.resource_path)
	if liste.item_count == 0:
		liste.add_item(Traduction.texte("DEBUG_EDITEUR_OBJETS_A_AJOUTER_TEXT"))


func _sur_ajout_au_sac(liste: OptionButton) -> void:
	var objet := _objet_choisi(liste)
	if objet == null:
		return
	_fiche.inventaire.append(objet)
	_dire(Traduction.texte("DEBUG_EDITEUR_SUR_AJOUT_AU_SAC_TEXT") % [objet.get_nom_affiche(), _fiche.nom], true)
	_rafraichir()


func _sur_retrait_du_sac(sac: OptionButton) -> void:
	if sac.selected < 0 or sac.selected >= _fiche.inventaire.size():
		return
	var objet: FicheItem = _fiche.inventaire[sac.selected]
	_fiche.inventaire.remove_at(sac.selected)
	_dire(Traduction.texte("DEBUG_EDITEUR_SUR_RETRAIT_DU_SAC_TEXT") % [objet.get_nom_affiche(), _fiche.nom], true)
	_rafraichir()


## ==============================================================================
## 3. LES CAPACITÉS
## ==============================================================================

func _section_capacites() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_CAPACITES_CATALOGUE"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_COUT_USAGES"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_CAPACITE")
	etiquette.custom_minimum_size = Vector2(120, 0)
	ligne.add_child(etiquette)
	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(430, 26)
	liste.clip_text = true
	ligne.add_child(liste)
	for capacite in _capacites:
		liste.add_item(_libelle_capacite(capacite))
		liste.set_item_metadata(liste.item_count - 1, capacite.resource_path)
	if liste.item_count == 0:
		liste.add_item(Traduction.texte("DEBUG_EDITEUR_OBJETS_A_AJOUTER_TEXT"))
	# La capacité se souvient (voir _choix_gardes) : après un ajout, l'atelier se rebâtit et la liste
	# repartait de la première capacité du catalogue.
	_rendre_le_choix(liste, CLE_CAPACITE)
	_garder_au_changement(liste, CLE_CAPACITE)

	var cout := OptionButton.new()
	cout.custom_minimum_size = Vector2(170, 26)
	cout.clip_text = true
	ligne.add_child(cout)
	for valeur in GameConstants.AbilityCost.values():
		cout.add_item(GameConstants.get_nom_cout(valeur))
		cout.set_item_metadata(cout.item_count - 1, valeur)
	# Le coût proposé est celui de la CAPACITÉ tant qu'on n'a rien choisi d'autre : c'est son défaut.
	liste.item_selected.connect(func(_choix: int) -> void:
		var capacite := _capacite_choisie(liste)
		if capacite != null:
			_selectionner_valeur(cout, int(capacite.cost))
			# Le coût proposé devient AUSSI mon choix (voir _choix_gardes) : c'est le couple
			# capacité + coût qu'on veut retrouver, pas seulement la capacité.
			_choix_gardes[CLE_COUT_CAPACITE] = cout.selected
	)
	if _capacites.size() > 0:
		_selectionner_valeur(cout, int(_capacites[0].cost))
	# APRÈS le coût proposé par le catalogue : c'est le choix gardé qui doit gagner au retour.
	_rendre_le_choix(cout, CLE_COUT_CAPACITE)
	_garder_au_changement(cout, CLE_COUT_CAPACITE)

	var usages := SpinBox.new()
	usages.min_value = 1
	usages.max_value = 20
	usages.value = 3
	usages.custom_minimum_size = Vector2(80, 0)
	usages.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TIP")
	ligne.add_child(usages)
	_rendre_la_valeur(usages, CLE_USAGES_CAPACITE)
	_garder_la_valeur(usages, CLE_USAGES_CAPACITE)

	var ajouter := Button.new()
	ajouter.text = Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_AJOUTER")
	ajouter.focus_mode = Control.FOCUS_NONE
	ajouter.pressed.connect(_sur_ajout_de_capacite.bind(liste, cout, usages))
	ligne.add_child(ajouter)

	# Ce que la fiche sait DÉJÀ : le coût affiché est le coût EFFECTIF (la surcharge du porteur si
	# elle existe, celui de la capacité sinon) — c'est le seul chiffre vrai.
	var ligne_des_connues := HBoxContainer.new()
	ligne_des_connues.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_des_connues)
	var etiquette_connues := Label.new()
	etiquette_connues.text = Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_CONNUES")
	etiquette_connues.custom_minimum_size = Vector2(120, 0)
	ligne_des_connues.add_child(etiquette_connues)
	var connues := OptionButton.new()
	connues.custom_minimum_size = Vector2(430, 26)
	connues.clip_text = true
	ligne_des_connues.add_child(connues)
	var liste_connues := _fiche.get_capacites_connues()
	if liste_connues.is_empty():
		connues.add_item(Traduction.texte("COMMON_AUCUNE_TIRET_TEXT"))
	else:
		for capacite in liste_connues:
			connues.add_item("%s  [%s]" % [capacite.nom, _fiche.get_cout_texte(capacite)])
	var oter := Button.new()
	oter.text = Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_RETIRER_FICHE")
	oter.focus_mode = Control.FOCUS_NONE
	oter.pressed.connect(_sur_retrait_de_capacite.bind(connues, liste_connues))
	ligne_des_connues.add_child(oter)


## Le libellé d'une capacité dans la liste du catalogue : son nom, et de quel genre elle est — un
## pouvoir du classeur et un sort de 5e ne se rangent pas au même endroit, et l'atelier les montre
## dans la même liste.
func _libelle_capacite(capacite: FicheCapacite) -> String:
	var genre: String = (
		GameConstants.get_nom_categorie_capacite(capacite.categorie)
		if not capacite.categorie.is_empty()
		else Traduction.texte("DEBUG_EDITEUR_SECTION_CAPACITES_TEXT_CAPACITE")
	)
	# Un RITUEL ne se lance pas dans un combat (voir FicheCapacite.rituel) : la liste le dit.
	if capacite.rituel:
		genre += Traduction.texte("DEBUG_EDITEUR_LIBELLE_CAPACITE_TEXT_NOTE")
	return "%s   (%s)" % [capacite.nom, genre]


func _capacite_choisie(liste: OptionButton) -> FicheCapacite:
	var chemin := str(liste.get_item_metadata(liste.selected))
	if chemin.is_empty() or liste.item_count == 0:
		return null
	return load(chemin) as FicheCapacite


func _objet_choisi(liste: OptionButton) -> FicheItem:
	var chemin := str(liste.get_item_metadata(liste.selected))
	if chemin.is_empty() or liste.item_count == 0:
		return null
	return load(chemin) as FicheItem


## Vrai si la fiche connaît DÉJÀ un pouvoir de cet identifiant — quel que soit l'OBJET qui le porte.
## C'est l'IDENTIFIANT qu'il faut interroger, jamais la référence : le catalogue est dupliqué à l'ajout
## (voir `_sur_ajout_de_capacite`), donc deux clics donnent deux objets distincts pour un seul pouvoir.
func _connait_deja(identifiant: String) -> bool:
	if identifiant.is_empty() or _fiche == null:
		return false
	for capacite in _fiche.capacites_innées:
		if capacite != null and capacite.get_identifiant() == identifiant:
			return true
	return false


## Poser une capacité sur la fiche : la capacité elle-même, puis le COÛT et les USAGES qui valent pour
## CE PORTEUR — la surcharge que FicheEntite lit avant celle de la capacité (voir get_cout_effectif et
## _get_usages_max). Le catalogue n'est jamais modifié, donc un pouvoir partagé reste intact pour les
## autres.
##
## Les usages ne s'écrivent QUE pour une réserve limitée (par rencontre, par jour, recharge) :
## « à volonté » n'en a aucun.
func _sur_ajout_de_capacite(liste: OptionButton, cout: OptionButton, usages: SpinBox) -> void:
	var capacite := _capacite_choisie(liste)
	if capacite == null:
		_dire(Traduction.texte("DEBUG_EDITEUR_SUR_AJOUT_DE_CAPACITE_TEXT_AUCUNE_CAPACITE"), false)
		return
	var valeur: GameConstants.AbilityCost = int(
		cout.get_item_metadata(cout.selected)
	) as GameConstants.AbilityCost
	var identifiant := capacite.get_identifiant()
	# On regarde l'IDENTIFIANT, PAS L'OBJET : le catalogue est chargé puis DUPLIQUÉ (voir la note du
	# dessus, qui garde l'original intact pour les autres porteurs), si bien que deux clics sur la même
	# capacité ajouteraient DEUX objets au même identifiant — `has()` ne les distinguerait pas, et la
	# fiche montrerait deux fois le pouvoir, qu'elle jouerait alors deux fois.
	if not _connait_deja(identifiant):
		_fiche.capacites_innées.append(capacite)
	_fiche.cout_capacites[identifiant] = valeur
	if valeur in [
			GameConstants.AbilityCost.ENCOUNTER, GameConstants.AbilityCost.DAILY,
			GameConstants.AbilityCost.RECHARGE,
	]:
		_fiche.usages_max_capacites[identifiant] = int(usages.value)
	_dire(Traduction.texte("DEBUG_EDITEUR_SUR_AJOUT_DE_CAPACITE_TEXT_SAIT") % [
		_fiche.nom, capacite.nom, GameConstants.get_nom_cout(valeur),
		" x%d" % int(usages.value) if _fiche.usages_max_capacites.has(identifiant) else "",
	], true)
	_rafraichir()


## Retirer une capacité de la fiche efface AUSSI ses surcharges : c'est le seul retour en arrière
## possible, et le laisser derrière soi ferait réapparaître un coût à la prochaine pose.
##
## Une capacité qui ne vient PAS de `capacites_innées` (un don de classe, un sort de grimoire, un
## pouvoir octroyé par un objet) n'est pas retirée : l'atelier le dit plutôt que de mentir.
func _sur_retrait_de_capacite(connues: OptionButton, liste: Array[FicheCapacite]) -> void:
	if connues.selected < 0 or connues.selected >= liste.size():
		return
	var capacite: FicheCapacite = liste[connues.selected]
	var identifiant := capacite.get_identifiant()
	_fiche.cout_capacites.erase(identifiant)
	_fiche.usages_max_capacites.erase(identifiant)
	if _fiche.capacites_innées.has(capacite):
		_fiche.capacites_innées.erase(capacite)
		_dire(Traduction.texte("DEBUG_EDITEUR_SUR_RETRAIT_DE_CAPACITE_TEXT_SAIT") % [_fiche.nom, capacite.nom], true)
	else:
		_dire((Traduction.texte("DEBUG_EDITEUR_SUR_RETRAIT_DE_CAPACITE_TEXT_SINON")
			% [_fiche.nom, capacite.nom]), false)
	_rafraichir()


## ==============================================================================
## 4. LES ÉTATS
## ==============================================================================

## On pose un état par le MÊME chemin qu'une partie (FicheEntite.appliquer_statut) : l'immunité
## d'une race ou d'un don s'applique donc ici aussi, et le message le dit au lieu de laisser croire
## que l'état a pris.
func _section_etats() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_ETATS_TEXT_ETATS_FICHE"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_ETATS_TEXT_ETATS_CATALOGUE"))

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = Traduction.texte("COMMON_CATALOGUE_TEXT")
	etiquette.custom_minimum_size = Vector2(120, 0)
	ligne.add_child(etiquette)
	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(520, 26)
	liste.clip_text = true
	ligne.add_child(liste)
	for statut in Statuts.get_tous():
		liste.add_item(_libelle_etat(statut))
		liste.set_item_metadata(liste.item_count - 1, statut.id)
	if liste.item_count == 0:
		liste.add_item(Traduction.texte("DEBUG_EDITEUR_OBJETS_A_AJOUTER_TEXT"))

	# Le niveau de l'état posé (voir FicheEntite.appliquer_statut, qui le prend en paramètre) : un état
	# CUMULABLE vit en plusieurs exemplaires, chacun avec SON niveau — trois poisons de niveaux
	# différents vivent ensemble.
	## 0 = AUCUN niveau, et c'est le cas de TOUT ce qui existe : un état qui ne s'en sert pas ne change
	## pas d'un pouce.
	var etiquette_niveau := Label.new()
	etiquette_niveau.text = Traduction.texte("COMMON_NIV_TEXT")
	ligne.add_child(etiquette_niveau)
	var niveau := SpinBox.new()
	niveau.name = "NiveauEtat"
	niveau.min_value = 0
	# Le même plafond que partout ailleurs (MAX_LEVEL).
	niveau.max_value = GameConstants.MAX_LEVEL
	niveau.value = 0
	niveau.custom_minimum_size = Vector2(70, 0)
	niveau.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_ETATS_TIP")
	ligne.add_child(niveau)

	var poser := Button.new()
	poser.text = Traduction.texte("DEBUG_EDITEUR_SECTION_ETATS_TEXT_POSER")
	poser.focus_mode = Control.FOCUS_NONE
	poser.pressed.connect(_sur_pose_d_etat.bind(liste, niveau))
	ligne.add_child(poser)

	var ligne_des_actifs := HBoxContainer.new()
	ligne_des_actifs.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_des_actifs)
	var actifs := _fiche.get_statuts_actifs()
	var etiquette_actifs := Label.new()
	etiquette_actifs.text = Traduction.texte("DEBUG_EDITEUR_SECTION_ETATS_TEXT_COURS") % actifs.size()
	etiquette_actifs.custom_minimum_size = Vector2(120, 0)
	ligne_des_actifs.add_child(etiquette_actifs)
	var liste_des_actifs := OptionButton.new()
	liste_des_actifs.custom_minimum_size = Vector2(520, 26)
	liste_des_actifs.clip_text = true
	ligne_des_actifs.add_child(liste_des_actifs)
	if actifs.is_empty():
		liste_des_actifs.add_item(Traduction.texte("COMMON_AUCUN_TIRET_TEXT"))
	else:
		for id in actifs:
			# Le niveau de l'état, quand il en a un : un état CUMULABLE vit en plusieurs exemplaires,
			# chacun avec le sien — c'est le PLUS HAUT qui se lit ici. Les états qui ne s'en servent
			# pas n'affichent rien, comme la pastille d'une fiche en combat.
			var cran := 0
			for entree in _fiche.etats_actifs:
				if str(entree.get("statut", "")) == id:
					cran = maxi(cran, int(entree.get("niveau", 0)))
			liste_des_actifs.add_item(
				Statuts.get_nom(id) if cran <= 0 else Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT") % [Statuts.get_nom(id), cran]
			)
	var oter := Button.new()
	oter.text = Traduction.texte("COMMON_RETIRER_TEXT")
	oter.focus_mode = Control.FOCUS_NONE
	oter.pressed.connect(_sur_retrait_d_etat.bind(liste_des_actifs, actifs))
	ligne_des_actifs.add_child(oter)


## Le libellé d'un état dans la liste : son nom, son sigle (celui des pastilles de la carte de
## héros) et ce qu'il FAIT. C'est le résumé du catalogue, le même que dans le codex.
func _libelle_etat(statut: Statut) -> String:
	return "%s  [%s]  %s" % [statut.nom, statut.sigle, statut.get_resume()]


## Le message vient de la FICHE (appliquer_statut) : une immunité rend « insensible à … », et c'est
## elle qui a raison — l'atelier ne force jamais rien. Le verdict se lit sur la fiche, pas sur les
## phrases.
func _sur_pose_d_etat(liste: OptionButton, niveau: SpinBox = null) -> void:
	if liste.item_count == 0:
		return
	var id := str(liste.get_item_metadata(liste.selected))
	if id.is_empty():
		return
	var phrase := ""
	# Le niveau vient du contrôle de la ligne (voir _section_etats), et la FICHE reste seule juge : elle
	# l'ignore pour un état qui ne sait pas s'en servir, comme elle ignore une immunité.
	var cran := int(niveau.value) if niveau != null else 0
	for message in _fiche.appliquer_statut(id, -1, "", null, false, cran):
		phrase = str(message) if phrase.is_empty() else "%s %s" % [phrase, str(message)]
	_dire(phrase, _fiche.a_le_statut(id))
	_rafraichir()


func _sur_retrait_d_etat(liste: OptionButton, actifs: PackedStringArray) -> void:
	if liste.selected < 0 or liste.selected >= actifs.size():
		return
	var id: String = actifs[liste.selected]
	_fiche.retirer_statut(id)
	_dire(Traduction.texte("DEBUG_EDITEUR_SUR_RETRAIT_D_ETAT_TEXT") % [_fiche.nom, Statuts.get_nom(id)], true)
	_rafraichir()


## ==============================================================================
## 5. LA RÉSISTANCE MAGIQUE
## ==============================================================================

## Le même genre de valeur que la dissimulation — un POURCENTAGE : le compteur règle la BASE de la
## fiche, la note dit le TOTAL tel qu'il se jette (objets équipés, états et dons compris), parce que
## c'est ce total que le moteur lit.
##
## `mr` est le champ de la fiche, et `get_stat_totale("mr")` la colonne partagée qu'il forme avec
## `bonus_mr` des objets (voir FicheEntite.STATS_MODIFIEES, l'entrée « RM »). La dissimulation juste en
## dessous suit le même contrat.
func _section_mr() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_MR_TEXT_RESISTANCE_MAGIQUE"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_MR_TEXT_POURCENTAGE_CHANCES"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	# Un nom par compteur : l'atelier en a trois du même genre (RM, dissimulation, IA), et le nom est ce
	# qui permet de les retrouver — dans l'arbre du debug comme depuis un test.
	boite.name = "Mr"
	boite.value = _fiche.mr
	boite.custom_minimum_size = Vector2(120, 0)
	# La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
	# GDScript avertit quand une variable est déclarée plus bas dans le même bloc).
	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_mr()
	boite.value_changed.connect(func(valeur: float) -> void:
		_fiche.mr = int(valeur)
		note.text = _texte_mr()
	)
	ligne.add_child(boite)
	ligne.add_child(note)


## Ce que la fiche porte VRAIMENT : sa BASE (le compteur ci-dessus), puis le TOTAL tel qu'il se jette —
## objets équipés, états et dons compris. Les deux ne diffèrent que quand quelque chose s'en mêle, et
## c'est justement ce qu'on veut voir : un anneau de protection doit changer ce chiffre.
func _texte_mr() -> String:
	var total := _fiche.get_stat_totale("mr")
	if total == _fiche.mr:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_MR_TEXT_MR")
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_MR_TEXT_OBJETS_ETATS") % [
		total, GameConstants.formater_modificateur(total - _fiche.mr)
	]


## ==============================================================================
## 6. LA RÉSISTANCE AUX ÉTATS
## ==============================================================================

## La SECONDE RM, celle du bestiaire de Wizardry V (voir FicheEntite.statuts_resistance). Même contrat
## que ses deux voisines : le compteur écrit la BASE de la fiche, la note dit le TOTAL tel qu'il se
## jette (objets équipés, états et dons compris) — c'est ce total que lit
## ReglesCombat.resister_aux_statuts.
##
## Le sous-titre dit les deux gardes, et ce n'est pas décoratif : elles expliquent pourquoi un chiffre
## élevé n'arrête pas tout. Un essai qui poserait « Bénédiction » sur une fiche à 100 % verrait l'état
## s'appliquer, et ce n'est PAS un défaut.
func _section_statuts_resistance() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_STATUTS_RESISTANCE_TEXT_RESISTANCE_ETATS"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_STATUTS_RESISTANCE_TEXT_POURCENTAGE_CHANCES"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	# Un nom par compteur, comme la RM, la dissimulation et l'IA : c'est ce qui permet de le retrouver —
	# dans l'arbre du debug comme depuis un test.
	boite.name = "StatutsResistance"
	boite.value = _fiche.statuts_resistance
	boite.custom_minimum_size = Vector2(120, 0)
	# La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur.
	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_statuts_resistance()
	boite.value_changed.connect(func(valeur: float) -> void:
		_fiche.statuts_resistance = int(valeur)
		note.text = _texte_statuts_resistance()
	)
	ligne.add_child(boite)
	ligne.add_child(note)


## Ce que la fiche porte VRAIMENT : sa BASE (le compteur ci-dessus), puis le TOTAL tel qu'il se jette —
## objets équipés, états et dons compris. Les deux ne diffèrent que quand quelque chose s'en mêle, et
## c'est justement ce qu'on veut voir : un objet qui protège des états doit changer ce chiffre.
func _texte_statuts_resistance() -> String:
	var total := _fiche.get_stat_totale("statuts_resistance")
	if total == _fiche.statuts_resistance:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_STATUTS_RESISTANCE_TEXT_STATUTS_RESISTANCE")
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_MR_TEXT_OBJETS_ETATS") % [
		total, GameConstants.formater_modificateur(total - _fiche.statuts_resistance)
	]


## ==============================================================================
## 7. LA DISSIMULATION
## ==============================================================================

func _section_dissimulation() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_DISSIMULATION_TEXT_DISSIMULATION_CONCEA"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_DISSIMULATION_TEXT_POURCENTAGE_CHANCES"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	boite.name = "Dissimulation"
	boite.value = _fiche.dissimulation
	boite.custom_minimum_size = Vector2(120, 0)
	# La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
	# GDScript avertit quand une variable est déclarée plus bas dans le même bloc).
	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_dissimulation()
	boite.value_changed.connect(func(valeur: float) -> void:
		_fiche.dissimulation = int(valeur)
		note.text = _texte_dissimulation()
	)
	ligne.add_child(boite)
	ligne.add_child(note)


## Ce que la fiche porte VRAIMENT : sa BASE (le compteur ci-dessus), puis le TOTAL tel qu'il se jette
## — objets équipés, états et dons compris. Les deux ne diffèrent que quand quelque chose s'en mêle,
## et c'est justement ce qu'on veut voir : poser « Flou » doit changer ce chiffre.
func _texte_dissimulation() -> String:
	var total := _fiche.get_stat_totale("dissimulation")
	if total == _fiche.dissimulation:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_DISSIMULATION_TEXT_DISSIMULATION")
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_MR_TEXT_OBJETS_ETATS") % [
		total, GameConstants.formater_modificateur(total - _fiche.dissimulation)
	]


## ==============================================================================
## 8. LA CHANCE DE L'IA
## ==============================================================================

func _section_ia() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_IA_TEXT_INTELLIGENCE_LANCER"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_IA_TEXT_AI_BIT"))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	boite.name = "IaBit"
	boite.value = _fiche.ai_bit
	boite.custom_minimum_size = Vector2(120, 0)
	# La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
	# GDScript avertit quand une variable est déclarée plus bas dans le même bloc).
	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_ia()
	boite.value_changed.connect(func(valeur: float) -> void:
		_fiche.ai_bit = int(valeur)
		note.text = _texte_ia()
	)
	ligne.add_child(boite)
	ligne.add_child(note)


## Ce que ce pourcentage veut dire, en une phrase — c'est un réglage abstrait autrement.
func _texte_ia() -> String:
	if _fiche.ai_bit <= 0:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_IA_TEXT_CREATURE_LANCE")
	if _fiche.ai_bit >= 100:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_IA_TEXT_LANCE_CHAQUE")
	var un_sur := int(round(100.0 / float(_fiche.ai_bit)))
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_IA_TEXT_TOUR_ENVIRON") % [_fiche.ai_bit, un_sur]


## ==============================================================================
## 9. LES POIDS DE L'IA
## ==============================================================================

func _section_poids_ia() -> void:
	_titre(Traduction.texte("DEBUG_EDITEUR_SECTION_POIDS_IA_TEXT_POIDS_POUVOIRS"))
	_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_POIDS_IA_TEXT_POIDS_DIT"))
	var connues := _fiche.get_capacites_connues()
	if connues.is_empty():
		_soustitre(Traduction.texte("DEBUG_EDITEUR_SECTION_POIDS_IA_TEXT_EMPTY"))
		return
	for capacite in connues:
		if capacite == null:
			continue
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		_corps.add_child(ligne)

		var etiquette := Label.new()
		etiquette.text = capacite.nom
		etiquette.custom_minimum_size = Vector2(280, 0)
		etiquette.clip_text = true
		ligne.add_child(etiquette)

		var boite := SpinBox.new()
		boite.min_value = 0
		boite.max_value = 20
		boite.step = 1
		boite.suffix = " ×"
		boite.value = _fiche.get_poids_ia(capacite)
		boite.custom_minimum_size = Vector2(110, 0)
		ligne.add_child(boite)

		# La note et le bouton sont créés AVANT le raccordement : la lambda les relit à chaque tour
		# de compteur (et GDScript avertit quand une variable est déclarée plus bas dans le même bloc).
		var note := Label.new()
		note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
		note.custom_minimum_size = Vector2(260, 0)
		note.text = _texte_poids_ia(capacite)
		ligne.add_child(note)

		var suivre := Button.new()
		suivre.text = Traduction.texte("DEBUG_EDITEUR_SECTION_POIDS_IA_TEXT_SUIVRE_CAPACITE")
		suivre.visible = _fiche._index_du_poids(capacite) >= 0
		suivre.tooltip_text = Traduction.texte("DEBUG_EDITEUR_SECTION_POIDS_IA_TIP")
		ligne.add_child(suivre)

		boite.value_changed.connect(func(valeur: float) -> void:
			_fiche.regler_le_poids_ia(capacite, int(valeur))
			note.text = _texte_poids_ia(capacite)
			suivre.visible = true
		)
		suivre.pressed.connect(func() -> void:
			_fiche.oublier_le_poids_ia(capacite)
			# On relit la valeur RÉELLE plutôt que de la calculer : c'est la fiche qui décide.
			boite.set_value_no_signal(_fiche.get_poids_ia(capacite))
			note.text = _texte_poids_ia(capacite)
			suivre.visible = false
		)


## Le poids actuel, dit en clair : surchargé, ou celui de la capacité.
func _texte_poids_ia(capacite: FicheCapacite) -> String:
	if _fiche._index_du_poids(capacite) >= 0:
		return Traduction.texte("DEBUG_EDITEUR_TEXTE_POIDS_IA_TEXT_REGLE_ICI") % maxi(1, capacite.poids_ia)
	return Traduction.texte("DEBUG_EDITEUR_TEXTE_POIDS_IA_TEXT_POIDS_CAPACITE") % maxi(1, capacite.poids_ia)


## ==============================================================================
## 10. OUTILS D'ÉCRAN
## ==============================================================================

func _titre(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	_corps.add_child(label)


func _soustitre(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(1340, 0)
	label.add_theme_color_override("font_color", Color(0.6, 0.63, 0.7))
	_corps.add_child(label)


## Le libellé d'un objet dans une liste : son nom, puis ce qu'il DONNE (le résumé de l'objet, celui
## que la fiche, le sac et la boutique affichent — un seul calcul, une seule vérité). Coupé court :
## une liste déroulante n'est pas une fiche.
func _libelle_objet(objet: FicheItem) -> String:
	var bonus := objet.get_bonus_texte().strip_edges()
	if bonus.is_empty():
		return objet.get_nom_affiche()
	return "%s   (%s)" % [objet.get_nom_affiche(), bonus.substr(0, 60)]


## L'aperçu d'un objet équipé, à droite de la liste : ce qu'il APPORTERAIT sur cet emplacement
## (l'aperçu de la fiche, celui de la popup de personnage — un seul calcul, une seule vérité).
func _resume(objet: FicheItem) -> String:
	var lignes := PackedStringArray()
	for entree in _fiche.get_apercu_equipement(objet):
		lignes.append(str(entree.get("texte", "")))
	return " · ".join(lignes)


func _selectionner_valeur(liste: OptionButton, valeur: int) -> void:
	for i in range(liste.item_count):
		if int(liste.get_item_metadata(i)) == valeur:
			liste.selected = i
			return


func _dire(message: String, reussi: bool) -> void:
	if message.is_empty():
		return
	_etat.text = message
	_etat.add_theme_color_override(
		"font_color", Color(0.62, 0.86, 0.62) if reussi else Color(0.95, 0.62, 0.55)
	)
