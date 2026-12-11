class_name Boutique
extends Resource

## L'ÉTAT D'UNE BOUTIQUE — ce qui se garde en mémoire d'une visite à l'autre, et d'une partie à
## l'autre : ce qu'il lui RESTE en rayon, et ce qu'on lui A VENDU.
##
## Voir `FicheBoutique` pour la définition (le `.tres` de `res://Resources/Shops`) : ici, rien que
## du variable. C'est cette séparation qui permet de retoucher un prix ou d'ajouter une marchandise
## sans toucher à la partie en cours — et de garder deux villes indépendantes.
##
## Elle est créée au premier passage (`GameState.get_boutique` la fabrique depuis sa définition) et
## voyage dans la sauvegarde (`SaveData.boutiques`).
##
## ⚠️ Comme partout dans `Engine/`, acheter et vendre ne touchent JAMAIS à l'or : elles vérifient,
## calculent et rendent ce qu'il faut débiter ou créditer — l'appelant s'en charge.

## L'identifiant de la définition dont cet état est né (FicheBoutique.id).
@export var fiche_id: String = ""
## ⭐ LE LIEU où cette boutique est posée (FicheSite.id). ⚠️ C'est la moitié de son IDENTITÉ (voir
## `cle()` et GameState.get_boutique) : la MÊME définition posée dans deux villes donne DEUX états,
## chacun avec son rayon et sa bourse — sans quoi vider le forgeron d'une bourgade viderait celui de
## l'autre, et deux marchands identiques à l'ouverture ne le resteraient pas longtemps.
## Vide quand on interroge une boutique hors de tout lieu (un test, un outil).
@export var lieu_id: String = ""
## Le rayon : `{ "item": FicheItem, "quantite": int }`. ⚠️ `quantite` = -1 veut dire ILLIMITÉ.
##
## ⭐ FORME (une entrée par marchandise) : `{ "item": FicheItem, "quantite": int }`
##    • « item » — la ressource `FicheItem` (obligatoire : une ligne sans objet est ignorée) ;
##    • « quantite » — un int : les exemplaires en rayon. **-1 veut dire ILLIMITÉ** (le cas d'une
##      boutique ordinaire, dont le rayon ne s'épuise pas).
##    • Exemple : `{ "item": <FicheItem>, "quantite": -1 }`
@export var stock: Array[Dictionary] = []
## ⭐ CE QU'ON LUI A VENDU : sa mémoire. Un objet revendu grossit ce qu'elle propose à son tour —
## c'est ainsi qu'on peut lui prendre son or en lui cédant du butin (voir `remet_en_rayon` sur sa
## définition).
@export var rachetes: Array[FicheItem] = []

## ⭐ SON OR : ce qu'elle peut PAYER quand on lui revend (voir `FicheBoutique.or_boutique`).
## ⚠️ `-1` = OR INFINI : elle paie toujours, quoi qu'on lui apporte. Elle ENCAISSE ce qu'on lui
## achète et le REGAGNE ainsi — une boutique vidée de sa bourse ne peut plus rien reprendre.
@export var or_restant: int = -1
## ⭐ QUAND SON RAYON SERA REFAIT, en MINUTES de jeu (voir TempsJeu.get_minutes_totales) :
## `0` = jamais (réassort désactivé, ou boutique sans délai).
@export var restock_a: float = 0.0
## Ce qu'on lui a DÉJÀ acheté, par nom d'objet : une boutique peut s'en servir pour évoluer (un
## forgeron qui améliore son fonds quand on lui achète beaucoup — c'est de la donnée, pas une règle
## écrite ici).
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — le NOM de l'objet (`FicheItem.nom`), en String.
##    • VALEUR — combien d'exemplaires on lui en a achetés, un int.
##    • Exemple : `{ "Épée courte": 2 }`
@export var vendus_par_elle: Dictionary = {}


## ==============================================================================
## NAISSANCE : L'ÉTAT D'UNE DÉFINITION
## ==============================================================================

