extends Node

## LE JET D'ATTAQUE D'UN PIÈGE (`FichePiege.jet_attaque`, `bonus_attaque`, `defense_ciblee`).
##
## Certains pièges ne forcent pas un jet de sauvegarde : ils ATTAQUENT (des dards projetés, une lame qui
## jaillit). Ce qui est vérifié ici :
##  • la fiche porte le groupe « Jet d'attaque » avec ses défauts, et `CaseDonjon` le lit sur la fiche
##    comme sur le piège porté par un placeable — une case écrite à l'ancienne n'en a pas ;
##  • le MÉCANISME : une cible RATÉE ne reçoit ni les effets ni l'état, une cible TOUCHÉE reçoit tout,
##    et les champs de la fiche arrivent bien jusqu'aux règles (règles doublées = déterministe) ;
##  • le GROUPE « Jet d'attaque » est d20 SEULEMENT : en d100, un piège qui attaque porte une
##    `FichePiege.capacite_d100` (un pouvoir du classeur qui gère l'attaque ET l'effet — voir
##    `Tests/test_piege_capacite_d100.gd`) et ce groupe n'y est pas lu. Aucune valeur du
##    catalogue n'est écrite ici : la défense attendue se DÉDUIT des règles.

var echecs: Array[String] = []


## Des règles doublées : elles répondent toujours TOUCHE, et notent ce que la source a transmis.
class ReglesDuPiegeQuiTouche extends ReglesCombat:
	var bonus_vu: int = 0
	var defense_vue: String = ""
	var appels: int = 0

	func resoudre_attaque_du_piege(_defenseur: FicheEntite, bonus_attaque: int = 0,
			defense_ciblee: String = "classe_armure") -> ResultatAttaque:
		appels += 1
		bonus_vu = bonus_attaque
		defense_vue = defense_ciblee
		var resultat := ResultatAttaque.new()
		resultat.issue = ResultatAttaque.Issue.TOUCHE
		resultat.jet = 10
		resultat.attaque = resultat.jet + bonus_attaque
		resultat.defense = 10
		return resultat


## Et celles-ci répondent toujours RATÉ.
class ReglesDuPiegeQuiRate extends ReglesCombat:
	var appels: int = 0

	func resoudre_attaque_du_piege(_defenseur: FicheEntite, bonus_attaque: int = 0,
			_defense_ciblee: String = "classe_armure") -> ResultatAttaque:
		appels += 1
		var resultat := ResultatAttaque.new()
		resultat.issue = ResultatAttaque.Issue.RATE
		resultat.jet = 1
		resultat.attaque = resultat.jet + bonus_attaque
		resultat.defense = 10
		return resultat


func _init() -> void:
	print("--- Le jet d'attaque d'un piège ---")
	test_la_fiche_porte_le_jet_d_attaque()
	test_la_case_lit_le_jet_d_attaque()
	test_une_cible_ratee_ne_recoit_rien()
	test_une_cible_touchee_recoit_tout()
	test_sans_jet_d_attaque_le_piege_frappe_comme_avant()
	test_le_d20_juge_le_jet_contre_la_defense_visee()
	test_en_d100_le_groupe_jet_d_attaque_n_est_pas_lu()
	print("--- fin ---")


