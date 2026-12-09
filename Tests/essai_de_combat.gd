extends Node

## ==============================================================================
## UNE ARÈNE DE CONTRÔLE POUR LE COMBAT
## ==============================================================================
##
## À quoi elle sert : REGARDER un combat vivant sans passer par une partie — un donjon, une sauvegarde,
## une rencontre tirée. Elle monte trois héros (un attaquant, un lanceur, un porteur d'objet) contre une
## seule créature increvable, et laisse l'écran entre les mains de qui le regarde.
##
##   • `jouer_tout_seul` = false (défaut) : le journal se déroule tout seul, mais PERSONNE ne donne
##     d'ordre. C'est le mode « je regarde l'écran » — on ouvre les sorts, on ouvre les objets, on
##     regarde la taille du panneau, on clique ce qu'on veut.
##   • `jouer_tout_seul` = true : les trois héros reçoivent leur ordre dès que la manche s'ouvre. C'est
##     le mode « je regarde une manche entière se jouer » — chaque héros doit se manifester.
##
## ⚠️⚠️ ELLE NE TOUCHE PAS LA PARTIE : les trois chemins d'écriture (sauvegardes, options, régions) sont
## détournés vers un dossier d'essai, et le réglage de l'attaque surprise est éteint — un essai se
## reproduit. Rien de ce qui est prêté ici n'est laissé en l'état : voir _exit_tree.

@export var jouer_tout_seul: bool = false
## Le nombre de héros montés (trois par défaut : les trois façons de donner un ordre).
@export var nombre_de_heros: int = 3

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
const DOSSIER_ESSAI := "user://arene_combat"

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

	var equipe := GameState.creer_equipe("Arène de contrôle")
	for i in range(maxi(1, nombre_de_heros)):
		GameState.ajouter_membre(equipe, _heros(i))
	GameState.definir_equipe_active(equipe)

	var temoin := _fiche("Témoin", 4000)
	_rencontre = [{"fiche": temoin, "quantite": 1, "distance": 1}]
	GameState.rencontre_en_cours = _rencontre

	combat = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	add_child(combat)
	print("[ARÈNE] %d héros contre un témoin — jouer_tout_seul = %s" % [
		maxi(1, nombre_de_heros), str(jouer_tout_seul)
	])
	_valider_les_journaux()


## Le joueur absent : chaque ligne du journal se déroule toute seule.
func _valider_les_journaux() -> void:
	while is_instance_valid(combat):
		combat.validation_log_recue.emit()
		await get_tree().process_frame


## Les trois héros de l'essai : le premier frappe, le deuxième lance un sort, le troisième sert une
## fiole — c'est-à-dire les trois chemins par lesquels un ordre arrive au combat.
func _heros(index: int) -> FicheEntite:
	var fiche := _fiche("Héros%d" % (index + 1), 40)
	match index:
		1:
			fiche.classe = GameConstants.Classes.MAGE
			fiche.capacites_innées.append(_pouvoir("Projectile magique"))
		2:
			var fiole := FicheItem.new()
			fiole.id = "fiole_incendiaire"
			fiole.nom = "Fiole incendiaire"
			fiole.type = GameConstants.TypeItem.CONSOMMABLE
			fiole.capacite_utilisation.append(_pouvoir("Feu grégeois"))
			fiche.inventaire.append(fiole)
	return fiche


func _fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


func _pouvoir(nom: String) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	cap.portee = GameConstants.Distance.CLOSE
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "7"
	cap.effets.append(effet)
	return cap


func _process(_delta: float) -> void:
	if not jouer_tout_seul or _ordres_donnes or combat == null:
		return
	if not bool(combat.get("planification_ouverte")):
		return
	for _i in range(combat.equipe_joueurs.size()):
		combat._on_btn_attaquer_pressed()
	_ordres_donnes = true
	print("[ARÈNE] Les %d ordres sont donnés : la manche se joue." % combat.equipe_joueurs.size())


func _exit_tree() -> void:
	GameState.equipe_active = _prete.get("equipe")
	GameState.rencontre_en_cours = _prete.get("rencontre", [])
	GameState.attaque_surprise_enabled = bool(_prete.get("surprise", true))
	GameState.dossier_sauvegardes = str(_prete.get("sauvegardes", "user://sauvegardes"))
	GameState.slot_actuel = int(_prete.get("slot", 1))
	Options.chemin = str(_prete.get("options", "user://options.cfg"))
	DefinitionsRegions.dossier_regions = str(_prete.get("regions", "user://regions"))
