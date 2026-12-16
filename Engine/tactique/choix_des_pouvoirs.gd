class_name ChoixDesPouvoirs

## ⭐⭐⭐ CE QUI DÉCIDE QU'UN MONSTRE LANCE UN POUVOIR (demande de l'auteur, 16 déc. 2026).
##
## Deux questions, et elles sont SÉPARÉES :
##   ① VAUT-IL LA PEINE DE LANCER CE POUVOIR ICI ? (la règle des zones, et celle des alliés — ci-dessous) ;
##   ② LEQUEL PRÉFÉRER ? (le poids d'IA, corrigé par la posture de la créature — voir PrefererUnPouvoir).
##
## ⚠️⚠️ LA RÈGLE DES ZONES, MOT POUR MOT DE L'AUTEUR : « si celui-ci ne touche que les ennemis aucun problème…
## si celui-ci touche tout le monde elle pèse le ratio alliés/ennemis touchés s'il est favorable à 75 %
## pourquoi pas lancer malgré tout (encore plus si jamais ses alliés sont résistants aux dégâts de ce
## pouvoir !) ».
##   • aucune créature alliée touchée         ⇒ FEU VERT, toujours ;
##   • des alliés touchés                     ⇒ il faut que les ennemis pèsent 75 % des touchés,
##                                              et chaque allié RÉSISTANT au type de dégâts en vaut 0 ;
##   • aucune cible du tout                   ⇒ rien à faire, un pouvoir de zone dans le vide ne sert à rien.

## Le pourcentage de touchés qui doit être ennemi pour qu'une zone qui touche des alliés soit lancée quand même.
const PART_ENNEMIE_EXIGEE: float = 75.0


## ⭐⭐⭐ VAUT-IL LA PEINE DE LANCER CE POUVOIR SUR CETTE ZONE ? `ennemis_touches` et `allies_touches` sont ce
## que la zone attraperait ; `allies_resistants` est le nombre de ces alliés qui RÉSISTENT au type de dégâts du
## pouvoir (l'auteur : « encore plus si ses alliés sont résistants ») — ils ne comptent donc pas contre lui.
## ⚠️ Un allié résistant ne compte pas non plus COMME TOUCHÉ, mais ne devient jamais une raison de lancer : il
## ne fait que cesser de peser contre.
static func vaut_la_peine(ennemis_touches: int, allies_touches: int, allies_resistants: int = 0) -> bool:
	if ennemis_touches <= 0:
		return false
	var allies_qui_comptent := maxi(0, allies_touches - maxi(0, allies_resistants))
	if allies_qui_comptent <= 0:
		return true
	var total := float(ennemis_touches + allies_qui_comptent)
	return float(ennemis_touches) * 100.0 / total >= PART_ENNEMIE_EXIGEE


## ⭐⭐ LE NOMBRE DE TOUCHÉS, ET LE RATIO, EN POUR CENT — c'est ce que l'écran de débug affichera un jour pour
## expliquer un choix, et ce que l'essai éprouve. Rend -1 quand rien n'est touché (il n'y a pas de ratio).
static func part_ennemie(ennemis_touches: int, allies_touches: int, allies_resistants: int = 0) -> float:
	var allies_qui_comptent := maxi(0, allies_touches - maxi(0, allies_resistants))
	var total := ennemis_touches + allies_qui_comptent
	if total <= 0:
		return -1.0
	return float(ennemis_touches) * 100.0 / float(total)


## ⭐⭐⭐ LE JUGEMENT COMPLET DU LANCEUR : il ne regarde pas une cible, mais ce que la LANCE toucherait, et sur
## QUI. Rend vrai quand le pouvoir vaut le coup — les deux cas de l'auteur (que des ennemis, ou 75 % en
## faveur des ennemis) plus la faveur des alliés résistants.
static func vaut_la_peine_pour(ennemis: Array[FicheEntite], allies: Array[FicheEntite], type_degat: GameConstants.TypeDegats) -> bool:
	var resistants := 0
	for allie in allies:
		if allie != null and resiste_un_allie(allie, type_degat):
			resistants += 1
	return vaut_la_peine(ennemis.size(), allies.size(), resistants)


## ⚠️ LA RÉSISTANCE SE LIT SUR LA FICHE, dans son dictionnaire `resistances` : la CLÉ est un `TypeDegats`, la
## VALEUR un POUR CENT (voir FicheEntite : « 50 = la moitié encaissée »). Un allié RÉSISTANT est donc celui qui
## en prend MOINS que les autres — toute valeur strictement positive ; 100 ou plus est une immunité, et les
## valeurs négatives sont des VULNÉRABILITÉS (elles ne protègent de rien, bien au contraire).
## ⚠️ Les clés sont écrites en ENTIERS dans les .tres et l'énuméré l'est aussi à l'exécution : on interroge donc
## les deux formes, sans jamais supposer laquelle répond.
static func resiste_un_allie(cible: FicheEntite, type_degat: GameConstants.TypeDegats) -> bool:
	if cible == null:
		return false
	var table: Dictionary = cible.resistances
	if table.is_empty():
		return false
	var part := 0
	if table.has(type_degat):
		part = int(table[type_degat])
	elif table.has(int(type_degat)):
		part = int(table[int(type_degat)])
	return part > 0


## ⭐⭐⭐ OÙ POSER LA ZONE : LA CASE QUI RENTABILISE LE PLUS (demande de l'auteur, 16 déc. 2026 : « on cherche à
## cibler le maximum d'ennemis pour rentabiliser »). Il rappelle d'ailleurs que dans l'écran classique ces
## pouvoirs prenaient le groupe ENTIER : viser large est donc fidèle à l'esprit du jeu, pas une faveur faite au
## monstre.
##
## `candidats` est ce que l'écran a le droit de proposer — une entrée par zone POSSIBLE (voir la forme et sa
## taille : `ReglesTactiques.cases_d_une_forme`), chacune comptant ce qu'elle toucherait : ses ennemis, ses
## alliés, et parmi ces alliés ceux qui RÉSISTENT au type de dégâts du pouvoir.
##
## LE CHOIX, DANS CET ORDRE, et il est strictement déterministe (aucun hasard : deux parties identiques donnent
## la même décision) :
##   1. le PLUS D'ENNEMIS touchés — c'est la rentabilité que l'auteur demande ;
##   2. à égalité, le MOINS D'ALLIÉS qui comptent (un allié résistant ne compte pas : il encaisse) ;
##   3. à égalité parfaite, le PREMIER candidat — l'écran les propose dans un ordre fixe.
## Rend -1 quand AUCUN placement ne vaut le coup : la créature ne lance pas sa zone dans le vide, et ne la pose
## pas sur les siens.
static func meilleure_zone(candidats: Array) -> int:
	var meilleur := -1
	var meilleurs_ennemis := 0
	var moins_d_allies := 0
	for i in range(candidats.size()):
		var candidat: Dictionary = candidats[i]
		var ennemis := int(candidat.get("ennemis", 0))
		var allies := int(candidat.get("allies", 0))
		var resistants := int(candidat.get("allies_resistants", 0))
		if not vaut_la_peine(ennemis, allies, resistants):
			continue
		var allies_qui_comptent := maxi(0, allies - maxi(0, resistants))
		if meilleur == -1 or ennemis > meilleurs_ennemis:
			meilleur = i
			meilleurs_ennemis = ennemis
			moins_d_allies = allies_qui_comptent
			continue
		if ennemis == meilleurs_ennemis and allies_qui_comptent < moins_d_allies:
			meilleur = i
			moins_d_allies = allies_qui_comptent
	return meilleur
