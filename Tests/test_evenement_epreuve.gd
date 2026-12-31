extends Node

## L'ÉPREUVE D'UN ÉVÉNEMENT DE VOYAGE — demande de l'auteur : « Et un évènement de type "site" avec test
## (compétence/carac) et effet ou gain/perte si échec/réussite ? Parce que là on a gain/perte mais aucun
## test possible et il faudrait une cible (comme les pièges équipe, un des joueurs au hasard [non pondéré
## cette fois]) ».
##
## Ce que ce fichier verrouille :
##  • un `EvenementVoyage` peut porter un TEST (compétence ou caractéristique, DD d20 / cible d100), et son
##    issue — `resultat_reussite` ou `resultat_echec` — porte alors les effets, gains et pertes (les champs
##    de résultat directs de l'événement sont remplacés par ceux de l'issue) ;
##  • la CIBLE de l'épreuve (voir `GameConstants.CiblageEvenement`) : l'ÉQUIPE (un jet par son meilleur sur
##    ce qui est testé, l'issue s'applique à toute la troupe), ou UN membre vivant AU HASARD à poids égal —
##    non pondéré par l'ordre de marche, contrairement au ciblage d'un piège ;
##  • sans épreuve configurée (difficulté 0, ou rien à tester), l'événement s'applique directement, comme
##    avant ;
##  • le résumé nomme l'épreuve et ses deux issues.
##
## ⚠️ Aucune donnée du catalogue n'est recopiée : la compétence est prise dans `Competences`, sa
## caractéristique dans `GameConstants`, et les dés sont poussés à leurs bornes (DD -50 = toujours réussi,
## DD 9999 = toujours raté en d20) plutôt que laissés au hasard. En d100, le verdict du jet est LU pour
## vérifier que l'issue choisie correspond.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


func _membre(nom_membre: String, stats: Dictionary = {}) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom_membre
	fiche.pv_max = 100
	fiche.pv_actuels = 100
	fiche.constitution = 12
	for cle in stats:
		fiche.set(str(cle), int(stats[cle]))
	return fiche


## Une phrase est-elle dans le journal ? Ligne par ligne : `str(logs)` échappe les apostrophes (« l\'issue »),
## une recherche sur le tableau entier raterait un texte qui en contient.
func _journal_contient(logs: Array, texte: String) -> bool:
	for ligne in logs:
		if str(ligne).contains(texte):
			return true
	return false


