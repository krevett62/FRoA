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


## ⭐⭐⭐ CE QUI FAIT QU'UN POUVOIR DU CLASSEUR EST UN COUP : il doit viser un ENNEMI. C'est ce test-là qui
## décide si un pouvoir d100 passe par le chemin d'une ATTAQUE (jet de touche, dégâts) ou par celui d'un EFFET.
## La règle vivait dans l'écran de combat ; elle est ici parce que le plateau doit en juger PAREIL.
##
## ⚠️⚠️ LE PIÈGE, ET C'EST POURQUOI LES TROIS SONT VÉRIFIÉS SÉPARÉMENT : les ciblages hostiles du classeur sont
## ENEMY, ENEMY_GROUP et ALL_ENEMY. En oublier UN ferait passer un pouvoir de groupe par le chemin d'un effet —
## un « tous les ennemis » ne frapperait alors personne. Les trois affirmations sont donc distinctes, pour
## qu'une seule disparition dans la liste fasse rougir la sienne.
func test_un_pouvoir_qui_vise_un_ennemi_est_un_coup() -> void:
	_debut("Un pouvoir qui vise un ennemi est un coup — les trois ciblages hostiles, et rien d'autre")

	_verifier(ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ENEMY), "ENEMY est hostile")
	_verifier(
		ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ENEMY_GROUP),
		"…et ENEMY_GROUP aussi, sinon un pouvoir de groupe ne frappe personne"
	)
	_verifier(
		ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ALL_ENEMY),
		"…et ALL_ENEMY aussi"
	)

	# ⭐ ET L'AUTRE MOITIÉ COMPTE AUTANT : un pouvoir bienveillant a sa propre cible, et lui faire subir un coup
	# serait un crime. Tout ce qui n'est pas l'un des trois ciblages hostiles est donc innocent.
	_verifier(not ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.SELF), "SELF est innocent")
	_verifier(not ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ALLY), "ALLY aussi")
	_verifier(
		not ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ALL_ALLY),
		"…et ALL_ALLY, qui vise tout le camp bienveillant"
	)
	_verifier(not ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ANY), "ANY aussi")
	_verifier(
		not ActionsDeCombat.le_ciblage_est_hostile(GameConstants.Target.ALL),
		"…et ALL : viser tout le monde n'est pas viser un ennemi"
	)

	_fin("Un pouvoir qui vise un ennemi est un coup — les trois ciblages hostiles, et rien d'autre")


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
## 3. LA CIBLE D'UNE CAPACITÉ DÉCIDE DE CE QUE LE COUP PREND
## ==============================================================================

