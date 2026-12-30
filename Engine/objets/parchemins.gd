class_name Parchemins
extends RefCounted

## Les parchemins : deux gestes, un seul jet — celui de la CARACTÉRISTIQUE D'INCANTATION du personnage.
##   • LANCER le sort écrit ne demande AUCUN jet s'il est de la liste de la classe ET que le personnage a un
##     emplacement de son niveau ; sinon (niveau trop bas, sort d'une autre classe), le jet est nécessaire ;
##   • RECOPIER (faire entrer le sort au grimoire) demande toujours le jet, et la CLASSE doit y autoriser
##     (voir DefinitionClasse.peut_enrichir_son_grimoire).
##
## EN CAS D'ÉCHEC, L'OBJET EST PERDU, et il l'est aussi quand la recopie réussit : c'est le prix de
## l'étude. Un DD de 0 sur l'objet veut dire « aucune difficulté », donc un jet qui réussit toujours.
##
## `Options.get_parchemins_survivent_a_l_echec()` change ce qu'un échec coûte : la RECOPIE laisse l'objet
## au sac mais le même SORT attend 24 h de jeu (voir get_delai_restant — état de la fiche,
## `FicheEntite.reessais_de_parchemin`) ; le LANCER raté ne coûte que son geste (le tour perdu, en combat).
## `Options.get_recopie_des_parchemins_infaillible()` neutralise le jet de RECOPIE seulement. Rien ici ne
## décide de l'interface : ces fonctions disent ce qui est possible et font le geste.


## Le jet de parchemin : d20 + le modificateur de la caractéristique d'incantation de SA classe (voir
## FicheEntite.get_bonus_incantation : une classe sans caractéristique ajoute 0).
static func jet_de_parchemin(perso: FicheEntite) -> int:
	if perso == null:
		return 0
	return DiceUtils.random_int(1, 20) + perso.get_bonus_incantation()


## Ce jet atteint-il la difficulté de l'objet ? 0 sur l'objet = aucune difficulté : c'est réussi.
static func reussit(jet: int, objet: FicheItem) -> bool:
	if objet == null:
		return false
	return jet >= objet.difficulte_de_parchemin()


## Combien d'heures avant de pouvoir réessayer ce sort ? 0 quand rien n'attend. Le repère est l'horloge du
## jeu : un temps de PARTIE, jamais une montre réelle. L'attente vit sur la FICHE (voir
## FicheEntite.reessais_de_parchemin) : la règle relit la fiche à chaque question.
static func get_delai_restant(perso: FicheEntite, sort: FicheCapacite) -> float:
	if perso == null or sort == null:
		return 0.0
	var fin := perso.get_reessai_de_parchemin(sort)
	if fin <= 0.0:
		return 0.0
	return maxf(0.0, (fin - _maintenant()) / 60.0)


## L'attente dite en mots, pour l'écran qui ne peut pas encore proposer la recopie (le camp) : « réessai
## dans 12 h ». VIDE quand rien n'attend.
static func texte_de_l_attente(perso: FicheEntite, objet: FicheItem) -> String:
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		return ""
	var restant := get_delai_restant(perso, sort)
	if restant <= 0.0:
		return ""
	return Traduction.texte("PARACHEMIN_TEXTE_DE_L_ATTENTE_TEXT") % FicheEntite.get_texte_heures(restant)


## Ce sort part-il de l'objet sans aucun jet ? Il faut les DEUX : le sort est de la liste de la classe du
## personnage, et il a un emplacement de ce niveau-là.
## Un tour de magie (niveau d'emplacement 0) ne demande aucun emplacement : la liste seule décide.
static func lancement_sans_jet(perso: FicheEntite, sort: FicheCapacite) -> bool:
	if perso == null or sort == null:
		return false
	if not perso.sort_de_sa_liste(sort):
		return false
	if sort.niveau_slot <= 0:
		return true
	return perso.get_slots_max(sort.niveau_slot) > 0


## Le premier sort de l'objet que ce personnage ne connaît pas encore — celui qu'une recopie lui
## apprendrait. `null` quand il n'y a rien à apprendre : objet sans sort, sorts déjà connus, ou CLASSE QUI
## N'A PAS LE DROIT d'enrichir son grimoire (voir peut_recopier).
static func sort_a_recopier(perso: FicheEntite, objet: FicheItem) -> FicheCapacite:
	if perso == null or objet == null or not objet.est_parchemin():
		return null
	var def_classe := perso.get_definition_classe()
	if def_classe == null or not def_classe.peut_enrichir_son_grimoire:
		return null
	for sort in objet.sorts_recopiables:
		if sort != null and not perso.get_capacites_connues().has(sort):
			return sort
	return null


## Ce personnage peut-il recopier ce qui est écrit sur l'objet ? Sa CLASSE l'y autorise, il reste un sort
## qu'il ne connaît pas, et le DÉLAI compte : un sort raté ne se retente pas avant
## `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES` (voir get_delai_restant). Cette attente ne court que si
## l'option « un parchemin raté survit » a épargné l'objet.
static func peut_recopier(perso: FicheEntite, objet: FicheItem) -> bool:
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		return false
	return get_delai_restant(perso, sort) <= 0.0