func _effet_de_degats(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet


func _issue(id: String, or_gain: String = "", or_perte: String = "") -> EvenementVoyage:
	var evenement := EvenementVoyage.new()
	evenement.id = id
	evenement.nom = id
	evenement.texte = "Récit de l'issue %s." % id
	evenement.or_gain = or_gain
	evenement.or_perte = or_perte
	return evenement


## Un événement de test : compétence `competence`, difficulté `difficulte`, cible `cible`, une réussite qui
## donne 5 po et un échec qui retire 5 po et blesse.
func _evenement_eprouve(
		competence: String, difficulte: int, cible: GameConstants.CiblageEvenement
) -> EvenementVoyage:
	var evenement := EvenementVoyage.new()
	evenement.id = "evenement_eprouve"
	evenement.nom = "Le guet"
	evenement.texte = "Une sentinelle vous observe."
	evenement.test_competence = competence
	evenement.test_difficulte = difficulte
	evenement.test_cible = cible
	# Les champs directs de l'événement NE DOIVENT PAS parler quand une épreuve est configurée : un or
	# volontairement énorme le prouve s'il est ignoré.
	evenement.or_gain = "999"
	var reussite := _issue("reussite_du_guet", "5", "")
	reussite.objet_gagne = [] as Array[FicheItem]
	evenement.resultat_reussite = reussite
	var echec := _issue("echec_du_guet", "", "5")
	var blessure: Array[EffetCapacite] = [_effet_de_degats("7")]
	echec.effets = blessure
	evenement.resultat_echec = echec
	return evenement


## ==============================================================================
## 1. L'ÉPREUVE CHOISIT L'ISSUE, ET L'ÉQUIPE ENVOIE SON MEILLEUR
## ==============================================================================

func test_l_epreuve_choisit_l_issue_et_l_equipe_envoie_son_meilleur() -> void:
	_debut("Une épreuve d'événement choisit son issue ; ciblée sur l'équipe, c'est son meilleur qui tente")
	var competence := str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	_verifier(not competence.is_empty(), "Le catalogue des compétences n'est pas vide")
	if competence.is_empty():
		_fin("Une épreuve d'événement choisit son issue ; ciblée sur l'équipe, c'est son meilleur qui tente")
		return
	var stat := GameConstants.get_stat_caracteristique_competence(competence)
	var fort := _membre("Doué", { stat: 20 })
	var faible := _membre("Maladroit", { stat: 6 })
	var equipe: Array[FicheEntite] = [faible, fort]

	# 1. UNE RÉUSSITE (DD 1 : le plus mauvais d20 possible, avec le modificateur du meilleur, passe
	# toujours) : seule l'issue de réussite parle — pas les champs directs (999 po).
	var reussi := _evenement_eprouve(competence, 1, GameConstants.CiblageEvenement.EQUIPE)
	_verifier(reussi.a_un_test(), "Un événement avec compétence et difficulté a une épreuve")
	_egal(reussi.get_nom_du_test(), GameConstants.get_nom_competence(competence), "…et il la nomme")
	var recit := Voyage.appliquer_evenement(reussi, equipe)
	_egal(int(recit["or"]), 5, "Le gain de l'issue de réussite est versé (et pas les 999 po directs)")
	_egal(faible.pv_actuels, 100, "L'issue d'échec n'a pas parlé : personne n'est blessé")
	_egal(fort.pv_actuels, 100, "…ni le meilleur ni personne")
	var logs: Array = recit["logs"]
	_verifier((recit["objets"] as Array).is_empty(), "Aucun objet : l'issue de réussite n'en donne pas")
	var qui_a_tente := ""
	for ligne in logs:
		if str(ligne).contains(fort.nom):
			qui_a_tente = fort.nom
	_egal(qui_a_tente, fort.nom, "Ciblée sur l'équipe, l'épreuve est tentée par le meilleur (%s)" % str(logs))
	_verifier(
		str(logs).contains(GameConstants.get_nom_competence(competence)),
		"Le journal nomme ce qui était testé : %s" % str(logs)
	)
	# Le joueur doit lire le message de l'ISSUE (son nom et son récit), pas une deuxième fois celui du parent.
	_verifier(
		_journal_contient(logs, reussi.resultat_reussite.nom)
		and _journal_contient(logs, reussi.resultat_reussite.texte),
		"Le journal raconte l'issue de réussite (nom et récit) : %s" % str(logs)
	)
	_verifier(
		not _journal_contient(logs, reussi.resultat_echec.nom),
		"…et ne raconte pas l'issue d'échec ce jour-là : %s" % str(logs)
	)

	# 2. UN ÉCHEC (DD inatteignable) : seule l'issue d'échec parle — toute la troupe perd 5 po et saigne.
	var rate := _evenement_eprouve(competence, 9999, GameConstants.CiblageEvenement.EQUIPE)
	var recit_rate := Voyage.appliquer_evenement(rate, equipe)
	_egal(int(recit_rate["or"]), -5, "L'échec applique la perte de l'issue d'échec")
	_verifier(faible.pv_actuels < 100, "Ciblée sur l'équipe, l'échec blesse TOUS ses membres (le faible)")
	_verifier(fort.pv_actuels < 100, "…y compris le meilleur (%d PV)" % fort.pv_actuels)
	_verifier(
		not str(recit_rate["logs"]).contains("réussi"),
		"Le journal dit bien l'échec, pas une réussite : %s" % str(recit_rate["logs"])
	)
	_verifier(
		_journal_contient(recit_rate["logs"], rate.resultat_echec.nom)
		and _journal_contient(recit_rate["logs"], rate.resultat_echec.texte),
		"…et raconte l'issue d'échec (nom et récit) : %s" % str(recit_rate["logs"])
	)

	_fin("Une épreuve d'événement choisit son issue ; ciblée sur l'équipe, c'est son meilleur qui tente")


## ==============================================================================
## 2. L'ÉPREUVE DE CARACTÉRISTIQUE, ET LA CIBLE AU HASARD (NON PONDÉRÉE)
## ==============================================================================

func test_epreuve_de_caracteristique_et_cible_au_hasard() -> void:
	_debut("Une épreuve de caractéristique se joue ; ciblée au hasard, un seul membre est tiré (poids égal)")
	var force := FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.STRENGTH)
	var fort := _membre("Fort", { force: 18 })
	var faible := _membre("Chétif", { force: 6 })
	var equipe: Array[FicheEntite] = [fort, faible]

	var evenement := EvenementVoyage.new()
	evenement.id = "epreuve_de_force"
	evenement.nom = "Barre à soulever"
	evenement.test_caracteristique = GameConstants.Abilities.STRENGTH
	evenement.test_difficulte = 9999
	evenement.test_cible = GameConstants.CiblageEvenement.AU_HASARD
	var echec := _issue("echec_de_la_barre", "", "5")
	var blessure: Array[EffetCapacite] = [_effet_de_degats("7")]
	echec.effets = blessure
	evenement.resultat_echec = echec
	evenement.resultat_reussite = _issue("reussite_de_la_barre", "5", "")

	_verifier(evenement.a_un_test(), "Une caractéristique et une difficulté suffisent à faire une épreuve")
	_egal(
		evenement.get_nom_du_test(),
		GameConstants.get_nom_caracteristique(force),
		"…et l'épreuve se nomme comme la caractéristique"
	)

	# 1. Un seul membre est tiré : UN seul perd des PV, l'autre reste intact.
	var vise := Voyage.resoudre_le_test_d_evenement(evenement, equipe, GameState.get_regles())
	_verifier(not vise.is_empty(), "Le test de l'événement se résout")
	if not vise.is_empty():
		_egal((vise["cibles"] as Array).size(), 1, "Cible AU_HASARD : une seule cible")
		_egal(
			(vise["verdict"] as ResultatCompetence).competence,
			force,
			"Le jet porte sur la caractéristique choisie"
		)
	var recit := Voyage.appliquer_evenement(evenement, equipe)
	var blesses := 0
	if fort.pv_actuels < 100:
		blesses += 1
	if faible.pv_actuels < 100:
		blesses += 1
	_egal(blesses, 1, "Cible AU_HASARD : un seul membre reçoit l'issue d'échec, pas toute la troupe")
	_egal(int(recit["or"]), -5, "…et la perte de l'issue tombe une fois")

	# 2. NON PONDÉRÉ : sur beaucoup de tirages, les deux membres sont tirés (chacun à poids égal).
	#    Un tirage pondéré par l'ordre de marche ne laisserait jamais le second qu'une fraction infime
	#    des fois ; ici, 200 tirages sans tirer l'un des deux a une probabilité négligeable (2^-199).
	var tirages_fort := 0
	var tirages_faible := 0
	for _essai in range(200):
		var tirage := Voyage.resoudre_le_test_d_evenement(evenement, equipe, GameState.get_regles())
		if tirage.is_empty():
			continue
		var qui: FicheEntite = tirage["qui"]
		if qui == fort:
			tirages_fort += 1
		elif qui == faible:
			tirages_faible += 1
	_verifier(tirages_fort > 0 and tirages_faible > 0,
		"Les deux membres sont tirés par l'épreuve AU_HASARD (%d / %d)" % [tirages_fort, tirages_faible])

	# 3. Ciblée sur l'ÉQUIPE, la même épreuve de caractéristique envoie son plus fort et blesse tout le monde.
	evenement.test_cible = GameConstants.CiblageEvenement.EQUIPE
	fort.pv_actuels = 100
	faible.pv_actuels = 100
	var recit_equipe := Voyage.appliquer_evenement(evenement, equipe)
	_verifier(
		str(recit_equipe["logs"]).contains(fort.nom),
		"Ciblée sur l'équipe, l'épreuve de caractéristique est tentée par le plus fort : %s" % str(recit_equipe["logs"])
	)
	_verifier(faible.pv_actuels < 100 and fort.pv_actuels < 100,
		"…et l'issue d'échec tombe sur toute la troupe")

	_fin("Une épreuve de caractéristique se joue ; ciblée au hasard, un seul membre est tiré (poids égal)")


