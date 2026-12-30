extends Node

## LA CRÉATION DES CARACTÉRISTIQUES.
##
## Trois modes, choisis par un drapeau de RÈGLES (GameConstants.METHODE_CARACTERISTIQUES) :
##   AUCUNE      → base fixe + les modificateurs de la classe : c'est le d100, où l'on ne
##                 distribue rien, on choisit une classe et elle dessine le profil ;
##   REPARTITION → base + une réserve de points à répartir : le d20 / Wizardry ;
##   TIRAGE      → un lancer de GameConstants.JET_CARACTERISTIQUES par caractéristique.
##
## ⚠️ Ce fichier vérifie aussi les NOTATIONS DE DÉS (Engine/utils_dices.gd) : « 4d6h3 » (garder
## les trois meilleurs) et « 1d10e » (explosif) étaient cassés par un décalage d'arguments
## dans random_roll() — « 4d6h3 » rendait toujours 0.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ (11 déc. 2026), et ce n'est pas un confort : depuis que la MÉTHODE
## et la PUISSANCE de création sont des réglages du JOUEUR (voir Engine/jeu/options.gd), elles passent AVANT
## ce que la configuration du jeu annonce. Sans cette ligne, ce fichier échouerait dès que l'auteur a choisi
## un tirage ou une puissance dans son menu — le piège qui a déjà fait tomber quatorze suites avec le mode
## de sauvegarde. Le chemin est à part : aucun autre fichier de test n'y écrit.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_creation.cfg"


func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
	# ⚠️ CE FICHIER ÉPROUVE AUSSI LES CLASSES DU d100 : sans repli fabriqué par le code, leurs ressources
	# doivent être lues — on déclare donc les dossiers de tout le projet pour les tests.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	Options.chemin = Options.CHEMIN_DEFAUT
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


## Tire n fois une formule et renvoie { "min", "max", "moyenne" } — de quoi vérifier une
## notation de dés sans dépendre d'une graine précise.
func _echantillon(formule: String, n: int = 400) -> Dictionary:
	var mini_v: int = 999999
	var maxi_v: int = -999999
	var somme: int = 0
	for i in n:
		var valeur: int = DiceUtils.get_value(formule)
		mini_v = mini(mini_v, valeur)
		maxi_v = maxi(maxi_v, valeur)
		somme += valeur
	return { "min": mini_v, "max": maxi_v, "moyenne": float(somme) / float(n) }


## Toutes les caractéristiques à une même valeur, pour interroger les modificateurs.
func _stats(valeur: int) -> Dictionary:
	var tableau := {}
	for cle in CreationPersonnage.get_stats_cles():
		tableau[cle] = valeur
	return tableau


## ==============================================================================
## 1. LES NOTATIONS DE DÉS
## ==============================================================================

func test_les_notations_de_des() -> void:
	_debut("Les notations de dés de DiceUtils (4d6h3, 1d10e, 4d6l3)")

	# « 4d6h3 » : quatre dés à six faces dont on garde les trois meilleurs → de 3 à 18, et une
	# moyenne nettement au-dessus de 2d6 (7) puisqu'on écarte le plus mauvais dé.
	var garde := _echantillon("4d6h3")
	_verifier(int(garde.min) >= 3, "4d6h3 ne peut pas descendre sous 3 (obtenu %d)" % garde.min)
	_verifier(int(garde.max) <= 18, "4d6h3 ne peut pas dépasser 18 (obtenu %d)" % garde.max)
	_verifier(int(garde.max) >= 15, "4d6h3 doit approcher 18 (obtenu %d)" % garde.max)
	_verifier(float(garde.moyenne) > 10.0, "4d6h3 garde bien les meilleurs (moyenne %.2f)" % garde.moyenne)

	# « 4d6l3 » : les trois MOINS bons → même bornes, mais une moyenne basse. C'est le pendant
	# du h, et il prouve que les deux notations prennent bien des directions opposées.
	var rebut := _echantillon("4d6l3")
	_verifier(int(rebut.min) >= 3, "4d6l3 ne peut pas descendre sous 3 (obtenu %d)" % rebut.min)
	_verifier(int(rebut.max) <= 18, "4d6l3 ne peut pas dépasser 18 (obtenu %d)" % rebut.max)
	_verifier(float(rebut.moyenne) < 10.0, "4d6l3 garde les moins bons (moyenne %.2f)" % rebut.moyenne)

	# « 1d10e » : explosif — on relance à chaque 10, donc on peut dépasser 10.
	var explosif := _echantillon("1d10e")
	_egal(explosif.min, 1, "1d10e donne au moins 1")
	_verifier(int(explosif.max) > 10, "1d10e explose au-delà de 10 (obtenu %d)" % explosif.max)
	_verifier(float(explosif.moyenne) > 5.5, "1d10e vaut un peu plus qu'un d10 (moyenne %.2f)" % explosif.moyenne)

	# Les notations simples n'ont pas bougé
	var modificateur := _echantillon("1d6+2", 200)
	_egal(modificateur.min, 3, "1d6+2 commence à 3")
	_egal(modificateur.max, 8, "1d6+2 finit à 8")

	_fin("Les notations de dés de DiceUtils (4d6h3, 1d10e, 4d6l3)")


