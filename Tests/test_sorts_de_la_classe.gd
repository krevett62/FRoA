extends Node

## ⭐⭐⭐⭐⭐ CE QU'UN PERSONNAGE DOIT À SA CLASSE EN FAITS DE SORTS (6 janv. 2027), et les deux règles que
## l'auteur a demandées le même jour :
##
##   1. LE TOTAL, PAS LE GAIN — `DefinitionClasse.choix_sorts` dit ce qu'un personnage doit CONNAÎTRE à son
##      niveau, et ce qui lui est proposé au choix est la DIFFÉRENCE avec ce qu'il sait déjà. Sa formule
##      « 4+2*niveau » demandait donc 8 sorts au niveau 2 (« et en montant au niveau 2, le système lui en
##      propose 8 ! ») : elle en demande DEUX de plus, comme le classeur du compendium ;
##   2. CE QU'UN PERSONNAGE D'ARRIVÉE DOIT ENCORE — une fiche de ROSTER traverse la naissance et la montée sans
##      jamais l'une ni l'autre : le clerc à « connaît toute sa liste » n'apprenait donc rien, jamais (« le
##      clerc à 'connait toute sa liste' de coché, cependant il n'apprend aucun sort en montant de niveau
##      automatiquement »), et un mage écrit dehors gardait le grimoire de son instantané — 1 tour de magie et
##      2 sorts pour les 6 que sa classe demande (« il lui en manque en théorie »).
##
## ⚠️ UNE SEULE PORTE POUR LES DEUX, ET C'EST VOULU : `FicheEntite.rattraper_les_sorts_manquants`, appelée par
## `arriver_du_roster` — l'endroit unique de ce qu'un personnage de roster reçoit en entrant en jeu (voir
## GameState.charger_guilde_initiale).
##
## ⚠️⚠️ LES ESSAIS EMPRUNTENT UNE CLASSE DU CATALOGUE ET LUI RENDENT TOUT À LA FIN : ils éprouvent le
## MÉCANISME et jamais un nombre du catalogue (doctrine du projet), et ils trouvent leurs sorts PAR LEUR
## PROPRIÉTÉ — `a_des_effets_reels`, `n_est_pas_un_sort` — jamais par un identifiant recopié.

var echecs: Array[String] = []

