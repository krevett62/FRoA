extends Node

## ⭐ LA VALEUR D'UN EFFET ET LA DÉFENSE — les deux réglages demandés par l'auteur (7 déc. 2026).
##
## 1. LE MODIFICATEUR D'INCANTATION (`EffetCapacite.ajoute_l_incantation`) : un effet qui le demande
##    ajoute le modificateur de la caractéristique d'incantation de son LANCEUR — celle de sa CLASSE,
##    sans que le sort ait à la nommer — et celui qui nomme la sienne (`stat_effet`) garde la sienne.
##    « Il y a des sorts où on ajoute, d'autres non » : c'est le bool qui le dit, et il est faux par
##    défaut pour que rien de ce qui existait ne change.
##
## 2. L'ARMURE DÉJÀ PORTÉE (`EffetCapacite.stack_with_armor`) : un effet qui monte la DÉFENSE ne se
##    pose pas sur une cible qui porte une armure — ni cumulé, ni mis en concurrence — mais il compte
##    normalement sur une cible qui n'en porte pas, et sur une cible armée quand le sort l'accepte.
##
## ⚠️ Rien n'est recopié de ce qui est réglable : la classe du lanceur est trouvée PAR SA PROPRIÉTÉ
## (la première de l'énumération dont la définition déclare une caractéristique d'incantation), et le
## modificateur attendu est MESURÉ sur le lanceur — l'auteur règle ses classes entre deux essais.
## La valeur de défense « d'avant » est mesurée elle aussi (objets et édition compris), et seule la
## DIFFÉRENCE est vérifiée.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (obtenu : %s, attendu : %s)" % [message, obtenu, attendu])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## ==============================================================================
## LES OUTILS DES DEUX RÉGLAGES
## ==============================================================================

## La CLASSE QUI INCANTE, trouvée par sa PROPRIÉTÉ : la première de l'énumération dont la définition
## déclare une caractéristique d'incantation. Aucun identifiant de classe n'est écrit ici.
## Rend -1 si le catalogue n'en déclare aucune (auquel cas le test le DIT au lieu de passer pour rien).
func _classe_qui_incante() -> int:
	for valeur in GameConstants.Classes.values():
		var definition := DefinitionsPersonnage.get_classe(int(valeur))
		if definition != null and definition.caracteristique_incantation != GameConstants.Abilities.NONE:
			return int(valeur)
	return -1


