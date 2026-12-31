extends Node

## LES VOYAGES : l'échelle de la carte, la durée des trajets, les événements de route, et
## l'écran de carte du monde.
##
## Tout est piloté par les données (FicheRegion, EvenementVoyage) : ces tests vérifient donc
## autant les règles de Voyage que la cohérence des ressources du projet.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite). Ce n'est pas un masque : un essai
	# qui veut un autre système le pose APRÈS cette ligne, et les valeurs figées tombent toujours.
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


## Un GameState neutre : voyager sauvegarde, un test ne doit pas écraser une vraie partie
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test voyage"
	GameState.site_actuel = DefinitionsSites.get_site_de_depart()
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## Deux fiches indépendantes (jamais celles du projet : les tests n'écrivent pas dedans)
func _deux_guerriers() -> Array[FicheEntite]:
	var equipe: Array[FicheEntite] = []
	for chemin in [
		"res://Resources/Characters/Roster_d20/fighter1.tres",
		"res://Resources/Characters/Roster_d20/fighter2.tres"
	]:
		var fiche: FicheEntite = (load(chemin) as FicheEntite).duplicate()
		fiche.pv_actuels = fiche.pv_max - 3
		equipe.append(fiche)
	return equipe


func _evenement(id: String) -> EvenementVoyage:
	return EvenementsVoyage.get_par_id(id)


## La fiche (ou la branche de son épreuve intégrée) qui porte une perte d'or : un événement du catalogue
## peut déléguer son issue à `resultat_reussite` / `resultat_echec`, et sa forme change avec la data.
func _evenement_qui_perd_de_l_or(evenement: EvenementVoyage) -> EvenementVoyage:
	var a_visiter: Array[EvenementVoyage] = []
	if evenement != null:
		a_visiter.append(evenement)
	while not a_visiter.is_empty():
		var courant: EvenementVoyage = a_visiter.pop_back()
		if courant == null:
			continue
		if not courant.or_perte.is_empty():
			return courant
		for issue in [courant.resultat_reussite, courant.resultat_echec]:
			if issue != null:
				a_visiter.append(issue)
	return null


## ==============================================================================
## 1. L'ÉCHELLE DE LA CARTE
## ==============================================================================

func test_echelle_et_distances() -> void:
	_debut("La carte a une échelle et les trajets en découlent")

	var region := DefinitionsRegions.get_region_par_defaut()
	_verifier(region != null, "Le projet a un monde")
	if region == null:
		_fin("La carte a une échelle et les trajets en découlent")
		return

	_verifier(region.pixels_par_heure > 0.0, "L'échelle du monde est positive (%.1f px/h)" % region.pixels_par_heure)
	_verifier(region.fond_carte != null, "Le monde a une image de carte")
	_egal(region.get_taille_carte(), Vector2(1280, 720), "La taille de la carte suit l'image")

	var ville := DefinitionsSites.get_site("cendregarde")
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(ville != null and donjon != null, "Les deux lieux du projet existent")
	if ville == null or donjon == null:
		_fin("La carte a une échelle et les trajets en découlent")
		return

	# Les lieux ont une position distincte, sinon la distance ne veut rien dire
	_verifier(ville.position_carte != Vector2.ZERO, "Cendregarde a une position sur la carte : %s" % ville.position_carte)
	_verifier(donjon.position_carte != Vector2.ZERO, "Le donjon a une position sur la carte : %s" % donjon.position_carte)

	var distance := Voyage.distance(ville, donjon)
	_verifier(absf(distance - 972.5) < 1.0, "La distance correspond aux positions (%.1f pixels)" % distance)
	_verifier(Voyage.distance(donjon, ville) == distance, "La distance est la même dans les deux sens")
	_egal(Voyage.distance(ville, ville), 0.0, "Un lieu est à distance nulle de lui-même")
	_egal(Voyage.distance(ville, null), 0.0, "Sans destination, pas de distance")

	# LA règle de l'échelle : la durée EST la distance divisée par l'échelle
	var heures := Voyage.duree_heures(ville, donjon, region)
	_verifier(absf(heures - distance / region.pixels_par_heure) < 0.001, "La durée suit l'échelle du monde")
	_verifier(heures > 16.0 and heures < 16.5, "Le trajet dure un peu plus de 16 heures (%.2f h)" % heures)

	# Diviser l'échelle par deux double le temps de marche
	var monde_lent: FicheRegion = region.duplicate()
	monde_lent.pixels_par_heure = region.pixels_par_heure * 0.5
	var heures_lentes := Voyage.duree_heures(ville, donjon, monde_lent)
	_verifier(absf(heures_lentes - heures * 2.0) < 0.01, "Une carte deux fois plus grande double le trajet (%.2f h)" % heures_lentes)

	_egal(Voyage.duree_heures(ville, donjon, null), 0.0, "Sans monde, pas d'échelle donc pas de durée")

	_fin("La carte a une échelle et les trajets en découlent")


func test_texte_de_duree() -> void:
	_debut("La durée d'un trajet se lit en clair")
	_egal(Voyage.get_texte_duree(0.0), "sur place", "Zéro heure")
	_egal(Voyage.get_texte_duree(-2.0), "sur place", "Une durée négative ne veut rien dire")
	_egal(Voyage.get_texte_duree(0.5), "30 min", "Une demi-heure")
	_egal(Voyage.get_texte_duree(12.0), "12 h", "Douze heures rondes")
	_egal(Voyage.get_texte_duree(2.5), "2 h 30", "Deux heures et demie")
	_egal(Voyage.get_texte_duree(27.5), "1 j 3 h", "Plus d'une journée")
	_egal(Voyage.get_texte_duree(48.0), "2 j", "Deux journées rondes")
	_fin("La durée d'un trajet se lit en clair")


## ==============================================================================
## 2. LES LIEUX ET LES ROUTES
## ==============================================================================

func test_liaisons_des_lieux() -> void:
	_debut("Les routes relient les lieux dans les deux sens")

	var ville := DefinitionsSites.get_site("cendregarde")
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(DefinitionsSites.peut_aller(ville, donjon), "On peut aller de Cendregarde au donjon")
	_verifier(DefinitionsSites.peut_aller(donjon, ville), "Et revenir")
	_verifier(not DefinitionsSites.peut_aller(ville, ville), "On ne voyage pas vers soi-même")

	var inconnu := FicheSite.new()
	inconnu.id = "lieu_qui_n_existe_pas"
	_verifier(not DefinitionsSites.peut_aller(ville, inconnu), "Un lieu étranger n'est pas à portée")

	# Un identifiant inconnu dans les voisins est ignoré plutôt que de planter
	var ville_bis: FicheSite = ville.duplicate()
	ville_bis.voisins = ["cryptes_cendregarde", "lieu_qui_n_existe_pas"]
	var voisins := DefinitionsSites.get_voisins(ville_bis)
	_egal(voisins.size(), 1, "Un voisin inconnu est écarté")
	_egal(voisins[0].id if voisins.size() > 0 else "", "cryptes_cendregarde", "Le voisin valide reste")

	_fin("Les routes relient les lieux dans les deux sens")


## ==============================================================================
## 3. LA TABLE D'ÉVÉNEMENTS DE LA RÉGION
## ==============================================================================

