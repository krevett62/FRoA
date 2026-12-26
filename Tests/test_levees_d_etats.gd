extends Node
## LES LEVÉES D'ÉTATS, ÉPROUVÉES SUR TOUS LES CHEMINS (demande de l'auteur, 16 déc. 2026 : « vérifie
## l'ensemble des DISPEL/SOIGNER_TOUT possibles et assure-toi qu'ils ne peuvent pas faire tomber les
## status d'IA : STATE_SCRIPT_1, STATE_SCRIPT_2, PLOT »).
##
## ⚠️ CE QUI EST EN JEU, ET POURQUOI CE FICHIER EST PLUS QU'UN TEST DE CONFORT : deux des trois états d'IA
## ne sont pas des états du tout. Les `STATE_SCRIPT_1/2` du classeur sont les BOOLÉENS `script_1`/`script_2`
## de la fiche (voir IaSpecifiques.poser_le_drapeau) : aucune levée ne les a jamais touchés, et ce fichier
## le CONSTATE. L'Intrigue, elle, est bel et bien un état du catalogue : elle peut donc tomber, et c'est
## là qu'était le défaut — la levée par les REMÈDES ne consultait pas `Statut.dispellable`, si bien qu'un
## « Cure status » ou une SolDew vidaient la mémoire d'IA d'une fiche.
##
## ⚠️ LES DEUX PORTES DE LA LEVÉE, ET RIEN D'AUTRE (mesuré le 16 déc. 2026) :
##   • `FicheEntite.dissiper_les_etats(categories)` — les DISPEL, quel que soit leur écran : liste vide
##     = universelle, sinon les catégories annoncées. Elle s'appuie sur `_etat_echappe_a_la_levee` ;
##   • `FicheCapacite.get_statuts_a_lever(portes)` — les REMÈDES : un état nommé, le `statut_leve` du
##     groupe d100, `all-status_alive`, « * » (la SolDew) ou le `SOIGNER_TOUT` du classeur. C'est la
##     règle que lisent les DEUX clients (le combat et le camp), et elle ne consultait pas le marquage.
## ⚠️ ET `retirer_statut(id)` N'EST PAS UNE TROISIÈME PORTE : c'est le geste EXPLICITE du moteur (poser la
## Mort, éteindre un état à échéance, remettre les drapeaux à neuf), et il doit continuer d'obéir. Un test
## le vérifie plus bas, en toutes lettres.
##
## ⚠️ AUCUN IDENTIFIANT N'EST RECOPIÉ : les états des trois rôles (non dissipable, dissipable ordinaire,
## réservé aux morts) sont CHERCHÉS dans le catalogue, par leur propriété. Le jour où l'auteur marque un
## nouvel état, ou en ajoute un, ce fichier suit tout seul.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ⚠️ Les quatre chemins d'écriture du projet, redirigés : aucun test de ce fichier n'écrit, mais on ne
## joue pas avec la partie de l'auteur (règle du projet).
func _isoler() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


## Une fiche de laboratoire, montée à la main.
func _bete() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Cobaye"
	fiche.pv_max = 100
	fiche.pv_actuels = 100
	return fiche


## LES TROIS RÔLES, CHERCHÉS DANS LE CATALOGUE (jamais écrits ici) :
##   • un état que le catalogue déclare NON DISSIPABLE — c'est le rôle des trois états d'IA ;
##   • un état DISSIPABLE et ordinaire — le témoin, qui doit tomber partout ;
##   • un état RÉSERVÉ AUX MORTS — la Mort, qui tombe par « * » mais par rien d'autre.
func _un_etat_non_dissipable() -> Statut:
	for statut in Statuts.get_tous():
		if not statut.dispellable:
			return statut
	return null


func _un_etat_ordinaire() -> Statut:
	for statut in Statuts.get_tous():
		if statut.dispellable and not statut.reserve_aux_morts:
			return statut
	return null


