class_name EffetsDuTerrain
extends RefCounted

## Les effets d'une case de terrain, pendant un combat.
##
## Trois moments : l'« effet statique » (tant que l'unité se tient sur la case), « à chaque tour » (dégâts,
## soins au début du tour) et « événement » (un effet unique, celui de la PREMIÈRE unité arrivée).
##
## Elle est la MÉMOIRE DU COMBAT pour ces effets : quelles cases ont déjà déclenché leur événement, et quelle
## source chaque unité porte. Les effets sont appliqués par `ApplicationEffets` (le chemin du piège, de l'autel
## et du sort) ; l'effet statique se REPREND par le NOM DE SOURCE que la case pose
## (`FicheEntite.retirer_etats_de_source`).
##
## Elle ne connaît ni écran ni combattant : elle lit un `PlateauTactique` et une `FicheTypeDeTerrain`, et rend
## des listes d'`EffetCapacite`. Le plateau ne sait rien des effets ; c'est l'écran qui l'appelle, aux deux
## endroits où un pas et un tour se décident (`CombatTactique._deplacer`, `_ouvrir_le_tour`). À INSTANCIER PAR
## COMBAT, jamais partagée : « l'événement a déjà eu lieu » est un fait du combat en cours.

## Le NOM que la case donne à ce qu'elle pose : c'est lui qui permet de le reprendre.
## Il est PRÉFIXÉ parce que `retirer_etats_de_source` compare des NOMS : un terrain qui s'appellerait
## « Poison » retirerait les poisons du jeu en emmenant son unité ailleurs.
const PREFIXE_DE_LA_SOURCE: String = "TERRAIN_PREFIXE_DE_LA_SOURCE"

## Les cases dont l'ÉVÉNEMENT a déjà eu lieu dans ce combat : `Vector2i` → true. En lecture seule pour un
## appelant : `a_deja_declenche` et `marquer_declenchee` la font vivre.
var cases_declenchees: Dictionary = {}

## La SOURCE que chaque unité porte en ce moment : unité → le nom posé par sa case. De quoi reprendre
## EXACTEMENT ce qu'on a donné, même si la case d'arrivée n'a rien à voir avec la précédente.
var sources_portees: Dictionary = {}


## ==============================================================================
## CE QU'UNE CASE DÉCLARE — quatre lectures, une seule porte sur le terrain
## ==============================================================================

## Le TYPE DE TERRAIN D'UNE CASE, ou null — la porte unique de ce fichier, par laquelle se lisent les trois
## moments.
static func type_de(plateau: PlateauTactique, case_visee: Vector2i) -> FicheTypeDeTerrain:
	if plateau == null:
		return null
	return plateau.terrain_de(case_visee)


## Le NOM DE SOURCE d'une case : le nom de son type, son identifiant à défaut, et rien quand la case ne porte
## aucun type (une case muette ne pose rien).
static func source_de(plateau: PlateauTactique, case_visee: Vector2i) -> String:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return ""
	var nom := type_du_sol.nom.strip_edges()
	if nom.is_empty():
		nom = type_du_sol.id.strip_edges()
	if nom.is_empty():
		return ""
	return Traduction.texte(PREFIXE_DE_LA_SOURCE) + nom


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


## Le nom du PATRON D'ÉVÉNEMENT de cette case : c'est un SCRIPT, joué par l'écran AVANT les effets (voir
## `CombatTactique`). C'est un NOM, jamais un chemin de fichier : le carrefour des patrons vit dans
## `Engine/patrons/`, et ce fichier ne le connaît pas.
static func script_de(plateau: PlateauTactique, case_visee: Vector2i) -> String:
	var type_du_sol := type_de(plateau, case_visee)
	if type_du_sol == null:
		return ""
	return type_du_sol.script_d_evenement.strip_edges()


## Cette case a-t-elle quelque chose à déclencher ? Vrai s'il y a un SCRIPT ou des EFFETS, ou les deux. C'est la
## question que l'écran pose avant de marquer la case : une case muette ne marque rien du tout.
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


## Marque une case comme servie. L'appelant la marque AVANT d'appliquer : une dalle qui tue sa victime ne doit
## pas tuer la suivante.
func marquer_declenchee(case_visee: Vector2i) -> void:
	cases_declenchees[case_visee] = true


## ==============================================================================
## LES TROIS MOMENTS, APPLIQUÉS — chacun rend les phrases du journal
## ==============================================================================

## L'effet statique d'une case : on reprend celui de la case précédente, puis on pose celui de celle où l'on
## est. Le bonus dure donc tant qu'on reste, et s'en va quand on part.
##
## On reprend MÊME quand la case d'arrivée ne dit rien : sans cela, s'éloigner d'une colline garderait son
## bonus pour toujours. C'est ce qui rend l'appel IDEMPOTENT — on peut l'appeler à chaque pas ET au début de
## chaque tour, ce qui rattrape aussi le déploiement, où personne ne « marche » sur sa case.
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


## Ce que la case fait au début d'un tour : des dégâts, des soins.
##
## La source est celle de la case, comme pour l'effet statique : ce que le sol pose (un enlisement, une
## brûlure) appartient au sol et s'en va avec lui.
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


## Les effets de l'événement d'une case, appliqués.
##
## Cette porte n'écrit aucune mémoire : c'est L'ÉCRAN qui décide qu'une case se déclenche
## (`a_quelque_chose_a_declencher` puis `marquer_declenchee`), parce que l'événement peut être un SCRIPT — et
## un script a besoin d'un écran, jamais d'une règle. Le « une seule fois » se tient donc du côté de
## l'appelant, qui marque AVANT de jouer quoi que ce soit.
##
## Une unité qui n'est pas sur le plateau (ou est morte) ne reçoit rien.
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


## Reprendre ce que la case avait posé, et oublier qu'elle l'a posé : appelée quand l'unité s'en va, et avant
## chaque nouvelle pose (voir `rafraichir_le_sol`). Sans effet quand l'unité ne portait rien.
func retirer_le_sol_de(unite: FicheEntite) -> void:
	if unite == null:
		return
	var source: String = str(sources_portees.get(unite, ""))
	if not source.is_empty():
		unite.retirer_etats_de_source(source)
	sources_portees.erase(unite)


## L'application elle-même, en un seul endroit : c'est `ApplicationEffets` qui juge (sauvegarde de chaque effet,
## mitigation, états), comme pour un piège ou un sort. Aucune sauvegarde n'est autorisée ici : un terrain n'a
## pas de difficulté à opposer, et c'est l'EFFET qui décide de ce qu'un jet réussi annule.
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
