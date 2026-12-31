extends Node

## LES EFFETS CONTINUS HORS COMBAT : UN PAS DE DONJON = UN TOUR.
##
## Ce que ce fichier verrouille :
##  • `FicheEntite.avancer_le_temps(heures, tours_ecoules)` rejoue `traiter_debut_tour` pour chaque tour
##    écoulé : l'état qui mord à chaque tour fait son tic, perd un tour et s'éteint à son échéance ;
##  • sans `tours_ecoules`, le simple temps qui passe (route, nuit) ne déclenche PAS ces tics ;
##  • dans le donjon, un pas (`_apres_le_pas`), une fouille et un geste comptent pour UN tour
##    (`GameState.avancer_de_minutes(..., 1)`), et les lignes du tic arrivent dans le journal du donjon ;
##  • un état converti à la fin d'un combat (durée en minutes, `heures_restantes`) mord quand même à chaque
##    pas et s'éteint au bout de ses minutes.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : l'état est trouvé PAR SA PROPRIÉTÉ et la source est montée ici.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers user://sauvegardes_test (slot 8).

const DOSSIER_ESSAI: String = "user://test_tmp/effets_continus_hors_combat"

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


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))


func _etat_qui_mord() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut == null or float(statut.periode_heures) > 0.0:
			continue
		for effet: EffetCapacite in statut.effets:
			if effet != null and effet.declencher_chaque_tour \
					and effet.type == GameConstants.Effect.DAMAGE:
				return statut
	return null


func _source_de_degats(statut: Statut, duree_tours: int, formule: String = "3") -> EffetCapacite:
	var source := EffetCapacite.new()
	source.type = GameConstants.Effect.STATUT
	source.statuts_infliges = PackedStringArray([statut.id])
	source.duree_type = GameConstants.EffectDuration.ROUNDS
	source.duree_tours = duree_tours
	source.formule_de_l_etat = formule
	source.remplacer_le_type_de_degats_de_l_etat = true
	source.type_degats_de_l_etat = GameConstants.TypeDegats.FROID
	return source


func _un_membre(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 100
	fiche.pv_actuels = 100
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


func _isoler_pour_le_donjon() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test effets continus hors combat"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _ecrire_un_etage() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_effets_continus"
	etage.nom_affiche = "Étage des effets continus"
	etage.carte_grille = EditeurDeCarte.grille_neuve(6, 5)
	for x in range(1, 5):
		etage.set_code_case(Vector2i(x, 1), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0
	var chemin := DOSSIER_ESSAI.path_join("etage_effets_continus.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _ouvrir_le_donjon(etage: DonjonEtage, equipe: PartyData) -> Node:
	var site := FicheSite.new()
	site.id = "donjon_effets_continus_essai"
	site.nom = "Donjon des effets continus"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [etage]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE,
		"Le site d'essai ouvre le donjon")
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	donjon.call("charger_etage", etage, true, Vector2i(1, 1))
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


func _journal_contient(donjon: Node, texte: String) -> bool:
	for entree in donjon.get("journal_donjon") as Array:
		if str(entree).contains(texte):
			return true
	return false


func test_un_tour_ecoule_fait_le_tic_sans_le_temps_seul() -> void:
	var titre := "Un tour écoulé fait le tic d'un état continu ; le temps seul ne le déclenche pas"
	_debut(titre)
	var rongeant := _etat_qui_mord()
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_fin(titre)
		return

	# 1. Sans tour écoulé, le temps seul ne déclenche rien (la route, une nuit).
	var immobile := FicheEntite.new()
	immobile.nom = "Immobile"
	immobile.pv_max = 100
	immobile.pv_actuels = 100
	var source := _source_de_degats(rongeant, 2)
	immobile.appliquer_statut(rongeant.id, -1, "Plaie d'essai", source, false, 0, true)
	immobile.avancer_le_temps(1.0)
	_egal(immobile.pv_actuels, 100, "Sans tour écoulé, le temps seul ne fait aucun tic")
	_verifier(immobile.a_le_statut(rongeant.id), "…et l'état reste en place")

	# 2. Un tour écoulé : le tic tombe, la durée baisse d'un tour.
	var logs := immobile.avancer_le_temps(0.0, 1)
	_egal(immobile.pv_actuels, 97, "Un tour écoulé fait le tic : 3 PV retirés")
	_verifier(logs.size() > 0, "Le tic rend sa phrase pour le journal")
	_egal(int(immobile.etats_actifs[0].get("tours_restants", 0)), 1, "Il reste un tour")
	immobile.avancer_le_temps(0.0, 1)
	_egal(immobile.pv_actuels, 94, "Deuxième tour : encore 3 PV")
	_verifier(not immobile.a_le_statut(rongeant.id), "Au bout de la durée, l'état s'éteint")
	_fin(titre)


func test_un_pas_de_donjon_et_une_fouille_comptent_pour_un_tour() -> void:
	var titre := "Un pas de donjon et une fouille comptent pour un tour : les dégâts continus mordent et se voient au journal"
	_debut(titre)
	_isoler_pour_le_donjon()
	var rongeant := _etat_qui_mord()
	if rongeant == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	var membre := _un_membre("Torpierre")
	var equipe := _une_equipe(membre)
	var source := _source_de_degats(rongeant, 5)
	membre.appliquer_statut(rongeant.id, -1, "Plaie d'essai", source, false, 0, true)
	# Fin de combat : les tours restants passent en minutes d'horloge (le chemin d'un état qui a survécu).
	membre.convertir_les_rounds_restants_en_minutes()
	var duree_minutes := float(membre.etats_actifs[0].get("heures_restantes", 0.0)) * 60.0
	_verifier(duree_minutes > 0.0, "L'état converti porte une durée en minutes")

	var source_etage := _ecrire_un_etage()
	if source_etage == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source_etage, equipe)

	# 1. UN PAS DE MARCHE : le tic tombe, la durée recule d'un pas, le journal le dit.
	var avant := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(membre.pv_actuels, avant - 3, "Un pas de donjon fait le tic des dégâts continus")
	_verifier(membre.a_le_statut(rongeant.id), "L'état tient encore (il lui restait plusieurs tours)")
	var phrase_tic := Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_SUBIT_DEGATS") % [
		membre.nom, 3, "Plaie d'essai"
	]
	_verifier(_journal_contient(donjon, phrase_tic),
		"Le journal du donjon raconte le tic : « %s »" % phrase_tic)
	_verifier(float(membre.etats_actifs[0].get("heures_restantes", 0.0)) < duree_minutes / 60.0,
		"…et la durée restante a reculé")

	# 2. UNE FOUILLE : elle aussi vaut un tour ; le tic tombe encore, puis l'état s'éteint à son échéance
	#    (la fouille coûte 10 minutes, plus que ce qu'il restait).
	var avant_fouille := membre.pv_actuels
	donjon.call("_on_bouton_fouiller_pressed")
	_egal(membre.pv_actuels, avant_fouille - 3, "La fouille compte aussi pour un tour : le tic tombe")
	_verifier(not membre.a_le_statut(rongeant.id), "L'état s'éteint à son échéance")
	var phrase_fin := Traduction.texte("ENTITE_AVANCER_LE_TEMPS_TEXT") % ["Plaie d'essai", membre.nom]
	_verifier(_journal_contient(donjon, phrase_fin),
		"Le journal dit la dissipation : « %s »" % phrase_fin)

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


