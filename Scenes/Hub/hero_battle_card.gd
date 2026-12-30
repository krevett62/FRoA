extends Button

## Vignette d'un personnage, utilisée dans le bandeau du donjon et dans les portraits du combat :
## elle montre l'essentiel (nom, PV, MP) et les ÉTATS en cours (Poison, Bénédiction...) sous
## forme de pastilles vertes ou rouges.

@onready var label_nom: Label = find_child("LabelNom", true, false)
@onready var label_pos: Label = find_child("LabelPos", true, false)
@onready var portrait: TextureRect = find_child("Portrait", true, false)
@onready var bar_pv: TextureProgressBar = find_child("BarPV", true, false)
@onready var bar_mp: TextureProgressBar = find_child("BarMP", true, false)
@onready var valeur_pv: Label = find_child("ValeurPV", true, false)
@onready var valeur_mp: Label = find_child("ValeurMP", true, false)
@onready var hbox_effets: HBoxContainer = find_child("HBoxEffets", true, false)

## L'IMAGE DE LA VIGNETTE : un nœud POSÉ — un `Sprite2D` pour une image fixe, un
## `AnimatedSprite2D` quand la fiche apporte une série — au lieu de la texture de la vignette
## elle-même.
##
## Un `TextureRect` dessine sa texture dans SON rectangle, qui est TOUTE la vignette, barres
## comprises ; le nœud se pose où on veut (voir `_placer_l_image`) et ne disparaît donc pas
## derrière les barres de PV et de MP.
var _image: Node2D = null
## De quel côté regarde l'image : la fenêtre d'un duel oppose deux combattants face à face, celui
## de droite regarde donc vers la GAUCHE.
##
## La bascule est retenue ici, pas seulement posée sur le nœud : `_accorder_l_image` recrée l'image
## quand la fiche change de nature (`Sprite2D` <-> `AnimatedSprite2D`).
var image_retournee: bool = false
## Décalage horizontal de l'image dans sa place (voir `decaler_l_image`) : les deux combattants
## d'un duel d'armes de corps à corps se rapprochent du centre, celui de droite avec un décalage
## négatif. Retenu ici pour la même raison que la bascule (`_accorder_l_image` recrée l'image).
## Zéro par défaut : bandeau, taverne, écran de combat et duel à distance ne bougent pas.
var _decalage_de_l_image: float = 0.0
## Descente de l'image dans sa place, en pixels d'ÉCRAN comme `_decalage_de_l_image` et
## contrairement aux mesures du cadrage (en pixels d'image) : elle se pose APRÈS le grossissement
## (voir `_placer_l_image`), donc elle vaut ce qu'on mesure sur une capture.
##
## Retenue ici pour la même raison que la bascule (`_accorder_l_image` recrée l'image). Zéro par
## défaut : bandeau, taverne et écran de combat passent par le même placement sans descente.
var _descente_de_l_image: float = 0.0
## Mise en scène de cette vignette (voir `MiseEnScene`) : elle décide de la RÈGLE D'ÉCHELLE, pas
## seulement du grossissement — la figure remplit sa place sur le terrain, une fenêtre de référence
## tient dans un duel. Retenue ici pour la même raison que la bascule, l'échelle étant recalculée à
## chaque placement.
var _mise_en_scene: MiseEnScene = MiseEnScene.SUR_LE_TERRAIN
## Grossissement de l'image AU-DELÀ de sa place (voir `grossir_l_image`) : la fenêtre d'un duel
## grossit ses combattants, dont la planche contient tout le champ d'action de leur arme (voir
## `GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`). Retenu ici pour la même raison que la
## bascule. UN par défaut : rien ne bouge ailleurs.
var _grossissement_de_l_image: float = 1.0
## Vitesse de l'image (voir `ralentir_l_image`) : un combattant qui tombe encaisse son sort au
## RALENTI. Remise à 1 à chaque mise en place de l'image : la vignette du duel est RÉUTILISÉE
## d'un coup à l'autre, sans ce retour un mort laisserait le duel suivant au ralenti.
var _vitesse_de_l_image: float = 1.0
var _etat: StringName = AnimationsDeCreature.REPOS
## Sprite sans son habillage (voir `cacher_les_infos`) : vrai quand la vignette ne montre QUE son
## image — le cas de la fenêtre d'un duel, qui range ses informations dans sa propre bande.
## Les repères restent comptés malgré tout (voir `_place_de_l_image`) : ils gardent à l'image la
## taille et la place réglées (le ×2,5 du duel, le resserrement des armes de corps à corps).
var _infos_cachees: bool = false


