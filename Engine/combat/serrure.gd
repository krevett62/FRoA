class_name Serrure

## LES SERRURES : une porte ou un coffre fermé à clé, qu'un CROCHETAGE peut ouvrir.
##
## C'est la même donnée de case que les autres événements (DonjonEtage.evenements_cases) :
##
##   { "type": "PORTE_VERROUILLEE",  # ou "COFFRE_VERROUILLE"
##     "difficulte": 20,             # la difficulté cible (défaut : DIFFICULTE_DEFAUT)
##     "competence": "crochetage",   # facultatif : ce qui ouvre, par défaut le crochetage
##     "message": "Une serrure naine, massive." }
##
## Une porte VERROUILLÉE se reconnaît aussi au code « PV » de la grille (voir DonjonEtage et
## dungeon.gd) : même sans événement déclaré, elle se crochète à la difficulté par défaut.
##
## CONTRAT : comme Fouille et Piege, ces fonctions ne RETIENNENT rien. C'est l'écran qui inscrit
## ce qui est ouvert dans GameState.serrures_ouvertes (donc dans la sauvegarde).

## Types d'événement qui sont des serrures.
const TYPES_SERRURES: Array[String] = ["PORTE_VERROUILLEE", "COFFRE_VERROUILLE"]

## Difficulté d'une serrure dont la donnée ne dit rien : de quoi résister à un débutant, pas à
## un spécialiste.
const DIFFICULTE_DEFAUT: int = 15

## Compétence qui ouvre une serrure quand la donnée n'en désigne pas d'autre.
const COMPETENCE_DEFAUT: String = "crochetage"

## ⭐ COMPÉTENCE QUI ENFONCE, quand personne ne sait crocheter : l'athlétisme, c'est-à-dire la FORCE
## (voir `GameConstants.COMPETENCES` : « athletisme » → caractéristique « force »). C'est la
## possibilité d'un groupe de brutes : sans elle, une porte fermée arrêterait une partie entière.
const COMPETENCE_FORCER: String = "athletisme"


## ⭐⭐⭐ LE MATÉRIEL DE BRICOLAGE (demande de l'auteur, 6 déc. 2026) : « nécessaire d'en avoir au minimum 1
## pour essayer de crocheter une serrure ». La règle est ICI, la dépense reste à l'appelant — comme pour
## l'or d'une auberge.
const MATERIEL_PAR_TENTATIVE: int = 1

## ⭐⭐⭐ L'ÉCHEC QUI CASSE L'OUTIL (demande de l'auteur, 8 déc. 2026) : « casse un outil en cas d'échec de
## plus de 5 points ». Un raté de deux points, c'est une tige qui ripe ; un raté de six, c'est la tige
## qui casse dans la serrure. « Plus de cinq » à la virgule près : six points d'écart cassent, cinq non.
## ⚠️ L'écart se lit sur le jet (`ResultatCompetence.get_marge()`, négatif quand on manque) — en d100,
## c'est l'écart du seuil à sa barre, et la règle vaut donc pour les deux systèmes sans les connaître.
const ECART_QUI_CASSE: int = 5


## Ce qu'une tentative a consommé : RIEN quand la serrure a cédé, un matériel quand elle a résisté
## D'ASSEZ PEU pour que l'outil survive — et pas assez fort, l'outil casse.
##
## ⚠️ `marge` est la marge de réussite du jet (`get_marge()`) : négative sur un échec, et plus elle est
## basse, plus le raté est gros. On la demande pour trancher ; sans elle (0), on ne casse rien — c'est
## l'appelant qui sait, et lui seul.
static func materiel_consomme(reussi: bool, marge: int = 0) -> int:
	if reussi:
		return 0
	if marge < -ECART_QUI_CASSE:
		return MATERIEL_PAR_TENTATIVE
	return 0


## Cette case est-elle une serrure déclarée ?
## Deux formes : l'ancienne (« PORTE_VERROUILLEE » / « COFFRE_VERROUILLE » dans le type) et la
## nouvelle, un placeable qui déclare sa difficulté de serrure (voir `FichePlaceable`).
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


## Crocheter une serrure. Le spécialiste du groupe s'y colle (le meilleur score passif), le
## système de règles juge. Renvoie :
##   reussi   : bool                 — vrai si la serrure cède
##   resultat : ResultatCompetence   — le jet joué (détail compris), null si rien n'a été joué
##   qui      : FicheEntite          — celui qui a crocheté
##   phrases  : Array[String]        — ce qu'on raconte au joueur
static func crocheter(case_fermee, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if membres.is_empty() or regles == null:
		return retour

	var competence := get_competence(case_fermee)
	var qui := Fouille.get_meilleur_pour(membres, competence, regles)
	if qui == null:
		return retour

	var verdict := regles.resoudre_competence(qui, competence, get_difficulte(case_fermee))
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		(retour["phrases"] as Array[String]).append(
			"%s triture la serrure, sans plus de résultat qu'un bruit de métal." % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append("%s fait céder la serrure." % qui.nom)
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


## ENFONCER une porte ou un coffre : le plus FORT du groupe y va de tout son poids, et c'est
## l'athlétisme (la Force) qui juge, contre la solidité de la chose. Renvoie la même forme que
## `crocheter()` — l'écran traite les deux gestes de la même façon.
## ⚠️ Un ÉCHEC fait du BRUIT, et c'est tout : rien n'est écrit dans la partie ici (voir le contrat du
## module). Une porte qu'on enfonce peut aussi s'ouvrir sur un piège — c'est l'affaire de l'appelant.
static func forcer(case_fermee, membres: Array[FicheEntite], regles: ReglesCombat) -> Dictionary:
	var retour := {
		"reussi": false,
		"resultat": null,
		"qui": null,
		"phrases": [] as Array[String],
	}
	if membres.is_empty() or regles == null or not est_forcable(case_fermee):
		return retour

	var qui := Fouille.get_meilleur_pour(membres, COMPETENCE_FORCER, regles)
	if qui == null:
		return retour

	var verdict := regles.resoudre_competence(qui, COMPETENCE_FORCER, get_solidite(case_fermee))
	retour["resultat"] = verdict
	retour["qui"] = qui
	if verdict == null or not verdict.valide or not verdict.reussi:
		(retour["phrases"] as Array[String]).append(
			"%s s'arc-boute contre la porte, qui ne bouge pas d'un pouce." % qui.nom
		)
		return retour

	retour["reussi"] = true
	(retour["phrases"] as Array[String]).append("%s enfonce la porte d'un coup d'épaule." % qui.nom)
	return retour
