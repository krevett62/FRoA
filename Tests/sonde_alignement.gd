## ⭐⭐⭐⭐⭐ LA SONDE DE L'ALIGNEMENT DES CORPS (22 déc. 2026) — elle existe pour UNE raison : l'auteur doit pouvoir VOIR
## que les corps des différentes classes se posent sur la même ligne, comme il a vu le « fort décalage » sur sa capture.
##
## ⚠️⚠️ ELLE MONTRE LES VRAIES SÉRIES DU JEU DANS DE VRAIES VIGNETTES (`herobattlecard.tscn`), pas un dessin à part : ce
## que la vignette du duel fait, cette sonde le fait. ⚠️ ELLE NE COMPENSE RIEN ELLE-MÊME — elle lit simplement où chaque
## image se pose, comme une capture d'écran, et trace le trait que les quatre corps doivent toucher.
##
## ⚠️ LES QUATRE SOCLES SONT ALTERNÉS (le premier regarde à droite, le suivant à gauche) parce que c'est ce que fait le
## duel, et que la bascule change le SIGNE du décalage en largeur : c'est donc le seul moyen de voir que la hauteur, elle,
## n'en change pas.
extends Control

const CARTE := preload("res://Scenes/Hub/herobattlecard.tscn")

## L'ÉCART ENTRE DEUX VIGNETTES : assez large pour que ni une lance ni une hache ne débordent sur la voisine.
const ECART_ENTRE_LES_VIGNETTES := 310.0

## ⭐⭐⭐⭐⭐ LE GROSSISSEMENT DE LA DÉMONSTRATION (23 déc. 2026) : à l'échelle des vignettes, un pied fait sept pixels et
## l'œil ne peut pas juger. On grossit donc comme le fait le DUEL lui-même (`grossir_l_image`, la même porte, ×2,5), ce
## qui donne des pieds de quinze à vingt pixels : c'est là qu'un décalage de deux pixels se voit.
const GROSSISSEMENT_DE_LA_DEMONSTRATION := 2.5

## LES SÉRIES MONTRÉES, dans l'ordre, avec le nom que porte la vignette.
const SERIES := [
	["Chevalier à l'épée", "res://Assets/Animations/Knight/Knight_epee.tres"],
	["Chevalier à la lance", "res://Assets/Animations/Knight/Knight_lance.tres"],
	["Chevalier à la hache", "res://Assets/Animations/Knight/Knight_hache.tres"],
	["Warrior", "res://Assets/Animations/Warrior/Warrior.tres"],
]

## Le fond sombre de la sonde, pour que les traits et les dessins ressortent comme dans un duel.
const COULEUR_DU_FOND := Color(0.07, 0.08, 0.1, 1.0)

var _lignes: Array[float] = []
var _noms: Array[String] = []


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = COULEUR_DU_FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	for indice in SERIES.size():
		_poser_une_vignette(indice)
	await get_tree().process_frame
	await get_tree().process_frame
	_lire_les_lignes()
	_tracer_le_trait_commun()


func _poser_une_vignette(indice: int) -> void:
	var carte := CARTE.instantiate()
	add_child(carte)
	carte.position = Vector2(20.0 + indice * ECART_ENTRE_LES_VIGNETTES, 120.0)
	carte.size = Vector2(200.0, 130.0)
	var fiche := FicheEntite.new()
	fiche.nom = SERIES[indice][0]
	fiche.animations = load(SERIES[indice][1])
	carte.actualiser(fiche, 1, true)
	# ⚠️ LE GROSSISSEMENT SE DEMANDE APRÈS L'ACTUALISATION, COMME LE FAIT LE DUEL : c'est lui qui rend les pieds
	# jugeables à l'œil (et il déborde volontairement du cadre, comme dans la fenêtre d'un duel).
	carte.grossir_l_image(GROSSISSEMENT_DE_LA_DEMONSTRATION)
	# ⚠️ COMME DANS LE DUEL : un combattant sur deux est retourné, et les infos sont cachées.
	carte.retourner_l_image(indice % 2 == 0)
	carte.cacher_les_infos()