## Sans cadre : le cadre vient du THÈME du projet (`Assets/Themes/theme_osr.tres`, case « normal »
## d'un `Button`), remplacé par du VIDE pour TOUS ses états — sinon le survol, le clic ou le focus
## le font réapparaître. La vignette reste un BOUTON (le ciblage du combat en dépend) : seul son
## DESSIN disparaît.
func _ready() -> void:
	for etat in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(etat, StyleBoxEmpty.new())
	# La vignette se replace quand la mise en page bouge : les barres et les pastilles sont PLACÉES
	# par leur conteneur et changent de POSITION sans que la vignette change de taille.
	# `item_rect_changed` couvre la position ET la taille, là où `resized` ne verrait rien.
	for noeud in [portrait, bar_pv, bar_mp, hbox_effets]:
		var suivi := noeud as Control
		if suivi != null:
			suivi.item_rect_changed.connect(_placer_l_image)
	# Le nom et la position se lisent sur le décor : couleur claire et CONTOUR sombre, comme les
	# étiquettes du plateau tactique (mêmes réglages : `GameConstants.COULEUR_ETIQUETTE_HEROS`,
	# `CONTOUR_DES_ETIQUETTES`). Voir `teinter_le_nom`, seul endroit où ces étiquettes prennent couleur.
	teinter_le_nom(GameConstants.COULEUR_ETIQUETTE_HEROS)

## Couleur des deux étiquettes du haut (le nom et le rang), par la règle des étiquettes posées
## sur le décor : couleur claire + contour sombre (voir `GameConstants.CONTOUR_DES_ETIQUETTES`).
##
## La vignette est faite pour un héros, et c'est son défaut (vert) ; une FENÊTRE DE DUEL oppose les
## deux camps et la repeint pour un adversaire avec l'autre couleur du MÊME couple
## (`COULEUR_ETIQUETTE_ENNEMI`). Seul endroit où ces deux étiquettes prennent une couleur.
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

## Ce que la vignette montre, décidé par le mode :
##   • EN COMBAT (`en_combat = true`) : la CHAÎNE DE COMBAT (`get_sprite_classique()` — le sprite, et le
##     portrait en dernier recours) ;
##   • PARTOUT AILLEURS (bandeau du donjon, taverne) : son PORTRAIT, et rien d'autre.
## C'est l'APPELANT qui le dit, la MÊME vignette servant aux deux.
##
## `effectif` = nombre de créatures représentées : 0 pour un héros seul, sinon le nombre de VIVANTS
## d'une troupe (« Gobelin (4) », voir `GroupeEnnemis.get_texte_affichage`) ; un groupe entièrement
## tombé n'écrit aucun nombre. `montrer_le_rang` = la ligne « #2 » du rang dans l'ordre du tour, qu'un
## ÉCRAN DE COMBAT montre et qu'une fenêtre de duel omet.
##
## La vignette est la SEULE à savoir comment s'écrit une réserve ; une fenêtre qui range ses
## informations dans sa propre bande lui DEMANDE ce texte. Les PV empruntés se voient :
## « 27/20 (+15 temp.) ». `pv_a_montrer` = les PV d'AVANT le coup, pour que la baisse tombe à
## l'instant de l'impact ; `-1` (le défaut) veut dire « la réserve du moment ».
static func texte_des_pv(fiche: FicheEntite, pv_a_montrer: int = -1) -> String:
	if fiche == null:
		return ""
	var emprunt := fiche.get_pv_temporaires()
	var vie := fiche.pv_actuels if pv_a_montrer < 0 else pv_a_montrer
	return "%d/%d%s" % [
		vie, fiche.get_pv_max_totale(),
		"" if emprunt <= 0 else Traduction.texte("CARTE_HEROS_TEXTE_DES_PV_TEXT") % emprunt,
	]


## Les deux réserves s'écrivent pareil, sauf que la magie n'a pas d'emprunt : une créature sans
## magie écrit « 0/0 », et c'est à qui l'affiche de décider s'il montre la ligne.
static func texte_des_mp(fiche: FicheEntite) -> String:
	if fiche == null:
		return ""
	return "%d/%d" % [fiche.mp_actuels, fiche.get_mp_max_totale()]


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
		valeur_pv.text = texte_des_pv(fiche)
	if valeur_mp != null:
		valeur_mp.text = texte_des_mp(fiche)
		valeur_mp.modulate.a = 1.0 if fiche.get_mp_max_totale() > 0 else 0.0
		#valeur_mp.visible = (fiche.get_mp_max_totale() > 0)
	_rafraichir_effets(fiche)
	# APRÈS LES PASTILLES, JAMAIS AVANT : elles occupent une bande au-dessus des barres et l'image
	# doit s'arrêter au-dessus de ce qui est RÉELLEMENT DESSINÉ (voir `_place_de_l_image`). C'est
	# aussi le moment où une vignette qui grandit se replace.
	_placer_l_image()
	rappeler_la_teinte(fiche)


