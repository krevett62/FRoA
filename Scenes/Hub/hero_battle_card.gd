extends Button

## Vignette d'un personnage, utilisée aussi bien dans le bandeau du donjon que dans les
## portraits du combat : elle montre l'essentiel (nom, PV, MP) et, depuis peu, les ÉTATS
## en cours (Poison, Bénédiction...) sous forme de pastilles vertes ou rouges.

@onready var label_nom: Label = find_child("LabelNom", true, false)
@onready var label_pos: Label = find_child("LabelPos", true, false)
@onready var portrait: TextureRect = find_child("Portrait", true, false)
@onready var bar_pv: TextureProgressBar = find_child("BarPV", true, false)
@onready var bar_mp: TextureProgressBar = find_child("BarMP", true, false)
@onready var valeur_pv: Label = find_child("ValeurPV", true, false)
@onready var valeur_mp: Label = find_child("ValeurMP", true, false)
@onready var hbox_effets: HBoxContainer = find_child("HBoxEffets", true, false)

## ⭐⭐ L'IMAGE DE LA VIGNETTE (17 déc. 2026) : un nœud POSÉ — un `Sprite2D` pour une image fixe, un
## `AnimatedSprite2D` quand la fiche apporte une série — au lieu de la texture de la vignette elle-même.
##
## ⚠️⚠️ C'EST CE QUI PERMET DE LA PLACER : un `TextureRect` dessine sa texture dans SON rectangle, et ce rectangle
## est TOUTE la vignette, barres comprises. Le nœud, lui, se pose où on veut (voir `_placer_l_image`) — c'est ce
## qui fait qu'une image ne disparaît plus derrière les barres de PV et de MP.
var _image: Node2D = null
## ⭐⭐⭐ DE QUEL CÔTÉ REGARDE CETTE IMAGE (21 déc. 2026, demande de l'auteur : « le sprite à droite en flip_h (ils
## regardent tous les deux du même côté) »). La fenêtre d'un duel oppose deux combattants face à face : celui de droite
## doit donc regarder vers la GAUCHE.
##
## ⚠️⚠️ LA BASCULE EST RETENUE ICI, ET PAS SEULEMENT POSÉE SUR LE NŒUD : `_accorder_l_image` RECRÉE l'image quand la
## fiche change de nature (un `Sprite2D` devient `AnimatedSprite2D`, et l'inverse) — une bascule posée à la main serait
## perdue au premier rafraîchissement, et le bonhomme se remettrait à regarder du mauvais côté sans rien dire.
var image_retournee: bool = false
## ⭐⭐⭐ LE DÉCALAGE HORIZONTAL DE L'IMAGE DANS SA PLACE (22 déc. 2026, voir `decaler_l_image`) : les deux combattants
## d'un duel d'armes de corps à corps se rapprochent du centre de la fenêtre, et celle de droite vient vers la gauche
## (décalage négatif). ⚠️ IL EST RETENU ICI, comme la bascule, et pour la même raison : `_accorder_l_image` RECRÉE
## l'image quand la fiche change de nature, et un décalage posé à la main serait perdu au premier rafraîchissement.
## ⚠️ Zéro par défaut : partout ailleurs (bandeau, taverne, écran de combat, duel à distance), rien ne bouge.
var _decalage_de_l_image: float = 0.0
var _etat: StringName = AnimationsDeCreature.REPOS


