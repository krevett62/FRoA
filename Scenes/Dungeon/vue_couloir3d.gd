class_name VueCouloir3D
extends Control

## ⭐ LA VUE DU DONJON — une vraie scène 3D construite à partir de la GRILLE ASCII de l'étage
## (`DonjonEtage.carte_grille`). C'est ELLE que montrent le donjon (`dungeon.tscn`) et le fond du combat
## (`combat.tscn`) ; l'ancienne vue 2D a été retirée quand la 3D a été validée.
##
## ⚠️⚠️ RIEN DU SYSTÈME DE JEU NE CHANGE : la carte reste une grille de codes, l'éditeur les écrit, les règles
## les lisent. Cette vue ne fait que LIRE un étage, par la porte d'entrée :
##     actualiser_vue(etage, pos, dir, coffres, boss, revelees)
## (appelée par `dungeon.gd::_actualiser_vue` et `combat.gd::_preparer_le_decor`). Elle ne touche à aucune donnée.
##
## CE QUE FAIT LA VUE :
##   • elle construit la géométrie d'un étage UNE fois (`_construire_le_monde`), puis la réutilise : pour chaque
##     case où l'on PEUT MARCHER (`not etage.bouche_la_vue(code)`), une dalle de sol et un plafond, et sur
##     chaque bord qui donne sur une case qui BOUCHE LA VUE, une face de mur ;
##   • chaque face prend son image dans la TABLE DES MATÉRIAUX de l'étage (`DonjonEtage.materiau_de_case`) :
##     image carrée → mur tuilé sur toute la face ; image portrait (64×96 : une porte, une niche) → panneau
##     centré, posé au sol ; `surcouche` par-dessus, `emissive` en lueur additive, `normale` en carte de
##     normales. Sans matériau : le mur de fond de l'étage (« # »), ou un aplat sombre ;
##   • les règles du pack : 32 pixels par mètre, une tuile de 64 px = 2 m, un panneau 64×96 = 2 m × 3 m — d'où
##     une case de `CASE` mètres et des murs de `HAUTEUR_MUR` mètres ;
##   • la caméra est posée au centre de la case du joueur, à hauteur d'œil, tournée selon `dir_joueur` (0=Nord,
##     1=Est, 2=Sud, 3=Ouest) ;
##   • la lumière : une `WorldEnvironment` (ambiance froide, brouillard, lueur) + une lanterne `OmniLight3D`
##     sur la caméra + une lumière chaude sur chaque mur À TORCHE (`#T`) sans matériau dédié ;
##   • les OBJETS 3D : les modèles glTF du pack (dossier `DOSSIER_MODELES`, rangés par fonction : coffres et
##     torche dans `object`, cercle de téléporteur dans `ground`, escaliers et sortie dans `transition`, portes
##     dans `door`) remplacent les formes dessinées en code — coffre fermé/ouvert, bataille « P »/« PV »,
##     escalier (le mur est percé pour laisser voir la volée, montante ou descendante), cercle de téléporteur,
##     torche murale. L'arche de sortie est bâtie en pierre par le code. Leurs lumières d'origine sont
##     retirées (la vue a les siennes), leur filtre forcé en NEAREST, et si un modèle manque la forme dessinée
##     en code reprend simplement sa place ;
##   • ce qui CHANGE en jeu (un coffre ouvert, un placeable révélé) est une petite couche
##     d'objets enregistrés à la construction (`_dynamiques`) dont `_mettre_a_jour_le_dynamique` règle la
##     visibilité ou l'allure à chaque `actualiser_vue` — pas de reconstruction à chaque pas.
##
## ⚠️⚠️ LA VUE EST RENDUE DANS UN `SubViewport` DE RÉSOLUTION RÉDUITE (`REDUCTION`), remonté en NEAREST : les
## texels du pack restent des carrés nets, comme un pixel art agrandi, quel que soit le panneau.

## ==============================================================================
## LES RÉGLAGES DE LA VUE
## ==============================================================================

## Le pack est dessiné à 32 pixels par mètre : c'est lui qui donne la taille réelle des images (64 px = 2 m,
## 64×96 = 2 m × 3 m).
const PIXELS_PAR_METRE := 32.0
## La taille d'une case du donjon, en mètres. ⚠️ Un mur est à `CASE / 2` de la caméra quand la case voisine
## le porte : c'est cette distance qui règle la taille du mur à l'écran (5 m → une face à 2,5 m, ~78 % de la
## hauteur avec le champ de vision ci-dessous).
const CASE := 5.0
## La hauteur des murs, en mètres (un panneau 64×96 du pack : 96 px à 32 px/m).
const HAUTEUR_MUR := 3.0
## La hauteur des yeux du joueur, en mètres.
const HAUTEUR_OEUIL := 1.5
## Le champ de vision vertical de la caméra, en degrés.
const CHAMP_DE_VISION := 75.0
## Le facteur de réduction du `SubViewport` : 2 = rendu à la moitié de la taille du panneau, remonté en nearest.
const REDUCTION := 2
## LE DOSSIER DES MODÈLES 3D DU PACK (glTF importés), rangés PAR FONCTION comme les textures :
##   • `object`     — coffres (fermé, ouvert), torche murale ;
##   • `ground`     — dalles de sol (le cercle de téléporteur) ;
##   • `transition` — escaliers (l'arche de sortie, elle, est bâtie en pierre par le code) ;
##   • `door`       — battants de porte (simple et verrouillée).
## Un modèle absent laisse simplement le REPLI DESSINÉ EN CODE (boîte, marches, disque, arche…).
const DOSSIER_MODELES := "res://Assets/Models/Emberdeep_dungeon"
## LE RECUL DE LA CAMÉRA DU COMBAT (en mètres) : le fond de combat recule la caméra d'une demi-case, au bord
## ARRIÈRE de la case de l'équipe. Le premier mur est ainsi toujours à au moins une case (CASE) au lieu d'une
## demi : il reste du sol devant lui, et les créatures ne se retrouvent plus « dans » ou derrière le mur.
const RECUL_COMBAT := CASE * 0.5

## LE PAS DE MARCHE : à chaque pas vers l'avant ou l'arrière, la caméra GLISSE de la case quittée jusqu'à
## la case d'arrivée pendant `DUREE_PAS` secondes (au lieu de sauter d'un coup), en poussant un peu dans le
## sens du pas et en plongeant au milieu (« bond » du pas, en mètres). Le donjon seul l'appelle (le fond du
## combat ne bouge pas).
const DUREE_PAS := 0.85
const AMPLITUDE_AVANT_PAS := 0.24
const AMPLITUDE_HAUT_PAS := -0.16
## LA ROTATION d'un quart de tour : fluide, SANS bond ni plongée — seul le lacet de la caméra tourne.
const DUREE_ROTATION := 0.35

## L'AMBIANCE : le fond (ce que l'on voit par un trou éventuel), l'ambiance froide qui laisse lire les murs
## loin de la lanterne, et le brouillard qui mange les profondeurs.
const COULEUR_FOND := Color(0.02, 0.02, 0.03)
const COULEUR_AMBIANTE := Color(0.40, 0.42, 0.56)
const ENERGIE_AMBIANTE := 0.30
const COULEUR_BROUILLARD := Color(0.045, 0.045, 0.07)
const DENSITE_BROUILLARD := 0.028
## La LUEUR (bloom) : ce qui fait ressortir les cartes `_e` et les flammes. Le renderer Mobile du projet la
## rend avec une dynamique plus faible, c'est voulu.
const ENERGIE_DE_LA_LUEUR := 0.5
const SEUIL_DE_LA_LUEUR := 1.0

## LA LANTERNE DU JOUEUR, enfant de la caméra : chaude, courte portée, posée un peu en avant de l'œil.
const COULEUR_LANTERNE := Color(1.0, 0.92, 0.80)
const ENERGIE_LANTERNE := 1.3
const PORTEE_LANTERNE := 9.0
const AVANCE_LANTERNE := 0.3

## UNE TORCHE (#T sans matériau dédié) : lumière chaude posée devant son mur, et sa flamme.
const COULEUR_TORCHE := Color(1.0, 0.60, 0.28)
const ENERGIE_TORCHE := 1.9
const PORTEE_TORCHE := 5.5
const HAUTEUR_TORCHE := 2.16
const COULEUR_FLAMME := Color(1.0, 0.72, 0.25)

## LES APLATS DE REPLI (aucune image) : mur sans matériau, coffre, téléporteur, marches, porte sans image.
const COULEUR_MUR_SOMBRE := Color(0.15, 0.15, 0.19)
const COULEUR_SOL_SOMBRE := Color(0.13, 0.11, 0.10)
const COULEUR_PLAFOND_SOMBRE := Color(0.08, 0.08, 0.11)
const COULEUR_COFFRE := Color(0.82, 0.52, 0.16)
const COULEUR_TELEPORTEUR := Color(0.25, 0.85, 0.95)
const COULEUR_MARCHES := Color(0.55, 0.45, 0.65)
const COULEUR_PORTE := Color(0.36, 0.24, 0.14)
const COULEUR_PORTE_VERROUILLEE := Color(0.45, 0.22, 0.12)
const COULEUR_LUEUR_SORTIE := Color(0.35, 0.65, 1.0)

