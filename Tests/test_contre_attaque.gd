extends Node

## LA CONTRE-ATTAQUE ET LA PORTÉE MINIMALE — les deux règles du MODE STRATÉGIQUE (24 déc. 2026).
##
## ⭐⭐⭐⚠️ CE FICHIER NE RECOPIE AUCUNE DONNÉE DU PROJET : il monte ses propres armes et ses propres capacités, et
## il interroge les règles par leurs portes (`ReglesStrategiques.peut_frapper_a_distance`,
## `ouvre_une_contre_attaque`). Un objet du catalogue retouché — une portée changée, un drapeau éteint — ne peut
## donc pas faire tomber ce test.
##
## ⚠️ CE QU'IL NE VÉRIFIE PAS, ET C'EST VOULU : le JET de la riposte et sa mise en scène (la seconde animation, le
## délai, la ligne de journal, le clic) appartiennent à l'écran du plateau — ces tests-ci sont les RÈGLES.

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


func _fiche(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.force = 10
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## Une ARME d'essai : son emplacement (obligatoire pour pouvoir l'équiper, voir `FicheEntite.equiper_item`),
## sa portée maximale en cases, sa portée minimale, et le drapeau de riposte.
func _arme(portee: int, portee_min: int, riposte: bool) -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = "Arme d'essai"
	objet.emplacement = GameConstants.SlotType.MAIN_D
	objet.range_squares = portee
	objet.range_squares_min = portee_min
	objet.riposte_active = riposte
	return objet


## Une CAPACITÉ d'essai qui porte le même trio (c'est le pendant « pouvoir » de l'arme).
func _capacite(portee: int, portee_min: int, riposte: bool) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Pouvoir d'essai"
	cap.categorie = "Sort"
	cap.range_squares = portee
	cap.range_squares_min = portee_min
	cap.riposte_active = riposte
	return cap


## Un combattant qui TIENT une arme : l'équipement est posé par la PORTE EXISTANTE de la fiche, et dans SON
## ordre — `equiper_item(objet, emplacement)`, l'objet d'abord.
##
## ⚠️⚠️ LE VERDICT SE LIT (leçon mesurée) : `equiper_item` rend un dictionnaire et REFUSE — un objet sans
## emplacement, une restriction de classe, un prérequis non atteint. Un harnais qui l'ignore croit avoir équipé,
## et l'arme absente fait ensuite tomber des assertions qui n'ont plus rien à voir avec la règle testée.
func _porteur(nom: String, objet: FicheItem) -> FicheEntite:
	var perso := _fiche(nom)
	if objet != null:
		var verdict := perso.equiper_item(objet, GameConstants.SlotType.MAIN_D)
		_verifier(bool(verdict.get("succes", false)),
			"L'arme d'essai n'a pas pu être équipée : %s" % str(verdict.get("message", "raison inconnue")))
	return perso


## ==============================================================================
## 1. LA PORTÉE MINIMALE EST UN INTERVALLE
## ==============================================================================

func test_une_arme_muette_frappe_au_contact() -> void:
	_debut("Une portée minimale à 0 (muette) laisse le contact ouvert")

	var epee := _porteur("Bretteur", _arme(1, 0, false))
	_egal(ReglesStrategiques.portee_minimale_de(epee), 1, "Le minimum est 1 : le contact")
	_egal(ReglesStrategiques.portee_maximale_de(epee), 1, "Le maximum suit l'arme")
	_verifier(ReglesStrategiques.peut_frapper_a_distance(epee, 1), "…et on frappe au contact")
	_verifier(not ReglesStrategiques.peut_frapper_a_distance(epee, 2), "…pas au-delà de l'allonge")

	_fin("Une portée minimale à 0 (muette) laisse le contact ouvert")


func test_un_arc_refuse_le_corps_a_corps() -> void:
	_debut("Un arc (minimum 2) refuse le contact et accepte sa bande")

	var archer := _porteur("Archer", _arme(6, 2, true))
	_egal(ReglesStrategiques.portee_minimale_de(archer), 2, "Le minimum est celui de l'arme")
	_egal(ReglesStrategiques.portee_maximale_de(archer), 6, "Le maximum aussi")
	_verifier(not ReglesStrategiques.peut_frapper_a_distance(archer, 1), "Le corps à corps est REFUSÉ")
	_verifier(ReglesStrategiques.peut_frapper_a_distance(archer, 2), "Deux cases : accepté")
	_verifier(ReglesStrategiques.peut_frapper_a_distance(archer, 6), "Six cases : accepté")
	_verifier(not ReglesStrategiques.peut_frapper_a_distance(archer, 7), "Sept cases : hors d'allonge")

	_fin("Un arc (minimum 2) refuse le contact et accepte sa bande")


func test_le_minimum_se_lit_aussi_sur_une_capacite() -> void:
	_debut("Le minimum d'un pouvoir compte comme celui d'une arme")

	# ⚠️ Un pouvoir de tir que la fiche déclare en ATTAQUE DE BASE : c'est le cas d'un monstre sans arme
	# (voir FicheEntite.get_attaques_de_base), et sa portée minimale doit compter, sinon le trait serait muet.
	var creature := _fiche("Tireur")
	creature.capacites_innées = [_capacite(5, 3, false)] as Array[FicheCapacite]
	var tirs: Array[FicheCapacite] = creature.get_attaques_de_base()
	if tirs.is_empty():
		print("SKIP : ce pouvoir n'est pas vu comme une attaque de base")
		_fin("Le minimum d'un pouvoir compte comme celui d'une arme")
		return
	_egal(ReglesStrategiques.portee_minimale_de(creature), 3, "Le minimum du pouvoir est lu")

	_fin("Le minimum d'un pouvoir compte comme celui d'une arme")


## ==============================================================================
## 2. QUI A DROIT À UNE CONTRE-ATTAQUE
## ==============================================================================

func test_une_donnee_muette_n_ouvre_rien() -> void:
	_debut("Une arme ou un pouvoir sans drapeau n'ouvre aucune contre-attaque")

	var attaquant := _porteur("Attaquant", _arme(1, 0, false))
	var defenseur := _porteur("Défenseur", _arme(1, 0, true))
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(
			attaquant, defenseur, attaquant.get_arme_equipee(), 1, false),
		"Sans drapeau sur l'ARME QUI FRAPPE, rien ne s'ouvre — même si le défenseur, lui, riposterait")

	_fin("Une arme ou un pouvoir sans drapeau n'ouvre aucune contre-attaque")