## ⭐⭐⭐ RETOUR DE L'AUTEUR (16 déc. 2026, ses mots) : « je ne comprends pas pourquoi à chaque fois qu'il utilise
## thunder halbert il n'attaque qu'un seul personnage (alors que c'est une attaque qui cible le groupe) -> à voir
## peut-être parce que le programme décide « attaque de base/repli donc une seule cible » ? Pourtant pour le
## boomerang d'alys qui est une attaque de base (arme) elle fonctionne bien sur un groupe entier. »
##
## ⚠️⚠️ LE DÉFAUT QU'ON FERME : la salve d'un monstre (Scenes/Battle/combat.gd) rendait TOUJOURS une seule cible,
## quel que soit le pouvoir frappé. Un héros suivait la règle de son ARME, le plateau tactique lisait la `cible` du
## POUVOIR — et le monstre du combat classique ignorait les deux. Le même « Thunder halbert » (que le classeur range
## dans les pouvoirs de groupe) tombait donc sur un seul héros chez lui, et sur tout le monde ailleurs.
##
## ⚠️ L'ESSAI MONTE SES PROPRES CAPACITÉS : aucune valeur du catalogue n'est recopiée, seulement des `cible`.
func test_la_cible_de_la_capacite_decide_du_groupe() -> void:
	_debut("La cible de la capacité décide si le coup prend le groupe")

	var ordinaire := FicheItem.new()
	var multitarget := FicheItem.new()
	multitarget.attaque_le_groupe = true

	var sur_un := FicheCapacite.new()
	sur_un.cible = GameConstants.Target.ENEMY
	var sur_le_groupe := FicheCapacite.new()
	sur_le_groupe.cible = GameConstants.Target.ENEMY_GROUP
	var tous_les_ennemis := FicheCapacite.new()
	tous_les_ennemis.cible = GameConstants.Target.ALL_ENEMY

	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(ordinaire, sur_un), false,
		"Une capacité qui vise UN ennemi ne prend que lui, même avec une arme ordinaire"
	)
	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(ordinaire, sur_le_groupe), true,
		"Une capacité qui vise LE GROUPE prend tout le monde — c'est le cas de « Thunder halbert »"
	)
	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(ordinaire, tous_les_ennemis), true,
		"…et celle qui vise TOUS les ennemis aussi"
	)
	# ⭐ L'ARME GARDE SA RÈGLE (celle du boomerang d'Alys) : elle décide quand la capacité ne dit rien.
	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(multitarget, sur_un), true,
		"Une arme multitarget prend le groupe même sur une capacité à cible unique"
	)
	# ⚠️ Sans capacité du tout — une attaque d'arme nue — c'est l'arme seule qui parle, comme avant.
	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(ordinaire, null), false,
		"Sans capacité à lire, l'arme ordinaire ne prend qu'une cible"
	)
	_egal(
		ActionsDeCombat.le_coup_prend_le_groupe(multitarget, null), true,
		"…et la multitarget prend le groupe"
	)

	_fin("La cible de la capacité décide si le coup prend le groupe")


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

	# ⚠️⚠️ LA LISTE COMPTE DES ENTRÉES, PAS DES ÉTATS (17 déc. 2026) : `etats_actifs` écrit une entrée PAR EFFET,
	# donc un état à deux effets en ajoute deux d'un coup — et la posture de défense en a maintenant deux (la CA
	# ET les jets de sauvegarde, voir son .tres). L'ancien « + 1 » mesurait donc le nombre d'effets de l'état,
	# pas le fait qu'il soit posé, qui est la seule chose que ce test veut savoir.
	_verifier(
		heros.etats_actifs.size() > avant,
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


## ==============================================================================
## 7. LANCER UNE CAPACITÉ
## ==============================================================================

## Une capacité d'essai : elle ne coûte rien, et ses effets sont ceux qu'on lui donne. ⚠️ AUCUN FICHIER DU
## CATALOGUE N'EST OUVERT — l'auteur réorganise ses sorts comme il veut, cette suite ne bouge pas.
func _une_capacite(effets: Array[EffetCapacite]) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Le pouvoir de l'essai"
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.effets = effets
	return cap


## ⭐⭐⭐⭐⭐ UN EFFET QUI NE FAIT QUE POSER UN ÉTAT (5 janv. 2027) : c'est la forme qui a remplacé le champ
## `FicheCapacite.statut_inflige`, retiré depuis. Il se range dans `effets_hit`, exactement ce que l'ancien champ
## valait — un état qui ne tombe QUE si le coup touche (voir `FicheCapacite.get_effets_pour`).
func _un_effet_d_etat(identifiant: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.statuts_infliges = PackedStringArray([identifiant])
	return effet


## Un effet de dégâts sur les PV, sans sauvegarde : ce qui se vérifie alors ne dépend d'aucun jet de
## sauvegarde, seulement des dés — et c'est bien le GESTE qu'on éprouve, pas un résultat de jet.
func _un_effet_de_degats(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet


## ⭐⭐⭐ LA VÉRIFICATION QUI COMPTE : ce que le rapport annonce est ce qui est ARRIVÉ à la fiche. Un sort qui
## part laisse sa marque sur sa cible et rien sur son lanceur — poser les dégâts deux fois, les poser sur le
## lanceur, ou ne rien poser du tout, tombe ici.
func test_lancer_une_capacite_marque_sa_cible() -> void:
	_debut("Un sort lancé marque sa cible et laisse son lanceur intact")

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _un_combattant("Le mage", 20)
	var cible := _un_combattant("La victime", 40)
	var pv_lanceur_avant := lanceur.pv_actuels
	var pv_cible_avant := cible.pv_actuels
	var effet := _un_effet_de_degats("1d6")

	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, lanceur, _une_capacite([effet] as Array[EffetCapacite]), [cible]
	)

	_verifier(rapport["valide"], "Le sort est parti (coût gratuit, aucune résistance déclarée)")
	_egal(str(rapport["raison"]), "", "…et il n'a rien à se reprocher")
	_egal(int(rapport["niveau_slot"]), 0, "Un pouvoir gratuit ne dépense aucun emplacement")
	_egal((rapport["par_cible"] as Array).size(), 1, "La cible désignée est la seule prise")
	_verifier(cible.pv_actuels < pv_cible_avant, "La cible a bien encaissé le sort")
	_egal(lanceur.pv_actuels, pv_lanceur_avant, "Le lanceur, lui, n'a rien subi")

	var phrases: Array = rapport["phrases"]
	_verifier(not phrases.is_empty(), "Le sort a dit ce qu'il a fait (l'écran écrira ces phrases telles quelles)")
	_verifier(
		str(phrases[0]).contains(cible.nom),
		"…et sa phrase nomme la victime : « %s »" % str(phrases[0])
	)

	_fin("Un sort lancé marque sa cible et laisse son lanceur intact")


## ⭐⭐⭐ LE CONTRAT DU PATRON, LES DEUX FACES (18 déc. 2026 — question de l'auteur : « Et si on veut créer un sort
## vraiment spécifique qui n'est pas codable avec les fonctions génériques d'effet qu'on a actuellement ? Impossible
## de passer par un système de patron ? […] "vrai" on a terminé l'exécution du sort/capacité et on arrête là ;
## "faux" le spécifique s'est exécuté et en plus on exécute le générique s'il y en a »).
##
## ⚠️⚠️ CE QUE CET ESSAI PREND DE FRONT : la capacité d'essai PORTE UN PATRON **ET** UN EFFET DE DÉGÂTS. Face « vrai »,
## la cible ne doit RIEN perdre — l'effet générique n'a pas suivi ; face « faux », elle doit encaisser — le générique
## a joué seul. Un crochet qui se contenterait de laisser passer le patron, ou un patron qui rendrait vrai sans rien
## faire, tombent tous les deux ici (et pas dans l'essai voisin, qui n'a aucun patron à éprouver).
##
## ⚠️ LA CAPACITÉ EST MONTÉE ICI, ET LE PATRON EST CELUI DU MOTEUR : l'auteur réorganise son catalogue quand il veut,
## et ce contrat doit tenir sans qu'aucune de ses fiches n'existe.
func test_le_patron_decide_si_le_generique_suit() -> void:
	_debut("Un patron qui rend vrai arrête tout ; un patron inconnu laisse jouer le générique")

	var regles: ReglesCombat = GameState.get_regles()

	# ① FACE « VRAI » : le patron existe, il rend VRAI, et l'effet de dégâts de la MÊME capacité ne s'applique pas.
	var lanceur := _un_combattant("La voleuse", 20)
	var adversaire := _un_combattant("Le guetteur", 40)
	var pv_avant := adversaire.pv_actuels
	var scriptee := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	scriptee.nom = "La cachette de l'essai"
	scriptee.patron = PatronsDeCapacite.PATRON_CACHETTE

	var fait := ActionsDeCombat.lancer_une_capacite(regles, lanceur, scriptee, [adversaire])

	_verifier(fait["valide"], "La capacité scriptée est allée jusqu'au bout")
	_egal(
		adversaire.pv_actuels, pv_avant,
		"…et son effet générique n'a PAS suivi : le patron a tout fait, la couche s'est arrêtée"
	)
	_verifier(
		fait.has("cachette_reussie"),
		"…c'est le patron qui a parlé : il écrit dans le MÊME rapport que le générique"
	)
	_verifier(
		not (fait["phrases"] as Array).is_empty(),
		"…et il dit ce qu'il a fait, plutôt que de laisser le joueur devant un clic muet"
	)

	# ② FACE « FAUX » : le même montage avec un patron que le moteur n'écrit pas, donc le générique joue SEUL —
	#    exactement comme avant que cette porte existe.
	var victime := _un_combattant("La victime", 40)
	var pv_victime_avant := victime.pv_actuels
	var inconnue := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	inconnue.nom = "La capacité de l'essai"
	inconnue.patron = "patron_que_le_moteur_n_ecrit_pas"

	var ordinaire := ActionsDeCombat.lancer_une_capacite(regles, lanceur, inconnue, [victime])

	_verifier(ordinaire["valide"], "Avec un patron inconnu, la capacité part quand même")
	_verifier(victime.pv_actuels < pv_victime_avant, "…et le générique s'applique : la victime encaisse")
	_verifier(not ordinaire.has("cachette_reussie"), "…sans que le patron s'en mêle, et sans que rien ne se taise")

	_fin("Un patron qui rend vrai arrête tout ; un patron inconnu laisse jouer le générique")


## ⭐⭐ UNE CIBLE DÉJÀ MORTE N'EST PAS PRISE : c'est la règle de tous les pouvoirs du jeu, et elle se vérifie
## en mettant DEUX cibles devant le même sort — sans quoi le test passerait aussi bien si le sort ne faisait
## rien du tout.
func test_un_sort_ne_prend_pas_une_cible_morte() -> void:
	_debut("Un sort prend le vivant et laisse le mort tranquille")

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _un_combattant("Le mage", 20)
	var mort := _un_combattant("Le tombé", 10)
	var vivant := _un_combattant("Le debout", 30)
	mort.pv_actuels = 0
	var pv_du_mort_avant := mort.pv_actuels

	var rapport := ActionsDeCombat.lancer_une_capacite(
		regles, lanceur, _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite]), [mort, vivant]
	)

	_verifier(rapport["valide"], "Le sort part quand même : c'est son CIBLAGE qui écarte le mort")
	_egal((rapport["par_cible"] as Array).size(), 1, "Une seule cible est réellement prise")
	_egal(
		((rapport["par_cible"] as Array)[0] as Dictionary)["cible"], vivant,
		"…et c'est le vivant, pas le mort"
	)
	_egal(mort.pv_actuels, pv_du_mort_avant, "Le mort n'a pas bougé d'un point de vie")
	_verifier(vivant.pv_actuels < 30, "Le vivant, lui, a bien encaissé")

## ⭐⭐⭐ UN POUVOIR QUI DÉCLARE VISER LES MORTS LE RELÈVE VRAIMENT (17 déc. 2026 — retour de l'auteur : « j'ai
## toujours un problème avec les sorts qui peuvent viser les morts ils ne font rien ! »).
##
## ⚠️⚠️ LE CIBLAGE ÉTAIT BON, ET C'EST PLUS BAS QUE TOUT SE PERDAIT : cette couche écartait tout mort AVANT de
## résoudre quoi que ce soit, si bien que les six pouvoirs du classeur qui portent « affecte les morts » (Rever,
## MoonDew, Regen, SolDew, MedicPower, RepairKit) partaient, touchaient la bonne cible, et laissaient la fiche à
## zéro. L'essai voisin (`test_un_sort_ne_prend_pas_une_cible_morte`) garde l'autre face : ce qui ne le déclare
## pas ne touche pas un corps — les deux vont ensemble, et sans lui celui-ci passerait aussi bien si TOUT mort se
## relevait d'un sort quelconque.
##
## ⚠️ LA CAPACITÉ EST MONTÉE ICI, à la main : c'est le MÉCANISME qu'on éprouve (le drapeau `cible_les_morts` de la
## fiche), jamais un pouvoir du catalogue de l'auteur — il réorganise ses sorts quand il veut.
func test_un_pouvoir_qui_vise_les_morts_releve_le_cadavre() -> void:
	_debut("Un pouvoir qui déclare viser les morts relève le cadavre")

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _un_combattant("Le soigneur", 20)
	var tombe := _un_combattant("Le tombé", 30)
	tombe.pv_actuels = 0

	var soin := EffetCapacite.new()
	soin.type = GameConstants.Effect.HEAL
	soin.cible_stat = GameConstants.EffectTarget.HP
	soin.formule = "12"

	# ① CE QUI DÉCLARE LE VISER LE RELÈVE : le cadavre reçoit l'effet, ses PV remontent, et la fiche n'est plus
	#    morte — c'est `rendre_pv` qui constate le retour à la vie (voir FicheEntite.revenir_si_releve).
	var releveur := _une_capacite([soin] as Array[EffetCapacite])
	releveur.nom = "Le réveil de l'essai"
	releveur.cible_les_morts = true
	_verifier(
		LancementsDeCamp.peut_viser_un_mort(releveur),
		"L'essai a bien un pouvoir qui déclare viser les morts (sinon il ne prouve rien)"
	)

	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, releveur, [tombe])
	_verifier(rapport["valide"], "Le pouvoir est parti")
	_egal((rapport["par_cible"] as Array).size(), 1, "Le cadavre est réellement pris pour cible")
	_verifier(tombe.pv_actuels > 0, "…et il a récupéré des points de vie (obtenu : %d)" % tombe.pv_actuels)
	_verifier(tombe.est_vivant(), "Le tombé est donc revenu à la vie")
	_verifier(not tombe.a_le_statut("dead"), "…et il ne porte plus sa mort")

	# ② SANS LE DRAPEAU, LE MÊME POUVOIR NE LE TOUCHE PAS : la cible retombe à terre, et rien ne bouge.
	tombe.pv_actuels = 0
	tombe.appliquer_statut("dead")
	var ordinaire := _une_capacite([soin] as Array[EffetCapacite])
	ordinaire.nom = "Le même, sans le drapeau"
	_verifier(
		not LancementsDeCamp.peut_viser_un_mort(ordinaire),
		"Le second pouvoir, lui, ne déclare rien"
	)
	var refus := ActionsDeCombat.lancer_une_capacite(regles, lanceur, ordinaire, [tombe])
	_egal((refus["par_cible"] as Array).size(), 0, "Sans le drapeau, le corps n'est pas pris")
	_egal(tombe.pv_actuels, 0, "…et il n'a pas gagné un seul point de vie")

	_fin("Un pouvoir qui déclare viser les morts relève le cadavre")