## ⭐⭐ SANS CADRE (17 déc. 2026, demande de l'auteur : « on peut masquer le cadre / le rendre transparent »).
## Le cadre vient du THÈME du projet (`Assets/Themes/theme_osr.tres`, la case « normal » d'un `Button`) : on la
## remplace par du VIDE pour TOUS ses états — sans quoi le survol, le clic ou le focus le faisaient réapparaître.
## ⚠️ La vignette reste un BOUTON (on la clique : le ciblage du combat en dépend) : c'est son DESSIN qui disparaît,
## pas elle.
func _ready() -> void:
	for etat in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(etat, StyleBoxEmpty.new())
	# ⚠️⚠️ ET ELLE SE REPLACE QUAND LA MISE EN PAGE BOUGE (17 déc. 2026) : ce n'est pas qu'une question de TAILLE —
	# les barres et les pastilles sont PLACÉES par leur conteneur, et leur POSITION change sans que la vignette
	# change de taille. C'est `item_rect_changed` qui le dit (il couvre la position ET la taille), là où `resized`
	# ne verrait rien : sans lui, une image posée avant la première mise en page restait ajustée à une place de
	# rien du tout (mesuré : un pixel de haut).
	for noeud in [portrait, bar_pv, bar_mp, hbox_effets]:
		var suivi := noeud as Control
		if suivi != null:
			suivi.item_rect_changed.connect(_placer_l_image)
	# ⭐⭐⭐ LE NOM ET LA POSITION SE LISENT SUR LE DÉCOR (17 déc. 2026, demande de l'auteur : « changer la couleur,
	# le blanc se voit plutôt mal »). ⚠️⚠️ UNE COULEUR SEULE NE SUFFIT PAS : c'est le CONTOUR sombre qui fait lire un
	# nom clair par-dessus un portrait ou une pierre — la règle des étiquettes du plateau tactique, et les MÊMES
	# réglages (`GameConstants.COULEUR_ETIQUETTE_HEROS`, `CONTOUR_DES_ETIQUETTES`). Voir `teinter_le_nom`, qui est le
	# seul endroit où ces deux étiquettes prennent une couleur.
	teinter_le_nom(GameConstants.COULEUR_ETIQUETTE_HEROS)

## ⭐⭐ LA COULEUR DES DEUX ÉTIQUETTES DU HAUT — le nom et le rang —, par la règle des étiquettes posées sur le décor
## (couleur claire + contour sombre, voir `GameConstants.CONTOUR_DES_ETIQUETTES`).
##
## ⚠️⚠️ LA VIGNETTE EST FAITE POUR UN HÉROS, et c'est son défaut (vert) : elle vit dans le bandeau du donjon et dans
## les portraits du combat, où il n'y a que des héros. Une FENÊTRE DE DUEL, elle, oppose les deux camps et la repeint
## donc pour un adversaire avec l'autre couleur du MÊME couple (`COULEUR_ETIQUETTE_ENNEMI`) — c'est le seul endroit
## où ces deux étiquettes prennent une couleur, donc deux écrans ne peuvent pas se contredire à son sujet.
func teinter_le_nom(couleur: Color) -> void:
	for etiquette in [label_nom, label_pos]:
		var texte := etiquette as Label
		if texte == null:
			continue
		texte.add_theme_color_override("font_color", couleur)
		texte.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		texte.add_theme_constant_override("outline_size", GameConstants.CONTOUR_DES_ETIQUETTES)


const COULEUR_POSITIF := Color(0.45, 0.9, 0.5)
const COULEUR_NEGATIF := Color(1.0, 0.45, 0.4)
const COULEUR_AUTRE := Color(0.78, 0.78, 0.85)
## Au-delà, on compte les états au lieu de les énumérer : une vignette fait 200 px.
const NB_EFFETS_MAX := 4

