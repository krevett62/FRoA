extends Node

## LES COMPÉTENCES EN d100 : POINTS À DISTRIBUER, SANS MAÎTRISE, ET DEUX PARAMÈTRES DE TEST.
##
## Ce que ces essais protègent :
##   • le total d'une compétence = stat base (valeur brute, sans modificateur d20) + compétence + bonus ;
##   • le seuil en % = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) ;
##   • les points se distribuent comme en 3e (points_competences_par_niveau, competences_de_classe,
##     rangs_competences), SANS maîtrise (degré/expertise refusés, aucun sigle) ;
##   • les paramètres cible_d100 (défaut 60) et difficulte_d100 (défaut 0) existent sur les pièges, les
##     placeables et les autres points de test, et sont bien ceux que les règles jouent en d100 ;
##   • l'affichage de la fiche suit : valeur brute + [bonus] pour les caractéristiques, total nu pour les
##     compétences, et le paiement par points quel que soit le numéro d'édition.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	SocleDuProjet.rendre()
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


## Applique la configuration d100 du projet (système, catalogues, classes) sans garnir la guilde.
func _jouer_en_d100() -> void:
	var config := ConfigurationPartie.charger("res://Resources/Configuration/defaut_d100.tres")
	if config != null:
		config.appliquer(false)
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100


func _ids_des_competences() -> Array[String]:
	var ids: Array[String] = []
	for fiche_competence in Competences.get_toutes(int(GameState.systeme_de_regles)):
		ids.append(fiche_competence.id)
	return ids


## La première classe jouable du système d100, avec SA dotation de points posée pour l'essai (la donnée du
## projet n'en porte pas encore : on copie la définition, comme le fait test_competences_editions).
func _poser_une_classe_a_points(points: int, competences_de_classe: Array[String]) -> DefinitionClasse:
	var jouables := CreationPersonnage.get_classes_jouables()
	if jouables.is_empty():
		return null
	var ancienne := jouables[0]
	var dotation: DefinitionClasse = ancienne.duplicate()
	dotation.points_competences_par_niveau = points
	dotation.competences_de_classe = competences_de_classe
	DefinitionsPersonnage._classes[ancienne.id] = dotation
	return ancienne


func _rendre_la_classe(ancienne: DefinitionClasse) -> void:
	if ancienne != null:
		DefinitionsPersonnage._classes[ancienne.id] = ancienne


func _clamp_seuil(valeur: int) -> int:
	return clampi(valeur, ReglesD100.SEUIL_COMPETENCE_MIN, ReglesD100.SEUIL_COMPETENCE_MAX)


func _cobaye(classe_id: GameConstants.Classes, niveau: int = 1) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye d100"
	perso.classe = classe_id
	# Une race qui existe VRAIMENT dans le dossier du système (une race inconnue est signalée par les
	# définitions, comme un défaut de données).
	var races := CreationPersonnage.get_races_jouables()
	if not races.is_empty():
		perso.race = races[0].id
	perso.level = niveau
	# La 5e édition par défaut : en d100, c'est le SYSTÈME qui impose les points, pas le numéro d'édition.
	perso.edition = GameConstants.EditionD20.EDITION_5
	return perso


## ==============================================================================
## 1. LES POINTS EN d100 : SANS MAÎTRISE, À LA CRÉATION ET À CHAQUE NIVEAU
## ==============================================================================