## ⭐⭐⭐ DEUX GARDES SE SUCCÈDENT AU DÉPART D'UN SORT, ET ELLES NE DÉFENDENT PAS LA MÊME CHOSE :
##   1. l'EMPLACEMENT — un sort de niveau N dans une réserve qui n'en a plus, ou une fiche sans table
##      d'emplacements du tout ;
##   2. le COÛT lui-même — la réserve de mana, les composantes — que `payer_cout` est SEUL à juger.
## ⚠️⚠️ CE TEST A D'ABORD CRU ÉPROUVER LA SECONDE en n'éveillant que la première : la mutation qui supprimait
## l'appel à `payer_cout` le laissait au vert. C'est exactement ce que la discipline des mutations sert à
## voir — d'où les deux essais ci-dessous, chacun sur SA garde.
func test_un_emplacement_introuvable_arrete_le_sort() -> void:
	_debut("Un sort à emplacement ne part pas quand aucun emplacement ne peut le prendre")

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _un_combattant("Le mage sans table d'emplacements", 20)
	var cible := _un_combattant("La victime", 40)
	var cap := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	# ⚠️ Un EMPLACEMENT DE SORT (le classeur du d20) sur une fiche sans classe ni table d'emplacements : le
	# niveau à dépenser est introuvable, et c'est cette garde-là qu'on vérifie ici.
	cap.cost = GameConstants.AbilityCost.SLOT
	cap.niveau_slot = 1

	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [cible])

	_egal(rapport["valide"], false, "Le sort n'est pas parti")
	_verifier(
		str(rapport["raison"]).contains("emplacement"),
		"…et la raison dit que l'emplacement manque : « %s »" % str(rapport["raison"])
	)
	_egal(cible.pv_actuels, 40, "La cible est intacte")
	_egal((rapport["phrases"] as Array).size(), 0, "Et rien n'a été raconté")

	_fin("Un sort à emplacement ne part pas quand aucun emplacement ne peut le prendre")


## ⭐⭐⭐ LA GARDE DU COÛT, ELLE : une réserve de mana à sec. C'est `payer_cout` qui tranche, et ce test est le
## seul à l'atteindre — le précédent s'arrête un cran plus haut. Un sort refusé qui frapperait quand même
## serait un sort gratuit.
func test_un_cout_impayable_arrete_le_sort() -> void:
	_debut("Un sort dont la réserve ne peut pas payer le coût ne fait rien du tout")

	var regles: ReglesCombat = GameState.get_regles()
	var lanceur := _un_combattant("Le mage à sec", 20)
	var cible := _un_combattant("La victime", 40)
	var cap := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	# ⚠️ Il coûte du MANA, et il n'y en a pas : `peut_lancer` refuse, donc `payer_cout` rend faux et rien ne
	# part. La cible doit rester intacte — c'est tout l'enjeu de cette garde.
	cap.cost = GameConstants.AbilityCost.MP
	cap.cout_mana = 10
	lanceur.mp_actuels = 0

	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [cible])

	_egal(rapport["valide"], false, "Le sort n'est pas parti")
	_egal(cible.pv_actuels, 40, "La cible est intacte")
	_egal(lanceur.mp_actuels, 0, "…et la réserve n'est pas passée en négatif")
	_egal((rapport["phrases"] as Array).size(), 0, "Et rien n'a été raconté")

	_fin("Un sort dont la réserve ne peut pas payer le coût ne fait rien du tout")


## ⭐⭐⭐ LE CLASSEUR d100 PASSE PAR LA MÊME VOIE QUE LE d20 DEPUIS LE 16 déc. 2026. Demande de l'auteur : « je ne
## parviens pas à lancer des pouvoirs en d100, ça bloque […] il faut laisser la possibilité même si ça n'existe pas
## dans le classeur à la base, ce moteur le permet ».
##
## ⚠️⚠️ LA PREMIÈRE FACE EST CELLE QUI COMPTE POUR LUI : un pouvoir qu'on ÉCRIT À LA MAIN — avec ses propres effets
## — se lance désormais en d100, et ses effets partent. C'était le vrai défaut : le refus d'origine était GLOBAL,
## donc il fermait aussi ces pouvoirs-là, et le plateau tactique n'avait AUCUNE voie d100.
##
## ⚠️⚠️ CET ESSAI REMPLACE CELUI QUI DISAIT LA LIMITE (« le classeur d100 est refusé franchement »), ET IL A ÉTÉ VU
## ROUGE AVANT D'ÊTRE CRU : l'ancien tombait sur « Le d100 est refusé, franchement (attendu : false, obtenu :
## true) », sur « la raison le nomme », et sur « La cible n'a rien subi (attendu : 40, obtenu : 36) » — trois
## vérifications, dont la dernière prouvait déjà que les effets du pouvoir partaient bel et bien.
##
## ⚠️ LA SECONDE FACE EST UN GARDE-FOU : le d20 doit continuer exactement comme avant. Sans elle, on pourrait
## « ouvrir le d100 » en cassant le d20 sans le voir.
func test_le_classeur_d100_passe_par_la_meme_voie_que_le_d20() -> void:
	_debut("Le classeur d100 n'est plus refusé : ses effets partent, comme ceux du d20")

	var lanceur := _un_combattant("Le lanceur", 20)
	var cible := _un_combattant("La victime", 40)
	var ecrit_a_la_main := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])

	# FACE 1 — LE d100, celui qui était refusé.
	var regles_d100: ReglesCombat = ReglesD100.new()
	# ⚠️⚠️ LA RÈGLE DE L'AUTEUR, APPLIQUÉE : un pouvoir ÉCRIT À LA MAIN fait ce qu'il a été défini pour faire, et
	# rien d'autre. Sans colonnes de classeur, il n'emprunte donc AUCUNE branche du classeur — ses effets SONT son
	# travail. (Avant cette garde, il était traité en COUP NORMAL et frappait avec une formule que personne n'avait
	# écrite : mesuré, `ParametresD100.normaux()` porte une valeur.)
	_egal(
		regles_d100.genre_de_pouvoir(lanceur, ecrit_a_la_main, cible, false),
		GameConstants.GenreDePouvoir.AUCUN,
		"Un pouvoir sans colonnes de classeur ne vit QUE de ses effets"
	)
	var rapport := ActionsDeCombat.lancer_une_capacite(regles_d100, lanceur, ecrit_a_la_main, [cible])
	_egal(rapport["valide"], true, "Il part, là où il était refusé")
	_egal(str(rapport["raison"]), "", "…et sans raison de refus")
	_verifier(
		cible.pv_actuels < 40,
		"…et ce sont bien SES EFFETS qui s'appliquent (les PV sont passés de 40 à %d)" % cible.pv_actuels
	)

	# FACE 1bis — LE GARDE-FOU DE CETTE GARDE, ET IL EST ÉNORME : une ATTAQUE DE BASE ne déclare aucun paramètre
	# elle non plus — MESURÉ, 722 monstres sur 895 sont dans ce cas — et elle doit continuer de frapper par le
	# classeur. Sans cette face, on pourrait « libérer » les pouvoirs écrits à la main en désarmant tous les monstres
	# du jeu sans le voir.
	var une_attaque_de_base := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	une_attaque_de_base.basic_attack = true
	_egal(
		regles_d100.genre_de_pouvoir(lanceur, une_attaque_de_base, cible, false),
		GameConstants.GenreDePouvoir.COUP_HOSTILE,
		"…tandis qu'une ATTAQUE DE BASE, qui n'en déclare pas plus, frappe toujours par le classeur"
	)

	# FACE 2 — LE d20, qui ne doit pas bouger d'un pouce.
	var cible_du_d20 := _un_combattant("La victime du d20", 40)
	var regles_d20: ReglesCombat = ReglesD20.new()
	var rapport_d20 := ActionsDeCombat.lancer_une_capacite(
		regles_d20, _un_combattant("Le lanceur du d20", 20), ecrit_a_la_main, [cible_du_d20]
	)
	_egal(rapport_d20["valide"], true, "Le d20 lance toujours ses capacités")
	_verifier(
		cible_du_d20.pv_actuels < 40,
		"…et ses effets passent comme avant (les PV sont passés de 40 à %d)" % cible_du_d20.pv_actuels
	)

	_fin("Le classeur d100 n'est plus refusé : ses effets partent, comme ceux du d20")


