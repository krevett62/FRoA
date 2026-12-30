extends Node

## UN JEU, C'EST UNE CONFIGURATION (Engine/configuration_partie.gd) : quel système de règles, COMMENT
## on y monte de niveau, QUELS DOSSIERS de classes et de races on lit — un seul de chaque à la fois
## —, et avec quels personnages on commence.
##
## Ce que ces tests protègent : un dossier VIDE ne retire rien (sinon la moitié des jeux
## disparaîtrait d'un coup), un dossier NOMMÉ fait le catalogue et lui seul — c'est le seul chemin
## par lequel un écran propose un choix —, le roster nommé est bien celui qui se charge, et
## `appliquer()` ne pose que ce qu'il annonce.
##
## ⚠️ Les dossiers d'essai sont écrits par le test lui-même dans `user://`, à partir des définitions
## du code : aucun test ne dépend donc d'une ressource livrée que l'auteur peut supprimer.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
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


## Les noms des classes qu'un écran verrait, dans l'ordre (c'est ce qu'on lit pour vérifier).
func _noms_des_classes() -> PackedStringArray:
	var noms := PackedStringArray()
	for def_classe in DefinitionsPersonnage.get_classes_du_systeme():
		# Le nom d'une définition est une clé sémantique : on lit le texte affiché par le même chemin que le jeu.
		noms.append(Traduction.texte(def_classe.nom))
	return noms


const DOSSIER_ESSAI: String = "user://classes_essai"


## Écrit une copie d'une définition de classe livrée dans le dossier d'essai : le test ne dépend
## d'aucune valeur du code, seulement des ressources du projet.
func _ecrire_classe(id_classe: GameConstants.Classes, nom_fichier: String) -> bool:
	var source: DefinitionClasse = null
	for chemin in GameConstants.fichiers_de(DefinitionsPersonnage.DOSSIER_CLASSES):
		var charge := load(chemin)
		if charge is DefinitionClasse and charge.id == id_classe:
			source = charge
			break
	if source == null:
		return false
	var def_classe: DefinitionClasse = source.duplicate(true)
	return ResourceSaver.save(def_classe, "%s/%s.tres" % [DOSSIER_ESSAI, nom_fichier]) == OK


func _nettoyer_dossier(dossier: String) -> void:
	if not DirAccess.dir_exists_absolute(dossier):
		return
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute("%s/%s" % [dossier, fichier])
	DirAccess.remove_absolute(dossier)


func _sans_configuration() -> void:
	ConfigurationPartie.active = null
	var defaut := ConfigurationPartie.defaut()
	DefinitionsPersonnage.definir_dossiers_du_jeu(defaut.dossier_classes, defaut.dossier_races)


## Range la partie telle qu'on l'a trouvée : la CONFIGURATION DU PROJET (celle que le jeu charge au
## démarrage — voir Tests/socle_du_projet.gd), le système d'avant, et les définitions relues.
##
## ⚠️⚠️ CE N'ÉTAIT PAS LE CAS AVANT LE 24 déc. 2026, ET C'ÉTAIT UNE FUITE : ce fichier rendait
## `active = null` et des dossiers VIDES. Or la suite entière tourne dans UN SEUL processus, fichier par
## fichier : tout ce qui venait après héritait d'une partie sans configuration — catalogue retombé sur
## les classes du moteur, races disparues, rosters d'un autre système. Les essais voisins portent
## maintenant la cicatrice de ce qu'ils mesuraient (voir socle_du_projet.gd).
func _restituer(systeme: GameConstants.SystemeRegles) -> void:
	SocleDuProjet.rendre()
	GameState.systeme_de_regles = systeme
	DefinitionsPersonnage.recharger()
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LE DÉFAUT N'INTERDIT RIEN
## ==============================================================================

