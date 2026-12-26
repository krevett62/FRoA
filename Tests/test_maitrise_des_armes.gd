extends Node

## LA MAÎTRISE DES ARMES — LES RÈGLES DE L'AUTEUR (25 déc. 2026).
##
## ⭐⭐⭐⭐⭐ LA QUESTION EST UNE UNION (règle du 25 déc. 2026 : « armes qu'un personnage sait manier = union (armes.race,
## armes.classe, armes.dons) : si l'union est vide, il ne sait manier aucune arme ») : les trois sources s'ADDITIONNENT,
## et c'est la FAMILLE de l'arme tenue (`FicheItem.d20_categories` — une arme peut en porter PLUSIEURS, et il suffit
## d'en connaître une : c'est le test en « OU » de l'auteur) qui est comparée à cet ensemble. Ce qu'elle change dépend de
## l'édition :
##
##   • 5e — le bonus de maîtrise est la RÉCOMPENSE de la maîtrise : une arme inconnue n'a pas le terme d'édition de
##     l'attaque ;
##   • 4e — l'arme CONNUE ajoute son propre bonus (`FicheItem.bonus_maitrise_4e`, une donnée du catalogue) ;
##   • 3e — l'arme inconnue se manie à −4 (`GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3`), et ce malus se CUMULE
##     avec la pénalité de la main secondaire.
##
## ⚠️ AUCUN MOT DU CATALOGUE N'EST RECOPIÉ : les familles se lisent dans `GameConstants.CATEGORIES_D20`, les nombres
## dans les constantes — ce fichier éprouve la RÈGLE (qui décide quoi, et où ça s'arrête) et jamais un barème.
##
## ⚠️⚠️ ET LA PORTE COMPTE AUTANT QUE LA RÈGLE : l'ajustement ne vit que dans l'attaque de l'ARME. Le total « attaque »
## nourrit AUSSI les sorts, et c'est ce qui garantit qu'une boule de feu ne paie pas l'épée qu'on ne sait pas tenir
## (voir `test_la_maitrise_ne_touche_pas_les_sorts`, la remarque de l'auteur).
##
## ⭐⭐⭐⭐⭐ ET ELLE SE GAGNE (25 déc. 2026 — « on passera par les capacités (dons) » pour ajouter une maîtrise, « et les
## bonus liés également ») : un effet qui vise `MAITRISE_CATEGORIE_ARME` ENSEIGNE les familles qu'il nomme, et ceux qui
## visent `ATTAQUE_CATEGORIE_ARME` / `DEGATS_CATEGORIE_ARME` donnent un bonus qui ne compte que sur ces familles-là.
## La section 6 les éprouve, et c'est le MÊME point d'accroche (`get_familles_d_armes_maitrisees`).

var echecs: Array[String] = []

## Le niveau des témoins : 9 est un palier des trois formules de terme (la 4e et la 5e y valent 4).
const NIVEAU := 9

## La famille que la classe de l'essai DÉCLARE, et celle qu'elle IGNORE : les deux premières du catalogue — lues, pas
## recopiées (leur ordre n'a aucune importance ; seul compte qu'elles DIFFÈRENT).
var _connue: String = GameConstants.CATEGORIES_D20[0]
var _inconnue: String = GameConstants.CATEGORIES_D20[1]