## ==============================================================================
## 8. CE QUE LE CIBLAGE D'UNE CAPACITÉ DÉSIGNE
## ==============================================================================

## ⭐⭐⭐ « TOUT LE CAMP » OU « UNE SEULE CRÉATURE » : c'est la distinction qui manquait au plateau, et elle se
## vérifie DANS LES DEUX SENS — les quatre ciblages de masse, et les quatre autres. Un test qui n'éprouverait
## que les premiers passerait aussi bien si la fonction disait toujours vrai.
func test_les_ciblages_de_masse_sont_reconnus() -> void:
	_debut("Le ciblage de masse se distingue du ciblage d'une seule créature")

	for cible in [
		GameConstants.Target.ALL,
		GameConstants.Target.ALL_ALLY,
		GameConstants.Target.ALL_ENEMY,
		GameConstants.Target.ENEMY_GROUP,
	]:
		_verifier(
			ActionsDeCombat.la_cible_prend_tout_le_camp(cible),
			"Le ciblage %d prend TOUT le camp qu'il désigne : c'est la règle de l'écran d'origine" % int(cible)
		)

	for cible in [
		GameConstants.Target.SELF,
		GameConstants.Target.ENEMY,
		GameConstants.Target.ALLY,
		GameConstants.Target.ANY,
	]:
		_verifier(
			not ActionsDeCombat.la_cible_prend_tout_le_camp(cible),
			"Le ciblage %d ne désigne QU'UNE créature : c'est l'écran qui la choisit" % int(cible)
		)

	_fin("Le ciblage de masse se distingue du ciblage d'une seule créature")


## ⭐⭐⭐ UN ÉTAT NE SE POSE PAS SUR UN COUP RATÉ (16 déc. 2026). L'auteur a vu Rune s'endormir sur une possession de
## Lashiec, statistiquement impossible à son niveau — et pour cause : la couche posait l'état sans jamais regarder si
## le coup avait TOUCHÉ. ⚠️⚠️ Toucher est la porte de l'état comme il est celle des dégâts ; sans elle, le jeu
## récompense le hasard à l'envers — un coup manqué qui endort quand même.
##
## ⚠️ LE RATÉ EST ICI CERTAIN, ET CE N'EST PAS UN DÉ : la cible est TOTALEMENT DISSIMULÉE, et la dissimulation fait
## perdre le coup AVANT tout jet (voir ReglesCombat.dissimule — à 100 %, elle ne peut pas échouer). L'essai ne parie
## donc sur rien, et la vérification reste juste le jour où la formule change.
func test_un_etat_ne_se_pose_pas_sur_un_coup_rate() -> void:
	_debut("Un état ne se pose pas quand le coup rate")

	# ⚠️ LE CLASSEUR d100 EST DEMANDÉ EXPLICITEMENT, comme dans l'essai voisin : c'est LUI qui juge la dissimulation
	# avant le dé (voir ReglesD100.resoudre_capacite), et `GameState.get_regles()` dépend de la partie en cours.
	var regles: ReglesCombat = ReglesD100.new()
	# ⚠️ L'ÉTAT SE CHERCHE PAR SA PROPRIÉTÉ — le catalogue dit lesquels bloquent l'action — jamais par un nom écrit
	# ici : « sleep » ou « paralysis » seraient deux mots à recopier, que l'auteur peut renommer demain.
	var bloquants := Statuts.get_bloquants()
	_verifier(not bloquants.is_empty(), "Le catalogue a au moins un état qui bloque l'action")
	if bloquants.is_empty():
		_fin("Un état ne se pose pas quand le coup rate")
		return
	var statut: Statut = bloquants[0]

	var lanceur := _un_combattant("Le lanceur", 20)
	var cible := _un_combattant("L'intouchable", 40)
	# ⭐ 100 % de dissimulation : le coup est perdu avant le dé, donc le raté est certain.
	cible.dissimulation = 100

	var cap := _une_capacite([_un_effet_de_degats("1d6")] as Array[EffetCapacite])
	# ⚠️ UNE ATTAQUE DE BASE, parce que c'est ce qui fait passer le coup par le CLASSEUR : un pouvoir écrit à la main
	# sans colonnes ne vit que de ses effets et ne tire aucun dé de touche (voir le test des effets écrits à la main
	# plus haut) — il n'y aurait donc aucun raté à observer, et l'essai ne prouverait rien.
	cap.basic_attack = true
	# ⭐⭐⭐ L'ÉTAT VIT DANS UN EFFET DE `effets_hit` (5 janv. 2027) : c'est LUI qui doit se taire quand le coup
	# rate, et c'est la seule forme qui reste depuis le retrait du champ d'état de la fiche.
	cap.effets_hit.append(_un_effet_d_etat(statut.id))

	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [cible])

	_egal(rapport["valide"], true, "Le pouvoir part : ce n'est pas lui qui est refusé, c'est le coup qui rate")
	_egal((rapport["par_cible"] as Array).size(), 1, "Une cible, un bilan")
	if (rapport["par_cible"] as Array).is_empty():
		_fin("Un état ne se pose pas quand le coup rate")
		return
	var detail: Dictionary = (rapport["par_cible"] as Array)[0]
	var resultat: ResultatAttaque = detail["resultat"]
	_verifier(resultat != null, "L'essai a bien un coup à regarder (sinon il ne prouve rien)")
	if resultat != null:
		_egal(resultat.issue, ResultatAttaque.Issue.RATE, "Le coup est raté")
		_verifier(resultat.dissimule, "…parce que la cible est dissimulée, et non sur un mauvais dé")
	# ⚠️ ON NE DIT RIEN DES DÉGÂTS ICI : ce pouvoir d'essai porte À LA FOIS l'attaque du classeur (qui rate) et un
	# effet écrit à la main (qui, lui, s'applique toujours — c'est le contrat des pouvoirs écrits à la main, et ce
	# mélange n'existe pas dans les données de l'auteur). Le sujet de cet essai est L'ÉTAT, pas les dégâts.
	_verifier(
		not cible.est_incapable_d_agir(),
		"…et l'état ne s'est PAS posé : un coup raté n'endort personne"
	)
	_verifier(
		not cible.get_statuts_actifs().has(statut.id),
		"…et sa fiche le confirme : elle ne porte pas « %s »" % statut.nom
	)

	_fin("Un état ne se pose pas quand le coup rate")