## ⭐⭐⭐ CE QUE LA VIGNETTE MONTRE, ET C'EST LE MODE QUI DÉCIDE (17 déc. 2026, standardisation demandée par
## l'auteur : « on utilisera les règles suivantes en combat […] pour le reste du jeu les personnages utilisent
## uniquement leur portrait »).
##   • EN COMBAT (`en_combat = true`) : la CHAÎNE DE COMBAT (`get_sprite_classique()` — le sprite, et le portrait
##     en dernier recours). C'est ce que l'auteur attendait en écrivant « j'ai mis un sprite à chaz » : dans cet
##     écran, la vignette EST l'image du personnage — il n'y a pas d'autre endroit où un héros se voie.
##   • PARTOUT AILLEURS (le bandeau du donjon, la taverne) : son PORTRAIT, et rien d'autre.
## ⚠️ C'est l'APPELANT qui le dit, parce que la MÊME vignette sert aux deux : l'écran de combat passe `true`,
## les autres se taisent — et personne n'a à deviner dans quel écran il se trouve.
## ⭐⭐⭐ `effectif` = COMBIEN DE CRÉATURES LA VIGNETTE REPRÉSENTE (21 déc. 2026, demande de l'auteur : « seul le nom
## de la créature est affiché, pas leur nombre entre parenthèses comme pour les autres monstres — ce serait bien
## d'avoir le nombre »). Un héros n'en passe rien (0 = il est seul, et sa vignette dit son seul nom) ; l'emplacement
## d'ALLIÉ d'une troupe passe le nombre de ses VIVANTS, puisqu'une seule vignette porte tout un groupe — exactement
## ce qu'écrit l'étiquette d'un emplacement de monstres (« Gobelin (4) », voir GroupeEnnemis.get_texte_affichage).
##
## ⚠️ UN GROUPE ENTIÈREMENT TOMBÉ N'ÉCRIT AUCUN NOMBRE : sa vignette montre sa carcasse portée par son nom, comme
## celle d'un héros tombé — « Kobold (0) » ne voudrait rien dire.
##
## ⭐⭐ `montrer_le_rang` = LA LIGNE « #2 » AU-DESSUS DU NOM, qu'un ÉCRAN DE COMBAT MONTRE (le rang du combattant dans
## l'ordre du tour) et qu'une FENÊTRE DE DUEL n'a pas à montrer : elle oppose deux créatures, pas une liste. C'est
## l'appelant qui le dit — la vignette ne devine pas dans quel écran elle se trouve.
func actualiser(fiche: FicheEntite, rang: int, en_combat: bool = false, effectif: int = 0,
		montrer_le_rang: bool = true) -> void:
	if label_nom != null:
		label_nom.text = fiche.nom if effectif <= 0 else "%s (%d)" % [fiche.nom, effectif]
	if label_pos != null:
		label_pos.text = ("#%d" % rang) if montrer_le_rang else ""
	_accorder_l_image(fiche, en_combat)
	if bar_pv != null:
		bar_pv.max_value = fiche.get_pv_max_totale()
		bar_pv.value = fiche.pv_actuels
	if bar_mp != null:
		bar_mp.max_value = max(1, fiche.get_mp_max_totale())
		bar_mp.value = fiche.mp_actuels
		bar_mp.modulate.a = 1.0 if fiche.get_mp_max_totale() > 0 else 0.0
		#bar_mp.visible = (fiche.get_mp_max_totale() > 0)
	if valeur_pv != null:
		# ⭐ LES PV EMPRUNTÉS SE VOIENT : « 27/20 (+15 temp.) ». Sans ce mot, une réserve au-dessus du
		# maximum passerait pour un bug — et l'échéance qui la reprend, pour un vol.
		var emprunt := fiche.get_pv_temporaires()
		valeur_pv.text = "%d/%d%s" % [
			fiche.pv_actuels, fiche.get_pv_max_totale(),
			"" if emprunt <= 0 else " (+%d temp.)" % emprunt,
		]
	if valeur_mp != null:
		valeur_mp.text = str(fiche.mp_actuels) + "/" + str(fiche.get_mp_max_totale())
		valeur_mp.modulate.a = 1.0 if fiche.get_mp_max_totale() > 0 else 0.0
		#valeur_mp.visible = (fiche.get_mp_max_totale() > 0)
	_rafraichir_effets(fiche)
	# ⚠️⚠️ APRÈS LES PASTILLES, JAMAIS AVANT (17 déc. 2026) : elles occupent une bande au-dessus des barres, et
	# l'image doit s'arrêter au-dessus de ce qui est RÉELLEMENT DESSINÉ — l'ordre compte donc (voir
	# `_place_de_l_image`). C'est aussi le moment où une vignette qui grandit se replace.
	_placer_l_image()
	rappeler_la_teinte(fiche)


## ⭐⭐⭐ LA TEINTE QUE LA VIGNETTE PORTE D'ELLE-MÊME : grise dès que son personnage est tombé, blanche
## sinon. C'est LE seul endroit qui la décide, et c'est pourquoi tout ce qui touche à la surbrillance
## doit passer par elle plutôt que d'écrire « blanc » à la main : la surbrillance et le deuil se
## disputaient la même propriété (`modulate`), et remettre les cibles à zéro RALLLUMAIT un mort avec
## les autres — à chaque nouveau héros, et donc à chaque fin de round (demande de l'auteur : « le
## portrait de Thief1 même mort est redevenu en surbrillance comme les autres portraits »).
## ⚠️ `modulate` et `self_modulate` sont deux choses : le deuil passe par `modulate`, l'éclat du héros
## actif par `self_modulate` (voir combat.gd) — ils ne se marchent donc plus sur les pieds.
func rappeler_la_teinte(fiche: FicheEntite) -> void:
	modulate = Color(0.4, 0.4, 0.4) if fiche != null and not fiche.est_vivant() else Color.WHITE


## ==============================================================================
## ÉTATS EN COURS (pastilles)
## ==============================================================================