## Teinte que la vignette porte d'elle-même : grise dès que son personnage est tombé, blanche
## sinon. Seul endroit qui la décide : tout ce qui touche à la surbrillance passe par elle plutôt
## que d'écrire « blanc » à la main. `modulate` (le deuil) et `self_modulate` (l'éclat du héros
## actif, voir combat.gd) sont deux choses distinctes.
##
## Le deuil peut attendre l'IMPACT : dans un duel, les règles ont DÉJÀ appliqué les dégâts à
## l'ouverture de la fenêtre (voir `ActionsDeCombat.resoudre_un_coup`), la fiche est donc morte dès
## la PREMIÈRE image du duel. L'appelant qui sait QUAND le gris doit se voir (voir
## `PopupDuCoup.jouer_la_reaction_du_defenseur`) fait patienter la vignette : elle reste blanche et
## l'ordre de montrer le deuil lui est donné à l'instant du coup.
## Faux par défaut, remis à faux à chaque ouverture du duel : ailleurs, un mort est gris tout de suite.
var _deuil_differe: bool = false


func rappeler_la_teinte(fiche: FicheEntite) -> void:
	var tombe := fiche != null and not fiche.est_vivant() and not _deuil_differe
	modulate = Color(0.4, 0.4, 0.4) if tombe else Color.WHITE


## Fait attendre le deuil à cette vignette (voir `_deuil_differe`) : tant qu'il est différé, un
## personnage tombé garde sa teinte ordinaire. Simple porte, pas un réglage : qui la referme doit
## redemander la teinte (`rappeler_la_teinte`), qui donne alors la vraie réponse.
func differer_le_deuil(differe: bool = true) -> void:
	_deuil_differe = differe


## ==============================================================================
## ÉTATS EN COURS (pastilles)
## ==============================================================================

## Une pastille par état en cours : verte si elle aide, rouge si elle nuit, la couleur
## venant de l'effet lui-même (la Rage donne de la Force ET retire de la défense).
## Le détail complet est dans l'info-bulle de la vignette et sur la fiche.
func _rafraichir_effets(fiche: FicheEntite) -> void:
	if hbox_effets == null:
		return
	remplir_les_pastilles(hbox_effets, fiche)
	if fiche == null:
		return
	# L'info-bulle de la vignette dit tout : les pastilles sont trop petites pour ça, et
	# elles ne captent pas la souris (le clic doit ouvrir la fiche).
	tooltip_text = _infobulle_effets(fiche, fiche.get_effets_actifs())


## Pastilles d'état, dessinées ici et posées où l'on veut : la vignette est la SEULE à savoir
## dessiner un état en cours (sigle, couleur, cumul, survol), et une fenêtre qui range les états dans
## sa propre bande les lui DEMANDE.
##
## Le conteneur est vidé avant : une vignette réutilisée d'un coup à l'autre ne doit pas garder les
## états du coup précédent.
func remplir_les_pastilles(conteneur: HBoxContainer, fiche: FicheEntite) -> void:
	if conteneur == null:
		return
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()

	if fiche == null:
		return

	var effets := fiche.get_effets_actifs()
	for i in range(effets.size()):
		if i == NB_EFFETS_MAX:
			var reste := effets.size() - NB_EFFETS_MAX
			conteneur.add_child(_creer_pastille("+%d" % reste, COULEUR_AUTRE,
				Traduction.texte("CARTE_HEROS_PASTILLES_TEXT") % reste))
			break
		var entree: Dictionary = effets[i]
		# Un état sans effet (la cachette) n'est ni un bonus ni un malus : il prend la couleur NEUTRE,
		# posée par la clé « neutre » de `FicheEntite.get_effets_actifs`.
		var couleur := COULEUR_AUTRE
		if not bool(entree.get("neutre", false)):
			couleur = COULEUR_POSITIF if bool(entree.get("positif", false)) else COULEUR_NEGATIF
		# Le sigle dit combien de fois l'état s'est cumulé (« DRN×3 ») ; l'info-bulle lit
		# `entree.texte`, qui porte le « ×3 » ET le niveau d'effet.
		var sigle := str(entree.get("sigle", "?"))
		var instances := int(entree.get("instances", 1))
		if instances > 1:
			sigle += "×%d" % instances
		conteneur.add_child(_creer_pastille(sigle, couleur, _infobulle_effet(entree)))


## Le mot de la CHUTE : le nom de l'état que la fiche porte VRAIMENT et que le catalogue réserve aux
## morts (voir `Statuts.get_reserves_aux_morts` — la Mort, les Cendres…). « Mort » à défaut : des PV à
## zéro, c'est cela.
func _etat_de_chute(fiche: FicheEntite) -> String:
	for statut in Statuts.get_reserves_aux_morts():
		if statut != null and fiche.a_le_statut(statut.id):
			return statut.nom
	return Traduction.texte("COMMON_MORT_TEXT")


