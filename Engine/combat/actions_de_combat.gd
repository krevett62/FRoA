class_name ActionsDeCombat
extends RefCounted

## ⭐⭐⭐ CE QU'UN COMBATTANT FAIT PENDANT SON TOUR : LE VOCABULAIRE ET LA RÈGLE, SANS UNE LIGNE D'ÉCRAN
## (13 déc. 2026, demande de l'auteur : « intégrer proprement l'utilisation de nos règles », en gardant au
## projet de base TOUTES ses possibilités).
##
## DEUX ÉCRANS SE PARTAGENT CES ACTIONS : l'écran de combat d'origine (des groupes ennemis à une DISTANCE) et
## le combat tactique (une grille de cases). Ce qui les sépare est le CIBLAGE — un groupe ici, une case là — et
## c'est pourquoi le ciblage reste à l'écran. Tout le reste est ici, une fois pour les deux :
##   • LE VOCABULAIRE D'UN ORDRE : les mêmes mots que le classeur (ATTAQUE, DEFENSE, CACHETTE…), pour que les
##     deux écrans parlent la même langue et qu'un ordre se lise pareil des deux côtés ;
##   • CE QU'UNE ACTION FAIT AUX FICHES : porter un coup (toucher, dégâts, absorption, mort), se mettre en
##     posture défensive, se cacher ;
##   • CE QU'UN COMBATTANT PEUT PROPOSER : ses capacités, ses objets — déjà écrit dans Engine/fiches, réunis
##     ici pour que les deux écrans posent la question au même endroit.
##
## ⚠️⚠️ LES PHRASES DU JOURNAL RESTENT AUX ÉCRANS : l'un déroule un journal qu'on fait défiler au clic, l'autre
## écrit une ligne et pose une étiquette. Une règle ne rédige pas — elle rend ce qui s'est passé, et chacun le
## raconte à sa façon.
##
## ⭐⭐ LE CLASSEUR d100 EST SERVI ICI : ses colonnes (`ReglesD100.parametres_de`), son ÉLÉMENT (porté par
## l'arme à défaut, `element_effectif`) et son SECOND JET D'EFFET (`ReglesD100.resoudre_effet_secondaire`, dont le
## verdict pose `etat_refuse`) se lisent tous dans `lancer_une_capacite`. Les deux systèmes passent donc bien par
## la même porte — ce commentaire annonçait encore le contraire (« le d100 est refusé franchement ») et ne parlait
## que du d20 comme « entièrement servi » : corrigé le 24 déc. 2026.
##
## ⚠️ CE QUI RESTE À DESCENDRE, dit franchement :
##   • LA SAUVEGARDE DU JUGE (l'effet qui porte la sauvegarde d'un ÉTAT) : l'écran d'origine la partage
##     entre l'état et l'effet — un seul jet pour les deux — et cette finesse reste chez lui ;
##   • L'APPLICATION DES EFFETS par l'écran d'origine : il ne passe PAS par `ApplicationEffets` (mesuré : aucune
##     de ses lignes ne l'appelle) et garde sa propre lecture (`match effet_du_rendu.type`, l. 1541). Les deux
##     chemins coexistent donc toujours — le nom cité ici était `match eff.type`, qui n'existe plus — et les
##     réunir demande l'accord de l'auteur (son journal en dépend).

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

## ⭐⭐⭐ LES COMPÉTENCES & APTITUDES (demande de l'auteur, 18 déc. 2026 : « Compétences & Aptitudes » dans la liste
## des commandes, avec « Se cacher » dedans) : ce qu'un personnage SAIT FAIRE, et qui ne se lance sur personne.
##
## ⚠️ CE N'EST PAS UN TYPE D'ORDRE : un ordre reste une ATTAQUE, une CACHETTE ou une CAPACITÉ — le vocabulaire
## ci-dessus n'a pas bougé. « Aptitudes » est un REGROUPEMENT D'AFFICHAGE : le menu demande cette famille-là et reçoit
## des entrées qui portent leur type habituel. C'est ce qui fait entrer « Se cacher » dans ce menu sans que les deux
## écrans changent UNE ligne de ce qu'ils en font.
const APTITUDES: String = "APTITUDES"


## ==============================================================================
## CONSTRUIRE UN ORDRE
## ==============================================================================

## ⭐ Un ordre d'attaque : `cible` est CE QUE L'ÉCRAN SAIT VISER — un groupe d'ennemis pour l'écran d'origine,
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

