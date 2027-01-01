extends Node

## LE VOYAGE HEXAGONAL (Engine/region/voyage.gd, FicheRegion, FicheTypeDeTerrain, FicheZoneDeVoyage).
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les régions d'essai sont montées ici, avec leur grille,
## leur coût de base et leurs biomes prêtés par le test. Les attentes se DÉDUISENT des règles :
##   • le chemin le moins coûteux en heures (Dijkstra sur `GrilleHexagonale.voisins`) ;
##   • une case infranchissable (coût 0 ou moins) n'est jamais traversée ;
##   • la durée est la somme des coûts d'ENTRÉE des cases du chemin ;
##   • une zone peinte change la table et la chance des cases qu'elle couvre, et une zone sans table laisse
##     la région parler.
## On éprouve le MÉCANISME, pas une carte précise : modifier les biomes, la grille ou les tables de la région
## ne fait pas tomber ces essais.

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


## Une région d'essai : grille bornée, coût d'entrée d'une case non peinte, aucun événement de région.
func _region(largeur: int, hauteur: int, cout: float) -> FicheRegion:
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.nom = "Région d'essai"
	region.largeur_grille = largeur
	region.hauteur_grille = hauteur
	region.cout_heures_par_case = cout
	region.chance_evenement_par_heure = 0
	return region


func _terrain(id: String, cout: float) -> FicheTypeDeTerrain:
	var biome := FicheTypeDeTerrain.new()
	biome.id = id
	biome.nom = id
	biome.cout_heures = cout
	return biome


func _site(id: String, case_visee: Vector2i) -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = id
	site.case_carte = case_visee
	return site


func _evenement(id: String) -> EvenementVoyage:
	var evenement := EvenementVoyage.new()
	evenement.id = id
	evenement.nom = id
	evenement.texte = id
	evenement.poids = 1
	return evenement


## ==============================================================================
## 1. LE CHEMIN ET SES COÛTS
## ==============================================================================

func test_le_chemin_evite_ce_qui_coute_cher_et_contourne_l_infranchissable() -> void:
	var titre := "Le chemin hexagonal évite ce qui coûte cher et contourne l'infranchissable"
	_debut(titre)

	var cout := 1.0
	var region := _region(6, 4, cout)
	var marecage := _terrain("marais", cout * 6.0)
	var montagne := _terrain("montagne", 0.0)
	region.biomes = [marecage, montagne] as Array[FicheTypeDeTerrain]

	# Un massif de marais (cher) en travers de la ligne droite entre (0,1) et (5,1).
	var traversee: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)]
	for case_visee in traversee:
		region.biomes_cases[case_visee] = 0
	var depart := Vector2i(0, 1)
	var arrivee := Vector2i(5, 1)

	var chemin := Voyage.chemin(region, depart, arrivee)
	_verifier(chemin.size() >= 2, "Un chemin relie le départ à l'arrivée (%d cases)" % chemin.size())
	if chemin.size() >= 2:
		_egal(chemin[0], depart, "Le chemin part de la case de départ")
		_egal(chemin[chemin.size() - 1], arrivee, "…et arrive à la case visée")
		for rang in range(1, chemin.size()):
			_egal(
				GrilleHexagonale.distance(chemin[rang - 1], chemin[rang]), 1,
				"Deux cases qui se suivent sur le chemin se touchent"
			)
			_verifier(
				region.est_franchissable(chemin[rang]),
				"Le chemin ne traverse que des cases franchissables (%s)" % chemin[rang]
			)
		_verifier(
			not chemin.any(func(c: Vector2i): return region.get_biome(c) == marecage),
			"Le chemin évite le marais, plus coûteux que le détour"
		)

	# Ce que coûterait la ligne droite, en traversant le marais : le détour doit être moins cher.
	var cout_droit := region.cout_de_case(arrivee)
	for case_visee in traversee:
		cout_droit += region.cout_de_case(case_visee)
	var duree := Voyage.duree_heures(region, depart, arrivee)
	_verifier(
		duree > 0.0 and duree < cout_droit,
		"Le détour (%.1f h) coûte moins que la ligne droite dans le marais (%.1f h)" % [duree, cout_droit]
	)
	_egal(duree, Voyage.cout_du_chemin(region, chemin), "La durée EST le coût du chemin rendu")

	# Un massif de MONTAGNES (coût nul = infranchissable) ferme le passage tant qu'il n'a pas de brèche.
	var monde_mure := _region(7, 7, 1.0)
	monde_mure.biomes = [montagne] as Array[FicheTypeDeTerrain]
	var ile := Vector2i(3, 3)
	for voisine in GrilleHexagonale.voisines(ile):
		monde_mure.biomes_cases[voisine] = 0
	_verifier(monde_mure.est_franchissable(ile), "La case centrale de l'île reste franchissable")
	_verifier(
		not Voyage.est_joignable(monde_mure, Vector2i(0, 0), ile),
		"Un anneau de montagnes isole le centre : aucune route"
	)
	_egal(
		Voyage.chemin(monde_mure, Vector2i(0, 0), ile).size(), 0,
		"…et le chemin rendu est vide"
	)
	# Une seule brèche dans l'anneau rouvre la route, et le chemin passe par elle.
	var breche: Vector2i = GrilleHexagonale.voisines(ile)[0]
	monde_mure.biomes_cases.erase(breche)
	_verifier(
		Voyage.est_joignable(monde_mure, Vector2i(0, 0), ile),
		"Une brèche dans l'anneau rouvre une route"
	)
	var chemin_ile := Voyage.chemin(monde_mure, Vector2i(0, 0), ile)
	_verifier(chemin_ile.has(breche), "Le chemin trouvé passe par la brèche")

	# Sur place, et hors de la grille
	_egal(
		Voyage.chemin(region, depart, depart).size(), 1,
		"Sur place, le chemin se réduit à la case où l'on est"
	)
	_egal(Voyage.duree_heures(region, depart, depart), 0.0, "…et ne coûte rien")
	_egal(
		Voyage.chemin(region, depart, Vector2i(99, 99)).size(), 0,
		"Une case hors de la grille n'a aucun chemin"
	)

	_fin(titre)


