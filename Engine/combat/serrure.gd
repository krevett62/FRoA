class_name Serrure

## Les serrures : une porte ou un coffre fermé à clé, qu'un CROCHETAGE peut ouvrir.
##
## Même donnée de case que les autres événements (DonjonEtage.evenements_cases) :
##
##   { "type": "PORTE_VERROUILLEE",  # ou "COFFRE_VERROUILLE"
##     "difficulte": 20,             # la difficulté cible (défaut : DIFFICULTE_DEFAUT)
##     "competence": "crochetage",   # facultatif : ce qui ouvre, par défaut le crochetage
##     "message": "Une serrure naine, massive." }
##
## Une porte VERROUILLÉE se reconnaît aussi au code « PV » de la grille (voir DonjonEtage et
## dungeon.gd) : même sans événement déclaré, elle se crochète à la difficulté par défaut.
##
## CONTRAT : comme Fouille et Piege, ces fonctions ne retiennent rien ; l'écran inscrit ce qui est
## ouvert dans GameState.serrures_ouvertes (donc dans la sauvegarde).

## Types d'événement qui sont des serrures.
const TYPES_SERRURES: Array[String] = ["PORTE_VERROUILLEE", "COFFRE_VERROUILLE"]

## Difficulté d'une serrure dont la donnée ne dit rien.
const DIFFICULTE_DEFAUT: int = 15

## Compétence qui ouvre une serrure quand la donnée n'en désigne pas d'autre.
const COMPETENCE_DEFAUT: String = "crochetage"

## Compétence qui enfonce, quand personne ne sait crocheter : l'athlétisme, c'est-à-dire la FORCE
## (voir `GameConstants.COMPETENCES` : « athletisme » → caractéristique « force »).
const COMPETENCE_FORCER: String = "athletisme"


## Matériel de bricolage qu'il faut avoir pour essayer de crocheter une serrure. La règle est ici, la
## dépense reste à l'appelant.
const MATERIEL_PAR_TENTATIVE: int = 1

## Écart critique du d20 qui casse l'outil : un échec de PLUS de cinq points brise la tige dans la
## serrure (six points d'écart cassent, cinq non). L'écart se lit sur le jet (`ResultatCompetence.get_marge()`,
## négatif quand on manque) ; en d100 l'écart critique vaut 25 points (`ReglesD100.MARGE_DE_SECURITE`),
## que l'appelant passe via `ReglesCombat.get_ecart_critique()`.
const ECART_QUI_CASSE: int = 5


## Ce qu'une tentative consomme : RIEN quand la serrure cède ou que le raté reste petit, un matériel
## quand le raté dépasse l'écart critique (l'outil casse).
##
## `marge` est la marge de réussite du jet (`get_marge()`) : négative sur un échec, et plus elle est
## basse, plus le raté est gros. `ecart_critique` est celui du système (5 en d20, 25 en d100) ; sans lui
## (défaut d20) ou sans marge (0), on ne casse rien — c'est l'appelant qui sait, et lui seul.
static func materiel_consomme(reussi: bool, marge: int = 0, ecart_critique: int = ECART_QUI_CASSE) -> int:
	if reussi:
		return 0
	if marge < -ecart_critique:
		return MATERIEL_PAR_TENTATIVE
	return 0


## Cette case est-elle une serrure déclarée ? Deux formes : un type « PORTE_VERROUILLEE » /
## « COFFRE_VERROUILLE », ou un placeable qui déclare sa difficulté de serrure (voir `FichePlaceable`).
static func est_serrure(case_fermee) -> bool:
	if CaseDonjon.get_serrure_difficulte(case_fermee) > 0:
		return true
	return TYPES_SERRURES.has(CaseDonjon.get_type(case_fermee))


## La difficulté de la serrure (jamais nulle : une serrure se crochète).
static func get_difficulte(case_fermee) -> int:
	var declaree := CaseDonjon.get_serrure_difficulte(case_fermee)
	if declaree > 0:
		return declaree
	if case_fermee is Dictionary:
		return maxi(1, int((case_fermee as Dictionary).get("difficulte", DIFFICULTE_DEFAUT)))
	return DIFFICULTE_DEFAUT