## ==============================================================================
## 2. LES TROIS MODES
## ==============================================================================

func test_les_trois_modes() -> void:
	_debut("Les trois méthodes de création donnent la forme attendue")

	var cles := CreationPersonnage.get_stats_cles()
	var config := ConfigurationPartie.get_active()
	# AUCUNE : la base de SON SYSTÈME partout (10 en d20, 7 en d100 — ce n'est pas la même), aucun
	# point. La classe fera le reste.
	var base_aucune := GameConstants.get_base_sans_repartition(GameState.systeme_de_regles)
	var aucun := CreationPersonnage._stats_de_base()
	_egal(int(aucun.points), 0, "Aucune répartition : aucun point")
	for cle in cles:
		_egal(
			int(aucun.stats[cle]), base_aucune,
			"Base de %d pour %s" % [base_aucune, cle]
		)
		_egal(int(aucun.base[cle]), int(aucun.stats[cle]), "Sans point, base et valeur sont identiques")

	# TIRAGE : un dé par caractéristique, dans [1, le plafond de la création] — le plafond n'existe
	# qu'en d20, et c'est le modificateur de la race qui porte ensuite la valeur au-delà.
	var plafond := CreationPersonnage.get_plafond()
	var tirage := CreationPersonnage._rouler_tirage()
	_egal(int(tirage.points), 0, "Un tirage ne laisse aucun point à répartir")
	for cle in cles:
		var valeur: int = int(tirage.stats[cle])
		_verifier(
			valeur >= 1 and (plafond <= 0 or valeur <= plafond),
			"%s tiré dans les bornes (obtenu %d)" % [cle, valeur]
		)

	# REPARTITION : la base du SYSTÈME, plus la réserve de points de la PARTIE. ⚠️ La réserve est lue
	# par DiceUtils : on fige donc un NOMBRE pour comparer exactement — une formule (« 1d10e+4 ») la
	# ferait TIRER deux fois, et les deux valeurs différeraient.
	var base_attendue := GameConstants.get_base_de_repartition(GameState.systeme_de_regles)
	var jet_avant := config.jet_caracteristiques
	config.jet_caracteristiques = "27"
	var repartition := CreationPersonnage.rouler_repartition()
	for cle in cles:
		_egal(int(repartition.base[cle]), base_attendue, "Base de répartition pour %s" % cle)
	_egal(
		int(repartition.points), 27,
		"Les points sont ceux que la configuration annonce, et personne d'autre"
	)
	config.jet_caracteristiques = jet_avant

	_fin("Les trois méthodes de création donnent la forme attendue")


