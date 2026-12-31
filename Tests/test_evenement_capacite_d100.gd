extends Node

## LA CAPACITÉ d100 D'UN ÉVÉNEMENT DE VOYAGE (EvenementVoyage.capacite_d100).
##
## Les événements de voyage sont harmonisés comme les pièges : en d100, un événement qui porte une CAPACITÉ DU
## CLASSEUR (FicheCapacite) la résout COMME UN POUVOIR — même porte qu'un sort lancé — au lieu d'appliquer ses
## effets. Ce qui est vérifié ici :
##  • la fiche porte capacite_d100 (nulle par défaut) ;
##  • en d100, l'événement résout sa capacité comme un pouvoir : les cibles encaissent la VALEUR de ses
##    colonnes, et les effets d20 de la fiche ne sont PAS appliqués en plus ;
##  • un pouvoir qui RATE ne fait rien (cibles intactes) et le journal le dit ;
##  • une capacité qui pose un ÉTAT le pose par ses effets ;
##  • en d100 SANS capacité, l'événement retombe sur ses effets ;
##  • en d20, la capacité est IGNORÉE : l'événement garde ses effets.
##
## Aucune valeur du catalogue n'est recopiée : le pouvoir est MONTÉ ICI, ses nombres sont les nôtres, et
## l'identifiant d'état vient du catalogue (Statuts.get_ids_des_fichiers).

var echecs: Array[String] = []
var _systeme_du_projet: int = 0


func _init() -> void:
	print("--- La capacité d100 d'un événement de voyage ---")
	_systeme_du_projet = GameState.systeme_de_regles
	test_la_fiche_porte_la_capacite_d100()
	test_en_d100_l_evenement_resout_sa_capacite_comme_un_pouvoir()
	test_en_d100_un_pouvoir_rate_ne_fait_rien()
	test_en_d100_une_capacite_qui_pose_un_etat_le_pose()
	test_en_d100_sans_capacite_l_evenement_garde_ses_effets()
	test_en_d20_la_capacite_est_ignoree()
	GameState.systeme_de_regles = _systeme_du_projet as GameConstants.SystemeRegles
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


func _un_membre(nom: String, pv: int = 200) -> FicheEntite:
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


func _deux_membres(pv: int = 200) -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	equipe.append(_un_membre("Ragnar", pv))
	equipe.append(_un_membre("Vesper", pv))
	return equipe


## Un pouvoir du CLASSEUR monté pour l'essai : toute sa valeur vient de SES COLONNES (la source d'un événement
## est neutre, rien ne s'ajoute d'une créature). touche faux = facteur de touche nul, donc RATE à coup sûr ;
## autorise_critique faux et variance nulle = la valeur est EXACTEMENT degats_fixes.
func _une_capacite_d100(degats_fixes: int, touche: bool = true, porte_une_valeur: bool = true) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Averse de flammes"
	cap.cible = GameConstants.Target.ENEMY
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.systeme = GameConstants.SystemeRegles.D100
	var params := ParametresD100.new()
	params.stat_attaque = "aucun"
	params.modificateur_touche = "0"
	params.stat_defense = "defense"
	params.seuil_touche = "0"
	params.seuil_critique = "999"
	params.facteur_touche = 1.0 if touche else 0.0
	params.touche_toujours = touche
	params.autorise_critique = false
	params.stat_degats = "aucun"
	params.modificateur_degats = str(degats_fixes)
	params.stat_defense_degats = "aucun"
	params.facteur_degats = 1.0
	params.variance_degats = 0.0
	params.element = GameConstants.TypeDegats.TRANCHANT
	params.element_touche = GameConstants.TypeDegats.AUCUN
	params.type_effet = GameConstants.Effect.DAMAGE
	params.cible_effet = GameConstants.EffectTarget.HP
	params.porte_une_valeur = porte_une_valeur
	cap.parametres_d100 = params
	return cap


func _un_evenement(nom: String) -> EvenementVoyage:
	var evenement := EvenementVoyage.new()
	evenement.id = nom.to_lower().replace(" ", "_")
	evenement.nom = nom
	evenement.texte = "Un événement de test."
	evenement.poids = 100
	return evenement


func _passer_en_d100() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	return GameState.get_regles()


func _passer_en_d20() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	return GameState.get_regles()


func test_la_fiche_porte_la_capacite_d100() -> void:
	var neuve := EvenementVoyage.new()
	_verifier(neuve.capacite_d100 == null, "Un événement neuf ne porte aucune capacité d100 (le défaut)")
	var cap := _une_capacite_d100(7)
	cap.nom = "Averse de flammes"
	neuve.capacite_d100 = cap
	_egal(neuve.capacite_d100, cap, "La fiche porte la capacité d100 qu'on lui donne")
	_egal(neuve.get_resume(), cap.nom, "Sans effet, son résumé nomme la capacité d100")


