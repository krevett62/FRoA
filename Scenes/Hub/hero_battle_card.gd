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
## ⭐⭐⭐ LA DESCENTE DE L'IMAGE DANS SA PLACE (23 déc. 2026, demande de l'auteur sur une capture de la fenêtre d'un duel :
## « on peut baisser les herocard qui affichent l'animation du sprite de 24px »).
##
## ⚠️⚠️ ELLE SE COMPTE EN PIXELS D'ÉCRAN, comme `_decalage_de_l_image` et contrairement aux mesures du cadrage (qui sont
## en pixels d'image) : elle se pose APRÈS le grossissement (voir `_placer_l_image`), donc elle vaut ce qu'on mesure sur
## une capture. La multiplier par l'échelle du duel la rendrait dépendante d'un réglage qui n'a rien à voir avec elle.
##
## ⚠️ ELLE EST RETENUE ICI, comme la bascule et le décalage, et pour la même raison : `_accorder_l_image` RECRÉE l'image
## quand la fiche change de nature (un `Sprite2D` devient `AnimatedSprite2D`, et l'inverse), et une descente posée à la
## main sur le nœud serait perdue au premier rafraîchissement.
##
## ⚠️ Zéro par défaut : le bandeau du donjon, la taverne et l'écran de combat passent par le même placement sans jamais
## demander de descente.
var _descente_de_l_image: float = 0.0
## ⭐⭐⭐⭐⭐ LA MISE EN SCÈNE DE CETTE VIGNETTE (24 déc. 2026, voir `MiseEnScene`) : elle décide de la RÈGLE D'ÉCHELLE,
## pas seulement du grossissement — la figure remplit sa place sur le terrain, une fenêtre de référence tient dans un duel.
## ⚠️ Retenue ici comme la bascule, le décalage et la descente, et pour la même raison : `_accorder_l_image` RECRÉE
## l'image quand la fiche change de nature, et l'échelle se recalcule à chaque placement.
var _mise_en_scene: MiseEnScene = MiseEnScene.SUR_LE_TERRAIN
## ⭐⭐⭐ LE GROSSISSEMENT DE L'IMAGE AU-DELÀ DE SA PLACE (22 déc. 2026, voir `grossir_l_image`) : la fenêtre d'un duel
## grossit ses deux combattants, qui y paraîtraient minuscules (leur planche contient tout le champ d'action de leur
## arme, voir `GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`). ⚠️ Retenu ici comme la bascule et le décalage, et
## pour la même raison : `_accorder_l_image` RECRÉE l'image quand la fiche change de nature.
## ⚠️ UN par défaut, donc rien ne bouge ailleurs — bandeau, taverne, écran de combat.
var _grossissement_de_l_image: float = 1.0
## ⭐⭐⭐ LA VITESSE DE L'IMAGE (22 déc. 2026, voir `ralentir_l_image`) : un combattant qui tombe encaisse son sort au
## RALENTI. ⚠️ Remis à 1 à chaque mise en place de l'image, parce que la vignette du duel est RÉUTILISÉE d'un coup à
## l'autre : sans ce retour, un mort laisserait le duel suivant au ralenti.
var _vitesse_de_l_image: float = 1.0
var _etat: StringName = AnimationsDeCreature.REPOS
## ⭐⭐⭐ LE SPRITE SANS SON HABILLAGE (22 déc. 2026, voir `cacher_les_infos`) : vrai quand la vignette ne montre QUE son
## image — le cas de la fenêtre d'un duel, qui range ses informations dans sa propre bande (demande de l'auteur :
## « dans cette fenêtre ce serait bien d'avoir uniquement le sprite et d'afficher les infos ailleurs »).
## ⚠️⚠️ LES REPÈRES RESTENT COMPTÉS MALGRÉ TOUT (voir `_place_de_l_image`) : c'est ce qui garde à l'image la taille et
## la place que l'auteur a réglées à l'œil (le ×2,5 du duel, le resserrement des armes de corps à corps).
var _infos_cachees: bool = false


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
## ⭐⭐⭐ CE QU'UNE RÉSERVE ÉCRIT (22 déc. 2026, demande de l'auteur : « afficher les infos ailleurs ») : la vignette est
## la SEULE à savoir comment s'écrit une réserve, et une fenêtre qui range ses informations dans sa propre bande n'a donc
## pas à réinventer ce texte — elle le LUI DEMANDE. C'est ce qui évite les deux écritures d'une même réserve, dont l'une
## finirait par oublier les PV empruntés.
##
## ⭐ LES PV EMPRUNTÉS SE VOIENT : « 27/20 (+15 temp.) ». Sans ce mot, une réserve au-dessus de son maximum passerait
## pour un bug — et l'échéance qui la reprend, pour un vol.
## ⭐⭐ LES PV D'AVANT LE COUP SE MONTRE AUSSI (`pv_a_montrer`, 22 déc. 2026) : la fenêtre d'un duel affiche la vie de sa
## cible telle qu'elle était AVANT que le coup porte, pour que la baisse tombe à l'instant de l'impact — et c'est cette
## porte qui l'écrit, parce que personne d'autre ne connaît les PV empruntés « (+15 temp.) ».
## ⚠️ `-1` (le défaut) veut dire « la réserve du moment » : partout ailleurs, rien ne change.
static func texte_des_pv(fiche: FicheEntite, pv_a_montrer: int = -1) -> String:
	if fiche == null:
		return ""
	var emprunt := fiche.get_pv_temporaires()
	var vie := fiche.pv_actuels if pv_a_montrer < 0 else pv_a_montrer
	return "%d/%d%s" % [
		vie, fiche.get_pv_max_totale(),
		"" if emprunt <= 0 else " (+%d temp.)" % emprunt,
	]