## Les quatre directions de la grille (0=Nord, 1=Est, 2=Sud, 3=Ouest).
const VECTEURS_AVANT: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]
## L'orientation d'un quad (qui regarde vers +Z par défaut) pour qu'il fasse face au joueur : le mur au NORD
## regarde vers le Sud (+Z), celui de l'EST vers l'Ouest (-X), etc. Même ordre que `VECTEURS_AVANT`.
const LACETS_YAW: Array[float] = [0.0, -PI / 2.0, PI, PI / 2.0]

## ==============================================================================
## L'ÉTAT DE LA VUE
## ==============================================================================

var etage: DonjonEtage = null
var pos_joueur: Vector2i = Vector2i.ZERO
var dir_joueur: int = 0
var coffres_ouverts: Array[String] = []
var cases_revelees: Array[String] = []

## Le RECUL DE LA CAMÉRA derrière le centre de la case du joueur, en mètres (0 = au centre ; le combat règle
## `RECUL_COMBAT` pour voir le sol devant le premier mur). Modifiable avant `actualiser_vue`.
@export var recul_camera: float = 0.0

## Les nœuds de la scène 3D.
var _conteneur: SubViewportContainer = null
var _vueport: SubViewport = null
var _monde: Node3D = null
var _camera: Camera3D = null
var _lanterne: OmniLight3D = null
var _environnement: WorldEnvironment = null
## La géométrie de l'étage (reconstruite quand l'étage change) et la couche qui change en jeu.
var _geometrie: Node3D = null
var _dynamiques: Array[Dictionary] = []
var _etage_construit: DonjonEtage = null
## Les matériaux 3D déjà fabriqués (la même image + même échelle = le même matériau, jamais refait).
var _materiaux_3d: Dictionary = {}
## La pose de repos de la caméra (celle de la case du joueur), son lacet de repos, et l'animation de
## caméra en cours (pas ou rotation), s'il y en a une.
var _pose_camera: Vector3 = Vector3.ZERO
var _lacet_camera: float = 0.0
var _a_une_pose_camera: bool = false
var _tween_pas: Tween = null


func _ready() -> void:
	_preparer_la_scene()


## ==============================================================================
## LA PORTE D'ENTRÉE — `actualiser_vue`, appelée par le donjon et par le combat
## ==============================================================================

## Affiche `_etage` depuis `_pos` dans la direction `_dir`. Les listes sont celles de la partie : coffres
## ouverts, cases révélées (le paramètre `_boss` reste accepté pour l'appelant, la vue n'en montre rien).
## Reconstruit la géométrie seulement si l'étage a changé.
func actualiser_vue(_etage: DonjonEtage, _pos: Vector2i, _dir: int, _coffres: Array[String] = [], _boss: Array[String] = [], _revelees: Array[String] = []) -> void:
	etage = _etage
	pos_joueur = _pos
	dir_joueur = _dir
	coffres_ouverts = _coffres
	cases_revelees = _revelees
	_preparer_la_scene()
	if _etage_construit != etage:
		_construire_le_monde()
	_placer_la_camera()
	_mettre_a_jour_le_dynamique()


## La caméra de la vue (pour les essais et le harnais de regard).
func camera() -> Camera3D:
	return _camera


## La racine du monde 3D (géométrie, lumières, environnement).
func monde() -> Node3D:
	return _monde


## Le nœud qui porte toute la géométrie construite pour l'étage courant.
func geometrie() -> Node3D:
	return _geometrie


## Les objets qui changent en jeu : `{ noeud, genre, coord, code, placeable }`.
func dynamiques() -> Array[Dictionary]:
	return _dynamiques


## Une image PORTRAIT (plus haute que large) est un PANNEAU : une porte, une niche, une grille — un morceau
## de face posé à sa taille réelle devant le mur, jamais étiré. Une image carrée ou paysage est un MUR, tuilé.
static func est_panneau(texture: Texture2D) -> bool:
	if texture == null:
		return false
	return texture.get_width() > 0 and texture.get_width() < texture.get_height()


## La TAILLE EN MÈTRES d'un PANNEAU : ses texels à l'échelle du pack (`PIXELS_PAR_METRE` — 64×96 = 2 m × 3 m),
## rapetissée SANS déformation si l'image dépasse la face (`CASE` × `HAUTEUR_MUR`). Vector2.ZERO sinon.
static func taille_du_panneau(texture: Texture2D) -> Vector2:
	if not est_panneau(texture) or texture.get_height() <= 0:
		return Vector2.ZERO
	var taille: Vector2 = texture.get_size() / PIXELS_PAR_METRE
	var rapetissement: float = minf(1.0, minf(CASE / taille.x, HAUTEUR_MUR / taille.y))
	return taille * rapetissement


## Un geste de caméra PUR, sans rien reconstruire : où se tient et où regarde la caméra pour une case, une
## direction et un recul éventuel (en mètres, derrière le centre de la case — voir `recul_camera`). Rend
## `{ "position": Vector3, "yaw": float }`.
static func pose_de_la_camera(coord: Vector2i, direction: int, recul: float = 0.0) -> Dictionary:
	var centre := centre_de_case(coord)
	var avant: Vector2i = VECTEURS_AVANT[clampi(direction, 0, 3)]
	var recul_monde := Vector3(float(avant.x), 0.0, float(avant.y)) * recul
	# Le lacet est ramené dans ]-PI, PI] : Ouest (3) donne +PI/2, pas -3PI/2 (même quart de tour, angle lisible).
	return {
		"position": Vector3(centre.x, HAUTEUR_OEUIL, centre.z) - recul_monde,
		"yaw": wrapf(-float(direction) * PI / 2.0, -PI, PI),
	}


## LA DISTANCE (en mètres) DE LA CAMÉRA AU PREMIER MUR QUI BOUCHE LA VUE droit devant `depart`, dans
## `direction`, la caméra étant reculée de `recul` mètres derrière le centre de la case. C'est elle qui borne
## la profondeur où le combat pose ses créatures : k cases ouvertes devant avant le premier mur → le mur est
## à recul + (k + 0.5) × CASE (0 case ouverte = le mur est juste après la case du joueur). 999 = aucune limite
## (pas d'étage).
static func distance_du_mur(donjon: DonjonEtage, depart: Vector2i, direction: int, recul: float = 0.0) -> float:
	if donjon == null:
		return 999.0
	var avant: Vector2i = VECTEURS_AVANT[clampi(direction, 0, 3)]
	var ouvertes: int = 0
	# On avance tant que la case devant est ouverte (une case qui bouche la vue arrête le regard).
	while ouvertes < 128:
		var coord: Vector2i = depart + avant * (ouvertes + 1)
		if donjon.bouche_la_vue(coord):
			break
		ouvertes += 1
	return recul + (float(ouvertes) + 0.5) * CASE


## Le centre au sol d'une case, en mètres. Nord = -Z, Est = +X, Sud = +Z, Ouest = -X.
static func centre_de_case(coord: Vector2i) -> Vector3:
	return Vector3((float(coord.x) + 0.5) * CASE, 0.0, (float(coord.y) + 0.5) * CASE)


## ==============================================================================
## LA SCÈNE 3D — conteneur, vueport réduite, caméra, lumière, environnement
## ==============================================================================

func _preparer_la_scene() -> void:
	if _monde != null:
		return
	_conteneur = SubViewportContainer.new()
	_conteneur.name = "Vue"
	_conteneur.stretch = true
	_conteneur.stretch_shrink = REDUCTION
	_conteneur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ⚠️ Le nœud de la scène est en filtre LINÉAIRE (réglage de l'ancienne vue 2D) : on force NEAREST ici, sinon
	# la vueport remontée serait lissée.
	_conteneur.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_conteneur)
	_conteneur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_vueport = SubViewport.new()
	_vueport.name = "Monde3D"
	_vueport.own_world_3d = true
	_vueport.handle_input_locally = false
	_vueport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vueport.msaa_3d = Viewport.MSAA_DISABLED
	_conteneur.add_child(_vueport)

	_monde = Node3D.new()
	_monde.name = "Monde"
	_vueport.add_child(_monde)

	_camera = Camera3D.new()
	_camera.name = "Camera"
	_camera.fov = CHAMP_DE_VISION
	_camera.near = 0.05
	_camera.far = 60.0
	_camera.current = true
	_monde.add_child(_camera)

	_lanterne = OmniLight3D.new()
	_lanterne.name = "Lanterne"
	_lanterne.light_color = COULEUR_LANTERNE
	_lanterne.light_energy = ENERGIE_LANTERNE
	_lanterne.omni_range = PORTEE_LANTERNE
	_lanterne.omni_attenuation = 1.3
	_lanterne.position = Vector3(0.0, 0.0, -AVANCE_LANTERNE)
	_camera.add_child(_lanterne)

	var ambiance := Environment.new()
	ambiance.background_mode = Environment.BG_COLOR
	ambiance.background_color = COULEUR_FOND
	ambiance.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiance.ambient_light_color = COULEUR_AMBIANTE
	ambiance.ambient_light_energy = ENERGIE_AMBIANTE
	ambiance.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiance.glow_enabled = true
	ambiance.glow_intensity = ENERGIE_DE_LA_LUEUR
	ambiance.glow_strength = 1.0
	ambiance.glow_bloom = 0.0
	ambiance.glow_hdr_threshold = SEUIL_DE_LA_LUEUR
	ambiance.fog_enabled = true
	ambiance.fog_light_color = COULEUR_BROUILLARD
	ambiance.fog_density = DENSITE_BROUILLARD
	_environnement = WorldEnvironment.new()
	_environnement.name = "Ambiance"
	_environnement.environment = ambiance
	_monde.add_child(_environnement)

	_geometrie = Node3D.new()
	_geometrie.name = "Geometrie"
	_monde.add_child(_geometrie)