func test_evenements_du_region() -> void:
	_debut("Le monde déclare ses événements de voyage")

	var region := DefinitionsRegions.get_region_par_defaut()
	_verifier(region != null and region.evenements.size() >= 5, "Le monde a une table d'événements fournie")
	if region == null:
		_fin("Le monde déclare ses événements de voyage")
		return

	_verifier(region.chance_evenement_par_heure >= 0 and region.chance_evenement_par_heure <= 100, "La chance par heure est un pourcentage")

	var identifiants := {}
	for evenement in region.evenements:
		_verifier(evenement != null, "Aucun événement vide dans la table")
		if evenement == null:
			continue
		_verifier(not evenement.id.is_empty(), "Chaque événement a un identifiant")
		_verifier(not evenement.nom.is_empty(), "Chaque événement a un nom")
		_verifier(not evenement.texte.is_empty(), "Chaque événement a un texte à lire")
		_verifier(evenement.poids > 0, "%s a un poids positif" % evenement.id)
		_verifier(not identifiants.has(evenement.id), "L'identifiant %s est unique" % evenement.id)
		identifiants[evenement.id] = true

	# Tous les genres d'événement sont représentés : c'est ce qui fait vivre la route.
	# ⭐ Une fiche peut déléguer son issue à une épreuve intégrée (`resultat_reussite` / `resultat_echec`) :
	# on explore TOUT l'arbre, sinon une perte rangée dans une branche passerait pour absente.
	var genres := {"or": false, "objet": false, "effet": false, "combat": false, "perte": false}
	var a_visiter: Array[EvenementVoyage] = []
	a_visiter.append_array(region.evenements)
	while not a_visiter.is_empty():
		var evenement: EvenementVoyage = a_visiter.pop_back()
		if evenement == null:
			continue
		if not evenement.or_gain.is_empty() or not evenement.or_perte.is_empty():
			genres["or"] = true
		if not evenement.objet_gagne.is_empty():
			genres["objet"] = true
		if not evenement.effets.is_empty():
			genres["effet"] = true
		if evenement.rencontre != null:
			genres["combat"] = true
		if evenement.perte_objet:
			genres["perte"] = true
		for issue in [evenement.resultat_reussite, evenement.resultat_echec]:
			if issue != null:
				a_visiter.append(issue)
	for genre in genres:
		_verifier(genres[genre], "La table contient au moins un événement de type « %s »" % genre)

	# Un poids nul retire l'événement de la table sans le supprimer du projet.
	# On travaille sur une COPIE de l'événement : les ressources du projet sont partagées,
	# les modifier ici les modifierait pour tous les autres tests.
	var monde_ampute: FicheRegion = region.duplicate()
	var actifs_avant := region.get_evenements_actifs().size()
	var desactive: EvenementVoyage = region.evenements[0].duplicate()
	desactive.poids = 0
	var table_amputee: Array[EvenementVoyage] = [desactive]
	monde_ampute.evenements = table_amputee
	_egal(monde_ampute.get_evenements_actifs().size(), 0, "Un poids nul retire l'événement des tirages")
	_egal(region.get_evenements_actifs().size(), actifs_avant, "La table du projet, elle, n'a pas bougé")

	# Et les ressources existent vraiment dans le dossier de la partie : la table ne référence pas du vide
	var majeurs := EvenementsVoyage.get_majeurs()
	for evenement in region.evenements:
		var dans_le_catalogue := false
		for majeur in majeurs:
			if majeur != null and majeur.id == evenement.id:
				dans_le_catalogue = true
				break
		_verifier(
			dans_le_catalogue and not evenement.resource_path.is_empty() and FileAccess.file_exists(evenement.resource_path),
			"L'événement %s a son propre fichier dans le dossier de la partie" % evenement.id
		)

	_fin("Le monde déclare ses événements de voyage")


func test_tirage_pondere() -> void:
	_debut("Le tirage des événements respecte les poids")

	# Cas déterministes d'abord
	var rare := EvenementVoyage.new()
	rare.id = "jamais"
	rare.poids = 0
	var poids_lourd := EvenementVoyage.new()
	poids_lourd.id = "toujours"
	poids_lourd.poids = 5

	var deux: Array[EvenementVoyage] = [rare, poids_lourd]
	var vu_le_bon := true
	for i in range(50):
		var tire := Voyage.tirer_evenement(deux)
		if tire == null or tire.id != "toujours":
			vu_le_bon = false
	_verifier(vu_le_bon, "Un poids nul ne sort jamais, quel que soit le tirage")

	var que_des_zeros: Array[EvenementVoyage] = [rare]
	_egal(Voyage.tirer_evenement(que_des_zeros), null, "Une table sans poids ne tire rien")
	var vide: Array[EvenementVoyage] = []
	_egal(Voyage.tirer_evenement(vide), null, "Une table vide ne tire rien")

	# Puis la fréquence relative sur la table réelle
	var region := DefinitionsRegions.get_region_par_defaut()
	seed(4242)
	var comptes := {}
	for i in range(2000):
		var tire := Voyage.tirer_evenement(region.get_evenements_actifs())
		comptes[tire.id] = comptes.get(tire.id, 0) + 1

	var gros := region.get_evenements_actifs()[0] # marchands ambulants, poids 20
	var petit: EvenementVoyage = null
	for evenement in region.get_evenements_actifs():
		if petit == null or evenement.poids < petit.poids:
			petit = evenement
	_verifier(comptes.get(gros.id, 0) > comptes.get(petit.id, 0), "L'événement le plus lourd sort le plus souvent (%d contre %d)" % [comptes.get(gros.id, 0), comptes.get(petit.id, 0)])
	var total := 0
	for id in comptes:
		total += comptes[id]
	_egal(total, 2000, "Chaque tirage donne un événement")

	# ⭐ UN POIDS N'EST PAS UN POURCENTAGE : il n'a aucune raison d'être plafonné à 100. Le champ doit accepter
	# une grande valeur (ni l'inspecteur ni l'éditeur de données ne le bornent à 100), et le tirage la respecte.
	var tres_lourd := EvenementVoyage.new()
	tres_lourd.id = "tres_lourd"
	tres_lourd.poids = 5000
	_verifier(tres_lourd.est_actif(), "Un événement de poids 5000 reste actif")
	var seule_lourde: Array[EvenementVoyage] = [tres_lourd]
	var toujours_tire := true
	for i in range(20):
		if Voyage.tirer_evenement(seule_lourde) != tres_lourd:
			toujours_tire = false
	_verifier(toujours_tire, "Un poids supérieur à 100 se tire normalement")
	for propriete in tres_lourd.get_property_list():
		if str(propriete.get("name", "")) != "poids":
			continue
		var plafond := 0.0
		if int(propriete.get("hint", 0)) == PROPERTY_HINT_RANGE:
			var bornes := str(propriete.get("hint_string", "")).split(",")
			if bornes.size() >= 2 and bornes[1].is_valid_float():
				plafond = bornes[1].to_float()
		_verifier(
			plafond == 0.0 or plafond > 100.0,
			"Le champ poids ne doit pas être plafonné à 100 (hint : « %s »)" % str(propriete.get("hint_string", ""))
		)
	_verifier(not tres_lourd.get_property_list().is_empty(), "La fiche expose bien ses propriétés")

	_fin("Le tirage des événements respecte les poids")


func test_rythme_des_evenements() -> void:
	_debut("Plus la route est longue, plus on croise de choses")

	var region := DefinitionsRegions.get_region_par_defaut()
	var muet: FicheRegion = region.duplicate()
	muet.chance_evenement_par_heure = 0
	_egal(Voyage.tirer_evenements(20.0, muet).size(), 0, "Sans chance d'événement, la route est calme")
	_egal(Voyage.tirer_evenements(0.0, region).size(), 0, "Un trajet nul ne dure pas assez pour un événement")
	_egal(Voyage.tirer_evenements(20.0, null).size(), 0, "Sans monde, pas de table donc pas d'événement")

	var toujours: FicheRegion = region.duplicate()
	toujours.chance_evenement_par_heure = 100
	# ⭐⭐⭐ LE RYTHME SE COMPTE EN ÉTAPES, PAS EN HEURES (règle de l'auteur, 16 déc. 2026 : « on ne doit avoir
	# qu'un évènement toutes les HEURES_PAR_ETAPE maximum »). Les durées sont donc données en étapes, et la
	# constante est LUE : la régler sur 2 ne doublera pas le nombre d'événements par étape, ça raccourcira
	# l'étape. C'est cet essai qui gardait l'ancien compte (une heure = un jet), d'où les deux rouges du 19 déc.
	var une_etape := GameConstants.HEURES_PAR_ETAPE
	_egal(Voyage.tirer_evenements(une_etape, toujours).size(), 1, "À 100 %, une étape amène un événement")
	_egal(Voyage.tirer_evenements(une_etape * 2.0, toujours).size(), 2, "Deux étapes, deux événements")
	_egal(Voyage.tirer_evenements(0.4, toujours).size(), 1, "Même un trajet d'une demi-heure se jette une fois")

	_fin("Plus la route est longue, plus on croise de choses")


## ==============================================================================
## 4. CE QUE FAIT UN ÉVÉNEMENT
## ==============================================================================