func _infobulle_effet(entree: Dictionary) -> String:
	var texte := str(entree.get("texte", ""))
	var description := str(entree.get("description", ""))
	var polarite := (
		Traduction.texte("COMMON_FAVORABLE_TEXT")
		if bool(entree.get("positif", false))
		else Traduction.texte("COMMON_SUBI_TEXT")
	)
	var phrase := "%s — %s" % [texte, polarite]
	if not description.is_empty():
		phrase += "\n" + description
	return phrase


func _infobulle_effets(fiche: FicheEntite, effets: Array[Dictionary]) -> String:
	# Un personnage tombé ne dit pas « aucun état en cours » : son état, c'est sa chute, et c'est la
	# première chose à lire au survol de son portrait. Le mot vient du CATALOGUE
	# (`Statuts.get_reserves_aux_morts`) et de ce que la fiche PORTE VRAIMENT : « Mort », « Cendres »…
	# Un mort qui ne porte encore aucun état du catalogue est dit « Mort » (PV à zéro).
	if not fiche.est_vivant():
		return "%s : %s" % [fiche.nom, _etat_de_chute(fiche)]
	if effets.is_empty():
		return Traduction.texte("CARTE_HEROS_INFOBULLE_EFFETS_TIP_EMPTY") % fiche.nom
	var lignes := PackedStringArray()
	lignes.append(Traduction.texte("CARTE_HEROS_INFOBULLE_EFFETS_TIP_ETATS_COURS") % fiche.nom)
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


## Fait regarder l'image dans l'autre sens. Seule porte de la bascule : l'appelant dit dans quel
## sens, la vignette s'en souvient (voir `image_retournee`) et la repose à chaque reconstruction de
## l'image — elle n'est donc jamais perdue par un simple `actualiser`.
func retourner_l_image(retourner: bool) -> void:
	image_retournee = retourner
	_appliquer_la_bascule()


## La bascule, sur le nœud qui la porte. `flip_h` existe sur les DEUX types d'image montés
## (`Sprite2D` et `AnimatedSprite2D`) mais pas sur `Node2D` : d'où les deux branches.
func _appliquer_la_bascule() -> void:
	if _image is Sprite2D:
		(_image as Sprite2D).flip_h = image_retournee
	elif _image is AnimatedSprite2D:
		(_image as AnimatedSprite2D).flip_h = image_retournee


## Décale l'image vers le centre de la fenêtre.
##
## La vignette ne décide pas : elle ne sait ni dans quel écran elle se trouve, ni de quel côté elle
## est posée. L'appelant donne le décalage en pixels — POSITIF vers la droite, donc négatif pour
## celle de droite — et zéro remet tout en place. Zéro par défaut : bandeau du donjon, taverne,
## écran de combat et duel à distance passent par le même placement sans décalage.
func decaler_l_image(decalage: float) -> void:
	_decalage_de_l_image = decalage
	_placer_l_image()


## Descend l'image dans sa place.
##
## La vignette ne décide pas, pas plus que pour le décalage : l'appelant donne la descente EN PIXELS
## D'ÉCRAN — positive vers le BAS — et zéro remet tout en place.
##
## C'est le SPRITE qui descend, pas la colonne : la vignette garde sa place dans son conteneur, donc
## les nombres d'une bande posée en dessous ne sont pas emportés. Dans un duel, la vignette ne
## montre que son image (`cacher_les_infos`). Zéro par défaut : rien d'autre ne bouge.
func descendre_l_image(descente: float) -> void:
	_descente_de_l_image = descente
	_placer_l_image()


## Grossit l'image au-delà de sa place.
##
## C'est un MULTIPLICATEUR posé APRÈS le calcul, pas un nouveau cadrage : `_placer_l_image` calcule
## d'abord l'échelle qui fait tenir l'image entre le nom et les barres, puis la multiplie par ce
## nombre. Une image grossie SORT de sa vignette et se dessine par-dessus le cadre — c'est ce qu'un
## duel de près montre, et c'est voulu. UN par défaut : rien d'autre ne bouge.
func grossir_l_image(grossissement: float) -> void:
	_grossissement_de_l_image = maxf(0.01, grossissement)
	_placer_l_image()


## Mise en scène de la vignette : elle seule choisit la règle d'échelle.
##
## La MÊME vignette montre deux choses différentes, et la même image n'y a pas la même taille :
##   • SUR LE TERRAIN — combat classique, bandeau du donjon, taverne, gestion d'équipe : l'image
##     S'ADAPTE À SA PLACE, et rien de plus ;
##   • DANS UN DUEL — fenêtre d'un coup : les planches du dépôt FE empaient tout leur canevas
##     (267 px de large chez le chevalier à la lance, dont un corps de 25), donc l'image est
##     multipliée (`GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`), et son débordement est
##     voulu : une arme longue doit se voir, pas rapetisser son porteur.
## La règle vit ici et non chez les appelants : sinon chaque écran doit penser à formuler le
## grossissement.
enum MiseEnScene {
	SUR_LE_TERRAIN,   ## L'image s'adapte à sa place : la valeur de tous les écrans, le duel excepté.
	DANS_UN_DUEL,     ## La figure est grossie comme dans la fenêtre d'un coup, et peut déborder de sa vignette.
}