## Pose la caméra au centre de la case du joueur, à hauteur d'œil, tournée selon la direction.
func _placer_la_camera() -> void:
	if _camera == null:
		return
	_arreter_l_animation_camera()
	var pose := pose_de_la_camera(pos_joueur, clampi(dir_joueur, 0, 3), recul_camera)
	_camera.position = pose["position"]
	_lacet_camera = pose["yaw"]
	_camera.rotation = Vector3(0.0, _lacet_camera, 0.0)
	_pose_camera = _camera.position
	_a_une_pose_camera = true


## LE PAS DE MARCHE (`sens` = 1 vers l'avant, -1 vers l'arrière) : la caméra part de la case `depart`
## (celle qu'on vient de quitter) et glisse jusqu'à sa nouvelle pose de repos, avec la poussée et la plongée
## du pas. `position_visuelle_depart` permet d'enchaîner depuis la position visuelle courante quand un pas
## précédent n'était pas fini. Appelé par le donjon après chaque pas réussi seulement — un pas bloqué, un
## demi-tour ou un chargement d'étage ne l'animent pas.
func animer_le_deplacement(
	depart: Vector2i, direction_depart: int, sens: int, position_visuelle_depart: Variant = null
) -> void:
	if _camera == null or not _a_une_pose_camera or (sens != 1 and sens != -1):
		return
	var position_depart: Vector3
	if position_visuelle_depart is Vector3:
		position_depart = position_visuelle_depart as Vector3
	else:
		var pose_depart := pose_de_la_camera(depart, clampi(direction_depart, 0, 3), recul_camera)
		position_depart = pose_depart["position"]
	_arreter_l_animation_camera()
	_camera.position = position_depart
	_camera.rotation = Vector3(0.0, _lacet_camera, 0.0)
	var avant: Vector2i = VECTEURS_AVANT[clampi(dir_joueur, 0, 3)]
	var direction := Vector3(float(avant.x), 0.0, float(avant.y))
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(
		_poser_le_pas.bind(position_depart, _pose_camera, direction, sens), 0.0, 1.0, DUREE_PAS
	)
	tween.tween_callback(_terminer_l_animation_camera)
	_tween_pas = tween


## UNE ROTATION d'un quart de tour (`direction_depart` = direction d'avant) : la caméra TOURNE de son
## ancien regard jusqu'au nouveau, SANS bond ni plongée — sa position ne bouge pas, seul le lacet change.
## `lacet_visuel` permet d'enchaîner depuis l'orientation visuelle courante si une rotation n'était pas finie.
func animer_la_rotation(direction_depart: int, lacet_visuel: Variant = null) -> void:
	if _camera == null or not _a_une_pose_camera:
		return
	var lacet_depart: float
	if lacet_visuel is float:
		lacet_depart = lacet_visuel as float
	else:
		lacet_depart = wrapf(-float(clampi(direction_depart, 0, 3)) * PI / 2.0, -PI, PI)
	_arreter_l_animation_camera()
	_camera.position = _pose_camera
	_camera.rotation = Vector3(0.0, lacet_depart, 0.0)
	var delta := wrapf(_lacet_camera - lacet_depart, -PI, PI)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_poser_le_lacet.bind(lacet_depart, delta), 0.0, 1.0, DUREE_ROTATION)
	tween.tween_callback(_terminer_l_animation_camera)
	_tween_pas = tween


func _poser_le_lacet(avancement: float, lacet_depart: float, delta: float) -> void:
	if _camera == null:
		return
	_camera.rotation = Vector3(0.0, lacet_depart + delta * avancement, 0.0)


## LA POSITION DE LA CAMÉRA À UN MOMENT DU PAS (`avancement` va de 0 à 1) : elle va de `depart` à `arrivee`,
## avec une cloche qui la pousse un peu le long du regard selon `sens` (+1 avant, -1 arrière) et fait plonger
## l'œil au milieu. Exactement `depart` à 0 et `arrivee` à 1.
static func position_du_pas(
	depart: Vector3, arrivee: Vector3, direction: Vector3, sens: int, avancement: float
) -> Vector3:
	if avancement <= 0.0:
		return depart
	if avancement >= 1.0:
		return arrivee
	var cloche := sin(avancement * PI)
	return depart.lerp(arrivee, avancement) \
		+ direction * (float(sens) * AMPLITUDE_AVANT_PAS * cloche) \
		- Vector3(0.0, AMPLITUDE_HAUT_PAS * cloche, 0.0)


func _poser_le_pas(
	avancement: float, depart: Vector3, arrivee: Vector3, direction: Vector3, sens: int
) -> void:
	if _camera == null:
		return
	_camera.position = position_du_pas(depart, arrivee, direction, sens, avancement)


func _terminer_l_animation_camera() -> void:
	if _camera != null and _a_une_pose_camera:
		_camera.position = _pose_camera
		_camera.rotation = Vector3(0.0, _lacet_camera, 0.0)
	_tween_pas = null


func _arreter_l_animation_camera() -> void:
	if _tween_pas != null and _tween_pas.is_valid():
		_tween_pas.kill()
	_tween_pas = null


## ==============================================================================
## LA CONSTRUCTION DU MONDE À PARTIR DE LA GRILLE ASCII
## ==============================================================================

## Combien de colonnes et de lignes la grille ASCII porte-t-elle (les lignes peuvent avoir des longueurs
## différentes : on prend la plus longue, comme `get_code_case` qui rend « # » au-delà).
func _dimensions_de_la_grille() -> Vector2i:
	if etage == null:
		return Vector2i.ZERO
	var lignes: int = etage.carte_grille.size()
	var colonnes: int = 0
	for i in range(lignes):
		colonnes = maxi(colonnes, etage._decouper_ligne(etage.carte_grille[i]).size())
	return Vector2i(colonnes, lignes)


func _construire_le_monde() -> void:
	_etage_construit = etage
	_dynamiques.clear()
	if _geometrie == null:
		return
	for enfant in _geometrie.get_children():
		_geometrie.remove_child(enfant)
		enfant.queue_free()
	if etage == null:
		return
	var dims := _dimensions_de_la_grille()
	for y in range(dims.y):
		for x in range(dims.x):
			var coord := Vector2i(x, y)
			var code: String = etage.get_code_case(coord)
			if CodesDonjon.est_mur(code):
				continue
			# ⭐ UNE CASE OÙ LE JOUEUR PEUT SE TENIR : les codes qui « bouchent la vue » SANS être des murs
			# (portes P/PV, escaliers S/M) se TRAVERSENT. Le joueur peut s'y trouver : la case reçoit donc
			# son SOL, son PLAFOND et ses MURS LATÉRAUX (faces vers les voisins qui bouchent la vue), comme
			# une case ouverte — mais pas les objets de son code (la porte/l'escalier est dessiné sur la
			# face que voit la case d'en face).
			var traversable_qui_bouche: bool = CodesDonjon.bouche_la_vue(code)
			if traversable_qui_bouche:
				# Une DESCENTE (« S ») n'a pas de dalle au sol : sa volée s'enfonce SOUS le sol derrière
				# l'ouverture, une dalle à y=0 la cacherait entièrement.
				if not CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS):
					_ajouter_le_sol(coord)
				_ajouter_le_plafond(coord)
			else:
				_ajouter_le_sol_et_le_plafond(coord)
			for dir_idx in range(4):
				var voisin: Vector2i = coord + VECTEURS_AVANT[dir_idx]
				if etage.bouche_la_vue(voisin):
					_ajouter_face(coord, dir_idx)
			if not traversable_qui_bouche:
				_ajouter_les_objets_de_case(coord, code)


## Le SOL et le PLAFOND d'une case où l'on peut marcher : les matériaux des codes `SOL` (« . ») et `PLAFOND`
## (« ^ ») de l'étage, tuilés à l'échelle du pack ; un aplat sombre si l'étage n'en déclare pas.
func _ajouter_le_sol_et_le_plafond(coord: Vector2i) -> void:
	_ajouter_le_sol(coord)
	_ajouter_le_plafond(coord)


func _ajouter_le_sol(coord: Vector2i) -> void:
	_ajouter_une_surface(
		centre_de_case(coord), Vector3.ZERO, etage.materiau_de_case(CodesDonjon.SOL), COULEUR_SOL_SOMBRE)


func _ajouter_le_plafond(coord: Vector2i) -> void:
	_ajouter_une_surface(
		centre_de_case(coord) + Vector3(0.0, HAUTEUR_MUR, 0.0), Vector3(PI, 0.0, 0.0),
		etage.materiau_de_case(CodesDonjon.PLAFOND), COULEUR_PLAFOND_SOMBRE)


func _ajouter_une_surface(lieu: Vector3, orientation: Vector3, materiau: Materiau, couleur_de_repli: Color) -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2(CASE, CASE)
	var noeud := MeshInstance3D.new()
	noeud.mesh = plan
	if materiau != null and materiau.texture != null:
		noeud.material_override = _materiau_tuile(
			materiau.texture, materiau.normale,
			Vector2(
				CASE * PIXELS_PAR_METRE / float(materiau.texture.get_width()),
				CASE * PIXELS_PAR_METRE / float(materiau.texture.get_height())
			)
		)
	else:
		noeud.material_override = _materiau_couleur(couleur_de_repli)
	noeud.position = lieu
	noeud.rotation = orientation
	_geometrie.add_child(noeud)