func test_les_points_en_d100() -> void:
	_debut("d100 : les compétences se paient en points, sans maîtrise")
	_jouer_en_d100()

	_verifier(not Competences.get_toutes(int(GameState.systeme_de_regles)).is_empty(),
		"Le catalogue d100 porte des compétences")
	var ids := _ids_des_competences()
	var competence := ids[0]
	var autre := ids[1] if ids.size() > 1 else ids[0]
	var dotations := 2
	var ancienne := _poser_une_classe_a_points(dotations, ids)
	_verifier(ancienne != null, "Une classe jouable du système d100 existe")
	if ancienne == null:
		_fin("d100 : les compétences se paient en points, sans maîtrise")
		return

	var perso := _cobaye(ancienne.id, 1)
	_verifier(perso.utilise_des_points_de_competence(), "En d100, les compétences se paient en POINTS")
	_egal(perso.get_competences_maitrisables(), 0, "Pas de nombre de maîtrises en d100")
	_egal(perso.get_competences_maitrisables_restantes(), 0, "…donc rien à cocher")
	_egal(
		perso.get_points_competences_totaux(),
		dotations * FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU,
		"Niveau 1 : la dotation multipliée par le premier niveau"
	)
	_egal(
		perso.get_points_competences_disponibles(), perso.get_points_competences_totaux(),
		"Rien n'est dépensé au départ"
	)

	# La caractéristique est prise comme un TOUT : sa valeur brute entre dans le total.
	var stat := GameConstants.get_stat_caracteristique_competence(competence)
	perso.set(stat, 8)
	var total_avant := perso.get_total_competence(competence)
	_egal(
		total_avant, 8 + int(perso.get_bonus_competence(competence)),
		"Le total d100 = valeur brute de la stat + compétence"
	)

	# Les points s'investissent comme en 3e, et le total suit.
	_verifier(perso.depenser_points_competence(competence, 2), "On peut investir deux points en d100")
	_egal(perso.get_rang_competence(competence), 2, "Le rang suit")
	_egal(
		perso.get_total_competence(competence), total_avant + 2,
		"Les points investis s'ajoutent au total de la compétence"
	)
	_egal(
		perso.get_points_competences_disponibles(),
		dotations * FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU - 2,
		"…et la réserve diminue d'autant"
	)
	_verifier(
		not perso.depenser_points_competence(
			competence, perso.get_points_competences_disponibles() + 1
		),
		"On ne dépense pas plus de points qu'on n'en a"
	)
	_egal(perso.get_rang_maximum(), 1 + 3, "Le plafond de rang reste niveau + 3")
	_verifier(
		not perso.depenser_points_competence(competence, perso.get_rang_maximum()),
		"Le rang reste plafonné"
	)

	# PAS DE MAÎTRISE en d100 : refusée, et elle ne compte dans aucun total.
	perso.degres_competences[autre] = 2.0
	_verifier(
		not perso.definir_degre_competence(autre, 1.0),
		"Pas de maîtrise en d100 : definir_degre_competence refuse"
	)
	_verifier(
		not perso.definir_expertise_competence(autre, true),
		"…et l'expertise aussi"
	)
	_egal(
		perso.get_total_competence(autre),
		perso.get_stat_totale(GameConstants.get_stat_caracteristique_competence(autre))
			+ perso.get_bonus_competence(autre),
		"Un degré posé à la main ne compte pas hors du d20"
	)
	_egal(
		perso.get_marque_competence(competence), "",
		"Aucun sigle de maîtrise (R, M, E) sur une fiche d100"
	)

	# À chaque niveau, la dotation grandit d'autant (le premier niveau vaut quatre fois plus).
	var aguerri := _cobaye(ancienne.id, 3)
	_egal(
		aguerri.get_points_competences_totaux(),
		dotations * (FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU + 2),
		"Niveau 3 : la dotation de départ, plus deux niveaux"
	)
	_egal(aguerri.get_rang_maximum(), 3 + 3, "…et le plafond de rang suit le niveau")

	# La classe décide : ce qu'elle n'enseigne pas ne se monte pas.
	var hors_liste := ids[ids.size() - 1]
	if ids.size() > 1:
		var restreintes: Array[String] = []
		for id in ids:
			if id != hors_liste:
				restreintes.append(id)
		DefinitionsPersonnage._classes[ancienne.id] = _dotation(ancienne, dotations, restreintes)
		var limite := _cobaye(ancienne.id, 1)
		_verifier(
			not limite.depenser_points_competence(hors_liste, 1),
			"Une compétence hors de la liste de la classe ne se monte pas"
		)
		_egal(limite.get_rang_competence(hors_liste), 0, "…et rien n'est écrit sur la fiche")

	_rendre_la_classe(ancienne)
	_fin("d100 : les compétences se paient en points, sans maîtrise")