## ⭐⭐⭐⭐⭐ UN EFFET SECONDAIRE NE SE DÉCLENCHE PAS SUR UN COUP RATÉ (5 janv. 2027).
##
## Demande de l'auteur, en d100 : « un effet secondaire sur un pouvoir n'a pas de raison de se déclencher si
## l'attaque principale du pouvoir ne touche pas ».
##
## ⚠️⚠️ C'EST AUSSI CE QUE FAIT LE CLASSEUR, ET IL LE DIT DEUX FOIS : son `ApplyEffect(..., Success, eff, secondary)`
## sort par « If Success = False Then Exit Sub » (Docs/VBA/SpecificFunctions.bas:383) — le second effet est appliqué
## DANS cette fonction —, et l'annonce de cet effet est gardée par le même verdict (« If Success And eff Then … is
## affected by … », Docs/VBA/GameScripts.bas:621).
##
## ⚠️⚠️ DEUX CHOSES SE DÉCLENCHAIENT SANS LE COUP, ET LES DEUX SONT ÉPROUVÉES ICI : le JET lui-même (son verdict
## descendait au rapport, donc s'ANNONÇAIT au journal sous une attaque manquée) et l'ÉTAT secondaire, qui n'était
## gardé que par son propre jet. ⭐ Le raté est CERTAIN — cible totalement dissimulée, le coup est perdu avant le dé
## (voir ReglesD100.resoudre_capacite) —, comme dans l'essai voisin : l'essai ne parie donc sur rien.
##
## ⚠️ ET LE TÉMOIN COMPTE : le même pouvoir, sur une cible qui se montre, doit garder son second jet. Sans lui, un
## pouvoir devenu MUET passerait l'essai aussi bien.
func test_un_effet_secondaire_ne_part_pas_si_le_coup_rate() -> void:
	_debut("Un effet secondaire ne se déclenche pas quand l'attaque principale rate")

	var regles: ReglesCombat = ReglesD100.new()
	# ⚠️ L'ÉTAT SE LIT DANS LA PORTE DU CATALOGUE (`Statuts.id_de_l_effet_du_classeur`), jamais recopié ici : c'est
	# elle que le moteur interroge, et un état renommé suit tout seul.
	var effet_secondaire: GameConstants.EffetDuClasseur = GameConstants.EffetDuClasseur.POISON
	var etat := Statuts.id_de_l_effet_du_classeur(effet_secondaire)
	_verifier(not etat.is_empty(), "Le catalogue sait quel état pose un « Poison » du classeur")
	if etat.is_empty():
		_fin("Un effet secondaire ne se déclenche pas quand l'attaque principale rate")
		return

	# --- 1. LE COUP RATE : la cible est INTROUVABLE, donc le coup est perdu avant le dé -----------------------
	var lanceur := _un_combattant("Le lanceur", 20)
	var introuvable := _un_combattant("L'introuvable", 60)
	introuvable.dissimulation = 100

	var cap := _une_capacite([_un_effet_de_degats("5")] as Array[EffetCapacite])
	# ⚠️ UNE ATTAQUE DE BASE : c'est ce qui fait passer le coup par le CLASSEUR, donc par son jet de touche ET son
	# second jet (voir l'essai voisin) — un pouvoir sans colonnes ne tirerait rien du tout.
	cap.basic_attack = true
	# ⭐ LES COLONNES DU CLASSEUR SONT AJOUTÉES À LA CAPACITÉ D'ESSAI (et non prises à `_un_pouvoir_du_classeur`, qui
	# ne porte ni coût ni ciblage : il sert au chemin direct `frapper_par_le_classeur`, pas à un lancement).
	# ⚠️ Ses seuils restent ceux par défaut : le coup PEUT rater ou toucher, ce qui est ce qu'il faut au témoin.
	cap.parametres_d100 = ParametresD100.new()
	cap.parametres_d100.secondaire = true
	cap.parametres_d100.type_effet_secondaire = effet_secondaire

	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [introuvable])
	_egal((rapport["par_cible"] as Array).size(), 1, "Une cible, un bilan")
	if (rapport["par_cible"] as Array).is_empty():
		_fin("Un effet secondaire ne se déclenche pas quand l'attaque principale rate")
		return
	var detail: Dictionary = (rapport["par_cible"] as Array)[0]
	_egal(bool(detail.get("touche", true)), false, "L'attaque principale RATE (la cible est dissimulée)")
	_egal(
		bool(detail.get("secondaire_reussi", true)), false,
		"…et son effet secondaire est donc refusé, comme le classeur le fait"
	)
	_verifier(
		not detail.has("effet_secondaire"),
		"…et le second jet n'est PLUS rapporté : le journal n'a rien à annoncer sous une attaque manquée"
	)
	_verifier(
		not introuvable.get_statuts_actifs().has(etat),
		"…et la cible ne porte pas « %s » : le second effet ne s'est pas déclenché" % Statuts.get_nom(etat)
	)

	# --- 2. LE TÉMOIN : le même pouvoir, sur une cible qui se montre ------------------------------------------
	# ⚠️ Ici le dé est un VRAI dé, le coup peut donc toucher ou rater : on n'affirme que ce qui est vrai dans les
	# deux cas, et c'est exactement la règle éprouvée — le second jet est rapporté SI ET SEULEMENT SI le coup a
	# touché.
	var visible := _un_combattant("Le visible", 60)
	var rapport_visible := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [visible])
	_egal((rapport_visible["par_cible"] as Array).size(), 1, "Une cible, un bilan, ici aussi")
	if (rapport_visible["par_cible"] as Array).is_empty():
		_fin("Un effet secondaire ne se déclenche pas quand l'attaque principale rate")
		return
	var detail_visible: Dictionary = (rapport_visible["par_cible"] as Array)[0]
	var a_touche := bool(detail_visible.get("touche", false))
	if a_touche:
		_verifier(
			detail_visible.has("effet_secondaire"),
			"Le coup qui TOUCHE garde son second jet : c'est lui que le journal annonce"
		)
	else:
		_verifier(
			not detail_visible.has("effet_secondaire"),
			"Le coup qui rate, ici aussi, n'annonce rien"
		)
		_verifier(
			not bool(detail_visible.get("secondaire_reussi", false)),
			"…et il ne laisse jamais un effet secondaire réussi derrière lui"
		)
	_verifier(
		a_touche or not bool(detail_visible.get("secondaire_reussi", false)),
		"Le verdict du secondaire n'est vrai que sous une attaque qui a touché"
	)

	_fin("Un effet secondaire ne se déclenche pas quand l'attaque principale rate")


## ⭐⭐⭐ Bug signalé par l'auteur (30 déc. 2026) : « mon mage a lancé un Fire Bolt, il a raté son coup mais il a
## quand même infligé des dégâts. »
##
## Un SORT D'ATTAQUE du d20 (`is_spell_attack`, dont l'attaque de base d'un mage) range ses dégâts dans ses effets
## DE BASE (`effets`), et le jet de touche décide s'ils s'appliquent — comme pour un pouvoir du classeur. Un raté
## ne laisse que ses effets de raté (`effets_miss`). La porte ne valait que pour le d100 : les dégâts de base d'un
## sort d'attaque partaient même sur un coup raté.
##
## ⚠️ LE RATÉ EST CERTAIN (cible totalement dissimulée : le coup est perdu avant le dé, voir
## `ReglesD20.resoudre_attaque_contre`) ; le TÉMOIN (une cible qui se montre) vérifie la COHÉRENCE — PV baissés
## quand le verdict dit « touché », intacts quand il dit « raté ». Aucun pari sur un résultat de dé.
func test_un_sort_d_attaque_rate_n_inflige_pas_ses_degats() -> void:
	_debut("Un sort d'attaque qui rate n'inflige pas ses dégâts")
	var regles: ReglesCombat = ReglesD20.new()
	var lanceur := _un_combattant("Le mage", 20)
	var degats_fixes := 5
	var cap := _une_capacite([_un_effet_de_degats(str(degats_fixes))] as Array[EffetCapacite])
	cap.is_spell_attack = true

	# --- 1. LE RATÉ : la cible est dissimulée à 100 %, le coup est perdu avant le dé.
	var cachee := _un_combattant("La cachée", 40)
	cachee.dissimulation = 100
	var pv_avant := cachee.pv_actuels
	var rapport := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [cachee])
	_egal((rapport["par_cible"] as Array).size(), 1, "Une cible, un bilan")
	if (rapport["par_cible"] as Array).is_empty():
		_fin("Un sort d'attaque qui rate n'inflige pas ses dégâts")
		return
	var detail: Dictionary = (rapport["par_cible"] as Array)[0]
	_egal(bool(detail.get("touche", true)), false, "Le sort d'attaque RATE")
	_egal(
		cachee.pv_actuels, pv_avant,
		"…et la cible ne perd AUCUN point de vie (les dégâts de base ne partent pas)"
	)

	# --- 2. LES EFFETS DE RATÉ, EUX, PARTENT : c'est leur place.
	cap.effets_miss.append(_un_effet_de_degats("1"))
	var cachee_deux := _un_combattant("La cachée 2", 40)
	cachee_deux.dissimulation = 100
	var rapport_rate := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [cachee_deux])
	if not (rapport_rate["par_cible"] as Array).is_empty():
		var detail_rate: Dictionary = (rapport_rate["par_cible"] as Array)[0]
		_egal(bool(detail_rate.get("touche", true)), false, "Le sort rate encore")
		_egal(cachee_deux.pv_actuels, 39, "…et SEUL l'effet de raté s'applique (1 dégât)")
	cap.effets_miss.clear()

	# --- 3. LE TÉMOIN : une cible qui se montre, sur plusieurs jets — le verdict et les PV disent la même chose.
	var temoin := _un_combattant("Le témoin", 60)
	temoin.classe_armure = -100
	var vu_toucher := false
	var vu_rater := false
	for i in 40:
		temoin.pv_actuels = temoin.pv_max
		var avant := temoin.pv_actuels
		var r := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap, [temoin])
		if (r["par_cible"] as Array).is_empty():
			continue
		var d: Dictionary = (r["par_cible"] as Array)[0]
		if bool(d.get("touche", false)):
			vu_toucher = true
			_egal(
				temoin.pv_actuels, avant - degats_fixes,
				"Quand le sort touche, la cible perd les dégâts de base"
			)
		else:
			vu_rater = true
			_egal(temoin.pv_actuels, avant, "Quand le sort rate, la cible reste intacte")
	_verifier(vu_toucher or vu_rater, "Le témoin a bien produit au moins un coup")
	_verifier(
		vu_toucher,
		"Avec une cible découverte et une CA très basse, le sort finit par toucher (témoin pris)"
	)

	_fin("Un sort d'attaque qui rate n'inflige pas ses dégâts")