## La FACE que voit `coord_ouverte` en regardant dans `dir_idx` : elle porte le code de la case voisine.
func _ajouter_face(coord_ouverte: Vector2i, dir_idx: int) -> void:
	var voisin: Vector2i = coord_ouverte + VECTEURS_AVANT[dir_idx]
	var code: String = etage.get_code_case(voisin)
	var dir_monde := Vector3(float(VECTEURS_AVANT[dir_idx].x), 0.0, float(VECTEURS_AVANT[dir_idx].y))
	var base: Vector3 = centre_de_case(coord_ouverte) + dir_monde * (CASE * 0.5)
	var yaw: float = LACETS_YAW[dir_idx]
	var racine := Node3D.new()
	racine.name = "Face_%d_%d_%d" % [voisin.x, voisin.y, dir_idx]
	_geometrie.add_child(racine)

	# 1. Un placeable qui OCCUPE la face avec son image (`texture_face`) remplace tout le mur. S'il porte un
	# MODÈLE 3D, c'est le modèle qui prime (voir plus bas, après le mur de fond).
	var placeable := _placeable_de_case(voisin)
	if placeable != null and placeable.est_face and placeable.modele == null and placeable.texture_face != null:
		_ajouter_image_de_face(racine, base, yaw, dir_monde, placeable.texture_face, null, null, 0.0)
		_enregistrer_dynamique(racine, "face_placeable", voisin, code, placeable)
		return

	# 2. Le fond, puis le matériau du code (carré = toute la face tuilée ; portrait = panneau devant le mur).
	var materiau: Materiau = etage.materiau_de_case(code)
	var modele_du_materiau: PackedScene = materiau.modele if materiau != null else null
	var carre: bool = materiau != null and materiau.texture != null and not est_panneau(materiau.texture)
	var escalier_perce: bool = false
	if carre:
		_ajouter_image_de_face(racine, base, yaw, dir_monde, materiau.texture, materiau.normale, materiau.emissive, 0.0)
	else:
		# Un escalier SANS matériau : le mur est PERCÉ et la volée se voit dans l'ouverture (montante ou
		# descendante). Sans modèle, on retombe sur le mur plein et les quatre blocs dessinés.
		var est_escalier: bool = CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS) \
			or CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT)
		if est_escalier and (materiau == null or materiau.texture == null):
			escalier_perce = _ajouter_un_escalier_perce(
				racine, base, yaw, dir_monde, CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT),
				modele_du_materiau)
		if not escalier_perce:
			_ajouter_mur_de_fond(racine, base, yaw, dir_monde)
		if materiau != null and materiau.texture != null:
			_ajouter_image_de_face(racine, base, yaw, dir_monde, materiau.texture, materiau.normale, materiau.emissive, 0.02)
		elif _est_une_porte(code):
			_ajouter_une_porte_de_repli(
				racine, base, yaw, dir_monde, CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE),
				modele_du_materiau)
	if materiau != null and materiau.surcouche != null:
		_ajouter_image_de_face(
			racine, base, yaw, dir_monde, materiau.surcouche,
			materiau.normale_surcouche, materiau.emissive_surcouche, 0.04, true)

	# 3. Un placeable qui se DRESSE devant sa face (un autel, une statue) : son MODÈLE 3D (posé contre la face),
	# sinon son image debout.
	if placeable != null and placeable.est_face:
		if placeable.modele != null:
			_ajouter_un_placeable_a_modele_de_face(racine, base, yaw, dir_monde, voisin, code, placeable)
		elif placeable.texture_face == null and placeable.texture != null:
			var sprite := _poser_un_sprite(racine, base - dir_monde * 0.45, placeable.texture)
			_enregistrer_dynamique(sprite, "placeable", voisin, code, placeable)

	# 4. La TORCHE d'un mur « #T » sans image dédiée (son modèle : celui du matériau, sinon celui du pack).
	if CodesDonjon.est_de_famille(code, CodesDonjon.MUR_TORCHE) and etage.texture_de_case(code) == null:
		_ajouter_une_torche(racine, base, yaw, dir_monde, modele_du_materiau)

	# 5. Les MARCHES d'un escalier (le « S » et le « M ») : déjà posées dans leur ouverture si le mur a été
	# percé ; sinon le repli dessiné à quatre blocs (ou le modèle devant un matériau d'escalier).
	if not escalier_perce and (CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_BAS) \
			or CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT)):
		_ajouter_des_marches(
			racine, base, yaw, dir_monde, CodesDonjon.est_de_famille(code, CodesDonjon.ESCALIER_HAUT))


## Le MUR DE FOND d'une face : le matériau du code `MUR` (« # ») de l'étage, ou un aplat sombre. C'est lui que
## l'on voit derrière un panneau (une porte, une niche) et sous tout code sans image.
func _ajouter_mur_de_fond(racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3) -> void:
	var mur: Texture2D = etage.texture_du_mur()
	if mur != null:
		_ajouter_image_de_face(racine, base, yaw, dir_monde, mur, etage.normale_de_case(CodesDonjon.MUR), null, 0.0)
		return
	_ajouter_un_quad(
		racine, base + Vector3(0.0, HAUTEUR_MUR * 0.5, 0.0), yaw,
		Vector2(CASE, HAUTEUR_MUR), _materiau_couleur(COULEUR_MUR_SOMBRE))


## Pose une IMAGE sur une face : un mur carré est TUILÉ sur toute la face (64 px = 2 m) ; une image PORTRAIT
## est un PANNEAU à sa taille réelle (64×96 = 2 m × 3 m), centré en largeur et posé au sol. `decalage` avance
## l'image vers le joueur (surcouche, lueur) pour qu'elle ne se batte pas avec le fond.
func _ajouter_image_de_face(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, texture: Texture2D,
	normale: Texture2D, lueur: Texture2D, decalage: float, transparence: bool = false
) -> void:
	if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
		return
	var taille: Vector2
	var echelle_uv := Vector2.ONE
	if est_panneau(texture):
		taille = taille_du_panneau(texture)
	else:
		taille = Vector2(CASE, HAUTEUR_MUR)
		echelle_uv = Vector2(
			CASE * PIXELS_PAR_METRE / float(texture.get_width()),
			HAUTEUR_MUR * PIXELS_PAR_METRE / float(texture.get_height())
		)
	# ⚠️ `dir_monde` va de la case du joueur VERS le mur : « avancer l'image vers le joueur » s'écrit donc MOINS.
	var centre := base - dir_monde * decalage + Vector3(0.0, taille.y * 0.5, 0.0)
	_ajouter_un_quad(racine, centre, yaw, taille, _materiau_tuile(texture, normale, echelle_uv, transparence))
	if lueur != null:
		_ajouter_un_quad(
			racine, base - dir_monde * (decalage + 0.02) + Vector3(0.0, taille.y * 0.5, 0.0),
			yaw, taille, _materiau_lueur(lueur))


## Une porte SANS image : le modèle du MATÉRIAU s'il en porte un, sinon le battant du PACK (studded pour « P »,
## iron pour « PV ») posé sur la face et mis à l'échelle de notre mur ; sans modèle, son panneau dessiné.
func _ajouter_une_porte_de_repli(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, verrouillee: bool,
	modele_personnalise: PackedScene = null
) -> void:
	var modele := _instancier_modele(modele_personnalise)
	if modele == null:
		modele = _charger_modele("door/door_iron" if verrouillee else "door/door_studded")
	if modele != null:
		modele.name = "Porte"
		modele.position = base - dir_monde * 0.06
		modele.rotation = Vector3(0.0, yaw, 0.0)
		# Le modèle du pack fait ≈ 1 m × 1,9 m : il monte aux neuf dixièmes de la hauteur de NOS murs (3 m),
		# sans jamais les dépasser, en gardant ses proportions.
		var taille := _taille_du_modele(modele)
		if taille.y > 0.001:
			var echelle := (HAUTEUR_MUR * 0.9) / taille.y
			modele.scale = Vector3(echelle, echelle, echelle)
		racine.add_child(modele)
		return
	var battant := BoxMesh.new()
	var largeur: float = CASE * 0.56
	var hauteur: float = HAUTEUR_MUR * 0.85
	battant.size = Vector3(largeur, hauteur, 0.14)
	var noeud := MeshInstance3D.new()
	noeud.mesh = battant
	noeud.material_override = _materiau_couleur(COULEUR_PORTE_VERROUILLEE if verrouillee else COULEUR_PORTE)
	noeud.position = base - dir_monde * 0.08 + Vector3(0.0, hauteur * 0.5, 0.0)
	noeud.rotation = Vector3(0.0, yaw, 0.0)
	racine.add_child(noeud)


func _est_une_porte(code: String) -> bool:
	return CodesDonjon.est_de_famille(code, CodesDonjon.PORTE) \
		or CodesDonjon.est_de_famille(code, CodesDonjon.PORTE_VERROUILLEE)


