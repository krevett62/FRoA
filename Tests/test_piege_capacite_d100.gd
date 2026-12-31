extends Node

## LA CAPACITÉ d100 D'UN PIÈGE (`FichePiege.capacite_d100`).
##
## En d100, un piège qui attaque ne passe ni par son groupe « Jet d'attaque » (d20 seulement) ni par ses
## `effets_piege` : il porte une CAPACITÉ DU CLASSEUR (`FicheCapacite`, comme un pouvoir de monstre ou un sort)
## qui gère À ELLE SEULE l'attaque ET l'effet. Ce qui est vérifié ici :
##  • la fiche porte `capacite_d100` (nulle par défaut) et `CaseDonjon.get_capacite_d100` la lit, sur la fiche
##    comme sur le piège porté par un placeable ;
##  • en d100, le piège la résout COMME UN POUVOIR : la cible encaisse la VALEUR de ses colonnes, et les
##    `effets_piege` de la fiche ne sont PAS appliqués en plus ;
##  • un pouvoir qui RATE ne fait rien (cible intacte) et le journal le dit ;
##  • une capacité qui pose un ÉTAT le pose par ses effets ;
##  • en d100 SANS capacité, le piège retombe sur ses `effets_piege` ;
##  • en d20, la capacité est IGNORÉE : le piège garde ses `effets_piege` et son jet d'attaque.
##
## Aucune valeur du catalogue n'est recopiée : le pouvoir est MONTÉ ICI, ses nombres sont les nôtres, et
## l'identifiant d'état vient du catalogue (`Statuts.get_ids_des_fichiers`).

var echecs: Array[String] = []
var _systeme_du_projet: int = 0


func _init() -> void:
	print("--- La capacité d100 d'un piège ---")
	_systeme_du_projet = GameState.systeme_de_regles
	test_la_fiche_porte_la_capacite_d100()
	test_en_d100_le_piege_resout_sa_capacite_comme_un_pouvoir()
	test_en_d100_un_pouvoir_rate_ne_fait_rien()
	test_en_d100_une_capacite_qui_pose_un_etat_le_pose()
	test_en_d100_sans_capacite_le_piege_garde_ses_effets()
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


## Un pouvoir du CLASSEUR monté pour l'essai : toute sa valeur vient de SES COLONNES (la source du piège est
## neutre, rien ne s'ajoute d'une créature). `touche` faux = facteur de touche nul, donc RATE à coup sûr ;
## `autorise_critique` faux et `variance` nulle = la valeur est EXACTEMENT `degats_fixes`.
func _une_capacite_d100(degats_fixes: int, touche: bool = true, porte_une_valeur: bool = true) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Lame jaillissante"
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


func _passer_en_d100() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	return GameState.get_regles()


func _passer_en_d20() -> ReglesCombat:
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	return GameState.get_regles()


func test_la_fiche_porte_la_capacite_d100() -> void:
	var neuve := FichePiege.new()
	_verifier(neuve.capacite_d100 == null, "Un piège neuf ne porte aucune capacité d100 (le défaut)")
	_verifier(neuve.est_vide(), "…et il est vide sans effet ni capacité")

	var cap := _une_capacite_d100(7)
	neuve.capacite_d100 = cap
	_verifier(not neuve.est_vide(),
		"Une capacité d100 suffit à ne plus être vide (le d20 ne la lit pas, mais le d100 si)")
	_egal(CaseDonjon.get_capacite_d100(neuve), cap,
		"Une FichePiege seule : la case lit sa capacité d100")

	var coffre := FichePlaceable.new()
	coffre.trap = neuve
	_egal(CaseDonjon.get_capacite_d100(coffre), cap,
		"Le piège d'un placeable : la capacité se lit à travers le placeable")
	_egal(CaseDonjon.get_capacite_d100({ "type": "PIEGE", "piege": neuve }), cap,
		"Dans une case : la même capacité")

	var ancienne := { "type": "PIEGE", "difficulte": 12 }
	_egal(CaseDonjon.get_capacite_d100(ancienne), null,
		"Une case écrite à l'ancienne n'a aucune capacité d100")