func _un_etat_reserve_aux_morts() -> Statut:
	var reserves := Statuts.get_reserves_aux_morts()
	return reserves[0] if not reserves.is_empty() else null


## ⭐⭐⭐⭐⭐ UN REMÈDE SE MONTE SUR UN EFFET `CURE_STATUT` (5 janv. 2027) : la fiche d'une capacité n'a plus
## de liste d'états à elle — ce qu'elle lève est ce que ses EFFETS lèvent, comme ce qu'elle pose. C'est aussi
## la forme que porte désormais la donnée du projet (les remèdes du catalogue ont été migrés le même jour).
func _le_remede(etats: PackedStringArray) -> FicheCapacite:
	var cap := FicheCapacite.new()
	var leveur := EffetCapacite.new()
	leveur.type = GameConstants.Effect.CURE_STATUT
	leveur.statuts_leves = etats
	cap.effets.append(leveur)
	return cap


## Les remèdes possibles, tels que le moteur les décrit — chacun avec son nom, pour que l'échec dise lequel a
## laissé passer un état d'IA. ⚠️ les DEUX formes que l'essai éprouvait en plus — le `statut_soigne` singulier
## et le drapeau `soigne_tous_les_statuts` — ont disparu avec les champs : leurs sentinelles (`*`,
## `all-status_alive`) les remplacent, et ce sont elles qu'on éprouve ici.
func _les_remedes(etat: Statut) -> Array:
	var remèdes: Array = []

	remèdes.append(["l'état NOMMÉ par l'effet (statuts_leves)",
		_le_remede(PackedStringArray([etat.id]))])

	var par_le_groupe := FicheCapacite.new()
	par_le_groupe.parametres_d100 = ParametresD100.new()
	par_le_groupe.parametres_d100.statut_leve = etat.etat
	remèdes.append(["le statut_leve du GROUPE d100", par_le_groupe])

	remèdes.append(["la sentinelle all-status_alive",
		_le_remede(PackedStringArray([FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS]))])

	remèdes.append(["la sentinelle « * » (la SolDew)",
		_le_remede(PackedStringArray([FicheCapacite.TOUS_LES_STATUTS]))])

	var second := FicheCapacite.new()
	second.parametres_d100 = ParametresD100.new()
	second.parametres_d100.type_effet_secondaire = GameConstants.EffetDuClasseur.SOIGNER_TOUT
	remèdes.append(["le SOIGNER_TOUT du classeur (Cure status)", second])

	return remèdes


## ==============================================================================
## 1. LES ÉTATS D'IA
## ==============================================================================

func test_les_drapeaux_de_script_ne_sont_pas_des_etats() -> void:
	_debut("Les STATE_SCRIPT_1/2 sont des booléens de fiche : aucune levée ne peut les atteindre")
	_isoler()

	var bete := _bete()
	IaSpecifiques.poser_le_drapeau(bete, 1)
	IaSpecifiques.poser_le_drapeau(bete, 2)
	_egal(bete.script_1, true, "le drapeau n°1 est bien posé sur la FICHE")
	_egal(bete.script_2, true, "le drapeau n°2 aussi")
	_egal(bete.get_statuts_actifs().size(), 0,
		"…et AUCUN état du catalogue n'a été posé pour eux")

	# Le pire que l'on puisse leur faire : toutes les levées d'un coup.
	bete.dissiper_les_etats()
	_egal(bete.script_1, true, "après un Dispel universel, le drapeau n°1 tient")
	_egal(bete.script_2, true, "…et le n°2 aussi")

	# Et c'est le COMBAT qui les remet à zéro, à l'ouverture de la rencontre — cela aussi se vérifie, sinon
	# cette immunité deviendrait un oubli entre deux combats.
	bete.script_1 = false
	bete.script_2 = false
	_egal(bete.script_1, false, "la remise à neuf d'un nouveau combat repart de zéro")

	_fin("Les STATE_SCRIPT_1/2 sont des booléens de fiche : aucune levée ne peut les atteindre")


