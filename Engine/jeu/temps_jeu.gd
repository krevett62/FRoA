class_name TempsJeu
extends Resource

## L'horloge du jeu : un jour et une heure. Donnée pure — les règles qui s'y accrochent vivent ailleurs :
## les capacités journalières dans GameState (à l'aube), le danger des routes dans FicheRegion et Voyage
## (la nuit).
##
## Tout est en heures DÉCIMALES (16,209 h), comme les durées de Voyage : la conversion en « 16 h 13 » ne se
## fait qu'à l'affichage.

## Heure de l'aube : la nuit se termine et les capacités « par jour » reviennent
const AUBE: float = 6.0
## Heure où la nuit tombe
const CREPUSCULE: float = 21.0
const HEURES_PAR_JOUR: float = 24.0

## Le numéro du jour, à partir de 1.
@export var jour: int = 1
## L'heure DÉCIMALE du jour courant (8.5 = 8 h 30) — la conversion en « 8 h 30 » ne se fait qu'à l'affichage.
@export var heure: float = 8.0 # 0 = minuit. On part le premier jour, à 8 h du matin.

func _init(debut_jour: int = 1, debut_heure: float = 8.0) -> void:
	jour = debut_jour
	heure = fposmod(debut_heure, HEURES_PAR_JOUR)


# ==============================================================================
# LE TEMPS PASSE
# ==============================================================================

## Fait avancer l'horloge et renvoie le NOMBRE D'AUBES FRANCHIES (0, 1, 2...), ce qui permet à l'appelant de
## faire ce qui revient chaque jour sans que l'horloge sache quoi que ce soit du jeu.
func avancer(heures: float) -> int:
	if heures <= 0.0:
		return 0
	var aubes := nb_aubes_entre(heure, heure + heures)
	heure += heures
	while heure >= HEURES_PAR_JOUR:
		heure -= HEURES_PAR_JOUR
		jour += 1
	return aubes


## Combien de fois l'aube est franchie entre deux instants (mesurés en heures depuis le
## même point de départ, donc l'arrivée peut dépasser 24)
static func nb_aubes_entre(depart: float, arrivee: float) -> int:
	var avant := int(floor((depart - AUBE) / HEURES_PAR_JOUR))
	var apres := int(floor((arrivee - AUBE) / HEURES_PAR_JOUR))
	return apres - avant


## Avance jusqu'à la prochaine occurrence de `cible` (6 h pour une nuit), mais jamais moins
## de `minimum` heures.
func avancer_jusqu_a(cible: float, minimum: float = 0.0) -> int:
	var avance := fposmod(cible - heure, HEURES_PAR_JOUR)
	if avance < minimum:
		avance += HEURES_PAR_JOUR
	return avancer(avance)


## Une COPIE avancée de `heures` heures : sert à juger un moment d'un trajet (fait-il nuit à cette heure-là ?)
## sans toucher à l'horloge réelle — les règles n'écrivent jamais.
func dupliquer_decale(heures: float) -> TempsJeu:
	var copie := TempsJeu.new(jour, heure)
	copie.avancer(heures)
	return copie


# ==============================================================================
# LIRE L'HEURE
# ==============================================================================

func est_nuit() -> bool:
	return heure >= CREPUSCULE or heure < AUBE


## « 6 h 13 », « 8 h », « 23 h 05 » — pour l'affichage
func get_heure_texte() -> String:
	var total_minutes := int(round(fposmod(heure, HEURES_PAR_JOUR) * 60.0))
	@warning_ignore("integer_division")
	var heures := total_minutes / 60
	var minutes := total_minutes % 60
	if minutes == 0:
		return Traduction.texte("COMMON_DUREE_HEURES_TEXT") % heures
	return Traduction.texte("COMMON_DUREE_HEURES_MINUTES_TEXT") % [heures, minutes]


## « nuit », « aube », « matin », « après-midi », « soir »
func get_periode_texte() -> String:
	if heure < 6.0:
		return Traduction.texte("TEMPS_PERIODE_NUIT_TEXT")
	if heure < 8.0:
		return Traduction.texte("TEMPS_PERIODE_AUBE_TEXT")
	if heure < 12.0:
		return Traduction.texte("TEMPS_PERIODE_MATIN_TEXT")
	if heure < 18.0:
		return Traduction.texte("TEMPS_PERIODE_TEXTE_TEXT")
	if heure < CREPUSCULE:
		return Traduction.texte("TEMPS_PERIODE_SOIR_TEXT")
	return Traduction.texte("TEMPS_PERIODE_NUIT_TEXT")


## « Jour 2 — 6 h 13 (aube) » : la ligne que lisent le hub et la carte du monde
func get_texte() -> String:
	return Traduction.texte("TEMPS_GET_TEXTE_TEXT") % [jour, get_heure_texte(), get_periode_texte()]


## L'HEURE EN MINUTES depuis l'origine de la partie (jour 1, 0 h = 0). C'est le repère des DÉLAIS COURTS :
## comparer « jour 2, 14 h » à « jour 1, 22 h » à la main est pénible (voir `Usage.est_disponible`).
func get_minutes_totales() -> float:
	return float(jour - 1) * HEURES_PAR_JOUR * 60.0 + heure * 60.0