## ⚠️ LES DEUX RÉSERVES S'ÉCRIVENT PAREIL, à ceci près que la magie n'a pas d'emprunt : une créature sans magie écrit
## « 0/0 », et c'est à qui l'affiche de décider s'il montre la ligne.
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
##
## ⭐⭐⭐⭐⭐ ET LE DEUIL PEUT ATTENDRE L'IMPACT (24 déc. 2026, défaut signalé par l'auteur : « un personnage qui meurt
## sur une attaque est grisé dès le DÉBUT de l'action, avant d'avoir reçu le coup fatal »).
##
## ⚠️⚠️ DANS UN DUEL, LE GRIS NE PEUT PAS SE DÉCIDER TOUT SEUL : les règles ont DÉJÀ appliqué les dégâts quand la fenêtre
## s'ouvre (voir `ActionsDeCombat.resoudre_un_coup`), donc la fiche est morte dès la PREMIÈRE image du duel — et cette
## porte, qui relit `est_vivant()`, annonçait la chute avant même que la hache descende.
## ⇒ L'appelant qui sait QUAND elle doit se voir (voir `PopupDuCoup.jouer_la_reaction_du_defenseur`) fait patienter la
## vignette : elle reste blanche, et l'ordre de montrer le deuil lui est donné à l'instant du coup.
##
## ⚠️ FAUX PAR DÉFAUT, ET REMIS À FAUX À CHAQUE OUVERTURE DU DUEL : c'est ce qui garantit que rien d'autre ne change —
## le bandeau du donjon, la taverne et l'écran de combat n'attendent rien, et un mort y est gris tout de suite.
var _deuil_differe: bool = false


func rappeler_la_teinte(fiche: FicheEntite) -> void:
	var tombe := fiche != null and not fiche.est_vivant() and not _deuil_differe
	modulate = Color(0.4, 0.4, 0.4) if tombe else Color.WHITE


## ⭐⭐⭐⭐⭐ FAIRE ATTENDRE LE DEUIL À CETTE VIGNETTE (24 déc. 2026, voir `_deuil_differe`) : tant qu'il est différé, un
## personnage tombé garde sa teinte ordinaire au lieu d'être grisé d'avance.
##
## ⚠️⚠️ C'EST UNE PORTE, PAS UN RÉGLAGE : elle ne décide RIEN de la mort — elle dit seulement que ce n'est pas encore
## l'heure de la montrer. Qui la referme doit redemander la teinte (`rappeler_la_teinte`), puisque c'est LUI qui a la
## fiche, et c'est alors la vraie réponse qui s'affiche : blanche pour un vivant, grise pour un mort.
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


## ⭐⭐⭐ LES PASTILLES D'ÉTAT, DESSINÉES ICI ET POSÉES OÙ L'ON VEUT (22 déc. 2026, demande de l'auteur sur la fenêtre
## d'un duel : « afficher les infos ailleurs »). La vignette reste la SEULE à savoir dessiner un état en cours — son
## sigle, sa couleur, ce qu'il cumule, ce que dit son survol — et une fenêtre qui range les états dans sa propre bande
## les lui DEMANDE, au lieu d'en inventer une deuxième sorte.
##
## ⚠️ LE CONTENEUR EST VIDÉ AVANT : c'est une remise à zéro, jamais un ajout — une vignette réutilisée d'un coup à
## l'autre ne doit pas garder les états du coup précédent.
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
		conteneur.add_child(_creer_pastille(sigle, couleur, _infobulle_effet(entree)))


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


