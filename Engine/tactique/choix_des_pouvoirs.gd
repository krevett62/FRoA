class_name ChoixDesPouvoirs

## Ce qui décide qu'un monstre lance un pouvoir. Deux questions séparées :
##   ① VAUT-IL LA PEINE DE LANCER CE POUVOIR ICI ? (la règle des zones, et celle des alliés, ci-dessous) ;
##   ② LEQUEL PRÉFÉRER ? (le poids d'IA, corrigé par la posture de la créature — voir PrefererUnPouvoir).
##
## La règle des zones :
##   • aucune créature alliée touchée ⇒ FEU VERT, toujours ;
##   • des alliés touchés             ⇒ il faut que les ennemis pèsent 75 % des touchés, et chaque allié
##                                      RÉSISTANT au type de dégâts en vaut 0 ;
##   • aucune cible du tout           ⇒ rien à faire, un pouvoir de zone dans le vide ne sert à rien.

## Le pourcentage de touchés qui doit être ennemi pour qu'une zone qui touche des alliés soit lancée quand même.
const PART_ENNEMIE_EXIGEE: float = 75.0


## Ce pouvoir vaut-il la peine d'être lancé sur cette zone ? `ennemis_touches` et `allies_touches` sont ce que
## la zone attraperait ; `allies_resistants` est le nombre de ces alliés qui RÉSISTENT au type de dégâts du
## pouvoir — ils ne comptent donc pas contre lui, mais ne sont jamais une raison de lancer : ils cessent
## seulement de peser contre.
static func vaut_la_peine(ennemis_touches: int, allies_touches: int, allies_resistants: int = 0) -> bool:
	if ennemis_touches <= 0:
		return false
	var allies_qui_comptent := maxi(0, allies_touches - maxi(0, allies_resistants))
	if allies_qui_comptent <= 0:
		return true
	var total := float(ennemis_touches + allies_qui_comptent)
	return float(ennemis_touches) * 100.0 / total >= PART_ENNEMIE_EXIGEE


## Le ratio de touchés ennemis, en POUR CENT. Rend -1 quand rien n'est touché (il n'y a pas de ratio).
static func part_ennemie(ennemis_touches: int, allies_touches: int, allies_resistants: int = 0) -> float:
	var allies_qui_comptent := maxi(0, allies_touches - maxi(0, allies_resistants))
	var total := ennemis_touches + allies_qui_comptent
	if total <= 0:
		return -1.0
	return float(ennemis_touches) * 100.0 / float(total)


## Le jugement complet du lanceur : il ne regarde pas une cible mais ce que la LANCE toucherait, et sur QUI.
## Rend vrai quand le pouvoir vaut le coup (que des ennemis, ou 75 % en faveur des ennemis, plus la faveur
## des alliés résistants).
static func vaut_la_peine_pour(ennemis: Array[FicheEntite], allies: Array[FicheEntite], type_degat: GameConstants.TypeDegats) -> bool:
	var resistants := 0
	for allie in allies:
		if allie != null and resiste_un_allie(allie, type_degat):
			resistants += 1
	return vaut_la_peine(ennemis.size(), allies.size(), resistants)


## La résistance se lit sur la fiche, dans son dictionnaire `resistances` : la CLÉ est un `TypeDegats`, la
## VALEUR un POUR CENT (voir FicheEntite : « 50 = la moitié encaissée »). Est RÉSISTANT celui qui en prend
## MOINS que les autres : toute valeur strictement positive (100 ou plus est une immunité, les valeurs
## négatives sont des vulnérabilités).
## Les clés sont écrites en ENTIERS dans les .tres et l'énuméré l'est aussi à l'exécution : on interroge donc
## les deux formes, sans supposer laquelle répond.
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


## Où poser la zone : la case qui rentabilise le plus (cibler le maximum d'ennemis). Dans l'écran classique
## ces pouvoirs prenaient le groupe ENTIER : viser large est fidèle à l'esprit du jeu.
##
## `candidats` est ce que l'écran a le droit de proposer — une entrée par zone POSSIBLE (voir la forme et sa
## taille : `ReglesTactiques.cases_d_une_forme`), chacune comptant ce qu'elle toucherait : ses ennemis, ses
## alliés, et parmi ces alliés ceux qui RÉSISTENT au type de dégâts du pouvoir.
##
## Le choix, dans cet ordre, et strictement déterministe (deux parties identiques donnent la même décision) :
##   1. le PLUS D'ENNEMIS touchés ;
##   2. à égalité, le MOINS D'ALLIÉS qui comptent (un allié résistant ne compte pas : il encaisse) ;
##   3. à égalité parfaite, le PREMIER candidat — l'écran les propose dans un ordre fixe.
## Rend -1 quand AUCUN placement ne vaut le coup : la créature ne lance pas sa zone dans le vide, et ne la
## pose pas sur les siens.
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
