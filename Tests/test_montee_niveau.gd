extends Node

## LA MONTÉE DE NIVEAU, dans tout ce qu'elle peut apporter :
##
##   • les RÉSERVES (PV, réserve magique, vigueur) : un dé par niveau, ou la table de la classe ;
##   • les CARACTÉRISTIQUES : par pourcentages (d100) ou par gains FIXES (d20), ou pas du tout ;
##   • le modificateur de la CARACTÉRISTIQUE DE LANCEMENT, ajouté aux réserves que la classe a ;
##   • les CAPACITÉS que la classe donne : des identifiants, résolus par le catalogue ;
##   • les EMPLACEMENTS DE SORTS, décrits par une formule plutôt qu'une table de vingt lignes ;
##   • les CHOIX ouverts (dons, sorts), filtrés et tranchés par la fiche.
##
## Les tests EMPRUNTENT une vraie définition de classe et lui rendent tout à la fin : le catalogue
## du projet n'est jamais modifié durablement.

var echecs: Array[String] = []

var _classe: DefinitionClasse = null
var _sauvegarde: Dictionary = {}


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⭐ LA MONTÉE DE NIVEAU est une règle de PARTIE (ConfigurationPartie.mode_montee) : chaque test
	# repart donc du mode REPOS — celui du d20 — et ceux qui le changent le disent.
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	# ⚠️ CE FICHIER ÉPROUVE AUSSI LES CLASSES DU d100 : sans repli fabriqué par le code, leurs ressources
	# doivent être lues — on déclare donc les dossiers de tout le projet pour les tests.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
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


## ⭐⭐ UNE COPIE QUI ACCEPTE LES DEUX ÉCRITURES (8 déc. 2026) : une progression est une TABLE — qu'il
## faut VRAIMENT copier, sinon le test modifierait la ressource du catalogue — ou une FORMULE, qui est
## une String et n'a pas de `duplicate()`. Le même appel sert donc les deux, sans que ce test ait à
## savoir laquelle des deux le catalogue porte.
func _copie(valeur: Variant) -> Variant:
	if valeur is Array:
		return (valeur as Array).duplicate(true)
	if valeur is Dictionary:
		return (valeur as Dictionary).duplicate(true)
	return valeur


## Emprunte une définition de classe du catalogue, en retenant tout ce qu'on s'apprête à toucher.
func _emprunter(id_classe: GameConstants.Classes = GameConstants.Classes.GUERRIER) -> DefinitionClasse:
	var def_classe := DefinitionsPersonnage.get_classe(id_classe)
	_classe = def_classe
	_sauvegarde = {
		"systeme": def_classe.systeme,
		"croissance": def_classe.croissance,
		"caracteristique_incantation": def_classe.caracteristique_incantation,
		"emplacements": _copie(def_classe.emplacements),
		"mana": _copie(def_classe.mana),
		"sp": _copie(def_classe.sp),
		"de_vie": def_classe.de_vie,
		"de_mp": def_classe.de_mp,
		"de_sp": def_classe.de_sp,
		"pv_bonus_constitution": def_classe.pv_bonus_constitution,
		"tp_depart": def_classe.tp_depart,
		"sp_depart": def_classe.sp_depart,
		"capacites": def_classe.capacites.duplicate(true),
		"choix_dons": def_classe.choix_dons.duplicate(true),
		"choix_sorts": def_classe.choix_sorts.duplicate(true),
		"dons_disponibles": def_classe.dons_disponibles.duplicate(),
		"sorts_disponibles": def_classe.sorts_disponibles.duplicate(),
		"connait_toute_sa_liste": def_classe.connait_toute_sa_liste,
		"niveau_max": def_classe.niveau_max,
	}
	# Le système du test est DIT, jamais supposé : une classe empruntée se comporte comme on
	# l'attend, quel que soit le système de la partie au moment où la suite tourne.
	def_classe.systeme = GameConstants.SystemeRegles.D20
	return def_classe


func _rendre() -> void:
	if _classe == null:
		return
	_classe.systeme = _sauvegarde["systeme"]
	_classe.croissance = _sauvegarde["croissance"]
	_classe.caracteristique_incantation = _sauvegarde["caracteristique_incantation"]
	_classe.emplacements = _sauvegarde["emplacements"]
	_classe.mana = _sauvegarde["mana"]
	_classe.sp = _sauvegarde["sp"]
	_classe.de_vie = _sauvegarde["de_vie"]
	_classe.de_mp = _sauvegarde["de_mp"]
	_classe.de_sp = _sauvegarde["de_sp"]
	_classe.pv_bonus_constitution = _sauvegarde["pv_bonus_constitution"]
	_classe.tp_depart = _sauvegarde["tp_depart"]
	_classe.sp_depart = _sauvegarde["sp_depart"]
	_classe.capacites = _sauvegarde["capacites"]
	_classe.choix_dons = _sauvegarde["choix_dons"]
	_classe.choix_sorts = _sauvegarde["choix_sorts"]
	_classe.dons_disponibles = _sauvegarde["dons_disponibles"]
	_classe.sorts_disponibles = _sauvegarde["sorts_disponibles"]
	_classe.connait_toute_sa_liste = _sauvegarde["connait_toute_sa_liste"]
	_classe.niveau_max = _sauvegarde["niveau_max"]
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


## ==============================================================================
## 1. LES CARACTÉRISTIQUES FIXES (le d20 qui ne jette pas ses dés)
## ==============================================================================

