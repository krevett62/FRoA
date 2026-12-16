extends Node

## ⭐⭐⭐ LA RÈGLE DES ZONES DE L'AUTEUR (16 déc. 2026), mot pour mot : « si celui-ci ne touche que les ennemis
## aucun problème… si celui-ci touche tout le monde elle pèse le ratio alliés/ennemis touchés s'il est
## favorable à 75 % pourquoi pas lancer malgré tout (encore plus si jamais ses alliés sont résistants aux
## dégâts de ce pouvoir !) ».
##
## ⚠️⚠️ CE QUE CET ESSAI ÉPROUVE, ET RIEN DE PLUS : que des ennemis touchés = feu vert ; des alliés touchés =
## il faut que les ennemis pèsent 75 % des touchés ; un allié RÉSISTANT cesse de peser contre ; et pas de
## cible du tout = on ne lance pas dans le vide. Il monte ses nombres lui-même : il ne lit aucun .tres.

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


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ « SI ÇA NE TOUCHE QUE LES ENNEMIS, AUCUN PROBLÈME » : le feu vert est inconditionnel, quel que soit le
## nombre — un seul ennemi suffit, cent aussi.
func test_que_des_ennemis_feu_vert() -> void:
	_debut("que des ennemis : feu vert")
	_verifier(ChoixDesPouvoirs.vaut_la_peine(1, 0), "un seul ennemi touché suffit")
	_verifier(ChoixDesPouvoirs.vaut_la_peine(9, 0), "et un groupe entier aussi")
	_egal(ChoixDesPouvoirs.part_ennemie(4, 0), 100.0, "que des ennemis : 100 %")
	_fin("que des ennemis : feu vert")


## ⭐⭐⭐ LE RATIO, ET SON SEUIL : c'est la règle de l'auteur — 75 % en faveur des ennemis, pas moins. Trois
## ennemis pour un allié passe (75 %), deux pour un ne passe pas (66 %).
func test_le_ratio_et_son_seuil() -> void:
	_debut("le ratio et son seuil")
	var seuil := ChoixDesPouvoirs.PART_ENNEMIE_EXIGEE
	_egal(seuil, 75.0, "le seuil demandé par l'auteur est bien de 75 %")
	_verifier(ChoixDesPouvoirs.vaut_la_peine(3, 1), "trois ennemis pour un allié : ça vaut le coup (75 %)")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(2, 1), "deux ennemis pour un allié : non (66 %)")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(1, 1), "moitié-moitié : non")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(1, 3), "un ennemi dans un groupe d'alliés : non")
	_egal(ChoixDesPouvoirs.part_ennemie(1, 3), 25.0, "un ennemi sur quatre touchés : 25 %")
	_fin("le ratio et son seuil")


## ⭐⭐ « ENCORE PLUS SI SES ALLIÉS SONT RÉSISTANTS » : un allié qui résiste au type de dégâts du pouvoir cesse
## de compter contre lui — il ne devient jamais une RAISON de lancer, seulement un poids en moins.
func test_les_allies_resistants_ne_pesent_pas() -> void:
	_debut("les alliés résistants ne pèsent pas")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(1, 1), "sans résistance, un ennemi pour un allié : non")
	_verifier(ChoixDesPouvoirs.vaut_la_peine(1, 1, 1),
		"le même allié RÉSISTANT : ça vaut le coup")
	_verifier(ChoixDesPouvoirs.vaut_la_peine(1, 3, 3),
		"trois alliés, tous résistants : ça vaut le coup")
	_egal(ChoixDesPouvoirs.part_ennemie(1, 3, 3), 100.0, "…et le ratio le dit : 100 %")
	_fin("les alliés résistants ne pèsent pas")


## ⚠️ RIEN À TOUCHER = RIEN À FAIRE : un pouvoir de zone dans le vide ne sert à rien, même s'il ne touche
## personne du groupe. C'est la seule façon de refuser quand aucun allié ne pèse contre.
func test_rien_a_toucher_rien_a_faire() -> void:
	_debut("rien à toucher, rien à faire")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(0, 0), "aucune cible : on ne lance pas")
	_verifier(not ChoixDesPouvoirs.vaut_la_peine(0, 2), "que des alliés touchés : on ne lance pas")
	_egal(ChoixDesPouvoirs.part_ennemie(0, 0), -1.0, "aucun touché : il n'y a pas de ratio")
	_egal(ChoixDesPouvoirs.part_ennemie(0, 2), 0.0, "que des alliés : 0 % d'ennemis")
	_fin("rien à toucher, rien à faire")


