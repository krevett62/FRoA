extends Node

## ⭐⭐⭐ LES SIGNES DE CHANCE — l'influence du score de Chance sur un personnage de d20.
##
## Demande de l'auteur, 10 déc. 2026 : « j'aimerai en d20 introduire une influence du score de chance sur les
## personnages. A la création au centre d'entraînement ou à l'initialisation du roster de base, chaque
## personnage tire une capacité parmis celles listées dans le dossier "res://Resources/Feats/Lucky signs/" ».
##
## ⚠️⚠️ ON NE RECOPIE RIEN DU CATALOGUE : le DOSSIER est le catalogue (voir `SignesDeChance.get_les_signes`), et
## tout ce qui se vérifie ici se lit dedans. Ajouter ou retirer un signe ne casse donc aucun de ces tests — seul
## le MÉCANISME est éprouvé, ce qui est exactement ce qu'on veut mesurer.
##
## ⚠️ AUCUN HASARD DANS LES VÉRIFICATIONS : le signe tiré est quelconque, mais il doit venir DU CATALOGUE et n'y
## être qu'UNE fois. C'est cette propriété-là qu'on mesure, jamais un signe en particulier.

var echecs: Array[String] = []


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


## Un GameState neutre : ces tests créent des personnages, ils n'ont rien à écrire chez le joueur.
## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE, comme partout dans ce dossier : les sauvegardes, le fichier d'OPTIONS
## (le mode manuel s'y lit) et le dossier des RÉGIONS.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test signes de chance"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## Un personnage monté à la main, pour l'ARRIVÉE d'un roster : rien de plus que ce qu'elle demande.
func _perso(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 12
	perso.pv_actuels = 12
	return perso


## COMBIEN DE SES DONS VIENNENT DU CATALOGUE — c'est ainsi qu'on compte sans nommer aucun signe.
func _combien_du_catalogue(perso: FicheEntite) -> int:
	var catalogue := SignesDeChance.get_les_signes()
	var combien := 0
	for don in perso.dons:
		if don != null and catalogue.has(don):
			combien += 1
	return combien


## Des caractéristiques qui satisfont n'importe quelle classe du catalogue, ET son plafond : on ne recopie
## aucune exigence (l'auteur les retouche), on prend une valeur haute mais légale — le plafond du système moins
## ce qu'une race peut ajouter.
func _stats_qui_passent() -> Dictionary:
	var valeur := maxi(10, CreationPersonnage.get_plafond() - 2)
	var stats := {}
	for cle in CreationPersonnage.get_stats_cles():
		stats[cle] = valeur
	return stats


## ==============================================================================
## 1. LE CATALOGUE (le dossier)
## ==============================================================================

func test_le_dossier_est_le_catalogue() -> void:
	_debut("Le dossier des Lucky signs EST le catalogue")
	_isoler_sauvegardes()

	var signes := SignesDeChance.get_les_signes()
	_verifier(not signes.is_empty(), "Au moins un signe est proposé — sans quoi rien ne peut être tiré")
	for signe in signes:
		_verifier(signe != null, "Aucune fiche vide dans le catalogue")
		if signe != null:
			_verifier(not signe.nom.strip_edges().is_empty(), "Chaque signe a un nom : « %s »" % signe.nom)

	_rendre_les_sauvegardes()
	_fin("Le dossier des Lucky signs EST le catalogue")


## ==============================================================================
## 2. L'ARRIVÉE D'UN PERSONNAGE DE ROSTER
## ==============================================================================

func test_le_roster_donne_un_signe_et_un_seul() -> void:
	_debut("Un personnage de roster tire UN signe, et une seule fois")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := _perso("Recrue")
	perso.arriver_du_roster()
	_egal(_combien_du_catalogue(perso), 1, "En arrivant, il a un signe du catalogue")

	# ⚠️ UN RAPPEL NE DOUBLE JAMAIS : c'est ce qui protège un personnage relu deux fois (un roster rechargé).
	perso.arriver_du_roster()
	_egal(_combien_du_catalogue(perso), 1, "Un second passage n'en ajoute pas un deuxième")

	_rendre_les_sauvegardes()
	_fin("Un personnage de roster tire UN signe, et une seule fois")


func test_en_d100_personne_ne_tire() -> void:
	_debut("En d100, personne ne tire de signe")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var perso := _perso("Cyber")
	perso.arriver_du_roster()
	_egal(_combien_du_catalogue(perso), 0, "Le d100 ne connaît pas les signes de chance")

	_rendre_les_sauvegardes()
	_fin("En d100, personne ne tire de signe")


## ==============================================================================
## 3. LA CRÉATION AU CENTRE D'ENTRAÎNEMENT
## ==============================================================================

func test_la_creation_donne_le_meme_signe() -> void:
	_debut("Le centre d'entraînement donne le même signe que le roster")
	_isoler_sauvegardes()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# ⚠️ LA CLASSE ET LA RACE VIENNENT DU CATALOGUE ACTIF, jamais d'un identifiant écrit ici : un catalogue
	# retouché par l'auteur ne casse pas ce test.
	var classes := CreationPersonnage.get_classes_jouables()
	var races := CreationPersonnage.get_races_jouables()
	_verifier(not classes.is_empty(), "Le catalogue propose des classes")
	_verifier(not races.is_empty(), "Le catalogue propose des races")
	if classes.is_empty() or races.is_empty():
		_rendre_les_sauvegardes()
		_fin("Le centre d'entraînement donne le même signe que le roster")
		return

	var resultat := CreationPersonnage.creer("Recrue", classes[0].id, races[0].id, _stats_qui_passent(), 0)
	_verifier(bool(resultat.get("succes", false)), "La création réussit : %s" % str(resultat.get("message", "")))
	var perso: FicheEntite = resultat.get("personnage", null)
	if perso != null:
		_egal(_combien_du_catalogue(perso), 1, "…et la recrue repart avec un signe de chance")
		var logs: Array = resultat.get("logs", [])
		_verifier(str(logs).contains("Signe de chance"), "…et le journal le raconte : %s" % str(logs))

	_rendre_les_sauvegardes()
	_fin("Le centre d'entraînement donne le même signe que le roster")
