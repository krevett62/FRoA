extends Node

## ⭐⭐⭐ LES ACTIONS DE COMBAT, ÉPROUVÉES SANS AUCUN ÉCRAN (13 déc. 2026).
##
## C'est tout l'intérêt de la couche : ces règles servent DEUX écrans, et se vérifient sans qu'aucun des deux
## soit monté. Une attaque qui touche, une arme qui frappe tout un groupe, une posture défensive, une cachette.
##
## ⚠️ AUCUN FICHIER DU CATALOGUE DE L'AUTEUR N'EST OUVERT : les combattants de l'essai sont montés à la main,
## et l'on ne cherche jamais une capacité ou un objet par son identifiant. L'auteur réorganise son bestiaire et
## ses sorts tant qu'il veut, cette suite continue de passer.
##
## ⚠️ LES DÉS SONT DE VRAIS DÉS (c'est le jeu) : les vérifications portent donc sur la COHÉRENCE — si les règles
## disent « touché », les PV ont baissé d'autant — jamais sur un résultat de jet en particulier.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _un_combattant(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	fiche.portee = 1
	return fiche


## ==============================================================================
## 1. UN COUP FAIT CE QUE LES RÈGLES DISENT
## ==============================================================================

func test_un_coup_applique_exactement_ce_que_les_regles_annoncent() -> void:
	_debut("Un coup applique ce que les règles annoncent : les dégâts, l'absorption, la mort")

	var regles: ReglesCombat = GameState.get_regles()
	var attaquant := _un_combattant("Le frappeur", 20)
	var defenseur := _un_combattant("Le frappé", 30)
	var pv_avant := defenseur.pv_actuels

	var rapport := ActionsDeCombat.resoudre_un_coup(regles, attaquant, defenseur)
	var pv_apres := defenseur.pv_actuels

	_verifier(rapport["valide"], "Le coup est un coup valide (les règles ont pu se prononcer)")
	# ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : ce que les PV ont perdu est EXACTEMENT ce que le rapport annonce —
	# les dégâts subis moins ce que l'absorption a rendu. Oublier de faire subir les dégâts, ou les faire subir
	# deux fois, tombe ici.
	if rapport["touche"]:
		_egal(
			pv_avant - pv_apres, int(rapport["degats"]) - int(rapport["soins"]),
			"Touché : les PV ont baissé du montant annoncé (dégâts moins absorption)"
		)
	else:
		_egal(pv_apres, pv_avant, "Manqué : les PV n'ont pas bougé")

	# ⭐ « TOMBÉ » EST UN FAIT, PAS UNE OPINION : il suit l'état de la fiche, dans les deux sens.
	_egal(rapport["tombe"], not defenseur.est_vivant(), "« Tombe » dit exactement ce que la fiche dit")

	_fin("Un coup applique ce que les règles annoncent : les dégâts, l'absorption, la mort")


## ==============================================================================
## 2. L'ARME QUI FRAPPE TOUT UN GROUPE
## ==============================================================================

func test_une_arme_multitarget_frappe_tout_le_groupe() -> void:
	_debut("Une arme multitarget tombe sur tout le groupe, une arme ordinaire sur le premier vivant")

	var premiere := _un_combattant("Premier", 10)
	var groupe := GroupeEnnemis.new(0, premiere, 2, GameConstants.Distance.CLOSE)
	var ordinaire := FicheItem.new()
	var multitarget := FicheItem.new()
	multitarget.attaque_le_groupe = true

	_egal(
		ActionsDeCombat.l_arme_frappe_tout_le_groupe(ordinaire), false,
		"Une arme ordinaire ne frappe que devant elle"
	)
	_egal(
		ActionsDeCombat.l_arme_frappe_tout_le_groupe(multitarget), true,
		"L'arme multitarget, elle, tombe sur tout le groupe"
	)
	_egal(
		ActionsDeCombat.cibles_du_coup(ordinaire, groupe).size(), 1,
		"Un coup ordinaire ne prend qu'UNE cible"
	)
	_egal(
		ActionsDeCombat.cibles_du_coup(multitarget, groupe).size(), 2,
		"…et l'arme multitarget les prend toutes les deux"
	)

	# ⭐⭐ ET ON REDEMANDE À CHAQUE COUP : un combattant qui enchaîne achève le premier et frappe le suivant.
	# ⚠️ LE GROUPE PORTE SES PROPRES EXEMPLAIRES — c'est lui qui les crée. C'est donc à SES membres qu'on touche,
	# jamais aux fiches de l'essai, qui ne sont que des modèles.
	var premier_du_groupe: FicheEntite = groupe.get_premier_vivant()
	premier_du_groupe.pv_actuels = 0
	_verifier(
		ActionsDeCombat.cibles_du_coup(ordinaire, groupe)[0] != premier_du_groupe,
		"Le premier étant tombé, le coup suivant prend le vivant qui reste"
	)
	_egal(
		ActionsDeCombat.cibles_du_coup(multitarget, groupe).size(), 1,
		"…et l'arme multitarget ne trouve plus qu'un vivant à frapper"
	)

	_fin("Une arme multitarget tombe sur tout le groupe, une arme ordinaire sur le premier vivant")


