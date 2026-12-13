class_name Usage

## L'USAGE D'UN PLACEABLE : ce qu'il FAIT quand on l'active.
##
## Un autel qu'on prie, une statue qu'on touche, une tombe qu'on honore. Le vocabulaire est celui des
## POUVOIRS — des `EffetCapacite` (voir `FichePlaceable.effets_utilisation`) — et l'application est la
## MÊME que celle d'un piège : `ApplicationEffets`. Un seul endroit du projet décide donc comment une
## sauvegarde, une résistance ou un état se comportent.
##
## ⚠️ DEUX GESTES, DEUX MODULES, ET ILS NE SE MARCHENT PAS SUR LES PIEDS :
##   • FOUILLER, c'est `Fouille` — repérer, révéler, ouvrir, prendre le butin ;
##   • ACTIVER, c'est ici — prier un autel, pousser un levier, lire une stèle.
## Un coffre se fouille (son contenu), un autel s'active (ce qu'il fait) ; un placeable peut faire les
## deux, et c'est l'écran qui appelle l'un ou l'autre selon le geste du joueur.
##
## CONTRAT : comme `Piege` et `Fouille`, ce module ne RETIENT rien. Un autel qui ne bénit qu'une fois
## par repos est une affaire d'ÉCRAN (`GameState`), pas de règle — la fiche est la définition, l'état
## vit dans la partie.

## Activer un placeable : ses effets d'utilisation, puis son état. Renvoie les phrases à raconter —
## vide s'il n'y a rien à faire (un placeable sans usage, une troupe vide).
static func utiliser(placeable, membres: Array[FicheEntite], regles: ReglesCombat) -> Array[String]:
	var logs: Array[String] = []
	if placeable == null or membres.is_empty():
		return logs
	var effets := CaseDonjon.get_effets_utilisation(placeable)
	var statut := CaseDonjon.get_statut_utilisation(placeable)
	# Rien à faire : on ne raconte rien. C'est ce que lit l'écran pour ne pas proposer le geste.
	if effets.is_empty() and statut.strip_edges().is_empty():
		return logs

	for phrase in ApplicationEffets.appliquer(
			effets,
			ApplicationEffets.get_cibles(CaseDonjon.get_cible_utilisation(placeable), membres),
			regles,
			CaseDonjon.autorise_sauvegarde_utilisation(placeable),
			CaseDonjon.get_dd_sauvegarde_utilisation(placeable),
			statut,
			nom_de_la_source(placeable),
			CaseDonjon.get_type_sauvegarde_d20_utilisation(placeable),
			CaseDonjon.get_ability_d100_utilisation(placeable),
			# ⭐ LE NIVEAU D'EFFET DE L'USAGE : le même que celui d'un piège, pour que les deux sources parlent
			# d'une seule voix (voir FichePlaceable.niveau_effet_utilisation).
			CaseDonjon.get_niveau_effet_utilisation(placeable)):
		logs.append(phrase)
	return logs


## Le nom qu'on lit dans le journal pour cette source : celui du placeable, sinon son message, sinon
## « le lieu ». Un identifiant vide ne doit jamais apparaître dans une phrase.
static func nom_de_la_source(placeable) -> String:
	var fiche := CaseDonjon.get_placeable(placeable)
	if fiche != null and not fiche.nom.strip_edges().is_empty():
		return fiche.nom
	var message := CaseDonjon.get_message(placeable)
	return message if not message.is_empty() else "Le lieu"


## ==============================================================================
## COMBIEN DE FOIS ON PEUT L'ACTIVER (la répétition)
## ==============================================================================
## La FICHE dit ce qui est permis (`FichePlaceable.usage_unique`, `usage_delai_minutes`), l'écran
## retient quand on l'a fait (`GameState.usages_placeables`), et les deux fonctions ci-dessous
## JUGENT. Comme tout ce module, elles ne retiennent rien : elles comparent deux instants.

## La valeur à lire dans la partie quand le placeable n'a JAMAIS été activé.
const JAMAIS_UTILISE: float = -1.0


## ⭐⭐ LE CŒUR DE LA RÈGLE, SANS FICHE : ces quatre valeurs sont tout ce qu'il y a à comparer, et elles
## vivent sur DEUX classes différentes selon ce qu'on active — une `FichePlaceable` (ci-dessous) ou un
## `FicheSite` de type SITE (voir `PointInteret`). La règle est donc écrite UNE fois, ici, et les deux
## fonctions qui suivent ne font que la LIRE.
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


## Le placeable a-t-il le droit d'être activé maintenant ? `dernier_usage` est l'heure du dernier
## usage REPRISE DANS LA PARTIE, en minutes de jeu (voir `GameState.get_minutes_de_jeu`), ou
## `JAMAIS_UTILISE` quand il n'y en a pas. Sans fiche, on ne sait rien : on dit oui.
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


## Combien de minutes il reste à patienter avant de pouvoir y revenir (0 quand on peut y aller tout
## de suite). ⚠️ Un usage UNIQUE ne se « recharge » jamais : c'est `est_disponible` qui le dit, et
## ici l'on renvoie 0 — il n'y a pas de délai à attendre, c'est terminé.
static func minutes_restantes(placeable, dernier_usage: float, maintenant: float) -> float:
	var fiche := CaseDonjon.get_placeable(placeable)
	if fiche == null:
		return 0.0
	return minutes_restantes_avec(fiche.usage_unique, fiche.usage_delai_minutes, dernier_usage, maintenant)