## ⭐⭐⭐ DESCENDRE L'IMAGE DANS SA PLACE (23 déc. 2026, demande de l'auteur sur la fenêtre d'un duel : « on peut baisser
## les herocard qui affichent l'animation du sprite de 24px »).
##
## ⚠️⚠️ CE N'EST PAS LA VIGNETTE QUI DÉCIDE, pas plus que pour le décalage : elle ne sait ni dans quel écran elle est
## posée, ni à quelle hauteur cette fenêtre veut ses combattants. L'appelant donne la descente EN PIXELS D'ÉCRAN —
## positive vers le BAS —, et zéro remet tout en place.
##
## ⚠️ C'EST LE SPRITE QUI DESCEND, PAS LA COLONNE : la vignette garde sa place dans son conteneur, donc les nombres
## d'une bande posée en dessous ne sont pas emportés. Dans un duel la vignette ne montre que son image
## (`cacher_les_infos`), donc l'œil voit bien la carte descendre — c'est la même chose à l'écran, sans le dégât.
##
## ⭐ LA VALEUR PAR DÉFAUT EST ZÉRO, ET C'EST CE QUI GARANTIT QUE RIEN D'AUTRE NE BOUGE : le bandeau du donjon, la
## taverne et l'écran de combat passent tous par le même placement sans jamais demander de descente.
func descendre_l_image(descente: float) -> void:
	_descente_de_l_image = descente
	_placer_l_image()


## ⭐⭐⭐ GROSSIR L'IMAGE AU-DELÀ DE SA PLACE (22 déc. 2026, demande de l'auteur : « c'est sûr que maintenant c'est très
## petit, peut-on mettre une proportion x2.5 (comme on a fait pour les vfx dans les autres modes entre x2/x3 en
## fonction) »).
##
## ⚠️⚠️ C'EST UN MULTIPLICATEUR POSÉ APRÈS LE CALCUL, PAS UN NOUVEAU CADRAGE : `_placer_l_image` calcule d'abord
## l'échelle qui fait tenir l'image entre le nom et les barres, puis la multiplie par ce nombre. Une image grossie SORT
## donc de sa vignette et se dessine par-dessus le cadre — c'est ce qu'un duel de près montre, et c'est voulu.
##
## ⚠️ LA VALEUR PAR DÉFAUT EST 1, ET C'EST CE QUI GARANTIT QUE RIEN D'AUTRE NE BOUGE : le bandeau du donjon, la
## taverne et l'écran de combat passent par le même placement sans jamais demander de grossissement.
func grossir_l_image(grossissement: float) -> void:
	_grossissement_de_l_image = maxf(0.01, grossissement)
	_placer_l_image()


## ⭐⭐⭐⭐⭐ LA VIGNETTE SAIT DANS QUELLE MISE EN SCÈNE ELLE SERT, ET C'EST ELLE QUI CHOISIT L'ÉCHELLE (24 déc. 2026,
## décision de l'auteur : « les deux affichages utilisent la herobattlecard … en revanche en fonction du mode elle doit
## s'adapter les sprites ne sont pas les mêmes »).
##
## ⚠️⚠️ LA MÊME VIGNETTE MONTRE DEUX CHOSES DIFFÉRENTES, ET LA MÊME IMAGE N'Y A PAS LA MÊME TAILLE :
##   • SUR LE TERRAIN — l'écran de combat classique, le bandeau du donjon, la taverne, la gestion d'équipe : l'image
##     S'ADAPTE À SA PLACE, et rien de plus. C'est la règle du dessin, et l'auteur l'a gardée telle quelle ;
##   • DANS UN DUEL — la fenêtre d'un coup : les planches de combat du dépôt FE empaient tout leur canevas (267 px de
##     large chez le chevalier à la lance, dont un corps de 25), donc une image simplement ajustée à sa place n'y montre
##     qu'une petite figure au milieu de sa vignette. Elle est multipliée
##     (`GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`), et son débordement est voulu : une arme longue doit se
##     voir, pas rapetisser son porteur.
##
## ⚠️⚠️ LA RÈGLE VIT ICI, ET PLUS CHEZ LES APPELANTS, ET C'EST TOUT L'INTÉRÊT : le grossissement était une demande que
## chaque écran devait penser à formuler, et c'est précisément ce qui a laissé le combat classique avec des figures
## minuscules pendant que le duel les grossissait (défaut signalé par l'auteur le 24 déc. 2026 : « en mode classique
## désormais les sprites sont tous petits dans les herobattle cards »). Une vignette de duel le DIT maintenant, et la
## vignette s'en charge — les deux affichages partagent le même dessin sans partager le même réglage.
enum MiseEnScene {
	SUR_LE_TERRAIN,   ## L'image s'adapte à sa place : la valeur de tous les écrans, le duel excepté.
	DANS_UN_DUEL,     ## La figure est grossie comme dans la fenêtre d'un coup, et peut déborder de sa vignette.
}


