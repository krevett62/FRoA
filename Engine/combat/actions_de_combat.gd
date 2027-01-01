class_name ActionsDeCombat
extends RefCounted

## Ce qu'un combattant fait pendant son tour : le vocabulaire et la règle, sans une ligne d'écran.
##
## Deux écrans se partagent ces actions : l'écran de combat d'origine (des groupes ennemis à une DISTANCE) et le
## combat tactique (une grille de cases). Le CIBLAGE les sépare — un groupe ici, une case là — et reste donc à
## l'écran ; le reste est ici, une fois pour les deux : le vocabulaire d'un ordre, ce qu'une action fait aux fiches
## et ce qu'un combattant peut proposer. Les phrases du journal, elles, restent aux écrans : une règle rend ce qui
## s'est passé, chacun le raconte à sa façon. Les deux systèmes passent par la même porte, le d100 comme le d20
## (colonnes `ReglesD100.parametres_de`, ÉLÉMENT porté par l'arme à défaut, `ReglesD100.resoudre_effet_secondaire`
## dont le verdict pose `etat_refuse`).
##
## Ce qui reste à descendre : LA SAUVEGARDE DU JUGE (l'effet qui porte la sauvegarde d'un ÉTAT) reste chez l'écran
## d'origine, qui la partage entre l'état et l'effet — un seul jet pour les deux ; L'APPLICATION DES EFFETS, où
## l'écran d'origine ne passe PAS par `ApplicationEffets` et garde sa propre lecture (`match effet_du_rendu.type`).

## ==============================================================================
## LE VOCABULAIRE D'UN ORDRE
## ==============================================================================

## Les mots du classeur, repris tels quels : ce sont ceux que combat.gd écrit déjà dans ses ordres, et c'est
## cette chaîne que les deux écrans lisent (`ordre.type`).
const ATTAQUE: String = "ATTAQUE"
const CAPACITE: String = "CAPACITE"
const OBJET: String = "OBJET"
const DEFENSE: String = "DEFENSE"
const CACHETTE: String = "CACHETTE"
const ATTENDRE: String = "ATTENDRE"

## Les trois actions que TOUT LE MONDE a, quoi qu'il porte. L'écran actuel les propose telles quelles, et le
## plateau fait de même : elles ne dépendent d'aucun objet ni d'aucune capacité.
const ACTIONS_DE_BASE: Array[String] = [ATTAQUE, DEFENSE, CACHETTE]

## Les compétences & aptitudes : ce qu'un personnage SAIT FAIRE, et qui ne se lance sur personne.
##
## Ce n'est PAS UN TYPE D'ORDRE : un ordre reste une ATTAQUE, une CACHETTE ou une CAPACITÉ. « Aptitudes » est un
## REGROUPEMENT D'AFFICHAGE : le menu demande cette famille-là et reçoit des entrées qui portent leur type habituel —
## ce qui fait entrer « Se cacher » dans ce menu sans changer ce que les écrans en font.
const APTITUDES: String = "APTITUDES"


## ==============================================================================
## CONSTRUIRE UN ORDRE
## ==============================================================================

## Un ordre d'attaque : `cible` est CE QUE L'ÉCRAN SAIT VISER — un groupe d'ennemis pour l'écran d'origine,
## une créature pour le plateau. La règle ne s'en mêle pas, elle reçoit ce qu'on lui donne.
static func ordre_attaque(cible: Variant) -> Dictionary:
	return { "type": ATTAQUE, "groupe_cible": cible, "cibles": [] }


## Un ordre de capacité : la capacité, ses cibles DÉJÀ choisies, et le niveau d'emplacement payé (0 = aucun).
static func ordre_capacite(capacite: FicheCapacite, cibles: Array, niveau_slot: int = 0) -> Dictionary:
	return { "type": CAPACITE, "capacite": capacite, "cibles": cibles, "niveau_slot": niveau_slot }


static func ordre_defense() -> Dictionary:
	return { "type": DEFENSE, "cibles": [] }


static func ordre_cachette() -> Dictionary:
	return { "type": CACHETTE, "cibles": [] }


static func ordre_attendre() -> Dictionary:
	return { "type": ATTENDRE, "cibles": [] }


## ==============================================================================
## CE QU'UN COMBATTANT PEUT PROPOSER
## ==============================================================================

## Les actions possibles d'un combattant : trois actions de base, plus une entrée par capacité qu'il peut voir en
## combat, plus une par objet utilisable. Chaque entrée dit son TYPE (le vocabulaire ci-dessus) et l'objet de la
## fiche qui la porte (`capacite` ou `objet`, nul pour les actions de base).
##
## Ce n'est pas un menu : ni libellé, ni ordre d'affichage, ni bouton — c'est ce que l'écran METTRA en boutons.
static func actions_possibles(acteur: FicheEntite) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for type in ACTIONS_DE_BASE:
		actions.append({
			"type": type,
			"capacite": null,
			"objet": null,
			"utilisable": true,
			# Les trois actions de base coûtent une action STANDARD.
			"type_action": GameConstants.TypeAction.STANDARD,
		})
	if acteur == null:
		return actions
	for capacite in acteur.get_capacites_a_proposer_en_combat():
		actions.append({
			"type": CAPACITE,
			"capacite": capacite,
			"objet": null,
			"utilisable": acteur.peut_lancer(capacite),
			"type_action": capacite.type_action if capacite != null else GameConstants.TypeAction.STANDARD,
		})
	# `get_utilisations_disponibles()` rend des PAIRES — l'objet et le pouvoir qu'il servirait — et son filtre est
	# DÉJÀ fait (`peut_utiliser_objet`, sac et équipement confondus) : on ne le refait pas ici.
	for utilisation in acteur.get_utilisations_disponibles():
		var cap_servie: FicheCapacite = utilisation["capacite"]
		actions.append({
			"type": OBJET,
			"capacite": cap_servie,
			"objet": utilisation["objet"],
			"utilisable": true,
			"type_action": cap_servie.type_action if cap_servie != null else GameConstants.TypeAction.STANDARD,
		})
	return actions


## Ce que le menu « Compétences & aptitudes » propose : les aptitudes du personnage — celles que sa CLASSE lui a
## données (`DefinitionClasse.capacites`), un don, une origine, ou un objet qui les octroie.
##
## « Se cacher » n'est pas une action de base : elle est proposée par cette famille-là, à ceux dont la fiche la
## possède (`FicheCapacite.est_une_aptitude`) — même filtre, mêmes objets que la fiche. Le vocabulaire d'un ordre
## n'a pas bougé (`CACHETTE` reste un type d'ordre) : ce qui change est QUI la propose.
##
## Chaque entrée porte son TYPE (`APTITUDES`) et sa capacité : c'est ce que l'écran route, il demande à
## `PatronsDeCapacite` ce que le patron produit et appelle SON propre gestionnaire. Une aptitude sans patron connu
## reste listée.
static func aptitudes_possibles(acteur: FicheEntite) -> Array[Dictionary]:
	var aptitudes: Array[Dictionary] = []
	if acteur == null:
		return aptitudes
	for capacite in acteur.get_capacites_connues():
		if capacite == null or not capacite.est_une_aptitude():
			continue
		aptitudes.append({
			"type": APTITUDES,
			"capacite": capacite,
			"objet": null,
			"utilisable": acteur.peut_lancer(capacite),
			"type_action": capacite.type_action if capacite != null else GameConstants.TypeAction.STANDARD,
		})
	return aptitudes


## ==============================================================================
## L'ÉCONOMIE DES ACTIONS DU TOUR
## ==============================================================================
##
## Chaque créature dépense, pendant son tour, des réserves qui vivent sur sa fiche :
##   • `actions` actions STANDARD (1 par défaut) — `actions_restantes` en cours de tour ;
##   • `minor_actions` actions MINEURES (1 par défaut) — `minor_actions_restantes` en cours de tour ;
##   • un déplacement, dont la réserve est tenue par le plateau (`deplacement_depense`/`positions_atteignables`)
##     et, en classique, par le seul booléen `mouvement_utilise`.
## Une capacité déclare dans `FicheCapacite.type_action` ce qu'elle consomme (AUCUNE, MOUVEMENT, MINEURE ou
## STANDARD — STANDARD par défaut) ; une entrée d'action ou un ordre porte le même type. Les deux écrans passent
## par `peut_payer_l_action` et `payer_l_action`, une seule source pour les deux.
static func reinitialiser_le_tour(acteur: FicheEntite) -> void:
	if acteur == null:
		return
	# On verse les TOTAUX, pas les champs bruts : les cibles d'effet `ACTIONS` et `ACTIONS_MINEURES` s'ajoutent à la
	# base de la fiche (`FicheEntite.get_actions_max_totales`), et c'est ce total-là qui ouvre le tour.
	acteur.actions_restantes = acteur.get_actions_max_totales()
	acteur.minor_actions_restantes = acteur.get_actions_mineures_max_totales()
	acteur.mouvement_utilise = false


