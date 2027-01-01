extends Node

## LES EFFETS À DURÉE EN TOURS SUR LA CARTE : UNE ÉTAPE DE ROUTE = 60 × HEURES TOURS.
## (voir worldmap.avancer_le_deplacement, FicheEntite.avancer_le_temps et GameState.get_avertissement_des_effets_en_tours)
##
## Ce que ce fichier verrouille :
##  • la marche compte ses tours (`FicheEntite.tours_de_duree`) : un effet néfaste à durée en tours qui tient
##    dans le créneau annoncé s'achève en chemin et ses tics tombent (les dégâts poison/continus s'appliquent) ;
##  • un effet plus long que le créneau survit, avec ses tours restants diminués d'autant ;
##  • un état converti en minutes à la fin d'un combat ne mord que ses minutes restantes — jamais 240 fois ;
##  • `GameState.get_avertissement_des_effets_en_tours` annonce les effets NÉFASTES qui vont s'achever (et
##    rien des longs ni des positifs) ;
##  • sur la carte, le départ de la marche ouvre l'avertissement SANS faire marcher tant qu'il n'est pas
##    confirmé ; une fois confirmé, la marche fluide consomme le temps réel et son journal raconte les effets.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : l'état est trouvé PAR SA PROPRIÉTÉ et la source est montée ici.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers user://sauvegardes_test (slot 8).

