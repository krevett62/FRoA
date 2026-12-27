extends Node

## ⭐⭐⭐⭐⭐ L'ÉDITION D'UN SORT, ET LES DEUX SENTINELLES DE SA FICHE (6 janv. 2027).
##
## Trois décisions de l'auteur, prises le même jour, et c'est ce fichier qui les empêche de se défaire :
##
##   1. `FicheCapacite.edition` — le pendant de `DefinitionClasse.edition`, MÊME DÉFAUT (la 5e) : une classe ne
##      propose que les sorts de SON édition (3e / 4e / 5e) ;
##   2. `FicheCapacite.cout_mana` passe de 5 à 0 : un pouvoir qui ne dit rien ne coûte rien ;
##   3. `FicheCapacite.niveau_slot` passe de 1 à -1, qui veut dire « ceci n'est pas un sort » — l'effet d'une
##      potion, une fiole, la riposte d'une arme ne se proposent donc plus à l'apprentissage d'un mage.
##
## ⚠️⚠️ AUCUNE DE CES RÈGLES NE SE VÉRIFIE SUR UNE VALEUR DU CATALOGUE (la règle des essais du projet) : les
## sorts sont TROUVÉS PAR LEUR PROPRIÉTÉ, et le sort emprunté est RENDU tel quel à la fin de chaque essai (le
## catalogue est partagé par toute la suite, dans un seul processus).
##
## ⚠️ ET LE d100 GARDE TOUT : l'édition est une notion du d20, et l'emplacement n'existe que chez lui — les deux
## verrous le disent au même endroit (voir FicheEntite._est_vraiment_un_sort, qui a été corrigé pour ça le jour
## même).

var echecs: Array[String] = []

var _classe: DefinitionClasse = null
var _sauvegarde: Dictionary = {}
var _sort: FicheCapacite = null
var _edition_du_sort: int = -1


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	_rendre()
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## UN VRAI SORT DU d20, TROUVÉ PAR SA PROPRIÉTÉ — jamais par son identifiant, qui suit les imports : un sort
## vivant (ses effets sont traduits) qui demande un emplacement. Rend null quand le catalogue n'en porte aucun,
## et l'essai le dit alors au lieu de tomber pour une raison qui n'est pas la sienne.
func _un_vrai_sort() -> FicheCapacite:
	for cap in CatalogueCapacites.get_par_categorie("Sort", GameConstants.SystemeRegles.D20):
		if cap.a_des_effets_reels() and cap.niveau_slot > 0:
			return cap
	return null


## ⭐⭐⭐ UN SORT QUE CE PERSONNAGE PEUT RÉELLEMENT SE VOIR PROPOSER (7 janv. 2027) — et c'est LA FICHE qui répond.
##
## ⚠️⚠️ POURQUOI CETTE RECHERCHE EXISTE : une face ne doit pas tomber pour une raison qui ne la regarde pas. Depuis que
## le pool d'un choix écarte ce qui n'est pas de la classe du personnage (voir fiche_entite::_ajouter_candidat, règles
## 2, 2bis, 3 et 4), un sort pris au hasard dans le catalogue — le premier sort vivant à emplacement — ne lui est plus
## forcément proposable : la face de l'ÉDITION mesurait alors « zéro candidat » pour un sort de clerc donné à un mage.
## ⭐ Plutôt que de redire ici les règles du pool (édition, appartenance, effets, emplacement du niveau), on les POSE À
## LA FICHE : elle seule les tient, et une face qui les recopierait tomberait chaque fois qu'elles bougent.
func _un_sort_proposable_a(perso: FicheEntite) -> FicheCapacite:
	var def_classe := perso.get_definition_classe()
	if def_classe == null:
		return null
	for cap in CatalogueCapacites.get_par_categorie("Sort", def_classe.systeme):
		var candidats: Array[FicheCapacite] = []
		perso._ajouter_candidat(candidats, cap, [] as Array[FicheCapacite])
		if not candidats.is_empty():
			return cap
	return null