## OÙ TOMBENT LES PIEDS DE CHAQUE IMAGE, EN PIXELS DE L'ÉCRAN DE LA SONDE. Même calcul que la vignette, par la même porte
## de mesure : position de l'image + (les pieds, mesurés sur son cadre) × l'échelle posée.
func _lire_les_lignes() -> void:
	for enfant in get_children():
		if not (enfant is Button):
			continue
		var carte := enfant as Button
		var image := carte.find_child("ImagePerso", true, false) as Node2D
		if image == null:
			continue
		var pieds := -AnimationsDeCreature.decalage_vertical_des_pieds(image)
		_lignes.append(image.global_position.y + pieds * image.scale.y)
		_noms.append(carte.label_nom.text if carte.label_nom != null else "?")
		# ⚠️⚠️⚠️ TOUT EN COORDONNÉES GLOBALES (23 déc. 2026) : `position` est RELATIVE À LA VIGNETTE, donc une somme de
		# positions locales ne prouve rien si la vignette elle-même n'est pas au même endroit — et deux vignettes peuvent
		# avoir la même PLACE en taille et pas au même endroit, si leur étiquette de nom ne fait pas la même hauteur.
		# On lit donc la place et la position GLOBALE : il ne reste alors aucun endroit où un écart peut se cacher.
		var animee := image as AnimatedSprite2D
		var dessinee: Texture2D = null
		if animee != null and animee.sprite_frames != null:
			dessinee = animee.sprite_frames.get_frame_texture(animee.animation, animee.frame)
		var repos := AnimationsDeCreature.nom_de(animee.sprite_frames, AnimationsDeCreature.REPOS)
		var mesuree := animee.sprite_frames.get_frame_texture(repos, 0)
		print("  %-24s clip « %s » image %d | DESSINÉE %s (bas %d) | MESURÉE (repos) %s (bas %d)" % [
			_noms[-1], animee.animation, animee.frame,
			str(dessinee.get_size()), dessinee.get_image().get_used_rect().end.y if dessinee != null else -1,
			str(mesuree.get_size()), mesuree.get_image().get_used_rect().end.y if mesuree != null else -1
		])
		print("      vignette y = %0.1f | place %s | image GLOBALE y = %0.1f | étiquette %s (y %0.1f, h %0.1f)" % [
			carte.global_position.y, str(carte.call("_place_de_l_image")), image.global_position.y,
			str(carte.label_nom.text), carte.label_nom.global_position.y if carte.label_nom != null else -1.0,
			carte.label_nom.size.y if carte.label_nom != null else -1.0
		])
		# ⚠️⚠️⚠️ LA VIGNETTE A-T-ELLE POSÉ L'IMAGE LÀ OÙ SA PROPRE FORMULE LE DIT ? On recalcule ici, à la main, ce que
		# `_placer_l_image` promet — `place_center + (pieds − référence) × échelle` — et on le compare à ce qu'elle a
		# réellement posé. Si les deux diffèrent, l'écart est dans la vignette et non dans la mesure.
		var mesure := AnimationsDeCreature.decalage_vertical_des_pieds(image)
		var reference: float = GameConstants.ANCRAGE_DE_LA_CLASSE_DE_REFERENCE.y
		var place_du_noeud := carte.call("_place_de_l_image") as Rect2
		var attendu := place_du_noeud.get_center().y + (mesure - reference) * image.scale.y
		print("      mesure %+0.2f | référence %+0.2f | pieds posés %+0.2f px d'image | ATTENDU local %0.2f | RÉEL local %0.2f | écart %+0.2f" % [
			mesure, reference, mesure - reference, attendu, image.position.y, image.position.y - attendu
		])
	print("--- OÙ TOMBENT LES PIEDS (écart entre le plus haut et le plus bas) ---")
	for indice in _lignes.size():
		print("  %-24s calculé y = %0.1f" % [_noms[indice], _lignes[indice]])
	if _lignes.size() > 1:
		print("  ⇒ écart des lignes CALCULÉES : %0.2f px" % (absf(_lignes.max() - _lignes.min())))
	await get_tree().process_frame
	_enregistrer_les_pieds()