func test_un_etat_continu_garde_ses_tours_a_la_fin_du_combat() -> void:
	var titre := "Un état continu qui garde des tours à la fin du combat survit et agit encore"
	_debut(titre)
	var rongeant := _etat_qui_mord()
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_fin(titre)
		return

	# Un nombre de tours qui dure MOINS que les MINUTES_COMBAT du temps de la rencontre : c'est là que
	# l'ancien ordre (convertir puis avancer l'horloge) effaçait l'état.
	var tours := maxi(1, floori(
		(GameConstants.MINUTES_COMBAT / GameConstants.MINUTES_PAR_ROUND) / 2.0
	))
	var membre := _un_membre("Torpierre")
	var source := _source_de_degats(rongeant, tours)
	membre.appliquer_statut(rongeant.id, -1, "Plaie d'essai", source, false, 0, true)
	_egal(int(membre.etats_actifs[0].get("tours_restants", 0)), tours,
		"L'état part avec ses tours restants")

	# La fiche est dans la guilde, comme en jeu : l'horloge de la fin de combat passe bien sur elle.
	var guilde_avant := GameState.guilde_personnages
	GameState.guilde_personnages = [membre] as Array[FicheEntite]
	FinDeCombat.clore_la_rencontre([membre] as Array[FicheEntite])
	GameState.guilde_personnages = guilde_avant

	_verifier(membre.a_le_statut(rongeant.id),
		"⭐⭐⭐ L'état continu n'est pas emporté par la fin du combat")
	var entree := membre.etats_actifs[0] if not membre.etats_actifs.is_empty() else {}
	_egal(int(entree.get("tours_restants", 0)), FicheEntite.PERMANENT,
		"Hors combat, ses tours restants passent à l'horloge")
	_egal(
		float(entree.get("heures_restantes", 0.0)) * 60.0,
		float(tours) * GameConstants.MINUTES_PAR_ROUND,
		"…et ses minutes restantes ne sont pas mangées par le temps de la rencontre"
	)

	# Il agit encore : un tour écoulé fait le tic, puis l'échéance de l'horloge l'éteint.
	var pv_avant := membre.pv_actuels
	membre.avancer_le_temps(0.0, 1)
	_egal(membre.pv_actuels, pv_avant - 3, "Le tour suivant fait encore le tic des dégâts continus")
	_verifier(membre.a_le_statut(rongeant.id), "…et l'état tient toujours")
	membre.avancer_le_temps(float(tours) * GameConstants.MINUTES_PAR_ROUND / 60.0)
	_verifier(not membre.a_le_statut(rongeant.id),
		"Passé ses minutes restantes, l'état s'éteint pour de bon")
	_fin(titre)
