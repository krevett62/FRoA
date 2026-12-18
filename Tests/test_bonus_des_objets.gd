extends Node

## ⭐⭐ LES TROIS BONUS D'OBJET QUI N'EXISTAIENT PAS (demande de l'auteur, 19 déc. 2026) :
## l'INITIATIVE, les ONZE COMPÉTENCES, et le refus de l'ARMURE (`FicheItem.stack_with_armor`).
##
## ⚠️ RIEN N'EST RECOPIÉ DU CATALOGUE. Chaque témoin est trouvé PAR SA PROPRIÉTÉ — le premier objet
## qui donne de l'initiative, le premier qui donne une compétence, le premier qui refuse l'armure — et
## la valeur attendue est CELLE QUE LA FICHE PORTE : l'auteur règle ses données entre deux essais, un
## chiffre écrit ici tomberait tout seul.
##
## ⚠️ Ce qu'on vérifie n'est jamais « l'objet vaut +2 » mais LE MÉCANISME : un objet équipé fait
## bouger le total, un objet qui refuse l'armure ne le fait que sur un porteur nu.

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


## Un porteur NU : même base pour toutes les mesures. Sa classe et ses caractéristiques n'importent
## pas — ce sont les DIFFÉRENCES avant/après qui parlent.
func _porteur() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Porteur"
	perso.classe = GameConstants.Classes.GUERRIER
	perso.dexterite = 12
	perso.constitution = 12
	return perso


## ⚠️ On équipe par SON EMPLACEMENT, comme le fait le jeu : le dictionnaire `equipement` est
## pré-rempli avec les emplacements du corps (et leurs valeurs nulles), donc une clé inventée
## écraserait la pièce précédente au lieu de s'ajouter à côté.
func _equiper(perso: FicheEntite, item: FicheItem) -> void:
	perso.equipement[item.emplacement] = item


## ==============================================================================
## LES TÉMOINS, TROUVÉS PAR LEUR PROPRIÉTÉ
## ==============================================================================

func _objet_qui_donne_l_initiative() -> FicheItem:
	for item in CatalogueObjets.get_tous():
		if item != null and item.bonus_initiative != 0:
			return item
	return null


## Rend [objet, nom de la compétence] du premier objet du catalogue qui en renforce une, ou [].
func _objet_et_sa_competence() -> Array:
	for item in CatalogueObjets.get_tous():
		if item == null:
			continue
		for competence in FicheEntite.COMPETENCES_CONNUES:
			if int(item.get("bonus_" + competence)) != 0:
				return [item, competence]
	return []


func _objet_qui_refuse_l_armure() -> FicheItem:
	for item in CatalogueObjets.get_tous():
		if item != null and not item.stack_with_armor and item.bonus_classe_armure != 0:
			return item
	return null


## Une armure témoin montée à la main : elle ne sert qu'à faire dire « oui » à porte_une_armure.
## ⚠️ Son emplacement est choisi DANS LA LISTE DU PORTEUR, et jamais celui de la pièce à côté de
## laquelle elle doit tenir — c'est l'emplacement qui décide de quoi elle prend la place.
func _armure_temoin(perso: FicheEntite, bonus: int, emplacement_a_eviter: Variant) -> FicheItem:
	var armure := FicheItem.new()
	armure.nom = "Armure témoin"
	armure.bonus_classe_armure = bonus
	for cle in perso.equipement.keys():
		if cle != emplacement_a_eviter and perso.equipement[cle] == null:
			armure.emplacement = cle
			break
	return armure


## ==============================================================================
## 1. L'INITIATIVE
## ==============================================================================

func test_un_objet_peut_donner_l_initiative() -> void:
	var nom := "un objet équipé donne son initiative au porteur"
	_debut(nom)
	var temoin := _objet_qui_donne_l_initiative()
	_verifier(temoin != null, "aucun objet du catalogue ne donne d'initiative")
	if temoin == null:
		_fin(nom)
		return

	var perso := _porteur()
	var avant := perso.get_stat_totale("initiative")
	_egal(avant, perso.initiative, "sans objet, l'initiative est celle de la fiche")
	_equiper(perso, temoin)
	_egal(perso.get_stat_totale("initiative"), avant + temoin.bonus_initiative,
		"avec l'objet, l'initiative gagne exactement ce que sa fiche déclare")

	# ⚠️ LE CONTRÔLE : le même porteur, le même objet RETIRÉ, revient à sa valeur de départ.
	perso.equipement.clear()
	_egal(perso.get_stat_totale("initiative"), avant, "objet retiré, l'initiative revient à la base")

	_fin(nom)


## ==============================================================================
## 2. LES COMPÉTENCES
## ==============================================================================

