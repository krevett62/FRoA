## ⭐⭐⭐⭐⭐ LA SONDE DE L'ALIGNEMENT DES CORPS (22 déc. 2026, RÉÉCRITE le 24 déc.) — elle existe pour UNE raison : l'auteur
## doit pouvoir VOIR que les pieds des différentes classes se posent sur la même ligne, comme il a vu le « petit décalage
## au niveau des pieds » sur sa capture.
##
## ⚠️⚠️ ELLE MONTRE LES VRAIES SÉRIES DU JEU DANS DE VRAIES VIGNETTES (`herobattlecard.tscn`), à l'échelle ET dans la mise
## en scène du DUEL (`regler_la_mise_en_scene`) : c'est le duel qui empile deux classes différentes, et c'est donc le seul
## endroit qui ait une ligne de sol commune. Une vignette de terrain, elle, centre chaque figure dans sa place — elle n'a
## rien à aligner, et une sonde qui la montrerait chercherait un défaut là où il n'y a pas de règle.
##
## ⚠️⚠️⚠️ POURQUOI DES VUES COUPÉES, ET PLUS DES VIGNETTES CÔTE À CÔTE (24 déc. 2026, retour de l'auteur sur la version
## d'avant : « il y a un petit décalage au niveau des pieds sur ce que je vois (le reste est hors écran) ») : grossie ×2,5
## comme le fait le duel, une planche de combat fait plus de TROIS CENTS pixels de large, et les corps ne peuvent pas tenir
## côte à côte sur l'écran — l'ancienne sonde les faisait déborder les uns sur les autres, et l'on ne voyait qu'un
## enchevêtrement dont seul le bas était jugeable. Chaque vue coupe donc son dessin AUTOUR DE LA LIGNE DES PIEDS, et TOUTES
## se lisent d'un coup d'œil, avec leur écart écrit dessous.
##
## ⚠️ ELLE NE COMPENSE RIEN ELLE-MÊME : elle lit où chaque image se pose (la même porte de mesure que la vignette) et trace
## le trait que toutes doivent toucher. ⭐⭐ LE TRAIT EST LE MÊME POUR TOUTES LES VUES, ET C'EST TOUT L'INTÉRÊT : posé sur la
## ligne du Warrior, un pixel plus bas que ses pieds pour ne rien recouvrir. Si l'on recalait chaque vue sur sa propre
## ligne, chacune serait juste par construction et la sonde ne montrerait plus rien.
##
## ⚠️ LES SOCLES SONT ALTERNÉS (le premier regarde à droite, le suivant à gauche) parce que c'est ce que fait le duel, et
## que la bascule change le SIGNE du décalage en largeur : c'est donc le seul moyen de voir que la hauteur, elle, n'en
## change pas.
extends Control

const CARTE := preload("res://Scenes/Hub/herobattlecard.tscn")
## ⚠️ LA VIGNETTE SE PRÉCHARGE PAR SON CHEMIN, COMME LE FAIT LA FENÊTRE DU DUEL : elle n'a jamais eu de `class_name` (le
## projet la prend par sa scène), et la sonde a besoin de son TYPE pour lui parler — de son énumération de mise en scène,
## exactement comme la fenêtre. Une constante préchargée le donne sans inscrire un nom nouveau au catalogue du jeu.
const CarteDeCombat := preload("res://Scenes/Hub/hero_battle_card.gd")

