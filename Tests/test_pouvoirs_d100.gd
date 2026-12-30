extends Node

## LES POUVOIRS DU d100 : les trois colonnes de la feuille « XP table ».
##
##   • « PowerLearn » et « DailyLearn » donnent les POUVOIRS d'une classe, avec leur niveau ;
##   • un pouvoir à usages JOURNALIERS démarre à UNE utilisation quand il est appris en cours de
##     partie, et au nombre de sa définition quand c'est le pouvoir-SIGNATURE de naissance ;
##   • « DailyGrowth » donne, pour chaque niveau SUIVANT, le pourcentage de chances de gagner une
##     utilisation de plus — le Crosscut que Chaz apprend au niveau 6, à 65 %.
##
## Tout est jugé en BORNES ou par résolution réelle dans le catalogue : aucun tirage n'est deviné.

var echecs: Array[String] = []

var _classe_empruntee: DefinitionClasse = null
var _parts_sauvegardees: Dictionary = {}
var _avant_classes: String = ""
var _avant_races: String = ""


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_avant_classes = DefinitionsPersonnage.dossier_du_jeu_classes
	_avant_races = DefinitionsPersonnage.dossier_du_jeu_races
	# ⚠️ LES DOSSIERS DU PROJET SE DÉCLARENT : les héros du d100 n'existent que dans leur dossier, et il n'y a
	# plus de repli fabriqué par le code.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	DefinitionsPersonnage.definir_dossiers_du_jeu(_avant_classes, _avant_races)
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


## Emprunte les pourcentages d'une classe : un test qui les force rend TOUJOURS ce qu'il a pris.
func _emprunter(id_classe: GameConstants.Classes) -> DefinitionClasse:
	_classe_empruntee = DefinitionsPersonnage.get_classe(id_classe)
	_parts_sauvegardees = _classe_empruntee.croissance_usages.duplicate()
	return _classe_empruntee


func _rendre() -> void:
	if _classe_empruntee != null:
		_classe_empruntee.croissance_usages = _parts_sauvegardees
		_classe_empruntee = null


func _heros(id_classe: GameConstants.Classes, nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.classe = id_classe
	perso.race = GameConstants.Races.HUMAIN
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	perso.pv_actuels = perso.pv_max
	return perso


## ==============================================================================
## 1. LES IDENTIFIANTS DE LA FEUILLE EXISTENT AU CATALOGUE
## ==============================================================================

## Un nom mal orthographié ne se verrait nulle part autrement : le pouvoir serait simplement
## « introuvable » à la montée de niveau, et le personnage ne l'apprendrait jamais.
func test_les_identifiants_du_classeur() -> void:
	_debut("Les identifiants des trois colonnes se résolvent dans le catalogue")

	# ⚠️ LE DOSSIER DU JEU SE FERME POUR CE TEST. La partie ENREGISTRÉE nomme son dossier de
	# classes, et un seul dossier est lu à la fois : sans ces trois lignes, les classes du d100 ne
	# sont plus lues du tout et le test tombe (« Le tri par système ne rend QUE du d100 »).
	var jeu_classes := DefinitionsPersonnage.dossier_du_jeu_classes
	var jeu_races := DefinitionsPersonnage.dossier_du_jeu_races
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)

	var heros := 0
	var systemes := {}
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme(GameConstants.SystemeRegles.D100):
		systemes[int(def_classe.systeme)] = int(systemes.get(int(def_classe.systeme), 0)) + 1
		if def_classe.capacites.is_empty():
			continue # les cinq archétypes de monstres n'ont pas de pouvoirs de héros
		heros += 1
		for niveau in def_classe.capacites:
			for id_cap in def_classe.get_ids_capacites(int(niveau)):
				_verifier(
					CatalogueCapacites.get_capacite(id_cap) != null,
					"%s : le pouvoir « %s » (niveau %d) est introuvable au catalogue"
					% [def_classe.nom, id_cap, int(niveau)]
				)
		for identifiant in def_classe.croissance_usages:
			_verifier(
				CatalogueCapacites.get_capacite(str(identifiant)) != null,
				"%s : la croissance d'usages cite un pouvoir inconnu (« %s »)"
				% [def_classe.nom, str(identifiant)]
			)
	_egal(
		systemes.keys(), [int(GameConstants.SystemeRegles.D100)] as Array,
		"Le tri par système ne rend QUE du d100 (trouvé : %s)" % str(systemes)
	)
	_egal(heros, 10, "Les dix héros du classeur portent des pouvoirs")

	# Le dossier de la partie est remis en place : ce test ne le garde pas pour les suivants.
	DefinitionsPersonnage.definir_dossiers_du_jeu(jeu_classes, jeu_races)

	_fin("Les identifiants des trois colonnes se résolvent dans le catalogue")


