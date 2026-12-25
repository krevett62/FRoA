extends Node

## ⭐⭐⭐⭐ LES CATÉGORIES D'ARME DU d20 — LE VOCABULAIRE QUI DIRA CE QU'UNE CLASSE SAIT MANIER.
##
## Écrit le 25 déc. 2026, en même temps que le champ `FicheItem.d20_categories` (demande de l'auteur : « Pour la
## catégorie d'arme, crée une liste comme pour le SRPG (en la nommant "d20" de la même façon, des string mais
## provenant d'un array pour éviter les erreurs de frappe possibles) »).
##
## CE QUE CE FICHIER GARDE, ET C'EST TOUT SON INTÉRÊT : les QUATRE champs qui portent ce vocabulaire (l'arme, la classe,
## la race, l'effet) proposent EXACTEMENT la CONSTANTE (`GameConstants.CATEGORIES_D20`), et rien d'autre ne le dirait.
## ⭐ Depuis le 25 déc. 2026, leurs menus se CALCULENT depuis elle (voir `MenusDeLInspecteur`) : cet essai éprouve donc
## le MÉCANISME — chacune des quatre fiches est-elle `@tool`, et branchée sur le bon catalogue ? C'est le garde-fou du
## triangle SRPG (voir `test_triangle_des_armes.gd`, même mécanique) appliqué au vocabulaire d'à côté.
##
## ⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI : on lit le catalogue du code, la fiche elle-même, et les armes telles
## qu'elles sont écrites — l'auteur peut donc compléter ses armes sans casser un essai.
##
## ⚠️ Les trois règles de MAÎTRISE (5e : le terme d'édition ne s'ajoute qu'à une arme connue ; 4e : le bonus de
## maîtrise de l'arme ; 3e : −4 sur une arme inconnue) ne sont PAS encore codées : ce champ est leur donnée, pas
## leur règle. Le jour où elles arriveront, c'est `FicheEntite.get_bonus_attaque_arme` qui les portera.

var echecs: Array[String] = []

## LES DEUX DOSSIERS D'ARMES DU d20, comme les autres essais de catalogue nomment les leurs (`test_catalogue_items`
## écrit `res://Resources/Items/d100_ps4`). ⚠️ Le catalogue du jeu lit `CatalogueObjets.DOSSIER` — la RACINE, qui
## contient les systèmes les uns à côté des autres : un essai qui doit parler des ARMES DU d20 nomme donc ses deux
## dossiers, plutôt que de charger trois mille objets de trois jeux pour n'en garder qu'un quart.
const DOSSIERS_DES_ARMES: Array[String] = [
	"res://Resources/Items/d20_edited",
	"res://Resources/Items/d20_custom",
]


## ==============================================================================
## 1. LE VOCABULAIRE PROPOSÉ PAR L'ÉDITEUR
## ==============================================================================

