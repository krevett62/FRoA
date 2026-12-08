class_name CodesDonjon
extends RefCounted

## LES CODES DE CASE DU DONJON — le SEUL endroit qui dit ce que veut dire un code.
##
## ⭐ LA CARTE EST UNE LISTE DE LIGNES DONT LES CODES SONT SÉPARÉS PAR DES ESPACES :
##
##     "#   #T  .   P   PV  C1  .   "
##
## C'est ce qui autorise des codes d'UNE, DEUX ou TROIS LETTRES — et donc de multiplier les objets,
## les murs et les variantes sans jamais manquer de place : **UNE CASE = UN MOT**.
## (L'éditeur de cartes ajoute même deux espaces après chaque code pour aligner les colonnes à
## l'écran ; le lecteur les ignore, voir `DonjonEtage._decouper_ligne`.)
##
## ⭐ RÈGLE DE LECTURE — PAR FAMILLE, JAMAIS PAR PRÉFIXE.
## La FAMILLE d'un code, c'est ce code **débarrassé de ses chiffres de fin**. « C », « C1 », « C12 »
## sont la même famille (« C ») : des coffres qui ne diffèrent que par leur contenu. « PV » n'est en
## revanche **pas** la famille de « P » : deux codes, deux choses.
##
## ⚠️ POURQUOI CETTE CLASSE EXISTE. Les lecteurs du donjon comparaient des PRÉFIXES
## (`code.begins_with("P")`, `begins_with("S")`, `begins_with("T")`…). Cela tenait tant qu'on n'avait
## que « P » et « PV ». Le jour où l'on ajoute un PIEGE, une STATUE, une TOMBE ou un SANCTUAIRE,
## `begins_with("P")` avale le piège et `begins_with("S")` avale la statue — **en silence**, et sans
## qu'aucun test ne s'en aperçoive. On compare donc maintenant des FAMILLES.

## ==============================================================================
## LES MURS
## ==============================================================================
## ⚠️ La seule famille qui se lit par PRÉFIXE, et c'est voulu : « # », « #T », « #STATUE » sont tous
## des murs OPAQUES ; ce qui suit le dièse ne dit que ce qu'ils portent. C'est ce qui permettra de
## multiplier les faces de mur sans toucher au reste.
const MUR := "#"
const MUR_TORCHE := "#T"

## ==============================================================================
## LE SOL
## ==============================================================================
const SOL := "."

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


## ⭐ LA LECTURE À UTILISER PARTOUT : ce code appartient-il à cette famille ?
static func est_de_famille(code: String, famille_voulue: String) -> bool:
	return famille(code) == famille(famille_voulue)


## Vrai pour tout code de mur (« # », « #T », « #STATUE »…).
static func est_mur(code: String) -> bool:
	return code.begins_with(MUR)


## ⭐ UN CODE QUI BOUCHE LA VUE : les murs, les PORTES et les ESCALIERS. Le dessin du donjon est
## fait de FACES (on regarde un mur de face) : un code qui bouche la vue occupe la face frontale,
## exactement comme un mur — c'est ce qui rend enfin visibles les portes et les escaliers.
##
## ⚠️ NE PAS CONFONDRE AVEC `est_mur()`, et c'est TOUT l'intérêt de cette fonction : ici on dit ce
## que l'on VOIT, là on dit ce que l'on ne peut pas TRAVERSER. Une porte bouche la vue et se
## traverse ; un escalier aussi ; un mur, non. Avant, seul `est_mur` existait : une porte n'étant
## pas un mur, elle n'était plaquée sur aucune face — et comme elle avait SA texture, le dessin de
## repli était sauté lui aussi. Résultat : les portes ne s'affichaient pas du tout.
static func bouche_la_vue(code: String) -> bool:
	return est_mur(code) \
		or est_de_famille(code, PORTE) \
		or est_de_famille(code, PORTE_VERROUILLEE) \
		or est_de_famille(code, ESCALIER_BAS) \
		or est_de_famille(code, ESCALIER_HAUT)