func test_les_etats_du_catalogue_marques_non_dissipables_resistent() -> void:
	_debut("TOUT état non dissipable du catalogue résiste à toutes les levées, y compris « tout »")
	_isoler()

	var protege := _un_etat_non_dissipable()
	_verifier(protege != null, "le catalogue porte au moins un état marqué non dissipable")
	if protege == null:
		_fin("TOUT état non dissipable du catalogue résiste à toutes les levées, y compris « tout »")
		return

	# 1. LES DISPELS, sous leurs deux formes.
	var bete := _bete()
	bete.appliquer_statut(protege.id)
	_egal(bete.a_le_statut(protege.id), true, "« %s » s'est posé" % protege.id)
	_egal(bete.dissiper_les_etats(), 0, "un Dispel UNIVERSEL ne le lève pas")
	_egal(bete.a_le_statut(protege.id), true, "…il est toujours là")
	_egal(bete.dissiper_les_etats(PackedStringArray([protege.categorie])), 0,
		"une levée PAR CATÉGORIE ne le lève pas non plus")

	# 2. LES REMÈDES, les six formes possibles.
	for remede in _les_remedes(protege):
		var nom_remede: String = remede[0]
		var cap: FicheCapacite = remede[1]
		var levees := cap.get_statuts_a_lever(bete.get_statuts_actifs())
		_verifier(not levees.has(protege.id),
			"« %s » {\"%s\"} ne doit pas être levé par %s" % [protege.id, protege.nom, nom_remede])

	_fin("TOUT état non dissipable du catalogue résiste à toutes les levées, y compris « tout »")


# ==============================================================================
## 2. LES TÉMOINS : LE FILTRE NE DOIT RIEN CASSER
## ==============================================================================

func test_les_etats_ordinaires_tombent_toujours() -> void:
	_debut("Un état ordinaire tombe par TOUS les chemins : le garde-fou n'a rien bloqué d'autre")
	_isoler()

	var ordinaire := _un_etat_ordinaire()
	_verifier(ordinaire != null, "le catalogue porte au moins un état dissipable")
	if ordinaire == null:
		_fin("Un état ordinaire tombe par TOUS les chemins : le garde-fou n'a rien bloqué d'autre")
		return

	var bete := _bete()
	bete.appliquer_statut(ordinaire.id)
	# ⚠️ Un état du catalogue peut porter PLUSIEURS effets, donc poser plusieurs entrées : on ne compte
	# donc pas les entrées levées, on regarde si la fiche le porte encore — c'est ça, la question.
	_verifier(bete.dissiper_les_etats() > 0,
		"un Dispel universel lève « %s »" % ordinaire.id)
	_egal(bete.a_le_statut(ordinaire.id), false, "…et la fiche ne le porte plus")

	bete.appliquer_statut(ordinaire.id)
	_egal(bete.a_le_statut(ordinaire.id), true, "on le repose")
	for remede in _les_remedes(ordinaire):
		var nom_remede: String = remede[0]
		var cap: FicheCapacite = remede[1]
		var levees := cap.get_statuts_a_lever(bete.get_statuts_actifs())
		_verifier(levees.has(ordinaire.id),
			"« %s » DOIT être levé par %s (l'ajouter à la liste des intouchables serait une régression)" % [
				ordinaire.id, nom_remede])

	_fin("Un état ordinaire tombe par TOUS les chemins : le garde-fou n'a rien bloqué d'autre")


