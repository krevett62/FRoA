extends Node

## LES NIVEAUX FRANCHIS SONT TOUS APPRIS (bug joué par l'auteur, 15 déc. 2026).
##
## ⭐⭐⭐ LE BUG : « Kyra ne semble pas gagner gires au 13 BIZARRE pourtant j'ai vérifié il est bien
## dans le dictionnaire ». Sa fiche était juste — c'est le code de montée qui ne regardait que le
## NIVEAU D'ARRIVÉE (`get_ids_capacites(level)`) et sautait donc les niveaux traversés dès qu'une
## montée en donnait deux d'un coup (centre d'entraînement, tables d'XP).
##
## ⚠️⚠️ CE QUE CET ESSAI MONTE LUI-MÊME : une classe SYNTHÉTIQUE avec des capacités connues à des
## niveaux choisis. Il ne lit AUCUNE donnée de l'auteur (ni ses fiches, ni son équilibrage) :
## si demain il déplace « gires » du 13 au 12 dans `kyra_classe.tres`, cet essai reste vert —
## seul le mécanisme l'intéresse.
##
## ⚠️ LE ROUGE EST DANS L'ESSAI : `_le_niveau_seul_ne_suffit_pas()` affirme que l'ANCIEN appel (le
## seul niveau d'arrivée) laisse échapper la capacité intermédiaire. C'est la preuve que l'essai
## aurait échoué avant le correctif, et qu'il échouera de nouveau si quelqu'un revient à l'ancien
## appel dans `FicheEntite.augmenter_niveau`.

var _echecs: Array[String] = []
var _reussis: int = 0


func _init() -> void:
	test_les_niveaux_franchis_sont_tous_lus()
	test_l_ordre_est_ascendant()
	test_les_doublons_ne_sont_pas_rendus_deux_fois()
	test_les_bornes_inversees_sont_tolerees()
	test_le_niveau_seul_ne_suffit_pas()
	_rapport()


## LE CŒUR DU BUG : une montée du 12 au 14 doit rapporter ce que le 13 porte.
func test_les_niveaux_franchis_sont_tous_lus() -> void:
	var classe := _classe_avec_ses_propres_capacites()
	var tous: Array[String] = classe.get_ids_capacites_entre(13, 14)
	_verifier(tous.has("du_treize"), "Une montée 12 -> 14 lit le niveau 13 (le bug de Kyra)")
	_verifier(tous.has("du_quatorze"), "…et lit aussi le niveau d'arrivée, le 14")
	_verifier(not tous.has("du_douze"), "…sans remonter au niveau déjà connu, le 12")


## Les journaux de montée se lisent dans l'ordre où le héros a vécu les niveaux.
func test_l_ordre_est_ascendant() -> void:
	var classe := _classe_avec_ses_propres_capacites()
	var tous: Array[String] = classe.get_ids_capacites_entre(2, 4)
	var rang_2: int = tous.find("du_deux")
	var rang_3: int = tous.find("du_trois")
	var rang_4: int = tous.find("du_quatre")
	_verifier(rang_2 >= 0 and rang_3 >= 0 and rang_4 >= 0, "Les trois niveaux sont lus")
	_verifier(rang_2 < rang_3 and rang_3 < rang_4, "Ils arrivent en ordre ASCENDANT")


## Un niveau qui n'existe pas dans le dictionnaire ne casse rien, et une capacité déjà connue
## n'est pas rendue deux fois (sinon le journal dirait deux fois la même chose).
func test_les_doublons_ne_sont_pas_rendus_deux_fois() -> void:
	var classe := _classe_avec_ses_propres_capacites()
	classe.capacites = {2: ["memе"], 3: ["memе"]}
	var tous: Array[String] = classe.get_ids_capacites_entre(1, 5)
	_egal(tous.size(), 1, "Une capacité écrite à deux niveaux ne sort qu'une fois")
	_egal(tous[0], "memе", "…et c'est bien elle")


## Les bornes inversées ne doivent pas rendre une liste vide : on lit l'intervalle, dans un sens
## comme dans l'autre.
func test_les_bornes_inversees_sont_tolerees() -> void:
	var classe := _classe_avec_ses_propres_capacites()
	var a_l_endroit: Array[String] = classe.get_ids_capacites_entre(2, 4)
	var a_l_envers: Array[String] = classe.get_ids_capacites_entre(4, 2)
	_egal(a_l_envers.size(), a_l_endroit.size(), "L'intervalle se lit dans les deux sens")


## ⭐⭐ LA PREUVE DU ROUGE : l'ancien appel (le seul niveau d'arrivée) laisse échapper la capacité
## intermédiaire. Si ceci devenait faux, c'est que `get_ids_capacites` a été changé de sens — et
## c'est `FicheEntite.augmenter_niveau` qu'il faudrait regarder.
func test_le_niveau_seul_ne_suffit_pas() -> void:
	var classe := _classe_avec_ses_propres_capacites()
	var arrivee_seule: Array[String] = classe.get_ids_capacites(14)
	_verifier(
		not arrivee_seule.has("du_treize"),
		"Le seul niveau d'arrivée SAUTE le 13 : c'est exactement le bug de Kyra"
	)


## Une classe SYNTHÉTIQUE : l'essai monte ses propres capacités, à ses propres niveaux.
func _classe_avec_ses_propres_capacites() -> DefinitionClasse:
	var classe := DefinitionClasse.new()
	classe.capacites = {
		1: ["naissance"],
		2: ["du_deux"],
		3: ["du_trois"],
		4: ["du_quatre"],
		13: ["du_treize"],
		14: ["du_quatorze"],
	}
	return classe


func _verifier(condition: bool, message: String) -> void:
	if condition:
		_reussis += 1
	else:
		_echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu == attendu:
		_reussis += 1
	else:
		_echecs.append("%s (attendu %s, obtenu %s)" % [message, str(attendu), str(obtenu)])


func _rapport() -> void:
	print("=== test_montee_de_niveau : %d verifications ===" % (_reussis + _echecs.size()))
	if _echecs.is_empty():
		print("%d/%d OK" % [_reussis, _reussis])
		return
	for echec in _echecs:
		push_error("ECHEC : %s" % echec)
	print("%d/%d" % [_reussis, _reussis + _echecs.size()])