func test_le_defaut() -> void:
	_debut("Sans configuration, le jeu reste celui d'aujourd'hui")

	# ⚠️ LE SUJET DE L'ESSAI SE POSE PAR L'ESSAI (24 déc. 2026) : c'est le cas « aucune configuration »
	# qu'on éprouve ici, pas celui que la suite laisse derrière elle — il faut donc l'ÉTABLIR, sinon
	# l'essai dépendait de ce qu'un fichier précédent avait laissé (il passait par accident).
	_sans_configuration()

	var defaut := ConfigurationPartie.defaut()
	_egal(
		ConfigurationPartie.get_active().nom_du_jeu, defaut.nom_du_jeu,
		"Sans configuration active, c'est le défaut qui répond"
	)
	_verifier(defaut.est_le_defaut(), "Le défaut lit les dossiers de définitions du projet")
	_verifier(
		defaut.dossier_classes == DefinitionsPersonnage.DOSSIER_CLASSES
		and defaut.dossier_races == DefinitionsPersonnage.DOSSIER_RACES,
		"…les dossiers du projet, sans repli fabriqué par le code"
	)
	_verifier(
		DefinitionsPersonnage.dossier_du_jeu_classes == DefinitionsPersonnage.DOSSIER_CLASSES
		and DefinitionsPersonnage.dossier_du_jeu_races == DefinitionsPersonnage.DOSSIER_RACES,
		"…et le moteur lit ces dossiers pour toute la partie"
	)
	_egal(
		defaut.get_roster(), str(GameState.ROSTERS_PAR_SYSTEME.get(GameState.systeme_de_regles, "")),
		"Sans roster nommé, c'est celui du SYSTÈME DE LA PARTIE"
	)

	# ⭐ LA CRÉATION DES PERSONNAGES est une règle de partie, elle aussi : sa méthode vient du
	# SYSTÈME, et son jet de la MÉTHODE — c'est elle qui le lit (des points ou une formule).
	_egal(
		defaut.methode_caracteristiques,
		GameConstants.get_methode_caracteristiques_par_defaut(defaut.systeme_de_regles),
		"La méthode de création vient du système"
	)
	_egal(
		defaut.jet_caracteristiques,
		GameConstants.get_jet_caracteristiques_par_defaut(defaut.methode_caracteristiques),
		"…et le jet de la méthode, qui est seule à savoir le lire"
	)
	_verifier(
		not defaut.jet_caracteristiques.is_empty(),
		"Un jeu qui répartit des points annonce son jet : « %s »" % defaut.jet_caracteristiques
	)

	_fin("Sans configuration, le jeu reste celui d'aujourd'hui")


## ==============================================================================
## 2. LE DOSSIER FAIT LE CATALOGUE
## ==============================================================================

func test_le_dossier_fait_le_catalogue() -> void:
	_debut("Un dossier nommé ne propose QUE ce qu'il contient, un dossier vide n'enlève rien")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_sans_configuration()

	var toutes := DefinitionsPersonnage.get_classes_du_systeme().size()
	_verifier(toutes > 3, "Le catalogue du système est large au départ (%d)" % toutes)

	# Le dossier d'essai : deux classes du d20 et une du d100 (qui ne doit PAS entrer dans un jeu
	# en d20, même si elle est dans le dossier).
	_nettoyer_dossier(DOSSIER_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	_verifier(_ecrire_classe(GameConstants.Classes.GUERRIER, "guerrier"), "Une classe s'écrit")
	_verifier(_ecrire_classe(GameConstants.Classes.MAGE, "mage"), "…et une autre")
	_verifier(_ecrire_classe(GameConstants.Classes.CHAZ, "chaz"), "…et une du d100")

	DefinitionsPersonnage.definir_dossiers_du_jeu(DOSSIER_ESSAI, "")

	var proposees := DefinitionsPersonnage.get_classes_du_systeme()
	var noms := _noms_des_classes()
	_egal(proposees.size(), 2, "Le dossier fait le catalogue : deux classes, pas une de plus")
	var nom_guerrier := GameConstants.get_nom_classe(GameConstants.Classes.GUERRIER)
	var nom_mage := GameConstants.get_nom_classe(GameConstants.Classes.MAGE)
	for attendu in [nom_guerrier, nom_mage]:
		_verifier(noms.has(attendu), "…dont %s" % attendu)
	_verifier(
		not noms.has(GameConstants.get_nom_classe(GameConstants.Classes.VOLEUR)),
		"Une classe absente du dossier n'est plus proposée"
	)
	_verifier(
		noms.has(nom_guerrier) and not noms.has(GameConstants.get_nom_classe(GameConstants.Classes.CHAZ)),
		"Et une classe du d100 ne rentre pas dans un jeu en d20, même présente dans le dossier"
	)
	_egal(CreationPersonnage.get_classes_jouables().size(), 2, "L'écran de création suit la même porte")

	# ⚠️ SANS REPLI DU CODE : une classe absente du dossier n'a plus aucune définition.
	_verifier(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.VOLEUR) == null,
		"Une classe absente du dossier n'a aucune définition (plus de repli du code)"
	)

	# Un dossier qui n'existe pas ne propose rien — mais ne propose pas TOUT non plus.
	DefinitionsPersonnage.definir_dossiers_du_jeu("user://dossier_qui_n_existe_pas", "")
	_egal(
		DefinitionsPersonnage.get_classes_du_systeme().size(), 0,
		"Un dossier introuvable ne propose rien"
	)

	_sans_configuration()
	_egal(
		DefinitionsPersonnage.get_classes_du_systeme().size(), toutes,
		"Sans dossier, le catalogue est de nouveau complet"
	)

	_nettoyer_dossier(DOSSIER_ESSAI)
	GameState.systeme_de_regles = systeme_avant
	_fin("Un dossier nommé ne propose QUE ce qu'il contient, un dossier vide n'enlève rien")


