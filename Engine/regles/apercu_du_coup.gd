class_name ApercuDuCoup
extends RefCounted

## Ce qu'un coup va donner — la porte unique d'une fenêtre de combat.
##
## Il ne juge rien lui-même : il appelle les MÊMES fonctions que le combat, dans le même ordre, et rend des
## nombres prêts à écrire. Les deux pourcentages viennent de `ReglesStrategiques.chances_de_toucher`
## (esquive adverse soustraite) et `bonus_de_toucher` (équipement tenu), les dégâts de
## `ReglesD100.valeurs_degats`, comme `resoudre_capacite`.
##
## Il NE LANCE AUCUN DÉ (cela décalerait tous les jets suivants) : le dé se lit à sa MOYENNE
## (`DiceUtils.get_mean_value`). Servi pour la FAMILLE DU d100 ; la chance de toucher vaut -1 si le système
## n'en donne pas (voir `ResultatAttaque.pourcentage_toucher`).


## Les deux panneaux d'un coup, prêts à écrire : celui de l'attaquant, et celui d'en face.
##
## La capacité n'appartient qu'à l'attaquant : celui d'en face est jugé sur SON attaque de base, ce qu'il
## ferait s'il portait un coup à son tour. Le jeu n'a pas d'échange automatique — la « riposte » n'existe
## que comme EFFET d'une passive (voir `GameConstants.Effect.RIPOSTE`) : le panneau d'en face est un
## PROFIL, pas la promesse qu'il frappera.
static func des_deux_cotes(regles: ReglesD100, attaquant: FicheEntite, defenseur: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	return {
		"attaquant": d_un_attaquant(regles, attaquant, defenseur, capacite),
		"defenseur": d_un_attaquant(regles, defenseur, attaquant, null),
	}


## Ce qu'un combattant a contre un autre, en un dictionnaire.
##
## FORME — les clés que la fenêtre lit :
##   • `nom` — le nom de la fiche, tel quel. La COULEUR DU CAMP ne vient pas d'ici : l'écran seul sait qui il
##     a mis d'un côté ou de l'autre (voir `CombatTactique._est_du_cote_des_heros`) ;
##   • `pv`, `pv_max`, `pv_temporaires`, `mp`, `mp_max` — la réserve du moment et son plafond, ce que lit
##     aussi la vignette de combat (`Scenes/Hub/hero_battle_card.gd::actualiser`) ;
##   • `toucher`, `critique` — les DEUX POURCENTAGES EN %, ou -1 quand le système n'en donne pas ;
##   • `degats_min`, `degats_max` — la fourchette que les règles annoncent pour ce coup ;
##   • `arme` — le nom de l'arme tenue en main principale, vide s'il n'y en a pas.
static func d_un_attaquant(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite = null) -> Dictionary:
	var pourcentages := _pourcentages(regles, qui, contre, capacite)
	var degats := _degats(regles, qui, contre, capacite)
	return {
		"nom": qui.nom,
		"pv": qui.pv_actuels,
		"pv_max": qui.get_pv_max_totale(),
		"pv_temporaires": qui.get_pv_temporaires(),
		"mp": qui.mp_actuels,
		"mp_max": qui.get_mp_max_totale(),
		"toucher": int(pourcentages.get("toucher", -1)),
		"critique": int(pourcentages.get("critique", -1)),
		"degats_min": degats.x,
		"degats_max": degats.y,
		"arme": _nom_de_l_arme(qui),
	}


## Les deux pourcentages du mode stratégique — ceux que le combat jugera, esquive adverse et équipement
## compris (`pourcentages_du_coup` appelle `bonus_de_toucher` et `bonus_de_critique`, donc l'ARME TENUE,
## et bascule d'un profil à l'autre selon que le coup est une arme ou un pouvoir — voir `profil_physique`).
##
## Un système qui n'en donne pas rend un dictionnaire VIDE, et les deux clés manquantes laissent -1 : c'est
## la convention du projet (voir `ResultatAttaque.pourcentage_toucher`).
static func _pourcentages(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite) -> Dictionary:
	var strategiques := regles as ReglesStrategiques
	if strategiques == null:
		return {}
	return strategiques.pourcentages_du_coup(qui, contre, capacite)


## La fourchette de dégâts — le MÊME chemin que le combat, sans un dé de lancé :
##   1. ce que la stat de dégâts donne, plus la MOYENNE de la formule (`get_mean_value`, qui ne lance rien) ;
##   2. ce que la stat de défense en retire ;
##   3. le facteur des dégâts : les résistances de la cible, et sa POSTURE de défense ;
##   4. les bornes, avec la variance du système.
##
## Le paquet des dégâts se demande à la règle (`ReglesD100.valeurs_degats`, que `resoudre_capacite` appelle
## aussi) : elle y inclut les bonus conditionnels du triangle des DEUX CÔTÉS et construit `du_peuple`
## elle-même quand il est vide.
static func _degats(regles: ReglesD100, qui: FicheEntite, contre: FicheEntite,
		capacite: FicheCapacite) -> Vector2i:
	if regles == null:
		return Vector2i.ZERO
	var params: ParametresD100 = regles.parametres_de(capacite)
	# Le paquet des dégâts se demande à la règle, il ne se recompose pas, et SANS lancer le dé (`false`, et un
	# paquet vide que la règle construit elle-même) : recopier la seule statistique laisserait de côté les
	# bonus conditionnels du triangle, qui jouent des deux côtés.
	var valeurs := regles.valeurs_degats(qui, contre, capacite, {}, false)
	# La posture défensive se lit sur la cible, et seulement pour des dégâts de PV (voir
	# ReglesD100.resoudre_capacite).
	var se_defend := params.type_effet == GameConstants.Effect.DAMAGE \
		and params.cible_effet == GameConstants.EffectTarget.HP \
		and contre.a_le_statut("defense")
	# La catégorie de la source : l'aperçu lit les protections comme la résolution, une source qui perce une
	# résistance ne s'y heurte pas (voir GameConstants.rarete_perce et ReglesD100.resoudre_capacite).
	var facteur: float = regles.facteur_des_degats(contre, regles.element_effectif(qui, capacite, true),
		capacite, se_defend, qui.categorie_de_l_attaque(capacite))
	return regles.bornes_degats(
		valeurs.valeur, valeurs.defense, facteur, params.variance_degats, qui.level, contre.level
	)


## L'arme qui frappe : celle de la MAIN PRINCIPALE, la même que lit le mode stratégique (voir
## `ReglesStrategiques.arme_de`). Vide quand il n'y en a pas : la fenêtre n'écrit alors aucune ligne d'arme.
static func _nom_de_l_arme(qui: FicheEntite) -> String:
	var arme := ReglesStrategiques.arme_de(qui)
	return "" if arme == null else arme.get_nom_affiche()
