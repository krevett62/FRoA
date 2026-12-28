class_name FicheBoutique
extends Resource

## Une boutique — sa DÉFINITION : ce qu'elle vend, à quel prix, et si elle rachète.
##
## La définition est une DONNÉE (un `.tres` de `res://Resources/Shops`), et ce qui VIT est un ÉTAT À PART
## (`Engine/region/boutique.gd`) : les quantités qui baissent, ce qu'on lui a vendu. Deux villes peuvent
## donc partager la même définition sans partager leurs rayons, et une retouche de prix profite à toutes
## les parties déjà sauvegardées.
##
## Plusieurs boutiques par ville : `FicheSite.boutiques` en porte la liste.
##
## Ce fichier ne vend rien et n'écrit aucun or : il dit ce que la boutique propose, `Marche` dit ce que
## ça coûte, `Boutique` tient le rayon, et l'écran débite.

@export_group("Identité")
## Identifiant STABLE : c'est lui qui relie une définition à son état gardé (voir
## GameState.get_boutique). Le renommer, c'est perdre les rayons entamés d'une partie en cours.
@export var id: String = ""
## Le nom du marchand, tel que le joueur le lit dans la liste des boutiques du lieu.
@export var nom: String = "Marchandises"
## Une phrase pour le joueur : ce que ce marchand vend. Aucune règle ne la lit.
@export_multiline var description: String = ""
## La ville où l'on trouve cette boutique (l'identifiant d'une FicheSite). Vide = on la trouve
## partout où son site la cite — c'est le cas normal : c'est le SITE qui porte la liste.
@export var site_id: String = ""

@export_group("Ce qu'elle vend")
## Son rayon de départ : une entrée par marchandise, `{ "item": FicheItem, "quantite": Variant }`.
##
## `quantite` = -1 veut dire ILLIMITÉ (une boutique ordinaire, dont le rayon ne s'épuise pas). Une
## quantité finie se décrémente à chaque achat et ne revient que si quelque chose la remplit (ou si l'on
## revend l'objet, voir `rachete`).
##
##    • « item » — la ressource `FicheItem` (obligatoire : une ligne sans objet est ignorée) ;
##    • « quantite » — les exemplaires de départ : un nombre, ou une FORMULE de dés (« 2d4 ») que
##      DiceUtils tire. Laissée vide, c'est -1 : illimité.
##    • Exemple : `{ "item": <FicheItem>, "quantite": 3 }` — ou `{ "item": <FicheItem>, "quantite": "2d4" }`
@export var stock_initial: Array[Dictionary] = []
## Une ligne dont la quantité tombe à zéro disparaît-elle du rayon ? Faux = elle reste affichée,
## épuisée (utile pour montrer qu'une marchandise existe et se renflouera).
@export var retire_les_lignes_vides: bool = true

@export_group("Son réassort")
## Le réassort : toutes les `restock_time` HEURES, son rayon est refait à neuf (voir
## `Boutique.mettre_a_jour`). Défaut : 168 h, une semaine.
##
## `0` = JAMAIS — et c'est aussi le cas d'une boutique qui ne remet pas en rayon : elle vit alors sur son
## stock d'achat et de vente (voir `remet_en_rayon`).
@export_range(0.0, 2000.0, 1.0) var restock_time: float = 168.0
## Le tirage du réassort : une entrée par marchandise POSSIBLE, avec sa chance d'apparaître.
##
## FORME : `{ "item": FicheItem, "chance": int, "quantite": int }`
##    • « item » — la ressource `FicheItem` (obligatoire : une ligne sans objet est ignorée) ;
##    • « chance » — la chance, en pour cent (0 à 100), qu'elle apparaisse à ce tirage : le jeu lance
##      `1d100` et garde la ligne si le résultat est ≤ à cette chance (100 = toujours, 0 = jamais).
##      Absente = elle apparaît toujours ;
##    • « quantite » — les exemplaires remis : un nombre, ou une FORMULE (« 2d4 ») tirée à chaque
##      réassort. -1 = ILLIMITÉ, et 1 par défaut.
##    • Exemple : `{ "item": <FicheItem>, "chance": 25 }`
##
## Un premier chargement et un réassort ne suivent pas la même priorité :
##   • au PREMIER chargement, `stock_initial` d'abord, le tirage ensuite, et RIEN si les deux sont vides
##     (c'est alors un POINT DE VENTE : on peut lui vendre, elle ne propose que ce qu'elle a racheté) ;
##   • à un RÉASSORT, le TIRAGE d'abord, le stock initial ensuite.
@export var stock_tirage: Array[Dictionary] = []

