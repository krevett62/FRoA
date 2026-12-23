class_name GestionEquipe
extends Control

## LA GESTION DE L'ÉQUIPE, PARTOUT OÙ L'ON SE TROUVE.
##
## ⭐⭐ Demande de l'auteur : « Mes deux équipes sont au même endroit dans le donjon, je n'ai pas de
## bouton "gérer l'équipe" sur la vue donjon (ou même en exploration, le bouton peut toujours servir que
## ce soit pour séparer l'équipe active ou la regrouper avec une équipe sur le lieu) ». La taverne savait
## le faire, mais elle était le SEUL endroit à le savoir — et on ne retourne pas en ville pour
## réorganiser deux équipes qui campent dans le même couloir.
##
## ⚠️ LES RÈGLES NE SONT PAS ICI : elles sont dans `GameState` (equipes_au_meme_endroit,
## raison_de_ne_pas_rejoindre, transferer_membre, separer_membre, retirer_membre). Ce fichier les MET EN
## MENU, et rien de plus : il ne décide ni qui peut rejoindre qui, ni où l'on se trouve.
##
## ⭐ UNE SEULE SOURCE POUR LES TROIS ÉCRANS (la taverne, le donjon, la carte) : les fonctions statiques
## `remplir_menu` et `appliquer` construisent et exécutent les gestes ; `poser_le_bouton` pose le bouton
## qui ouvre cet écran à côté d'un autre. Un écran qui ajoute un geste n'a rien à réécrire ici.
##
## ⭐⭐⭐ OÙ IL SE DESSINE, ET C'EST MESURÉ (ce commentaire annonçait « entre le camp (10) et la fiche (100) »,
## et c'était faux deux fois) : **`z_index = 20`** — donc SOUS le camp, qui est à 60 (il doit passer devant les
## marqueurs de la carte, à 50 et 40), et sous la fiche de personnage (100), qui reste lisible par-dessus tout
## comme partout ailleurs. La fiche le dit elle-même : « 100 contre 20 ».

## Émis après un geste qui change les équipes : l'écran qui nous a ouverts se rafraîchit
## (les vignettes du donjon, la liste de la taverne).
signal equipe_modifiee

## ⭐⭐⭐ LA FICHE D'UN MEMBRE, DEMANDÉE DEPUIS LA LISTE (l'auteur : « Est-il possible d'afficher la fiche de
## personnage en cliquant sur le nom de celui-ci dans la page de gestion d'équipe? »).
##
## C'est le MÊME signal, au même mot, que le camp (`MenuCamp.fiche_demandee`) : cet écran ne sait pas quelle
## fiche existe chez son hôte, donc il DEMANDE, et l'hôte ouvre la sienne — c'est ainsi que la fiche reste
## entière par-dessus (z_index 100) quel que soit l'écran qui nous a ouverts.
signal fiche_demandee(perso: FicheEntite)

## Les trois gestes d'un membre — les mêmes mots que la taverne, puisque c'est le même menu.
const GESTE_TRANSFERER := "transferer"
const GESTE_SEPARER := "separer"
const GESTE_RETIRER := "retirer"

## Le libellé du bouton qui ouvre cet écran, partout identique.
const TEXTE_BOUTON := "Gérer l'équipe…"

## L'équipe que l'on réorganise (celle que l'on joue, ou celle que l'on a choisie).
var equipe: PartyData = null

var _label_titre: Label = null
var _label_endroit: Label = null
var _label_message: Label = null
var _liste: VBoxContainer = null
var _menu_gestion: PopupMenu = null


func _ready() -> void:
	name = "GestionEquipe"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# ⭐⭐ AU-DESSUS DU CAMP (10), SOUS LA FICHE (100) : une fiche ouverte depuis la liste reste
	# entièrement lisible — c'est la même règle de couches que partout dans le jeu.
	z_index = 20
	_construire()


## ==============================================================================
## OUVRIR / FERMER
## ==============================================================================

## Ouvre l'écran sur une équipe. `au_secours` sert au cas où l'on ne sait pas qui l'on joue : c'est la
## première équipe trouvée sur le lieu qui est proposée (et rien du tout s'il n'y en a aucune).
func ouvrir(cible: PartyData = null, au_secours: bool = true) -> void:
	equipe = cible if cible != null else _premiere_equipe_du_lieu() if au_secours else null
	_message("")
	rafraichir()
	show()


func fermer() -> void:
	hide()


