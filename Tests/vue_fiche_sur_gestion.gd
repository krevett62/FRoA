extends Control

## ⭐⭐⭐ DÉFAUT SIGNALÉ PAR L'AUTEUR : « Nouvelle partie → Création d'une équipe → Équipe active → Partir en
## exploration → Voyager vers les ruines → ouvrir la gestion d'équipe à la première étape et cliquer sur le
## nom d'un personnage : ce n'est pas un freeze ! C'est l'équipe gestion d'équipe qui absorbe les clics et du
## coup la fiche popup ne les reçoit pas, on ne peut plus interagir avec ! »
##
## Ce harnais refait le parcours EXACT et MESURE les couches : qui est visible, à quel z_index, où est la
## fiche. Puis `run_scene` envoie un VRAI clic sur son bouton « Fermer » — et l'on regarde si la fiche se
## referme. Une capture qui montre la fiche ne dirait rien : c'est le clic qui tranche.
##
## ⚠️ Rien n'est écrit dans les fiches du projet : le roster est dupliqué, les sauvegardes vont dans
## user://sauvegardes_test.

const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Nombre de membres : deux suffisent à avoir un nom à cliquer, et la liste reste courte.
const MEMBRES := 2

var _carte: Control = null
var _gestion: GestionEquipe = null
var _fiche: PopupFichePerso = null
var _tours := 0


func _ready() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Harnais fiche sur gestion"
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # un trajet de démonstration doit être calme
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")

	var equipe := GameState.creer_equipe("Les Routiers")
	for i in range(MEMBRES):
		var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
		fiche.nom = "Routier %d" % (i + 1)
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)

	_carte = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(_carte)
	await get_tree().process_frame

	# --- LE PARCOURS DE L'AUTEUR, pas à pas. ---
	_carte.call("commencer_le_voyage", DefinitionsSites.get_site("cryptes_cendregarde")) # 1re étape
	_carte.call("_ouvrir_la_gestion_d_equipe")
	await get_tree().process_frame
	_gestion = _carte.get("gestion_equipe") as GestionEquipe

	# ⚠️ ON CLIQUE LE NOM, comme l'auteur : c'est le chemin qui pose le défaut (le signal, puis la fiche
	# ouverte par l'hôte — voir Worldmap._on_fiche_demandee).
	# ⚠️ Le rang commence à 1 (voir GestionEquipe._ligne_de_membre) : on prend le premier trouvé plutôt
	# que de parier sur un numéro.
	var noms := _gestion.find_children("NomMembre*", "Button", true, false)
	var nom: Button = noms[0] as Button if not noms.is_empty() else null
	if nom == null:
		push_error("Harnais : la gestion d'équipe ne montre aucun nom à cliquer.")
		return
	print("On clique le nom : « ", nom.text, " »")
	nom.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame

	_fiche = _carte.get("popup_fiche") as PopupFichePerso
	_mesurer()


## Ce que le harnais a trouvé : les deux écrans, leurs couches, et où tomberait un clic.
func _mesurer() -> void:
	if _gestion == null or _fiche == null:
		push_error("Harnais : la gestion d'équipe ou la fiche est introuvable.")
		return
	print("Gestion d'équipe : visible=", _gestion.visible, " z_index=", _gestion.z_index,
		" rect=", _gestion.get_global_rect())
	print("Fiche           : visible=", _fiche.visible, " z_index=", _fiche.z_index,
		" rect=", _fiche.get_global_rect())
	# ⭐⭐⭐ LE FOND DU PROBLÈME, MESURÉ ICI : ce n'est pas le z_index qui décide qui reçoit un clic, c'est
	# l'ORDRE DES ENFANTS. La fiche doit donc être la dernière de son hôte pour ramasser les clics.
	var dernier: Node = _carte.get_child(_carte.get_child_count() - 1)
	print("Dernier enfant de l'hôte : ", dernier.name, " — la fiche est-elle la dernière ? ",
		dernier == _fiche)
	var fermer: Button = _fiche.find_child("BtnFermerFiche", true, false) as Button
	if fermer != null:
		print("Bouton « ", fermer.text, " » de la fiche : rect=", fermer.get_global_rect(),
			" centre=", fermer.get_global_rect().get_center())
	print("— un clic sur la fiche devrait la refermer (voir la dernière ligne du journal) —")


## Le verdict : tant que la fiche est visible, on le redit. Si elle se referme, c'est que le clic est
## bien arrivé jusqu'à elle ; si elle ne bouge pas, la gestion d'équipe a mangé le clic.
func _process(_delta: float) -> void:
	_tours += 1
	if _tours % 30 != 0 or _fiche == null:
		return
	print("Fiche visible : ", _fiche.visible)