## Choisit la mise en scène de cette vignette (voir `MiseEnScene`) : seule porte pour la taille
## d'un combattant. Une vignette de terrain la redemande pour revenir à la normale après avoir
## servi dans un duel, la vignette du duel étant RÉUTILISÉE d'un coup à l'autre.
##
## Elle ne fait QUE l'échelle : le décalage (`decaler_l_image`) et la descente (`descendre_l_image`)
## restent des demandes de l'appelant, qui dépendent de la composition de son écran.
func regler_la_mise_en_scene(mise_en_scene: MiseEnScene) -> void:
	# Elle est retenue, comme le grossissement qu'elle porte : elle choisit la RÈGLE D'ÉCHELLE dans
	# `_placer_l_image` et doit survivre aux rafraîchissements, qui recréent l'image.
	_mise_en_scene = mise_en_scene
	grossir_l_image(1.0 if mise_en_scene == MiseEnScene.SUR_LE_TERRAIN \
		else GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL)


## Ne montre que le sprite : efface l'HABILLAGE — nom, position, barres, valeurs, pastilles d'état
## — et ne laisse que l'image. C'est la fenêtre d'un duel qui décide.
##
## Elle ne change pas la taille de l'image : les repères effacés restent comptés
## (`_place_de_l_image`), donc une image réglée (le ×2,5 du duel, le resserrement des corps à corps)
## garde sa taille et sa place.
## Piège : elle les rend INVISIBLES, elle ne les cache pas — un Control caché sort de la mise en
## page de son conteneur et la place de l'image se réduirait à un pixel.
## Restent son image, ses outils (geste, bascule, échelle, cadence) et son bouton.
func cacher_les_infos() -> void:
	_infos_cachees = true
	# La liste ne contient que l'HABILLAGE, jamais `portrait`, parent de l'image : une opacité nulle
	# dessus éteindrait le sprite avec les informations (`modulate` se multiplie vers le bas de l'arbre).
	for noeud in [label_nom, label_pos, bar_pv, bar_mp, valeur_pv, valeur_mp, hbox_effets]:
		var controle := noeud as Control
		if controle != null:
			controle.modulate.a = 0.0
	_placer_l_image()


## La vignette montre-t-elle seulement son image ? (voir `cacher_les_infos`)
func a_les_infos_cachees() -> bool:
	return _infos_cachees


## Règle la vitesse de l'image.
##
## `speed_scale` est celui de la scène et vaut 1 partout ailleurs : c'est la porte qu'`EffetsVisuels.jouer`
## emprunte pour ses effets, donc une vitesse se règle de la même façon dans tout le jeu. 1 vaut la
## cadence de la planche, moins vaut plus lent. Elle sert à la cadence du duel (voir
## `GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL`) et au ralenti d'un mort, qui la divise encore.
## Sans série (un portrait), il n'y a rien à régler et l'appel ne fait rien, comme `jouer_le_geste`.
func regler_la_vitesse_de_l_image(vitesse: float) -> void:
	_vitesse_de_l_image = clampf(vitesse, 0.05, 4.0)
	if not (_image is AnimatedSprite2D):
		return
	# On passe par la règle partagée du jeu (`EffetsVisuels.regler_la_vitesse`), celle qu'empruntent le
	# plateau et l'écran classique : elle sait régler une animation d'images, un lecteur d'animations
	# et les deux sortes de particules.
	#
	# Elle MULTIPLIE (`*=`), comme l'échelle : on repart donc de la vitesse d'origine avant de poser la
	# nôtre, sinon chaque ouverture de la fenêtre remultiplierait la précédente.
	(_image as AnimatedSprite2D).speed_scale = 1.0
	EffetsVisuels.regler_la_vitesse(_image, _vitesse_de_l_image)


## ==============================================================================
## L'IMAGE DE LA VIGNETTE : CE QU'ELLE MONTRE, ET OÙ ELLE SE POSE
## ==============================================================================