## ⭐ L'ÉTAT NEUF d'une boutique : son rayon de départ et sa bourse recopiés (des copies, pour que
## l'état d'une partie ne puisse jamais écrire dans la définition partagée).
##
## ⭐⭐ LA PRIORITÉ D'UN PREMIER CHARGEMENT : `stock_initial` d'abord, le TIRAGE ensuite, et RIEN si
## les deux sont vides — c'est alors un POINT DE VENTE, qui ne propose que ce qu'on lui a revendu.
## (Un RÉASSORT, lui, prend le tirage d'abord : voir `mettre_a_jour`.)
##
## `minutes_actuelles` (l'heure du jeu, voir GameState.get_minutes_de_jeu) pose la date du PREMIER
## réassort ; laissée à −1, la boutique n'en programmera aucun.
##
## `dans_le_lieu` (l'identifiant d'une FicheSite) est le lieu qui la porte : c'est ce qui distingue
## deux exemplaires de la même définition (voir le champ `lieu_id` et `cle()`).
## ⚠️ Le paramètre porte un AUTRE nom que le champ : un paramètre `lieu_id` masquerait la variable de
## la classe, et GDScript le signale (le nom est réservé par elle).
static func depuis(fiche: FicheBoutique, minutes_actuelles: float = -1.0, dans_le_lieu: String = "") -> Boutique:
	var boutique := Boutique.new()
	if fiche == null:
		return boutique
	boutique.fiche_id = fiche.id
	boutique.lieu_id = dans_le_lieu
	boutique.or_restant = fiche.or_boutique
	# ⚠️ Nommée « depart » et non « lignes » : la classe a déjà une fonction `lignes()` (le rayon
	# tel qu'on l'affiche), et une variable du même nom la masquerait.
	var depart := fiche.get_stock_initial()
	if depart.is_empty():
		# ⚠️ Une quantité par défaut DIFFÉRENTE selon la liste : le rayon écrit à la main est
		# illimité (c'est ce qu'il a toujours été), une ligne de tirage donne UN exemplaire.
		boutique.stock = _lignes_tirees(fiche.get_stock_du_reassort(), 1)
	else:
		boutique.stock = _lignes_tirees(depart, -1)
	boutique.restock_a = _prochain_restock(fiche, minutes_actuelles)
	return boutique


## ⭐ SON IDENTITÉ : le couple (lieu, définition). C'est ce que `GameState.get_boutique` compare pour
## retrouver un état — JAMAIS l'identifiant de la définition seul, sinon la même boutique posée dans
## deux villes n'en ferait qu'une.
func cle() -> String:
	return "%s/%s" % [lieu_id, fiche_id]


## ==============================================================================
## LE RÉASSORT
## ==============================================================================

## ⭐ LE TEMPS PASSE SUR LA BOUTIQUE. Appelée à chaque fois qu'on ouvre son état (voir
## GameState.get_boutique) : si `restock_time` heures ont passé depuis le dernier réassort, son rayon
## est refait — c'est ICI, et nulle part ailleurs, que se décide un réassort.
##
## ⚠️ TROIS CAS, dans cet ordre :
##   1. la boutique ne REMET PAS EN RAYON : rien à faire, elle vit sur son stock d'achat et de vente ;
##   2. aucun réassort n'est programmé (`restock_time` à 0) : rien non plus ;
##   3. sinon, une fois le délai écoulé, le rayon est refait (tirage d'abord, stock initial ensuite).
##
## Renvoie les phrases du réassort — vide quand il ne s'est rien passé.
func mettre_a_jour(fiche: FicheBoutique, minutes_actuelles: float = -1.0) -> Array[String]:
	var logs: Array[String] = []
	if fiche == null or minutes_actuelles < 0.0:
		return logs
	if not fiche.remet_en_rayon or fiche.restock_time <= 0.0:
		return logs
	if restock_a <= 0.0 or minutes_actuelles < restock_a:
		return logs

	refaire_le_rayon(fiche, minutes_actuelles)
	logs.append("%s : nouveau rayon." % fiche.nom)
	return logs