func test_la_croissance_fixe() -> void:
	_debut("Une classe d20 grandit par des gains fixes SANS perdre ses tables")

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	var croissance := CroissanceFixe.new()
	croissance.stats = { "force": 1, "constitution": 1 }
	def_classe.croissance = croissance
	# Les PV viennent du DÉ DE LA CLASSE, pas de la croissance : on le pose ici, et on éteint le
	# bonus de Constitution pour mesurer exactement les bornes du dé (1d4+1, donc 2 à 5).
	def_classe.de_vie = "1d4+1"
	def_classe.pv_bonus_constitution = false

	var perso := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	var force_avant := perso.force
	var constitution_avant := perso.constitution
	var pv_avant := perso.pv_max
	var attaque_avant := perso.bonus_attaque
	var dexterite_avant := perso.dexterite

	perso.augmenter_niveau()

	_egal(perso.level, 2, "Il monte de niveau")
	_egal(perso.force, force_avant + 1, "La Force suit le gain fixe")
	_egal(perso.constitution, constitution_avant + 1, "…comme la Constitution")
	_egal(perso.dexterite, dexterite_avant, "Et celles qui ne sont pas déclarées ne bougent pas")
	_verifier(
		perso.pv_max - pv_avant >= 2 and perso.pv_max - pv_avant <= 5,
		"Les PV viennent du dé de la croissance (1d4+1, donc 2 à 5 : obtenu %d)" % (perso.pv_max - pv_avant)
	)
	# ⚠️ LE point de tout ce chantier : une classe d20 garde ses TABLES.
	_verifier(
		perso.bonus_attaque >= attaque_avant,
		"…et la TABLE d'attaque de la classe parle toujours (elle monte par écart)"
	)
	while perso.level < 5:
		perso.augmenter_niveau()
	_egal(
		perso.bonus_attaque, def_classe.get_attaque(5),
		"L'attaque du niveau 5 vient bien de la TABLE, malgré la croissance"
	)

	# Les RÉSERVES, elles, ne cumulent JAMAIS deux sources : la TABLE ÉCRITE de la classe gagne,
	# et le dé prend le relais quand il n'y a pas de table (DefinitionClasse.get_gain_mp).
	def_classe.de_mp = "1d4"
	def_classe.mana = [0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150, 160, 170]
	var avec_table := _perso(GameConstants.Classes.GUERRIER, "Avec sa table")
	var table_avant := avec_table.mp_max
	avec_table.augmenter_niveau()
	_egal(
		avec_table.mp_max - table_avant, 10,
		"La table de mana écrite dans la classe est la source (+10 par niveau)"
	)

	def_classe.mana = [] as Array[int]
	var sans_table := _perso(GameConstants.Classes.GUERRIER, "Sans table")
	var sans_avant := sans_table.mp_max
	sans_table.augmenter_niveau()
	var gagne := sans_table.mp_max - sans_avant
	_verifier(
		gagne >= 1 and gagne <= 4,
		"Sans table, c'est le dé de la classe qui parle (1d4 : obtenu %d)" % gagne
	)

	_fin("Une classe d20 grandit par des gains fixes SANS perdre ses tables")


## ==============================================================================
## 1bis. LES POINTS À RÉPARTIR (c'est le joueur qui décide)
## ==============================================================================

func test_les_points_a_repartir() -> void:
	_debut("Une classe d20 peut grandir par des POINTS que le joueur répartit")

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	var croissance := CroissanceParPoints.new()
	croissance.points = 2
	croissance.tous_les = 2
	def_classe.croissance = croissance
	# Aucun autre choix ouvert : ce test ne parle que des points.
	def_classe.choix_dons = {}
	def_classe.choix_sorts = {}
	# ⚠️⚠️ ET AUCUNE VOIE, POUR LA MÊME RAISON (6 janv. 2027) : depuis que les sous-classes existent, la classe peut en
	# ouvrir une à un niveau donné (le Guerrier du catalogue en ouvre une au niveau 3), et ce choix-là n'a rien à voir
	# avec les points de caractéristique. Le test ne parle que des points : il ferme les autres portes. La voie, elle,
	# a sa propre suite (Tests/test_sous_classes.gd), qui éprouve exactement ce mécanisme.
	def_classe.sous_classes = []

	# LE PALIER, avant tout tirage : rien au niveau 1 (on ne grandit qu'en montant), 2 points aux
	# niveaux pairs, rien entre les deux.
	_egal(croissance.points_du_niveau(1), 0, "Le niveau 1 ne tombe jamais")
	_egal(croissance.points_du_niveau(2), 2, "Le palier tombe au niveau 2")
	_egal(croissance.points_du_niveau(3), 0, "…pas au 3")
	_egal(croissance.points_du_niveau(4), 2, "…et de nouveau au 4")
	_egal(croissance.tirer_gains(2), {}, "La croissance ne donne RIEN d'office : les points sont un choix")
	_verifier(croissance.get_resume().contains("tous les 2"), "…et elle sait le dire : %s" % croissance.get_resume())

	var perso := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	var force_avant := perso.force
	var constitution_avant := perso.constitution

	perso.augmenter_niveau()
	_egal(perso.level, 2, "Il monte au niveau 2")
	_egal(perso.force, force_avant, "Aucune caractéristique ne monte toute seule")
	_verifier(perso.a_des_choix_en_attente(), "…mais un choix s'ouvre")
	if not perso.a_des_choix_en_attente():
		_fin("Une classe d20 peut grandir par des POINTS que le joueur répartit")
		return
	_egal(str(perso.choix_en_attente[0]["type"]), "caracteristique", "C'est un choix de caractéristiques")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "…de deux points")

	# La LISTE est celle du système de la classe, figée à la montée — et elle ne puise dans aucun
	# catalogue de capacités.
	var proposables := perso.get_stats_choisissables(0)
	_egal(proposables, GameConstants.STATS_SYSTEME_D20, "Les six caractéristiques du d20, dans l'ordre")
	_verifier(not proposables.has("agilite"), "…et pas l'Agilité du d100")
	_verifier(perso.get_candidats_choix(0).is_empty(), "Un choix de points ne puise dans aucun catalogue")

	# Un point : il va à la BASE, et il en reste un.
	_verifier(perso.choisir_caracteristique(0, "force"), "Un point part en Force")
	_egal(perso.force, force_avant + 1, "…et la Force monte de 1")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 1, "Il reste un point")
	_verifier(not perso.choisir_caracteristique(0, "agilite"), "Une caractéristique hors liste est refusée")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 1, "…et ne consomme rien")
	_verifier(not perso.choisir_caracteristique(9, "force"), "Un choix qui n'existe pas est refusé")

	# Le second point, ailleurs, referme le choix.
	_verifier(perso.choisir_caracteristique(0, "constitution"), "Le second point part en Constitution")
	_egal(perso.constitution, constitution_avant + 1, "La Constitution suit")
	_egal(perso.a_des_choix_en_attente(), false, "Le choix se referme quand les points sont placés")

	# La CADENCE est respectée : le 3 n'est pas un palier, le 4 en est un.
	perso.augmenter_niveau()
	_egal(perso.level, 3, "Il monte au niveau 3")
	_egal(perso.a_des_choix_en_attente(), false, "Le 3 n'est pas un palier : rien à répartir")
	perso.augmenter_niveau()
	_egal(perso.level, 4, "Puis au niveau 4")
	_verifier(perso.a_des_choix_en_attente(), "Le 4 est un palier : deux points de plus")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "…et c'est bien deux")

	# ⚠️ RIEN NE CHANGE pour les classes d'aujourd'hui : sans croissance, et avec les pourcentages du
	# d100, il n'y a aucun point à répartir.
	def_classe.croissance = null
	_egal(def_classe.get_points_de_caracteristiques(4), 0, "Sans croissance, aucun point à répartir")
	def_classe.croissance = CroissanceD100.new()
	_egal(
		def_classe.get_points_de_caracteristiques(4), 0,
		"Une croissance à pourcentages du d100 n'en donne pas non plus"
	)

	_fin("Une classe d20 peut grandir par des POINTS que le joueur répartit")


