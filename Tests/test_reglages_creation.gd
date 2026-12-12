extends Node

## LES RÉGLAGES DE CRÉATION DES PERSONNAGES — la méthode et la puissance (demande de l'auteur,
## 11 déc. 2026 : « proposer à la place un choix dans le menu des options avec 2 possibilités et 3
## valeurs », la méthode « Aucune » restant dans le fichier de configuration et prioritaire si spécifiée).
##
## ⭐⭐ CE QU'ON MESURE ICI, et rien d'autre :
##   • les TROIS VOIX et leur ordre — la configuration du jeu (qui peut dire AUCUNE et avoir le dernier
##     mot), le réglage du joueur, puis ce que le jeu annonce à défaut ;
##   • les six couples (méthode × puissance), chacun donnant le jet que GameConstants déclare ;
##   • l'écran d'options : deux possibilités, trois valeurs, JAMAIS « aucune », et ses deux choix grisés
##     quand le jeu a déjà décidé.
##
## ⚠️⚠️ IL ÉCRIT DANS SON PROPRE FICHIER D'OPTIONS (voir _isoler) : ces réglages vivent chez le joueur, et
## un test ne doit ni lire le sien ni toucher au sien — sinon il échoue selon ce que l'auteur a coché.
## ⚠️ IL PRÊTE LA CONFIGURATION ACTIVE ET LA REND (méthode et jet).

var echecs: Array[String] = []
## Un chemin à part : aucun autre fichier de test n'y écrit, donc ce test part toujours d'un joueur qui
## n'a rien choisi — et il efface le sien en sortant.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_reglages_creation.cfg"

var _methode_avant: GameConstants.MethodeCaracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
var _jet_avant: String = ""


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


## Prête l'état global : un fichier d'options NEUF (donc un joueur qui n'a rien choisi) et la configuration
## du jeu, dont ce fichier change la méthode et le jet.
func _isoler() -> void:
	DirAccess.remove_absolute(CHEMIN_OPTIONS_DU_TEST)
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	_methode_avant = ConfigurationPartie.get_active().methode_caracteristiques
	_jet_avant = ConfigurationPartie.get_active().jet_caracteristiques


func _rendre() -> void:
	ConfigurationPartie.get_active().methode_caracteristiques = _methode_avant
	ConfigurationPartie.get_active().jet_caracteristiques = _jet_avant
	Options.chemin = Options.CHEMIN_DEFAUT
	DirAccess.remove_absolute(CHEMIN_OPTIONS_DU_TEST)


## ==============================================================================
## 1. LES TROIS VOIX, ET LEUR ORDRE
## ==============================================================================

## ⭐⭐⭐ « LA MÉTHODE AUCUNE RESTE DANS LE FICHIER DE CONFIGURATION ET PRIORITAIRE SI SPÉCIFIÉE » (l'auteur) :
## un jeu qui crée ses personnages selon ses propres règles (le d100 ne distribue rien) ne laisse RIEN
## choisir — pas même au joueur qui a déjà coché autre chose.
func test_le_jeu_qui_dit_aucune_a_le_dernier_mot() -> void:
	_debut("Un jeu qui annonce AUCUNE a le dernier mot — réglage du joueur compris")
	_isoler()
	var config := ConfigurationPartie.get_active()
	config.jet_caracteristiques = "27"

	# Le joueur a choisi, de son côté…
	Options.set_methode_creation(GameConstants.MethodeCaracteristiques.TIRAGE)
	Options.set_puissance_creation(GameConstants.PuissanceCaracteristiques.HEROIQUE)
	# …et le jeu, lui, annonce AUCUNE.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.AUCUNE

	_egal(
		CreationPersonnage.get_methode(), GameConstants.MethodeCaracteristiques.AUCUNE,
		"La méthode reste celle du jeu"
	)
	# ⚠️ ET LA PUISSANCE N'EST PLUS LUE : sans réserve ni tirage, il n'y a aucun jet à prendre.
	_egal(CreationPersonnage.get_jet(), "27", "…et c'est le jet du jeu qui reste, pas celui de la puissance")
	var tirage := CreationPersonnage.rouler_caracteristiques()
	_egal(int(tirage.points), 0, "…et la création ne donne aucun point à répartir")

	_rendre()
	_fin("Un jeu qui annonce AUCUNE a le dernier mot — réglage du joueur compris")


