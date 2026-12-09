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
static func peut_recopier(perso: FicheEntite, objet: FicheItem) -> bool:
	return sort_a_recopier(perso, objet) != null


## RECOPIER LE PARCHEMIN. Rend un compte rendu — { reussi, jet, sort, phrase } — que l'écran se contente de
## DIRE : c'est ici que la règle vit, et nulle part ailleurs.
##
## ⚠️ `jet_impose` existe pour les TESTS, comme le maximum des dés (voir Options.get_pv_max_niveau_1) : un
## test ne dépend jamais du hasard. -1 = le dé décide.
##
## ⚠️ L'OBJET EST CONSUMÉ DANS TOUS LES CAS, réussite comme échec : la recopie dévore le parchemin.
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
		compte_rendu["sort"] = sort.nom
		compte_rendu["phrase"] = "%s recopie %s dans son grimoire." % [perso.nom, sort.nom]
	else:
		compte_rendu["phrase"] = "%s échoue à recopier %s : le parchemin est perdu." % [perso.nom, sort.nom]
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu


## LE JET QU'EXIGE L'USAGE D'UN PARCHEMIN — celui d'un sort qui n'est ni de la liste du personnage, ni d'un
## niveau qu'il peut lancer. Rend TROIS choses :
##   • `jet` FAUX → rien à faire : le sort part sans histoire (voir lancement_sans_jet) ;
##   • `jet` VRAI et `reussi` → le sort peut partir, et `phrase` le raconte ;
##   • `jet` VRAI et `reussi` FAUX → LE SORT NE PART PAS, et le parchemin est perdu.
##
## ⚠️ Elle ne s'occupe QUE des objets qui sont des parchemins, et seulement quand la capacité lancée est un
## de leurs sorts à recopier : une potion, un bâton, ou un parchemin dont le porteur maîtrise le sort passent
## tout droit. C'est le point d'entrée des LANCEMENTS (voir LancementsDeCamp.lancer).
##
## ⚠️ `jet_impose` pour les tests, comme partout ici : un test ne dépend jamais du hasard.
static func tenter_le_lancement(perso: FicheEntite, objet: FicheItem, cap: FicheCapacite,
		jet_impose: int = -1) -> Dictionary:
	var verdict := {"jet": false, "reussi": true, "phrase": ""}
	if perso == null or objet == null or cap == null or not objet.est_parchemin():
		return verdict
	if not objet.sorts_recopiables.has(cap):
		return verdict
	if lancement_sans_jet(perso, cap):
		return verdict
	var rapport := jet_pour_lancer(perso, objet, jet_impose)
	verdict["jet"] = true
	verdict["reussi"] = bool(rapport["reussi"])
	verdict["phrase"] = str(rapport["phrase"])
	return verdict


## LANCER UN SORT QU'ON NE MAÎTRISE PAS DEPUIS UN PARCHEMIN (niveau trop bas, ou sort d'une autre classe) :
## le jet, et son prix. ⚠️ En cas d'échec, LE PARCHEMIN EST PERDU — c'est ici que ça se décide, pour que
## l'écran (et le combat) n'aient rien à en savoir.
##
## ⚠️ ELLE NE LANCE RIEN ELLE-MÊME : quand le jet réussit, c'est l'appelant qui fait partir le sort, avec la
## capacité de l'objet.
static func jet_pour_lancer(perso: FicheEntite, objet: FicheItem, jet_impose: int = -1) -> Dictionary:
	var compte_rendu := {"reussi": false, "jet": 0, "phrase": ""}
	if perso == null or objet == null:
		return compte_rendu
	var jet := jet_impose if jet_impose >= 0 else jet_de_parchemin(perso)
	var gagne := reussit(jet, objet)
	compte_rendu["jet"] = jet
	compte_rendu["reussi"] = gagne
	if gagne:
		compte_rendu["phrase"] = "%s force le sort du parchemin." % perso.nom
		return compte_rendu
	compte_rendu["phrase"] = "%s ne maîtrise pas ce parchemin : il est perdu." % perso.nom
	if perso.inventaire.has(objet):
		perso.inventaire.erase(objet)
	return compte_rendu
