extends Node

## LES POINTS DE CONFIGURATION DU JEU : les réglages globaux du moteur, et ce qu'ils changent vraiment.
##
## ⚠️⚠️ UNE CONSTANTE NE SE MODIFIE PAS À L'EXÉCUTION, MAIS UN RÉGLAGE SI : `PV_MAX_AU_NIVEAU_1` était une
## constante, il est devenu un réglage du joueur le 8 déc. 2026 (demande de l'auteur : « on peut déjà
## ajouter hp max au niveau 1 » — voir `Options.get_pv_max_niveau_1`, qui retombe sur la constante tant que
## personne n'a rien choisi). Ce test le RETOURNE donc, et éprouve les deux valeurs à la suite.
## `SYSTEME_DE_REGLES`, lui, reste une constante de compilation : il VÉRIFIE seulement que le moteur suit
## celle qui est en place — c'est ce qui permet de basculer l'un comme l'autre pour voir ce que ça donne.
##
## ⚠️ Et comme tout test qui touche un réglage : il écrit dans SON fichier d'options, jamais dans celui du
## joueur (convention du projet, voir Tests/test_modes_de_sauvegarde.gd).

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
## Constitution 10 (modificateur 0) : la part du dé de vie reste lisible.
func _perso(id_classe: GameConstants.Classes, id_race: GameConstants.Races, nom_perso: String = "Témoin") -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.classe = id_classe
	perso.race = id_race
	perso.constitution = 10
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	return perso


## Les PV attendus d'un niveau 1 : le dé de vie au maximum, plus la Constitution si le kit
## l'accorde (c'est la même règle que appliquer_definition_classe(), lue autrement).
func _pv_attendus(perso: FicheEntite) -> int:
	var def := perso.get_definition_classe()
	var valeur := DiceUtils.get_value(def.de_vie, true)
	if def.pv_bonus_constitution:
		valeur += perso.get_modificateur("constitution")
	return maxi(1, valeur)


## ==============================================================================
## 1. LES PV DE NIVEAU 1
## ==============================================================================

func test_pv_de_niveau_1() -> void:
	_debut("Les PV de départ suivent le réglage PV_MAX_AU_NIVEAU_1")

	# ⚠️⚠️ ON N'ÉCRIT PAS DANS LE FICHIER DU JOUEUR : le réglage vit dans `user://options.cfg`. On le
	# redirige (convention du projet) et on le REND à la fin — un test qui prête un état global le rend.
	var chemin_du_joueur := Options.chemin
	Options.chemin = "user://test_configuration/options_test.cfg"

	var classes: Array[GameConstants.Classes] = [
		GameConstants.Classes.GUERRIER, GameConstants.Classes.MAGE, GameConstants.Classes.VOLEUR
	]
	# ⭐⭐⭐ LES DEUX VALEURS, L'UNE APRÈS L'AUTRE : c'est ce que le réglage a changé le 8 déc. 2026 — le
	# moteur ne suit plus une constante écrite dans le code, mais ce que le joueur a choisi. Chaque
	# personnage est créé APRÈS le changement de réglage : c'est l'ordre qui compte, puisque les PV de
	# départ se décident à la création (voir FicheEntite).
	for maximum in [false, true]:
		Options.set_pv_max_niveau_1(maximum)
		_egal(Options.get_pv_max_niveau_1(), maximum,
			"Le réglage se relit tel qu'on l'a écrit (%s)" % str(maximum))

		for id_classe in classes:
			var perso := _perso(id_classe, GameConstants.Races.HUMAIN)
			var def := perso.get_definition_classe()
			var plafond := _pv_attendus(perso)

			if maximum:
				_egal(
					perso.get_pv_max_totale(), plafond,
					"%s (dé %s) : au niveau 1, on prend le MAXIMUM du dé de vie" % [def.nom, def.de_vie]
				)
			else:
				_verifier(
					perso.get_pv_max_totale() >= 1 and perso.get_pv_max_totale() <= plafond,
					"%s (dé %s) : au niveau 1, le dé est lancé (entre 1 et %d, obtenu %d)" % [
						def.nom, def.de_vie, plafond, perso.get_pv_max_totale()
					]
				)
			_egal(perso.pv_actuels, perso.get_pv_max_totale(), "%s commence au maximum de ses PV" % def.nom)
			_verifier(perso.pv_max >= 1, "%s a au moins 1 PV" % def.nom)

	# ⚠️⚠️ ON REND TOUT : le fichier d'options du joueur, et la valeur de départ du projet. Sans ça, le
	# test laisserait un réglage derrière lui pour les suites qui suivent.
	Options.set_pv_max_niveau_1(GameConstants.PV_MAX_AU_NIVEAU_1)
	Options.chemin = chemin_du_joueur

	_fin("Les PV de départ suivent le réglage PV_MAX_AU_NIVEAU_1")


## ==============================================================================
## 1bis. LES PV GAGNÉS À LA MONTÉE DE NIVEAU
## ==============================================================================