## ==============================================================================
## 1. LE DÉFAUT : RIEN NE BOUGE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA CONVENTION DE L'AUTEUR (25 déc. 2026) : « armes qu'un personnage sait manier = union (armes.race,
## armes.classe, armes.dons) : si l'union est vide, il ne sait manier aucune arme ». ⚠️⚠️ ET LA PROMESSE « RIEN NE
## BOUGE » TIENT QUAND MÊME, MAIS ELLE A CHANGÉ DE PORTE : ce n'est plus « une classe muette sait tout manier », c'est
## « AUCUNE ARME DU CATALOGUE NE DÉCLARE DE FAMILLE » — et une arme sans famille n'est jamais reprochée. C'est la
## lecture de l'auteur : « comme aucune n'en a actuellement ça ne change rien à nos classes personnages ».
##
## ⚠️⚠️ ET LA CONSÉQUENCE EST ÉPROUVÉE ICI POUR QU'ELLE NE SURPRENNE PERSONNE : le jour où une arme PORTERA une
## famille, une fiche dont l'union est vide la paiera. D'où l'ordre du chantier, dit par l'auteur : « avant de mettre
## des types dans les objets il faut donner les maitrises aux classes et races dans un premier temps ».
func test_le_defaut_ne_change_rien() -> void:
	_debut("Une arme hors catégorie, un monstre, des mains nues : aucun ajustement — même sans aucune maîtrise")
	_verifier(GameConstants.CATEGORIES_D20.size() >= 2, "Le catalogue propose au moins deux familles d'armes")

	# 1. LA CLASSE MUETTE ET L'ARME SANS FAMILLE : le cas de TOUT le catalogue d'aujourd'hui (les 357 armes ont leur
	# liste vide). L'union des maîtrises est vide, mais l'arme ne déclare rien non plus — donc rien n'est reproché.
	var muette: Array[String] = []
	for edition in [
		GameConstants.EditionD20.EDITION_3,
		GameConstants.EditionD20.EDITION_4,
		GameConstants.EditionD20.EDITION_5,
	]:
		var nue := _fiche(edition, muette, "")
		_egal(
			nue.get_ajustement_de_maitrise_de_l_arme(), 0,
			"Une arme sans famille n'est jamais reprochée, même à une fiche qui ne maîtrise RIEN (%s)"
				% GameConstants.get_nom_edition(edition)
		)

	# ⚠️ LE CAS DU MONSTRE : sa classe n'a pas de définition (elle est construite en code, ou absente), donc
	# `get_definition_classe()` rend null — donc aucune maîtrise non plus. Son arme ne déclare pas de famille : rien à
	# payer, et l'attaque naturelle d'un monstre reste intacte.
	var monstre := _fiche(GameConstants.EditionD20.EDITION_3, muette, "", 0, false)
	_egal(
		monstre.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Une fiche sans aucune maîtrise ne paie rien sur une arme hors catégorie"
	)

	# ⚠️ ET UNE FICHE SANS ARME EN MAIN — les poings — n'a rien à se reprocher non plus.
	var mains_nues := _fiche(GameConstants.EditionD20.EDITION_3, [_connue], _connue)
	mains_nues.equipement.erase(GameConstants.SlotType.MAIN_D)
	_egal(
		mains_nues.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Sans arme, aucun ajustement : on ne reproche rien à une attaque naturelle"
	)

	# ⭐⭐⭐⭐⭐ LE CHANGEMENT DE CONVENTION, MESURÉ : une arme CLASSÉE tenue par une fiche qui ne maîtrise rien paie son
	# terme. C'est exactement ce que la nouvelle règle veut dire, et ce qui n'arrivera à personne tant que les objets
	# ne déclarent pas de famille.
	var classee := _fiche(GameConstants.EditionD20.EDITION_5, muette, _inconnue)
	_egal(
		classee.get_ajustement_de_maitrise_de_l_arme(), -classee.get_terme_edition("attaque"),
		"⭐ Une arme CLASSÉE tenue sans aucune maîtrise perd son terme (5e) : la règle est bien vivante"
	)
	_fin("Une arme hors catégorie, un monstre, des mains nues : aucun ajustement")


## ==============================================================================
## 2. LA 5e : LA MAÎTRISE EST LA CONDITION DE SON BONUS
## ==============================================================================

func test_la_cinquieme_demande_la_maitrise() -> void:
	_debut("5e : l'arme inconnue perd le bonus de maîtrise, et rien d'autre")
	var familles: Array[String] = [_connue]
	var avec := _fiche(GameConstants.EditionD20.EDITION_5, familles, _connue)
	var sans := _fiche(GameConstants.EditionD20.EDITION_5, familles, _inconnue)

	_egal(
		avec.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Une arme que la classe connaît garde son bonus de maîtrise"
	)
	# ⚠️ LE TERME SE LIT SUR LA FICHE, il n'est pas recopié ici : ce que la règle retire, c'est exactement ce que
	# `get_terme_edition` ajoute — donc ce que le catalogue dit de l'édition, quel qu'en soit le barème.
	_egal(
		sans.get_ajustement_de_maitrise_de_l_arme(), -avec.get_terme_edition("attaque"),
		"…et l'arme inconnue perd exactement ce terme"
	)
	_egal(
		avec.get_terme_edition("attaque"), avec.get_bonus_edition(),
		"En 5e, le terme de l'attaque EST le bonus de maîtrise"
	)
	_egal(
		sans.get_bonus_attaque_arme(), avec.get_bonus_attaque_arme() - avec.get_terme_edition("attaque"),
		"Le jet d'attaque de l'arme inconnue tombe de ce seul terme : rien d'autre ne bouge"
	)
	_verifier(
		sans.get_bonus_attaque_arme() < avec.get_bonus_attaque_arme(),
		"…donc elle touche moins bien que celle que la classe connaît"
	)

	# ⚠️ ET UNE ARME SANS FAMILLE N'EST PAS UNE ARME INCONNUE : c'est un SECOND garde-fou, et il tient même quand la
	# classe déclare des familles — sans quoi tout le catalogue d'aujourd'hui perdrait son bonus d'un coup.
	var hors_categorie := _fiche(GameConstants.EditionD20.EDITION_5, familles, "")
	_egal(
		hors_categorie.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Une arme hors catégorie n'est jamais reprochée, même à une classe qui déclare des familles"
	)
	_fin("5e : l'arme inconnue perd le bonus de maîtrise, et rien d'autre")


