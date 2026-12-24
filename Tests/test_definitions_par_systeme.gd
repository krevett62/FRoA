extends Node

## LES DÉFINITIONS SONT TRIÉES PAR SYSTÈME.
##
## Une classe ou une race écrite pour le d100 n'a rien à faire dans une partie en d20 : ses
## caractéristiques et ses prérequis ne veulent pas dire la même chose. Le tri vit dans
## `DefinitionsPersonnage.get_classes_du_systeme()` / `get_races_du_systeme()`, et c'est le
## seul chemin que prennent les écrans (via CreationPersonnage.get_classes_jouables()).
##
## Ces tests posent trois invariants qui doivent tenir AVEC et SANS contenu d100 :
## - chaque définition dit à quel système elle appartient ;
## - chaque définition appartient à exactement UN système (la somme des deux listes = le tout) ;
## - ce qu'une définition demande (prérequis, modificateurs, classes ouvertes) parle le
##   vocabulaire de SON système — c'est ce qui évite la classe injouable.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️ LE DOSSIER DE LA PARTIE SE FERME POUR TOUT LE FICHIER : ces tests comptent le catalogue d'un
	# SYSTÈME entier, or la partie enregistrée nomme son dossier de classes et un seul dossier est
	# lu à la fois. Sans cette ligne on ne compte plus que ses quatre classes, et deux tests
	# tombent (« Les deux catalogues réunis font bien toutes les classes PROPOSÉES »).
	# ⚠️⚠️ MAIS ON DÉCLARE CEUX DU MOTEUR (16 déc. 2026) : il n'y a PLUS de repli — des dossiers vides veulent
	# désormais dire « aucune définition lue », et ces faces comptent justement le catalogue. Elles lisaient donc le
	# catalogue des dossiers du moteur, et il faut le DIRE au lieu de compter sur un repli qui n'existe plus.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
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


## ==============================================================================
## 1. CHAQUE DÉFINITION ANNONCE SON SYSTÈME
## ==============================================================================

func test_les_definitions_annoncent_leur_systeme() -> void:
	_debut("Chaque classe et chaque race dit à quel système elle appartient")

	var systeme := GameConstants.SYSTEME_DE_REGLES
	print("  système de la partie : ", GameConstants.get_nom_systeme(systeme))

	var classes := DefinitionsPersonnage.get_toutes_classes()
	var races := DefinitionsPersonnage.get_toutes_races()
	_verifier(not classes.is_empty(), "Le projet a au moins une classe")
	_verifier(not races.is_empty(), "…et au moins une race")

	# Le catalogue porte les DEUX systèmes (le moteur prépare le d100) : ce qui compte, c'est
	# qu'aucune définition ne se trompe, et que les listes proposées soient bien celles du jeu.
	# ⚠️⚠️ « CONNU » SE LIT DANS L'ÉNUMÉRÉ, IL NE SE LISTE PAS (24 déc. 2026) : cet essai n'acceptait que
	# le d20 et le d100, et il est tombé le jour où l'auteur a ouvert le TROISIÈME — le système SRPG, dont
	# les cinq classes (Cavalier, Infantry, Knight, Mercenary, Warrior) vivent dans `Classes/SRPG_FE`.
	# Ce qui doit être vrai, c'est qu'aucune définition n'annonce un système que le moteur ne connaît pas.
	var systemes_connus: Array = GameConstants.SystemeRegles.values()
	for def_classe in classes:
		_verifier(
			systemes_connus.has(def_classe.systeme),
			"%s annonce un système connu (%d)" % [def_classe.nom, def_classe.systeme]
		)
	for def_race in races:
		_verifier(
			systemes_connus.has(def_race.systeme),
			"%s aussi (%d)" % [def_race.nom, def_race.systeme]
		)
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme(systeme):
		_egal(def_classe.systeme, systeme, "%s est proposé par la partie en cours" % def_classe.nom)

	_fin("Chaque classe et chaque race dit à quel système elle appartient")


## ==============================================================================
## 2. LE TRI SÉPARE SANS RIEN PERDRE
## ==============================================================================