## ⭐⭐⭐ LA CHAÎNE COMPLÈTE, DANS L'ORDRE : sans choix du joueur c'est le jeu qui décide (sa méthode et le
## jet qu'il écrit) ; dès que le joueur choisit une méthode, c'est elle ; et dès qu'il choisit une PUISSANCE,
## c'est son jet qui parle — le jet écrit par le jeu ne sert plus que de valeur de départ.
func test_le_reglage_du_joueur_gagne_sur_la_configuration() -> void:
	_debut("Le réglage du joueur bat ce que le jeu annonce (hors AUCUNE)")
	_isoler()
	var config := ConfigurationPartie.get_active()
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	config.jet_caracteristiques = "12"

	_verifier(not Options.a_une_puissance_choisie(), "Le joueur n'a encore rien choisi")
	_egal(
		CreationPersonnage.get_methode(), GameConstants.MethodeCaracteristiques.REPARTITION,
		"Sans choix du joueur, c'est le jeu qui décide"
	)
	_egal(CreationPersonnage.get_jet(), "12", "…et son jet est lu tel quel")

	Options.set_methode_creation(GameConstants.MethodeCaracteristiques.TIRAGE)
	_egal(
		CreationPersonnage.get_methode(), GameConstants.MethodeCaracteristiques.TIRAGE,
		"Le choix du joueur prend la main"
	)
	_egal(CreationPersonnage.get_jet(), "12", "…et le jet du jeu reste lu tant que la puissance n'est pas choisie")

	Options.set_puissance_creation(GameConstants.PuissanceCaracteristiques.ELEVEE)
	_verifier(Options.a_une_puissance_choisie(), "Le joueur a maintenant choisi sa puissance")
	_egal(
		CreationPersonnage.get_jet(),
		GameConstants.get_jet_de(
			GameConstants.MethodeCaracteristiques.TIRAGE, GameConstants.PuissanceCaracteristiques.ELEVEE),
		"…et c'est SA puissance qui donne le jet"
	)

	_rendre()
	_fin("Le réglage du joueur bat ce que le jeu annonce (hors AUCUNE)")


## ⭐⭐⭐ LES SIX COUPLES (méthode × puissance) — et ⚠️ AUCUN JET N'EST RECOPIÉ ICI : on lit ce que
## GameConstants déclare, comme le fait l'écran de création. L'auteur règle ses six constantes quand il veut.
func test_les_six_couples_donnent_leur_jet() -> void:
	_debut("Chaque couple (méthode, puissance) donne le jet du jeu, et il se lit")
	_isoler()
	# Le jeu annonce la répartition : seule la méthode DU JOUEUR doit compter, pas la sienne.
	ConfigurationPartie.get_active().methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	for methode in [GameConstants.MethodeCaracteristiques.REPARTITION, GameConstants.MethodeCaracteristiques.TIRAGE]:
		Options.set_methode_creation(methode)
		_egal(CreationPersonnage.get_methode(), methode, "La création suit la méthode choisie")
		for puissance in [GameConstants.PuissanceCaracteristiques.STANDARD,
				GameConstants.PuissanceCaracteristiques.ELEVEE,
				GameConstants.PuissanceCaracteristiques.HEROIQUE]:
			Options.set_puissance_creation(puissance)
			var attendu := GameConstants.get_jet_de(methode, puissance)
			var nom := "%s × %s" % [
				GameConstants.get_nom_methode_caracteristiques(methode),
				GameConstants.get_nom_puissance(puissance),
			]
			_egal(CreationPersonnage.get_jet(), attendu, "Le jet de %s" % nom)
			# ⚠️ ET IL SE LIT VRAIMENT : une coquille dans une des six constantes donnerait zéro point
			# sans que rien ne le dise (c'est DiceUtils qui lit, ici comme à l'écran).
			_verifier(
				DiceUtils.get_value(attendu) >= 1,
				"Le jet de %s se lit (« %s »)" % [nom, attendu]
			)
			_verifier(
				not GameConstants.get_nom_puissance(puissance).is_empty(),
				"…et la puissance porte un nom"
			)

	_rendre()
	_fin("Chaque couple (méthode, puissance) donne le jet du jeu, et il se lit")