## ⭐⭐⭐ CHOISIR LA MISE EN SCÈNE DE CETTE VIGNETTE (voir `MiseEnScene`, qui dit tout) : c'est la SEULE porte pour la
## taille d'un combattant, et elle n'est pas réservée au duel — une vignette de terrain peut la redemander pour revenir
## à la normale après avoir servi dans un duel, car la vignette du duel est RÉUTILISÉE d'un coup à l'autre.
##
## ⚠️ ELLE NE FAIT QUE L'ÉCHELLE : le décalage vers le centre (`decaler_l_image`) et la descente dans la vignette
## (`descendre_l_image`) restent des demandes de l'appelant, parce qu'ils dépendent de la composition de SON écran — pas
## de la nature du combattant qu'on montre.
func regler_la_mise_en_scene(mise_en_scene: MiseEnScene) -> void:
	# ⚠️ ELLE EST RETENUE, comme le grossissement qu'elle porte : c'est elle qui choisit la RÈGLE D'ÉCHELLE dans
	# `_placer_l_image`, et elle doit survivre aux rafraîchissements — l'image d'une vignette est recréée dès que la
	# fiche change de nature, et une vignette de duel est RÉUTILISÉE d'un coup à l'autre.
	_mise_en_scene = mise_en_scene
	grossir_l_image(1.0 if mise_en_scene == MiseEnScene.SUR_LE_TERRAIN \
		else GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL)


## ⭐⭐⭐ NE MONTRER QUE LE SPRITE, ET RIEN D'AUTRE (22 déc. 2026, demande de l'auteur sur la fenêtre d'un duel : « dans
## cette fenêtre ce serait bien d'avoir uniquement le sprite et d'afficher les infos ailleurs »).
##
## Elle efface l'HABILLAGE de la vignette — le nom, la position, les barres, leurs valeurs et les pastilles d'état — et
## ne laisse que l'image. C'est la fenêtre qui décide, et elle est SEULE à le faire : partout ailleurs (le bandeau du
## donjon, la taverne, les portraits de l'écran classique) la vignette continue de tout montrer.
##
## ⚠️⚠️ ELLE NE CHANGE PAS LA TAILLE DE L'IMAGE, ET C'EST LE POINT DÉLICAT : les repères effacés restent comptés pour
## calculer la place (`_place_de_l_image`), donc une image réglée — le ×2,5 du duel, le resserrement des corps à corps —
## garde EXACTEMENT sa taille et sa position. Cacher les barres pour de bon ferait grandir l'image de moitié.
##
## ⚠️⚠️ ELLE LES REND INVISIBLES, ELLE NE LES CACHE PAS — ET C'EST TOUT LE PIÈGE : un Control CACHÉ sort de la mise en
## page de son conteneur, sa position n'est plus calculée, et la place de l'image — qui se mesure sur ces repères — se
## réduit alors à un pixel (l'image disparaît à l'écran). C'est la leçon que la vignette portait déjà pour sa texture
## (« on retire sa texture, on ne la cache JAMAIS »), et une opacité nulle laisse la mise en page intacte. LES REPÈRES
## RESTENT DONC COMPTÉS (voir `_place_de_l_image`), et l'image garde EXACTEMENT la taille et la place réglées par
## l'auteur — le ×2,5 du duel, le resserrement des armes de corps à corps.
##
## ⚠️ CE QUI RESTE DE LA VIGNETTE EST DONC SON IMAGE, ses outils (le geste, la bascule, l'échelle, la cadence) et son
## bouton — c'est le seul objet du projet qui sait animer un personnage dans une vignette, et c'est pour ça qu'une
## fenêtre de duel s'en sert au lieu de réinventer une série d'images.
func cacher_les_infos() -> void:
	_infos_cachees = true
	# ⚠️⚠️ LA LISTE NE CONTIENT QUE L'HABILLAGE : jamais `portrait`, qui est le PARENT de l'image — une opacité nulle
	# dessus éteindrait le sprite avec les informations (et un `modulate` se multiplie vers le bas de l'arbre).
	for noeud in [label_nom, label_pos, bar_pv, bar_mp, valeur_pv, valeur_mp, hbox_effets]:
		var controle := noeud as Control
		if controle != null:
			controle.modulate.a = 0.0
	_placer_l_image()


## La vignette montre-t-elle seulement son image ? (voir `cacher_les_infos`)
func a_les_infos_cachees() -> bool:
	return _infos_cachees


