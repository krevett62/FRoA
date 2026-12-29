class_name CodesDonjon
extends RefCounted

## Les codes de case du donjon — le SEUL endroit qui dit ce que veut dire un code.
##
## La carte est une liste de lignes dont les codes sont séparés par des espaces :
##
##     "#   #T  .   P   PV  C1  .   "
##
## Ce qui autorise des codes d'une, deux ou trois lettres : une case = un mot. L'éditeur ajoute deux
## espaces après chaque code pour aligner les colonnes, le lecteur les ignore (voir
## `DonjonEtage._decouper_ligne`).
##
## RÈGLE DE LECTURE — PAR FAMILLE, JAMAIS PAR PRÉFIXE. La FAMILLE d'un code est ce code débarrassé de ses
## chiffres de fin : « C », « C1 », « C12 » sont la même famille (« C »), des coffres qui ne diffèrent que
## par leur contenu ; « PV » n'est pas la famille de « P » (deux codes, deux choses). Comparer des préfixes
## ferait avaler le PIEGE par « P » et la STATUE par « S », en silence.

## ==============================================================================
## LES MURS
## ==============================================================================
## La seule famille qui se lit par PRÉFIXE : « # », « #T », « #STATUE » sont tous des murs OPAQUES, ce
## qui suit le dièse ne dit que ce qu'ils portent.
const MUR := "#"
const MUR_TORCHE := "#T"

## ==============================================================================
## LE SOL ET LE PLAFOND
## ==============================================================================
const SOL := "."
## Le PLAFOND n'est PAS une case de la grille : aucune carte n'écrit « ^ ». Le code existe pour que la
## table des matériaux de l'étage puisse nommer sa surface (comme le mur de fond nommé par « # »).
const PLAFOND := "^"

## ==============================================================================
## LES PORTES
## ==============================================================================
const PORTE := "P"
const PORTE_VERROUILLEE := "PV"

## ==============================================================================
## LES ESCALIERS — « S » descend vers les profondeurs, « M » remonte vers l'entrée
## ==============================================================================
const ESCALIER_BAS := "S"
const ESCALIER_HAUT := "M"

## ==============================================================================
## LES POINTS D'INTÉRÊT
## ==============================================================================
const COFFRE := "C"
const SORTIE := "E"
const BOSS := "B"
const TELEPORTEUR := "T"


## La FAMILLE d'un code : lui-même, sans ses chiffres de fin. « C12 » rend « C » ; « PV » rend « PV ».
static func famille(code: String) -> String:
	var coupe := code.length()
	while coupe > 0 and code.substr(coupe - 1, 1).is_valid_int():
		coupe -= 1
	return code.substr(0, coupe)


## La lecture à utiliser partout : ce code appartient-il à cette famille ?
static func est_de_famille(code: String, famille_voulue: String) -> bool:
	return famille(code) == famille(famille_voulue)


## Vrai pour tout code de mur (« # », « #T », « #STATUE »…).
static func est_mur(code: String) -> bool:
	return code.begins_with(MUR)


## Un code qui bouche la vue : les murs, les PORTES et les ESCALIERS. Le dessin du donjon est fait de
## FACES (on regarde un mur de face) : un code qui bouche la vue occupe la face frontale, comme un mur.
##
## Ne pas confondre avec `est_mur()` : ici on dit ce que l'on VOIT, là ce que l'on ne peut pas
## TRAVERSER. Une porte bouche la vue et se traverse ; un escalier aussi ; un mur, non. Sans cette
## fonction, une porte n'étant pas un mur, elle n'était plaquée sur aucune face.
static func bouche_la_vue(code: String) -> bool:
	return est_mur(code) \
		or est_de_famille(code, PORTE) \
		or est_de_famille(code, PORTE_VERROUILLEE) \
		or est_de_famille(code, ESCALIER_BAS) \
		or est_de_famille(code, ESCALIER_HAUT)
