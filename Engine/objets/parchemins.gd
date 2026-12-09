class_name Parchemins
extends RefCounted

## ⭐⭐⭐ LES PARCHEMINS (règle de l'auteur, 9 déc. 2026) : « on peut soit UTILISER, soit RECOPIER un
## parchemin ». Deux gestes, un seul jet — celui de la CARACTÉRISTIQUE D'INCANTATION du personnage :
##
##   • LANCER le sort écrit sur l'objet ne demande AUCUN jet quand ce sort est de la liste de sa classe ET
##     qu'il a un emplacement de son niveau (« si le sort est dans la liste de la classe et que le
##     personnage a le niveau requis pas besoin de jet »). Sinon — niveau trop bas, ou sort d'une autre
##     classe — le jet est nécessaire ;
##   • RECOPIER (faire entrer le sort au grimoire) demande toujours le jet, et il faut que la CLASSE y
##     autorise (voir DefinitionClasse.peut_enrichir_son_grimoire).
##
## ⚠️ EN CAS D'ÉCHEC, L'OBJET EST PERDU (décision de l'auteur) — et il l'est aussi quand la recopie
## réussit : c'est le prix de l'étude. Un DD de 0 sur l'objet veut dire « aucune difficulté », donc un jet
## qui réussit toujours.
##
## ⭐⭐⭐ LE RÉGLAGE « UN PARCHEMIN RATÉ SURVIT » (demande de l'auteur, 9 déc. 2026 :
## `Options.get_parchemins_survivent_a_l_echec()`) change CE QU'UN ÉCHEC COÛTE, et rien d'autre :
##   • la RECOPIE laisse l'objet au sac, mais le même SORT attend 24 h de jeu (voir get_delai_restant —
##     c'est l'état de la FICHE, `FicheEntite.reessais_de_parchemin`) ;
##   • le LANCER raté ne coûte que son geste : en combat, le tour perdu, et le parchemin reste.
## ⚠️ Éteint (le défaut), tout est comme avant : l'échec dévore le parchemin.
##
## ⚠️ Le réglage `Options.get_recopie_des_parchemins_infaillible()` neutralise le jet de RECOPIE seulement
## (c'est le mot de l'auteur) : celui d'un lancer depuis un parchemin reste.
##
## ⚠️ RIEN ICI NE DÉCIDE DE L'INTERFACE : ces fonctions disent ce qui est possible et font le geste. Les
## écrans — le sac, le camp, le combat — les appellent.


## LE JET DE PARCHEMIN : d20 + le modificateur de la caractéristique d'incantation de SA classe (voir
## FicheEntite.get_bonus_incantation, qui sait aussi se taire : une classe sans caractéristique ajoute 0).
static func jet_de_parchemin(perso: FicheEntite) -> int:
	if perso == null:
		return 0
	return DiceUtils.random_int(1, 20) + perso.get_bonus_incantation()


## Ce jet atteint-il la difficulté de l'objet ? ⚠️ 0 sur l'objet = aucune difficulté : c'est réussi.
static func reussit(jet: int, objet: FicheItem) -> bool:
	if objet == null:
		return false
	return jet >= objet.difficulte_de_parchemin()


## COMBIEN D'HEURES AVANT DE POUVOIR RÉESSAYER CE SORT ? 0 quand rien n'attend. Le repère est l'horloge du
## jeu, exactement comme le délai d'identification d'un objet (voir Identification) : un temps de PARTIE,
## jamais une montre réelle.
## ⚠️ L'attente vit sur la FICHE (voir FicheEntite.reessais_de_parchemin) : la règle ne retient rien, elle
## relit la fiche à chaque question.
static func get_delai_restant(perso: FicheEntite, sort: FicheCapacite) -> float:
	if perso == null or sort == null:
		return 0.0
	var fin := perso.get_reessai_de_parchemin(sort)
	if fin <= 0.0:
		return 0.0
	return maxf(0.0, (fin - _maintenant()) / 60.0)


