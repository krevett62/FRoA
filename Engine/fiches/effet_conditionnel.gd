@tool
class_name EffetConditionnel
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE CE QUI EST REGARDÉ EN FACE, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ CETTE FICHE EST `@tool` POUR CELA, ET RIEN D'AUTRE : l'inspecteur de Godot ne construit pas d'instance d'un
## script qui ne l'est pas, donc il n'appellerait jamais cette fonction — et sans elle, `categories` n'aurait aucun menu,
## sa liste n'étant plus recopiée (elle vit dans `GameConstants.CATEGORIES_SRPG` et nulle part ailleurs). Voir
## `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "categories":
		MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)

## ⭐⭐⭐⭐⭐ UN EFFET QUI NE S'APPLIQUE QUE CONTRE CERTAINS ADVERSAIRES (22 déc. 2026).
##
## Demande de l'auteur : « le but de tout ça c'est de pouvoir poser sur un objet ou une capacité un ou plusieurs
## "effets" (nos fameuses ficheeffet capable de faire X choses différentes) conditionnel quand on utilise cet objet
## contre : 1. une race 2. une classe 3. une catégorie de la liste (SRPG_categorie) — ces effets sont au bénéfice du
## porteur vs la catégorie/classe/race si strong_vs, au détriment du porteur si weak_vs ».
##
## ⚠️⚠️ CE QUI A CHANGÉ LE JOUR OÙ IL A DIT ÇA, ET POURQUOI (sa remarque, le même jour) : « je t'avoue que je ne
## comprends pas le principe d'avoir ce BONUS_CONTRE_PEUBLES qui liste une constante de bonus dans le code (ça pollue
## les milliers de constantes qu'on a déjà) ». Il avait raison sur le fond : la DONNÉE n'a rien à faire dans le code, et
## la VALEUR d'un avantage n'a rien à faire dans une règle. Tout vit donc ici, sur la fiche de ce qui s'en sert — et
## c'est ce même objet de données qui remplace l'ancien couple `srpg_effective_vs` / `srpg_weak_vs`, dont la valeur,
## elle, restait à écrire dans le code : c'est exactement ce que l'auteur refusait.
##
## LES TROIS SUJETS SE LISENT TOUS SUR L'AUTRE :
##   • `categories` — la CATÉGORIE SRPG (`GameConstants.CATEGORIES_SRPG`) de ce qui me frappe : l'arme que l'autre
##     tient, ou le pouvoir qu'il lance. C'est le triangle des armes, « mon épée est forte contre les haches » ;
##   • `races` — la RACE de l'autre (« viser un humain ») ;
##   • `classes` — sa CLASSE.
## ⚠️ LES TROIS SE CUMULENT SUR UNE MÊME ENTRÉE, et une liste VIDE veut dire « je ne regarde pas ce sujet-là » — ce
## n'est pas un joker : une entrée dont les trois listes sont vides ne se déclenche JAMAIS (la règle du silence).
##
## ⚠️⚠️ LE SENS NE CHANGE PAS LE SIGNE DE CE QUE TU ÉCRIS : `FORT` et `FAIBLE` sont deux RANGEMENTS (« ce que j'y
## gagne », « ce que ça me coûte »), et c'est TA formule qui porte le signe (« 2 » ou « -2 »). Le jour où une règle
## voudra donner un prix global à l'avantage du triangle, c'est ce champ qu'elle lira.
##
## ⭐⭐ CE QU'UN COUP SAIT LIRE DE TOI, ET CE QUI RESTE DE CÔTÉ : `BonusConditionnels` ouvre DEUX listes de cibles
## d'effet — ce que celui qui FRAPPE se donne (l'attaque, la magie, les dégâts, l'attaque de sort, le nombre
## d'attaques, et les bonus au toucher, au critique et à la puissance) et ce que celui qui ENCAISSE se donne (la CA,
## la Défense et la MDF du d100, et les trois sauvegardes) — voir `CIBLES_DU_FRAPPEUR` et `CIBLES_DE_LA_CIBLE`, qui
## sont tout ce qu'il y a à toucher pour en ouvrir une de plus. ⚠️ Un effet qui vise des PV, un état ou une résistance
## est ignoré en silence, plutôt que d'inventer une mécanique — c'est voulu.
##
## ⚠️⚠️ CE COMMENTAIRE N'ANNONÇAIT QUE TROIS STATISTIQUES (`ATTAQUE`, `DEGATS` et `AC`) : c'était l'état d'avant la
## seconde demande de l'auteur du 22 déc. 2026, celle qui a ouvert « l'ensemble des défenses (CA, jets de
## sauvegardes) » et les stats dérivées du d100. Corrigé le 24 déc. 2026.
##
## ⚠️ ET CE QUI N'EST TOUJOURS PAS LU : les entrées portées par les ÉTATS (`etats_actifs`) et par la main secondaire.

