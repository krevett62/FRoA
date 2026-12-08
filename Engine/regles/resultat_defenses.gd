class_name ResultatDefenses
extends RefCounted

## Ce qu'une cible encaisse VRAIMENT, et ce que son ABSORPTION transforme en soins.
## Même contrat que ResultatAttaque : les règles calculent, l'appelant applique.
##
## Les deux nombres sont calculés ensemble parce qu'ils viennent du même moment : soit la
## cible se nourrit de l'élément (elle ne subit rien et rend les PV), soit elle encaisse ce qui
## a survécu à la réduction puis à la résistance. Les séparer obligerait chaque appelant à
## refaire ce pas de deux.
##
## Rappel du modèle : il n'y a qu'UNE grandeur par type, la RÉSISTANCE — au-delà de 100 %, la
## cible se nourrit (voir ReglesCombat.mitiger).

## Dégâts finaux : absorption, résistance et réduction déjà appliquées, jamais négatifs.
var degats: int = 0
## PV rendus par l'absorption de l'élément (0 dans l'immense majorité des cas).
var soins: int = 0


## Vrai si la cible s'est nourrie de l'attaque.
func a_absorbe() -> bool:
	return soins > 0


## Mention prête pour un journal : « Absorbe 5 », ou vide si rien n'a été absorbé.
func get_texte_absorption() -> String:
	if soins <= 0:
		return ""
	return "Absorbe %d" % soins
