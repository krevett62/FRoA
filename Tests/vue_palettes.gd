extends Control
## ⭐⭐⭐⭐⭐ L'ESSAI VISUEL DES PALETTES (22 déc. 2026) : LA MÊME IMAGE, UNE FOIS PAR VARIANTE.
##
## Il répond à la seule question qui compte devant un shader : « est-ce que ça a l'air d'un chevalier, ou d'un aplat de
## peinture ? ». La peau, le trait et l'acier doivent rester, et seuls les vêtements changer de couleur.
##
## ⚠️⚠️ ET IL PASSE PAR LA PORTE DU JEU (`AnimationsDeCreature.appliquer_la_palette`), pas par un matériau fabriqué ici :
## ce qui se voit à l'écran est donc exactement ce qu'une unité réglée sur cette palette montrera en combat. Un essai qui
## poserait son shader à lui prouverait seulement que le shader marche, pas que le jeu s'en sert.
##
## ⚠️ POUR CHANGER D'IMAGE : la constante ci-dessous (n'importe quelle image d'un sprite du projet).
## ⚠️ L'ÉCHELLE EST UN CONFORT DE LECTURE : les planches FE font environ 250 x 120, minuscules sur un écran de bureau.

## L'image montrée : ici une image de l'attaque du chevalier, prise en pleine frappe (la plus colorée de sa planche).
## ⚠️⚠️ LE CHEMIN A ÉTÉ RÉPARÉ LE 24 DÉC. 2026 : il désignait « Knight/lance/battle/… », un dossier que l'import n'a jamais
## produit — l'arbre réel est « <Classe>/battle/<arme>/<animation>/<Image>.png » (l'arme en français, comme la catégorie
## du catalogue : « epee », « lance », « hache »). L'essai visuel affichait donc « IMAGE ILLISIBLE » depuis un moment,
## c'est-à-dire qu'il ne montrait plus rien du tout — et un essai visuel qui ne montre rien ne prouve rien.
const IMAGE: String = "res://Assets/Sprites/Units/Knight/battle/lance/attack/Lance_008.png"
## ⚠️⚠️ L'ÉCHELLE ET LE NOMBRE PAR LIGNE VONT ENSEMBLE : une planche FE fait environ 267 x 120, mais le bonhomme n'en
## occupe que le tiers central (la fenêtre est la réunion de toutes les images de l'attaque). Six vignettes par ligne
## poussaient la sixième hors de l'écran — et une variante qu'on ne voit pas ne sert à rien.
const ECHELLE: float = 1.4
const PAR_LIGNE: int = 4

const COULEUR_FOND := Color(0.09, 0.1, 0.13)
const COULEUR_TITRE := Color(0.92, 0.94, 1.0)
const COULEUR_SOURDUE := Color(0.68, 0.71, 0.8)
const COULEUR_ERREUR := Color(1.0, 0.45, 0.4)


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = COULEUR_FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var texture: Texture2D = load(IMAGE) as Texture2D
	if texture == null:
		_etiquette("IMAGE ILLISIBLE — le chemin ne charge rien : %s" % IMAGE, 0, 26, COULEUR_ERREUR)
		return

	_etiquette(IMAGE, 0, 16, COULEUR_SOURDUE)
	# ⚠️ LE NOMBRE EST LU, JAMAIS ÉCRIT : ce titre a dit « Douze variantes » alors que la palette en comptait treize puis
	# vingt (24 déc. 2026) — un essai visuel qui annonce un chiffre faux fait douter de ce qu'il montre.
	_etiquette(
		"%d variantes, la même image — la porte du jeu les pose une par une."
		% GameConstants.PALETTES_DE_TISSU.size(),
		24, 20, COULEUR_TITRE
	)

	var grille := GridContainer.new()
	grille.columns = PAR_LIGNE
	grille.position = Vector2(16, 60)
	grille.add_theme_constant_override("h_separation", 10)
	grille.add_theme_constant_override("v_separation", 10)
	add_child(grille)

	var noms := _noms_des_variantes()
	for i in range(GameConstants.PALETTES_DE_TISSU.size()):
		grille.add_child(_vignette(texture, i, noms[i] if i < noms.size() else str(i)))


## UNE VIGNETTE : son nom au-dessus, l'image en dessous — et c'est la PORTE DU JEU qui décide de sa couleur.
## ⚠️⚠️ UN `TextureRect`, ET PAS UN `Sprite2D` : un nœud 2D ne PARTICIPE PAS à la disposition d'un conteneur — la
## première version de cet écran les empilait tous au même endroit, sous les mauvais noms, et on ne pouvait donc rien
## juger. C'est un `Control` qui se range.
func _vignette(texture: Texture2D, indice: int, nom: String) -> Control:
	var colonne := VBoxContainer.new()
	var titre := Label.new()
	titre.text = "%d — %s" % [indice, nom]
	titre.add_theme_font_size_override("font_size", 14)
	titre.add_theme_color_override("font_color", COULEUR_TITRE)
	colonne.add_child(titre)

	var image := TextureRect.new()
	image.texture = texture
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.custom_minimum_size = Vector2(texture.get_width(), texture.get_height()) * ECHELLE
	# ⚠️ UNE FICHE MINUSCULE, MONTÉE ICI : c'est le SEUL réglage que la porte lit (voir `FicheEntite.palette`).
	var fiche := FicheEntite.new()
	fiche.palette = indice
	AnimationsDeCreature.appliquer_la_palette(image, fiche)
	colonne.add_child(image)
	return colonne


## LES NOMS DU MENU DÉROULANT DE LA FICHE, lus sur la fiche elle-même : ce sont ceux que l'auteur voit dans son
## inspecteur, et il n'y a donc rien à recopier ici (voir le même geste dans `Tests/test_palettes.gd`).
func _noms_des_variantes() -> Array[String]:
	var liste: Array[String] = []
	for propriete in FicheEntite.new().get_property_list():
		if str(propriete["name"]) != "palette":
			continue
		for nom in str(propriete["hint_string"]).split(",", false):
			liste.append(nom)
		return liste
	return liste


func _etiquette(texte: String, x: float, taille: int, couleur: Color) -> void:
	var label := Label.new()
	label.text = texte
	label.position = Vector2(x + 16.0, 8.0 if x <= 0.0 else 34.0)
	label.add_theme_font_size_override("font_size", taille)
	label.add_theme_color_override("font_color", couleur)
	add_child(label)
