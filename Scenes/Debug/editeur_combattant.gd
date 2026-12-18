class_name EditeurCombattant
extends PanelContainer

## ==============================================================================
## L'ATELIER D'UN COMBATTANT (l'arène de mise au point)
## ==============================================================================
##
## Préparer un essai sans écrire un `.tres` : c'est tout l'objet de cet écran. Il sert à DEUX choses :
## l'ARÈNE, qui en garde un modèle par emplacement, et — depuis le menu debug en jeu (F10, voir
## menu_debug.gd) — la VRAIE fiche d'un personnage de la partie, pour ce qu'aucun écran de jeu ne règle.
## Sept choses s'y règlent :
##
##   • L'ÉQUIPEMENT, emplacement par emplacement : la liste ne propose que les objets de CE type
##     (`FicheItem.emplacement`), plus l'entrée « — vide — » qui déséquipe. Les règles de la FICHE
##     s'appliquent — une arme à deux mains libère les deux mains, un objet maudit refuse de partir,
##     une restriction de classe est refusée — car un essai qui contournerait les règles ne dirait
##     plus la vérité de la partie.
##   • L'INVENTAIRE : un objet qu'on ne peut PAS équiper (une potion, une clé) s'y glisse et peut en
##     sortir. Le sac reste ce qu'il est : le même objet que les règles y mettent.
##   • LES CAPACITÉS, prises au catalogue, avec le COÛT et les USAGES du PORTEUR (voir
##     FicheEntite.cout_capacites et usages_max_capacites — « la capacité donne le défaut, la fiche
##     a le dernier mot »). C'est ainsi qu'un pouvoir partagé se règle en 3/jour sur UN monstre.
##   • LES ÉTATS, posés par le chemin d'une vraie partie (FicheEntite.appliquer_statut) : l'immunité
##     d'une race ou d'un don est donc respectée. C'est par là qu'on essaye « Flou » ou
##     « Dissimulation », les deux états qui donnent de la dissimulation.
##   • LA RÉSISTANCE MAGIQUE : le pendant DÉFENSIF de la dissimulation, et réglée au même endroit
##     qu'elle (demande de l'auteur). Le compteur règle la BASE de la fiche ; le total (objets, états,
##     dons) s'affiche à côté, parce que c'est lui qui se jette (ReglesCombat.resister_par_rm).
##   • LA RÉSISTANCE AUX ÉTATS : la SECONDE RM, celle des sorts qui infligent un état (voir
##     FicheEntite.statuts_resistance). Même contrat, même endroit, juste après la RM — c'est l'ordre
##     des champs de la fiche (ReglesCombat.resister_aux_statuts).
##   • LA DISSIMULATION : le pendant offensif de la RM (voir ReglesCombat.dissimule). Le compteur
##     règle la BASE de la fiche ; le total (objets et états compris) s'affiche à côté, parce que
##     c'est lui qui se jette.
##
## ⚠️ On travaille sur la fiche QU'ON NOUS DONNE : l'arène garde un modèle par emplacement, et cet
## écran ne charge ni n'écrit aucun fichier de ressource. C'est ce qui permet de préparer un essai,
## de le jouer, et de le rejouer tel quel.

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
## ⭐⭐⭐ LA MÉMOIRE DES CHOIX DES LISTES (demande de l'auteur, 7 déc. 2026 : « quand je clique sur ajouter
## ou Ajouter au sac, pour un objet ou une capacité, c'est possible de garder mes choix précédents dans
## les menus déroulants ? […] dès que j'ajoute une capacité ou un objet le menu se réinitialise, du coup
## je dois de nouveau défiler et chercher dans la liste »).
##
## ⚠️ L'ATELIER SE REBÂTIT EN ENTIER à chaque geste (voir _rafraichir) : c'est ce qui garde l'écran juste,
## mais chaque liste repartait à sa première entrée. On retient donc ce qui était choisi, et on le remet
## en place au rebâtissage. La mémoire vit tant que la fenêtre est ouverte — elle s'oublie à l'ouverture
## suivante (voir ouvrir), ce que l'auteur demande.
##
## ⭐ Les clés nomment chaque liste : c'est par elles qu'une valeur se retrouve.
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


## Remet une liste là où elle était. ⚠️ Sur une liste DÉJÀ REMPLIE : un rang hors de ses bornes (le
## catalogue a bougé, le filtre a changé) est ramené dedans plutôt que de planter.
## ⚠️ `select()` n'émet pas `item_selected` : la mémoire ne se nourrit pas de ce qu'elle replace.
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
	fermer.text = "Fermer"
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
	_entete.text = titre if not titre.is_empty() else "Atelier — %s" % _fiche.nom
	# ⭐ La mémoire des listes est celle de CETTE ouverture (voir _choix_gardes) : on arrive sur un autre
	# personnage, on repart de ses propres listes.
	_choix_gardes.clear()
	_etat.text = ""
	_charger_les_catalogues()
	_rafraichir()
	show()