## Un lanceur d'essai de cette classe, avec toutes les caractéristiques au même niveau : quel que soit
## celle que sa classe déclare, le modificateur attendu est le même — et c'est le MOTEUR qui le dit.
func _lanceur(classe: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Lanceur"
	perso.classe = classe
	perso.force = 16
	perso.dexterite = 12
	perso.constitution = 16
	perso.intelligence = 16
	perso.sagesse = 16
	perso.chance = 16
	return perso


## Un effet nu : ses dés, et rien d'autre. `BOOST` sur la DÉFENSE pour les essais d'armure, des dégâts
## pour l'essai d'incantation — c'est la valeur de l'effet qui est mesurée, pas son genre.
func _effet(type: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible
	effet.formule = formule
	return effet


## Un porteur qui porte — ou non — une armure : un objet ÉQUIPÉ qui donne de la défense. C'est le seul
## fait qui compte pour `stack_with_armor` (voir FicheEntite.porte_une_armure).
func _porteur(bonus_d_armure: int) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Porteur"
	perso.classe = GameConstants.Classes.GUERRIER
	perso.dexterite = 12
	perso.constitution = 12
	if bonus_d_armure > 0:
		var armure := FicheItem.new()
		armure.nom = "Cotte de mailles"
		armure.bonus_classe_armure = bonus_d_armure
		# ⚠️⚠️ LA CLÉ EST UN SLOT, PAS UN MOT (25 déc. 2026) : cet essai rangeait son armure sous « torse », et ça
		# MARCHAIT, parce que le jeu additionne toutes les valeurs de l'équipement sans jamais regarder les clés — une
		# faute de frappe y était donc invisible. Le typage de `FicheEntite.equipement` (`Dictionary[int, FicheItem]`) la
		# refuse désormais à la COMPILATION (« Invalid index type "String" for a base of type "Dictionary[int, FicheItem]" »),
		# qui est précisément le service qu'on lui demandait.
		perso.equipement[GameConstants.SlotType.TORSE] = armure
	return perso


## ==============================================================================
## 1. LE MODIFICATEUR DE LA STATISTIQUE D'INCANTATION
## ==============================================================================

func test_l_effet_ajoute_le_modificateur_d_incantation() -> void:
	_debut("un effet qui demande l'incantation ajoute celle de la classe du lanceur")
	var classe := _classe_qui_incante()
	_verifier(classe >= 0, "aucune classe du catalogue ne déclare de caractéristique d'incantation")
	if classe < 0:
		_fin("un effet qui demande l'incantation ajoute celle de la classe du lanceur")
		return

	var lanceur := _lanceur(classe)
	var nom_stat := lanceur.nom_stat_pour_ability(lanceur.get_caracteristique_incantation())
	_verifier(not nom_stat.is_empty(), "la classe déclare une incantation que le moteur ne sait pas nommer")
	var attendu := lanceur.get_modificateur(nom_stat)

	var effet := _effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1")

	# ⚠️ LE DÉFAUT NE CHANGE RIEN : la formule seule, comme avant que ce bool existe.
	_egal(effet.ajoute_l_incantation, false, "le bool est faux par défaut")
	_egal(lanceur.valeur_d_un_effet(effet), 1, "sans le bool : la formule seule")

	# ⭐ Le bool : la caractéristique vient de la CLASSE, sans être nommée.
	effet.ajoute_l_incantation = true
	_egal(lanceur.valeur_d_un_effet(effet), 1 + attendu,
		"avec le bool : la formule + le modificateur d'incantation de la classe")

	# ⭐⭐ LA CARACTÉRISTIQUE NOMMÉE L'EMPORTE — le spécifique sur le général, comme pour le DD.
	effet.stat_effet = GameConstants.Abilities.STRENGTH
	_egal(lanceur.valeur_d_un_effet(effet), 1 + lanceur.get_modificateur("force"),
		"la caractéristique nommée par l'effet garde la sienne")

	# Et sans le bool, une caractéristique nommée compte quand même : c'est l'ancien comportement.
	effet.ajoute_l_incantation = false
	_egal(lanceur.valeur_d_un_effet(effet), 1 + lanceur.get_modificateur("force"),
		"une caractéristique nommée compte sans le bool")

	# ⚠️ Un lanceur sans classe qui incante n'ajoute rien : le bool ne peut pas inventer une stat.
	var sans_classe := FicheEntite.new()
	sans_classe.nom = "Sans classe"
	var nu := _effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1")
	nu.ajoute_l_incantation = true
	_egal(sans_classe.valeur_d_un_effet(nu), 1, "sans classe qui incante, le bool n'ajoute rien")

	_fin("un effet qui demande l'incantation ajoute celle de la classe du lanceur")


## ==============================================================================
## 2. L'ARMURE DÉJÀ PORTÉE
## ==============================================================================

func test_l_effet_de_defense_refuse_l_armure_portee() -> void:
	_debut("un effet de défense qui refuse l'armure ne compte pas sur une cible armée")
	var systeme := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# 1. SANS ARMURE : l'effet compte, que le sort accepte l'armure ou non — il n'y en a pas.
	for accepte in [true, false]:
		var nu := _porteur(0)
		var effet := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "4")
		effet.stack_with_armor = accepte
		effet.cible_stat = GameConstants.EffectTarget.AC
		_verifier(not nu.porte_une_armure(), "un porteur sans objet d'armure ne porte pas d'armure")
		var avant := nu.get_stat_totale("classe_armure")
		nu.appliquer_effet_hors_combat(effet, "test")
		_egal(nu.get_stat_totale("classe_armure"), avant + 4,
			"sans armure, l'effet compte (stack_with_armor = %s)" % accepte)

	# 2. AVEC ARMURE, le sort accepte l'armure : il compte.
	var arme := _porteur(5)
	var accepte := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "4")
	accepte.stack_with_armor = true
	_verifier(arme.porte_une_armure(), "un porteur avec un objet de défense équipé porte une armure")
	var avant_arme := arme.get_stat_totale("classe_armure")
	arme.appliquer_effet_hors_combat(accepte, "test")
	_egal(arme.get_stat_totale("classe_armure"), avant_arme + 4,
		"sur une armure, l'effet compte quand le sort l'accepte")

	# 3. AVEC ARMURE, le sort la refuse : il ne compte pas.
	var arme_refus := _porteur(5)
	var refuse := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "4")
	refuse.stack_with_armor = false
	var avant_refus := arme_refus.get_stat_totale("classe_armure")
	arme_refus.appliquer_effet_hors_combat(refuse, "test")
	_egal(arme_refus.get_stat_totale("classe_armure"), avant_refus,
		"sur une armure, l'effet qui la refuse ne compte pas")

	# 4. ⭐ L'ARMURE SEULE COMPTE : la même cible, sans l'effet, garde bien la sienne — la valeur
	#    d'avant n'est pas nulle, sinon le contrôle ci-dessus ne prouverait rien.
	_verifier(avant_arme > 0, "la défense d'une cible armée doit valoir quelque chose")

	GameState.systeme_de_regles = systeme
	_fin("un effet de défense qui refuse l'armure ne compte pas sur une cible armée")