## Rend le type d'action qu'une entrée de `actions_possibles` ou d'`aptitudes_possibles` consomme.
## Une entrée montée à la main sans `type_action` lit celui de sa capacité, ou STANDARD à défaut.
static func type_action_de_l_entree(entree: Dictionary) -> GameConstants.TypeAction:
	if entree.has("type_action"):
		return _type_action_depuis_entier(int(entree["type_action"]))
	var cap: FicheCapacite = entree.get("capacite", null)
	return cap.type_action if cap != null else GameConstants.TypeAction.STANDARD


## Rend le type d'action qu'un ordre (celui du couloir, ou le choix d'un monstre) consomme. Un ordre de
## CAPACITÉ ou d'OBJET lit la capacité qu'il porte ; tout le reste (ATTAQUE, DÉFENSE, CACHETTE, ÉQUIPER) coûte
## une action STANDARD, et ATTENDRE ne consomme rien.
static func type_action_de_l_ordre(ordre: Dictionary) -> GameConstants.TypeAction:
	if ordre.has("type_action"):
		return _type_action_depuis_entier(int(ordre["type_action"]))
	var type := str(ordre.get("type", ""))
	if type == ATTENDRE:
		return GameConstants.TypeAction.AUCUNE
	if type == CAPACITE or type == OBJET:
		var cap: FicheCapacite = ordre.get("capacite", null)
		if cap != null:
			return cap.type_action
	return GameConstants.TypeAction.STANDARD


## Convertit un entier relu dans un ordre ou une entrée vers l'énuméré — GDScript refuse un `as` sur un
## énuméré, et une valeur inconnue retombe sur STANDARD plutôt que de lever.
static func _type_action_depuis_entier(valeur: int) -> GameConstants.TypeAction:
	match valeur:
		GameConstants.TypeAction.AUCUNE:
			return GameConstants.TypeAction.AUCUNE
		GameConstants.TypeAction.MOUVEMENT:
			return GameConstants.TypeAction.MOUVEMENT
		GameConstants.TypeAction.MINEURE:
			return GameConstants.TypeAction.MINEURE
		GameConstants.TypeAction.STANDARD:
			return GameConstants.TypeAction.STANDARD
	return GameConstants.TypeAction.STANDARD


## Ce combattant peut-il encore payer une action de ce type ?
## `mouvement_disponible` vient de l'écran : le plateau sait s'il reste des cases de déplacement, le classique
## laisse le défaut (vrai) et se fie à `mouvement_utilise`, qui est toute sa réserve de mouvement.
static func peut_payer_l_action(acteur: FicheEntite, type_action: GameConstants.TypeAction,
		mouvement_disponible: bool = true) -> bool:
	if acteur == null:
		return false
	match type_action:
		GameConstants.TypeAction.AUCUNE:
			return true
		GameConstants.TypeAction.MOUVEMENT:
			return mouvement_disponible and not acteur.mouvement_utilise
		GameConstants.TypeAction.MINEURE:
			return acteur.minor_actions_restantes > 0
		GameConstants.TypeAction.STANDARD:
			return acteur.actions_restantes > 0
	return false


## Paie une action de ce type si la réserve le permet. Rend vrai si quelque chose a été dépensé (ou si l'action
## était gratuite : elle est toujours payable), faux quand la réserve manque — et alors RIEN n'est débité.
static func payer_l_action(acteur: FicheEntite, type_action: GameConstants.TypeAction,
		mouvement_disponible: bool = true) -> bool:
	if not peut_payer_l_action(acteur, type_action, mouvement_disponible):
		return false
	match type_action:
		GameConstants.TypeAction.AUCUNE:
			pass
		GameConstants.TypeAction.MOUVEMENT:
			acteur.mouvement_utilise = true
		GameConstants.TypeAction.MINEURE:
			acteur.minor_actions_restantes = maxi(0, acteur.minor_actions_restantes - 1)
		GameConstants.TypeAction.STANDARD:
			acteur.actions_restantes = maxi(0, acteur.actions_restantes - 1)
	return true


## Le mot d'un type d'action, pour les refus et l'affichage. Jamais utilisé comme clé de donnée.
static func nom_du_type_action(type_action: GameConstants.TypeAction) -> String:
	match type_action:
		GameConstants.TypeAction.AUCUNE:
			return Traduction.texte("COMBAT_ACTION_NOM_DU_TYPE_ACTION_TEXT_AUCUNE")
		GameConstants.TypeAction.MOUVEMENT:
			return Traduction.texte("COMBAT_ACTION_NOM_DU_TYPE_ACTION_TEXT_MOUVEMENT")
		GameConstants.TypeAction.MINEURE:
			return Traduction.texte("COMBAT_ACTION_NOM_DU_TYPE_ACTION_TEXT_MINEURE")
		GameConstants.TypeAction.STANDARD:
			return Traduction.texte("COMBAT_ACTION_NOM_DU_TYPE_ACTION_TEXT_STANDARD")
	return "action"


## L'image d'une entrée d'action, prise sur la capacité ou sur l'objet (`icon` de la fiche).
##
## Elle vit ici et pas dans un écran : les deux sous-menus posent la même question, et une image écrite deux fois
## ferait deux vérités — même raison d'être qu'IconesDesActionsDeCombat.
##
## NULLE quand ni la capacité ni l'objet n'en portent : l'entrée s'affiche alors avec son seul mot, jamais avec une
## case vide.
static func icone_de(action: Dictionary) -> Texture2D:
	var capacite: FicheCapacite = action.get("capacite", null)
	if capacite != null and capacite.icon != null:
		return capacite.icon
	var objet: FicheItem = action.get("objet", null)
	if objet != null and objet.icon != null:
		return objet.icon
	return null


## ==============================================================================
## PORTER UN COUP
## ==============================================================================

## Le seul endroit qui sait ce qu'un coup fait à quelqu'un : on interroge les règles (`resoudre_attaque`), on fait
## subir les dégâts, on rend l'absorption — la séquence exacte de combat.gd::executer_attaque_arme, moins ce qu'elle
## raconte.
##
## Rend `valide`, `touche`, `critique`, `degats`, `soins`, `tombe`. Un coup qui touche sans faire de mal (`degats` à
## zéro) est un vrai résultat : le journal le dit à sa façon.
static func resoudre_un_coup(
	regles: ReglesCombat, attaquant: FicheEntite, defenseur: FicheEntite, main_secondaire: bool = false
) -> Dictionary:
	var rapport := {
		"resultat": null,
		"valide": false,
		"touche": false,
		"critique": false,
		"degats": 0,
		"soins": 0,
		"tombe": false,
	}
	if regles == null or attaquant == null or defenseur == null:
		return rapport

	var resultat := regles.resoudre_attaque(attaquant, defenseur, main_secondaire)
	rapport["resultat"] = resultat
	rapport["valide"] = resultat.valide
	if not resultat.valide:
		return rapport

	rapport["touche"] = resultat.a_touche()
	rapport["critique"] = resultat.est_critique()
	if resultat.a_touche():
		defenseur.subir_degats(resultat.degats)
		rapport["degats"] = resultat.degats
		# L'ABSORPTION : ce que la cible rend à son tour (voir combat.gd::_appliquer_absorption). Elle n'existe
		# que si les règles l'ont annoncée, et l'immense majorité des coups n'en a pas.
		if resultat.soins > 0:
			rapport["soins"] = defenseur.rendre_pv(resultat.soins)
	rapport["tombe"] = not defenseur.est_vivant()
	# LES SONS DU COUP : l'impact de l'arme tenue (`FicheItem.son_impact`), sinon l'attaque naturelle de la
	# créature (`FicheEntite.son_impact`), sinon le générique de la configuration ; le son de CRITIQUE en plus
	# (générique) ; puis la cible blessée, si elle survit. Un coup RATÉ ne joue aucun impact : il joue le son de
	# raté générique (`ConfigurationPartie.son_esquive_generique`), s'il est configuré. L'écrit est ici, dans la
	# couche partagée, pour que les DEUX écrans de combat sonnent pareil (voir `Son`). La MORT de la cible n'est pas
	# ici : elle se joue dans `FicheEntite.tomber_si_mort`, le seul endroit où elle s'inscrit (et qui choisit entre
	# le son de la fiche et le générique personnage / monstre).
	if bool(rapport["touche"]):
		# L'arme tenue l'emporte, l'attaque naturelle de la créature ensuite, le générique de la configuration en
		# dernier repli : voir `Son.jouer_le_son_d_impact`.
		Son.jouer_le_son_d_impact(attaquant.get_arme_equipee(), attaquant)
		if bool(rapport["critique"]):
			Son.jouer_le_son_de_coup_critique()
		if not bool(rapport["tombe"]):
			Son.jouer_son(defenseur.son_blessure)
	else:
		Son.jouer_le_son_de_coup_rate()
	return rapport