## Le catalogue se charge À L'OUVERTURE, et pas une fois pour toutes : un objet qu'on vient
## d'écrire doit être là au prochain essai, sans relancer le jeu.
##
## ⚠️ Filtré par le SYSTÈME de la fiche, et par le CHEMIN (voir GameConstants.systeme_du_chemin) :
## un objet du classeur n'a rien à faire dans un essai en d20. Un fichier au chemin MUET est montré
## à tout le monde — c'est la règle de l'arène pour ses monstres : un outil ne cache jamais ce qu'on
## vient d'écrire.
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


## ⭐⭐ LES POINTS DE VIE (demande de l'auteur : « réglage des hp/hp_max dans l'atelier de personnage »).
## L'atelier ne les réglait pas : il fallait ouvrir le .tres pour les changer.
## Le MAXIMUM d'abord — c'est lui qui donne la mesure — puis l'ACTUEL, borné par le maximum.
func _section_points_de_vie() -> void:
	_titre("POINTS DE VIE — le maximum, et ce qu'il en reste")
	_soustitre("Le maximum d'abord : c'est lui qui borne l'actuel. Un personnage à 0 PV est à TERRE, et "
		+ "cela ne se répare pas en remontant un chiffre : le repos ne soigne ni les états ni la mort.")
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette_max := Label.new()
	etiquette_max.text = "PV max"
	ligne.add_child(etiquette_max)
	var boite_max := SpinBox.new()
	# ⚠️ UN NOM PAR COMPTEUR, comme la RM et la dissimulation : c'est ce qui permet de les retrouver dans un
	# test, qui tourne alors le VRAI contrôle au lieu de recopier ce que le code est censé faire.
	boite_max.name = "PvMax"
	boite_max.min_value = 1
	boite_max.max_value = 999999999999
	# ⭐⭐⭐ CE CONTRÔLE PARLE DU TOTAL, PAS DE LA BASE (règle de l'auteur, 9 déc. 2026 : le champ `pv_max`
	# porte la somme des dés, et la Constitution s'ajoute à la lecture). On montre donc ce que le JEU
	# montre (get_pv_max_totale), et on écrit la base correspondante — pour une créature sans classe la
	# part de Constitution vaut zéro, et rien ne change.
	boite_max.value = _fiche.get_pv_max_totale()
	boite_max.custom_minimum_size = Vector2(110, 0)
	ligne.add_child(boite_max)

	var etiquette := Label.new()
	etiquette.text = "      PV"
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
		# ⚠️⚠️ ON ÉCRIT LA BASE, PAS CE QU'ON A TAPÉ : le nombre de la boîte est le TOTAL voulu, et la
		# Constitution (niveau × modificateur) s'y ajoutera à la lecture — la retirer ici est ce qui fait
		# que le total affiché juste à côté est bien celui qu'on vient de demander.
		_fiche.pv_max = maxi(1, int(valeur) - _fiche.get_pv_de_constitution())
		# ⚠️ LE MAXIMUM BORNE L'ACTUEL : on ne laisse pas une fiche porter plus de PV que son maximum.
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
	return "PV %d / %d%s" % [
		_fiche.pv_actuels,
		_fiche.get_pv_max_totale(),
		"   —   À TERRE" if _fiche.pv_actuels <= 0 else "",
	]


## ==============================================================================
## 0 bis. LE NIVEAU
## ==============================================================================

## ⭐⭐ RÉGLER LE NIVEAU D'UN PERSONNAGE (demande de l'auteur, 7 déc. 2026 : « ça ne sert pas dans l'arène
## vu qu'on peut déjà le faire nativement, mais EN JEU quand on debug on ne peut pas le faire »). Le menu
## F10 ouvre cet atelier sur la VRAIE fiche (voir menu_debug.gd) : c'est donc ici, et nulle part ailleurs,
## qu'un personnage de la partie se met au niveau voulu sans passer par le centre d'entraînement.
##
## C'est `FicheEntite.passer_au_niveau` qui travaille — la MÊME règle que l'arène et que la partie : les
## tables de la classe, la croissance, les réserves, les capacités apprises et le plafond de la classe (ou
## de la race) jouent exactement comme en jeu. L'arène a par ailleurs son propre sélecteur par emplacement
## (voir combat_debug._selecteur_de_niveau) ; celui-ci sert la fiche qu'on a sous la main.
##
## ⚠️ ÇA NE DESCEND JAMAIS : le moteur ne sait pas défaire une montée — un PV gagné, une caractéristique
## montée, une capacité apprise ne se reprennent pas. Demander plus bas laisse donc le niveau où il est, et
## le compteur revient tout seul à sa place au rebâtissage. (L'arène, elle, sait redescendre : elle repart
## d'un MODÈLE neuf — voir combat_debug._rejouer_la_preparation.)
func _section_niveau() -> void:
	_titre("NIVEAU — régler le niveau du personnage")
	_soustitre("Le niveau fait travailler la règle de la partie : tables de la classe, caractéristiques, "
		+ "réserves et capacités apprises. Il ne redescend pas — une montée ne se défait pas.")

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = "Niveau"
	ligne.add_child(etiquette)

	var boite := SpinBox.new()
	# ⚠️ UN NOM PAR COMPTEUR, comme les PV, la RM et la dissimulation : c'est ce qui permet de le retrouver
	# dans un test, qui tourne alors le VRAI contrôle au lieu de recopier ce que le code est censé faire.
	boite.name = "Niveau"
	boite.min_value = 1
	boite.max_value = GameConstants.MAX_LEVEL
	boite.value = _fiche.level
	boite.custom_minimum_size = Vector2(110, 0)
	boite.tooltip_text = "Niveau visé : la fiche y monte (jamais vers le bas)"
	ligne.add_child(boite)

	var note := Label.new()
	note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	note.text = _texte_du_niveau()
	_corps.add_child(note)

	boite.value_changed.connect(func(valeur: float) -> void: _mettre_au_niveau(int(valeur)))