## ==============================================================================
## 3. LA 3e : LE MALUS, ET SON CUMUL
## ==============================================================================

func test_la_troisieme_penalise_l_arme_inconnue() -> void:
	_debut("3e : l'arme inconnue se manie avec le malus du catalogue")
	var familles: Array[String] = [_connue]
	var avec := _fiche(GameConstants.EditionD20.EDITION_3, familles, _connue)
	var sans := _fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue)

	_egal(
		avec.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Une arme connue se manie normalement : la 3e ne donne rien à la maîtrise"
	)
	_egal(
		sans.get_ajustement_de_maitrise_de_l_arme(), GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3,
		"L'arme inconnue se manie avec le malus du catalogue"
	)
	_verifier(
		sans.get_bonus_attaque_arme() < avec.get_bonus_attaque_arme(),
		"…donc elle touche moins bien (le malus est bien un MALUS)"
	)
	_egal(
		sans.get_bonus_attaque_arme(),
		avec.get_bonus_attaque_arme() + GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3,
		"…et d'exactement ce malus"
	)
	_fin("3e : l'arme inconnue se manie avec le malus du catalogue")


## ⚠️ DEMANDE EXPLICITE DE L'AUTEUR : « en 3e les malus sont cumulables ». La pénalité de la main secondaire et la
## maîtrise sont DEUX raisons différentes de toucher moins bien — la main qui n'est pas la bonne, et la famille qu'on
## ne connaît pas : la seconde ne remplace jamais la première (ni l'inverse).
func test_les_malus_de_la_troisieme_se_cumulent() -> void:
	_debut("3e : la pénalité de la main secondaire et la maîtrise s'ajoutent")
	var familles: Array[String] = [_connue]
	var fiche := _fiche(GameConstants.EditionD20.EDITION_3, familles, _connue)
	# La gauche tient une arme que la classe NE connaît PAS : le cas le plus défavorable, et le vrai sujet de l'essai.
	fiche.equipement[GameConstants.SlotType.MAIN_G] = _arme(_inconnue)

	var droite := fiche.get_bonus_attaque_arme()
	var gauche_nue := fiche.get_bonus_attaque_arme(true)
	_verifier(gauche_nue < droite, "La gauche paie déjà la maîtrise avant toute pénalité")

	# Le nombre est celui de L'ESSAI, pas du jeu : c'est la fiche (ou la classe de l'auteur) qui le règle — et c'est
	# justement ce que `penalite_main_secondaire` est (une statistique, donc un don peut la réduire).
	var penalite := 6
	fiche.penalite_main_secondaire = penalite
	_egal(
		fiche.get_bonus_attaque_arme(true), gauche_nue - penalite,
		"La pénalité se retire EN PLUS du malus de maîtrise"
	)
	_egal(fiche.get_bonus_attaque_arme(), droite, "…et la droite ne bouge pas d'un point")
	_egal(
		fiche.get_bonus_attaque_arme(true),
		droite + GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3 - penalite,
		"Le total de la gauche est bien les deux malus réunis"
	)
	_fin("3e : la pénalité de la main secondaire et la maîtrise s'ajoutent")


## ==============================================================================
## 4. LA 4e : LE BONUS DE L'ARME (DE LA DONNÉE)
## ==============================================================================

func test_la_quatrieme_lit_le_bonus_de_l_arme() -> void:
	_debut("4e : c'est l'arme connue qui porte son bonus de maîtrise")
	var familles: Array[String] = [_connue]
	# ⚠️ LA VALEUR EST CELLE DE L'ESSAI (+2/+3 au livre, mais c'est de la DONNÉE) : ce qui se vérifie ici, c'est que le
	# nombre vient de L'ARME et se pose sur le jet, jamais qu'il vaut tant.
	var bonus := 7
	var avec := _fiche(GameConstants.EditionD20.EDITION_4, familles, _connue, bonus)
	var sans_bonus := _fiche(GameConstants.EditionD20.EDITION_4, familles, _connue, 0)
	_egal(avec.get_ajustement_de_maitrise_de_l_arme(), bonus, "L'arme connue ajoute son propre bonus")
	_egal(
		avec.get_bonus_attaque_arme(), sans_bonus.get_bonus_attaque_arme() + bonus,
		"…au jet d'attaque, et à lui seul"
	)
	_egal(
		_fiche(GameConstants.EditionD20.EDITION_4, familles, _inconnue, bonus).get_ajustement_de_maitrise_de_l_arme(),
		0,
		"Le même bonus ne se pose PAS sur une famille que la classe ignore"
	)
	_egal(
		_fiche(GameConstants.EditionD20.EDITION_5, familles, _connue, bonus).get_ajustement_de_maitrise_de_l_arme(),
		0,
		"Et il ne vaut qu'en 4e : la même arme aux mains d'un personnage de 5e ne le touche pas"
	)
	_fin("4e : c'est l'arme connue qui porte son bonus de maîtrise")