## ==============================================================================
## OÙ POSER LA ZONE (l'écran propose, la règle choisit)
## ==============================================================================

func _candidat(ennemis: int, allies: int, allies_resistants: int = 0) -> Dictionary:
	return {"ennemis": ennemis, "allies": allies, "allies_resistants": allies_resistants}


## ⭐⭐⭐ « ON CHERCHE À CIBLER LE MAXIMUM D'ENNEMIS POUR RENTABILISER » : entre plusieurs placements possibles,
## c'est celui qui prend le plus d'ennemis — même s'il en prend aussi un de plus.
func test_la_zone_la_plus_rentable() -> void:
	_debut("la zone la plus rentable")
	var candidats: Array = [_candidat(1, 0), _candidat(4, 0), _candidat(2, 0)]
	_egal(ChoixDesPouvoirs.meilleure_zone(candidats), 1, "elle prend le placement qui touche 4 ennemis")
	_egal(ChoixDesPouvoirs.meilleure_zone([_candidat(0, 0), _candidat(3, 0)]), 1, "…et 3 vaut mieux que rien")
	_fin("la zone la plus rentable")


## ⚠️⚠️ LA RÈGLE PASSE AVANT LA GOURMANDISE : un placement qui touche 5 ennemis mais 4 alliés est REFUSÉ
## (55 %), même s'il est le plus gros — c'est celui qui touche un peu moins d'ennemis qui est choisi.
func test_la_regle_passe_avant_la_gourmandise() -> void:
	_debut("la règle passe avant la gourmandise")
	var gros_mais_laid: Array = [_candidat(4, 0), _candidat(5, 4)]
	_egal(ChoixDesPouvoirs.meilleure_zone(gros_mais_laid), 0,
		"5 ennemis avec 4 alliés (55 %) est refusé : elle prend le placement propre")
	var juste_assez: Array = [_candidat(2, 0), _candidat(6, 2)]
	_egal(ChoixDesPouvoirs.meilleure_zone(juste_assez), 1,
		"6 ennemis pour 2 alliés, c'est 75 % : celui-là passe")
	_fin("la règle passe avant la gourmandise")


## ⚠️ AUCUN PLACEMENT QUI VAUT LE COUP : elle renonce (rend -1) au lieu de viser les siens.
func test_elle_renonce_si_rien_ne_vaut_le_coup() -> void:
	_debut("elle renonce si rien ne vaut le coup")
	_egal(ChoixDesPouvoirs.meilleure_zone([]), -1, "aucun placement proposé : elle renonce")
	_egal(ChoixDesPouvoirs.meilleure_zone([_candidat(0, 0), _candidat(0, 3)]), -1,
		"que du vide et que des alliés : elle renonce")
	_egal(ChoixDesPouvoirs.meilleure_zone([_candidat(1, 3)]), -1,
		"un ennemi pour trois alliés (25 %) : elle renonce")
	_fin("elle renonce si rien ne vaut le coup")


## ⭐⭐ À ÉGALITÉ D'ENNEMIS, LE MOINS D'ALLIÉS QUI COMPTENT — et un allié RÉSISTANT ne compte pas. À égalité
## parfaite, le PREMIER placement proposé l'emporte : deux parties identiques donnent la même décision.
func test_a_egalite_le_moins_d_allies() -> void:
	_debut("à égalité, le moins d'alliés")
	var resistant: Array = [_candidat(3, 1), _candidat(3, 0)]
	_egal(ChoixDesPouvoirs.meilleure_zone(resistant), 1,
		"trois ennemis des deux côtés : elle préfère celui qui ne touche aucun allié")
	var meme_nombre: Array = [_candidat(3, 1), _candidat(3, 1)]
	_egal(ChoixDesPouvoirs.meilleure_zone(meme_nombre), 0, "à égalité parfaite, le premier proposé")
	var avec_resistant: Array = [_candidat(4, 2, 0), _candidat(4, 2, 2)]
	_egal(ChoixDesPouvoirs.meilleure_zone(avec_resistant), 1,
		"même nombre d'ennemis, mais deux alliés qui RÉSISTENT : ceux-là ne pèsent pas")
	_fin("à égalité, le moins d'alliés")