## ==============================================================================
## 2. LA CARACTÉRISTIQUE DE LANCEMENT NOURRIT LES RÉSERVES
## ==============================================================================

func test_la_caracteristique_de_lancement() -> void:
	_debut("Le modificateur de lancement s'ajoute aux réserves que la classe possède")

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	var croissance := CroissanceFixe.new()
	def_classe.croissance = croissance
	# Les réserves sont des DÉS DE LA CLASSE : on les pose là, et on retire ses tables pour que ce
	# soit bien eux qui parlent.
	def_classe.de_mp = "1d4+1"
	def_classe.de_sp = "1d5"
	def_classe.mana = [] as Array[int]
	def_classe.sp = [] as Array[int]
	def_classe.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE

	var perso := _perso(GameConstants.Classes.MAGE, "Sylvain")
	var bonus := perso.get_bonus_incantation()
	_egal(bonus, perso.get_modificateur("intelligence"), "Le bonus est celui de l'Intelligence")
	var mp_avant := perso.mp_max
	var sp_avant := perso.sp_max
	perso.augmenter_niveau()

	var gagne_mp := perso.mp_max - mp_avant
	_verifier(
		gagne_mp >= 2 + bonus and gagne_mp <= 5 + bonus,
		"Réserve magique : 1d4+1 (2 à 5) plus l'Intelligence (%+d), obtenu %d" % [bonus, gagne_mp]
	)
	var gagne_sp := perso.sp_max - sp_avant
	_verifier(
		gagne_sp >= 1 + bonus and gagne_sp <= 5 + bonus,
		"Vigueur : 1d5 (1 à 5) plus l'Intelligence (%+d), obtenu %d" % [bonus, gagne_sp]
	)

	# NONE = aucun bonus, exactement comme « pas de bonus de Constitution ».
	def_classe.caracteristique_incantation = GameConstants.Abilities.NONE
	_egal(perso.get_bonus_incantation(), 0, "Sans caractéristique de lancement, aucun bonus")
	var sans_nom := _perso(GameConstants.Classes.MAGE, "Sans caractéristique")
	var sans_avant := sans_nom.mp_max
	sans_nom.augmenter_niveau()
	var sans_bonus := sans_nom.mp_max - sans_avant
	_verifier(
		sans_bonus >= 2 and sans_bonus <= 5,
		"Sans caractéristique de lancement, seul le dé parle (%d)" % sans_bonus
	)

	# ⚠️ Une classe SANS réserve n'en gagne pas parce qu'elle est intelligente : le bonus
	# s'ajoute aux réserves QUE LA CLASSE POSSÈDE, il n'en crée pas.
	def_classe.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	def_classe.de_mp = ""
	var sans_reserve := _perso(GameConstants.Classes.MAGE, "Sans réserve")
	sans_reserve.augmenter_niveau()
	_egal(sans_reserve.mp_max, 0, "Sans réserve magique, le bonus n'invente rien")

	_fin("Le modificateur de lancement s'ajoute aux réserves que la classe possède")


## ==============================================================================
## 3. LES CAPACITÉS DE CLASSE PASSENT PAR LE CATALOGUE
## ==============================================================================

func test_les_capacites_apprises() -> void:
	_debut("La classe donne des capacités : le catalogue les résout et les range")

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.capacites = { 2: ["black_wave", "black_wave"], 3: ["pouvoir_qui_nexiste_pas"] }

	var perso := _perso(GameConstants.Classes.MAGE, "Sylvain")
	var logs := perso.augmenter_niveau()

	var cap := CatalogueCapacites.get_capacite("black_wave")
	_verifier(cap != null, "Le catalogue connaît l'identifiant de la classe")
	if cap != null:
		var conteneur: Array[FicheCapacite] = perso.capacites_innées
		if cap.categorie == "Sort":
			conteneur = perso.grimoire_sorts
		elif cap.categorie == "Don":
			conteneur = perso.dons
		_verifier(
			conteneur.has(cap),
			"Elle est rangée selon sa CATÉGORIE (%s) : ni perdue, ni dupliquée" % cap.categorie
		)
	_verifier(
		perso.grimoire_sorts.size() + perso.dons.size() + perso.capacites_innées.size() == 1,
		"Un identifiant écrit deux fois ne donne qu'UNE capacité"
	)
	_verifier(
		"Capacité apprise" in ", ".join(logs),
		"Le journal annonce la capacité apprise (%s)" % ", ".join(logs)
	)

	# Un identifiant inconnu ne casse rien : il le dit, et le niveau passe quand même.
	var autre := _perso(GameConstants.Classes.MAGE, "Autre")
	autre.level = 2
	autre.xp_actuelle = 0
	var logs_autre := autre.augmenter_niveau()
	_egal(autre.level, 3, "Le niveau passe malgré un identifiant introuvable")
	_verifier(
		"Capacité introuvable" in ", ".join(logs_autre),
		"…et le journal le signale (%s)" % ", ".join(logs_autre)
	)

	_fin("La classe donne des capacités : le catalogue les résout et les range")


## ==============================================================================
## 4. LES EMPLACEMENTS DE SORTS PAR FORMULE
## ==============================================================================

func test_les_emplacements_par_formule() -> void:
	_debut("Les emplacements se décrivent par une formule (début, rythme, maximum)")

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.emplacements = [
		{ "debut": 1, "depart": 2, "tous_les": 1, "max": 4 },
		{ "debut": 3, "depart": 1, "tous_les": 2, "max": 3 },
	]

	_egal(def_classe.get_emplacements(1)[0], 2, "Niveau 1 : deux emplacements de niveau 1")
	_egal(def_classe.get_emplacements(2)[0], 3, "…trois au niveau 2")
	_egal(def_classe.get_emplacements(5)[0], 4, "…quatre au niveau 5")
	_egal(def_classe.get_emplacements(9)[0], 4, "…et jamais plus de quatre (max)")
	_egal(def_classe.get_emplacements(2)[1], 0, "Le niveau 2 n'a pas d'emplacement de niveau 2")
	_egal(def_classe.get_emplacements(3)[1], 1, "…ils arrivent au niveau 3, un seul")
	_egal(def_classe.get_emplacements(4)[1], 1, "…toujours un au niveau 4 (tous les DEUX niveaux)")
	_egal(def_classe.get_emplacements(5)[1], 2, "…deux au niveau 5")
	_egal(def_classe.get_emplacements(20)[1], 3, "…et trois au bout, sans jamais dépasser le max")
	_egal(def_classe.get_emplacements(1)[2], 0, "Les niveaux de sort non réglés restent à zéro")
	_verifier(def_classe.est_lanceur(), "Une classe à formule est un lanceur");
	_verifier(def_classe.a_des_emplacements(), "…et elle le dit")

	# La formule doit AUSSI servir en jeu : les emplacements du nouveau niveau arrivent pleins.
	var perso := _perso(GameConstants.Classes.MAGE, "Sylvain")
	perso.augmenter_niveau()
	_egal(perso.get_slots_max(1), 3, "Le personnage reçoit les emplacements de son nouveau niveau")
	_egal(perso.get_slots_libres(1), 3, "…et ils arrivent pleins")

	# LA FORME A (une ligne par niveau de personnage) gagne toujours sur LA FORME B.
	def_classe.emplacements = [[1, 0, 0, 0, 0, 0, 0, 0, 0]]
	_egal(def_classe.get_emplacements(5)[0], 1, "La forme par niveau de personnage gagne")
	_egal(def_classe.get_emplacements(5)[1], 0, "…et masque tout ce que la forme par niveau de sort donnait")

	_fin("Les emplacements se décrivent par une formule (début, rythme, maximum)")


