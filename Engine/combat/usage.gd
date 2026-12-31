class_name Usage

## L'usage d'un placeable : ce qu'il FAIT quand on l'active (prier un autel, pousser un levier, lire une
## stèle). Le vocabulaire est celui des POUVOIRS — des `EffetCapacite` (voir
## `FichePlaceable.effets_utilisation`), chaque effet portant SA sauvegarde, SES états et SON niveau — et
## l'application est la même que celle d'un piège : `ApplicationEffets`. Un seul endroit décide donc comment
## une sauvegarde, une résistance ou un état se comportent.
##
## EN d100, une fiche qui porte une `FichePlaceable.capacite_d100` ne passe pas par là : elle résout cette
## CAPACITÉ DU CLASSEUR comme un pouvoir (voir `lancer_la_capacite_d100`), qui porte à elle seule l'attaque
## et l'effet. Le d20 l'ignore.
##
## Deux gestes, deux modules : FOUILLER, c'est `Fouille` (repérer, révéler, ouvrir, prendre le butin) ;
## ACTIVER, c'est ici. Un coffre se fouille, un autel s'active ; un placeable peut faire les deux, et
## c'est l'écran qui appelle l'un ou l'autre selon le geste du joueur.
##
## CONTRAT : comme `Piege` et `Fouille`, ce module ne retient rien. Un autel qui ne bénit qu'une fois par
## repos est une affaire d'ÉCRAN (`GameState`) : la fiche est la définition, l'état vit dans la partie.

## Activer un placeable : sa capacité d100 en d100, sinon ses effets d'utilisation. Renvoie les phrases à
## raconter — vide s'il n'y a rien à faire (un placeable sans usage, une troupe vide).
static func utiliser(placeable, membres: Array[FicheEntite], regles: ReglesCombat) -> Array[String]:
	var logs: Array[String] = []
	if placeable == null or membres.is_empty():
		return logs
	var effets := CaseDonjon.get_effets_utilisation(placeable)
	var capacite_d100 := CaseDonjon.get_capacite_d100_utilisation(placeable)
	# Rien à faire : on ne raconte rien. C'est ce que lit l'écran pour ne pas proposer le geste.
	if effets.is_empty() and capacite_d100 == null:
		return logs
	var systeme: ReglesCombat = regles if regles != null else GameState.get_regles()
	if systeme == null:
		return logs
	if systeme is ReglesD100 and capacite_d100 != null:
		return lancer_la_capacite_d100(placeable, membres, systeme as ReglesD100, capacite_d100)
	# La sauvegarde est TOUJOURS ouverte du côté de l'usage : c'est CHAQUE EFFET qui dit s'il en a une
	# (`EffetCapacite.sauvegarde` en d20, `stat_dd` en d100) et ce qu'un jet réussi change
	# (`si_reussite`). Un effet qui n'en déclare pas n'en fait jouer aucune. La difficulté vient de l'effet
	# (`dd_fixe`), sinon le DD par défaut d'un effet sans lanceur. Ni état ni niveau de la source : ils
	# vivent dans les EFFETS (`statuts_infliges`, `niveau_effet`).
	for phrase in ApplicationEffets.appliquer(
			effets,
			ApplicationEffets.get_cibles(CaseDonjon.get_cible_utilisation(placeable), membres),
			systeme,
			true,
			EffetCapacite.dd_par_defaut_sans_lanceur(),
			"",
			nom_de_la_source(placeable),
			GameConstants.TypeSauvegarde.AUCUNE,
			GameConstants.Abilities.NONE,
			0):
		logs.append(phrase)
	return logs


## Lance la CAPACITÉ d100 d'un usage (`FichePlaceable.capacite_d100`) sur qui l'usage prend, COMME UN
## POUVOIR : même porte qu'un sort lancé (`ActionsDeCombat.lancer_une_capacite`) — jet de touche, seuils,
## valeur, élément, résistance, état, second jet. Le mécanisme n'est pas une créature : la source est neutre
## (`ActionsDeCombat.source_neutre`), tout ce que le pouvoir vaut vient de SES COLONNES. Il ne paie ni coût
## ni emplacement (`payer_le_cout` faux) et ne joue pas le son du lancement (`jouer_le_son` faux).
static func lancer_la_capacite_d100(
	placeable, membres: Array[FicheEntite], regles: ReglesD100, capacite: FicheCapacite
) -> Array[String]:
	var logs: Array[String] = []
	var cibles := ApplicationEffets.get_cibles(
		CaseDonjon.get_cible_utilisation(placeable), membres
	)
	if regles == null or capacite == null or cibles.is_empty():
		return logs
	var nom_source := nom_de_la_source(placeable)
	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, ActionsDeCombat.source_neutre(nom_source), capacite, cibles, 0, null, [],
		{"payer_le_cout": false}, false
	)
	if not bool(rapport.get("valide", false)):
		return logs
	# Une cible que le pouvoir a RATÉE ne reçoit rien : le journal le dit, comme le raté d'un piège en d20
	# (voir `ApplicationEffets` et `PIEGE_ATTAQUE_TEXT_RATE`). Le reste des phrases vient du pouvoir lui-même.
	for detail in (rapport.get("par_cible", []) as Array):
		var ligne: Dictionary = detail
		var cible := ligne.get("cible") as FicheEntite
		var coup := ligne.get("resultat") as ResultatAttaque
		if coup != null and not bool(ligne.get("touche", true)):
			logs.append(Traduction.texte_formate("PIEGE_ATTAQUE_TEXT_RATE", [
				nom_source,
				cible.nom if cible != null else "",
				JournalDeCombat.chiffres_du_coup(coup),
				JournalDeCombat.phrase_de_l_issue(coup),
			]))
		for phrase in (ligne.get("phrases", []) as Array):
			logs.append(str(phrase))
	return logs


