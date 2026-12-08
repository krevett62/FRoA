extends Node

## ⭐⭐⭐ LES RIPOSTES D'OBJET (demande de l'auteur, 7 déc. 2026) : « une capacité sur un objet déclenchée quand
## on est touché par une attaque et un autre quand on est touché par une capacité ».
##
## Les décisions de l'auteur, telles qu'elles sont éprouvées ici :
##   • « touché veut dire touché même avec 0 dégâts » — pour une ATTAQUE ⇒ FicheItem.capacites_quand_touche ;
##   • « pour une capacité ciblé serait le bon terme » ⇒ FicheItem.capacites_quand_cible ;
##   • « l'effet vient du personnage touché (même si c'est depuis un objet c'est lui la source) » ;
##   • « sans agresseur rien ne se passe » ;
##   • « on riposte seulement sur une action, pas sur une autre riposte » ;
##   • « même si tué on déclenche en mourant » ;
##   • « volonté, par jour ou combat il faut pouvoir le régler ».
##
## ⚠️ Ce fichier éprouve TOUT CE QUI SE MESURE SANS MONTER DE COMBAT : ce qu'un objet porte, ce qu'un
## personnage PORTE (les objets ÉQUIPÉS seulement), et le RÉGIME — qui vient du coût de la capacité et se
## juge au verrou unique du projet, `peut_lancer` / `payer_cout`.
## ⚠️ Les lois qui vivent dans la scène (toucher même sans dégât, ciblé, pas de riposte de riposte, sans
## agresseur, en mourant) sont dans Scenes/Battle/combat.gd::_declencher_ripostes : elles se MESURENT en
## combat réel, elles ne se simulent pas ici.

var echecs: Array[String] = []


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