func _premiere_equipe_du_lieu() -> PartyData:
	if GameState.equipe_active != null:
		return GameState.equipe_active
	var ici := GameState.site_actuel
	if ici == null:
		return null
	for candidate in GameState.equipes:
		if candidate != null and candidate.site_id == ici.id and not candidate.membres.is_empty():
			return candidate
	return null


func _unhandled_input(evenement: InputEvent) -> void:
	# ⚠️ L'écran est modal tant qu'il est ouvert : la touche Échap le referme, et rien d'autre ne passe.
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if evenement is InputEventKey and evenement.is_pressed() and not evenement.is_echo():
		if (evenement as InputEventKey).keycode == KEY_ESCAPE:
			fermer()


## ==============================================================================
## L'AFFICHAGE
## ==============================================================================

func rafraichir() -> void:
	if _liste == null:
		return
	for enfant in _liste.get_children():
		enfant.queue_free()
	if equipe == null:
		_label_titre.text = "Gestion de l'équipe"
		_label_endroit.text = "Aucune équipe à gérer ici : on ne réorganise que ce qui est sur place."
		return
	_label_titre.text = "Gestion de l'équipe — %s (%d/%d)" % [
		equipe.nom_equipe, equipe.membres.size(), GameState.MAX_MEMBRES_PAR_EQUIPE
	]
	# OÙ L'ON EST : c'est ce qui explique pourquoi telle autre équipe se propose ou non.
	_label_endroit.text = "Ici : %s" % GameState.get_texte_endroit(equipe)
	var autres := GameState.get_equipes_au_meme_endroit(equipe)
	_label_endroit.text += "  ·  " if autres.is_empty() else "  ·  %d autre(s) équipe(s) sur place" % autres.size()

	if equipe.membres.is_empty():
		var vide := Label.new()
		vide.text = "Cette équipe n'a personne à réorganiser."
		_liste.add_child(vide)
		return
	for index in range(equipe.membres.size()):
		_liste.add_child(_ligne_de_membre(equipe.membres[index], index + 1))


func _ligne_de_membre(perso: FicheEntite, rang: int) -> Control:
	# ⭐⭐⭐ LA LIGNE EST CELLE DU TABLEAU PARTAGÉ (demande de l'auteur : « on peut aussi y rajouter le petit
	# tableau qui donne les infos principales (qu'on utilise déjà sur d'autres écrans) »). Ce sont donc les
	# MÊMES colonnes que l'auberge, la taverne et le temple — attaque, dégâts, CA et PV en d20 ; les
	# dérivées et les deux réserves en d100 — et la MÊME info-bulle, pour qu'un personnage se lise pareil
	# partout. Les gestes de CET écran viennent s'ajouter à droite.
	var ligne := TableauPersonnages.construire_ligne(
		TableauPersonnages.colonnes(),
		TableauPersonnages.valeurs(perso),
		rang - 1,
		perso
	)
	# ⭐⭐⭐ LE NOM RESTE UN BOUTON — à plat dans le tableau, pour qu'il se lise comme un nom et pas comme une
	# commande, mais cliquable : c'est par là qu'on ouvre la fiche du personnage (voir fiche_demandee).
	var nom := ligne.get_child(0) as Button
	if nom != null:
		nom.tooltip_text = "%s\nVoir la fiche de %s" % [TableauPersonnages.resume(perso), perso.nom]
		nom.pressed.connect(func(): fiche_demandee.emit(perso))
		# ⭐⭐⭐ LE RANG DANS SA PROPRE COLONNE, DEVANT LE NOM. Le tableau partagé n'écrit pas de rang (ses
		# colonnes sont les mêmes partout), mais ici c'est l'information principale. ⚠️ Le coller DEVANT LE
		# NOM était une faute : la première colonne du tableau est à largeur FIXE, et « 1. Guerrier2 » n'y
		# tenait pas — le nom se faisait TRONQUER (« Guerrier », sans son chiffre : défaut signalé par
		# l'auteur). Un petit libellé à part ne mange rien au nom.
		var rang_label := Label.new()
		rang_label.name = "RangMembre%d" % rang
		rang_label.text = "%d." % rang
		rang_label.custom_minimum_size = Vector2(26, 0)
		rang_label.modulate = Color(0.72, 0.70, 0.66)
		ligne.add_child(rang_label)
		ligne.move_child(rang_label, 0)

	# ⭐⭐⭐ MONTER / DESCENDRE (demande de l'auteur : « ajouter les boutons monter/descendre pour réorganiser
	# l'ordre du groupe »). L'ordre n'est pas cosmétique : le PREMIER membre est le meneur, et c'est aussi
	# l'ordre des vignettes et des tours en combat.
	ligne.add_child(_bouton_d_ordre("▲", rang, -1, rang > 1, perso.nom))
	ligne.add_child(_bouton_d_ordre("▼", rang, 1, rang < equipe.membres.size(), perso.nom))

	var bouton := Button.new()
	bouton.text = "Gérer…"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.tooltip_text = "Transférer %s vers une équipe du même endroit, le séparer, ou le remettre à la guilde." % perso.nom
	bouton.pressed.connect(_sur_gerer.bind(perso))
	ligne.add_child(bouton)
	return ligne