## Une pastille par état en cours : verte si elle aide, rouge si elle nuit, la couleur
## venant de l'effet lui-même (la Rage donne de la Force ET retire de la défense).
## Le détail complet est dans l'info-bulle de la vignette et sur la fiche.
func _rafraichir_effets(fiche: FicheEntite) -> void:
	if hbox_effets == null:
		return
	for enfant in hbox_effets.get_children():
		hbox_effets.remove_child(enfant)
		enfant.queue_free()

	if fiche == null:
		return

	var effets := fiche.get_effets_actifs()
	for i in range(effets.size()):
		if i == NB_EFFETS_MAX:
			var reste := effets.size() - NB_EFFETS_MAX
			hbox_effets.add_child(_creer_pastille("+%d" % reste, COULEUR_AUTRE,
				"%d autre(s) état(s) — voir la fiche" % reste))
			break
		var entree: Dictionary = effets[i]
		# ⭐⭐⭐ UN ÉTAT SANS EFFET (la cachette) N'EST NI UN BONUS NI UN MALUS : il prend la couleur
		# NEUTRE, celle qui sert déjà aux pastilles hors des deux familles — voir
		# FicheEntite.get_effets_actifs, qui pose la clé « neutre ».
		var couleur := COULEUR_AUTRE
		if not bool(entree.get("neutre", false)):
			couleur = COULEUR_POSITIF if bool(entree.get("positif", false)) else COULEUR_NEGATIF
		# ⭐⭐⭐ LE SIGLE DIT COMBIEN DE FOIS L'ÉTAT S'EST CUMULÉ (demande de l'auteur, 16 déc. 2026 :
		# « quand il est cumulatif, ce serait bien de savoir combien d'instances on a cumulées »). La
		# pastille est trop petite pour un mot, mais « DRN×3 » y tient — et l'info-bulle dit déjà tout :
		# elle lit `entree.texte`, qui porte le « ×3 » ET le niveau d'effet.
		var sigle := str(entree.get("sigle", "?"))
		var instances := int(entree.get("instances", 1))
		if instances > 1:
			sigle += "×%d" % instances
		hbox_effets.add_child(_creer_pastille(sigle, couleur, _infobulle_effet(entree)))

	# L'info-bulle de la vignette dit tout : les pastilles sont trop petites pour ça, et
	# elles ne captent pas la souris (le clic doit ouvrir la fiche).
	tooltip_text = _infobulle_effets(fiche, effets)


## Le mot de la CHUTE : le nom de l'état que la fiche porte VRAIMENT et que le catalogue réserve aux morts
## (voir Statuts.get_reserves_aux_morts — la Mort, les Cendres, et ce que l'auteur y ajoutera). « Mort » à
## défaut : des PV à zéro, c'est cela, et le taire serait pire que le dire.
func _etat_de_chute(fiche: FicheEntite) -> String:
	for statut in Statuts.get_reserves_aux_morts():
		if statut != null and fiche.a_le_statut(statut.id):
			return statut.nom
	return "Mort"


func _infobulle_effet(entree: Dictionary) -> String:
	var texte := str(entree.get("texte", ""))
	var description := str(entree.get("description", ""))
	var polarite := "favorable" if bool(entree.get("positif", false)) else "subi"
	var phrase := "%s — %s" % [texte, polarite]
	if not description.is_empty():
		phrase += "\n" + description
	return phrase


func _infobulle_effets(fiche: FicheEntite, effets: Array[Dictionary]) -> String:
	# ⭐⭐⭐ UN PERSONNAGE TOMBÉ NE DIT PAS « aucun état en cours » (demande de l'auteur) : son état, c'est
	# sa chute, et c'est la première chose à lire au survol de son portrait. ⚠️ Le mot vient du CATALOGUE
	# (`Statuts.get_reserves_aux_morts`) et de ce que la fiche PORTE VRAIMENT : « Mort », « Cendres », ou
	# ce que l'auteur y ajoutera un jour — jamais un mot écrit ici. Un mort qui ne porte encore aucun état
	# du catalogue est simplement dit « Mort » : les PV à zéro, c'est cela.
	if not fiche.est_vivant():
		return "%s : %s" % [fiche.nom, _etat_de_chute(fiche)]
	if effets.is_empty():
		return "%s : aucun état en cours" % fiche.nom
	var lignes := PackedStringArray()
	lignes.append("%s — états en cours :" % fiche.nom)
	for entree in effets:
		lignes.append("• " + _infobulle_effet(entree))
	return "\n".join(lignes)