## LA VIGNETTE EST L'IMAGE DE COMBAT D'UN HÉROS dans l'écran de combat : elle suit la règle des
## emplacements des monstres (voir `Combat._accorder_l_animation_du_slot`) — une image fixe se pose
## telle quelle, une FICHE QUI APPORTE UNE SÉRIE fait naître un `AnimatedSprite2D` qui joue ses clips.
## Hors combat, rien ne se joue : le bandeau du donjon montre le portrait (voir `actualiser`).
## On retire sa texture à la vignette, on ne la cache JAMAIS : un Control caché ne réserve plus sa
## place dans son conteneur et la vignette se réduirait à ses marges.
##
## Fait jouer un geste à cette vignette.
##
## Seule porte de l'animation : l'appelant dit l'ÉTAT voulu (`&"attack"`, `&"dodge"`, `&"die"`…) et la
## vignette s'en remet à `AnimationsDeCreature` pour trouver le clip — synonymes français, variantes et
## repli au repos compris. Aucun écran n'a donc à connaître un nom de clip (voir
## `AnimationsDeCreature.FAMILLES`).
## Sans série, il n'y a rien à jouer : l'appel ne fait rien (cas normal du bandeau du donjon).
func jouer_le_geste(etat: StringName) -> void:
	if not (_image is AnimatedSprite2D):
		return
	_animer(etat)


## Durée du geste que cette vignette joue en ce moment, en SECONDES RÉELLES, cadence comprise : les
## durées des images sont celles de la planche et `speed_scale` les étire. Un duel ralenti attend donc
## plus longtemps son impact, comme l'animation qu'il regarde.
##
## Rend 0 quand il n'y a rien à mesurer (image fixe, série sans images, cadence nulle) : l'appelant
## n'a rien à attendre, et le coup porte tout de suite.
func duree_du_geste_en_cours() -> float:
	if not (_image is AnimatedSprite2D):
		return 0.0
	var animee := _image as AnimatedSprite2D
	if animee.sprite_frames == null or not animee.sprite_frames.has_animation(animee.animation):
		return 0.0
	var total := 0.0
	for i in range(animee.sprite_frames.get_frame_count(animee.animation)):
		total += animee.sprite_frames.get_frame_duration(animee.animation, i)
	var cadence := animee.speed_scale if animee.speed_scale > 0.0 else 1.0
	return total / cadence


## La série que cette vignette joue en ce moment, ou `null` quand elle n'en a pas (portrait, image
## fixe).
##
## C'est la vignette qui la donne : la série est le seul objet qui sait où le coup d'un geste tombe
## (voir `AnimationsDeCreature.part_du_coup_mesuree`), et la vignette est la seule à la tenir.
## Rend `null` sur une image fixe, comme `duree_du_geste_en_cours` et `sait_jouer`.
func serie_en_cours() -> SpriteFrames:
	if not (_image is AnimatedSprite2D):
		return null
	return (_image as AnimatedSprite2D).sprite_frames


## Cette vignette sait-elle jouer cet état, au mot près ?
##
## La vignette est la seule à tenir la série : un écran qui veut jouer un geste PRÉCIS (le raté d'un
## coup) doit savoir s'il existe, au lieu de le demander à l'aveugle et de voir la règle retomber sur
## le repos (un raté qui fait s'asseoir le combattant).
##
## Rend faux sans série ou pour un état que la série ne porte pas, y compris les états de réaction
## (voir `AnimationsDeCreature.ETATS_DE_REACTION`). Le mot doit être EXACT : une VARIANTE ne compte
## pas — `sait_jouer(&"attack")` est faux sur une série qui n'a qu'`attack_critical`.
func sait_jouer(etat: StringName) -> bool:
	if not (_image is AnimatedSprite2D):
		return false
	var animee := _image as AnimatedSprite2D
	if animee.sprite_frames == null:
		return false
	return AnimationsDeCreature.nom_de(animee.sprite_frames, etat) == etat


func _accorder_l_image(fiche: FicheEntite, en_combat: bool) -> void:
	if portrait == null or fiche == null:
		return
	# La vitesse repart à 1 à chaque mise en place : la vignette d'un duel est RÉUTILISÉE d'un coup à
	# l'autre et le ralenti d'un mort (voir `ralentir_l_image`) ne vaut que pour le coup qu'on vient
	# de voir. La taille et le décalage ne sont pas remis ici : ils appartiennent à l'appelant, qui les
	# redemande à chaque ouverture.
	_vitesse_de_l_image = 1.0
	var image := fiche.get_sprite_classique() if en_combat else fiche.get_portrait()
	var serie := AnimationsDeCreature.serie_de(fiche, false) if en_combat else null
	var animee := serie != null
	# Le type du nœud suit la fiche : une vignette qui montre un personnage animé puis un autre qui ne
	# l'est pas (ou l'inverse) change de nœud — un `AnimatedSprite2D` sans série ne dessine rien, et un
	# `Sprite2D` ne joue aucun clip.
	if _image != null and (_image is AnimatedSprite2D) != animee:
		# On le retire de l'arbre tout de suite (il porte le nom « ImagePerso ») : laissé en place
		# jusqu'à la fin de la frame, il serait trouvé À LA PLACE DU NOUVEAU.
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
		# La vitesse retenue est reposée sur le nœud : elle vient d'être remise à 1 plus haut, et
		# l'écrire ici couvre les deux cas — le nœud qui vient de naître et celui qu'on réutilise.
		sprites.speed_scale = _vitesse_de_l_image
		_animer(AnimationsDeCreature.REPOS)
	elif _image is Sprite2D:
		(_image as Sprite2D).texture = image
	# Sa couleur de tissu : une vignette est un sprite comme un autre, le duel montre donc un chevalier
	# rouge si sa fiche le dit. APRÈS les deux branches ci-dessus : le matériau se pose sur le nœud,
	# quel qu'il soit (animé ou image fixe).
	AnimationsDeCreature.appliquer_la_palette(_image, fiche)
	portrait.texture = null
	_placer_l_image()