## Un des deux boutons d'ordre. Ils sont DÉSACTIVÉS aux extrémités plutôt qu'absents : la ligne garde sa
## forme, et l'info-bulle dit POURQUOI il n'y a rien à faire de ce côté-là.
func _bouton_d_ordre(texte: String, rang: int, pas: int, possible: bool, nom_membre: String) -> Button:
	var bouton := Button.new()
	bouton.text = texte
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(34, 0)
	bouton.disabled = not possible
	if possible:
		bouton.tooltip_text = "Monter %s d'un rang" % nom_membre if pas < 0 \
			else "Descendre %s d'un rang" % nom_membre
	else:
		bouton.tooltip_text = "%s est déjà en tête du groupe" % nom_membre if pas < 0 \
			else "%s est déjà en dernier" % nom_membre
	bouton.pressed.connect(_deplacer.bind(rang, pas))
	return bouton


## ⭐⭐⭐ DÉPLACER UN MEMBRE D'UN RANG (demande de l'auteur). L'échange se fait dans `membres`, et NULLE PART
## ailleurs : l'appartenance à l'équipe, le lieu et les règles ne bougent pas — c'est un ordre, pas un
## transfert (voir GameState pour les transferts). L'échange est donc toujours réversible, et il est ANNONCÉ
## (l'écran dit qui a pris quelle place : un clic qui change l'ordre sans rien dire laisse un doute).
func _deplacer(rang: int, pas: int) -> void:
	# ⭐⭐ LA RÈGLE EST CELLE DU MOTEUR (nettoyage du 10 déc. 2026) : l'échange était réécrit ici à la main
	# alors que `GameState.deplacer_membre` fait exactement cela, et refuse les bords. ⚠️ `rang` est un rang
	# d'ÉCRAN (1 pour le premier de la liste), d'où la conversion en membre avant de demander le déplacement.
	if equipe == null or rang < 1 or rang > equipe.membres.size():
		return
	var deplace: FicheEntite = equipe.membres[rang - 1]
	if not GameState.deplacer_membre(equipe, deplace, pas):
		return
	var vers: int = equipe.membres.find(deplace)
	_message("%s prend la place %d." % [deplace.nom, vers + 1])
	# L'écran qui nous a ouverts se rafraîchit : ses vignettes et sa liste suivent le nouvel ordre.
	equipe_modifiee.emit()
	rafraichir()


func _message(texte: String) -> void:
	if _label_message != null:
		_label_message.text = texte


## ==============================================================================
## LE MENU DES GESTES (statique : la taverne s'en sert telle quelle)
## ==============================================================================

