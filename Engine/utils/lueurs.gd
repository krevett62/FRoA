class_name Lueurs
extends RefCounted

## LES CARTES DE LUEUR (`*_e.png`) — comment elles se dessinent dans un `CanvasItem` 2D.
##
## Une carte émissive du pack est un rectangle OPAQUE : un fond NOIR et des pixels vifs (rune, lave, grille,
## cristal). Godot n'a pas de canal émissif en 2D, et un seul `CanvasItem` n'a qu'un mode de mélange pour
## tous ses dessins — on ne peut pas passer en ADD sur une seule image.
##
## La parade : `pret()` transforme la carte en texture À ALPHA — le pixel vif garde sa couleur, le noir
## devient transparent. On la dessine ensuite comme n'importe quelle image, par-dessus celle qu'elle éclaire :
## sur un fond sombre, une couleur vive posée en alpha rend le même effet qu'une addition, sans changer le
## mode de mélange de la vue.
##
## ⚠️ LE CALCUL EST FAIT UNE FOIS PAR IMAGE et gardé (`_cache`) : une carte 64×96 ne se retouche pas à
## chaque image de jeu. Il faut que l'image soit lisible (`get_image()`), ce qui est le cas des PNG importés
## (compression sans perte par défaut) ; une image compressée est décompressée avant.

## Les lueurs déjà calculées, par texture d'origine (la clé est la texture, pas son chemin : deux matériaux
## qui partagent une carte partagent sa lueur).
static var _cache: Dictionary = {}


## LA LUEUR PRÊTE À DESSINER de cette carte émissive — même taille qu'elle. Null si la texture n'a pas
## d'image lisible. La texture rendue est gardée : on peut redemander sans coût.
static func pret(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	if _cache.has(texture):
		return _cache[texture] as Texture2D
	var transformee := _transformer(texture)
	_cache[texture] = transformee
	return transformee


## Le calcul : chaque pixel garde sa teinte, son ALPHA devient sa luminosité (× son alpha d'origine, pour une
## carte déjà transparente). Un pixel noir s'efface complètement.
static func _transformer(texture: Texture2D) -> Texture2D:
	var image: Image = texture.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var largeur := image.get_width()
	var hauteur := image.get_height()
	for y in range(hauteur):
		for x in range(largeur):
			var pixel := image.get_pixel(x, y)
			var vif := maxf(pixel.r, maxf(pixel.g, pixel.b))
			var alpha := clampf(vif * pixel.a, 0.0, 1.0)
			if alpha <= 0.0:
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
			else:
				image.set_pixel(x, y, Color(pixel.r / vif, pixel.g / vif, pixel.b / vif, alpha))
	return ImageTexture.create_from_image(image)
