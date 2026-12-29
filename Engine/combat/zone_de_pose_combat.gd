class_name ZoneDePoseCombat
extends RefCounted

## ==============================================================================
## LA ZONE DE POSE : OÙ UN MONSTRE PEUT SE TENIR PENDANT UN COMBAT
## ==============================================================================
##
## Le fond d'un combat de donjon est la CAPTURE du décor : cette classe décrit l'espace libre de
## l'image, pour que la disposition des emplacements (voir DispositionCombat) y pose les créatures
## sans jamais sortir du décor. TOUT est en coordonnées NORMALISÉES (0..1) par rapport à l'image de
## fond, donc juste quelle que soit la taille à laquelle ce fond est affiché.
##
## Deux modèles : COULOIR (la vue 3D du donjon, VueCouloir3D : la caméra est à HAUTEUR_OEUIL au-dessus
## du sol, entre deux murs à ±CASE/2, sous un plafond à HAUTEUR_MUR ; un point du sol à d mètres devant
## la caméra se projette par la perspective de son objectif — c'est l'espace libre du couloir) et
## EXTERIEUR (large au premier plan, resserré doucement vers l'horizon). Dans les deux cas
## `pour_profondeur(t)` rend les quatre nombres utiles à une profondeur t (0 = au plus près du
## groupe, 1 = au plus loin) : sol, plafond, et jusqu'où s'écarter.

enum Mode {
	COULOIR,
	EXTERIEUR,
}

## La table de TAILLE du décor EXTÉRIEUR (celle du dessin d'origine) : la profondeur 0 du combat
## (PROFONDEUR_PROCHE) vaut moins de 0.5, elle est déjà à mi-chemin, et la profondeur 1 vaut la bande 4.
## Le COULOIR, lui, ne s'en sert plus : sa taille vient de la projection réelle de sa caméra 3D (voir
## echelle_pour_profondeur et pour_profondeur).
const ECHELLES: Array[float] = [1.0, 0.62, 0.36, 0.20, 0.11, 0.06]

## Profondeurs de combat du décor EXTÉRIEUR, en numéro de bande (pour la TAILLE, voir ECHELLES). Ni la
## bande 0 (les pieds du joueur, sous la barre d'équipe) ni la 5 (le point de fuite) ne servent : 1.58
## pose le sol de la première ligne juste au-dessus de la barre d'équipe, 4.0 amène celui de la dernière
## contre le mur du fond.
const PROFONDEUR_PROCHE := 1.58
const PROFONDEUR_LOINTAINE := 4.0

## LE COULOIR VU PAR LA CAMÉRA 3D (VueCouloir3D) : la profondeur se lit désormais sur les LIGNES DE SOL
## DE L'IMAGE (voir pour_profondeur) ; ces deux distances en mètres bornent encore le couloir :
##   • METRES_LOINTAIN : le rang le plus lointain ne va jamais au-delà (12 m devant la caméra) ;
##   • METRES_PROCHE : la profondeur du couloir n'est jamais écrasée sous cette distance, même quand le
##     premier mur est plus près (il la borne alors à distance_du_mur − MARGE_DEVANT_LE_MUR).
const METRES_PROCHE := 4.0
const METRES_LOINTAIN := 12.0
## Le rapport largeur / hauteur de l'écran de combat (1920 × 1080) : la vue 3D a un champ de vision
## VERTICAL (VueCouloir3D.CHAMP_DE_VISION), c'est lui qui donne la largeur visible à chaque distance.
const ASPECT_COMBAT := 16.0 / 9.0
## La MARGE GARDÉE DEVANT LE MUR DU FOND (en mètres) : la créature la plus lointaine se tient à cette
## distance du mur que voit la caméra, jamais collée dedans ni derrière lui. Un quart de mètre : son pied
## ne touche pas le pied du mur, et le rang lointain profite de TOUTE la profondeur visible — c'est ce qui
## laisse encore de la place pour séparer les rangs quand le mur est proche.
const MARGE_DEVANT_LE_MUR := 0.25

