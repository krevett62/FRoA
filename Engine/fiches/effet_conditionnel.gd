@tool
class_name EffetConditionnel
extends Resource


## Menu de ce qui est regardé en face, calculé depuis le catalogue.
##
## Cette fiche est `@tool` pour cela : l'inspecteur ne construit pas d'instance d'un script qui ne l'est pas,
## donc il n'appellerait jamais cette fonction, et `categories` n'aurait aucun menu — sa liste vit dans
## `GameConstants.CATEGORIES_SRPG` et nulle part ailleurs. Voir `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "categories":
		MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)

## Un effet qui ne s'applique que contre certains adversaires.
##
## Les trois sujets se lisent tous sur l'autre : `categories` — la CATÉGORIE SRPG
## (`GameConstants.CATEGORIES_SRPG`) de ce qui me frappe, l'arme que l'autre tient ou le pouvoir qu'il lance
## (le triangle des armes) ; `races` — la RACE de l'autre ; `classes` — sa CLASSE. Les trois se cumulent sur
## une même entrée, et une liste VIDE veut dire « je ne regarde pas ce sujet-là » : une entrée dont les trois
## listes sont vides ne se déclenche JAMAIS.
##
## `FORT` et `FAIBLE` sont deux RANGEMENTS (« ce que j'y gagne », « ce que ça me coûte ») ; le signe vient de
## la formule écrite sur l'effet (« 2 » ou « -2 »).
##
## Ce qu'un coup sait lire : `BonusConditionnels` ouvre deux listes de cibles d'effet — `CIBLES_DU_FRAPPEUR`
## (l'attaque, la magie, les dégâts, l'attaque de sort, le nombre d'attaques, les bonus au toucher, au
## critique et à la puissance) et `CIBLES_DE_LA_CIBLE` (la CA, la Défense et la MDF du d100, les trois
## sauvegardes) : ce sont elles qu'il faut toucher pour en ouvrir une de plus. Un effet qui vise des PV, un
## état ou une résistance est ignoré en silence. Ne sont pas lus non plus les entrées portées par les ÉTATS
## (`etats_actifs`) et par la main secondaire.

## DE QUEL CÔTÉ RANGER CETTE ENTRÉE : ce que le PORTEUR y gagne (`FORT`), ou ce que ça lui coûte (`FAIBLE`).
enum Avantage {
	FORT,
	FAIBLE,
}

@export_group("Ce que je regarde en face")
## De quel côté ranger cette entrée : ce que le PORTEUR y gagne (`FORT`), ou ce que ça lui coûte (`FAIBLE`).
## Il ne change pas le signe des formules (voir le commentaire du haut).
@export var avantage: Avantage = Avantage.FORT
## Liste déroulante calculée depuis le catalogue : une catégorie de ce qui me frappe, dont les mots vivent
## dans `GameConstants.CATEGORIES_SRPG` (voir `_validate_property` et `MenusDeLInspecteur`). Les accents
## comptent (« épée » n'est pas « epee »). Un mot hors menu reste permis et se range tel quel.
@export var categories: Array[String] = []
## Les races et les classes sont désignées par leurs énumérés du jeu (`GameConstants.Races` / `Classes`),
## donc impossibles à mal orthographier — contrairement aux catégories, qui sont des mots libres.
@export var races: Array[GameConstants.Races] = []
## Les CLASSES visées par cette entrée (vide = aucune classe n'est visée) — les mêmes listes que `races` et `categories`.
@export var classes: Array[GameConstants.Classes] = []

@export_group("Ce que cela me fait")
## Les effets, les vrais (`EffetCapacite`) : ils gardent leur `formule`, leur `type`, leurs paliers de niveau,
## et c'est leur `cible_stat` qui dit quelle étape du coup ils touchent (`ATTAQUE` pour le dé, `DEGATS` pour
## les dégâts, `AC` pour la défense).
##
## Leur valeur est lue à sa MOYENNE, jamais au dé (voir `BonusConditionnels`) : « 1d6 » vaut 3, « 2 » vaut 2.
## Un bonus conditionnel qui tirerait un dé décalerait tous les jets suivants du combat.
@export var effets: Array[EffetCapacite] = []


## Cette entrée parle-t-elle de cet adversaire ? Vrai dès qu'UN des trois sujets recoupe — les listes vides ne
## comptent pas, donc une entrée sans aucune liste ne parle de personne.
func correspond(
		categories_de_l_autre: Array[String],
		race_de_l_autre: GameConstants.Races,
		classe_de_l_autre: GameConstants.Classes
	) -> bool:
	if un_mot_commun(categories, categories_de_l_autre):
		return true
	if races.has(race_de_l_autre):
		return true
	if classes.has(classe_de_l_autre):
		return true
	return false


## Cette entrée est-elle de ce côté-là, et parle-t-elle de cette catégorie ?
func parle_de_cette_categorie(avantage_voulu: Avantage, categorie: String) -> bool:
	if avantage != avantage_voulu:
		return false
	return un_mot_commun(categories, [categorie])


## La comparaison de mots du projet : sans la casse ni les espaces autour, mais sans rien deviner
## (« demi-elfe » n'est pas « elfe », « hache de jet » n'est pas « hache »). Les accents, eux, COMPTENT.
##
## Même règle que `ReglesD20.les_types_se_recoupent` pour les sauvegardes et le `_la_categorie_est_dans` des
## deux fiches : à rassembler en une seule le jour où le triangle branchera ses valeurs.
static func un_mot_commun(liste: Array[String], autres: Array[String]) -> bool:
	for mot in liste:
		var propre := mot.strip_edges()
		if propre.is_empty():
			continue
		for autre in autres:
			var cherche := autre.strip_edges()
			if not cherche.is_empty() and propre.nocasecmp_to(cherche) == 0:
				return true
	return false