## ⭐ LE RAYON EST REFAIT : l'ancien est EFFACÉ (ce qu'on lui avait revendu compris — une nouvelle
## livraison n'a plus rien des occasions d'avant), puis retiré au sort, et sa bourse est regarnie de
## `restock_gold_value`.
##
## ⚠️ La prochaine échéance se compte DEPUIS MAINTENANT, jamais depuis la précédente : une partie
## restée fermée trois semaines ne rattrape pas trois livraisons — la boutique en reçoit UNE.
func refaire_le_rayon(fiche: FicheBoutique, minutes_actuelles: float) -> void:
	if fiche == null:
		return
	stock.clear()
	rachetes.clear()
	# ⭐ LE TIRAGE D'ABORD (voir FicheBoutique.stock_tirage) : c'est ce qui fait qu'une boutique
	# évolue d'une semaine à l'autre au lieu de resservir le même rayon.
	var a_remettre := fiche.get_stock_du_reassort()
	var quantite_par_defaut := 1 if not fiche.stock_tirage.is_empty() else -1
	if not a_remettre.is_empty():
		stock = _lignes_tirees(a_remettre, quantite_par_defaut)
	# ⚠️ Deux listes vides = aucune ligne à remettre : le rayon reste VIDE. C'est le cas d'une
	# boutique qui n'a jamais rien proposé — un point de vente (voir a_du_stock_a_l_ouverture).
	# Sa caisse : un tirage de plus, ajouté à ce qu'il lui reste. Sans effet sur une bourse infinie.
	if or_restant >= 0 and not fiche.restock_gold_value.is_empty():
		or_restant += maxi(0, DiceUtils.get_value(fiche.restock_gold_value))
	restock_a = _prochain_restock(fiche, minutes_actuelles)


## Les lignes qu'un TIRAGE donne : chaque entrée a sa CHANCE (un pourcentage) d'apparaître.
##
## ⭐ LE TIRAGE, EXACTEMENT COMME L'AUTEUR L'A ÉCRIT : on lance `1d100` et on garde la ligne si le
## résultat est INFÉRIEUR OU ÉGAL à sa chance. 100 tombe donc toujours, 0 jamais.
##
## ⚠️ UNE LIGNE SANS `chance` ENTRE TOUJOURS : c'est ce qui permet de tirer un `stock_initial` avec
## la même fonction — et c'est ce qui garde son sens à une entrée écrite « à la main », qui doit être
## là à coup sûr.
##
## ⭐ LA QUANTITÉ SE LIT COMME UN JET, elle aussi (voir `_quantite_tiree`) : un nombre, une formule.
static func _lignes_tirees(entrees: Array[Dictionary], quantite_par_defaut: int) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	for ligne in entrees:
		if not (ligne is Dictionary):
			continue
		var item: FicheItem = ligne.get("item", ligne.get("objet", null))
		if item == null:
			continue
		var chance := clampi(int(ligne.get("chance", 100)), 0, 100)
		if chance <= 0 or DiceUtils.get_value("1d100") > chance:
			continue
		resultat.append({
			"item": item,
			"quantite": _quantite_tiree(ligne.get("quantite"), quantite_par_defaut)
		})
	return resultat


## COMBIEN D'EXEMPLAIRES une ligne donne : `-1` veut dire ILLIMITÉ (le cas ordinaire d'un rayon qui
## ne s'épuise pas), un nombre est un nombre, et une FORMULE se tire — « 2d4 » donne de deux à huit
## exemplaires, et sera retiré à chaque réassort, comme le reste.
##
## ⚠️ Comme partout dans le projet, le texte passe par `DiceUtils.get_value`, JAMAIS par `int()` :
## Godot COLLERAIT les chiffres d'une formule, si bien que `int("2d4")` vaut 24.
static func _quantite_tiree(valeur: Variant, quantite_par_defaut: int) -> int:
	if valeur == null:
		return quantite_par_defaut
	# ⚠️ Un NOMBRE passe tel quel : c'est le seul moyen d'écrire `-1` (et un stock écrit à la main
	# doit continuer de dire « illimité » sans passer par un tirage).
	if valeur is int or valeur is float:
		return int(valeur)
	var texte := str(valeur).strip_edges()
	if texte.is_empty():
		return quantite_par_defaut
	return DiceUtils.get_value(texte)


