extends Node

## ==============================================================================
## UNE ARÈNE POUR REGARDER UNE CRÉATURE DU BESTIAIRE JOUER SES PREMIERS TOURS
## ==============================================================================
##
## À quoi elle sert : VOIR une créature du catalogue se battre, telle qu'elle est écrite sur le disque —
## sans donjon, sans sauvegarde, sans rencontre tirée. C'est la sœur de `essai_de_combat.gd`, qui monte
## la même arène contre un témoin fabriqué sur place ; ici la créature est LUE DANS SON FICHIER, donc
## tout ce qu'on voit à l'écran vient de la donnée qu'on vient d'écrire.
##
## ⭐ Le cas qui l'a fait naître : la présence terrifiante des dragons adultes et anciens (voir
## Engine/patrons/ia_specifiques.gd, patron `SC_FrightfulPresence`) part au PREMIER tour EN PLUS de
## l'attaque ou du souffle. C'est exactement ce qu'un journal doit montrer, et ça ne se lit pas dans un
## test : il faut une manche entière.
##
## ⚠️⚠️ ELLE NE TOUCHE PAS LA PARTIE : les trois chemins d'écriture (sauvegardes, options, régions) sont
## détournés vers un dossier d'essai, et rien de ce qui est prêté ici n'est laissé en l'état (voir
## _exit_tree). Un essai se reproduit.

## La créature à regarder. Un chemin de fiche, jamais un nom : c'est le fichier qui parle.
@export_file("*.tres") var chemin_du_monstre := "res://Resources/Monsters/d20_edited/ancient_red_dragon.tres"
## true : les héros reçoivent leur ordre tout seuls, donc les manches s'enchaînent sans personne.
@export var jouer_tout_seul: bool = true
## Les héros montés en face. Un dragon ancien frappe trois fois par tour : il en faut au moins deux pour
## que la manche suivante arrive.
@export var nombre_de_heros: int = 2
## Les PV de chaque héros — hauts par principe : on regarde la créature, pas la mort des héros.
@export var pv_des_heros: int = 4000
## La distance à laquelle la bête commence (GameConstants.Distance : 0 au contact …).
@export var distance: int = 0

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
const DOSSIER_ESSAI := "user://arene_dragon"

var combat: Node = null

var _prete: Dictionary = {}
var _rencontre: Array[Dictionary] = []
var _ordres_donnes: bool = false


func _ready() -> void:
	_prete = {
		"sauvegardes": GameState.dossier_sauvegardes,
		"slot": GameState.slot_actuel,
		"options": Options.chemin,
		"regions": DefinitionsRegions.dossier_regions,
		"equipe": GameState.equipe_active,
		"rencontre": GameState.rencontre_en_cours,
		"surprise": GameState.attaque_surprise_enabled,
	}
	GameState.dossier_sauvegardes = DOSSIER_ESSAI + "/sauvegardes"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI + "/options.cfg"
	DefinitionsRegions.dossier_regions = DOSSIER_ESSAI + "/regions"
	GameState.attaque_surprise_enabled = false

	var equipe := GameState.creer_equipe("Arène du bestiaire")
	for i in range(maxi(1, nombre_de_heros)):
		GameState.ajouter_membre(equipe, _heros(i))
	GameState.definir_equipe_active(equipe)

	var bete: FicheEntite = load(chemin_du_monstre)
	if bete == null:
		push_error("[ARÈNE] Fiche introuvable : %s" % chemin_du_monstre)
		return
	_rencontre = [{"fiche": bete, "quantite": 1, "distance": distance}]
	GameState.rencontre_en_cours = _rencontre

	combat = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	add_child(combat)
	print("[ARÈNE] %d héros à %d PV contre « %s » (%s) — patron : %s" % [
		maxi(1, nombre_de_heros), pv_des_heros, bete.nom, chemin_du_monstre, bete.script_ia
	])
	_valider_les_journaux()


## Le joueur absent : chaque ligne du journal se déroule toute seule.
func _valider_les_journaux() -> void:
	while is_instance_valid(combat):
		if is_inside_tree():
			combat.validation_log_recue.emit()
		await get_tree().process_frame


## Un héros qui frappe, et qui encaisse : l'arène regarde la créature d'en face.
func _heros(index: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Héros%d" % (index + 1)
	fiche.pv_max = pv_des_heros
	fiche.pv_actuels = pv_des_heros
	return fiche


func _process(_delta: float) -> void:
	if not jouer_tout_seul or _ordres_donnes or combat == null:
		return
	if not bool(combat.get("planification_ouverte")):
		return
	for _i in range(combat.equipe_joueurs.size()):
		combat._on_btn_attaquer_pressed()
	_ordres_donnes = true


func _exit_tree() -> void:
	GameState.equipe_active = _prete.get("equipe")
	GameState.rencontre_en_cours = _prete.get("rencontre", [])
	GameState.attaque_surprise_enabled = bool(_prete.get("surprise", true))
	GameState.dossier_sauvegardes = str(_prete.get("sauvegardes", "user://sauvegardes"))
	GameState.slot_actuel = int(_prete.get("slot", 1))
	Options.chemin = str(_prete.get("options", "user://options.cfg"))
	DefinitionsRegions.dossier_regions = str(_prete.get("regions", "user://regions"))