func _dotation(ancienne: DefinitionClasse, points: int, liste: Array[String]) -> DefinitionClasse:
	var dotation: DefinitionClasse = ancienne.duplicate()
	dotation.points_competences_par_niveau = points
	dotation.competences_de_classe = liste
	return dotation


## ==============================================================================
## 1bis. UNE COMPÉTENCE DE CLASSE QUI PROGRESSE NE GRAVE PAS LES POINTS DANS LE CHAMP
## ==============================================================================

func test_les_points_ne_sont_jamais_graves_dans_le_champ() -> void:
	_debut("d100 : une compétence de classe en formule ne compte jamais deux fois les points")
	_jouer_en_d100()

	var ids := _ids_des_competences()
	var ancienne := _poser_une_classe_a_points(2, ids)
	if ancienne == null:
		_fin("d100 : une compétence de classe en formule ne compte jamais deux fois les points")
		return

	# Une compétence de classe écrite en FORMULE (« 2+niveau ») : sa valeur change à la montée de niveau.
	var dotation := _dotation(ancienne, 2, ids)
	dotation.competences = { "perception": "2+niveau" }
	DefinitionsPersonnage._classes[ancienne.id] = dotation
	var perso := _cobaye(ancienne.id, 1)
	var stat := GameConstants.get_stat_caracteristique_competence("perception")
	perso.set(stat, 8)

	perso.appliquer_competences_de_naissance()
	var formule_niveau_1 := Formules.valeur("2+niveau", 1, false)
	_egal(perso.get_competence_base("perception"), formule_niveau_1, "Niveau 1 : la classe pose sa formule dans le champ")
	_verifier(perso.depenser_points_competence("perception", 2), "Deux points investis dans la compétence")
	_egal(
		perso.get_total_competence("perception"), 8 + formule_niveau_1 + 2,
		"Le total compte la stat, la formule de classe ET les points"
	)

	# La montée de niveau relit la formule : les points restent dans rangs_competences, jamais dans le champ.
	perso.level = 2
	perso.appliquer_competences_de_naissance()
	var formule_niveau_2 := Formules.valeur("2+niveau", 2, false)
	_egal(
		perso.get_competence_base("perception"), formule_niveau_2,
		"Le champ ne porte que la base (la formule relue), pas les points"
	)
	_egal(perso.get_rang_competence("perception"), 2, "Le rang investi n'a pas bougé")
	_egal(
		perso.get_total_competence("perception"), 8 + formule_niveau_2 + 2,
		"…et le total compte chaque part une seule fois"
	)

	_rendre_la_classe(ancienne)
	_fin("d100 : une compétence de classe en formule ne compte jamais deux fois les points")


## ==============================================================================
## 2. LE SÉLECTEUR ET LA FICHE : POINTS ET VALEURS BRUTES
## ==============================================================================