## Pastille : un fond translucide de la couleur de l'état, un liseré, le sigle au centre.
## Elle ne prend jamais le clic (mouse_filter IGNORE) : la vignette entière reste le bouton.
func _creer_pastille(texte: String, couleur: Color, infobulle: String) -> PanelContainer:
	var pastille := PanelContainer.new()
	pastille.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pastille.tooltip_text = infobulle

	var fond := StyleBoxFlat.new()
	fond.bg_color = Color(couleur.r, couleur.g, couleur.b, 0.35)
	fond.border_color = couleur
	fond.set_border_width_all(1)
	fond.set_corner_radius_all(4)
	fond.content_margin_left = 4
	fond.content_margin_right = 4
	fond.content_margin_top = 0
	fond.content_margin_bottom = 0
	pastille.add_theme_stylebox_override("panel", fond)

	var label := Label.new()
	label.text = texte
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", couleur)
	label.add_theme_font_size_override("font_size", 14)
	pastille.add_child(label)

	return pastille


## ⭐⭐⭐ FAIRE REGARDER L'IMAGE DANS L'AUTRE SENS (21 déc. 2026). C'est la SEULE porte de la bascule : l'appelant dit
## dans quel sens, la vignette s'en souvient (voir `image_retournee`) et la repose à chaque fois que l'image est
## reconstruite. ⚠️ Elle n'est donc jamais perdue par un simple `actualiser`.
func retourner_l_image(retourner: bool) -> void:
	image_retournee = retourner
	_appliquer_la_bascule()


## La bascule, sur le nœud qui la porte. ⚠️ `flip_h` existe sur les DEUX types d'image que cette vignette monte
## (`Sprite2D` et `AnimatedSprite2D`) mais pas sur `Node2D` : il faut donc dire lequel, et c'est la seule raison de ces
## deux branches.
func _appliquer_la_bascule() -> void:
	if _image is Sprite2D:
		(_image as Sprite2D).flip_h = image_retournee
	elif _image is AnimatedSprite2D:
		(_image as AnimatedSprite2D).flip_h = image_retournee


## ⭐⭐⭐ DÉCALER L'IMAGE VERS LE CENTRE DE LA FENÊTRE (22 déc. 2026, demande de l'auteur sur le duel : « resserrer les
## deux personnages vers le centre du popup quand ce sont des armes de corps à corps (range = 1/2), les laisser aux
## extrémités de la fenêtre dans les autres cas (range > 2) »).
##
## ⚠️⚠️ CE N'EST PAS LA VIGNETTE QUI DÉCIDE : elle ne sait pas dans quel écran elle se trouve, ni de quel côté elle est
## posée. L'appelant donne le décalage en pixels — POSITIF vers la droite, donc négatif pour celle de droite — et zéro
## remet tout en place.
##
## ⭐ LA VALEUR PAR DÉFAUT EST ZÉRO, ET C'EST CE QUI GARANTIT QUE RIEN D'AUTRE NE BOUGE : le bandeau du donjon, la
## taverne, l'écran de combat et le duel à distance passent tous par le même placement, sans jamais demander de
## décalage.
func decaler_l_image(decalage: float) -> void:
	_decalage_de_l_image = decalage
	_placer_l_image()