## ==============================================================================
## 3. LES ACTIONS QUE TOUT LE MONDE A
## ==============================================================================

func test_les_actions_de_base_sont_toujours_proposees() -> void:
	_debut("Un combattant sans rien a quand même ses trois actions de base")

	var heros := _un_combattant("Le démuni", 10)
	var actions := ActionsDeCombat.actions_possibles(heros)
	var types: Array[String] = []
	for action in actions:
		types.append(str(action["type"]))
		for cle in ["type", "capacite", "objet", "utilisable"]:
			_verifier(action.has(cle), "L'entrée « %s » dit bien son champ « %s »" % [action["type"], cle])

	for type in ActionsDeCombat.ACTIONS_DE_BASE:
		_verifier(types.has(type), "L'action %s est proposée à un combattant sans équipement" % type)

	_fin("Un combattant sans rien a quand même ses trois actions de base")


## ==============================================================================
## 4. LA POSTURE DÉFENSIVE EST UN ÉTAT
## ==============================================================================

func test_la_defense_pose_un_etat() -> void:
	_debut("La posture défensive pose un état sur la fiche, elle ne calcule rien")

	var heros := _un_combattant("Le prudent", 10)
	var avant := heros.etats_actifs.size()
	var phrases := ActionsDeCombat.poser_la_defense(heros)

	_egal(
		heros.etats_actifs.size(), avant + 1,
		"L'état de défense est posé sur la fiche (l'écran actuel le fait, le plateau en fera autant)"
	)
	_verifier(not phrases.is_empty(), "…et la fiche a dit quelque chose à son sujet, que l'écran dira à sa façon")

	_fin("La posture défensive pose un état sur la fiche, elle ne calcule rien")


## ==============================================================================
## 5. LA CACHETTE REND UN VERDICT QUI VEUT DIRE QUELQUE CHOSE
## ==============================================================================

func test_la_cachette_rend_un_verdict_coherent() -> void:
	_debut("La cachette dit « réussi » exactement quand le personnage est caché")

	var regles: ReglesCombat = GameState.get_regles()
	var heros := _un_combattant("Le furtif", 10)
	var guetteur := _un_combattant("Le guetteur", 10)
	var adversaires: Array = [guetteur]

	var tentative := ActionsDeCombat.tenter_de_se_cacher(heros, adversaires, regles)

	_verifier(tentative.has("reussi"), "La tentative rend un verdict")
	# ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : le verdict et l'ÉTAT de la fiche disent la même chose. Une cachette
	# « réussie » qui laisse le personnage visible, ou l'inverse, tombe ici — et c'est exactement ce que les
	# règles de touche interrogeront (ReglesCombat.dissimule).
	_egal(
		ActionsDeCombat.la_cachette_a_reussi(tentative), Discretion.est_cache(heros),
		"Le verdict correspond à l'état réellement posé sur la fiche"
	)

	_fin("La cachette dit « réussi » exactement quand le personnage est caché")


## ==============================================================================
## 6. L'ÉTAT QU'UNE ATTAQUE INFLIGE
## ==============================================================================

