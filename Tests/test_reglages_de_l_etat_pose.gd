extends Node

## LES RÉGLAGES DE L'ÉTAT POSÉ, PORTÉS PAR L'EFFET QUI LE POSE.
##
## Ce que ce fichier verrouille — le MÉCANISME, sans recopier aucune valeur du catalogue :
##  • un effet qui pose un état peut imposer SA durée (`duree_type`/`duree_tours`), SA formule
##    (`formule_de_l_etat`), son élément (`remplacer_le_type_de_degats_de_l_etat` + `type_degats_de_l_etat`),
##    sa cible (`remplacer_la_cible_de_l_etat` + `cible_de_l_etat`) et sa période (`periode_de_l_etat_heures`) ;
##  • l'état du CATALOGUE n'est jamais modifié : chaque entrée garde sa copie propre ;
##  • une maladie du catalogue peut donc ronger une AUTRE caractéristique, avec sa formule, sa période et sa
##    durée propres, sans dupliquer la ressource `Statut`.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.purger_les_etats_d_essai()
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


func _etat_par_propriete(type_effet: GameConstants.Effect, avec_periode: bool) -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut == null:
			continue
		var periode := float(statut.periode_heures)
		if avec_periode and periode <= 0.0:
			continue
		if not avec_periode and periode > 0.0:
			continue
		for effet: EffetCapacite in statut.effets:
			if effet != null and effet.declencher_chaque_tour and effet.type == type_effet:
				return statut
	return null


func _l_effet_qui_mord(statut: Statut, type_effet: GameConstants.Effect) -> EffetCapacite:
	for effet: EffetCapacite in statut.effets:
		if effet != null and effet.declencher_chaque_tour and effet.type == type_effet:
			return effet
	return null


func test_un_effet_qui_pose_un_etat_en_regle_duree_formule_et_element() -> void:
	var titre := "Un effet pose un état continu avec SA durée, SA formule et SON élément, sans toucher au catalogue"
	_debut(titre)

	var rongeant := _etat_par_propriete(GameConstants.Effect.DAMAGE, false)
	_verifier(rongeant != null, "Le catalogue porte un état qui inflige des dégâts à chaque tour")
	if rongeant == null:
		_fin(titre)
		return

	var effet_catalogue := _l_effet_qui_mord(rongeant, GameConstants.Effect.DAMAGE)
	_verifier(effet_catalogue != null, "L'état du catalogue porte bien un effet de dégâts par tour")
	if effet_catalogue == null:
		_fin(titre)
		return
	var formule_avant := effet_catalogue.formule
	var type_avant := effet_catalogue.type_degats
	# Des valeurs CHOISIES pour différer de celles du catalogue, quelles qu'elles soient.
	var formule_voulue := "3" if formule_avant != "3" else "5"
	var type_voulu := GameConstants.TypeDegats.FROID \
		if type_avant != GameConstants.TypeDegats.FROID else GameConstants.TypeDegats.FEU

	var perso := FicheEntite.new()
	perso.nom = "Sujet d'essai"
	perso.pv_max = 100
	perso.pv_actuels = 100

	var source := EffetCapacite.new()
	source.type = GameConstants.Effect.STATUT
	source.statuts_infliges = PackedStringArray([rongeant.id])
	source.duree_type = GameConstants.EffectDuration.ROUNDS
	source.duree_tours = 2
	source.formule_de_l_etat = formule_voulue
	source.remplacer_le_type_de_degats_de_l_etat = true
	source.type_degats_de_l_etat = type_voulu
	perso.appliquer_statut(rongeant.id, -1, "Plaie d'essai", source, false, 0, true)

	_verifier(perso.a_le_statut(rongeant.id), "L'état est posé")
	var entree := perso.etats_actifs[0]
	_egal(int(entree.get("tours_restants", 0)), 2, "La durée de l'EFFET remplace celle du catalogue")
	var effet_retenu: EffetCapacite = entree.get("effet")
	_verifier(effet_retenu != null, "L'entrée porte l'effet retenu")
	if effet_retenu != null:
		_egal(effet_retenu.formule, formule_voulue, "La formule de l'effet remplace celle du catalogue")
		_egal(effet_retenu.type_degats, type_voulu, "…et son élément aussi")
	var texte := str(perso.get_effets_actifs()[0].texte)
	print("  texte de la fiche : ", texte)
	_verifier(texte.contains(formule_voulue)
			and texte.contains(GameConstants.get_nom_type_degats(type_voulu).to_lower()),
		"La fiche annonce la formule et le type effectifs : %s" % texte)
	_verifier(texte.contains(Traduction.texte("ENTITE_TEXTE_ETAT_TEXT") % 2),
		"…avec la durée de l'effet : %s" % texte)

	# Deux tours : formule fixe chacun, puis l'état s'éteint — la durée de l'effet, pas celle du catalogue.
	var valeur_tour := int(formule_voulue)
	perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 100 - valeur_tour, "Premier tour : les PV de la formule choisis sont retirés")
	perso.traiter_debut_tour()
	_egal(perso.pv_actuels, 100 - valeur_tour * 2, "Deuxième tour : encore autant")
	_verifier(not perso.a_le_statut(rongeant.id), "Et l'état s'éteint au bout de la durée de l'effet")

	# Le catalogue n'a pas bougé : l'effet d'origine garde sa formule et son type.
	_egal(effet_catalogue.formule, formule_avant, "Le catalogue n'a pas été réécrit par le lancement")
	_egal(effet_catalogue.type_degats, type_avant, "…ni son élément")

	_fin(titre)