## LES SÉRIES MONTRÉES, dans l'ordre, avec le nom que porte la vignette.
## ⚠️⚠️ LE WARRIOR EST LE DERNIER, ET IL DOIT LE RESTER : c'est lui la classe de référence (voir
## `GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE`), et c'est donc SA ligne que porte le trait de contrôle. Il est en
## outre le SEUL à porter une valeur déjà réglée par l'auteur : c'est le repère qui reste quand tout le reste est à juger.
##
## ⭐⭐⭐⭐⭐ LES TREIZE CLASSES EXTRAITES LE 24 DÉC. 2026 ONT PRIS LA PLACE DES ANCIENNES (demande de l'auteur : « oui tu
## pourras me placer les sprites sur la scene d'alignement je te dirais ce que ça donne (tu peux en retirer d'anciens pour
## faire de la place tu laises un ancien en référence qui lui est déjà calibré) »). Le Chevalier et le Cavalier, dont les
## lignes sont réglées et validées, sont donc SORTIS ; le Warrior reste.
##
## ⚠️⚠️⚠️ UNE LIGNE PAR PLANCHE, ET NON UNE PAR CLASSE : la ligne des pieds se mesure sur la planche de combat, et les
## armes d'une même classe viennent de planches SÉPARÉES (quatre pour le Paladin, quatre pour le Général, trois pour le
## Wyvern) — rien ne dit qu'elles se posent pareil, et c'est justement ce qu'on vient voir. Les treize arrivent toutes à
## `ligne_des_pieds = 0,0`, la valeur d'attente de l'extraction : c'est ici que l'auteur la remplace par la sienne.
##
## ⚠️ Le Thief s'appelle « Voleur » à l'écran, le Priest « Prêtre » : les noms montrés sont ceux que l'auteur lit, les
## fichiers restent ceux des dossiers d'`Assets`.
const SERIES := [
	["Berserker (hache)", "res://Assets/Animations/Berserker/Berserker_hache.tres"],
	["Berserker (hachette)", "res://Assets/Animations/Berserker/Berserker_hachette.tres"],
	["Brigand (hache)", "res://Assets/Animations/Brigand/Brigand_hache.tres"],
	["Brigand (hachette)", "res://Assets/Animations/Brigand/Brigand_hachette.tres"],
	["Pirate (hache)", "res://Assets/Animations/Pirate/Pirate_hache.tres"],
	["Pirate (hachette)", "res://Assets/Animations/Pirate/Pirate_hachette.tres"],
	["Archer (arc)", "res://Assets/Animations/Archer/Archer_arc.tres"],
	["Sniper (arc)", "res://Assets/Animations/Sniper/Sniper_arc.tres"],
	["Soldier (lance)", "res://Assets/Animations/Soldier/Soldier_lance.tres"],
	["Voleur (épée)", "res://Assets/Animations/Thief/Thief_epee.tres"],
	["Voleur (couteau)", "res://Assets/Animations/Thief/Thief_couteau.tres"],
	["Prêtre (magie)", "res://Assets/Animations/Priest/Priest_magie.tres"],
	["Prêtre (bâton)", "res://Assets/Animations/Priest/Priest_baton.tres"],
	["Mage (magie)", "res://Assets/Animations/Mage/Mage_magie.tres"],
	["Paladin (épée)", "res://Assets/Animations/Paladin/Paladin_epee.tres"],
	["Paladin (lance)", "res://Assets/Animations/Paladin/Paladin_lance.tres"],
	["Paladin (hache)", "res://Assets/Animations/Paladin/Paladin_hache.tres"],
	["Paladin (hachette)", "res://Assets/Animations/Paladin/Paladin_hachette.tres"],
	["Pégase (épée)", "res://Assets/Animations/PegasusKnight/PegasusKnight_epee.tres"],
	["Pégase (lance)", "res://Assets/Animations/PegasusKnight/PegasusKnight_lance.tres"],
	["Wyvern (lance)", "res://Assets/Animations/WyvernKnight/WyvernKnight_lance.tres"],
	["Wyvern (hache)", "res://Assets/Animations/WyvernKnight/WyvernKnight_hache.tres"],
	["Wyvern (hachette)", "res://Assets/Animations/WyvernKnight/WyvernKnight_hachette.tres"],
	["Général (épée)", "res://Assets/Animations/General/General_epee.tres"],
	["Général (lance)", "res://Assets/Animations/General/General_lance.tres"],
	["Général (hache)", "res://Assets/Animations/General/General_hache.tres"],
	["Général (hachette)", "res://Assets/Animations/General/General_hachette.tres"],
	["Warrior", "res://Assets/Animations/Warrior/Warrior.tres"],
]

