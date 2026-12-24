extends Node

## CE QUE LES KITS DONNENT AUX PERSONNAGES (Engine/fiches/definitions_personnage.gd) :
##   - les BONUS DE COMPÉTENCE de la classe (son archétype + ses retouches) et de la race ;
##   - comment ils s'appliquent (PAR ÉCART, donc rappeler la répartition ne double jamais) ;
##   - le SYSTÈME DE RÈGLES que chaque classe déclare, et qui doit vraiment savoir juger un jet.
##
## Les valeurs elles-mêmes ne sont pas testées en dur (l'équilibrage bougera) : ce sont les
## INVARIANTS qui le sont — un spécialiste a du métier, un profane n'en a pas, la fiche porte
## la somme de ce que la classe et la race annoncent.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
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


## Un personnage créé comme le fait CreationPersonnage : la race d'abord, puis la classe.
func _perso(id_classe: GameConstants.Classes, id_race: GameConstants.Races, nom_perso: String = "Anonyme") -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.classe = id_classe
	perso.race = id_race
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	return perso


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test compétences des kits"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LES COMPÉTENCES DES CLASSES
## ==============================================================================

func test_competences_des_classes() -> void:
	_debut("Un spécialiste a des compétences, un profane n'en a presque pas")

	var voleur := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.HUMAIN, "Filou")
	var guerrier := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Brutus")
	var mage := _perso(GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, "Sylvain")

	# ⚠️ RELATIF AUX DONNÉES DE L'AUTEUR : aucun chiffre n'est recopié ici. Ce qu'on vérifie, c'est
	# que la fiche porte EXACTEMENT ce que la CLASSE et la RACE déclarent — le jour où l'auteur
	# retouche ses tables, ce test suit tout seul au lieu de crier.
	for competence in FicheEntite.COMPETENCES_CONNUES:
		var attendu := DefinitionsPersonnage.get_classe(voleur.classe).get_competence(competence) \
			+ DefinitionsPersonnage.get_race(voleur.race).get_competence(competence)
		_egal(
			voleur.get_bonus_competence(competence), attendu,
			"Le voleur porte ce que sa classe et sa race déclarent (%s)" % competence
		)

	# Le spécialiste dépasse le profane — comparé à ce que les DEUX fiches portent vraiment.
	for competence in ["crochetage", "desamorcage"]:
		_verifier(
			voleur.get_bonus_competence(competence) > guerrier.get_bonus_competence(competence),
			"Le voleur dépasse le guerrier en %s (%s contre %s)" % [
				competence,
				GameConstants.formater_modificateur(voleur.get_bonus_competence(competence)),
				GameConstants.formater_modificateur(guerrier.get_bonus_competence(competence))
			]
		)
	_egal(mage.crochetage, guerrier.crochetage, "Un mage ne crochète rien de plus qu'un guerrier")

	# Personne n'a de compétence absurde : les tables restent lisibles.
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		for nom_competence in FicheEntite.COMPETENCES_CONNUES:
			_verifier(
				abs(def_classe.get_competence(nom_competence)) <= 10,
				"%s : bonus de %s hors des bornes raisonnables" % [def_classe.nom, nom_competence]
			)

	_fin("Un spécialiste a des compétences, un profane n'en a presque pas")


## ==============================================================================
## 2. LES COMPÉTENCES DES RACES
## ==============================================================================

func test_competences_des_races() -> void:
	_debut("La fiche porte exactement ce que la classe et la race annoncent")

	for id_classe in [
		GameConstants.Classes.GUERRIER, GameConstants.Classes.VOLEUR, GameConstants.Classes.MAGE
	]:
		for id_race in [
			GameConstants.Races.HUMAIN, GameConstants.Races.NAIN,
			GameConstants.Races.ELFE, GameConstants.Races.HALFELIN
		]:
			var perso := _perso(id_classe, id_race, "Témoin")
			var def_classe := DefinitionsPersonnage.get_classe(id_classe)
			var def_race := DefinitionsPersonnage.get_race(id_race)
			for nom_competence in FicheEntite.COMPETENCES_CONNUES:
				_egal(
					perso.get_bonus_competence(nom_competence),
					def_classe.get_competence(nom_competence) + def_race.get_competence(nom_competence),
					"%s %s : %s" % [def_race.nom, def_classe.nom, nom_competence]
				)

	# Et la somme est bien une somme : on prend les compétences où les DEUX RACES déclarent autre
	# chose, et on vérifie que les fiches suivent leur différence. ⚠️ Aucun nom de compétence en dur
	# — c'est ce que les fichiers déclarent qui décide, et une race qui ne dit rien n'est pas jugée.
	var nain := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.NAIN, "Borin")
	var halfelin := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.HALFELIN, "Pilou")
	var def_nain := DefinitionsPersonnage.get_race(GameConstants.Races.NAIN)
	var def_halfelin := DefinitionsPersonnage.get_race(GameConstants.Races.HALFELIN)
	var comparees := 0
	for competence in FicheEntite.COMPETENCES_CONNUES:
		var apport_nain := def_nain.get_competence(competence)
		var apport_halfelin := def_halfelin.get_competence(competence)
		if apport_nain == apport_halfelin:
			continue
		comparees += 1
		# Hors l'apport de la race, les deux fiches doivent se valoir : c'est ça, une somme.
		_egal(
			nain.get_bonus_competence(competence) - apport_nain,
			halfelin.get_bonus_competence(competence) - apport_halfelin,
			"Hors l'apport de sa race, le nain et le halfelin se valent en %s" % competence
		)
	_verifier(comparees > 0, "Les deux races ne diffèrent sur rien : le test ne mesurerait rien")

	_fin("La fiche porte exactement ce que la classe et la race annoncent")


