class_name ChoixDesPouvoirs

## ⭐⭐⭐ CE QUI DÉCIDE QU'UN MONSTRE LANCE UN POUVOIR (demande de l'auteur, 19 déc. 2026).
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
		if allie != null and _resiste_a(allie, type_degat):
			resistants += 1
	return vaut_la_peine(ennemis.size(), allies.size(), resistants)


## ⚠️ LA RÉSISTANCE SE DEMANDE À LA FICHE, jamais à une table locale : c'est elle qui sait ce qu'elle absorbe,
## et une immunité n'est jamais comptée deux fois. Tant que les fiches n'en déclarent pas, personne ne résiste
## et la règle dégénère proprement en « 75 % d'ennemis ».
static func _resiste_a(cible: FicheEntite, type_degat: GameConstants.TypeDegats) -> bool:
	if cible == null:
		return false
	if cible.has_method("resiste_a"):
		return bool(cible.call("resiste_a", type_degat))
	return false