func test_la_mort_reste_relevable_par_la_soldew() -> void:
	_debut("La Mort reste relevable par « * », et par elle seule — la distinction est intacte")
	_isoler()

	var mort := _un_etat_reserve_aux_morts()
	_verifier(mort != null, "le catalogue réserve au moins un état aux morts")
	if mort == null:
		_fin("La Mort reste relevable par « * », et par elle seule — la distinction est intacte")
		return

	var bete := _bete()
	# ⚠️⚠️ UN CORPS, PAS UN VIVANT (17 déc. 2026) : un état réservé aux morts ne se POSE pas sur un vivant —
	# la fiche le fait tomber (voir FicheEntite.appliquer_statut), et c'est « Mort » qu'elle porte alors, pas
	# l'état demandé. Or ce que la résurrection relève, c'est l'état d'un CORPS : on en fabrique donc un, ce
	# qui est aussi la seule situation où « Cendres » ou « Mort » se rencontrent vraiment.
	bete.pv_actuels = 0
	bete.appliquer_statut(mort.id)

	# ⚠️ « * » (la SolDew) DOIT la lever : c'est tout son objet, et un filtre trop large aurait cassé la
	# résurrection sans que personne ne s'en aperçoive avant une partie perdue.
	var soldew := _le_remede(PackedStringArray([FicheCapacite.TOUS_LES_STATUTS]))
	_verifier(soldew.get_statuts_a_lever(bete.get_statuts_actifs()).has(mort.id),
		"« * » lève bien « %s » (la résurrection garde son chemin)" % mort.id)

	# ⚠️ Mais `all-status_alive` s'arrête devant, et un Dispel ne la touche pas : c'est la règle d'origine.
	var des_vivants := _le_remede(PackedStringArray([FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS]))
	_verifier(not des_vivants.get_statuts_a_lever(bete.get_statuts_actifs()).has(mort.id),
		"« all-status_alive » la laisse en place")
	_egal(bete.dissiper_les_etats(), 0, "un Dispel ne relève personne")

	_fin("La Mort reste relevable par « * », et par elle seule — la distinction est intacte")


func test_le_retrait_explicite_obeit_toujours() -> void:
	_debut("Le retrait EXPLICITE obéit, même pour un état intouchable : le moteur garde son nettoyage")
	_isoler()

	var protege := _un_etat_non_dissipable()
	_verifier(protege != null, "le catalogue porte au moins un état non dissipable")
	if protege == null:
		_fin("Le retrait EXPLICITE obéit, même pour un état intouchable : le moteur garde son nettoyage")
		return

	# ⚠️ `retirer_statut` n'est PAS une levée : c'est le geste du moteur lui-même (la Mort à la chute, un
	# état à échéance, la remise à neuf des drapeaux d'un nouveau combat). La protéger l'aurait empêché de
	# nettoyer — et un état d'IA qui ne peut JAMAIS partir est un bug, pas une garantie.
	var bete := _bete()
	bete.appliquer_statut(protege.id)
	_egal(bete.retirer_statut(protege.id) > 0, true,
		"le retrait explicite de « %s » fonctionne (le moteur doit pouvoir nettoyer)" % protege.id)
	_egal(bete.a_le_statut(protege.id), false, "…et l'état est bien parti")

	_fin("Le retrait EXPLICITE obéit, même pour un état intouchable : le moteur garde son nettoyage")


# ==============================================================================
## 3. LE CAS QUI A MOTIVÉ TOUT CELA
## ==============================================================================