## ⭐⭐⭐ CE QUE VAUT LE CHIFFRE DU CLASSEUR, ET OÙ IL VA — la leçon du 16 déc. 2026.
##
## Le classeur met dans SES MÊMES COLONNES de dégâts ce qu'il faut FAIRE du nombre : ses colonnes
## « Type » et « Target » en décident (« Damage » sur les PV le RETIRE, « Boost » sur les PV le REND,
## voir ParametresD100.type_effet). C'est ainsi que Regen rend ses 9999 PV — et le moteur les
## RETIRAIT : au blessé il retirait ce qu'il venait lui rendre, et sur un cadavre « ça n'a rien fait »
## (l'auteur).
##
## ⚠️⚠️ LES DEUX POUVOIRS SONT MONTÉS ICI, À LA MAIN, ET NE DIFFÈRENT QUE PAR CETTE COLONNE : même
## valeur, même masque, même cible. Aucun fichier du catalogue n'est ouvert (l'auteur règle son
## équilibrage quand il veut), et le hasard est neutralisé — le masque P_ALWAYS empêche le raté, la
## variance est nulle — pour que les nombres vérifiés soient ceux de la RÈGLE, pas ceux d'un dé.
func test_le_chiffre_du_classeur_va_du_bon_cote() -> void:
	_debut("Le chiffre du classeur va du bon côté : un soin REND des PV, une attaque les retire")
	var regles := ReglesD100.new()
	var lanceur := _un_combattant("Raja", 100)

	var blesse := _un_combattant("Chaz", 100)
	blesse.pv_actuels = 30
	var soin := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	var rapport := ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, soin, blesse)
	_egal(blesse.pv_actuels, 80, "Un pouvoir « Boost » sur les PV REND sa valeur (30 + 50)")
	_egal(rapport["soins"], 50, "…et le rapport le dit en soins")
	_egal(rapport["degats"], 0, "…sans un seul point de dégâts")

	var victime := _un_combattant("Gobelin", 100)
	var coup := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, "50")
	rapport = ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, coup, victime)
	_egal(victime.pv_actuels, 50, "Un pouvoir « Damage » sur les PV RETIRE sa valeur (100 - 50)")
	_egal(rapport["degats"], 50, "…et le rapport le dit en dégâts")
	_egal(rapport["soins"], 0, "…et ne rend rien")

	_fin("Le chiffre du classeur va du bon côté : un soin REND des PV, une attaque les retire")


## ⭐⭐⭐ LE POUVOIR QUI RELÈVE (le masque P_DEAD du classeur) — Regen encore, et c'est sa raison
## d'être : sa ligne du classeur dit « Ressurect and cure all status ». Il ne se contente donc pas de
## soigner un vivant, il RAMÈNE un mort : les PV repassent au-dessus de zéro, et c'est `rendre_pv`
## qui s'en charge (voir FicheEntite.revenir_si_releve).
##
## ⚠️ LA CONTRE-ÉPREUVE EST DANS LE MÊME ESSAI : le MÊME pouvoir sans ce masque est refusé sur un
## cadavre — le moteur annule l'action (`valide = false`), comme le VBA l'écrit en toutes lettres
## (« If Not P_DEAD And hp <= 0 Then att = -1 »). Sans elle, « il relève » ne prouverait rien.
func test_un_pouvoir_qui_releve_ramene_un_mort() -> void:
	_debut("Un pouvoir marqué P_DEAD ramène un mort, un autre est refusé sur un cadavre")
	var regles := ReglesD100.new()
	var lanceur := _un_combattant("Raja", 100)

	var mort := _un_combattant("Chaz", 100)
	mort.pv_actuels = -5
	_verifier(not mort.est_vivant(), "Chaz est mort avant que le pouvoir ne parte")

	var releve := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	releve.parametres_d100.affecte_les_morts = true # le bit P_DEAD du masque
	releve.cible_les_morts = true # …et son reflet sur la fiche, que lit le d20
	var rapport := ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, releve, mort)
	_verifier(rapport["valide"], "Le pouvoir qui relève n'est pas annulé sur un cadavre")
	_verifier(mort.est_vivant(), "…et Chaz se relève : ses PV sont repassés au-dessus de zéro")
	_egal(mort.pv_actuels, 45, "…du montant rendu et de rien d'autre (-5 + 50)")

	var ordinaire := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	var autre_mort := _un_combattant("Lashiec", 100)
	autre_mort.pv_actuels = -5
	rapport = ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, ordinaire, autre_mort)
	_verifier(not rapport["valide"], "Sans le bit, un soin est refusé sur un cadavre")
	_egal(autre_mort.pv_actuels, -5, "…et ce mort-là reste mort")

	_fin("Un pouvoir marqué P_DEAD ramène un mort, un autre est refusé sur un cadavre")


