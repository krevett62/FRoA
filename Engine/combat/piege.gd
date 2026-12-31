class_name Piege

## Les pièges des couloirs : une case piégée déclarée dans DonjonEtage.evenements_cases sous
## le type "PIEGE". Comme les autres événements de case, c'est un simple dictionnaire :
##
##   { "type": "PIEGE",
##     "degats": "1d6",                                    # expression de dés, vide = aucun
##     "type_degats": GameConstants.TypeDegats.PERFORANT,  # élément des dégâts
##     "statut_inflige": "ongoing",                        # identifiant du catalogue Statuts
##     "cible": GameConstants.CiblagePiege.EQUIPE,         # EQUIPE = toute la troupe (voir CiblagePiege)
##     "message": "Une volée de fléchettes jaillit des murs !" }
##
## CONTRAT : comme Voyage.appliquer_evenement(), ces fonctions touchent les FICHES et renvoient
## les lignes à raconter ; c'est l'appelant qui décide qu'un piège déjà déclenché ne repique plus
## (GameState.pieges_declenches).


## Déclenche un piège : dégâts mitigés comme n'importe quel coup, puis l'état éventuel.
## `declencheur` : celui qui vient de déclencher le piège sans l'avoir vu — sur un échec cuisant de
## désamorçage, c'est le désamorceur (voir `get_cibles`). `null` = un piège déclenché sans coupable
## désigné (on marche dessus, on ouvre un coffre piégé).
static func declencher(
	case_piegee, membres: Array[FicheEntite], regles: ReglesCombat = null, declencheur: FicheEntite = null,
	sur_ses_gardes: bool = false
) -> Array[String]:
	var logs: Array[String] = []
	# `case_piegee` peut être une ressource (`FichePiege`) : `is_empty()` n'existe que sur un
	# dictionnaire.
	if case_piegee == null or membres.is_empty():
		return logs
	if case_piegee is Dictionary and (case_piegee as Dictionary).is_empty():
		return logs

	var systeme: ReglesCombat = regles if regles != null else GameState.get_regles()

	var message := CaseDonjon.get_message(case_piegee)
	if not message.is_empty():
		logs.append(message)

	# LE PIÈGE REPÉRÉ NE SURPREND PLUS, MAIS IL SE DÉCLENCHE QUAND MÊME : l'équipe se tenait sur ses
	# gardes. On lui pose l'état `defense` (le même que l'action Défense du combat : +2 CA et sauvegardes
	# en d20, × DEFENSE_FACTOR sur les dégâts de PV en d100) le temps de la résolution, puis on le retire :
	# c'est un réflexe de l'instant, pas un buff qui reste après le piège. Un piège NON repéré est une
	# surprise : rien n'est posé. Un membre qui portait déjà l'état le garde tel quel.
	var defenses_posees: Array[FicheEntite] = []
	if sur_ses_gardes:
		logs.append(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT"))
		for membre in membres:
			if membre == null or not membre.est_vivant() or membre.a_le_statut("defense"):
				continue
			membre.appliquer_statut("defense")
			if membre.a_le_statut("defense"):
				defenses_posees.append(membre)

	var formule := str(CaseDonjon.get_champ(case_piegee, "degats", ""))
	var statut := str(CaseDonjon.get_champ(case_piegee, "statut_inflige", ""))
	var type_degat := GameConstants.TypeDegats.CONTONDANT
	if CaseDonjon.get_champ(case_piegee, "type_degats", null) != null:
		type_degat = int(CaseDonjon.get_champ(case_piegee, "type_degats", 0)) as GameConstants.TypeDegats

	# Forme ressource : une `FichePiege` porte ses `EffetCapacite`, appliqués plus bas par
	# `appliquer_les_effets`, après le message et le chemin de l'ancienne forme.

	for membre in get_cibles(case_piegee, membres, declencheur):
		if not formule.is_empty():
			# Même mitigation que partout ailleurs : la résistance de la victime s'applique.
			var defenses := ReglesCombat.mitiger(maxi(0, DiceUtils.get_value(formule)), type_degat, membre)
			var degats: int = (
				systeme.degats_apres_posture_defensive(defenses.degats, membre)
				if systeme != null else defenses.degats
			)
			if degats > 0:
				membre.subir_degats(degats)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_DEGATS") % [membre.nom, degats, formule])
			else:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_AUCUN") % [membre.nom, formule])
			if defenses.soins > 0:
				membre.rendre_pv(defenses.soins)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_ABSORBE_PV") % [membre.nom, defenses.soins])

		if not statut.is_empty():
			for phrase in membre.appliquer_statut(statut, -1, "", null, false, 0, true):
				logs.append("  " + phrase)

	# Les effets d'une ressource, s'il y en a : voir `appliquer_les_effets`.
	for phrase in appliquer_les_effets(case_piegee, membres, systeme, declencheur):
		logs.append(phrase)

	# La posture de l'instant se referme : on ne laisse pas l'état « Défense » allumé après le piège.
	for membre in defenses_posees:
		membre.retirer_statut("defense")

	return logs


## ==============================================================================
## APPLIQUER LES EFFETS D'UNE RESSOURCE (une `FichePiege`)
## ==============================================================================
## Les `effets_piege` d'une `FichePiege` sont des `EffetCapacite` : le vocabulaire des pouvoirs. Un
## piège en ressource applique donc ses effets comme un sort — sauvegarde de CHAQUE effet
## (`si_reussite` dit ce qu'un jet réussi annule ou réduit), dégâts mitigés par la résistance de la
## victime, et l'état que porte l'effet (`statuts_infliges`).
##
## La règle elle-même est dans `ApplicationEffets` (un placeable s'en sert aussi via `Usage.utiliser`) ;
## la sauvegarde reste jugée par le système (`ReglesCombat.jet_de_sauvegarde_d_effet`).
##
## EN d100, une fiche qui porte une `FichePiege.capacite_d100` ne passe pas par là : elle résout cette
## CAPACITÉ DU CLASSEUR comme un pouvoir (voir `lancer_la_capacite_d100`), qui porte à elle seule l'attaque
## et l'effet. Le groupe « Jet d'attaque » de la fiche est d20 seulement.

## Applique un piège en ressource à qui le piège prend. Renvoie les phrases du journal.
## Le SYSTÈME décide de la voie : en d100 avec une `capacite_d100`, c'est elle ; sinon (d20, ou d100 sans
## capacité), les `effets_piege` par `ApplicationEffets`, plus en d20 seulement le jet d'attaque éventuel.
static func appliquer_les_effets(
	case_piegee, membres: Array[FicheEntite], regles: ReglesCombat, declencheur: FicheEntite = null
) -> Array[String]:
	var fiche := CaseDonjon.get_piege(case_piegee)
	var systeme: ReglesCombat = regles if regles != null else GameState.get_regles()
	var en_d100 := systeme is ReglesD100
	var capacite_d100 := CaseDonjon.get_capacite_d100(case_piegee)
	if en_d100 and capacite_d100 != null:
		return lancer_la_capacite_d100(
			case_piegee, membres, systeme as ReglesD100, capacite_d100, declencheur, fiche
		)
	return ApplicationEffets.appliquer(
		CaseDonjon.get_effets(case_piegee),
		get_cibles(case_piegee, membres, declencheur),
		systeme,
		# La sauvegarde est TOUJOURS ouverte du côté du piège : c'est CHAQUE EFFET qui dit s'il en a une
		# (`EffetCapacite.sauvegarde` en d20, `stat_dd` en d100) et ce qu'un jet réussi change
		# (`si_reussite`). Un effet qui n'en déclare pas n'en fait jouer aucune.
		true,
		# La difficulté de sauvegarde ne vient PAS du piège : la détection (`seuil_detection`) sert à le
		# REPÉRER, c'est un autre jet. Chaque EFFET donne la sienne — `dd_fixe` s'il est écrit (il l'emporte,
		# voir `ApplicationEffets`), sinon le DD par défaut d'un effet sans lanceur (d20 : `DD_BASE` ; d100 :
		# le seuil par défaut du système). Un piège n'a ni lanceur ni capacité dont `get_dd` tirerait le reste.
		EffetCapacite.dd_par_defaut_sans_lanceur(),
		# Ni état ni niveau de piège : les états vivent dans les EFFETS (`EffetCapacite.statuts_infliges`),
		# chacun avec ses chances, sa sauvegarde et son niveau (`EffetCapacite.niveau_effet`).
		"",
		fiche.nom if fiche != null else Traduction.texte("PIEGE_EFFETS_TEXT"),
		GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE,
		0,
		# Un piège n'est pas une créature : ni lanceur, ni emplacement dépensé, ni équipe d'écran, ni
		# capacité, ni contexte de combat d'armée (les cinq défauts de la porte).
		null, 0, [], null, {},
		# Le JET D'ATTAQUE du piège — EN d20 SEULEMENT (voir `FichePiege.jet_attaque`) : en d100 un piège qui
		# attaque passe par sa `capacite_d100`, ce groupe n'y est pas lu.
		not en_d100 and CaseDonjon.jet_attaque_du_piege(case_piegee),
		CaseDonjon.get_bonus_attaque_du_piege(case_piegee),
		CaseDonjon.get_defense_ciblee_du_piege(case_piegee)
	)


## Lance la CAPACITÉ d100 d'un piège (`FichePiege.capacite_d100`) sur qui le piège prend, COMME UN POUVOIR :
## même porte qu'un sort lancé (`ActionsDeCombat.lancer_une_capacite`) — jet de touche, seuils, valeur,
## élément, résistance, état, second jet. Le mécanisme n'est pas une créature : la source est neutre
## (`source_neutre`), tout ce que le pouvoir vaut vient de SES COLONNES. Il ne paie ni coût ni emplacement
## (`payer_le_cout` faux) et ne joue pas le son du lancement (`jouer_le_son` faux) : un piège a le sien
## (`FichePiege.son`, joué par le donjon).
static func lancer_la_capacite_d100(
	case_piegee, membres: Array[FicheEntite], regles: ReglesD100, capacite: FicheCapacite,
	declencheur: FicheEntite = null, fiche: FichePiege = null
) -> Array[String]:
	var logs: Array[String] = []
	var cibles := get_cibles(case_piegee, membres, declencheur)
	if regles == null or capacite == null or cibles.is_empty():
		return logs
	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, source_neutre(fiche), capacite, cibles, 0, null, [],
		{"payer_le_cout": false}, false
	)
	if not bool(rapport.get("valide", false)):
		return logs
	var nom_du_piege := capacite.nom
	if fiche != null and not fiche.nom.strip_edges().is_empty():
		nom_du_piege = fiche.nom
	elif nom_du_piege.strip_edges().is_empty():
		nom_du_piege = Traduction.texte("PIEGE_EFFETS_TEXT")
	# Une cible que le pouvoir a RATÉE ne reçoit rien : le journal le dit, comme le raté d'un piège en d20
	# (voir `ApplicationEffets` et `PIEGE_ATTAQUE_TEXT_RATE`). Le reste des phrases vient du pouvoir lui-même.
	for detail in (rapport.get("par_cible", []) as Array):
		var ligne: Dictionary = detail
		var cible := ligne.get("cible") as FicheEntite
		var coup := ligne.get("resultat") as ResultatAttaque
		if coup != null and not bool(ligne.get("touche", true)):
			logs.append(Traduction.texte_formate("PIEGE_ATTAQUE_TEXT_RATE", [
				nom_du_piege,
				cible.nom if cible != null else "",
				JournalDeCombat.chiffres_du_coup(coup),
				JournalDeCombat.phrase_de_l_issue(coup),
			]))
		for phrase in (ligne.get("phrases", []) as Array):
			logs.append(str(phrase))
	return logs