## La MÊME règle du côté d100 : c'est la « défense » (Constitution + l'armure, le « E-Def » du
## classeur) qui est visée, et l'armure qui décide. Une seule règle pour les deux systèmes.
func test_la_meme_regle_en_d100() -> void:
	_debut("la règle de l'armure vaut aussi pour la Défense du d100")
	var systeme := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var nu := _porteur(0)
	var effet_nu := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DEFENSE, "4")
	effet_nu.stack_with_armor = false
	var avant_nu := nu.get_stat_totale("defense")
	nu.appliquer_effet_hors_combat(effet_nu, "test")
	_egal(nu.get_stat_totale("defense"), avant_nu + 4, "sans armure, l'effet compte")

	var arme := _porteur(5)
	var effet_arme := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.DEFENSE, "4")
	effet_arme.stack_with_armor = false
	var avant_arme := arme.get_stat_totale("defense")
	arme.appliquer_effet_hors_combat(effet_arme, "test")
	_egal(arme.get_stat_totale("defense"), avant_arme, "sur une armure, l'effet qui la refuse ne compte pas")

	GameState.systeme_de_regles = systeme
	_fin("la règle de l'armure vaut aussi pour la Défense du d100")


## ==============================================================================
## 3. LE NIVEAU D'EFFET — LA BASE RÉPÉTÉE PAR LA VALEUR QU'ON LUI DONNE
## ==============================================================================

## L'ÉTAT TÉMOIN, trouvé PAR SA PROPRIÉTÉ (jamais par son identifiant) : le premier du catalogue dont
## un effet porte un NOMBRE entier non nul, et qui n'est pas un pourcentage d'arme — parce que
## celui-là, justement, ne se multiplie jamais (voir le test ci-dessous).
func _etat_a_effet_chiffre() -> Statut:
	for etat in Statuts.get_tous():
		if etat == null:
			continue
		for effet in etat.effets:
			if effet == null or effet.type == GameConstants.Effect.WEAPON_DAMAGE:
				continue
			var texte := effet.formule.strip_edges()
			if texte.is_valid_int() and texte.to_int() != 0:
				return etat
	return null


