extends Node

## ⭐⭐⭐ LE JET DU PARCHEMIN EN COMBAT (voir Combat._resoudre_action_joueur, branche « CAPACITE »).
##
## La RÈGLE vit dans `Parchemins`, et c'est Tests/test_parchemins.gd qui l'éprouve. Ce que ce test-ci défend,
## c'est le BRANCHEMENT : en combat, le jet de parchemin passe AVANT la capacité.
##
##   • l'échec ne lance RIEN — aucune ligne de capacité au journal, et la cible garde ses points de vie ;
##   • le parchemin est perdu, et c'est `Parchemins` qui l'a retiré du sac (le combat ne l'épuise pas une
##     seconde fois, ce qui est justement pourquoi on regarde le journal ET la cible, pas seulement le sac).
##
## ⚠️ LE COMBAT EST ICI VRAIMENT MONTÉ, contrairement aux suites de calcul (voir test_ia_specifiques) : la
## branche ÉCRIT au journal, et `_log_et_attendre` attend que le joueur valide chaque ligne
## (`await validation_log_recue`). Un test n'a pas de joueur : on valide à sa place, trame après trame
## (voir _valider_les_journaux). ⚠️ La validation commence AVANT l'entrée en scène, parce que `_ready`
## initialise déjà le combat — l'identification des créatures écrit au journal.
##
## ⚠️⚠️ LE HASARD N'Y A AUCUNE PART : la difficulté du parchemin est 9999, donc l'échec est certain quel que
## soit le dé et quel que soit le modificateur d'incantation (voir Parchemins.reussit), et l'embuscade est
## désactivée (`GameState.attaque_surprise_enabled`, sinon le combat joue un tour tout seul). Un test ne
## dépend jamais du hasard.
##
## ⚠️⚠️ CE QUI EST PRÊTÉ EST RENDU : les trois chemins d'écriture (aucune suite ne touche la partie de
## l'auteur) et l'état de partie lu par le combat — l'équipe active, la rencontre en cours, le réglage de
## l'embuscade.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"

## Une difficulté qu'aucun d20 ne franchit : le jet ne peut pas réussir, et c'est voulu.
const DD_INFRANCHISSABLE := 9999

const DOSSIER_SAUVEGARDES_ESSAI := "user://test_parchemin_combat/sauvegardes"
const CHEMIN_OPTIONS_ESSAI := "user://test_parchemin_combat/options_test.cfg"
const DOSSIER_REGIONS_ESSAI := "user://test_parchemin_combat/regions"

var echecs: Array[String] = []
var _valider: bool = false


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ⚠️ LE JOUEUR ABSENT EST REMPLACÉ ICI : la ligne du journal ne se déroule que si quelqu'un la valide.
## La boucle s'arrête avec `_valider`, ou si le combat disparaît.
func _valider_les_journaux(combat: Node) -> void:
	_valider = true
	while _valider and is_instance_valid(combat):
		combat.validation_log_recue.emit()
		await get_tree().process_frame