## ==============================================================================
## 5. LES CHOIX OUVERTS PAR UNE MONTÉE DE NIVEAU
## ==============================================================================

func test_les_choix_en_attente() -> void:
	_debut("Un niveau ouvre un choix, la fiche le filtre et le tranche")

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.choix_dons = { 2: 2 }

	# Deux dons du catalogue, dont on connaît la catégorie, et un troisième inaccessible.
	var tous := CatalogueCapacites.get_toutes()
	_verifier(tous.size() >= 3, "Le catalogue a de quoi choisir (%d capacités)" % tous.size())
	if tous.size() < 3:
		_fin("Un niveau ouvre un choix, la fiche le filtre et le tranche")
		return
	var premier := tous[0]
	var second := tous[1]
	var trop_haut := tous[2]
	def_classe.dons_disponibles = [
		premier.get_identifiant(), second.get_identifiant(), trop_haut.get_identifiant()
	]

	var perso := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	_egal(perso.a_des_choix_en_attente(), false, "Rien à choisir au départ")
	perso.augmenter_niveau()
	_egal(perso.choix_en_attente.size(), 1, "Le niveau 2 ouvre UN choix")
	_egal(int(perso.choix_en_attente[0]["nombre"]), 2, "…de deux dons")
	_egal(str(perso.choix_en_attente[0]["type"]), "don", "…et c'est bien un don")

	# Le filtre : le niveau requis écarte ce qui est trop haut pour le personnage.
	var niveau_reel := trop_haut.niveau_requis
	trop_haut.niveau_requis = 99
	var candidats := perso.get_candidats_choix(0)
	var noms := PackedStringArray()
	for cap in candidats:
		noms.append(cap.nom)
	_verifier(
		candidats.size() == 2,
		"Le pool de trois donne deux candidats (un demande un niveau trop haut) : %s" % ", ".join(noms)
	)
	trop_haut.niveau_requis = niveau_reel

	# On tranche le premier : il rejoint la fiche, et il sort des candidats suivants.
	var choisi := perso.choisir_capacite(0, premier.get_identifiant())
	_verifier(choisi == premier, "Le premier don choisi est celui du catalogue")
	_verifier(
		perso.get_capacites_connues().has(premier),
		"…et il rejoint ce que le personnage connaît"
	)
	_egal(int(perso.choix_en_attente[0]["nombre"]), 1, "Le choix n'est pas fini : il en reste un")
	var restants := perso.get_candidats_choix(0)
	_verifier(
		not restants.has(premier),
		"Un don déjà acquis ne se propose plus (il reste %d candidats)" % restants.size()
	)

	# Un identifiant qui n'est pas dans la liste ne consomme RIEN.
	_verifier(
		perso.choisir_capacite(0, "pas_dans_la_liste") == null,
		"Un identifiant hors liste est refusé"
	)
	_egal(int(perso.choix_en_attente[0]["nombre"]), 1, "…et le choix reste ouvert")

	# Le second don referme le choix.
	var deuxieme := perso.choisir_capacite(0, second.get_identifiant())
	_verifier(deuxieme == second, "Le second don est retenu")
	_egal(perso.a_des_choix_en_attente(), false, "Le choix se referme quand son compte tombe à zéro")

	_fin("Un niveau ouvre un choix, la fiche le filtre et le tranche")


## ⭐⭐⭐⭐⭐ LA NAISSANCE OUVRE LES CHOIX DU NIVEAU 1 (5 janv. 2027, défaut joué par l'auteur : « un
## personnage créé n'apprend jamais de sorts, même à la création il commence avec rien »).
##
## Une classe qui apprend PAR CHOIX (`choix_sorts`) promettait des sorts au niveau 1 sans que la création
## les ouvre : le personnage recevait les capacités de sa LISTE (`get_ids_capacites(1)`), jamais la demande
## de choisir. Le niveau 1 est un palier comme les autres — et `augmenter_niveau` ouvrait déjà les siens.
##
## ⚠️ L'essai FABRIQUE son sujet (doctrine du projet) : il emprunte une classe, lui écrit le choix qu'il
## veut éprouver, et vérifie le MÉCANISME — jamais le nombre de sorts d'une classe du catalogue.
func test_la_naissance_ouvre_les_choix_du_niveau_1() -> void:
	_debut("Un personnage créé reçoit les choix de son niveau 1")

	# ⚠️⚠️ LA CLASSE EST LE MAGE, ET PAS LE GUERRIER (7 janv. 2027) : depuis que le pool d'un choix écarte les sorts qui
	# ne sont pas de la classe du personnage (voir fiche_entite::_ajouter_candidat, règle 2bis — le défaut « mon mage se
	# voyait proposer les sorts du clerc »), une classe qui ne revendique AUCUN sort n'a plus rien à proposer, et cette
	# face mesurait alors « zéro candidat » au lieu du mécanisme qu'elle annonce. Elle ne parle pourtant que de la
	# NAISSANCE : ce qu'elle veut, c'est un personnage qui a des sorts à choisir — donc une classe qui a une liste.
	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	# Aucun autre choix ouvert : cet essai ne parle que des SORTS.
	def_classe.croissance = null
	def_classe.choix_dons = {}
	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = { 1: 2 }

	var recrue := _perso(GameConstants.Classes.MAGE, "Apprenti")
	_verifier(recrue.a_des_choix_en_attente(), "La naissance ouvre un choix")
	if recrue.choix_en_attente.is_empty():
		_fin("Un personnage créé reçoit les choix de son niveau 1")
		return
	_egal(recrue.choix_en_attente.size(), 1, "…un seul")
	_egal(str(recrue.choix_en_attente[0]["type"]), "sort", "…et c'est le choix de ses sorts")
	_egal(
		int(recrue.choix_en_attente[0]["nombre"]), def_classe.get_sorts_dus(1),
		"…au nombre de sorts que sa classe demande (personne n'en connaît encore, l'écart est donc le tout)"
	)

	# Trancher : le sort entre au grimoire, et le compte descend d'un cran.
	var candidats := recrue.get_candidats_choix(0)
	_verifier(not candidats.is_empty(), "Le choix a des candidats (%d)" % candidats.size())
	if candidats.is_empty():
		_fin("Un personnage créé reçoit les choix de son niveau 1")
		return
	_verifier(
		recrue.choisir_capacite(0, candidats[0].get_identifiant()) != null,
		"Un candidat se tranche"
	)
	_egal(recrue.grimoire_sorts.size(), 1, "…et il entre au grimoire")
	_egal(int(recrue.choix_en_attente[0]["nombre"]), 1, "Le compte descend d'un cran")

	# TÉMOIN 1 : une classe qui CONNAÎT TOUTE SA LISTE n'ouvre aucun choix de sorts — elle a tout reçu.
	def_classe.connait_toute_sa_liste = true
	def_classe.choix_sorts = { 1: 2 }
	var clerc := _perso(GameConstants.Classes.MAGE, "Fidèle")
	_egal(clerc.a_des_choix_en_attente(), false, "Une classe qui connaît sa liste n'a rien à choisir")

	# TÉMOIN 2 : sans choix déclaré, rien ne s'ouvre — les classes d'aujourd'hui ne changent pas.
	def_classe.connait_toute_sa_liste = false
	def_classe.choix_sorts = {}
	var sobre := _perso(GameConstants.Classes.MAGE, "Sobre")
	_egal(sobre.a_des_choix_en_attente(), false, "Sans choix déclaré, la naissance n'ouvre rien")

	_fin("Un personnage créé reçoit les choix de son niveau 1")


