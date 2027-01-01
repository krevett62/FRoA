extends Node

## L'HORLOGE DU JEU : le jour et l'heure, ce qu'ils font avancer (les capacités
## journalières, le danger des routes la nuit) et ce que les écrans en affichent.
##
## L'horloge elle-même est une donnée pure (TempsJeu) : toute la logique est dans les
## fonctions, aucun écran ne calcule d'heure.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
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


func _proche(valeur: float, attendu: float, tolerance: float, message: String) -> void:
	if absf(valeur - attendu) > tolerance:
		echecs.append("%s (attendu : ~%.3f, obtenu : %.3f)" % [message, attendu, valeur])


## Un GameState neutre : ces tests sauvegardent, ils ne doivent pas écraser une vraie partie
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test temps"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LE TEMPS PASSE (arithmétique de l'horloge)
## ==============================================================================

func test_ecoulement_du_temps() -> void:
	_debut("L'horloge avance et franchit les aubes")

	var temps := TempsJeu.new()
	_egal(temps.jour, 1, "On part le premier jour")
	_egal(temps.heure, 8.0, "…à 8 h du matin")
	_egal(temps.get_texte(), "Jour 1 — 8 h (matin)", "Le texte de l'horloge")

	# Quelques heures dans la journée : aucune aube franchie
	_egal(temps.avancer(2.0), 0, "Deux heures en pleine matinée : aucune aube")
	_egal(temps.heure, 10.0, "…et il est 10 h")
	_egal(temps.jour, 1, "Toujours le premier jour")

	# Un long trajet qui traverse la nuit
	var voyage := TempsJeu.new(1, 14.0)
	_egal(voyage.avancer(16.209), 1, "Un trajet de 16 h depuis 14 h franchit une aube")
	_egal(voyage.jour, 2, "…on est le lendemain")
	_proche(voyage.heure, 6.209, 0.01, "…et il est un peu plus de 6 h")
	_egal(voyage.get_heure_texte(), "6 h 13", "L'heure se lit en clair")
	_egal(voyage.get_periode_texte(), "aube", "…et c'est l'aube")

	# Plusieurs journées d'un coup
	var long := TempsJeu.new(1, 8.0)
	_egal(long.avancer(48.0), 2, "Deux jours pleins franchissent deux aubes")
	_egal(long.jour, 3, "…et on est au troisième jour")
	_egal(long.heure, 8.0, "…à la même heure")

	# On ne remonte pas le temps
	var immobile := TempsJeu.new(2, 5.0)
	_egal(immobile.avancer(0.0), 0, "Zéro heure n'avance à rien")
	_egal(immobile.avancer(-4.0), 0, "Une durée négative non plus")
	_egal(immobile.jour, 2, "…et rien n'a bougé")
	_egal(immobile.heure, 5.0, "…vraiment rien")

	# La nuit : de 21 h à 6 h
	var moment := TempsJeu.new(1, 20.9)
	_verifier(not moment.est_nuit(), "20 h 54 : encore le jour")
	moment.heure = 21.0
	_verifier(moment.est_nuit(), "21 h : la nuit tombe")
	moment.heure = 5.9
	_verifier(moment.est_nuit(), "5 h 54 : encore la nuit")
	moment.heure = 6.0
	_verifier(not moment.est_nuit(), "6 h : le jour se lève")

	# Une nuit de sommeil mène à l'aube suivante, jamais moins de six heures
	var couche_tard := TempsJeu.new(3, 22.0)
	_egal(couche_tard.avancer_jusqu_a(TempsJeu.AUBE, 6.0), 1, "Dormir à 22 h franchit une aube")
	_egal(couche_tard.jour, 4, "…le lendemain")
	_proche(couche_tard.heure, 6.0, 0.001, "…à l'aube")

	# Et le calcul d'un trajet ne touche PAS à l'horloge réelle
	var reelle := TempsJeu.new(2, 23.0)
	var copie := reelle.dupliquer_decale(10.0)
	_egal(copie.jour, 3, "La copie, elle, a avancé")
	_proche(copie.heure, 9.0, 0.001, "…jusqu'à 9 h")
	_egal(reelle.jour, 2, "L'horloge d'origine n'a pas bougé")
	_proche(reelle.heure, 23.0, 0.001, "…toujours à 23 h")

	_fin("L'horloge avance et franchit les aubes")