## ⭐⭐⭐⭐⭐ LA COUPURE DES PIEDS, ENREGISTRÉE EN IMAGE (23 déc. 2026) : à l'échelle de la fenêtre, un pied fait sept pixels
## et une capture réduite ne dit rien. On découpe donc les PIXELS RÉELS autour du trait, agrandis ×4, dans un fichier —
## c'est la seule façon de juger un écart de deux pixels entre le pied du Warrior et celui d'un chevalier.
##
## ⚠️ ON DÉCOUPE AUTOUR DE LA LIGNE CALCULÉE, pas d'un relevé : c'est le trait tracé par la sonde qu'on veut voir par
## rapport aux pieds, et les deux se lisent alors directement.
func _enregistrer_les_pieds() -> void:
	if _lignes.is_empty():
		return
	var rendu := get_viewport().get_texture().get_image()
	var facteur := Vector2(rendu.get_size()) / get_viewport_rect().size
	var demi_largeur := 130
	var demi_hauteur := 30
	var centres: Array[float] = []
	for enfant in get_children():
		if not (enfant is Button):
			continue
		var carte := enfant as Button
		var image := carte.find_child("ImagePerso", true, false) as Node2D
		if image != null:
			# ⚠️⚠️ ON DÉCOUPE AUTOUR DU **CORPS**, PAS DU CADRE (23 déc. 2026) : c'est le corps qui est posé au centre de
			# la place, pas le cadre — l'écart entre les deux vaut des dizaines de pixels chez une arme longue, et mon
			# premier découpage centré sur le cadre montrait donc l'arme d'un chevalier et le pied d'un autre.
			var place := carte.call("_place_de_l_image") as Rect2
			centres.append(carte.global_position.x + place.get_center().x)
	var bande := Image.create_empty(demi_largeur * 2 * centres.size(), demi_hauteur * 2, false, Image.FORMAT_RGBA8)
	bande.fill(Color(0.1, 0.1, 0.12, 1))
	for indice in centres.size():
		var ligne_du_cadre := int(_lignes[indice] * facteur.y)
		for y in range(demi_hauteur * 2):
			var ligne_source := ligne_du_cadre - demi_hauteur + y
			if ligne_source < 0 or ligne_source >= rendu.get_height():
				continue
			for x in range(demi_largeur * 2):
				var colonne_source := int(centres[indice] * facteur.x) - demi_largeur + x
				if colonne_source < 0 or colonne_source >= rendu.get_width():
					continue
				bande.set_pixel(indice * demi_largeur * 2 + x, y, rendu.get_pixel(colonne_source, ligne_source))
	bande.save_png("res://Tests/vue_du_bas_des_pieds.png")
	print("  ⇒ coupure écrite : res://Tests/vue_du_bas_des_pieds.png (une bande de 260x60 par classe, autour du trait)")


## LE TRAIT QUE TOUS LES PIEDS DOIVENT TOUCHER : il suit LE WARRIOR, la classe de référence.
##
## ⚠️⚠️⚠️ IL SE POSE SUR LA VALEUR **CALCULÉE**, ET JUSTE SOUS LES PIEDS (23 déc. 2026, correction de ma propre sonde).
## Deux erreurs m'avaient fait croire à un décalage qui n'existait pas : le trait suivait un relevé de pixels *pollué par
## le fond de la vignette*, et il était posé SUR la dernière ligne du dessin — il recouvrait donc les pieds au lieu de
## passer dessous, ce qui se voit d'autant plus que les bottes des chevaliers sont larges là où le pied du Warrior est
## fin. Le trait est maintenant TANGENT : il commence à la ligne des pieds, un pixel plus bas, et ne cache rien.
func _tracer_le_trait_commun() -> void:
	if _lignes.is_empty():
		return
	var ligne_du_warrior := ColorRect.new()
	ligne_du_warrior.color = Color(1.0, 0.35, 0.35, 0.7)
	ligne_du_warrior.position = Vector2(0.0, _lignes[-1])
	ligne_du_warrior.size = Vector2(size.x, 2.0)
	ligne_du_warrior.z_index = 10
	add_child(ligne_du_warrior)