## ⭐⭐⭐⭐⭐ UNE TABLE DE CHOIX SAIT DIRE « À CHAQUE NIVEAU » (5 janv. 2027) : la clé `"tous_les"` porte un
## RYTHME, et sa valeur peut être une FORMULE qui cite `niveau` — le même vocabulaire que les paliers, lu par
## `DefinitionClasse._motif_du_niveau`. C'est ce qui permet à un mage d'apprendre des sorts en montant, sans
## dérouler dix lignes de table.
##
## ⚠️⚠️ ET LA CLÉ DOIT RESTER LIBRE : le champ a été typé `Dictionary[int, Variant]` pendant quelques jours
## (le 25 déc. 2026), et une clé de TEXTE y était alors refusée **en silence** — l'assignation ne prenait
## pas, sans erreur ni message — si bien que le rythme était INATTEIGNABLE. L'essai éprouve donc les deux
## écritures ensemble : ce que le joueur écrit, et ce que le moteur en lit.
##
## ⭐⭐⭐⭐⭐ ET DEPUIS LE 6 JANV. 2027, LES DEUX TABLES NE SE LISENT PLUS PAREIL, ce que cet essai tient
## ensemble pour que la moitié de la règle ne reste pas sans témoin :
##   • celle des SORTS dit le TOTAL que le personnage doit CONNAÎTRE à ce niveau (`get_sorts_dus`) — « 4+2*niveau »
##     demande 6 sorts au niveau 1 et 8 au niveau 2, donc DEUX de plus en montant, comme le compendium ;
##   • celle des DONS dit ce qu'un niveau APPORTE, et ses paliers s'ADDITIONNENT (`get_nb_choix_dons`) : un don
##     gagné ne se reprend pas.
func test_le_rythme_d_une_table_de_choix() -> void:
	_debut("Une table de choix sait dire « à chaque niveau »")

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)

	# --- LES SORTS : ce qui est écrit est un TOTAL, lu au niveau demandé ---
	# Un NOMBRE : le même total à tous les niveaux (une classe qui ne grandit pas).
	def_classe.choix_sorts = { "tous_les": 2 }
	_egal(def_classe.get_sorts_dus(1), 2, "Le rythme vaut dès le niveau 1")
	_egal(def_classe.get_sorts_dus(5), 2, "…et il vaut à chaque niveau")

	# Une FORMULE citant `niveau` : ce qu'écrit une classe qui grandit — elle décrit le TOTAL dû.
	def_classe.choix_sorts = { "tous_les": "4+2*niveau" }
	_egal(def_classe.get_sorts_dus(1), 6, "Une formule de rythme est lue au niveau courant")
	_egal(def_classe.get_sorts_dus(3), 10, "…et elle suit le niveau")

	# UN PALIER de sorts REMPLACE le précédent : 2 à connaître au niveau 1, puis 4 dès le niveau 3.
	def_classe.choix_sorts = { 1: 2, 3: 4 }
	_egal(def_classe.get_sorts_dus(1), 2, "Au palier du niveau 1, deux sorts à connaître")
	_egal(def_classe.get_sorts_dus(2), 2, "…et il tient jusqu'au palier suivant")
	_egal(def_classe.get_sorts_dus(3), 4, "Au palier du niveau 3, le total monte à quatre")

	# Les deux écritures ensemble : le PLUS EXIGEANT gagne, et le total ne redescend jamais.
	def_classe.choix_sorts = { 4: 3, "tous_les": 1 }
	_egal(def_classe.get_sorts_dus(1), 1, "Avant le palier, le rythme seul")
	_egal(def_classe.get_sorts_dus(4), 3, "Au palier, c'est le plus exigeant qui parle")
	_egal(def_classe.get_sorts_dus(5), 3, "…et le rythme ne le fait pas redescendre")

	# --- LES DONS, EUX, S'ADDITIONNENT : un don gagné ne se reprend pas ---
	def_classe.choix_dons = { 2: 1, "tous_les": 1 }
	_egal(def_classe.get_nb_choix_dons(1), 1, "Les dons : le rythme seul, avant le palier")
	_egal(def_classe.get_nb_choix_dons(2), 2, "…au palier, les deux s'additionnent")
	_egal(def_classe.get_nb_choix_dons(4), 1, "…puis le rythme demeure, seul")

	_fin("Une table de choix sait dire « à chaque niveau »")


## ==============================================================================
## 6. LES CHOIX PAR DÉFAUT (le pool de la classe est vide)
## ==============================================================================

func test_le_pool_par_defaut() -> void:
	_debut("Sans pool déclaré, le choix propose tout le catalogue du SYSTÈME")

	var def_classe := _emprunter(GameConstants.Classes.MAGE)
	def_classe.choix_sorts = { 2: 1 }
	def_classe.sorts_disponibles = []

	# Le système de la CLASSE est celui qui compte : ici le d100, où le catalogue a ses sorts.
	def_classe.systeme = GameConstants.SystemeRegles.D100
	var perso := _perso(GameConstants.Classes.MAGE, "Sylvain")
	perso.augmenter_niveau()
	_egal(perso.choix_en_attente.size(), 1, "Le niveau ouvre un choix de sort")

	var candidats := perso.get_candidats_choix(0)
	var d100_du_bon_type := true
	for cap in candidats:
		if int(cap.systeme) != int(GameConstants.SystemeRegles.D100):
			d100_du_bon_type = false
	_verifier(
		not candidats.is_empty(),
		"Sans pool déclaré, le catalogue du système remplit la liste (%d sorts)" % candidats.size()
	)
	_verifier(d100_du_bon_type, "…et il ne propose QUE les capacités de ce système")

	_fin("Sans pool déclaré, le choix propose tout le catalogue du SYSTÈME")