## ==============================================================================
## 3. SANS ÉPREUVE, RIEN NE CHANGE — ET SANS ISSUE, LE JET SEUL SE RACONTE
## ==============================================================================

func test_sans_epreuve_rien_ne_change_et_sans_issue_le_jet_seul() -> void:
	_debut("Sans épreuve l'événement s'applique comme avant ; sans issue, seul le jet se raconte")
	var membre := _membre("Témoin")
	var equipe: Array[FicheEntite] = [membre]

	# 1. Aucune épreuve configurée : les champs directs parlent, et une issue éventuelle est ignorée.
	var direct := EvenementVoyage.new()
	direct.id = "evenement_direct"
	direct.nom = "Bourse"
	direct.or_gain = "3"
	var issue_ignoree := _issue("issue_ignoree", "99", "")
	direct.resultat_reussite = issue_ignoree
	_verifier(not direct.a_un_test(), "Sans difficulté, il n'y a pas d'épreuve")
	var recit := Voyage.appliquer_evenement(direct, equipe)
	_egal(int(recit["or"]), 3, "Sans épreuve, l'or direct tombe (et pas celui de l'issue)")

	# 2. Une compétence réglée mais une difficulté à 0 : toujours PAS d'épreuve.
	var pas_de_difficulte := EvenementVoyage.new()
	pas_de_difficulte.test_competence = str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	pas_de_difficulte.test_difficulte = 0
	_verifier(not pas_de_difficulte.a_un_test(), "Une difficulté à 0 ne fait pas une épreuve, même avec une compétence")

	# 3. Épreuve sans issue (ni réussite ni échec) : le jet se raconte, rien de plus ne tombe.
	var seule := EvenementVoyage.new()
	seule.id = "epreuve_seule"
	seule.nom = "Énigme"
	seule.texte = "Un sphinx attend."
	seule.test_competence = str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	seule.test_difficulte = 1
	var avant := membre.pv_actuels
	var recit_seul := Voyage.appliquer_evenement(seule, equipe)
	_egal(int(recit_seul["or"]), 0, "Sans issue, aucun or ne tombe")
	_egal(membre.pv_actuels, avant, "…aucune blessure non plus")
	_egal((recit_seul["objets"] as Array).size(), 0, "…ni aucun objet")
	_verifier((recit_seul["logs"] as Array).size() >= 3,
		"Le récit + le jet de l'épreuve sont racontés : %s" % str(recit_seul["logs"]))

	# 4. Personne debout : l'épreuve ne peut pas se jouer, et aucune issue ne tombe.
	var mort := _membre("Tombé")
	mort.pv_actuels = 0
	var morts: Array[FicheEntite] = [mort]
	var recit_mort := Voyage.appliquer_evenement(_evenement_eprouve(
		str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else "",
		1, GameConstants.CiblageEvenement.EQUIPE
	), morts)
	_egal(int(recit_mort["or"]), 0, "Sans personne debout, l'épreuve ne donne ni gain ni perte")

	_fin("Sans épreuve l'événement s'applique comme avant ; sans issue, seul le jet se raconte")