func _ajouter_une_torche(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, modele_personnalise: PackedScene = null
) -> void:
	# Le modèle du pack a son origine AU PIED DU MUR et la torche déjà haute (1,6–2,2 m) ; sa lumière est à
	# 0,26 m devant la face et 2,26 m du sol (index.json). Le même point sert à la lanterne et à la flamme.
	var vers_le_joueur := -dir_monde
	var lieu := base + vers_le_joueur * 0.26 + Vector3(0.0, HAUTEUR_TORCHE, 0.0)
	var lumiere := OmniLight3D.new()
	lumiere.light_color = COULEUR_TORCHE
	lumiere.light_energy = ENERGIE_TORCHE
	lumiere.omni_range = PORTEE_TORCHE
	lumiere.omni_attenuation = 1.4
	lumiere.position = lieu
	racine.add_child(lumiere)
	var modele := _instancier_modele(modele_personnalise)
	if modele == null:
		modele = _charger_modele("object/torch_wall")
	if modele != null:
		modele.name = "Torche"
		modele.position = base
		modele.rotation = Vector3(0.0, yaw, 0.0)
		racine.add_child(modele)
	var sphere := SphereMesh.new()
	sphere.radius = 0.06
	sphere.height = 0.12
	var flamme := MeshInstance3D.new()
	flamme.mesh = sphere
	flamme.material_override = _materiau_couleur(COULEUR_FLAMME, 1.6)
	flamme.position = lieu
	racine.add_child(flamme)


## Un MUR PERCÉ d'une ouverture rectangulaire (une porte d'escalier) : quatre pans de mur autour du trou.
## `largeur` = largeur de l'ouverture, `bas` et `haut` = ses limites en hauteur depuis le sol.
func _ajouter_un_mur_perce(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, largeur: float, bas: float, haut: float
) -> void:
	var lateral := Vector3(-dir_monde.z, 0.0, dir_monde.x)
	var mur: Texture2D = etage.texture_du_mur()
	var normale: Texture2D = etage.normale_de_case(CodesDonjon.MUR)
	var cote: float = (CASE - largeur) * 0.5
	if cote > 0.001:
		for signe: float in [-1.0, 1.0]:
			_ajouter_un_pan_de_mur(
				racine, base + lateral * signe * (largeur * 0.5 + cote * 0.5) + Vector3(0.0, HAUTEUR_MUR * 0.5, 0.0),
				yaw, Vector2(cote, HAUTEUR_MUR), mur, normale)
	if bas > 0.001:
		_ajouter_un_pan_de_mur(racine, base + Vector3(0.0, bas * 0.5, 0.0), yaw, Vector2(largeur, bas), mur, normale)
	var reste: float = HAUTEUR_MUR - haut
	if reste > 0.001:
		_ajouter_un_pan_de_mur(
			racine, base + Vector3(0.0, haut + reste * 0.5, 0.0), yaw, Vector2(largeur, reste), mur, normale)


## Un pan du mur de fond à sa taille réelle (pour encadrer une ouverture) : l'image du mur tuilée à l'échelle
## du pack, ou un aplat sombre sans mur.
func _ajouter_un_pan_de_mur(
	racine: Node3D, centre: Vector3, yaw: float, taille: Vector2, mur: Texture2D, normale: Texture2D
) -> void:
	if mur != null:
		var echelle_uv := Vector2(
			taille.x * PIXELS_PAR_METRE / float(mur.get_width()),
			taille.y * PIXELS_PAR_METRE / float(mur.get_height()))
		_ajouter_un_quad(racine, centre, yaw, taille, _materiau_tuile(mur, normale, echelle_uv))
	else:
		_ajouter_un_quad(racine, centre, yaw, taille, _materiau_couleur(COULEUR_MUR_SOMBRE))


## Un ESCALIER dans une ouverture du mur (le mur est percé par _ajouter_un_mur_perce).
##   • « M » (MONTÉE) : la volée du PACK monte vers son plateau, contre le mur, et le mur est ouvert AU-DESSUS
##     du plateau — les marches semblent y entrer. Rend false si le modèle manque.
##   • « S » (DESCENTE) : un palier au seuil puis des marches de pierre qui descendent sous le sol, dans le
##     noir derrière l'ouverture. ⚠️ Le pack n'a pas de volée descendante : ses escaliers sont des blocs pleins
##     qui montent, et retournés leur plateau masquerait toute la descente. On dessine donc la descente, aux
##     mêmes images de pierre que le mur.
##   • `modele_personnalise` (le `Materiau.modele` du code) a PRIORITÉ sur le pack et sur la descente dessinée :
##     posé tel quel pour « M » ; retourné et enfoncé de sa hauteur pour « S » (convention du pack : plateau
##     au mur, marches vers +Z).
func _ajouter_un_escalier_perce(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, monte: bool,
	modele_personnalise: PackedScene = null
) -> bool:
	var modele := _instancier_modele(modele_personnalise)
	if modele == null:
		if not monte:
			# Descente sans modèle fourni : la volée de pierre dessinée (le pack n'a pas de volée descendante).
			var largeur: float = minf(CASE * 0.48, 2.4)
			var hauteur: float = minf(HAUTEUR_MUR * 0.8, 2.4)
			_ajouter_un_mur_perce(racine, base, yaw, dir_monde, largeur, 0.0, hauteur)
			_ajouter_les_marches_descendantes(racine, base, yaw, dir_monde, largeur)
			return true
		modele = _charger_modele("transition/stairs_crypt_1m")
	if modele == null:
		return false
	var taille := _taille_du_modele(modele)
	if taille.x <= 0.001 or taille.y <= 0.001 or taille.z <= 0.001:
		modele.free()
		return false
	modele.name = "Escalier"
	var echelle: float = minf(1.0, (CASE * 0.7) / taille.x)
	var largeur_m: float = minf(taille.x * echelle + 0.2, CASE * 0.6)
	if monte:
		# MONTÉE : le plateau contre le mur, l'ouverture pratiquée AU-DESSUS du plateau.
		var plateau: float = taille.y * echelle
		var haut: float = minf(HAUTEUR_MUR * 0.85, plateau + 1.5)
		_ajouter_un_mur_perce(racine, base, yaw, dir_monde, largeur_m, minf(plateau, HAUTEUR_MUR * 0.5), haut)
		modele.scale = Vector3(echelle, echelle, echelle)
		modele.position = base
		modele.rotation = Vector3(0.0, yaw, 0.0)
	else:
		# DESCENTE (modèle fourni par le matériau) : retourné et enfoncé de sa hauteur — son plateau arrive au
		# niveau du sol, ses marches descendent derrière l'ouverture du mur.
		var hauteur_s: float = minf(HAUTEUR_MUR * 0.8, 2.4)
		_ajouter_un_mur_perce(racine, base, yaw, dir_monde, largeur_m, 0.0, hauteur_s)
		modele.scale = Vector3(echelle, echelle, echelle)
		modele.position = base + dir_monde * 0.02 + Vector3(0.0, -taille.y * echelle, 0.0)
		modele.rotation = Vector3(0.0, yaw + PI, 0.0)
	racine.add_child(modele)
	return true


## La DESCENTE dessinée dans son ouverture : un palier au seuil, puis des marches qui s'enfoncent sous le sol.
## ⚠️ Le profil est TRÈS DOUX (12 cm de haut, 70 cm de profond) à dessein : depuis la case d'en face, la ligne
## de vue rase le bord du seuil ; une pente plus raide passerait sous ce bord et l'on ne verrait que du noir.
## Large et douce, la volée montre ses quatre marches empilées dans l'ouverture avant de se perdre dans le noir.
func _ajouter_les_marches_descendantes(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, largeur: float
) -> void:
	var mur: Texture2D = etage.texture_du_mur()
	var normale: Texture2D = etage.normale_de_case(CodesDonjon.MUR)
	var hauteur_marche := 0.12
	var profondeur_marche := 0.7
	var materiau: Material
	if mur != null:
		materiau = _materiau_tuile(
			mur, normale,
			Vector2(
				largeur * PIXELS_PAR_METRE / float(mur.get_width()),
				profondeur_marche * PIXELS_PAR_METRE / float(mur.get_height())
			))
	else:
		materiau = _materiau_couleur(COULEUR_MARCHES)
	var largeur_marche: float = maxf(0.5, largeur - 0.16)
	var nombre_de_marches := 4
	var palier := 0.4
	var fond: float = -hauteur_marche * float(nombre_de_marches) - 0.5
	# Le palier du seuil (sa surface est au ras du sol du couloir).
	_ajouter_un_bloc_de_marche(
		racine, base, yaw, dir_monde, materiau, largeur_marche, palier, 0.0, fond, palier * 0.5)
	for k in range(nombre_de_marches):
		var dessus: float = -hauteur_marche * float(k + 1)
		var debut: float = palier + profondeur_marche * float(k)
		var centre: float = debut + profondeur_marche * 0.5
		_ajouter_un_bloc_de_marche(
			racine, base, yaw, dir_monde, materiau, largeur_marche, profondeur_marche, dessus, fond, centre)


## Un bloc plein de l'escalier descendu : sa face supérieure est à `dessus`, il descend jusqu'à `fond`, et son
## centre est à `profondeur` mètres derrière le mur.
func _ajouter_un_bloc_de_marche(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, materiau: Material,
	largeur: float, profondeur: float, dessus: float, fond: float, distance: float
) -> void:
	var boite := BoxMesh.new()
	boite.size = Vector3(largeur, maxf(0.01, dessus - fond), profondeur)
	var noeud := MeshInstance3D.new()
	noeud.mesh = boite
	noeud.material_override = materiau
	noeud.position = base + dir_monde * distance + Vector3(0.0, (dessus + fond) * 0.5, 0.0)
	noeud.rotation = Vector3(0.0, yaw, 0.0)
	racine.add_child(noeud)