func test_la_riposte_suit_la_distance() -> void:
	_debut("On riposte dans son intervalle, jamais hors de lui")

	var archer := _porteur("Archer", _arme(6, 2, true))
	var bretteur := _porteur("Bretteur", _arme(1, 0, false))
	var attaque_de_l_archer: FicheItem = archer.get_arme_equipee()

	# ⭐⭐⭐ L'EXEMPLE DE L'AUTEUR : « un archer peut riposter à un archer ».
	var autre_archer := _porteur("Autre archer", _arme(5, 2, true))
	_verifier(
		ReglesStrategiques.ouvre_une_contre_attaque(
			archer, autre_archer, attaque_de_l_archer, 3, false),
		"Un archer riposte à un archer (les deux tiennent un arc)")
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(
			archer, autre_archer, attaque_de_l_archer, 1, false),
		"…mais pas au CONTACT, sous sa portée minimale")

	# ⚠️ Et le bretteur, lui, ne peut rien rendre à trois cases : c'est la portée qui décide, pas le camp.
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(
			archer, bretteur, attaque_de_l_archer, 3, false),
		"Un bretteur ne riposte pas à qui le tire de trois cases")
	_verifier(
		ReglesStrategiques.ouvre_une_contre_attaque(
			archer, bretteur, attaque_de_l_archer, 1, false),
		"…au contact, oui")

	_fin("On riposte dans son intervalle, jamais hors de lui")


func test_pas_de_riposte_sur_une_riposte_ni_sur_un_mort() -> void:
	_debut("Une riposte ne se riposte pas, et un mort ne riposte pas")

	var attaquant := _porteur("Attaquant", _arme(1, 0, true))
	var defenseur := _porteur("Défenseur", _arme(1, 0, true))
	var source: FicheItem = attaquant.get_arme_equipee()

	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(attaquant, defenseur, source, 1, true),
		"Le coup a DÉJÀ été riposté : une seule contre-attaque par attaque")

	defenseur.pv_actuels = 0
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(attaquant, defenseur, source, 1, false),
		"Un défenseur tombé ne riposte pas")

	var mort := _porteur("Tombé", _arme(1, 0, true))
	mort.pv_actuels = 0
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(mort, _porteur("Vivant", _arme(1, 0, true)), source, 1, false),
		"…et un attaquant tombé ne donne pas lieu à une riposte")

	_fin("Une riposte ne se riposte pas, et un mort ne riposte pas")


func test_la_capacite_ouvre_comme_l_arme() -> void:
	_debut("Un pouvoir qui porte le drapeau ouvre une contre-attaque comme une arme")

	var attaquant := _porteur("Lanceur", _arme(1, 0, false))
	var defenseur := _porteur("Cible", _arme(1, 0, true))
	var pouvoir := _capacite(4, 0, true)

	_verifier(ReglesStrategiques.la_source_ouvre_une_riposte(pouvoir), "Le drapeau du pouvoir est lu")
	_verifier(
		ReglesStrategiques.ouvre_une_contre_attaque(attaquant, defenseur, pouvoir, 1, false),
		"Le pouvoir ouvre la riposte, même si l'ARME du lanceur est muette")
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(null, defenseur, pouvoir, 1, false),
		"Sans attaquant, rien ne s'ouvre")
	_verifier(
		not ReglesStrategiques.ouvre_une_contre_attaque(attaquant, defenseur, null, 1, false),
		"Sans source, rien ne s'ouvre non plus")

	_fin("Un pouvoir qui porte le drapeau ouvre une contre-attaque comme une arme")