func test_application_des_evenements() -> void:
	_debut("Les événements agissent sur la troupe sans toucher à la partie")

	_isoler_sauvegardes()
	var or_avant := GameState.gold
	var equipe := _deux_guerriers()
	var pv_avant := equipe[0].pv_actuels

	# Dégâts : une pluie battante frappe tout le monde
	var pluie := _evenement("pluie_battante")
	_verifier(pluie != null and not pluie.effets.is_empty(), "La pluie battante porte un effet")
	var degats := Voyage.appliquer_evenement(pluie, equipe)
	_verifier(equipe[0].pv_actuels < pv_avant, "Le premier guerrier a perdu des PV (%d -> %d)" % [pv_avant, equipe[0].pv_actuels])
	_verifier(equipe[1].pv_actuels < equipe[1].pv_max, "Le second aussi : l'événement vise toute la troupe")
	_verifier(degats["logs"].size() >= 3, "Le compte rendu raconte l'événement (titre, texte, effets)")
	_verifier(degats["or"] == 0, "La pluie ne touche pas à la bourse")

	# Soins : la source claire
	var blesses := equipe[0].pv_actuels
	var source := _evenement("source_claire")
	var soins := Voyage.appliquer_evenement(source, equipe)
	_verifier(equipe[0].pv_actuels > blesses, "La source rend des PV (%d -> %d)" % [blesses, equipe[0].pv_actuels])
	# ⚠️ LE MAXIMUM EST CELUI DE LA FICHE ENTIÈRE (`get_pv_max_totale`), pas le champ brut : un soin ne
	# dépasse pas ce que le personnage peut porter, mais il monte bien au-dessus de `pv_max` quand sa
	# Constitution lui en donne — c'était le test qui se trompait de plafond.
	_verifier(equipe[0].pv_actuels <= equipe[0].get_pv_max_totale(), "On ne dépasse pas le maximum de PV")
	_verifier(soins["logs"].size() >= 2, "Le compte rendu de la source est lisible")

	# Or : les marchands ambulants
	var marchands := _evenement("marchands_ambulants")
	var gain := Voyage.appliquer_evenement(marchands, equipe)
	_verifier(gain["or"] >= 2 and gain["or"] <= 12, "2d6 po tombent juste (%d po)" % gain["or"])

	# Or perdu et objet volé : la fiche du catalogue peut porter sa perte à la racine ou dans une branche
	# d'épreuve (l'auteur enrichit les événements) — on éprouve la branche qui la porte, sans figer ni la
	# notation des dés ni la valeur exacte.
	var volee := _evenement_qui_perd_de_l_or(_evenement("bourse_derobee"))
	_verifier(volee != null, "Bourse dérobée porte une perte d'or, à sa racine ou dans une branche")
	var perte := {}
	if volee != null:
		perte = Voyage.appliquer_evenement(volee, equipe)
	_verifier(int(perte.get("or", 0)) < 0, "Une perte d'or retire de l'or (%s po)" % str(perte.get("or", 0)))
	# ⚠️ `perte_objet` dit ce qui S'EST PASSÉ, pas ce que l'événement demande : depuis la règle de l'auteur
	# (« un objet du sac d'un des personnages du groupe, non équipé, et pas un objet de quête »), une troupe
	# les mains vides ne perd aucun objet — et le compte rendu ne prétend pas le contraire. Le cas rempli
	# (objet du sac emporté, objet porté et objet de quête épargnés) est éprouvé par test_objet_perdu.
	_verifier(
		not bool(perte.get("perte_objet", false)),
		"Une troupe les mains vides ne perd aucun objet, et le compte rendu le dit"
	)

	# Objet trouvé : une COPIE, jamais la ressource du projet
	var modele: FicheItem = load("res://Resources/Items/d20_edited/shortsword.tres")
	var trouvaille := _evenement("trouvaille")
	var trouve := Voyage.appliquer_evenement(trouvaille, equipe)
	_egal(trouve["objets"].size(), 1, "La trouvaille donne un objet")
	if trouve["objets"].size() == 1:
		var objet: FicheItem = trouve["objets"][0]
		_verifier(objet != null and objet.nom == modele.nom, "L'objet trouvé est le bon (%s)" % (objet.nom if objet != null else "-"))
		_verifier(objet.get_instance_id() != modele.get_instance_id() if objet != null else false, "C'est une copie, pas la ressource du projet")

	# Combat : l'embuscade annonce sa table de rencontres
	var embuscade := _evenement("embuscade")
	var guet := Voyage.appliquer_evenement(embuscade, equipe)
	_verifier(guet["rencontre"] != null, "L'embuscade annonce un combat")
	if guet["rencontre"] != null:
		var rencontre: Array[Dictionary] = guet["rencontre"].tirer_rencontre()
		_verifier(not rencontre.is_empty(), "Sa table donne bien des monstres (%d groupe)" % rencontre.size())

	# ⚠️ Les ÉTATS d'un événement vivent sur ses EFFETS (`EffetCapacite.statuts_infliges`), comme ceux d'un
	# piège ; les deux cas (combat / sans combat) sont éprouvés sur des événements montés exprès dans
	# Tests/test_voyage_et_evenements.gd — jamais sur la donnée d'un fichier du catalogue, qui a le droit de changer.

	# Un événement nul ne casse rien
	var rien := Voyage.appliquer_evenement(null, equipe)
	_egal(rien["or"], 0, "Sans événement, rien ne se passe")
	_egal(rien["logs"].size(), 0, "Et il n'y a rien à raconter")

	# LE CONTRAT : les règles n'écrivent pas dans la partie
	_egal(GameState.gold, or_avant, "Voyage ne touche pas à la bourse : c'est l'appelant qui l'applique")

	_rendre_les_sauvegardes()
	_fin("Les événements agissent sur la troupe sans toucher à la partie")


## ⚠️ LA FATIGUE N'EST PAS UNE BLESSURE (30 déc. 2026) : l'épreuve ratée d'un lieu qui donne de la fatigue
## (« Une tombe isolée », tombe_du_royaume.tres) retirait des PV, parce que Voyage.appliquer_evenement
## traitait TOUT effet DAMAGE comme des dégâts AUX PV, sans regarder sa cible_stat. Les deux événements
## sont montés ici : ce qu'on éprouve est le TRI de Voyage, pas une fiche du catalogue.
func test_un_evenement_de_fatigue_ne_blesse_pas() -> void:
	_debut("Un événement qui donne de la fatigue ne retire pas de PV")

	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	perso.level = 1
	perso.pv_max = 40
	perso.pv_actuels = 40
	perso.fatigue = 0.0

	var effet_fatigue := EffetCapacite.new()
	effet_fatigue.type = GameConstants.Effect.DAMAGE
	effet_fatigue.cible_stat = GameConstants.EffectTarget.FATIGUE
	effet_fatigue.formule = "10"
	var evenement_fatigue := EvenementVoyage.new()
	evenement_fatigue.nom = "Dalle récalcitrante"
	evenement_fatigue.texte = "La dalle résiste."
	var effets_fatigue: Array[EffetCapacite] = [effet_fatigue]
	evenement_fatigue.effets = effets_fatigue
	var membres: Array[FicheEntite] = [perso]

	var retour_fatigue := Voyage.appliquer_evenement(evenement_fatigue, membres)
	_egal(perso.pv_actuels, 40, "La fatigue ne blesse pas : les PV restent intacts")
	_egal(perso.fatigue, 10.0, "…et la fatigue monte du montant de la formule")
	_verifier((retour_fatigue["logs"] as Array).size() >= 2,
		"Le compte rendu raconte la fatigue gagnée : %s" % str(retour_fatigue["logs"]))

	# Le chemin des VRAIS dégâts aux PV continue de fonctionner, lui.
	var effet_blessure := EffetCapacite.new()
	effet_blessure.type = GameConstants.Effect.DAMAGE
	effet_blessure.cible_stat = GameConstants.EffectTarget.HP
	effet_blessure.formule = "7"
	var evenement_blessure := EvenementVoyage.new()
	evenement_blessure.nom = "Pluie glaciale"
	var effets_blessure: Array[EffetCapacite] = [effet_blessure]
	evenement_blessure.effets = effets_blessure

	var pv_avant := perso.pv_actuels
	Voyage.appliquer_evenement(evenement_blessure, membres)
	_verifier(perso.pv_actuels < pv_avant,
		"Un effet de dégâts qui vise les PV blesse toujours (%d -> %d)" % [pv_avant, perso.pv_actuels])
	_egal(perso.fatigue, 10.0, "…sans toucher à la fatigue")

	_fin("Un événement qui donne de la fatigue ne retire pas de PV")