func test_la_methode_de_la_partie() -> void:
	_debut("La partie suit sa méthode de création, et c'est SA configuration qui la donne")

	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	var jet_avant := config.jet_caracteristiques

	# ⭐ LA MÉTHODE VIENT DE LA CONFIGURATION, plus d'une constante du moteur : on la change, et la
	# création suit — les trois modes, l'un après l'autre. La réserve est ici un NOMBRE FIXE, pour que
	# la comparaison soit exacte : une formule la ferait TIRER à chaque appel (voir plus bas).
	config.jet_caracteristiques = "27"
	for methode in [
		GameConstants.MethodeCaracteristiques.REPARTITION,
		GameConstants.MethodeCaracteristiques.TIRAGE,
		GameConstants.MethodeCaracteristiques.AUCUNE
	]:
		config.methode_caracteristiques = methode
		_egal(CreationPersonnage.get_methode(), methode, "La création lit la configuration")
		_verifier(
			not GameConstants.get_nom_methode_caracteristiques(methode).is_empty(),
			"…et la méthode porte un nom : %s" % GameConstants.get_nom_methode_caracteristiques(methode)
		)
		var tirage := CreationPersonnage.rouler_caracteristiques()
		match methode:
			GameConstants.MethodeCaracteristiques.REPARTITION:
				_verifier(int(tirage.points) > 0, "La répartition donne des points")
			GameConstants.MethodeCaracteristiques.TIRAGE:
				_egal(int(tirage.points), 0, "Un tirage ne donne aucun point")
			_:
				_egal(int(tirage.points), 0, "Sans répartition, aucun point")

	# ⭐ LE JET AUSSI, et c'est la MÊME CHAÎNE : des points en répartition, une formule en tirage.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	config.jet_caracteristiques = "31"
	_egal(CreationPersonnage.get_points_de_repartition(), 31, "Les points sont lus dans la configuration")
	_egal(int(CreationPersonnage.rouler_repartition().points), 31, "…et la répartition les donne")

	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.TIRAGE
	config.jet_caracteristiques = "2d6"
	var deux_des := CreationPersonnage._rouler_tirage()
	for cle in CreationPersonnage.get_stats_cles():
		var valeur := int(deux_des.stats[cle])
		_verifier(valeur >= 2 and valeur <= 12, "Un 2d6 tient entre 2 et 12 (%s : %d)" % [cle, valeur])

	# ⭐⭐⭐ LA MÊME CHAÎNE SE LIT DANS LES DEUX SENS, et c'est DiceUtils qui lit : un nombre est une
	# formule sans dé, une formule est légitime dans les deux modes. Ce qui change n'est pas la
	# chaîne écrite, c'est ce qu'on en FAIT — une RÉSERVE qu'on répartit, ou une valeur qui REMPLACE
	# la caractéristique. Une formule dans le champ de la réserve est donc TIRÉE, jamais rejetée.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	config.jet_caracteristiques = "2d6"
	var reserves := {}
	for _i in range(15):
		var tiree := CreationPersonnage.get_points_de_repartition()
		reserves[tiree] = true
		_verifier(tiree >= 2 and tiree <= 12, "La réserve tient dans les bornes du 2d6 (%d)" % tiree)
	_verifier(
		reserves.size() > 1,
		"Une formule en répartition donne une réserve TIRÉE (obtenu : %s)" % [reserves.keys()]
	)

	# ⚠️⚠️ LE PIÈGE QUI A VRAIMENT FRAPPÉ : `int()` sur un texte n'est PAS un test de validité —
	# Godot COLLE les chiffres qu'il rencontre, si bien que int(« 1d10e+4 ») vaut 1104. L'écran de
	# création a affiché « 1104 points à répartir » tant que cette lecture passait par un int() nu ;
	# celle qui passe par DiceUtils, elle, lit la formule.
	config.jet_caracteristiques = "1d10e+4"
	var avec_formule := CreationPersonnage.get_points_de_repartition()
	_verifier(
		avec_formule >= 5 and avec_formule < 200,
		"« 1d10e+4 » donne une réserve plausible (%d), jamais 1104" % avec_formule
	)
	_egal(int("1d10e+4"), 1104, "…et le piège est bien là : un int() NU sur ce texte vaut 1104")

	# ⭐⭐ LE TIRAGE LANCE LA FORMULE **UNE FOIS PAR CARACTÉRISTIQUE** : c'est la seule différence avec
	# la répartition, et sans elle les six caractéristiques porteraient le MÊME nombre (un bug qui ne
	# se voit pas sur un nombre fixe, où l'égalité est normale — c'est la nature d'un nombre, pas un
	# lancer unique). On le mesure donc sur un dé qui varie.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.TIRAGE
	config.jet_caracteristiques = "1d20"
	var distincts := 0
	var identiques := 0
	for _essai in range(20):
		var t := CreationPersonnage._rouler_tirage()
		var valeurs: Array[int] = []
		for cle in CreationPersonnage.get_stats_cles():
			valeurs.append(int(t.stats[cle]))
		_verifier(
			valeurs.min() >= 1 and valeurs.max() <= 20,
			"Un 1d20 par caractéristique tient dans ses bornes (%s)" % [valeurs]
		)
		if valeurs.min() == valeurs.max():
			identiques += 1
		else:
			distincts += 1
	_verifier(
		identiques == 0,
		"Chaque caractéristique a SON lancer : %d tirages distincts, %d uniformes sur 20" % [
			distincts, identiques
		]
	)

	# Un NOMBRE en mode TIRAGE, à l'inverse, donne la même valeur partout : c'est encore une formule.
	config.jet_caracteristiques = "12"
	var fixe := CreationPersonnage._rouler_tirage()
	for cle in CreationPersonnage.get_stats_cles():
		_egal(int(fixe.stats[cle]), 12, "Un 12 sec en tirage donne 12 partout (%s)" % cle)

	# Vide = « je ne dis rien » : le défaut de la MÉTHODE répond — ici une réserve TIRÉE (le défaut de
	# l'auteur est « 1d10e+4 »), donc on vérifie qu'elle est plausible, jamais 1104.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	config.jet_caracteristiques = ""
	var par_defaut := CreationPersonnage.get_points_de_repartition()
	_verifier(
		par_defaut >= 5,
		"Un jet vide prend le défaut de sa méthode (%d points)" % par_defaut
	)

	config.methode_caracteristiques = methode_avant
	config.jet_caracteristiques = jet_avant
	_fin("La partie suit sa méthode de création, et c'est SA configuration qui la donne")


## ==============================================================================
## 3. LE PROFIL DE CLASSE (le d100)
## ==============================================================================

