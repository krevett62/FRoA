extends Node

## Création d'aventurier et entraînement. La logique vit dans CreationPersonnage
## (règles pures) : l'écran du centre d'entraînement ne fait que l'appeler, donc tout
## ce qui compte se teste ici.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ (11 déc. 2026) : la MÉTHODE et la PUISSANCE de création sont
## désormais des réglages du JOUEUR (voir Engine/jeu/options.gd), et ils passent AVANT ce que la
## configuration du jeu annonce. Sans cette ligne, ce fichier échouerait dès que l'auteur a choisi un tirage
## dans son menu — le piège qui a déjà fait tomber quatorze suites avec le mode de sauvegarde.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_creation.cfg"


func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
	# ⭐ LE MODE DE MONTÉE est une règle de PARTIE (ConfigurationPartie.mode_montee) : ce fichier part
	# toujours de REPOS (celui du d20), et les tests qui la changent le disent.
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	Options.chemin = Options.CHEMIN_DEFAUT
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


func _stats(force: int, dext: int, con: int, intel: int, sag: int, chance: int) -> Dictionary:
	return {
		"force": force,
		"dexterite": dext,
		"constitution": con,
		"intelligence": intel,
		"sagesse": sag,
		"chance": chance
	}


## ==============================================================================
## 1. TIRAGE DE LA RÉPARTITION
## ==============================================================================

func test_tirage() -> void:
	_debut("Tirage de la répartition des caractéristiques")

	# ⭐ LA BASE vient du SYSTÈME (8 en d20, 4 en d100 — voir GameConstants.BASES_DE_REPARTITION), et
	# la RÉSERVE DE POINTS de la configuration de la partie.
	# ⚠️ On fige ici un NOMBRE, pour que la comparaison soit exacte : une partie qui écrit une FORMULE
	# (« 1d10e+4 ») fait TIRER sa réserve à chaque appel (voir CreationPersonnage.get_points_de_repartition).
	var config := ConfigurationPartie.get_active()
	var methode_avant := config.methode_caracteristiques
	var jet_avant := config.jet_caracteristiques
	config.methode_caracteristiques = GameConstants.MethodeCaracteristiques.REPARTITION
	config.jet_caracteristiques = "27"
	var base := GameConstants.get_base_de_repartition(GameState.systeme_de_regles)

	var tirage := CreationPersonnage.rouler_repartition()

	_egal(tirage.stats.size(), 6, "Six caractéristiques sont tirées")
	for cle in CreationPersonnage.get_stats_cles():
		_egal(int(tirage.base[cle]), base, "Base de %d pour %s" % [base, cle])
		_egal(int(tirage.stats[cle]), base, "La répartition part de la base")

	_egal(int(tirage.points), 27, "La réserve de points est celle que la partie annonce")
	_verifier(int(tirage.points) > 0, "…et elle en donne au moins un")

	config.methode_caracteristiques = methode_avant
	config.jet_caracteristiques = jet_avant

	_fin("Tirage de la répartition des caractéristiques")


## ==============================================================================
## 2. MODIFICATEURS RACIAUX ET ÉLIGIBILITÉ DES CLASSES
## ==============================================================================