const DOSSIER_ESSAI: String = "user://test_tmp/effets_en_tours_sur_la_carte"

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	var dossier := DirAccess.open(DOSSIER_ESSAI)
	if dossier == null:
		DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		print("    ✗ %s" % message)
	push_error("%s : %d vérification(s) en échec" % [nom_test, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _isoler() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test effets en tours sur la carte"
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	GameState.reinitialiser_partie()


## L'état du catalogue qui inflige des dégâts à CHAQUE TOUR — trouvé par sa propriété, jamais par son id.
## Le créneau d'une région neuve, LU sur sa fiche (`FicheRegion.get_heures_par_creneau`) : depuis le 8 jan. 2027
## la cadence est une donnée de la région, plus une constante en dur.
func _un_creneau() -> float:
	var region := FicheRegion.new()
	return region.get_heures_par_creneau(false)


func _etat_qui_mord() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut == null or float(statut.periode_heures) > 0.0:
			continue
		for effet: EffetCapacite in statut.effets:
			if effet != null and effet.declencher_chaque_tour \
					and effet.type == GameConstants.Effect.DAMAGE:
				return statut
	return null


## Un état POSITIF du catalogue (une bénédiction, une régénération) — pour vérifier qu'il ne prévient pas.
func _etat_positif() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut != null and statut.positif and not statut.reserve_aux_morts \
				and float(statut.periode_heures) <= 0.0:
			return statut
	return null


## La source d'essai : elle pose `statut` pour `duree_tours` tours et, si `formule` est donnée, impose ses
## dégâts par tour. C'est NOTRE montage : rien n'est recopié du catalogue.
func _source_d_etat(statut: Statut, duree_tours: int, formule: String = "") -> EffetCapacite:
	var source := EffetCapacite.new()
	source.type = GameConstants.Effect.STATUT
	source.statuts_infliges = PackedStringArray([statut.id])
	source.duree_type = GameConstants.EffectDuration.ROUNDS
	source.duree_tours = duree_tours
	if not formule.is_empty():
		source.formule_de_l_etat = formule
		source.remplacer_le_type_de_degats_de_l_etat = true
		source.type_degats_de_l_etat = GameConstants.TypeDegats.FROID
	return source


func _un_membre(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 100000
	fiche.pv_actuels = 100000
	fiche.force = 10
	fiche.dexterite = 10
	fiche.constitution = 10
	fiche.intelligence = 10
	fiche.sagesse = 10
	fiche.chance = 10
	return fiche


func _une_equipe(membre: FicheEntite) -> PartyData:
	var equipe := GameState.creer_equipe("Les Marcheurs")
	GameState.guilde_personnages.append(membre)
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	return equipe


func _logs_contiennent(logs: Array[String], texte: String) -> bool:
	for ligne in logs:
		if str(ligne).contains(texte):
			return true
	return false


## ==============================================================================
## 1. L'ÉTAPE DE ROUTE COMPTE SES TOURS
## ==============================================================================

func test_une_etape_de_route_compte_ses_tours() -> void:
	var titre := "Une étape de route compte ses tours : l'effet en tours s'achève, mord et se raconte"
	_debut(titre)
	var rongeant := _etat_qui_mord()
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_fin(titre)
		return

	var tours_etape := FicheEntite.tours_de_duree(_un_creneau())
	_verifier(tours_etape > 1, "Une étape de route vaut plusieurs tours (%d)" % tours_etape)
	var duree := maxi(1, tours_etape / 2)
	var degats := 4

	# 1. Un effet dont la durée tient dans l'étape : il mord une fois par tour de sa durée, puis se dissipe.
	var marcheur := _un_membre("Marcheur")
	var source := _source_d_etat(rongeant, duree, str(degats))
	marcheur.appliquer_statut(rongeant.id, -1, "Plaie d'essai", source, false, 0, true)
	_egal(int(marcheur.etats_actifs[0].get("tours_restants", 0)), duree,
		"L'effet part avec sa durée en tours")
	var pv_avant := marcheur.pv_actuels
	var logs := marcheur.avancer_le_temps(_un_creneau(), tours_etape)
	_egal(marcheur.pv_actuels, pv_avant - degats * duree,
		"L'étape décompte la durée en tours : %d tic·s de %d dégâts" % [duree, degats])
	_verifier(not marcheur.a_le_statut(rongeant.id), "L'effet s'achève pendant l'étape")
	var phrase_tic := Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_SUBIT_DEGATS") % [
		marcheur.nom, degats, "Plaie d'essai"
	]
	_verifier(_logs_contiennent(logs, phrase_tic),
		"Le journal de la marche raconte le tic : « %s »" % phrase_tic)
	# La dissipation vient du décompte des tours (voir traiter_debut_tour) ou de l'échéance d'horloge : les
	# deux disent la même chose, et c'est l'une des deux qui tombe quand la durée s'achève en tours.
	var phrase_fin_tour := Traduction.texte("ENTITE_TRAITER_DEBUT_TOUR_TEXT_EFFET_DISSIPE") % [
		"Plaie d'essai", marcheur.nom
	]
	var phrase_fin_heures := Traduction.texte("ENTITE_AVANCER_LE_TEMPS_TEXT") % ["Plaie d'essai", marcheur.nom]
	_verifier(
		_logs_contiennent(logs, phrase_fin_tour) or _logs_contiennent(logs, phrase_fin_heures),
		"…et la dissipation : « %s »" % phrase_fin_tour
	)

	# 2. Un effet PLUS LONG que l'étape : il mord à chaque tour de l'étape et survit, entamé d'autant.
	var duree_longue := tours_etape + 10
	var endurant := _un_membre("Endurant")
	endurant.appliquer_statut(
		rongeant.id, -1, "Plaie d'essai", _source_d_etat(rongeant, duree_longue, str(degats)), false, 0, true
	)
	var pv_long := endurant.pv_actuels
	endurant.avancer_le_temps(_un_creneau(), tours_etape)
	_egal(endurant.pv_actuels, pv_long - degats * tours_etape,
		"Un effet plus long que l'étape mord à chaque tour de l'étape")
	_verifier(endurant.a_le_statut(rongeant.id), "…et il survit à l'étape")
	_egal(int(endurant.etats_actifs[0].get("tours_restants", 0)), duree_longue - tours_etape,
		"…avec ses tours restants diminués d'autant")
	_fin(titre)


## ==============================================================================
## 2. UN ÉTAT CONVERTI EN MINUTES NE MORD PAS 240 FOIS
## ==============================================================================

func test_un_etat_converti_ne_mord_pas_au_dela_de_ses_minutes() -> void:
	var titre := "Un état converti en minutes à la fin d'un combat ne mord que ses minutes restantes"
	_debut(titre)
	var rongeant := _etat_qui_mord()
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_fin(titre)
		return
	var tours_etape := FicheEntite.tours_de_duree(_un_creneau())
	_verifier(tours_etape > 1, "Une étape de route vaut plusieurs tours (%d)" % tours_etape)
	var duree := maxi(1, tours_etape / 3)
	var degats := 4

	var membre := _un_membre("Convalescent")
	membre.appliquer_statut(rongeant.id, -1, "Plaie d'essai", _source_d_etat(rongeant, duree, str(degats)), false, 0, true)
	# Le chemin d'un état qui a survécu à une rencontre : ses tours passent en minutes d'horloge.
	membre.convertir_les_rounds_restants_en_minutes()
	var minutes_restantes := float(membre.etats_actifs[0].get("heures_restantes", 0.0)) * 60.0
	_verifier(minutes_restantes > 0.0, "L'état converti porte une durée en minutes")

	var pv_avant := membre.pv_actuels
	membre.avancer_le_temps(_un_creneau(), tours_etape)
	_egal(membre.pv_actuels, pv_avant - degats * duree,
		"Seules ses minutes restantes mordent : %d tic·s, pas %d (une étape = %d tours)"
		% [duree, tours_etape, tours_etape])
	_verifier(not membre.a_le_statut(rongeant.id), "L'échéance de son horloge l'éteint pendant l'étape")
	_fin(titre)


## ==============================================================================
## 3. L'AVERTISSEMENT : LES EFFETS NÉFASTES QUI VONT S'ACHOVER
## ==============================================================================

func test_l_avertissement_annonce_les_effets_nefastes_qui_vont_s_achever() -> void:
	var titre := "L'avertissement de la route annonce les effets néfastes qui s'achèveront — et les positifs"
	_debut(titre)
	_isoler()
	var rongeant := _etat_qui_mord()
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_rendre_les_sauvegardes()
		_fin(titre)
		return
	var tours_etape := FicheEntite.tours_de_duree(_un_creneau())
	var duree := maxi(1, tours_etape / 2)

	# Aucun effet : aucune phrase.
	GameState.guilde_personnages.clear()
	_verifier(GameState.get_avertissement_des_effets_en_tours(_un_creneau()).is_empty(),
		"Sans effet en cours, la route ne demande rien")

	var membre := _un_membre("Cible")
	GameState.guilde_personnages.append(membre)
	membre.appliquer_statut(rongeant.id, -1, "Plaie d'essai", _source_d_etat(rongeant, duree, "4"), false, 0, true)
	var lignes := GameState.get_avertissement_des_effets_en_tours(_un_creneau())
	_egal(lignes.size(), 1, "Un effet néfaste qui s'achèvera : une phrase (%s)" % str(lignes))
	if not lignes.is_empty():
		var pluriel := "" if duree <= 1 else Traduction.texte("COMMON_PLURIEL_TEXT")
		var restant := Traduction.texte_formate(
			"CARTE_AVERTISSEMENT_EFFETS_TOURS_TEXT", [duree, pluriel, pluriel]
		)
		var attendue := Traduction.texte_formate(
			"CARTE_AVERTISSEMENT_EFFETS_PHRASE_TEXT", [rongeant.nom, restant, membre.nom]
		)
		_egal(lignes[0], attendue, "La phrase dit l'effet, ses tours restants et le personnage")

	# Un effet plus long que l'étape ne s'achèvera pas : rien à annoncer.
	var long := _un_membre("Long")
	GameState.guilde_personnages.clear()
	GameState.guilde_personnages.append(long)
	long.appliquer_statut(
		rongeant.id, -1, "Plaie longue", _source_d_etat(rongeant, tours_etape + 10, "4"), false, 0, true
	)
	_verifier(GameState.get_avertissement_des_effets_en_tours(_un_creneau()).is_empty(),
		"Un effet plus long que l'étape ne prévient pas (il ne s'achève pas en chemin)")

	# Un état POSITIF ne prévient pas non plus, même s'il s'achève pendant l'étape.
	var positif := _etat_positif()
	if positif != null:
		var beni := _un_membre("Béni")
		GameState.guilde_personnages.clear()
		GameState.guilde_personnages.append(beni)
		beni.appliquer_statut(positif.id, -1, "Bénédiction d'essai", _source_d_etat(positif, duree), false, 0, true)
		_verifier(GameState.get_avertissement_des_effets_en_tours(_un_creneau()).is_empty(),
			"Un état positif qui s'achève ne prévient pas")

	_rendre_les_sauvegardes()
	_fin(titre)


## ==============================================================================
## 4. LA CARTE PRÉVIENT AVANT L'ÉTAPE, ET N'AVANCE QU'APRÈS CONFIRMATION
## ==============================================================================

func test_la_carte_previent_avant_l_etape_et_attend_la_confirmation() -> void:
	var titre := "La carte ouvre l'avertissement avant la marche, gèle le temps tant qu'on n'a pas confirmé, puis la marche fluide mord"
	_debut(titre)
	_isoler()
	GameState.temps = TempsJeu.new(1, 8.0)
	var rongeant := _etat_qui_mord()
	var region := DefinitionsRegions.get_region_par_defaut()
	var depart := DefinitionsSites.get_site("cendregarde")
	var destination := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	_verifier(region != null and depart != null and destination != null,
		"La région d'essai et ses deux lieux existent")
	if rongeant == null or region == null or depart == null or destination == null:
		_rendre_les_sauvegardes()
		_fin(titre)
		return

	var monde: FicheRegion = region.duplicate()
	monde.chance_evenement_par_heure = 0
	GameState.region = monde
	GameState.site_actuel = depart
	_verifier(Voyage.est_joignable(monde, depart.case_carte, destination.case_carte),
		"Une route relie les deux lieux d'essai sur la grille hexagonale")

	var tours_etape := FicheEntite.tours_de_duree(_un_creneau())
	var duree := maxi(1, tours_etape / 2)
	var degats := 4
	var membre := _un_membre("Marcheur")
	_une_equipe(membre)
	membre.appliquer_statut(rongeant.id, -1, "Plaie d'essai", _source_d_etat(rongeant, duree, str(degats)), false, 0, true)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var minutes_avant: float = GameState.temps.get_minutes_totales()
	var pv_avant := membre.pv_actuels

	# 1. Le départ ouvre l'avertissement, et RIEN n'est consommé : ni le temps, ni les PV, ni l'étape.
	carte.call("commencer_le_voyage", destination)
	var dialogue := carte.get_node_or_null("DialogueAvertissementRoute") as ConfirmationDialog
	_verifier(dialogue != null, "La carte porte l'avertissement de la route")
	if dialogue != null:
		_verifier(dialogue.visible, "L'avertissement s'ouvre avant l'étape")
		_verifier(dialogue.dialog_text.contains(rongeant.nom),
			"…il nomme l'effet : « %s »" % dialogue.dialog_text)
		_verifier(dialogue.dialog_text.contains(membre.nom),
			"…et le personnage frappé : « %s »" % dialogue.dialog_text)
		_verifier(dialogue.dialog_text.contains(str(duree)),
			"…avec ses tours restants (%d) : « %s »" % [duree, dialogue.dialog_text])
		_egal(GameState.temps.get_minutes_totales(), minutes_avant,
			"⚠️ Tant que le joueur n'a pas confirmé, la route n'avance PAS")
		_egal(membre.pv_actuels, pv_avant, "…et l'effet n'a encore fait aucun tic")
		_verifier(GameState.equipe_active.est_en_chemin(), "…l'équipe reste en route, pas encore avancée")
		# ⭐⭐⭐ DÉPLACEMENT FLUIDE (8 jan. 2027) : le dialogue ouvert GÈLE la marche. Même avec des secondes
		# réelles écoulées, rien ne bouge tant que le joueur n'a pas répondu.
		carte.call("avancer_le_deplacement", GameConstants.SECONDES_PAR_HEURE_DE_MARCHE * _un_creneau())
		_egal(GameState.temps.get_minutes_totales(), minutes_avant,
			"Le dialogue ouvert gèle la marche : le temps ne coule pas")
		_egal(membre.pv_actuels, pv_avant, "…ni les tics de l'effet")
		dialogue.hide()

	# 2. La confirmation libère la marche : c'est le TEMPS RÉEL qui consomme les heures annoncées (plus d'étape
	#    d'un bloc), les tics tombent en chemin, l'effet s'achève et le journal le raconte.
	var heures_etape := minf(_un_creneau(), float(carte.get("_voyage_heures_restantes")))
	carte.call("_on_avertissement_de_route_confirme")
	_egal(GameState.temps.get_minutes_totales(), minutes_avant,
		"Confirmer ne consomme plus rien d'un coup : le déplacement est continu")
	carte.call("avancer_le_deplacement", heures_etape * GameConstants.SECONDES_PAR_HEURE_DE_MARCHE)
	var heures_avancees := (GameState.temps.get_minutes_totales() - minutes_avant) / 60.0
	_verifier(
		heures_avancees >= heures_etape - 0.26 and heures_avancees <= heures_etape + 0.001,
		"Le temps réel de la marche fait avancer l'horloge (%.2f h pour %.2f h annoncées)"
			% [heures_avancees, heures_etape]
	)
	_egal(membre.pv_actuels, pv_avant - degats * duree,
		"L'effet mordu pendant la marche a fait tous ses tics (%d)" % duree)
	_verifier(not membre.a_le_statut(rongeant.id), "…et il s'est achevé pendant la marche")
	var journal: Label = carte.find_child("JournalVoyage", true, false)
	_verifier(journal != null, "Le journal de voyage est là")
	if journal != null:
		_verifier(journal.text.contains("Plaie d'essai"),
			"Le journal du voyage raconte l'effet : « %s »" % journal.text)

	remove_child(carte)
	carte.free()
	_rendre_les_sauvegardes()
	_fin(titre)