## LA GRILLE SE CALCULE AU DÉMARRAGE (24 déc. 2026 : le Cavalier l'a portée à dix séries, les treize classes neuves à
## VINGT-HUIT) : autant de colonnes que la largeur de la fenêtre en accepte, puis autant de rangées qu'il en faut pour le
## reste. L'ancienne version figeait la place d'une vue et trois colonnes, ce qui débordait dès la septième — et c'est à
## l'écran que l'auteur juge, pas dans un fichier.
##
## ⚠️⚠️ POURQUOI UNE LARGEUR MINIMALE PLUTÔT QU'UN NOMBRE DE RANGÉES FIGÉ : à deux rangées, vingt-huit séries donnent
## QUATORZE colonnes de 130 px — des corps illisibles et des noms qui se chevauchent, au moment même où la sonde doit
## servir. En dessous de 190 px on ne voit plus le corps ; au-dessus, on gaspille de la hauteur, et c'est la hauteur qui
## manque le moins (la vignette fait 200 px de large, elle, et ne bouge pas).
##
## ⚠️ CE QU'UNE VUE DOIT GARDER : être assez large pour un corps, assez haute pour voir le sol SOUS le trait, et assez
## étroite pour que les voisines ne se touchent pas.
const LARGEUR_MINI_D_UNE_VUE := 190.0
## L'ÉCART ENTRE DEUX VUES, la marge des bords, et la place réservée sous chaque vue pour sa mesure écrite.
const ECART_ENTRE_LES_VUES := 6.0
const MARGE := 8.0
const HAUTEUR_DU_TEXTE := 34.0
## LE SOL LAISSÉ SOUS LE TRAIT : ce qu'on juge est ce qui touche le sol, et une vue qui s'arrêterait au trait ne montrerait
## pas où les pieds se posent.
const SOL_SOUS_LE_TRAIT := 30.0

## La grille, remplie par `_calculer_la_grille` avant que la première vue soit posée : le nombre de colonnes, la place
## d'une vue, et la hauteur du trait dans cette place. ⚠️ Ce sont les seules valeurs qui bougent quand une classe s'ajoute.
var _colonnes: int = 1
var _rangees: int = 1
var _taille_d_une_vue: Vector2 = Vector2.ZERO
var _hauteur_du_trait: float = 0.0
## ⚠️ LE TRAIT EST TANGENT : il commence UN PIXEL SOUS la ligne des pieds, et ne recouvre donc jamais les semelles — ni la
## hache qui pend devant celles du Warrior. Il est posé SUR la dernière ligne du dessin, il recouvrait les pieds au lieu
## de passer dessous, ce qui se voit d'autant plus que les bottes des chevaliers sont larges là où le pied du Warrior est
## fin (c'est le défaut que la version d'avant avait corrigé, et il est ici tenu par construction).
const EPAISSEUR_DU_TRAIT := 1.0

## LA PLACE DE LA VIGNETTE : celle qu'un duel lui donne. La vignette y calcule son échelle de référence, et le
## grossissement du duel (`GameConstants.ECHELLE_DES_ANIMATIONS_DANS_LE_DUEL`) s'y applique par-dessus — c'est ce
## débordement qui rend les pieds jugeables à l'œil, et c'est la vignette qui le pose (voir `regler_la_mise_en_scene`).
const TAILLE_DE_LA_VIGNETTE := Vector2(200.0, 140.0)

## Le fond sombre de la sonde, pour que les traits et les dessins ressortent comme dans un duel.
const COULEUR_DU_FOND := Color(0.07, 0.08, 0.1, 1.0)
const COULEUR_DU_TRAIT := Color(1.0, 0.35, 0.35, 0.85)

var _vues: Array[Control] = []
var _cartes: Array[Variant] = []
var _lignes: Array[float] = []
var _noms: Array[String] = []


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = COULEUR_DU_FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)
	_calculer_la_grille()
	_ecrire_le_titre()
	for indice in SERIES.size():
		_poser_une_vue(indice)
	# ⚠️ DEUX IMAGES, LE TEMPS QUE LES VIGNETTES AIENT LEUR TAILLE : c'est d'elle que se déduit la place de l'image.
	await get_tree().process_frame
	await get_tree().process_frame
	_lire_les_pieds()
	_caler_les_vues()
	_tracer_les_traits()
	_ecrire_les_mesures()