## OÙ L'ON EST, et pourquoi ça n'a pas bougé : c'est ce qui évite de croire à un compteur cassé quand la
## classe refuse de monter — son plafond, ou celui de la race.
func _texte_du_niveau() -> String:
	return "Niveau %d%s" % [
		_fiche.level,
		"   —   PLAFOND DE LA CLASSE ATTEINT" if _fiche.plafond_atteint() else "",
	]


## Le geste : on demande le niveau, et `passer_au_niveau` fait le reste — la même règle que l'arène.
## ⚠️ Après une montée on REBÂTIT tout : les caractéristiques, les PV maximum et les réserves de la fiche
## ont changé, et l'écran doit le montrer.
##
## ⭐⭐⭐ CE QU'UNE MONTÉE FAIT AUX PV COURANTS (précisé le 17 déc. 2026) : la fiche les fait suivre du gain (le dé
## de vie, la part de Constitution du niveau et le bonus de race — voir augmenter_niveau), donc un combattant
## PLEIN le reste. ⚠️ Un combattant qu'on a volontairement blessé, lui, reste blessé : on ne le soigne pas au
## passage, et la boîte « PV » reste son seul juge.
func _mettre_au_niveau(niveau_vise: int) -> void:
	if _fiche == null:
		return
	var avant := _fiche.level
	if niveau_vise > avant:
		var etait_pleine := _fiche.pv_actuels >= _fiche.get_pv_max_totale()
		_fiche.passer_au_niveau(niveau_vise)
		if etait_pleine:
			# ⭐⭐⭐ LE GESTE DE L'ARRIVÉE, POUR LA MÊME RAISON QUE DANS LES CARACTÉRISTIQUES : le gain de la montée
			# suit le dé et la Constitution, mais un maximum qui grandit autrement (un bonus de race relu, une table
			# retouchée) laisserait la fiche à « 23 / 32 ». Un plein le reste (voir FicheEntite.arriver_plein).
			_fiche.arriver_plein()
		_etat.text = "%s : niveau %d → %d." % [_fiche.nom, avant, _fiche.level]
	else:
		_etat.text = "%s reste au niveau %d — une montée ne se défait pas." % [_fiche.nom, avant]
	_rafraichir()


## ==============================================================================
## 0. LES CARACTÉRISTIQUES
## ==============================================================================

## ⭐⭐⭐ RÉGLER LES SIX CARACTÉRISTIQUES DE BASE : c'est le geste qui manquait à l'atelier — on pouvait
## tout changer SAUF ce qui décide de tout le reste.
##
## ⚠️ C'est bien la BASE qu'on écrit (voir FicheEntite._ajouter_stat_base), jamais un total : la
## mécanique des modificateurs doit rester lisible, sinon l'essai ne dirait plus la vérité de la partie
## — la même règle que pour l'équipement, plus bas. Le modificateur se lit sous chaque valeur, et le
## TOTAL (race, classe, objets, états) quand il s'en écarte : c'est cet écart qui apprend quelque chose.
func _section_caracteristiques() -> void:
	_titre("CARACTÉRISTIQUES — la BASE, celle que la race et la classe modifient")
	_soustitre("Les « − » et « + » écrivent la base de la fiche, un cran à la fois. Le total — objets, "
		+ "états et dons compris — s'affiche à côté quand il diffère : c'est LUI qui se jette.")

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
		moins.tooltip_text = "Un cran de moins"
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
		plus.tooltip_text = "Un cran de plus"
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