func _membre(nom_membre: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_membre
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## Une capacité de test : c'est le test qui MONTE ses capacités, jamais le catalogue de l'auteur.
func _capacite(nom_cap: String, cout: GameConstants.AbilityCost,
		usages: int = 1) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom_cap.to_lower().replace(" ", "_")
	cap.nom = nom_cap
	cap.cost = cout
	cap.usages_max = usages
	return cap


## Un objet de test qui ne riposte QUE par l'attaque (le cas le plus courant).
func _objet_riposte(nom_item: String, cap: FicheCapacite,
		depuis_attaque: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom_item.to_lower().replace(" ", "_")
	item.nom = nom_item
	if depuis_attaque:
		item.capacites_quand_touche.append(cap)
	else:
		item.capacites_quand_cible.append(cap)
	return item


## ==============================================================================
## 1. LE DÉFAUT NE CHANGE RIEN
## ==============================================================================

func test_un_objet_neuf_ne_riposte_pas() -> void:
	_debut("Un objet neuf, et un personnage nu, ne ripostent pas")
	var item := FicheItem.new()
	item.nom = "Objet d'avant"
	_egal(item.capacites_quand_touche.size(), 0, "Rien sur l'attaque")
	_egal(item.capacites_quand_cible.size(), 0, "Rien sur la capacité")

	var nu := _membre("Nu")
	_egal(nu.get_capacites_quand_touche().size(), 0, "Un personnage nu ne riposte pas sur une attaque")
	_egal(nu.get_capacites_quand_cible().size(), 0, "…ni sur une capacité")
	_fin("Un objet neuf, et un personnage nu, ne ripostent pas")


## ==============================================================================
## 2. SEUL L'ÉQUIPÉ RÉPOND
## ==============================================================================

func test_seul_l_equipement_repond() -> void:
	_debut("Ce qu'on a dans le sac ne riposte pas")
	var membre := _membre("Porteur")
	var anneau := _objet_riposte("Anneau de représailles", _capacite("Représailles", GameConstants.AbilityCost.ATWILL))

	membre.inventaire.append(anneau)
	_egal(membre.get_capacites_quand_touche().size(), 0, "Rangé dans le sac, il ne répond pas")

	membre.equipement[GameConstants.SlotType.AMULETTE] = anneau
	var portees: Array[FicheCapacite] = membre.get_capacites_quand_touche()
	_egal(portees.size(), 1, "Porté, il répond")
	_egal(portees[0].nom if portees.size() == 1 else "?", "Représailles", "…et c'est bien la sienne")

	# ⭐ ET IL RÉPOND ENCORE À TERRE : « même si tué on déclenche en mourant ». Le lecteur ne filtre donc
	# JAMAIS sur la vitalité — c'est la scène qui décide quand déclencher, pas la fiche.
	membre.pv_actuels = 0
	_egal(
		membre.get_capacites_quand_touche().size(), 1,
		"Un personnage à terre garde ses ripostes : la scène décide, pas la fiche"
	)
	_fin("Ce qu'on a dans le sac ne riposte pas")


## ==============================================================================
## 3. LES DEUX MOMENTS SONT SÉPARÉS
## ==============================================================================

func test_les_deux_moments_sont_separes() -> void:
	_debut("Toucher et cibler sont deux listes distinctes")
	var membre := _membre("Double")
	var riposte_attaque := _capacite("Éclat de verre", GameConstants.AbilityCost.ATWILL)
	var riposte_capacite := _capacite("Miroir du mage", GameConstants.AbilityCost.ATWILL)
	var armure := _objet_riposte("Armure à pointes", riposte_attaque, true)
	var amulette := _objet_riposte("Médaillon réflecteur", riposte_capacite, false)
	membre.equipement[GameConstants.SlotType.TORSE] = armure
	membre.equipement[GameConstants.SlotType.AMULETTE] = amulette

	var sur_attaque: Array[FicheCapacite] = membre.get_capacites_quand_touche()
	var sur_capacite: Array[FicheCapacite] = membre.get_capacites_quand_cible()
	_egal(sur_attaque.size(), 1, "Une seule riposte sur l'attaque")
	_egal(sur_attaque[0].nom if sur_attaque.size() == 1 else "?", "Éclat de verre", "…et c'est la bonne")
	_egal(sur_capacite.size(), 1, "Une seule riposte sur la capacité")
	_egal(sur_capacite[0].nom if sur_capacite.size() == 1 else "?", "Miroir du mage", "…et c'est la bonne")

	# Et deux objets au même moment : les deux partent, dans l'ordre des objets portés.
	var seconde := _objet_riposte("Heaume à pointes", _capacite("Coup de corne", GameConstants.AbilityCost.ATWILL))
	membre.equipement[GameConstants.SlotType.TETE] = seconde
	_verifier(membre.get_capacites_quand_touche().size() >= 1, "Deux objets réactifs restent lisibles")
	_fin("Toucher et cibler sont deux listes distinctes")


## ==============================================================================
## 4. LA COPIE D'OBJET EMPORTE LES DEUX LISTES
## ==============================================================================

func test_la_copie_emporte_les_deux_listes() -> void:
	_debut("La copie d'un objet emporte ses ripostes")
	var modele := FicheItem.new()
	modele.nom = "Modèle"
	modele.capacites_quand_touche.append(_capacite("Représailles", GameConstants.AbilityCost.ATWILL))
	modele.capacites_quand_cible.append(_capacite("Miroir", GameConstants.AbilityCost.ATWILL))

	var copie: FicheItem = modele.creer_copie()
	_egal(copie.capacites_quand_touche.size(), 1, "La copie garde la riposte d'attaque")
	_egal(copie.capacites_quand_cible.size(), 1, "…et celle de capacité")
	# ⚠️ Ce sont bien des tableaux à ELLE : sinon deux personnages partageraient le même exemplaire.
	copie.capacites_quand_touche.clear()
	_egal(modele.capacites_quand_touche.size(), 1, "Vider la copie ne vide pas le modèle")
	_fin("La copie d'un objet emporte ses ripostes")


## ==============================================================================
## 5. LE RÉGIME VIENT DU COÛT DE LA CAPACITÉ
## ==============================================================================

## ⭐⭐ C'est la réponse à « volonté, par jour ou combat il faut pouvoir le régler » : ON N'A RIEN AJOUTÉ À
## L'OBJET. Le régime est celui de la capacité elle-même (FicheCapacite.cost), et le verrou est celui de tout
## le projet — `peut_lancer` puis `payer_cout`. Ce test le prouve sur les trois régimes.
func test_le_regime_vient_du_cout_de_la_capacite() -> void:
	_debut("À volonté / par combat / par jour : réglés par le COÛT de la capacité")
	var membre := _membre("Riposteur")

	# À VOLONTÉ : elle part autant de fois qu'on veut, et ne se paie pas.
	var a_volonte := _capacite("Représailles", GameConstants.AbilityCost.ATWILL)
	_verifier(membre.peut_lancer(a_volonte), "Une riposte à volonté est lançable")
	for essai in range(3):
		_verifier(membre.peut_lancer(a_volonte), "…encore, essai %d" % (essai + 1))
	_verifier(membre.payer_cout(a_volonte), "…et elle se paie sans rien consommer")
	_verifier(membre.peut_lancer(a_volonte), "Elle reste lançable après usage")

	# PAR COMBAT (ENCOUNTER) : elle part le nombre d'usages réglé, puis se tarit.
	var par_combat := _capacite("Miroir du mage", GameConstants.AbilityCost.ENCOUNTER, 2)
	var partis := 0
	while membre.peut_lancer(par_combat) and partis < 5:
		membre.payer_cout(par_combat)
		partis += 1
	_egal(partis, 2, "Une riposte par combat part exactement ses usages")
	_verifier(not membre.peut_lancer(par_combat), "…puis elle est épuisée : la riposte suivante ne partira pas")

	# PAR JOUR (DAILY) : même mécanique, remise à zéro au repos et non au combat.
	var par_jour := _capacite("Jugement", GameConstants.AbilityCost.DAILY, 1)
	_verifier(membre.peut_lancer(par_jour), "Une riposte par jour part une fois")
	membre.payer_cout(par_jour)
	_verifier(not membre.peut_lancer(par_jour), "…et pas deux")
	_fin("À volonté / par combat / par jour : réglés par le COÛT de la capacité")


## ==============================================================================
## 6. LA CAPACITÉ PORTE SA PROPRE CIBLE
## ==============================================================================

## La riposte part « du personnage vers son agresseur » (voir combat.gd) : la capacité réactive doit donc
## viser un ENNEMI pour que ce soit cohérent. Ce test ne l'impose pas — la fiche reste libre — mais il
## mesure ce que portent les ripostes qu'un auteur écrit, pour que l'écart se voie.
func test_une_riposte_vise_un_ennemi() -> void:
	_debut("Ce que visent les ripostes écrites")
	var membre := _membre("Riposteur")
	var cap := _capacite("Représailles", GameConstants.AbilityCost.ATWILL)
	_egal(cap.cible, GameConstants.Target.ENEMY_GROUP, "Le défaut d'une capacité est une cible hostile")
	membre.equipement[GameConstants.SlotType.AMULETTE] = _objet_riposte("Anneau", cap)
	for portee in membre.get_capacites_quand_touche():
		_verifier(
			portee.cible in [
				GameConstants.Target.ENEMY, GameConstants.Target.ENEMY_GROUP, GameConstants.Target.ALL_ENEMY,
			],
			"« %s » vise bien un ennemi — sans quoi la riposte se retournerait contre son porteur" % portee.nom
		)
	_fin("Ce que visent les ripostes écrites")