func _ecrire_le_titre() -> void:
	var titre := Label.new()
	titre.name = "Titre"
	titre.position = Vector2(MARGE, MARGE)
	titre.text = (
		"Les pieds de toutes les classes, à l'échelle et dans la mise en scène du duel — " +
		"le trait rouge suit la ligne du Warrior, LE DERNIER de la liste (0 = sa ligne, + = plus bas)."
	)
	titre.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	add_child(titre)


## LA GRILLE, CALCULÉE AVANT DE POSER LA PREMIÈRE VUE : les colonnes que la largeur accepte (chacune au moins
## `LARGEUR_MINI_D_UNE_VUE`), les rangées qu'il faut pour le reste, et la place qui revient à chacune.
##
## ⚠️⚠️ LES DIMENSIONS DE LA FENÊTRE SE LISENT DANS LES RÉGLAGES DU PROJET, elles ne se recopient pas : la sonde est un
## outil d'auteur, et elle doit continuer de cadrer juste si la fenêtre du jeu change un jour.
func _calculer_la_grille() -> void:
	var largeur := float(ProjectSettings.get_setting("display/window/size/viewport_width", 1152))
	var hauteur := float(ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	# ⚠️ LE `+ ECART` DES DEUX CÔTÉS : diviser par la seule largeur minimale compterait un écart de trop, et la dernière
	# colonne sortirait de la fenêtre d'un demi-écart — c'est le genre de dépassement qui ne se voit qu'à l'écran.
	var colonnes_qui_tiennent := maxi(1, floori(
		(largeur - 2.0 * MARGE + ECART_ENTRE_LES_VUES) / (LARGEUR_MINI_D_UNE_VUE + ECART_ENTRE_LES_VUES)
	))
	_colonnes = maxi(1, mini(SERIES.size(), colonnes_qui_tiennent))
	_rangees = maxi(1, ceili(SERIES.size() / float(_colonnes)))
	# Ce que la grille prend EN DEHORS des vues : les marges, les écarts, le titre, et la mesure écrite sous chaque vue.
	var place_des_vues := Vector2(
		largeur - 2.0 * MARGE - (_colonnes - 1) * ECART_ENTRE_LES_VUES,
		hauteur - MARGE - HAUTEUR_DU_TEXTE - _rangees * HAUTEUR_DU_TEXTE - (_rangees - 1) * ECART_ENTRE_LES_VUES
	)
	_taille_d_une_vue = Vector2(floorf(place_des_vues.x / _colonnes), floorf(place_des_vues.y / _rangees))
	_hauteur_du_trait = _taille_d_une_vue.y - SOL_SOUS_LE_TRAIT
	print("--- GRILLE : %d séries → %d colonnes × %d rangées, une vue de %d x %d, trait à %d" % [
		SERIES.size(), _colonnes, _rangees, int(_taille_d_une_vue.x), int(_taille_d_une_vue.y), int(_hauteur_du_trait)])


## UNE VUE : un cadre qui COUPE son contenu, et la vignette dedans, à la place qu'un duel lui donne.
## ⚠️ C'est le découpage qui rend la sonde lisible (voir l'en-tête) : le corps dépasse vers le haut, et c'est voulu — on
## ne regarde que ce qui touche le sol.
func _poser_une_vue(indice: int) -> void:
	var vue := Control.new()
	vue.name = "Vue%d" % indice
	vue.clip_contents = true
	vue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vue.position = Vector2(
		MARGE + (indice % _colonnes) * (_taille_d_une_vue.x + ECART_ENTRE_LES_VUES),
		MARGE + HAUTEUR_DU_TEXTE + int(indice / float(_colonnes)) \
			* (_taille_d_une_vue.y + HAUTEUR_DU_TEXTE + ECART_ENTRE_LES_VUES)
	)
	vue.size = _taille_d_une_vue
	add_child(vue)

	var carte := CARTE.instantiate()
	vue.add_child(carte)
	# ⚠️⚠️ ON LUI DONNE UNE TAILLE FIXE, ET POUR ÇA IL FAUT D'ABORD LUI RETIRER SES ANCRAGES (24 déc. 2026) : la vignette
	# est livrée en pleine page (ses ancres couvrent tout son parent), donc `size` serait ROUILLÉ au premier passage de la
	# mise en page et la vignette prendrait la taille de la vue — l'échelle du duel, elle, se calcule SUR cette place-là et
	# ne vaudrait plus rien. C'est aussi ce que fait la fenêtre du duel, dont les deux vignettes ont des ancres d'angle et
	# une taille écrite dans sa scène.
	carte.set_anchors_preset(Control.PRESET_TOP_LEFT)
	carte.position = Vector2((_taille_d_une_vue.x - TAILLE_DE_LA_VIGNETTE.x) * 0.5, 0.0)
	carte.size = TAILLE_DE_LA_VIGNETTE
	var fiche := FicheEntite.new()
	fiche.nom = SERIES[indice][0]
	fiche.animations = load(SERIES[indice][1])
	carte.actualiser(fiche, 1, true)
	# ⭐⭐⭐ LA MISE EN SCÈNE DU DUEL, PAR LA PORTE UNIQUE DE LA VIGNETTE : c'est elle qui porte l'échelle du duel, et
	# l'auteur l'a demandée exprès (« en fonction du mode elle doit s'adapter »).
	carte.regler_la_mise_en_scene(CarteDeCombat.MiseEnScene.DANS_UN_DUEL)
	# ⚠️ COMME DANS LE DUEL : un combattant sur deux est retourné, et les infos sont cachées.
	carte.retourner_l_image(indice % 2 == 0)
	carte.cacher_les_infos()

	_vues.append(vue)
	_cartes.append(carte)


## OÙ TOMBE LA LIGNE DES PIEDS DE CHAQUE CLASSE, DANS LE REPÈRE DE SA VIGNETTE.
##
## ⚠️⚠️ LA MESURE SE PREND EN REPÈRE DE LA VIGNETTE (globale moins globale), et JAMAIS par une formule recopiée : la place
## de l'image et sa position ne vivent pas forcément dans le même espace, et l'écart entre les deux est exactement ce qui
## m'avait fait croire à un décalage qui n'existait pas. La même porte que la vignette (`decalage_vertical_des_pieds`), et
## une soustraction de positions : il ne reste alors aucun endroit où un écart peut se cacher.
func _lire_les_pieds() -> void:
	print("--- LA LIGNE DES PIEDS DE CHAQUE CLASSE (repère de sa vignette) ---")
	for indice in _cartes.size():
		var carte: Variant = _cartes[indice]
		var image := carte.find_child("ImagePerso", true, false) as AnimatedSprite2D
		if image == null:
			_verifier_une_mesure(indice, "PAS D'IMAGE", 0.0)
			continue
		# ⚠️⚠️ ON FIGE LE DESSIN SUR SON IMAGE DE REPOS, ET C'EST INDISPENSABLE À CE QUE LA SONDE MONTRE (24 déc. 2026) :
		# la vignette fait TOURNER son `idle`, et le dessin d'une autre image n'a pas la même boîte — la sonde montrerait
		# alors un jour sous les semelles qui n'existe pas, celui-là même qu'on cherche. Or la mesure lit l'IMAGE DE REPOS
		# (voir `AnimationsDeCreature._image_de_repos`) : les deux regardent donc la même image, et ce qu'on voit est
		# exactement ce qui est mesuré.
		image.frame = 0
		image.pause()
		var pieds := -AnimationsDeCreature.decalage_vertical_des_pieds(image)
		var ligne: float = image.global_position.y + pieds * image.scale.y - carte.global_position.y
		_lignes.append(ligne)
		_noms.append(SERIES[indice][0])
		var serie := (image as AnimatedSprite2D).sprite_frames
		var repos := AnimationsDeCreature.nom_de(serie, AnimationsDeCreature.REPOS)
		var mesuree := serie.get_frame_texture(repos, 0)
		print("  %-22s ligne %+0.2f (échelle %0.3f, image %d) | repos « %s » %s, dessin bas %d | ligne donnée %s" % [
			_noms[-1], ligne, image.scale.y, image.frame, repos, str(mesuree.get_size()),
			mesuree.get_image().get_used_rect().end.y,
			str(serie.get_meta(GameConstants.LIGNE_DES_PIEDS, "aucune")),
		])
	if _lignes.size() > 1:
		var reference := _lignes[-1]
		for indice in _lignes.size():
			print("  %-22s %+0.2f px par rapport au Warrior" % [_noms[indice], _lignes[indice] - reference])
		print("  ⇒ écart entre la plus haute et la plus basse : %+0.2f px" % (absf(_lignes.max() - _lignes.min())))


## ⚠️ Un dernier filet : une classe qui n'a pas d'image n'a pas de ligne, et l'écart se mesurerait alors sur un trou. On le
## dit à l'endroit où on le lit, avec le nom de la classe — la sonde est faite pour montrer, pas pour se taire.
func _verifier_une_mesure(indice: int, quoi: String, ligne: float) -> void:
	push_warning("%s : %s" % [SERIES[indice][0], quoi])
	_lignes.append(ligne)
	_noms.append(SERIES[indice][0])


## LE MÊME DÉCALAGE POUR LES QUATRE VUES (voir l'en-tête) : on amène la ligne du Warrior sur le trait, et les trois autres
## suivent — leurs écarts restent donc VISIBLES, exactement comme dans un duel.
func _caler_les_vues() -> void:
	if _lignes.is_empty():
		return
	var reference := _lignes[-1]
	for indice in _cartes.size():
		var carte: Variant = _cartes[indice]
		carte.position.y += _hauteur_du_trait - reference


## LE TRAIT DE CONTRÔLE, DANS CHAQUE VUE, À LA MÊME HAUTEUR — un pixel sous les pieds du Warrior (voir EPAISSEUR_DU_TRAIT).
func _tracer_les_traits() -> void:
	for vue in _vues:
		var trait_commun := ColorRect.new()
		trait_commun.name = "TraitCommun"
		trait_commun.color = COULEUR_DU_TRAIT
		trait_commun.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trait_commun.position = Vector2(0.0, _hauteur_du_trait + 1.0)
		trait_commun.size = Vector2(_taille_d_une_vue.x, EPAISSEUR_DU_TRAIT)
		trait_commun.z_index = 10
		vue.add_child(trait_commun)


## SOUS CHAQUE VUE, CE QU'ELLE VAUT — le chiffre seul, pour qu'il tienne dans la largeur de sa vue. ⚠️ Le sens du nombre
## est écrit une seule fois, dans le titre : répété quatre fois il débordait de sa vue et passait par-dessus celui de la
## voisine, ce qui rendait la sonde illisible au moment même où elle servait.
##
## ⚠️ « 0 » VEUT DIRE « SUR LA LIGNE DU WARRIOR », et un positif veut dire « plus bas » : c'est la convention de l'axe des
## écrans.
func _ecrire_les_mesures() -> void:
	if _lignes.is_empty():
		return
	var reference := _lignes[-1]
	for indice in _lignes.size():
		var texte := Label.new()
		texte.name = "Mesure%d" % indice
		texte.position = _vues[indice].position + Vector2(4.0, _taille_d_une_vue.y + 2.0)
		# ⚠️ UNE MESURE ÉCRITE NE DOIT JAMAIS PASSER SUR SA VOISINE : la police descend à 12 px et le texte se replie
		# dans la largeur de SA vue (une classe au nom long, comme « Chevalier (lance à chaîne) », débordait au-delà).
		texte.size = Vector2(_taille_d_une_vue.x - 8.0, HAUTEUR_DU_TEXTE - 4.0)
		texte.add_theme_font_size_override("font_size", 12)
		texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texte.text = "%s : %+0.2f px" % [_noms[indice], _lignes[indice] - reference]
		texte.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
		add_child(texte)