func test_en_d100_l_evenement_resout_sa_capacite_comme_un_pouvoir() -> void:
	var regles := _passer_en_d100()
	_verifier(regles is ReglesD100, "La partie est bien réglée en d100")
	if not (regles is ReglesD100):
		return
	var degats_fixes := 7
	var evenement := _un_evenement("Averse de flammes")
	evenement.capacite_d100 = _une_capacite_d100(degats_fixes)
	# Des effets d20 qui, s'ils partaient en plus, se verraient tout de suite (une valeur 100 fois plus forte).
	var effet_d20 := EffetCapacite.new()
	effet_d20.type = GameConstants.Effect.DAMAGE
	effet_d20.cible_stat = GameConstants.EffectTarget.HP
	effet_d20.formule = str(degats_fixes * 100)
	var effets: Array[EffetCapacite] = [effet_d20]
	evenement.effets = effets

	var equipe := _deux_membres(200)
	var avant := equipe[0].pv_actuels
	var recit := Voyage.appliquer_evenement(evenement, equipe, regles)
	for membre in equipe:
		_egal(avant - membre.pv_actuels, degats_fixes,
			"%s encaisse la VALEUR de la capacité (%d), ni plus ni moins" % [membre.nom, degats_fixes])
	_verifier((recit["logs"] as Array).size() >= equipe.size() + 2,
		"Le récit raconte l'événement et ce que chaque cible encaisse (%d phrases)" % (recit["logs"] as Array).size())
	_verifier(avant - equipe[0].pv_actuels < degats_fixes * 100,
		"Les effets d20 de l'événement ne sont PAS appliqués en plus : la capacité gère tout")


func test_en_d100_un_pouvoir_rate_ne_fait_rien() -> void:
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		return
	var evenement := _un_evenement("Averse qui rate")
	evenement.capacite_d100 = _une_capacite_d100(7, false)
	var equipe := _deux_membres(200)

	var recit := Voyage.appliquer_evenement(evenement, equipe, regles)
	for membre in equipe:
		_egal(membre.pv_actuels, 200,
			"%s reste intact : la capacité de l'événement a RATÉ son jet de touche" % membre.nom)
	_verifier((recit["logs"] as Array).size() >= equipe.size(),
		"Le journal dit le raté pour chaque cible (%d phrases)" % (recit["logs"] as Array).size())
	_verifier(str(recit["logs"]).contains(evenement.nom), "…en nommant l'événement")


func test_en_d100_une_capacite_qui_pose_un_etat_le_pose() -> void:
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		return
	var ids := Statuts.get_ids_des_fichiers()
	if ids.is_empty():
		_verifier(false, "Aucun état du catalogue pour éprouver une capacité qui en pose")
		return
	var statut := str(ids[0])

	var cap := _une_capacite_d100(0, true, false)
	cap.nom = "Brouillard fiévreux"
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([statut])
	# En d100, la cible TENTE une sauvegarde : un seuil impossible à atteindre garantit que l'état se pose.
	effet.dd_fixe = 1000
	var effets: Array[EffetCapacite] = [effet]
	cap.effets = effets

	var evenement := _un_evenement("Brouillard fiévreux")
	evenement.capacite_d100 = cap
	var equipe := _deux_membres(200)
	Voyage.appliquer_evenement(evenement, equipe, regles)
	for membre in equipe:
		_verifier(membre.a_le_statut(statut),
			"%s reçoit l'état que la capacité de l'événement pose" % membre.nom)


func test_en_d100_sans_capacite_l_evenement_garde_ses_effets() -> void:
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		return
	var degats_fixes := 5
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = str(degats_fixes)
	var evenement := _un_evenement("Route boueuse")
	var effets: Array[EffetCapacite] = [effet]
	evenement.effets = effets
	var equipe := _deux_membres(200)
	Voyage.appliquer_evenement(evenement, equipe, regles)
	for membre in equipe:
		_egal(200 - membre.pv_actuels, degats_fixes,
			"Sans capacité d100, %s encaisse l'effet de l'événement (%d)" % [membre.nom, degats_fixes])


func test_en_d20_la_capacite_est_ignoree() -> void:
	var regles := _passer_en_d20()
	var degats_d20 := 4
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = str(degats_d20)
	var evenement := _un_evenement("Événement mixte")
	# La fiche porte LES DEUX jeux : sa capacité d100 (valeur 7) et son effet d20 (valeur 4).
	evenement.capacite_d100 = _une_capacite_d100(7)
	var effets: Array[EffetCapacite] = [effet]
	evenement.effets = effets
	var equipe := _deux_membres(200)
	var recit := Voyage.appliquer_evenement(evenement, equipe, regles)
	for membre in equipe:
		_egal(200 - membre.pv_actuels, degats_d20,
			"En d20, %s encaisse l'EFFET de l'événement (%d) : la capacité d100 est ignorée"
			% [membre.nom, degats_d20])
	_verifier((recit["logs"] as Array).size() >= 2,
		"Le récit du chemin d20 est bien là (%d phrases)" % (recit["logs"] as Array).size())
