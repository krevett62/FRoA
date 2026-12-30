class_name Marche

## Le commerce : ce qu'un objet vaut à l'achat et à la revente, et ce qu'on peut en faire. Les prix sont
## ici, en un seul endroit : l'écran du marchand ne fait que présenter.
##
## Comme `Repos.reposer()` ou `CreationPersonnage.entrainer()`, rien n'écrit l'or : `acheter()` et
## `vendre()` renvoient ce qu'il faut débiter ou créditer, et l'appelant s'en charge — les règles restent
## donc testables sans écran ni sauvegarde.

## Part de la valeur qu'un marchand accepte de payer à la revente.
## 0,4 = il reprend à 40 % du prix : acheter puis revendre coûte toujours quelque chose.
const TAUX_VENTE: float = 0.4

## Dossier du catalogue général : TOUS les objets du projet, que `get_catalogue` lit et trie. C'est une
## SOURCE pour écrire le rayon d'une boutique : un lieu ne propose que ce que ses boutiques déclarent.
const DOSSIER_CATALOGUE: String = "res://Resources/Items"

## Le suffixe d'identifiant de l'étal fabriqué pour un lieu qui ne déclare aucune boutique (voir
## get_boutiques) : c'est ce qui lui donne une identité STABLE, donc un état à lui.
const SUFFIXE_POINT_DE_VENTE: String = "_point_de_vente"


## ==============================================================================
## LES PRIX
## ==============================================================================

## Prix demandé par le marchand (la valeur de l'objet)
static func prix_achat(item: FicheItem) -> int:
	if item == null or item.valeur_or <= 0:
		return 0
	return item.valeur_or


## Prix repris par le marchand : une fraction de la valeur, jamais zéro tant que l'objet
## a une valeur. Un objet marqué non vendable ne se reprend pas du tout.
##
## Un TRÉSOR fait exception : il se reprend à sa PLEINE VALEUR (`valeur_or`), quel que soit le taux — celui
## des règles comme celui d'une boutique (voir `prix_vente_chez`). Un trésor n'est pas de la marchandise
## d'occasion, c'est de la valeur : les « 250 po » d'un bibelot sont exactement ce qu'on en tire.
static func prix_vente(item: FicheItem) -> int:
	if not peut_vendre(item):
		return 0
	if item.type == GameConstants.TypeItem.TRESOR:
		return item.valeur_or
	return maxi(1, floori(item.valeur_or * TAUX_VENTE))


## L'objet se revend-il ? (`sellable` est une propriété de l'objet, pas une décision du marchand)
static func peut_vendre(item: FicheItem) -> bool:
	return item != null and item.sellable and item.valeur_or > 0


static func peut_acheter(item: FicheItem, or_disponible: int) -> bool:
	return prix_achat(item) > 0 and or_disponible >= prix_achat(item)


## Prix d'une boutique : les mêmes règles, mais vues par elle. Une caravane de passage majore ses prix, un
## racheteur paie le prix fort. C'est l'entrée à utiliser dès qu'un écran a une boutique sous la main — les
## deux fonctions ci-dessus restent le prix du marchand anonyme.
static func prix_achat_chez(fiche: FicheBoutique, item: FicheItem) -> int:
	var base := prix_achat(item)
	if base <= 0 or fiche == null:
		return base
	return maxi(1, roundi(base * fiche.majoration_prix))


## Ce que cette boutique paie à la revente : le taux des règles, multiplié par le sien.
## Un TRÉSOR garde le prix (voir `prix_vente`) : le taux de rachat ne s'y applique ni vers le bas ni vers le
## haut — c'est la seule valeur du jeu qui ne dépende pas de qui l'achète.
static func prix_vente_chez(fiche: FicheBoutique, item: FicheItem) -> int:
	var base := prix_vente(item)
	if base <= 0 or fiche == null:
		return base
	if item != null and item.type == GameConstants.TypeItem.TRESOR:
		return base
	return maxi(1, roundi(base * fiche.taux_rachat))


## ==============================================================================
## LE CATALOGUE (ce que le marchand propose)
## ==============================================================================

## Le catalogue général du projet : les objets de `DOSSIER_CATALOGUE`, du moins cher au plus cher. C'est de
## la DONNÉE, pas un marchand : un lieu ne vend que ce que ses boutiques déclarent (voir `get_boutiques`), et
## ce catalogue sert à écrire leur rayon.
static func get_catalogue() -> Array[FicheItem]:
	var catalogue := _objets_du_dossier(DOSSIER_CATALOGUE)
	catalogue.sort_custom(func(a, b): return a.valeur_or < b.valeur_or)
	return catalogue


## ==============================================================================
## LES BOUTIQUES D'UN LIEU (des marchands qui se souviennent de leurs rayons)
## ==============================================================================