## ⚠️ LE RÉSUMÉ D'UN ÉVÉNEMENT LIT LA STAT VISÉE (30 déc. 2026, demande de l'auteur : « ce serait bien
## qu'il lise la stat en plus, et pas seulement pour la fatigue ^^ »). Le libellé d'un effet ne vient donc
## plus du seul TYPE : des dégâts aux PV restent une « blessure », des dégâts de fatigue disent « fatigue »,
## et une bénédiction ou une malédiction disent la stat qu'elles touchent. Les effets sont montés ici : aucun
## libellé du catalogue n'est recopié, seul le nom de la stat vient de la table du jeu.
func test_le_resume_des_evenements_lit_la_stat_de_l_effet() -> void:
	_debut("Le résumé d'un événement nomme la stat visée par ses effets")

	var blessure := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BLESSURE")
	var soins := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_SOINS")
	var benediction := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BENEDICTION")
	var malediction := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_MALEDICTION")
	var evenement := EvenementVoyage.new()

	# 1. Dégâts aux PV : le cas ordinaire reste « blessure » (pas de « PV » redondant).
	var degats_pv := EffetCapacite.new()
	degats_pv.type = GameConstants.Effect.DAMAGE
	degats_pv.cible_stat = GameConstants.EffectTarget.HP
	degats_pv.formule = "1d4"
	var effets_pv: Array[EffetCapacite] = [degats_pv]
	evenement.effets = effets_pv
	_egal(evenement.get_resume(), blessure, "Des dégâts aux PV restent une « blessure »")

	# 2. Dégâts de FATIGUE : la stat est lue, et ce n'est plus une blessure.
	var degats_fatigue := EffetCapacite.new()
	degats_fatigue.type = GameConstants.Effect.DAMAGE
	degats_fatigue.cible_stat = GameConstants.EffectTarget.FATIGUE
	degats_fatigue.formule = "10"
	var effets_fatigue: Array[EffetCapacite] = [degats_fatigue]
	evenement.effets = effets_fatigue
	var resume_fatigue := evenement.get_resume()
	_verifier(
		resume_fatigue.contains(GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.FATIGUE)),
		"Un effet de fatigue nomme la fatigue : « %s »" % resume_fatigue
	)
	_verifier(
		not resume_fatigue.contains(blessure),
		"… et plus « blessure » : « %s »" % resume_fatigue
	)

	# 3. BÉNÉDICTION : elle dit ce qu'elle touche (et la stat vient de la table du jeu).
	var benediction_ca := EffetCapacite.new()
	benediction_ca.type = GameConstants.Effect.BOOST
	benediction_ca.cible_stat = GameConstants.EffectTarget.AC
	benediction_ca.formule = "1"
	var effets_benediction: Array[EffetCapacite] = [benediction_ca]
	evenement.effets = effets_benediction
	var resume_ca := evenement.get_resume()
	_verifier(
		resume_ca.contains(benediction)
			and resume_ca.contains(GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.AC)),
		"Une bénédiction dit ce qu'elle touche : « %s »" % resume_ca
	)

	# 4. MALÉDICTION : même règle, une autre stat.
	var malediction_force := EffetCapacite.new()
	malediction_force.type = GameConstants.Effect.CURSE
	malediction_force.cible_stat = GameConstants.EffectTarget.FOR
	malediction_force.formule = "1"
	var effets_malediction: Array[EffetCapacite] = [malediction_force]
	evenement.effets = effets_malediction
	var resume_force := evenement.get_resume()
	_verifier(
		resume_force.contains(malediction)
			and resume_force.contains(GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.FOR)),
		"Une malédiction dit ce qu'elle touche : « %s »" % resume_force
	)

	# 5. SOIN d'une réserve autre que les PV : la stat est lue aussi.
	var soin_mana := EffetCapacite.new()
	soin_mana.type = GameConstants.Effect.HEAL
	soin_mana.cible_stat = GameConstants.EffectTarget.MP
	soin_mana.formule = "5"
	var effets_soin_mana: Array[EffetCapacite] = [soin_mana]
	evenement.effets = effets_soin_mana
	var resume_mana := evenement.get_resume()
	_verifier(
		resume_mana.contains(soins)
			and resume_mana.contains(GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.MP)),
		"Un soin de mana nomme la mana : « %s »" % resume_mana
	)

	# 6. Un effet sans stat (DISPEL) garde son libellé seul, sans « ? ».
	var dissipation := EffetCapacite.new()
	dissipation.type = GameConstants.Effect.DISPEL
	dissipation.cible_stat = GameConstants.EffectTarget.AUCUN
	var effets_dissipation: Array[EffetCapacite] = [dissipation]
	evenement.effets = effets_dissipation
	var resume_dissipation := evenement.get_resume()
	_verifier(
		not resume_dissipation.contains("?"),
		"Un effet sans stat ne montre pas de « ? » : « %s »" % resume_dissipation
	)

	_fin("Le résumé d'un événement nomme la stat visée par ses effets")


## ⭐⭐⭐ LA RÈGLE DE L'AUTEUR : « il faut que ce soit un objet du groupe qui observe ces conditions : non
## équipé, dans l'inventaire d'un des personnages du groupe qui subit l'évènement (et pas la bourse de
## l'équipe qui elle représente le stockage en ville) et un objet qui ne soit pas non-droppable (objet de
## quête) ». Et c'est le MOTEUR qui le retire et qui écrit qui perd (voir Voyage.appliquer_evenement).
func test_objet_perdu() -> void:
	_debut("Une mésaventure emporte un objet du sac, jamais un objet de quête ni la bourse de la guilde")

	_isoler_sauvegardes()

	# Les objets du test sont montés ICI : ce qu'on éprouve est le TRI de Voyage, pas le catalogue.
	var banal := FicheItem.new()
	banal.id = "lame_de_test"
	banal.nom = "Lame de test"
	banal.type = GameConstants.TypeItem.ARME
	banal.emplacement = GameConstants.SlotType.MAIN_D
	var quete := FicheItem.new()
	quete.id = "relique_de_test"
	quete.nom = "Relique de test"
	quete.droppable = false

	# La bourse de la guilde : elle ne doit JAMAIS être fouillée — c'est le stockage en ville.
	var en_ville := FicheItem.new()
	en_ville.id = "objet_de_ville"
	en_ville.nom = "Objet rangé en ville"
	GameState.inventaire_guilde.append(en_ville)
	var ville_avant := GameState.inventaire_guilde.size()

	# ⭐ LE TIRAGE : un membre dont le sac contient une lame banale et une relique (qu'on ne peut pas
	# lâcher) ne peut perdre QUE la lame — jamais la relique, jamais ce qui est resté en ville.
	var porteur := _deux_guerriers()[0]
	porteur.recevoir_item(banal)
	porteur.recevoir_item(quete)
	for i in range(30):
		var prise := Voyage.tirer_objet_a_perdre([porteur])
		_verifier(not prise.is_empty(), "Un membre qui porte un objet perdable en perd toujours un")
		if prise.is_empty():
			continue
		_egal(prise["membre"], porteur, "C'est bien le membre qui subit l'événement qui perd")
		_egal(prise["objet"], banal, "L'objet perdu vient de son SAC, et c'est un objet qu'on peut lâcher")
	_egal(GameState.inventaire_guilde.size(), ville_avant, "La bourse de la guilde est hors jeu")

	# ⭐ CE QU'UN MEMBRE PORTE NE SE PERD PAS : le sac contient la lame portée ET une autre, libre.
	var en_tenue := _deux_guerriers()[1]
	var libre := FicheItem.new()
	libre.id = "dague_libre_de_test"
	libre.nom = "Dague libre"
	en_tenue.recevoir_item(banal)
	en_tenue.recevoir_item(libre)
	en_tenue.equipement[GameConstants.SlotType.MAIN_D] = banal
	for i in range(20):
		_egal(
			Voyage.tirer_objet_a_perdre([en_tenue])["objet"],
			libre,
			"L'objet ÉQUIPÉ reste sur soi : c'est l'autre qui part"
		)

	# Un objet de quête tout seul dans le sac : rien ne se perd, et personne ne se fait voler.
	var reliquaire := _deux_guerriers()[0]
	reliquaire.recevoir_item(quete)
	_verifier(
		Voyage.tirer_objet_a_perdre([reliquaire]).is_empty(),
		"Un objet de quête ne se perd pas (droppable = false)"
	)
	_verifier(
		Voyage.tirer_objet_a_perdre([] as Array[FicheEntite]).is_empty(),
		"Sans équipe, personne ne perd rien"
	)

	# ⭐⭐⭐ DE BOUT EN BOUT : l'événement lui-même, qui retire et qui NOMME.
	var vol := _evenement("bourse_derobee")
	if vol != null and vol.perte_objet:
		var victime := _deux_guerriers()[0]
		victime.recevoir_item(banal)
		var recit := Voyage.appliquer_evenement(vol, [victime])
		_verifier(recit["perte_objet"], "Le compte rendu dit qu'un objet s'est bien perdu")
		_verifier(
			not victime.inventaire.has(banal),
			"Le moteur l'a RETIRÉ du sac : l'écran n'a plus rien à retirer"
		)
		var nomme := false
		for ligne in recit["logs"]:
			if str(ligne).contains(victime.nom) and str(ligne).contains(banal.nom):
				nomme = true
		_verifier(nomme, "…et la ligne du journal nomme celui qui perd : %s" % str(recit["logs"]))
	else:
		print("(l'événement bourse_derobee ne déclare pas perte_objet : la fin de parcours est sautée)")

	_rendre_les_sauvegardes()
	_fin("Une mésaventure emporte un objet du sac, jamais un objet de quête ni la bourse de la guilde")


