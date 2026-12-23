class_name EffetsDuTerrain
extends RefCounted

## ⭐⭐⭐⭐⭐ LES EFFETS D'UNE CASE DE TERRAIN, PENDANT UN COMBAT (23 déc. 2026).
##
## Trois moments, ses mots : « effet statique » (appliqué à l'unité qui se tient sur la case, et qui dure tant
## qu'elle y est), « à chaque tour » (au début de chaque tour, des dégâts, des soins), et « événement » (un effet
## unique, celui de la PREMIÈRE unité arrivée).
##
## ⚠️⚠️ ELLE EST LA MÉMOIRE DU COMBAT POUR CES EFFETS, ET RIEN D'AUTRE : quelles cases ont déjà déclenché leur
## événement, et quelle source chaque unité porte. Les effets, eux, sont appliqués par `ApplicationEffets` — le
## chemin du piège, de l'autel et du sort —, et l'effet statique se REPREND comme la charge et la fatigue : par le
## NOM DE SOURCE que la case donne à ce qu'elle pose (`FicheEntite.retirer_etats_de_source`).
##
## ⚠️⚠️ ELLE NE CONNAÎT NI ÉCRAN NI COMBATTANT : elle lit un `PlateauTactique` et une `FicheTypeDeTerrain`, et
## rend des listes d'`EffetCapacite`. ⭐ Le plateau, lui, ne sait toujours RIEN des effets — c'est cette classe qui
## les rapproche, et c'est l'écran qui l'appelle, aux deux endroits où un pas et un tour se décident
## (`CombatTactique._deplacer` et `_ouvrir_le_tour`).
##
## ⚠️⚠️ ET ELLE EST FAITE POUR ÊTRE INSTANCIÉE PAR COMBAT, jamais partagée : « l'événement a déjà eu lieu » est un
## fait du combat en cours, pas du terrain. La même case jouée deux fois doit pouvoir déclencher deux fois.

## ⭐⭐⭐⭐⭐ LE NOM QUE LA CASE DONNE À CE QU'ELLE POSE, ET C'EST LUI QUI PERMET DE LE REPRENDRE.
## ⚠️⚠️ IL EST PRÉFIXÉ, ET PAS PAR COQUETTERIE : `retirer_etats_de_source` compare des NOMS, et un terrain qui
## s'appellerait « Poison » retirerait les poisons du jeu en emmenant son unité ailleurs. Le préfixe réserve le
## vocabulaire au sol, pour toujours.
const PREFIXE_DE_LA_SOURCE: String = "Le sol — "

## Les cases dont l'ÉVÉNEMENT a déjà eu lieu dans ce combat : `Vector2i` → true. ⚠️ En lecture seule pour un
## appelant : c'est `a_deja_declenche` et `marquer_declenchee` qui la font vivre.
var cases_declenchees: Dictionary = {}

## LA SOURCE QUE CHAQUE UNITÉ PORTE EN CE MOMENT : unité → le nom posé par sa case. C'est ce qui permet de
## reprendre EXACTEMENT ce qu'on a donné, même si la case d'arrivée n'a rien à voir avec la précédente.
var sources_portees: Dictionary = {}


## ==============================================================================
## CE QU'UNE CASE DÉCLARE — quatre lectures, une seule porte sur le terrain
## ==============================================================================

## LE TYPE DE TERRAIN D'UNE CASE, ou null — la porte unique de ce fichier, pour que les trois moments se lisent
## tous de la même façon (et pour qu'un futur lecteur n'ait qu'un endroit à connaître).
static func type_de(plateau: PlateauTactique, case_visee: Vector2i) -> FicheTypeDeTerrain:
	if plateau == null:
		return null
	return plateau.terrain_de(case_visee)


## LE NOM DE SOURCE D'UNE CASE : le nom de son type, son identifiant à défaut, et RIEN quand la case ne porte
## aucun type (le silence) — une case muette ne pose rien, donc elle n'a rien à nommer.
static func source_de(plateau: PlateauTactique, case_visee: Vector2i) -> String:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return ""
	var nom := type_du_sol.nom.strip_edges()
	if nom.is_empty():
		nom = type_du_sol.id.strip_edges()
	if nom.is_empty():
		return ""
	return PREFIXE_DE_LA_SOURCE + nom