## DE QUEL CÔTÉ RANGER CETTE ENTRÉE : ce que le PORTEUR y gagne (`FORT`), ou ce que ça lui coûte (`FAIBLE`).
enum Avantage {
	FORT,
	FAIBLE,
}

@export_group("Ce que je regarde en face")
## ⭐ DE QUEL CÔTÉ RANGER CETTE ENTRÉE : ce que le PORTEUR y GAGNE (`FORT`), ou ce que ça lui COÛTE (`FAIBLE`). C'est
## le `strong_vs` / `weak_vs` de l'auteur, et c'est la seule chose que ce champ fait — il ne change pas le signe de tes
## formules (voir le commentaire du haut).
@export var avantage: Avantage = Avantage.FORT
## ⭐ LA MÊME LISTE DÉROULANTE QUE `srpg_categorie`, CALCULÉE DEPUIS LE CATALOGUE (25 déc. 2026) : une catégorie de ce
## qui me frappe, dont les mots vivent dans `GameConstants.CATEGORIES_SRPG` et nulle part ailleurs — cette fiche la
## demande dans son `_validate_property` (voir `MenusDeLInspecteur`). ⚠️ Les accents comptent (« épée » n'est pas
## « epee »), c'est le seul piège de ce vocabulaire libre — et le menu déroulant supprime la faute de frappe, pas
## l'oubli. ⚠️ Un mot hors menu reste permis et se range tel quel.
@export var categories: Array[String] = []
## ⚠️ LES RACES ET LES CLASSES SONT DÉSIGNÉES PAR LEURS ÉNUMÉRÉS DU JEU (`GameConstants.Races` / `Classes`), donc
## impossibles à mal orthographier — contrairement aux catégories, qui sont des mots libres.
@export var races: Array[GameConstants.Races] = []
## Les CLASSES visées par cette entrée (vide = aucune classe n'est visée) — les mêmes listes que `races` et `categories`.
@export var classes: Array[GameConstants.Classes] = []

@export_group("Ce que cela me fait")
## ⭐⭐⭐ TES EFFETS, LES VRAIS (`EffetCapacite`) : ils gardent tout ce qu'ils savent faire ailleurs — leur `formule`,
## leur `type`, leurs paliers de niveau — et c'est leur `cible_stat` qui dit quelle étape du coup ils touchent
## (`ATTAQUE` pour le dé, `DEGATS` pour les dégâts, `AC` pour la défense).
##
## ⚠️⚠️ LEUR VALEUR EST LUE À SA MOYENNE, ET JAMAIS AU DÉ (voir `BonusConditionnels`) : un « 1d6 » vaut donc 3, et
## « 2 » vaut 2. C'est ce qui garantit que l'aperçu affiché et le dé joué disent la même chose — un bonus conditionnel
## qui tirerait un dé décalerait TOUS les jets suivants du combat, et le joueur rejouerait sa partie autrement.
@export var effets: Array[EffetCapacite] = []


## CETTE ENTRÉE PARLE-T-ELLE DE CET ADVERSAIRE ? Vrai dès qu'UN des trois sujets recoupe — les listes vides ne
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


## CETTE ENTRÉE EST-ELLE DE CE CÔTÉ-LÀ, ET PARLE-T-ELLE DE CETTE CATÉGORIE ? C'est la question de l'ancienne paire
## `est_efficace_contre` / `est_faible_contre`, posée aux entrées au lieu de deux tableaux de mots.
func parle_de_cette_categorie(avantage_voulu: Avantage, categorie: String) -> bool:
	if avantage != avantage_voulu:
		return false
	return un_mot_commun(categories, [categorie])


## LA COMPARAISON DE MOTS DU PROJET : sans la casse ni les espaces autour, mais sans rien deviner (« demi-elfe » n'est
## pas « elfe », et « hache de jet » n'est pas « hache »). ⚠️ Les accents, eux, COMPTENT.
##
## ⚠️ C'EST LA TROISIÈME FOIS QUE CELLE-CI S'ÉCRIT (`ReglesD20.les_types_se_recoupent` pour les sauvegardes, et le
## `_la_categorie_est_dans` des deux fiches) : elles disent la même chose, et elles seront rassemblées en une seule le
## jour où le triangle branchera ses valeurs — le credo du projet étant qu'une règle n'a qu'un endroit.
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