## ==============================================================================
## 2. LES DONNÉES DE LA FEUILLE, POUR UN HÉROS TÉMOIN
## ==============================================================================

func test_les_donnees_de_la_feuille() -> void:
	_debut("Le Crosscut de Chaz : appris au niveau 6, 65 % par niveau ensuite")

	var chaz := DefinitionsPersonnage.get_classe(GameConstants.Classes.CHAZ)
	_egal(chaz.get_ids_capacites(4), ["tsu"] as Array[String], "Tsu au niveau 4 (colonne PowerLearn)")
	_egal(chaz.get_ids_capacites(6), ["crosscut"] as Array[String], "Crosscut au niveau 6 (DailyLearn)")
	_egal(chaz.get_ids_capacites(7), ["anti"] as Array[String], "Anti au niveau 7")
	_egal(int(chaz.croissance_usages.get("crosscut", 0)), 65, "Crosscut : 65 % par niveau")
	_egal(int(chaz.croissance_usages.get("earth", 0)), 80, "Earth : 80 %")
	_egal(int(chaz.usages_depart.get("earth", 0)), 3, "Earth démarre à 3 utilisations")

	# ⚠️ Le même pouvoir n'a pas le même pourcentage d'une classe à l'autre : c'est une donnée de
	# CLASSE, pas de capacité.
	var wren := DefinitionsPersonnage.get_classe(GameConstants.Classes.WREN)
	var demi := DefinitionsPersonnage.get_classe(GameConstants.Classes.DEMI)
	_egal(int(wren.croissance_usages.get("spark", 0)), 65, "Spark vaut 65 % pour Wren")
	_egal(int(demi.croissance_usages.get("spark", 0)), 60, "…et 60 % pour Demi")

	_fin("Le Crosscut de Chaz : appris au niveau 6, 65 % par niveau ensuite")


## ==============================================================================
## 3. LE POUVOIR DE NAISSANCE
## ==============================================================================