## ⭐⭐⭐ Le MÊME réglage que ci-dessus, mais pour les montées (demande de l'auteur, 8 déc. 2026 : « je veux
## aussi rajouter l'option des pv max à la montée de niveau »).
## ⚠️ LA DIFFÉRENCE EST DANS LE MOMENT DE LA LECTURE : ce réglage est lu à CHAQUE montée (voir
## FicheEntite.augmenter_niveau), donc il vaut aussi pour une partie en cours — alors que celui des PV de
## départ ne concerne que les personnages créés ensuite. Le test éprouve les deux valeurs de la même façon.
func test_pv_a_la_montee_de_niveau() -> void:
	_debut("Les PV gagnés à la montée suivent le réglage PV_MAX_A_LA_MONTEE")

	# ⚠️⚠️ TOUJOURS LE FICHIER DE TEST, jamais celui du joueur (convention du projet).
	var chemin_du_joueur := Options.chemin
	Options.chemin = "user://test_configuration/options_test.cfg"

	for maximum in [false, true]:
		Options.set_pv_max_a_la_montee(maximum)
		_egal(Options.get_pv_max_a_la_montee(), maximum,
			"Le réglage se relit tel qu'on l'a écrit (%s)" % str(maximum))

		# ⚠️ Le personnage est créé DANS la boucle : c'est ce qui garantit que la montée est bien la
		# première, et que les PV de départ ne viennent pas brouiller la mesure.
		var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Montant")
		var plafond := _pv_attendus(perso)
		var avant := perso.get_pv_max_totale()
		perso.augmenter_niveau()
		var gagnes := perso.get_pv_max_totale() - avant

		if maximum:
			_egal(gagnes, plafond,
				"Au maximum : la montée donne les %d PV du dé de vie, plus la Constitution" % plafond)
		else:
			_verifier(gagnes >= 1 and gagnes <= plafond,
				"Le dé est lancé : entre 1 et %d, obtenu %d" % [plafond, gagnes])
		_egal(perso.level, 2, "Le personnage est bien monté au niveau 2")
		_verifier(perso.get_pv_max_totale() > avant, "Ses points de vie maximaux ont augmenté")

	# ⚠️⚠️ ON REND TOUT : le fichier d'options du joueur, et la valeur de départ du projet.
	Options.set_pv_max_a_la_montee(GameConstants.PV_MAX_A_LA_MONTEE)
	Options.chemin = chemin_du_joueur

	_fin("Les PV gagnés à la montée suivent le réglage PV_MAX_A_LA_MONTEE")


## ==============================================================================
## 2. LE SYSTÈME DE RÈGLES
## ==============================================================================

func test_systeme_de_regles() -> void:
	_debut("Le système de règles de la partie est fixe, et tout le monde le suit")

	var systeme := GameConstants.SYSTEME_DE_REGLES
	print("  système de la partie : ", GameConstants.get_nom_systeme(systeme))

	# 1. Le nom court, et le VRAI système de règles qui va avec.
	var nom := GameConstants.get_nom_systeme(systeme)
	_verifier(nom in ["d20", "d100"], "Le système a un nom court lisible (%s)" % nom)
	var regles := ReglesCombat.pour_systeme(systeme)
	_verifier(regles != null, "Le système de la partie se construit")
	_verifier(
		(regles is ReglesD100) == (systeme == GameConstants.SystemeRegles.D100),
		"Le bon système de règles est instancié pour %s" % nom
	)

	# 2. Aucune définition ne se trompe de système : chaque classe annonce le sien, et c'est la règle
	# des deux systèmes qui ne se mélangent jamais dans une partie.
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		# ⚠️ Le catalogue contient MAINTENANT les classes des deux systèmes (le moteur prépare le
		# d100) : ce qu'on vérifie, c'est qu'aucune ne se trompe de système et que chacune sait
		# juger un jet avec le sien.
		_verifier(
			def_classe.systeme in [GameConstants.SystemeRegles.D20, GameConstants.SystemeRegles.D100],
			"%s appartient à un système connu" % def_classe.nom
		)
		var systeme_de_classe := ReglesCombat.pour_systeme(def_classe.systeme)
		var cobaye := _perso(def_classe.id, GameConstants.Races.HUMAIN, "Cobaye")
		_verifier(
			systeme_de_classe.resoudre_competence(cobaye, "perception", 5).valide,
			"%s : son système ne sait pas juger un jet" % def_classe.nom
		)

	# 3. Et l'équipe, comme un donjon lancé seul, suit la configuration du jeu.
	GameState.reinitialiser_partie()
	_egal(GameState.get_systeme_de_regles(), systeme, "Sans équipe, la partie joue son système")
	var equipe := GameState.creer_equipe("Les Témoins")
	GameState.ajouter_membre(equipe, _perso(GameConstants.Classes.VOLEUR, GameConstants.Races.HUMAIN, "Filou"))
	GameState.definir_equipe_active(equipe)
	_egal(GameState.get_systeme_de_regles(), systeme, "Avec une équipe aussi : une partie, un système")
	_verifier(
		(GameState.get_regles() is ReglesD100) == (systeme == GameConstants.SystemeRegles.D100),
		"GameState.get_regles() rend le système de la partie"
	)

	_fin("Le système de règles de la partie est fixe, et tout le monde le suit")


