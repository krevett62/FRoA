extends Control

## ⭐⭐⭐ ÉCRAN DE MISE AU POINT : TOUTES LES ACTIONS D'UNE SÉRIE D'UNITÉ, D'UN SEUL COUP D'ŒIL (22 déc. 2026).
##
## Il répond à une seule question, celle qu'on se pose en important une animation : « cette série contient
## quoi, et est-ce que ça bouge ? ». Une CELLULE PAR CLIP — son nom, son nombre d'images, sa durée, et
## l'image du milieu du geste — puis, en dessous, le clip choisi joué EN VRAI, l'un après l'autre, pour
## voir le rythme.
##
## ⚠️⚠️ IL NE MODIFIE RIEN, ET C'EST VOULU : il lit la série, la joue, et n'écrit ni .tres ni fiche. C'est
## ce qui permet de le laisser ouvert pendant qu'on règle une planche.
##
## ⚠️ POUR CHANGER DE CLASSE : le chemin est en haut (`SERIE`), ou dans le champ d'inspecteur quand on
## veut essayer une autre série sans toucher au script.
##
## ⚠️ C'EST LUI QUI DONNE LA PREUVE QU'UNE SÉRIE SE CHARGE : une image absente, un clip vide ou un chemin
## mort se voient ici tout de suite (la cellule reste vide, et l'écran écrit la raison).
##
## ⭐⭐⭐⭐⭐ IL A DÉMÉNAGÉ DE `Scenes/Debug/` VERS `Tests/` LE 24 DÉC. 2026, et c'est sa juste place (question de
## l'auteur : « à quoi sert la vue apercu_animations.tscn ? C'est plutôt quelque chose qui devrait faire partie du
## dossier Test que du dossier Scenes du jeu. Les menus debug et éditeurs oui ça fait partie du jeu mais l'aperçu des
## animations ?? »). ⚠️⚠️ LE CRITÈRE EST « QUI L'OUVRE », ET IL EST VÉRIFIABLE : aucun écran du jeu ne le connaît (ni le
## menu F10, ni l'arène, ni une constante de `GameConstants`) — le seul fichier qui le citait est
## `Tests/vue_carte_du_chevalier.gd`, un harnais. Les trois autres habitants de `Scenes/Debug/` sont des outils DU JEU,
## eux : `menu_debug.gd` (l'autoload F10), `editeur_combattant.tscn` (ouvert par ce menu ET par l'arène) et
## `combat_debug.tscn` (`GameConstants.DEBUG_COMBAT`). ⚠️ Le même critère vaut pour tout écran nouveau : ce qu'un joueur
## peut atteindre vit dans `Scenes/`, ce qui n'existe que pour éprouver vit dans `Tests/`.

## La série à examiner. Les classes suivantes n'auront qu'à écrire la leur ici.
## ⚠️⚠️ C'EST LA SÉRIE DE COMBAT QUE LE DUEL JOUE (22 déc. 2026), et pas la tactique : c'est elle qui porte les gestes
## du duel — `attack`, `attack_critical`, `attack_missed`, `dodge` —, donc c'est elle qu'on vient voir quand on doute
## d'un clip joué dans la fenêtre d'un coup. (Le plateau, lui, se sert de `Warrior_tactique.tres`.)
const SERIE: String = "res://Assets/Animations/Warrior/Warrior.tres"

## Le champ d'inspecteur, quand on veut essayer une autre série sans toucher au script. Vide = `SERIE`.
@export_file("*.tres") var serie_a_examiner: String = ""

## ⭐ Les images FE font 126 x 101 px : à l'échelle 1 elles sont minuscules sur un écran de bureau. C'est
## un RÉGLAGE DE CONFORT, il ne change rien à la donnée.
const ECHELLE: float = 2.0

const COULEUR_FOND := Color(0.09, 0.1, 0.13)
const COULEUR_TITRE := Color(0.92, 0.94, 1.0)
const COULEUR_SOURDUE := Color(0.68, 0.71, 0.8)
const COULEUR_ERREUR := Color(1.0, 0.45, 0.4)

## Combien de temps chaque clip reste à l'écran dans la bande du bas — le temps qu'on le LISE, pas sa
## durée réelle (certains clips durent 0,13 s : on ne les verrait pas passer).
const DELAI_ENTRE_CLIPS: float = 2.5

var _serie: SpriteFrames = null
var _clips: Array[String] = []
var _index: int = 0
var _vivant: AnimatedSprite2D = null
var _nom_du_clip: Label = null
var _minuteur: Timer = null


