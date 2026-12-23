extends Node

## LES PIÈGES DE CASE (Engine/combat/piege.gd) : les dégâts (mitigés comme partout ailleurs),
## l'état infligé, et le choix des victimes. Le « une seule fois » vit dans l'écran de
## donjon (GameState.pieges_declenches), qui est vérifié ici aussi.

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


func _creer_perso(nom_perso: String, pv: int = 40) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.pv_max = pv
	perso.pv_actuels = pv
	perso.force = 10
	perso.classe_armure = 10
	return perso


func _deux_aventuriers() -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	equipe.append(_creer_perso("Ragnar"))
	equipe.append(_creer_perso("Mélisande"))
	return equipe


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test pièges"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. CE QUE FAIT UN PIÈGE
## ==============================================================================

func test_declenchement() -> void:
	_debut("Un piège blesse, empoisonne, et suit les défenses de ses victimes")

	var equipe := _deux_aventuriers()
	var flechettes := {
		"type": "PIEGE",
		"degats": "4",
		"type_degats": GameConstants.TypeDegats.PERFORANT,
		"statut_inflige": "ongoing",
		"message": "Une dalle s'enfonce : une volée de fléchettes jaillit des murs !"
	}

	var recit := Piege.declencher(flechettes, equipe)
	_verifier(not recit.is_empty(), "Le piège raconte quelque chose")
	_egal(str(recit[0]), str(flechettes["message"]), "…et d'abord son message")
	_egal(equipe[0].pv_actuels, 36, "Tout le monde encaisse les 4 dégâts")
	_egal(equipe[1].pv_actuels, 36, "…y compris le second")
	_verifier(equipe[0].a_le_statut("ongoing"), "Et le piège fait saigner")
	_verifier(
		str(recit).contains("4 dégâts"),
		"Le compte rendu annonce les dégâts : %s" % str(recit)
	)

	# Mêmes défenses que partout ailleurs : une résistance annule les dégâts
	var blinde := _deux_aventuriers()
	blinde[0].reduction[GameConstants.TypeDegats.PERFORANT] = 4
	var resistant := { "type": "PIEGE", "degats": "4", "type_degats": GameConstants.TypeDegats.PERFORANT }
	Piege.declencher(resistant, blinde)
	_egal(blinde[0].pv_actuels, 40, "4 de réduction contre 4 dégâts : rien ne passe")
	_egal(blinde[1].pv_actuels, 36, "…mais le second, sans réduction, encaisse")

	# Sans formule de dégâts, il ne reste que le message (un piège purement narratif)
	var muet := { "type": "PIEGE", "message": "Un filet tombe du plafond, sans plus." }
	var intacte := _deux_aventuriers()
	var recit_muet := Piege.declencher(muet, intacte)
	_egal(intacte[0].pv_actuels, 40, "Un piège sans dégâts ne blesse pas")
	_egal(recit_muet.size(), 1, "…il ne reste que sa phrase")

	# Un piège vide ou sans victime ne casse rien
	_egal(Piege.declencher({}, intacte).size(), 0, "Un piège vide ne dit rien")
	_egal(Piege.declencher(flechettes, []).size(), 0, "Sans personne, il ne se passe rien")

	_fin("Un piège blesse, empoisonne, et suit les défenses de ses victimes")


## ==============================================================================
## 2. QUI DÉCLENCHE LE PIÈGE
## ==============================================================================

func test_cibles_du_piege() -> void:
	_debut("Un piège peut viser toute la troupe, ou un seul membre au hasard")

	var equipe := _deux_aventuriers()
	_egal(Piege.get_cibles({}, equipe).size(), 2, "Par défaut, le piège prend tout le monde")
	_egal(
		Piege.get_cibles({ "cible": GameConstants.Target.ALLY }, equipe).size(), 1,
		"…ou une seule victime quand la case le demande"
	)

	# Sur trente déclenchements, ce n'est pas toujours le même qui marche dessus
	var victimes := {}
	for i in range(30):
		var cibles := Piege.get_cibles({ "cible": GameConstants.Target.ALLY }, equipe)
		if not cibles.is_empty():
			victimes[cibles[0].nom] = true
	_verifier(victimes.size() > 1, "Le sort désigne tantôt l'un, tantôt l'autre (%s)" % str(victimes.keys()))

	# Les morts ne marchent plus dessus
	var tombes := _deux_aventuriers()
	tombes[0].pv_actuels = 0
	var restants := Piege.get_cibles({}, tombes)
	_egal(restants.size(), 1, "Un mort n'est pas victime d'un piège")
	_egal(restants[0].nom, "Mélisande", "…c'est le vivant qui trinque")
	_egal(Piege.get_cibles({}, [tombes[0]]).size(), 0, "Si tout le monde est tombé, rien ne se passe")

	_fin("Un piège peut viser toute la troupe, ou un seul membre au hasard")


## ==============================================================================
## 3. UN PIÈGE NE REPIQUE PAS (la mémoire de l'écran de donjon)
## ==============================================================================

func test_memoire_des_pieges() -> void:
	_debut("La liste des pièges déclenchés vit dans la partie et se sauvegarde")

	_isoler_sauvegardes()
	_verifier(GameState.pieges_declenches.is_empty(), "Une partie neuve n'a déclenché aucun piège")

	GameState.pieges_declenches.append("swords_serpents_lv1:1,23")
	var equipe := GameState.creer_equipe("Les Téméraires")
	var membre := _creer_perso("Ragnar")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)

	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et se recharge")
	_verifier(
		"swords_serpents_lv1:1,23" in GameState.pieges_declenches,
		"Le piège déjà déclenché est retenu : il ne repiquera pas"
	)

	_rendre_les_sauvegardes()
	_fin("La liste des pièges déclenchés vit dans la partie et se sauvegarde")