## ==============================================================================
## 5. L'ÉCRAN DE CARTE DU MONDE
## ==============================================================================

func test_carte_du_region() -> void:
	_debut("La carte du monde place les lieux et fait voyager")

	_isoler_sauvegardes()
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # un trajet de test doit être calme

	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# Un marqueur par lieu de LA RÉGION JOUÉE, nommé d'après son identifiant.
	# ⚠️⚠️ LA SOURCE EST LA RÉGION, PAS LE CATALOGUE (décision de l'auteur, 7 déc. 2026 : « une région montre
	# exactement ce qu'elle déclare ») : le catalogue peut contenir les lieux de plusieurs régions, et un lieu
	# qui n'appartient pas à celle-ci n'a pas de marqueur ici — sa position serait celle d'une autre carte.
	var lieux_de_la_region: Array[FicheSite] = GameState.region.get_sites()
	var attendus: int = lieux_de_la_region.size()
	var trouves := 0
	for lieu in lieux_de_la_region:
		if carte.find_child("Marqueur_%s" % lieu.id, true, false) != null:
			trouves += 1
	_egal(trouves, attendus, "Chaque lieu de la région a son marqueur")
	_verifier(attendus >= 2, "La région a au moins deux lieux à relier")

	# La conversion pixels de carte -> position à l'écran garde les proportions. On donne la
	# taille de la zone en paramètre : pas besoin d'un affichage réel pour la vérifier.
	var ville := DefinitionsSites.get_site("cendregarde")
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	if ville != null and donjon != null:
		var taille := Vector2(640, 360) # une carte affichée à moitié (l'image fait 1280x720)
		var rect: Rect2 = carte.call("get_rect_carte", taille)
		_verifier(absf(rect.size.x - 640.0) < 1.0 and absf(rect.size.y - 360.0) < 1.0, "La carte affichée garde ses proportions (%s)" % rect.size)
		var position_ville: Vector2 = carte.call("get_position_marqueur", ville, taille)
		var attendue := ville.position_carte * 0.5
		_verifier(position_ville.distance_to(attendue) < 1.0, "Cendregarde est placée au bon endroit (%s, attendu %s)" % [position_ville, attendue])
		var position_donjon: Vector2 = carte.call("get_position_marqueur", donjon, taille)
		_verifier(position_donjon.distance_to(donjon.position_carte * 0.5) < 1.0, "Le donjon aussi")
		_verifier(position_ville.x < position_donjon.x and position_ville.y > position_donjon.y, "La ville est au sud-ouest du donjon, comme sur la carte")

	# On sélectionne le donjon : les distances s'affichent et le voyage devient possible
	var marqueur: Button = carte.find_child("Marqueur_cryptes_cendregarde", true, false)
	# ⭐⭐ UN SEUL BOUTON POUR DEUX GESTES (voir worldmap._etat_du_bouton_d_action) : il remplace « Voyager » ET
	# « Entrer dans … », et c'est lui que cet essai regarde — son libellé dit lequel des deux gestes il porte.
	var bouton_action: Button = carte.find_child("BtnAction", true, false)
	_verifier(marqueur != null and bouton_action != null, "Le marqueur et le bouton d'action sont là")
	if marqueur == null or bouton_action == null:
		remove_child(carte)
		carte.free()
		_rendre_les_sauvegardes()
		_fin("La carte du monde place les lieux et fait voyager")
		return

	marqueur.pressed.emit()
	var trajet: Label = carte.find_child("LabelTrajet", true, false)
	_verifier(trajet != null and trajet.text.contains("16 h"), "Le trajet annonce sa durée : %s" % (trajet.text if trajet != null else "-"))
	_verifier(not bouton_action.disabled, "On peut partir vers un lieu relié")

	# Le numéro affiché sur le marqueur sélectionne le même lieu au clavier
	var lieux: Array[FicheSite] = GameState.region.get_sites()
	_verifier(not lieux.is_empty(), "La région a des lieux à numéroter")
	if not lieux.is_empty():
		var premier: Button = carte.find_child("Marqueur_%s" % lieux[0].id, true, false)
		_verifier(premier != null and premier.text.begins_with("1."), "Le premier lieu porte le numéro 1 (%s)" % (premier.text if premier != null else "-"))
		# Le premier lieu de la liste est la ville où l'on se trouve déjà : on tape le
		# numéro du donjon, qui est relié. On cherche son rang PAR IDENTIFIANT, car
		# get_tous() rend des instances neuves à chaque appel (l'identité ne suffit pas).
		var rang := 0
		for i in range(lieux.size()):
			if lieux[i].id == donjon.id:
				rang = i
		carte.call("selectionner_par_numero", rang + 1)
		_verifier(not bouton_action.disabled, "Taper le numéro d'un lieu relié arme le bouton d'action")

	# Et l'on voyage pour de vrai (sans événement : la région du test est calme)
	var or_avant := GameState.gold
	var objets_avant := GameState.inventaire_guilde.size()
	var compte_rendu: Dictionary = carte.call("voyager_vers", donjon)
	_egal(GameState.site_actuel.id if GameState.site_actuel != null else "", "cryptes_cendregarde", "On est arrivé au donjon")
	_egal(GameState.gold, or_avant, "Un trajet calme ne change pas la bourse")
	_egal(GameState.inventaire_guilde.size(), objets_avant, "Et ne remplit pas la bourse d'objets")
	_verifier(compte_rendu.get("logs", []).size() >= 2, "Le journal raconte le départ et l'arrivée")
	var journal: Label = carte.find_child("JournalVoyage", true, false)
	_verifier(journal != null and journal.text.contains("arrivez"), "Le journal du voyage est affiché : %s" % (journal.text if journal != null else "-"))

	# Après le voyage, plus aucune destination n'est visée : le bouton ne propose plus de partir.
	# ⚠️ IL N'EST PLUS GRIS POUR AUTANT : l'équipe est ARRIVÉE, et le bouton propose donc d'ENTRER dans le lieu
	# qu'elle a sous les pieds (voir worldmap._etat_du_bouton_d_action) — c'est le cas « la cible est sous les
	# pieds », celui que l'auteur connaît de son hub.
	_verifier(
		not bouton_action.text.begins_with("Voyager vers"),
		"Après le voyage, plus aucune destination n'est visée : « %s »" % bouton_action.text
	)

	var retour: Dictionary = carte.call("voyager_vers", ville)
	_egal(GameState.site_actuel.id, "cendregarde", "Le retour à Cendregarde fonctionne aussi")
	_verifier(retour.get("logs", []).size() >= 2, "Le trajet de retour est raconté lui aussi")

	# Le lieu où l'on se trouve n'est pas une destination
	_egal(carte.call("voyager_vers", ville).size(), 0, "Voyager vers là où l'on est ne fait rien")
	_egal(carte.call("voyager_vers", null).size(), 0, "Voyager vers rien ne fait rien")

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()

	_fin("La carte du monde place les lieux et fait voyager")


## ==============================================================================
## 6. LE VOYAGE PAR ÉTAPES
## ==============================================================================