## ⭐⭐⭐ LES DEUX BRANCHES SE VÉRIFIENT, chacune avec SA GRAINE : un coup qui touche pose l'état, un coup manqué
## n'en pose aucun. ⚠️ Les deux graines ont été ÉPROUVÉES une par une avant d'être écrites ici — et c'est
## nécessaire : sans elles, ce test ne suivrait qu'une branche sur deux selon le jet, et la moitié de la règle ne
## serait jamais vérifiée. (C'est arrivé à sa première version : elle ratait systématiquement, et une mutation
## qui supprimait toute la règle passait au vert.)
const GRAINE_QUI_TOUCHE: int = 1
const GRAINE_QUI_RATE: int = 3


## Une attaque complète contre une cible neuve, avec une graine donnée : le coup, les phrases de l'état, et le
## nombre d'états de la cible avant et après. Le nom du champ est choisi pour que la branche se lise au test.
func _l_attaque_de_l_essai(regles: ReglesCombat, identifiant: String, graine: int) -> Dictionary:
	var attaquant := _un_combattant("La morsure", 20)
	var cible := _un_combattant("Le mordu", 60)
	attaquant.statut_inflige = identifiant
	var avant: int = cible.etats_actifs.size()
	seed(graine)
	var coup := ActionsDeCombat.resoudre_un_coup(regles, attaquant, cible)
	var phrases := ActionsDeCombat.appliquer_l_etat_de_l_attaque(attaquant, cible, coup["resultat"])
	return {
		"coup": coup,
		"phrases": phrases,
		"etats_avant": avant,
		"etats_apres": cible.etats_actifs.size(),
	}


## ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : l'état se pose QUAND LE COUP TOUCHE, et jamais autrement. C'est cette
## séparation qui permet à l'écran d'origine de garder son propre appel sans que l'état soit posé deux fois.
##
## ⚠️ ON COMPTE L'ÉCART, PAS UN NOMBRE FIXE : combien d'entrées un état donné pose sur une fiche est une DONNÉE
## de l'auteur, qui en change quand il veut. Ce qu'on éprouve ici, c'est le geste : ça se pose, ou ça ne se pose
## pas.
func test_un_coup_qui_touche_pose_l_etat_de_l_attaque() -> void:
	_debut("Un coup qui touche pose l'état que l'attaque inflige, un coup manqué n'en pose aucun")

	var regles: ReglesCombat = GameState.get_regles()
	var tous := Statuts.get_tous()
	_verifier(not tous.is_empty(), "Le catalogue des états de l'auteur n'est pas vide")
	if tous.is_empty():
		_fin("Un coup qui touche pose l'état que l'attaque inflige, un coup manqué n'en pose aucun")
		return
	var premier: Variant = tous[0]
	var identifiant: String = premier if premier is String else str(premier.id)
	_verifier(not identifiant.is_empty(), "…et son premier état a bien un identifiant")

	# --- LA BRANCHE QUI TOUCHE ---
	var touche := _l_attaque_de_l_essai(regles, identifiant, GRAINE_QUI_TOUCHE)
	_verifier(
		bool(touche["coup"]["touche"]),
		"La graine %d fait bien TOUCHER (sinon ce test ne prouve rien)" % GRAINE_QUI_TOUCHE
	)
	_verifier(not str(touche["phrases"]).is_empty(), "Touché : la règle a posé l'état et l'a dit")
	_verifier(
		int(touche["etats_apres"]) > int(touche["etats_avant"]),
		"…et la fiche de la cible porte désormais cet état"
	)

	# --- LA BRANCHE QUI RATE ---
	var rate := _l_attaque_de_l_essai(regles, identifiant, GRAINE_QUI_RATE)
	_verifier(
		not bool(rate["coup"]["touche"]),
		"La graine %d fait bien RATER (sinon ce test ne prouve rien)" % GRAINE_QUI_RATE
	)
	_egal(str(rate["phrases"]), "", "Manqué : rien n'est posé, et rien n'est dit")
	_egal(
		int(rate["etats_apres"]), int(rate["etats_avant"]),
		"…et la fiche de la cible reste vierge"
	)

	_fin("Un coup qui touche pose l'état que l'attaque inflige, un coup manqué n'en pose aucun")