func test_le_tri_par_systeme() -> void:
	_debut("Le tri par système sépare les catalogues sans rien perdre")

	var d20 := GameConstants.SystemeRegles.D20
	var d100 := GameConstants.SystemeRegles.D100

	var classes_d20 := DefinitionsPersonnage.get_classes_du_systeme(d20)
	var classes_d100 := DefinitionsPersonnage.get_classes_du_systeme(d100)
	var races_d20 := DefinitionsPersonnage.get_races_du_systeme(d20)
	var races_d100 := DefinitionsPersonnage.get_races_du_systeme(d100)

	print("  classes : %d en d20, %d en d100" % [classes_d20.size(), classes_d100.size()])
	print("  races   : %d en d20, %d en d100" % [races_d20.size(), races_d100.size()])

	# Ce que rend une liste dit bien le système demandé (vrai même si la liste est vide)
	for def_classe in classes_d20:
		_egal(def_classe.systeme, d20, "La liste d20 ne contient que du d20 (%s)" % def_classe.nom)
	for def_classe in classes_d100:
		_egal(def_classe.systeme, d100, "La liste d100 ne contient que du d100 (%s)" % def_classe.nom)
	for def_race in races_d20:
		_egal(def_race.systeme, d20, "Côté races aussi (%s)" % def_race.nom)
	for def_race in races_d100:
		_egal(def_race.systeme, d100, "…dans les deux sens (%s)" % def_race.nom)

	# Chaque définition est dans UNE et une seule liste : rien ne se perd, rien ne se double
	# ⚠️ Sauf les classes RETIRÉES des listes (`disponible = false`) : les trois monstres du d20
	# existent pour que le bestiaire porte son édition, mais ne se proposent jamais au joueur.
	# ⚠️⚠️ ET LA PORTE DU DOSSIER EST MAINTENANT ACTIVE, PARCE QU'IL SE DÉCLARE (16 déc. 2026, décision de
	# l'auteur : la configuration nomme ses dossiers, et il n'y a plus de repli). ⭐ Un jeu qui nomme son dossier ne
	# propose QUE ce qu'il contient (voir get_classes_du_systeme) : la comparaison se fait donc entre les deux
	# catalogues réunis et ce que ces dossiers contiennent réellement — plus avec toutes les définitions que le code
	# sait fabriquer, dont personne ne veut plus.
	# ⚠️ SON SENS N'A PAS CHANGÉ : il s'agit toujours de vérifier que la séparation par système NE PERD RIEN.
	# ⚠️⚠️ LA SOMME SE FAIT SUR TOUS LES SYSTÈMES DE L'ÉNUMÉRÉ (24 déc. 2026) : l'essai additionnait le
	# d20 et le d100, et il tombait depuis l'ouverture du TROISIÈME (le SRPG) — cinq classes et une race
	# n'étaient comptées nulle part. Ce qui doit rester vrai : chaque définition proposée est dans UN
	# catalogue, et un seul.
	var ids_du_dossier: Array = DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier()
	var proposees := 0
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		if def_classe.disponible and ids_du_dossier.has(def_classe.id):
			proposees += 1
	var par_systeme := 0
	for systeme in GameConstants.SystemeRegles.values():
		par_systeme += DefinitionsPersonnage.get_classes_du_systeme(systeme).size()
	_egal(
		par_systeme, proposees,
		"Les catalogues réunis font bien toutes les classes PROPOSÉES (des dossiers déclarés)"
	)
	var ids_des_races: Array = DefinitionsPersonnage.les_ids_de_races_venus_du_dossier()
	var races_du_dossier := 0
	for def_race in DefinitionsPersonnage.get_toutes_races():
		if ids_des_races.has(def_race.id):
			races_du_dossier += 1
	var races_par_systeme := 0
	for systeme in GameConstants.SystemeRegles.values():
		races_par_systeme += DefinitionsPersonnage.get_races_du_systeme(systeme).size()
	_egal(races_par_systeme, races_du_dossier, "Idem pour les races")

	# Le défaut du paramètre est le système de la partie
	_egal(
		DefinitionsPersonnage.get_classes_du_systeme().size(),
		DefinitionsPersonnage.get_classes_du_systeme(GameConstants.SYSTEME_DE_REGLES).size(),
		"Sans argument, le tri suit le système du jeu"
	)

	_fin("Le tri par système sépare les catalogues sans rien perdre")


## ==============================================================================
## 3. LES ÉCRANS NE VOIENT QUE LEUR SYSTÈME
## ==============================================================================