## ==============================================================================
## 4. EN d100, L'ÉPREUVE SUIT SES PROPRES SEUILS
## ==============================================================================

func test_epreuve_d100_lit_ses_propres_seuils() -> void:
	_debut("En d100, l'épreuve d'un événement lit sa cible et l'issue correspond au verdict")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var competence := str(Competences.get_ids()[0]) if not Competences.get_ids().is_empty() else ""
	if competence.is_empty():
		GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
		_fin("En d100, l'épreuve d'un événement lit sa cible et l'issue correspond au verdict")
		return
	var membre := _membre("Joueur", { GameConstants.get_stat_caracteristique_competence(competence): 16 })
	var equipe: Array[FicheEntite] = [membre]

	var evenement := _evenement_eprouve(competence, 9999, GameConstants.CiblageEvenement.EQUIPE)
	evenement.test_cible_d100 = 60
	evenement.test_difficulte_d100 = 0
	_verifier(evenement.a_un_test(), "En d100, c'est la cible en % qui dit si une épreuve existe")
	var sans_chance := evenement.duplicate() as EvenementVoyage
	sans_chance.test_cible_d100 = 0
	_verifier(not sans_chance.a_un_test(), "Une chance d100 à 0 veut dire aucune épreuve")

	for _essai in range(10):
		var recit := Voyage.appliquer_evenement(evenement, equipe)
		var verdict: ResultatCompetence = recit.get("resultat", null) as ResultatCompetence
		_verifier(verdict != null and verdict.valide, "Le test d100 se résout et son verdict est rendu")
		if verdict == null or not verdict.valide:
			continue
		if bool(recit.get("reussi", false)):
			_egal(int(recit["or"]), 5, "Verdict réussi : l'issue de réussite donne ses 5 po")
		else:
			_egal(int(recit["or"]), -5, "Verdict manqué : l'issue d'échec retire ses 5 po")

	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	_fin("En d100, l'épreuve d'un événement lit sa cible et l'issue correspond au verdict")