func test_stats_finales_et_eligibilite() -> void:
	_debut("Modificateurs raciaux et éligibilité des classes")

	var stats := _stats(10, 10, 10, 10, 10, 10)
	var finales := CreationPersonnage.get_stats_finales(stats, GameConstants.Races.NAIN)

	_egal(int(finales.constitution), 12, "Le nain gagne 2 en constitution")
	_egal(int(finales.force), 11, "… et 1 en force")
	_egal(int(finales.dexterite), 9, "… et perd 1 en dextérité")
	_verifier(
		CreationPersonnage.get_texte_modificateurs_race(GameConstants.Races.NAIN).contains("Constitution +2"),
		"Les modificateurs s'affichent"
	)

	# Les exigences viennent de la ressource de la classe (`DefinitionClasse.exigences` : le Guerrier demande Force 13, le Mage
	# Intelligence 13). On les LIT dans la définition au lieu de les recopier ici : un seuil
	# recopié fait échouer le test le jour où l'auteur ajuste sa table, au lieu de le protéger.
	var seuil_force := int(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.GUERRIER).exigences.get("force", 0)
	)
	var seuil_int := int(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE).exigences.get("intelligence", 0)
	)
	_verifier(
		CreationPersonnage.est_eligible(GameConstants.Classes.GUERRIER, _stats(seuil_force, 10, 10, 10, 10, 10)),
		"Un personnage à la Force exigée (%d) peut être guerrier" % seuil_force
	)
	_verifier(
		not CreationPersonnage.est_eligible(GameConstants.Classes.GUERRIER, _stats(seuil_force - 1, 10, 10, 10, 10, 10)),
		"…un point en dessous, non"
	)
	_verifier(not CreationPersonnage.est_eligible(GameConstants.Classes.MAGE, finales), "… mais pas mage (intelligence insuffisante)")

	var stats_mage := _stats(10, 10, 10, seuil_int, 10, 10)
	_verifier(
		CreationPersonnage.est_eligible(GameConstants.Classes.MAGE, stats_mage),
		"Intelligence %d suffit pour être mage" % seuil_int
	)
	_verifier(
		CreationPersonnage.get_texte_exigences(GameConstants.Classes.MAGE).contains(str(seuil_int)),
		"Les exigences sont lisibles"
	)
	_verifier(CreationPersonnage.get_manque_classe(GameConstants.Classes.MAGE, finales).contains("Intelligence"), "On sait ce qui manque")

	_fin("Modificateurs raciaux et éligibilité des classes")


## ==============================================================================
## 3. CRÉATION D'UN AVENTURIER
## ==============================================================================

func test_creation_valide() -> void:
	_debut("Création d'un aventurier complet")

	# 13 partout : c'est l'exigence la plus haute des classes du projet (le Mage et le Bishop
	# demandent Intelligence 13 — voir `DefinitionClasse.exigences`).
	var stats := _stats(13, 13, 13, 13, 13, 13)

	var resultat := CreationPersonnage.creer("Bilbo", GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, stats, 0)
	_verifier(resultat.succes, "La création doit réussir (%s)" % resultat.message)

	var perso: FicheEntite = resultat.personnage
	_verifier(perso != null, "Un personnage est bien renvoyé")
	if perso == null:
		_fin("Création d'un aventurier complet")
		return

	_egal(perso.nom, "Bilbo", "Le nom est repris")
	_egal(perso.level, 1, "Le personnage part au niveau 1")
	_egal(perso.classe, GameConstants.Classes.MAGE, "La classe est appliquée")
	_egal(perso.race, GameConstants.Races.HUMAIN, "La race est appliquée")
	_verifier(perso.pv_max > 0, "Des PV de départ sont calculés")
	# ⚠️ LE CHAMP PORTE LA BASE (les dés) : le maximum du héros, lui, s'y ajoute à la lecture —
	# c'est `get_pv_max_totale()` qui le dit (voir FicheEntite.get_pv_de_constitution).
	_egal(perso.pv_actuels, perso.get_pv_max_totale(), "Le personnage commence au maximum de PV")
	var def_mage := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	_verifier(perso.get_slots_max(1) > 0, "Le mage a des emplacements de sorts : sa classe les déclare")
	_egal(perso.get_slots_libres(1), perso.get_slots_max(1), "… remplis au départ")
	_egal(perso.memorisation_requise, def_mage.memorisation_requise, "… et il suit la préparation de sa classe")
	# ⭐ Le sac N'EST PLUS forcément vide : la dotation de la classe y laisse ce qui ne se porte pas
	# (une pièce sans emplacement, une potion — voir CreationPersonnage.donner_l_equipement_de_depart).
	# Tout ce qui y reste vient d'elle, et c'est donc NON VENDABLE : c'est cette marque qui ferme la
	# boucle de l'or infini (créer, revendre, recréer).
	for item in perso.inventaire:
		_egal(item.sellable, false, "Ce qui reste au sac vient de la dotation (« %s »)" % item.nom)
	_egal(perso.degats, "1d3", "Arme naturelle par défaut")
	_verifier(perso.classe_armure >= 10, "Une CA de base est calculée")
	_verifier(perso.get_progression_texte().contains("Mage"), "Le résumé de progression est disponible")
	_verifier(resultat.logs.size() > 0, "La création explique ce qu'elle a appliqué")

	# ⭐ LE CAS DE L'AUTEUR, ET LA RAISON DE TOUT CE CHANTIER : un HALFELIN peut être mage, et il a
	# ce que SA CLASSE déclare — sans qu'aucun réglage de jeu ne s'interpose.
	var bilbo := CreationPersonnage.creer("Bilbo", GameConstants.Classes.MAGE, GameConstants.Races.HALFELIN, stats, 0)
	_verifier(bilbo.succes, "Un halfelin peut être mage (%s)" % bilbo.message)
	if bilbo.succes:
		var halfelin: FicheEntite = bilbo.personnage
		_egal(halfelin.get_slots_max(1), perso.get_slots_max(1), "…avec les mêmes emplacements que tout mage")
		_egal(halfelin.memorisation_requise, perso.memorisation_requise, "…et la même préparation de sorts")

	# Et RECHARGER les définitions — ce que faisait un changement de style de jeu — ne change RIEN :
	# c'est le bug qui a été réparé (le style « LIBRE » vidait les emplacements du mage).
	DefinitionsPersonnage.recharger()
	var apres := CreationPersonnage.creer("Gandalf", GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, stats, 0)
	if apres.succes:
		var perso_apres: FicheEntite = apres.personnage
		_egal(perso_apres.get_slots_max(1), perso.get_slots_max(1), "Un rechargement ne touche pas aux emplacements")
		_egal(perso_apres.memorisation_requise, perso.memorisation_requise, "…ni à la préparation")

	_fin("Création d'un aventurier complet")