## Le bas de la scène : les pieds des créatures du contact, et le bas de la zone entière.
## 0.798 = 862 px sur 1080 : les pieds du premier rang se posent JUSTE AU-DESSUS du haut visible des cartes
## d'équipe. Le contrôle ZoneEquipe occupe 860..1060, mais ses cartes (HeroBattleCard, sans fond) ont une
## marge haute transparente de 5 px : le nom du héros commence vers 865. 862 laisse donc 3 px sous les pieds
## du contact sans jamais toucher le nom — on récupère là le vide qui restait entre les deux (≈ 30 px).
## Tout le sol entre ce plancher et le pied du premier mur sert aux rangs du combat.
const SOL_MAX := 0.798
## Le haut de la scène : même au loin, une créature ne monte pas dans le décor du fond.
const PLAFOND_MIN := 0.02

## Modèle géométrique courant (voir Mode).
var mode: Mode = Mode.EXTERIEUR
## Pour un COULOIR bâti sur une VRAIE vue (`creer_couloir(etage, pos, direction, recul)`) : la distance de la
## caméra au premier mur qui bouche la vue, en mètres. 0 = aucune limite connue (le couloir nominal va alors
## jusqu'à METRES_LOINTAIN) — c'est le cas des essais qui appellent `creer_couloir()` sans étage.
var distance_du_mur: float = 0.0
## Modèle EXTERIEUR : la ligne de sol au plus près / au plus loin, le plafond des deux, et la
## largeur atteinte au fond.
##
## `sol_proche` vaut le haut de la scène (SOL_MAX) et non davantage : au-delà, la ligne de sol était
## ramenée au plafond autorisé et TOUTES les profondeurs partageaient la même ligne de sol, les pieds
## s'alignaient et la distance ne se lisait plus.
##
## `convergence_largeur` ne touche QUE la largeur (0.62 = le décor se resserre d'un petit tiers) : un
## plateau n'a pas de murs. La TAILLE des créatures suit la table de perspective commune aux deux
## décors (voir echelle_pour_profondeur).
var sol_proche: float = SOL_MAX
var sol_lointain: float = 0.46
var plafond_proche: float = 0.06
var plafond_lointain: float = 0.34
var convergence_largeur: float = 0.62


## La zone d'un couloir de donjon. Sans arguments : le couloir NOMINAL (le rang le plus lointain va
## jusqu'à METRES_LOINTAIN, celui des essais). Avec l'étage, la case, la direction et le recul de la caméra du
## combat : la profondeur RÉELLE de la vue 3D — la plus lointaine se tient à MARGE_DEVANT_LE_MUR du premier mur
## que voit la caméra (`VueCouloir3D.distance_du_mur`), pour qu'une créature ne se retrouve jamais dans un mur
## ou derrière lui (un couloir court, un mur juste devant, un angle).
static func creer_couloir(
	etage: DonjonEtage = null, pos: Vector2i = Vector2i.ZERO, direction: int = 0, recul: float = 0.0
) -> ZoneDePoseCombat:
	var zone := ZoneDePoseCombat.new()
	zone.mode = Mode.COULOIR
	if etage != null:
		zone.distance_du_mur = VueCouloir3D.distance_du_mur(etage, pos, direction, recul)
	return zone


## La zone d'un combat en extérieur. `ligne_horizon` est l'altitude (normalisée) sous laquelle le sol
## est sûr : au-dessus (ciel, mer, montagnes du fond), aucune créature ne doit y monter.
##
## La valeur par défaut vient de la mesure des 24 fonds de combat du projet, dont les lignes de sol vont
## de 0.27 à 0.94 (la plupart entre 0.57 et 0.83) : 0.62 garde les créatures lointaines dans la moitié
## basse de l'image, au pire « dans » un décor de fond, jamais dans le ciel.
static func creer_exterieur(ligne_horizon: float = 0.62) -> ZoneDePoseCombat:
	var zone := ZoneDePoseCombat.new()
	zone.mode = Mode.EXTERIEUR
	zone.sol_lointain = clampf(ligne_horizon, 0.05, 0.90)
	zone.sol_proche = SOL_MAX
	zone.plafond_lointain = zone.sol_lointain - 0.12
	zone.plafond_proche = 0.06
	return zone