## ==============================================================================
## 2. LES ZONES PEINTES
## ==============================================================================

func test_une_zone_peinte_change_les_evenements_et_la_chance() -> void:
	var titre := "Une zone peinte change les rencontres et la chance des cases qu'elle couvre"
	_debut(titre)

	var region := _region(6, 4, 1.0)
	var de_la_region := _evenement("la_region_parle")
	var de_la_zone := _evenement("la_zone_parle")
	var de_la_zone_la_nuit := _evenement("la_zone_la_nuit")
	region.evenements = [de_la_region] as Array[EvenementVoyage]
	region.chance_evenement_par_heure = 100

	var zone := FicheZoneDeVoyage.new()
	zone.id = "bois_d_essai"
	zone.nom = "Les bois d'essai"
	zone.evenements = [de_la_zone] as Array[EvenementVoyage]
	zone.evenements_nuit = [de_la_zone_la_nuit] as Array[EvenementVoyage]
	zone.chance_evenement_par_heure = 100
	region.zones = [zone] as Array[FicheZoneDeVoyage]

	var dans_la_zone := Vector2i(2, 2)
	var hors_zone := Vector2i(4, 1)
	region.zones_cases = {dans_la_zone: 0}

	_egal(region.get_zone(dans_la_zone), zone, "La case peinte connaît sa zone")
	_egal(region.get_zone(hors_zone), null, "Une case non peinte n'a pas de zone")

	# LE JOUR : la table de la zone pour ses cases, celle de la région partout ailleurs.
	var table_zone := region.get_evenements_du_moment(false, dans_la_zone)
	_egal(table_zone.size(), 1, "La zone a sa table de jour")
	_egal(table_zone[0], de_la_zone, "…et c'est elle qui parle sur ses cases, pas la région")
	var table_ailleurs := region.get_evenements_du_moment(false, hors_zone)
	_egal(table_ailleurs.size(), 1, "Hors de la zone, la table de la région s'applique")
	_egal(table_ailleurs[0], de_la_region, "…avec SES événements")
	_egal(
		region.get_evenements_du_moment(false)[0], de_la_region,
		"Sans case (ou case sans zone), la région parle"
	)
	# LA NUIT : la zone a sa propre table de nuit.
	_egal(
		region.get_evenements_du_moment(true, dans_la_zone)[0], de_la_zone_la_nuit,
		"La nuit, la zone sert sa table de nuit"
	)

	# LE TIRAGE RÉEL : à 100 %, chaque créneau d'une étape tire dans la table de la CASE où marche l'équipe.
	# La cadence du créneau se LIT sur la région (heures_entre_evenements, défaut 4 h — voir FicheRegion).
	var etape := region.get_heures_par_creneau(false)
	var tires_dans_la_zone := Voyage.tirer_evenements(etape, region, null, dans_la_zone)
	_egal(tires_dans_la_zone.size(), 1, "À 100 %, une étape tire un événement")
	_egal(tires_dans_la_zone[0], de_la_zone, "…dans la table de la zone peinte")
	var tires_hors_zone := Voyage.tirer_evenements(etape, region, null, hors_zone)
	_egal(tires_hors_zone.size(), 1, "Une étape hors zone tire aussi")
	_egal(tires_hors_zone[0], de_la_region, "…mais dans la table de la région")

	# LA CHANCE DE LA ZONE remplace celle de la région sur ses cases.
	zone.chance_evenement_par_heure = 0
	_egal(
		region.get_chance_evenement_a(dans_la_zone, false), 0.0,
		"La chance déclarée par la zone remplace celle de la région"
	)
	_egal(
		region.get_chance_evenement_a(hors_zone, false), float(region.chance_evenement_par_heure),
		"Hors de la zone, la chance de la région s'applique"
	)
	# ⭐ La chance de NUIT est ABSOLUE elle aussi (plus de multiplicateur) : c'est le champ de nuit de la région.
	_egal(
		region.get_chance_evenement_a(hors_zone, true), float(region.chance_evenement_par_heure_nuit),
		"La nuit, la chance de la région est sa chance de nuit, sans multiplication"
	)
	_egal(
		Voyage.tirer_evenements(etape, region, null, dans_la_zone).size(), 0,
		"Chance nulle sur la zone : sa route est calme"
	)
	_verifier(
		Voyage.tirer_evenements(etape, region, null, hors_zone).size() > 0,
		"…même quand la région, elle, tire toujours"
	)

	# UNE ZONE SANS TABLE (ni chance propre) LAISSE LA RÉGION PARLER.
	zone.chance_evenement_par_heure = -1
	zone.evenements = [] as Array[EvenementVoyage]
	zone.evenements_nuit = [] as Array[EvenementVoyage]
	_egal(
		region.get_evenements_du_moment(false, dans_la_zone)[0], de_la_region,
		"Une zone sans événements laisse la région parler"
	)
	_egal(
		region.get_chance_evenement_a(dans_la_zone, false), float(region.chance_evenement_par_heure),
		"…et retombe sur la chance de la région"
	)

	_fin(titre)


## ==============================================================================
## 3. LE TRAJET SUR LA GRILLE
## ==============================================================================