## EMPRUNTE une définition de classe du catalogue : tout ce que les essais touchent est retenu, et rendu.
func _emprunter(id_classe: GameConstants.Classes) -> DefinitionClasse:
	_classe = DefinitionsPersonnage.get_classe(id_classe)
	_sauvegarde = {
		"systeme": _classe.systeme,
		"edition": _classe.edition,
		"emplacements": (_classe.emplacements as Array).duplicate(),
		"sorts_disponibles": _classe.sorts_disponibles.duplicate(),
		"connait_toute_sa_liste": _classe.connait_toute_sa_liste,
	}
	return _classe


func _rendre() -> void:
	# ⚠️ LE SORT D'ABORD : il vit dans le CATALOGUE, partagé par toute la suite — un essai qui le laisserait dans
	# une autre édition ferait tomber tous ceux qui le suivent, pour une raison qui n'est pas la leur.
	if _sort != null and _edition_du_sort >= 0:
		_sort.edition = _edition_du_sort as GameConstants.EditionD20
		_sort = null
		_edition_du_sort = -1
	if _classe == null:
		return
	_classe.systeme = _sauvegarde["systeme"]
	_classe.edition = _sauvegarde["edition"]
	_classe.emplacements.assign(_sauvegarde["emplacements"])
	_classe.sorts_disponibles.assign(_sauvegarde["sorts_disponibles"])
	_classe.connait_toute_sa_liste = _sauvegarde["connait_toute_sa_liste"]
	_classe = null


## UNE FICHE de test portant une classe : c'est elle qui répond de l'édition et du système.
func _perso(id_classe: GameConstants.Classes, niveau: int = 1) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = id_classe
	perso.edition = FicheEntite.EDITION_SELON_LA_CLASSE
	perso.level = niveau
	# ⚠️ Un emplacement de niveau 1, pour que le filtre « un sort n'entre qu'avec les emplacements de son
	# niveau » ne soit pas, lui, la raison d'un refus : c'est le filtre de l'ÉDITION qu'on veut éprouver ici.
	perso.spell_slots_max.assign([1])
	perso.spell_slots_actuels.assign([1])
	return perso


## Les candidats d'un choix de sort qui ne contient QUE le sort emprunté : on regarde ce que le moteur en fait.
func _candidats_du_sort(perso: FicheEntite) -> Array[FicheCapacite]:
	var logs: Array[String] = []
	perso._ouvrir_un_choix("sort", 1, [_sort.id] as Array[String], 1, logs)
	if perso.choix_en_attente.is_empty():
		return [] as Array[FicheCapacite]
	return perso.get_candidats_choix(0)


## ==============================================================================
## 1. LE DÉFAUT DE L'ÉDITION, DES DEUX CÔTÉS
## ==============================================================================

func test_les_deux_defauts_s_accordent() -> void:
	var titre := "Une capacité et une classe qui ne disent rien jouent la MÊME édition"
	_debut(titre)

	# ⭐⭐⭐ C'EST LA RÈGLE QUI COMPTE, et elle ne recopie aucune valeur : « défaut sur 5e comme pour le reste »
	# veut dire que les deux champs sont MUETS ensemble — une capacité qui ne dit rien suit donc la classe qui ne
	# dit rien, sans qu'aucune donnée ait à l'écrire.
	var capacite := FicheCapacite.new()
	var classe := DefinitionClasse.new()
	_egal(
		capacite.edition, classe.edition,
		"Le défaut de la capacité est celui de la classe (le champ de l'auteur : « comme pour le reste »)"
	)
	_verifier(
		not GameConstants.get_nom_edition(capacite.edition).is_empty(),
		"…et c'est une des trois éditions du d20, pas un nombre orphelin"
	)

	_fin(titre)


## ==============================================================================
## 2. LA CLASSE NE PROPOSE QUE LES SORTS DE SON ÉDITION
## ==============================================================================