## Les marches dessinées en repli (modèle absent) : quatre blocs en escalier DEVANT le mur plein. « M » monte
## vers le mur, « S » descend (quand le modèle du pack est là, _ajouter_un_escalier_perce s'en charge).
func _ajouter_des_marches(racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, monte: bool) -> void:
	var pose := _charger_modele("transition/stairs_crypt_1m")
	if pose != null:
		# Un matériau d'escalier habille la face : le modèle du pack se pose simplement devant.
		pose.name = "Escalier"
		pose.position = base
		pose.rotation = Vector3(0.0, yaw, 0.0)
		racine.add_child(pose)
		return
	var hauteurs: Array[float] = [0.64, 0.48, 0.32, 0.16]
	for k in range(hauteurs.size()):
		var hauteur: float = hauteurs[k] if monte else hauteurs[hauteurs.size() - 1 - k]
		hauteur *= HAUTEUR_MUR / 3.0
		var marche := BoxMesh.new()
		marche.size = Vector3(CASE * 0.66, hauteur, 0.28)
		var noeud := MeshInstance3D.new()
		noeud.mesh = marche
		noeud.material_override = _materiau_couleur(COULEUR_MARCHES)
		noeud.position = base - dir_monde * (0.18 + float(k) * 0.28) + Vector3(0.0, hauteur * 0.5, 0.0)
		# Les marches traversent la face : leur longueur suit la direction du mur.
		noeud.rotation = Vector3(0.0, atan2(dir_monde.x, dir_monde.z), 0.0)
		racine.add_child(noeud)


## ==============================================================================
## LES OBJETS DE CASE : placeables au sol, coffres, téléporteur, sortie
## ⚠️ Un BOSS (« B ») n'a AUCUN objet à l'écran : c'est une rencontre qui se déclenche à l'arrivée sur la case.
## ==============================================================================

func _ajouter_les_objets_de_case(coord: Vector2i, code: String) -> void:
	var placeable := _placeable_de_case(coord)
	if placeable != null:
		# Un placeable qui OCCUPE LA FACE est dessiné par `_ajouter_face` sur la face que voient les voisins :
		# son code ne doit pas poser EN PLUS son objet au centre de la case (un coffre en double, caché
		# derrière la face).
		if placeable.est_face:
			return
		# Un placeable AU SOL avec un MODÈLE 3D : son modèle (et son état ouvert s'il en a un) ; sinon son image ;
		# sans art (ni modèle ni image), le code garde son propre objet : un coffre reste un coffre.
		if placeable.modele != null and _ajouter_un_placeable_a_modele(coord, code, placeable):
			return
		if placeable.texture != null:
			var sprite := _poser_un_sprite(_geometrie, centre_de_case(coord), placeable.texture)
			_enregistrer_dynamique(sprite, "placeable", coord, code, placeable)
			return
	if CodesDonjon.est_de_famille(code, CodesDonjon.COFFRE):
		_ajouter_un_coffre(coord, code)
	elif CodesDonjon.est_de_famille(code, CodesDonjon.TELEPORTEUR):
		_ajouter_un_teleporteur(coord, code)
	elif CodesDonjon.est_de_famille(code, CodesDonjon.SORTIE):
		_ajouter_une_sortie(coord, code)


## Un placeable de CASE qui porte un modèle 3D : le modèle (et son état ouvert, s'il en a un) sous un même
## nœud, que _mettre_a_jour_le_dynamique tourne vers le joueur. Rend false si aucun modèle n'a pu naître.
func _ajouter_un_placeable_a_modele(coord: Vector2i, code: String, placeable: FichePlaceable) -> bool:
	var ferme := _instancier_modele(placeable.modele)
	if ferme == null:
		return false
	var noeud := Node3D.new()
	noeud.name = "Placeable"
	noeud.position = centre_de_case(coord)
	ferme.name = "Modele"
	noeud.add_child(ferme)
	var ouvert := _instancier_modele(placeable.modele_ouvert)
	if ouvert != null:
		ouvert.name = "ModeleOuvert"
		ouvert.visible = false
		noeud.add_child(ouvert)
	_geometrie.add_child(noeud)
	_enregistrer_dynamique(noeud, "placeable_modele", coord, code, placeable)
	return true


## Un placeable de FACE qui porte un modèle 3D : posé contre la face, à sa taille réelle du pack — rapetissé
## sans déformation s'il dépasse la hauteur du mur.
func _ajouter_un_placeable_a_modele_de_face(
	racine: Node3D, base: Vector3, yaw: float, dir_monde: Vector3, voisin: Vector2i, code: String,
	placeable: FichePlaceable
) -> bool:
	var ferme := _instancier_modele(placeable.modele)
	if ferme == null:
		return false
	# Le modèle ET son état ouvert vivent sous un même nœud, comme un placeable au sol : la vue bascule
	# `Modele` / `ModeleOuvert` quand la case entre dans les coffres ouverts.
	var noeud := Node3D.new()
	noeud.name = "PlaceableDeFace"
	noeud.position = base - dir_monde * 0.06
	noeud.rotation = Vector3(0.0, yaw, 0.0)
	ferme.name = "Modele"
	noeud.add_child(ferme)
	var ouvert := _instancier_modele(placeable.modele_ouvert)
	if ouvert != null:
		ouvert.name = "ModeleOuvert"
		ouvert.visible = false
		noeud.add_child(ouvert)
	var taille := _taille_du_modele(noeud)
	if taille.y > HAUTEUR_MUR * 0.95 and taille.y > 0.001:
		var echelle: float = (HAUTEUR_MUR * 0.9) / taille.y
		noeud.scale = Vector3(echelle, echelle, echelle)
	racine.add_child(noeud)
	_enregistrer_dynamique(noeud, "face_placeable", voisin, code, placeable)
	return true


func _ajouter_un_coffre(coord: Vector2i, code: String) -> void:
	var noeud := Node3D.new()
	noeud.name = "Coffre"
	noeud.position = centre_de_case(coord)
	# Le coffre du pack, dans ses deux états : le fermé et l'ouvert se montrent l'un ou l'autre (voir
	# _mettre_a_jour_le_dynamique). Sans modèles : la boîte plate que l'ouverture aplatit.
	var ferme := _charger_modele("object/chest_closed")
	var ouvert := _charger_modele("object/chest_open_empty")
	if ferme != null and ouvert != null:
		ferme.name = "Ferme"
		ouvert.name = "Ouvert"
		ouvert.visible = false
		noeud.add_child(ferme)
		noeud.add_child(ouvert)
	else:
		var boite := BoxMesh.new()
		boite.size = Vector3(CASE * 0.35, CASE * 0.26, CASE * 0.30)
		var maille := MeshInstance3D.new()
		maille.mesh = boite
		maille.material_override = _materiau_couleur(COULEUR_COFFRE)
		maille.position = Vector3(0.0, boite.size.y * 0.5, 0.0)
		noeud.add_child(maille)
	_geometrie.add_child(noeud)
	_enregistrer_dynamique(noeud, "coffre", coord, code, null)


func _ajouter_un_teleporteur(coord: Vector2i, code: String) -> void:
	var centre := centre_de_case(coord)
	# Le MODÈLE DU MATÉRIAU du code (« T ») a priorité ; sinon le cercle de runes du pack ; sinon le disque.
	var materiau: Materiau = etage.materiau_de_case(code)
	var modele := _instancier_modele(materiau.modele if materiau != null else null)
	if modele == null:
		modele = _charger_modele("ground/rune_circle_teal")
	if modele != null:
		modele.name = "Teleporteur"
		modele.position = centre
		_geometrie.add_child(modele)
		_enregistrer_dynamique(modele, "decor", coord, code, null)
		return
	var disque := CylinderMesh.new()
	disque.top_radius = CASE * 0.32
	disque.bottom_radius = CASE * 0.32
	disque.height = 0.02
	var noeud := MeshInstance3D.new()
	noeud.name = "Teleporteur"
	noeud.mesh = disque
	noeud.material_override = _materiau_couleur(COULEUR_TELEPORTEUR, 1.2, true)
	noeud.position = centre + Vector3(0.0, 0.03, 0.0)
	_geometrie.add_child(noeud)
	_enregistrer_dynamique(noeud, "decor", coord, CodesDonjon.TELEPORTEUR, null)


func _ajouter_une_sortie(coord: Vector2i, code: String) -> void:
	var centre := centre_de_case(coord)
	# La porte ET sa lumière vivent sous un même nœud : quand la case du joueur cache la sortie, la lumière
	# disparaît avec — sinon un halo éclairerait le couloir sans rien qui le justifie.
	var racine := Node3D.new()
	racine.name = "Sortie"
	racine.position = centre
	# ⭐ LE MODÈLE DU MATÉRIAU DU CODE (« E ») A PRIORITÉ : une fiche « matériaux » peut remplacer l'arche par
	# son propre .gltf (posé au centre de la case, rapetissé seulement s'il dépasse le couloir) ; sinon
	# l'ARCHE DE PIERRE INTÉRIEURE est bâtie dans la matière du mur de l'étage.
	var materiau: Materiau = etage.materiau_de_case(code)
	var modele := _instancier_modele(materiau.modele if materiau != null else null)
	if modele != null:
		modele.name = "Modele"
		_ajuster_le_modele_de_case(modele)
		racine.add_child(modele)
	else:
		_ajouter_une_arche_de_sortie(racine)
	var lumiere := OmniLight3D.new()
	lumiere.light_color = COULEUR_LUEUR_SORTIE
	lumiere.light_energy = 1.4
	lumiere.omni_range = 4.5
	lumiere.name = "Lumiere"
	lumiere.position = Vector3(0.0, 1.4, 0.0)
	racine.add_child(lumiere)
	_geometrie.add_child(racine)
	_enregistrer_dynamique(racine, "decor", coord, code, null)