## ⭐⭐ LES ACTIONS POSSIBLES D'UN COMBATTANT : trois actions de base, plus une entrée par capacité qu'il peut
## voir en combat, plus une par objet utilisable. Chaque entrée dit son TYPE (le vocabulaire ci-dessus) et
## l'objet de la fiche qui la porte (`capacite` ou `objet`, nul pour les actions de base).
##
## ⚠️ CE N'EST PAS UN MENU : ni libellé, ni ordre d'affichage, ni bouton. C'est ce que l'écran METTRA en
## boutons, chacun à sa façon — l'un sur une colonne, l'autre sous le plateau.
static func actions_possibles(acteur: FicheEntite) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []
	for type in ACTIONS_DE_BASE:
		actions.append({
			"type": type,
			"capacite": null,
			"objet": null,
			"utilisable": true,
			# ⭐⭐⭐ LES TROIS ACTIONS DE BASE COÛTENT UNE ACTION STANDARD (11 janv. 2027).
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
	# ⚠️ `get_utilisations_disponibles()` rend des PAIRES — l'objet et le pouvoir qu'il servirait — et son
	# filtre est DÉJÀ fait (`peut_utiliser_objet`, sac et équipement confondus). On ne le refait pas ici : c'est
	# le genre de double vérification qui finit par diverger.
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


## ⭐⭐⭐ CE QUE LE MENU « COMPÉTENCES & APTITUDES » PROPOSE : les aptitudes du personnage — celles que sa CLASSE lui
## a données (`DefinitionClasse.capacites`), un don, une origine, ou un objet qui les octroie. Aujourd'hui une seule
## existe dans le catalogue du jeu : « Se cacher », donnée au Voleur.
##
## ⚠️⚠️ « SE CACHER » N'EST PLUS UNE ACTION DE BASE (18 déc. 2026, décision de l'auteur : « tout le monde ne pourra
## pas se cacher ») : elle était proposée à TOUT LE MONDE parce qu'elle figurait dans `ACTIONS_DE_BASE`, et c'est
## justement ce que les aptitudes viennent corriger. ⭐ Le vocabulaire d'un ordre n'a pas bougé pour autant
## (`CACHETTE` reste un type d'ordre, voir le haut de ce fichier) : ce qui a changé, c'est QUI la propose.
##
## ⭐⭐⭐ CHAQUE ENTRÉE PORTE SON TYPE (`APTITUDES`) ET SA CAPACITÉ : c'est ce que l'écran route — il demande à
## `PatronsDeCapacite` ce que le patron produit, et appelle SON propre gestionnaire (voir les deux écrans). Une
## aptitude sans patron connu reste listée, et l'écran le dit franchement plutôt que de ne rien faire.
##
## ⚠️ ON PASSE PAR LA FICHE ET NON PAR UNE LISTE À PART : une aptitude listée ici est donc exactement celle que le
## personnage possède — même filtre, mêmes objets. La seule question qu'on lui pose est « est-elle une aptitude ? »,
## et elle y répond elle-même (`FicheCapacite.est_une_aptitude`).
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
## L'ÉCONOMIE DES ACTIONS DU TOUR (11 janv. 2027)
## ==============================================================================
##
## ⭐⭐⭐⭐⭐ CHAQUE CRÉATURE DÉPENSE, PENDANT SON TOUR, DES RÉSERVES QUI VIVENT SUR SA FICHE :
##   • `actions` actions STANDARD (1 par défaut) — `actions_restantes` en cours de tour ;
##   • `minor_actions` actions MINEURES (1 par défaut) — `minor_actions_restantes` en cours de tour ;
##   • un déplacement, dont la réserve est tenue par le plateau (`deplacement_depense`/`positions_atteignables`)
##     et, en classique, par le seul booléen `mouvement_utilise`.
## Une capacité déclare dans `FicheCapacite.type_action` ce qu'elle consomme (AUCUNE, MOUVEMENT, MINEURE ou
## STANDARD — STANDARD par défaut, donc rien ne change pour le catalogue existant). Une entrée d'action ou un
## ordre porte le même type, et les deux écrans demandent à ces portes s'il peut être payé puis le paient.
##
## ⚠️ AUCUN ÉCRAN NE RECOPIE CETTE RÈGLE : le plateau et le couloir appellent `peut_payer_l_action` et
## `payer_l_action`, une seule source pour les deux.
static func reinitialiser_le_tour(acteur: FicheEntite) -> void:
	if acteur == null:
		return
	# ⭐⭐⭐⭐⭐ ON VERSE LES TOTAUX, PAS LES CHAMPS BRUTS (11 janv. 2027) : les cibles d'effet `ACTIONS` et
	# `ACTIONS_MINEURES` s'ajoutent à la base de la fiche (`FicheEntite.get_actions_max_totales`), et c'est ce
	# total-là qui ouvre le tour. Un effet « +1 action » ou « -1 action mineure » porte donc vraiment sur le
	# nombre d'actions disponibles, sans dupliquer les deux lectures.
	acteur.actions_restantes = acteur.get_actions_max_totales()
	acteur.minor_actions_restantes = acteur.get_actions_mineures_max_totales()
	acteur.mouvement_utilise = false


## Rend le type d'action qu'une entrée de `actions_possibles` ou d'`aptitudes_possibles` consomme.
## ⚠️ Une entrée montée à la main sans `type_action` (un essai) lit celui de sa capacité, ou STANDARD à défaut :
## c'est la même convention que l'ancien mécanisme, où toute action coûtait l'action du tour.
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
			return "aucune action"
		GameConstants.TypeAction.MOUVEMENT:
			return "action de mouvement"
		GameConstants.TypeAction.MINEURE:
			return "action mineure"
		GameConstants.TypeAction.STANDARD:
			return "action standard"
	return "action"


## ⭐⭐⭐ L'IMAGE D'UNE ENTRÉE D'ACTION (demande de l'auteur, 18 déc. 2026 : « si on veut attribuer une icône dans les
## sous-menus on ajoute un champ icon dans la ficheCapacite exactement comme pour la ficheItem »).
##
## ⚠️ ELLE VIT ICI, ET PAS DANS UN ÉCRAN : les deux sous-menus posent exactement la même question, et une image
## écrite deux fois ferait deux vérités qui divergeraient au premier ajout — c'est la raison d'être d'IconesDesActions
## DeCombat, écrite pour les quatre icônes de boutons.
##
## ⭐ NULLE QUAND NI LA CAPACITÉ NI L'OBJET N'EN PORTENT : c'est le cas ORDINAIRE tant que le catalogue est vide de ce
## côté, et l'entrée s'affiche alors avec son seul mot — jamais avec une case vide. `FicheItem.icon` existait déjà
## sans lecteur : c'est celui-ci.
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

## ⭐⭐⭐ LE SEUL ENDROIT QUI SAIT CE QU'UN COUP FAIT À QUELQU'UN, et les deux écrans s'y tiennent :
## on interroge les règles (`resoudre_attaque`), on fait subir les dégâts, on rend l'absorption — c'est la
## séquence exacte de combat.gd::executer_attaque_arme, moins ce qu'elle raconte.
##
## Rend ce qui s'est passé, et rien de plus : `valide`, `touche`, `critique`, `degats`, `soins`, `tombe`.
## ⚠️ Un coup qui touche sans faire de mal (`degats` à zéro) est un vrai résultat : le journal le dit à sa
## façon (« sans lui faire de mal »), la règle n'a pas à décider si c'est triste.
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
	return rapport


## ⭐⭐⭐ CE QU'UN POUVOIR FAIT À QUELQU'UN PAR LA VOIE DU CLASSEUR (d100) : sa VALEUR vient de ses COLONNES
## (`ReglesD100.resoudre_capacite`), pas de ses effets — un pouvoir du classeur n'écrit aucun effet, ses dégâts,
## ses soins et ses renforts vivent dans ses paramètres. C'est le pendant de `resoudre_un_coup` pour une capacité.
##
## ⚠️⚠️ ELLE A DÉMÉNAGÉ DEPUIS L'ÉCRAN le jour où le plateau tactique a eu besoin de la MÊME frappe (16 déc. 2026,
## demande de l'auteur : il ne pouvait lancer aucun pouvoir en d100 sur le plateau). La règle vivait dans
## combat.gd::frapper_avec_capacite, et deux écrans l'auraient recopiée — le credo du projet est qu'une règle n'a
## qu'un endroit. L'écran, lui, garde ce qui lui appartient : les mots flottants et le journal.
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
	# ⭐⭐⭐ CE QUE VAUT LE CHIFFRE — et c'est le SYSTÈME qui le dit. Le classeur met indifféremment
	# dans ses colonnes de dégâts ce qu'il FAUT FAIRE de ce nombre : ses colonnes « Type » et
	# « Target » en décident (voir ParametresD100.type_effet), « Damage » sur les PV le RETIRE,
	# « Boost » sur les PV le REND. Un soin du d100 arrive donc ici dans `resultat.degats` — Regen
	# (« Boost » + « HP », 9999) rendait bel et bien 9999 PV de dégâts à son propre blessé, ce que
	# l'auteur a vu le 16 déc. 2026 : « j'ai pu cibler un mort avec Regen mais ça n'a rien fait ».
	# `est_soin` lit la colonne « Type » pour le d100 et les effets écrits pour le d20 : les deux
	# systèmes répondent à la même question, et la règle ne vit qu'ici.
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


## ⭐⭐⭐ CE QU'UNE ARME FAIT À UN GROUPE : une arme multitarget (« le boomerang, les slashers, les pulse ») tombe
## sur TOUT LE GROUPE au lieu du premier vivant — et c'est le classeur qui l'appelle « Multi attack ». La règle
## vivait dans l'écran ; elle est ici, pour que le plateau en fasse autant le jour où il vise un groupe.
static func l_arme_frappe_tout_le_groupe(arme: FicheItem) -> bool:
	return arme != null and arme.attaque_le_groupe


## ⭐⭐⭐ CE QU'UN COUP PREND AVEC LUI — la règle est DOUBLE, et dans cet ordre (16 déc. 2026, retour de l'auteur :
## « je ne comprends pas pourquoi à chaque fois qu'il utilise thunder halbert il n'attaque qu'un seul personnage
## (alors que c'est une attaque qui cible le groupe) … pourtant pour le boomerang d'alys qui est une attaque de base
## (arme) elle fonctionne bien sur un groupe entier ») :
##
##   ① LA CAPACITÉ DU COUP — sa `cible`, que l'importateur déduit des BITS du classeur (voir
##      Docs/VBA/pouvoirs_vers_tres.gd, `_cible`) : le classeur range « Thunder halbert » dans les pouvoirs de
##      groupe, et son .tres (qui n'écrit pas la ligne, la valeur valant le défaut) le dit aussi ;
##   ② L'ARME TENUE — son `attaque_le_groupe` (le boomerang, les « slashers », les « pulse »), la règle d'un héros.
##
## ⚠️⚠️ LE DÉFAUT QUE CETTE FONCTION FERME : la salve d'un monstre (Scenes/Battle/combat.gd, le tour d'IA) rendait
## TOUJOURS `[la cible]`, quel que soit le pouvoir. Un héros suivait la règle de son arme, le plateau tactique lisait
## la `cible` du pouvoir — et le monstre du combat classique, lui, ignorait les deux : le même « Thunder halbert »
## tombait sur un seul héros d'un côté et sur tout le monde de l'autre.
static func le_coup_prend_le_groupe(arme: FicheItem, cap: FicheCapacite) -> bool:
	if cap != null and cap.cible in [
		GameConstants.Target.ENEMY_GROUP, GameConstants.Target.ALL_ENEMY,
	]:
		return true
	return l_arme_frappe_tout_le_groupe(arme)


## QUI REÇOIT LE PROCHAIN COUP de cette arme sur ce groupe. ⚠️ À DEMANDER À CHAQUE COUP, jamais une fois pour
## toutes : un combattant qui enchaîne peut achever un ennemi et frapper le suivant du même groupe.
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

## ⭐⭐ LA POSTURE DÉFENSIVE EST UN ÉTAT : c'est le classeur qui le dit (ApplyStatus DEFENSE), et ce sont les
## règles qui le lisent — × 0,75 sur les dégâts en d100, +2 aux défenses en d20. Rien à calculer ici : on pose
## l'état et on rend les phrases de la fiche, que l'écran dira comme il l'entend.
static func poser_la_defense(acteur: FicheEntite) -> Array[String]:
	if acteur == null:
		return [] as Array[String]
	return acteur.appliquer_statut("defense")


## ⭐⭐⭐ SE CACHER : un JET, contre la perception du meilleur adversaire (voir Discretion). L'INCIBLABILITÉ
## n'est pas codée ici : elle est la dissimulation que la cachette pose sur la fiche, et que les règles
## interrogent déjà avant tout jet de touche (ReglesCombat.dissimule).
##
## ⚠️ `adversaires` est fourni par l'écran : l'un y met les monstres vivants, l'autre les créatures posées sur
## le plateau à portée de son regard. La règle, elle, ne connaît que la liste qu'on lui donne.
static func tenter_de_se_cacher(
	fuyard: FicheEntite, adversaires: Array, regles: ReglesCombat
) -> Dictionary:
	return Discretion.se_cacher(fuyard, adversaires, regles)


## Ce qu'une tentative de cachette a donné, sans lire son texte : vrai si le personnage est passé inaperçu.
static func la_cachette_a_reussi(tentative: Dictionary) -> bool:
	return bool(tentative.get("reussi", false))


## ⭐⭐⭐ CE QUE LE CIBLAGE D'UNE CAPACITÉ DÉSIGNE : UNE créature, ou TOUT un camp.
## C'est la règle que l'écran d'origine applique déjà, aux DEUX endroits où il choisit ses cibles — le joueur
## (combat.gd::_ordonner_capacite) et les monstres (combat.gd::_resoudre_cibles_pour_monstre) :
##   • ALL_ALLY prend TOUS les alliés vivants ;
##   • ALL_ENEMY prend TOUS les ennemis vivants ;
##   • ALL prend tout le monde, des deux camps ;
##   • ENEMY_GROUP prend TOUT le groupe visé (et non le premier de ses vivants).
## Tous les autres ciblages (SELF, ENEMY, ALLY, ANY) désignent UNE créature : c'est l'écran qui la choisit.
##
## ⚠️⚠️ ELLE EST ICI POUR QU'UN SECOND ÉCRAN NE S'EN INVENTE PAS UNE AUTRE : le plateau tactique n'a pas de
## groupes — chaque créature y est un individu — et il doit pourtant compter les mêmes cibles. Sans cette
## fonction, un « tous les ennemis » du classeur ne tombait que sur la créature cliquée.
static func la_cible_prend_tout_le_camp(cible: GameConstants.Target) -> bool:
	return (
		cible == GameConstants.Target.ALL
		or cible == GameConstants.Target.ALL_ALLY
		or cible == GameConstants.Target.ALL_ENEMY
		or cible == GameConstants.Target.ENEMY_GROUP
	)


## ⭐⭐⭐ CE QUI FAIT QU'UN POUVOIR DU CLASSEUR EST UN COUP : il doit viser un ENNEMI. C'est ce test-là qui
## décide si un pouvoir d100 passe par le chemin d'une ATTaque (jet de touche, dégâts, absorption) ou par celui
## d'un EFFET — et la règle vivait dans l'écran de combat, avec son propre aveu : « c'est ce test qui décide si
## un pouvoir d100 passe par frapper_avec_capacite ».
##
## ⚠️⚠️ LES TROIS CIBLAGES HOSTILES DU CLASSEUR, ET EUX SEULS : ENEMY, ENEMY_GROUP et ALL_ENEMY. En oublier un
## ferait passer un pouvoir de groupe par le chemin d'un effet, et un « tous les ennemis » ne frapperait plus
## personne. Et l'inverse est un CRIME : un soin ou un renfort qui reçoit un coup.
##
## ⚠️ ALL n'y est PAS : viser tout le monde n'est pas viser un ennemi, et le classeur ne l'a jamais compté comme
## hostile (c'est ce que faisait l'écran, mot pour mot).
static func le_ciblage_est_hostile(cible: GameConstants.Target) -> bool:
	return (
		cible == GameConstants.Target.ENEMY
		or cible == GameConstants.Target.ENEMY_GROUP
		or cible == GameConstants.Target.ALL_ENEMY
	)


## ==============================================================================
## L'ÉTAT QU'UNE ATTAQUE INFLIGE
## ==============================================================================

## ⭐⭐⭐ CE QU'UNE ARME OU UNE MORSURES LAISSE DERRIÈRE ELLE : l'épée empoisonnée, les crocs venimeux, la morsure
## glaciale. La règle vivait dans l'écran de combat ; elle est ici, et le plateau en profite donc aussi.
##
## ⚠️ ELLE EST SÉPARÉE DE `resoudre_un_coup` À DESSEIN : l'écran d'origine l'appelle de son côté
## (`_annoncer_statut_d_attaque`), et si la résolution du coup s'en chargeait, l'état serait posé DEUX FOIS.
## C'est donc une fonction que chaque écran appelle après avoir porté son coup.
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
		return "État inconnu sur %s : %s" % [nom_source, statut_inflige]
	# ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT DESCENDENT AVEC L'ÉTAT (voir FicheEntite.ajouter_etat) : une morsure
	# empoisonnée porte donc le niveau de son auteur, et la levée pourra le comparer au sien. Un état porté par
	# une ARME ou une attaque naturelle ne dépense aucun emplacement : c'est la sentinelle -1 qui l'annonce.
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

## ⭐⭐⭐ CE QU'UN SORT FAIT QUAND IL PART, sans une ligne d'écran : on paie son coût, on écoute sa cible
## résister, on lance son jet de touche s'il en demande un, et on applique ses effets et son état. C'est
## l'ordre de combat.gd::executer_capacite, dépouillé de ce qu'il raconte et de ce qui n'appartient qu'à lui
## (le ciblage par GROUPE, les phrases du journal, les images flottantes, les événements de touche).
##
## Rend ce qui s'est passé :
##   • `valide` — la capacité est-elle partie ? (`raison` dit pourquoi non, sinon vide) ;
##   • `niveau_slot` — l'emplacement réellement dépensé (0 = aucun) ;
##   • `par_cible` — pour chaque cible prise : elle, si elle a résisté, si le coup a porté, ses phrases ;
##   • `phrases` — toutes les phrases à la suite, telles que le module des effets les écrit (un piège les dit
##     déjà comme ça). L'écran les écrit comme il l'entend, ou les reprend telles quelles.
##
## ⚠️ LE CIBLAGE N'EST PAS ICI : `cibles` est ce que l'ÉCRAN sait viser — un groupe pour l'écran d'origine,
## des créatures pour le plateau. La règle reçoit, elle ne choisit pas, et elle ne juge pas qui est à portée.
## ⚠️⚠️ L'OBJET SERVI PAIE (demande de l'auteur, 10 déc. 2026) : c'est `payer_cout` qui le sait et on lui
## passe l'objet — un parchemin qui porte le sort s'en acquitte lui-même, le lanceur ne débourse rien.
static func lancer_une_capacite(
	regles: ReglesCombat,
	lanceur: FicheEntite,
	cap: FicheCapacite,
	cibles: Array[FicheEntite],
	niveau_slot: int = 0,
	objet_servi: FicheItem = null,
	# ⭐⭐⭐ LA LISTE DES HÉROS DE L'ÉCRAN (16 déc. 2026) : le module s'en sert pour NOMMER chaque cible comme il
	# faut — « La blessée », « Le yéti » — et sans elle un héros serait nommé comme un monstre. C'est la première
	# pièce de l'étape 2 du portage, celle qui se fait sans toucher à l'écran d'origine.
	# ⚠️ OPTIONNELLE À LA FIN, comme tout ce qui s'ajoute : un appelant qui l'ignore garde exactement le
	# comportement d'avant, et c'est ce que prouve la suite au complet.
	les_heros: Array = []
) -> Dictionary:
	var rapport := {
		"valide": false,
		"raison": "",
		"niveau_slot": 0,
		"par_cible": [] as Array[Dictionary],
		"phrases": [] as Array[String],
	}
	if regles == null or lanceur == null or cap == null:
		rapport["raison"] = "rien à lancer"
		return rapport

	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : une capacité dont le `targettype` n'est pas `ALL` ne
	# retient que les cibles de ce type. Si aucune ne correspond, rien n'est payé ni lancé — comme pour une cible
	# hors de portée — et la raison est donnée à l'écran. Quand le type vaut `ALL`, la liste passe telle quelle.
	var cibles_retenues: Array[FicheEntite] = []
	if cap.targettype == GameConstants.TypeEntite.ALL:
		cibles_retenues.append_array(cibles)
	else:
		for cible in cibles:
			if cible != null and cap.accepte_l_entite(cible):
				cibles_retenues.append(cible)
		if cibles_retenues.is_empty() and not cibles.is_empty():
			rapport["raison"] = "aucune cible du type visé (%s)" \
				% GameConstants.get_nom_type_entite(cap.targettype)
			return rapport

	# ⭐⭐⭐ LE PATRON DE LA CAPACITÉ PASSE EN PREMIER (18 déc. 2026, contrat de l'auteur : « "vrai" on a terminé
	# l'exécution du sort/capacité et on arrête là ; "faux" le spécifique s'est exécuté et EN PLUS on exécute le
	# générique s'il y en a »). ⚠️ C'est le contrat du CLASSEUR, que le moteur applique déjà pour les IA de monstre
	# (`If Application.Run(script, …) Then GoTo NextActor`, voir Engine/combat/ia_specifiques.gd) — les deux écrans
	# en héritent ICI, gratuitement, parce que les capacités se lancent par cette seule porte.
	#
	# ⚠️ LA PORTE EST ICI, ET PAS DANS UN ÉCRAN : le couloir et le plateau exécutent par cette fonction (le couloir
	# pendant la résolution de la manche), donc une capacité scriptée se comporte pareil des deux côtés. Et sans
	# patron — tout le catalogue aujourd'hui —, elle ne fait que traverser : le générique suit, à l'identique.
	if PatronsDeCapacite.executer(cap, lanceur, cibles_retenues, regles, rapport):
		return rapport
	# ⭐⭐⭐ LE d100 PASSE PAR LA MÊME VOIE QUE LE d20 DEPUIS LE 16 déc. 2026, et ce refus est ce qui l'en empêchait.
	# Demande de l'auteur : « je ne parviens pas à lancer des pouvoirs en d100, ça bloque […] il faut laisser la
	# possibilité même si ça n'existe pas dans le classeur à la base, ce moteur le permet ».
	#
	# ⚠️⚠️ CE QU'IL DISAIT ÉTAIT VRAI, MAIS LE REMÈDE ÉTAIT PIRE QUE LE MAL : le classeur d100 range la valeur d'un
	# pouvoir dans SES COLONNES (ReglesD100.resoudre_capacite), pas dans ses effets. Sauf que ce refus était GLOBAL
	# — il fermait aussi les pouvoirs qu'on écrit à la main, effets compris, sur le plateau tactique.
	#
	# ⭐ LA BRANCHE N'EST PAS DÉCIDÉE ICI : c'est ReglesCombat.genre_de_pouvoir, surchargée par chaque système, qui
	# dit si le classeur frappe, s'il applique un effet, ou si la capacité se débrouille avec ses propres effets.
	# Les deux systèmes ont donc exactement les mêmes droits, et rien n'est recopié.
	#
	# ⚠️ CE QUI N'EST PAS ENCORE PORTÉ ICI : le SECOND jet du classeur (le bit P_SECONDARY et ses colonnes « Eff* »).
	# Il ne concerne que le second effet d'un pouvoir du classeur — une attaque qui empoisonne EN PLUS de frapper.
	# Le jour où il le faudra, ça s'écrit ici, et pas dans un deuxième fichier.

	# LE COÛT, AVANT TOUT : si la réserve manque ou que l'emplacement est introuvable, rien ne part et rien
	# n'est déduit — c'est `payer_cout` qui décide, et lui seul. `niveau_d_emplacement_pour` rend -1 quand
	# aucun emplacement ne peut prendre ce sort.
	var niveau_depense := 0
	if lanceur.get_cout_effectif(cap) == GameConstants.AbilityCost.SLOT:
		niveau_depense = niveau_slot if niveau_slot > 0 else lanceur.niveau_d_emplacement_pour(cap)
		if niveau_depense < 0:
			rapport["raison"] = "aucun emplacement libre pour ce sort"
			return rapport
	# ⭐ LA CROISSANCE D'EMPLACEMENT : un sort de niveau 3 lancé dans un emplacement de 5 frappe deux paliers
	# de plus. C'est ce nombre que lit `valeur_d_un_effet` : il ne se recalcule nulle part ailleurs.
	var slots_en_plus := maxi(0, niveau_depense - maxi(1, cap.niveau_slot))
	if not lanceur.payer_cout(cap, niveau_depense, objet_servi):
		rapport["raison"] = "le coût de la capacité n'a pas pu être payé"
		return rapport
	rapport["valide"] = true
	rapport["niveau_slot"] = niveau_depense

	var phrases: Array[String] = []
	var par_cible: Array[Dictionary] = []
	for cible in cibles_retenues:
		if cible == null:
			continue
		# ⭐⭐⭐ UN MORT SE RELÈVE QUAND LE POUVOIR LE VISE (17 déc. 2026 — retour de l'auteur : « j'ai toujours un
		# problème avec les sorts qui peuvent viser les morts ils ne font rien ! »).
		# ⚠️⚠️ LA GARDE ÉTAIT ICI, ET C'EST ELLE QUI AVAIT LE DERNIER MOT : le ciblage acceptait le cadavre (voir
		# `LancementsDeCamp.peut_viser_un_mort`), l'effet savait le relever (voir ApplicationEffets, la branche
		# HEAL), et cette boucle jetait TOUT mort avant même d'y arriver. MESURÉ le 17 déc. 2026, sur les six
		# pouvoirs du classeur qui portent `affecte_les_morts` — Rever, MoonDew, Regen, SolDew, MedicPower,
		# RepairKit : la résolution était valide (Rever : 26 PV annoncés), l'effet construit, et la fiche ne
		# bougeait pas d'un point de vie.
		# ⚠️ LA RÈGLE EST CELLE DE PARTOUT — le ciblage, `ReglesD100.resoudre_capacite`, `ApplicationEffets` : un
		# mort n'entre que si la capacité DÉCLARE le viser. Le même `peut_viser_un_mort`, jamais une seconde
		# version écrite ici.
		if not cible.est_vivant() and not LancementsDeCamp.peut_viser_un_mort(cap, cible):
			continue
		var detail := {
			"cible": cible,
			"resiste": false,
			"touche": false,
			# ⚠️ LE RÉSULTAT DU COUP, quand il y en a un : l'écran d'origine écrit ses phrases avec
			# `_phrase_du_coup(resultat, element)` — « Le yéti est touché et subit 12 dégâts », un raté, un
			# critique. Sans lui, l'étape 2 du portage CHANGERAIT LE TEXTE DU JOURNAL, et c'est exactement ce
			# qu'on ne veut pas : la résolution déménage, le récit reste le même, mot pour mot.
			"resultat": null,
			"phrases": [] as Array[String],
			# ⭐⭐⭐ CE QUE LE MODULE A MESURÉ, GARDÉ TEL QUEL (16 déc. 2026) : l'écran d'origine s'en sert pour ses
			# MOTS FLOTTANTS — « -12 », « +8 », « +3 temp. », « Mort ! » — qui se déduisent des CHIFFRES et jamais
			# du texte. Le plateau ne s'en sert pas encore, mais le jour où l'écran d'origine déléguera sa résolution
			# (étape 2 du portage), il lui faudra exactement ça : la couche rend ce qu'elle a mesuré, l'écran le
			# montre à sa façon.
			"lignes": [] as Array,
			# ⚠️ ET LE VERDICT DE LA SAUVEGARDE QUI JUGE L'ÉTAT : sans lui, l'écran ne pourrait plus dire « X résiste
			# à l'état de Y » — c'est pourtant ce qu'il fait aujourd'hui, et porter sa résolution sans cette
			# information perdrait la phrase en route.
			"etat_refuse": false,
			# ⭐⭐⭐ L'ÉLÉMENT DU COUP, TIRÉ ICI PARCE QUE C'EST ICI QUE LA DÉCISION SE PREND (voir plus bas, la
			# branche COUP_HOSTILE). `element_effectif` CONSOMME UN DÉ quand le pouvoir porte `element_de_l_arme`
			# (l'élément vient alors de l'arme, voir ReglesD100.element_effectif) : le tirer DANS LA COUCHE, au
			# moment exact où l'écran d'origine le faisait — juste après la frappe du classeur — garde le NOMBRE et
			# l'ORDRE des tirages identiques à l'ancienne version. Un pouvoir d20, lui, garde le magique (voir la
			# branche du jet de touche) : c'est ce que l'écran d'origine passait à sa phrase de coup.
			"element": GameConstants.TypeDegats.MAGIQUE,
			# ⭐⭐⭐ LES DEUX FAITS QUE L'ÉCRAN DOIT LIRE AU LIEU DE DEVINER (le projet interdit qu'une règle soit
			# devinée). `secondaire_reussi` : le second jet du classeur a-t-il réussi ? (un échec REFUSE l'état,
			# même si la sauvegarde de ses effets l'aurait laissé passer). `etat_pose` : l'état a-t-il RÉELLEMENT
			# été appliqué ? Il est calculé là où la décision se prend (le pas 4, plus bas), et l'écran s'en sert
			# tel quel — sans compter les phrases du journal.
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
			detail["phrases"].append("%s résiste." % cible.nom)
			phrases.append("%s résiste." % cible.nom)
			par_cible.append(detail)
			continue

		# ⭐⭐⭐ LE CLASSEUR PARLE (d100) — PAR SES COLONNES ET PAR SA RÈGLE, jamais par une formule d'ici : sa
		# valeur frappe les points de vie, ou devient un effet, et c'est ReglesCombat.genre_de_pouvoir qui le dit.
		# ⚠️ UN POUVOIR SANS VALEUR n'a que ses effets : il retombe alors dans le chemin commun, plus bas — c'est
		# ce qui fait marcher un pouvoir écrit à la main aussi bien que celui du classeur, et c'est ce que l'auteur
		# demandait.
		var effets_du_classeur: Array[EffetCapacite] = []
		var touche := true
		# ⭐ LE SECOND JET DU CLASSEUR (d100), décidé UNE fois par cible, et AVANT la branche qui suit — c'est
		# l'ordre de l'écran d'origine, et une attaque empoisonneuse a besoin de lui pour porter sans empoisonner.
		var secondaire_reussi := true
		if regles is ReglesD100:
			var params_du_classeur: ParametresD100 = (regles as ReglesD100).parametres_de(cap)
			if params_du_classeur != null and params_du_classeur.secondaire:
				# ⭐⭐⭐ UN SEUL JET, ET TOUT CE QU'IL A MESURÉ EST GARDÉ (16 déc. 2026, demande de l'auteur : « il te
				# suffit de modifier ce que rend resoudre_effet_secondaire en supplément d'un true/false »). Le
				# verdict fait agir (voir plus bas, `secondaire_reussi`), et les détails descendent au JOURNAL par le
				# rapport — c'est lui qui écrit « jet vs seuil comme pour l'attaque avec les détails ».
				# ⚠️⚠️ JAMAIS DEUX FOIS : relancer ce jet donnerait à la cible une seconde chance de résister, et
				# consommerait un dé de plus — donc décalerait toute la suite du combat.
				var details_du_secondaire: Dictionary = (
					(regles as ReglesD100).details_effet_secondaire(lanceur, cible, cap)
				)
				secondaire_reussi = bool(details_du_secondaire["reussi"])
				detail["effet_secondaire"] = details_du_secondaire
		# ⭐ L'ÉCRAN LIRA CE VERDICT : un second jet raté refuse l'état de la capacité, exactement comme dans
		# l'ancienne version — il n'a donc plus à le deviner (voir combat.gd, le pas 4).
		detail["secondaire_reussi"] = secondaire_reussi
		var genre := regles.genre_de_pouvoir(lanceur, cap, cible, false)
		if genre == GameConstants.GenreDePouvoir.COUP_HOSTILE:
			var coup := frapper_par_le_classeur(regles, lanceur, cap, cible)
			if not coup["valide"]:
				continue
			touche = bool(coup["touche"])
			detail["resultat"] = coup["resultat"]
			# ⭐⭐⭐ L'ÉLÉMENT DU COUP EST TIRÉ ICI, À LA PLACE EXACTE DE L'ÉCRAN D'ORIGINE : juste après la frappe
			# du classeur, et AVANT les effets et l'état. `element_effectif` consomme un dé quand le pouvoir porte
			# l'élément de l'arme — le tirer ailleurs (comme le faisait l'écran, après toute la résolution)
			# décalerait la suite des tirages d'un pouvoir multi-cible. L'écran, lui, n'a plus qu'à LIRE
			# `detail["element"]`.
			detail["element"] = (regles as ReglesD100).element_effectif(lanceur, cap)
			if int(coup["degats"]) > 0:
				var phrase_du_coup := "%s subit %d dégâts." % [cible.nom, int(coup["degats"])]
				detail["phrases"].append(phrase_du_coup)
				phrases.append(phrase_du_coup)
		elif genre == GameConstants.GenreDePouvoir.EFFET_DU_CLASSEUR:
			# ⚠️ DEUX RÉSOLUTIONS POUR UN MÊME EFFET, ET C'EST VOULU : `resoudre_capacite` lance les dés du coup,
			# `effet_du_classeur_s_il_porte` lit ce résultat et dit ce qu'il devient — c'est la découpe de l'écran
			# d'origine, mot pour mot.
			var resolution: ResultatAttaque = regles.resoudre_capacite(lanceur, cible, cap)
			if not resolution.valide:
				continue
			var effet_du_coup: EffetCapacite = (regles as ReglesD100).effet_du_classeur_s_il_porte(
				lanceur, cap, resolution
			)
			if effet_du_coup != null:
				effets_du_classeur.append(effet_du_coup)

		# LE JET DE TOUCHE, s'il en faut un : une capacité qui le déclare vise une défense comme une arme
		# (règle du d20). ⚠️ Un résultat INVALIDE arrête tout pour cette cible : c'est ce que fait l'écran
		# d'origine, et une capacité qui ne peut pas être résolue ne doit rien poser.
		# ⚠️⚠️⚠️ LES ATTAQUES DE BASE AUSSI, ET C'EST UN DÉFAUT QUE L'AUTEUR A REPÉRÉ (16 déc. 2026 : « les
		# capacités des monstres importés (qui inclut leurs attaques) sont maintenant en toucher auto »).
		#
		# La condition ne regardait que `is_spell_attack` : le nom dit « SORT à jet d'attaque », et une
		# attaque de monstre n'en est pas un — l'importeur écrit `basic_attack` à la place (mesuré : le
		# Scimitar du gobelin, basic_attack true / is_spell_attack false). Le d20 se taisait donc, la
		# couche rendait un détail SANS `resultat`, et le journal écrivait « TOUCHER AUTO » sous une
		# attaque qui devait viser une CA.
		#
		# ⚠️ POURQUOI ELLE NE SE VOYAIT PAS AVANT : dans le couloir, une attaque de base part avec la
		# SALVE (le repli de `calculer_action_ia`, qui roule par `resoudre_attaque`) ; c'est le PLATEAU,
		# en la faisant passer par le chemin d'une capacité (`_porter_ses_coups` → `_lancer_sur`), qui a
		# mis le cas en lumière. ⇒ Corriger ICI répare les deux écrans d'un coup.
		#
		# ⭐ ON DEMANDE À LA FICHE, pas au seul champ de la capacité : `FicheEntite.est_attaque_de_base`
		# porte la règle complète — son tableau `attaque_de_base_capacites` peut déclarer une attaque de
		# base qu'une capacité ne s'attribue pas elle-même (voir Lashiec et sa hallebarde).
		#
		# ⚠️ AUCUNE COLLISION POSSIBLE avec la branche du dessus : le d20 ne rend jamais COUP_HOSTILE (sa règle
		# rend JET_DE_TOUCHE pour un sort à jet d'attaque, AUCUN sinon), et un coup déjà frappé par le classeur
		# ne passe donc jamais deux fois par un jet de touche.
		if (cap.is_spell_attack or (lanceur != null and lanceur.est_attaque_de_base(cap))) \
				and regles is ReglesD20:
			var resultat := (regles as ReglesD20).resoudre_touche_de_capacite(lanceur, cible, cap)
			if not resultat.valide:
				continue
			touche = resultat.a_touche()
			detail["resultat"] = resultat
		detail["touche"] = touche

		# ⭐⭐⭐⭐⭐ UN COUP QUI RATE N'ENTRAÎNE AUCUN EFFET SECONDAIRE (5 janv. 2027 — retour de l'auteur : « un effet
		# secondaire sur un pouvoir n'a pas de raison de se déclencher si l'attaque principale du pouvoir ne touche
		# pas »).
		#
		# ⚠️⚠️ C'EST LE CLASSEUR LUI-MÊME, ET IL LE DIT DEUX FOIS : son `ApplyEffect(..., Success, eff, secondary)`
		# commence par « If Success = False Then Exit Sub » (Docs/VBA/SpecificFunctions.bas:383) — le second effet est
		# appliqué DANS cette fonction, il meurt donc avec le coup raté —, et l'ANNONCE de cet effet est gardée par le
		# même verdict (« If Success And eff Then … is affected by … », Docs/VBA/GameScripts.bas:621). Ni l'effet,
		# ni sa phrase.
		#
		# ⚠️⚠️ LE DÉ, LUI, RESTE TIRÉ OÙ IL EST : le second jet du classeur a été décidé plus haut, AVANT la branche
		# du genre, et ON NE LE DÉPLACE PAS — l'ordre des tirages d'un combat est le garde-fou de
		# Tests/test_ordre_des_des.gd, et le remettre après le jet de touche décalerait toute la suite. Ce qu'on
		# retire est ce qu'il PRODUIT : son verdict d'abord (les effets marqués `EffetCapacite.secondaire` ne
		# partent plus, voir la porte des effets plus bas), son annonce ensuite — le journal n'a rien à annoncer
		# d'un effet secondaire sous une attaque qui a manqué.
		# ⚠️ Un pouvoir SANS jet de touche garde `touche` à vrai : rien ne change pour lui.
		if not touche:
			secondaire_reussi = false
			detail["secondaire_reussi"] = false
			detail.erase("effet_secondaire")

		# LES EFFETS, un par un et chacun avec SA sauvegarde : la difficulté est celle de l'effet, et son jet
		# ne se joue que s'il en déclare une (le module des effets sait l'ignorer, les règles aussi).
		# ⚠️ L'ÉTAT DE LA CAPACITÉ PART AVEC LE PREMIER EFFET : c'est lui qui porte sa durée et sa force —
		# c'est la convention de tout le projet.
		# ⚠️⚠️⚠️ LE CHANTIER MESURÉ QUI RESTE ICI, ET IL EST PRÉCIS (16 déc. 2026). La règle de l'auteur est que la
		# RÉSOLUTION soit la MÊME partout, et que seul le CHOIX DES CIBLES change d'un mode à l'autre. Ce qui suit
		# fait bien le travail, mais par l'ANCIENNE porte du module, là où Scenes/Battle/combat.gd (la VÉRITÉ,
		# executer_capacite, lignes 1109-1347) passe par la NOUVELLE. Les quatre pièces à porter, mesurées :
		#   1. `ApplicationEffets.appliquer_et_rendre(...)` au lieu d'`appliquer(...)` (voir combat.gd:1257) : elle
		#      rend des LIGNES — effet, cible, phrases, resiste, degats, soins, temporaires, perdu, reserve, mort —
		#      et c'est ELLE qui lance les jets de sauvegarde et MESURE. La couche lit, elle ne calcule pas ;
		#   2. LE JUGEMENT DE L'ÉTAT (combat.gd:1270 pour la lecture, 1301 pour la pose) : lire
		#      `ligne["effet"] == juge and ligne["resiste"]` pour poser `etat_refuse`, puis appliquer l'état de la
		#      capacité dans un PAS 4 séparé. ⚠️ Et surtout NE PLUS le passer au module avec le premier effet, ce
		#      que cette fonction fait encore : l'écran d'origine écrit « statut est VIDE À DESSEIN », la sauvegarde
		#      de l'état se jouerait sinon DEUX fois ;
		#   3. LA PORTE DE L'EFFET SECONDAIRE (`eff.secondaire and not secondaire_reussi`, combat.gd:1246) et, pour
		#      le d100, le second jet du classeur (`ReglesD100.resoudre_effet_secondaire`, gated par
		#      `params_secondaire.secondaire`). C'est ce qui permet à une attaque empoisonneuse de porter SANS
		#      empoisonner ;
		#   4. `appliquer_statut_de_capacite` (combat.gd:948), qui est une RÈGLE et vit encore dans l'écran : elle
		#      descend ici avant que l'écran ne délègue.
		# ⚠️ L'ORDRE DES DÉS NE DOIT PAS BOUGER pour autant : Tests/test_ordre_des_des.gd est le garde-fou de ce
		# déplacement, et il doit rester vert SANS être modifié. Tout paramètre nouveau s'ajoute à la FIN et en
		# OPTIONNEL (le premier sera `les_heros`, la liste que le module lit pour colorer les héros).
		var effets: Array[EffetCapacite] = []
		# ⭐⭐⭐ SUR UN POUVOIR DU CLASSEUR QUI DÉCLARE UN JET DE TOUCHE, LE JET COMMANDE TOUT (16 déc. 2026,
		# mesure de l'auteur : « avec Rune niveau 100 et 138 en mental c'est littéralement impossible... et je n'ai
		# aucun jet de dés sur le deathspell »). ⚠️⚠️ MESURÉ APRÈS AVOIR RENDU SON JET VISIBLE : « Jet 40 | Attaque 2
		# (seuil 45) | CA 138 | Raté » — et Rune mourait quand même 300 fois sur 300.
		#
		# ⚠️⚠️ LA CAUSE : l'effet de mort du classeur (« Death ») vit dans les EFFETS DE BASE de la fiche, et ceux-là
		# s'appliquent TOUJOURS — « toujours ceux de base, plus ceux de touche ou de raté » (voir get_effets_pour).
		# C'est vrai d'une capacité du d20, dont l'effet ne dépend d'aucun jet ; ça ne l'est pas d'un pouvoir du
		# classeur, où TOUT — dégâts, état, mort — dépend de son seuil de touche. Toucher est la porte, exactement
		# comme pour l'état (voir le pas 4 de cette fonction, corrigé le 19 déc. pour « Possession »).
		#
		# ⭐ Seuls les effets de RATÉ gardent leur place — ils sont écrits pour ça — et un pouvoir qui ne déclare
		# aucun jet de touche ne change pas d'un iota.
		var le_classeur_le_fait_tirer := cap.parametres_d100 != null \
			and cap.parametres_d100.declare_une_touche()
		if not touche and le_classeur_le_fait_tirer:
			effets = cap.effets_miss.duplicate()
		else:
			effets = cap.get_effets_pour(touche)
		# ⭐⭐⭐ LES EFFETS DU CLASSEUR VIENNENT APRÈS LES SIENS (d100) : ce que la capacité a VU écrire passe
		# d'abord, et ce que ses colonnes ajoutent en plus vient ensuite. C'est l'ordre de l'écran d'origine.
		effets.append_array(effets_du_classeur)
		# ⭐⭐⭐ LES EFFETS PAR LA PORTE DE L'ÉCRAN D'ORIGINE (16 déc. 2026, règle de l'auteur : les pouvoirs font ce
		# qu'ils font dans le combat original, seul le CHOIX DES CIBLES change). `appliquer_et_rendre` rend des
		# LIGNES — effet, cible, phrases, resiste, degats, soins, temporaires, perdu, reserve, mort — et c'est ELLE
		# qui lance chaque jet de sauvegarde et MESURE. Cette fonction ne calcule plus rien : elle lit, et elle
		# raconte.
		#
		# ⚠️⚠️ ET LE STATUT NE PART PLUS AVEC LE PREMIER EFFET, comme le faisait cette fonction avant : l'écran
		# d'origine écrit « statut est VIDE À DESSEIN ». La sauvegarde de l'état est UNIQUE, et elle se joue au PAS 4,
		# plus bas — la passer ici la ferait jouer DEUX FOIS.
		var effets_qui_partent: Array[EffetCapacite] = []
		for eff in effets:
			if eff == null:
				continue
			# ⭐ LA PORTE DE L'EFFET SECONDAIRE : celui qui dépend de SON propre jet ne part que s'il a réussi.
			# C'est ce qui permet à une attaque empoisonneuse de porter SANS empoisonner.
			if eff.secondaire and not secondaire_reussi:
				continue
			effets_qui_partent.append(eff)
		var la_cible: Array[FicheEntite] = [cible]
		var rendu := ApplicationEffets.appliquer_et_rendre(
			effets_qui_partent, la_cible, regles,
			true, 0, "", cap.nom,
			GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE,
			# ⭐⭐⭐⭐⭐ LE NIVEAU D'EFFET VIT DANS L'EFFET, ET NULLE PART AILLEURS (5 janv. 2027) : le champ de la
			# fiche a été retiré, et c'est `EffetCapacite.niveau_effet` qui multiplie la formule d'un effet ET qui
			# devient le niveau de l'état qu'il porte — il GAGNAIT DÉJÀ sur celui d'ici (voir ApplicationEffets,
			# « if effet.niveau_effet > 0 »). ⚠️ La règle est celle de la fiche (`get_niveau_de_l_etat`, le juge de
			# la sauvegarde ou à défaut la source de l'état) : 0 quand aucun effet n'en annonce, ce que le champ
			# valait dans TOUT le catalogue (mesuré le 5 janv. 2027 : ZÉRO fiche s'en servait). Les pièges, les
			# placeables et les événements de voyage gardent le leur — ils ne sont pas des capacités.
			cap.get_niveau_de_l_etat(),
			lanceur, slots_en_plus, les_heros, cap
		)
		var etat_refuse := false
		var juge: EffetCapacite = cap.get_effet_de_l_etat()
		for ligne in rendu.lignes:
			# ⚠️ LE VERDICT DE LA SAUVEGARDE DE L'EFFET-JUGE : c'est LUI qui dira, au pas 4, si l'état de la
			# capacité se pose. L'écran d'origine le lit exactement ici, et nulle part ailleurs.
			if ligne["effet"] == juge and bool(ligne["resiste"]):
				etat_refuse = true
			for phrase in (ligne["phrases"] as Array):
				detail["phrases"].append(str(phrase).strip_edges())
				phrases.append(str(phrase).strip_edges())
		# ⚠️ ON GARDE LES LIGNES ET LE VERDICT, on ne les recalcule pas : c'est ce que le module a rendu pour CETTE
		# cible (la liste ne contient qu'elle), et c'est ce que l'écran d'origine lira le jour où il déléguera.
		detail["lignes"] = rendu.lignes
		detail["etat_refuse"] = etat_refuse

		# 4. L'ÉTAT QUE LA CAPACITÉ INFLIGE (une morsure d'araignée empoisonne) : posé APRÈS les effets, jamais sur
		# un mort, et pas s'il a été refusé par la sauvegarde de ses effets ni si le second jet du classeur a
		# échoué. ⚠️ LA RÈGLE EST DANS LA COUCHE (`appliquer_un_etat`) : l'écran d'origine ne fait que lui
		# transmettre la source de l'état, et c'est exactement ce qu'on fait ici — une seule règle, deux clients.
		#
		# ⭐⭐⭐ ET LE JET DE TOUCHE COMMANDE AUSSI (16 déc. 2026 — défaut signalé par l'auteur : « Rune a
		# apparemment été endormi par possession, ce qui en théorie ne peut statistiquement pas arriver au niveau 100
		# vs Lashiec »). ⚠️⚠️ LA MESURE A DONNÉ LA CAUSE : l'état se posait même quand le jet de touche avait RATÉ.
		# Un pouvoir comme Possession n'a AUCUN effet qui juge son état — sa sauvegarde EST son seuil de touche, lu
		# sur la défense mentale de la cible — donc `etat_refuse` restait faux et le sommeil partait sur le premier
		# venu, quelle que soit la défense d'en face. ⭐ TOUCHER EST LA PORTE DE L'ÉTAT, comme il l'est des dégâts :
		# les deux systèmes et les deux branches (le coup du classeur, le jet de touche du d20) l'ont déjà écrit
		# dans `touche`, et personne ne le lisait.
		# ⚠️ Un pouvoir SANS jet de touche garde `touche` à vrai : rien ne change pour lui.
		if touche and cible.est_vivant() and not etat_refuse and secondaire_reussi:
			# ⭐⭐⭐ QUEL ÉTAT LA CAPACITÉ POSE — et LA question n'est posée qu'une fois (`_statut_pose_par`) :
			# le d100 répond par SON groupe (`ParametresD100.statut_principal`), le d20 par les EFFETS de sa
			# fiche. L'auteur l'a demandé ainsi (16 déc. 2026) : « tout ce qui est d100 pour les
			# capacités on le retrouve dans la capacité d100, bien séparée du d20 comme ça aucune confusion ».
			var statut := _statut_pose_par(cap)
			# ⚠️⚠️ ET PAS DE DOUBLE POSE (18 déc. 2026) : dès qu'un EFFET du coup porte lui-même cet état
			# (voir EffetCapacite.statuts_infliges), c'est LUI qui le pose — avec ses chances — et le groupe
			# d100 de la capacité se tait. Un coup en porte autant qu'il veut, un par effet ; les deux lignes
			# ci-dessous ne servent donc plus qu'aux pouvoirs du CLASSEUR.
			if not statut.is_empty() \
				and not ApplicationEffets.etats_portes_par_les_effets(effets).has(statut):
				var phrase_etat := appliquer_un_etat(
					cible, statut, cap.nom, cap.get_source_de_l_etat(), 0
				)
				if not phrase_etat.is_empty():
					detail["phrases"].append(phrase_etat)
					phrases.append(phrase_etat)
				# ⭐⭐⭐⭐⭐ L'ÉTAT A-T-IL RÉELLEMENT ÉTÉ APPLIQUÉ : c'est LE fait que l'écran et le journal lisent.
				# ⚠️⚠️ UNE PHRASE N'EST PAS UNE POSE (5 janv. 2027 — défaut signalé par l'auteur : des états sont
				# affichés alors qu'ils n'ont pas été infligés, « MOR » entre autres). `appliquer_un_etat` rend
				# AUSSI les phrases d'un REFUS — « Ragnar : insensible à Mort », « … résiste à Poison » (voir
				# FicheEntite.appliquer_statut) —, et l'écran, qui ne regardait que la phrase, montrait le sigle
				# d'un état que la cible ne portait pas. La question se MESURE donc là où la pose vient d'avoir
				# lieu : la cible porte-t-elle cet état, maintenant ? Une créature qui tombe sur « Mort » le porte
				# (voir FicheEntite.tomber_si_mort) ; une cible insensible ne le porte pas. Rien à deviner.
				detail["etat_pose"] = cible.a_le_statut(statut)
		# ⭐⭐⭐ LES ÉTATS QUE LA CAPACITÉ LÈVE — les guérisons (« Antidote » lève le poison, « Curepara » la
		# paralysie, « Canceling » tout, « Cure status » tout). ⚠️⚠️ MESURÉ LE 19 DÉC. 2026 : cette liste
		# n'était lue QUE par le camp (`LancementsDeCamp`) — en COMBAT, un « Dispel Paralysis » ne levait
		# donc RIEN. La règle vit dans la FICHE (`FicheCapacite.get_statuts_a_lever`, un seul endroit qui
		# réunit la liste `statuts_soignes`, ses sentinelles, le drapeau « tout » et le statut du groupe
		# d100) : ici, on la questionne et on retire, comme le camp le fait déjà.
		if touche and cible.est_vivant():
			for leve: String in cap.get_statuts_a_lever(cible.get_statuts_actifs()):
				cible.retirer_statut(leve)
				var phrase_levee := "%s n'a plus « %s »" % [cible.nom, Statuts.get_nom(leve)]
				detail["phrases"].append(phrase_levee)
				phrases.append(phrase_levee)
			# ⭐⭐⭐ LE SECOND EFFET DU CLASSEUR (sa colonne 22, « EffType » — l'auteur le pose À LA MAIN dans
		# `ParametresD100.type_effet_secondaire`, en ENUM, et aucun import n'est nécessaire) : poser un
		# état, ou retirer tout ce que la cible a. C'est le PENDANT du « les lever tous », qui vit dans
		# la FICHE (`get_statuts_a_lever`) pour que le camp en fasse exactement autant.
		# ⚠️ IL NE DÉPEND PAS de l'état principal que la capacité POSE (voir `get_etat_pose`, ci-dessus) : ce sont
		# deux colonnes différentes du classeur, et son VBA les applique l'une après l'autre.
		if touche and cible.est_vivant() and secondaire_reussi:
			for phrase_secondaire: String in appliquer_le_second_effet_du_classeur(cap, cible):
				detail["phrases"].append(phrase_secondaire)
				phrases.append(phrase_secondaire)
		par_cible.append(detail)

	rapport["par_cible"] = par_cible
	rapport["phrases"] = phrases
	return rapport


## ⭐⭐⭐ L'ÉTAT QU'UNE CAPACITÉ POSE — sa SEULE question, et chaque système y répond chez soi : le d100
## par SON groupe (`ParametresD100.statut_principal` : la colonne « Target » du classeur quand son
## « Type » vaut « Effect », « Dispel » ou « Death »), le d20 par les effets de sa fiche (voir `get_etat_pose`).
## L'auteur l'a demandé ainsi (16 déc. 2026) : « tout ce qui est d100 pour les capacités on le retrouve
## dans la capacité d100, bien séparée du d20 comme ça aucune confusion ».
##
## ⚠️⚠️ C'EST LA FORME ANCIENNE, CELLE D'UN ÉTAT UNIQUE, ET ELLE EST MAINTENANT UNE SIMPLE TRANSMISSION :
## la RÈGLE vit sur la FICHE (`FicheCapacite.get_etat_pose`, une seule réponse pour le d20 comme pour le
## d100) parce que l'écran de combat a besoin de la même — il dit le SIGLE de l'état. Deux copies auraient
## fini par diverger, et c'est ce qui est arrivé le 5 janv. 2027.
static func _statut_pose_par(cap: FicheCapacite) -> String:
	return cap.get_etat_pose() if cap != null else ""


## ⭐⭐⭐ CE QUE LE SECOND JET DU CLASSEUR FAIT, quand il réussit : sa colonne 22 (« EffType »), que
## l'auteur pose À LA MAIN dans `ParametresD100.type_effet_secondaire` — en enum, pour qu'une faute de
## frappe soit impossible (et sans import : ses pouvoirs déjà importés gardent leurs animations).
##
## ⚠️⚠️ IL NE POSE QUE LES ÉTATS, ET LA MORT. Le membre le plus large, `SOIGNER_TOUT` (« Cure status »),
## LÈVE au lieu de poser : sa règle vit dans la FICHE (`FicheCapacite.get_statuts_a_lever`), parce que le
## CAMP applique la même chose et que les deux clients doivent s'accorder sans se connaître.
##
## ⚠️ IL EST INDÉPENDANT DE L'ÉTAT PRINCIPAL de la capacité (`_statut_pose_par`, ci-dessus) : deux
## colonnes différentes du classeur, que son VBA applique l'une après l'autre.
##
## Rend les phrases à dire — l'écran les écrit, il ne les compose pas — et rien du tout quand il n'y a
## rien à faire : un pouvoir sans second effet ne dit pas un mot de plus.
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
		phrases.append("%s succombe au second effet de %s !" % [cible.nom, cap.nom])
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
