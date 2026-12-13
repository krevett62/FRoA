class_name ReglesTactiques
extends RefCounted

## ⭐⭐⭐ CE QU'UNE CRÉATURE APPORTE AU PLATEAU, ET DANS QUEL ORDRE ON JOUE (13 déc. 2026).
##
## Deux questions, et pas une de plus : ce que le plateau a besoin de savoir d'une fiche pour l'y poser et l'y
## faire marcher, et la FILE D'INITIATIVE — celle du crawler, mot pour mot.
##
## ⚠️ CE FICHIER NE CONNAÎT AUCUN ÉCRAN : ni le combat actuel, ni la scène tactique. C'est ce qui permet de
## l'éprouver sans monter quoi que ce soit, et c'est aussi ce qui fait que les deux écrans joueront le même
## jeu plutôt que deux ressemblances.

## ==============================================================================
## CE QUE LA FICHE DONNE AU PLATEAU
## ==============================================================================

## COMBIEN DE CASES CETTE CRÉATURE PARCOURT DANS SON TOUR (voir PlateauTactique.cases_accessibles).
##
## ⭐ Sa vitesse d'abord (`FicheEntite.vitesse_cases`, des cases par round) ; à défaut — et c'est le cas de
## TOUS les personnages d'aujourd'hui, qui ne l'écrivent pas —, la valeur de départ du jeu
## (`GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT`). C'est la règle du zéro : 0 veut dire « je ne dis rien ».
##
## ⚠️ ON NE PREND QUE LES CASES ENTIÈRES : une vitesse de 2,5 donne deux points de mouvement, parce qu'une
## demi-case ne fait pas un pas. Le jour où l'auteur voudra des demi-cases, c'est ici, et à un seul endroit.
static func points_de_mouvement(creature: FicheEntite) -> int:
	if creature == null:
		return 0
	if creature.vitesse_cases > 0.0:
		return int(creature.vitesse_cases)
	return GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT


## LA PLACE QUE CETTE CRÉATURE OCCUPE SUR LA GRILLE, en cases — le gabarit de sa fiche (voir
## `GameConstants.cases_du_gabarit`, la seule table). Une créature sans fiche tient sur une case.
static func taille(creature: FicheEntite) -> Vector2i:
	if creature == null:
		return Vector2i.ONE
	return GameConstants.cases_du_gabarit(creature.gabarit)


## L'IMAGE QUI LA REPRÉSENTE SUR LE PLATEAU : son sprite de carte d'abord (`FicheEntite.sprite`, celui des
## monstres), son portrait à défaut (`get_portrait()`, celui des héros et des créatures sans sprite de carte).
## Nulle quand la fiche n'a ni l'un ni l'autre — et un écran affiche alors son vide, comme partout.
static func image_de(creature: FicheEntite) -> Texture2D:
	if creature == null:
		return null
	if creature.sprite != null:
		return creature.sprite
	return creature.get_portrait()


## ==============================================================================
## LA FILE D'INITIATIVE (celle du crawler, mot pour mot)
## ==============================================================================

## L'ORDRE DU TOUR : tous les combattants, du plus vif au plus lent.
##
## ⭐⭐⭐ C'EST LA RÈGLE DU CRAWLER, DÉPLACÉE, PAS UNE SECONDE RÈGLE : l'écran de combat fait exactement ceci
## (`Scenes/Battle/combat.gd::_generer_ordre_initiative`, qui délègue maintenant). Le jet lui-même appartient
## au SYSTÈME de règles (`ReglesD20` : 1d20 + Dextérité + initiative ; `ReglesD100` : Agilité + une marge
## tirée de l'Agilité maximale) — cet écran-ci ne l'écrit pas, et le combat tactique non plus.
##
## ⚠️ `agilite_maximale` est la plus haute Agilité EN PRÉSENCE, tous camps confondus : le d100 en tire sa
## marge, le d20 l'ignore. Elle se calcule UNE fois pour tout le combat, ici.
##
## ⚠️ À VALEUR ÉGALE, L'ORDRE N'EST PAS GARANTI (le tri de Godot ne l'est pas), et c'est déjà le cas
## aujourd'hui en combat : deux créatures à la même initiative peuvent passer dans un ordre ou dans l'autre.
static func ordre_initiative(combattants: Array[FicheEntite], regles: ReglesCombat) -> Array[FicheEntite]:
	var tous: Array[FicheEntite] = []
	for combattant in combattants:
		if combattant != null:
			tous.append(combattant)

	var agilite_maximale := 0
	for c in tous:
		agilite_maximale = maxi(agilite_maximale, c.get_stat_totale("agilite"))

	var jets: Dictionary = {}
	for c in tous:
		jets[c] = regles.jet_initiative(c, agilite_maximale)

	tous.sort_custom(func(a, b): return jets[a] > jets[b])
	return tous