## L'ARCHE DE SORTIE d'un étage : une arche de pierre à la taille de nos couloirs, bâtie sur la matière du
## mur (« # ») de l'étage, avec l'ouverture sombre d'un pas de porte qui mène dehors. Rendue sous le nœud
## « Arche », dans le repère de la case (face avant vers +Z, puis tournée face au joueur par la vue).
func _ajouter_une_arche_de_sortie(racine: Node3D) -> void:
	var arche := Node3D.new()
	arche.name = "Arche"
	var largeur_totale: float = minf(CASE * 0.68, 3.4)
	var epaisseur: float = 0.38
	var largeur_pied: float = 0.42
	var ouverture: float = largeur_totale - largeur_pied * 2.0
	var rayon: float = ouverture * 0.5
	var rayon_exterieur: float = rayon + largeur_pied
	var hauteur_totale: float = HAUTEUR_MUR * 0.88
	var hauteur_pieds: float = hauteur_totale - rayon_exterieur
	# L'ouverture sombre : un rectangle sous le cintre et un disque dans le cintre, un peu en retrait.
	var fond := _materiau_couleur(Color(0.03, 0.04, 0.07), 0.15)
	var bas := QuadMesh.new()
	bas.size = Vector2(ouverture, hauteur_pieds)
	var bas_noeud := MeshInstance3D.new()
	bas_noeud.name = "Ouverture"
	bas_noeud.mesh = bas
	bas_noeud.material_override = fond
	bas_noeud.position = Vector3(0.0, hauteur_pieds * 0.5, -epaisseur * 0.35)
	arche.add_child(bas_noeud)
	var cintre := CylinderMesh.new()
	cintre.top_radius = rayon
	cintre.bottom_radius = rayon
	cintre.height = 0.02
	cintre.radial_segments = 24
	cintre.rings = 1
	var cintre_noeud := MeshInstance3D.new()
	cintre_noeud.name = "CintreSombre"
	cintre_noeud.mesh = cintre
	cintre_noeud.material_override = fond
	cintre_noeud.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	cintre_noeud.position = Vector3(0.0, hauteur_pieds, -epaisseur * 0.35)
	arche.add_child(cintre_noeud)
	# Les deux pieds droits, sur un socle un peu plus large.
	for signe: float in [-1.0, 1.0]:
		var x: float = signe * (ouverture * 0.5 + largeur_pied * 0.5)
		_ajouter_un_bloc_de_pierre(
			arche, Vector3(x, hauteur_pieds * 0.5, 0.0), Vector3(largeur_pied, hauteur_pieds, epaisseur), 0.0)
		_ajouter_un_bloc_de_pierre(
			arche, Vector3(x, 0.09, 0.0), Vector3(largeur_pied * 1.25, 0.18, epaisseur * 1.15), 0.0)
	# Le cintre : un demi-anneau de voussoirs de pierre, la clé au sommet.
	var nombre_de_voussoirs := 9
	var milieu: float = rayon + largeur_pied * 0.5
	var largeur_voussoir: float = 2.0 * milieu * sin(PI / (2.0 * float(nombre_de_voussoirs))) * 1.04
	for i in range(nombre_de_voussoirs):
		var angle: float = PI * (float(i) + 0.5) / float(nombre_de_voussoirs)
		var epaisseur_v: float = largeur_pied * (1.12 if i == int(float(nombre_de_voussoirs) * 0.5) else 1.0)
		_ajouter_un_bloc_de_pierre(
			arche,
			Vector3(cos(angle) * milieu, hauteur_pieds + sin(angle) * milieu, 0.0),
			Vector3(epaisseur_v, largeur_voussoir, epaisseur),
			angle)
	racine.add_child(arche)


## Un modèle 3D posé dans une CASE (sortie E) : centré sur la case, son pied au sol, et rapetissé SANS
## DÉFORMATION seulement s'il dépasse la largeur du couloir ou la hauteur du mur.
func _ajuster_le_modele_de_case(modele: Node3D) -> void:
	var taille := _taille_du_modele(modele)
	var echelle := 1.0
	if taille.y > 0.001 and taille.y > HAUTEUR_MUR * 0.95:
		echelle = minf(echelle, (HAUTEUR_MUR * 0.90) / taille.y)
	if taille.x > 0.001 and taille.x > CASE * 0.95:
		echelle = minf(echelle, (CASE * 0.90) / taille.x)
	if echelle < 1.0:
		modele.scale = Vector3(echelle, echelle, echelle)
	var boite := _boite_du_modele(modele)
	modele.position = Vector3(
		-boite.get_center().x * echelle, -boite.position.y * echelle, -boite.get_center().z * echelle)


## Un bloc de l'arche : une boîte de la matière du MUR de l'étage, tuilée à la densité du pack (32 px/m), ou
## un aplat sombre sans mur. `rotation_z` incline les voussoirs autour du cintre ; le décalage d'UV varie la
## pierre d'un bloc à l'autre.
func _ajouter_un_bloc_de_pierre(
	parent: Node3D, centre: Vector3, taille: Vector3, rotation_z: float
) -> void:
	var boite := BoxMesh.new()
	boite.size = taille
	var noeud := MeshInstance3D.new()
	noeud.mesh = boite
	var mur: Texture2D = etage.texture_du_mur() if etage != null else null
	if mur != null:
		var normale: Texture2D = etage.normale_de_case(CodesDonjon.MUR)
		var tuile := Vector2(
			float(maxi(1, mur.get_width())) / PIXELS_PAR_METRE,
			float(maxi(1, mur.get_height())) / PIXELS_PAR_METRE)
		var base := _materiau_tuile(
			mur, normale,
			Vector2(maxf(0.25, taille.x / tuile.x), maxf(0.25, taille.y / tuile.y)))
		var mat := base.duplicate() as StandardMaterial3D
		mat.uv1_offset = Vector3(
			fposmod(centre.x * 0.37 + centre.y * 0.61, 0.75),
			fposmod(centre.y * 0.43 + centre.x * 0.29, 0.75), 0.0)
		noeud.material_override = mat
	else:
		noeud.material_override = _materiau_couleur(COULEUR_MUR_SOMBRE)
	noeud.position = centre
	noeud.rotation = Vector3(0.0, 0.0, rotation_z)
	parent.add_child(noeud)


## ==============================================================================
## LE CHANGEMENT EN JEU — ce qui bouge sans reconstruire l'étage
## ==============================================================================

func _enregistrer_dynamique(noeud: Node3D, genre: String, coord: Vector2i, code: String, placeable: FichePlaceable) -> void:
	_dynamiques.append({
		"noeud": noeud,
		"genre": genre,
		"coord": coord,
		"code": code,
		"placeable": placeable,
	})


func _mettre_a_jour_le_dynamique() -> void:
	for entree: Dictionary in _dynamiques:
		var noeud: Node3D = entree["noeud"]
		if noeud == null or not is_instance_valid(noeud):
			continue
		var coord: Vector2i = entree["coord"]
		var genre: String = entree["genre"]
		# ⭐ RIEN DE CE QUI EST DANS LA CASE DU JOUEUR NE SE MONTRE : il est SOUS la caméra (et, au combat,
		# la caméra recule au bord arrière de sa case — l'objet de la case se retrouverait en plein devant,
		# comme l'arche de sortie d'un combat déclenché sur la case d'entrée). On est SOUS l'objet : l'arché
		# de sortie ou le coffre de sa propre case n'a rien à faire devant la caméra.
		var sur_ma_case: bool = coord == pos_joueur
		match genre:
			"placeable":
				var placeable: FichePlaceable = entree["placeable"]
				noeud.visible = (not sur_ma_case) and _placeable_visible(placeable, coord)
			"face_placeable":
				# Une face habillée par un placeable est sur la case voisine (bloquante) : jamais la nôtre.
				var placeable_face: FichePlaceable = entree["placeable"]
				noeud.visible = _placeable_visible(placeable_face, coord)
				_basculer_l_etat_ouvert(noeud, coord)
			"placeable_modele":
				var placeable_modele: FichePlaceable = entree["placeable"]
				noeud.visible = (not sur_ma_case) and _placeable_visible(placeable_modele, coord)
				# Le modèle tourne sa FACE vers le joueur (sa face avant est son « +Z », comme le coffre).
				noeud.rotation.y = wrapf(-float(dir_joueur) * PI / 2.0, -PI, PI)
				_basculer_l_etat_ouvert(noeud, coord)
			"coffre":
				noeud.visible = not sur_ma_case
				# Le coffre du pack montre sa FACE au joueur (comme la sortie) : sa face avant est son « +Z ».
				noeud.rotation.y = wrapf(-float(dir_joueur) * PI / 2.0, -PI, PI)
				var ouvert: bool = _cle_de_case(coord) in coffres_ouverts
				var modele_ferme := noeud.get_node_or_null("Ferme") as Node3D
				var modele_ouvert := noeud.get_node_or_null("Ouvert") as Node3D
				if modele_ferme != null and modele_ouvert != null:
					# Le coffre du PACK : on montre le fermé ou l'ouvert selon l'état de la partie.
					modele_ferme.visible = not ouvert
					modele_ouvert.visible = ouvert
				else:
					noeud.scale = Vector3(1.0, 0.45, 1.0) if ouvert else Vector3.ONE
			"decor":
				noeud.visible = not sur_ma_case
				# La sortie du donjon est un BÂTIMENT (pas un sprite) : elle se tourne vers le joueur, comme
				# le faisait l'arche en billboard, pour montrer sa porte de face quel que soit le côté d'où
				# l'on arrive.
				if str(entree["code"]) == CodesDonjon.SORTIE:
					noeud.rotation.y = wrapf(-float(dir_joueur) * PI / 2.0, -PI, PI)