## ==============================================================================
## 2. L'HORLOGE EST SAUVEGARDÉE
## ==============================================================================

func test_horloge_sauvegardee() -> void:
	_debut("L'horloge survit à la sauvegarde")
	_isoler_sauvegardes()

	GameState.temps = TempsJeu.new(4, 19.5)
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")

	GameState.temps = TempsJeu.new()
	_verifier(GameState.charger_partie(), "La partie se recharge")
	_egal(GameState.temps.jour, 4, "Le jour est restauré")
	_proche(GameState.temps.heure, 19.5, 0.001, "L'heure aussi")

	_rendre_les_sauvegardes()
	_fin("L'horloge survit à la sauvegarde")


## ==============================================================================
## 3. L'AUBE REND LES CAPACITÉS JOURNALIÈRES
## ==============================================================================

func test_aube_et_usages_journaliers() -> void:
	_debut("L'aube rend les capacités par jour, à toute la guilde")
	_isoler_sauvegardes()

	var perso := FicheEntite.new()
	perso.nom = "Testard"
	var priere := FicheCapacite.new()
	priere.nom = "Prière quotidienne"
	priere.cost = GameConstants.AbilityCost.DAILY
	priere.usages_max = 1
	GameState.guilde_personnages.append(perso)

	_verifier(perso.peut_lancer(priere), "La capacité du jour est disponible au lever")
	perso.payer_cout(priere)
	_verifier(not perso.peut_lancer(priere), "Une fois employée, elle ne l'est plus")

	# Marcher quelques heures ne la rend pas
	_egal(GameState.avancer_le_temps(3.0), 0, "Trois heures de marche ne franchissent aucune aube")
	_verifier(not perso.peut_lancer(priere), "La capacité reste employée")

	# Une nuit de repos, si
	_egal(GameState.dormir_une_nuit(), 1, "La nuit franchit une aube")
	_verifier(perso.peut_lancer(priere), "À l'aube, la capacité du jour revient")
	_proche(GameState.temps.heure, TempsJeu.AUBE, 0.001, "…et il est bien l'aube")

	# Une aube atteinte en marchant fait la même chose (un long trajet de nuit)
	perso.payer_cout(priere)
	_verifier(not perso.peut_lancer(priere), "Encore employée")
	GameState.temps = TempsJeu.new(1, 20.0)
	_egal(GameState.avancer_le_temps(12.0), 1, "Douze heures depuis 20 h franchissent l'aube")
	_verifier(perso.peut_lancer(priere), "L'aube en chemin la rend aussi")

	_rendre_les_sauvegardes()
	_fin("L'aube rend les capacités par jour, à toute la guilde")


## ==============================================================================
## 4. LA NUIT EST PLUS DANGEREUSE SUR LA ROUTE
## ==============================================================================

