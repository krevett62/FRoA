class_name Butin
extends RefCounted

## ⭐⭐⭐ LE BLOC DE BUTIN : la règle du butin écrite UNE fois, pour tout ce qui peut en porter.
##
## Un MONSTRE (`FicheEntite`), un PLACEABLE (`FichePlaceable` : un coffre, un autel, un cadavre à fouiller),
## une FICHE DE RENCONTRE (`FicheRencontre`) et le TRÉSOR D'UN ÉTAGE (`DonjonEtage`) portent exactement les
## mêmes champs :
##
##     goldvalue · fiche_tresor · chance_de_tresor · tirages_de_tresor · table_de_tresor
##
## La règle, qui n'a pas à exister en double :
##  • LE SPÉCIFIQUE PRIME SUR LE GÉNÉRAL, PAR BLOC : si la fiche porte sa PROPRE table (au moins une
##    entrée tirable ou « toujours »), c'est elle qui commande — ses entrées, SA chance et SES tirages.
##  • L'OR EST LA SEULE EXCEPTION : il se lit PAR CHAMP, celui de la fiche s'il est renseigné, sinon
##    celui de la table partagée ; il tombe toujours, sans jet de chance.
##  • LE FILTRE EST CELUI DU PROJET (`FicheRencontre.get_entrees_tirables`) : un poids de 0 écarte une
##    entrée pour de bon, et une table dont tous les poids sont à 0 n'est pas une table.
##  • UNE ENTRÉE « TOUJOURS » (`"toujours": true`) tombe à chaque fois, sans tirage ni chance.
##
## Ces fonctions sont STATIQUES et reçoivent les valeurs en paramètres : un `Resource` ne peut pas
## hériter de deux classes, et `FicheEntite`, `FichePlaceable`, `FicheRencontre` et `DonjonEtage`
## interrogent la même règle.
##
## ⚠️ `Butin` ne choisit PAS la source d'un butin (le placeable ou le niveau, la rencontre ou le monstre) :
## c'est `ButinDuCombat`, qui applique les chaînes de priorité du jeu.


## La table PROPRE de la fiche compte-t-elle ? Il faut au moins une entrée réellement TIRABLE ou au
## moins une entrée TOUJOURS donnée : une récompense fixe est une table comme une autre.
static func a_une_table_propre(table: Array[Dictionary]) -> bool:
	if not FicheRencontre.get_entrees_tirables(table).is_empty():
		return true
	return not FicheRencontre.get_entrees_fixes(table).is_empty()


## La chance de tirer, celle du bloc qui commande. 0 = jamais.
static func get_chance_effective(table: Array[Dictionary], fiche: FicheTresor, chance_propre: int) -> int:
	if a_une_table_propre(table):
		return chance_propre
	if fiche != null:
		return fiche.chance
	return 0


## Les tirages, ceux du bloc qui commande.
static func get_tirages_effectifs(table: Array[Dictionary], fiche: FicheTresor, tirages_propres: String) -> String:
	if a_une_table_propre(table):
		return tirages_propres
	if fiche != null:
		return fiche.tirages
	return "0"


## L'OR : celui de la fiche s'il est renseigné, sinon celui de la table partagée. C'est la seule
## valeur qui se lit par CHAMP et non par bloc — une expression vide ne donne rien.
static func get_or_effectif(or_propre: String, fiche: FicheTresor) -> String:
	if not or_propre.strip_edges().is_empty():
		return or_propre
	if fiche != null:
		return fiche.or_tresor
	return ""


## L'expression d'or donne-t-elle quelque chose ? Vide, « 0 », « 0d0 » : rien — c'est le « pas d'or » des
## fiches du classeur (737 monstres écrivent `goldvalue = "0"`). Il suffit d'un chiffre non nul dans la
## formule (« 1d6 », « (6d6)*20 », « 1d4-1 »). Une expression qui commence par « - » ne donne rien non plus :
## l'or ne descend jamais sous zéro (voir `tirer_butin`).
static func or_est_declare(or_propre: String) -> bool:
	var texte := or_propre.strip_edges()
	if texte.is_empty() or texte.begins_with("-"):
		return false
	for i in range(texte.length()):
		var c := texte[i]
		if c >= "1" and c <= "9":
			return true
	return false