## Quand aura lieu le prochain réassort (0 = jamais) : `restock_time` heures après `minutes_actuelles`.
static func _prochain_restock(fiche: FicheBoutique, minutes_actuelles: float) -> float:
	if fiche == null or minutes_actuelles < 0.0:
		return 0.0
	if not fiche.remet_en_rayon or fiche.restock_time <= 0.0:
		return 0.0
	return minutes_actuelles + fiche.restock_time * 60.0


## ==============================================================================
## LE RAYON
## ==============================================================================

## Combien il en reste : -1 = illimité, 0 = il n'y en a plus (ou jamais eu), n = n exemplaires.
func quantite_restante(item: FicheItem) -> int:
	var ligne := _ligne_de(item)
	if ligne.is_empty():
		return 0
	return int(ligne.get("quantite", -1))


## Y en a-t-il au moins un en rayon ? (une quantité illimitée répond toujours oui)
func a_en_rayon(item: FicheItem) -> bool:
	if item == null:
		return false
	var quantite := quantite_restante(item)
	return quantite < 0 or quantite > 0


## Les lignes du rayon : ce qu'elle a au départ, PLUS ce qu'on lui a vendu. Chaque ligne est un
## dictionnaire `{ "item", "quantite", "rachete" }` — `rachete` dit d'où elle vient.
##
## `retire_les_lignes_vides` (sa définition) décide si une marchandise épuisée disparaît du rayon.
func lignes(fiche: FicheBoutique = null) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for ligne in stock:
		var item: FicheItem = ligne.get("item", null)
		if item == null:
			continue
		var quantite := int(ligne.get("quantite", -1))
		if quantite == 0 and fiche != null and fiche.retire_les_lignes_vides:
			continue
		liste.append({ "item": item, "quantite": quantite, "rachete": false })
	# Ce qu'on lui a vendu n'est proposé que s'il le remet en rayon (sa définition) : sinon il
	# reste dans sa mémoire sans jamais reparaître au rayon.
	if fiche != null and not fiche.remet_en_rayon:
		return liste
	for item in rachetes:
		if item == null:
			continue
		# ⭐⭐⭐ CE QU'ON LUI A VENDU EST DÉJÀ AU RAYON : `vendre` l'y met quand elle remet en rayon, et c'est
		# le RAYON (le stock) qui porte le décompte juste — chaque vente en incrémente la ligne.
		# ⚠️ Le recompter ici le faisait apparaître DEUX FOIS : la ligne du rayon annonçait deux exemplaires
		# quand `quantite_restante`, lui, en disait un. La mémoire (`rachetes`) ne sert donc qu'à faire
		# reparaître ce qui n'est PLUS au rayon — un objet qu'on lui a racheté, par exemple.
		if not _ligne_de(item).is_empty():
			continue
		var deja: Dictionary = {}
		for ligne in liste:
			if _meme_objet(ligne.get("item"), item):
				deja = ligne
				break
		if deja.is_empty():
			liste.append({ "item": item, "quantite": 1, "rachete": true })
		else:
			deja["quantite"] = int(deja.get("quantite", 1)) + 1
	return liste


## Retire `nombre` exemplaires du rayon. Faux si la quantité demandée n'y est pas (une quantité
## illimitée ne se décrémente jamais).
func retirer_du_stock(item: FicheItem, nombre: int = 1) -> bool:
	var ligne := _ligne_de(item)
	if ligne.is_empty() or nombre <= 0:
		return false
	var quantite := int(ligne.get("quantite", -1))
	if quantite < 0:
		return true
	if quantite < nombre:
		return false
	ligne["quantite"] = quantite - nombre
	return true