## ==============================================================================
## L'IMAGE DE LA VIGNETTE : CE QU'ELLE MONTRE, ET OÙ ELLE SE POSE (17 déc. 2026)
## ==============================================================================##
## ⭐⭐ LA VIGNETTE EST L'IMAGE DE COMBAT D'UN HÉROS dans l'écran de combat — elle suit donc la même règle que les
## emplacements des monstres (voir `Combat._accorder_l_animation_du_slot`) : une image fixe se pose telle quelle, et
## une FICHE QUI APPORTE UNE SÉRIE fait naître un `AnimatedSprite2D` qui joue ses clips.
##
## ⚠️⚠️ ON RETIRE SA TEXTURE À LA VIGNETTE, ON NE LA CACHE JAMAIS : un Control caché ne réserve plus sa place dans
## son conteneur, et la vignette se réduirait à ses marges. C'est la règle des deux écrans, et la raison est la même.
##
## ⚠️ HORS COMBAT, RIEN NE SE JOUE : le bandeau du donjon montre le portrait, et une série n'y a rien à faire
## (même règle que pour l'image, voir `actualiser`).
## ⭐⭐⭐ FAIRE JOUER UN GESTE À CETTE VIGNETTE (21 déc. 2026, demande de l'auteur sur la fenêtre d'un duel : « faire
## jouer l'animation uniquement l'attaquant (le défenseur joue son animation d'esquive si le coup rate) »).
##
## C'est la SEULE porte de l'animation : l'appelant dit l'ÉTAT voulu (`&"attack"`, `&"dodge"`, `&"die"`…), et la vignette
## s'en remet à `AnimationsDeCreature` pour trouver le clip — les synonymes français, les variantes et le repli au repos
## compris. ⚠️ Aucun écran n'a donc à connaître un nom de clip : c'est la RÈGLE qui les choisit (voir
## `AnimationsDeCreature.FAMILLES`), et c'est ce qui fait qu'une créature s'anime de la même façon partout.
##
## ⚠️ SANS SÉRIE, IL N'Y A RIEN À JOUER : une vignette qui montre un portrait fixe encaisse l'appel sans rien faire et
## sans se plaindre — c'est le cas normal du bandeau du donjon, pas une anomalie.
func jouer_le_geste(etat: StringName) -> void:
	if not (_image is AnimatedSprite2D):
		return
	_animer(etat)


func _accorder_l_image(fiche: FicheEntite, en_combat: bool) -> void:
	if portrait == null or fiche == null:
		return
	var image := fiche.get_sprite_classique() if en_combat else fiche.get_portrait()
	var serie := AnimationsDeCreature.serie_de(fiche, false) if en_combat else null
	var animee := serie != null
	# ⚠️ LE TYPE DU NŒUD SUIT LA FICHE : une vignette qui montre un personnage animé, puis un autre qui ne l'est
	# pas (ou l'inverse), change de nœud — un `AnimatedSprite2D` sans série ne dessine rien, et un `Sprite2D` ne
	# joue aucun clip.
	if _image != null and (_image is AnimatedSprite2D) != animee:
		# ⚠️⚠️ ON LE RETIRE DE L'ARBRE TOUT DE SUITE (il porte le nom « ImagePerso ») : laissé en place jusqu'à la
		# fin de la frame, il serait trouvé À LA PLACE DU NOUVEAU, et la vignette montrerait encore l'ancien.
		portrait.remove_child(_image)
		_image.queue_free()
		_image = null
	if _image == null:
		if animee:
			var animee_node := AnimatedSprite2D.new()
			animee_node.animation_finished.connect(_sur_animation_terminee)
			_image = animee_node
		else:
			_image = Sprite2D.new()
		_image.name = "ImagePerso"
		portrait.add_child(_image)
		_appliquer_la_bascule()
	if animee:
		var sprites := _image as AnimatedSprite2D
		sprites.sprite_frames = serie
		sprites.visible = true
		_animer(AnimationsDeCreature.REPOS)
	elif _image is Sprite2D:
		(_image as Sprite2D).texture = image
	portrait.texture = null
	_placer_l_image()


## ==============================================================================
## OÙ SE POSE L'IMAGE : AU-DESSUS DES BARRES, ET CENTRÉE
## ==============================================================================

## ⭐⭐⭐ LA PLACE DE L'IMAGE DANS LA VIGNETTE (17 déc. 2026, demandes de l'auteur : « relever le sprite/cadre juste
## au-dessus des barres », « tout bien recentrer (il y a toujours eu ce décalage même avec les portraits) » et
## « mettre le nom #position au dessus du sprite »).
##
## L'image prend TOUTE LA LARGEUR et vit ENTRE DEUX REPÈRES : le BAS du nom (et de la position, qui sont posés
## au-dessus d'elle) et le HAUT de ce qui est dessiné en bas — les deux barres, et les pastilles d'état quand il y en
## a. C'est ensuite `_placer_l_image` qui la centre dans ce rectangle.
##
## ⚠️⚠️ D'OÙ VENAIT LE DÉCALAGE : les barres et les pastilles sont des OVERLAYS posés PAR-DESSUS l'image (il faut
## qu'elles restent lisibles sur n'importe quel dessin), et une image ajustée à la vignette ENTIÈRE disparaissait
## donc derrière elles — elle paraissait trop basse. Le défaut valait aussi pour les portraits, et l'auteur le
## voyait « même avec les portraits ».
##
## ⚠️ ON LIT LEUR POSITION RÉELLE, en coordonnées d'écran : le conteneur seul sait où ils tombent.
## ⚠️ Les pastilles ne comptent QUE si elles existent : sinon elles réserveraient une bande vide, et l'image
## remonterait plus haut que « juste au-dessus des barres ».
func _place_de_l_image() -> Rect2:
	var haut := portrait.global_position.y
	# ⭐ LE NOM EST AU-DESSUS : l'image commence SOUS lui, et ne le traverse plus.
	var dessus := 0.0
	if label_nom != null and label_nom.visible:
		dessus = label_nom.global_position.y + label_nom.size.y - haut
	var bas := portrait.size.y
	var barres: Array[Control] = [bar_pv, bar_mp]
	for barre in barres:
		if barre != null and barre.visible:
			bas = minf(bas, barre.global_position.y - haut)
	if hbox_effets != null and hbox_effets.get_child_count() > 0:
		bas = minf(bas, hbox_effets.global_position.y - haut)
	return Rect2(
		Vector2(0.0, dessus),
		Vector2(portrait.size.x, maxf(1.0, bas - dessus))
	)