func test_le_profil_de_classe() -> void:
	_debut("Les classes du d100 portent un profil de départ")

	var chaz := DefinitionsPersonnage.get_classe(GameConstants.Classes.CHAZ)
	var guerrier := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)

	_verifier(not chaz.modificateurs_stats.is_empty(), "Chaz impose un profil")
	_egal(guerrier.modificateurs_stats, {}, "Une classe du d20 n'impose aucun profil")
	# ⚠️ RELATIF À LA BASE : le profil d'une classe du d100 est « colonne B- du classeur − base ».
	# On vérifie donc la seule chose qui doit rester vraie — `base + profil = la feuille ».
	var base_d100 := GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100)
	_egal(base_d100 + chaz.get_modificateur("force"), 9, "Chaz part à 9 en force")
	_egal(base_d100 + chaz.get_modificateur("mental"), 6, "…et à 6 en mental")
	_egal(guerrier.get_modificateur("force"), 0, "Le guerrier ne touche à rien")

	# Chaque clé d'un profil est une VRAIE caractéristique du moteur (et rien d'autre) : les
	# valeurs, elles, sont celles du classeur et ne sont pas bornées (voir le test suivant).
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		for cle in def_classe.modificateurs_stats:
			_verifier(
				cle in GameConstants.CARACTERISTIQUES,
				"%s : « %s » n'est pas une caractéristique du moteur" % [def_classe.nom, cle]
			)

	# La mise en forme pour l'interface : elle doit porter le profil TEL QU'IL EST (le signe et la
	# valeur viennent de la classe, jamais d'un « -1 » recopié ici).
	var texte := CreationPersonnage.get_texte_modificateurs_classe(GameConstants.Classes.CHAZ)
	_verifier(
		texte.contains("Force") and texte.contains(
			GameConstants.formater_modificateur(chaz.get_modificateur("force"))
		),
		"Le profil s'affiche : %s" % texte
	)
	_egal(
		CreationPersonnage.get_texte_modificateurs_classe(GameConstants.Classes.GUERRIER), "",
		"Une classe du d20 n'affiche aucun profil"
	)

	_fin("Les classes du d100 portent un profil de départ")


## Le classeur d'origine est LA référence : le profil d'une classe doit rendre exactement les
## valeurs de son héros au niveau 1 (`Docs/VBA/party_data.tsv`, colonnes For Con Dex Agi Int Men).
func test_les_profils_suivent_le_classeur() -> void:
	_debut("Les profils de classe rendent les valeurs du classeur")

	var chemin := "res://Docs/VBA/party_data.tsv"
	if not FileAccess.file_exists(chemin):
		print("  (feuille absente : vérification sautée)")
		_fin("Les profils de classe rendent les valeurs du classeur")
		return

	var cles := ["force", "constitution", "dexterite", "agilite", "intelligence", "mental"]
	var ids: Array[GameConstants.Classes] = [
		GameConstants.Classes.CHAZ, GameConstants.Classes.ALYS, GameConstants.Classes.RIKA,
		GameConstants.Classes.GRYZ, GameConstants.Classes.RUNE, GameConstants.Classes.RAJA,
		GameConstants.Classes.HAHN, GameConstants.Classes.KYRA, GameConstants.Classes.WREN,
		GameConstants.Classes.DEMI
	]

	var lignes := FileAccess.get_file_as_string(chemin).split("\n")
	# ⚠️ LES COLONNES DE BASE, « B-For » et compagnie. La feuille publie DEUX séries par
	# caractéristique : « Int » est un TOTAL, objet équipé compris, et « E-Int » dit ce que l'objet y
	# met — le 12 de Rune doit 1 à sa canne en bois. Un profil de classe dit ce que le personnage a
	# SANS RIEN : c'est la colonne B- qu'il doit rendre. Lire la simple ferait entrer le bonus de la
	# canne dans la base du personnage, et la fiche (qui ajoute l'équipement de son côté) le
	# compterait une seconde fois.
	var entete := lignes[0].split("\t")
	var colonnes: Array[int] = []
	for nom_colonne in ["B-For", "B-Con", "B-Dex", "B-Agi", "B-Int", "B-Men"]:
		colonnes.append(entete.find(nom_colonne))
	_verifier(
		not colonnes.has(-1),
		"La feuille porte ses six colonnes de BASE (B-For … B-Men)"
	)

	var heros: Array = []
	for i in range(1, lignes.size()):
		var c := lignes[i].split("\t")
		if c.size() >= entete.size() and not c[0].strip_edges().is_empty() and c[0] != "Blank":
			heros.append(c)

	_egal(heros.size(), ids.size(), "Le classeur liste bien les dix héros")
	# ⭐ La base du profil est celle du système (7 dans un jeu du d100) : chaque écart du .tres doit
	# ramener à la valeur de la feuille, `base + profil`.
	var base_d100 := GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100)
	for i in range(mini(ids.size(), heros.size())):
		var heros_ligne: PackedStringArray = heros[i]
		var def_classe := DefinitionsPersonnage.get_classe(ids[i])
		for j in range(cles.size()):
			var attendue: int = int(heros_ligne[colonnes[j]])
			var obtenue: int = base_d100 + def_classe.get_modificateur(cles[j])
			_egal(obtenue, attendue, "%s : %s au niveau 1" % [heros_ligne[0], cles[j]])

	# Le cas qui a dicté la règle : Gryz a 5 en Agilité dans la feuille, il y commence.
	var gryz := DefinitionsPersonnage.get_classe(GameConstants.Classes.GRYZ)
	_egal(
		base_d100 + gryz.get_modificateur("agilite"), 5,
		"Gryz commence bien à 5 en agilité"
	)

	_fin("Les profils de classe rendent les valeurs du classeur")