## L'espace libre à la profondeur `t` (0 = au plus près, 1 = au plus loin), en coordonnées
## normalisées : { "x_gauche", "x_droite", "y_sol", "y_plafond" }.
##
## « y_sol » est la ligne où poser les PIEDS ; « y_plafond » est la limite haute du sommet.
func pour_profondeur(t: float) -> Dictionary:
	var p := clampf(t, 0.0, 1.0)

	if mode == Mode.COULOIR:
		# ⭐⭐⭐ LA PERSPECTIVE DE LA VUE 3D, DE BOUT EN BOUT. Un point du sol à `distance` mètres devant la
		# caméra se projette sur la ligne d'écran `y_du_sol(distance)` = 0.5 + HAUTEUR_OEUIL / (2·d·tan(champ/2)) ;
		# le plafond à (HAUTEUR_MUR − HAUTEUR_OEUIL) au-dessus de l'œil, les murs du couloir à ±CASE/2.
		#
		# ⭐⭐ LES RANGS SONT RÉPARTIS À L'ÉCRAN, PAS AU MÈTRE : `t` glisse LINÉAIREMENT entre les deux lignes
		# de sol que le joueur voit vraiment :
		#   • au plus près : SOL_MAX (juste au-dessus de la barre d'équipe) ;
		#   • au plus loin : le pied du premier mur que voit la caméra, à MARGE_DEVANT_LE_MUR devant lui, et
		#     jamais au-delà de METRES_LOINTAIN (un long couloir s'arrête à METRES_LOINTAIN).
		# En mètres, cette même progression est en 1/d : c'est ce qui donne des rangs ÉGALEMENT ESPACÉS à
		# l'image. Linéaire en mètres (l'ancien réglage), la moitié lointaine s'écrasait près de l'horizon —
		# moyenne et lointaine se confondaient sur une ligne — et un mur proche ramenait TOUS les rangs sur
		# la même ligne, seules les tailles changeaient.
		var distance_max := METRES_LOINTAIN
		if distance_du_mur > 0.0:
			distance_max = minf(METRES_LOINTAIN, maxf(METRES_PROCHE, distance_du_mur - MARGE_DEVANT_LE_MUR))
		var y_proche := SOL_MAX
		var y_loin := minf(y_proche, y_du_sol(distance_max))
		var y_sol := lerpf(y_proche, y_loin, p)
		# La distance que ce rang représente dans la vue 3D (projection inverse) : elle règle la largeur du
		# couloir et la hauteur d'air à cette ligne.
		var distance := distance_de_la_ligne(y_sol)
		var plan := 2.0 * distance * tan(deg_to_rad(float(VueCouloir3D.CHAMP_DE_VISION) * 0.5))
		var demi_couloir := float(VueCouloir3D.CASE) * 0.5 / (plan * ASPECT_COMBAT)
		return {
			"x_gauche": clampf(0.5 - demi_couloir, 0.0, 1.0),
			"x_droite": clampf(0.5 + demi_couloir, 0.0, 1.0),
			"y_sol": y_sol,
			"y_plafond": maxf(0.5 - float(VueCouloir3D.HAUTEUR_MUR - VueCouloir3D.HAUTEUR_OEUIL) / plan, PLAFOND_MIN),
		}

	# Extérieur : le sol monte vers l'horizon, la largeur se resserre doucement (mais sans murs,
	# elle reste large), la hauteur d'air se réduit vers le fond.
	var demi_largeur := 0.5 * lerpf(1.0, convergence_largeur, p)
	return {
		"x_gauche": clampf(0.5 - demi_largeur, 0.0, 1.0),
		"x_droite": clampf(0.5 + demi_largeur, 0.0, 1.0),
		"y_sol": minf(lerpf(sol_proche, sol_lointain, p), SOL_MAX),
		"y_plafond": maxf(lerpf(plafond_proche, plafond_lointain, p), PLAFOND_MIN),
	}