func test_une_maladie_du_catalogue_ronge_une_autre_caracteristique() -> void:
	var titre := "Une maladie du catalogue ronge une autre caractéristique, avec sa formule, sa période et sa durée"
	_debut(titre)

	var maladie := _etat_par_propriete(GameConstants.Effect.CURSE, true)
	_verifier(maladie != null, "Le catalogue porte un état qui ronge à chaque période")
	if maladie == null:
		_fin(titre)
		return
	var effet_catalogue := _l_effet_qui_mord(maladie, GameConstants.Effect.CURSE)
	_verifier(effet_catalogue != null, "…avec un effet CURSE par tour")
	if effet_catalogue == null:
		_fin(titre)
		return
	var cible_du_catalogue := effet_catalogue.cible_stat
	var cible_voulue: GameConstants.EffectTarget = GameConstants.EffectTarget.INT
	if cible_du_catalogue == cible_voulue:
		cible_voulue = GameConstants.EffectTarget.FOR
	var cle_voulue := "intelligence" if cible_voulue == GameConstants.EffectTarget.INT else "force"
	var cle_autre := "force" if cible_voulue == GameConstants.EffectTarget.INT else "intelligence"
	var formule_avant := effet_catalogue.formule
	var formule_voulue := "1" if formule_avant != "1" else "2"

	# Le jet de résistance rendrait l'essai aléatoire : on le coupe le temps de la mesure, et on le rend.
	var resistance_avant := maladie.resiste_au_tic
	maladie.resiste_au_tic = false

	var perso := FicheEntite.new()
	perso.nom = "Malade d'essai"
	perso.pv_max = 100
	perso.pv_actuels = 100
	perso.force = 14
	perso.dexterite = 14
	perso.constitution = 14
	perso.intelligence = 14
	perso.sagesse = 14

	var source := EffetCapacite.new()
	source.type = GameConstants.Effect.STATUT
	source.statuts_infliges = PackedStringArray([maladie.id])
	source.duree_type = GameConstants.EffectDuration.HOURS
	source.duree_tours = 4
	source.periode_de_l_etat_heures = 1.0
	source.formule_de_l_etat = formule_voulue
	source.remplacer_la_cible_de_l_etat = true
	source.cible_de_l_etat = cible_voulue
	perso.appliquer_statut(maladie.id, -1, "Fièvre d'essai", source, false, 0, true)

	_verifier(perso.a_le_statut(maladie.id), "La maladie est posée")
	var entree := perso.etats_actifs[0]
	_egal(float(entree.get("heures_restantes", 0.0)), 4.0, "La durée de l'effet (4 heures) remplace celle du catalogue")
	_egal(float(entree.get("periode_heures", 0.0)), 1.0, "…et sa période (1 heure) aussi")
	var effet_retenu: EffetCapacite = entree.get("effet")
	_verifier(effet_retenu != null, "L'entrée porte l'effet retenu")
	if effet_retenu != null:
		_egal(effet_retenu.cible_stat, cible_voulue, "La cible de l'effet remplace la caractéristique du catalogue")
		_egal(effet_retenu.formule, formule_voulue, "…et sa formule est celle de l'effet")
	_egal(effet_catalogue.cible_stat, cible_du_catalogue,
		"Le catalogue n'a pas été modifié : il garde sa caractéristique d'origine")
	_egal(effet_catalogue.formule, formule_avant, "…et sa formule d'origine")

	var avant_voulue := perso.get_stat_totale(cle_voulue)
	var avant_autre := perso.get_stat_totale(cle_autre)
	perso.avancer_le_temps(1.0)
	_egal(perso.get_stat_totale(cle_voulue), avant_voulue - int(formule_voulue),
		"Après une heure, la maladie ronge la caractéristique choisie par l'effet")
	_egal(perso.get_stat_totale(cle_autre), avant_autre,
		"…sans toucher à une autre caractéristique")
	_verifier(perso.a_le_statut(maladie.id), "La maladie tient toujours : sa durée est de 4 heures")

	maladie.resiste_au_tic = resistance_avant
	_fin(titre)