func test_nuit_sur_la_route() -> void:
	_debut("La nuit a sa propre cadence et sa propre chance")
	_isoler_sauvegardes()

	# ⭐⭐⭐ 8 jan. 2027 : PLUS DE MULTIPLICATEUR DE NUIT. La chance de nuit est ABSOLUE
	# (`chance_evenement_par_heure_nuit`, défaut 30 %) et la CADENCE de la nuit est réglable à part
	# (`heures_entre_evenements_nuit`) : ici la nuit tire deux fois plus souvent que le jour, à 100 % absolus.
	var region: FicheRegion = DefinitionsRegions.get_region_par_defaut().duplicate()
	region.chance_evenement_par_heure = 50
	region.chance_evenement_par_heure_nuit = 100
	var cadence_jour := region.get_heures_par_creneau(false)
	region.heures_entre_evenements_nuit = cadence_jour / 2.0
	var cadence_nuit := region.get_heures_par_creneau(true)
	_egal(cadence_nuit, region.heures_entre_evenements_nuit, "La cadence de nuit est lue sur la région")
	seed(7)

	# ⚠️⚠️ UN JET PAR CRÉNEAU, PLUS UN PAR HEURE. Le nombre de jets se DÉDUIT de la cadence lue sur la
	# région — jamais écrit.
	var creneaux := maxi(1, int(round(8.0 / cadence_jour)))
	var creneaux_de_nuit := maxi(1, int(round(8.0 / cadence_nuit)))

	# Huit heures de jour (8 h → 16 h), à 50 % : au plus un événement par créneau
	var jour := Voyage.tirer_evenements(8.0, region, TempsJeu.new(1, 8.0)).size()
	_verifier(
		jour <= creneaux,
		"En plein jour, au plus un événement par créneau (%d sur %d)" % [jour, creneaux]
	)

	# Huit heures de nuit (22 h → 6 h, entièrement dans la nuit), à 100 % absolus : tous les créneaux
	seed(7)
	_egal(
		Voyage.tirer_evenements(8.0, region, TempsJeu.new(1, 22.0)).size(), creneaux_de_nuit,
		"En pleine nuit (100 %), chaque créneau de nuit amène quelque chose"
	)

	# ⭐ LA CHANCE DE NUIT EST ABSOLUE : à 0 %, la nuit ne tire PLUS rien même si le jour est à 50 % (un
	# multiplicateur hérité du jour enverrait des jets). On remet ensuite 100 pour la suite.
	region.chance_evenement_par_heure_nuit = 0
	seed(7)
	_egal(
		Voyage.tirer_evenements(cadence_nuit, region, TempsJeu.new(1, 23.0)).size(), 0,
		"Chance de nuit à 0 : la nuit ne tire pas, quoi que vaille la chance du jour"
	)
	region.chance_evenement_par_heure_nuit = 100

	# Sans horloge, c'est la règle du JOUR (même cadence, même chance) : rien n'est cassé pour autant
	seed(7)
	_egal(Voyage.tirer_evenements(8.0, region).size(), jour, "Sans horloge, la cadence et la chance du jour s'appliquent")

	# Le cas intéressant : un trajet qui commence avant la nuit et la traverse
	var crepuscule := TempsJeu.new(1, 20.5)
	seed(7)
	var melange := Voyage.tirer_evenements(3.0, region, crepuscule).size()
	# Une borne haute déduite des cadences : au plus un jet par créneau, même avec la cadence la plus courte.
	var creneaux_du_crepuscule := int(ceil(3.0 / minf(cadence_jour, cadence_nuit)))
	_verifier(
		melange <= creneaux_du_crepuscule,
		"20 h 30 → 23 h 30 : au plus un événement par créneau (%d sur %d)" % [melange, creneaux_du_crepuscule]
	)
	_proche(Voyage.get_heures_de_nuit(3.0, crepuscule), 2.0, 0.01, "…et le journal sait combien de temps on a marché de nuit")

	_rendre_les_sauvegardes()
	_fin("La nuit a sa propre cadence et sa propre chance")


## ==============================================================================
## 6. LES PAS DANS LE DONJON ET LE CAMP (SUR LA ROUTE COMME SOUS TERRE)
## ==============================================================================