func test_le_trajet_s_inscrit_en_cases_et_en_heures() -> void:
	var titre := "Le trajet s'inscrit sur l'équipe en cases et en heures"
	_debut(titre)

	var cout := 1.0
	var region := _region(8, 3, cout)
	var depart := _site("depart_essai", Vector2i(0, 1))
	var arrivee := _site("arrivee_essai", Vector2i(5, 1))
	# Les lieux appartiennent à la région (c'est elle qui porte leurs cases : voir FicheRegion.get_site).
	region.sites = [depart, arrivee] as Array[FicheSite]
	var equipe := PartyData.new()

	_verifier(Voyage.commencer(equipe, region, depart, arrivee), "Le trajet s'engage")
	_egal(equipe.voyage_depart_case, depart.case_carte, "La CASE de départ est notée")
	_egal(equipe.voyage_depart, depart.id, "Le lieu de départ aussi (pour le journal)")
	_egal(equipe.voyage_arrivee, arrivee.id, "La destination est notée")
	var attendu := Voyage.duree_heures(region, depart.case_carte, arrivee.case_carte)
	_egal(equipe.voyage_distance_totale, attendu, "Le coût total EST le coût du chemin, en heures")
	_egal(Voyage.get_heures_restantes(equipe, region), attendu, "…et il reste tout à marcher")
	_egal(
		Voyage.get_case_du_trajet(equipe, region, depart.case_carte), depart.case_carte,
		"Au départ, la case courante est celle du départ"
	)

	# UNE HEURE DE MARCHE (le coût d'une case) : l'équipe avance d'UNE case sur le chemin.
	var chemin_prevu := Voyage.chemin(region, depart.case_carte, arrivee.case_carte)
	_verifier(chemin_prevu.size() >= 3, "Le chemin d'essai fait plusieurs cases")
	if chemin_prevu.size() >= 3:
		Voyage.avancer(equipe, cout, region)
		_egal(
			Voyage.get_case_du_trajet(equipe, region, depart.case_carte), chemin_prevu[1],
			"Après une case payée, l'équipe est sur la case suivante du chemin"
		)
		_egal(
			Voyage.get_position_du_trajet(equipe, depart.case_carte, region),
			GrilleHexagonale.centre_en_pixels(chemin_prevu[1], region.taille_hex),
			"Le pion se dessine au CENTRE de cette case"
		)

	# Le reste du trajet : jamais plus que le total, et l'on finit sur la case d'arrivée.
	Voyage.avancer(equipe, attendu * 10.0, region)
	_egal(equipe.voyage_distance_parcourue, attendu, "Le parcouru ne dépasse jamais le total")
	_egal(Voyage.get_heures_restantes(equipe, region), 0.0, "Il ne reste plus rien à marcher")
	_egal(
		Voyage.get_case_du_trajet(equipe, region, depart.case_carte), arrivee.case_carte,
		"La case courante est alors l'arrivée"
	)

	Voyage.terminer(equipe)
	_verifier(not equipe.est_en_chemin(), "Terminer efface le trajet")
	_egal(equipe.voyage_depart_case, Voyage.SANS_CASE, "…y compris sa case de départ")
	_egal(equipe.voyage_distance_totale, 0.0, "…et son coût")

	# REFUS : on ne part ni vers sa propre case, ni à travers un terrain infranchissable.
	_verifier(
		not Voyage.commencer(equipe, region, depart, depart),
		"Pas de trajet vers la case où l'on se tient déjà"
	)
	var monde_bloque := _region(8, 3, 0.0) # coût nul = tout est infranchissable
	_verifier(
		not Voyage.commencer(equipe, monde_bloque, depart, arrivee),
		"Aucun trajet quand aucune case n'est franchissable"
	)

	_fin(titre)


## ==============================================================================
## 4. MARCHER JUSQU'À UN HEXAGONE NU (le geste du clic sur la carte)
## ==============================================================================