func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
		return
	echecs.append(message)
	push_error("  ✗ " + message)
	assert(condition, message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	_verifier(valeur == attendu, "%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _un_membre(nom: String, pv: int = 60) -> FicheEntite:
	var membre := FicheEntite.new()
	membre.nom = nom
	membre.pv_max = pv
	membre.pv_actuels = pv
	membre.force = 12
	membre.dexterite = 12
	membre.constitution = 12
	membre.intelligence = 12
	membre.sagesse = 12
	membre.chance = 12
	return membre


func _deux_membres() -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	equipe.append(_un_membre("Ragnar"))
	equipe.append(_un_membre("Vesper"))
	return equipe


## Un identifiant d'état PRIS AU CATALOGUE (jamais écrit en dur : la donnée peut changer).
func _un_identifiant_d_etat() -> String:
	var ids := Statuts.get_ids_des_fichiers()
	return str(ids[0]) if not ids.is_empty() else ""


## Un piège qui ATTAQUE : des dégâts fixes (déterministes) et un état porté par l'effet.
func _un_piege_qui_attaque(statut: String) -> FichePiege:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = "4"
	if not statut.is_empty():
		# ⚠️ L'état VIT SUR L'EFFET (`statuts_infliges`) : la fiche du piège n'a plus de `statut_inflige`.
		effet.statuts_infliges = PackedStringArray([statut])
	var piege := FichePiege.new()
	piege.nom = "Dards projetés"
	piege.jet_attaque = true
	piege.bonus_attaque = 5
	piege.defense_ciblee = "reflexe"
	piege.effets_piege.append(effet)
	return piege


func test_la_fiche_porte_le_jet_d_attaque() -> void:
	var neuve := FichePiege.new()
	_verifier(not neuve.jet_attaque, "Un piège neuf ne fait pas de jet d'attaque (le défaut)")
	_egal(neuve.bonus_attaque, 0, "…et son bonus de toucher est 0")
	_egal(neuve.defense_ciblee, "classe_armure", "…et il vise la classe d'armure par défaut")

	var arme := _un_piege_qui_attaque("")
	_verifier(arme.jet_attaque, "La fiche déclare son jet d'attaque")
	_egal(arme.bonus_attaque, 5, "Son bonus de toucher se lit")
	_egal(arme.defense_ciblee, "reflexe", "Sa défense visée se lit")


func test_la_case_lit_le_jet_d_attaque() -> void:
	var piege := _un_piege_qui_attaque("")
	_verifier(CaseDonjon.jet_attaque_du_piege(piege), "Une FichePiege seule : le jet d'attaque se lit")
	_egal(CaseDonjon.get_bonus_attaque_du_piege(piege), piege.bonus_attaque,
		"…avec le bonus de la fiche")
	_egal(CaseDonjon.get_defense_ciblee_du_piege(piege), piege.defense_ciblee,
		"…et la défense qu'elle vise")

	# Le piège PORTÉ par un placeable : le même jet, lu à travers la case.
	var coffre := FichePlaceable.new()
	coffre.id = "coffre_a_dards"
	coffre.trap = piege
	_verifier(CaseDonjon.jet_attaque_du_piege(coffre),
		"Un placeable piégé : le jet d'attaque de SA fiche de piège se lit")
	_egal(CaseDonjon.get_bonus_attaque_du_piege(coffre), piege.bonus_attaque,
		"…avec son bonus")
	_egal(CaseDonjon.get_defense_ciblee_du_piege(coffre), piege.defense_ciblee,
		"…et sa défense visée")

	# L'ancienne forme (un dictionnaire écrit à la main) n'a pas de jet d'attaque.
	var ancienne := { "type": "PIEGE", "difficulte": 12 }
	_verifier(not CaseDonjon.jet_attaque_du_piege(ancienne),
		"Une case écrite à la main ne fait pas de jet d'attaque")
	_egal(CaseDonjon.get_bonus_attaque_du_piege(ancienne), 0, "…son bonus est 0")
	_egal(CaseDonjon.get_defense_ciblee_du_piege(ancienne), "classe_armure",
		"…et sa défense visée reste la classe d'armure")


func test_une_cible_ratee_ne_recoit_rien() -> void:
	var statut := _un_identifiant_d_etat()
	if statut.is_empty():
		_verifier(false, "Aucun état du catalogue pour éprouver l'état d'un piège raté")
		return
	var piege := _un_piege_qui_attaque(statut)
	var equipe := _deux_membres()
	var regles := ReglesDuPiegeQuiRate.new()

	var recit := Piege.declencher(piege, equipe, regles)
	_egal(regles.appels, equipe.size(),
		"Le piège attaque CHAQUE cible de la troupe, une fois chacune")
	for membre in equipe:
		_egal(membre.pv_actuels, membre.pv_max,
			"%s n'encaisse rien : le piège l'a raté" % membre.nom)
		_verifier(not membre.a_le_statut(statut),
			"%s ne reçoit pas non plus l'état du piège raté" % membre.nom)
	_verifier(recit.size() >= equipe.size(),
		"Le récit dit le raté pour chaque cible (%d phrases)" % recit.size())
	_verifier(str(recit).contains(piege.nom), "…en nommant le piège")


func test_une_cible_touchee_recoit_tout() -> void:
	var statut := _un_identifiant_d_etat()
	if statut.is_empty():
		_verifier(false, "Aucun état du catalogue pour éprouver l'état d'un piège touché")
		return
	var piege := _un_piege_qui_attaque(statut)
	var equipe := _deux_membres()
	var regles := ReglesDuPiegeQuiTouche.new()

	var recit := Piege.declencher(piege, equipe, regles)
	_egal(regles.appels, equipe.size(), "Le piège attaque chaque cible")
	_egal(regles.bonus_vu, piege.bonus_attaque,
		"⭐⭐ Le bonus de toucher de la FICHE arrive jusqu'aux règles")
	_egal(regles.defense_vue, piege.defense_ciblee,
		"⭐⭐ La défense visée par la FICHE arrive jusqu'aux règles")
	for membre in equipe:
		_verifier(membre.pv_actuels < membre.pv_max,
			"%s encaisse l'effet du piège qui l'a touché (%d → %d PV)"
			% [membre.nom, membre.pv_max, membre.pv_actuels])
		_verifier(membre.a_le_statut(statut),
			"…et reçoit l'état que le piège inflige")
	_verifier(recit.size() >= equipe.size(),
		"Le récit raconte ce que chaque cible a encaissé (%d phrases)" % recit.size())
	var texte_recit := "\n".join(PackedStringArray(recit))
	_verifier(texte_recit.contains("%s 10" % Traduction.texte("COMBAT_LOG_MOT_DU_JET")),
		"⭐⭐ Le jet d'ATTAQUE du piège qui TOUCHE est écrit, avec son dé (Jet 10) : « %s »" % texte_recit)
	_verifier(texte_recit.contains("15"),
		"…et son score d'attaque (10 + bonus 5 = 15) se lit aussi")


func test_sans_jet_d_attaque_le_piege_frappe_comme_avant() -> void:
	var piege := _un_piege_qui_attaque("")
	piege.jet_attaque = false
	var equipe := _deux_membres()
	var regles := ReglesDuPiegeQuiRate.new()

	Piege.declencher(piege, equipe, regles)
	_egal(regles.appels, 0,
		"Un piège sans jet d'attaque ne demande rien aux règles")
	for membre in equipe:
		_verifier(membre.pv_actuels < membre.pv_max,
			"%s encaisse quand même : ses effets s'appliquent comme avant" % membre.nom)


func test_le_d20_juge_le_jet_contre_la_defense_visee() -> void:
	var regles := ReglesD20.new()
	var cible := _un_membre("La cible")
	var bonus := 7

	var sur_ca: ResultatAttaque = regles.resoudre_attaque_du_piege(cible, bonus, "classe_armure")
	_verifier(sur_ca.valide, "Le d20 juge le jet d'attaque d'un piège")
	_verifier(sur_ca.jet >= 1 and sur_ca.jet <= ReglesD20.DE_TOUCHE,
		"Le dé est un d20 (%d)" % sur_ca.jet)
	_egal(sur_ca.attaque, sur_ca.jet + bonus, "Le score d'attaque est le dé plus le bonus du piège")
	_egal(sur_ca.defense, regles.valeur_defense(cible),
		"Contre la classe d'armure de la cible (déduite des règles)")
	_verifier(sur_ca.issue != ResultatAttaque.Issue.ECHEC_CRITIQUE or sur_ca.jet == 1,
		"Un échec critique ne sort que sur le dé le plus bas")
	var touche_attendue: bool = sur_ca.jet == ReglesD20.DE_TOUCHE or sur_ca.attaque >= sur_ca.defense
	if sur_ca.jet != ReglesD20.ECHEC_AUTOMATIQUE:
		_egal(sur_ca.a_touche(), touche_attendue,
			"Le verdict suit la règle du d20 : 20 naturel ou score ≥ défense")

	# Les trois défenses de sauvegarde : 10 + la sauvegarde de la fiche, comme pour une capacité.
	for defense in ReglesD20.DEFENSES_DE_SAUVEGARDE:
		var sur_sauvegarde: ResultatAttaque = regles.resoudre_attaque_du_piege(cible, bonus, defense)
		_egal(sur_sauvegarde.defense, regles.valeur_defense_de_sauvegarde(cible, defense),
			"Visée « %s » : la défense vaut 10 + la sauvegarde (déduite de la fiche)" % defense)

	var morte := _un_membre("La morte")
	morte.pv_actuels = 0
	var sur_morte: ResultatAttaque = regles.resoudre_attaque_du_piege(morte, bonus)
	_verifier(not sur_morte.valide,
		"Une cible morte ne reçoit pas de jet d'attaque : le résultat est non valide")


## En d100, le groupe « Jet d'attaque » n'est PAS lu : un piège qui attaque passe par sa `capacite_d100`
## (voir `Tests/test_piege_capacite_d100.gd`). Le d100 ne surcharge donc plus `resoudre_attaque_du_piege`.
func test_en_d100_le_groupe_jet_d_attaque_n_est_pas_lu() -> void:
	var regles := ReglesD100.new()
	var cible := _un_membre("La cible")
	var resultat: ResultatAttaque = regles.resoudre_attaque_du_piege(cible, 40)
	_verifier(not resultat.valide,
		"Le d100 ne juge pas le jet d'attaque d20 d'un piège : sa capacité gère l'attaque et l'effet")
	_egal(ReglesD100.new().resoudre_attaque_du_piege(null).valide, false,
		"…et la méthode du socle reste la même sans cible")

	# Même branché sur un piège qui déclare le groupe d20, la résolution d100 ne l'utilise pas : une cible
	# vivante encaisse ses effets sans qu'un jet d'attaque soit jugé.
	var piege := _un_piege_qui_attaque("")
	var equipe := _deux_membres()
	var recit := Piege.declencher(piege, equipe, regles)
	_egal(recit.size() >= equipe.size(), true,
		"Un piège d100 sans capacité applique ses effets (les dégâts de l'effet, sans jet d'attaque d20)")