## ⭐⭐ Demande de l'auteur : « remanier les tirages d'évènements sur les trajets : 1 tous les X heures,
## message à chaque fois, puis on arrive à destination (rien ne se passe est aussi une possibilité et
## ainsi on a le choix d'ouvrir le menu au fur et à mesure et de choisir de camper sans avoir terminé
## tout le trajet d'une traite) ». Et : « pour la fatigue, le combat ne doit pas être considéré à
## l'arrivée mais plutôt en cours de chemin ».
func test_le_voyage_par_etapes() -> void:
	_debut("Un trajet se fait par étapes, et l'on peut s'arrêter en chemin")

	_isoler_sauvegardes()
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # un trajet de test doit être calme

	var equipe := GameState.creer_equipe("Les Étapes")
	for perso in _deux_guerriers():
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, GameState.site_actuel)

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var duree := Voyage.duree_heures(GameState.site_actuel, donjon, GameState.region)
	_verifier(
		duree > GameConstants.HEURES_PAR_ETAPE,
		"Le trajet de test tient en plusieurs étapes (%.1f h, étapes de %.1f h)" % [
			duree, GameConstants.HEURES_PAR_ETAPE
		]
	)

	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# --- 1. LA PREMIÈRE ÉTAPE : on part, mais on n'est PAS arrivé (c'est tout le défaut signalé). ---
	var heure_avant := GameState.temps.heure
	var fatigue_avant := equipe.membres[0].fatigue
	carte.call("commencer_le_voyage", donjon)
	_egal(GameState.site_actuel.id, "cendregarde", "Après UNE étape, on n'est pas encore arrivé")
	_verifier(
		absf(GameState.temps.heure - heure_avant - GameConstants.HEURES_PAR_ETAPE) < 0.001,
		"…mais l'horloge a bien avancé d'une étape (%.1f h)" % GameConstants.HEURES_PAR_ETAPE
	)
	_verifier(
		equipe.membres[0].fatigue > fatigue_avant,
		"…la fatigue est celle du chemin parcouru"
	)
	_verifier(
		equipe.membres[0].fatigue <= GameConstants.HEURES_PAR_ETAPE * Fatigue.PAR_HEURE_ROUTE + 1.0,
		"…celle d'UNE étape, pas du trajet entier (%.2f pour %.1f h de marche)" % [
			equipe.membres[0].fatigue, GameConstants.HEURES_PAR_ETAPE
		]
	)

	# Le journal raconte l'étape — et « rien ne se passe » est une réponse en soi.
	var journal: Label = carte.find_child("JournalVoyage", true, false)
	var bouton_action: Button = carte.find_child("BtnAction", true, false)
	_verifier(
		journal != null and journal.text.contains("marche"),
		"Le journal raconte l'étape : %s" % (journal.text if journal != null else "-")
	)
	_verifier(
		journal != null and journal.text.contains("calme"),
		"…et dit quand la route est calme (pouvoir lire, c'est le but)"
	)
	_verifier(
		bouton_action != null and bouton_action.text.begins_with("Voyager vers"),
		"En route, le bouton d'action dit où l'on va : « %s »" % (bouton_action.text if bouton_action != null else "-")
	)

	# ⭐⭐ ON PEUT S'ARRÊTER LÀ POUR CAMPER : le voyage ATTEND, il ne se termine pas tout seul.
	var etat_avant_camp := GameState.temps.heure
	var camp: MenuCamp = carte.find_child("MenuCamp", true, false)
	_verifier(camp != null, "La carte a son menu de camp")
	if camp != null:
		camp.call("ouvrir", "en chemin")
		_verifier(camp.visible, "On peut ouvrir le camp au milieu du trajet")
		camp.call("fermer")
	_egal(GameState.temps.heure, etat_avant_camp, "Ouvrir le camp ne fait pas avancer le voyage")
	_egal(GameState.site_actuel.id, "cendregarde", "…et le voyage attend toujours au même point")

	# --- 2. LES ÉTAPES SUIVANTES, JUSQU'À L'ARRIVÉE. ---
	var etapes_faites := 1
	while GameState.site_actuel.id != donjon.id and etapes_faites < 50:
		carte.call("continuer_la_route")
		etapes_faites += 1
	_egal(GameState.site_actuel.id, "cryptes_cendregarde", "À force d'étapes, on arrive")
	_verifier(etapes_faites >= 3, "Il a fallu plusieurs étapes (%d), pas une seule" % etapes_faites)
	_verifier(
		equipe.membres[0].fatigue > duree * Fatigue.PAR_HEURE_ROUTE * 0.5,
		"Au bout du trajet, la fatigue est bien celle de toute la route (%.2f)" % equipe.membres[0].fatigue
	)
	_verifier(
		journal != null and journal.text.contains("arrivez"),
		"Le journal dit l'arrivée : %s" % (journal.text if journal != null else "-")
	)
	# ⭐⭐ ON EST ARRIVÉ : le bouton ne propose plus de marcher, il propose d'ENTRER dans le lieu sous les pieds
	# (voir worldmap._etat_du_bouton_d_action).
	_verifier(
		bouton_action.text.contains("Entrer dans"),
		"…et le bouton propose maintenant d'entrer dans le lieu où l'on vient d'arriver : « %s »" % bouton_action.text
	)

	# --- 3. LE COMBAT DE ROUTE EST PROPOSÉ, JAMAIS IMPOSÉ. ---
	var table := GameState.region.get_table_de_rencontre()
	_verifier(table != null, "Le monde a une table de rencontre de route")
	if table != null:
		var lignes_avant := journal.text
		carte.call("_proposer_le_combat", table)
		var bouton_combattre: Button = carte.find_child("BtnCombattre", true, false)
		_verifier(
			bouton_combattre != null and bouton_combattre.visible,
			"Un combat de route s'annonce par un bouton « Combattre »"
		)
		_verifier(
			carte.get("_combat_en_attente") != null,
			"…et il ATTEND qu'on ait lu (c'est la pause demandée)"
		)
		_egal(journal.text, lignes_avant, "Le journal reste affiché pendant l'attente")

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()

	_fin("Un trajet se fait par étapes, et l'on peut s'arrêter en chemin")


## ==============================================================================
## 7. LA POSITION EN CHEMIN (dans PartyData)
## ==============================================================================

## ⭐⭐ Demande de l'auteur, mot pour mot : « pour la position en chemin si on veut vraiment la mémorise
## dans le party data il faut le départ, l'arrivée prévue, la distance totale et la distance parcourue
## (distance en px je suppose vu qu'elle permet de calculer le temps restant ou déjà écoulé grâce aux
## constantes) ». C'est exactement ce que porte PartyData, et ce test tient les trois promesses :
##   1. le trajet s'inscrit au DÉPART et s'efface à l'ARRIVÉE ;
##   2. ce qui interrompt une route (un combat, un camp, la carte refermée) NE l'efface PAS, et rouvrir
##      la carte reprend la marche au même point ;
##   3. la distance est la source : le temps restant s'en déduit par l'échelle de la région.
func test_on_reprend_la_route_ou_on_l_a_laissee() -> void:
	_debut("Un trajet interrompu se reprend là où on l'a laissé")

	_isoler_sauvegardes()
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # un trajet de test doit être calme

	var equipe := GameState.creer_equipe("Les Routards")
	for perso in _deux_guerriers():
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, GameState.site_actuel)

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# 1. LE DÉPART INSCRIT LE TRAJET SUR L'ÉQUIPE : départ, arrivée prévue, distance totale, parcourue.
	carte.call("commencer_le_voyage", donjon)
	_egal(equipe.voyage_depart, "cendregarde", "Le départ est noté")
	_egal(equipe.voyage_arrivee, donjon.id, "L'arrivée prévue aussi")
	_verifier(equipe.est_en_chemin(), "L'équipe est donc en chemin")
	_verifier(
		equipe.voyage_distance_totale > 0.0,
		"La distance totale est mesurée (%s px)" % equipe.voyage_distance_totale
	)
	_verifier(
		equipe.voyage_distance_parcourue > 0.0
			and equipe.voyage_distance_parcourue < equipe.voyage_distance_totale,
		"Une première étape en a déjà parcouru une part (%s px)" % equipe.voyage_distance_parcourue
	)

	# 2. LA DISTANCE EST LA SOURCE : le temps restant se déduit de l'échelle de la région, pas d'un compteur.
	var restantes := Voyage.get_heures_restantes(equipe, GameState.region)
	var attendues := GameState.region.get_heures(
		equipe.voyage_distance_totale - equipe.voyage_distance_parcourue
	)
	_verifier(
		absf(restantes - attendues) < 0.001,
		"Le temps restant se lit dans la distance (%s h)" % restantes
	)

	# 3. ON REFERME LA CARTE — ce que fait un combat de route : le trajet reste inscrit sur l'équipe.
	remove_child(carte)
	carte.free()
	_verifier(equipe.est_en_chemin(), "Fermer la carte n'efface pas le trajet")

	# 4. ON LA ROUVRE : on reprend au même point, et le journal le dit avant qu'on ait rien demandé.
	var reprise := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(reprise)
	var journal: Label = reprise.find_child("JournalVoyage", true, false)
	_verifier(
		journal != null and journal.text.contains("En route vers"),
		"La carte rouvre en annonçant la route : %s" % (journal.text if journal != null else "-")
	)
	_verifier(
		journal != null and journal.text.contains(Voyage.get_texte_duree(restantes)),
		"…avec le temps qui restait vraiment (%s)" % Voyage.get_texte_duree(restantes)
	)
	var bouton_action: Button = reprise.find_child("BtnAction", true, false)
	_verifier(
		bouton_action != null and bouton_action.text.begins_with("Voyager vers"),
		"…et le bouton redit où l'on va (« %s »)" % (bouton_action.text if bouton_action != null else "-")
	)

	# 5. ON VA JUSQU'AU BOUT : l'arrivée efface le trajet, et la distance ne dépasse jamais la totale.
	var tours := 0
	while equipe.est_en_chemin() and tours < 50:
		reprise.call("continuer_la_route")
		tours += 1
	_egal(GameState.site_actuel.id, donjon.id, "On finit par arriver (%d étapes)" % tours)
	_verifier(not equipe.est_en_chemin(), "…et l'équipe n'est plus en chemin")
	_egal(equipe.voyage_distance_parcourue, 0.0, "Le trajet est effacé (distance parcourue)")
	_egal(equipe.voyage_arrivee, "", "…et l'arrivée prévue avec lui")

	remove_child(reprise)
	reprise.free()
	_rendre_les_sauvegardes()

	_fin("Un trajet interrompu se reprend là où on l'a laissé")