## ⭐ UN CRAN, ET ON REGARDE LA FICHE : c'est elle qui écrit (`_ajouter_stat_base`), l'atelier ne pose
## jamais une valeur à la main — sinon il contournerait ce que la fiche fait ensuite de ses
## caractéristiques (réserves dérivées, plafonds, sauvegardes).
##
## ⭐⭐⭐ MAIS UNE CARACTÉRISTIQUE QUI MONTE PEUT AGRANDIR LE MAXIMUM DES PV : la Constitution compte une fois par
## niveau (voir get_pv_de_constitution). 17 déc. 2026, l'auteur a signalé qu'un combattant réglé n'était alors plus
## au maximum. On note donc ce qu'il valait AVANT, et un combattant PLEIN le reste.
##
## ⚠️⚠️ CE QUI N'EST PAS UNE ERREUR, ET QU'IL NE FAUT PAS « RÉPARER » : un blessé VOLONTAIRE — la boîte « PV »
## juste au-dessus sert à ça — n'est jamais remonté par ce geste. Soigner ce que l'ont vient de blesser serait
## exactement l'inverse de ce que l'atelier promet.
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
	_titre("ÉQUIPEMENT — un objet par emplacement")
	_soustitre("Seuls les objets de CE type sont proposés, plus « — vide — » qui déséquipe. Les règles "
		+ "de la fiche s'appliquent : une arme à deux mains libère les deux mains, un objet maudit "
		+ "refuse de partir.")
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
		liste.add_item("— vide —")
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
## ⚠️ La main DROITE accepte aussi les armes à DEUX MAINS : c'est là que `equiper_item` les range
## (« DEUX_MAINS » n'est pas un emplacement de la fiche, c'est une FAÇON de tenir une arme), et sans
## cette ligne elles seraient introuvables.
func _objets_du_slot(slot: Variant) -> Array[FicheItem]:
	var proposes: Array[FicheItem] = []
	# ⭐ LA RÈGLE EST SUR L'OBJET (FicheItem.peut_aller_dans) : elle seule sait qu'une arme à une main
	# se porte AUSSI à la gauche — deux armes à une main se portent ensemble — et qu'une arme à deux
	# mains se range dans la droite. Un rangement figé par emplacement, comme avant, ne pouvait pas le
	# dire : la main gauche ne proposait donc que des boucliers.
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
		# ⭐ L'EMPLACEMENT EST DEMANDÉ : l'atelier montre une ligne par emplacement, donc c'est LUI qui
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
	_titre("INVENTAIRE — les objets qu'on ne peut pas équiper (potions, clés…)")
	_soustitre("Un objet ÉQUIPABLE peut aussi aller au sac — c'est même ainsi qu'un objet maudit "
		+ "attend d'être porté : le filtre ne l'interdit pas, il ne le montre pas d'abord.")

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var filtre := OptionButton.new()
	filtre.custom_minimum_size = Vector2(240, 26)
	filtre.add_item("Objets divers")
	filtre.add_item("Tout le catalogue")
	ligne.add_child(filtre)
	# ⭐⭐ LE FILTRE SE SOUVIENT, ET SE PLACE AVANT DE REMPLIR : c'est lui qui décide ce que la liste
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
	ajouter.text = "Ajouter au sac"
	ajouter.focus_mode = Control.FOCUS_NONE
	ajouter.pressed.connect(_sur_ajout_au_sac.bind(liste))
	ligne.add_child(ajouter)

	var ligne_du_sac := HBoxContainer.new()
	ligne_du_sac.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_du_sac)
	var etiquette := Label.new()
	etiquette.text = "Sac (%d)" % _fiche.inventaire.size()
	etiquette.custom_minimum_size = Vector2(120, 0)
	ligne_du_sac.add_child(etiquette)
	var sac := OptionButton.new()
	sac.custom_minimum_size = Vector2(520, 26)
	sac.clip_text = true
	ligne_du_sac.add_child(sac)
	if _fiche.inventaire.is_empty():
		sac.add_item("— vide —")
	else:
		for objet in _fiche.inventaire:
			sac.add_item(_libelle_objet(objet))
	var retirer := Button.new()
	retirer.text = "Retirer du sac"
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
		liste.add_item("— rien dans le catalogue —")


func _sur_ajout_au_sac(liste: OptionButton) -> void:
	var objet := _objet_choisi(liste)
	if objet == null:
		return
	_fiche.inventaire.append(objet)
	_dire("%s va au sac de %s." % [objet.get_nom_affiche(), _fiche.nom], true)
	_rafraichir()


func _sur_retrait_du_sac(sac: OptionButton) -> void:
	if sac.selected < 0 or sac.selected >= _fiche.inventaire.size():
		return
	var objet: FicheItem = _fiche.inventaire[sac.selected]
	_fiche.inventaire.remove_at(sac.selected)
	_dire("%s sort du sac de %s." % [objet.get_nom_affiche(), _fiche.nom], true)
	_rafraichir()


## ==============================================================================
## 3. LES CAPACITÉS
## ==============================================================================