## L'ATTENTE DITE EN MOTS, pour l'écran qui ne peut pas encore proposer la recopie (le camp) : « réessai
## dans 12 h ». VIDE quand rien n'attend — c'est alors la recopie elle-même qui décide, pas le délai.
static func texte_de_l_attente(perso: FicheEntite, objet: FicheItem) -> String:
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		return ""
	var restant := get_delai_restant(perso, sort)
	if restant <= 0.0:
		return ""
	return "réessai dans %s" % FicheEntite.get_texte_heures(restant)


## CE SORT PART-IL DE L'OBJET SANS AUCUN JET ? Il faut les DEUX : le sort est de la liste de la classe du
## personnage, et il a le « niveau requis » — un emplacement de ce niveau-là.
## ⚠️ Un tour de magie (niveau d'emplacement 0) ne demande aucun emplacement : la liste seule décide.
static func lancement_sans_jet(perso: FicheEntite, sort: FicheCapacite) -> bool:
	if perso == null or sort == null:
		return false
	if not perso.sort_de_sa_liste(sort):
		return false
	if sort.niveau_slot <= 0:
		return true
	return perso.get_slots_max(sort.niveau_slot) > 0


## LE PREMIER SORT DE L'OBJET QUE CE PERSONNAGE NE CONNAÎT PAS ENCORE — celui qu'une recopie lui
## apprendrait. `null` quand il n'y a rien à apprendre : objet sans sort, sorts déjà tous connus, ou
## CLASSE QUI N'A PAS LE DROIT d'enrichir son grimoire (voir peut_recopier).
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


## CE PERSONNAGE PEUT-IL RECOPIER CE QUI EST ÉCRIT SUR L'OBJET ? Les deux conditions ne se remplacent pas :
## sa CLASSE l'y autorise, et il reste un sort qu'il ne connaît pas — on ne recopie pas ce qu'on sait.
## ⭐ ET LE DÉLAI COMPTE : un sort raté ne se retente pas avant `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES`
## (voir get_delai_restant). ⚠️ Cette attente ne court que si l'option « un parchemin raté survit » a épargné
## l'objet : sans elle, l'échec l'a dévoré, et il n'y a plus rien à recopier.
static func peut_recopier(perso: FicheEntite, objet: FicheItem) -> bool:
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		return false
	return get_delai_restant(perso, sort) <= 0.0


## RECOPIER LE PARCHEMIN. Rend un compte rendu — { reussi, jet, sort, phrase } — que l'écran se contente de
## DIRE : c'est ici que la règle vit, et nulle part ailleurs.
##
## ⚠️ `jet_impose` existe pour les TESTS, comme le maximum des dés (voir Options.get_pv_max_niveau_1) : un
## test ne dépend jamais du hasard. -1 = le dé décide.
##
## ⚠️ L'OBJET EST CONSUMÉ : toujours quand la recopie RÉUSSIT (c'est le prix de l'étude), et quand elle
## échoue sauf si le réglage « un parchemin raté survit » le laisse au sac.
static func recopier(perso: FicheEntite, objet: FicheItem, jet_impose: int = -1) -> Dictionary:
	var compte_rendu := {"reussi": false, "jet": 0, "sort": "", "phrase": ""}
	var sort := sort_a_recopier(perso, objet)
	if sort == null:
		compte_rendu["phrase"] = "Ce parchemin n'apprend rien de neuf à ce personnage."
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
		compte_rendu["phrase"] = "%s recopie %s dans son grimoire." % [perso.nom, sort.nom]
		if perso.inventaire.has(objet):
			perso.inventaire.erase(objet)
		return compte_rendu

	# ⭐⭐⭐ L'ÉCHEC, ET CE QU'IL COÛTE (règle de l'auteur, 9 déc. 2026) : sans le réglage, le parchemin est
	# dévoré — il n'y a plus rien à retenter. Avec, l'objet survit et le même SORT attend 24 h de jeu.
	if Options.get_parchemins_survivent_a_l_echec():
		perso.noter_echec_de_parchemin(sort, _maintenant())
		compte_rendu["phrase"] = "%s échoue à recopier %s : le parchemin est intact, nouvel essai dans %s." % [
			perso.nom, sort.nom, FicheEntite.get_texte_heures(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES)
		]
		return compte_rendu
	compte_rendu["phrase"] = "%s échoue à recopier %s : le parchemin est perdu." % [perso.nom, sort.nom]
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu


