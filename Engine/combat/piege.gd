class_name Piege

## Les PIÈGES des couloirs : une case piégée déclarée dans DonjonEtage.evenements_cases
## sous le type "PIEGE". Comme les autres événements de case, c'est un simple DICTIONNAIRE :
##
##   { "type": "PIEGE",
##     "degats": "1d6",                                    # expression de dés, vide = aucun
##     "type_degats": GameConstants.TypeDegats.PERFORANT,  # élément des dégâts
##     "statut_inflige": "ongoing",                     # identifiant du catalogue Statuts
##     "cible": GameConstants.Target.ALL,                  # ALL = toute la troupe
##     "message": "Une volée de fléchettes jaillit des murs !" }
##
## CONTRAT : comme Voyage.appliquer_evenement(), ces fonctions touchent les FICHES et
## renvoient les lignes à raconter. L'écran de donjon n'a qu'à les afficher, et c'est lui
## qui décide qu'un piège déjà déclenché ne repique plus (GameState.pieges_declenches).


## Déclenche un piège : dégâts mitigés comme n'importe quel coup, puis l'état éventuel.
static func declencher(case_piegee, membres: Array[FicheEntite], regles: ReglesCombat = null) -> Array[String]:
	var logs: Array[String] = []
	# ⚠️ `case_piegee` peut être une RESSOURCE (`FichePiege`) : on ne lui demande donc pas
	# `is_empty()`, que seuls les dictionnaires connaissent.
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

	# ⭐ LA FORME RESSOURCE : une `FichePiege` porte ses effets (des `EffetCapacite`, le vocabulaire
	# des pouvoirs : dégâts, état, durée, sauvegarde de chaque effet). Ils sont appliqués PLUS BAS par
	# `appliquer_les_effets` — après le message et le chemin de l'ancienne forme, qui n'en a aucun.

	for membre in get_cibles(case_piegee, membres):
		if not formule.is_empty():
			# Même mitigation que partout ailleurs : un piège à fléchettes ne perce pas une
			# peau de pierre, et qui absorbe l'élément s'en nourrit.
			var defenses := ReglesCombat.mitiger(maxi(0, DiceUtils.get_value(formule)), type_degat, membre)
			if defenses.degats > 0:
				membre.subir_degats(defenses.degats)
				logs.append("  %s subit %d dégâts (%s)" % [membre.nom, defenses.degats, formule])
			else:
				logs.append("  %s ne subit aucun dégât (%s)" % [membre.nom, formule])
			if defenses.soins > 0:
				membre.rendre_pv(defenses.soins)
				logs.append("  %s absorbe %d PV" % [membre.nom, defenses.soins])

		if not statut.is_empty():
			for phrase in membre.appliquer_statut(statut, -1, "", null, false, 0, true):
				logs.append("  " + phrase)

	# ⭐ ET LES EFFETS D'UNE RESSOURCE, s'il y en a : voir `appliquer_les_effets`.
	for phrase in appliquer_les_effets(case_piegee, membres, regles):
		logs.append(phrase)

	return logs


## ==============================================================================
## APPLIQUER LES EFFETS D'UNE RESSOURCE (une `FichePiege`)
## ==============================================================================
## ⭐ Les `effets_piege` d'une `FichePiege` sont des `EffetCapacite` : le vocabulaire des POUVOIRS.
## Un piège déclaré par une ressource applique donc ses effets avec les mêmes règles qu'un sort —
## sauvegarde de CHAQUE effet (`si_reussite` disant ce qu'un jet réussi annule ou réduit), dégâts
## mitigés par la résistance de la victime, et l'état du piège.
##
## ⚠️ LA RÈGLE ELLE-MÊME EST DANS `ApplicationEffets`, parce qu'un PLACEABLE s'en sert aussi quand on
## l'active (`Usage.utiliser`) : ce module ne fait que lui donner ce que la fiche déclare, et la
## sauvegarde, elle, reste jugée par le SYSTÈME (`ReglesCombat.jet_de_sauvegarde_d_effet`).