## ⭐⭐⭐⭐ LA FACE PARLE DE L'ÉDITION, ET DE RIEN D'AUTRE (réparée le 7 janv. 2027) : son sort est désormais un sort que
## CE personnage peut réellement se voir proposer (voir `_un_sort_proposable_a`), sans quoi elle tombait pour une raison
## étrangère à son sujet — un sort de clerc donné à un mage, écarté par la règle d'appartenance. Ensuite elle ne bouge
## qu'UNE chose (l'édition), et c'est exactement ce qu'elle veut mesurer.
func test_une_classe_ne_propose_que_les_sorts_de_son_edition() -> void:
	var titre := "Un sort d'une autre édition n'est pas proposé à la classe"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	var perso := _perso(GameConstants.Classes.MAGE)
	_sort = _un_sort_proposable_a(perso)
	if _sort == null:
		_verifier(false, "Le catalogue ne porte aucun sort proposable à ce personnage : l'essai ne peut rien éprouver")
		_fin(titre)
		return
	_edition_du_sort = int(_sort.edition)
	# ⚠️ DEUX ÉDITIONS QUI DIFFÈRENT VRAIMENT, trouvées dans l'énuméré lui-même : l'essai ne décide pas laquelle
	# est « la bonne », il regarde seulement si le filtre lit la donnée.
	_verifier(
		GameConstants.EditionD20.values().size() >= 2,
		"Les trois éditions du d20 sont déclarées"
	)

	# 1. LE SORT EST DE L'ÉDITION DE LA CLASSE : il se propose.
	_sort.edition = def_classe.edition
	_egal(_candidats_du_sort(perso).size(), 1, "Le sort de l'édition de la classe est proposé")

	# 2. LE MÊME SORT, DANS UNE AUTRE ÉDITION : il disparaît du choix.
	var autre := _une_autre_edition(def_classe.edition)
	_sort.edition = autre
	_egal(
		int(_sort.edition), int(autre),
		"L'essai a bien changé l'édition du sort (le champ est lu par la fiche, pas par le disque)"
	)
	_egal(
		_candidats_du_sort(perso).size(), 0,
		"Le même sort, dans une autre édition, n'est plus proposé"
	)

	_fin(titre)


## UNE AUTRE ÉDITION QUE CELLE-LÀ, prise dans l'énuméré (aucune valeur recopiée).
func _une_autre_edition(edition: GameConstants.EditionD20) -> GameConstants.EditionD20:
	for candidate in GameConstants.EditionD20.values():
		if int(candidate) != int(edition):
			return candidate as GameConstants.EditionD20
	return edition


## ==============================================================================
## 3. LA MÊME RÈGLE POUR LA LISTE QU'UNE CLASSE REÇOIT D'UN BLOC (le clerc)
## ==============================================================================