## LE SORT A-T-IL PORTÉ ? — Vrai dès qu'AU MOINS UNE cible du rapport de `lancer_une_capacite` a réellement reçu
## quelque chose : des dégâts, des soins, une réserve entamée ou empruntée, la mort, un état posé, ou une ligne
## d'effet non résistée qui a dit quelque chose (un renfort, un dissipe). Faux quand tout a raté ou que toutes les
## cibles ont résisté — c'est ce que les écrans demandent avant de jouer le son d'effet d'une capacité : un sort
## raté ne sonne pas son effet.
static func le_sort_a_porte(rapport: Dictionary) -> bool:
	if rapport.is_empty() or not bool(rapport.get("valide", false)):
		return false
	for entree in (rapport.get("par_cible", []) as Array):
		var detail: Dictionary = entree
		if bool(detail.get("resiste", false)):
			continue
		if bool(detail.get("etat_pose", false)):
			return true
		var resultat: ResultatAttaque = detail.get("resultat", null)
		if resultat != null and resultat.a_touche() and (resultat.degats > 0 or resultat.soins > 0):
			return true
		for ligne in (detail.get("lignes", []) as Array):
			if int(ligne.get("degats", 0)) > 0 or int(ligne.get("soins", 0)) > 0 \
					or int(ligne.get("perdu", 0)) > 0 or int(ligne.get("temporaires", 0)) > 0 \
					or bool(ligne.get("mort", false)) \
					or not (ligne.get("etats_poses", PackedStringArray()) as PackedStringArray).is_empty():
				return true
			if not bool(ligne.get("resiste", false)) and not (ligne.get("phrases", []) as Array).is_empty():
				return true
	return false


## Ce qu'un POUVOIR fait à quelqu'un par la voie du classeur (d100) : sa VALEUR vient de ses COLONNES
## (`ReglesD100.resoudre_capacite`), pas de ses effets — un pouvoir du classeur n'écrit aucun effet, ses dégâts, ses
## soins et ses renforts vivent dans ses paramètres. C'est le pendant de `resoudre_un_coup` pour une capacité.
##
## La règle vit ici et non dans l'écran (elle vivait dans combat.gd::frapper_avec_capacite), pour que les deux écrans
## l'appellent. L'écran, lui, garde ce qui lui appartient : les mots flottants et le journal.
static func frapper_par_le_classeur(
	regles: ReglesCombat, lanceur: FicheEntite, cap: FicheCapacite, cible: FicheEntite
) -> Dictionary:
	var rapport := {
		"resultat": null,
		"valide": false,
		"touche": false,
		"degats": 0,
		"soins": 0,
		"tombe": false,
	}
	if regles == null or lanceur == null or cap == null or cible == null:
		return rapport
	var resultat := regles.resoudre_capacite(lanceur, cible, cap)
	rapport["resultat"] = resultat
	rapport["valide"] = resultat.valide
	if not resultat.valide:
		return rapport
	rapport["touche"] = resultat.a_touche()
	# Ce que vaut le chiffre, et c'est le SYSTÈME qui le dit : ses colonnes « Type » et « Target » décident de ce
	# qu'il FAUT FAIRE du nombre (voir ParametresD100.type_effet) — « Damage » sur les PV le RETIRE, « Boost » le
	# REND. Un soin du d100 arrive donc ici dans `resultat.degats`. `est_soin` lit la colonne « Type » pour le d100 et
	# les effets écrits pour le d20 : les deux systèmes répondent à la même question, et la règle ne vit qu'ici.
	var soigne: bool = regles.est_soin(cap)
	if resultat.degats > 0:
		if soigne:
			rapport["soins"] = int(rapport["soins"]) + cible.rendre_pv(resultat.degats)
		else:
			cible.subir_degats(resultat.degats)
			rapport["degats"] = resultat.degats
	if resultat.soins > 0:
		rapport["soins"] = int(rapport["soins"]) + cible.rendre_pv(resultat.soins)
	rapport["tombe"] = not cible.est_vivant()
	return rapport


## Ce qu'une arme fait à un GROUPE : une arme multitarget (« le boomerang, les slashers, les pulse ») tombe sur TOUT
## LE GROUPE au lieu du premier vivant — le classeur l'appelle « Multi attack ». La règle est ici pour que le plateau
## en fasse autant le jour où il vise un groupe.
static func l_arme_frappe_tout_le_groupe(arme: FicheItem) -> bool:
	return arme != null and arme.attaque_le_groupe


## Ce qu'un coup prend avec lui — la règle est DOUBLE, et dans cet ordre :
##   ① LA CAPACITÉ DU COUP — sa `cible`, que l'importateur déduit des BITS du classeur (voir
##      Docs/VBA/pouvoirs_vers_tres.gd, `_cible`) : le classeur range « Thunder halbert » dans les pouvoirs de
##      groupe ;
##   ② L'ARME TENUE — son `attaque_le_groupe` (le boomerang, les « slashers », les « pulse »).
##
## Sans elle, la salve d'un monstre (Scenes/Battle/combat.gd, le tour d'IA) rendait TOUJOURS `[la cible]` : un héros
## suivait la règle de son arme, le plateau lisait la `cible` du pouvoir, et le monstre du combat classique ignorait
## les deux.
static func le_coup_prend_le_groupe(arme: FicheItem, cap: FicheCapacite) -> bool:
	if cap != null and cap.cible in [
		GameConstants.Target.ENEMY_GROUP, GameConstants.Target.ALL_ENEMY,
	]:
		return true
	return l_arme_frappe_tout_le_groupe(arme)


## Qui reçoit le prochain coup de cette arme sur ce groupe. À demander À CHAQUE COUP, jamais une fois pour toutes :
## un combattant qui enchaîne peut achever un ennemi et frapper le suivant du même groupe.
static func cibles_du_coup(arme: FicheItem, groupe: GroupeEnnemis) -> Array[FicheEntite]:
	if groupe == null:
		return [] as Array[FicheEntite]
	if l_arme_frappe_tout_le_groupe(arme):
		return groupe.get_vivants()
	var premier := groupe.get_premier_vivant()
	if premier == null:
		return [] as Array[FicheEntite]
	var seule: Array[FicheEntite] = [premier]
	return seule


## ==============================================================================
## POSTURE DÉFENSIVE ET CACHETTE
## ==============================================================================

## La posture défensive est un ÉTAT : c'est le classeur qui le dit (ApplyStatus DEFENSE), et ce sont les règles qui
## le lisent — × 0,75 sur les dégâts en d100, +2 aux défenses en d20. On pose l'état et on rend les phrases de la
## fiche, que l'écran dit comme il l'entend.
static func poser_la_defense(acteur: FicheEntite) -> Array[String]:
	if acteur == null:
		return [] as Array[String]
	return acteur.appliquer_statut("defense")