func test_le_menu_propose_exactement_la_liste_du_catalogue() -> void:
	_debut("Le menu déroulant de la catégorie d'arme propose le vocabulaire du catalogue")
	_verifier(
		GameConstants.CATEGORIES_D20.size() >= 3,
		"⭐ Le vocabulaire des familles d'armes est là (%d mots)" % GameConstants.CATEGORIES_D20.size()
	)
	_egal(
		_vocabulaire_propose(FicheItem.new(), "d20_categories"), GameConstants.CATEGORIES_D20,
		"⭐⭐ L'objet propose exactement les familles de GameConstants.CATEGORIES_D20"
	)
	# ⭐⭐⭐⭐ ET LA CLASSE AUSSI (25 déc. 2026) : c'est la liste des familles qu'elle SAIT MANIER, et c'est la même que
	# celle que porte une arme — la comparaison des deux est une égalité de mots, donc les deux menus doivent dire les
	# mêmes. ⚠️ Un menu qui se calcule peut se CASSER (un `_validate_property` retiré, un `@tool` oublié) : c'est
	# exactement ce que cet essai attrape, en ramenant les quatre au même catalogue.
	_egal(
		_vocabulaire_propose(DefinitionClasse.new(), "armes_maitrisees"), GameConstants.CATEGORIES_D20,
		"⭐⭐ La CLASSE propose exactement les mêmes familles, pour les armes qu'elle maîtrise"
	)
	# ⭐⭐⭐⭐ ET UN EFFET AUSSI (25 déc. 2026) : c'est la liste des familles qu'il ENSEIGNE (un don qui donne la
	# maîtrise) ou sur lesquelles porte son bonus (`ATTAQUE_CATEGORIE_ARME`, `DEGATS_CATEGORIE_ARME`). Un champ de plus,
	# un menu de plus à surveiller — et c'est celui qui sert à ÉCRIRE les dons.
	_egal(
		_vocabulaire_propose(EffetCapacite.new(), "categories"), GameConstants.CATEGORIES_D20,
		"⭐⭐ Un EFFET propose exactement les mêmes familles, pour ce qu'il enseigne et pour ses bonus"
	)
	# ⭐⭐⭐⭐ ET LA RACE AUSSI (25 déc. 2026 — « une race enseigne aussi des familles d'armes (un elfe qui sait l'arc,
	# un nain qui sait la hache) ? ») : quatrième recopie, et c'est la même liste, puisqu'une race AJOUTE ses familles
	# à celles de la classe (`FicheEntite.get_familles_d_armes_maitrisees`).
	_egal(
		_vocabulaire_propose(DefinitionRace.new(), "armes_maitrisees"), GameConstants.CATEGORIES_D20,
		"⭐⭐ Une RACE propose exactement les mêmes familles, pour celles qu'elle apprend"
	)
	# ⚠️ ET LES DEUX VOCABULAIRES VOISINS NE SE CONFONDENT PAS : celui du triangle SRPG porte des ÉLÉMENTS (feu,
	# eau, sacré…), celui-ci des FAMILLES d'armes. Un même objet peut porter l'une et l'autre, donc les deux listes
	# n'ont aucune raison d'être égales — on vérifie seulement qu'elles existent toutes les deux.
	_verifier(
		GameConstants.CATEGORIES_SRPG.size() >= 3,
		"Le vocabulaire du triangle SRPG est toujours là, à côté (%d mots)" % GameConstants.CATEGORIES_SRPG.size()
	)
	_fin("Le menu déroulant propose le vocabulaire du catalogue")


## ==============================================================================
## 2. LE CHAMP EST UNE AIDE À LA SAISIE, PAS UN VERROU
## ==============================================================================

## C'est la règle écrite pour `srpg_categorie`, et la même vaut ici : la valeur RANGÉE reste une chaîne, et rien ne
## refuse une famille inattendue — un menu n'est qu'une aide à la saisie. On le mesure sur la fiche elle-même,
## parce que c'est ce qui permet à l'auteur de TAPER une famille nouvelle avant de l'ajouter au catalogue du code.
func test_une_famille_inattendue_reste_permise() -> void:
	_debut("Le champ reste une liste de chaînes : le menu propose, il n'interdit pas")
	var arme := FicheItem.new()
	_egal(arme.d20_categories, [], "Le défaut du champ est VIDE : aucune famille")
	arme.d20_categories = ["une famille inventée"] as Array[String]
	_egal(
		arme.d20_categories, ["une famille inventée"] as Array[String],
		"Une famille hors de la liste reste rangée telle quelle : rien ne la refuse"
	)
	_fin("Le champ reste une liste de chaînes : le menu propose, il n'interdit pas")


## ==============================================================================
## 3. CE QUE LE CATALOGUE ÉCRIT RÉELLEMENT
## ==============================================================================