## Les PV et les TP de niveau 1 viennent de la MÊME feuille (colonnes HP et TP).
func test_le_depart_des_classes_du_d100() -> void:
	_debut("PV et TP de niveau 1 : ceux du classeur")

	var ids: Array[GameConstants.Classes] = [
		GameConstants.Classes.CHAZ, GameConstants.Classes.ALYS, GameConstants.Classes.RIKA,
		GameConstants.Classes.GRYZ, GameConstants.Classes.RUNE, GameConstants.Classes.RAJA,
		GameConstants.Classes.HAHN, GameConstants.Classes.KYRA, GameConstants.Classes.WREN,
		GameConstants.Classes.DEMI
	]

	var chemin := "res://Docs/VBA/party_data.tsv"
	if FileAccess.file_exists(chemin):
		var lignes := FileAccess.get_file_as_string(chemin).split("\n")
		var heros: Array = []
		for i in range(1, lignes.size()):
			var c := lignes[i].split("\t")
			if c.size() >= 17 and not c[0].strip_edges().is_empty() and c[0] != "Blank":
				heros.append(c)
		_egal(heros.size(), ids.size(), "Le classeur liste les dix héros")
		for i in range(mini(ids.size(), heros.size())):
			var heros_ligne: PackedStringArray = heros[i]
			var def_classe := DefinitionsPersonnage.get_classe(ids[i])
			_egal(def_classe.pv_depart, int(heros_ligne[13]), "%s : PV de niveau 1" % heros_ligne[0])
			_egal(def_classe.tp_depart, int(heros_ligne[14]), "%s : TP de niveau 1" % heros_ligne[0])

	# Sur la fiche : une valeur fixe passe avant le dé de vie et la table de mana
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = GameConstants.Classes.CHAZ
	perso.appliquer_definition_classe()
	_egal(perso.pv_max, 25, "La fiche de Chaz démarre à 25 PV")
	_egal(perso.pv_actuels, 25, "…et pleine")
	_egal(perso.mp_max, 10, "Les TP de départ sont posés")
	_egal(perso.mp_actuels, 10, "…et pleins")

	# La montée de niveau repart de ce départ
	var pv_depart := perso.pv_max
	perso.augmenter_niveau()
	_verifier(perso.pv_max > pv_depart, "La montée de niveau ajoute ses dés aux PV de départ")

	# L'androïde : beaucoup de PV, aucun TP (Mag 0 / Mdf 0 dans la feuille)
	var wren := FicheEntite.new()
	wren.nom = "Wren"
	wren.classe = GameConstants.Classes.WREN
	wren.appliquer_definition_classe()
	_egal(wren.pv_max, 42, "Wren démarre à 42 PV")
	_egal(wren.mp_max, 0, "…et sans TP")

	# Une classe du d20 ne fixe rien : les règles normales décident
	var guerrier := DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER)
	_egal(guerrier.pv_depart, 0, "Une classe du d20 ne fixe pas ses PV de départ")
	_egal(guerrier.tp_depart, 0, "…ni ses TP")

	_fin("PV et TP de niveau 1 : ceux du classeur")