## Le nom qu'on lit dans le journal pour cette source : celui du placeable, sinon son message, sinon
## « le lieu ». Un identifiant vide ne doit jamais apparaître dans une phrase.
static func nom_de_la_source(placeable) -> String:
	var fiche := CaseDonjon.get_placeable(placeable)
	if fiche != null and not fiche.nom.strip_edges().is_empty():
		return fiche.nom
	var message := CaseDonjon.get_message_de_la_case(placeable)
	return message if not message.is_empty() else Traduction.texte("USAGE_NOM_DE_LA_SOURCE_TEXT")


## ==============================================================================
## COMBIEN DE FOIS ON PEUT L'ACTIVER (la répétition)
## ==============================================================================
## La FICHE dit ce qui est permis (`FichePlaceable.usage_unique`, `usage_delai_minutes`), l'écran retient
## quand on l'a fait (`GameState.usages_placeables`), et les deux fonctions ci-dessous jugent. Comme tout
## ce module, elles ne retiennent rien : elles comparent deux instants.

## La valeur à lire dans la partie quand le placeable n'a JAMAIS été activé.
const JAMAIS_UTILISE: float = -1.0


## Le cœur de la règle, sans fiche : ces quatre valeurs sont tout ce qu'il y a à comparer, et elles vivent
## sur deux classes différentes selon ce qu'on active — une `FichePlaceable` (ci-dessous) ou un `FicheSite`
## de type SITE (voir `PointInteret`). La règle est donc écrite une fois, ici.
##  • jamais activé : oui ;
##  • `unique` : non, plus jamais ;
##  • `delai_minutes` : oui, si le délai est écoulé (0 = à volonté).
static func est_disponible_avec(
	unique: bool, delai_minutes: float, dernier_usage: float, maintenant: float
) -> bool:
	if dernier_usage < 0.0:
		return true
	if unique:
		return false
	if delai_minutes <= 0.0:
		return true
	return maintenant - dernier_usage >= delai_minutes


## Le placeable a-t-il le droit d'être activé maintenant ? `dernier_usage` est l'heure du dernier usage
## reprise dans la partie, en minutes de jeu (voir `GameState.get_minutes_de_jeu`), ou `JAMAIS_UTILISE`
## quand il n'y en a pas. Sans fiche, on ne sait rien : on dit oui.
static func est_disponible(placeable, dernier_usage: float, maintenant: float) -> bool:
	var fiche := CaseDonjon.get_placeable(placeable)
	if fiche == null:
		return true
	return est_disponible_avec(fiche.usage_unique, fiche.usage_delai_minutes, dernier_usage, maintenant)


## Le pendant de `est_disponible_avec` : combien de minutes il reste à patienter (0 quand on peut y aller
## tout de suite, et 0 quand c'est fini pour de bon — un usage unique ne se « recharge » pas).
static func minutes_restantes_avec(
	unique: bool, delai_minutes: float, dernier_usage: float, maintenant: float
) -> float:
	if dernier_usage < 0.0 or unique or delai_minutes <= 0.0:
		return 0.0
	return maxf(0.0, delai_minutes - (maintenant - dernier_usage))


## Combien de minutes il reste à patienter avant de pouvoir y revenir (0 quand on peut y aller tout de
## suite). Un usage UNIQUE ne se « recharge » jamais : c'est `est_disponible` qui le dit, ici on renvoie 0.
static func minutes_restantes(placeable, dernier_usage: float, maintenant: float) -> float:
	var fiche := CaseDonjon.get_placeable(placeable)
	if fiche == null:
		return 0.0
	return minutes_restantes_avec(fiche.usage_unique, fiche.usage_delai_minutes, dernier_usage, maintenant)