## ⚠️⚠️ ELLE EST TOLÉRANTE, ET C'EST VOULU : la liste vide est le DÉFAUT (aucune arme du projet ne porte de famille
## aujourd'hui), donc l'essai ne peut pas exiger qu'elles soient remplies — il vérifie seulement qu'AUCUNE n'écrit un
## mot qui n'existe pas dans la liste. C'est la FAUTE DE FRAPPE qu'on attrape, jamais le travail en retard. Et comme
## une arme peut porter PLUSIEURS familles (« épée » + « martiale », le test en « OU » de l'auteur), ce sont toutes
## ses familles qui sont relues, une par une.
func test_aucune_arme_n_ecrit_une_famille_inconnue() -> void:
	_debut("Chaque arme qui déclare des familles les écrit dans la liste")
	var remplies := 0
	var inconnues: Array[String] = []
	var armes := 0
	for chemin in _les_armes():
		armes += 1
		var arme: FicheItem = load(chemin)
		if arme == null or arme.d20_categories.is_empty():
			continue
		for famille in arme.d20_categories:
			remplies += 1
			if not GameConstants.CATEGORIES_D20.has(famille):
				inconnues.append("%s (« %s »)" % [arme.nom, famille])
	print("  %d arme(s) au catalogue, %d famille(s) déclarée(s)" % [armes, remplies])
	_verifier(armes > 0, "Les dossiers d'armes du d20 portent bien des armes (%d)" % armes)
	_verifier(
		inconnues.is_empty(),
		"Aucune arme ne porte une famille hors de GameConstants.CATEGORIES_D20 : %s" % str(inconnues)
	)
	_fin("Chaque arme déclarée s'écrit dans la liste")


## ==============================================================================

## LES ARMES DES DOSSIERS DU d20, par leur chemin — et elles se reconnaissent à leur TYPE : `ARME` est la valeur
## PAR DÉFAUT du champ, donc celle qu'un `.tres` n'écrit jamais (le catalogue porte 300 armures, 300 accessoires et
## 350 armes, et seules ces dernières laissent la ligne `type` vide).
func _les_armes() -> Array[String]:
	var chemins: Array[String] = []
	for dossier_du_d20 in DOSSIERS_DES_ARMES:
		var dossier := DirAccess.open(dossier_du_d20)
		if dossier == null:
			continue
		for nom_fichier in dossier.get_files():
			if not nom_fichier.ends_with(".tres"):
				continue
			var complet := "%s/%s" % [dossier_du_d20, nom_fichier]
			var arme: FicheItem = load(complet)
			if arme != null and arme.type == GameConstants.TypeItem.ARME:
				chemins.append(complet)
	return chemins


## LE VOCABULAIRE QUE L'ÉDITEUR PROPOSE SUR CE CHAMP, lu sur la fiche elle-même (son menu, d'où qu'il vienne : une
## annotation, ou le calcul de la fiche — c'est ce que l'essai nº 1 de `test_types_d_effet.gd` distingue).
##
## ⚠️⚠️ ON PASSE PAR `hint_string`, C'EST-À-DIRE PAR CE QUE L'AUTEUR VOIT RÉELLEMENT dans son menu déroulant — et
## par ce que l'éditeur de données du jeu lit lui aussi (`FormulaireDeRessource` prend la liste des propriétés de la
## ressource) : c'est donc la proposition de l'éditeur qu'on éprouve, pas une constante recopiée à côté, qui pourrait
## être juste pendant que le menu, lui, a divergé.
## ⚠️ Sur un TABLEAU, la même liste est précédée du type de ses éléments (« 4/2:épée,hache ») : on enlève ce
## préfixe, sinon on comparerait un type à un vocabulaire (même règle que le garde-fou du triangle SRPG).
func _vocabulaire_propose(fiche: Object, champ: String) -> Array[String]:
	var liste: Array[String] = []
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) != champ:
			continue
		var mots := str(propriete["hint_string"])
		var deux_points := mots.find(":")
		if deux_points >= 0:
			mots = mots.substr(deux_points + 1)
		for mot in mots.split(",", false):
			liste.append(mot)
		return liste
	return liste


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET : un fichier qui pose un autre système et se fait interrompre
	# par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
