class_name VueDonjonTest
extends Control

## HARNAIS VISUEL DU DONJON — regarder un étage depuis la case et l'orientation que l'on veut.
##
## ⭐ À QUOI ÇA SERT. La vue du donjon est un dessin : pour vérifier ce qu'elle fait d'une PORTE,
## d'un ESCALIER, d'un COFFRE ou d'un futur placeable, il fallait y marcher — donc croiser ce
## qu'il y a en chemin. Ici on se place directement devant, sans partie, sans hasard, sans combat :
## on règle `case_a_voir` et `orientation` dans l'inspecteur, on lance la scène, on regarde.
##
## ⚠️ SCÈNE DE TEST : elle ne fait partie d'aucun parcours de jeu, et ne modifie aucune donnée.

## L'étage à regarder. Par défaut, le premier niveau des Cryptes de Cendregarde.
@export_file("*.tres") var chemin_etage: String = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
## La case où se tient l'équipe imaginaire.
@export var case_a_voir: Vector2i = Vector2i(4, 5)
## 0 = Nord, 1 = Est, 2 = Sud, 3 = Ouest.
@export_range(0, 3, 1) var orientation: int = 2
## ⭐ MODE DÉMONSTRATION DES PLACEABLES : un étage minuscule construit EN CODE, montrant les trois
## façons dont un placeable se montre (au sol, sur une face, et caché puis révélé). Il n'écrit rien
## et ne touche à aucune donnée du jeu.
## ⚠️ Les images employées sont EMPRUNTÉES au set des Cryptes : elles montrent OÙ et COMMENT un
## placeable se dessine, pas à quoi il ressemblera (voir FichePlaceable.texture / .texture_face).
@export var demo_placeables: bool = false

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

@onready var vue: VueCouloir = find_child("VueCouloir", true, false)

func _ready() -> void:
	if vue == null:
		push_error("Harnais : pas de VueCouloir dans la scène")
		return
	var etage: DonjonEtage = _etage_de_demonstration() if demo_placeables else load(chemin_etage)
	if etage == null:
		push_error("Harnais : étage illisible — %s" % chemin_etage)
		return
	# Un étage qui ne déclare aucune texture reçoit celle du dossier par défaut, comme en jeu.
	if etage.tex_mur_defaut == null:
		var manquantes := etage.charger_les_textures()
		if not manquantes.is_empty():
			push_warning("Harnais : textures absentes — %s" % ", ".join(manquantes))
	# La porte dérobée de gauche est RÉVÉLÉE : c'est ce qui la fait apparaître (et non la pierre).
	var revelees: Array[String] = []
	if demo_placeables:
		revelees.append("%s:2,0" % etage.id_etage)
	vue.actualiser_vue(etage, case_a_voir, orientation, [], [], revelees)
	var devant := case_a_voir + DIRECTIONS[clampi(orientation, 0, 3)]
	print("Harnais — %s | on est sur « %s », on regarde « %s » (%s)" % [
		etage.id_etage,
		etage.get_code_case(case_a_voir),
		etage.get_code_case(devant),
		devant,
	])


## ==============================================================================
## L'ÉTAGE DE DÉMONSTRATION (voir `demo_placeables`)
## ==============================================================================
## Une petite salle large, l'équipe à (1,1) regardant l'Est, et les quatre cas de figure — un par pan,
## pour qu'ils ne se recouvrent pas (dans un couloir, l'objet d'une case cache celui du fond : c'est
## la perspective, et c'est normal).
##
##   (2,1)  au CENTRE, un OBJET AU SOL (texture seule, `est_face` faux) — dessiné sur la dalle ;
##   (2,0)  à GAUCHE, une PORTE DÉROBÉE RÉVÉLÉE — sa `texture_face` remplace le mur ;
##   (3,0)  plus loin à gauche, la MÊME fiche NON révélée — on ne voit que la pierre ;
##   (2,2)  à DROITE, un AUTEL (`est_face` vrai, AUCUNE image de face) — il se DRESSE devant le mur.
##
## La même fiche sert aux deux portes : c'est le même objet posé deux fois, et seule la PARTIE sait
## laquelle a été trouvée (`cases_revelees`) — la définition et l'état, encore une fois.
func _etage_de_demonstration() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "demo_placeables"
	etage.nom_affiche = "Démonstration des placeables"
	var grille: Array[String] = []
	grille.append("# # # # # #")
	grille.append("# . . . . #")
	grille.append("# # # # # #")
	etage.carte_grille = grille
	etage.position_arrivee_defaut = Vector2i(1, 1)
	etage.direction_arrivee_defaut = 1

	# L'image de la démonstration (empruntée au set des Cryptes, voir l'avertissement en tête) :
	# ⚠️ un PANNEAU DE PORTE, donc plein cadre — c'est bien trop gros pour un objet, mais cela montre
	# OÙ et COMMENT un placeable se dessine. Ses images à lui laisseront des marges transparentes.
	var image: Texture2D = load("res://Assets/Textures/Environment/Catacombes/catacombes_mur_porte.png")

	# 1. UN OBJET AU SOL, sur la dalle centrale juste devant l'équipe.
	var au_sol := FichePlaceable.new()
	au_sol.id = "demo_au_sol"
	au_sol.nom = "Objet au sol"
	au_sol.code = "DEMO1"
	au_sol.texture = image
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": au_sol }

	# 2. UNE PORTE DÉROBÉE sur un MUR, à gauche — et la même fiche deux cases plus loin, plus jamais
	#    trouvée : c'est la PARTIE qui fait la différence (cases_revelees), pas la fiche.
	var derobee := FichePlaceable.new()
	derobee.id = "demo_porte_derobee"
	derobee.nom = "Porte dérobée"
	derobee.code = "DEMO2"
	derobee.est_face = true
	derobee.is_hidden = true
	derobee.seuil_detection = 15
	derobee.texture_face = image
	etage.evenements_cases[Vector2i(2, 0)] = { "type": "PLACEABLE", "placeable": derobee }
	etage.evenements_cases[Vector2i(3, 0)] = { "type": "PLACEABLE", "placeable": derobee }

	# 3. UN AUTEL qui se DRESSE : il occupe la face, mais c'est sa `texture` seule qui parle.
	var autel := FichePlaceable.new()
	autel.id = "demo_autel"
	autel.nom = "Autel dressé"
	autel.code = "DEMO3"
	autel.est_face = true
	autel.texture = image
	etage.evenements_cases[Vector2i(2, 2)] = { "type": "PLACEABLE", "placeable": autel }

	return etage