## ⭐⭐⭐ LA VITESSE DE L'IMAGE (22 déc. 2026, demandes de l'auteur : « sur un die, ralentir animation + flash » et
## « en combat les animations sont très rapides, il faut qu'on les ralentisse un peu »).
##
## ⚠️⚠️ `speed_scale` EST CELUI DE LA SCÈNE, ET IL VAUT 1 PARTOUT AILLEURS : c'est exactement la porte que
## `EffetsVisuels.jouer` emprunte pour ses effets (voir `Tests/test_vitesse_des_effets.gd`), donc une vitesse se règle
## de la même façon dans tout le jeu. **1 vaut la cadence de la planche, moins vaut plus lent.**
##
## ⚠️ ELLE SERT DONC À DEUX CHOSES : la cadence du duel (voir `GameConstants.VITESSE_DES_ANIMATIONS_DANS_LE_DUEL`) et
## le ralenti d'un mort, qui la divise encore. C'est pour ça qu'elle ne s'appelle pas « ralentir » : elle se règle,
## elle ne ralentit pas.
##
## ⚠️ SANS SÉRIE (une vignette qui montre un portrait), il n'y a rien à régler et l'appel ne fait rien — comme
## `jouer_le_geste`.
func regler_la_vitesse_de_l_image(vitesse: float) -> void:
	_vitesse_de_l_image = clampf(vitesse, 0.05, 4.0)
	if not (_image is AnimatedSprite2D):
		return
	# ⭐⭐⭐ ON PASSE PAR LA RÈGLE PARTAGÉE DU JEU (`EffetsVisuels.regler_la_vitesse`), celle qu'empruntent déjà le
	# plateau et l'écran classique : elle sait régler une animation d'images, un lecteur d'animations et les deux
	# sortes de particules — la réécrire ici serait une deuxième règle à faire diverger.
	#
	# ⚠️⚠️ ELLE MULTIPLIE (`*=`), comme l'échelle : ON REPART DONC DE LA VITESSE D'ORIGINE AVANT DE POSER LA NÔTRE.
	# Sans ce retour, chaque ouverture de la fenêtre remultiplierait la précédente — 0,65, puis 0,42, puis 0,27… et le
	# duel finirait au ralenti sans que rien ne le dise.
	(_image as AnimatedSprite2D).speed_scale = 1.0
	EffetsVisuels.regler_la_vitesse(_image, _vitesse_de_l_image)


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


## ⭐⭐⭐ COMBIEN DE TEMPS DURE LE GESTE QUE CETTE VIGNETTE JOUE EN CE MOMENT (22 déc. 2026, pour l'instant où un coup
## porte : la fenêtre d'un duel attend cet instant avant de faire réagir le défenseur, de baisser sa barre de vie et
## d'écrire son journal).
##
## ⚠️⚠️ ELLE REND DES SECONDES RÉELLES, CADENCE COMPRISE : les durées des images sont celles de la planche, et
## `speed_scale` les étire ou les resserre. Un duel ralenti attend donc PLUS LONGTEMPS son impact, exactement comme
## l'animation qu'il regarde — sans quoi le défenseur réagirait avant que la hache soit descendue.
##
## Rend 0 quand il n'y a rien à mesurer (une image fixe, une série sans images, une cadence nulle) : l'appelant n'a
## alors rien à attendre, et le coup porte tout de suite — c'est le cas de toutes les fiches sans série.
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


## ⭐⭐⭐ LA SÉRIE QUE CETTE VIGNETTE JOUE EN CE MOMENT, ou `null` quand elle n'en a pas (un portrait, une image fixe).
##
## ⚠️⚠️ C'EST LA VIGNETTE QUI LA DONNE, ET PERSONNE D'AUTRE : la série est le seul objet qui sait OÙ le coup d'un geste
## tombe (voir `AnimationsDeCreature.part_du_coup_mesuree` — la mesure est écrite dans la ressource par l'outil
## d'import), et la vignette est la seule à la tenir. Un écran qui la chercherait ailleurs se tromperait de série.
##
## ⚠️ Comme `duree_du_geste_en_cours` et `sait_jouer`, elle rend `null` sur une image fixe : il n'y a alors rien à
## mesurer, et l'appelant reste sur sa propre valeur.
func serie_en_cours() -> SpriteFrames:
	if not (_image is AnimatedSprite2D):
		return null
	return (_image as AnimatedSprite2D).sprite_frames