func _ready() -> void:
	var fond := ColorRect.new()
	fond.color = COULEUR_FOND
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var chemin := serie_a_examiner if not serie_a_examiner.is_empty() else SERIE
	_serie = load(chemin) as SpriteFrames
	_ajouter_etiquette(chemin, 18, COULEUR_SOURDUE, Vector2(16, 8))
	if _serie == null:
		_ajouter_etiquette("SÉRIE ILLISIBLE — le chemin ne charge rien.", 26, COULEUR_ERREUR, Vector2(16, 44))
		return

	for nom in _serie.get_animation_names():
		if _serie.get_frame_count(nom) > 0:
			_clips.append(nom)
	if _clips.is_empty():
		_ajouter_etiquette("SÉRIE VIDE — aucune animation n'a d'image.", 26, COULEUR_ERREUR, Vector2(16, 44))
		return

	var cellules := HBoxContainer.new()
	cellules.position = Vector2(16, 44)
	cellules.add_theme_constant_override("separation", 12)
	add_child(cellules)
	for nom in _clips:
		cellules.add_child(_une_cellule(nom))

	# LA BANDE DU BAS : le clip joué pour de vrai, dans l'ordre, avec son nom en clair.
	_nom_du_clip = _ajouter_etiquette("", 30, COULEUR_TITRE, Vector2(16, 330))
	_vivant = AnimatedSprite2D.new()
	_vivant.sprite_frames = _serie
	_vivant.scale = Vector2(ECHELLE, ECHELLE)
	_vivant.position = Vector2(200, 450)
	add_child(_vivant)

	_minuteur = Timer.new()
	_minuteur.wait_time = DELAI_ENTRE_CLIPS
	_minuteur.one_shot = false
	_minuteur.timeout.connect(_clip_suivant)
	add_child(_minuteur)
	_clip_suivant()


## Une cellule : le nom du clip et ce qu'il contient, puis l'image du MILIEU de son geste.
##
## ⚠️⚠️ UN `AnimatedSprite2D` N'EST PAS UN `Control`, ET UN CONTENEUR NE LE SAIT PAS : laissé tel quel
## dans un `VBoxContainer`, il ne réserve aucune place ET n'est pas placé non plus — toutes les cellules
## se dessinent l'une sur l'autre, au même endroit (mesuré à la première version de cet écran). C'est
## donc un CADRE (`Control`) qui tient la place, et le sprite se pose dedans, à la main.
func _une_cellule(nom: String) -> Control:
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 4)

	var images := _serie.get_frame_count(nom)
	var duree := 0.0
	for i in range(images):
		duree += _serie.get_frame_duration(nom, i)
	var boucle := "boucle" if _serie.get_animation_loop(nom) else "une fois"
	var titre := Label.new()
	titre.text = "%s — %d images — %.2f s — %s" % [nom, images, duree, boucle]
	titre.add_theme_font_size_override("font_size", 15)
	titre.add_theme_color_override("font_color", COULEUR_TITRE)
	boite.add_child(titre)

	var taille := _taille_d_une_image(nom) * ECHELLE
	var cadre := Control.new()
	cadre.custom_minimum_size = taille
	var apercu := AnimatedSprite2D.new()
	apercu.sprite_frames = _serie
	apercu.animation = nom
	# ⚠️ AU MILIEU DU GESTE : c'est là qu'on voit ce que l'animation raconte.
	@warning_ignore("integer_division")
	apercu.frame = images / 2
	apercu.scale = Vector2(ECHELLE, ECHELLE)
	apercu.position = taille * 0.5
	apercu.play(nom)
	apercu.pause()
	cadre.add_child(apercu)
	boite.add_child(cadre)
	return boite


## La taille d'une image du clip — c'est elle qui donne sa place à la cellule.
func _taille_d_une_image(nom: String) -> Vector2:
	var texture := _serie.get_frame_texture(nom, 0)
	return texture.get_size() if texture != null else Vector2(64, 64)


func _clip_suivant() -> void:
	if _clips.is_empty():
		return
	_index = (_index + 1) % _clips.size()
	var nom := _clips[_index]
	_vivant.play(nom)
	_nom_du_clip.text = "clip joué : %s  (%d / %d)" % [nom, _index + 1, _clips.size()]
	if _minuteur != null:
		_minuteur.start()


func _ajouter_etiquette(texte: String, taille: int, couleur: Color, endroit: Vector2) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.position = endroit
	etiquette.add_theme_font_size_override("font_size", taille)
	etiquette.add_theme_color_override("font_color", couleur)
	add_child(etiquette)
	return etiquette