func test_creation_refusee() -> void:
	_debut("Création refusée quand les règles ne sont pas respectées")

	# Mêmes caractéristiques que la création valide : la classe ne doit PAS être le motif du refus,
	# sinon c'est son exigence que le test mesurerait au lieu des points restants.
	var stats := _stats(13, 13, 13, 13, 13, 13)

	# ⚠️ La COMBINAISON race/classe n'est plus un motif de refus : aucune restriction n'est imposée
	# de l'extérieur, et les races du projet n'en déclarent aucune. Un halfelin mage doit donc
	# PASSER (voir test_creation_valide) — ce qu'on vérifie ici à l'envers.
	_verifier(
		CreationPersonnage.creer("Bilbo", GameConstants.Classes.MAGE, GameConstants.Races.HALFELIN, stats, 0).succes,
		"Un halfelin mage n'est pas refusé"
	)

	# Points de répartition non dépensés
	var resultat := CreationPersonnage.creer("Bilbo", GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, stats, 3)
	_verifier(not resultat.succes, "Des points non dépensés bloquent la création")
	_verifier(resultat.message.contains("point"), "Le message parle des points restants")

	# Prérequis de caractéristiques non atteints
	var faibles := _stats(9, 9, 9, 9, 9, 9)
	resultat = CreationPersonnage.creer("Bilbo", GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN, faibles, 0)
	_verifier(not resultat.succes, "Un mage sans intelligence suffisante est refusé")
	_verifier(resultat.message.contains("Intelligence"), "Le message dit quoi améliorer (%s)" % resultat.message)

	_fin("Création refusée quand les règles ne sont pas respectées")


## ==============================================================================
## 4. ENTRAÎNEMENT (MONTÉE DE NIVEAU)
## ==============================================================================