func test_le_selecteur_et_la_fiche_en_d100() -> void:
	_debut("d100 : le sélecteur paie par points, et la fiche montre la valeur brute + [bonus]")
	_jouer_en_d100()

	var ids := _ids_des_competences()
	var competence := ids[0]
	var ancienne := _poser_une_classe_a_points(2, ids)
	if ancienne == null:
		_fin("d100 : le sélecteur paie par points, et la fiche montre la valeur brute + [bonus]")
		return
	var perso := _cobaye(ancienne.id, 1)
	var stat := GameConstants.get_stat_caracteristique_competence(competence)
	perso.set(stat, 8)

	# --- Le sélecteur : des boutons + / −, jamais de case de maîtrise.
	var selecteur := SelecteurCompetences.new()
	add_child(selecteur)
	selecteur.ouvrir(perso, "Test d100")
	_egal(
		selecteur._lignes.size(), ids.size(),
		"Une ligne par compétence du catalogue d100"
	)
	var ligne: Dictionary = selecteur._lignes[competence]
	_verifier(ligne.has("plus") and ligne.has("moins"), "En d100, une compétence se règle par des points (+ / −)")
	_verifier(not ligne.has("case") and not ligne.has("expertise"), "…sans aucune case de maîtrise ni d'expertise")
	selecteur._on_point(competence, 1)
	_egal(perso.get_rang_competence(competence), 1, "Le « + » investit un point")
	_egal(
		((selecteur._lignes[competence] as Dictionary)["total"] as Label).text,
		str(perso.get_total_competence(competence)),
		"Le total s'affiche en valeur brute, sans signe"
	)
	_verifier(
		not ((selecteur._lignes[competence] as Dictionary)["total"] as Label).text.begins_with("+"),
		"Sans le « + » du modificateur d20"
	)
	selecteur._on_point(competence, -1)
	_egal(perso.get_rang_competence(competence), 0, "Le « − » le reprend")
	selecteur.hide()
	selecteur.free()

	# --- La fiche : caractéristique = valeur brute + [bonus], compétence = total nu, paiement par points.
	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	perso.force = 15
	var objet := FicheItem.new()
	objet.nom = "Ceinture de force"
	objet.type = GameConstants.TypeItem.BOUCLIER
	objet.emplacement = GameConstants.SlotType.MAIN_G
	objet.bonus_force = 2
	objet.bonus_perception = 2
	perso.equiper_item(objet)
	perso.perception = 3
	fiche.ouvrir(perso, true)

	var bonus_force := perso.get_bonus_de_stat("force")
	_egal(
		fiche._valeur_avec_bonus(perso, "force"),
		"%d %s" % [
			perso.get_stat_totale("force"),
			fiche._colorer("[%s]" % GameConstants.formater_modificateur(bonus_force), bonus_force),
		],
		"En d100, une caractéristique s'écrit « valeur brute [+bonus] »"
	)
	_verifier(
		not fiche._valeur_avec_bonus(perso, "force").contains("(+"),
		"…sans le modificateur du d20 entre parenthèses"
	)

	# Une compétence : stat brute + champ + points + bonus des objets, affichée telle quelle.
	var stat_perception := GameConstants.get_stat_caracteristique_competence("perception")
	_egal(
		perso.get_total_competence("perception"),
		perso.get_stat_totale(stat_perception) + 3 + 2,
		"Le total d'une compétence additionne stat brute, champ et bonus d'objet"
	)

	var statut := fiche._texte_onglet_status()
	for fiche_competence in Competences.get_toutes(int(GameState.systeme_de_regles)):
		var ligne_attendue := "%s : %d" % [
			fiche_competence.get_nom_affiche(), perso.get_total_competence(fiche_competence.id)
		]
		_verifier(
			statut.contains(ligne_attendue),
			"La fiche écrit la compétence en valeur brute : %s" % ligne_attendue
		)

	# Le bouton « Compétences » et son état parlent de POINTS en d100, même sur une fiche marquée 5e.
	var reste := fiche._reste_a_distribuer(perso)
	_verifier(
		not reste.is_empty() and bool(reste.get("points", false)),
		"En d100, la fiche propose des POINTS à répartir"
	)
	_egal(
		int(reste.get("nombre", 0)), perso.get_points_competences_disponibles(),
		"…et le nombre est celui qui reste"
	)
	_verifier(
		fiche._etat_competences(perso).contains(str(perso.get_points_competences_disponibles())),
		"L'état annonce le nombre de points restants"
	)

	remove_child(fiche)
	fiche.free()
	_rendre_la_classe(ancienne)
	_fin("d100 : le sélecteur paie par points, et la fiche montre la valeur brute + [bonus]")


## ==============================================================================
## 3. cible_d100 ET difficulte_d100 : DÉFAUTS ET LECTURE
## ==============================================================================