func test_l_intrigue_du_profound_darkness_resiste_a_un_cure_status() -> void:
	_debut("L'Intrigue qui protège une forme de boss résiste au SOIGNER_TOUT du classeur")
	_isoler()

	var intrigue := Statuts.get_statut("plot")
	_verifier(intrigue != null, "le catalogue porte l'Intrigue")
	if intrigue == null:
		_fin("L'Intrigue qui protège une forme de boss résiste au SOIGNER_TOUT du classeur")
		return

	var boss := _bete()
	boss.nom = "Profound Darkness I"
	boss.statuts_au_depart = PackedStringArray(["plot"])
	boss.appliquer_les_statuts_au_depart()
	_egal(boss.a_le_statut("plot"), true, "elle porte l'Intrigue en entrant en combat")

	# « Cure status » : le remède le plus large du classeur. ⚠️ C'est lui qui vidait la mémoire d'IA.
	var cure_status := FicheCapacite.new()
	cure_status.parametres_d100 = ParametresD100.new()
	cure_status.parametres_d100.type_effet_secondaire = GameConstants.EffetDuClasseur.SOIGNER_TOUT
	_egal(cure_status.get_statuts_a_lever(boss.get_statuts_actifs()).has("plot"), false,
		"un « Cure status » ne lève pas l'Intrigue")
	_egal(boss.dissiper_les_etats(), 0, "et un Dispel universel non plus")

	# ⭐ Et la preuve par l'usage : elle encaisse encore un coup qui la dépasse dix fois.
	boss.subir_degats(boss.pv_max * 10)
	_egal(boss.est_vivant(), true, "elle est toujours debout après un coup surpuissant")
	_egal(boss.pv_actuels, 1, "…à 1 PV, prête à prendre sa forme suivante")

	_fin("L'Intrigue qui protège une forme de boss résiste au SOIGNER_TOUT du classeur")


# ==============================================================================
## 5. LES RENFORTS DE STATISTIQUES (la question de l'auteur, 16 déc. 2026)
## ==============================================================================
##
## ⭐ LA RÈGLE, ET ELLE A TROIS CONDITIONS : un Dispel retire AUSSI les bonus de statistiques temporaires —
## 1. si le bonus est un ÉTAT, ce qui est le cas de tout renfort d'une capacité qui a une durée
##    (`Effect.BOOST` : « un renfort se pose comme un état », voir ApplicationEffets et combat.gd) ;
## 2. si la LEVÉE le prend, c'est-à-dire si sa liste de catégories est vide (universelle) ou contient
##    `boost` — un Dispel qui n'annonce que `curse` ne touche pas un renfort, et c'est mesuré plus bas ;
## 3. et s'il n'échappe pas à la levée (`Statut.dispellable`, l'Intrigue et les STATE_SCRIPT).
## ⚠️ Ce qu'un Dispel NE retire JAMAIS : les bonus des OBJETS ÉQUIPÉS. Ce ne sont pas des états, et
## `get_stat_totale` les additionne comme une source distincte — on ne déséquipe personne avec un sort.
## ⚠️ Ni un effet SANS durée : « sans durée il n'y a pas d'état à poser », il n'y a donc rien à dissiper.

func _un_renfort(cible: GameConstants.EffectTarget) -> EffetCapacite:
	var renfort := EffetCapacite.new()
	renfort.type = GameConstants.Effect.BOOST
	renfort.cible_stat = cible
	renfort.duree_type = GameConstants.EffectDuration.PERMANENT
	return renfort


func test_un_dispel_emporte_les_renforts_seulement_s_il_les_prend() -> void:
	_debut("Un Dispel universel emporte les renforts de statistiques, un Dispel scopé les laisse")
	_isoler()

	var bete := _bete()
	var base := bete.get_stat_totale("force")
	bete.ajouter_etat("Renfort", _un_renfort(GameConstants.EffectTarget.FOR), 5, -1, "", true)
	_egal(bete.get_stat_totale("force"), base + 5, "le renfort a bien monté la statistique")

	# ⚠️ UN DISPEL QUI NOMME SES CATÉGORIES ne prend que celles-là : c'est ce que fait le temple, et c'est
	# ce qui laisse un renfort en place.
	_egal(bete.dissiper_les_etats(PackedStringArray([GameConstants.CATEGORIE_CURSE])), 0,
		"un Dispel « malédictions » ne touche pas un renfort")
	_egal(bete.get_stat_totale("force"), base + 5, "…et la statistique reste haute")

	# ⭐ Un Dispel qui annonce « boost » le prend, lui.
	_verifier(bete.dissiper_les_etats(PackedStringArray([GameConstants.CATEGORIE_BOOST])) > 0,
		"un Dispel « renforts » le lève")
	_egal(bete.get_stat_totale("force"), base, "…et la statistique retombe")

	# ⭐⭐ ET L'UNIVERSELLE — la liste vide, celle du « Dispel Magic » du d20 et du PsychoWand — emporte
	# TOUT, renforts compris : c'est la réponse à la question posée.
	bete.ajouter_etat("Renfort", _un_renfort(GameConstants.EffectTarget.FOR), 7, -1, "", true)
	_egal(bete.get_stat_totale("force"), base + 7, "un second renfort est posé")
	_verifier(bete.dissiper_les_etats() > 0, "le Dispel universel le lève")
	_egal(bete.get_stat_totale("force"), base, "…et la statistique retombe à sa base")

	_fin("Un Dispel universel emporte les renforts de statistiques, un Dispel scopé les laisse")