## ==============================================================================
## 5. LE RÉSUMÉ NOMME L'ÉPREUVE ET SES ISSUES
## ==============================================================================

func test_le_resume_nomme_l_epreuve_et_ses_issues() -> void:
	_debut("Le résumé d'un événement éprouvé nomme le test et ses deux issues")
	var evenement := EvenementVoyage.new()
	evenement.test_caracteristique = GameConstants.Abilities.STRENGTH
	evenement.test_difficulte = 12
	evenement.resultat_reussite = _issue("ok", "2d6", "")
	evenement.resultat_echec = _issue("ko", "", "1d4")
	var resume := evenement.get_resume()
	var nom_du_test := evenement.get_nom_du_test()
	_verifier(not nom_du_test.is_empty(), "L'épreuve a un nom")
	_verifier(resume.contains(nom_du_test), "Le résumé nomme l'épreuve (%s) : %s" % [nom_du_test, resume])
	_verifier(resume.contains(Traduction.texte_formate(
		"VOYAGE_EVENEMENT_RESUME_TEXT_REUSSITE", [evenement.resultat_reussite.get_resume()]
	)), "…et son issue de réussite : %s" % resume)
	_verifier(resume.contains(Traduction.texte_formate(
		"VOYAGE_EVENEMENT_RESUME_TEXT_ECHEC", [evenement.resultat_echec.get_resume()]
	)), "…et son issue d'échec : %s" % resume)
	_fin("Le résumé d'un événement éprouvé nomme le test et ses deux issues")


## ==============================================================================
## 6. UNE BRANCHE IMBRIQUÉE DANS UN .TRES GARDE SES PROPRES TEXTES
## ==============================================================================

func test_une_branche_imbriquee_garde_ses_propres_textes() -> void:
	_debut("Une branche imbriquée dans un .tres n'emprunte pas la clé de traduction de son parent")
	# Cas réel : dans un .tres, les sous-ressources `resultat_reussite` / `resultat_echec` n'ont pas d'`id`
	# et portent le chemin `…/parent.tres::Resource_xxx`. Avant le correctif, ce chemin donnait l'identifiant
	# du PARENT (`bourse_derobee`) et les deux branches affichaient son nom et son récit traduits.
	var parent := EvenementVoyage.new()
	parent.id = "evenement_parent"
	parent.nom = "Le parent"
	parent.texte = "Récit du parent."
	var branche := _issue("", "5", "")
	branche.nom = "La réussite"
	branche.texte = "Vous trouvez un passage sûr."
	branche.take_over_path("res://Resources/EvenementsVoyage/d20/Major/evenement_parent.tres::Resource_essai")
	_egal(
		branche.resource_path.contains("::"),
		true,
		"La sous-ressource de l'essai porte bien le chemin « parent::Resource_… »"
	)
	_egal(
		Traduction.cle_de_donnee(branche, "nom"),
		"",
		"Une sous-ressource sans id n'a pas de clé de catalogue"
	)
	_egal(
		branche.get_nom_affiche(),
		"La réussite",
		"…et garde le nom écrit dans son .tres"
	)
	_egal(
		branche.get_texte_affiche(),
		"Vous trouvez un passage sûr.",
		"…comme le récit écrit dans son .tres"
	)
	_verifier(
		Traduction.cle_de_donnee(parent, "nom") != Traduction.cle_de_donnee(branche, "nom"),
		"Le parent et sa branche ne partagent pas la même clé"
	)
	_fin("Une branche imbriquée dans un .tres n'emprunte pas la clé de traduction de son parent")