## Une créature de laboratoire.
func _creature(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Un sort qui frappe, à emplacement et rangé dans la liste d'une AUTRE classe que celle du porteur : c'est
## exactement ce qui exige le jet d'usage (voir Parchemins.lancement_sans_jet).
## ⚠️ Son coût est À VOLONTÉ : un objet ne peut pas payer un emplacement de sort (voir
## FicheEntite._capacite_payable_par_un_objet) — c'est le PARCHEMIN qui paie, et c'est `sorts_recopiables`
## qui le range dans les sorts de l'objet.
func _sort_d_une_autre_classe(nom: String, niveau: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_snake_case()
	cap.nom = nom
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.ENEMY
	cap.niveau_slot = niveau
	cap.classe = GameConstants.Classes.MAGE
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "10"
	cap.effets.append(effet)
	return cap


## Le parchemin : le drapeau d'usage, une difficulté hors d'atteinte, et le sort écrit dessus.
func _parchemin(nom: String, sort: FicheCapacite, difficulte: int) -> FicheItem:
	var objet := FicheItem.new()
	objet.id = nom.to_snake_case()
	objet.nom = nom
	objet.type = GameConstants.TypeItem.CONSOMMABLE
	objet.utilisable_en_parchemin = true
	objet.difficulte_parchemin = difficulte
	objet.sorts_recopiables.append(sort)
	objet.capacite_utilisation.append(sort)
	return objet


## ==============================================================================
## 1. LE JET PASSE AVANT LA CAPACITÉ
## ==============================================================================

func test_un_parchemin_rate_ne_lance_rien() -> void:
	_debut("Un parchemin raté en combat ne lance rien : la cible est intacte, l'objet est perdu")

	# ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE SONT DÉTOURNÉS AVANT TOUT LE RESTE, comme dans toutes les suites du
	# projet : ce combat ne doit toucher ni la partie de l'auteur, ni son fichier d'options, ni ses régions.
	var dossier_sauvegardes_du_joueur := GameState.dossier_sauvegardes
	var slot_du_joueur := GameState.slot_actuel
	var options_du_joueur := Options.chemin
	var regions_du_joueur := DefinitionsRegions.dossier_regions
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES_ESSAI
	GameState.slot_actuel = 8
	Options.chemin = CHEMIN_OPTIONS_ESSAI
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS_ESSAI

	# ⚠️ Ce que le combat LIT dans GameState est prêté, puis rendu : sans équipe ni rencontre, sa scène
	# refuse de se monter (voir combat.gd, _ready — c'est un écran, il attend une partie).
	var equipe_du_joueur: PartyData = GameState.equipe_active
	var rencontre_du_joueur: Array[Dictionary] = GameState.rencontre_en_cours
	var surprise_du_joueur := GameState.attaque_surprise_enabled
	# ⚠️ SANS EMBUSCADE : sinon le combat joue son premier tour tout seul, et le journal ne serait plus le
	# nôtre. On veut la phase de planification, puis rien tant qu'on ne demande rien.
	GameState.attaque_surprise_enabled = false

	var heros := _creature("Lanceur", 30)
	heros.classe = GameConstants.Classes.CLERC
	var sort := _sort_d_une_autre_classe("Boule de feu", 3)
	var parchemin := _parchemin("Parchemin de Boule de feu", sort, DD_INFRANCHISSABLE)
	heros.inventaire.append(parchemin)

	var bete := _creature("Bête d'essai", 40)
	var rencontre: Array[Dictionary] = [{"fiche": bete, "quantite": 1, "distance": 1}]
	var equipe := GameState.creer_equipe("Essai du parchemin")
	GameState.ajouter_membre(equipe, heros)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = rencontre

	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	_valider_les_journaux(combat)
	add_child(combat)
	await get_tree().process_frame

	var creature: FicheEntite = combat.groupes_ennemis[0].get_premier_vivant()
	if creature == null:
		_fin("Un parchemin raté en combat ne lance rien : la cible est intacte, l'objet est perdu")
		return

	var cibles: Array[FicheEntite] = [creature]
	combat.ordres_joueurs[heros] = {
		"type": "CAPACITE",
		"capacite": sort,
		"objet": parchemin,
		"cibles": cibles,
		"groupe_cible": combat.groupes_ennemis[0],
		"niveau_slot": 0,
	}

	var pv_avant := creature.pv_actuels
	await combat._resoudre_action_joueur(heros)
	_valider = false

	_verifier(not heros.inventaire.has(parchemin), "Le parchemin raté a quitté le sac")

	# ⭐ L'ARBITRE EST LE JOURNAL : la règle y écrit sa phrase, et la capacité n'y écrit RIEN — c'est ce que
	# le branchement change (sans lui, le sort partait et la ligne de capacité s'écrivait).
	var journal := ""
	if combat.rich_log != null:
		journal = combat.rich_log.get_parsed_text()
	_verifier(
		journal.contains("ne maîtrise pas ce parchemin"),
		"Le journal dit le parchemin forcé, et perdu"
	)
	_verifier(
		not journal.contains(sort.nom),
		"…et aucune ligne de capacité n'est écrite : le sort ne part pas"
	)
	_egal(creature.pv_actuels, pv_avant, "…la cible garde donc tous ses points de vie")

	combat.queue_free()
	GameState.equipe_active = equipe_du_joueur
	GameState.rencontre_en_cours = rencontre_du_joueur
	GameState.attaque_surprise_enabled = surprise_du_joueur
	GameState.dossier_sauvegardes = dossier_sauvegardes_du_joueur
	GameState.slot_actuel = slot_du_joueur
	Options.chemin = options_du_joueur
	DefinitionsRegions.dossier_regions = regions_du_joueur

	_fin("Un parchemin raté en combat ne lance rien : la cible est intacte, l'objet est perdu")