## ==============================================================================
## 12. REPRENDRE UNE ÉQUIPE EN ROUTE — SUR LA ROUTE, PAS EN VILLE
## ==============================================================================

## ⭐⭐ Défaut signalé par l'auteur : « quand je clique sur "Équipe sur le terrain" et qu'une équipe est en
## chemin entre deux points, sa position est mémorisée en effet, mais cela me renvoie d'abord en ville, puis
## quand je clique sur "partir en exploration" (elle n'est plus considérée comme sortie) je me retrouve sur
## le chemin là où j'étais. »
##
## La cause, mesurée : une équipe en chemin garde le `site_id` du lieu qu'elle a QUITTÉ — `Voyage.commencer`
## n'écrit que le quatuor de voyage, c'est l'ARRIVÉE qui écrira le nouveau lieu — et ce lieu est presque
## toujours une ville. Le hub testait donc `est_une_ville()` AVANT `est_en_chemin()`, et renvoyait au hub.
## ⭐ Un trajet n'est pas un lieu : c'est la question qu'il faut poser d'abord.
##
## Ce test mesure les DEUX moitiés du défaut : la scène où l'on atterrit, et le fait qu'une équipe en chemin
## n'a pas, en chemin, les services de la ville (le frère du même défaut : son lieu périmé étant une ville,
## `equipe_active_est_en_ville` répondait vrai depuis la route).
func test_une_equipe_en_route_est_reprise_sur_la_route() -> void:
	_debut("Une équipe en route se reprend sur la route, pas en ville")

	_isoler_sauvegardes()
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0 # aucun incident ne doit interrompre le trajet

	var equipe := GameState.creer_equipe("Les Routiers")
	for perso in _deux_guerriers():
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, GameState.site_actuel)

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	carte.call("commencer_le_voyage", donjon) # UNE étape : on part, on n'arrive pas

	# --- 1. L'ÉTAT : elle est en chemin, et son LIEU est encore la ville qu'elle a quittée. C'est cette
	# donnée-là qui trompait le hub — la garder sous les yeux explique tout le reste. ---
	_verifier(equipe.est_en_chemin(), "Après une étape, l'équipe est bien en chemin")
	_egal(
		GameState.get_site_equipe(equipe).id, "cendregarde",
		"…et son lieu est encore la ville d'où elle est partie (c'est ce qui trompait le hub)"
	)
	_verifier(
		GameState.get_site_equipe(equipe).est_une_ville(),
		"…et c'est bien une ville : sans le trajet testé d'abord, le hub renvoyait donc au hub"
	)

	# --- 2. LE HUB : la reprendre mène sur la CARTE. C'est le défaut signalé, mesuré là où il se décide. ---
	GameState.parker_equipe(equipe) # exactement ce que fait « Retour au hub »
	_egal(
		equipe.statut, PartyData.Status.EXPLORATION,
		"Garée, elle attend sur le terrain : le hub la propose donc à la reprise"
	)

	var hub := (load(GameConstants.TOWN_HUB) as PackedScene).instantiate()
	add_child(hub)
	_egal(
		hub.call("scene_pour_equipe", equipe), GameConstants.WORLDMAP,
		"Une équipe en chemin se reprend SUR LA ROUTE (avant : le hub, puis « Partir en exploration »)"
	)

	# ⚠️ ET LE RESTE DE L'ORDRE N'A PAS BOUGÉ : le trajet effacé, c'est de nouveau le LIEU qui décide.
	Voyage.terminer(equipe)
	_verifier(not equipe.est_en_chemin(), "Le trajet effacé, elle n'est plus en chemin")
	_egal(
		hub.call("scene_pour_equipe", equipe), GameConstants.TOWN_HUB,
		"…et c'est de nouveau son lieu qui décide : elle est dans une ville"
	)

	# --- 3. LA ROUTE N'EST PAS LA VILLE : pas de lit, de temple ni de coffre pendant le trajet. ---
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	Voyage.commencer(equipe, DefinitionsSites.get_site("cendregarde"), donjon)
	_verifier(GameState.reprendre_equipe(equipe), "On la reprend en main pour la jouer (le geste du hub)")
	_verifier(
		not GameState.equipe_active_est_en_ville(),
		"En chemin, l'équipe jouée n'a PAS les services de la ville"
	)
	_verifier(
		not GameState.get_personnages_a_l_auberge().has(equipe.membres[0]),
		"…et ses membres ne figurent pas dans la liste de l'auberge"
	)

	# ⭐ ET L'ÉCRAN LE DIT : la carte annonçait « Vous êtes à Cendregarde » pendant qu'on marchait vers les
	# cryptes (le lieu de l'équipe étant encore celui qu'elle a quitté), et surlignait ce lieu comme « vous
	# êtes ici ». Elle ne le dit plus — et elle nomme les deux bouts du chemin.
	var carte_route := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte_route)
	var label_lieu: Label = carte_route.find_child("LabelLieu", true, false)
	_verifier(
		label_lieu != null and label_lieu.text.contains("En route vers"),
		"La carte ne se dit pas « à » la ville qu'on vient de quitter : « %s »" % (
			label_lieu.text if label_lieu != null else "-"
		)
	)
	var marqueur_quitte: Button = carte_route.find_child("Marqueur_cendregarde", true, false)
	_verifier(
		marqueur_quitte != null and not marqueur_quitte.tooltip_text.contains("vous êtes ici"),
		"…et le lieu quitté n'est plus marqué « vous êtes ici » : « %s »" % (
			marqueur_quitte.tooltip_text if marqueur_quitte != null else "-"
		)
	)

	remove_child(carte_route)
	carte_route.free()
	remove_child(hub)
	hub.free()
	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()

	_fin("Une équipe en route se reprend sur la route, pas en ville")


## ==============================================================================
## L'EMBUSCADE D'UN ÉVÉNEMENT SCRIPTÉ
## ==============================================================================