## ⭐⭐⭐ LE MENU D'UN MEMBRE. Il ne propose QUE le possible, et il DIT pourquoi le reste ne l'est pas :
## c'est la même politesse que les info-bulles du hub (« Rien de tel ici. »).
##   • Transférer — vers une équipe qui est AU MÊME ENDROIT (GameState.equipes_au_meme_endroit) ;
##   • Séparer    — une équipe toute neuve, ici même (si la limite le permet) ;
##   • Retirer    — remettre le personnage à la guilde, ce qui n'a de sens que si l'équipe y est.
static func remplir_menu(menu: PopupMenu, equipe_courante: PartyData, perso: FicheEntite) -> void:
	if menu == null or equipe_courante == null or perso == null:
		return
	menu.clear()
	menu.set_meta("perso", perso)

	var autres := GameState.get_equipes_au_meme_endroit(equipe_courante)
	if autres.is_empty():
		# ⚠️ `add_item` ne rend PAS l'index (il rend void en Godot 4) : on le prend AVANT, avec
		# `item_count` — c'est l'index que le nouvel élément va recevoir.
		var aucun := menu.item_count
		menu.add_item("Transférer — aucune autre équipe ici")
		menu.set_item_disabled(aucun, true)
	for autre in autres:
		var refus := GameState.raison_de_ne_pas_rejoindre(perso, autre)
		var suite := "" if refus.is_empty() else " — " + refus
		var index := menu.item_count
		menu.add_item("Transférer vers %s (%d)%s" % [autre.nom_equipe, autre.membres.size(), suite])
		menu.set_item_disabled(index, not refus.is_empty())
		menu.set_item_metadata(index, {"geste": GESTE_TRANSFERER, "vers": autre})

	var peut_separer := GameState.equipes.size() < GameConstants.MAX_EQUIPES
	var index_separer := menu.item_count
	menu.add_item(
		"Séparer — une nouvelle équipe ici" if peut_separer \
			else "Séparer — maximum de %d équipes" % GameConstants.MAX_EQUIPES
	)
	menu.set_item_disabled(index_separer, not peut_separer)
	menu.set_item_metadata(index_separer, {"geste": GESTE_SEPARER})

	# ⭐⭐⭐ RETIRER — RENVOYER LE PERSONNAGE À LA GUILDE. La règle est dans le moteur
	# (GameState.raison_de_ne_pas_retirer) et elle est STRICTE depuis la demande de l'auteur : « on ne doit
	# pas pouvoir retirer un membre de l'équipe [en exploration] sinon ce serait une facilité pour le renvoyer
	# en ville en étant en plein donjon... on doit pouvoir faire ça uniquement à la taverne ». Le libellé
	# reste court, la raison entière va au survol.
	var refus_retirer := GameState.raison_de_ne_pas_retirer(perso, equipe_courante)
	var index_retirer := menu.item_count
	menu.add_item(
		"Retirer — retour à la guilde" if refus_retirer.is_empty() \
			else "Retirer — seulement à la taverne"
	)
	menu.set_item_disabled(index_retirer, not refus_retirer.is_empty())
	if not refus_retirer.is_empty():
		menu.set_item_tooltip(index_retirer, refus_retirer)
	menu.set_item_metadata(index_retirer, {"geste": GESTE_RETIRER})


## ⭐ LE GESTE LUI-MÊME : il passe TOUJOURS par GameState, qui redit la règle avant d'agir (le menu ne
## propose que le possible, mais rien ne se fait sans le moteur — c'est lui qui empêche un voyage
## gratuit d'un personnage vers une équipe restée en ville).
## Rend la phrase à afficher, ou "" si le geste n'a rien dit.
static func appliquer(donnees: Dictionary, equipe_courante: PartyData, perso: FicheEntite) -> String:
	if donnees.is_empty() or equipe_courante == null or perso == null:
		return ""
	match str(donnees.get("geste", "")):
		GESTE_TRANSFERER:
			var vers: PartyData = donnees.get("vers")
			var refus := GameState.raison_de_ne_pas_rejoindre(perso, vers)
			if not refus.is_empty():
				return refus
			GameState.transferer_membre(perso, vers)
			return "%s rejoint %s, au même endroit." % [perso.nom, vers.nom_equipe]
		GESTE_SEPARER:
			var nouvelle := GameState.separer_membre(perso)
			if nouvelle == null:
				return "Maximum de %d équipes atteint." % GameConstants.MAX_EQUIPES
			return "%s mène maintenant %s (%s)." % [
				perso.nom, nouvelle.nom_equipe, GameState.get_texte_endroit(nouvelle)
			]
		GESTE_RETIRER:
			# ⚠️ LE MOTEUR REDIT LA RÈGLE ICI AUSSI : le menu grise l'article, mais un geste qui arriverait
			# par un autre chemin doit se voir refuser de la même façon (voir raison_de_ne_pas_retirer).
			var refus_retirer := GameState.raison_de_ne_pas_retirer(perso, equipe_courante)
			if not refus_retirer.is_empty():
				return refus_retirer
			GameState.retirer_membre(equipe_courante, perso)
			return "%s retourne à la guilde." % perso.nom
	return ""