func test_entrainement() -> void:
	_debut("Entraînement selon le mode de montée de la partie")

	# --- mode REPOS (celui du d20) : LE CENTRE N'EST PAS LE CHEMIN — l'XP s'amasse, et c'est le repos
	# qui ouvrira la montée, dans la fiche. ---
	var guerrier := FicheEntite.new()
	guerrier.nom = "Ragnar"
	guerrier.classe = GameConstants.Classes.GUERRIER
	guerrier.race = GameConstants.Races.HUMAIN
	guerrier.force = 14
	guerrier.appliquer_definition_classe()

	var au_centre := CreationPersonnage.entrainer(guerrier, 1000)
	_verifier(not au_centre.succes, "En mode REPOS, le centre refuse : ce n'est pas là qu'on monte")
	_verifier(
		au_centre.message.contains("repos"),
		"…et il dit pourquoi, avec le nom du mode (%s)" % au_centre.message
	)
	_egal(guerrier.level, 1, "Le niveau n'a pas bougé")

	guerrier.gagner_xp(guerrier.xp_requis_prochain_niveau())
	# ⚠️ En mode REPOS, l'XP seule attend un repos (voir GameConstants.ModeMontee) : on le donne,
	# et c'est la MONTÉE qui suit — qu'on ne peut pas refaire juste après, faute de palier.
	_egal(guerrier.level, 1, "Le palier atteint attend le repos")
	_verifier(guerrier.a_de_l_xp_en_attente(), "…l'XP est en attente")
	_verifier(not CreationPersonnage.entrainer(guerrier, 1000).succes, "…et le centre refuse toujours")
	guerrier.se_reposer_selon(Repos.get_qualite("ecurie"))
	_verifier(guerrier.peut_monter_maintenant(), "Le repos, lui, ouvre la montée")
	guerrier.augmenter_niveau()
	_egal(guerrier.level, 2, "Elle ne coûte rien une fois le repos donné : l'XP suffisait")
	_verifier(not CreationPersonnage.entrainer(guerrier, 1000).succes, "On ne monte pas deux fois d'un coup")

	# Montée à l'ENTRAÎNEMENT : c'est la PARTIE qui décide (ConfigurationPartie.mode_montee).
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.ENTRAINEMENT
	var nain := FicheEntite.new()
	nain.nom = "Borin"
	nain.classe = GameConstants.Classes.GUERRIER
	nain.race = GameConstants.Races.NAIN
	nain.appliquer_definition_classe()

	# ⭐⭐ L'XP EST NÉCESSAIRE, MÊME AU CENTRE D'ENTRAÎNEMENT — c'est le BUG signalé par l'auteur : le
	# centre ne regardait que l'or, et on montait donc à l'infini dès la création, sans combattre.
	var sans_xp := CreationPersonnage.entrainer(nain, 100000)
	_verifier(not sans_xp.succes, "Sans XP, le centre refuse — même avec tout l'or du monde")
	_verifier(sans_xp.message.contains("XP"), "…et il dit qu'il manque de l'XP (%s)" % sans_xp.message)
	_egal(nain.level, 1, "Le niveau n'a pas bougé")

	nain.gagner_xp(nain.xp_requis_prochain_niveau())
	_verifier(nain.a_de_l_xp_en_attente(), "L'XP est là, en attente")

	# ⚠️ LE COÛT VIENT DE LA CLASSE : une classe sans table d'entraînement fait payer 0 — ici, le
	# Guerrier n'en déclare pas. On mesure les deux cas au lieu de supposer un prix.
	var cout := nain.cout_entrainement()
	if cout > 0:
		var sans_or := CreationPersonnage.entrainer(nain, 0)
		_verifier(not sans_or.succes, "Sans or, pas d'entraînement")
		_verifier(sans_or.message.contains("or"), "Le refus parle d'or (%s)" % sans_or.message)
	else:
		print("  (%s ne déclare aucun coût d'entraînement : la montée est gratuite)" % nain.nom)

	var resultat := CreationPersonnage.entrainer(nain, cout)
	_verifier(resultat.succes, "Avec l'or demandé, l'entraînement réussit (%s)" % resultat.message)
	_egal(nain.level, 2, "Le personnage est monté de niveau")
	_egal(int(resultat.cout), cout, "Le coût à déduire est renvoyé à l'appelant")
	_verifier(resultat.logs.size() > 0, "Le journal reçoit les détails de la montée")

	_fin("Entraînement selon le mode de montée de la partie")