var _classe: DefinitionClasse = null
var _sauvegarde: Dictionary = {}


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	_rendre()
	if echecs.is_empty():
		print("OK : ", titre)
		return
	for message in echecs:
		push_error("%s -> %s" % [titre, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Emprunte une définition de classe du catalogue, en retenant tout ce que les essais touchent — et RIEN de
## plus : ce qui reste en place (les emplacements de sorts, par exemple) n'est pas mesuré ici.
##
## ⚠️ La classe empruntée est MISE À NU : système dit, et ni croissance, ni capacités, ni table de dons — sans
## quoi leurs choix et leurs sorts se glisseraient dans les comptes que ces essais mesurent.
func _emprunter(id_classe: GameConstants.Classes) -> DefinitionClasse:
	_classe = DefinitionsPersonnage.get_classe(id_classe)
	_sauvegarde = {
		"systeme": _classe.systeme,
		"edition": _classe.edition,
		"croissance": _classe.croissance,
		"capacites": _classe.capacites.duplicate(true),
		"choix_dons": _classe.choix_dons.duplicate(true),
		"choix_sorts": _classe.choix_sorts.duplicate(true),
		"sorts_disponibles": _classe.sorts_disponibles.duplicate(),
		"connait_toute_sa_liste": _classe.connait_toute_sa_liste,
		"emplacements": (_classe.emplacements as Array).duplicate(true),
	}
	_classe.systeme = GameConstants.SystemeRegles.D20
	_classe.croissance = null
	_classe.capacites = {}
	_classe.choix_dons = {}
	return _classe


func _rendre() -> void:
	if _classe == null:
		return
	_classe.systeme = _sauvegarde["systeme"]
	_classe.edition = _sauvegarde["edition"]
	_classe.croissance = _sauvegarde["croissance"]
	_classe.capacites = _sauvegarde["capacites"]
	_classe.choix_dons = _sauvegarde["choix_dons"]
	_classe.choix_sorts = _sauvegarde["choix_sorts"]
	_classe.sorts_disponibles.assign(_sauvegarde["sorts_disponibles"])
	_classe.connait_toute_sa_liste = _sauvegarde["connait_toute_sa_liste"]
	_classe.emplacements.assign(_sauvegarde["emplacements"])
	_classe = null


func _perso(id_classe: GameConstants.Classes, nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.classe = id_classe
	perso.race = GameConstants.Races.HUMAIN
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	perso.pv_actuels = perso.pv_max
	return perso


## Un VRAI sort du d20, trouvé PAR SA PROPRIÉTÉ : ses effets sont traduits (donc il s'apprend et il se lance),
## c'est bien un sort, et il est de l'édition demandée. Rend null quand le catalogue n'en porte aucun — les
## essais le DISENT alors, au lieu de tomber pour une raison qui n'est pas la leur.
func _un_sort_vivant(edition: GameConstants.EditionD20) -> FicheCapacite:
	return _un_sort(edition, true)


## Une COQUILLE du même catalogue : ses effets ne sont pas encore traduits. ⚠️ Elle doit être un VRAI sort (sa
## sentinelle d'emplacement est remplie), sans quoi les essais mesureraient l'autre verrou — celui de ce qui
## n'est pas un sort du tout.
func _un_sort_muet(edition: GameConstants.EditionD20) -> FicheCapacite:
	return _un_sort(edition, false)


func _un_sort(edition: GameConstants.EditionD20, vivant: bool) -> FicheCapacite:
	for cap in CatalogueCapacites.get_par_categorie("Sort", GameConstants.SystemeRegles.D20):
		if cap.a_des_effets_reels() != vivant:
			continue
		if cap.n_est_pas_un_sort() or cap.edition != edition:
			continue
		# ⚠️ UN SORT QU'UN PERSONNAGE DE NIVEAU 1 PEUT ATTEINDRE (un tour de magie ou un sort de niveau 1) :
		# les essais lui donnent UN emplacement de niveau 1, et « les sorts dont il a les emplacements » est une
		# autre règle que celle qu'ils éprouvent.
		if cap.niveau_slot > 1:
			continue
		return cap
	return null


## Les sorts d'une édition qui s'apprennent vraiment, dans l'ordre du catalogue — de quoi remplir un grimoire
## de témoin sans recopier un seul identifiant.
func _des_sorts_vivants(edition: GameConstants.EditionD20, combien: int) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in CatalogueCapacites.get_par_categorie("Sort", GameConstants.SystemeRegles.D20):
		if liste.size() >= combien:
			break
		if cap.a_des_effets_reels() and not cap.n_est_pas_un_sort() and cap.edition == edition:
			liste.append(cap)
	return liste


## Ce qu'un personnage attend encore AU CHOIX, tous genres confondus (la somme des « nombre » en attente).
func _tout_ce_qui_attend(perso: FicheEntite) -> int:
	var total := 0
	for choix in perso.choix_en_attente:
		if choix is Dictionary:
			total += int(choix.get("nombre", 0))
	return total


## ==============================================================================
## 1. LE NOMBRE DE LA CLASSE EST UN TOTAL, ET L'ÉCART SEUL SE CHOISIT
## ==============================================================================

func test_le_nombre_de_sorts_est_un_total() -> void:
	var titre := "Une classe dit ce qu'un personnage doit CONNAÎTRE : l'écart seul lui est proposé"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.connait_toute_sa_liste = false
	# Un total qui GRANDIT, comme celui d'un mage du compendium — en petit, et décidé par l'essai.
	def_classe.choix_sorts = { "tous_les": "2*niveau" }

	_egal(def_classe.get_sorts_dus(1), 2, "Le rythme dit un TOTAL : deux sorts à connaître au niveau 1")
	_egal(def_classe.get_sorts_dus(2), 4, "…et quatre au niveau 2")

	var perso := _perso(GameConstants.Classes.GUERRIER, "Liseur")
	_egal(perso.get_nb_sorts_connus(), 0, "Un personnage neuf ne connaît rien")
	if perso.choix_en_attente.is_empty():
		_verifier(false, "Aucun choix de sorts n'a été ouvert à la naissance")
		_fin(titre)
		return
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "Le niveau 1 lui demande les deux sorts qu'il doit")

	# IL TRANCHE TOUT SON DÛ : c'est ce qu'il CONNAÎT qui décidera de l'écart du niveau suivant.
	_verifier(
		perso.get_candidats_choix(0).size() >= 2,
		"Le choix a de quoi se trancher (%d candidats)" % perso.get_candidats_choix(0).size()
	)
	for i in range(2):
		var candidats := perso.get_candidats_choix(0)
		if candidats.is_empty():
			break
		_verifier(
			perso.choisir_capacite(0, candidats[0].get_identifiant()) != null,
			"Le %dᵉ sort se tranche" % (i + 1)
		)
	_egal(perso.get_nb_sorts_connus(), 2, "…et les deux entrent au grimoire")
	_egal(perso.get_nb_sorts_a_choisir(1), 0, "Son dû du niveau 1 est couvert : plus rien à choisir")

	# ⭐⭐⭐⭐⭐ LE NIVEAU 2 NE DEMANDE QUE L'ÉCART — c'est là que l'auteur a mesuré « il lui en propose 8 ! ».
	perso.augmenter_niveau()
	_egal(perso.level, 2, "Le personnage monte de niveau")
	_egal(perso.choix_en_attente.size(), 1, "…et UN choix s'ouvre")
	_egal(
		int(perso.choix_en_attente[0]["nombre"]), 2,
		"Le niveau 2 demande deux sorts de plus (quatre dus − deux connus), et non les quatre de sa table"
	)
	_egal(_tout_ce_qui_attend(perso), 2, "…c'est-à-dire l'écart, et rien de plus")

	_fin(titre)


func test_ce_qui_attend_ne_se_redemande_pas() -> void:
	var titre := "Deux montées sans choisir n'ouvrent que ce qui est dû, une seule fois"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = { "tous_les": "2*niveau" }

	var perso := _perso(GameConstants.Classes.GUERRIER, "Attentif")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "Au niveau 1, deux sorts sont demandés")

	# IL NE TRANCHE RIEN et monte : le second niveau ne peut pas redemander ce que le premier attend encore,
	# sinon deux montées sans choisir donneraient six sorts à un personnage qui n'en doit que quatre.
	perso.augmenter_niveau()
	_egal(perso.level, 2, "Le personnage monte sans avoir rien tranché")
	_egal(perso.choix_en_attente.size(), 2, "…et le choix du niveau 2 est bien là, à côté du premier")
	_egal(
		_tout_ce_qui_attend(perso), def_classe.get_sorts_dus(2),
		"Ce qui attend vaut exactement ce que la classe demande à ce niveau — ni plus, ni moins"
	)

	_fin(titre)


## ==============================================================================
## 2. CE QU'UN PARCHEMIN APPREND EST UN EXTRA, PAS UN ACQUIT
## ==============================================================================

## ⭐⭐⭐⭐⭐ CE QU'UN PARCHEMIN APPREND EST UN EXTRA, ET NON UN ACQUIT (6 janv. 2027, retour de l'auteur :
## « en prenant le "total" de sorts connus, le mage peut aussi apprendre depuis des parchemins et ces sorts-là ne
## doivent pas être considérés dans ce "total" »).
##
## Les DEUX acquisitions se rangent au même endroit — le grimoire —, donc c'est la PORTE qui compte :
## `apprendre_sort` est celle de la recopie (voir Parchemins.recopier, son unique appelant), `apprendre_capacite`
## celle de la classe et de ses choix. L'essai les fait parler toutes les deux sur le MÊME sort et regarde ce
## que le dû du personnage en fait.
func test_un_sort_de_parchemin_ne_compte_pas_dans_le_du() -> void:
	var titre := "Un sort recopié par parchemin ne dispense pas des sorts que la classe demande"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	var vivant := _un_sort_vivant(def_classe.edition)
	if vivant == null:
		_verifier(false, "Le catalogue ne porte aucun sort vivant dans cette édition : rien à éprouver")
		_fin(titre)
		return

	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = { "tous_les": 3 }

	# --- PAR LE PARCHEMIN : le sort entre au grimoire, et le dû de la classe ne bouge pas ---
	var etudiant := _perso(GameConstants.Classes.MAGE, "Étudiant")
	etudiant.choix_en_attente.clear()
	_verifier(etudiant.apprendre_sort(vivant), "Le sort recopié entre au grimoire")
	_egal(etudiant.grimoire_sorts.size(), 1, "…il y est")
	_egal(
		etudiant.get_nb_sorts_connus(), 0,
		"…et il NE compte PAS dans ce que sa classe lui demande (c'est un extra, pas un acquit)"
	)
	_egal(etudiant.get_nb_sorts_a_choisir(1), 3, "Le mage doit donc toujours ses trois sorts")

	# --- PAR LA CLASSE : le même sort compte, lui ---
	var eleve := _perso(GameConstants.Classes.MAGE, "Élève")
	eleve.choix_en_attente.clear()
	_verifier(eleve.apprendre_capacite(vivant.id) != null, "Le même sort, donné par sa classe")
	_egal(eleve.get_nb_sorts_connus(), 1, "…compte, lui, dans son dû")
	_egal(eleve.get_nb_sorts_a_choisir(1), 2, "…et il ne lui reste que deux sorts à choisir")

	# --- ET LA MARQUE VOYAGE AVEC LA FICHE : c'est la DONNÉE qui parle, pas le geste du jour ---
	_verifier(
		etudiant.sorts_de_parchemin.has(vivant.id),
		"Le sort est inscrit comme appris par un parchemin (la marque vit sur la fiche, donc dans la sauvegarde)"
	)
	_verifier(
		not eleve.sorts_de_parchemin.has(vivant.id),
		"…et le sort venu de la classe ne l'est pas"
	)

	_fin(titre)


## ==============================================================================
## 3. CE QU'UN PERSONNAGE D'ARRIVÉE REÇOIT (le clerc, et le mage écrit dehors)
## ==============================================================================

func test_la_liste_d_une_classe_qui_connait_la_sienne_arrive_a_l_arrivee() -> void:
	var titre := "La liste entière d'un personnage de roster lui arrive, et aucune coquille avec elle"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.CLERC)
	var vivant := _un_sort_vivant(def_classe.edition)
	var muet := _un_sort_muet(def_classe.edition)
	if vivant == null or muet == null:
		_verifier(
			false,
			"Le catalogue ne porte pas les deux sorts qu'il faut dans cette édition (vivant : %s, coquille : %s)"
			% [vivant, muet]
		)
		_fin(titre)
		return

	# LA CLASSE D'AVANT L'IMPORT : elle ne connaissait pas sa liste, et ne demandait rien non plus.
	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = {}
	def_classe.sorts_disponibles.assign([vivant.id, muet.id] as Array[String])

	var perso := _perso(GameConstants.Classes.CLERC, "Fidèle")
	# ⚠️ UNE TABLE D'EMPLACEMENTS COMPLÈTE, comme celle d'un personnage écrit : la lecture d'un emplacement
	# écourté retombe sur le premier (voir FicheEntite.get_slots_max), et « les sorts dont il a les
	# emplacements » ne doit pas être, lui, la raison d'un silence.
	perso.spell_slots_max.assign([1, 0, 0, 0, 0, 0, 0, 0, 0])
	perso.spell_slots_actuels.assign([1, 0, 0, 0, 0, 0, 0, 0, 0])
	_egal(perso.get_nb_sorts_connus(), 0, "Une fiche écrite dehors part avec le grimoire de son instantané")

	# ⭐⭐⭐ LA CLASSE A CHANGÉ DEPUIS L'IMPORT : elle connaît maintenant toute sa liste, et c'est le geste même
	# de la naissance et de la montée qui lui est appliqué à l'ARRIVÉE (voir rattraper_les_sorts_manquants).
	def_classe.connait_toute_sa_liste = true
	perso.arriver_du_roster()
	_verifier(
		perso.get_nb_sorts_connus() > 0,
		"Sa liste lui arrive (%d sort(s) au grimoire)" % perso.get_nb_sorts_connus()
	)
	_verifier(perso.grimoire_sorts.has(vivant), "Le sort vivant que sa liste lui donne y est")
	_verifier(
		not perso.grimoire_sorts.has(muet),
		"La coquille, elle, reste au catalogue : un sort qui ne fait rien ne s'apprend pas"
	)
	# ⭐ ET LA RÈGLE SE LIT SUR TOUT LE GRIMOIRE, et pas seulement sur le sort que l'essai a nommé : si la
	# liste laissait passer une coquille, elle en laisserait passer des dizaines.
	for cap in perso.grimoire_sorts:
		_verifier(cap.a_des_effets_reels(), "Rien de muet dans le grimoire (« %s »)" % cap.nom)
	_egal(
		perso.choix_en_attente.size(), 0,
		"Et il n'y a RIEN à choisir : une classe qui connaît sa liste n'en ouvre aucun"
	)

	_fin(titre)