func test_la_liste_d_une_classe_suit_la_meme_regle() -> void:
	var titre := "La liste entière d'une classe ne prend que les sorts de son édition"
	_debut(titre)

	_sort = _un_vrai_sort()
	if _sort == null:
		_verifier(false, "Le catalogue ne porte aucun sort vivant à emplacement : l'essai ne peut rien éprouver")
		_fin(titre)
		return
	_edition_du_sort = int(_sort.edition)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	var perso := _perso(GameConstants.Classes.MAGE)
	# ⚠️ LA VOIE DE LA LISTE ENTIÈRE est celle du clerc : la classe CONNAÎT toute sa liste, et c'est
	# `appliquer_sorts_de_liste` qui la lui donne — les sorts dont elle a les emplacements.
	def_classe.connait_toute_sa_liste = true
	def_classe.sorts_disponibles.assign([_sort.id] as Array[String])
	# ⚠️ SANS EMPLACEMENT DE CE NIVEAU, la liste ne le prend pas non plus : on écarte ce refus-là pour ne juger
	# que l'édition (le personnage de l'essai en a un, voir _perso).
	perso.spell_slots_max.assign([_sort.niveau_slot])
	perso.spell_slots_actuels.assign([_sort.niveau_slot])

	_sort.edition = def_classe.edition
	var de_l_edition := perso.appliquer_sorts_de_liste()
	# ⚠️⚠️ ON REGARDE SI CE SORT-LÀ EST ENTRÉ, ET NON COMBIEN LA LISTE EN REND (6 janv. 2027) : la classe
	# reçoit AUSSI tout ce que le champ `classes` des sorts lui donne (la passe de données du même jour
	# rattache les 408 sorts du compendium à leurs classes), et un compte fixe serait tombé pour cette raison,
	# qui n'est pas celle de cet essai.
	_verifier(
		de_l_edition.has(_sort),
		"Le sort de l'édition de la classe entre dans sa liste (%d sort(s) reçus)" % de_l_edition.size()
	)

	var oublie := FicheEntite.new()
	oublie.nom = "Cobaye"
	oublie.classe = GameConstants.Classes.MAGE
	oublie.edition = FicheEntite.EDITION_SELON_LA_CLASSE
	oublie.spell_slots_max.assign([_sort.niveau_slot])
	oublie.spell_slots_actuels.assign([_sort.niveau_slot])
	_sort.edition = _une_autre_edition(def_classe.edition)
	var autre_edition := oublie.appliquer_sorts_de_liste()
	_verifier(
		not autre_edition.has(_sort),
		"Le même sort, dans une autre édition, n'entre PAS dans la liste"
	)

	_fin(titre)


## ==============================================================================
## 4. LA SENTINELLE DU NIVEAU D'EMPLACEMENT (« ceci n'est pas un sort »)
## ==============================================================================

func test_la_sentinelle_du_niveau_d_emplacement() -> void:
	var titre := "Trois valeurs pour un niveau d'emplacement : -1 n'est pas un sort, 0 est un tour de magie"
	_debut(titre)

	var capacite := FicheCapacite.new()
	_verifier(
		capacite.n_est_pas_un_sort(),
		"Une capacité neuve n'est pas un sort : le défaut du champ le dit (l'auteur : « tout ce qui n'est pas vraiment un sort »)"
	)

	capacite.niveau_slot = 0
	_verifier(not capacite.n_est_pas_un_sort(), "Un tour de magie (0) EST un sort")
	capacite.niveau_slot = 1
	_verifier(not capacite.n_est_pas_un_sort(), "Un sort de niveau 1 en est un")

	_fin(titre)


func test_ce_qui_n_est_pas_un_sort_ne_se_propose_pas() -> void:
	var titre := "L'effet d'un objet rangé avec les sorts n'est plus proposé à un mage"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	var perso := _perso(GameConstants.Classes.MAGE)
	perso.spell_slots_max.assign([1])
	perso.spell_slots_actuels.assign([1])

	# LE FAUX SORT : la catégorie par défaut est « Sort », et le champ de l'auteur n'est pas rempli — c'est
	# exactement l'effet d'une potion rangé au catalogue avec les sorts (voir FicheCapacite.n_est_pas_un_sort).
	# ⚠️ IL PORTE UN EFFET, sans quoi il serait écarté pour une AUTRE raison (un sort qui ne fait rien ne se
	# propose pas non plus, voir FicheCapacite.a_des_effets_reels) et l'essai ne prouverait rien de son niveau.
	var faux := FicheCapacite.new()
	faux.id = "effet_de_potion_de_l_essai"
	faux.nom = "Effet de potion de l'essai"
	faux.effets.append(EffetCapacite.new())

	var liste: Array[FicheCapacite] = []
	perso._ajouter_candidat(liste, faux, [] as Array[FicheCapacite])
	_egal(liste.size(), 0, "Il n'est pas proposé : ce n'est pas un sort")

	# …ET LE MÊME, DÈS QU'IL DIT SON NIVEAU : il se propose comme les autres sorts.
	faux.niveau_slot = 1
	liste.clear()
	perso._ajouter_candidat(liste, faux, [] as Array[FicheCapacite])
	_egal(liste.size(), 1, "Le même, écrit comme un sort de niveau 1, est proposé")

	_fin(titre)