## ==============================================================================
## LES OUTILS — lecture d'une case, matériaux 3D, quads, sprites
## ==============================================================================

func _placeable_de_case(coord: Vector2i) -> FichePlaceable:
	if etage == null:
		return null
	return CaseDonjon.get_placeable(etage.evenements_cases.get(coord, {}))


## Bascule les deux modèles d'un placeable (fermé / ouvert) selon `coffres_ouverts` : `Modele` reste seul
## visible tant que la case n'est pas ouverte, `ModeleOuvert` prend le relais ensuite. Sans `ModeleOuvert`,
## ne fait rien.
func _basculer_l_etat_ouvert(noeud: Node3D, coord: Vector2i) -> void:
	var ouvert_noeud := noeud.get_node_or_null("ModeleOuvert") as Node3D
	if ouvert_noeud == null:
		return
	var ouvert: bool = _cle_de_case(coord) in coffres_ouverts
	var ferme_noeud := noeud.get_node_or_null("Modele") as Node3D
	if ferme_noeud != null:
		ferme_noeud.visible = not ouvert
	ouvert_noeud.visible = ouvert


func _placeable_visible(placeable: FichePlaceable, coord: Vector2i) -> bool:
	if not placeable.is_hidden:
		return true
	return _cle_de_case(coord) in cases_revelees


func _cle_de_case(coord: Vector2i) -> String:
	if etage == null:
		return ""
	return "%s:%d,%d" % [etage.id_etage, coord.x, coord.y]


func _ajouter_un_quad(parent: Node3D, centre: Vector3, yaw: float, taille: Vector2, materiau: Material) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = taille
	var noeud := MeshInstance3D.new()
	noeud.mesh = quad
	noeud.material_override = materiau
	noeud.position = centre
	noeud.rotation = Vector3(0.0, yaw, 0.0)
	parent.add_child(noeud)
	return noeud


## Un sprite DEBOUT, TOUJOURS TOURNÉ vers la caméra (billboard), posé sur le sol au point `base`. Il ne dépasse
## pas `CASE * 0.65` de large. Utilisé pour les placeables qui portent une image.
func _poser_un_sprite(parent: Node3D, base: Vector3, texture: Texture2D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	var facteur: float = 1.0 / PIXELS_PAR_METRE
	var largeur: float = float(maxi(1, texture.get_width()))
	facteur = minf(facteur, (CASE * 0.65) / largeur)
	sprite.pixel_size = facteur
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var hauteur: float = float(texture.get_height()) * facteur
	sprite.position = base + Vector3(0.0, hauteur * 0.5, 0.0)
	parent.add_child(sprite)
	return sprite


## ==============================================================================
## LES MODÈLES DU PACK — les glTF rangés par fonction sous DOSSIER_MODELES
## ==============================================================================

## Instancie un modèle glTF du pack (`chemin` relatif à DOSSIER_MODELES, sans extension : « object/chest_closed »),
## ou rend null s'il n'est pas dans le projet — l'appelant garde alors son repli dessiné en code.
func _charger_modele(chemin: String) -> Node3D:
	var complet := "%s/%s.gltf" % [DOSSIER_MODELES, chemin]
	if not ResourceLoader.exists(complet):
		return null
	return _instancier_modele(load(complet) as PackedScene)


## Instancie un modèle fourni par une FICHE (`Materiau.modele` ou `FichePlaceable.modele` : un `PackedScene`
## déjà chargé), ou rend null s'il est vide. Mêmes préparations que les modèles du pack : les lumières que
## certains modèles apportent (torche, cercle de téléporteur, entrée du donjon : intensité 30 à 55 !) sont
## RETIRÉES — la vue a ses propres lumières —, filtre NEAREST et faces visibles des deux côtés.
func _instancier_modele(scene: PackedScene) -> Node3D:
	if scene == null:
		return null
	var racine := scene.instantiate() as Node3D
	if racine == null:
		return null
	_retirer_les_lumieres_du_modele(racine)
	_appliquer_le_filtre_du_pack(racine)
	return racine


## Le pack est du PIXEL ART : ses matériaux glTF arrivent en filtre linéaire, on force NEAREST pour que les
## texels restent des carrés nets, comme nos matériaux de murs et de sols. Les faces voient des deux côtés :
## les marches retournées pour un escalier descendant montrent sinon le mur à travers leurs contremarches.
func _appliquer_le_filtre_du_pack(noeud: Node) -> void:
	if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
		var maille := noeud as MeshInstance3D
		for i in range(maille.mesh.get_surface_count()):
			var materiau := maille.get_active_material(i)
			if materiau is BaseMaterial3D:
				var mat := materiau as BaseMaterial3D
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for enfant in noeud.get_children():
		_appliquer_le_filtre_du_pack(enfant)


## Retire d'un modèle du pack les nœuds de lumière qu'il contient (KHR_lights_punctual), encore hors de l'arbre.
func _retirer_les_lumieres_du_modele(noeud: Node) -> void:
	for enfant in noeud.get_children():
		if enfant is Light3D:
			noeud.remove_child(enfant)
			enfant.free()
		else:
			_retirer_les_lumieres_du_modele(enfant)


## La boîte englobante d'un modèle DANS SON PROPRE ESPACE (on ignore la transformation de `racine` elle-même :
## échelle et position restent à l'appelant). Sert à mettre un modèle à l'échelle de nos murs.
func _boite_du_modele(racine: Node3D) -> AABB:
	var boite := AABB()
	var premiere := true
	var a_voir: Array = []
	for enfant in racine.get_children():
		if enfant is Node3D:
			a_voir.append([enfant, (enfant as Node3D).transform])
	while not a_voir.is_empty():
		var item: Array = a_voir.pop_back()
		var noeud: Node3D = item[0]
		var pose: Transform3D = item[1]
		if noeud is MeshInstance3D and (noeud as MeshInstance3D).mesh != null:
			var ici: AABB = pose * (noeud as MeshInstance3D).get_aabb()
			if premiere:
				boite = ici
				premiere = false
			else:
				boite = boite.merge(ici)
		for enfant in noeud.get_children():
			if enfant is Node3D:
				a_voir.append([enfant, pose * (enfant as Node3D).transform])
	return boite


func _taille_du_modele(racine: Node3D) -> Vector3:
	return _boite_du_modele(racine).size


## Un matériau 3D pour une image du pack : texture en albedo, carte de normales si elle existe, répétition
## par `echelle_uv` (le nombre de tuiles sur la face). Gardé : même image + même échelle = même matériau.
func _materiau_tuile(texture: Texture2D, normale: Texture2D, echelle_uv: Vector2, transparence: bool = false) -> StandardMaterial3D:
	var cle := "t|%d|%d|%.3f|%.3f|%s" % [
		texture.get_instance_id(),
		0 if normale == null else normale.get_instance_id(),
		echelle_uv.x, echelle_uv.y, str(transparence),
	]
	if _materiaux_3d.has(cle):
		return _materiaux_3d[cle] as StandardMaterial3D
	var materiau := StandardMaterial3D.new()
	materiau.albedo_texture = texture
	materiau.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	materiau.uv1_scale = Vector3(echelle_uv.x, echelle_uv.y, 1.0)
	materiau.roughness = 0.9
	materiau.metallic = 0.0
	if normale != null:
		materiau.normal_enabled = true
		materiau.normal_texture = normale
	if transparence:
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materiaux_3d[cle] = materiau
	return materiau


## Le matériau ADDITIF d'une LUEUR (`*_e.png`, débarrassée de son fond noir par `Lueurs.pret`) : non éclairé,
## ajouté par-dessus l'image.
func _materiau_lueur(lueur: Texture2D) -> StandardMaterial3D:
	var cle := "l|%d" % lueur.get_instance_id()
	if _materiaux_3d.has(cle):
		return _materiaux_3d[cle] as StandardMaterial3D
	var materiau := StandardMaterial3D.new()
	materiau.albedo_texture = Lueurs.pret(lueur)
	materiau.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	materiau.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	materiau.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materiaux_3d[cle] = materiau
	return materiau


## Un matériau d'aplat (aucune image) : un objet de repli, et une `emission` éventuelle qui le fait luire.
func _materiau_couleur(couleur: Color, emission: float = 0.0, translucide: bool = false) -> StandardMaterial3D:
	var cle := "c|%s|%.2f|%s" % [str(couleur), emission, str(translucide)]
	if _materiaux_3d.has(cle):
		return _materiaux_3d[cle] as StandardMaterial3D
	var materiau := StandardMaterial3D.new()
	materiau.albedo_color = couleur
	materiau.roughness = 0.85
	if emission > 0.0:
		materiau.emission_enabled = true
		materiau.emission = couleur
		materiau.emission_energy_multiplier = emission
	if translucide:
		materiau.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiau.albedo_color = Color(couleur.r, couleur.g, couleur.b, 0.65)
		materiau.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materiaux_3d[cle] = materiau
	return materiau
