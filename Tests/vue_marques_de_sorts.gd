extends Control

## LE HARNAIS DES MARQUES DE PRÉPARATION — pour VOIR ce que la police du jeu dessine vraiment.
##
## ⭐⭐⭐ POURQUOI IL EXISTE : « le code existe » et « ça se dessine bien à la taille de la fiche » sont DEUX
## choses. `has_char` dit la première ; ce harnais montre la seconde. Une marque qu'on écrit sans l'avoir vue
## est une marque qu'on devine — et « ça fera plus propre » (demande de l'auteur, 10 déc. 2026) se vérifie à
## l'œil, pas dans un commentaire.
##
## Les candidats (tous MESURÉS comme existants dans Vecna.otf, sauf les trois derniers qui n'y sont pas) :
##   U+2020 †  proposé par l'auteur pour un sort PRÉPARÉ   (glyphe 210)
##   U+203A ›  proposé par l'auteur pour un sort À PRÉPARER (glyphe 215)
##   U+00D7 ×  la marque actuelle                          (glyphe 151)
##   U+2021 ‡, U+2039 ‹, U+2022 • — les voisins de la même suite de ponctuations
##   U+2713 ✓, U+25CF ●, U+2717 ✗ — ABSENTS de la police, montrés pour mémoire (ils sortent en carré vide)

const TAILLE_TITRE := 22
const TAILLE_FICHE := 16

@onready var colonne: VBoxContainer = $Colonne


func _ready() -> void:
	# La police du JEU, celle de tous les écrans : mesurer sur une autre ne dirait rien de ce que le joueur lit.
	theme = load("res://Assets/Themes/theme_osr.tres")

	_titre("Ce que la police Vecna dessine — les candidats côte à côte")
	_ligne("U+2020", "†", "proposé pour un sort PRÉPARÉ")
	_ligne("U+203A", "›", "proposé pour un sort À PRÉPARER")
	_ligne("U+00D7", "×", "la marque actuelle (sort préparé)")
	_ligne("U+2021", "‡", "double épée, même suite de ponctuations")
	_ligne("U+2039", "‹", "l'angle inverse")
	_ligne("U+2022", "•", "la puce, déjà utilisée ailleurs dans le jeu")

	_titre("…et à la taille de la fiche (%d), dans la vraie ligne d'un sort" % TAILLE_FICHE)
	_ligne_de_sort("†", "Projectile d'essai")
	_ligne_de_sort("›", "Armure d'essai")
	_ligne_de_sort("×", "Boule de feu d'essai")
	_ligne_de_sort("(à préparer)", "Armure d'essai")

	_titre("Pour mémoire : les signes ABSENTS de la police (le carré vide, c'est « introuvable »)")
	for signe in ["✓", "✗", "●"]:
		ligne_simple(signe + "   " + signe + signe + signe)


func ligne_simple(texte: String) -> void:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", TAILLE_TITRE)
	colonne.add_child(label)


func _titre(texte: String) -> void:
	var espace := Control.new()
	espace.custom_minimum_size = Vector2(0, 14)
	colonne.add_child(espace)
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", TAILLE_TITRE)
	label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	colonne.add_child(label)


## Une ligne de mesure : le code, le signe en gros, le signe à la taille de la fiche, et ce qu'il propose.
func _ligne(code: String, signe: String, quoi: String) -> void:
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 18)
	colonne.add_child(rang)

	var etiquette_code := Label.new()
	etiquette_code.text = code
	etiquette_code.custom_minimum_size = Vector2(90, 0)
	rang.add_child(etiquette_code)

	var gros := Label.new()
	gros.text = signe
	gros.add_theme_font_size_override("font_size", 48)
	gros.custom_minimum_size = Vector2(90, 0)
	rang.add_child(gros)

	var petit := Label.new()
	petit.text = signe
	petit.add_theme_font_size_override("font_size", TAILLE_FICHE)
	petit.custom_minimum_size = Vector2(60, 0)
	rang.add_child(petit)

	var quoi_label := Label.new()
	quoi_label.text = quoi
	rang.add_child(quoi_label)


## La ligne telle que la fiche l'écrit : marque, nom, coût.
func _ligne_de_sort(marque: String, nom: String) -> void:
	var label := Label.new()
	label.text = "%s  %s  ·  1 slot n1" % [marque, nom]
	label.add_theme_font_size_override("font_size", TAILLE_FICHE)
	colonne.add_child(label)