## ==============================================================================
## 7. LE MODE DE MONTÉE PAR DÉFAUT D'UN SYSTÈME
## ==============================================================================

func test_le_mode_de_montee_par_defaut() -> void:
	_debut("Chaque système propose son mode de départ : le d20 au repos, le d100 tout de suite")

	# ⚠️ Ce n'est PAS une règle : c'est la valeur que prend une configuration qui n'en dit rien
	# (voir ConfigurationPartie.defaut). La partie, elle, peut choisir n'importe lequel des trois.
	_egal(
		GameConstants.get_mode_montee_par_defaut(GameConstants.SystemeRegles.D20),
		GameConstants.ModeMontee.REPOS,
		"Le d20 part sur le repos"
	)
	_egal(
		GameConstants.get_mode_montee_par_defaut(GameConstants.SystemeRegles.D100),
		GameConstants.ModeMontee.IMMEDIATE,
		"Le d100, lui, part sur la montée immédiate (son classeur ne connaît pas d'auberge)"
	)
	_egal(
		ConfigurationPartie.defaut().mode_montee,
		GameConstants.get_mode_montee_par_defaut(GameConstants.SYSTEME_DE_REGLES),
		"…et sans configuration chargée, c'est ce mode-là qui répond"
	)
	# Les trois modes portent un nom : c'est lui qu'un écran ou un journal écrit.
	for mode in [
		GameConstants.ModeMontee.IMMEDIATE,
		GameConstants.ModeMontee.REPOS,
		GameConstants.ModeMontee.ENTRAINEMENT
	]:
		_verifier(not GameConstants.get_nom_mode_montee(mode).is_empty(), "Le mode %d a un nom" % mode)

	_fin("Chaque système propose son mode de départ : le d20 au repos, le d100 tout de suite")


## ==============================================================================
## 8. L'XP QUI ATTEND LE REPOS, L'XP QUI MONTE SUR-LE-CHAMP
## ==============================================================================

func test_l_xp_attend_le_repos() -> void:
	_debut("En mode REPOS l'XP s'accumule jusqu'au repos, en mode IMMEDIATE elle fait monter sur-le-champ")

	var systeme_du_projet: int = GameState.systeme_de_regles

	# --- mode REPOS : l'XP attend, le repos ouvre, la montée consomme l'autorisation ---
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.croissance = null
	var soldat := _perso(GameConstants.Classes.GUERRIER, "Ragnar")

	var palier := soldat.xp_requis_prochain_niveau()
	_egal(palier, def_classe.get_xp_requis(2), "Le palier est celui de la classe")
	_verifier(not soldat.gagner_xp(palier), "En mode REPOS, gagner l'XP ne fait PAS monter")
	_egal(soldat.level, 1, "…le niveau ne bouge pas")
	_verifier(soldat.a_de_l_xp_en_attente(), "…mais l'XP est là, en attente")
	_verifier(not soldat.peut_monter_maintenant(), "…et la fiche ne propose encore rien")
	_verifier(not soldat.montee_autorisee, "Aucun repos n'a encore eu lieu")

	soldat.se_reposer_selon(Repos.get_qualite("ecurie"))
	_verifier(soldat.montee_autorisee, "Le repos autorise la montée")
	_verifier(soldat.peut_monter_maintenant(), "…et le bouton peut donc paraître")
	soldat.augmenter_niveau()
	_egal(soldat.level, 2, "La montée passe")
	_verifier(not soldat.montee_autorisee, "Un repos, UN niveau : l'autorisation est consommée")

	# --- mode IMMEDIATE : rien n'attend ---
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.IMMEDIATE
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var heros := _perso(GameConstants.Classes.CHAZ, "Chaz")
	_verifier(not heros.montee_autorisee, "Le personnage n'a pas reposé non plus")
	_verifier(
		heros.gagner_xp(heros.xp_requis_prochain_niveau()),
		"En mode IMMEDIATE, l'XP fait monter sur-le-champ"
	)
	_egal(heros.level, 2, "…sans une seule nuit d'auberge")
	_verifier(
		not heros.a_de_l_xp_en_attente(),
		"…et il lui faut maintenant le palier du niveau 3 (l'XP ne se rembourse pas, elle se cumule)"
	)

	# --- mode ENTRAINEMENT : l'XP reste nécessaire, c'est le CENTRE qui la dépense ---
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.ENTRAINEMENT
	var apprenti := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	_verifier(
		not apprenti.peut_monter_niveau(0),
		"Sans XP, le centre refuse : on ne monte pas à l'infini dès la création"
	)
	_verifier(
		not apprenti.gagner_xp(apprenti.xp_requis_prochain_niveau()),
		"Au centre d'entraînement, l'XP n'ouvre pas la montée toute seule : elle s'y dépense"
	)
	_egal(apprenti.level, 1, "…le niveau ne bouge pas")
	_verifier(apprenti.a_de_l_xp_en_attente(), "L'XP est en attente")
	_verifier(
		apprenti.peut_monter_niveau(0),
		"Une fois l'XP là, et sans coût déclaré par sa classe, le centre le fait monter GRATUITEMENT"
	)
	_verifier(
		not apprenti.peut_monter_maintenant(),
		"…et la fiche ne propose rien : c'est le centre d'entraînement qui le fait"
	)

	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	_fin("En mode REPOS l'XP s'accumule jusqu'au repos, en mode IMMEDIATE elle fait monter sur-le-champ")


## ==============================================================================
## 9. AMENER UN COMBATTANT À UN NIVEAU (ce que fait l'arène de debug)
## ==============================================================================

func test_passer_au_niveau() -> void:
	_debut("Amener une fiche à un niveau, sans jamais la descendre")

	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.croissance = null
	var soldat := _perso(GameConstants.Classes.GUERRIER, "Ragnar")

	var logs := soldat.passer_au_niveau(5)
	_egal(soldat.level, 5, "Il monte d'un coup au niveau demandé")
	_verifier(logs.size() >= 4, "Quatre montées, quatre lignes de journal (%d)" % logs.size())
	_egal(soldat.bonus_attaque, def_classe.get_attaque(5), "Et ses tables suivent, comme en jeu")

	soldat.passer_au_niveau(3)
	_egal(soldat.level, 5, "Redescendre ne le déshabille pas")

	# Le plafond de la classe arrête la montée, même en demandant beaucoup plus haut.
	def_classe.niveau_max = 10
	var vieux := _perso(GameConstants.Classes.GUERRIER, "Vieux")
	vieux.level = 9
	vieux.passer_au_niveau(50)
	_egal(vieux.level, 10, "Le plafond tient")

	# Et demander un niveau DÉJÀ dépassé ne fait rien du tout — la boucle ne part même pas.
	_egal(soldat.passer_au_niveau(1).size(), 0, "Demander moins que son niveau ne fait rien")

	_fin("Amener une fiche à un niveau, sans jamais la descendre")