## ==============================================================================
## 5. CE QUE LA MAÎTRISE NE TOUCHE PAS
## ==============================================================================

## ⚠️⚠️ LA REMARQUE DE L'AUTEUR, MESURÉE : « en 5e le terme d'édition ne doit pas fuir vers l'attaque des sorts ». La
## base d'attaque de la classe (`get_base_d_attaque`) est la part COMMUNE aux armes et aux sorts — c'est elle que
## `FicheCapacite.get_attaque_de_sort` prend pour les sorts —, et la maîtrise des armes ne doit pas y entrer.
func test_la_maitrise_ne_touche_pas_les_sorts() -> void:
	_debut("La base d'attaque des sorts ne sait rien de la maîtrise des armes")
	var familles: Array[String] = [_connue]
	var avec := _fiche(GameConstants.EditionD20.EDITION_5, familles, _connue)
	var sans := _fiche(GameConstants.EditionD20.EDITION_5, familles, _inconnue)

	_egal(
		sans.get_base_d_attaque(), avec.get_base_d_attaque(),
		"Une arme inconnue ne fait pas baisser la base d'attaque : une boule de feu ne paie pas l'épée"
	)
	_egal(
		avec.get_base_d_attaque(), avec.bonus_attaque + avec.get_terme_edition("attaque"),
		"…et cette base reste la table de la classe plus son terme d'édition"
	)

	# ⚠️ EN 3e NON PLUS : la base y est la progression de la classe, et le −4 de l'arme inconnue ne l'atteint pas.
	var trois := _fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue)
	_egal(
		trois.get_base_d_attaque(), trois.bonus_attaque + trois.get_terme_edition("attaque"),
		"3e : la base d'attaque ne reçoit pas le malus de l'arme inconnue"
	)
	_fin("La base d'attaque des sorts ne sait rien de la maîtrise des armes")


## ==============================================================================

## ⚠️⚠️ POURQUOI UNE FICHE À CLASSE INJECTÉE : aucune classe du projet ne déclare encore de famille maîtrisée (c'est le
## défaut, et il garantit qu'aucune ne bouge). Éprouver la règle demande donc une définition montée à la main — et la
## voie normale (`DefinitionsPersonnage`) est un catalogue statique, sans porte d'écriture. On surcharge la LECTURE de
## la classe, comme `test_editions_d20.gd` le fait pour la progression d'attaque. Rien n'est écrit dans un `.tres`.
class FicheAvecMaitrise extends FicheEntite:
	var def_classe: DefinitionClasse = null
	var def_race: DefinitionRace = null

	func get_definition_classe() -> DefinitionClasse:
		return def_classe

	func get_definition_race() -> DefinitionRace:
		return def_race


## LA FICHE DE CET ESSAI : une édition, les familles que sa classe déclare, et une arme en main de la famille voulue.
## `avec_classe` à faux monte le cas du MONSTRE — une fiche sans définition de classe du tout.
## ⚠️ `familles_en_plus` SERT LE TEST DU « OU » (25 déc. 2026 : une arme peut porter PLUSIEURS familles, une épée
## « épée » + « martiale », et il suffit d'en connaître une) : tous les autres essais n'en passent qu'une.
func _fiche(
	edition: GameConstants.EditionD20,
	familles: Array[String],
	famille_de_l_arme: String,
	bonus_maitrise_4e: int = 0,
	avec_classe: bool = true,
	familles_en_plus: Array[String] = []
) -> FicheEntite:
	var fiche := FicheAvecMaitrise.new()
	fiche.nom = "Témoin de maîtrise"
	fiche.edition = edition
	# ⭐⭐⭐⭐⭐ LE TERME D'ATTAQUE EST UNE DONNÉE (5 janv. 2027) : il ne se calcule plus d'après l'édition de la
	# fiche, il se LIT sur la fiche puis sur sa classe. Le témoin l'écrit donc comme le ferait sa classe —
	# sans quoi, muet, il suivrait la classe du catalogue par défaut (MONSTRE), qui porte la maîtrise.
	fiche.terme_attaque = terme_de_l_edition(edition)
	fiche.level = NIVEAU
	fiche.force = 16
	fiche.bonus_attaque = 3
	fiche.degats = "1d1+2"
	fiche.portee = 1
	if avec_classe:
		var def_classe := DefinitionClasse.new()
		def_classe.nom = "Classe de l'essai"
		def_classe.edition = edition
		def_classe.armes_maitrisees = familles
		fiche.def_classe = def_classe
	fiche.equipement[GameConstants.SlotType.MAIN_D] = _arme(famille_de_l_arme, bonus_maitrise_4e, familles_en_plus)
	return fiche