## ⭐⭐ Demande de l'auteur (10 déc. 2026) : « si on peut désactiver les embuscades sur un évènement scripté ? ».
## Un événement écrit à la main sait ce qu'il raconte : l'embuscade y est un effet, pas une formalité du
## tirage. Le compte rendu porte la réponse jusqu'au combat — sans quoi l'écran de carte, qui ne voit que la
## table de rencontres, n'aurait aucun moyen de la connaître.
func test_l_embuscade_d_un_evenement() -> void:
	_debut("Un événement scripté peut refuser l'embuscade")

	_isoler_sauvegardes()
	var membres := _deux_guerriers()

	var guet := EvenementVoyage.new()
	guet.nom = "Guet en embuscade"
	guet.rencontre = FicheRencontre.new()

	var compte_rendu := Voyage.appliquer_evenement(guet, membres)
	_egal(compte_rendu.get("surprise_possible", null), true,
		"Sans rien dire, l'événement laisse l'embuscade possible")
	_verifier(compte_rendu.get("rencontre", null) != null, "…et son combat part bien avec lui")

	guet.surprise_possible = false
	compte_rendu = Voyage.appliquer_evenement(guet, membres)
	_egal(compte_rendu.get("surprise_possible", null), false,
		"…et à false, le combat qu'il déclenche ne surprendra personne")

	_rendre_les_sauvegardes()
	_fin("Un événement scripté peut refuser l'embuscade")


## ⭐⭐ LA TABLE DE LA NUIT D'UNE RÉGION (demande de l'auteur, 10 déc. 2026) : « pour les régions mettre une
## table pour les évènements nocturnes (ainsi on peut non seulement avoir une chance différente mais aussi une
## table différente la nuit!) ».
##
## ⚠️ ON MESURE, on ne recopie rien : la table est à NOUS, la chance est à 100 (chaque heure compte donc), et
## l'horloge est posée à une heure de nuit ou de jour. C'est ce qui rend le tirage déterministe — le hasard ne
## porte que sur la LIGNE, et chaque table n'en a qu'une.
func test_la_table_de_la_nuit() -> void:
	_debut("Une région peut déclarer une table de nuit, et c'est elle qu'on tire la nuit")

	_isoler_sauvegardes()

	var du_jour := EvenementVoyage.new()
	du_jour.id = "du_jour"
	du_jour.nom = "Du jour"
	du_jour.poids = 10
	var de_nuit := EvenementVoyage.new()
	de_nuit.id = "de_nuit"
	de_nuit.nom = "De nuit"
	de_nuit.poids = 10

	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.chance_evenement_par_heure = 100
	region.evenements = [du_jour] as Array[EvenementVoyage]

	var trois_heures := 3.0
	# ⚠️ Le nombre d'événements se compte en CRÉNEAUX d'une étape, jamais en heures (« un évènement toutes les
	# HEURES_PAR_ETAPE maximum », règle de l'auteur du 16 déc. 2026) — et la constante est LUE, pas recopiée.
	var creneaux := int(round(trois_heures / GameConstants.HEURES_PAR_ETAPE))
	var midi := TempsJeu.new(1, 12.0)
	var minuit := TempsJeu.new(1, 23.0)

	# ⚠️ LA PRÉMISSE : sans table de nuit, la nuit se comporte EXACTEMENT comme le jour.
	var veille := Voyage.tirer_evenements(trois_heures, region, minuit)
	_egal(veille.size(), creneaux, "La chance est à 100 : chaque créneau a son événement")
	for evenement in veille:
		_egal(evenement.id, "du_jour", "Sans table de nuit, la nuit tire la table du jour")

	# La table de nuit prend la main — et ne touche pas au jour.
	region.evenements_nuit = [de_nuit] as Array[EvenementVoyage]
	var la_nuit := region.get_evenements_du_moment(true)
	var le_jour := region.get_evenements_du_moment(false)
	_egal(la_nuit.size(), 1, "La nuit, c'est la table de nuit qui sert")
	_egal(la_nuit[0].id, "de_nuit", "…et c'est bien la sienne")
	_egal(le_jour.size(), 1, "Le jour, la table du jour est intacte")
	_egal(le_jour[0].id, "du_jour", "…et c'est toujours la sienne")

	region.chance_evenement_par_heure_nuit = 100
	for evenement in Voyage.tirer_evenements(trois_heures, region, minuit):
		_egal(evenement.id, "de_nuit", "Le trajet de nuit tire vraiment la table de nuit")
	for evenement in Voyage.tirer_evenements(trois_heures, region, midi):
		_egal(evenement.id, "du_jour", "…et le trajet de jour garde la sienne")

	# ⭐ LA CHANCE DE NUIT ABSOLUE : 0 = non renseignée (c'est le multiplicateur qui parle), une valeur = elle
	# seule décide. C'est la « chance différente » que l'auteur demandait, en plus de la table.
	region.chance_evenement_par_heure = 0
	region.multiplicateur_nuit = 1.0
	region.chance_evenement_par_heure_nuit = 100
	# ⚠️ Le NOMBRE d'événements n'est pas le sujet ici : c'est la TABLE et la CHANCE de nuit (le compte vit
	# plus haut, dans `creneaux`).
	_egal(Voyage.tirer_evenements(trois_heures, region, minuit).size(), creneaux, "La chance de nuit est ABSOLUE")
	_egal(Voyage.tirer_evenements(trois_heures, region, midi).size(), 0, "…et elle ne touche pas au jour")
	region.chance_evenement_par_heure_nuit = 0
	_egal(
		Voyage.tirer_evenements(trois_heures, region, minuit).size(), 0,
		"À 0 (non renseignée), la nuit retombe sur la chance du jour × le multiplicateur"
	)

	# ⚠️⚠️ ET UNE RÉGION QUI N'A QUE DES ÉVÉNEMENTS DE NUIT LES TIRE QUAND MÊME : un trajet de nuit ne doit pas
	# être muet parce que la table du jour est vide. C'est ce que la garde « table vide » du jour empêchait.
	var nocturne := FicheRegion.new()
	nocturne.id = "region_nocturne"
	nocturne.chance_evenement_par_heure = 100
	nocturne.evenements_nuit = [de_nuit] as Array[EvenementVoyage]
	_egal(
		Voyage.tirer_evenements(trois_heures, nocturne, minuit).size(), creneaux,
		"Une région qui n'a que des événements de nuit les tire la nuit"
	)
	_egal(Voyage.tirer_evenements(trois_heures, nocturne, midi).size(), 0, "…et n'a rien le jour")

	_rendre_les_sauvegardes()
	_fin("Une région peut déclarer une table de nuit, et c'est elle qu'on tire la nuit")


## ⭐⭐ UN LIEU DIT SI SON COMBAT PEUT SURPRENDRE (demande de l'auteur, 10 déc. 2026 : « j'ai encore eu la
## surprise (dans l'autre sens) sur l'évènement de la tombe. Je préfère que ce soit paramétrable (fouille de
## la tombe pas de surprise d'aucun côté, attaque sur la route surprise possible des deux côtés...) »).
##
## ⚠️ LA TOMBE EST UN SITE, PAS UN ÉVÉNEMENT (Resources/Sites/tombe_du_royaume.tres) : son combat part par
## « Ouvrir la tombe », et ce chemin-là ne lisait AUCUN drapeau — la surprise y était toujours possible, dans
## les deux sens. Le refus du lieu voyage maintenant avec la table en attente, comme celui d'un événement.
func test_la_surprise_d_un_lieu() -> void:
	_debut("Un lieu dit si son combat peut surprendre")

	_isoler_sauvegardes()
	var equipe := GameState.creer_equipe("Les Fossoyeurs")
	for perso in _deux_guerriers():
		GameState.guilde_personnages.append(perso)
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	var butin_avant := GameState.butin_en_attente
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	var tombe := FicheSite.new()
	tombe.id = "tombe_d_essai"
	tombe.nom = "Une tombe d'essai"
	tombe.verbe = "Ouvrir la tombe"
	tombe.rencontre = FicheRencontre.new()
	_egal(tombe.surprise_possible, true, "Par défaut, un lieu laisse la surprise possible")

	# ⚠️ ON PASSE PAR LE GESTE DU LIEU (« Ouvrir la tombe »), jamais par le combat directement : c'est ce
	# chemin-là qui ignorait le drapeau, et c'est donc lui qu'il faut voir obéir.
	tombe.surprise_possible = false
	carte.call("_agir_sur_le_point_d_interet", tombe)
	_egal(carte.get("_surprise_du_combat_en_attente"), false,
		"Le refus du lieu est retenu avec la table, jusqu'au clic sur « Combattre »")

	tombe.surprise_possible = true
	carte.call("_agir_sur_le_point_d_interet", tombe)
	_egal(carte.get("_surprise_du_combat_en_attente"), true,
		"…et quand le lieu l'accepte, la surprise reste possible des deux côtés")

	GameState.butin_en_attente = butin_avant
	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()
	_fin("Un lieu dit si son combat peut surprendre")