func _section_capacites() -> void:
	_titre("CAPACITÉS — le catalogue, puis le coût et les usages DE CE PORTEUR")
	_soustitre("Le coût et les usages s'écrivent sur la FICHE, jamais sur la capacité : le même "
		+ "pouvoir peut donc être « à volonté » pour l'un et « 1 par jour » pour l'autre.")

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = "Capacité"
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
		liste.add_item("— rien dans le catalogue —")
	# ⭐⭐ LA CAPACITÉ SE SOUVIENT (voir _choix_gardes) : après un ajout, l'atelier se rebâtit et la liste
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
			# ⭐ Le coût proposé devient AUSSI mon choix (voir _choix_gardes) : c'est le couple
			# capacité + coût qu'on veut retrouver, pas seulement la capacité.
			_choix_gardes[CLE_COUT_CAPACITE] = cout.selected
	)
	if _capacites.size() > 0:
		_selectionner_valeur(cout, int(_capacites[0].cost))
	# ⚠️ APRÈS le coût proposé par le catalogue : c'est le choix de l'auteur qui doit gagner au retour.
	_rendre_le_choix(cout, CLE_COUT_CAPACITE)
	_garder_au_changement(cout, CLE_COUT_CAPACITE)

	var usages := SpinBox.new()
	usages.min_value = 1
	usages.max_value = 20
	usages.value = 3
	usages.custom_minimum_size = Vector2(80, 0)
	usages.tooltip_text = "Usages par rencontre ou par jour — le nombre écrit sur la fiche"
	ligne.add_child(usages)
	_rendre_la_valeur(usages, CLE_USAGES_CAPACITE)
	_garder_la_valeur(usages, CLE_USAGES_CAPACITE)

	var ajouter := Button.new()
	ajouter.text = "Ajouter"
	ajouter.focus_mode = Control.FOCUS_NONE
	ajouter.pressed.connect(_sur_ajout_de_capacite.bind(liste, cout, usages))
	ligne.add_child(ajouter)

	# Ce que la fiche sait DÉJÀ : le coût affiché est le coût EFFECTIF (la surcharge du porteur si
	# elle existe, celui de la capacité sinon) — c'est le seul chiffre vrai.
	var ligne_des_connues := HBoxContainer.new()
	ligne_des_connues.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_des_connues)
	var etiquette_connues := Label.new()
	etiquette_connues.text = "Connues"
	etiquette_connues.custom_minimum_size = Vector2(120, 0)
	ligne_des_connues.add_child(etiquette_connues)
	var connues := OptionButton.new()
	connues.custom_minimum_size = Vector2(430, 26)
	connues.clip_text = true
	ligne_des_connues.add_child(connues)
	var liste_connues := _fiche.get_capacites_connues()
	if liste_connues.is_empty():
		connues.add_item("— aucune —")
	else:
		for capacite in liste_connues:
			connues.add_item("%s  [%s]" % [capacite.nom, _fiche.get_cout_texte(capacite)])
	var oter := Button.new()
	oter.text = "Retirer de la fiche"
	oter.focus_mode = Control.FOCUS_NONE
	oter.pressed.connect(_sur_retrait_de_capacite.bind(connues, liste_connues))
	ligne_des_connues.add_child(oter)


## Le libellé d'une capacité dans la liste du catalogue : son nom, et de quel genre elle est — un
## pouvoir du classeur et un sort de 5e ne se rangent pas au même endroit, et l'atelier les montre
## dans la même liste.
func _libelle_capacite(capacite: FicheCapacite) -> String:
	var genre: String = capacite.categorie if not capacite.categorie.is_empty() else "Capacité"
	# ⭐ Un RITUEL ne se lance pas dans un combat (voir FicheCapacite.rituel) : la liste le dit, sinon
	# l'atelier laisserait chercher pourquoi il n'apparaît pas au combat.
	if capacite.rituel:
		genre += ", rituel"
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
## ⚠️ C'est l'IDENTIFIANT qu'il faut interroger, jamais la référence : le catalogue est dupliqué à l'ajout
## (voir `_sur_ajout_de_capacite`), donc deux clics donnent deux objets distincts pour un seul pouvoir.
func _connait_deja(identifiant: String) -> bool:
	if identifiant.is_empty() or _fiche == null:
		return false
	for capacite in _fiche.capacites_innées:
		if capacite != null and capacite.get_identifiant() == identifiant:
			return true
	return false


## ⭐ POSER UNE CAPACITÉ SUR LA FICHE : la capacité elle-même, puis le COÛT et les USAGES qui valent
## pour CE PORTEUR. C'est la surcharge que FicheEntite lit avant celle de la capacité (voir
## get_cout_effectif et _get_usages_max) : le catalogue n'est jamais modifié, donc un pouvoir
## partagé reste intact pour tous les autres.
##
## ⚠️ Les usages ne s'écrivent QUE pour une réserve limitée (par rencontre, par jour, recharge) :
## « à volonté » n'en a aucun, et poser un nombre dessus ne voudrait rien dire.
func _sur_ajout_de_capacite(liste: OptionButton, cout: OptionButton, usages: SpinBox) -> void:
	var capacite := _capacite_choisie(liste)
	if capacite == null:
		_dire("Aucune capacité choisie.", false)
		return
	var valeur: GameConstants.AbilityCost = int(
		cout.get_item_metadata(cout.selected)
	) as GameConstants.AbilityCost
	var identifiant := capacite.get_identifiant()
	# ⚠️⚠️ ON REGARDE L'IDENTIFIANT, PAS L'OBJET (17 déc. 2026 — retour de l'auteur : « sur la fiche du
	# monstre les pouvoirs dans sa liste apparaissent 2 fois »). Le catalogue est chargé puis DUPLIQUÉ (voir
	# la note du dessus : c'est ce qui garde l'original intact pour les autres porteurs), si bien que deux
	# clics sur la même capacité ajoutaient DEUX objets au même identifiant : `has()` ne les distinguait pas,
	# et la fiche montrait deux fois le pouvoir — qu'elle jouait alors deux fois.
	if not _connait_deja(identifiant):
		_fiche.capacites_innées.append(capacite)
	_fiche.cout_capacites[identifiant] = valeur
	if valeur in [
			GameConstants.AbilityCost.ENCOUNTER, GameConstants.AbilityCost.DAILY,
			GameConstants.AbilityCost.RECHARGE,
	]:
		_fiche.usages_max_capacites[identifiant] = int(usages.value)
	_dire("%s sait %s — %s%s." % [
		_fiche.nom, capacite.nom, GameConstants.get_nom_cout(valeur),
		" x%d" % int(usages.value) if _fiche.usages_max_capacites.has(identifiant) else "",
	], true)
	_rafraichir()