func test_les_sorts_qui_manquent_sont_proposes_a_l_arrivee() -> void:
	var titre := "Un personnage écrit dehors se voit demander les sorts qui lui manquent, une seule fois"
	_debut(titre)

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.edition = GameConstants.EditionD20.EDITION_5
	var vivant := _un_sort_vivant(def_classe.edition)
	if vivant == null:
		_verifier(false, "Le catalogue ne porte aucun sort vivant dans cette édition : rien à éprouver")
		_fin(titre)
		return

	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = { "tous_les": 3 }

	var perso := _perso(GameConstants.Classes.MAGE, "Tardif")
	_egal(perso.choix_en_attente.size(), 1, "À la naissance, ses trois sorts lui sont demandés")

	# LA FICHE DE ROSTER : écrite dehors, un sort au grimoire, aucun choix en attente — c'est l'état dans
	# lequel un `.tres` de roster arrive au jeu.
	perso.choix_en_attente.clear()
	_verifier(perso.apprendre_capacite(vivant.id) != null, "Sa fiche porte un sort, écrit à la main")
	_egal(perso.get_nb_sorts_connus(), 1, "…et c'est le seul qu'il connaisse")
	_egal(perso.get_nb_sorts_a_choisir(1), 2, "Il lui en manque deux")

	perso.arriver_du_roster()
	_egal(perso.choix_en_attente.size(), 1, "Son ARRIVÉE ouvre le choix de ce qui manque")
	if perso.choix_en_attente.is_empty():
		_fin(titre)
		return
	_egal(
		int(perso.choix_en_attente[0]["nombre"]), 2,
		"…deux sorts, et non les trois de sa classe"
	)

	# ⚠️ ET L'ARRIVÉE NE SE RÉPÈTE PAS : le choix attend le joueur sur la fiche, qui voyage dans la sauvegarde
	# (voir FicheEntite.choix_en_attente) — un personnage rechargé ne se voit pas demander deux fois la même.
	perso.arriver_du_roster()
	_egal(perso.choix_en_attente.size(), 1, "Une seconde arrivée n'ouvre pas un second choix")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "…et n'ajoute rien au premier")

	# TÉMOIN : celui qui connaît DÉJÀ son dû n'a rien à choisir — l'arrivée ne comble que ce qui manque.
	var complet := _perso(GameConstants.Classes.MAGE, "Complet")
	complet.choix_en_attente.clear()
	var donnes := 0
	for candidat in _des_sorts_vivants(def_classe.edition, 3):
		if complet.apprendre_capacite(candidat.id) != null:
			donnes += 1
	_egal(donnes, 3, "Le témoin reçoit trois sorts du catalogue (%d trouvés)" % donnes)
	complet.arriver_du_roster()
	_egal(complet.choix_en_attente.size(), 0, "Son arrivée ne lui demande rien : il a tout son dû")

	_fin(titre)