func test_les_parametres_de_test_d100() -> void:
	_debut("cible_d100 (60) et difficulte_d100 (0) sur les points qui demandent une compétence")
	_jouer_en_d100()

	var piege := FichePiege.new()
	var placeable := FichePlaceable.new()
	var evenement := EvenementVoyage.new()
	var site := FicheSite.new()
	var recette := FicheArtisanat.new()
	for objet in [piege, placeable, evenement, site, recette]:
		_egal(
			int(objet.cible_d100), ReglesCombat.CIBLE_D100_DEFAUT,
			"%s : cible_d100 par défaut" % objet.get_class()
		)
		_egal(
			int(objet.difficulte_d100), ReglesCombat.DIFFICULTE_D100_DEFAUT,
			"%s : difficulte_d100 par défaut" % objet.get_class()
		)

	# CaseDonjon lit la fiche du piège, puis celle du placeable, puis les clés du dictionnaire.
	piege.cible_d100 = 74
	piege.difficulte_d100 = 12
	placeable.cible_d100 = 81
	placeable.difficulte_d100 = 23
	_egal(CaseDonjon.get_cible_d100(piege), 74, "Le piège porte sa cible d100")
	_egal(CaseDonjon.get_difficulte_d100(piege), 12, "…et sa difficulté d100")
	_egal(CaseDonjon.get_cible_d100(placeable), 81, "Le placeable porte les siennes")
	_egal(CaseDonjon.get_difficulte_d100(placeable), 23, "…et sa difficulté d100")
	_egal(
		CaseDonjon.get_cible_d100({ "type": "PIEGE", "cible_d100": 66, "difficulte_d100": 7 }), 66,
		"Un dictionnaire de case porte cible_d100"
	)
	_egal(
		CaseDonjon.get_difficulte_d100({ "type": "PIEGE", "cible_d100": 66, "difficulte_d100": 7 }), 7,
		"…et difficulte_d100"
	)
	_egal(
		CaseDonjon.get_cible_d100({ "type": "PASSAGE_SECRET", "difficulte": 15 }),
		ReglesCombat.CIBLE_D100_DEFAUT,
		"Sans clé d100, un dictionnaire retombe sur la cible par défaut"
	)
	_egal(
		CaseDonjon.get_difficulte_d100({ "type": "PASSAGE_SECRET", "difficulte": 15 }),
		ReglesCombat.DIFFICULTE_D100_DEFAUT,
		"…et sur la difficulté par défaut"
	)
	_egal(
		Fouille.get_cible_d100({ "placeable": placeable }), 81,
		"Fouille demande la cible d100 à CaseDonjon"
	)
	_egal(
		Fouille.get_difficulte_d100({ "placeable": placeable }), 23,
		"…et sa difficulté d100"
	)

	_fin("cible_d100 (60) et difficulte_d100 (0) sur les points qui demandent une compétence")


## ==============================================================================
## 4. LES RÈGLES JOUENT CES PARAMÈTRES EN d100
## ==============================================================================