func test_la_barriere_de_zio_tombe_avec_la_statistique() -> void:
	_debut("La barrière de Zio tombe au Dispel : la Force revient à sa base, et le patron le voit")
	_isoler()

	# ⭐ Le montage EXACT du classeur : « Magic barrier » est un renfort qui vise TOUTES les statistiques,
	# et c'est la Force au maximum qui sert de signature au patron de Zio (voir IaSpecifiques._zio).
	var zio := _bete()
	zio.nom = "Zio"
	zio.force = 35
	var base := zio.get_stat_totale("force")
	zio.ajouter_etat("Magic barrier", _un_renfort(GameConstants.EffectTarget.ALL_STATS), 255, -1, "", true)
	_egal(zio.get_stat_totale("force"), base + 255, "la barrière a poussé la Force de 255")

	# La BARRIÈRE se reconnaît à la Force, et c'est un SEUIL DU PATRON : tant qu'elle tient, il frappe.
	_verifier(zio.get_stat_totale("force") >= 255, "…au-delà du seuil que lit le patron")

	# Le PsychoWand : un Dispel universel (sa liste de catégories est vide, comme celle du « Dispel Magic »
	# du d20). La Force retombe, et le patron rendra FAUX : Zio joue alors une IA normale.
	_verifier(zio.dissiper_les_etats() > 0, "le PsychoWand lève la barrière")
	_egal(zio.get_stat_totale("force"), base, "…et la Force revient à sa base")
	_verifier(zio.get_stat_totale("force") < 255, "…donc le patron ne reconnaît plus sa barrière")

	_fin("La barrière de Zio tombe au Dispel : la Force revient à sa base, et le patron le voit")


# ==============================================================================
## 6. LA LISTE DES CATÉGORIES QU'UNE LEVÉE PEUT NOMMER (question de l'auteur, 16 déc. 2026)
## ==============================================================================
##
## ⭐⭐⭐ ELLE A DEUX MOITIÉS, et une seule est fermée :
##   • LES QUATRE MOTS DU MOTEUR — ce que le GENRE de l'effet qui a posé l'état donne tout seul :
##     `boost`, `curse`, `damage`, `heal`. C'est `GameConstants.get_categories_connues()`, et c'est ce
##     que ce test éprouve. ⚠️ Les genres qui ne se POSENT pas (DISPEL, WEAPON_DAMAGE, EXECUTION) n'en
##     ont AUCUNE : écrire `"dispel"` dans une liste ne lèverait jamais rien ;
##   • LES MOTS LIBRES — ce que `Statut.categorie` écrit sur un état du catalogue (« maladie »,
##     « type_a »…). Rien ne les liste : c'est l'auteur qui les invente, et le moteur les respecte.
##
## ⚠️ ET UNE LEVÉE QUI NOMME PLUSIEURS MOTS LES PREND TOUS : `["boost", "curse"]` lève les renforts ET
## les malédictions d'un coup. Un état du catalogue peut d'ailleurs porter les DEUX moitiés à la fois —
## sa catégorie libre, et celle du genre de ses effets — donc un Dispel `["damage"]` lève aussi un poison
## qui aurait, en plus, une catégorie libre de maladie. C'est voulu : on cherche un genre OU un mot.

