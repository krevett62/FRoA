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


## ⭐⭐⭐ LES CASES QU'UNE FORME COUVRE, à partir de son ORIGINE (la case visée) et de son CÔTÉ en cases.
##
## C'est la lecture que ce projet fait des quatre formes de D&D 4e, à la demande de l'auteur (14 déc. 2026 :
## « single, blast, burst et wall (regarde la 4ème édition de d&d) »). Elle est écrite UNE fois, ici : l'écran
## qui surligne une zone et le pouvoir qui la frappe lisent donc la même, et le jour où l'une change, l'autre
## suit.
##
##   • SINGLE — la seule case visée ;
##   • BURST — un carré CENTRÉ sur la case visée : un burst 2 couvre deux cases dans chaque direction, donc un
##     carré de 5 × 5 (2 × taille + 1 de côté) ;
##   • BLAST — un carré de `taille` de côté, posé CONTRE le lanceur et s'étendant VERS la case visée : c'est la
##     « close blast 3 » de 4e, qui part de celui qui la lance. Sa largeur est centrée sur le lanceur ; pour un
##     côté pair elle penche d'une case du côté négatif — une convention, et une seule ;
##   • WALL — une LIGNE de `taille` cases, du lanceur vers la case visée, la première posée JUSTE À CÔTÉ de lui.
##
## ⚠️ UNE TAILLE DE 0 VEUT DIRE « je ne dis rien », la convention du projet : la forme retombe alors sur SINGLE,
## c'est-à-dire UNE case — exactement ce que faisait toute capacité avant que ces formes existent.
## ⚠️ RIEN N'EST ÉCRÊTÉ ICI : la règle rend les cases de la forme, même celles qui tombent hors du plateau.
## C'est l'écran, qui connaît la carte, qui garde ce qui s'y trouve (voir PlateauTactique.est_dans_la_carte) —
## une règle de grille n'a pas à savoir où la grille s'arrête, et c'est ce qui permet de l'éprouver seule.
@warning_ignore("integer_division")
static func cases_d_une_forme(
	forme: GameConstants.FormeDeZone,
	taille: int,
	origine: Vector2i,
	lanceur: Vector2i = Vector2i(-1, -1)
) -> Array[Vector2i]:
	var cases: Array[Vector2i] = []
	if taille <= 0 or forme == GameConstants.FormeDeZone.SINGLE:
		cases.append(origine)
		return cases
	match forme:
		GameConstants.FormeDeZone.BURST:
			for y in range(origine.y - taille, origine.y + taille + 1):
				for x in range(origine.x - taille, origine.x + taille + 1):
					cases.append(Vector2i(x, y))
		GameConstants.FormeDeZone.BLAST:
			var pas := _pas_d_une_direction(lanceur, origine)
			# Le PERPENDICULAIRE du pas : (dy, dx) — la largeur du carré se compte là, et de part et d'autre.
			var travers := Vector2i(pas.y, pas.x)
			var debut := lanceur + pas
			var gauche := -(taille / 2)
			for i in range(taille):
				for j in range(gauche, gauche + taille):
					cases.append(debut + pas * i + travers * j)
		GameConstants.FormeDeZone.WALL:
			var pas := _pas_d_une_direction(lanceur, origine)
			for i in range(1, taille + 1):
				cases.append(lanceur + pas * i)
		_:
			cases.append(origine)
	return cases


## LE PAS D'UNE DIRECTION : l'axe DOMINANT du trajet du lanceur vers la case visée, et son signe. Les formes qui
## partent DE soi — le blast, le mur — en ont besoin, et une seule fonction le dit pour les deux.
##
## ⚠️ Un clic SUR le lanceur n'a aucune direction : on prend alors l'axe des X vers la droite. Cela vaut mieux
## qu'une case vide ou qu'une erreur, et le cas ne se présente qu'à qui se vise soi-même.
static func _pas_d_une_direction(lanceur: Vector2i, origine: Vector2i) -> Vector2i:
	var ecart := origine - lanceur
	if ecart.x != 0 and absi(ecart.x) >= absi(ecart.y):
		return Vector2i(1 if ecart.x > 0 else -1, 0)
	if ecart.y != 0:
		return Vector2i(0, 1 if ecart.y > 0 else -1)
	return Vector2i(1, 0)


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