## Ajoute `nombre` exemplaires au rayon (c'est ce que fait un rachat, ou un réassort).
## ⚠️ Un objet absent du rayon y entre ; un rayon ILLIMITÉ le reste (on n'additionne pas un
## nombre à l'infini).
func ajouter_au_stock(item: FicheItem, nombre: int = 1) -> void:
	if item == null or nombre <= 0:
		return
	var ligne := _ligne_de(item)
	if ligne.is_empty():
		stock.append({ "item": item, "quantite": nombre })
		return
	var quantite := int(ligne.get("quantite", -1))
	if quantite >= 0:
		ligne["quantite"] = quantite + nombre


# ==============================================================================
# SON OR (l'or de la PARTIE, lui, reste l'affaire de l'appelant)
# ==============================================================================

## A-t-elle de quoi payer `montant` ? Une bourse INFINIE (`-1`) répond toujours oui.
func a_de_l_or(montant: int) -> bool:
	return or_restant < 0 or or_restant >= montant


## Elle paie : sa bourse baisse, jamais sous zéro. Sans effet sur une bourse infinie.
func payer(montant: int) -> void:
	if or_restant < 0 or montant <= 0:
		return
	or_restant = maxi(0, or_restant - montant)


## ⭐ Elle ENCAISSE ce qu'on lui achète : sa bourse remonte. C'est ainsi qu'un marchand qu'on a vidé
## de son or peut de nouveau racheter — sans quoi une boutique se fermerait à jamais au premier butin
## qu'elle a payé. Sans effet sur une bourse infinie.
func encaisser(montant: int) -> void:
	if or_restant < 0 or montant <= 0:
		return
	or_restant += montant


# ==============================================================================
# ACHETER ET VENDRE (l'or reste l'affaire de l'appelant)
# ==============================================================================

## ACHETER un objet à cette boutique : elle vérifie son RAYON, calcule le prix qu'ELLE demande
## (voir Marche.prix_achat_chez, majoration comprise), et décrémente son stock.
##
## Renvoie `{ "succes", "cout", "message", "item" }` — `item` est la COPIE que l'acheteur emporte,
## exactement comme `Marche.acheter` : ce qu'on achète n'est jamais l'objet du rayon.
func acheter(fiche: FicheBoutique, item: FicheItem, or_disponible: int) -> Dictionary:
	var resultat := { "succes": false, "cout": 0, "message": "", "item": null }
	if item == null:
		resultat.message = "Cet objet n'existe pas."
		return resultat
	if not a_en_rayon(item):
		resultat.message = "%s n'est plus en rayon." % item.get_nom_affiche()
		return resultat

	var cout := Marche.prix_achat_chez(fiche, item)
	resultat.cout = cout
	if cout <= 0:
		resultat.message = "%s n'est pas à vendre." % item.get_nom_affiche()
		return resultat
	if or_disponible < cout:
		resultat.message = "Il manque %d po pour %s." % [cout - or_disponible, item.get_nom_affiche()]
		return resultat
	if not retirer_du_stock(item):
		resultat.message = "%s n'est plus en rayon." % item.get_nom_affiche()
		return resultat

	vendus_par_elle[item.nom] = int(vendus_par_elle.get(item.nom, 0)) + 1
	# ⭐ ET ELLE ENCAISSE ce qu'on vient de lui payer — sa bourse regagne de quoi racheter.
	encaisser(cout)
	# ⭐ La COPIE que l'acheteur emporte : le rayon garde la sienne (voir Marche.acheter).
	resultat.item = item.creer_copie()
	resultat.succes = true
	resultat.message = "%s : acheté pour %d po." % [item.get_nom_affiche(), cout]
	return resultat