func test_les_stats_finales_avec_la_classe() -> void:
	_debut("Les caractéristiques finales réunissent la base, la race et la classe")

	# ⚠️ Ce test décrit un héros du d100 : le profil de Chaz touche l'Agilité et le Mental, qui
	# n'existent PAS dans la liste du d20 — sans le dire, ces deux lignes ne seraient même pas
	# calculées, et l'assertion plus bas lirait la base de repli. On pose le système, on le rend.
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var base_d100 := GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100)
	var base := _stats(base_d100)
	var sans_classe := CreationPersonnage.get_stats_finales(base, GameConstants.Races.HUMAIN)
	var avec_classe := CreationPersonnage.get_stats_finales(
		base, GameConstants.Races.HUMAIN, GameConstants.Classes.CHAZ
	)

	# ⚠️ get_stats_finales() ne parcourt que les caractéristiques DU SYSTÈME DE LA PARTIE : le
	# profil de Chaz touche aussi l'agilité et le mental, qui n'existent pas dans un jeu d20.
	# Les vérifications ci-dessous portent donc sur la Force et l'Intelligence, que les deux
	# systèmes partagent.
	var chaz := DefinitionsPersonnage.get_classe(GameConstants.Classes.CHAZ)
	var humain := DefinitionsPersonnage.get_race(GameConstants.Races.HUMAIN)
	for cle in CreationPersonnage.get_stats_cles():
		var attendue: int = base_d100 \
			+ humain.get_modificateur(cle) + chaz.get_modificateur(cle)
		_egal(int(avec_classe[cle]), attendue, "%s : base + race + classe" % cle)

	_egal(int(sans_classe.force), base_d100, "Sans classe, la force reste la base")
	_egal(int(avec_classe.force), 9, "La force de Chaz est celle du classeur (9)")
	_egal(int(avec_classe.intelligence), 6, "…et son intelligence (6)")
	_egal(int(avec_classe.mental), 6, "…et son mental (6)")
	_egal(avec_classe.size(), sans_classe.size(), "Les deux listes portent les mêmes caractéristiques")

	GameState.systeme_de_regles = systeme_avant
	_fin("Les caractéristiques finales réunissent la base, la race et la classe")


func test_la_classe_ecrit_sur_la_fiche() -> void:
	_debut("À la création, la classe écrit son profil sur la fiche")

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.race = GameConstants.Races.HUMAIN
	perso.classe = GameConstants.Classes.CHAZ
	# ⚠️ On part de la base de SON système, et des caractéristiques de SON système : le profil d'une
	# classe du d100 touche l'agilité et le mental, qui ne sont PAS dans la liste du d20 — une fiche
	# préparée avec les six du d20 les laisserait à leur valeur par défaut, et Chaz aurait 9 en
	# agilité au lieu de 6.
	var base_d100 := GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D100)
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.D100):
		perso.set(cle, base_d100)

	perso.appliquer_definition_classe()
	_egal(perso.get_stat_totale("force"), 9, "La fiche part à la force de Chaz (9)")
	_egal(perso.get_stat_totale("agilite"), 6, "…et à son agilité (6)")

	# Une classe du d20, elle, laisse la fiche telle quelle (la répartition a fait le travail).
	var temoin := FicheEntite.new()
	temoin.nom = "Témoin"
	temoin.classe = GameConstants.Classes.GUERRIER
	var base_d20 := GameConstants.get_base_sans_repartition(GameConstants.SystemeRegles.D20)
	for cle in CreationPersonnage.get_stats_cles():
		temoin.set(cle, base_d20)
	temoin.appliquer_definition_classe()
	_egal(
		temoin.get_stat_totale("force"), base_d20,
		"Une classe du d20 ne modifie aucune caractéristique"
	)

	_fin("À la création, la classe écrit son profil sur la fiche")


## ==============================================================================
## 6. LES TROIS SAUVEGARDES PARTENT DE LEUR CARACTÉRISTIQUE (d20)
## ==============================================================================
## ⚠️ La table `sauvegardes` d'une classe n'existe que pour la 3e et la 4e éditions : en 5e, une
## sauvegarde vaut le MODIFICATEUR de sa caractéristique, plus la maîtrise de la classe si elle la
## maîtrise (voir FicheEntite.get_terme_edition). La table étant vide en 5e, un héros gardait trois
## sauvegardes à 0 — soit un d20 nu, quelle que soit sa Constitution.