## Retirer une capacité de la fiche efface AUSSI ses surcharges : c'est le seul retour en arrière
## possible, et le laisser derrière soi ferait réapparaître un coût à la prochaine pose.
##
## ⚠️ Une capacité qui ne vient PAS de `capacites_innées` (un don de classe, un sort de grimoire, un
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
		_dire("%s ne sait plus %s." % [_fiche.nom, capacite.nom], true)
	else:
		_dire(("%s porte %s par un autre chemin (classe, don, objet) : l'atelier n'y touche pas."
			% [_fiche.nom, capacite.nom]), false)
	_rafraichir()


## ==============================================================================
## 4. LES ÉTATS
## ==============================================================================

## On pose un état par le MÊME chemin qu'une partie (FicheEntite.appliquer_statut) : l'immunité
## d'une race ou d'un don s'applique donc ici aussi, et le message le dit au lieu de laisser croire
## que l'état a pris.
func _section_etats() -> void:
	_titre("ÉTATS — ce que la fiche subit, ou dont elle profite")
	_soustitre("Les états du catalogue, posés comme dans une partie : « Flou » donne 20 % de "
		+ "dissimulation, « Dissimulation » 50 %. Deux renforts sur la même valeur ne se cumulent "
		+ "pas — c'est le meilleur qui compte.")

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)

	var etiquette := Label.new()
	etiquette.text = "Catalogue"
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
		liste.add_item("— rien dans le catalogue —")

	# ⭐⭐⭐ LE NIVEAU DE L'ÉTAT POSÉ (18 déc. 2026 — demande de l'auteur : « on peut mettre un statut, mais pas
	# régler un niveau pour les statuts cumulables »). Un état CUMULABLE vit en PLUSIEURS exemplaires, chacun
	# avec SON niveau (voir FicheEntite.appliquer_statut, qui le prend en paramètre) : on pose donc ici le
	# nombre qu'on veut — trois poisons de niveaux différents vivent ensemble.
	## ⚠️ 0 = AUCUN niveau, et c'est le cas de TOUT ce qui existe : un état qui ne s'en sert pas ne change pas
	# d'un pouce, et son résumé ne mentionne rien.
	var etiquette_niveau := Label.new()
	etiquette_niveau.text = "Niv"
	ligne.add_child(etiquette_niveau)
	var niveau := SpinBox.new()
	niveau.name = "NiveauEtat"
	niveau.min_value = 0
	# ⚠️ Le même plafond que partout ailleurs (MAX_LEVEL) : on n'invente pas une borne pour les états.
	niveau.max_value = GameConstants.MAX_LEVEL
	niveau.value = 0
	niveau.custom_minimum_size = Vector2(70, 0)
	niveau.tooltip_text = "Niveau de l'état posé — 0 = aucun (les états qui ne s'en servent pas l'ignorent)"
	ligne.add_child(niveau)

	var poser := Button.new()
	poser.text = "Poser"
	poser.focus_mode = Control.FOCUS_NONE
	poser.pressed.connect(_sur_pose_d_etat.bind(liste, niveau))
	ligne.add_child(poser)

	var ligne_des_actifs := HBoxContainer.new()
	ligne_des_actifs.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne_des_actifs)
	var actifs := _fiche.get_statuts_actifs()
	var etiquette_actifs := Label.new()
	etiquette_actifs.text = "En cours (%d)" % actifs.size()
	etiquette_actifs.custom_minimum_size = Vector2(120, 0)
	ligne_des_actifs.add_child(etiquette_actifs)
	var liste_des_actifs := OptionButton.new()
	liste_des_actifs.custom_minimum_size = Vector2(520, 26)
	liste_des_actifs.clip_text = true
	ligne_des_actifs.add_child(liste_des_actifs)
	if actifs.is_empty():
		liste_des_actifs.add_item("— aucun —")
	else:
		for id in actifs:
			# ⭐ LE NIVEAU DE L'ÉTAT, QUAND IL EN A UN (18 déc. 2026) : un état CUMULABLE vit en plusieurs
			# exemplaires, chacun avec le sien — c'est le PLUS HAUT qui se lit ici. Les états qui ne s'en
			# servent pas n'affichent rien, exactement comme la pastille d'une fiche en combat.
			var cran := 0
			for entree in _fiche.etats_actifs:
				if str(entree.get("statut", "")) == id:
					cran = maxi(cran, int(entree.get("niveau", 0)))
			liste_des_actifs.add_item(
				Statuts.get_nom(id) if cran <= 0 else "%s (niveau %d)" % [Statuts.get_nom(id), cran]
			)
	var oter := Button.new()
	oter.text = "Retirer"
	oter.focus_mode = Control.FOCUS_NONE
	oter.pressed.connect(_sur_retrait_d_etat.bind(liste_des_actifs, actifs))
	ligne_des_actifs.add_child(oter)