## ⭐ POSER LE BOUTON QUI OUVRE CET ÉCRAN, à côté d'un bouton existant (le camp, par exemple) : les
## écrans qui n'ont pas de liste d'équipes ont ainsi le même geste, au même mot. Rend le bouton créé.
static func poser_le_bouton(voisin: Button, appui: Callable) -> Button:
	if voisin == null or voisin.get_parent() == null:
		return null
	var parent := voisin.get_parent()
	var bouton := Button.new()
	bouton.name = "BtnGererEquipe"
	bouton.text = TEXTE_BOUTON
	bouton.tooltip_text = "Transférer un membre, séparer l'équipe : tout se passe au même endroit."
	bouton.pressed.connect(appui)
	parent.add_child(bouton)
	# ⚠️ `add_child` pose le bouton EN DERNIER : on le remonte juste après son voisin, pour qu'il se
	# lise à sa suite (une colonne de boutons est un ordre, pas un sac).
	parent.move_child(bouton, voisin.get_index() + 1)
	return bouton


## ==============================================================================
## LA CONSTRUCTION DE L'ÉCRAN (tout en code : aucun fichier de scène à tenir)
## ==============================================================================

func _sur_gerer(perso: FicheEntite) -> void:
	if _menu_gestion == null or equipe == null:
		return
	remplir_menu(_menu_gestion, equipe, perso)
	_menu_gestion.position = Vector2i(get_viewport().get_mouse_position())
	_menu_gestion.popup()


func _sur_choix(id: int) -> void:
	if _menu_gestion == null or equipe == null:
		return
	var perso: FicheEntite = _menu_gestion.get_meta("perso", null)
	var phrase := appliquer(_menu_gestion.get_item_metadata(id), equipe, perso)
	if not phrase.is_empty():
		_message(phrase)
		equipe_modifiee.emit()
	# ⭐⭐⭐ LE GESTE A PEUT-ÊTRE EMPORTÉ L'ÉQUIPE : si son dernier membre vient de partir, elle n'existe
	# plus (voir GameState.supprimer_equipe_si_vide) — c'est le but, et c'est ce qui la sort des listes.
	# On le DIT plutôt que de laisser croire à un écran vide : la prochaine étape, c'est de choisir une
	# autre équipe (ou de fermer).
	if not GameState.equipes.has(equipe):
		_message("%s n'existe plus : son dernier membre est parti, et une équipe vide ne se garde pas." % [
			equipe.nom_equipe
		])
	rafraichir()


func _construire() -> void:
	# Le fond assombri : il attrape la souris, donc on ne clique pas dans le donjon à travers l'écran.
	var fond := ColorRect.new()
	fond.color = Color(0.0, 0.0, 0.0, 0.6)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fond)

	var panneau := PanelContainer.new()
	panneau.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# ⭐ ON AGRANDIT L'ÉCRAN, on ne réduit jamais la police : le panneau prend la place qu'il faut.
	panneau.offset_left = 240.0
	panneau.offset_top = 90.0
	panneau.offset_right = -240.0
	panneau.offset_bottom = -90.0
	add_child(panneau)

	var marge := MarginContainer.new()
	for cote in ["left", "top", "right", "bottom"]:
		marge.add_theme_constant_override("margin_" + cote, 24)
	panneau.add_child(marge)

	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	marge.add_child(colonne)

	_label_titre = Label.new()
	_label_titre.name = "LabelTitreGestion"
	colonne.add_child(_label_titre)

	_label_endroit = Label.new()
	_label_endroit.name = "LabelEndroitGestion"
	_label_endroit.modulate = Color(0.78, 0.76, 0.70)
	colonne.add_child(_label_endroit)

	colonne.add_child(HSeparator.new())

	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonne.add_child(defilement)

	_liste = VBoxContainer.new()
	_liste.name = "ListeMembresGestion"
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 6)
	defilement.add_child(_liste)

	_label_message = Label.new()
	_label_message.name = "LabelMessageGestion"
	_label_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_label_message)

	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_END
	colonne.add_child(bas)
	# ⚠️ La variable ne s'appelle PAS `fermer` : elle masquerait la méthode `fermer()` du même nom, et
	# `pressed.connect(fermer)` brancherait alors… le bouton.
	var btn_fermer := Button.new()
	btn_fermer.name = "BtnFermerGestion"
	btn_fermer.text = "Fermer"
	btn_fermer.pressed.connect(fermer)
	bas.add_child(btn_fermer)

	_menu_gestion = PopupMenu.new()
	_menu_gestion.name = "MenuGestion"
	add_child(_menu_gestion)
	_menu_gestion.id_pressed.connect(_sur_choix)