## ⭐⭐ OÙ SE POSE L'IMAGE : au CENTRE de la place qui lui revient (voir `_place_de_l_image`), à l'échelle qui l'y
## fait tenir SANS LA DÉFORMER — c'est-à-dire ce que faisait la vignette qu'elle remplace
## (`stretch_mode = STRETCH_KEEP_ASPECT_CENTERED`, réglé dans la scène).
##
## ⚠️ ICI LE RECTANGLE SE DÉDUIT DE LA VIGNETTE ; un emplacement de monstre, lui, reçoit le sien de
## `DispositionCombat` (voir `Combat._placer_l_animation_du_slot`). C'est la seule différence entre les deux —
## l'un est POSÉ sur l'écran du combat, l'autre vit dans un conteneur.
func _placer_l_image() -> void:
	if _image == null or portrait == null or not _image.visible:
		return
	var place := _place_de_l_image()
	# ⭐⭐⭐ LE DÉCALAGE VERS LE CENTRE (22 déc. 2026) : un duel d'armes de corps à corps se joue de près, les deux
	# combattants se rapprochent donc du milieu de la fenêtre (voir `decaler_l_image`). ⚠️ Zéro partout ailleurs, et
	# c'est sa valeur par défaut — le reste du jeu ne bouge pas d'un pixel.
	_image.position = place.get_center() + Vector2(_decalage_de_l_image, 0.0)
	var image := AnimationsDeCreature.image_courante(_image)
	if image == null:
		return
	var sienne := image.get_size()
	if sienne.x <= 0.0 or sienne.y <= 0.0:
		return
	_image.scale = Vector2.ONE * minf(place.size.x / sienne.x, place.size.y / sienne.y)


## ⭐⭐ METTRE LA VIGNETTE DANS UN ÉTAT : « attaque » quand le personnage frappe, « douleur » quand il encaisse —
## c'est le combat qui le demande, exactement comme pour les monstres (`Combat._animer_l_entite`, qui trouve la
## vignette d'un héros par la même porte que celle d'un groupe).
##
## ⚠️ SANS SÉRIE, RIEN NE SE PASSE : c'est le cas de tout le catalogue d'aujourd'hui, et un personnage sans
## animation ne perd rien.
func animer(etat: StringName) -> void:
	_animer(etat)


func _animer(etat: StringName) -> void:
	if not (_image is AnimatedSprite2D):
		return
	var animee_node := _image as AnimatedSprite2D
	if animee_node.sprite_frames == null:
		return
	# ⚠️ Même état déjà en cours : on le note quand même (c'est lui qui décide de la retombée au repos), mais le
	# clip n'est pas relancé — voir AnimationsDeCreature.jouer_sur, la règle commune aux deux écrans.
	var changee := AnimationsDeCreature.jouer_sur(animee_node, etat)
	_etat = etat
	if changee:
		_placer_l_image()


## ⚠️ UN GESTE PASSAGER RETOMBE AU REPOS TOUT SEUL (voir AnimationsDeCreature.est_passager) : un coup porté ou
## encaissé ne laisse pas le personnage figé dans sa posture. Un état qui n'est pas passager y reste.
func _sur_animation_terminee() -> void:
	if not AnimationsDeCreature.est_passager(_etat):
		return
	_animer(AnimationsDeCreature.REPOS)