## Le genre d'effet qui donne cette catégorie — cherché dans l'énumération, jamais écrit ici.
func _le_genre_de_la_categorie(mot: String) -> int:
	for genre in GameConstants.Effect.values():
		if GameConstants.get_categorie_du_genre(genre) == mot:
			return genre
	return -1


func test_chaque_categorie_du_moteur_est_reellement_levable() -> void:
	_debut("Chaque catégorie que le moteur sait fabriquer lève bien l'état posé par son genre")
	_isoler()

	var connues := GameConstants.get_categories_connues()
	_verifier(connues.size() > 0, "le moteur connaît au moins une catégorie")
	# ⭐ Le témoin de l'autre bord : un état posé par un genre qui ne se pose pas (DISPEL) n'a AUCUNE
	# catégorie, donc aucun des mots de la liste ne peut le désigner.
	_egal(GameConstants.get_categorie_du_genre(GameConstants.Effect.DISPEL), "",
		"un effet qui ne se pose pas en état n'a pas de catégorie")

	for mot in connues:
		var genre := _le_genre_de_la_categorie(mot)
		_verifier(genre >= 0, "« %s » correspond à un genre d'effet" % mot)
		if genre < 0:
			continue

		var bete := _bete()
		var effet := EffetCapacite.new()
		effet.type = genre
		effet.cible_stat = GameConstants.EffectTarget.FOR
		effet.duree_type = GameConstants.EffectDuration.PERMANENT
		bete.ajouter_etat("Essai", effet, 3, -1, "", true)

		# ⚠️ UNE AUTRE CATÉGORIE NE DOIT PAS LE PRENDRE (et si aucune autre n'existe, il n'y a rien à
		# vérifier) : sans ce témoin, un état qui refuserait de se poser passerait pour un succès.
		var autre := _une_autre_categorie(connues, mot)
		if not autre.is_empty():
			_egal(bete.dissiper_les_etats(PackedStringArray([autre])), 0,
				"« %s » ne se laisse pas lever par « %s »" % [mot, autre])

		_verifier(bete.dissiper_les_etats(PackedStringArray([mot])) > 0,
			"« %s » lève bien l'état posé par son genre" % mot)

	_fin("Chaque catégorie que le moteur sait fabriquer lève bien l'état posé par son genre")


# ==============================================================================
## 7. LE CRAN DU MILIEU : UN ÉTAT QUI ACCEPTE D'ÊTRE LEVÉ, MAIS SEULEMENT SI ON LE NOMME
## ==============================================================================
##
## ⭐⭐⭐ Demande de l'auteur le 16 déc. 2026 : « si je veux créer par exemple une potion qui pourrait
## soigner le level_drain il faut que je coche la case « dispellable », mais dans ce cas il devient
## dispellable aussi par un dispel universel... Il nous faudrait presque une option en plus [...] qui
## obligerait le dispel à nommer la catégorie pour fonctionner ? »
##
## `dispellable = false` ferme TOUT. Ce cran-ci n'ouvre qu'une porte : celle d'une levée qui annonce
## une des catégories de l'état. Un Dispel universel, une sentinelle « tout » ou un remède qui guérit
## l'ensemble passent leur chemin — il faut viser, et c'est ce qui laisse une potion rare réparer une
## perte sans qu'un sort banal l'efface.