## La SOURCE d'un piège qui lance une capacité d100 : le mécanisme n'est PERSONNE. La fabrique est commune
## aux mécanismes (`ActionsDeCombat.source_neutre`) ; elle porte le nom du piège, que l'état posé cite comme
## sa source.
static func source_neutre(fiche: FichePiege = null) -> FicheEntite:
	return ActionsDeCombat.source_neutre(fiche.nom if fiche != null else "")


## MALUS de difficulté du désamorçage : désamorcer demande de mettre les mains dedans, c'est donc
## plus dur que de repérer.
const MALUS_DESAMORCAGE: int = 5

## La compétence qui DÉSAMORCE un piège : « Crochetage / Désamorçage » (deux champs pour un même savoir, voir
## le catalogue `Competences`). Ce n'est pas l'INVESTIGATION qui l'a repéré : repérer et désamorcer sont
## deux gestes, donc deux compétences.
const COMPETENCE_DESAMORCAGE: String = "desamorcage"


## Désamorce un piège déjà repéré (une inspection l'a révélé) : test de compétence contre sa
## difficulté, augmentée de MALUS_DESAMORCAGE. Renvoie un dictionnaire :
##   reussi         : bool               — vrai si le mécanisme est neutralisé
##   resultat       : ResultatCompetence — le jet joué, null si rien n'a été joué
##   qui            : FicheEntite        — celui qui s'y est collé
##   echoue_de_loin : bool               — vrai seulement si l'échec est CUISANT : au-delà de l'écart
##                                         critique du système, 5 pts en d20 / 25 en d100 (voir
##                                         ReglesCombat.a_echoue_de_loin)
##   phrases        : Array[String]      — ce qu'on raconte au joueur
## CONTRAT : rien n'est écrit dans la partie ; c'est l'appelant qui déclenche le piège sur un échec
## cuisant, lui seul sachant qu'un piège ne repique qu'une fois.
static func desamorcer(case_piegee, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"echoue_de_loin": false,
		"phrases": [] as Array[String],
	}
	# `case_piegee` peut être une ressource (`FichePiege`) : voir `declencher`.
	if case_piegee == null or membres.is_empty() or regles == null:
		return retour
	if case_piegee is Dictionary and (case_piegee as Dictionary).is_empty():
		return retour

	# Celui qui s'y colle est le meilleur sur CROCHETAGE / DÉSAMORÇAGE (pas le meilleur enquêteur qui a repéré
	# le piège) : on le demande explicitement, `Fouille.get_meilleur` désignerait l'investigateur.
	var qui := Fouille.get_meilleur_pour(membres, COMPETENCE_DESAMORCAGE, regles)
	if qui == null:
		return retour

	# La difficulté vient de `CaseDonjon` : une `FichePiege` peut déclarer son propre seuil de
	# désamorçage, un dictionnaire garde la règle détection + MALUS_DESAMORCAGE.
	# En d20 la difficulté est `difficulte` ; en d100, ce sont la cible et la difficulté d100 de la case
	# (voir CaseDonjon.get_cible_d100 / get_difficulte_d100) qui donnent le seuil.
	var difficulte := CaseDonjon.get_seuil_desamorcage(case_piegee)
	var verdict := regles.resoudre_competence(
		qui, COMPETENCE_DESAMORCAGE, difficulte, false,
		CaseDonjon.get_cible_d100(case_piegee), CaseDonjon.get_difficulte_d100(case_piegee)
	)
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		# L'échec de justesse n'est pas un échec cuisant : le système en décide (voir
		# ReglesCombat.a_echoue_de_loin — 5 points en d20, 25 en d100), et l'appelant lit ce champ.
		retour["echoue_de_loin"] = regles.a_echoue_de_loin(verdict)
		(retour["phrases"] as Array[String]).append(
			Traduction.texte("PIEGE_DESAMORCER_TEXT_ACHARNE_MECANISME") % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append(
		Traduction.texte("PIEGE_DESAMORCER_TEXT_DESAMORCE_MECANISME") % qui.nom
	)
	return retour


## Qui le piège prend (voir `GameConstants.CiblagePiege`) :
##   • EQUIPE            : toute la troupe VIVANTE, dans l'ordre de marche ;
##   • PREMIER           : le premier vivant de l'ordre de marche ;
##   • AU_HASARD_PONDERE : un membre vivant tiré au poids de l'ordre de marche (le premier pèse le plus,
##                         voir `IaDeMonstre.cible_par_l_ordre`).
##
## `declencheur` : celui qui a déclenché le piège sans le voir — un désamorceur dont l'échec est cuisant
## (voir `Piege.desamorcer`). Avec un déclencheur, PREMIER et AU_HASARD_PONDERE le prennent LUI, pas un
## autre : ces deux modes ne servent qu'un piège parti sans qu'on ait vu qui c'était. Un piège EQUIPE prend
## la troupe entière dans tous les cas.
static func get_cibles(
	case_piegee, membres: Array[FicheEntite], declencheur: FicheEntite = null
) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return vivants
	var ciblage := CaseDonjon.get_cible(case_piegee)
	if ciblage == GameConstants.CiblagePiege.EQUIPE:
		return vivants
	var seule: Array[FicheEntite] = []
	if declencheur != null and declencheur.est_vivant():
		seule.append(declencheur)
		return seule
	if ciblage == GameConstants.CiblagePiege.PREMIER:
		seule.append(vivants[0])
		return seule
	var tiree := IaDeMonstre.cible_par_l_ordre(membres)
	if tiree != null:
		seule.append(tiree)
	return seule