func test_les_tests_de_competence_lisent_cible_et_difficulte_d100() -> void:
	_debut("En d100, pièges, serrures, lieux et recettes jouent cible_d100 / difficulte_d100")
	_jouer_en_d100()

	var regles := ReglesD100.new()
	var ids := _ids_des_competences()
	var competence := ids[0]
	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	perso.mental = 9
	perso.dexterite = 9
	perso.intelligence = 9
	perso.force = 9
	perso.agilite = 9
	perso.constitution = 9
	var membres: Array[FicheEntite] = [perso]

	# Un piège caché (seuil_detection > 0) : l'inspection et le désamorçage lisent SON couple d100.
	var piege := FichePiege.new()
	piege.nom = "Piège de test"
	piege.seuil_detection = 1
	piege.cible_d100 = 77
	piege.difficulte_d100 = 23
	var inspection := Fouille.inspecter(piege, membres, regles)
	var jet_inspection: ResultatCompetence = inspection["resultat"]
	_verifier(jet_inspection != null and jet_inspection.valide, "L'inspection joue un test")
	if jet_inspection != null:
		_egal(
			jet_inspection.total,
			_clamp_seuil(77 + perso.get_total_competence("investigation") - 23),
			"L'inspection en d100 : clamp(cible + investigation − difficulté)"
		)
	var desamorcage := Piege.desamorcer(piege, membres, regles)
	var jet_desamorcage: ResultatCompetence = desamorcage["resultat"]
	_verifier(jet_desamorcage != null and jet_desamorcage.valide, "Le désamorçage joue un test")
	if jet_desamorcage != null:
		_egal(
			jet_desamorcage.total,
			_clamp_seuil(77 + perso.get_total_competence("desamorcage") - 23),
			"Le désamorçage en d100 joue le couple du piège"
		)

	# Un placeable verrouillé : la serrure joue SON couple d100.
	var coffre := FichePlaceable.new()
	coffre.nom = "Coffre de test"
	coffre.serrure_difficulte = 1
	coffre.serrure_competence = "crochetage"
	coffre.cible_d100 = 81
	coffre.difficulte_d100 = 19
	var crochetage := Serrure.crocheter(coffre, membres, regles)
	var jet_serrure: ResultatCompetence = crochetage["resultat"]
	_verifier(jet_serrure != null and jet_serrure.valide, "La serrure joue un test")
	if jet_serrure != null:
		_egal(
			jet_serrure.total,
			_clamp_seuil(81 + perso.get_total_competence("crochetage") - 19),
			"Le crochetage en d100 joue le couple du placeable"
		)

	# Une serrure de CASE (dictionnaire) sans clé d100 : le couple par défaut s'applique.
	var porte := { "type": "PORTE_VERROUILLEE", "difficulte": 15 }
	var jet_porte: ResultatCompetence = Serrure.crocheter(porte, membres, regles)["resultat"]
	if jet_porte != null:
		_egal(
			jet_porte.total,
			_clamp_seuil(
				ReglesCombat.CIBLE_D100_DEFAUT + perso.get_total_competence("crochetage")
					- ReglesCombat.DIFFICULTE_D100_DEFAUT
			),
			"Une porte sans couple d100 joue les défauts"
		)

	# Un lieu à épreuve : sa compétence lit SON couple d100.
	var site := FicheSite.new()
	site.id = "site_de_test"
	site.competence = competence
	site.cible_d100 = 72
	site.difficulte_d100 = 14
	_verifier(site.a_un_test(), "En d100, un lieu qui nomme une compétence et une cible a une épreuve")
	var jet_site: ResultatCompetence = PointInteret.get_resultat_du_test(site, perso, regles)
	_verifier(jet_site != null and jet_site.valide, "Le lieu joue un test")
	if jet_site != null:
		_egal(
			jet_site.total,
			_clamp_seuil(72 + perso.get_total_competence(competence) - 14),
			"L'épreuve du lieu joue clamp(cible + compétence − difficulté)"
		)

	# Un lieu qui teste une CARACTÉRISTIQUE : en d100, elle se joue comme une compétence, avec la
	# caractéristique BRUTE — seuil = clamp(cible_d100 + stat brute − difficulté_d100, 5, 95).
	var site_carac := FicheSite.new()
	site_carac.id = "site_carac_de_test"
	site_carac.caracteristique = GameConstants.Abilities.STRENGTH
	site_carac.cible_d100 = 74
	site_carac.difficulte_d100 = 16
	_verifier(site_carac.a_un_test(), "En d100, un lieu qui nomme une caractéristique et une cible a une épreuve")
	var nom_stat := FicheEntite.nom_stat_pour_ability(site_carac.caracteristique)
	var jet_carac: ResultatCompetence = PointInteret.get_resultat_du_test(site_carac, perso, regles)
	_verifier(jet_carac != null and jet_carac.valide, "Le lieu joue le test de caractéristique")
	if jet_carac != null:
		_egal(
			jet_carac.total,
			_clamp_seuil(74 + perso.get_stat_totale(nom_stat) - 16),
			"Le test de caractéristique d'un lieu joue clamp(cible + stat brute − difficulté)"
		)

	# Une recette d'artisanat : le jet lit SON couple d100.
	var recette := FicheArtisanat.new()
	recette.id = "recette_de_test"
	recette.nom = "Recette de test"
	recette.competence = competence
	recette.niveau_requis = 0
	recette.dd = 0
	recette.cible_d100 = 68
	recette.difficulte_d100 = 13
	recette.heures = 0.0
	var fabrication := Artisanat.tenter(perso, recette)
	var jet_recette: ResultatCompetence = fabrication.get("jet")
	_verifier(jet_recette != null and jet_recette.valide, "La recette joue un test")
	if jet_recette != null:
		_egal(
			jet_recette.total,
			_clamp_seuil(68 + perso.get_total_competence(competence) - 13),
			"La recette en d100 joue son couple cible / difficulté"
		)

	# Un événement de route : le jet lit SON couple d100.
	var evenement := EvenementVoyage.new()
	evenement.id = "evenement_de_test"
	evenement.nom = "Épreuve de test"
	evenement.texte = "Une épreuve."
	evenement.poids = 100
	evenement.competences = [competence] as Array[String]
	evenement.cible_d100 = 66
	evenement.difficulte_d100 = 11
	var evenements: Array[EvenementVoyage] = [evenement]
	var retour := Voyage.tirer_evenement_de_route_calme(membres, regles, evenements)
	var jet_evenement: ResultatCompetence = retour.get("resultat")
	_verifier(jet_evenement != null and jet_evenement.valide, "L'événement de route joue un test")
	if jet_evenement != null:
		_egal(
			jet_evenement.total,
			_clamp_seuil(66 + perso.get_total_competence(competence) - 11),
			"L'événement de route en d100 joue son couple cible / difficulté"
		)

	_fin("En d100, pièges, serrures, lieux et recettes jouent cible_d100 / difficulte_d100")