## ⭐⭐ Demande de l'auteur, 7 déc. 2026 : « la multiplication de l'effet de base pour les effets
## numériques par la valeur de niveau ». C'est `EffetCapacite.formule_effective` qui la fait, et le
## niveau vient de CE QUI APPLIQUE l'effet — capacité, objet, piège, événement — jamais de l'état.
func test_le_niveau_d_effet_repete_la_base() -> void:
	_debut("Le niveau d'effet répète la base, et jamais le pourcentage d'arme")

	# ⚠️ UN DÉ DE 1 : la valeur est DÉTERMINISTE, donc « trois fois » se mesure sans hasard.
	var des := _effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1d1")
	_egal(des.formule_effective(0, 0, 0), "1d1", "sans niveau : la base, une seule fois")
	_egal(des.formule_effective(0, 0, 1), "1d1", "au niveau 1 : la base, une seule fois aussi")
	_egal(DiceUtils.get_value(des.formule_effective(0, 0, 3)), 3, "au niveau 3 : la base, trois fois")

	# Un NOMBRE se multiplie (« 2 » × 3 = « 6 »), une notation de dés se RÉPÈTE : deux écritures,
	# une seule règle — celle que le projet applique déjà à ses paliers de niveau.
	var nombre := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.FOR, "2")
	_egal(nombre.formule_effective(0, 0, 3), "6", "un nombre se multiplie")
	_egal(nombre.formule_effective(0, 0, 0), "2", "…et reste lui-même sans niveau")

	# ⚠️⚠️ LE POURCENTAGE D'ARME EST EXCLU : « 300 » veut dire trois fois les dégâts d'ARME, pas 900 %.
	var arme := _effet(GameConstants.Effect.WEAPON_DAMAGE, GameConstants.EffectTarget.HP, "300")
	_egal(arme.formule_effective(0, 0, 4), "300", "le pourcentage d'arme ne se multiplie jamais")
	_egal(arme.pourcentage_de_degats_d_arme(), 300, "…et son pourcentage reste lisible")

	_fin("Le niveau d'effet répète la base, et jamais le pourcentage d'arme")


## ⭐ Et l'état : le niveau demandé multiplie la valeur POSÉE, et il voyage sur l'entrée — c'est lui
## qu'un effet qui ronge relira à chaque tic, et c'est lui qui permettra à deux doses du même état de
## coexister, chacune avec sa force.
func test_un_etat_pose_avec_un_niveau_garde_sa_valeur() -> void:
	_debut("Un état posé avec un niveau multiplie ses effets et garde le niveau sur l'entrée")
	var temoin := _etat_a_effet_chiffre()
	_verifier(temoin != null, "Le catalogue a un état dont un effet porte un nombre entier")
	if temoin == null:
		_fin("Un état posé avec un niveau multiplie ses effets et garde le niveau sur l'entrée")
		return

	var avec := FicheEntite.new()
	avec.nom = "Avec niveau"
	avec.appliquer_statut(temoin.id, -1, "", null, false, 3)
	var sans := FicheEntite.new()
	sans.nom = "Sans niveau"
	sans.appliquer_statut(temoin.id)

	_verifier(not sans.etats_actifs.is_empty(), "L'état témoin pose au moins une entrée")
	_egal(avec.etats_actifs.size(), sans.etats_actifs.size(),
		"le niveau ne change pas le nombre d'entrées posées")
	for i in range(mini(avec.etats_actifs.size(), sans.etats_actifs.size())):
		var entree_avec: Dictionary = avec.etats_actifs[i]
		var entree_sans: Dictionary = sans.etats_actifs[i]
		_egal(int(entree_avec.get("niveau", -1)), 3, "le niveau voyage sur l'entrée")
		_egal(int(entree_sans.get("niveau", -1)), 0, "sans niveau demandé, l'entrée dit 0")
		_egal(
			int(entree_avec.get("valeur", 0)), int(entree_sans.get("valeur", 0)) * 3,
			"la valeur posée est celle de la base, trois fois"
		)

	_fin("Un état posé avec un niveau multiplie ses effets et garde le niveau sur l'entrée")