## ==============================================================================
## 5. LE d100 GARDE TOUT SON CATALOGUE
## ==============================================================================

## ⭐⭐⭐⭐ LA RÉGRESSION QUE CES DEUX VERROUS ONT FRÔLÉE, ET C'EST POURQUOI CET ESSAI EXISTE (6 janv. 2027) : la
## sentinelle -1 dit « cet objet ne dépense aucun emplacement de sort », or le d100 paie ses sorts en TP et n'a
## AUCUNE notion d'emplacement. Sans le garde du système, tous ses sorts étaient marqués « pas un sort » et son
## pool de choix tombait à zéro (mesuré : Tests/test_montee_niveau.gd, « le pool par défaut »).
func test_le_d100_n_est_pas_touche_par_les_verrous_du_d20() -> void:
	var titre := "Hors du d20, ni l'édition ni la sentinelle n'écartent quoi que ce soit"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.systeme = GameConstants.SystemeRegles.D100
	var perso := _perso(GameConstants.Classes.MAGE)

	# Un sort tel que le catalogue d100 les porte : payé en mana, sans niveau d'emplacement (il n'en a aucun).
	# ⚠️ IL PORTE UN EFFET, sans quoi il serait écarté par la porte des coquilles (voir a_des_effets_reels) et
	# l'essai mesurerait autre chose que ce qu'il annonce.
	var sort_d100 := FicheCapacite.new()
	sort_d100.id = "sort_d100_de_l_essai"
	sort_d100.nom = "Sort du classeur de l'essai"
	sort_d100.systeme = GameConstants.SystemeRegles.D100
	sort_d100.cost = GameConstants.AbilityCost.MP
	sort_d100.cout_mana = 7
	sort_d100.effets.append(EffetCapacite.new())
	_verifier(sort_d100.n_est_pas_un_sort(), "Sa sentinelle vaut -1 (aucun emplacement dans ce système)")

	var liste: Array[FicheCapacite] = []
	perso._ajouter_candidat(liste, sort_d100, [] as Array[FicheCapacite])
	_egal(liste.size(), 1, "Il se propose quand même : le d100 n'a pas d'emplacements à lui opposer")

	# …ET SON ÉDITION NON PLUS NE LE FILTRE PAS : elle est une notion du d20, et le sort n'en déclare aucune
	# (le défaut) — un garde par l'édition seule l'aurait écarté au premier changement d'édition de la classe.
	def_classe.edition = _une_autre_edition(def_classe.edition)
	liste.clear()
	perso._ajouter_candidat(liste, sort_d100, [] as Array[FicheCapacite])
	_egal(liste.size(), 1, "…et l'édition de la classe ne le filtre pas non plus, hors du d20")

	_fin(titre)


## ==============================================================================
## 6. LE PRIX DE MANA PAR DÉFAUT
## ==============================================================================

func test_un_pouvoir_a_mana_sans_prix_ne_coute_rien() -> void:
	var titre := "Un pouvoir à mana qui ne dit rien ne coûte rien"
	_debut(titre)

	var capacite := FicheCapacite.new()
	capacite.cost = GameConstants.AbilityCost.MP
	_egal(capacite.cout_mana, 0, "Le défaut du coût de mana est 0 (l'auteur : « le défaut devrait être à 0 »)")

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.mp_max = 0
	perso.mp_actuels = 0
	_verifier(perso.peut_lancer(capacite), "…et il part même avec une réserve vide")
	perso.payer_cout(capacite)
	_egal(perso.mp_actuels, 0, "Le paiement ne rend pas la réserve négative")

	_fin(titre)