## ==============================================================================
## 10. L'ÉCRAN : LE BOUTON PARAÎT QUAND LA RÈGLE L'AUTORISE
## ==============================================================================

func test_le_bouton_de_la_fiche() -> void:
	_debut("La fiche propose de monter quand le système et l'XP le permettent")

	var systeme_du_projet: int = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var def_classe := _emprunter(GameConstants.Classes.GUERRIER)
	def_classe.croissance = null
	# ⚠️⚠️ AUCUNE VOIE NON PLUS (6 janv. 2027) : la classe du catalogue peut en ouvrir une à un niveau donné (le
	# Guerrier, au niveau 3), et ce test COMPTE les boutons du dialogue des choix — un bouton de voie en plus ferait
	# tomber un compte qui ne parle que des caractéristiques. La voie a sa propre suite (Tests/test_sous_classes.gd).
	def_classe.sous_classes = []

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	var perso := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	fiche.ouvrir(perso)

	_verifier(fiche._bouton_montee != null, "Le bouton de montée est construit")
	_verifier(fiche._bouton_choix != null, "…et celui des choix aussi")
	_egal(fiche._bouton_montee.visible, false, "Sans XP, il n'y a rien à proposer")
	_egal(fiche._bouton_choix.visible, false, "Et aucun choix n'attend")

	perso.gagner_xp(perso.xp_requis_prochain_niveau())
	fiche.rafraichir()
	_egal(fiche._bouton_montee.visible, false, "En d20, l'XP seule ne suffit pas : le repos manque")

	perso.se_reposer_selon(Repos.get_qualite("ecurie"))
	fiche.rafraichir()
	_egal(fiche._bouton_montee.visible, true, "Après le repos, la fiche propose de monter")
	_verifier(fiche._bouton_montee.text.contains("2"), "…et elle dit vers quel niveau (%s)" % fiche._bouton_montee.text)

	fiche._on_monter_de_niveau()
	_egal(perso.level, 2, "Le bouton fait monter le personnage")
	_egal(fiche._bouton_montee.visible, false, "…et il s'efface quand il n'y a plus rien à prendre")

	# Une montée qui ouvre un choix allume l'autre bouton.
	def_classe.choix_dons = { 3: 1 }
	perso.gagner_xp(perso.xp_requis_prochain_niveau())
	perso.se_reposer_selon(Repos.get_qualite("ecurie"))
	fiche._on_monter_de_niveau()
	_egal(perso.level, 3, "Le personnage monte encore")
	_verifier(perso.a_des_choix_en_attente(), "…et cette montée ouvre un choix (un don au niveau 3)")
	_egal(fiche._bouton_choix.visible, true, "Le bouton des choix s'allume")
	_verifier(fiche._bouton_choix.text.contains("1"), "…et annonce combien il en reste")

	# ⭐ UN PALIER DE POINTS se présente dans le MÊME dialogue : ce sont les caractéristiques qui s'y
	# listent, avec leur valeur du moment, et un clic place le point.
	perso.choix_en_attente.clear() # le don du niveau 3 attendra : ici, c'est le palier qui compte
	var croissance := CroissanceParPoints.new()
	croissance.points = 1
	croissance.tous_les = 1
	def_classe.croissance = croissance
	def_classe.choix_dons = {}
	perso.gagner_xp(perso.xp_requis_prochain_niveau())
	perso.se_reposer_selon(Repos.get_qualite("ecurie"))
	fiche._on_monter_de_niveau()
	_egal(perso.level, 4, "Le personnage monte au niveau 4")
	_verifier(perso.a_des_choix_en_attente(), "…et le palier ouvre un choix")
	var index_points := -1
	for i in range(perso.choix_en_attente.size()):
		if str(perso.choix_en_attente[i].get("type", "")) == "caracteristique":
			index_points = i
	_verifier(index_points >= 0, "…de points de caractéristique")

	var boutons := 0
	for enfant in fiche._liste_choix.get_children():
		if enfant is Button:
			boutons += 1
	_egal(
		boutons, GameConstants.STATS_SYSTEME_D20.size(),
		"Le dialogue liste les six caractéristiques (%d boutons)" % boutons
	)
	var force_avant := perso.force
	fiche._on_caracteristique_choisie(index_points, "force")
	_egal(perso.force, force_avant + 1, "Un clic place le point")
	_egal(perso.a_des_choix_en_attente(), false, "…et un seul suffisait : le choix se referme")

	remove_child(fiche)
	fiche.free()
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	_fin("La fiche propose de monter quand le système et l'XP le permettent")


## ==============================================================================
## 11. LES RÉSERVES : UN DÉ, OU UNE TABLE — DANS LES DEUX SYSTÈMES
## ==============================================================================
## Une classe décrit ses réserves comme elle décrit ses points de vie : par un DÉ, niveau par
## niveau (« +1d4 TP »), ou par une TABLE écrite (l'écart entre deux niveaux). Les deux systèmes
## lisent la même règle — c'est ce qui manquait : une classe du d100 ne lisait AUCUNE table.