## ==============================================================================
## 3. LE ROSTER DE DÉPART
## ==============================================================================

func test_le_roster_de_depart() -> void:
	_debut("Le roster de départ est celui qu'on nomme, sinon celui du système")
	var systeme_avant := GameState.systeme_de_regles

	# On isole la partie : ce test CHARGE de vrais personnages dans la guilde.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.reinitialiser_partie()

	var config := ConfigurationPartie.defaut()
	config.roster_de_depart = "Roster_d100"
	ConfigurationPartie.active = config
	_egal(config.get_roster(), "Roster_d100", "Un nom seul reste relatif à Resources/Characters")

	var charges := GameState.charger_guilde_initiale()
	var attendus := FileUtils.get_files_in_dir(
		"%s/Roster_d100" % GameState.DOSSIER_CHARACTERS, ["tres"]
	).size()
	_verifier(charges > 0, "Le roster se charge vraiment (%d personnages)" % charges)
	_egal(
		charges, mini(attendus, GameConstants.MAX_CHARACTERS),
		"…tout le dossier, borné par le maximum de la guilde"
	)
	_egal(
		GameState.guilde_personnages.size(), charges,
		"Et la guilde porte exactement ce qui a été chargé"
	)
	var d20 := FileUtils.get_files_in_dir(
		"%s/Roster_d20" % GameState.DOSSIER_CHARACTERS, ["tres"]
	).size()
	_verifier(
		charges != d20 or attendus == d20,
		"C'est bien l'autre roster que le système : %d chargés, %d dans celui du d20" % [charges, d20]
	)

	# Un CHEMIN complet est pris tel quel : un jeu range son roster où il veut.
	GameState.reinitialiser_partie()
	config.roster_de_depart = "%s/Roster_d100" % GameState.DOSSIER_CHARACTERS
	_egal(
		GameState.charger_guilde_initiale(config.roster_de_depart), charges,
		"Un chemin complet charge le même dossier"
	)

	# Et un roster qui n'existe pas ne casse rien : il ne charge simplement personne.
	GameState.reinitialiser_partie()
	config.roster_de_depart = "Roster_qui_n_existe_pas"
	_egal(GameState.charger_guilde_initiale(), 0, "Un roster introuvable ne charge personne")
	_egal(GameState.guilde_personnages.size(), 0, "…et laisse la guilde vide")

	_restituer(systeme_avant)
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	_fin("Le roster de départ est celui qu'on nomme, sinon celui du système")


## ==============================================================================
## 4. APPLIQUER LA CONFIGURATION
## ==============================================================================