## ⭐⭐ CETTE VIGNETTE SAIT-ELLE JOUER CET ÉTAT, AU MOT PRÈS ? (22 déc. 2026, pour la fenêtre d'un duel : « je ne vois
## toujours pas d'esquive quand il devrait y en avoir une »).
##
## ⚠️⚠️ C'EST LA QUESTION QUE PERSONNE NE POUVAIT POSER AVANT : la vignette est la seule à tenir la série, et un écran
## qui veut jouer un geste PRÉCIS — le raté d'un coup, par exemple — doit savoir s'il existe, au lieu de le demander à
## l'aveugle et de voir la règle retomber sur le repos (un raté qui fait s'asseoir le combattant).
##
## Rend FAUX sans série (une image fixe ne joue rien), et faux pour un état que la série ne porte pas — y compris les
## états de réaction, qu'une planche peut parfaitement ignorer (voir `AnimationsDeCreature.ETATS_DE_REACTION`).
## ⚠️ LE MOT DOIT ÊTRE EXACT : une VARIANTE ne compte pas. `sait_jouer(&"attack")` est faux sur une série qui n'aurait
## qu'`attack_critical`, exactement comme la règle l'entend.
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
	# ⭐⭐⭐ LA VITESSE REPART À 1 À CHAQUE MISE EN PLACE (22 déc. 2026) : la vignette d'un duel est RÉUTILISÉE d'un coup
	# à l'autre, et le ralenti d'un mort (voir `ralentir_l_image`) vaut pour le coup qu'on vient de voir — pas pour
	# l'écran. ⚠️ Ce n'est pas la taille ni le décalage qu'on remet ici : eux appartiennent à l'appelant, qui les
	# redemande à chaque ouverture ; la vitesse, elle, ne se demande pas, elle se subit.
	_vitesse_de_l_image = 1.0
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
		# ⭐ LA VITESSE RETENUE EST REPOSÉE SUR LE NŒUD (22 déc. 2026) : elle vient d'être remise à 1 plus haut, et
		# l'écrire ici couvre les deux cas — le nœud qui vient de naître et celui qu'on réutilise.
		sprites.speed_scale = _vitesse_de_l_image
		_animer(AnimationsDeCreature.REPOS)
	elif _image is Sprite2D:
		(_image as Sprite2D).texture = image
	# ⭐⭐⭐⭐⭐ ET SA COULEUR DE TISSU (22 déc. 2026) : une vignette est un sprite comme un autre, et c'est la MÊME porte
	# qui décide — le duel montre donc un chevalier rouge si sa fiche le dit, exactement comme le plateau. ⚠️ APRÈS les
	# deux branches ci-dessus : le matériau se pose sur le nœud, quel qu'il soit (animé ou image fixe).
	AnimationsDeCreature.appliquer_la_palette(_image, fiche)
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
##
## ⚠️⚠️⚠️ LA PLACE DE L'IMAGE NE DÉPEND QUE DES BARRES, JAMAIS DES PASTILLES D'ÉTAT (22 déc. 2026, défaut signalé
## par l'auteur : « quand un personnage utilise l'action défense, son animation n'est plus alignée, elle part vers le
## fond de la scène »).
##
## ⭐⭐ CE QUI SE PASSAIT, MESURÉ DANS LA FENÊTRE D'UN DUEL AVANT DE CORRIGER : le bas de la place était pris sur ce
## qui est DESSINÉ le plus haut — les barres, ou les pastilles quand il y en avait une —, et la bande des pastilles
## étant plus haute, une créature qui gagnait un état voyait sa place passer de 200x130 à 200x101. L'image, centrée
## dans cette place, MONTRAIT donc de 14,5 px (90,0 -> 75,5) et, l'ajustement étant plus serré, RÉTRÉCISSAIT de
## 22 pour cent (échelle 3,218 -> 2,500) : le personnage partait vers le fond de la scène au moment précis où il se
## mettait en garde. Elle ne pouvait pas non plus se remettre en place toute seule — c'est l'existence de la
## pastille qui décidait, et une pastille disparaît à la fin de son tour.
##
## ⚠️⚠️ LES PASTILLES SONT DES CALQUES, PAS DES REPÈRES : elles se dessinent PAR-DESSUS (leur conteneur porte
## `z_index = 6`, et leur fond est translucide, comme celui des barres) — une image se pose donc contre les barres,
## et une pastille qui apparaît ne la déplace pas d'un pixel. C'est la règle de l'auteur, mot pour mot, du 17 déc.
## 2026 : « relever le sprite/cadre juste au-dessus des barres ». La version qui s'arrêtait aussi aux pastilles
## était une finesse ajoutée après coup, et c'est elle qui faisait sauter l'image.
func _place_de_l_image() -> Rect2:
	var haut := portrait.global_position.y
	# ⭐ LE NOM EST AU-DESSUS : l'image commence SOUS lui, et ne le traverse plus.
	# ⚠️⚠️ IL COMPTE MÊME QUAND LA VIGNETTE NE MONTRE QUE SON IMAGE (`_infos_cachees`) : c'est ce qui garde à l'image la
	# place qu'elle a quand on voit tout. C'est pour cela que `cacher_les_infos` rend invisible au lieu de cacher — un
	# Control caché sort de la mise en page, et son rectangle ne veut plus rien dire.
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
	var image := AnimationsDeCreature.image_courante(_image)
	if image == null:
		return
	var sienne := image.get_size()
	if sienne.x <= 0.0 or sienne.y <= 0.0:
		return
	# ⭐⭐⭐ ET LE GROSSISSEMENT SE POSE ICI (22 déc. 2026) : l'échelle ci-dessous est celle qui FAIT TENIR
	# l'image dans sa place, et celle-ci la multiplie — c'est ce qui fait qu'un combattant grossi déborde de sa
	# vignette au lieu d'y être écrasé (voir `grossir_l_image`). ⚠️ Il vaut 1 partout sauf dans la fenêtre d'un duel.
	#
	# ⭐⭐⭐⭐⭐ ET CE N'EST PLUS LA FENÊTRE DE LA CLASSE QU'ON FAIT TENIR, MAIS UNE FENÊTRE DE RÉFÉRENCE (22 déc. 2026,
	# décision de l'auteur : toutes les classes doivent être dessinées à la MÊME échelle de dessin, une monture restant
	# plus grande parce que son dessin l'est). ⚠️⚠️ Sans cela, la classe dont l'arme a la plus longue portée était la
	# plus petite : le cadre du chevalier fait 267 px de large (le javelot) pour un corps d'environ 70, donc mise à
	# l'échelle pour tenir ENTIÈRE, sa figure sortait à 42 px là où celle du Warrior en fait 49. Le Warrior, lui, ne bouge
	# pas d'un pixel : c'est SA fenêtre qui sert de référence (voir `GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS`).
	# ⚠️ LA CONTREPARTIE EST LE DÉBORDEMENT : une arme longue sort de sa place au lieu de rapetisser son porteur —
	# c'est déjà ce que font le grossissement du duel et son décalage vers le centre.
	#
	# ⚠️⚠️ ELLE SE POSE AVANT LA POSITION, ET C'EST NÉCESSAIRE DEPUIS LE 22 DÉC. 2026 : le recentrage du corps
	# (juste en dessous) se donne en pixels d'IMAGE, donc il a besoin de l'échelle pour devenir des pixels d'écran.
	# ⭐⭐⭐⭐⭐ LES DEUX MODES D'AFFICHAGE DE LA VIGNETTE, ET CHACUN SA RÈGLE (24 déc. 2026, décision de l'auteur : « tu
	# fais deux modes d'affichage dans l'appel de la battleherocard … tu ne peux pas simplement utiliser un mode ? si mode
	# X : affiche ainsi, si mode Y : affiche ainsi »).
	#
	# • SUR LE TERRAIN (standard/classique — l'écran de combat, le bandeau du donjon, la taverne, la gestion d'équipe) :
	#   LE DESSIN REMPLIT TOUT CE QU'IL RESTE, POSÉ SUR LES BARRES DE RÉSERVE. C'est la règle d'avant la fenêtre du duel,
	#   et l'auteur a demandé qu'elle revienne : la place va du bas du nom au haut des barres (voir `_place_de_l_image`),
	#   et l'image s'y tient entièrement, sans jamais les recouvrir. ⚠️ ON TIENT LE DESSIN, PAS LA FENÊTRE DE LA PLANCHE
	#   (`AnimationsDeCreature.boite_du_dessin`) : une planche FE fait 267×120 pour une figure d'une trentaine de pixels,
	#   donc tenir sa fenêtre réservait à la figure la part de ses marges transparentes — c'est le défaut vu en jouant.
	# • DANS UN DUEL (la fenêtre d'un coup : `PopupDuCoup`) : la vignette ne sert QUE d'animation — le nom, les barres et
	#   les pastilles sont cachés (`cacher_les_infos`) et redessinés sur la scène mère. C'est la fenêtre de RÉFÉRENCE
	#   (126×101, la planche du Warrior) qui tient dans la place, avec le grossissement de l'auteur : c'est ce rapport-là
	#   que le duel doit garder, et c'est lui qui a été réglé le 22 déc. (voir `MiseEnScene`).
	#
	# ⚠️ LE GROSSISSEMENT RESTE UN MULTIPLICATEUR POSÉ APRÈS, dans les deux cas : il vaut 1 partout sauf dans un duel.
	# Et l'échelle se pose AVANT la position, parce que l'ancrage du duel se donne en pixels d'image.
	var ajustement: float
	if _mise_en_scene == MiseEnScene.DANS_UN_DUEL:
		ajustement = minf(
			place.size.x / GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS.x,
			place.size.y / GameConstants.FENETRE_DE_REFERENCE_DES_COMBATTANTS.y
		)
	else:
		var dessin := AnimationsDeCreature.boite_du_dessin(_image)
		# ⚠️ UN DESSIN QU'ON NE SAIT PAS MESURER (une image sans pixel, une série sans image) RETOMBE SUR SA PROPRE
		# FENÊTRE : la vignette se place alors exactement comme avant que la boîte du dessin existe.
		ajustement = minf(place.size.x / dessin.x, place.size.y / dessin.y) \
			if dessin.x > 0.0 and dessin.y > 0.0 \
			else minf(place.size.x / sienne.x, place.size.y / sienne.y)
	_image.scale = Vector2.ONE * ajustement * _grossissement_de_l_image
	# ⭐⭐⭐⭐⭐ C'EST LE CORPS QUI SE POSE SUR LA PLACE, PAS LE CADRE (22 déc. 2026, défaut signalé par l'auteur : « le
	# sprite en combat se retrouve beaucoup trop près de l'adversaire »).
	#
	# ⚠️⚠️ LA FENÊTRE D'UNE PLANCHE FE CONTIENT TOUT LE CHAMP D'ACTION DE L'ARME : 267 px de large pour le chevalier à la
	# lance, dont un corps de 25. Centrer l'IMAGE posait donc le PERSONNAGE jusqu'à 65 px d'image à côté de sa place
	# (mesuré : 44 px pour la lance, 65 pour la hache, 27 dans l'autre sens pour l'épée) — soit 140 px à l'écran dans le
	# duel, c'est-à-dire un chevalier collé à son adversaire. La mesure vit dans la RÈGLE, avec les animations
	# (`AnimationsDeCreature.decalage_du_corps`), parce qu'elle ne dépend que de la planche, et la vignette n'a qu'à s'en
	# servir — c'est aussi ce qui la fera servir partout où une planche se centre un jour.
	#
	# ⚠️⚠️ LE SIGNE SUIT LA BASCULE, ET C'EST TOUT LE PIÈGE : un cadre retourné est mis en miroir AUTOUR DE SON CENTRE,
	# donc un corps qui se tenait à gauche du centre se retrouve à droite. Le décalage se compte donc dans le sens du
	# dessin, et il change de signe avec lui (mesuré : le chevalier attaquant est retourné, le défenseur non).
	#
	# ⭐⭐⭐⭐⭐ ET LA POSITION DE L'ANCRAGE DE LA CLASSE DE RÉFÉRENCE EST VISÉE, PAS LE CENTRE DE LA PLACE (22 déc. 2026,
	# correction de l'auteur : « tu avais pris le warrior en référence vu qu'il était correct pour aligner et mettre à
	# l'échelle les autres sprites. Là tu me dis que le warrior a bougé du coup quelle était ta référence pour aligner
	# les sprites ? »). ⚠️⚠️ ON RETRANCHE DONC LA RÉFÉRENCE (voir `GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE`) : la
	# classe validée se pose EXACTEMENT où elle était (son décalage devient nul), et les autres viennent à son corps.
	# ⚠️ Sans ce retrait, chaque image recentrait son propre corps — la référence bougeait donc de 14,5 px en hauteur
	# quand un chevalier n'en bougeait que 5, et les deux ne pouvaient pas s'aligner.
	var corps := AnimationsDeCreature.decalage_du_corps(_image) \
		- GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.x
	# ⭐⭐⭐⭐⭐ ET LA HAUTEUR, ELLE, C'EST LE SOL (22 déc. 2026, retour de l'auteur : « il faut que tu alignes les pieds,
	# pas le centre de la frame. Tous les sprites sont "posés" sur le même "sol" plat donc ce sont les pieds qui doivent
	# être alignés »). ⚠️⚠️ LA MESURE N'EST DONC PAS LE CENTRE DE LA SILHOUETTE MAIS LA DERNIÈRE LIGNE DES COLONNES DU
	# CORPS (voir `decalage_vertical_des_pieds`) : deux figures de tailles différentes centrées l'une sur l'autre posent
	# leurs pieds à des hauteurs différentes, ce qui se voit tout de suite — c'est ce qu'il a vu sur sa capture.
	# ⚠️ ELLE NE CHANGE PAS DE SIGNE QUAND L'IMAGE EST RETOURNÉE : un miroir horizontal ne touche pas aux hauteurs
	# (contrairement à `corps`, qui suit la bascule — voir juste au-dessus).
	var pieds := AnimationsDeCreature.decalage_vertical_des_pieds(_image) \
		- GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.y
	# ⭐⭐⭐⭐⭐ ET LA DESCENTE DEMANDÉE SE POSE ICI, EN PIXELS D'ÉCRAN (23 déc. 2026, voir `descendre_l_image`) : elle est
	# ajoutée APRÈS la multiplication par l'échelle, exactement comme le décalage horizontal juste au-dessus — une
	# descente qui se mesurerait sur une capture de la fenêtre doit valoir ce qu'on y a mesuré, et rien de plus.
	# ⭐⭐⭐⭐⭐ ET LA MISE EN SCÈNE DÉCIDE AUSSI DE LA POSITION, POUR LA MÊME RAISON QUE L'ÉCHELLE : l'ancrage du corps et
	# des pieds (voir `decalage_du_corps` et `decalage_vertical_des_pieds`) est né du duel, où deux combattants de classes
	# différentes se font face et doivent se tenir sur le même sol et à la bonne distance l'un de l'autre. ⚠️⚠️ SUR LE
	# TERRAIN, RIEN DE TOUT CELA : la figure se pose simplement au centre de la place qui lui reste, comme le faisaient le
	# bandeau du donjon et l'écran de combat avant la fenêtre du duel. C'est ce que l'auteur a demandé le 24 déc. 2026 :
	# « mode standard/classique : tout doit être comme avant dans CE mode ».
	if _mise_en_scene == MiseEnScene.DANS_UN_DUEL:
		_image.position = place.get_center() + Vector2(
			_decalage_de_l_image + corps * _image.scale.x * (-1.0 if image_retournee else 1.0),
			_descente_de_l_image + pieds * _image.scale.y
		)
	else:
		_image.position = place.get_center() + Vector2(_decalage_de_l_image, _descente_de_l_image)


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