func test_le_pouvoir_de_naissance() -> void:
	_debut("Un héros de niveau 1 a déjà son pouvoir-signature, avec ses utilisations")

	var chaz := _heros(GameConstants.Classes.CHAZ, "Chaz")
	_egal(chaz.level, 1, "Il est bien au niveau 1")
	var earth := CatalogueCapacites.get_capacite("earth")
	_verifier(earth != null, "Le pouvoir « earth » existe au catalogue")
	if earth != null:
		_verifier(chaz.get_capacites_connues().has(earth), "…et Chaz le connaît dès le niveau 1")
		_egal(
			int(chaz.usages_max_capacites.get("earth", 0)),
			int(chaz.get_definition_classe().usages_depart.get("earth", 0)),
			"Son nombre d'utilisations vient de la définition de classe"
		)
		_egal(int(chaz.usages_max_capacites.get("earth", 0)), 3, "Earth : 3 utilisations par jour")
		# ⚠️ « 3/3 » ET NON « 3/jour » : c'est la convention de la RÉSERVE — ce qu'il RESTE devant, le
		# maximum derrière —, demandée par l'auteur le 16 déc. 2026 (« afficher les capacités en X/Y au lieu
		# de X/jour »). Voir FicheEntite.get_cout_texte, qui la porte pour les deux listes.
		_egal(chaz.get_cout_texte(earth), "3/3", "…ce que la fiche affiche")

	# Chaque héros a bien le sien : les androïdes démarrent avec « Recover ».
	var wren := _heros(GameConstants.Classes.WREN, "Wren")
	_egal(int(wren.usages_max_capacites.get("recover", 0)), 3, "Wren démarre avec 3 Recover")
	var alys := _heros(GameConstants.Classes.ALYS, "Alys")
	_egal(int(alys.usages_max_capacites.get("vortex", 0)), 2, "Alys démarre avec 2 Vortex")

	# …et le pouvoir à TP de naissance (colonne « Powers » de party_data.tsv) : il est là dès le
	# niveau 1, et seule sa réserve de TP le limite — un pouvoir à 0 TP s'utiliserait à volonté.
	var systeme_du_projet: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var res := CatalogueCapacites.get_capacite("res")
	_verifier(res != null, "Le pouvoir « res » existe au catalogue")
	if res != null:
		_verifier(chaz.get_capacites_connues().has(res), "Chaz connaît « Res » dès le niveau 1")
		_egal(chaz.get_cout_texte(res), "3 TP", "…il coûte 3 TP, et rien d'autre ne le limite")
		_verifier(chaz.peut_lancer(res), "…il est lançable tant qu'il reste des TP")
	var hahn := _heros(GameConstants.Classes.HAHN, "Hahn")
	var gelun := CatalogueCapacites.get_capacite("gelun")
	_verifier(
		gelun != null and hahn.get_capacites_connues().has(gelun),
		"Hahn connaît « Gelun » dès le niveau 1 (deuxième pouvoir de sa ligne)"
	)
	var rune := _heros(GameConstants.Classes.RUNE, "Rune")
	_verifier(
		rune.get_capacites_connues().has(CatalogueCapacites.get_capacite("wat")),
		"Rune connaît « Wat », appris plus tard par Hahn (c'est une donnée de CLASSE)"
	)
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles

	_fin("Un héros de niveau 1 a déjà son pouvoir-signature, avec ses utilisations")


## ==============================================================================
## 4. L'APPRENTISSAGE, PUIS LA CROISSANCE DES USAGES
## ==============================================================================

func test_l_apprentissage_et_la_croissance() -> void:
	_debut("Un pouvoir appris démarre à 1, et grandit à partir du niveau d'après")

	var systeme_du_projet: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	# On force 100 % pour rendre la croissance CERTAINE : c'est elle qu'on mesure ici, pas le
	# hasard (le hasard se juge en bornes, au test suivant).
	var def_classe := _emprunter(GameConstants.Classes.CHAZ)
	def_classe.croissance_usages = { "earth": 100, "crosscut": 100 }

	var chaz := _heros(GameConstants.Classes.CHAZ, "Chaz")
	_egal(int(chaz.usages_max_capacites.get("crosscut", 0)), 0, "Au niveau 1, il ne l'a pas encore")

	# Niveau 6 : il l'apprend — UNE seule utilisation, le jour même.
	chaz.passer_au_niveau(6)
	_egal(chaz.level, 6, "Chaz atteint le niveau 6")
	_egal(int(chaz.usages_max_capacites.get("crosscut", 0)), 1, "Crosscut démarre à UNE utilisation")
	# ⚠️ Le pourcentage ne s'applique pas le jour de l'apprentissage ; Earth, lui, était déjà connu.
	_egal(
		int(chaz.usages_max_capacites.get("earth", 0)), 3 + 5,
		"Earth, connu depuis le niveau 1, a grandi aux niveaux 2 à 6"
	)

	# Chaque niveau SUIVANT en donne une de plus (100 % ici).
	chaz.passer_au_niveau(7)
	_egal(int(chaz.usages_max_capacites.get("crosscut", 0)), 2, "Crosscut gagne 1 au niveau 7")
	chaz.passer_au_niveau(10)
	_egal(
		int(chaz.usages_max_capacites.get("crosscut", 0)), 5,
		"…et il vaut 5 au niveau 10 (appris au 6, +1 par niveau ensuite)"
	)

	_rendre()
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	_fin("Un pouvoir appris démarre à 1, et grandit à partir du niveau d'après")