## L'échelle de perspective à la profondeur `t` (1 = la référence du premier plan).
##
## COULOIR : ⭐⭐⭐ LA MÊME PROJECTION QUE LA LIGNE DE SOL. Dans la vue 3D, une hauteur projetée est
## proportionnelle à 1/d, c'est-à-dire au plan de sol `(y_sol − 0.5)` : l'échelle d'un rang est donc le
## rapport de son plan de sol à celui du rang 0. Ligne et taille NE PEUVENT PAS se contredire — une créature
## posée près a la taille de sa ligne, une créature du fond aussi (l'ancien mélange table + mètres linéaires
## mettait une créature minuscule au milieu du sol).
## DispositionCombat rapporte cette échelle à celle du premier plan (voir sa constante ECHELLE_REFERENCE).
##
## EXTERIEUR : la table du DESSIN (voir ECHELLES), où la profondeur 0 du combat (PROFONDEUR_PROCHE) vaut
## moins de 0.5 et la profondeur 1 la bande 4 : un plateau n'a pas de caméra à projeter.
func echelle_pour_profondeur(t: float) -> float:
	var p := clampf(t, 0.0, 1.0)
	if mode == Mode.COULOIR:
		var y_proche := float(pour_profondeur(0.0)["y_sol"]) - 0.5
		var y_ici := float(pour_profondeur(p)["y_sol"]) - 0.5
		return y_ici / maxf(0.0001, y_proche)
	var bande := PROFONDEUR_PROCHE + p * (PROFONDEUR_LOINTAINE - PROFONDEUR_PROCHE)
	var i := int(floor(bande))
	var frac := bande - float(i)
	var a: float = ECHELLES[clampi(i, 0, ECHELLES.size() - 1)]
	var b: float = ECHELLES[clampi(i + 1, 0, ECHELLES.size() - 1)]
	return lerpf(a, b, frac)


## La ligne de SOL (portion d'écran : 0 en haut, 0.5 à l'horizon, 1 en bas) où la caméra de la vue 3D projette
## un point du sol situé à `distance` mètres devant elle : y = 0.5 + HAUTEUR_OEUIL / (2·d·tan(champ/2)).
## (Le plafond d'un couloir de HAUTEUR_MUR se projette sur le pendant exact : 1 − cette ligne.)
static func y_du_sol(distance: float) -> float:
	var demi := deg_to_rad(float(VueCouloir3D.CHAMP_DE_VISION) * 0.5)
	return 0.5 + float(VueCouloir3D.HAUTEUR_OEUIL) / (2.0 * maxf(0.01, distance) * tan(demi))


## La DISTANCE (en mètres) que la caméra de la vue 3D voit à la ligne de sol `y_sol` — l'inverse exact de
## `y_du_sol`.
static func distance_de_la_ligne(y_sol: float) -> float:
	var demi := deg_to_rad(float(VueCouloir3D.CHAMP_DE_VISION) * 0.5)
	return float(VueCouloir3D.HAUTEUR_OEUIL) / (2.0 * maxf(0.0001, y_sol - 0.5) * tan(demi))


## La hauteur d'air disponible à la profondeur `t`, en coordonnées normalisées.
func hauteur_pour_profondeur(t: float) -> float:
	var place := pour_profondeur(t)
	return maxf(0.0, float(place["y_sol"]) - float(place["y_plafond"]))


## La largeur libre à la profondeur `t`, en coordonnées normalisées.
func largeur_pour_profondeur(t: float) -> float:
	var place := pour_profondeur(t)
	return maxf(0.0, float(place["x_droite"]) - float(place["x_gauche"]))


## Le centre horizontal d'une position latérale. `lateral` va de -1 (tout à gauche) à +1
## (tout à droite) et se lit comme une fraction de la DEMI-largeur libre à cette profondeur.
func x_pour_lateral(t: float, lateral: float) -> float:
	var place := pour_profondeur(t)
	var gauche := float(place["x_gauche"])
	var droite := float(place["x_droite"])
	return (gauche + droite) * 0.5 + clampf(lateral, -1.0, 1.0) * (droite - gauche) * 0.5