## ==============================================================================
## OÙ SE POSE L'IMAGE : AU-DESSUS DES BARRES, ET CENTRÉE
## ==============================================================================

## Place de l'image dans la vignette.
##
## L'image prend TOUTE LA LARGEUR et vit ENTRE DEUX REPÈRES : le BAS du nom (et de la position, posés
## au-dessus d'elle) et le HAUT de ce qui est dessiné en bas — les deux barres. `_placer_l_image` la
## centre ensuite dans ce rectangle. Les barres sont des OVERLAYS posés PAR-DESSUS l'image : une image
## ajustée à la vignette ENTIÈRE disparaîtrait derrière elles. Leur position réelle se lit en
## coordonnées d'écran, seul le conteneur sachant où ils tombent.
##
## La place ne dépend que des barres, jamais des pastilles d'état : celles-ci sont des CALQUES (leur
## conteneur porte `z_index = 6`, fond translucide comme les barres), dessinées par-dessus, et leur
## apparition ne déplace donc pas l'image d'un pixel.
func _place_de_l_image() -> Rect2:
	var haut := portrait.global_position.y
	# Le NOM EST AU-DESSUS : l'image commence SOUS lui et ne le traverse plus. Il compte même quand la
	# vignette ne montre que son image (`_infos_cachees`) : c'est ce qui garde à l'image sa place.
	# D'où `cacher_les_infos` qui rend invisible au lieu de cacher — un Control caché sort de la mise
	# en page et son rectangle ne veut plus rien dire.
	var dessus := 0.0
	if label_nom != null and label_nom.visible:
		dessus = label_nom.global_position.y + label_nom.size.y - haut
	var bas := portrait.size.y
	var barres: Array[Control] = [bar_pv, bar_mp]
	for barre in barres:
		if barre != null and barre.visible:
			bas = minf(bas, barre.global_position.y - haut)
	return Rect2(
		Vector2(0.0, dessus),
		Vector2(portrait.size.x, maxf(1.0, bas - dessus))
	)