## Une arme de test : une arme de Force à une main, portant les familles voulues — et rien d'autre qui distingue deux
## témoins l'un de l'autre, pour que tout écart mesuré vienne de la maîtrise.
## ⚠️ SON DÉ EST « 1d1 » (la ficelle des essais d'arme du projet) : un dé à une face rend toujours 1, donc un écart de
## DÉGÂTS mesuré ici ne peut venir que du bonus qu'on étudie, jamais du hasard.
## ⚠️ UNE FAMILLE VIDE (le défaut des essais qui éprouvent l'arme « hors catégorie ») NE COMPTE PAS : la liste de
## l'arme est alors VIDE, ce qui est bien l'état du catalogue.
func _arme(
	famille: String, bonus_maitrise_4e: int = 0, familles_en_plus: Array[String] = []
) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme de l'essai"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	arme.effet_value = "1d1"
	arme.portee = 1
	var familles: Array[String] = []
	for famille_de_l_arme in [famille] as Array[String] + familles_en_plus:
		if not famille_de_l_arme.strip_edges().is_empty():
			familles.append(famille_de_l_arme)
	arme.d20_categories = familles
	arme.bonus_maitrise_4e = bonus_maitrise_4e
	return arme


## UN DON PORTÉ PAR LA FICHE, monté ici : un effet de la cible voulue, avec sa valeur et ses familles d'armes. C'est
## la forme exacte qu'un don du catalogue prend (une CAPACITÉ PASSIVE, voir FicheEntite._modificateurs).
func _don(cible: GameConstants.EffectTarget, formule: String, familles: Array[String]) -> FicheCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = cible
	effet.formule = formule
	effet.categories = familles
	var effets: Array[EffetCapacite] = [effet]
	var don := FicheCapacite.new()
	don.nom = "Don de l'essai"
	don.type = GameConstants.TypeCapacite.PASSIF
	don.effets = effets
	return don


## Rangée sur une fiche : ce que porte un don se lit par `get_capacites_passives` (voir _modificateurs).
func _porter_un_don(fiche: FicheEntite, don: FicheCapacite) -> void:
	var dons: Array[FicheCapacite] = [don]
	fiche.dons = dons


## LA MÊME CHOSE POUR PLUSIEURS DONS — ⚠️ ils se posent D'UN SEUL COUP : une fiche porte la LISTE de ses dons, donc
## en poser un second remplace le premier si on ne les nomme pas tous les deux dans le même tableau.
func _porter_des_dons(fiche: FicheEntite, dons: Array[FicheCapacite]) -> void:
	fiche.dons = dons


## ==============================================================================
## 6. LES EFFETS : UN DON QUI ENSEIGNE UNE FAMILLE, ET LES BONUS QUI LA SUIVENT
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE DON QUI ENSEIGNE UNE FAMILLE (la demande de l'auteur : « on passera par les capacités (dons) » pour
## ajouter une maîtrise). L'effet vise `MAITRISE_CATEGORIE_ARME` et nomme ses familles dans `categories` — c'est la
## MÊME porte que la liste de la classe, et les trois éditions en profitent d'un coup.
func test_un_don_peut_enseigner_une_famille() -> void:
	var titre := "Un don qui enseigne une famille la rend maniée, exactement comme la liste de la classe"
	_debut(titre)
	var familles: Array[String] = [_connue]
	var lecon := _don(GameConstants.EffectTarget.MAITRISE_CATEGORIE_ARME, "0", [_inconnue])

	# --- 5e : la maîtrise est la CONDITION du bonus d'édition, donc apprendre la famille le fait ARRIVER.
	var cinq := _fiche(GameConstants.EditionD20.EDITION_5, familles, _inconnue)
	var cinq_avant := cinq.get_bonus_attaque_arme()
	_verifier(
		not cinq.maitrise_la_famille_d_arme(_inconnue),
		"La famille de cette arme est inconnue de la classe, au départ"
	)
	_porter_un_don(cinq, lecon)
	_verifier(cinq.maitrise_la_famille_d_arme(_inconnue), "Le don l'enseigne : elle est maniée")
	_egal(
		cinq.get_bonus_attaque_arme(), cinq_avant + cinq.get_terme_edition("attaque"),
		"5e : le bonus de maîtrise que la famille inconnue perdait arrive"
	)

	# --- 3e : le malus du catalogue s'EFFACE, de la même façon.
	var trois := _fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue)
	var trois_avant := trois.get_bonus_attaque_arme()
	_porter_un_don(trois, lecon)
	_egal(
		trois.get_bonus_attaque_arme(),
		trois_avant - GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3,
		"3e : le malus de la famille inconnue s'efface"
	)

	# ⚠️ ET LA LISTE SE LIT : la fiche distingue ce que sa CLASSE déclare de ce que ses EFFETS lui ont enseigné — c'est
	# la première que les écrans montreront, et la seconde qui grandit avec les dons.
	_verifier(
		cinq.get_familles_d_armes_maitrisees().has(_inconnue),
		"La liste des familles maniées porte celle du don"
	)
	_verifier(
		cinq.get_familles_d_armes_de_la_classe().has(_connue)
			and not cinq.get_familles_d_armes_de_la_classe().has(_inconnue),
		"…et la liste de la CLASSE, elle, ne bouge pas (elle reste figée)"
	)
	_fin(titre)