## Applique les effets d'un piège en ressource à qui le piège prend. Renvoie les phrases du journal.
static func appliquer_les_effets(case_piegee, membres: Array[FicheEntite], regles: ReglesCombat) -> Array[String]:
	var fiche := CaseDonjon.get_piege(case_piegee)
	return ApplicationEffets.appliquer(
		CaseDonjon.get_effets(case_piegee),
		get_cibles(case_piegee, membres),
		regles,
		CaseDonjon.autorise_sauvegarde(case_piegee),
		CaseDonjon.get_dd_sauvegarde(case_piegee),
		fiche.statut_inflige if fiche != null else "",
		fiche.nom if fiche != null else "Le piège",
		fiche.save_type_d20 if fiche != null else GameConstants.TypeSauvegarde.AUCUNE,
		fiche.save_ability_d100 if fiche != null else GameConstants.Abilities.NONE,
		# ⭐ LE NIVEAU D'EFFET DU PIÈGE : des dards enduits d'un venin concentré posent le même état,
		# plus fort. 0 = aucun niveau, le cas de tous les pièges d'aujourd'hui.
		fiche.niveau_effet if fiche != null else 0
	)


## MALUS de difficulté du DÉSAMORÇAGE : repérer un piège donne son emplacement, le désamorcer
## demande de mettre les mains dedans. C'est donc plus dur que de le repérer.
const MALUS_DESAMORCAGE: int = 5


## DÉSAMORCER un piège DÉJÀ REPÉRÉ (une inspection l'a révélé) : un test de compétence contre
## sa difficulté, augmentée de MALUS_DESAMORCAGE. Renvoie :
##   reussi         : bool                 — vrai si le mécanisme est neutralisé
##   resultat       : ResultatCompetence   — le jet joué (détail compris), null si rien n'a été joué
##   qui            : FicheEntite          — celui qui s'y est collé
##   echoue_de_loin : bool                 — ⭐ vrai seulement si l'échec est CUISANT : un raté de
##                                           cinq points ou moins (voir ReglesCombat.a_echoue_de_loin)
##                                           ne doit RIEN déclencher — c'est l'appelant qui lit ce champ
##   phrases        : Array[String]        — ce qu'on raconte au joueur
## CONTRAT : rien n'est écrit dans la partie, et c'est l'APPELANT qui déclenche le piège sur un échec
## cuisant — lui seul sait qu'un piège ne repique qu'une fois.
static func desamorcer(case_piegee, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"echoue_de_loin": false,
		"phrases": [] as Array[String],
	}
	# ⚠️ `case_piegee` peut être une RESSOURCE (`FichePiege`) : voir `declencher`.
	if case_piegee == null or membres.is_empty() or regles == null:
		return retour
	if case_piegee is Dictionary and (case_piegee as Dictionary).is_empty():
		return retour

	var qui := Fouille.get_meilleur(membres, case_piegee, regles)
	if qui == null:
		return retour

	# ⚠️ La difficulté vient de `CaseDonjon` : une `FichePiege` peut déclarer SON seuil de
	# désamorçage — mettre les mains dans un mécanisme peut être plus dur, ou moins, que le malus
	# forfaitaire — tandis qu'un dictionnaire écrit à la main garde la règle d'avant
	# (détection + MALUS_DESAMORCAGE, voir CaseDonjon.get_seuil_desamorcage).
	var difficulte := CaseDonjon.get_seuil_desamorcage(case_piegee)
	var verdict := regles.resoudre_competence(qui, Fouille.get_competence(case_piegee), difficulte)
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		# ⭐ L'ÉCHEC DE JUSTESSE n'est pas un échec cuisant : le système en décide (voir
		# ReglesCombat.a_echoue_de_loin — cinq points en d20), et l'appelant s'en sert.
		retour["echoue_de_loin"] = regles.a_echoue_de_loin(verdict)
		(retour["phrases"] as Array[String]).append(
			"%s s'acharne sur le mécanisme sans le comprendre." % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append(
		"%s désamorce le mécanisme : la dalle ne bougera plus." % qui.nom
	)
	return retour


## Qui déclenche le piège : toute la troupe (Target.ALL), ou un seul membre au hasard.
## ⚠️ La règle du choix est dans `ApplicationEffets` — l'usage d'un placeable s'en sert aussi : ici,
## on ne fait que lui donner la cible que la case déclare.
static func get_cibles(case_piegee, membres: Array[FicheEntite]) -> Array[FicheEntite]:
	return ApplicationEffets.get_cibles(CaseDonjon.get_cible(case_piegee), membres)
