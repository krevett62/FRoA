extends Node

## L'ARTISANAT : les recettes, ce qu'elles coûtent, et la règle du geste.
##
## ⭐⭐⭐ CE QUE CE TEST GARDE (demande de l'auteur, 8 déc. 2026) : chaque recette est COMPLÈTE et nomme
## des choses QUI EXISTENT (une vraie ressource du camp, un vrai objet du catalogue) ; une recette
## s'ouvre au niveau de compétence qu'elle demande ; et **un craft raté consomme quand même ses
## ressources** — « un crafting raté consomme tout de même les ressources ».
##
## ⚠️ IL NE JUGE PAS L'ÉQUILIBRAGE : les DD, les quantités et les niveaux requis sont les données de
## l'auteur, il les retouche quand il veut. Le test les LIT (`recette.dd`) et vérifie le MÉCANISME.
##
## ⚠️⚠️ IL REDIRIGE LES SAUVEGARDES (dossier de test, slot 8, options et régions de test) : `tenter`
## fait avancer l'horloge, et une partie qui s'écrit irait écraser celle de l'auteur.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	# Le catalogue d'atelier vient de la CONFIGURATION DU PROJET (`ConfigurationPartie.dossier_artisanat`) :
	# on repart comme le jeu au démarrage, jamais de ce qu'une suite précédente a laissé.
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


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test artisanat"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## Un personnage de test : VIVANT, avec des PV, et rien d'autre (ses compétences partent à zéro).
func _perso(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## Une recette d'ESSAI, montée par le test : le mécanisme se vérifie sans toucher aux données de
## l'auteur (règle du projet). Une recette RÉUSSIE (DD nul) et une recette RATÉE (DD énorme) se
## fabriquent ainsi sans parier sur un dé.
func _recette_d_essai(ressource: String, dd: int) -> FicheArtisanat:
	# ⚠️ L'OBJET FABRIQUÉ EST PRIS AU CATALOGUE, jamais écrit ici : le test monte sa recette, mais ne
	# recopie aucun identifiant de l'auteur (règle du projet — il renomme et rééquilibre comme il veut).
	# N'importe quel objet fait l'affaire : ce qu'on mesure, c'est qu'il SORTE de l'atelier.
	var tous := CatalogueObjets.get_tous()
	var modele: FicheItem = tous[0] if not tous.is_empty() else null
	var recette := FicheArtisanat.new()
	recette.id = "recette_d_essai"
	recette.nom = "Essai"
	recette.competence = str(Competences.get_ids()[0])
	recette.niveau_requis = 0
	recette.dd = dd
	recette.heures = 0.0
	recette.ressources = [{"ressource": ressource, "quantite": 2}]
	recette.resultat = modele
	recette.quantite_resultat = 1
	return recette


## ==============================================================================
## 1. LES RECETTES DU CATALOGUE SONT COMPLÈTES
## ==============================================================================

func test_les_recettes_sont_completes() -> void:
	_debut("Chaque recette est complète et nomme des choses qui existent")
	var vues := {}
	for recette in Artisanat.get_toutes():
		var id := recette.id
		_verifier(not id.is_empty(), "Chaque recette a un identifiant")
		_verifier(not vues.has(id), "L'identifiant « %s » n'apparaît qu'une fois" % id)
		vues[id] = true
		_verifier(not recette.nom.is_empty(), "« %s » a un nom à montrer" % id)

		# La COMPÉTENCE qui l'ouvre doit exister au catalogue des compétences.
		var competence := recette.competence
		_verifier(
			GameConstants.get_ids_des_competences().has(competence),
			"« %s » s'appuie sur une compétence qui existe (%s)" % [id, competence]
		)
		_verifier(recette.dd >= 0, "« %s » a une difficulté" % id)
		_verifier(recette.heures >= 0.0, "« %s » a un temps" % id)

		# CE QU'ELLE COÛTE : chaque ligne est une ressource du camp OU un objet du catalogue — et il faut
		# que le nom écrit existe vraiment, sinon le joueur paierait du vide.
		var couts: Array[Dictionary] = recette.ressources
		_verifier(not couts.is_empty(), "« %s » coûte quelque chose" % id)
		for entree in couts:
			var cout: Dictionary = entree
			_verifier(int(cout.get("quantite", 0)) > 0, "Une ligne de coût de « %s » a une quantité" % id)
			if cout.has("ressource"):
				_verifier(
					Ressources.existe(str(cout["ressource"])),
					"La ressource « %s » de « %s » existe au camp" % [str(cout["ressource"]), id]
				)
			elif cout.has("objet"):
				_verifier(
					CatalogueObjets.trouver(str(cout["objet"])) != null,
					"L'objet « %s » de « %s » existe au catalogue" % [str(cout["objet"]), id]
				)
			else:
				echecs.append("Une ligne de coût de « %s » n'est ni une ressource ni un objet" % id)

		# CE QUI SORT : un objet du catalogue, et lui aussi doit exister.
		_verifier(recette.resultat != null, "« %s » dit ce qu'elle fabrique" % id)
		if recette.resultat != null:
			_verifier(
				CatalogueObjets.trouver(recette.resultat.id) != null,
				"« %s » fabrique un objet qui existe (%s)" % [id, recette.resultat.id]
			)
			_verifier(recette.quantite_resultat > 0, "« %s » en fabrique au moins un" % id)
	_fin("Chaque recette est complète et nomme des choses qui existent")


## ==============================================================================
## 2. QUI OUVRE UNE RECETTE
## ==============================================================================

func test_la_recette_s_ouvre_au_niveau_demande() -> void:
	_debut("Une recette s'ouvre au total de compétence qu'elle demande")
	var novice := _perso("Novice")
	# ⚠️ ON NE RECOPIE AUCUN SEUIL : on compare au chiffre de la recette elle-même (un personnage de
	# zéro compétence l'ouvre si et seulement si elle ne demande rien).
	for recette in Artisanat.get_toutes():
		var demande := Artisanat.get_niveau_requis(recette)
		_egal(
			Artisanat.est_debloquee(recette, novice), demande <= 0,
			"« %s » (qui demande %d) s'ouvre ou non pour un personnage sans compétence" % [recette.id, demande]
		)

	# Sans personne qui l'a débloquée, l'équipe ne la voit pas, et il n'y a pas de fabricant.
	var membres: Array[FicheEntite] = [novice]
	for recette in Artisanat.get_toutes():
		if Artisanat.get_niveau_requis(recette) > 0:
			_egal(
				Artisanat.get_fabricant(recette, membres), null,
				"Personne ne fabrique « %s » sans le niveau" % recette.id
			)
	_fin("Une recette s'ouvre au total de compétence qu'elle demande")


## ==============================================================================
## 2 bis. QUI PEUT FABRIQUER QUOI
## ==============================================================================

## ⭐⭐⭐ LES DEUX QUESTIONS QUE LE CAMP POSE DEPUIS QUE SA LISTE SE DÉROULE (demande de l'auteur,
## 9 déc. 2026) : « que sait faire celui-là ? » (get_recettes_de) et « qui a quelque chose à fabriquer ? »
## (get_fabricants) — la seconde n'étant que l'union des premières, sans doublon.
##
## ⚠️ CE TEST LIT LE CATALOGUE : il ne recopie ni recette, ni compétence, ni niveau requis. Il prend la
## recette la MOINS exigeante, et donne au personnage les points qu'il faut pour l'ouvrir — en les
## DEMANDANT à la règle, puisque le total passe par la caractéristique et dépend donc du système de règles.
func test_qui_peut_fabriquer_quoi() -> void:
	_debut("Un personnage ne montre que ses recettes, et l'équipe que ses fabricants")
	var toutes := Artisanat.get_toutes()
	_verifier(not toutes.is_empty(), "Le catalogue porte des recettes")
	if toutes.is_empty():
		_fin("Un personnage ne montre que ses recettes, et l'équipe que ses fabricants")
		return

	var doue := _perso("Doué")
	var nul := _perso("Nul")
	var membres: Array[FicheEntite] = [doue, nul]

	# ⚠️ Une recette qui ne demande RIEN s'ouvrirait à tout le monde (l'auteur en ajoutera peut-être une) :
	# le test lit donc le catalogue au lieu de supposer que toutes exigent quelque chose.
	var gratuite := false
	var visee: FicheArtisanat = null
	for recette in toutes:
		if Artisanat.get_niveau_requis(recette) <= 0:
			gratuite = true
		if visee == null or Artisanat.get_niveau_requis(recette) < Artisanat.get_niveau_requis(visee):
			visee = recette

	_egal(
		Artisanat.get_recettes_de(nul).is_empty(), not gratuite,
		"Sans compétence, on ne sait rien faire — sauf ce qui ne demande rien"
	)
	_egal(Artisanat.get_recettes_de(null).size(), 0, "Un personnage absent n'a aucune recette")

	# ⭐ LES POINTS QU'IL FAUT POUR OUVRIR LA RECETTE LA MOINS EXIGEANTE : on les cherche, on ne les écrit pas.
	var competence := Artisanat.get_competence(visee)
	var points := 0
	while not Artisanat.est_debloquee(visee, doue) and points < 100:
		points += 1
		doue._poser_competence(competence, points)
	_verifier(
		Artisanat.est_debloquee(visee, doue),
		"En donnant des points en « %s », « %s » s'ouvre (%d point(s))" % [
			competence, visee.id, points
		]
	)

	# CE QU'IL SAIT FAIRE : celle-là — et celui qui n'a rien appris ne l'a que si elle ne demande rien.
	_verifier(Artisanat.get_recettes_de(doue).has(visee), "Elle est bien à lui")
	_egal(Artisanat.get_recettes_de(nul).has(visee), gratuite, "…et l'autre ne l'a pas")

	# QUI A QUELQUE CHOSE À FAIRE : lui, et le second seulement s'il peut ouvrir quelque chose.
	var attendus: Array[FicheEntite] = [doue]
	if gratuite:
		attendus.append(nul)
	_egal(Artisanat.get_fabricants(membres), attendus, "L'équipe n'annonce que ceux qui savent faire")

	# ⭐⭐⭐ UNE SEULE SOURCE DE VÉRITÉ : la question de l'équipe est exactement l'union de celles de ses
	# fabricants. C'est ce qui garantit que l'option du camp et la liste déroulée ne peuvent pas diverger.
	var union: Array[FicheArtisanat] = []
	for fabricant in Artisanat.get_fabricants(membres):
		for recette in Artisanat.get_recettes_de(fabricant):
			if not union.has(recette):
				union.append(recette)
	_egal(Artisanat.get_recettes_possibles(membres), union, "Les recettes de l'équipe sont l'union des leurs")
	_verifier(Artisanat.get_recettes_possibles(membres).has(visee), "…et la recette ouverte s'y trouve")
	_fin("Un personnage ne montre que ses recettes, et l'équipe que ses fabricants")


## ==============================================================================
## 2 ter. LE DOSSIER VIENT DE LA CONFIGURATION — ET VIDE VEUT DIRE « DÉSACTIVÉ »
## ==============================================================================

## Demande de l'auteur : les recettes sont des `FicheArtisanat` rangées dans un dossier que la PARTIE
## déclare (`ConfigurationPartie.dossier_artisanat`) ; un dossier VIDE désactive l'artisanat. C'est la seule
## exception à la règle « vide = tout ce que le moteur propose » : pas de repli sur le code.
func test_le_dossier_de_la_configuration_fait_le_catalogue() -> void:
	_debut("Le dossier de la configuration fait les recettes, et un dossier vide désactive l'artisanat")
	var active := ConfigurationPartie.get_active()
	var copie := active.duplicate() as ConfigurationPartie
	ConfigurationPartie.active = copie
	_verifier(not copie.dossier_artisanat.strip_edges().is_empty(), "La configuration chargée déclare un dossier d'artisanat")
	var toutes := Artisanat.get_toutes()
	_verifier(not toutes.is_empty(), "Le dossier déclaré donne le catalogue des recettes")
	_verifier(Artisanat.get_dossier() == copie.dossier_artisanat.strip_edges(), "Artisanat lit le dossier de la partie")
	var identifiant := toutes[0].id if not toutes.is_empty() else ""

	copie.dossier_artisanat = ""
	_egal(Artisanat.get_toutes().size(), 0, "Un dossier vide DÉSACTIVE l'artisanat : aucune recette")
	_egal(Artisanat.get_fabricants([_perso("Artisan")]).size(), 0, "…et plus personne n'a de recette à fabriquer")
	_egal(Artisanat.get_recette(identifiant), null, "…aucune recette n'est retrouvée par son identifiant")

	# On rend la configuration du projet intacte.
	SocleDuProjet.rendre()
	_fin("Le dossier de la configuration fait les recettes, et un dossier vide désactive l'artisanat")


## ==============================================================================
## 3. LE GESTE : RÉUSSIR, RATER — ET PAYER DANS LES DEUX CAS
## ==============================================================================

func test_un_craft_rate_consomme_quand_meme() -> void:
	_debut("Un craft raté consomme quand même ses ressources")
	_isoler_sauvegardes()
	var ressource := str(Ressources.get_ids()[0])
	var artisan := _perso("Artisan")
	var membres: Array[FicheEntite] = [artisan]

	# ——— RATÉ (une difficulté qu'aucun dé ne peut atteindre) ———
	var ratee := _recette_d_essai(ressource, 9999)
	GameState.ajouter_ressource(ressource, 10)
	var avant := GameState.get_ressource(ressource)
	var objets_avant := artisan.inventaire.size()
	var fabrication := Artisanat.tenter(artisan, ratee, membres)
	_verifier(not bool(fabrication["reussi"]), "Une difficulté hors de portée échoue")
	_egal(
		GameState.get_ressource(ressource), avant - 2,
		"…et les ressources sont PERDUES quand même (c'est la règle)"
	)
	_egal(artisan.inventaire.size(), objets_avant, "…et rien n'est fabriqué")

	# ——— RÉUSSI (une difficulté que tout dé atteint) ———
	var reussie := _recette_d_essai(ressource, 0)
	GameState.ajouter_ressource(ressource, 10)
	var avant_reussi := GameState.get_ressource(ressource)
	var seconde := Artisanat.tenter(artisan, reussie, membres)
	_verifier(bool(seconde["reussi"]), "Une difficulté nulle réussit")
	_egal(GameState.get_ressource(ressource), avant_reussi - 2, "…et le matériel est bien dépensé")
	_egal(artisan.inventaire.size(), objets_avant + 1, "…et l'objet sort de l'atelier")

	# ——— SANS DE QUOI PAYER : on ne consomme RIEN, et on le dit ———
	var pauvre := _perso("Pauvre")
	GameState.ajouter_ressource(ressource, -GameState.get_ressource(ressource))
	var vide := GameState.get_ressource(ressource)
	var refus := Artisanat.tenter(pauvre, reussie, [pauvre] as Array[FicheEntite])
	_verifier(not bool(refus["reussi"]), "Sans matériel, on ne fabrique pas")
	_egal(GameState.get_ressource(ressource), vide, "…et la bourse ne bouge pas")
	_rendre_les_sauvegardes()
	_fin("Un craft raté consomme quand même ses ressources")
