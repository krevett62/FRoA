extends Node

## LA FICHE ANNONCE CE QUE MORD UN ÉTAT CONTINU : sa formule ET son type de dégâts effectifs.
##
## Ce qui est verrouillé ici — le MÉCANISME, sans recopier une valeur du catalogue :
##  • l'état est TROUVÉ PAR SA PROPRIÉTÉ (un état dont un effet frappe à chaque tour), jamais par son id ;
##  • posé par une source qui annonce sa formule et son élément, l'état actif reprend CEUX DE LA SOURCE ;
##  • `FicheEntite.get_effets_actifs()` porte alors la formule et le type, et le texte lu par la fiche de
##    personnage (« Dégâts continus (2d4 froid, 7 tours) ») les affiche — dans les Caractéristiques comme
##    dans l'onglet Status ;
##  • sans source, c'est l'effet du CATALOGUE qui parle (la formule et le type sont LUS sur la ressource).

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


func _etat_qui_mord() -> Statut:
	for statut: Statut in Statuts.get_tous():
		if statut == null:
			continue
		for effet: EffetCapacite in statut.effets:
			if effet != null and effet.declencher_chaque_tour \
					and effet.type == GameConstants.Effect.DAMAGE:
				return statut
	return null


func _l_effet_qui_mord(statut: Statut) -> EffetCapacite:
	for effet: EffetCapacite in statut.effets:
		if effet != null and effet.declencher_chaque_tour and effet.type == GameConstants.Effect.DAMAGE:
			return effet
	return null


func _entree(perso: FicheEntite, statut: Statut) -> Dictionary:
	for entree_etat in perso.get_effets_actifs():
		if str(entree_etat.get("statut", "")) == statut.id:
			return entree_etat
	return {}


func test_la_fiche_annonce_formule_et_type_des_degats_continus() -> void:
	var titre := "La fiche annonce la formule et le type de dégâts de l'état continu en cours"
	_debut(titre)

	var rongeant := _etat_qui_mord()
	if rongeant == null:
		print("  (catalogue sans état qui mord : vérification sautée)")
		_fin(titre)
		return

	# 1. POSÉ PAR UNE SOURCE : c'est la formule et l'élément de LA SOURCE qui frappent.
	var perso := FicheEntite.new()
	perso.nom = "Sujet d'essai"
	perso.pv_max = 100
	perso.pv_actuels = 100
	var formule_source := "2d4"
	var type_source := GameConstants.TypeDegats.FROID
	var duree := 7
	var source := EffetCapacite.new()
	source.declencher_chaque_tour = true
	source.type = GameConstants.Effect.DAMAGE
	source.cible_stat = GameConstants.EffectTarget.HP
	source.formule = formule_source
	source.type_degats = type_source
	perso.appliquer_statut(rongeant.id, duree, "Souffle glacé", source, false, 0, true)

	var entree := _entree(perso, rongeant)
	_verifier(not entree.is_empty(), "L'état continu est posé sur la fiche")
	if entree.is_empty():
		_fin(titre)
		return
	var texte := str(entree.get("texte", ""))
	print("  texte de la fiche : %s" % texte)
	var nom_type := GameConstants.get_nom_type_degats(type_source).to_lower()
	_verifier(texte.contains(formule_source), "Le texte porte la formule de la source (%s) : %s" % [formule_source, texte])
	_verifier(texte.contains(nom_type), "…et son type de dégâts (%s) : %s" % [nom_type, texte])
	var duree_attendue := Traduction.texte("ENTITE_TEXTE_ETAT_TEXT") % duree
	_verifier(texte.contains(duree_attendue), "…sans perdre sa durée (%s) : %s" % [duree_attendue, texte])
	_egal(int(entree.get("type_degats_par_tour", -1)), int(type_source),
		"L'entrée exposée porte le type effectif")
	_egal(str(entree.get("formule_par_tour", "")), formule_source,
		"…et la formule effective")

	# 2. LA VRAIE FICHE DE PERSONNAGE LE LIT : on l'ouvre comme le joueur.
	var popup := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(popup)
	popup.ouvrir(perso, true)
	var vue_caracteristiques: RichTextLabel = popup.find_child("LabelStats", true, false)
	var vue_status: RichTextLabel = popup.find_child("LabelStatsSecondaires", true, false)
	_verifier(vue_caracteristiques != null and vue_status != null, "Les deux vues de la fiche existent")
	if vue_caracteristiques != null:
		_verifier(vue_caracteristiques.text.contains(texte),
			"L'onglet Caractéristiques montre le texte complet : %s" % vue_caracteristiques.text)
	if vue_status != null:
		_verifier(vue_status.text.contains(texte),
			"L'onglet Status montre aussi le texte complet : %s" % vue_status.text)
	remove_child(popup)
	popup.free()

	# 3. SANS SOURCE : l'effet du CATALOGUE fournit la formule et le type, lus sur la ressource.
	var effet_catalogue := _l_effet_qui_mord(rongeant)
	if effet_catalogue != null:
		var nu := FicheEntite.new()
		nu.nom = "Sujet nu"
		nu.pv_max = 100
		nu.pv_actuels = 100
		nu.appliquer_statut(rongeant.id, duree)
		var entree_nue := _entree(nu, rongeant)
		var texte_nu := str(entree_nue.get("texte", ""))
		print("  texte sans source : %s" % texte_nu)
		if not effet_catalogue.formule.strip_edges().is_empty():
			_verifier(texte_nu.contains(effet_catalogue.formule.strip_edges()),
				"Sans source, la formule du catalogue s'affiche : %s" % texte_nu)
		if effet_catalogue.type_degats != GameConstants.TypeDegats.AUCUN:
			var nom_catalogue := GameConstants.get_nom_type_degats(effet_catalogue.type_degats).to_lower()
			_verifier(texte_nu.contains(nom_catalogue),
				"Sans source, le type du catalogue s'affiche (%s) : %s" % [nom_catalogue, texte_nu])

	_fin(titre)