func test_appliquer() -> void:
	_debut("appliquer() pose système, mode de montée et dossiers, et ne touche à la guilde que si on le demande")
	var systeme_avant := GameState.systeme_de_regles
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.reinitialiser_partie()
	_sans_configuration()

	_nettoyer_dossier(DOSSIER_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	_ecrire_classe(GameConstants.Classes.GUERRIER, "guerrier")
	_ecrire_classe(GameConstants.Classes.MAGE, "mage")

	var config := ConfigurationPartie.new()
	config.nom_du_jeu = "Essai"
	config.systeme_de_regles = GameConstants.SystemeRegles.D100
	config.mode_montee = GameConstants.ModeMontee.ENTRAINEMENT
	config.dossier_classes = DOSSIER_ESSAI
	var journal := config.appliquer(false)

	_egal(
		GameState.systeme_de_regles, GameConstants.SystemeRegles.D100,
		"Le système de la PARTIE devient celui de la configuration"
	)
	_egal(
		ConfigurationPartie.get_active().mode_montee, GameConstants.ModeMontee.ENTRAINEMENT,
		"…et le mode de montée aussi (et c'est la configuration QUI EST active)"
	)
	_verifier(
		GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100,
		"Le moteur lit bien le système qu'on vient de poser"
	)
	_egal(
		DefinitionsPersonnage.dossier_du_jeu_classes, DOSSIER_ESSAI,
		"Le dossier du jeu est retenu par le moteur"
	)
	_egal(GameState.guilde_personnages.size(), 0, "Avec avec_le_roster = false, la guilde n'est pas touchée")
	_verifier(journal.size() >= 3, "Le journal dit ce qui a été appliqué : %s" % ", ".join(journal))
	var dit := false
	for ligne in journal:
		if ligne.contains(DOSSIER_ESSAI):
			dit = true
	_verifier(dit, "Le journal nomme le dossier lu : %s" % ", ".join(journal))

	# Le dossier est bien devenu le catalogue (en d100, « Guerrier » et « Mage » n'existent pas :
	# le catalogue est donc VIDE — c'est justement ce que le journal doit montrer).
	_verifier(
		journal.any(func(l: String) -> bool: return l.contains("0 proposées")),
		"Le journal annonce le compte réellement proposé : %s" % ", ".join(journal)
	)

	# Et en d20, le même dossier propose bien ses deux classes.
	config.systeme_de_regles = GameConstants.SystemeRegles.D20
	config.appliquer(false)
	_egal(
		DefinitionsPersonnage.get_classes_du_systeme().size(), 2,
		"Le même dossier propose ses deux classes en d20"
	)

	_nettoyer_dossier(DOSSIER_ESSAI)
	_restituer(systeme_avant)
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	_fin("appliquer() pose système, mode de montée et dossiers, et ne touche à la guilde que si on le demande")


## ==============================================================================
## 5. LES CONFIGURATIONS D'UN DOSSIER
## ==============================================================================

func test_le_dossier_de_configurations() -> void:
	_debut("Un dossier de configurations se lit, et un chemin faux ne casse rien")
	var systeme_avant := GameState.systeme_de_regles

	# Le dossier est créé par le test : il ne dépend d'aucune ressource livrée avec le jeu.
	var dossier := "user://configurations_test"
	DirAccess.make_dir_recursive_absolute(dossier)
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute("%s/%s" % [dossier, fichier])

	var zeta := ConfigurationPartie.new()
	zeta.nom_du_jeu = "Zeta"
	zeta.dossier_classes = "res://Resources/Classes/mon_jeu"
	var alpha := ConfigurationPartie.new()
	alpha.nom_du_jeu = "Alpha"
	_egal(ResourceSaver.save(zeta, "%s/zeta.tres" % dossier), OK, "Une configuration s'écrit")
	_egal(ResourceSaver.save(alpha, "%s/alpha.tres" % dossier), OK, "…et une autre aussi")

	var trouvees := ConfigurationPartie.charger_du_dossier(dossier)
	_egal(trouvees.size(), 2, "Les deux configurations du dossier se lisent")
	_egal(trouvees[0].nom_du_jeu, "Alpha", "…et elles arrivent triées par nom de jeu")
	_egal(
		trouvees[1].dossier_classes, "res://Resources/Classes/mon_jeu",
		"Le chemin du dossier traverse l'aller-retour par le fichier"
	)

	_verifier(ConfigurationPartie.charger("%s/zeta.tres" % dossier) != null, "charger() lit un fichier")
	_egal(ConfigurationPartie.get_active().nom_du_jeu, "Zeta", "…et le rend ACTIF")
	_egal(
		ConfigurationPartie.charger("%s/absent.tres" % dossier), null,
		"Un chemin qui n'existe pas rend null"
	)
	_egal(
		ConfigurationPartie.charger("res://Engine/jeu/configuration_partie.gd"), null,
		"Un fichier qui n'est pas une configuration est refusé"
	)
	_verifier(ConfigurationPartie.get_active() != null, "Il reste toujours une configuration active")

	# Nettoyage : le test ne laisse rien derrière lui.
	for fichier in DirAccess.get_files_at(dossier):
		DirAccess.remove_absolute("%s/%s" % [dossier, fichier])
	DirAccess.remove_absolute(dossier)

	_restituer(systeme_avant)
	_fin("Un dossier de configurations se lit, et un chemin faux ne casse rien")


## ==============================================================================
## 6. LES ROSTERS QU'ON PEUT CHOISIR
## ==============================================================================

func test_les_rosters_disponibles() -> void:
	_debut("lister_rosters() donne des chemins complets, tels qu'on les écrit dans une configuration")

	var rosters := ConfigurationPartie.lister_rosters()
	_verifier(rosters.size() > 0, "Il y a des dossiers de personnages")
	for chemin in rosters:
		_verifier(
			chemin.begins_with("res://"),
			"Chaque roster est un chemin complet, utilisable tel quel : %s" % chemin
		)
		_verifier(
			DirAccess.dir_exists_absolute(chemin), "…et il existe vraiment : %s" % chemin
		)
	_verifier(
		rosters.has("%s/Roster_d100" % GameState.DOSSIER_CHARACTERS),
		"Le roster du d100 est dans la liste : %s" % str(rosters)
	)

	_fin("lister_rosters() donne des chemins complets, tels qu'on les écrit dans une configuration")


## ==============================================================================
## 7. UN PERSONNAGE DE ROSTER ARRIVE NEUF
## ==============================================================================

const DOSSIER_ROSTER_ESSAI: String = "user://roster_essai"


## Prête une classe au catalogue le temps d'un test — une COPIE de la vraie, à qui l'on ne change que
## deux RÈGLES DE CLASSE : `pv_bonus_constitution` (elle donne au héros une part de Constitution à
## ajouter À LA LECTURE, voir FicheEntite.get_pv_de_constitution) et `memorisation_requise` (elle exige
## qu'il prépare ses sorts, voir ListeDePreparation). L'ancienne est RENDUE pour être remise en place.
## ⚠️ Le test ne dépend donc de rien de ce que l'auteur règle : son héros a ces deux règles, quelle que
## soit sa classe.
func _preter_une_classe_d_essai(id: GameConstants.Classes) -> DefinitionClasse:
	var ancienne := DefinitionsPersonnage.get_classe(id)
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.pv_bonus_constitution = true
	fabriquee.memorisation_requise = true
	DefinitionsPersonnage._classes[id] = fabriquee
	return ancienne


func _rendre_la_classe(id: GameConstants.Classes, ancienne: DefinitionClasse) -> void:
	if ancienne != null:
		DefinitionsPersonnage._classes[id] = ancienne


## Un héros monté par les MÊMES appels que la création du jeu.
func _heros_d_essai(id_classe: GameConstants.Classes) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Héros d'essai"
	perso.classe = id_classe
	perso.race = GameConstants.Races.HUMAIN
	perso.force = 10
	perso.dexterite = 10
	perso.constitution = 16
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	return perso


## ⭐⭐ LE SIGNE QUI POUSSE LES PV, TROUVÉ EN LE MESURANT (7 janv. 2027) : on l'ajoute au personnage et on regarde
## si son MAXIMUM grandit. Aucun nom, aucun identifiant, aucune valeur du catalogue n'est recopiée ici — l'essai
## éprouve le MÉCANISME (« un don fait grandir les PV, et la montée de niveau doit le suivre ») et il suit ce que
## l'auteur met dans son dossier. Rend null quand aucun signe ne touche aux PV : la face se contente alors de la
## montée ordinaire, au lieu de tomber pour une donnée qui n'existe pas.
func _le_signe_qui_pousse_les_pv(perso: FicheEntite) -> FicheCapacite:
	var avant := perso.get_pv_max_totale()
	for signe in SignesDeChance.get_les_signes():
		perso.dons.append(signe)
		var apres := perso.get_pv_max_totale()
		perso.dons.erase(signe)
		if apres > avant:
			return signe
	return null


func test_un_personnage_de_roster_arrive_neuf() -> void:
	_debut("Un personnage chargé d'un roster arrive avec TOUS ses PV, et la montée les lui reporte")
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.reinitialiser_partie()
	var ancienne := _preter_une_classe_d_essai(GameConstants.Classes.GUERRIER)
	var modele := _heros_d_essai(GameConstants.Classes.GUERRIER)
	_verifier(
		modele.get_modificateur("constitution") > 0,
		"Le héros d'essai a une Constitution qui compte (%d)" % modele.get_modificateur("constitution")
	)

	# ⭐⭐ LE TEST FABRIQUE SON PROPRE ROSTER, dans user:// : un .tres écrit tel qu'un outil d'import en
	# laisse un — ses « actuels » valent ce que le CHAMP porte, et ce qui s'ajoute à la LECTURE (la part
	# de Constitution, le bonus de PV de la race) n'y est pas.
	_nettoyer_dossier(DOSSIER_ROSTER_ESSAI)
	DirAccess.make_dir_recursive_absolute(DOSSIER_ROSTER_ESSAI)
	modele.pv_actuels = modele.pv_max
	# ⚠️ ET LA RÈGLE DE PRÉPARATION DE LA CLASSE N'EST PAS DANS LE FICHIER : c'est un instantané d'import,
	# et l'écrire ici à `false` est exactement ce que porte le roster de l'auteur (mesuré : ses Cleric1 et
	# Mage1 l'avaient à `false` alors que leurs classes l'exigent).
	modele.memorisation_requise = false
	_egal(
		ResourceSaver.save(modele, "%s/hero.tres" % DOSSIER_ROSTER_ESSAI), OK,
		"Le roster d'essai s'écrit"
	)
	# Ce que le fichier NE PEUT PAS porter : le héros vaut mieux que son propre champ.
	_verifier(
		modele.pv_max < modele.get_pv_max_totale(),
		"Le .tres ne porte que la base (%d) quand le total vaut %d : c'est ce qui manquait en jeu" % [
			modele.pv_max, modele.get_pv_max_totale(),
		]
	)

	_egal(
		GameState.charger_guilde_initiale(DOSSIER_ROSTER_ESSAI), 1,
		"Un roster monté par le test se charge"
	)
	var arrive: FicheEntite = GameState.guilde_personnages[0]
	_egal(
		arrive.pv_actuels, arrive.get_pv_max_totale(),
		"Le héros ARRIVE PLEIN : il ne perd pas la part que le .tres ne portait pas"
	)
	_verifier(
		arrive.memorisation_requise,
		"…et il SUIT SA CLASSE : elle exige la préparation des sorts, il la reçoit en arrivant"
	)

	# ⭐⭐⭐ ET L'ESSAI MONT LE SIGNE QUI POUSSE LES PV (7 janv. 2027), AU LIEU DE L'ATTENDRE DU HASARD : la
	# création comme l'arrivée d'un roster TIRENT un signe au sort, et sans cette ligne la montée ci-dessous
	# n'éprouvait le cas qu'une fois sur six — verte par chance les autres fois (mesuré : c'est exactement ainsi
	# qu'elle est tombée en pleine suite, sur « +10 sur le maximum, +8 sur les actuels »).
	# ⚠️⚠️ LE SIGNE EST TROUVÉ PAR SA PROPRIÉTÉ (celui qui fait GRANDIR le maximum de PV), jamais par son nom ni
	# par son fichier : l'auteur peut renommer, remplacer ou retirer ses signes sans faire tomber cette face, et le
	# jour où un autre don donne des PV par niveau, c'est lui qui sera éprouvé.
	var signe_pv := _le_signe_qui_pousse_les_pv(arrive)
	if signe_pv != null:
		arrive.dons.clear()
		arrive.dons.append(signe_pv)
		arrive.pv_actuels = arrive.get_pv_max_totale()

	# ⭐ ET LA MONTÉE DE NIVEAU REPORTE DANS LES PV ACTUELS TOUT CE QUE LE MAXIMUM GAGNE (demande de
	# l'auteur, 9 déc. 2026 : « ce qui est gagné (dé de vie + 1 niveau de modificateur de constitution)
	# doit se refléter dans les pv actuels pas seulement sur le max »).
	var total_avant := arrive.get_pv_max_totale()
	var actuels_avant := arrive.pv_actuels
	arrive.augmenter_niveau()
	var gain_total := arrive.get_pv_max_totale() - total_avant
	var gain_actuels := arrive.pv_actuels - actuels_avant
	_verifier(gain_total > 0, "Le niveau 2 monte bien le maximum (+%d)" % gain_total)
	_verifier(
		gain_actuels >= gain_total,
		"…et les PV ACTUELS gagnent autant que lui (+%d sur le maximum, +%d sur les actuels)" % [
			gain_total, gain_actuels,
		]
	)

	_nettoyer_dossier(DOSSIER_ROSTER_ESSAI)
	_rendre_la_classe(GameConstants.Classes.GUERRIER, ancienne)
	_restituer(systeme_avant)
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	_fin("Un personnage chargé d'un roster arrive avec TOUS ses PV, et la montée les lui reporte")