## CE QUE LA CASE FAIT À QUI S'Y TIENT, tant qu'il y est.
static func effet_statique_de(plateau: PlateauTactique, case_visee: Vector2i) -> Array[EffetCapacite]:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return [] as Array[EffetCapacite]
	return type_du_sol.effet_statique


## CE QU'ELLE FAIT AU DÉBUT DE CHAQUE TOUR qu'on y passe.
static func effet_du_tour_de(plateau: PlateauTactique, case_visee: Vector2i) -> Array[EffetCapacite]:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return [] as Array[EffetCapacite]
	return type_du_sol.a_chaque_tour


## CE QU'ELLE FAIT UNE SEULE FOIS, À LA PREMIÈRE UNITÉ QUI Y ARRIVE.
static func evenement_de(plateau: PlateauTactique, case_visee: Vector2i) -> Array[EffetCapacite]:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return [] as Array[EffetCapacite]
	return type_du_sol.evenement


## ⭐⭐⭐⭐⭐ LE NOM DU PATRON D'ÉVÉNEMENT DE CETTE CASE (23 déc. 2026) — « un texte, l'arrivée d'unités sur la
## carte » : c'est un SCRIPT, et il est joué par l'écran AVANT les effets (voir `CombatTactique`).
## ⚠️ C'est un NOM, jamais un chemin de fichier : le carrefour des patrons vit dans `Engine/patrons/`, et ce
## fichier-ci ne le connaît même pas — c'est l'écran qui appelle les deux.
static func script_de(plateau: PlateauTactique, case_visee: Vector2i) -> String:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return ""
	return type_du_sol.script_d_evenement.strip_edges()


## ⭐⭐⭐⭐ CETTE CASE A-T-ELLE QUELQUE CHOSE À DÉCLENCHER ? Vrai s'il y a un SCRIPT ou des EFFETS — les deux
## ensemble ou l'un des deux. ⚠️ C'est la question que l'écran pose avant de marquer la case : une case qui n'a
## QU'un script doit se déclencher, et une case muette ne doit rien marquer du tout.
static func a_quelque_chose_a_declencher(plateau: PlateauTactique, case_visee: Vector2i) -> bool:
	if not script_de(plateau, case_visee).is_empty():
		return true
	return not evenement_de(plateau, case_visee).is_empty()


## ==============================================================================
## LA MÉMOIRE DU COMBAT
## ==============================================================================

## Cette case a-t-elle déjà déclenché son événement, dans CE combat ?
func a_deja_declenche(case_visee: Vector2i) -> bool:
	return cases_declenchees.has(case_visee)


## Marque une case comme servie. ⚠️ L'appelant la marque AVANT d'appliquer : une dalle qui tue sa victime ne doit
## pas tuer la suivante, et c'est très exactement ce que « une seule fois » veut dire.
func marquer_declenchee(case_visee: Vector2i) -> void:
	cases_declenchees[case_visee] = true


## ==============================================================================
## LES TROIS MOMENTS, APPLIQUÉS — chacun rend les phrases du journal
## ==============================================================================

## ⭐⭐⭐⭐⭐ L'EFFET STATIQUE D'UNE CASE : ON REPREND CELUI DE LA CASE PRÉCÉDENTE, PUIS ON POSE CELUI DE CELLE OÙ
## L'ON EST (23 déc. 2026). Le bonus dure donc tant qu'on reste, et s'en va quand on part.
##
## ⚠️⚠️ ON REPREND MÊME QUAND LA CASE D'ARRIVÉE NE DIT RIEN : sans cela, s'éloigner d'une colline garderait son
## bonus pour toujours. C'est le même contrat que `Charge.rafraichir`, et c'est ce qui rend l'appel IDEMPOTENT —
## on peut donc appeler cette fonction à chaque pas ET au début de chaque tour, ce qui rattrape aussi le
## déploiement, où personne ne « marche » sur sa case.
func rafraichir_le_sol(
	unite: FicheEntite,
	plateau: PlateauTactique,
	regles: ReglesCombat
) -> Array[String]:
	var logs: Array[String] = []
	retirer_le_sol_de(unite)
	if unite == null or plateau == null or not unite.est_vivant():
		return logs
	var case_visee := plateau.origine_de(unite)
	var effets := effet_statique_de(plateau, case_visee)
	var source := source_de(plateau, case_visee)
	if effets.is_empty() or source.is_empty():
		return logs
	sources_portees[unite] = source
	logs.append_array(_appliquer(effets, unite, regles, source))
	return logs