func test_les_sauvegardes_partent_de_la_caracteristique() -> void:
	_debut("En d20, une sauvegarde part de la MEILLEURE de ses deux caractéristiques, sa maîtrise en plus")
	var avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = GameConstants.Classes.VOLEUR
	perso.race = GameConstants.Races.HUMAIN
	perso.edition = GameConstants.EditionD20.EDITION_5
	# ⭐⭐⭐ LA RÈGLE (décision de l'auteur, 16 déc. 2026) : le CHAMP d'une sauvegarde ne porte QUE la
	# table de sa classe, et la MEILLEURE de ses deux caractéristiques s'ajoute au TOTAL — lue EN
	# DIRECT, comme la CA lit sa Dextérité (voir get_part_de_caracteristique_de_sauvegarde). C'est ce
	# qui fait qu'une ceinture de Constitution compte enfin dans la Vigueur. On donne exprès une Force
	# PLUS FORTE que la Constitution : c'est elle qui doit porter la Vigueur. Les valeurs attendues
	# sont LUES dans la table de la classe, jamais écrites en dur.
	perso.force = 18         # +4 — la meilleure pour la Vigueur
	perso.constitution = 16  # +3
	perso.intelligence = 9   # −1
	perso.dexterite = 14     # +2 — la meilleure pour les Réflexes
	perso.sagesse = 8        # −1
	perso.chance = 12        # +1 — la meilleure pour la Volonté
	perso.appliquer_definition_classe()
	var def_classe := perso.get_definition_classe()
	_verifier(def_classe != null, "La classe du d20 a bien sa définition")
	perso.constitution = 16  # +3
	perso.intelligence = 9   # −1
	perso.dexterite = 14     # +2 — la meilleure pour les Réflexes
	perso.sagesse = 8        # −1
	perso.chance = 12        # +1 — la meilleure pour la Volonté
	perso.appliquer_definition_classe()

	for sauvegarde in ["vigueur", "reflexe", "volonte"]:
		_egal(
			int(perso.get(sauvegarde)), def_classe.get_sauvegarde(sauvegarde, 1),
			"%s : le champ ne porte que la TABLE de la classe" % sauvegarde
		)

	# ⭐ Et le TOTAL ajoute la meilleure des deux caractéristiques, PUIS la maîtrise de la classe —
	# qui s'ajoute par-dessus et UNE SEULE FOIS : jamais la caractéristique deux fois, jamais la
	# maîtrise deux fois.
	for sauvegarde in ["vigueur", "reflexe", "volonte"]:
		var meilleur := -99
		for caracteristique in GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde):
			meilleur = maxi(meilleur, perso.get_modificateur(str(caracteristique)))
		var bonus := 0
		if perso.sauvegardes_maitrisees.has(sauvegarde):
			bonus = perso.get_bonus_edition()
		_egal(
			perso.get_stat_totale(sauvegarde), int(perso.get(sauvegarde)) + meilleur + bonus,
			"Le total de « %s » = sa table + la meilleure de ses deux caractéristiques + sa maîtrise" % sauvegarde
		)

	# ⭐⭐ ET LE MÉCANISME, qui est tout ce que la correction promet : une caractéristique qui monte
	# fait monter la sauvegarde, sans création ni rechargement (c'est une ceinture de Constitution,
	# un buff, une montée de niveau). La Force porte déjà la Vigueur et le restera : l'écart attendu
	# se LIT donc sur elle, et le test n'écrit aucun nombre d'avance.
	var total_avant := perso.get_stat_totale("vigueur")
	var mod_avant := perso.get_modificateur("force")
	perso.force += 8
	_egal(
		perso.get_stat_totale("vigueur"), total_avant + (perso.get_modificateur("force") - mod_avant),
		"Une Force qui monte fait monter la Vigueur EN DIRECT (l'écart %d)" % (perso.get_modificateur("force") - mod_avant)
	)

	# Et le d100 ne bouge pas d'un pouce : là, c'est la FEUILLE du classeur qui donne ses nombres
	# déjà faits (le modificateur ne s'y invite pas).
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var heros := FicheEntite.new()
	heros.nom = "Alys"
	heros.classe = GameConstants.Classes.ALYS
	heros.race = GameConstants.Races.HUMAIN
	heros.constitution = 16
	var def := heros.get_definition_classe()
	_verifier(def != null, "La classe du d100 a bien sa définition")
	if def != null:
		heros.appliquer_definition_classe()
		_egal(
			heros.vigueur, def.get_sauvegarde("vigueur", 1),
			"En d100, la Vigueur vient de la feuille telle quelle"
		)
		if def.get_sauvegarde("vigueur", 1) == 0:
			_egal(heros.vigueur, 0, "…et le modificateur de Constitution ne s'y ajoute pas")

	GameState.systeme_de_regles = avant
	_fin("En d20, une sauvegarde part de la MEILLEURE de ses deux caractéristiques, sa maîtrise en plus")


## ==============================================================================
## LA BASE D'UNE RÉPARTITION, LE PLAFOND, ET LA RACE SANS CARACTÉRISTIQUES
## ==============================================================================

func test_la_base_suit_le_systeme() -> void:
	_debut("La base d'une répartition suit le système : 8 en d20, 4 en d100")

	var systeme_avant := GameState.systeme_de_regles
	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION

	# ⭐ La base est une règle du SYSTÈME (GameConstants.BASES_DE_REPARTITION) : le classeur du d100
	# donne des profils de classe plus généreux, sa base est donc plus basse.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(CreationPersonnage.get_base(), 8, "Le d20 part de 8")
	_egal(int(CreationPersonnage.rouler_repartition().base.get("force", 0)), 8, "…la répartition aussi")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_egal(CreationPersonnage.get_base(), 4, "Le d100 part de 4")
	_egal(int(CreationPersonnage.rouler_repartition().base.get("force", 0)), 4, "…la répartition aussi")

	# Le mode AUCUNE a SA base, par système : c'est elle dont part le profil d'une classe du d100, et
	# c'est pour ça qu'elle vaut 7 et non 10 (voir GameConstants.BASES_SANS_REPARTITION). En d20 elle
	# vaut 10, même si ce mode n'y sert jamais.
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.AUCUNE
	_egal(CreationPersonnage.get_base(), 7, "Sans répartition, le d100 part de 7")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(CreationPersonnage.get_base(), 10, "…et le d20 part de 10")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_egal(
		CreationPersonnage.get_base(),
		GameConstants.get_base_sans_repartition(GameState.systeme_de_regles),
		"…soit la base de son système, et rien d'autre"
	)

	config.methode_caracteristiques = methode_avant
	GameState.systeme_de_regles = systeme_avant
	_fin("La base d'une répartition suit le système : 8 en d20, 4 en d100")