## VENDRE un objet à cette boutique : elle paie son prix de rachat, et **s'en souvient** — l'objet
## entre dans ses rachetés, donc dans son rayon si `remet_en_rayon` (sa définition).
##
## Renvoie `{ "succes", "gain", "message" }`.
func vendre(fiche: FicheBoutique, item: FicheItem) -> Dictionary:
	var resultat := { "succes": false, "gain": 0, "message": "" }
	if item == null:
		resultat.message = "Cet objet n'existe pas."
		return resultat
	if fiche != null and not fiche.rachete:
		resultat.message = "%s ne rachète rien." % fiche.nom
		return resultat
	if not Marche.peut_vendre(item):
		resultat.message = "%s ne se revend pas." % item.get_nom_affiche()
		return resultat
	# ⭐ ET ELLE RACHÈTE PAR TYPE D'OBJET : un forgeron ne reprend pas une potion, un joaillier ne
	# reprend pas une hache. C'est SA définition qui le dit, et nulle part ailleurs
	# (voir FicheBoutique.achete_le_type — `TOUS`, `AUCUN`, ou la liste de ses types).
	if fiche != null and not fiche.achete_le_type(item.type):
		resultat.message = "%s ne rachète pas ce genre d'objet (%s)." % [
			fiche.nom, GameConstants.get_nom_type_item(item.type)
		]
		return resultat

	var gain := Marche.prix_vente_chez(fiche, item)
	resultat.gain = gain
	if gain <= 0:
		resultat.message = "%s ne vaut rien à ses yeux." % item.get_nom_affiche()
		return resultat
	# ⭐ SA BOURSE D'ABORD : un marchand sans or ne peut pas racheter, même un objet qui lui plaît.
	# ⚠️ Une bourse à -1 ne compte pas : c'est le cas des marchands ordinaires, qui paient toujours.
	if not a_de_l_or(gain):
		resultat.message = "%s n'a plus de quoi payer %s (%d po)." % [
			fiche.nom if fiche != null else "Le marchand", item.get_nom_affiche(), gain
		]
		return resultat
	# ⭐ SA MÉMOIRE EST INCONDITIONNELLE : ce qu'on lui a vendu est toujours noté — un marchand qui
	# ne remet pas en rayon n'oublie pas pour autant ce qu'il vient d'acheter. La REMISE EN RAYON,
	# elle, est une option de sa définition (`remet_en_rayon`), et c'est `lignes()` qui la respecte.
	rachetes.append(item)
	if fiche == null or fiche.remet_en_rayon:
		ajouter_au_stock(item)
	# ⭐ Et elle PAIE : sa bourse baisse d'autant (sans effet si elle est infinie).
	payer(gain)
	resultat.succes = true
	# ⭐ LA QUÊTE : une vente de plus, pour son prix (voir `Quetes.signaler`).
	Quetes.signaler(int(GameConstants.TypeObjectif.COMMERCE), "", float(gain))
	resultat.message = "%s : vendu pour %d po." % [item.get_nom_affiche(), gain]
	return resultat


## La ligne du rayon qui porte cet objet, ou un dictionnaire VIDE (⚠️ ne pas confondre : une ligne
## vide et une ligne à zéro exemplaires ne veulent pas dire la même chose).
func _ligne_de(item: FicheItem) -> Dictionary:
	if item == null:
		return {}
	for ligne in stock:
		if _meme_objet(ligne.get("item"), item):
			return ligne
	return {}


## ⚠️ DEUX OBJETS SONT LE MÊME QUAND ILS PORTENT LE MÊME IDENTIFIANT — et non quand ils sont le
## même exemplaire. C'est ce qui permet à un rayon de survivre à une sauvegarde : au rechargement,
## une fiche rechargée est un exemplaire NEUF, et comparer par identité la ferait disparaître du
## rayon. Le NOM sert de repli pour les fiches écrites à la main, qui n'ont pas d'identifiant.
func _meme_objet(premier: FicheItem, second: FicheItem) -> bool:
	if premier == null or second == null:
		return false
	if premier == second:
		return true
	if not premier.id.is_empty() and not second.id.is_empty():
		return premier.id == second.id
	return premier.nom == second.nom