## Le libellé d'un état dans la liste : son nom, son sigle (celui des pastilles de la carte de
## héros) et ce qu'il FAIT. C'est le résumé du catalogue, le même que dans le codex.
func _libelle_etat(statut: Statut) -> String:
	return "%s  [%s]  %s" % [statut.nom, statut.sigle, statut.get_resume()]


## ⚠️ Le message vient de la FICHE (appliquer_statut) : une immunité rend « insensible à … », et
## c'est elle qui a raison — l'atelier ne force jamais rien. Le verdict se lit sur la fiche, pas sur
## les phrases.
func _sur_pose_d_etat(liste: OptionButton, niveau: SpinBox = null) -> void:
	if liste.item_count == 0:
		return
	var id := str(liste.get_item_metadata(liste.selected))
	if id.is_empty():
		return
	var phrase := ""
	# ⚠️ Le niveau vient du contrôle de la ligne (voir _section_etats), et la FICHE reste seule juge : elle
	# l'ignore pour un état qui ne sait pas s'en servir, exactement comme elle ignore une immunité.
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
	_dire("%s n'a plus « %s »." % [_fiche.nom, Statuts.get_nom(id)], true)
	_rafraichir()


## ==============================================================================
## 5. LA RÉSISTANCE MAGIQUE
## ==============================================================================

## Demande de l'auteur : « peux-tu ajouter au même endroit que la dissimulation le réglage de la MR ? »
## C'est en effet le même genre de valeur — un POURCENTAGE — et donc le même genre d'outil : le compteur
## règle la BASE de la fiche, la note dit le TOTAL tel qu'il se jette (objets équipés, états et dons
## compris), parce que c'est ce total que le moteur lit.
##
## ⚠️ Rien n'est inventé ici : `mr` est le champ de la fiche, et `get_stat_totale("mr")` la colonne
## partagée qu'il forme avec `bonus_mr` des objets (voir FicheEntite.STATS_MODIFIEES, l'entrée
## « RM »). La dissimulation juste en dessous suit exactement le même contrat.
func _section_mr() -> void:
	_titre("RÉSISTANCE MAGIQUE — la RM, pendant DÉFENSIF de la dissimulation")
	_soustitre("Un pourcentage de chances de RÉSISTER ENTIÈREMENT à un pouvoir, avant même qu'il "
		+ "parte : sur un d100, une cible qui fait moins que sa RM n'est pas touchée du tout (les "
		+ "autres cibles du groupe, elles, le sont). Cela ne vaut que pour les capacités qui le "
		+ "demandent (boule de feu, souffle) : un soin n'en subit rien. En d20, un SORT passe en plus "
		+ "le concours de la résistance aux sorts, où le niveau et la pénétration de l'attaquant "
		+ "affrontent cette même RM.")
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	# ⚠️ UN NOM PAR COMPTEUR : l'atelier en a trois du même genre (RM, dissimulation, IA), et le nom est
	# ce qui permet de les retrouver — dans l'arbre du debug comme dans un test, qui tourne alors le
	# VRAI contrôle au lieu de recopier ce que le code est censé faire.
	boite.name = "Mr"
	boite.value = _fiche.mr
	boite.custom_minimum_size = Vector2(120, 0)
	# ⚠️ La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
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
		return "0 = ne résiste jamais. 25 = un pouvoir sur quatre n'atteint même pas la cible."
	return "Avec les objets et les états : %d %% (%s) — c'est ce total qui se jette." % [
		total, GameConstants.formater_modificateur(total - _fiche.mr)
	]


## ==============================================================================
## 6. LA RÉSISTANCE AUX ÉTATS
## ==============================================================================