## Demande de l'auteur (7 jan. 2027) : « Le but c'est de déplacer l'équipe sur la carte en cliquant sur un
## hex? » Un hexagone nu n'est ni un lieu ni une porte : le trajet le vise par sa CASE
## (`PartyData.voyage_case_cible`), et l'arrivée pose l'équipe dessus (`PartyData.case_position`).
func test_on_marche_jusqu_a_un_hexagone_nu() -> void:
	var titre := "On marche jusqu'à un hexagone nu, et l'équipe s'y arrête"
	_debut(titre)

	# Un coût par case égal à une ÉTAPE : le trajet d'essai tient donc en plusieurs étapes.
	var cout := GameConstants.HEURES_PAR_CRENEAU
	var region := _region(9, 3, cout)
	var depart := _site("depart_essai", Vector2i(0, 1))
	region.sites = [depart] as Array[FicheSite]
	var equipe := PartyData.new()

	var cible := Vector2i(4, 1)
	_verifier(Voyage.commencer_vers_case(equipe, region, depart.case_carte, cible), "Le trajet vers une case s'engage")
	_egal(equipe.voyage_case_cible, cible, "La case visée est écrite sur l'équipe")
	_egal(equipe.voyage_arrivee, "", "…sans lieu d'arrivée (ce n'est pas un lieu)")
	_egal(equipe.voyage_porte_id, "", "…ni porte")
	_verifier(equipe.est_en_chemin(), "L'équipe est en chemin")
	_verifier(equipe.est_sur_la_route(), "…donc sur la route")
	_egal(
		equipe.voyage_distance_totale, Voyage.duree_heures(region, depart.case_carte, cible),
		"La durée est le coût du chemin jusqu'à la case"
	)

	# Le pion se lit sur le chemin : la case de départ, puis la case suivante.
	var chemin_prevu := Voyage.chemin(region, depart.case_carte, cible)
	_verifier(chemin_prevu.size() >= 2, "Le chemin vers la case fait plusieurs cases")
	_egal(
		Voyage.get_case_du_trajet(equipe, region, depart.case_carte), depart.case_carte,
		"Au départ, l'équipe est sur la case de départ"
	)
	Voyage.avancer(equipe, cout, region)
	if chemin_prevu.size() >= 2:
		_egal(
			Voyage.get_case_du_trajet(equipe, region, depart.case_carte), chemin_prevu[1],
			"Après une case payée, l'équipe avance sur le chemin de la case visée"
		)

	# EN CHEMIN, CLIQUER UNE AUTRE CASE RÉÉCRIT LA ROUTE (viser_une_case) depuis la case où l'on se tient.
	var ici := Voyage.get_case_du_trajet(equipe, region, depart.case_carte)
	var autre := Vector2i(0, 0)
	_verifier(Voyage.viser_une_case(equipe, depart.case_carte, autre, region), "En route, cliquer une autre case la vise")
	_egal(equipe.voyage_case_cible, autre, "La nouvelle case visée remplace l'ancienne")
	_egal(equipe.voyage_depart_case, ici, "…et la route repart de la case où l'on se tient")
	_egal(equipe.voyage_distance_parcourue, 0.0, "Le parcouru repart de zéro")
	_verifier(
		not Voyage.viser_une_case(equipe, depart.case_carte, ici, region),
		"Viser la case où l'on se tient déjà est refusé (pas de route de zéro pas)"
	)

	# L'ARRIVÉE : `terminer` efface la cible, et la case tenue s'inscrit sur l'équipe (case_position).
	Voyage.terminer(equipe)
	_verifier(not equipe.est_en_chemin(), "Terminer efface le trajet vers la case")
	_egal(equipe.voyage_case_cible, Voyage.SANS_CASE, "…y compris sa case visée")
	equipe.case_position = autre
	_verifier(equipe.est_sur_la_route(), "Posée sur un hexagone nu, l'équipe est sur la carte")
	_verifier(not equipe.est_en_chemin(), "…sans être en chemin pour autant")
	equipe.case_position = Vector2i(-1, -1)
	_verifier(not equipe.est_sur_la_route(), "Sans case tenue, ni porte ni trajet : elle est à un lieu")

	# REFUS : la case où l'on se tient, et une case infranchissable.
	_verifier(
		not Voyage.commencer_vers_case(equipe, region, depart.case_carte, depart.case_carte),
		"Pas de trajet vers la case où l'on se tient déjà"
	)
	var monde_bloque := _region(9, 3, 0.0)
	_verifier(
		not Voyage.commencer_vers_case(equipe, monde_bloque, depart.case_carte, cible),
		"Aucun trajet vers une case quand tout est infranchissable"
	)

	_fin(titre)


## ==============================================================================
## 5. LE CLIC SUR LA CARTE (l'écran : WorldMap + GrilleDeCarteRegionale)
## ==============================================================================

func _nettoyer_ecran(carte: Node) -> void:
	if is_instance_valid(carte):
		remove_child(carte)
		carte.free()