## ==============================================================================
## 5. L'ÉCHEC CRITIQUE : 25 POINTS EN d100 (5 EN d20)
## ==============================================================================

func test_l_echec_critique_d100() -> void:
	_debut("d100 : un échec de plus de 25 points est critique (d20 : plus de 5)")
	_jouer_en_d100()

	var regles := ReglesD100.new()
	var regles_d20 := ReglesD20.new()
	_egal(
		regles.get_ecart_critique(), ReglesD100.MARGE_DE_SECURITE,
		"Le d100 déclare son écart critique (25 points)"
	)
	_egal(
		regles_d20.get_ecart_critique(), ReglesD20.MARGE_DE_SECURITE,
		"Le d20 garde le sien (5 points)"
	)

	# En d100, l'écart est celui du jet au seuil : seuil − jet, négatif sur un échec.
	var ecart := ReglesD100.MARGE_DE_SECURITE
	var r := ResultatCompetence.new()
	r.valide = true
	r.competence = "crochetage"
	r.reussi = false
	r.total = 50
	r.jet = 50 + ecart
	r.ecart = r.total - r.jet
	r.ecart_connu = true
	_egal(r.get_marge(), -ecart, "La marge d100 est le seuil moins le jet")
	_verifier(not regles.a_echoue_de_loin(r), "À 25 points d'écart exactement : échec de justesse")
	r.jet += 1
	r.ecart = r.total - r.jet
	_verifier(regles.a_echoue_de_loin(r), "À 26 points d'écart : échec critique")

	# Le matériel de crochetage suit l'écart critique DU SYSTÈME (5 en d20, 25 en d100).
	_egal(
		Serrure.materiel_consomme(false, -ecart, regles.get_ecart_critique()), 0,
		"À l'écart critique, l'outil tient"
	)
	_egal(
		Serrure.materiel_consomme(false, -(ecart + 1), regles.get_ecart_critique()),
		Serrure.MATERIEL_PAR_TENTATIVE,
		"Au-delà, l'outil casse"
	)

	# Sur un vrai jet d100 : la marge rendue est bien seuil − jet.
	var perso := FicheEntite.new()
	perso.nom = "Crocheteur"
	perso.dexterite = 20
	var verdict := regles.resoudre_competence(perso, "crochetage", 0)
	_egal(verdict.get_marge(), verdict.total - verdict.jet, "Un jet d100 réel : marge = seuil − d100")
	_egal(verdict.reussi, verdict.jet <= verdict.total, "…et il réussit sous le seuil")

	# En d20, la marge reste l'écart au DD (négatif sur un échec).
	var d20 := ResultatCompetence.new()
	d20.valide = true
	d20.reussi = false
	d20.total = 10
	d20.difficulte = 10 + ReglesD20.MARGE_DE_SECURITE
	_verifier(not regles_d20.a_echoue_de_loin(d20), "d20 : 5 points d'écart = échec de justesse")
	d20.total -= 1
	_verifier(regles_d20.a_echoue_de_loin(d20), "d20 : 6 points d'écart = échec critique")

	_fin("d100 : un échec de plus de 25 points est critique (d20 : plus de 5)")