## Pose l'image au CENTRE de la place qui lui revient (voir `_place_de_l_image`), à l'échelle qui l'y
## fait tenir SANS LA DÉFORMER — ce que faisait la vignette qu'elle remplace (`stretch_mode =
## STRETCH_KEEP_ASPECT_CENTERED`, réglé dans la scène).
##
## Ici le rectangle se déduit de la vignette ; un emplacement de monstre reçoit le sien de
## `DispositionCombat` (voir `Combat._placer_l_animation_du_slot`).
func _placer_l_image() -> void:
	if _image == null or portrait == null or not _image.visible:
		return
	var place := _place_de_l_image()
	var image := AnimationsDeCreature.image_courante(_image)
	if image == null:
		return
	var sienne := image.get_size()
	if sienne.x <= 0.0 or sienne.y <= 0.0:
		return
	# Le grossissement se pose après l'échelle qui fait tenir l'image dans sa place : un combattant
	# grossi déborde donc de sa vignette au lieu d'y être écrasé (voir `grossir_l_image`). Il vaut 1
	# partout sauf dans la fenêtre d'un duel.
	#
	# Ce n'est pas la fenêtre de la classe qui est mise à l'échelle, mais une fenêtre de RÉFÉRENCE
	# (voir `GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS`) : sinon la classe dont l'arme a la plus
	# longue portée était la plus petite (cadre du chevalier : 267 px pour un corps de 70).
	# Deux modes d'affichage, chacun sa règle (voir `MiseEnScene`) :
	#   • SUR LE TERRAIN : le DESSIN remplit tout ce qui reste, posé sur les barres (on tient le dessin,
	#     PAS la fenêtre de la planche — voir `AnimationsDeCreature.boite_du_dessin`) ;
	#   • DANS UN DUEL (`PopupDuCoup`) : la vignette ne sert que d'animation (infos cachées), c'est la
	#     fenêtre de RÉFÉRENCE (126×101, la planche du Warrior) qui tient dans la place.
	# L'échelle se pose AVANT la position : le recentrage du corps est donné en pixels d'IMAGE.
	var ajustement: float
	if _mise_en_scene == MiseEnScene.DANS_UN_DUEL:
		ajustement = minf(
			place.size.x / GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS.x,
			place.size.y / GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS.y
		)
	else:
		var dessin := AnimationsDeCreature.boite_du_dessin(_image)
		# Un dessin qu'on ne sait pas mesurer (image sans pixel, série sans image) retombe sur sa propre
		# fenêtre : la vignette se place alors comme avant que la boîte du dessin existe.
		ajustement = minf(place.size.x / dessin.x, place.size.y / dessin.y) \
			if dessin.x > 0.0 and dessin.y > 0.0 \
			else minf(place.size.x / sienne.x, place.size.y / sienne.y)
	_image.scale = Vector2.ONE * ajustement * _grossissement_de_l_image
	# C'EST LE CORPS QUI SE POSE SUR LA PLACE, PAS LE CADRE : la fenêtre d'une planche FE contient tout le
	# champ d'action de l'arme (267 px de large pour le chevalier à la lance, dont un corps de 25), donc
	# centrer l'IMAGE posait le PERSONNAGE jusqu'à 65 px d'image à côté de sa place. La mesure vit dans
	# la RÈGLE, avec les animations (`AnimationsDeCreature.decalage_du_corps`).
	#
	# Le SIGNE SUIT LA BASCULE : un cadre retourné est mis en miroir autour de son centre, donc un corps à
	# gauche du centre se retrouve à droite. Le décalage se compte dans le sens du dessin et change de
	# signe avec lui.
	#
	# C'est l'ancrage de la CLASSE DE RÉFÉRENCE qui est visé, pas le centre de la place : on retranche la
	# référence (voir `GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE`), la classe validée se pose
	# exactement où elle était et les autres viennent à son corps.
	var corps := AnimationsDeCreature.decalage_du_corps(_image) \
		- GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.x
	# La HAUTEUR, elle, c'est le SOL : la mesure n'est pas le centre de la silhouette mais la dernière
	# ligne des colonnes du corps (voir `decalage_vertical_des_pieds`), deux figures de tailles
	# différentes centrées l'une sur l'autre posant leurs pieds à des hauteurs différentes.
	# Elle ne change pas de signe quand l'image est retournée : un miroir horizontal ne touche pas aux
	# hauteurs (contrairement à `corps`).
	var pieds := AnimationsDeCreature.decalage_vertical_des_pieds(_image) \
		- GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.y
	# La descente demandée se pose ici, EN PIXELS D'ÉCRAN (voir `descendre_l_image`) : ajoutée APRÈS la
	# multiplication par l'échelle, comme le décalage horizontal.
	# La mise en scène décide aussi de la position, pour la même raison que l'échelle : l'ancrage du corps
	# et des pieds (voir `decalage_du_corps` et `decalage_vertical_des_pieds`) est né du duel, où deux
	# combattants se tiennent sur le même sol. Sur le terrain, la figure se pose simplement au centre de la
	# place qui lui reste (voir `MiseEnScene`).
	if _mise_en_scene == MiseEnScene.DANS_UN_DUEL:
		_image.position = place.get_center() + Vector2(
			_decalage_de_l_image + corps * _image.scale.x * (-1.0 if image_retournee else 1.0),
			_descente_de_l_image + pieds * _image.scale.y
		)
	else:
		_image.position = place.get_center() + Vector2(_decalage_de_l_image, _descente_de_l_image)


## Met la vignette dans un état : « attaque » quand le personnage frappe, « douleur » quand il encaisse
## — le combat le demande, comme pour les monstres (`Combat._animer_l_entite`).
##
## Sans série, rien ne se passe : un personnage sans animation ne perd rien.
func animer(etat: StringName) -> void:
	_animer(etat)


func _animer(etat: StringName) -> void:
	if not (_image is AnimatedSprite2D):
		return
	var animee_node := _image as AnimatedSprite2D
	if animee_node.sprite_frames == null:
		return
	# Même état déjà en cours : on le note quand même (c'est lui qui décide de la retombée au repos),
	# mais le clip n'est pas relancé — voir `AnimationsDeCreature.jouer_sur`.
	var changee := AnimationsDeCreature.jouer_sur(animee_node, etat)
	_etat = etat
	if changee:
		_placer_l_image()


## Un geste passager retombe au repos tout seul (voir `AnimationsDeCreature.est_passager`) : un coup porté
## ou encaissé ne laisse pas le personnage figé dans sa posture. Un état qui n'est pas passager y reste.
func _sur_animation_terminee() -> void:
	if not AnimationsDeCreature.est_passager(_etat):
		return
	_animer(AnimationsDeCreature.REPOS)
