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
## Deux modèles : COULOIR (la vue du donjon, VueCouloir, dessine des rectangles CONCENTRIQUES qui
## rétrécissent vers le point de fuite ; l'espace libre à la profondeur p est le rectangle de la bande
## p, même table d'échelles que le dessin) et EXTERIEUR (large au premier plan, resserré doucement
## vers l'horizon). Dans les deux cas la largeur libre se lit sur l'échelle e(t) ;
## `pour_profondeur(t)` rend les quatre nombres utiles à une profondeur t (0 = au plus près du
## groupe, 1 = au plus loin) : sol, plafond, et jusqu'où s'écarter.

enum Mode {
	COULOIR,
	EXTERIEUR,
}

## Les échelles de profondeur de VueCouloir (Scenes/Dungeon/vue_couloir.gd). La bande 0 occupe
## toute la vue, la 5 est le point de fuite. Si elles changent là-bas, elles changent ici.
const ECHELLES: Array[float] = [1.0, 0.62, 0.36, 0.20, 0.11, 0.06]

## Profondeurs de combat, en numéro de bande. Ni la bande 0 (les pieds du joueur, sous la barre
## d'équipe) ni la 5 (le point de fuite) ne servent : 1.58 pose le sol de la première ligne juste
## au-dessus de la barre d'équipe, 4.0 amène celui de la dernière contre le mur du fond.
const PROFONDEUR_PROCHE := 1.58
const PROFONDEUR_LOINTAINE := 4.0

## Le bas de la scène : les pieds des créatures du contact, et le bas de la zone entière.
## 0.759 = 820 px sur 1080, soit 40 px au-dessus du haut de la barre d'équipe (ZoneEquipe occupe
## 860..1060) : assez haut pour ne pas toucher les portraits, assez bas pour ne pas laisser un vide
## qui mange la profondeur.
const SOL_MAX := 0.759
## Le haut de la scène : même au loin, une créature ne monte pas dans le décor du fond.
const PLAFOND_MIN := 0.02

## Modèle géométrique courant (voir Mode).
var mode: Mode = Mode.EXTERIEUR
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


## La zone d'un couloir de donjon : les échelles sont celles du dessin, il n'y a rien à régler.
static func creer_couloir() -> ZoneDePoseCombat:
	var zone := ZoneDePoseCombat.new()
	zone.mode = Mode.COULOIR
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
	var demi := echelle_pour_profondeur(p) * 0.5

	if mode == Mode.COULOIR:
		# Rectangles concentriques autour du point de fuite, comme le dessin de la vue.
		return {
			"x_gauche": clampf(0.5 - demi, 0.0, 1.0),
			"x_droite": clampf(0.5 + demi, 0.0, 1.0),
			"y_sol": minf(0.5 + demi, SOL_MAX),
			"y_plafond": maxf(0.5 - demi, PLAFOND_MIN),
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


## L'échelle de perspective à la profondeur `t`.
##
## C'est la table du DESSIN (voir ECHELLES) : la profondeur 0 du combat (PROFONDEUR_PROCHE) vaut donc
## moins de 0.5, elle est déjà à mi-couloir. DispositionCombat rapporte cette échelle à celle du premier
## plan pour savoir de combien réduire un sprite (voir sa constante ECHELLE_REFERENCE).
##
## La MÊME table sert aux deux décors : la profondeur → taille apparente est une propriété de la CAMÉRA,
## pas du terrain. Ne pas redonner à l'extérieur une convergence à lui (voir creer_exterieur).
func echelle_pour_profondeur(t: float) -> float:
	var p := clampf(t, 0.0, 1.0)
	var bande := PROFONDEUR_PROCHE + p * (PROFONDEUR_LOINTAINE - PROFONDEUR_PROCHE)
	var i := int(floor(bande))
	var frac := bande - float(i)
	var a: float = ECHELLES[clampi(i, 0, ECHELLES.size() - 1)]
	var b: float = ECHELLES[clampi(i + 1, 0, ECHELLES.size() - 1)]
	return lerpf(a, b, frac)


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