## ==============================================================================
## 2. L'ÉCRAN D'OPTIONS
## ==============================================================================

## ⭐⭐⭐ « 2 possibilités et 3 valeurs » (l'auteur) : on compte, et on vérifie que la liste ne propose
## JAMAIS « aucune » — elle n'est pas un choix de joueur, c'est une règle du jeu.
func test_l_ecran_propose_deux_possibilites_et_trois_valeurs() -> void:
	_debut("L'écran d'options propose deux méthodes et trois puissances")
	_isoler()
	ConfigurationPartie.get_active().methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	var ecran := (load("res://Scenes/Menu/options_screen.tscn") as PackedScene).instantiate()
	add_child(ecran)

	var methode: OptionButton = ecran.find_child("ChoixMethodeCreation", true, false)
	var puissance: OptionButton = ecran.find_child("ChoixPuissance", true, false)
	_verifier(methode != null, "L'écran a son choix de méthode")
	_verifier(puissance != null, "…et son choix de puissance")
	if methode != null:
		_egal(methode.item_count, 2, "Deux possibilités, comme demandé")
		var proposees: Array[int] = []
		for index in range(methode.item_count):
			proposees.append(int(methode.get_item_metadata(index)))
		_verifier(
			not proposees.has(int(GameConstants.MethodeCaracteristiques.AUCUNE)),
			"…et « aucune » n'est pas proposée : c'est une règle de jeu"
		)
		_verifier(not methode.disabled, "Le choix est actif quand c'est au joueur de décider")
		_egal(
			int(methode.get_item_metadata(methode.selected)),
			int(CreationPersonnage.get_methode()),
			"…et il affiche la méthode en vigueur"
		)
	if puissance != null:
		_egal(puissance.item_count, 3, "Trois puissances, comme demandé")
		_verifier(not puissance.disabled, "…et le choix est actif")

	remove_child(ecran)
	ecran.free()
	_rendre()
	_fin("L'écran d'options propose deux méthodes et trois puissances")


## ⭐⭐⭐ « Elle griserait les options » (l'auteur) : quand la configuration du jeu annonce AUCUNE, les deux
## choix sont grisés — leurs libellés aussi — et le détail dit POURQUOI.
func test_l_ecran_grise_quand_le_jeu_a_deja_decide() -> void:
	_debut("Quand le jeu annonce AUCUNE, l'écran grise ses deux choix")
	_isoler()
	ConfigurationPartie.get_active().methode_caracteristiques = GameConstants.MethodeCaracteristiques.AUCUNE
	var ecran := (load("res://Scenes/Menu/options_screen.tscn") as PackedScene).instantiate()
	add_child(ecran)

	var methode: OptionButton = ecran.find_child("ChoixMethodeCreation", true, false)
	var puissance: OptionButton = ecran.find_child("ChoixPuissance", true, false)
	_verifier(methode != null and methode.disabled, "Le choix de méthode est grisé")
	_verifier(puissance != null and puissance.disabled, "…et celui de puissance aussi")

	var titre: Label = ecran.find_child("LabelCreation", true, false)
	_verifier(titre != null and titre.has_theme_color_override("font_color"), "…et son titre est grisé")
	var detail: Label = ecran.find_child("LabelDetailCreation", true, false)
	_verifier(
		detail != null and detail.text.contains(
			GameConstants.get_nom_methode_caracteristiques(GameConstants.MethodeCaracteristiques.AUCUNE)),
		"…et le détail dit ce que le jeu fait à la place : « %s »" % (detail.text if detail != null else "")
	)

	remove_child(ecran)
	ecran.free()
	_rendre()
	_fin("Quand le jeu annonce AUCUNE, l'écran grise ses deux choix")