func test_les_listes_jouables() -> void:
	_debut("Les écrans de création ne proposent que les définitions du système du jeu")

	var du_jeu := DefinitionsPersonnage.get_classes_du_systeme()
	var ids_du_jeu := {}
	for def_classe in du_jeu:
		ids_du_jeu[def_classe.id] = true

	var jouables := CreationPersonnage.get_classes_jouables()
	_verifier(not jouables.is_empty(), "Il y a des classes à créer")
	for def_classe in jouables:
		_verifier(ids_du_jeu.has(def_classe.id), "%s est bien du système de la partie" % def_classe.nom)
		_verifier(
			def_classe.id != GameConstants.Classes.MONSTRE and def_classe.id != GameConstants.Classes.ALL,
			"%s n'est pas une classe de monstre" % def_classe.nom
		)

	var races_du_jeu := DefinitionsPersonnage.get_races_du_systeme()
	var ids_races := {}
	for def_race in races_du_jeu:
		ids_races[def_race.id] = true

	var races_jouables := CreationPersonnage.get_races_jouables()
	_verifier(not races_jouables.is_empty(), "Il y a des races à jouer")
	for def_race in races_jouables:
		_verifier(ids_races.has(def_race.id), "%s est bien du système de la partie" % def_race.nom)
		_verifier(
			def_race.id != GameConstants.Races.MONSTRE and def_race.id != GameConstants.Races.ALL,
			"%s n'est pas une race de monstre" % def_race.nom
		)

	_fin("Les écrans de création ne proposent que les définitions du système du jeu")


## ==============================================================================
## 4. CE QU'UNE DÉFINITION DEMANDE PARLE SON PROPRE VOCABULAIRE
## ==============================================================================

func test_le_vocabulaire_des_definitions() -> void:
	_debut("Prérequis et modificateurs n'emploient que les caractéristiques du bon système")

	# ⚠️ C'est l'invariant qui évite la classe injouable : en d100 la création ne fait pas tirer
	# de Sagesse, donc un Clerc qui demanderait « sagesse 11 » ne pourrait jamais être créé.
	var ids_classes_par_systeme := {}
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		var stats: Array[String] = GameConstants.get_stats_du_systeme(def_classe.systeme)
		for cle in def_classe.exigences:
			_verifier(
				stats.has(cle),
				"%s demande « %s » en %s : ce n'est pas une caractéristique de ce système" % [
					def_classe.nom, cle, GameConstants.get_nom_systeme(def_classe.systeme)
				]
			)
		ids_classes_par_systeme[def_classe.systeme] = ids_classes_par_systeme.get(def_classe.systeme, {})
		var par_systeme: Dictionary = ids_classes_par_systeme[def_classe.systeme]
		par_systeme[def_classe.id] = true

	for def_race in DefinitionsPersonnage.get_toutes_races():
		var stats: Array[String] = GameConstants.get_stats_du_systeme(def_race.systeme)
		for cle in def_race.modificateurs:
			_verifier(
				stats.has(cle),
				"%s modifie « %s » : ce n'est pas une caractéristique de son système" % [def_race.nom, cle]
			)
		# Une race de d100 n'ouvre pas de classe de d20
		var du_meme_systeme: Dictionary = ids_classes_par_systeme.get(def_race.systeme, {})
		for id_classe in def_race.classes_autorisees:
			_verifier(
				du_meme_systeme.has(id_classe),
				"%s ouvre %s, une classe d'un autre système" % [def_race.nom, GameConstants.get_nom_classe(id_classe)]
			)

	_fin("Prérequis et modificateurs n'emploient que les caractéristiques du bon système")


## ==============================================================================
## 5. DÉCLARER UNE CLASSE (OU UNE RACE) DE L'AUTRE SYSTÈME
## ==============================================================================