## ==============================================================================
## 5. LE HASARD SE JUGE EN BORNES
## ==============================================================================

func test_les_bornes_du_hasard() -> void:
	_debut("Avec 0 % rien ne monte, avec 100 % tout monte, et 65 % reste dans les bornes")

	var systeme_du_projet: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var def_classe := _emprunter(GameConstants.Classes.CHAZ)

	def_classe.croissance_usages = { "earth": 0, "crosscut": 0 }
	var jamais := _heros(GameConstants.Classes.CHAZ, "Sans croissance")
	jamais.passer_au_niveau(12)
	_egal(int(jamais.usages_max_capacites.get("earth", 0)), 3, "À 0 %, Earth reste à ses 3 utilisations")

	def_classe.croissance_usages = { "earth": 100, "crosscut": 100 }
	var toujours := _heros(GameConstants.Classes.CHAZ, "Croissance certaine")
	toujours.passer_au_niveau(12)
	_egal(int(toujours.usages_max_capacites.get("earth", 0)), 3 + 11, "À 100 %, +1 par niveau (3 → 14)")

	# Le cas réel : 65 % sur les quatorze niveaux qui suivent l'apprentissage.
	def_classe.croissance_usages = _parts_sauvegardees
	var reel := _heros(GameConstants.Classes.CHAZ, "Chaz")
	reel.passer_au_niveau(20)
	var crosscut := int(reel.usages_max_capacites.get("crosscut", 0))
	_verifier(
		crosscut >= 1 and crosscut <= 1 + 14,
		"Crosscut au niveau 20 : entre 1 (jamais chanceux) et 15 (toujours) — obtenu %d" % crosscut
	)

	_rendre()
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	_fin("Avec 0 % rien ne monte, avec 100 % tout monte, et 65 % reste dans les bornes")


## ==============================================================================
## 6. LA FICHE AFFICHE LE STOCK DE LA FICHE
## ==============================================================================

## Le compte vient de `usages_max_capacites`, pas de `FicheCapacite.usages_max` : sans ça, la
## croissance des usages ne se verrait nulle part (et les monstres, qui ont des comptes par fiche
## depuis toujours, affichaient le nombre de la capacité).
func test_l_affichage_du_stock() -> void:
	_debut("Le coût affiché montre le stock de la fiche, pas celui de la capacité")

	var systeme_du_projet: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var def_classe := _emprunter(GameConstants.Classes.CHAZ)
	def_classe.croissance_usages = { "earth": 100 }

	var chaz := _heros(GameConstants.Classes.CHAZ, "Chaz")
	var earth := CatalogueCapacites.get_capacite("earth")
	if earth != null:
		_egal(chaz.get_cout_texte(earth), "3/3", "Earth affiche ses 3 utilisations")
		_egal(chaz.get_reserve_texte(earth), "0/3 aujourd'hui", "…et la réserve du jour")
		chaz.passer_au_niveau(3)
		_egal(chaz.get_cout_texte(earth), "5/5", "Après deux niveaux, 5 utilisations")
		_egal(int(chaz.usages_max_capacites.get("earth", 0)), 5, "…dans le stock de la fiche")

	_rendre()
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	_fin("Le coût affiché montre le stock de la fiche, pas celui de la capacité")