## Se cacher : un JET, contre la perception du meilleur adversaire (voir Discretion). L'INCIBLABILITÉ n'est pas codée
## ici : c'est la dissimulation que la cachette pose sur la fiche, que les règles interrogent déjà avant tout jet de
## touche (ReglesCombat.dissimule).
##
## `adversaires` est fourni par l'écran : l'un y met les monstres vivants, l'autre les créatures posées sur le
## plateau à portée de son regard.
static func tenter_de_se_cacher(
	fuyard: FicheEntite, adversaires: Array, regles: ReglesCombat
) -> Dictionary:
	return Discretion.se_cacher(fuyard, adversaires, regles)


## Ce qu'une tentative de cachette a donné, sans lire son texte : vrai si le personnage est passé inaperçu.
static func la_cachette_a_reussi(tentative: Dictionary) -> bool:
	return bool(tentative.get("reussi", false))


## Ce que le ciblage d'une capacité désigne : UNE créature, ou TOUT un camp.
##   • ALL_ALLY prend TOUS les alliés vivants ;
##   • ALL_ENEMY prend TOUS les ennemis vivants ;
##   • ALL prend tout le monde, des deux camps ;
##   • ENEMY_GROUP prend TOUT le groupe visé (et non le premier de ses vivants).
## Tous les autres ciblages (SELF, ENEMY, ALLY, ANY) désignent UNE créature : c'est l'écran qui la choisit.
##
## Le plateau tactique n'a pas de groupes — chaque créature y est un individu — et doit pourtant compter les mêmes
## cibles : sans cette fonction, un « tous les ennemis » du classeur ne tombait que sur la créature cliquée.
static func la_cible_prend_tout_le_camp(cible: GameConstants.Target) -> bool:
	return (
		cible == GameConstants.Target.ALL
		or cible == GameConstants.Target.ALL_ALLY
		or cible == GameConstants.Target.ALL_ENEMY
		or cible == GameConstants.Target.ENEMY_GROUP
	)


## Ce qui fait qu'un pouvoir du classeur est un COUP : il doit viser un ENNEMI. Ce test décide si un pouvoir d100
## passe par le chemin d'une ATTAQUE (jet de touche, dégâts, absorption) ou par celui d'un EFFET.
##
## LES TROIS CIBLAGES HOSTILES DU CLASSEUR, ET EUX SEULS : ENEMY, ENEMY_GROUP et ALL_ENEMY. En oublier un ferait
## passer un pouvoir de groupe par le chemin d'un effet ; et l'inverse est un CRIME — un soin ou un renfort qui
## reçoit un coup. ALL n'y est PAS : viser tout le monde n'est pas viser un ennemi.
static func le_ciblage_est_hostile(cible: GameConstants.Target) -> bool:
	return (
		cible == GameConstants.Target.ENEMY
		or cible == GameConstants.Target.ENEMY_GROUP
		or cible == GameConstants.Target.ALL_ENEMY
	)


## ==============================================================================
## L'ÉTAT QU'UNE ATTAQUE INFLIGE
## ==============================================================================

## Ce qu'une arme ou une morsure laisse derrière elle : l'épée empoisonnée, les crocs venimeux, la morsure glaciale.
##
## Elle est SÉPARÉE de `resoudre_un_coup` à dessein : l'écran d'origine l'appelle de son côté
## (`_annoncer_statut_d_attaque`), et si la résolution du coup s'en chargeait, l'état serait posé DEUX FOIS. Chaque
## écran l'appelle donc après avoir porté son coup.
static func appliquer_l_etat_de_l_attaque(
	attaquant: FicheEntite, cible: FicheEntite, resultat: ResultatAttaque
) -> String:
	if attaquant == null or cible == null or resultat == null or not resultat.a_touche():
		return ""
	var arme := attaquant.get_arme_equipee()
	if arme != null:
		return appliquer_un_etat(
			cible, arme.statut_inflige, arme.nom, effet_de_l_etat_de_l_arme(arme), arme.niveau_effet,
			attaquant.level
		)
	return appliquer_un_etat(
		cible, attaquant.statut_inflige, attaquant.nom, effet_de_l_etat_naturel(attaquant),
		attaquant.niveau_effet, attaquant.level
	)


## Le cœur commun : pose l'état d'un catalogue sur une cible vivante. Renvoie la phrase de journal, vide s'il
## n'y a rien à faire. Un identifiant absent du catalogue est signalé (c'est une erreur de données) et rien
## n'est posé.
static func appliquer_un_etat(
	cible: FicheEntite, statut_inflige: String, nom_source: String,
	source: EffetCapacite = null, niveau: int = 0,
	niveau_lanceur: int = 0, niveau_slot: int = -1
) -> String:
	if cible == null or statut_inflige.is_empty() or not cible.est_vivant():
		return ""
	if not Statuts.existe(statut_inflige):
		return Traduction.texte("COMBAT_ACTION_ETAT_TEXT") % [nom_source, statut_inflige]
	# Les DEUX MARQUES du lancement descendent avec l'état (voir FicheEntite.ajouter_etat) : une morsure empoisonnée
	# porte le niveau de son auteur, et la levée pourra le comparer au sien. Un état porté par une ARME ou une attaque
	# naturelle ne dépense aucun emplacement : c'est la sentinelle -1 qui l'annonce.
	return "  ".join(cible.appliquer_statut(statut_inflige, -1, nom_source, source, false, niveau, true,
			niveau_lanceur, niveau_slot))


## Ce que l'ARME annonce de l'état qu'elle inflige : sa formule, son élément et sa durée. Un effet INSTANT ne
## pose rien du tout.
static func effet_de_l_etat_de_l_arme(arme: FicheItem) -> EffetCapacite:
	if arme == null or arme.duration_type == GameConstants.EffectDuration.INSTANT:
		return null
	return _effet_de_la_source(arme.effet_value, arme.effet_type, _duree_de_l_arme(arme))


## Idem pour l'ATTAQUE NATURELLE d'une fiche — le venin d'un rat, la morsure glaciale d'un loup : ses `degats`
## et son `type_effet` décrivent l'état qu'elle pose. Elle n'a pas de durée à déclarer (la fiche n'en porte
## pas) : c'est celle de l'état qui s'applique.
static func effet_de_l_etat_naturel(attaquant: FicheEntite) -> EffetCapacite:
	if attaquant == null:
		return null
	return _effet_de_la_source(attaquant.degats, attaquant.type_effet, 0)


## La durée de l'effet d'une arme, en tours de combat. 0 = « celle de l'état », ce qui est le cas d'un effet
## PERMANENT (une pétrification reste éternelle) comme d'une valeur illisible.
static func _duree_de_l_arme(arme: FicheItem) -> int:
	match arme.duration_type:
		GameConstants.EffectDuration.ROUNDS:
			return maxi(0, DiceUtils.get_value(arme.duration_value))
		GameConstants.EffectDuration.HOURS:
			return FicheEntite.DUREE_LONGUE_HORS_COMBAT
		_:
			return 0