func test_en_d100_le_piege_resout_sa_capacite_comme_un_pouvoir() -> void:
	var regles := _passer_en_d100()
	_verifier(regles is ReglesD100, "La partie est bien réglée en d100")
	if not (regles is ReglesD100):
		return
	var degats_fixes := 7
	var piege := FichePiege.new()
	piege.nom = "Lame jaillissante"
	piege.text_message = "Une lame jaillit des murs !"
	piege.capacite_d100 = _une_capacite_d100(degats_fixes)
	# Des effets d20 qui, s'ils partaient en plus, se verraient tout de suite (une valeur 100 fois plus forte).
	var effet_d20 := EffetCapacite.new()
	effet_d20.type = GameConstants.Effect.DAMAGE
	effet_d20.formule = str(degats_fixes * 100)
	piege.effets_piege.append(effet_d20)

	var equipe := _deux_membres(200)
	var avant := equipe[0].pv_actuels
	var recit := Piege.declencher(piege, equipe, regles)
	for membre in equipe:
		_egal(avant - membre.pv_actuels, degats_fixes,
			"%s encaisse la VALEUR de la capacité (%d), ni plus ni moins" % [membre.nom, degats_fixes])
	_verifier(recit.size() >= equipe.size() + 1,
		"Le récit raconte le message du piège et ce que chaque cible encaisse (%d phrases)" % recit.size())
	_verifier(avant - equipe[0].pv_actuels < degats_fixes * 100,
		"Les `effets_piege` de la fiche ne sont PAS appliqués en plus : la capacité gère tout")


func test_en_d100_un_pouvoir_rate_ne_fait_rien() -> void:
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		return
	var piege := FichePiege.new()
	piege.nom = "Dards qui ratent"
	piege.capacite_d100 = _une_capacite_d100(7, false)
	var equipe := _deux_membres(200)

	var recit := Piege.declencher(piege, equipe, regles)
	for membre in equipe:
		_egal(membre.pv_actuels, 200,
			"%s reste intact : la capacité du piège a RATÉ son jet de touche" % membre.nom)
	_verifier(recit.size() >= equipe.size(),
		"Le journal dit le raté pour chaque cible (%d phrases)" % recit.size())
	_verifier(str(recit).contains(piege.nom), "…en nommant le piège")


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
	cap.nom = "Souffle de sommeil"
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([statut])
	# ⚠️ En d100, la cible TENTE une sauvegarde (1d100 + Fix(caractéristique / 4) contre le seuil) : un seuil
	# impossible à atteindre garantit que l'état se pose, quel que soit le dé.
	effet.dd_fixe = 1000
	cap.effets = [effet] as Array[EffetCapacite]

	var piege := FichePiege.new()
	piege.nom = "Souffle de sommeil"
	piege.capacite_d100 = cap
	var equipe := _deux_membres(200)
	Piege.declencher(piege, equipe, regles)
	for membre in equipe:
		_verifier(membre.a_le_statut(statut),
			"%s reçoit l'état que la capacité du piège pose" % membre.nom)


func test_en_d100_sans_capacite_le_piege_garde_ses_effets() -> void:
	var regles := _passer_en_d100()
	if not (regles is ReglesD100):
		_verifier(false, "La partie est bien réglée en d100")
		return
	var degats_fixes := 5
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = str(degats_fixes)
	var piege := FichePiege.new()
	piege.nom = "Dalle ordinaire"
	piege.effets_piege.append(effet)
	var equipe := _deux_membres(200)
	Piege.declencher(piege, equipe, regles)
	for membre in equipe:
		_egal(200 - membre.pv_actuels, degats_fixes,
			"Sans capacité d100, %s encaisse l'effet de la fiche (%d)" % [membre.nom, degats_fixes])


func test_en_d20_la_capacite_est_ignoree() -> void:
	var regles := _passer_en_d20()
	var degats_d20 := 4
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = str(degats_d20)
	var piege := FichePiege.new()
	piege.nom = "Piège mixte"
	# La fiche porte LES DEUX jeux : sa capacité d100 (valeur 7) et ses effets d20 (valeur 4).
	piege.capacite_d100 = _une_capacite_d100(7)
	piege.effets_piege.append(effet)
	var equipe := _deux_membres(200)
	Piege.declencher(piege, equipe, regles)
	for membre in equipe:
		_egal(200 - membre.pv_actuels, degats_d20,
			"En d20, %s encaisse l'EFFET de la fiche (%d) : la capacité d100 est ignorée"
			% [membre.nom, degats_d20])