func test_une_definition_de_l_autre_systeme() -> void:
	_debut("Une dérogation déclarée bascule une définition dans l'autre catalogue")

	# On pose une dérogation sur une classe et une race existantes, on REGARDE, on range, et
	# seulement ensuite on vérifie : un test qui échoue ne doit pas laisser la table sale.
	var classe := GameConstants.Classes.BARBARE
	var race := GameConstants.Races.HALFELIN
	var d20 := GameConstants.SystemeRegles.D20
	var d100 := GameConstants.SystemeRegles.D100
	var derogations_classes := DefinitionsPersonnage.SYSTEMES_PAR_CLASSE.size()
	var derogations_races := DefinitionsPersonnage.SYSTEMES_PAR_RACE.size()

	var avant_classe := DefinitionsPersonnage.get_classe(classe).systeme
	var avant_race := DefinitionsPersonnage.get_race(race).systeme
	_egal(avant_classe, GameConstants.SYSTEME_DE_REGLES, "Sans dérogation, la classe suit le jeu")
	_egal(avant_race, GameConstants.SYSTEME_DE_REGLES, "…et la race aussi")

	DefinitionsPersonnage.SYSTEMES_PAR_CLASSE[classe] = d100
	DefinitionsPersonnage.SYSTEMES_PAR_RACE[race] = d100
	DefinitionsPersonnage.recharger()

	var classe_deplacee := DefinitionsPersonnage.get_classe(classe)
	var race_deplacee := DefinitionsPersonnage.get_race(race)
	var en_d100 := DefinitionsPersonnage.get_classes_du_systeme(d100)
	var contient_classe := _contient_classe(en_d100, classe)
	var jouables := CreationPersonnage.get_classes_jouables()
	var proposee := _contient_classe(jouables, classe)
	var races_d100 := DefinitionsPersonnage.get_races_du_systeme(d100)
	var contient_race := _contient_race(races_d100, race)
	# ⚠️ On compare aux classes PROPOSÉES : les trois monstres du d20 existent (pour que le
	# bestiaire porte son édition) mais ne sont dans aucun catalogue.
	# ⚠️⚠️ ET SOUS LA PORTE DU DOSSIER DÉCLARÉ, comme dans test_le_tri_par_systeme : il n'y a plus de repli, donc
	# un dossier nommé par la partie décide de ce qui existe pour elle (voir get_classes_du_systeme).
	var ids_du_dossier: Array = DefinitionsPersonnage.les_ids_de_classes_venus_du_dossier()
	var proposees := 0
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		if def_classe.disponible and ids_du_dossier.has(def_classe.id):
			proposees += 1
	var somme := 0
	for systeme in GameConstants.SystemeRegles.values():
		somme += DefinitionsPersonnage.get_classes_du_systeme(systeme).size()
	var somme_ok := somme == proposees

	# On range AVANT de conclure (et on remet les définitions d'aplomb)
	DefinitionsPersonnage.SYSTEMES_PAR_CLASSE.erase(classe)
	DefinitionsPersonnage.SYSTEMES_PAR_RACE.erase(race)
	DefinitionsPersonnage.recharger()

	_egal(classe_deplacee.systeme, d100, "La dérogation place la classe dans le catalogue d100")
	_egal(race_deplacee.systeme, d100, "…celle de la race aussi")
	_verifier(contient_classe, "Elle apparaît dans get_classes_du_systeme(D100)")
	_verifier(contient_race, "La race apparaît dans get_races_du_systeme(D100)")
	_verifier(
		not proposee,
		"Et l'écran de création ne la propose plus : on joue en %s" % GameConstants.get_nom_systeme(GameConstants.SYSTEME_DE_REGLES)
	)
	_verifier(somme_ok, "Elle a simplement changé de catalogue, elle ne s'est pas dédoublée")

	# Et l'état est bien revenu à ce qu'il était
	_egal(DefinitionsPersonnage.get_classe(classe).systeme, avant_classe, "La table est rangée")
	_egal(DefinitionsPersonnage.get_race(race).systeme, avant_race, "Les deux tables sont rangées")
	_egal(
		DefinitionsPersonnage.SYSTEMES_PAR_CLASSE.size(), derogations_classes,
		"Plus de dérogation de classe qu'avant le test"
	)
	_egal(
		DefinitionsPersonnage.SYSTEMES_PAR_RACE.size(), derogations_races,
		"Plus de dérogation de race qu'avant le test"
	)

	_fin("Une dérogation déclarée bascule une définition dans l'autre catalogue")


func _contient_classe(liste: Array[DefinitionClasse], id_classe: GameConstants.Classes) -> bool:
	for def_classe in liste:
		if def_classe.id == id_classe:
			return true
	return false


func _contient_race(liste: Array[DefinitionRace], id_race: GameConstants.Races) -> bool:
	for def_race in liste:
		if def_race.id == id_race:
			return true
	return false