## ==============================================================================
## 3. LA CONSTITUTION SUIT LES PV, À TOUT NIVEAU
## ==============================================================================

## ⭐⭐⭐ LE BUG QUE CE TEST FERME (règle de l'auteur, 9 déc. 2026) : « On calcule les pv de la mauvaise
## façon, à chaque niveau on fait max = max + jet de dés + modificateur de constitution. C'est presque ça
## sauf qu'il nous faut calculer uniquement le total des dés pour la BASE des pv max. Ensuite viennent
## s'ajouter niveau * modificateur de constitution — un changement de constitution doit se refléter sur
## les pv quel que soit le niveau ! »
##
## ⚠️⚠️ LE TEST FAIT VARIER LA CONSTITUTION APRÈS COUP, et pas à la création : c'est là que l'ancien calcul
## se trompait, et c'est la seule façon de le voir — toutes les suites voisines créent des personnages à
## Constitution 10, donc à modificateur NUL, où le bug est invisible.
func test_la_constitution_suit_les_pv() -> void:
	_debut("Un changement de Constitution déplace les PV, quel que soit le niveau")

	var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN, "Robuste")
	var def := perso.get_definition_classe()
	_verifier(
		def != null and def.pv_bonus_constitution,
		"Le test a un sujet : %s accorde la Constitution aux PV" % (def.nom if def != null else "?")
	)

	# ⭐⭐⭐ LA RÈGLE, ÉCRITE COMME L'AUTEUR LA DIT : les dés d'abord (la base), puis « niveau × mod ». La
	# base et le modificateur se LISENT à la règle — aucun chiffre n'est recopié dans ce test.
	_egal(
		perso.get_pv_de_constitution(), perso.level * perso.get_modificateur("constitution"),
		"La part de Constitution vaut « niveau × modificateur » (%d niveau)" % perso.level
	)
	_egal(
		perso.get_pv_max_totale(),
		perso.pv_max + perso.get_pv_de_constitution(),
		"…et le total vaut la base des dés PLUS cette part"
	)

	# ⭐⭐⭐ ON MONTE DE NIVEAU, PUIS ON CHANGE LA CONSTITUTION : les deux niveaux doivent suivre.
	while perso.level < 3:
		perso.augmenter_niveau()
	_egal(perso.level, 3, "Le personnage est monté au niveau 3")

	var avant := perso.get_pv_max_totale()
	var mod_avant := perso.get_modificateur("constitution")
	perso.constitution += 4
	var gain_module := perso.get_modificateur("constitution") - mod_avant
	_verifier(gain_module > 0, "La Constitution a bien gagné un modificateur (+%d)" % gain_module)

	_egal(
		perso.get_pv_max_totale(), avant + perso.level * gain_module,
		"Changer de Constitution déplace les PV de TOUT le personnage (%d niveaux × %d)" % [
			perso.level, gain_module
		]
	)

	# ⭐ Et dans l'autre sens : une Constitution qui baisse retire exactement ce qu'elle donnait.
	perso.constitution -= 4
	_egal(perso.get_pv_max_totale(), avant, "…et la retirer les ramène exactement où ils étaient")

	# ⭐⭐⭐ ET LE CHAMP, LUI, N'A PAS BOUGÉ : c'est la BASE, pas le total. C'est ce qui garantit que la
	# Constitution ne s'y est pas recuite à chaque niveau — le bug d'origine, très exactement.
	_egal(
		perso.pv_max, perso.get_pv_max_totale() - perso.get_pv_de_constitution(),
		"Le champ `pv_max` ne porte que la base des dés"
	)

	# ⭐⭐⭐ ET LES CLASSES QUI N'ACCORDENT PAS LA CONSTITUTION N'EN REÇOIVENT RIEN : c'est ainsi que le
	# « Cela concerne UNIQUEMENT le d20 ! » de l'auteur tient — le classeur du d100 donne ses PV d'un bloc
	# et ne pose pas ce drapeau. Le test balaie donc le CATALOGUE au lieu de nommer un système.
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		if def_classe.pv_bonus_constitution:
			continue
		var sans := _perso(def_classe.id, GameConstants.Races.HUMAIN, "Sans")
		sans.constitution = 20
		_egal(
			sans.get_pv_de_constitution(), 0,
			"%s (système %s) ne reçoit rien de la Constitution" % [
				def_classe.nom, GameConstants.get_nom_systeme(def_classe.systeme)
			]
		)

	_fin("Un changement de Constitution déplace les PV, quel que soit le niveau")