## ⭐⭐⭐ CE QUE LA CASE FAIT AU DÉBUT D'UN TOUR : des dégâts, des soins.
##
## ⚠️⚠️ LA SOURCE EST CELLE DE LA CASE, comme pour l'effet statique, et c'est voulu : ce que le sol pose (un
## enlisement, une brûlure) appartient au sol et s'en va avec lui. Une unité qui quitte les lieux n'emporte donc
## pas l'état que la vase lui a laissé.
func effets_du_tour(
	unite: FicheEntite,
	plateau: PlateauTactique,
	regles: ReglesCombat
) -> Array[String]:
	if unite == null or plateau == null or not unite.est_vivant():
		return [] as Array[String]
	var case_visee := plateau.origine_de(unite)
	var effets := effet_du_tour_de(plateau, case_visee)
	if effets.is_empty():
		return [] as Array[String]
	return _appliquer(effets, unite, regles, source_de(plateau, case_visee))


## ⭐⭐⭐⭐⭐ LES EFFETS DE L'ÉVÉNEMENT D'UNE CASE, APPLIQUÉS (23 déc. 2026, sa demande : « un effet unique
## (première unité arrivée) »).
##
## ⚠️⚠️ CETTE PORTE N'ÉCRIT AUCUNE MÉMOIRE, ET C'EST VOULU : c'est L'ÉCRAN qui décide qu'une case se déclenche
## (`a_quelque_chose_a_declencher` puis `marquer_declenchee`), parce que l'événement d'une case peut être un
## SCRIPT — et un script a besoin d'un écran, jamais d'une règle. Le « une seule fois » se tient donc d'un seul
## côté : celui qui appelle, et il le fait AVANT de jouer quoi que ce soit.
##
## ⚠️ Une unité qui n'est pas sur le plateau (ou est morte) ne reçoit rien : le silence.
func appliquer_l_evenement(
	unite: FicheEntite,
	plateau: PlateauTactique,
	regles: ReglesCombat
) -> Array[String]:
	if unite == null or plateau == null or not unite.est_vivant():
		return [] as Array[String]
	var case_visee := plateau.origine_de(unite)
	if case_visee == Vector2i(-1, -1):
		return [] as Array[String]
	var effets := evenement_de(plateau, case_visee)
	if effets.is_empty():
		return [] as Array[String]
	return _appliquer(effets, unite, regles, source_de(plateau, case_visee))


## ⭐⭐⭐ REPRENDRE CE QUE LA CASE AVAIT POSÉ, ET OUBLIER QU'ELLE L'A POSÉ : appelée quand l'unité s'en va, et
## avant chaque nouvelle pose (voir `rafraichir_le_sol`). Elle est SANS EFFET quand l'unité ne portait rien, ce
## qui la rend sûre à appeler partout.
func retirer_le_sol_de(unite: FicheEntite) -> void:
	if unite == null:
		return
	var source: String = str(sources_portees.get(unite, ""))
	if not source.is_empty():
		unite.retirer_etats_de_source(source)
	sources_portees.erase(unite)


## L'APPLICATION ELLE-MÊME, EN UN SEUL ENDROIT : c'est `ApplicationEffets` qui juge (sauvegarde de chaque effet,
## mitigation, états), exactement comme pour un piège ou un sort. ⚠️ Aucune sauvegarde n'est autorisée ici : un
## terrain n'a pas de difficulté à opposer, et c'est l'EFFET qui décide de ce qu'un jet réussi annule.
func _appliquer(
	effets: Array[EffetCapacite],
	unite: FicheEntite,
	regles: ReglesCombat,
	source: String
) -> Array[String]:
	return ApplicationEffets.appliquer(
		effets,
		[unite] as Array[FicheEntite],
		regles,
		false,
		0,
		"",
		source,
		GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE,
		0
	)