## ==============================================================================
## 3. L'APPLICATION PAR ÉCART
## ==============================================================================

func test_application_par_ecart() -> void:
	_debut("Rappeler la répartition des compétences ne cumule jamais deux fois")

	var perso := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.NAIN, "Borin")
	var crochetage := perso.crochetage
	var desamorcage := perso.desamorcage

	# La création appelle déjà la répartition (une fois par définition) : on remet ça.
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	perso.appliquer_competences_de_naissance()
	_egal(perso.crochetage, crochetage, "Le crochetage n'a pas doublé")
	_egal(perso.desamorcage, desamorcage, "Le désamorçage n'a pas doublé")

	# Un bonus ajouté à la main est CONSERVÉ : seuls les apports de la classe et de la race sont recalculés.
	var bricoleur := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Gaston")
	bricoleur.crochetage += 5
	var avant := bricoleur.crochetage
	bricoleur.appliquer_competences_de_naissance()
	_egal(bricoleur.crochetage, avant, "Un bonus de compétence ajouté à la main survit")

	# Recharger les définitions (ce que faisait un changement de style de jeu) recalcule l'apport,
	# sans empiler l'ancien.
	DefinitionsPersonnage.recharger()
	var autre := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.HUMAIN, "Filou")
	var attendu := DefinitionsPersonnage.get_classe(GameConstants.Classes.VOLEUR).get_competence("crochetage")
	_egal(autre.crochetage, attendu, "Après un rechargement, la fiche porte encore l'apport de sa classe")

	_fin("Rappeler la répartition des compétences ne cumule jamais deux fois")


## ==============================================================================
## 4. LE SYSTÈME DE RÈGLES DÉCLARÉ PAR LES CLASSES
## ==============================================================================

func test_systeme_de_regles_des_classes() -> void:
	_debut("Chaque classe annonce le système de la partie, et ce système sait juger un jet")

	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		_verifier(
			def_classe.systeme in [GameConstants.SystemeRegles.D20, GameConstants.SystemeRegles.D100],
			"%s annonce un système connu" % def_classe.nom
		)
		var regles := ReglesCombat.pour_systeme(def_classe.systeme)
		var cobaye := _perso(def_classe.id, GameConstants.Races.HUMAIN, "Cobaye")
		_verifier(
			regles.resoudre_competence(cobaye, "perception", 5).valide,
			"%s : le système annoncé ne sait pas juger un test de compétence" % def_classe.nom
		)

	_fin("Chaque classe annonce le système de la partie, et ce système sait juger un jet")


## ==============================================================================
## 5. LES COMPÉTENCES SURVIVENT À LA SAUVEGARDE
## ==============================================================================

func test_competences_sauvegardees() -> void:
	_debut("Les compétences d'un personnage se retrouvent après un rechargement")

	_isoler_sauvegardes()
	var equipe := GameState.creer_equipe("Les Témoins")
	var perso := _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.NAIN, "Borin")
	GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	var crochetage := perso.crochetage
	var desamorcage := perso.desamorcage

	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et se recharge")

	var recharge: FicheEntite = GameState.equipes[0].membres[0]
	_egal(recharge.crochetage, crochetage, "Le crochetage est toujours là")
	_egal(recharge.desamorcage, desamorcage, "Le désamorçage aussi")

	_rendre_les_sauvegardes()
	_fin("Les compétences d'un personnage se retrouvent après un rechargement")