## ⭐⭐⭐⭐⭐ TOUS LES MORTS NE SE RELÈVENT PAS DE LA MÊME FAÇON (7 janv. 2027 — l'auteur : « attention target dead ok
## pour destroyed et dead mais pas ashes »). Un pouvoir qui DÉCLARE viser les morts atteint encore la Mort et la
## Destruction, mais s'arrête devant les Cendres : au-delà de la tombe, seul le miracle du temple ramène.
##
## ⚠️⚠️ L'ESSAI NE NOMME AUCUN ÉTAT : il PARCOURT ceux que le catalogue réserve aux morts et les sépare par la
## propriété qui décide (`Statut.relevable_par_un_pouvoir`). Un état ajouté demain est donc jugé tout seul, et si
## l'auteur bascule le drapeau de l'un d'eux, c'est la DONNÉE qui a changé — jamais la règle.
func test_un_corps_hors_de_portee_ne_se_cible_pas() -> void:
	_debut("Un pouvoir qui vise les morts n'atteint pas un corps hors de portée")
	var regles := ReglesD100.new()
	var lanceur := _un_combattant("Raja", 100)
	var releve := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	releve.parametres_d100.affecte_les_morts = true # le bit P_DEAD du masque
	releve.cible_les_morts = true # …et son reflet sur la fiche

	var reserves := Statuts.get_reserves_aux_morts()
	_verifier(reserves.size() >= 2, "Le catalogue réserve des états aux morts (%d)" % reserves.size())
	var atteignables := 0
	var hors_de_portee := 0
	for statut in reserves:
		var corps := _un_combattant("Corps", 100)
		corps.pv_actuels = 0
		corps.appliquer_statut(statut.id)

		# ① LA QUESTION DE CIBLAGE, telle que la posent le camp, le plateau, les deux écrans et les règles.
		_egal(
			LancementsDeCamp.peut_viser_un_mort(releve, corps), statut.relevable_par_un_pouvoir,
			"« %s » %s" % [statut.nom,
				"reste une cible" if statut.relevable_par_un_pouvoir else "n'est JAMAIS une cible"]
		)

		# ② ET LE GESTE RÉEL : le pouvoir part sur l'un, et il est ANNULÉ sur l'autre.
		var rapport := ActionsDeCombat.frapper_par_le_classeur(regles, lanceur, releve, corps)
		if statut.relevable_par_un_pouvoir:
			atteignables += 1
			_verifier(rapport["valide"], "…et le pouvoir part sur « %s »" % statut.nom)
			_verifier(corps.est_vivant(), "…le corps est relevé")
		else:
			hors_de_portee += 1
			_verifier(not rapport["valide"], "…et il est ANNULÉ sur « %s »" % statut.nom)
			_egal(corps.pv_actuels, 0, "…et le corps ne bouge pas d'un point")

	# ⚠️ LES DEUX FAMILLES EXISTENT VRAIMENT : un essai qui n'en trouverait qu'une ne prouverait rien.
	_verifier(atteignables > 0, "Le catalogue porte des morts qu'un pouvoir relève (%d)" % atteignables)
	_verifier(hors_de_portee > 0, "…et au moins un qu'aucun pouvoir n'atteint (%d)" % hors_de_portee)

	# ⭐⭐⭐⭐⭐ ET LA FRONTIÈRE SE NOMME : un pouvoir qui LÈVE ce qui éloigne la cible la traverse — c'est la SolDew du
	# classeur, dont le « * » (« Cure status ») relève tout, cendres comprises. Sans cette moitié, le refus
	# ci-dessus ne prouverait rien : il dirait « impossible » là où la règle dit « pas par ce pouvoir-là ».
	# ⚠️ L'essai ne recopie toujours AUCUN nom d'état : il prend ceux du catalogue, et n'interroge que ceux qui sont
	# hors de portée.
	var traverses := 0
	for statut in reserves:
		if statut.relevable_par_un_pouvoir:
			continue
		var incinere := _un_combattant("Incinéré", 100)
		incinere.pv_actuels = 0
		incinere.appliquer_statut(statut.id)

		var universel := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "0")
		universel.cible_les_morts = true # il DÉCLARE viser les morts (le P_DEAD de la SolDew)…
		var leve := EffetCapacite.new() # …et il lève TOUT, cendres comprises
		leve.statuts_leves = PackedStringArray([FicheCapacite.TOUS_LES_STATUTS])
		var ses_effets: Array[EffetCapacite] = [leve]
		universel.effets = ses_effets

		_verifier(
			LancementsDeCamp.peut_viser_un_mort(universel, incinere),
			"« * » la traverse : il lève « %s », donc il l'atteint" % statut.nom
		)
		traverses += 1
	_verifier(traverses > 0, "…et ce pouvoir-là existe bien dans le catalogue")

	_fin("Un pouvoir qui vise les morts n'atteint pas un corps hors de portée")


## Le pouvoir d'essai : les colonnes du classeur montées à la main, tout le reste neutralisé.
## `valeur` va dans la colonne « DamVal » (ce que le classeur appelle la valeur du pouvoir), et
## `type_effet` dans « Type » — la SEULE colonne qui décide du SENS du nombre (voir ParametresD100).
func _un_pouvoir_du_classeur(type_effet: GameConstants.Effect, valeur: String) -> FicheCapacite:
	var params := ParametresD100.new()
	params.stat_attaque = "" # « Nul » : le classeur n'ajoute ici aucune statistique
	params.stat_defense = ""
	params.seuil_touche = "0" # « Hit TV » à 0 : touche tant que le dé n'est pas 1
	params.seuil_critique = "0"
	params.facteur_touche = 1.0
	params.touche_toujours = true # le masque P_ALWAYS : ce pouvoir ne rate jamais
	params.autorise_critique = false # …ni ne critique : un seul résultat possible
	params.stat_degats = ""
	params.modificateur_degats = valeur # « DamVal »
	params.stat_defense_degats = ""
	params.facteur_degats = 1.0
	params.variance_degats = 0.0 # bornes exactes : le montant est celui de la règle
	params.type_effet = type_effet
	params.cible_effet = GameConstants.EffectTarget.HP
	params.porte_une_valeur = true

	var cap := FicheCapacite.new()
	cap.nom = "Le pouvoir de l'essai"
	cap.parametres_d100 = params
	return cap


## ⭐⭐⭐ LE SECOND EFFET DU CLASSEUR, POSÉ À LA MAIN ET LU PAR LE MOTEUR — la demande de l'auteur du
## 16 déc. 2026 : « mets les EffType en enum plutôt qu'en string pure, comme ça je les place
## manuellement dans les pouvoirs qui le demandent ».
##
## Le classeur écrit sa colonne 22 en MOTS ; le moteur, lui, ne compare que des membres
## (`GameConstants.EffetDuClasseur`), et `Statuts` porte la seule correspondance entre les deux. Ce que
## le second jet FAIT quand il réussit : poser l'état nommé, ou retirer à la cible tout ce qu'elle a
## (« Death » — le VBA : `ApplyDamage(defpos, HP, HP, 0)`).
##
## ⚠️ Le plus large des membres, « Cure status », ne pose rien : il LÈVE tout, et sa règle vit dans la
## fiche (l'essai suivant la vérifie là où le CAMP la lit aussi). ⚠️ Le pouvoir est monté à la main.
func test_le_second_effet_du_classeur_pose_son_etat_ou_retire_tout() -> void:
	_debut("Le second effet du classeur : il pose l'état de son enum, ou retire tout ce que la cible a")
	var poison := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, "10")
	poison.parametres_d100.secondaire = true
	poison.parametres_d100.type_effet_secondaire = GameConstants.EffetDuClasseur.POISON
	var victime := _un_combattant("Gobelin", 100)
	_verifier(not victime.get_statuts_actifs().has("poison"), "Le gobelin n'est pas empoisonné au départ")
	_verifier(
		not ActionsDeCombat.appliquer_le_second_effet_du_classeur(poison, victime).is_empty(),
		"Un second effet qui pose un état le DIT"
	)
	_verifier(victime.get_statuts_actifs().has("poison"), "…et l'état est bien posé sur la fiche")

	var mortel := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, "10")
	mortel.parametres_d100.secondaire = true
	mortel.parametres_d100.type_effet_secondaire = GameConstants.EffetDuClasseur.MORT
	var condamne := _un_combattant("Brigand", 100)
	ActionsDeCombat.appliquer_le_second_effet_du_classeur(mortel, condamne)
	_egal(condamne.pv_actuels, 0, "« Death » retire à la cible TOUT ce qu'elle a")
	_verifier(not condamne.est_vivant(), "…et elle en meurt")

	var muet := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, "10")
	muet.parametres_d100.secondaire = true
	var epargne := _un_combattant("Paysan", 100)
	_verifier(
		ActionsDeCombat.appliquer_le_second_effet_du_classeur(muet, epargne).is_empty(),
		"Sans effet secondaire, il n'y a rien à dire"
	)
	_egal(epargne.pv_actuels, 100, "…et rien n'est touché")

	_fin("Le second effet du classeur : il pose l'état de son enum, ou retire tout ce que la cible a")