## ⭐⭐⭐⭐⭐ LES BONUS QUI SUIVENT UNE FAMILLE (demande de l'auteur : « les bonus liés également »). Deux cibles, un
## seul critère : l'arme TENUE est-elle d'une des familles nommées par l'effet ?
func test_les_bonus_ne_comptent_que_sur_leur_famille() -> void:
	var titre := "Un bonus d'attaque ou de dégâts ne compte que sur les armes de sa famille"
	_debut(titre)
	# ⚠️ La classe connaît LES DEUX familles : ce passage n'étudie donc QUE le bonus, jamais la maîtrise.
	var familles: Array[String] = [_connue, _inconnue]
	var bonus_attaque := 2
	var bonus_degats := 5
	# Les valeurs sont celles de L'ESSAI (ce n'est pas un barème) : ce qu'on mesure, c'est qu'elles se posent au bon
	# endroit et pas ailleurs.
	var fiche := _fiche(GameConstants.EditionD20.EDITION_3, familles, _connue)
	var avant_attaque := fiche.get_bonus_attaque_arme()
	var avant_degats: int = fiche.attaquer_avec_arme().degats
	# ⚠️ LES DEUX DONS SE POSENT ENSEMBLE (voir _porter_des_dons), et les valeurs sont celles de L'ESSAI : ce n'est
	# pas un barème, ce qu'on mesure est l'ENDROIT où chacune se pose.
	var les_dons: Array[FicheCapacite] = [
		_don(GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, str(bonus_attaque), [_connue]),
		_don(GameConstants.EffectTarget.DEGATS_CATEGORIE_ARME, str(bonus_degats), [_connue]),
	]
	_porter_des_dons(fiche, les_dons)
	_egal(
		fiche.get_bonus_d_attaque_par_categorie_d_arme(), bonus_attaque,
		"Le bonus d'attaque se pose sur l'arme de la famille nommée"
	)
	_egal(
		fiche.get_bonus_de_degats_par_categorie_d_arme(), bonus_degats,
		"…et le bonus de dégâts aussi"
	)
	_egal(
		fiche.get_bonus_attaque_arme(), avant_attaque + bonus_attaque,
		"…et le premier entre dans le jet d'attaque de l'arme"
	)
	_egal(
		fiche.attaquer_avec_arme().degats, avant_degats + bonus_degats,
		"…tandis que le second entre dans les dégâts de l'arme"
	)

	# ⚠️⚠️ CE QU'ILS NE TOUCHENT PAS, ET C'EST TOUT L'INTÉRÊT DE CES DEUX CIBLES : la statistique «attaque», donc la
	# base des SORTS (une boule de feu ne gagne pas le bonus d'une épée), et le bonus aux dégâts général.
	_egal(
		fiche.get_stat_totale("attaque"), fiche.bonus_attaque,
		"Le total « attaque » ne bouge pas d'un point : le bonus ne vaut que pour l'ARME"
	)
	_egal(
		fiche.get_base_d_attaque(), fiche.bonus_attaque + fiche.get_terme_edition("attaque"),
		"…et la base d'attaque des sorts non plus"
	)
	_egal(
		fiche.get_stat_totale("degats"), 0,
		"Le bonus aux dégâts GÉNÉRAL reste à zéro : c'est sa sœur conditionnelle qui a parlé"
	)

	# --- ET UNE AUTRE FAMILLE N'Y A PAS DROIT : on remplace l'arme par celle que l'effet ne nomme pas.
	var autre := _fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue)
	_porter_un_don(autre, _don(
		GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, str(bonus_attaque), [_connue]
	))
	_egal(
		autre.get_bonus_d_attaque_par_categorie_d_arme(), 0,
		"Une arme d'une AUTRE famille ne reçoit rien"
	)
	_egal(
		autre.get_bonus_attaque_arme(),
		_fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue).get_bonus_attaque_arme(),
		"…et son jet d'attaque est celui de la même fiche sans le don"
	)

	# --- ⚠️ SANS ARME EN MAIN, LES DEUX SE TAISENT : ni les poings d'un héros ni la griffe d'un monstre n'ont de
	# famille. Ce qu'on veut dire alors s'écrit avec la cible « dégâts », qui existe déjà.
	fiche.equipement.erase(GameConstants.SlotType.MAIN_D)
	_egal(
		fiche.get_bonus_d_attaque_par_categorie_d_arme(), 0,
		"Sans arme en main, le bonus d'attaque par famille se tait"
	)
	_egal(
		fiche.get_bonus_de_degats_par_categorie_d_arme(), 0,
		"…et le bonus de dégâts aussi (l'attaque naturelle n'a pas de famille)"
	)

	# --- ⭐ ET UNE LISTE DE FAMILLES VIDE VAUT « TOUTES LES ARMES » : c'est la façon d'écrire « +1 à l'attaque de
	# toutes les armes » avec cette cible-là, comme `SAUVEGARDES_CONTRE_TYPES` le fait pour les types.
	var large := _fiche(GameConstants.EditionD20.EDITION_3, familles, _inconnue)
	_porter_un_don(large, _don(GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, "1", []))
	_egal(
		large.get_bonus_d_attaque_par_categorie_d_arme(), 1,
		"Une liste vide couvre toutes les familles : le bonus se pose sur n'importe quelle arme"
	)
	_fin(titre)