## Recopier le parchemin. Rend un compte rendu — { reussi, jet, sort, phrase } — que l'écran se contente de
## DIRE : c'est ici que la règle vit.
##
## `jet_impose` existe pour les TESTS : un test ne dépend jamais du hasard. -1 = le dé décide.
##
## L'OBJET EST CONSUMÉ : toujours quand la recopie RÉUSSIT (le prix de l'étude), et quand elle échoue sauf
## si le réglage « un parchemin raté survit » le laisse au sac.
static func recopier(perso: FicheEntite, objet: FicheItem, jet_impose: int = -1) -> Dictionary:
	var compte_rendu := {"reussi": false, "jet": 0, "sort": "", "phrase": ""}
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_RECOPIER_TEXT_PARCHEMIN_APPREND")
		return compte_rendu

	var sans_jet := Options.get_recopie_des_parchemins_infaillible()
	var jet := jet_impose if jet_impose >= 0 else jet_de_parchemin(perso)
	var gagne := sans_jet or reussit(jet, objet)
	compte_rendu["jet"] = 0 if sans_jet else jet
	compte_rendu["reussi"] = gagne
	if gagne:
		perso.apprendre_sort(sort)
		perso.oublier_l_echec_de_parchemin(sort)
		compte_rendu["sort"] = sort.nom
		compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_RECOPIER_TEXT_GAGNE") % [perso.nom, sort.nom]
		if perso.inventaire.has(objet):
			perso.inventaire.erase(objet)
		return compte_rendu

	# L'échec et ce qu'il coûte : sans le réglage, le parchemin est dévoré et il n'y a plus rien à retenter ;
	# avec, l'objet survit et le même SORT attend 24 h de jeu.
	if Options.get_parchemins_survivent_a_l_echec():
		perso.noter_echec_de_parchemin(sort, _maintenant())
		compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_RECOPIER_TEXT_PARCHEMINS_SURVIVENT_A_L_ECHEC") % [
			perso.nom, sort.nom, FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES)
		]
		return compte_rendu
	compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_RECOPIER_TEXT_ECHOUE_RECOPIER") % [perso.nom, sort.nom]
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu


## Le jet qu'exige l'usage d'un parchemin — celui d'un sort qui n'est ni de la liste du personnage, ni d'un
## niveau qu'il peut lancer. Rend quatre choses :
##   • `jet` FAUX → rien à faire : le sort part sans histoire (voir lancement_sans_jet) ;
##   • `jet` VRAI et `reussi` → le sort peut partir, et `phrase` le raconte ;
##   • `jet` VRAI et `reussi` FAUX → LE SORT NE PART PAS ; `consomme` dit si le parchemin y est resté (faux
##     avec le réglage « un parchemin raté survit » — voir LancementsDeCamp.lancer) ;
##   • `phrase` — le mot de la règle, que l'écran se contente de dire.
##
## Ne s'occupe QUE des parchemins dont la capacité lancée est un de leurs sorts à recopier : une potion, un
## bâton, ou un parchemin dont le porteur maîtrise le sort passent tout droit. `jet_impose` pour les tests.
static func tenter_le_lancement(perso: FicheEntite, objet: FicheItem, cap: FicheCapacite,
		jet_impose: int = -1) -> Dictionary:
	var verdict := {"jet": false, "reussi": true, "consomme": false, "phrase": ""}
	if perso == null or objet == null or cap == null or not objet.est_parchemin():
		return verdict
	if not objet.sorts_recopiables.has(cap):
		return verdict
	if lancement_sans_jet(perso, cap):
		return verdict
	var rapport := jet_pour_lancer(perso, objet, jet_impose)
	verdict["jet"] = true
	verdict["reussi"] = bool(rapport["reussi"])
	verdict["consomme"] = bool(rapport["consomme"])
	verdict["phrase"] = str(rapport["phrase"])
	return verdict


## Lancer un sort qu'on ne maîtrise pas depuis un parchemin (niveau trop bas, ou sort d'une autre classe) :
## le jet, et son prix. En cas d'échec le parchemin est perdu, SAUF si le réglage « un parchemin raté
## survit » est actif : il reste au sac et il ne reste que le geste manqué.
##
## Ne lance rien elle-même : quand le jet réussit, c'est l'appelant qui fait partir le sort, avec la
## capacité de l'objet.
static func jet_pour_lancer(perso: FicheEntite, objet: FicheItem, jet_impose: int = -1) -> Dictionary:
	var compte_rendu := {"reussi": false, "jet": 0, "consomme": false, "phrase": ""}
	if perso == null or objet == null:
		return compte_rendu
	var jet := jet_impose if jet_impose >= 0 else jet_de_parchemin(perso)
	var gagne := reussit(jet, objet)
	compte_rendu["jet"] = jet
	compte_rendu["reussi"] = gagne
	if gagne:
		compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_JET_POUR_LANCER_TEXT_GAGNE") % perso.nom
		return compte_rendu
	# L'échec d'un lancer : sans le réglage, il emporte le parchemin ; avec, l'objet survit et il ne reste que
	# le geste perdu — en combat, le TOUR (voir Combat._resoudre_action_joueur). AUCUN DÉLAI ici, contrairement
	# à la recopie : on n'étudie pas un sort en le lançant raté.
	if Options.get_parchemins_survivent_a_l_echec():
		compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_JET_POUR_LANCER_TEXT_PARCHEMINS_SURVIVENT_A_L_ECHEC") % perso.nom
		return compte_rendu
	compte_rendu["consomme"] = true
	compte_rendu["phrase"] = Traduction.texte("PARACHEMIN_JET_POUR_LANCER_TEXT_MAITRISE_PARCHEMIN") % perso.nom
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu


## L'instant présent, en minutes de jeu : l'horloge de la partie, ou 0 si aucune n'est posée. Même contrat
## que `Identification._maintenant`.
static func _maintenant() -> float:
	if GameState.temps == null:
		return 0.0
	return GameState.temps.get_minutes_totales()