## LE JET QU'EXIGE L'USAGE D'UN PARCHEMIN — celui d'un sort qui n'est ni de la liste du personnage, ni d'un
## niveau qu'il peut lancer. Rend QUATRE choses :
##   • `jet` FAUX → rien à faire : le sort part sans histoire (voir lancement_sans_jet) ;
##   • `jet` VRAI et `reussi` → le sort peut partir, et `phrase` le raconte ;
##   • `jet` VRAI et `reussi` FAUX → LE SORT NE PART PAS. `consomme` dit alors si le parchemin y est resté :
##     vrai sans le réglage « un parchemin raté survit », faux avec lui (l'écran n'a rien à en déduire
##     lui-même — voir LancementsDeCamp.lancer) ;
##   • `phrase` — le mot de la règle, que l'écran se contente de dire.
##
## ⚠️ Elle ne s'occupe QUE des objets qui sont des parchemins, et seulement quand la capacité lancée est un
## de leurs sorts à recopier : une potion, un bâton, ou un parchemin dont le porteur maîtrise le sort passent
## tout droit. C'est le point d'entrée des LANCEMENTS (voir LancementsDeCamp.lancer).
##
## ⚠️ `jet_impose` pour les tests, comme partout ici : un test ne dépend jamais du hasard.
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


## LANCER UN SORT QU'ON NE MAÎTRISE PAS DEPUIS UN PARCHEMIN (niveau trop bas, ou sort d'une autre classe) :
## le jet, et son prix. ⚠️ En cas d'échec, le parchemin est perdu — SAUF si le réglage « un parchemin raté
## survit » est actif, auquel cas il reste au sac et il ne reste que le geste manqué. C'est ici que ça se
## décide, pour que l'écran (et le combat) n'aient rien à en savoir.
##
## ⚠️ ELLE NE LANCE RIEN ELLE-MÊME : quand le jet réussit, c'est l'appelant qui fait partir le sort, avec la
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
		compte_rendu["phrase"] = "%s force le sort du parchemin." % perso.nom
		return compte_rendu
	# ⭐⭐⭐ L'ÉCHEC D'UN LANCER (règle de l'auteur, 9 déc. 2026) : sans le réglage, il emporte le parchemin ;
	# avec, l'objet survit et il ne reste que le geste perdu — en combat, le TOUR (voir
	# Combat._resoudre_action_joueur, qui ne lance rien et ne consomme rien : la règle a déjà tout dit).
	# ⚠️ AUCUN DÉLAI ICI, contrairement à la recopie : on n'étudie pas un sort en le lançant raté.
	if Options.get_parchemins_survivent_a_l_echec():
		compte_rendu["phrase"] = "%s ne maîtrise pas ce parchemin : il est intact." % perso.nom
		return compte_rendu
	compte_rendu["consomme"] = true
	compte_rendu["phrase"] = "%s ne maîtrise pas ce parchemin : il est perdu." % perso.nom
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu


## L'INSTANT PRÉSENT, en minutes de jeu : l'horloge de la partie, ou 0 si aucune n'est posée (un test qui n'a
## pas besoin du temps, par exemple). Même contrat que `Identification._maintenant`.
static func _maintenant() -> float:
	if GameState.temps == null:
		return 0.0
	return GameState.temps.get_minutes_totales()