## ⭐⭐⭐ LA SECONDE RM, celle du bestiaire de Wizardry V (voir FicheEntite.statuts_resistance). Le contrat
## est exactement celui des deux voisines : le compteur écrit la BASE de la fiche, la note dit le TOTAL
## tel qu'il se jette (objets équipés, états et dons compris) — parce que c'est ce total que lit
## ReglesCombat.resister_aux_statuts.
##
## ⚠️ LE SOUS-TITRE DIT LES DEUX GARDES, et ce n'est pas décoratif : elles expliquent pourquoi un
## chiffre élevé n'arrête pas tout. Un essai qui poserait « Bénédiction » sur une fiche à 100 % verrait
## l'état s'appliquer, et ce n'est PAS un défaut.
func _section_statuts_resistance() -> void:
	_titre("RÉSISTANCE AUX ÉTATS — la seconde RM : les sorts qui infligent un état")
	_soustitre("Un pourcentage de chances de RÉSISTER ENTIÈREMENT à un état SUBI — le sommeil, la "
		+ "pétrification, la mort subite, un drain. C'est le second chiffre du « MagicResist% » du "
		+ "bestiaire de Wizardry, celui qui ne sert JAMAIS aux sorts qui frappent (ceux-là se jouent "
		+ "sur la RM du dessus). Deux gardes : un état FAVORABLE ne se résiste jamais — c'est le "
		+ "catalogue qui le dit, et une bénédiction alliée passe donc toujours —, et un état que la "
		+ "créature se pose elle-même non plus (celui d'un objet porté, sa mort, l'intrigue que son "
		+ "patron lui repose).")
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	_corps.add_child(ligne)
	var boite := SpinBox.new()
	boite.min_value = 0
	boite.max_value = 100
	boite.step = 5
	boite.suffix = " %"
	# ⚠️ UN NOM PAR COMPTEUR, comme la RM, la dissimulation et l'IA : c'est ce qui permet de le
	# retrouver — dans l'arbre du debug comme dans un test, qui tourne alors le VRAI contrôle au lieu
	# de recopier ce que le code est censé faire.
	boite.name = "StatutsResistance"
	boite.value = _fiche.statuts_resistance
	boite.custom_minimum_size = Vector2(120, 0)
	# ⚠️ La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur.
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
		return "0 = n'esquive aucun état. 50 = un état sur deux n'atteint pas la cible."
	return "Avec les objets et les états : %d %% (%s) — c'est ce total qui se jette." % [
		total, GameConstants.formater_modificateur(total - _fiche.statuts_resistance)
	]


## ==============================================================================
## 7. LA DISSIMULATION
## ==============================================================================

func _section_dissimulation() -> void:
	_titre("DISSIMULATION — le « concealment », pendant offensif de la RM")
	_soustitre("Un pourcentage de chances qu'une attaque QUI FAIT UN JET DE TOUCHE rate "
		+ "automatiquement, sans que le dé soit lancé. Une capacité sans jet d'attaque (boule de "
		+ "feu, souffle) n'en subit rien ; en d100, ni un soin ni un renfort.")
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
	# ⚠️ La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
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
		return "0 = jamais dissimulé. 50 = une attaque sur deux passe à côté."
	return "Avec les objets et les états : %d %% (%s) — c'est ce total qui se jette." % [
		total, GameConstants.formater_modificateur(total - _fiche.dissimulation)
	]


## ==============================================================================
## 8. LA CHANCE DE L'IA
## ==============================================================================

func _section_ia() -> void:
	_titre("INTELLIGENCE — lancer un pouvoir ou frapper ?")
	_soustitre("Le « AI-bit » du classeur. À chaque tour, un d100 : sous ce nombre, la créature tente "
		+ "un de ses pouvoirs — lequel se tire ensuite au POIDS de chacun — ; au-dessus, elle enchaîne "
		+ "ses attaques. Le SOIN et les RENFORTS ne passent pas par ce nombre : ils restent "
		+ "prioritaires, comme dans le classeur.")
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
	# ⚠️ La note est créée AVANT le raccordement : la lambda la relit à chaque tour de compteur (et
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
		return "0 % : cette créature ne lance jamais ses pouvoirs."
	if _fiche.ai_bit >= 100:
		return "100 % : elle en lance un à chaque tour où c'est possible."
	var un_sur := int(round(100.0 / float(_fiche.ai_bit)))
	return "%d %% : un tour sur %d environ." % [_fiche.ai_bit, un_sur]


## ==============================================================================
## 9. LES POIDS DE L'IA
## ==============================================================================

func _section_poids_ia() -> void:
	_titre("POIDS DES POUVOIRS — ce que l'IA tire le plus volontiers")
	_soustitre("Ce poids ne dit pas SI la créature lance un pouvoir (c'est la section du dessus), mais "
		+ "LEQUEL : à chaque tirage, chacun pèse ce nombre. Tant qu'on n'y touche pas, c'est le poids "
		+ "de la CAPACITÉ — or une capacité est partagée : la régler règle toutes les créatures qui la "
		+ "connaissent. Régler ici n'écrit que sur CETTE fiche. 0 = jamais tiré.")
	var connues := _fiche.get_capacites_connues()
	if connues.is_empty():
		_soustitre("Cette fiche ne connaît encore aucun pouvoir.")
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

		# ⚠️ La note et le bouton sont créés AVANT le raccordement : la lambda les relit à chaque tour
		# de compteur (et GDScript avertit quand une variable est déclarée plus bas dans le même bloc).
		var note := Label.new()
		note.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
		note.custom_minimum_size = Vector2(260, 0)
		note.text = _texte_poids_ia(capacite)
		ligne.add_child(note)

		var suivre := Button.new()
		suivre.text = "suivre la capacité"
		suivre.visible = _fiche._index_du_poids(capacite) >= 0
		suivre.tooltip_text = "Retire la surcharge : ce pouvoir repart au poids de sa capacité."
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
		return "réglé ici (%d sur la capacité)" % maxi(1, capacite.poids_ia)
	return "poids de la capacité : %d" % maxi(1, capacite.poids_ia)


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