func test_un_objet_peut_donner_une_competence() -> void:
	var nom := "un objet équipé donne son bonus de compétence"
	_debut(nom)
	var couple := _objet_et_sa_competence()
	_verifier(not couple.is_empty(), "aucun objet du catalogue ne donne de compétence")
	if couple.is_empty():
		_fin(nom)
		return

	var temoin: FicheItem = couple[0]
	var competence: String = couple[1]
	var champ := int(temoin.get("bonus_" + competence))

	# Un porteur NU (aucune pièce) : la pénalité d'armure est donc nulle, et la différence mesurée
	# est exactement l'apport de l'objet — c'est le point de lecture unique qui parle.
	var perso := _porteur()
	var avant := perso.get_bonus_competence(competence)
	_equiper(perso, temoin)
	_egal(perso.get_bonus_competence(competence), avant + champ,
		"la compétence « %s » gagne ce que l'objet déclare" % competence)

	# ⚠️ ET RIEN D'AUTRE NE BOUGE : un bonus de compétence n'est pas une caractéristique, et il ne
	# ruisselle sur aucune autre compétence (c'est le risque d'un tableau mal branché).
	for autre in FicheEntite.COMPETENCES_CONNUES:
		if autre == competence:
			continue
		_egal(perso.get_bonus_competence(autre), 0,
			"la compétence « %s » reste intacte" % autre)
	_egal(perso.get_stat_totale("force"), perso.force,
		"et une caractéristique ne bouge pas pour autant")

	_fin(nom)


## ==============================================================================
## 3. LE REFUS DE L'ARMURE
## ==============================================================================

func test_un_objet_qui_refuse_l_armure() -> void:
	var nom := "un objet qui refuse l'armure ne compte que sur un porteur nu"
	_debut(nom)
	var systeme := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var temoin := _objet_qui_refuse_l_armure()
	_verifier(temoin != null, "aucun objet du catalogue ne refuse l'armure")
	if temoin == null:
		GameState.systeme_de_regles = systeme
		_fin(nom)
		return

	# 1. SEUL : il compte, ET il ne se prend pas lui-même pour une armure (le piège que `sauf`
	#    existe pour éviter — sans lui, ses propres +2 le déclareraient armure et il s'annulerait).
	var nu := _porteur()
	var avant_nu := nu.get_stat_totale("classe_armure")
	_equiper(nu, temoin)
	_egal(nu.get_stat_totale("classe_armure"), avant_nu + temoin.bonus_classe_armure,
		"seul, l'objet qui refuse l'armure donne bien sa défense")

	# 2. AVEC UNE AUTRE PIÈCE DE DÉFENSE : il ne compte plus — et l'armure témoin, elle, compte
	#    toujours (sinon on aurait simplement cassé les deux).
	var arme := _porteur()
	var avant_arme := arme.get_stat_totale("classe_armure")
	var temoin_armure := _armure_temoin(arme, 5, temoin.emplacement)
	_equiper(arme, temoin_armure)
	_equiper(arme, temoin)
	_egal(arme.get_stat_totale("classe_armure"), avant_arme + temoin_armure.bonus_classe_armure,
		"sur une armure, la pièce qui la refuse ne compte pas")

	# 3. ⭐ LE CONTRÔLE DU DÉFAUT : la même pièce du catalogue, mais qui ACCEPTE l'armure, compte
	#    bien sur les deux porteurs — c'est `stack_with_armor` seul qui décide.
	var arme_ordinaire := _porteur()
	var avant_ordinaire := arme_ordinaire.get_stat_totale("classe_armure")
	var ordinaire := _armure_temoin(arme_ordinaire, 1, temoin.emplacement)
	_verifier(ordinaire.stack_with_armor, "le défaut du champ est bien « j'accepte l'armure »")
	_equiper(arme_ordinaire, ordinaire)
	var armure_ordinaire := _armure_temoin(arme_ordinaire, 5, temoin.emplacement)
	_equiper(arme_ordinaire, armure_ordinaire)
	_egal(arme_ordinaire.get_stat_totale("classe_armure"),
		avant_ordinaire + armure_ordinaire.bonus_classe_armure + ordinaire.bonus_classe_armure,
		"une pièce ordinaire compte même sur une armure")

	# 4. LA DÉFENSE DU d100 suit la même règle (c'est la même valeur, l'autre nom).
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var d100 := _porteur()
	var avant_d100 := d100.get_stat_totale("defense")
	_equiper(d100, temoin)
	_egal(d100.get_stat_totale("defense"), avant_d100 + temoin.bonus_classe_armure,
		"en d100, la Défense reçoit la pièce qui refuse l'armure quand la cible est nue")

	GameState.systeme_de_regles = systeme
	_fin(nom)