## ==============================================================================
## 6. LE JET OPPOSÉ d100 : 50 + COMPÉTENCE UTILISÉE − COMPÉTENCE OPPOSÉE
## ==============================================================================

func test_le_jet_oppose_d100() -> void:
	_debut("d100 : se cacher = 1d100 ≤ clamp(50 + compétence utilisée − compétence opposée, 5, 95)")
	_jouer_en_d100()

	var regles := ReglesD100.new()
	var fuyard := FicheEntite.new()
	fuyard.nom = "Fuyard"
	fuyard.pv_max = 20
	fuyard.pv_actuels = 20
	var guetteur := FicheEntite.new()
	guetteur.nom = "Guetteur"
	guetteur.pv_max = 20
	guetteur.pv_actuels = 20
	# Les caractéristiques qui portent chaque compétence sont lues au catalogue.
	var stat_fuyard := GameConstants.get_stat_caracteristique_competence(Discretion.COMPETENCE)
	var stat_guetteur := GameConstants.get_stat_caracteristique_competence(Discretion.COMPETENCE_ADVERSE)
	fuyard.set(stat_fuyard, 12)
	guetteur.set(stat_guetteur, 9)

	var attendu := clampi(
		ReglesCombat.CIBLE_D100_OPPOSEE
			+ fuyard.get_total_competence(Discretion.COMPETENCE)
			- guetteur.get_total_competence(Discretion.COMPETENCE_ADVERSE),
		ReglesD100.SEUIL_COMPETENCE_MIN, ReglesD100.SEUIL_COMPETENCE_MAX
	)
	var adversaires: Array[FicheEntite] = [guetteur]
	var r := Discretion.se_cacher(fuyard, adversaires, regles)
	var verdict: ResultatCompetence = r["resultat"]
	_verifier(verdict != null and verdict.valide, "Le jet opposé est joué")
	if verdict != null:
		_egal(verdict.total, attendu, "Seuil = clamp(50 + utilisé − opposé, 5, 95)")
		_egal(verdict.reussi, verdict.jet <= verdict.total, "1d100 sous le seuil : réussi")
	_egal(bool(r["reussi"]), Discretion.est_cache(fuyard), "Caché si et seulement si le jet a passé")
	_egal(r["guetteur"], guetteur, "Le guetteur est nommé")
	_egal(
		int(r["difficulte"]), guetteur.get_total_competence(Discretion.COMPETENCE_ADVERSE),
		"La difficulté est la compétence totale du guetteur"
	)
	_egal(
		Discretion.get_score_passif(guetteur, regles),
		guetteur.get_total_competence(Discretion.COMPETENCE_ADVERSE),
		"Le score passif d100 est la compétence totale"
	)
	_verifier(
		ReglesCombat.CIBLE_D100_OPPOSEE == ReglesD100.SEUIL_PASSIF_NEUTRE,
		"La cible du jet opposé est l'égalité (50 %)"
	)
	Discretion.reveler(fuyard)

	_fin("d100 : se cacher = 1d100 ≤ clamp(50 + compétence utilisée − compétence opposée, 5, 95)")