## Fabrique la source d'un état : un effet qui se DÉCLENCHE CHAQUE TOUR — c'est ce drapeau que lit
## FicheEntite._effet_par_tour — portant la formule, l'ÉLÉMENT et la durée annoncés par l'attaque.
static func _effet_de_la_source(
	formule: String, element: GameConstants.TypeDegats, tours: int
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	effet.type_degats = element
	effet.declencher_chaque_tour = true
	effet.duree_type = (
		GameConstants.EffectDuration.ROUNDS if tours > 0 else GameConstants.EffectDuration.INSTANT
	)
	effet.duree_tours = tours
	return effet


## ==============================================================================
## LANCER UNE CAPACITÉ (un sort, un pouvoir, un objet qui en porte un)
## ==============================================================================

## Ce qu'un SORT fait quand il part, sans une ligne d'écran : on paie son coût, on écoute sa cible résister, on lance
## son jet de touche s'il en demande un, et on applique ses effets et son état. C'est l'ordre de
## combat.gd::executer_capacite, dépouillé de ce qu'il raconte et de ce qui n'appartient qu'à lui (le ciblage par
## GROUPE, les phrases du journal, les images flottantes, les événements de touche).
##
## Rend ce qui s'est passé :
##   • `valide` — la capacité est-elle partie ? (`raison` dit pourquoi non, sinon vide) ;
##   • `niveau_slot` — l'emplacement réellement dépensé (0 = aucun) ;
##   • `par_cible` — pour chaque cible prise : elle, si elle a résisté, si le coup a porté, ses phrases ;
##   • `phrases` — toutes les phrases à la suite, telles que le module des effets les écrit.
##
## Le CIBLAGE n'est pas ici : `cibles` est ce que l'ÉCRAN sait viser — la règle reçoit, elle ne choisit pas.
## L'OBJET SERVI PAIE : c'est `payer_cout` qui le sait et on lui passe l'objet — un parchemin qui porte le sort s'en
## acquitte lui-même, le lanceur ne débourse rien.
## Paie le coût d'une capacité UNE FOIS et rend ce que le lancement doit savoir : `ok`, `raison`,
## `niveau_slot` (l'emplacement réellement dépensé) et `slots_en_plus` (les paliers de croissance
## d'emplacement). Le combat d'armée s'en sert pour payer le paquet UNE fois avant de lancer
## plusieurs fois la même capacité sans redébiter chaque membre.
static func payer_le_cout_de_la_capacite(
	lanceur: FicheEntite, cap: FicheCapacite, niveau_slot: int = 0, objet_servi: FicheItem = null
) -> Dictionary:
	var paiement := {
		"ok": false, "raison": "", "niveau_slot": 0, "slots_en_plus": 0,
	}
	if lanceur == null or cap == null:
		paiement["raison"] = Traduction.texte("COMBAT_ACTION_PAYER_LE_COUT_DE_LA_CAPACITE_TEXT_RIEN_LANCER")
		return paiement
	var niveau_depense := 0
	if lanceur.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT:
		niveau_depense = niveau_slot if niveau_slot > 0 else lanceur.niveau_d_emplacement_pour(cap)
		if niveau_depense < 0:
			paiement["raison"] = Traduction.texte("COMBAT_ACTION_PAYER_LE_COUT_DE_LA_CAPACITE_TEXT_NIVEAU_DEPENSE")
			return paiement
	if not lanceur.payer_cout(cap, niveau_depense, objet_servi):
		paiement["raison"] = Traduction.texte("COMBAT_ACTION_PAYER_LE_COUT_DE_LA_CAPACITE_TEXT_COUT_CAPACITE")
		return paiement
	paiement["ok"] = true
	paiement["niveau_slot"] = niveau_depense
	paiement["slots_en_plus"] = maxi(0, niveau_depense - maxi(1, cap.niveau_slot))
	return paiement


## LA SOURCE NEUTRE d'une capacité lancée par un MÉCANISME (un piège, un événement de voyage) : le
## mécanisme n'est PERSONNE. Une fiche neutre — toutes ses caractéristiques à ZÉRO, son niveau à 0 et aucun
## point de vie — pour que rien ne s'AJOUTE aux colonnes de la capacité (`modificateur_touche`,
## `modificateur_degats`, seuils) : elle n'a ni arme, ni caractéristique, ni maîtrise, et « morte » elle ne
## déclenche ni riposte ni soin d'un lanceur. Son nom, que l'état posé cite comme sa source, est celui qu'on lui
## donne (le nom du piège, de l'événement…).
static func source_neutre(nom: String = "") -> FicheEntite:
	var source := FicheEntite.new()
	source.nom = nom
	source.level = 0
	source.pv_max = 0
	source.pv_actuels = 0
	for champ: String in [
		"force", "dexterite", "constitution", "intelligence", "sagesse", "chance", "agilite", "mental",
		"stat_9", "stat_10", "classe_armure",
		"bonus_attaque", "bonus_degats", "bonus_magie", "bonus_classe_armure", "bonus_mdf",
		"vigueur", "reflexe", "volonte", "mr",
	]:
		source.set(champ, 0)
	return source


static func lancer_une_capacite(
	regles: ReglesCombat,
	lanceur: FicheEntite,
	cap: FicheCapacite,
	cibles: Array[FicheEntite],
	niveau_slot: int = 0,
	objet_servi: FicheItem = null,
	# La liste des héros de l'écran : le module s'en sert pour NOMMER chaque cible comme il faut — « La blessée »,
	# « Le yéti » — et sans elle un héros serait nommé comme un monstre. OPTIONNELLE À LA FIN, comme tout ce qui
	# s'ajoute : un appelant qui l'ignore garde le comportement d'avant.
	les_heros: Array = [],
	# Contexte du COMBAT D'ARMÉE (mode TACTIQUE), vide ailleurs : `payer_le_cout` (faux quand le
	# paquet a déjà payé une fois), `niveau_slot_paye`, et les clés transmises à `ApplicationEffets`
	# (`ignorer_sauvegardes`, `sauvegarde_imposee`, `facteur_degats`, `repartiteur_degats`).
	contexte_armee: Dictionary = {},
	# LE SON DU LANCEMENT : faux pour une source qui a LE SIEN — un piège (`FichePiege.son`) qui résout sa
	# `capacite_d100` (voir `Piege.lancer_la_capacite_d100`) ne joue pas celui d'un sort.
	jouer_le_son: bool = true
) -> Dictionary:
	var rapport := {
		"valide": false,
		"raison": "",
		"niveau_slot": 0,
		"par_cible": [] as Array[Dictionary],
		"phrases": [] as Array[String],
	}
	if regles == null or lanceur == null or cap == null:
		rapport["raison"] = Traduction.texte("COMBAT_ACTION_PAYER_LE_COUT_DE_LA_CAPACITE_TEXT_RIEN_LANCER")
		return rapport

	# Le type d'entité de la capacité : une capacité dont le `targettype` n'est pas `ALL` ne retient que les cibles de
	# ce type. Si aucune ne correspond, rien n'est payé ni lancé, et la raison est donnée à l'écran. Quand le type
	# vaut `ALL`, la liste passe telle quelle.
	var cibles_retenues: Array[FicheEntite] = []
	if cap.targettype == GameConstants.TypeEntite.ALL:
		cibles_retenues.append_array(cibles)
	else:
		for cible in cibles:
			if cible != null and cap.accepte_l_entite(cible):
				cibles_retenues.append(cible)
		if cibles_retenues.is_empty() and not cibles.is_empty():
			rapport["raison"] = Traduction.texte("COMBAT_ACTION_CAPACITE_TEXT_EMPTY") \
				% GameConstants.get_nom_type_entite(cap.targettype)
			return rapport

	# Le PATRON de la capacité passe en premier : s'il rend « vrai », l'exécution est terminée et on s'arrête là ;
	# sinon le générique suit. C'est le contrat du CLASSEUR, que le moteur applique déjà pour les IA de monstre (voir
	# Engine/combat/ia_specifiques.gd). La porte est ici pour que le couloir et le plateau se comportent pareil ; sans
	# patron, elle ne fait que traverser.
	if PatronsDeCapacite.executer(cap, lanceur, cibles_retenues, regles, rapport):
		# Le patron a tout fait : le son de LANCEMENT de la capacité part quand même (`FicheCapacite.son`, sinon le
		# générique de la configuration — voir `Son.jouer_le_son_de_cast`).
		if jouer_le_son:
			Son.jouer_le_son_de_cast(cap)
		return rapport
	# Le d100 passe par la même voie que le d20 : le classeur d100 range la valeur d'un pouvoir dans SES COLONNES
	# (ReglesD100.resoudre_capacite), pas dans ses effets.
	#
	# La branche n'est pas décidée ici : c'est ReglesCombat.genre_de_pouvoir, surchargée par chaque système, qui dit
	# si le classeur frappe, s'il applique un effet, ou si la capacité se débrouille avec ses propres effets — les
	# deux systèmes ont donc les mêmes droits, et rien n'est recopié.

	# LE COÛT, AVANT TOUT : si la réserve manque ou que l'emplacement est introuvable, rien ne part et rien
	# n'est déduit — c'est `payer_cout` qui décide, et lui seul. `niveau_d_emplacement_pour` rend -1 quand
	# aucun emplacement ne peut prendre ce sort.
	# En mode armée, le PAQUET a déjà payé une fois (`payer_le_cout` faux) : on relit seulement
	# l'emplacement payé pour que les paliers de croissance restent les mêmes pour tous les lancers.
	var niveau_depense := 0
	var slots_en_plus := 0
	if bool(contexte_armee.get("payer_le_cout", true)):
		var paiement := payer_le_cout_de_la_capacite(lanceur, cap, niveau_slot, objet_servi)
		if not bool(paiement["ok"]):
			rapport["raison"] = str(paiement["raison"])
			return rapport
		niveau_depense = int(paiement["niveau_slot"])
		slots_en_plus = int(paiement["slots_en_plus"])
	else:
		niveau_depense = int(contexte_armee.get("niveau_slot_paye", niveau_slot))
		if lanceur.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT and niveau_depense <= 0:
			niveau_depense = maxi(0, lanceur.niveau_d_emplacement_pour(cap))
		slots_en_plus = maxi(0, niveau_depense - maxi(1, cap.niveau_slot))
	rapport["valide"] = true
	rapport["niveau_slot"] = niveau_depense
	# Le SON DE LANCEMENT de la capacité (le « cast », voir `FicheCapacite.son`, sinon le générique de la
	# configuration) : le coût est payé et il y a une cible, le sort part donc réellement. Une capacité qui n'a rien
	# coûté ni rien lancé (refus au-dessus) n'a rien sonné. Point unique pour les deux écrans de combat.
	if jouer_le_son:
		Son.jouer_le_son_de_cast(cap)

	var phrases: Array[String] = []
	var par_cible: Array[Dictionary] = []
	for cible in cibles_retenues:
		if cible == null:
			continue
		# Un mort ne se relève que si la capacité DÉCLARE le viser : le ciblage accepte le cadavre
		# (`LancementsDeCamp.peut_viser_un_mort`), l'effet sait le relever (voir ApplicationEffets, la branche HEAL),
		# et cette boucle jetait tout mort avant d'y arriver. C'est la règle de partout — le ciblage,
		# `ReglesD100.resoudre_capacite`, `ApplicationEffets` —, donc le même `peut_viser_un_mort`, jamais une seconde
		# version écrite ici.
		if not cible.est_vivant() and not LancementsDeCamp.peut_viser_un_mort(cap, cible):
			continue
		var detail := {
			"cible": cible,
			"resiste": false,
			"touche": false,
			# Le résultat du coup, quand il y en a un : l'écran d'origine écrit ses phrases avec
			# `_phrase_du_coup(resultat, element)` — « Le yéti est touché et subit 12 dégâts », un raté, un critique.
			# La résolution change de place, le récit reste le même, mot pour mot.
			"resultat": null,
			"phrases": [] as Array[String],
			# Ce que le module a mesuré : l'écran d'origine s'en sert pour ses MOTS FLOTTANTS — « -12 », « +8 »,
			# « +3 temp. », « Mort ! » — qui se déduisent des CHIFFRES et jamais du texte.
			"lignes": [] as Array,
			# Le verdict de la sauvegarde qui juge l'état : sans lui, l'écran ne pourrait plus dire « X résiste
			# à l'état de Y ».
			"etat_refuse": false,
			# L'élément du coup, tiré ici parce que c'est ici que la décision se prend (voir plus bas, la branche
			# COUP_HOSTILE). `element_effectif` CONSOMME UN DÉ quand le pouvoir porte `element_de_l_arme` : le tirer
			# dans la couche, au moment exact où l'écran d'origine le faisait, garde le NOMBRE et l'ORDRE des tirages
			# identiques. Un pouvoir d20, lui, garde le magique.
			"element": GameConstants.TypeDegats.MAGIQUE,
			# Les deux faits que l'écran doit lire au lieu de deviner. `secondaire_reussi` : le second jet du classeur
			# a-t-il réussi ? (un échec REFUSE l'état, même si la sauvegarde de ses effets l'aurait laissé passer).
			# `etat_pose` : l'état a-t-il RÉELLEMENT été appliqué ? Il est calculé là où la décision se prend (le
			# pas 4, plus bas).
			"secondaire_reussi": true,
			"etat_pose": false,
		}
		# LA RÉSISTANCE, AVANT TOUT LE RESTE et cible par cible : une cible qui résiste n'est même pas
		# attaquée, et les autres cibles ne sont pas concernées. Le jet vit dans les règles (le d20 le
		# connaît, les autres répondent non) — cette fonction ne le refait pas.
		var resiste := false
		if cap.rm_enabled and regles.resister_par_rm(cible, cap.mr_modifier):
			resiste = true
		elif cap.sr_enabled and regles.resister_par_sr(
				lanceur, cible, lanceur.get_stat_totale("penetration_sorts")):
			resiste = true
		if resiste:
			detail["resiste"] = true
			detail["phrases"].append(Traduction.texte("COMBAT_ACTION_CAPACITE_TEXT_2") % cible.nom)
			phrases.append(Traduction.texte("COMBAT_ACTION_CAPACITE_TEXT_2") % cible.nom)
			par_cible.append(detail)
			continue

		# Le CLASSEUR PARLE (d100) — PAR SES COLONNES ET PAR SA RÈGLE, jamais par une formule d'ici : sa valeur frappe
		# les points de vie, ou devient un effet, et c'est ReglesCombat.genre_de_pouvoir qui le dit. Un pouvoir SANS
		# VALEUR n'a que ses effets : il retombe dans le chemin commun, plus bas.
		var effets_du_classeur: Array[EffetCapacite] = []
		var touche := true
		# LE SECOND JET DU CLASSEUR (d100), décidé UNE fois par cible, et AVANT la branche qui suit — c'est l'ordre de
		# l'écran d'origine, et une attaque empoisonneuse a besoin de lui pour porter sans empoisonner.
		var secondaire_reussi := true
		if regles is ReglesD100:
			var params_du_classeur: ParametresD100 = (regles as ReglesD100).parametres_de(cap)
			if params_du_classeur != null and params_du_classeur.secondaire:
				# UN SEUL JET, ET TOUT CE QU'IL A MESURÉ EST GARDÉ : le verdict fait agir (voir plus bas,
				# `secondaire_reussi`) et les détails descendent au JOURNAL par le rapport.
				# JAMAIS DEUX FOIS : relancer ce jet donnerait à la cible une seconde chance de résister, et
				# consommerait un dé de plus — donc décalerait toute la suite du combat.
				var details_du_secondaire: Dictionary = (
					(regles as ReglesD100).details_effet_secondaire(lanceur, cible, cap)
				)
				secondaire_reussi = bool(details_du_secondaire["reussi"])
				detail["effet_secondaire"] = details_du_secondaire
		# L'écran lit ce verdict : un second jet raté refuse l'état de la capacité, il n'a donc plus à le deviner
		# (voir combat.gd, le pas 4).
		detail["secondaire_reussi"] = secondaire_reussi
		var genre := regles.genre_de_pouvoir(lanceur, cap, cible, false)
		if genre == GameConstants.GenreDePouvoir.COUP_HOSTILE:
			var coup := frapper_par_le_classeur(regles, lanceur, cap, cible)
			if not coup["valide"]:
				continue
			touche = bool(coup["touche"])
			detail["resultat"] = coup["resultat"]
			# L'élément du coup est tiré ICI, à la place exacte de l'écran d'origine : juste après la frappe du
			# classeur, et AVANT les effets et l'état. `element_effectif` consomme un dé quand le pouvoir porte
			# l'élément de l'arme — le tirer ailleurs décalerait la suite des tirages d'un pouvoir multi-cible.
			detail["element"] = (regles as ReglesD100).element_effectif(lanceur, cap)
			if int(coup["degats"]) > 0:
				var phrase_du_coup := Traduction.texte("COMBAT_ACTION_CAPACITE_TEXT_SUBIT_DEGATS") % [cible.nom, int(coup["degats"])]
				detail["phrases"].append(phrase_du_coup)
				phrases.append(phrase_du_coup)
		elif genre == GameConstants.GenreDePouvoir.EFFET_DU_CLASSEUR:
			# Deux résolutions pour un même effet, et c'est voulu : `resoudre_capacite` lance les dés du coup, et
			# `effet_du_classeur_s_il_porte` lit ce résultat et dit ce qu'il devient.
			var resolution: ResultatAttaque = regles.resoudre_capacite(lanceur, cible, cap)
			if not resolution.valide:
				continue
			var effet_du_coup: EffetCapacite = (regles as ReglesD100).effet_du_classeur_s_il_porte(
				lanceur, cap, resolution
			)
			if effet_du_coup != null:
				effets_du_classeur.append(effet_du_coup)

		# LE JET DE TOUCHE, s'il en faut un : une capacité qui le déclare vise une défense comme une arme (règle du
		# d20). Un résultat INVALIDE arrête tout pour cette cible : une capacité qui ne peut pas être résolue ne doit
		# rien poser.
		#
		# `est_attaque_de_base` comprend les ATTAQUES DE BASE, que l'importeur écrit `basic_attack` et non
		# `is_spell_attack` : sans elle, le d20 se taisait, la couche rendait un détail SANS `resultat` et le journal
		# écrivait « TOUCHER AUTO » sous une attaque qui devait viser une CA. C'est le plateau, en les faisant passer
		# par le chemin d'une capacité, qui a mis le cas en lumière. On demande à la FICHE (son tableau
		# `attaque_de_base_capacites` peut déclarer une attaque de base qu'une capacité ne s'attribue pas elle-même).
		#
		# `utilise_l_arme` : une capacité qui frappe AVEC l'arme en main demande aussi son jet de touche
		# (une botte secrète, un coup brutal), jugé sur le chemin de l'arme (voir ReglesD20._bonus_de_touche).
		#
		# Aucune collision avec la branche du dessus : le d20 ne rend jamais COUP_HOSTILE.
		if (cap.is_spell_attack or cap.utilise_l_arme \
				or (lanceur != null and lanceur.est_attaque_de_base(cap))) \
				and regles is ReglesD20:
			var resultat := (regles as ReglesD20).resoudre_touche_de_capacite(lanceur, cible, cap)
			if not resultat.valide:
				continue
			touche = resultat.a_touche()
			detail["resultat"] = resultat
		detail["touche"] = touche

		# Un coup qui RATE n'entraîne aucun effet secondaire, et c'est le classeur lui-même qui le dit deux fois : son
		# `ApplyEffect(..., Success, eff, secondary)` sort si Success est faux, et l'ANNONCE de l'effet est gardée par
		# le même verdict (Docs/VBA/SpecificFunctions.bas, GameScripts.bas). Ni l'effet, ni sa phrase.
		#
		# Le DÉ, lui, RESTE TIRÉ OÙ IL EST : le second jet du classeur a été décidé plus haut, avant la branche du
		# genre, et ON NE LE DÉPLACE PAS — l'ordre des tirages d'un combat est un garde-fou. Ce qu'on retire est ce
		# qu'il PRODUIT : son verdict d'abord (les effets marqués `EffetCapacite.secondaire` ne partent plus, voir la
		# porte des effets plus bas), son annonce ensuite. Un pouvoir SANS jet de touche garde `touche` à vrai.
		if not touche:
			secondaire_reussi = false
			detail["secondaire_reussi"] = false
			detail.erase("effet_secondaire")

		# LES EFFETS, un par un et chacun avec SA sauvegarde : la difficulté est celle de l'effet, et son jet ne se
		# joue que s'il en déclare une. L'ÉTAT DE LA CAPACITÉ PART AVEC LE PREMIER EFFET : c'est lui qui porte sa
		# durée et sa force.
		#
		# Ce qui reste à porter ici pour que la RÉSOLUTION soit la même partout : `ApplicationEffets.appliquer_et_rendre(...)`
		# au lieu d'`appliquer(...)` — elle rend des LIGNES (effet, cible, phrases, resiste, degats, soins,
		# temporaires, perdu, reserve, mort) et lance elle-même les jets de sauvegarde ; le JUGEMENT DE L'ÉTAT lu sur
		# `ligne["effet"] == juge and ligne["resiste"]` pour poser `etat_refuse`, l'état étant appliqué dans un pas
		# séparé (ne plus le passer au module avec le premier effet : sa sauvegarde se jouerait sinon DEUX fois) ; la
		# PORTE DE L'EFFET SECONDAIRE (`eff.secondaire and not secondaire_reussi`) ; et `appliquer_statut_de_capacite`,
		# qui est une règle et vit encore dans l'écran. L'ORDRE DES DÉS NE DOIT PAS BOUGER : tout paramètre nouveau
		# s'ajoute à la FIN et en OPTIONNEL (le premier est `les_heros`).
		var effets: Array[EffetCapacite] = []
		# SUR UNE CAPACITÉ QUI DEMANDE UN JET DE TOUCHE, LE JET COMMANDE TOUT : ses effets de BASE ne partent que
		# s'il TOUCHE — l'effet de mort d'un pouvoir du CLASSEUR (qui déclare une touche dans ses paramètres), mais
		# aussi les dégâts d'un sort d'ATTAQUE du d20 (`is_spell_attack`, y compris une attaque de base) : Fire Bolt
		# range son 1d10 de feu dans `effets`, le jet d'attaque décide s'il s'applique. Sans cette porte, un sort
		# d'attaque RATÉ infligeait quand même ses dégâts (constaté par l'auteur le 30 déc. 2026 : « mon mage a
		# lancé un firebolt, a raté son coup mais il a quand même infligé des dégâts »). Toucher est donc la porte,
		# comme pour l'état (voir le pas 4 plus bas).
		#
		# Seuls les effets de RATÉ (`effets_miss`) gardent leur place — ils sont écrits pour ça — et une capacité qui
		# ne fait AUCUN jet de touche (boule de feu, souffle, soin : `touche` reste vrai) garde tous ses effets de
		# base comme avant (`get_effets_pour`).
		var jet_de_touche := (cap.parametres_d100 != null and cap.parametres_d100.declare_une_touche()) \
			or detail["resultat"] != null
		if not touche and jet_de_touche:
			effets = cap.effets_miss.duplicate()
		else:
			effets = cap.get_effets_pour(touche)
		# LES EFFETS DU CLASSEUR VIENNENT APRÈS LES SIENS (d100) : ce que la capacité a écrit passe d'abord, et ce que
		# ses colonnes ajoutent vient ensuite. C'est l'ordre de l'écran d'origine.
		effets.append_array(effets_du_classeur)
		# LES EFFETS PAR LA PORTE DE L'ÉCRAN D'ORIGINE : les pouvoirs font ce qu'ils font dans le combat original, seul
		# le CHOIX DES CIBLES change. `appliquer_et_rendre` rend des LIGNES — effet, cible, phrases, resiste, degats,
		# soins, temporaires, perdu, reserve, mort — et c'est ELLE qui lance chaque jet de sauvegarde et MESURE : cette
		# fonction ne calcule plus rien, elle lit et elle raconte.
		#
		# Le STATUT NE PART PAS AVEC LE PREMIER EFFET : sa sauvegarde est UNIQUE et elle se joue au PAS 4, plus bas —
		# la passer ici la ferait jouer DEUX FOIS.
		var effets_qui_partent: Array[EffetCapacite] = []
		for eff in effets:
			if eff == null:
				continue
			# LA PORTE DE L'EFFET SECONDAIRE : celui qui dépend de SON propre jet ne part que s'il a réussi, ce qui
			# permet à une attaque empoisonneuse de porter SANS empoisonner.
			if eff.secondaire and not secondaire_reussi:
				continue
			effets_qui_partent.append(eff)
		var la_cible: Array[FicheEntite] = [cible]
		var rendu := ApplicationEffets.appliquer_et_rendre(
			effets_qui_partent, la_cible, regles,
			true, 0, "", cap.nom,
			GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE,
			# Le NIVEAU D'EFFET VIT DANS L'EFFET, et nulle part ailleurs : c'est `EffetCapacite.niveau_effet` qui
			# multiplie la formule d'un effet ET qui devient le niveau de l'état qu'il porte (voir ApplicationEffets).
			# La règle est celle de la fiche (`get_niveau_de_l_etat`, le juge de la sauvegarde ou à défaut la source
			# de l'état) : 0 quand aucun effet n'en annonce. Les pièges, les placeables et les événements de voyage
			# gardent le leur — ils ne sont pas des capacités.
			cap.get_niveau_de_l_etat(),
			lanceur, slots_en_plus, les_heros, cap, contexte_armee
		)
		var etat_refuse := false
		var juge: EffetCapacite = cap.get_effet_de_l_etat()
		for ligne in rendu.lignes:
			# Le verdict de la sauvegarde de l'effet-juge : c'est LUI qui dira, au pas 4, si l'état de la capacité se
			# pose. L'écran d'origine le lit exactement ici, et nulle part ailleurs.
			if ligne["effet"] == juge and bool(ligne["resiste"]):
				etat_refuse = true
			for phrase in (ligne["phrases"] as Array):
				detail["phrases"].append(str(phrase).strip_edges())
				phrases.append(str(phrase).strip_edges())
		# On GARDE les lignes et le verdict, on ne les recalcule pas : c'est ce que le module a rendu pour CETTE cible
		# (la liste ne contient qu'elle), et ce que l'écran d'origine lira le jour où il déléguera.
		detail["lignes"] = rendu.lignes
		detail["etat_refuse"] = etat_refuse

		# 4. L'ÉTAT QUE LA CAPACITÉ INFLIGE (une morsure d'araignée empoisonne) : posé APRÈS les effets, jamais sur un
		# mort, ni s'il a été refusé par la sauvegarde de ses effets, ni si le second jet du classeur a échoué. LA
		# RÈGLE EST DANS LA COUCHE (`appliquer_un_etat`) : l'écran d'origine ne fait que lui transmettre la source de
		# l'état — une seule règle, deux clients.
		#
		# Le JET DE TOUCHE commande aussi l'état : sans cela, l'état se posait même quand le jet avait RATÉ. Un pouvoir
		# comme Possession n'a AUCUN effet qui juge son état — sa sauvegarde EST son seuil de touche, lu sur la défense
		# mentale de la cible — donc `etat_refuse` restait faux et le sommeil partait sur le premier venu. TOUCHER EST
		# LA PORTE DE L'ÉTAT, comme il l'est des dégâts : les deux systèmes et les deux branches l'ont déjà écrit dans
		# `touche`. Un pouvoir SANS jet de touche garde `touche` à vrai.
		if touche and cible.est_vivant() and not etat_refuse and secondaire_reussi:
			# Quel état la capacité pose, et la question n'est posée qu'une fois (`_statut_pose_par`) : le d100 répond
			# par SON groupe (`ParametresD100.statut_principal`), le d20 par les EFFETS de sa fiche.
			var statut := _statut_pose_par(cap)
			# Pas de double pose : dès qu'un EFFET du coup porte lui-même cet état (voir
			# EffetCapacite.statuts_infliges), c'est LUI qui le pose — avec ses chances — et le groupe d100 de la
			# capacité se tait. Un coup en porte autant qu'il veut, un par effet ; les deux lignes ci-dessous ne
			# servent donc plus qu'aux pouvoirs du CLASSEUR.
			if not statut.is_empty() \
				and not ApplicationEffets.etats_portes_par_les_effets(effets).has(statut):
				var phrase_etat := appliquer_un_etat(
					cible, statut, cap.nom, cap.get_source_de_l_etat(), 0
				)
				if not phrase_etat.is_empty():
					detail["phrases"].append(phrase_etat)
					phrases.append(phrase_etat)
				# L'ÉTAT A-T-IL RÉELLEMENT ÉTÉ APPLIQUÉ : c'est le fait que l'écran et le journal lisent. UNE PHRASE
				# N'EST PAS UNE POSE : `appliquer_un_etat` rend AUSSI les phrases d'un REFUS — « Ragnar : insensible
				# à Mort » (voir FicheEntite.appliquer_statut) —, et l'écran, qui ne regardait que la phrase,
				# montrait le sigle d'un état que la cible ne portait pas. La question se MESURE donc là où la pose
				# vient d'avoir lieu. Une créature qui tombe sur « Mort » le porte (voir FicheEntite.tomber_si_mort) ;
				# une cible insensible ne le porte pas.
				detail["etat_pose"] = cible.a_le_statut(statut)
		# LES ÉTATS QUE LA CAPACITÉ LÈVE — les guérisons (« Antidote » lève le poison, « Curepara » la paralysie,
		# « Canceling » tout). La règle vit dans la FICHE (`FicheCapacite.get_statuts_a_lever`, un seul endroit qui
		# réunit la liste `statuts_soignes`, ses sentinelles, le drapeau « tout » et le statut du groupe d100) : ici,
		# on la questionne et on retire, comme le camp le fait déjà.
		if touche and cible.est_vivant():
			for leve: String in cap.get_statuts_a_lever(cible.get_statuts_actifs()):
				cible.retirer_statut(leve)
				var phrase_levee := Traduction.texte("TEMPLE_RENDRE_TEXT") % [cible.nom, Statuts.get_nom(leve)]
				detail["phrases"].append(phrase_levee)
				phrases.append(phrase_levee)
			# Le SECOND EFFET DU CLASSEUR (sa colonne 22, « EffType » — posé À LA MAIN dans
		# `ParametresD100.type_effet_secondaire`, en ENUM) : poser un état, ou retirer tout ce que la cible a. C'est le
		# PENDANT du « les lever tous », qui vit dans la FICHE (`get_statuts_a_lever`) pour que le camp en fasse
		# autant. Il ne dépend pas de l'état principal que la capacité POSE : ce sont deux colonnes différentes du
		# classeur, et son VBA les applique l'une après l'autre.
		if touche and cible.est_vivant() and secondaire_reussi:
			for phrase_secondaire: String in appliquer_le_second_effet_du_classeur(cap, cible):
				detail["phrases"].append(phrase_secondaire)
				phrases.append(phrase_secondaire)
		par_cible.append(detail)

	rapport["par_cible"] = par_cible
	rapport["phrases"] = phrases
	return rapport


## L'état qu'une capacité pose — sa SEULE question, et chaque système y répond chez soi : le d100 par SON groupe
## (`ParametresD100.statut_principal` : la colonne « Target » du classeur quand son « Type » vaut « Effect »,
## « Dispel » ou « Death »), le d20 par les effets de sa fiche (voir `get_etat_pose`).
##
## Simple transmission : la RÈGLE vit sur la FICHE (`FicheCapacite.get_etat_pose`, une seule réponse pour le d20 comme
## pour le d100) parce que l'écran de combat a besoin de la même — il dit le SIGLE de l'état.
static func _statut_pose_par(cap: FicheCapacite) -> String:
	return cap.get_etat_pose() if cap != null else ""


## Ce que le SECOND JET DU CLASSEUR fait quand il réussit : sa colonne 22 (« EffType »), posée À LA MAIN dans
## `ParametresD100.type_effet_secondaire` — en enum, pour qu'une faute de frappe soit impossible et sans import.
##
## Il ne pose que les ÉTATS, et la mort. Le membre le plus large, `SOIGNER_TOUT` (« Cure status »), LÈVE au lieu de
## poser : sa règle vit dans la FICHE (`FicheCapacite.get_statuts_a_lever`), parce que le CAMP applique la même chose.
## Il est INDÉPENDANT de l'état principal de la capacité (`_statut_pose_par`, ci-dessus) : deux colonnes différentes
## du classeur, que son VBA applique l'une après l'autre.
##
## Rend les phrases à dire — l'écran les écrit, il ne les compose pas — et rien quand il n'y a rien à faire.
static func appliquer_le_second_effet_du_classeur(
	cap: FicheCapacite, cible: FicheEntite
) -> PackedStringArray:
	var phrases := PackedStringArray()
	if cap == null or cible == null or cap.parametres_d100 == null or not cible.est_vivant():
		return phrases
	var effet: GameConstants.EffetDuClasseur = cap.parametres_d100.type_effet_secondaire
	if effet == GameConstants.EffetDuClasseur.AUCUN:
		return phrases
	# « Death » : le VBA retire à la cible TOUT ce qu'elle a (« ApplyDamage(defpos, HP, HP, 0) »).
	if effet == GameConstants.EffetDuClasseur.MORT:
		cible.subir_degats(cible.pv_actuels)
		phrases.append(Traduction.texte("COMBAT_ACTION_SECOND_EFFET_DU_CLASSEUR_TEXT") % [cible.nom, cap.nom])
		return phrases
	# Les états du classeur : leur identifiant vient de `Statuts`, jamais d'un mot écrit ici.
	var identifiant := Statuts.id_de_l_effet_du_classeur(effet)
	if identifiant.is_empty():
		return phrases
	var phrase := appliquer_un_etat(
		cible, identifiant, cap.nom, cap.get_source_de_l_etat(), cap.get_niveau_de_l_etat()
	)
	if not phrase.is_empty():
		phrases.append(phrase)
	return phrases