## ⭐⭐⭐ « CURE STATUS » LÈVE TOUT, ET C'EST LA FICHE QUI LE DIT — pour que le COMBAT et le CAMP
## s'accordent sans se connaître : le membre `SOIGNER_TOUT` rejoint le drapeau le plus large de la fiche
## (`soigne_tous_les_statuts`, la SolDew), et `get_statuts_a_lever` est le seul endroit qui les réunit.
## Le VBA, lui, met le masque d'états de la cible à zéro : `Cells(defpos, GetCol("Status")).Value2 = 0`.
func test_le_second_effet_qui_cure_leve_tous_les_etats() -> void:
	_debut("« Cure status », posé à la main dans les paramètres d100, lève tous les états de la cible")
	var cap := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	cap.parametres_d100.type_effet_secondaire = GameConstants.EffetDuClasseur.SOIGNER_TOUT
	_verifier(
		not cap.get_statuts_a_lever(PackedStringArray(["poison"])).is_empty(),
		"Il lève ce que la cible porte"
	)

	var malade := _un_combattant("Chaz", 100)
	malade.appliquer_statut("poison", 5, "essai")
	malade.appliquer_statut("sleep", 5, "essai")
	_egal(malade.get_statuts_actifs().size(), 2, "Chaz porte deux états avant")
	for statut: String in cap.get_statuts_a_lever(malade.get_statuts_actifs()):
		malade.retirer_statut(statut)
	_egal(malade.get_statuts_actifs().size(), 0, "…et plus aucun après : ils ont TOUS été levés")

	var ordinaire := _un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50")
	_verifier(
		ordinaire.get_statuts_a_lever(PackedStringArray(["poison"])).is_empty(),
		"Un pouvoir ordinaire, lui, ne lève rien"
	)

	# ⭐⭐⭐ LE STATUT QUE LE POUVOIR LÈVE, ET LUI SEUL — la question de l'auteur (16 déc. 2026) :
	# « comment on leur assigne le statut qu'ils soignent (ils n'infligent pas et ils ne dispel pas tout,
	# seulement ces statuts spécifiques) ». « Antidote » est un Dispel → Poison, « Curepara » un
	# Dispel → Paralysis : ils ont leur champ dans le groupe d100 (`statut_leve`), et il ne lève QUE lui.
	var curepara := _un_pouvoir_du_classeur(GameConstants.Effect.CURSE, "0")
	curepara.parametres_d100.statut_leve = GameConstants.States.PARALYSIS
	var porteuse := _un_combattant("Rune", 100)
	porteuse.appliquer_statut("poison", 5, "essai")
	porteuse.appliquer_statut("paralysis", 5, "essai")
	_egal(
		curepara.get_statuts_a_lever(porteuse.get_statuts_actifs()), PackedStringArray(["paralysis"]),
		"Un remède qui vise la paralysie lève la paralysie, et RIEN d'autre"
	)
	_verifier(
		_un_pouvoir_du_classeur(GameConstants.Effect.HEAL, "50").parametres_d100.statut_leve
			== GameConstants.States.NONE,
		"Sans état à lever, le champ dit NONE"
	)
	_egal(
		Statuts.id_du_statut(GameConstants.States.PARALYSIS), "paralysis",
		"…et le membre d'énum porte le même nom que l'identifiant du catalogue"
	)

	_fin("« Cure status », posé à la main dans les paramètres d100, lève tous les états de la cible")


## ⭐⭐⭐ L'ÉTAT PRINCIPAL D'UN POUVOIR D100 VIT DANS « Paramètres d100 » — la décision de l'auteur du
## 16 déc. 2026 : « tout ce qui est d100 pour les capacités on le retrouve dans la capacité d100, bien
## séparée du d20 comme ça aucune confusion ». C'est sa colonne 16 (« Target », quand son « Type » vaut
## « Effect », « Dispel » ou « Death ») : un souffle empoisonné empoisonne, un regard endort.
##
## ⚠️⚠️ LA CONTRE-ÉPREUVE EST DANS LE MÊME ESSAI, et elle compte : les vingt-deux pouvoirs qui portaient leur
## état dans le champ du d20 (`FicheCapacite.statut_inflige` — douze paralysie, six sommeil, trois poison, un
## sceaux) y ont été portés le 5 janv. 2027, puis ce champ a été RETIRÉ. Leur état ne doit donc pas disparaître :
## `_statut_pose_par` lit SON groupe d'abord, puis les EFFETS qui le portent, et l'essai éprouve les deux chemins.
##
## ⚠️ AUCUN IDENTIFIANT D'ÉTAT N'EST ÉCRIT ICI : la table dit ce que vaut un membre de l'énuméré, et l'essai s'en
## sert. Un état cherché pour l'autre chemin vient du CATALOGUE — jamais d'un mot recopié.
func test_l_etat_principal_du_d100_vit_dans_ses_parametres() -> void:
	_debut("L'état principal d'un pouvoir d100 : son propre groupe d'abord, les effets du d20 en secours")
	var cap := _un_pouvoir_du_classeur(GameConstants.Effect.CURSE, "0")
	cap.parametres_d100.statut_principal = GameConstants.EffetDuClasseur.PARALYSIE
	_egal(
		ActionsDeCombat._statut_pose_par(cap),
		Statuts.id_de_l_effet_du_classeur(GameConstants.EffetDuClasseur.PARALYSIE),
		"Un pouvoir d100 pose l'état de SON groupe (`statut_principal`)"
	)

	# ⚠️ L'AUTRE CHEMIN, ET SON ÉTAT : l'essai éprouve le MÉCANISME (« sans groupe, l'effet répond »), pas le nom
	# d'un état que l'auteur peut renommer demain.
	var sommeil := Statuts.id_de_l_effet_du_classeur(GameConstants.EffetDuClasseur.SOMMEIL)
	var autre := ""
	for candidat in Statuts.get_ids():
		if candidat != sommeil:
			autre = candidat
			break
	_verifier(not autre.is_empty(), "Le catalogue porte au moins un état qui n'est pas le sommeil")

	cap.parametres_d100.statut_principal = GameConstants.EffetDuClasseur.AUCUN
	cap.effets_hit.append(_un_effet_d_etat(autre))
	_egal(
		ActionsDeCombat._statut_pose_par(cap), autre,
		"…et sans groupe, c'est l'EFFET qui le porte qui répond"
	)

	var net := _un_pouvoir_du_classeur(GameConstants.Effect.CURSE, "0")
	net.parametres_d100.statut_principal = GameConstants.EffetDuClasseur.SOMMEIL
	net.effets_hit.append(_un_effet_d_etat(autre))
	_egal(
		ActionsDeCombat._statut_pose_par(net), sommeil,
		"Quand les deux parlent, c'est le GROUPE DU d100 qui gagne"
	)

	var nu := _un_pouvoir_du_classeur(GameConstants.Effect.DAMAGE, "10")
	_egal(ActionsDeCombat._statut_pose_par(nu), "", "Un pouvoir sans aucun des deux ne pose rien")

	_fin("L'état principal d'un pouvoir d100 : son propre groupe d'abord, les effets du d20 en secours")


## ⭐⭐⭐ LES NOMS DES SIX COLONNES DE STATISTIQUES SE CHOISISSENT DANS UNE LISTE — la réponse à l'auteur
## du 16 déc. 2026 : « auraient dû proposer un enum, ça aurait fait plus propre, là c'est vraiment
## propice aux erreurs d'entrées ».
##
## ⚠️⚠️ UNE LISTE DÉROULANTE SUR UN CHAMP TEXTE, ET NON UN NUMÉRO : `@export_custom(PROPERTY_HINT_ENUM)`
## laisse le champ stocker le MOT (« magie »), ce que les 179 pouvoirs de l'auteur portent déjà — un
## membre d'énumération aurait obligé à réécrire 597 de leurs lignes, dans 179 fichiers. L'inspecteur ne
## propose plus que ces mots : « magi » ne peut plus exister.
##
## ⚠️⚠️ ET L'ESSAI VÉRIFIE QUE CHAQUE MOT PROPOSÉ EST UN MOT QUE LA FICHE CONNAÎT : `_string_vers_effect_target`
## rend « HP », sa valeur neutre, pour tout ce qu'elle ignore — un nom mal orthographié DANS LA LISTE se
## lirait donc comme des points de vie au lieu d'une caractéristique, sans que rien ne le dise. C'est le
## seul endroit du projet qui peut l'attraper.
func test_les_noms_de_statistiques_se_choisissent_dans_une_liste() -> void:
	_debut("Les six colonnes de statistiques : une liste de choix, dont chaque mot est connu de la fiche")
	var fiche := FicheEntite.new()
	var proposes := ParametresD100.NOMS_DES_STATISTIQUES.split(",")
	# ⚠️⚠️ LE PREMIER CHOIX PORTE UN MOT, ET NON DU VIDE — la mesure de l'auteur (16 déc. 2026) :
	# « si on en a une en place on ne peut pas l'enlever pour mettre une chaîne vide ». Une entrée vide
	# dans une liste déroulante ne se choisit pas : la statistique posée devenait donc irretirable.
	_egal(proposes[0], "aucun", "Le premier choix s'appelle « aucun » : c'est le « Nul » du classeur")
	# ⭐ ET LES DEUX ORTHOGRAPHES VEULENT EXACTEMENT LA MÊME CHOSE : le vide, que les .tres déjà écrits
	# portent (le classeur y écrit « Nul »), et le mot que l'on choisit maintenant.
	_egal(fiche.get_stat_totale(""), 0, "La chaîne vide ne lit aucune statistique")
	_egal(fiche.get_stat_totale("aucun"), 0, "…et le mot « aucun » non plus")
	for nom: String in proposes:
		if nom == "aucun":
			continue
		_verifier(
			fiche._string_vers_effect_target(nom) != GameConstants.EffectTarget.HP,
			"« %s » est un nom que la fiche connaît" % nom
		)

	_fin("Les six colonnes de statistiques : une liste de choix, dont chaque mot est connu de la fiche")
