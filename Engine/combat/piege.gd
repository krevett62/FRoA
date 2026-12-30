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
	case_piegee, membres: Array[FicheEntite], regles: ReglesCombat = null, declencheur: FicheEntite = null
) -> Array[String]:
	var logs: Array[String] = []
	# `case_piegee` peut être une ressource (`FichePiege`) : `is_empty()` n'existe que sur un
	# dictionnaire.
	if case_piegee == null or membres.is_empty():
		return logs
	if case_piegee is Dictionary and (case_piegee as Dictionary).is_empty():
		return logs

	var message := CaseDonjon.get_message(case_piegee)
	if not message.is_empty():
		logs.append(message)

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
			if defenses.degats > 0:
				membre.subir_degats(defenses.degats)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_DEGATS") % [membre.nom, defenses.degats, formule])
			else:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_AUCUN") % [membre.nom, formule])
			if defenses.soins > 0:
				membre.rendre_pv(defenses.soins)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_ABSORBE_PV") % [membre.nom, defenses.soins])

		if not statut.is_empty():
			for phrase in membre.appliquer_statut(statut, -1, "", null, false, 0, true):
				logs.append("  " + phrase)

	# Les effets d'une ressource, s'il y en a : voir `appliquer_les_effets`.
	for phrase in appliquer_les_effets(case_piegee, membres, regles, declencheur):
		logs.append(phrase)

	return logs


## ==============================================================================
## APPLIQUER LES EFFETS D'UNE RESSOURCE (une `FichePiege`)
## ==============================================================================
## Les `effets_piege` d'une `FichePiege` sont des `EffetCapacite` : le vocabulaire des pouvoirs. Un
## piège en ressource applique donc ses effets comme un sort — sauvegarde de CHAQUE effet
## (`si_reussite` dit ce qu'un jet réussi annule ou réduit), dégâts mitigés par la résistance de la
## victime, et l'état du piège.
##
## La règle elle-même est dans `ApplicationEffets` (un placeable s'en sert aussi via `Usage.utiliser`) ;
## la sauvegarde reste jugée par le système (`ReglesCombat.jet_de_sauvegarde_d_effet`).

## Applique les effets d'un piège en ressource à qui le piège prend. Renvoie les phrases du journal.
static func appliquer_les_effets(
	case_piegee, membres: Array[FicheEntite], regles: ReglesCombat, declencheur: FicheEntite = null
) -> Array[String]:
	var fiche := CaseDonjon.get_piege(case_piegee)
	return ApplicationEffets.appliquer(
		CaseDonjon.get_effets(case_piegee),
		get_cibles(case_piegee, membres, declencheur),
		regles,
		CaseDonjon.autorise_sauvegarde(case_piegee),
		CaseDonjon.get_dd_sauvegarde(case_piegee),
		fiche.statut_inflige if fiche != null else "",
		fiche.nom if fiche != null else Traduction.texte("PIEGE_EFFETS_TEXT"),
		fiche.save_type_d20 if fiche != null else GameConstants.TypeSauvegarde.AUCUNE,
		fiche.save_ability_d100 if fiche != null else GameConstants.Abilities.NONE,
		# Niveau d'effet du piège : un venin concentré pose le même état, plus fort. 0 = aucun niveau,
		# le défaut.
		fiche.niveau_effet if fiche != null else 0,
		# Un piège n'est pas une créature : ni lanceur, ni emplacement dépensé, ni équipe d'écran, ni
		# capacité, ni contexte de combat d'armée (les cinq défauts de la porte).
		null, 0, [], null, {},
		# Le JET D'ATTAQUE du piège (voir `FichePiege.jet_attaque`) : un piège qui attaque au lieu de
		# faire sauvegarder, à son bonus et contre la défense qu'il vise.
		CaseDonjon.jet_attaque_du_piege(case_piegee),
		CaseDonjon.get_bonus_attaque_du_piege(case_piegee),
		CaseDonjon.get_defense_ciblee_du_piege(case_piegee)
	)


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
##   echoue_de_loin : bool               — vrai seulement si l'échec est CUISANT : un raté de cinq points
##                                         ou moins (voir ReglesCombat.a_echoue_de_loin)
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
	var difficulte := CaseDonjon.get_seuil_desamorcage(case_piegee)
	var verdict := regles.resoudre_competence(qui, COMPETENCE_DESAMORCAGE, difficulte)
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		# L'échec de justesse n'est pas un échec cuisant : le système en décide (voir
		# ReglesCombat.a_echoue_de_loin — cinq points en d20), et l'appelant lit ce champ.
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