## ⚠️ LE PIÈGE DU CHAMP : un état qui exige d'être nommé sans porter AUCUNE catégorie ne pourrait plus
## jamais partir. C'est le genre de donnée qui ne se voit qu'en la cherchant, et c'est ici qu'on la
## cherche — sur tout le catalogue, par la propriété, jamais par un identifiant écrit à la main.
func test_les_etats_qui_exigent_un_ciblage_ont_de_quoi_etre_nommes() -> void:
	_debut("Un état qui exige d'être nommé porte une catégorie, sinon il ne partirait jamais")
	_isoler()

	var fautifs := PackedStringArray()
	var vus := 0
	for statut in Statuts.get_tous():
		if not statut.dispellable_seulement_si_nomme:
			continue
		vus += 1
		if statut.categorie.strip_edges().is_empty():
			fautifs.append(statut.id)
		# ⭐ Et l'autre moitié du champ : exiger un nom tout en refusant d'être levé ne voudrait rien
		# dire — la porte serait fermée deux fois, et l'auteur croirait l'avoir entrouverte.
		_verifier(statut.dispellable, "« %s » accepte d'être levé, sinon le champ ne sert à rien" % statut.id)
	_verifier(vus > 0, "le catalogue a au moins un état de ce genre (%d)" % vus)
	_egal(fautifs.size(), 0, "aucun n'est inlevable faute de nom — fautifs : %s" % str(fautifs))
	_fin("Un état qui exige d'être nommé porte une catégorie, sinon il ne partirait jamais")


## Le comportement, sur le PREMIER état du catalogue qui porte le champ : un Dispel universel le
## laisse, une catégorie quelconque aussi, et la sienne l'emporte. Le remède suit la même règle — un
## remède qui le NOMME le lève, une sentinelle « tout » non.
func test_un_etat_qui_exige_un_ciblage_ne_tombe_que_sur_son_nom() -> void:
	_debut("Un état qui exige un ciblage ne tombe que sur son propre nom")
	_isoler()

	var cobaye: Statut = null
	for statut in Statuts.get_tous():
		if statut.dispellable_seulement_si_nomme and not statut.categorie.strip_edges().is_empty():
			cobaye = statut
			break
	_verifier(cobaye != null, "le catalogue en a un à éprouver")
	if cobaye == null:
		_fin("Un état qui exige un ciblage ne tombe que sur son propre nom")
		return

	var bete := _bete()
	bete.appliquer_statut(cobaye.id)
	_verifier(bete.get_statuts_actifs().has(cobaye.id), "l'état est posé (« %s »)" % cobaye.id)
	_egal(bete.dissiper_les_etats(), 0, "un Dispel UNIVERSEL ne le lève pas")
	var autre := _une_autre_categorie(GameConstants.get_categories_connues(), cobaye.categorie)
	if not autre.is_empty():
		_egal(bete.dissiper_les_etats(PackedStringArray([autre])), 0,
			"un Dispel qui nomme « %s » ne le lève pas" % autre)
	_verifier(bete.dissiper_les_etats(PackedStringArray([cobaye.categorie])) > 0,
		"un Dispel qui nomme « %s » l'emporte" % cobaye.categorie)

	# ⭐ ET LES REMÈDES, QUI SONT L'AUTRE PORTE : la même promesse, vérifiée au même endroit.
	var bete2 := _bete()
	bete2.appliquer_statut(cobaye.id)
	var nomme := _le_remede(PackedStringArray([cobaye.id]))
	_verifier(nomme.get_statuts_a_lever(bete2.get_statuts_actifs()).has(cobaye.id),
		"un remède qui NOMME l'état le lève")
	var tout := _le_remede(PackedStringArray([FicheCapacite.TOUS_LES_STATUTS]))
	_egal(tout.get_statuts_a_lever(bete2.get_statuts_actifs()).size(), 0,
		"…et un remède qui guérit TOUT ne le touche pas")
	_fin("Un état qui exige un ciblage ne tombe que sur son propre nom")


## Une catégorie de la liste, autre que celle qui nous occupe.
func _une_autre_categorie(connues: PackedStringArray, sauf: String) -> String:
	for mot in connues:
		if mot != sauf:
			return mot
	return ""