@export_group("Son or")
## La réserve d'or de la boutique : ce qu'elle peut PAYER quand on lui revend. Elle l'entame en
## rachetant et la regagne en nous vendant — une boutique qu'on vide de son or ne peut plus rien
## reprendre, même si son rayon est plein.
##
## `-1` (le défaut) = OR INFINI : elle rachète librement quoi qu'on lui apporte.
@export var or_boutique: int = -1
## Ce qu'un réassort ajoute à cette réserve : une FORMULE DE DÉS (« 3d100 », « 1d20e+10 »), tirée à chaque
## réassort. Vide (le défaut) = rien de plus ; sans effet tant que `or_boutique` vaut `-1`.
@export var restock_gold_value: String = ""

@export_group("Ce qu'elle rachète")
## Accepte-t-elle qu'on lui revende ? Ses deux autres conditions sont celles de l'objet (voir
## Marche.peut_vendre) : celle-ci dit seulement si ELLE rachète.
@export var rachete: bool = true
## Ce qu'elle accepte de racheter, par type d'objet (`GameConstants.TypeItem`) : un forgeron reprend les
## armes et les armures, un apothicaire les consommables — une auberge de village, rien du tout.
##
## Deux valeurs font tout le travail, et s'écrivent comme les autres types :
##   • `TOUS` — elle reprend tout ce qui se revend : c'est le DÉFAUT ;
##   • `AUCUN` — elle ne reprend RIEN, quel que soit le reste de la liste (soit `rachete = false` écrit ici).
## Une liste VIDE vaut `TOUS`, et `TOUS` l'emporte sur `AUCUN`, qui l'emporte sur la liste : `[TOUS, ARME]`
## reprend tout.
##
## FORME : `Array[GameConstants.TypeItem]`
##    • Exemple — un forgeron : `[GameConstants.TypeItem.ARME, GameConstants.TypeItem.ARMURE]`
@export var types_achetes: Array[GameConstants.TypeItem] = [GameConstants.TypeItem.TOUS]
## Ce qu'elle fait des objets qu'on lui a vendus : elle les remet en rayon (vrai, le cas normal —
## c'est ainsi qu'on la vide de son or et qu'elle se remplit d'occasions) ou les fait disparaître.
@export var remet_en_rayon: bool = true

@export_group("Ses prix")
## Majoration d'achat : 1.0 = le prix des règles, 1.5 = 50 % plus cher (une caravane de passage,
## une boutique de luxe).
@export_range(0.5, 3.0, 0.05) var majoration_prix: float = 1.0
## Ce qu'elle PAIE à la revente, en multiple du taux des règles (Marche.TAUX_VENTE). 0.5 = elle
## paie la moitié de ce que paie un marchand ordinaire ; 1.5 = elle rachète cher.
@export_range(0.1, 2.0, 0.05) var taux_rachat: float = 1.0


## Les lignes de son rayon de départ, telles quelles (l'ÉTAT, lui, vit dans `Boutique`).
func get_stock_initial() -> Array[Dictionary]:
	return stock_initial


## Les lignes d'un RÉASSORT : le TIRAGE s'il existe, le stock initial sinon (voir `stock_tirage`).
func get_stock_du_reassort() -> Array[Dictionary]:
	if not stock_tirage.is_empty():
		return stock_tirage
	return stock_initial


## Cette boutique propose-t-elle quelque chose à son PREMIER chargement ? Faux = c'est un POINT DE
## VENTE : elle n'a rien à vendre, et ne se remplira que de ce qu'on lui cède.
func a_du_stock_a_l_ouverture() -> bool:
	return not stock_initial.is_empty() or not stock_tirage.is_empty()


## Accepte-t-elle ce type d'objet ? C'est ici que la règle se lit : tout ce qui rachète passe par elle
## (voir Boutique.vendre, et l'écran qui grise son bouton).
##
## L'ordre des tests est la règle : `TOUS` d'abord, `AUCUN` ensuite, la liste pour finir.
func achete_le_type(type: GameConstants.TypeItem) -> bool:
	if types_achetes.is_empty() or types_achetes.has(GameConstants.TypeItem.TOUS):
		return true
	if types_achetes.has(GameConstants.TypeItem.AUCUN):
		return false
	return types_achetes.has(type)