func test_le_plafond_et_la_race_sans_caracteristiques() -> void:
	_debut("Le plafond vaut 18 + le modificateur de la race, et une race peut n'avoir aucune caractéristique")

	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# On EMPRUNTE une vraie race du catalogue et on lui rend tout à la fin : le catalogue du projet
	# n'est jamais modifié durablement.
	var race := DefinitionsPersonnage.get_race(GameConstants.Races.NAIN)
	_verifier(race != null, "La race empruntée existe")
	if race == null:
		GameState.systeme_de_regles = systeme_avant
		_fin("Le plafond vaut 18 + le modificateur de la race, et une race peut n'avoir aucune caractéristique")
		return
	var mods_avant := race.modificateurs.duplicate()
	var sans_avant := race.sans_caracteristiques.duplicate()

	# ⭐ LE PLAFOND : le dé (ou la répartition) ne dépasse pas 18, et c'est le MODIFICATEUR DE LA RACE
	# qui porte la caractéristique au-delà — la règle se lit « 18 + modificateur de la race ».
	race.modificateurs = { "force": 2 }
	_egal(
		int(CreationPersonnage.get_stats_finales({ "force": 18 }, race.id).get("force", 0)), 20,
		"18 au dé, +2 de race : 20 au niveau 1"
	)

	# ⭐ ET UNE RACE PEUT N'AVOIR AUCUNE CARACTÉRISTIQUE (les cyborgs du d100 n'ont ni Int ni Men) :
	# 0, et RIEN ne la relève — ni la base d'une répartition, ni un dé, ni même son modificateur.
	race.sans_caracteristiques = ["force"]
	_egal(
		int(CreationPersonnage.get_stats_finales({ "force": 18 }, race.id).get("force", -1)), 0,
		"Une caractéristique absente vaut 0, même avec 18 au dé"
	)

	var fiche := FicheEntite.new()
	fiche.nom = "Sans-esprit"
	fiche.race = race.id
	fiche.force = 15
	fiche.appliquer_race()
	_egal(fiche.force, 0, "…et la fiche l'écrit à zéro, une fois pour toutes")

	race.modificateurs = mods_avant
	race.sans_caracteristiques = sans_avant
	GameState.systeme_de_regles = systeme_avant
	_fin("Le plafond vaut 18 + le modificateur de la race, et une race peut n'avoir aucune caractéristique")


func test_le_plafond_ne_vaut_qu_en_d20() -> void:
	_debut("Le plafond de 18 ne vaut qu'en d20, et seulement à la création")

	var systeme_avant := GameState.systeme_de_regles
	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	var jet_avant := config.jet_caracteristiques

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(
		CreationPersonnage.get_plafond(), CreationPersonnage.STAT_MAX,
		"En d20, la création s'arrête à 18"
	)

	# ⭐ EN d100 IL N'Y EN A AUCUN : son classeur monte jusqu'à 20, et c'est SA règle d'édition.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_egal(
		CreationPersonnage.get_plafond(), CreationPersonnage.AUCUN_PLAFOND,
		"En d100, aucun plafond"
	)
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.TIRAGE
	config.jet_caracteristiques = "1d100"
	var gros := CreationPersonnage._rouler_tirage()
	var depasse := false
	for cle in CreationPersonnage.get_stats_cles():
		if int(gros.stats[cle]) > CreationPersonnage.STAT_MAX:
			depasse = true
	_verifier(depasse, "Un 1d100 n'est pas rabattu à 18 dans un jeu du d100 : %s" % [gros.stats])

	# ⚠️ ET LA MONTÉE DE NIVEAU NE LIMITE RIEN : la fiche écrit `+=`, sans jamais borner (une
	# croissance peut donc pousser une caractéristique au-delà de 18, et c'est voulu).
	var heros := FicheEntite.new()
	heros.nom = "Vétéran"
	heros.force = 18
	heros._ajouter_stat_base("force", 3)
	_egal(heros.force, 21, "Une caractéristique dépasse 18 en montant de niveau")

	config.methode_caracteristiques = methode_avant
	config.jet_caracteristiques = jet_avant
	GameState.systeme_de_regles = systeme_avant
	_fin("Le plafond de 18 ne vaut qu'en d20, et seulement à la création")