## ⭐⭐⭐ Demande de l'auteur (7 jan. 2027) : voir la grille hexagonale sur la carte régionale, et déplacer
## l'équipe en cliquant sur un hexagone — plus de bouton « Voyager vers ».
##
## L'écran est monté sur une RÉGION D'ESSAI (aucune donnée du catalogue n'est recopiée ni supposée), et les
## trois chemins d'écriture sont redirigés avant tout geste qui sauvegarde (convention du projet).
func test_cliquer_un_hexagone_met_l_equipe_en_route() -> void:
	var titre := "Cliquer un hexagone sur la carte met l'équipe en route, et la grille dessine le chemin"
	_debut(titre)
	SocleDuProjet.rendre()

	# Le coût par case vaut une ÉTAPE : un trajet de plusieurs cases ne se finit pas en une seule étape.
	var cout := GameConstants.HEURES_PAR_CRENEAU
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.nom = "Région d'essai"
	region.largeur_grille = 10
	region.hauteur_grille = 3
	region.cout_heures_par_case = cout
	region.chance_evenement_par_heure = 0
	var depart := _site("depart_essai", Vector2i(0, 1))
	var autre_lieu := _site("autre_lieu_essai", Vector2i(8, 1))
	region.sites = [depart, autre_lieu] as Array[FicheSite]

	# ⚠️ LES CHEMINS D'ÉCRITURE SONT REDIRIGÉS AVANT TOUT GESTE (règle du projet).
	GameState.region = region
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"

	var equipe: PartyData = GameState.creer_equipe("Les Marcheurs")
	var fiche := FicheEntite.new()
	fiche.nom = "Marcheur"
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, depart)
	GameState.site_actuel = depart

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# ── 1. LA GRILLE HEXAGONALE EST LÀ, ET DESSINÉE ──
	var grille := carte.get("grille") as GrilleDeCarteRegionale
	_verifier(grille != null, "La carte porte son calque de grille hexagonale (ZoneCarte/Grille)")
	if grille != null:
		_egal(grille.region, region, "La grille dessine la région affichée")
		_verifier(grille.carte == carte, "…et se cale sur la carte pour ses conversions")
		var zone: Control = carte.get("zone_carte")
		_verifier(
			zone != null and zone.get_node_or_null("Grille") == grille,
			"…entre l'image de fond et les marqueurs"
		)
		_verifier(
			grille.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"La grille ne prend aucun clic : le clic sur la carte reste au geste de déplacement"
		)

	# ── 2. LE SURVOL PRÉVISUALISE LE CHEMIN (sans déplacer personne) ──
	var case_loin := Vector2i(4, 1)
	carte.set("_case_survolee", case_loin)
	carte.call("_rafraichir_la_grille")
	_verifier(not equipe.est_en_chemin(), "Le survol ne met personne en route")
	if grille != null:
		_egal(grille.case_survolee, case_loin, "La case survolée est transmise à la grille")
		var chemin_survole: Array = grille.chemin_survole
		_verifier(
			chemin_survole.size() >= 2 and chemin_survole[0] == depart.case_carte
				and chemin_survole[chemin_survole.size() - 1] == case_loin,
			"Le chemin prévisualisé va de la case de l'équipe à la case survolée (%d cases)" % chemin_survole.size()
		)

	# ── 3. CLIQUER UN HEXAGONE NU MET L'ÉQUIPE EN ROUTE VERS CETTE CASE ──
	carte.set("_case_survolee", Voyage.SANS_CASE)
	carte.call("_aller_a_la_case", case_loin)
	_verifier(equipe.est_en_chemin(), "Cliquer un hexagone nu met l'équipe en route")
	_egal(equipe.voyage_case_cible, case_loin, "…vers cette case (PartyData.voyage_case_cible)")
	_egal(equipe.voyage_arrivee, "", "…sans lieu ni porte : c'est un hexagone nu")
	var bouton := carte.get("bouton_action") as Button
	if bouton != null and carte.get("_combat_en_attente") == null:
		_verifier(
			bouton.text.find("Voyager") == -1,
			"En route, le bouton d'action ne dit plus « Voyager vers » (il dit : « %s »)" % bouton.text
		)

	# ── 4. EN ROUTE, CLIQUER UNE AUTRE CASE RÉÉCRIT LA ROUTE ──
	var case_revisee := Vector2i(1, 2)
	carte.call("_aller_a_la_case", case_revisee)
	_egal(equipe.voyage_case_cible, case_revisee, "En route, cliquer une autre case réécrit la destination")

	# ── 5. L'ARRIVÉE : L'ÉQUIPE SE POSE SUR L'HEXAGONE, HORS DE TOUT LIEU ──
	# ⭐⭐⭐ Le déplacement est FLUIDE depuis le 8 jan. 2027 : plus d'étape à presser, le temps réel de l'écran
	# fait marcher le pion (GameConstants.SECONDES_PAR_HEURE_DE_MARCHE secondes par heure de jeu).
	var tours := 0
	var pas := GameConstants.SECONDES_PAR_HEURE_DE_MARCHE / 4.0
	while equipe.est_en_chemin() and tours < 4000:
		carte.call("avancer_le_deplacement", pas)
		tours += 1
	_verifier(not equipe.est_en_chemin(), "La route finit par s'achever")
	_verifier(equipe.case_position != Vector2i(-1, -1), "L'équipe s'arrête sur une case de la carte (case_position)")
	_verifier(equipe.est_sur_la_route(), "…et le jeu la sait sur la carte, pas dans un lieu")
	_egal(GameState.site_actuel, null, "Elle n'est à aucun lieu (aucun service ne s'ouvre)")
	_verifier(carte.call("_case_de_l_equipe") == equipe.case_position, "La carte la situe sur sa case")
	var label_lieu := carte.get("label_lieu") as Label
	_verifier(
		label_lieu != null and label_lieu.text.contains(str(equipe.case_position.x)),
		"Le panneau dit où l'équipe se tient sur la carte (il dit : « %s »)" % (label_lieu.text if label_lieu != null else "-")
	)
	if bouton != null:
		_verifier(
			bouton.disabled and bouton.text.find("Voyager") == -1,
			"Sur un hexagone nu, le bouton d'action est grisé et n'invite plus à voyager (il dit : « %s »)" % bouton.text
		)

	# ── 6. CLIQUER UN LIEU LE MET EN ROUTE VERS SA CASE (plus de simple sélection) ──
	carte.call("_aller_a_la_case", autre_lieu.case_carte)
	var vers_lieu := (
		(equipe.est_en_chemin() and equipe.voyage_arrivee == autre_lieu.id)
		or GameState.site_actuel == autre_lieu
	)
	_verifier(vers_lieu, "Cliquer la case d'un lieu met en route vers ce lieu")
	_verifier(
		GameState.site_actuel == autre_lieu or equipe.voyage_arrivee == autre_lieu.id,
		"…en le visant par son identifiant"
	)

	_nettoyer_ecran(carte)
	_fin(titre)


