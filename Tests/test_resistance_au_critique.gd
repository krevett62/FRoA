extends Node
## ⭐⭐⭐ LA RÉSISTANCE AU COUP CRITIQUE (21 déc. 2026 — demande de l'auteur : « si on subit un critique avec
## 50 % de résistance on a 1 chance sur 2 de prendre un coup normal à la place (ce n'est pas une réduction des
## dégâts mais une "annulation" du critique) »).
##
## CE QUE CES ESSAIS PROTÈGENT : le TOTAL — objets équipés + effets qui s'appliquent, plafonné à 100 — et la
## PORTE qui décide d'annuler. ⚠️ Une résistance NULLE veut dire AUCUN DÉ tiré (voir
## `ReglesCombat.le_critique_est_annule`) : c'est ce qui garantit que tout ce qui existe aujourd'hui joue
## exactement les mêmes dés qu'avant.
##
## ⚠️ CE QU'ILS NE PROUVENT PAS, ET IL FAUT LE DIRE : le branchement lui-même — le d20 appelle la porte au
## moment du 20 naturel (armes et attaques de sort), le d100 quand son multiplicateur est celui du critique. On
## ne force pas un 20 naturel dans un essai, et une suite qui mesurerait des fréquences de critique coûterait
## plus qu'elle ne dirait.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## LE MATÉRIEL D'ESSAI
## ==============================================================================

## Un objet ÉQUIPÉ : la fiche ne lit que son `equipement`, donc on l'y met directement — c'est le dictionnaire
## des emplacements, celui que remplit `equiper_item`.
func _equiper(fiche: FicheEntite, nom: String, resistance: int) -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = nom
	objet.resistance_critique = resistance
	fiche.equipement[GameConstants.SlotType.AUCUN] = objet
	return objet


## Un effet QUI S'APPLIQUE (un état porté) : c'est par lui qu'un don, une classe ou un sort accordent la
## résistance, comme pour tous les autres bonus.
func _poser_un_effet(fiche: FicheEntite, resistance: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.AUCUN
	effet.resistance_critique = resistance
	fiche.etats_actifs.append({
		"nom": "Effet d'essai", "statut": "", "effet": effet, "tours_restants": -1, "valeur": 0,
	})
	return effet


func _cible() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Cible d'essai"
	return fiche


## ==============================================================================
## 1. LE TOTAL VIENT DES OBJETS ET DES EFFETS
## ==============================================================================

func test_un_objet_equipe_donne_sa_resistance() -> void:
	_debut("Un objet équipé donne sa résistance au critique")

	var cible := _cible()
	_egal(cible.get_resistance_au_critique(), 0, "Sans rien, la fiche n'en a aucune")
	_equiper(cible, "Armure d'essai", 40)
	_egal(cible.get_resistance_au_critique(), 40, "L'objet équipé compte")

	_fin("Un objet équipé donne sa résistance au critique")


func test_un_effet_s_ajoute_a_l_objet() -> void:
	_debut("Les objets et les effets s'additionnent")

	var cible := _cible()
	_equiper(cible, "Armure d'essai", 40)
	_poser_un_effet(cible, 40)
	_egal(cible.get_resistance_au_critique(), 80, "Les deux sources s'ajoutent")

	_fin("Les objets et les effets s'additionnent")


func test_le_total_est_plafonne_a_cent() -> void:
	_debut("Le total ne dépasse jamais 100 %")

	var cible := _cible()
	_equiper(cible, "Armure d'essai", 60)
	_poser_un_effet(cible, 60)
	_egal(cible.get_resistance_au_critique(), 100, "Le plafond tient, comme pour toute résistance en pour cent")

	_fin("Le total ne dépasse jamais 100 %")


## ==============================================================================
## 2. LA PORTE QUI DÉCIDE D'ANNULER
## ==============================================================================

func test_sans_resistance_le_critique_n_est_jamais_annule() -> void:
	_debut("Sans résistance, la porte refuse sans tirer de dé")

	var regles := ReglesD20.new()
	_verifier(not regles.le_critique_est_annule(_cible()), "Une fiche sans résistance ne l'annule pas")
	_verifier(not regles.le_critique_est_annule(null), "…et une cible absente non plus")

	_fin("Sans résistance, la porte refuse sans tirer de dé")


func test_cent_pour_cent_annule_toujours() -> void:
	_debut("À 100 %, le critique est toujours annulé")

	var cible := _cible()
	_equiper(cible, "Armure d'essai", 100)
	var regles := ReglesD20.new()
	_verifier(regles.le_critique_est_annule(cible), "Une résistance pleine annule à tous les coups")

	_fin("À 100 %, le critique est toujours annulé")