func test_pas_et_camp() -> void:
	_debut("Marcher coûte du temps, et le camp suit la nuit")
	_isoler_sauvegardes()

	# Un pas de donjon coûte des minutes : la règle vit dans GameConstants.MINUTES_PAR_PAS et l'étage peut
	# en décider autrement (`DonjonEtage.minutes_par_pas` la reprend comme défaut).
	# ⚠️⚠️ L'ESSAI LISAIT « 2.0 » EN DUR (24 déc. 2026), et il est tombé le jour où le pas est passé à une
	# minute. Il interroge maintenant la RÈGLE, et le nombre de pas se DÉDUIT d'elle.
	var etage := DonjonEtage.new()
	_egal(etage.minutes_par_pas, GameConstants.MINUTES_PAR_PAS, "Un pas de donjon suit le réglage du jeu")

	GameState.temps = TempsJeu.new(1, 8.0)
	_egal(GameState.avancer_de_minutes(etage.minutes_par_pas), 0, "Un pas ne franchit pas l'aube à lui seul")
	_proche(
		GameState.temps.heure, 8.0 + GameConstants.MINUTES_PAR_PAS / 60.0, 0.01,
		"…mais il coûte bien son temps"
	)
	var pas_dans_une_heure := int(round(60.0 / GameConstants.MINUTES_PAR_PAS))
	_egal(
		GameState.avancer_de_minutes(GameConstants.MINUTES_PAR_PAS * float(pas_dans_une_heure - 1)), 0,
		"Une heure de pas en tout : toujours pas d'aube"
	)
	_proche(GameState.temps.heure, 9.0, 0.02, "…mais une heure entière passée sous terre")

	# Le groupe a exploré toute la journée : le camp devient plus risqué le soir venu
	GameState.temps = TempsJeu.new(1, 22.0)
	# ⭐⭐⭐ Le risque du CAMP la nuit ne vient plus de la région (son ancien `multiplicateur_nuit`, qui servait
	# aussi aux événements de route, a disparu le 8 jan. 2027) : il vit dans `Repos` et l'essai le LIT.
	_proche(GameState.get_facteur_risque_nuit(), Repos.FACTEUR_RISQUE_NUIT, 0.001,
		"La nuit multiplie le risque du camp par le facteur de Repos")
	GameState.temps = TempsJeu.new(1, 12.0)
	_proche(GameState.get_facteur_risque_nuit(), 1.0, 0.001, "En plein jour, aucun supplément")

	# C'est la règle que lit le menu de camp — le même pour le donjon et la route
	var camp := (load("res://Scenes/Dungeon/menu_camp.tscn") as PackedScene).instantiate()
	add_child(camp)
	GameState.temps = TempsJeu.new(1, 12.0)
	_egal(camp.call("get_chance_rencontre"), Repos.CHANCE_RENCONTRE_CAMP, "De jour, la chance du camp est celle de Repos")
	GameState.temps = TempsJeu.new(1, 23.0)
	var chance_de_nuit := mini(100, int(round(float(Repos.CHANCE_RENCONTRE_CAMP) * Repos.FACTEUR_RISQUE_NUIT)))
	_egal(camp.call("get_chance_rencontre"), chance_de_nuit,
		"De nuit, elle est multipliée par le facteur de Repos")
	remove_child(camp)
	camp.free()

	# La carte du monde embarque LE MÊME menu : mêmes règles, autre contexte
	GameState.region = DefinitionsRegions.get_region_par_defaut()
	_verifier(GameState.region.get_table_de_rencontre() != null, "Le monde sait quelle table l'attend sur la route")

	var equipe := GameState.creer_equipe("Les Campeurs")
	var membre := FicheEntite.new()
	membre.nom = "Campeur"
	membre.pv_max = 10
	membre.pv_actuels = 10
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)

	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var menu: MenuCamp = carte.find_child("MenuCamp", true, false)
	_verifier(menu != null, "La carte embarque un menu de camp")
	_verifier(menu != null and not menu.visible, "…fermé au départ")
	var bouton_camper: Button = carte.find_child("BtnCamper", true, false)
	_verifier(bouton_camper != null, "La carte a un bouton Camper")
	_verifier(bouton_camper != null and not bouton_camper.disabled, "…ouvert quand une équipe est jouée")
	if bouton_camper != null:
		bouton_camper.pressed.emit()
	_verifier(menu != null and menu.visible, "Camper ouvre le menu de camp")
	if menu != null:
		menu.fermer()
		_verifier(not menu.visible, "…et on peut le refermer")

	remove_child(carte)
	carte.free()

	# Et le donjon affiche sa propre horloge, réglée comme le reste du jeu
	GameState.temps = TempsJeu.new(2, 15.0)
	var donjon := (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	var label_donjon: Label = donjon.find_child("LabelTemps", true, false)
	_verifier(label_donjon != null, "Le donjon a une ligne d'horloge")
	_verifier(label_donjon != null and label_donjon.text.contains(GameState.temps.get_texte()), "…à l'heure du jeu : %s" % (label_donjon.text if label_donjon != null else "-"))
	_verifier(
		float(donjon.call("minutes_par_pas_etage")) > 0.0,
		"Un pas de ce donjon coûte des minutes (%s par pas)" % donjon.call("minutes_par_pas_etage")
	)
	remove_child(donjon)
	donjon.free()

	_rendre_les_sauvegardes()
	_fin("Marcher coûte du temps, et le camp suit la nuit")


## ==============================================================================
## 5. CE QUE LES ÉCRANS EN MONTRENT
## ==============================================================================

func test_affichage_du_temps() -> void:
	_debut("Le hub et la carte affichent l'heure")
	_isoler_sauvegardes()
	GameState.temps = TempsJeu.new(3, 14.5)

	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	var label_hub: Label = hub.find_child("LabelTemps", true, false)
	_verifier(label_hub != null, "Le hub a une ligne d'horloge")
	_egal(label_hub.text if label_hub != null else "", GameState.temps.get_texte(), "…et elle dit l'heure")
	_verifier(label_hub != null and label_hub.text.contains("Jour 3"), "…jour compris")
	remove_child(hub)
	hub.free()

	# La carte : le voyage fait avancer l'horloge et le raconte
	GameState.region.chance_evenement_par_heure = 0 # trajet de test tranquille
	var equipe := GameState.creer_equipe("Les Testards")
	var membre := FicheEntite.new()
	membre.nom = "Testard"
	membre.pv_max = 10
	membre.pv_actuels = 10
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)

	# La carte : la marche fait avancer l'horloge d'autant d'heures que SON CHEMIN en coûte (voir
	# Voyage.duree_heures), et le journal raconte la nuit et les aubes éventuellement franchies.
	# ⚠️ La durée n'est pas recopiée : on part au crépuscule passé (22 h, en pleine nuit), et les attentes se
	# déduisent de cette heure de départ et de la durée calculée par le moteur.
	var heure_de_depart := TempsJeu.CREPUSCULE + 1.0
	GameState.temps = TempsJeu.new(3, heure_de_depart)
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var label_carte: Label = carte.find_child("LabelTemps", true, false)
	_verifier(label_carte != null and label_carte.text.contains("Jour 3"), "La carte affiche aussi l'heure : %s" % (label_carte.text if label_carte != null else "-"))

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var duree := Voyage.duree_heures(GameState.region, GameState.site_actuel.case_carte, donjon.case_carte)
	var minutes_avant := GameState.temps.get_minutes_totales()
	var aubes_attendues := TempsJeu.nb_aubes_entre(heure_de_depart, heure_de_depart + duree)
	var heures_de_nuit := Voyage.get_heures_de_nuit(duree, GameState.temps)
	var compte_rendu: Dictionary = carte.call("voyager_vers", donjon)
	_proche(
		GameState.temps.get_minutes_totales(), minutes_avant + duree * 60.0, 0.5,
		"Le voyage fait avancer l'horloge de la durée de son chemin (%.2f h)" % duree
	)
	var journal: Label = carte.find_child("JournalVoyage", true, false)
	_verifier(journal != null and journal.text.contains("arrivez"), "Le journal annonce l'arrivée")
	if aubes_attendues > 0:
		_verifier(journal != null and journal.text.contains("aube"), "…en signalant l'aube franchie en chemin")
	if heures_de_nuit > 0.0:
		_verifier(journal != null and journal.text.contains("nuit"), "…et la marche de nuit (%.2f h)" % heures_de_nuit)
	var lignes: Array = compte_rendu.get("logs", [])
	_verifier(lignes.size() >= 4, "Le récit est complet (%d lignes)" % lignes.size())

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()
	_fin("Le hub et la carte affichent l'heure")