## ==============================================================================
## 6. LE PION GLISSE EN CONTINU, RALENTI PAR LE COÛT DES CASES, ET LE CLIC DROIT L'ARRÊTE
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur (8 janvier 2027) : « fluidifier le déplacement (dans le style du plateau tactique, on
## clique, l'icône se déplace progressivement ... le déplacement du pion ralentit sur un hex plus difficile à
## traverser, commence par 3 s/heure pour voir) » et « un clic droit stoppe le déplacement actuel de l'équipe là
## où elle est arrivée (afin de pouvoir camper changer d'avis à tout moment?) ».
##
## Ce que ce test de MOTEUR verrouille (aucune valeur de catalogue recopiée) :
##   • la position du pion est CONTINUE : elle quitte le centre de la case de départ, passe entre deux centres à
##     mi-coût, et atteint le centre de l'arrivée au bout du coût total ;
##   • le passage d'une case se paie à SON coût : le marais (quatre fois plus cher ici) ne se traverse pas au même
##     rythme que la plaine — le pion y est ralenti d'autant ;
##   • get_position_exacte dit où le pion se tient entre deux cases (case quittée, case abordée, fraction payée) ;
##   • une HALTE ne le déplace pas d'un pixel et ne change pas le temps restant ; reprendre la même destination,
##     ou rebrousser chemin, repart de ce point exact (temps restant identique / portion d'arête seulement).
func test_le_pion_glisse_en_continu_et_ralentit_sur_un_hex_cher() -> void:
	var titre := "Le pion glisse en continu sur le chemin, ralentit sur un hex cher, et une halte le laisse au point exact"
	_debut(titre)

	var cout_plaine := 2.0
	var cout_marais := cout_plaine * 4.0
	var region := _region(5, 1, cout_plaine)
	var marais := _terrain("marais", cout_marais)
	region.biomes = [marais] as Array[FicheTypeDeTerrain]
	var case_marais := Vector2i(2, 0)
	region.biomes_cases[case_marais] = 0
	var depart := _site("depart_essai", Vector2i(0, 0))
	var arrivee := _site("arrivee_essai", Vector2i(4, 0))
	region.sites = [depart, arrivee] as Array[FicheSite]

	var equipe := PartyData.new()
	_verifier(Voyage.commencer(equipe, region, depart, arrivee), "Le trajet démarre")
	var chemin := Voyage.chemin(region, depart.case_carte, arrivee.case_carte)
	_egal(chemin.size(), 5, "Le chemin traverse la ligne : cinq cases")
	if chemin.size() != 5:
		_fin(titre)
		return
	var centre := func(case_visee: Vector2i) -> Vector2:
		return GrilleHexagonale.centre_en_pixels(case_visee, region.taille_hex)

	# 1. AU DÉPART : le pion est au centre de la case de départ.
	equipe.voyage_distance_parcourue = 0.0
	_verifier(
		Voyage.get_position_du_trajet(equipe, depart.case_carte, region).distance_to(centre.call(chemin[0])) < 0.01,
		"Au départ, le pion est au centre de la case de départ"
	)

	# 2. EN CONTINU : à mi-coût d'une case, le pion est À MI-CHEMIN ENTRE DEUX CENTRES (pas par sauts de case).
	equipe.voyage_distance_parcourue = cout_plaine * 0.5
	var milieu_attendu: Vector2 = (centre.call(chemin[0]) as Vector2).lerp(centre.call(chemin[1]), 0.5)
	var milieu: Vector2 = Voyage.get_position_du_trajet(equipe, depart.case_carte, region)
	_verifier(
		milieu.distance_to(milieu_attendu) < 0.01,
		"À mi-coût, le pion est à mi-chemin entre deux centres (%.2f px d'écart)" % milieu.distance_to(milieu_attendu)
	)
	_verifier(
		milieu.distance_to(centre.call(chemin[0])) > 1.0 and milieu.distance_to(centre.call(chemin[1])) > 1.0,
		"…il n'est au centre d'AUCUNE des deux cases : le pion glisse"
	)
	# ⭐⭐⭐ `get_position_exacte` dit où le pion se tient ENTRE DEUX CASES : la case quittée, la case abordée, et la
	# fraction déjà payée de l'entrée de celle-ci. C'est ce que la halte lit pour rester sur place.
	var exact := Voyage.get_position_exacte(equipe, region, depart.case_carte)
	_egal(exact["de"], chemin[0], "À mi-coût, la case quittée est la case de départ")
	_egal(exact["vers"], chemin[1], "…et la case abordée est la suivante du chemin")
	_verifier(
		absf(float(exact["fraction"]) - 0.5) < 0.001,
		"…avec la moitié de son entrée déjà payée (fraction %.2f)" % float(exact["fraction"])
	)
	# ⭐⭐⭐ LA HALTE EXACTE : poser `halte` ne change NI la position NI le temps restant — ils sont relus tels quels.
	var restant_avant := Voyage.get_heures_restantes(equipe, region)
	equipe.halte = true
	_verifier(equipe.est_en_halte(), "En halte, l'équipe est arrêtée sur sa route")
	_verifier(not equipe.marche_en_cours(), "…et sa marche n'avance plus")
	_verifier(
		Voyage.get_position_du_trajet(equipe, depart.case_carte, region).distance_to(milieu) < 0.01,
		"La halte ne déplace pas le pion d'un pixel : il reste entre deux cases"
	)
	_egal(
		Voyage.get_heures_restantes(equipe, region), restant_avant,
		"…et le temps restant est exactement celui qui restait"
	)

	# 3. LE COÛT RALENTIT LE PION : traverser le marais paie cout_marais heures, la plaine voisine cout_plaine.
	_egal(
		Voyage.duree_heures(region, chemin[1], chemin[2]), cout_marais,
		"La traversée du marais coûte le coût du biome (%.1f h)" % cout_marais
	)
	_egal(
		Voyage.duree_heures(region, chemin[0], chemin[1]), cout_plaine,
		"…et celle de la plaine voisine, le coût de la plaine (%.1f h)" % cout_plaine
	)
	# Le pion n'a fait qu'un quart du marais quand il a déjà payé une case de plaine entière.
	equipe.voyage_distance_parcourue = cout_plaine + cout_marais * 0.25
	var quart_marais_attendu: Vector2 = (centre.call(chemin[1]) as Vector2).lerp(centre.call(chemin[2]), 0.25)
	var quart_marais: Vector2 = Voyage.get_position_du_trajet(equipe, depart.case_carte, region)
	_verifier(
		quart_marais.distance_to(quart_marais_attendu) < 0.01,
		"Après le quart du coût du marais, le pion n'a fait qu'un quart du trajet d'une case"
	)
	var exact_marais := Voyage.get_position_exacte(equipe, region, depart.case_carte)
	_egal(exact_marais["de"], chemin[1], "À un quart du marais, la case quittée est la plaine (1,0)")
	_egal(exact_marais["vers"], chemin[2], "…et la case abordée est le marais")
	_verifier(
		absf(float(exact_marais["fraction"]) - 0.25) < 0.001,
		"…avec un quart du coût du marais déjà payé (fraction %.2f)" % float(exact_marais["fraction"])
	)

	# 4. ⭐⭐⭐ CHANGER DE DESTINATION DEPUIS UN POINT EXACT (une halte) : la nouvelle route repart de ce point, en
	# payant ce qui reste de la case abordée — ou la portion d'arête déjà traversée si l'on rebrousse chemin.
	# a) Reprendre la MÊME destination : le temps restant est exactement celui qui restait (aucun saut de case ne
	#    vole ni n'ajoute de temps de marche).
	var restant_au_quart := Voyage.get_heures_restantes(equipe, region)
	_verifier(
		Voyage.viser_un_lieu(equipe, depart.case_carte, arrivee, region),
		"En halte, viser la destination qu'on visait déjà reprend la route"
	)
	_verifier(not equipe.halte, "…et lève la halte : la marche repart")
	_verifier(
		absf(Voyage.get_heures_restantes(equipe, region) - restant_au_quart) < 0.001,
		"Le temps restant est resté le même (%.2f h) : le temps total d'un trajet ne dépend pas des arrêts"
			% Voyage.get_heures_restantes(equipe, region)
	)
	_verifier(
		Voyage.get_position_du_trajet(equipe, depart.case_carte, region).distance_to(quart_marais) < 0.01,
		"…et le pion n'a pas bougé d'un pixel : il repart du quart du marais où il était"
	)
	# b) Rebrousser chemin jusqu'à la case quittée : on ne paie que la portion d'arête déjà parcourue
	#    (fraction × coût de la case quittée).
	equipe.halte = true
	_verifier(
		Voyage.viser_une_case(equipe, depart.case_carte, chemin[1], region),
		"En halte, viser la case quittée fait rebrousser chemin depuis le point exact"
	)
	_verifier(
		absf(Voyage.get_heures_restantes(equipe, region) - 0.25 * cout_plaine) < 0.001,
		"Rebrousser chemin ne coûte que la portion d'arête déjà traversée (%.2f h pour %.2f h attendues)"
			% [Voyage.get_heures_restantes(equipe, region), 0.25 * cout_plaine]
	)
	_verifier(
		Voyage.get_position_du_trajet(equipe, depart.case_carte, region).distance_to(quart_marais) < 0.01,
		"…et le pion repart toujours du même point, sans saut de case"
	)

	# 5. AU BOUT DU COÛT TOTAL : le pion est exactement au centre de la case d'arrivée.
	var autre := PartyData.new()
	Voyage.commencer(autre, region, depart, arrivee)
	autre.voyage_distance_parcourue = autre.voyage_distance_totale
	_verifier(
		Voyage.get_position_du_trajet(autre, depart.case_carte, region).distance_to(centre.call(chemin[4])) < 0.01,
		"Au bout du trajet, le pion est au centre de la case d'arrivée"
	)

	_fin(titre)


## ⭐⭐⭐ Demande de l'auteur (8 janvier 2027) : « le déplacement du pion ralentit sur un hex plus difficile à
## traverser, commence par 3 s/heure pour voir » et « un clic droit stoppe le déplacement actuel de l'équipe là où
## elle est arrivée (afin de pouvoir camper changer d'avis à tout moment?) ».
##
## Ce test d'ÉCRAN mesure les promesses sur la carte réelle : à SECONDES_PAR_HEURE_DE_MARCHE secondes par heure de
## jeu, le pion traverse une plaine quatre fois plus vite qu'un marais quatre fois plus cher ; et le clic droit
## SUSPEND la marche À LA POSITION EXACTE du pion (entre deux cases s'il y est, ici au quart du marais) — le
## bouton d'action propose alors « Reprendre la marche », qui repart de ce point sans rien voler ni ajouter.
func test_le_pion_ralentit_sur_un_hex_cher_et_le_clic_droit_l_arrete() -> void:
	var titre := "Le pion ralentit sur un hex cher, et le clic droit le met en halte exacte avant de reprendre"
	_debut(titre)
	SocleDuProjet.rendre()

	var cout_plaine := 1.0
	var cout_marais := cout_plaine * 4.0
	# ⚠️ UNE SEULE RANGÉE : le marais est alors INCONTOURNABLE (sur plusieurs rangées, le chemin le moins coûteux
	# le contournerait — c'est la règle du chemin hexagonal, et un essai de ralentissement ne doit pas la subir).
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.nom = "Région d'essai"
	region.largeur_grille = 6
	region.hauteur_grille = 1
	region.cout_heures_par_case = cout_plaine
	region.chance_evenement_par_heure = 0
	var marais := _terrain("marais", cout_marais)
	region.biomes = [marais] as Array[FicheTypeDeTerrain]
	region.biomes_cases[Vector2i(2, 0)] = 0
	var depart := _site("depart_essai", Vector2i(0, 0))
	region.sites = [depart] as Array[FicheSite]

	# ⚠️ LES CHEMINS D'ÉCRITURE SONT REDIRIGÉS AVANT TOUT GESTE (règle du projet).
	GameState.region = region
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"

	var equipe: PartyData = GameState.creer_equipe("Les Ralentis")
	var fiche := FicheEntite.new()
	fiche.nom = "Marcheur"
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, depart)
	GameState.site_actuel = depart

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var cadence := GameConstants.SECONDES_PAR_HEURE_DE_MARCHE

	var position0: Vector2 = carte.call("_position_de_l_equipe") as Vector2
	carte.call("_aller_a_la_case", Vector2i(4, 0))
	_verifier(equipe.est_en_chemin(), "Cliquer un hexagone met l'équipe en route")

	# 1. UNE HEURE DE MARCHE EN PLAINE = cout_plaine × SECONDES_PAR_HEURE_DE_MARCHE secondes : la case (1,0) est
	#    traversée et le pion se tient au centre de la case (1,0).
	carte.call("avancer_le_deplacement", cadence * cout_plaine)
	var position1: Vector2 = carte.call("_position_de_l_equipe") as Vector2
	var pas_plaine := position1.distance_to(position0)
	_verifier(pas_plaine > 1.0, "Le pion s'est déplacé dans la plaine (%.1f px)" % pas_plaine)
	_egal(
		carte.call("_case_de_l_equipe"), Vector2i(1, 0),
		"Une heure de jeu plus tard, le pion a traversé la case de plaine (1,0)"
	)

	# 2. LE MÊME TEMPS RÉEL DANS LE MARAIS : le pion n'a fait que le quart de la case (cout_plaine / cout_marais).
	carte.call("avancer_le_deplacement", cadence * cout_plaine)
	var position2: Vector2 = carte.call("_position_de_l_equipe") as Vector2
	var pas_marais := position2.distance_to(position1)
	_egal(
		carte.call("_case_de_l_equipe"), Vector2i(1, 0),
		"…dans le marais (quatre fois plus cher), il n'a pas encore quitté la case (1,0)"
	)
	_verifier(
		pas_marais > 0.5 and pas_marais < pas_plaine * 0.5,
		"…et il a avancé bien moins vite que dans la plaine (%.1f px contre %.1f px)" % [pas_marais, pas_plaine]
	)
	_verifier(
		absf(pas_marais / pas_plaine - cout_plaine / cout_marais) < 0.05,
		"…à proportion des coûts : rapport mesuré %.2f pour %.2f attendu"
			% [pas_marais / pas_plaine, cout_plaine / cout_marais]
	)

	# 3. ⭐⭐⭐ LE CLIC DROIT SUSPEND LA MARCHE SUR PLACE — POSITION EXACTE : au quart du marais, le pion reste entre
	#    les cases (1,0) et (2,0), là où il se trouve ; il ne saute sur aucune case.
	var clic_droit := InputEventMouseButton.new()
	clic_droit.button_index = MOUSE_BUTTON_RIGHT
	clic_droit.pressed = true
	var minutes_avant_halte := GameState.temps.get_minutes_totales()
	carte.call("_on_zone_carte_clic", clic_droit)
	_verifier(equipe.est_en_halte(), "Le clic droit met la marche en halte")
	_verifier(equipe.est_en_chemin(), "…sans effacer la route : elle reste inscrite sur l'équipe")
	_verifier(not equipe.marche_en_cours(), "…mais la marche n'avance plus")
	_verifier(equipe.est_sur_la_route(), "L'équipe reste sur la carte, à l'endroit où le pion s'est arrêté")
	_egal(equipe.case_position, Vector2i(1, 0), "…sa case d'ancrage est la dernière case atteinte, (1,0)")
	var position_halte: Vector2 = carte.call("_position_de_l_equipe") as Vector2
	_verifier(
		position_halte.distance_to(position2) < 0.01,
		"Le pion n'a pas sauté de case : il est resté exactement où il était (%.2f px d'écart)"
			% position_halte.distance_to(position2)
	)
	var exact := Voyage.get_position_exacte(equipe, region, depart.case_carte)
	_egal(exact["de"], Vector2i(1, 0), "Il est entre la case (1,0)")
	_egal(exact["vers"], Vector2i(2, 0), "…et le marais (2,0)")
	_verifier(
		absf(float(exact["fraction"]) - cout_plaine / cout_marais) < 0.01,
		"…au quart du coût du marais (fraction %.2f)" % float(exact["fraction"])
	)
	_egal(
		GameState.temps.get_minutes_totales(), minutes_avant_halte,
		"Le clic droit lui-même ne consomme pas de temps"
	)
	# En halte, ni le temps ni le pion ne bougent, même si des secondes s'écoulent.
	var heure_arretee := GameState.temps.heure
	carte.call("avancer_le_deplacement", cadence * cout_marais)
	_egal(GameState.temps.heure, heure_arretee, "En halte, le temps ne coule plus")
	var position_toujours: Vector2 = carte.call("_position_de_l_equipe") as Vector2
	_verifier(position_toujours.distance_to(position_halte) < 0.01, "…et le pion ne bouge plus")
	var journal := carte.find_child("JournalVoyage", true, false) as Label
	_verifier(
		journal != null and journal.text.contains("interrompez"),
		"Le journal dit l'arrêt : %s" % (journal.text if journal != null else "-")
	)
	var bouton_action := carte.find_child("BtnAction", true, false) as Button
	_verifier(
		bouton_action != null
			and bouton_action.text == Traduction.texte("CARTE_ETAT_DU_BOUTON_D_ACTION_TEXT_REPRENDRE"),
		"…et le bouton d'action propose de reprendre la marche (« %s »)"
			% (bouton_action.text if bouton_action != null else "-")
	)

	# 4. ⭐⭐⭐ REPRENDRE LA MARCHE : elle repart du point EXACT, sans saut, avec le temps qui restait.
	if bouton_action != null:
		var restant_halte := Voyage.get_heures_restantes(equipe, region)
		bouton_action.pressed.emit()
		_verifier(not equipe.est_en_halte(), "Le bouton d'action reprend la marche")
		_verifier(equipe.marche_en_cours(), "…elle avance de nouveau")
		_verifier(
			absf(Voyage.get_heures_restantes(equipe, region) - restant_halte) < 0.001,
			"…avec exactement le temps qui restait (%.2f h)" % Voyage.get_heures_restantes(equipe, region)
		)
		var minutes_reprise := GameState.temps.get_minutes_totales()
		carte.call("avancer_le_deplacement", cadence * cout_marais * 0.50)
		var position_reprise: Vector2 = carte.call("_position_de_l_equipe") as Vector2
		_verifier(
			position_reprise.distance_to(position_halte) > 0.5,
			"Le pion repart du point où il s'était arrêté (%.1f px)" % position_reprise.distance_to(position_halte)
		)
		_verifier(
			absf((GameState.temps.get_minutes_totales() - minutes_reprise) / 60.0 - cout_marais * 0.50) < 0.01,
			"…et l'horloge repart aussi (%.2f h pour %.2f h de marche)"
				% [(GameState.temps.get_minutes_totales() - minutes_reprise) / 60.0, cout_marais * 0.50]
		)

	_nettoyer_ecran(carte)
	_fin(titre)