## Les boutiques d'un lieu. Un site qui déclare les siennes (`FicheSite.boutiques`) les donne telles
## quelles : plusieurs marchands, chacun avec son rayon, sa mémoire et sa bourse.
##
## Un lieu qui n'en déclare aucune reçoit UN POINT DE VENTE : un étal VIDE, qui ne propose rien et ne se
## remplit que de ce qu'on lui cède — de quoi vendre son butin dans une bourgade sans marchand. Son
## identifiant est STABLE (« <site>_point_de_vente ») : il a donc son propre état.
static func get_boutiques(site: FicheSite) -> Array[FicheBoutique]:
	var liste: Array[FicheBoutique] = []
	if site == null:
		return liste
	for boutique in site.boutiques:
		if boutique != null:
			liste.append(boutique)
	if liste.is_empty():
		liste.append(_point_de_vente(site))
	return liste


## L'étal d'un lieu qui n'a rien déclaré : sa définition ne propose AUCUN rayon (on lui vend, il ne vend que
## ce qu'il a racheté), et il garde une bourse, sans quoi il ne pourrait pas même racheter.
static func _point_de_vente(site: FicheSite) -> FicheBoutique:
	var fiche := FicheBoutique.new()
	fiche.id = "%s%s" % [site.id, SUFFIXE_POINT_DE_VENTE]
	fiche.nom = Traduction.texte("MARCHE_POINT_DE_VENTE_TEXT_ETAL") % site.get_titre()
	fiche.site_id = site.id
	fiche.description = Traduction.texte("MARCHE_POINT_DE_VENTE_TEXT_ETAL_FORTUNE") % site.get_titre()
	# Aucun réassort à programmer : sa marchandise vient des joueurs.
	fiche.restock_time = 0.0
	return fiche


## Tous les objets d'un dossier ET DE SES SOUS-DOSSIERS : le catalogue se range par système
## (« d20_custom », « d100_ps4 »), et la boutique doit voir les deux.
static func _objets_du_dossier(dossier: String) -> Array[FicheItem]:
	var trouves: Array[FicheItem] = []
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		var modele: FicheItem = load(chemin)
		if modele != null and modele.valeur_or > 0:
			trouves.append(modele)
	for sous_dossier in DirAccess.get_directories_at(dossier):
		trouves.append_array(_objets_du_dossier("%s/%s" % [dossier, sous_dossier]))
	return trouves


## Objets de la guilde que ce marchand accepte de reprendre, du plus cher au moins cher
static func get_revendables(inventaire: Array[FicheItem]) -> Array[FicheItem]:
	var liste: Array[FicheItem] = []
	for item in inventaire:
		if peut_vendre(item):
			liste.append(item)
	liste.sort_custom(func(a, b): return a.valeur_or > b.valeur_or)
	return liste


## ==============================================================================
## LES TRANSACTIONS (rien n'est écrit : c'est l'écran qui débite et encaisse)
## ==============================================================================

## Renvoie { "succes", "message", "cout", "item" }.
## `item` est une COPIE possédable de l'objet de boutique : un .tres est un modèle
## partagé (voir FicheItem.creer_copie), et deux acheteurs ne doivent pas se le partager.
static func acheter(modele: FicheItem, or_disponible: int) -> Dictionary:
	var resultat := { "succes": false, "message": "", "cout": 0, "item": null }

	if modele == null:
		resultat.message = Traduction.texte("COMMON_CET_OBJET_N_EXISTE_PAS_TEXT")
		return resultat

	var cout := prix_achat(modele)
	if cout <= 0:
		resultat.message = Traduction.texte("BOUTIQUE_ACHETER_TEXT_COUT") % modele.get_nom_affiche()
		return resultat

	resultat.cout = cout
	if or_disponible < cout:
		resultat.message = Traduction.texte("BOUTIQUE_ACHETER_TEXT_OR_DISPONIBLE") % [cout - or_disponible, modele.get_nom_affiche()]
		return resultat

	resultat.succes = true
	resultat.item = modele.creer_copie()
	resultat.message = Traduction.texte("BOUTIQUE_ACHETER_TEXT_ACHETE_PO") % [modele.get_nom_affiche(), cout]
	return resultat


## Renvoie { "succes", "message", "gain" }
static func vendre(item: FicheItem) -> Dictionary:
	var resultat := { "succes": false, "message": "", "gain": 0 }

	if not peut_vendre(item):
		resultat.message = Traduction.texte("MARCHE_VENDRE_TEXT_MARCHAND_REPREND")
		return resultat

	var gain := prix_vente(item)
	resultat.succes = true
	resultat.gain = gain
	resultat.message = Traduction.texte("BOUTIQUE_VENDRE_TEXT_VENDU_PO") % [item.get_nom_affiche(), gain]
	# La quête : une vente de plus, pour son prix (voir `Quetes.signaler`). Un objet qui ne vaut rien ne compte
	# pas : le guichet l'ignore (une valeur nulle n'avance aucun objectif).
	Quetes.signaler(int(GameConstants.TypeObjectif.COMMERCE), "", float(gain))
	return resultat