## ⭐⭐⭐ LA FICHE PORTE-T-ELLE UN TRÉSOR ? C'est la question que posent les chaînes de priorité
## (`ButinDuCombat`) : un maillon qui répond oui donne son trésor, et les suivants n'ont plus lieu d'être.
## Vrai si la table propre a une entrée (tirable ou « toujours »), si une fiche de trésor est citée et
## n'est pas vide, ou si l'expression d'or donne quelque chose.
## ⚠️ On ne demande JAMAIS à un tirage s'il a donné quelque chose : un jet de chance raté ne doit pas
## déplacer le butin sur le maillon suivant — cela fausserait les chances des deux tables.
static func a_un_tresor(or_propre: String, table: Array[Dictionary], fiche: FicheTresor) -> bool:
	if a_une_table_propre(table):
		return true
	if fiche != null and not fiche.est_vide():
		return true
	return or_est_declare(get_or_effectif(or_propre, fiche))


## Les entrées que l'on peut réellement tirer : celles du bloc qui commande. Le filtre est celui du
## projet, pour qu'une table écrite en ligne se comporte exactement comme une `FicheTresor`.
static func get_entrees_tirables(table: Array[Dictionary], fiche: FicheTresor) -> Array[Dictionary]:
	if a_une_table_propre(table):
		return FicheRencontre.get_entrees_tirables(table)
	if fiche != null:
		return fiche.get_entrees_tirables()
	return [] as Array[Dictionary]


## Les entrées TOUJOURS DONNÉES du bloc qui commande : une RÉCOMPENSE écrite d'avance, qui tombe à chaque
## ouverture sans tirage ni chance (voir `FicheRencontre.get_entrees_fixes`). C'est ce qui permet de mêler
## « deux objets annoncés » et « un tirage pour le reste ».
static func get_entrees_fixes(table: Array[Dictionary], fiche: FicheTresor) -> Array[Dictionary]:
	if a_une_table_propre(table):
		return FicheRencontre.get_entrees_fixes(table)
	if fiche != null:
		return fiche.get_entrees_fixes()
	return [] as Array[Dictionary]


## Le TIRAGE : `{ "gold": int, "items": Array[FicheItem] }`, la même forme que `FicheEntite.tirer_butin()`,
## `FicheTresor.tirer_butin()`, `FichePlaceable.tirer_butin()`, `FicheRencontre.tirer_butin()` et
## `DonjonEtage.tirer_butin()`, pour que celui qui ouvre un coffre ou rentre d'un combat n'ait pas
## à savoir d'où vient ce qu'il trouve.
##
## L'ordre des trois étages, et il compte :
##   1. L'OR : il tombe À CHAQUE FOIS, sans jet de chance ;
##   2. LES ENTRÉES « TOUJOURS » : elles tombent à chaque fois aussi — récompense écrite d'avance, qui ne
##      dépend ni de la chance ni des tirages ;
##   3. LE HASARD : la chance (en pour cent) décide qu'un tirage ait lieu, puis `tirages` dit combien.
##
## Un objet marqué `droppable = false` n'est jamais rendu : c'est ainsi qu'une fiche reste au catalogue
## sans tomber, et cela vaut aussi pour une entrée « toujours ».
static func tirer_butin(or_propre: String, table: Array[Dictionary], fiche: FicheTresor, chance_propre: int, tirages_propres: String) -> Dictionary:
	var texte_or := get_or_effectif(or_propre, fiche).strip_edges()
	var butin := {
		"gold": maxi(0, DiceUtils.get_value(texte_or)) if not texte_or.is_empty() else 0,
		"items": [] as Array[FicheItem]
	}
	# 2. La récompense écrite d'avance, avant tout hasard.
	for entree in get_entrees_fixes(table, fiche):
		_ajouter_l_entree(butin["items"], entree)

	# 3. Le hasard.
	var tirables := get_entrees_tirables(table, fiche)
	if tirables.is_empty():
		return butin
	var chance_de_tirage := get_chance_effective(table, fiche, chance_propre)
	if chance_de_tirage <= 0:
		return butin
	if chance_de_tirage < 100 and DiceUtils.random_int(1, 100) > chance_de_tirage:
		return butin

	var nb_tirages := maxi(0, DiceUtils.get_value(get_tirages_effectifs(table, fiche, tirages_propres)))
	for _tirage in range(nb_tirages):
		_ajouter_l_entree(butin["items"], FicheRencontre.tirer_entree_ponderee(tirables))
	return butin


## Une entrée donnée : son objet, `qte` exemplaires (« 1d3 » ou « 2 »), et rien du tout si l'objet
## n'est pas droppable. Le tri se fait ICI, une fois pour les deux étages du tirage.
static func _ajouter_l_entree(items: Array[FicheItem], entree: Dictionary) -> void:
	var item: FicheItem = entree.get("item", null)
	if item == null or not item.droppable:
		return
	var qte := maxi(1, DiceUtils.get_value(str(entree.get("qte", entree.get(Traduction.texte("COMMON_QTE_TEXT"), "1")))))
	for _exemplaire in range(qte):
		items.append(item)