## La compétence qui l'ouvre : celle que nomme la donnée (placeable ou case), sinon le crochetage.
static func get_competence(case_fermee) -> String:
	var nommee := CaseDonjon.get_serrure_competence(case_fermee)
	return nommee if not nommee.is_empty() else COMPETENCE_DEFAUT


## EN d100 : la chance de base (%) et la difficulté qui la réduit pour une serrure — le placeable d'abord
## (ses propres `cible_d100` / `difficulte_d100`), sinon la case (voir CaseDonjon).
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95).
static func get_cible_d100(case_fermee) -> int:
	var placeable := CaseDonjon.get_placeable(case_fermee)
	return placeable.cible_d100 if placeable != null else CaseDonjon.get_cible_d100(case_fermee)


static func get_difficulte_d100(case_fermee) -> int:
	var placeable := CaseDonjon.get_placeable(case_fermee)
	return placeable.difficulte_d100 if placeable != null else CaseDonjon.get_difficulte_d100(case_fermee)


## Crocheter une serrure. Le spécialiste du groupe s'y colle (le meilleur score passif) — ou l'ACTEUR
## désigné par l'écran (`acteur`), qui doit être vivant —, le système de règles juge. Renvoie :
##   reussi   : bool               — vrai si la serrure cède
##   resultat : ResultatCompetence — le jet joué, null si rien n'a été joué
##   qui      : FicheEntite        — celui qui a crocheté
##   phrases  : Array[String]      — ce qu'on raconte au joueur
static func crocheter(
	case_fermee, membres: Array[FicheEntite], regles: ReglesCombat, acteur: FicheEntite = null
) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if membres.is_empty() or regles == null:
		return retour

	var competence := get_competence(case_fermee)
	var qui: FicheEntite = null
	if acteur != null and acteur.est_vivant():
		qui = acteur
	else:
		qui = Fouille.get_meilleur_pour(membres, competence, regles)
	if qui == null:
		return retour

	var verdict := regles.resoudre_competence(
		qui, competence, get_difficulte(case_fermee), false,
		get_cible_d100(case_fermee), get_difficulte_d100(case_fermee)
	)
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		(retour["phrases"] as Array[String]).append(
			Traduction.texte("SERRURE_CROCHETER_TEXT_TRITURE_SERRURE") % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append(Traduction.texte("SERRURE_CROCHETER_TEXT_FAIT_CEDER") % qui.nom)
	return retour


## ==============================================================================
## ENFONCER : quand personne ne sait crocheter
## ==============================================================================

## Peut-on l'ENFONCER ? Il faut que la donnée déclare une solidité (voir `FichePlaceable.dd_solidite_d20`) :
## une porte sans solidité ne cède qu'à sa clé ou au crochetage.
static func est_forcable(case_fermee) -> bool:
	return get_solidite(case_fermee) > 0


## La solidité de la chose : 0 = rien à enfoncer.
static func get_solidite(case_fermee) -> int:
	return CaseDonjon.get_solidite_d20(case_fermee)


## Enfoncer une porte ou un coffre : le plus FORT du groupe y va de tout son poids, et c'est
## l'athlétisme (la Force) qui juge, contre la solidité de la chose. Renvoie la même forme que
## `crocheter()` — l'écran traite les deux gestes de la même façon.
## Un ÉCHEC fait du BRUIT, et c'est tout : rien n'est écrit dans la partie ici (voir le contrat du
## module). Une porte qu'on enfonce peut aussi s'ouvrir sur un piège — c'est l'affaire de l'appelant.
static func forcer(
	case_fermee, membres: Array[FicheEntite], regles: ReglesCombat, acteur: FicheEntite = null
) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if membres.is_empty() or regles == null or not est_forcable(case_fermee):
		return retour

	var qui: FicheEntite = null
	if acteur != null and acteur.est_vivant():
		qui = acteur
	else:
		qui = Fouille.get_meilleur_pour(membres, COMPETENCE_FORCER, regles)
	if qui == null:
		return retour

	var verdict := regles.resoudre_competence(
		qui, COMPETENCE_FORCER, get_solidite(case_fermee), false,
		get_cible_d100(case_fermee), get_difficulte_d100(case_fermee)
	)
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		(retour["phrases"] as Array[String]).append(
			Traduction.texte("SERRURE_FORCER_TEXT_ARC_BOUTE") % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append(Traduction.texte("SERRURE_FORCER_TEXT_ENFONCE_PORTE") % qui.nom)
	return retour