func test_les_des_des_reserves() -> void:
	_debut("Une réserve peut monter par un dé, comme les points de vie")

	var def_classe := _emprunter()
	def_classe.systeme = GameConstants.SystemeRegles.D100
	def_classe.croissance = null
	def_classe.caracteristique_incantation = GameConstants.Abilities.NONE
	def_classe.de_vie = "1d4"
	def_classe.de_mp = "1d4"
	def_classe.de_sp = "1d6"
	def_classe.mana = [] as Array[int]
	def_classe.sp = [] as Array[int]
	_verifier(def_classe.a_des_mp(), "Le dé suffit à donner une réserve magique à la classe")
	_verifier(def_classe.a_des_sp(), "…et de la vigueur")

	var cobaye := _perso(def_classe.id, "Cobaye")
	# ⭐⭐⭐ LE TEST LIT LE RÉGLAGE, IL NE LE SUPPOSE PAS (règle de l'auteur : « les constantes sont
	# amenées à être modifiées »). C'est `GameConstants.PV_MAX_AU_NIVEAU_1` qui décide si le dé du
	# niveau 1 se prend au maximum ou se lance — la même bascule sert aux PV (`fiche_entite.gd`), aux
	# TP (l. 5016) et à la vigueur (l. 5025). Le test se contente donc de vérifier que le moteur
	# RESPECTE la bascule, dans les deux positions.
	if GameConstants.PV_MAX_AU_NIVEAU_1:
		_egal(cobaye.mp_max, 4, "Dé au maximum : le TP du niveau 1 vaut le dé plein (1d4 → 4)")
		_egal(cobaye.sp_max, 6, "…et la vigueur aussi (1d6 → 6)")
	else:
		_verifier(
			cobaye.mp_max >= 1 and cobaye.mp_max <= 4,
			"Dé lancé : le TP du niveau 1 tient dans son dé (1 à 4 ; obtenu %d)" % cobaye.mp_max
		)
		_verifier(
			cobaye.sp_max >= 1 and cobaye.sp_max <= 6,
			"…et la vigueur dans le sien (1 à 6 ; obtenu %d)" % cobaye.sp_max
		)

	var avant_mp := cobaye.mp_max
	var avant_sp := cobaye.sp_max
	cobaye.augmenter_niveau()
	# On juge en BORNES : un dé ne se vérifie pas sur une moyenne.
	_verifier(
		cobaye.mp_max >= avant_mp + 1 and cobaye.mp_max <= avant_mp + 4,
		"Le niveau 2 ajoute 1 à 4 MP (bornes ; obtenu %d)" % cobaye.mp_max
	)
	_verifier(
		cobaye.sp_max >= avant_sp + 1 and cobaye.sp_max <= avant_sp + 6,
		"…et 1 à 6 SP (bornes ; obtenu %d)" % cobaye.sp_max
	)

	_fin("Une réserve peut monter par un dé, comme les points de vie")


func test_le_profil_de_classe_suit_le_niveau() -> void:
	_debut("Le profil de la classe et ses bonus de compétence se relisent à chaque montée")

	# ⭐⭐⭐ CE QUE L'AUTEUR A DEMANDÉ (8 déc. 2026) : « ça n'empêche pas d'avoir juste un bonus au
	# niveau 1, mais aussi potentiellement d'avoir une progression écrite comme les autres ». Le test
	# MONTE SON PROFIL — la classe empruntée reçoit des FORMULES — et il juge l'ÉCART, jamais un total :
	# c'est l'écart que la montée applique, et c'est ce qui fait qu'un bonus fixe (écart 0) ne bouge pas.
	var def_classe := _emprunter()
	def_classe.croissance = null
	def_classe.caracteristique_incantation = GameConstants.Abilities.NONE
	def_classe.modificateurs_stats = {"force": "2+niveau"}
	def_classe.competences = {"perception": "niveau/2"}

	var cobaye := _perso(def_classe.id, "Cobaye")
	var force_au_niveau_1 := cobaye.get_stat_totale("force")
	var perception_au_niveau_1 := cobaye.get_bonus_competence("perception")

	# « 2+niveau » vaut 3 au niveau 1 et 4 au niveau 2 : un bonus qui existe DÈS le niveau 1, et qui
	# progresse ensuite — exactement ce que l'auteur décrivait.
	cobaye.augmenter_niveau()
	_egal(
		cobaye.get_stat_totale("force"), force_au_niveau_1 + 1,
		"Le profil relu ajoute l'écart (2+niveau : +1 en montant au niveau 2)"
	)
	_egal(
		cobaye.get_bonus_competence("perception"), perception_au_niveau_1 + 1,
		"…et la compétence suit (niveau/2 : +1 au niveau 2)"
	)

	# Au niveau 3, la Force gagne encore 1, la Perception non (3/2 = 1, comme au niveau 2) : c'est
	# l'écart, et rien d'autre, qui est appliqué.
	cobaye.augmenter_niveau()
	_egal(cobaye.get_stat_totale("force"), force_au_niveau_1 + 2, "…encore +1 en montant au niveau 3")
	_egal(
		cobaye.get_bonus_competence("perception"), perception_au_niveau_1 + 1,
		"…et la Perception ne bouge pas (3/2 vaut 1, comme 2/2)"
	)

	# ⚠️ Un profil à NOMBRES FIXES — c'est-à-dire toutes les classes d'aujourd'hui — ne donne RIEN à la
	# montée : l'écart est nul. C'est ce qui garantit que rien de ce qui existe ne change.
	def_classe.modificateurs_stats = {"force": 2}
	def_classe.competences = {"perception": 3}
	var temoin := _perso(def_classe.id, "Témoin")
	var force_fixe := temoin.get_stat_totale("force")
	var perception_fixe := temoin.get_bonus_competence("perception")
	temoin.augmenter_niveau()
	_egal(temoin.get_stat_totale("force"), force_fixe, "Un profil à nombre fixe ne bouge pas à la montée")
	_egal(
		temoin.get_bonus_competence("perception"), perception_fixe,
		"…et une compétence fixe non plus"
	)

	_rendre()
	_fin("Le profil de la classe et ses bonus de compétence se relisent à chaque montée")


func test_le_depart_et_la_table_des_reserves() -> void:
	_debut("Le départ d'une réserve passe avant la table et le dé, et la table avant le dé")

	var def_classe := _emprunter()
	def_classe.caracteristique_incantation = GameConstants.Abilities.NONE
	def_classe.croissance = null
	def_classe.tp_depart = 16
	def_classe.sp_depart = 7
	def_classe.de_mp = "1d4"
	def_classe.de_sp = "1d6"
	def_classe.mana = [] as Array[int]
	def_classe.sp = [] as Array[int]

	var alys := _perso(def_classe.id, "Alys")
	_egal(alys.mp_max, 16, "Le TP de départ du classeur gagne sur le dé (16 pour Alys)")
	_egal(alys.sp_max, 7, "…et la vigueur de départ gagne sur le sien")

	# La TABLE écrite gagne sur le dé, comme partout ailleurs : c'est elle qu'on veut verrouiller.
	var table_mana: Array[int] = [10, 20, 30]
	def_classe.mana = table_mana
	_egal(def_classe.get_gain_mp(1, 2), 10, "La table de mana passe avant le dé")
	var gain_sp := def_classe.get_gain_sp(1, 2)
	_verifier(
		gain_sp >= 1 and gain_sp <= 6,
		"Sans table de vigueur, c'est le dé qui parle (1 à 6 ; obtenu %d)" % gain_sp
	)

	# ⚠️ La panne qui a motivé tout ceci : une classe du d100 ne lisait AUCUNE table de réserve —
	# sa réserve ne montait que par la croissance, et une table écrite restait lettre morte.
	def_classe.systeme = GameConstants.SystemeRegles.D100
	var moderne := _perso(def_classe.id, "Moderne")
	var avant := moderne.mp_max
	moderne.augmenter_niveau()
	_egal(moderne.mp_max, avant + 10, "Une classe du d100 lit enfin sa table de réserve")

	_fin("Le départ d'une réserve passe avant la table et le dé, et la table avant le dé")