## ⭐⭐⭐⭐⭐ LE TEST EN « OU », ET LES GROUPEMENTS GÉNÉRIQUES (demande de l'auteur, 25 déc. 2026 : « on pourrait très
## bien en avoir plusieurs (ex "épée", "martiale") avec un test en "or" si tu maitrise l'une des catégories à laquelle
## appartient l'arme : ça permet de créer des groupements génériques »).
##
## Une arme porte donc PLUSIEURS familles — une épée est « épée » ET « martiale » —, et il suffit d'en connaître UNE :
## c'est ce qui permet à un don « armes martiales » de couvrir la hache, l'épée et la masse d'un seul coup, chacune
## continuant de porter sa famille précise.
func test_une_arme_a_plusieurs_familles_se_maitrise_par_une_seule() -> void:
	var titre := "Une arme de deux familles est maniée dès qu'on en connaît une (et un bonus suit la même règle)"
	_debut(titre)
	# Les mots sont LUS dans le catalogue : ici le premier joue le GROUPEMENT, le second la famille précise, et le
	# troisième sert de famille que personne ne connaît.
	var groupement: String = GameConstants.CATEGORIES_D20[0]
	var precise: String = GameConstants.CATEGORIES_D20[1]
	var etrangere: String = GameConstants.CATEGORIES_D20[2]

	# 1. LA CLASSE NE CONNAÎT QUE LE GROUPEMENT, et l'arme les porte tous les deux.
	var par_le_groupement := _fiche(
		GameConstants.EditionD20.EDITION_5, [groupement], groupement, 0, true, [precise]
	)
	_verifier(
		par_le_groupement.maitrise_les_familles_d_une_arme(
			par_le_groupement.get_arme_equipee().d20_categories
		),
		"Une arme « %s » + « %s » est maniée quand la classe ne connaît que « %s »" % [
			groupement, precise, groupement
		]
	)
	_egal(
		par_le_groupement.get_ajustement_de_maitrise_de_l_arme(), 0,
		"…donc elle garde le bonus de maîtrise de la 5e"
	)

	# 2. ET L'INVERSE AUSSI : connaître la famille PRÉCISE suffit, l'arme gardant le groupement.
	var par_la_precise := _fiche(
		GameConstants.EditionD20.EDITION_5, [precise], precise, 0, true, [groupement]
	)
	_egal(
		par_la_precise.get_ajustement_de_maitrise_de_l_arme(), 0,
		"Connaître la famille précise suffit tout autant : le test est bien un « OU »"
	)

	# 3. ⚠️ MAIS UNE CLASSE QUI NE CONNAÎT AUCUNE DES DEUX perd le bonus de maîtrise, exactement comme avant.
	var aucune := _fiche(GameConstants.EditionD20.EDITION_5, [etrangere], precise, 0, true, [groupement])
	_egal(
		aucune.get_ajustement_de_maitrise_de_l_arme(), -aucune.get_terme_edition("attaque"),
		"Une classe qui ne connaît AUCUNE des familles de l'arme perd le bonus de maîtrise"
	)

	# 4. ⭐ ET UN BONUS SUIT LA MÊME RÈGLE : un effet qui nomme UNE des familles de l'arme se pose (l'intersection).
	var avec_bonus := _fiche(
		GameConstants.EditionD20.EDITION_3, [groupement, precise], groupement, 0, true, [precise]
	)
	_porter_un_don(avec_bonus, _don(
		GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, "2", [groupement]
	))
	_egal(
		avec_bonus.get_bonus_d_attaque_par_categorie_d_arme(), 2,
		"Un bonus qui nomme UNE des familles de l'arme se pose"
	)
	_fin(titre)


## ==============================================================================
## LA RACE ENSEIGNE AUSSI DES FAMILLES — L'UNION DES TROIS SOURCES
## ==============================================================================

## ⭐⭐⭐⭐⭐ DEMANDE DE L'AUTEUR, 25 déc. 2026 : « une race enseigne aussi des familles d'armes (un elfe qui sait l'arc,
## un nain qui sait la hache) ? C'est la même mécanique que la classe, avec l'union des deux ». La RACE ajoute donc ses
## familles à celles de la classe (et à celles qu'un don enseigne), sans jamais en retirer une.
##
## ⚠️⚠️ ET LA LIMITE RESTE CELLE DE LA CLASSE : une classe qui ne déclare RIEN sait tout manier (l'état de tout le
## catalogue aujourd'hui), donc une race qui déclare « arc » ne lui retire rien. On éprouve aussi CE garde-fou, pour
## que la règle soit écrite noir sur blanc — c'est le jour où les classes parleront que les listes de race compteront.
func test_la_race_enseigne_ses_familles_a_la_classe() -> void:
	var titre := "Les familles de la race s'ajoutent à celles de la classe, et ne retirent rien"
	_debut(titre)
	var epee := _famille(0)
	var arc := _famille(1)
	var hache := _famille(2)

	# 1. LA CLASSE SEULE : elle ne connaît que la première, donc la troisième paiera son malus.
	var seule := _fiche(GameConstants.EditionD20.EDITION_5, _familles(0), hache)
	_verifier(seule.maitrise_la_famille_d_arme(epee), "La classe connaît sa famille")
	_verifier(
		not seule.maitrise_la_famille_d_arme(hache),
		"…et pas l'autre, qui paiera son malus (le témoin qui prouve que la porte est bien fermée)"
	)

	# 2. LA RACE EN PLUS : elle apprend la deuxième, et la fiche sait maintenant les deux.
	seule.def_race = _la_race(_familles(1))
	_verifier(
		seule.maitrise_la_famille_d_arme(arc),
		"⭐⭐ La race enseigne sa famille : la fiche la maîtrise, sans que la classe en sache rien"
	)
	_verifier(seule.maitrise_la_famille_d_arme(epee), "…et celle de la classe est toujours là")
	_verifier(not seule.maitrise_la_famille_d_arme(hache), "…celle qui n'est nulle part paie toujours")

	# 3. ⭐⭐⭐⭐⭐ L'UNION VIDE VEUT DIRE « AUCUNE ARME » (convention de l'auteur, 25 déc. 2026) : une fiche sans
	# classe, sans race et sans don ne sait RIEN manier — et l'on ne lui reproche rien tant que son arme ne déclare
	# aucune famille (le cas de tout le catalogue, voir la section 1).
	var nue := _fiche(GameConstants.EditionD20.EDITION_5, [] as Array[String], hache)
	_verifier(
		not nue.maitrise_la_famille_d_arme(hache),
		"⭐⭐ Une fiche sans aucune maîtrise ne sait manier AUCUNE famille"
	)
	nue.def_race = _la_race(_familles(1))
	_verifier(
		nue.maitrise_la_famille_d_arme(arc),
		"⭐⭐⭐ …et la RACE seule suffit à lui en apprendre une : l'union des sources, exactement"
	)
	_verifier(not nue.maitrise_la_famille_d_arme(hache), "…les autres restent hors de sa portée")
	_fin(titre)


## LE MOT D'UNE FAMILLE DU CATALOGUE, par son rang — ⚠️ jamais écrit en clair : l'auteur peut renommer ses familles,
## et cet essai suit tout seul. Il n'a besoin que de TROIS mots différents, la liste en porte dix-neuf.
func _famille(rang: int) -> String:
	return GameConstants.CATEGORIES_D20[rang]


## CE MÊME MOT, EN LISTE : c'est la forme que portent une classe, une race et une arme — trois listes, un seul mot
## chacune dans cet essai.
func _familles(rang: int) -> Array[String]:
	var liste: Array[String] = [_famille(rang)]
	return liste


## LA RACE DE CET ESSAI : une définition montée ici, qui n'enseigne que les familles qu'on lui donne. Rien n'est écrit
## dans un `.tres`, et elle n'existe que parce que `FicheAvecMaitrise` surcharge sa lecture.
func _la_race(familles: Array[String]) -> DefinitionRace:
	var def_race := DefinitionRace.new()
	def_race.nom = "Race de l'essai"
	def_race.armes_maitrisees = familles
	return def_race


## ==============================================================================


## Ce qu'une CLASSE déclare comme terme d'attaque dans chaque édition — les formules du catalogue, LISES ici et
## jamais recopiées (voir GameConstants.TERME_DEMI_NIVEAU et DD_BONUS_DE_MAITRISE). C'est le « terme » de la
## règle « terme + table, quelle que soit l'édition » : la 3e n'en veut aucun, la 4e prend la moitié du niveau,
## la 5e la maîtrise.
func terme_de_l_edition(edition: GameConstants.EditionD20) -> String:
	match edition:
		GameConstants.EditionD20.EDITION_4:
			return GameConstants.TERME_DEMI_NIVEAU
		GameConstants.EditionD20.EDITION_5:
			return GameConstants.DD_BONUS_DE_MAITRISE
	return "0"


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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET : un fichier qui pose un autre système et se fait interrompre par
	# une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
