extends Node

## LE PIÈGE AU SOL SE DÉCLENCHE-T-IL QUAND ON MARCHE DESSUS, ET COMMENT LA MINIMAP LE MONTRE-T-ELLE ?
##
## Ce que ce fichier verrouille (Scenes/Dungeon/dungeon.gd) :
##  • un placeable AU SOL qui porte un piège (une dalle, une lame cachée : `FichePlaceable.trap`) le
##    déclenche quand on MARCHE dessus — la case n'est plus obligée de porter l'ancien dictionnaire
##    `type = "PIEGE"` ;
##  • un piège REPÉRÉ par une inspection se déclenche QUAND MÊME ; l'équipe se met simplement en posture
##    de défense le temps de la résolution (`Piege.declencher(..., sur_ses_gardes = true)`) : +2 CA et
##    sauvegardes en d20, dégâts de PV × `ReglesD100.DEFENSE_FACTOR` en d100 ;
##  • un piège DÉSAMORCÉ ne se déclenche plus et, sur la minimap, sa case reprend la couleur ordinaire
##    du sol — plus le gris de mur (`Color.DIM_GRAY`) ;
##  • un placeable à USAGE (autel, levier) ou un COFFRE garde son piège pour son geste (ouverture /
##    usage), jamais pour le simple pas.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE NI COORDONNÉE D'UN NIVEAU DE L'AUTEUR N'EST RECOPIÉE : l'étage d'essai
## est fabriqué ici et écrit dans `user://test_tmp/piege_au_pas_et_minimap/`.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8).

const DOSSIER_ESSAI: String = "user://test_tmp/piege_au_pas_et_minimap"

var echecs: Array[String] = []


## Des règles d'essai qui notent si la cible portait l'état « Défense » AU MOMENT du jet d'attaque d'un
## piège d20, et quelle CA elle offrait alors. Elles répondent TOUCHE (déterminisme), rien de plus.
class ReglesQuiObserveLaDefense extends ReglesCombat:
	var defense_pendant: bool = false
	var armure_pendante: int = 0

	func resoudre_attaque_du_piege(defenseur: FicheEntite, bonus_attaque: int = 0,
			_defense_ciblee: String = "classe_armure") -> ResultatAttaque:
		defense_pendant = defenseur != null and defenseur.a_le_statut("defense")
		armure_pendante = defenseur.get_stat_totale("classe_armure") if defenseur != null else 0
		var resultat := ResultatAttaque.new()
		resultat.jet = 10
		resultat.attaque = resultat.jet + bonus_attaque
		resultat.defense = 10
		resultat.issue = ResultatAttaque.Issue.TOUCHE
		return resultat


func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		print("    ✗ %s" % message)
	push_error("%s : %d vérification(s) en échec" % [nom_test, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


# ==============================================================================
# LA MISE EN PLACE
# ==============================================================================

func _isoler() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	# ⚠️ Les écritures d'abord : le donjon sauvegarde à chaque pas et à chaque geste.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test piège au pas et minimap"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))


func _un_membre(nom: String, pv: int = 60, perception: int = 0, investigation: int = 0) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	fiche.force = 10
	fiche.dexterite = 10
	fiche.constitution = 10
	fiche.intelligence = 10
	fiche.sagesse = 10
	fiche.chance = 10
	fiche.perception = perception
	fiche.investigation = investigation
	return fiche


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Marcheurs")
	var fiche := _un_membre("Torpierre")
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _un_placeable(id: String, code: String) -> FichePlaceable:
	var fiche := FichePlaceable.new()
	fiche.id = id
	fiche.nom = id
	fiche.code = code
	return fiche


func _un_effet(type: GameConstants.Effect, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.formule = formule
	return effet


## Un piège d'essai : dégâts fixes de 4, sans sauvegarde (déterministe). Le check passif reste muet
## (seuil 99) pour que le journal de l'essai ne soit pas pollué par un indice.
func _un_piege(nom: String, seuil_desamorcage: int) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = nom
	piege.seuil_detection = 15
	piege.seuil_desamorcage = seuil_desamorcage
	piege.seuil_passif = 99
	piege.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))
	return piege


## Un pouvoir du CLASSEUR d100 monté pour l'essai : valeur EXACTE (`degats_fixes`), sans variance, sans
## critique et touche toujours assurée (voir Tests/test_piege_capacite_d100.gd).
func _une_capacite_d100(degats_fixes: int) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "Lame d'essai d100"
	cap.cible = GameConstants.Target.ENEMY
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.systeme = GameConstants.SystemeRegles.D100
	var params := ParametresD100.new()
	params.stat_attaque = "aucun"
	params.modificateur_touche = "0"
	params.stat_defense = "defense"
	params.seuil_touche = "0"
	params.seuil_critique = "999"
	params.facteur_touche = 1.0
	params.touche_toujours = true
	params.autorise_critique = false
	params.stat_degats = "aucun"
	params.modificateur_degats = str(degats_fixes)
	params.stat_defense_degats = "aucun"
	params.facteur_degats = 1.0
	params.variance_degats = 0.0
	params.element = GameConstants.TypeDegats.TRANCHANT
	params.element_touche = GameConstants.TypeDegats.AUCUN
	params.type_effet = GameConstants.Effect.DAMAGE
	params.cible_effet = GameConstants.EffectTarget.HP
	params.porte_une_valeur = true
	cap.parametres_d100 = params
	return cap


func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_piege_au_pas"
	etage.nom_affiche = "Étage du piège au pas"
	etage.carte_grille = EditeurDeCarte.grille_neuve(9, 7)
	for y in range(1, 6):
		for x in range(1, 8):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# (2,1) : une dalle piégée AU SOL, ni révélée ni désamorcée → le pas la déclenche.
	var dalle := _un_placeable("dalle_au_pas_essai", CodesDonjon.SOL)
	dalle.trap = _un_piege("Dalle au pas", 15)
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": dalle }

	# (2,2) : la même dalle, mais REPÉRÉE → elle se déclenche quand même, en posture de défense.
	var dalle_revelee := _un_placeable("dalle_revelee_essai", CodesDonjon.SOL)
	dalle_revelee.trap = _un_piege("Dalle repérée", 15)
	etage.evenements_cases[Vector2i(2, 2)] = { "type": "PLACEABLE", "placeable": dalle_revelee }

	# (2,3) : la dalle à DÉSAMORCER (seuil 1 : le jet de d20 réussit toujours) pour la minimap.
	var dalle_desamorcable := _un_placeable("dalle_desamorcable_essai", CodesDonjon.SOL)
	dalle_desamorcable.trap = _un_piege("Dalle à désamorcer", 1)
	etage.evenements_cases[Vector2i(2, 3)] = { "type": "PLACEABLE", "placeable": dalle_desamorcable }

	# (2,4) : un placeable à USAGE et piégé → le piège garde son geste, le pas ne le déclenche pas.
	var objet_a_usage := _un_placeable("objet_usage_piege_essai", CodesDonjon.SOL)
	objet_a_usage.trap = _un_piege("Piège de l'objet à usage", 15)
	objet_a_usage.effets_utilisation.append(_un_effet(GameConstants.Effect.HEAL, "2"))
	etage.evenements_cases[Vector2i(2, 4)] = { "type": "PLACEABLE", "placeable": objet_a_usage }

	# (2,5) : un COFFRE piégé qui ne bloque pas le passage → le pas ne déclenche pas son piège.
	var coffre := _un_placeable("coffre_piege_au_pas_essai", CodesDonjon.COFFRE)
	coffre.trap = _un_piege("Piège du coffre", 15)
	etage.set_code_case(Vector2i(2, 5), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 5)] = { "type": "PLACEABLE", "placeable": coffre }

	var chemin := DOSSIER_ESSAI.path_join("etage_piege_au_pas.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _ouvrir_le_donjon(etage: DonjonEtage, equipe: PartyData, depart: Vector2i, direction: int) -> Node:
	var site := FicheSite.new()
	site.id = "donjon_piege_au_pas_essai"
	site.nom = "Donjon du piège au pas"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [etage]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	donjon.call("charger_etage", etage, true, depart)
	donjon.set("dir_joueur", direction)
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


func _derniere_ligne(donjon: Node) -> String:
	var journal := donjon.get("journal_donjon") as Array
	return str(journal[journal.size() - 1]) if not journal.is_empty() else ""


## Vrai si UNE ligne du journal contient ce texte (on lit les lignes elles-mêmes : `str(Array)` échappe
## les apostrophes et rendrait un `contains` menteur).
func _journal_contient(donjon: Node, texte: String) -> bool:
	for ligne in donjon.get("journal_donjon") as Array:
		if str(ligne).contains(texte):
			return true
	return false


## Combien de lignes du journal contiennent ce texte.
func _journal_compte(donjon: Node, texte: String) -> int:
	var compte := 0
	for ligne in donjon.get("journal_donjon") as Array:
		if str(ligne).contains(texte):
			compte += 1
	return compte


## Recompose le donjon sur un nouveau départ du MÊME étage.
func _repartir(donjon: Node, etage: DonjonEtage, depart: Vector2i) -> void:
	donjon.set("pos_joueur", depart)
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")


# ==============================================================================
# 1. MARCHER SUR LE PIÈGE : DÉCLENCHÉ MÊME REPÉRÉ, MAIS EN POSTURE DE DÉFENSE
# ==============================================================================

func test_un_piege_de_placeable_se_declenche_au_pas() -> void:
	var titre := "Un piège porté par un placeable au sol se déclenche quand on marche dessus, repéré ou non"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var membre := equipe.membres[0] as FicheEntite
	var case_dalle := Vector2i(2, 1)
	var cle_dalle: String = str(donjon.call("_cle_de_case", case_dalle))
	var pv_avant := membre.pv_actuels

	_verifier(not cle_dalle in GameState.pieges_reveles, "La dalle n'est pas repérée avant le pas")
	_verifier(not cle_dalle in GameState.pieges_declenches, "…et son piège n'a pas encore parlé")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_dalle, "Le pas mène bien sur la case de la dalle piégée")
	_verifier(cle_dalle in GameState.pieges_declenches,
		"⭐⭐⭐ Marcher sur une dalle piégée NON REPÉRÉE la déclenche")
	_verifier(membre.pv_actuels < pv_avant,
		"…le piège blesse vraiment (%d → %d PV)" % [pv_avant, membre.pv_actuels])
	_verifier(not str(donjon.get("journal_donjon")).contains(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
		"…et un piège NON repéré ne donne pas l'avertissement de posture de défense")

	# --- La même dalle, REPÉRÉE par une inspection : elle se déclenche AUSSI ----------------------------
	_repartir(donjon, source, Vector2i(1, 2))
	var case_revelee := Vector2i(2, 2)
	var cle_revelee: String = str(donjon.call("_cle_de_case", case_revelee))
	GameState.pieges_reveles.append(cle_revelee)
	var evt_revele: Dictionary = source.evenements_cases.get(case_revelee, {})
	var couleur_piege: Variant = Fouille.get_couleur_carte(evt_revele)
	_verifier(couleur_piege != null, "Un piège révélé a bien une couleur de piège sur la carte")
	_egal(donjon.call("_couleur_case_carte", case_revelee, cle_revelee), couleur_piege,
		"…et la case révélée encore armée la montre sur la minimap")
	var pv_avant_revele := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_revelee, "On avance sur la dalle repérée")
	_verifier(cle_revelee in GameState.pieges_declenches,
		"⭐⭐⭐ Un piège REPÉRÉ se déclenche quand même quand on marche dessus : le désamorçage est le seul moyen de l'éteindre")
	_verifier(membre.pv_actuels < pv_avant_revele,
		"…ses effets s'appliquent vraiment (%d → %d PV)" % [pv_avant_revele, membre.pv_actuels])
	_verifier(str(donjon.get("journal_donjon")).contains(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
		"…et l'équipe est prévenue qu'elle s'est mise en posture de défense")
	_verifier(not membre.a_le_statut("defense"),
		"La posture de défense est retirée à la fin du déclenchement (ce n'est pas un état permanent)")

	# --- Un placeable à USAGE piégé : le pas ne déclenche pas son piège, l'usage s'en charge -----------
	_repartir(donjon, source, Vector2i(1, 4))
	var case_usage := Vector2i(2, 4)
	var cle_usage: String = str(donjon.call("_cle_de_case", case_usage))
	var pv_avant_usage := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_usage, "On peut marcher sur un placeable à usage qui ne bloque pas")
	_verifier(not cle_usage in GameState.pieges_declenches,
		"⭐ Le piège d'un placeable à USAGE ne part pas au pas")
	_egal(membre.pv_actuels, pv_avant_usage, "…et ses PV restent intacts")

	# --- Un COFFRE piégé : le pas ne déclenche pas son piège (il part à l'ouverture) -------------------
	_repartir(donjon, source, Vector2i(1, 5))
	var case_coffre := Vector2i(2, 5)
	var cle_coffre: String = str(donjon.call("_cle_de_case", case_coffre))
	var pv_avant_coffre := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_coffre, "Un coffre non bloquant se traverse")
	_verifier(not cle_coffre in GameState.pieges_declenches,
		"⭐ Le piège d'un COFFRE ne part pas au pas : il attend l'ouverture")
	_egal(membre.pv_actuels, pv_avant_coffre, "…et ses PV restent intacts")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 2. PIÈGE DÉSAMORCÉ : PLUS DE DÉCLENCHEMENT, ET PLUS DE GRIS DE MUR SUR LA MINIMAP
# ==============================================================================

func test_un_piege_desamorce_ne_se_declenche_plus_et_reprend_la_couleur_du_sol() -> void:
	var titre := "Une fois désamorcé, le piège ne part plus et sa case reprend la couleur du sol sur la minimap"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 3), 1)
	var membre := equipe.membres[0] as FicheEntite
	var case_piege := Vector2i(2, 3)
	var cle_piege: String = str(donjon.call("_cle_de_case", case_piege))
	var evt_piege: Dictionary = source.evenements_cases.get(case_piege, {})
	var couleur_piege: Variant = Fouille.get_couleur_carte(evt_piege)
	# Une case de sol ordinaire, sans événement, pour comparer la couleur de la minimap.
	var case_sol := Vector2i(5, 3)
	var cle_sol: String = str(donjon.call("_cle_de_case", case_sol))
	var couleur_sol: Color = donjon.call("_couleur_case_carte", case_sol, cle_sol) as Color
	_verifier(couleur_sol != Color.DIM_GRAY, "La case de sol de référence n'est pas grise comme un mur")

	# Le piège est repéré (état À LUI, `pieges_reveles`) : la minimap le montre en couleur de piège tant qu'il est ARMÉ.
	GameState.pieges_reveles.append(cle_piege)
	_egal(donjon.call("_couleur_case_carte", case_piege, cle_piege), couleur_piege,
		"Piège révélé et encore armé : la minimap le peint en couleur de piège")

	# Le désamorçage réussit (seuil 1 : le d20 réussit toujours), puis la case devient sûre.
	var pv_avant := membre.pv_actuels
	donjon.call("_on_bouton_desamorcer_pressed")
	_verifier(cle_piege in GameState.pieges_desamorces, "Le désamorçage marque le piège comme désamorcé")
	_verifier(not cle_piege in GameState.pieges_declenches, "…sans le déclencher")
	_egal(membre.pv_actuels, pv_avant, "…et l'équipe reste blessée de rien")

	var couleur_apres: Color = donjon.call("_couleur_case_carte", case_piege, cle_piege) as Color
	_verifier(couleur_apres != Color.DIM_GRAY,
		"⭐⭐⭐ Un piège désamorcé n'est plus peint en gris de mur sur la minimap")
	_verifier(couleur_apres != couleur_piege,
		"…il n'est plus peint en couleur de piège non plus")
	_egal(couleur_apres, couleur_sol,
		"⭐⭐ La case d'un piège désamorcé reprend la couleur ordinaire de sa case de sol")

	# Marcher sur la case désamorcée ne déclenche plus rien.
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_piege, "On marche sur la case désamorcée")
	_verifier(not cle_piege in GameState.pieges_declenches,
		"⭐⭐ Un piège DÉSAMORCÉ ne se déclenche pas au pas")
	_egal(membre.pv_actuels, pv_avant, "…et l'équipe ne perd aucun PV")
	_verifier(not str(donjon.get("journal_donjon")).contains(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
		"…un piège éteint ne déclenche pas non plus la posture de défense")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 3. LE PIÈGE REPÉRÉ FAIT JOUER LA POSTURE DE DÉFENSE, SELON LE SYSTÈME
# ==============================================================================

func test_un_piege_repere_fait_jouer_la_defense_selon_le_systeme() -> void:
	var titre := "Un piège repéré fait jouer la posture de défense : CA en d20, dégâts réduits en d100"
	_debut(titre)
	_isoler()
	var systeme_avant := GameState.systeme_de_regles

	# --- d20 : l'état « defense » est actif pendant le jet d'attaque, et il augmente la CA -------------
	var piege_d20 := FichePiege.new()
	piege_d20.nom = "Dards d'essai"
	piege_d20.jet_attaque = true
	piege_d20.bonus_attaque = 0
	piege_d20.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))

	var surpris := _un_membre("Torpierre surpris", 60)
	var regles_surpris := ReglesQuiObserveLaDefense.new()
	var equipe_surprise: Array[FicheEntite] = [surpris]
	var recit_surpris := Piege.declencher(piege_d20, equipe_surprise, regles_surpris)
	_verifier(not regles_surpris.defense_pendant,
		"Piège non repéré : aucun état de défense n'est posé pendant le jet d'attaque")
	_verifier(not str(recit_surpris).contains(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
		"…et le journal n'annonce pas de posture de défense")

	var en_garde := _un_membre("Torpierre en garde", 60)
	var armure_avant := en_garde.get_stat_totale("classe_armure")
	var regles_garde := ReglesQuiObserveLaDefense.new()
	var equipe_garde: Array[FicheEntite] = [en_garde]
	var recit_garde := Piege.declencher(piege_d20, equipe_garde, regles_garde, null, true)
	_verifier(regles_garde.defense_pendant,
		"⭐⭐ Piège repéré : l'état « Défense » est posé sur la cible pendant le jet d'attaque d20")
	_verifier(regles_garde.armure_pendante > armure_avant,
		"…et la défense que visent les règles d20 est plus haute pendant le déclenchement (%d → %d)"
		% [armure_avant, regles_garde.armure_pendante])
	_verifier(str(recit_garde).contains(Traduction.texte("PIEGE_REPERE_DEFENSE_TEXT")),
		"…le journal annonce la posture de défense")
	_verifier(not en_garde.a_le_statut("defense"),
		"…puis l'état est retiré : le mode défense ne reste pas allumé après le piège")
	_egal(en_garde.get_stat_totale("classe_armure"), armure_avant,
		"…et la CA revient à sa valeur ordinaire")

	# --- d100 : la posture réduit les DÉGÂTS DE PV d'une capacité du piège -----------------------------
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var regles_d100 := ReglesD100.new()
	var cap := _une_capacite_d100(20)
	var piege_capacite := FichePiege.new()
	piege_capacite.nom = "Lame d100"
	piege_capacite.capacite_d100 = cap

	var sans_garde := _un_membre("Sans garde d100", 200)
	var avec_garde := _un_membre("En garde d100", 200)
	var equipe_sans: Array[FicheEntite] = [sans_garde]
	var equipe_avec: Array[FicheEntite] = [avec_garde]
	Piege.declencher(piege_capacite, equipe_sans, regles_d100)
	Piege.declencher(piege_capacite, equipe_avec, regles_d100, null, true)
	var degats_sans := 200 - sans_garde.pv_actuels
	var degats_avec := 200 - avec_garde.pv_actuels
	_verifier(degats_sans > 0, "En d100, la capacité du piège blesse vraiment sans posture (%d dégâts)" % degats_sans)
	_verifier(degats_avec > 0 and degats_avec < degats_sans,
		"⭐⭐ Piège repéré en d100 : la posture de défense réduit les dégâts de PV (%d → %d)"
		% [degats_sans, degats_avec])
	_verifier(not avec_garde.a_le_statut("defense"),
		"…et l'état « Défense » est retiré après la résolution d100")

	# --- d100 sans capacité : l'effet direct du piège subit AUSSI la posture de défense ----------------
	var effet_direct := _un_effet(GameConstants.Effect.DAMAGE, "20")
	var piege_direct := FichePiege.new()
	piege_direct.nom = "Dalle d100"
	piege_direct.effets_piege.append(effet_direct)
	var direct_sans := _un_membre("Direct sans garde", 200)
	var direct_avec := _un_membre("Direct en garde", 200)
	var equipe_direct_sans: Array[FicheEntite] = [direct_sans]
	var equipe_direct_avec: Array[FicheEntite] = [direct_avec]
	Piege.declencher(piege_direct, equipe_direct_sans, regles_d100)
	Piege.declencher(piege_direct, equipe_direct_avec, regles_d100, null, true)
	var direct_degats_sans := 200 - direct_sans.pv_actuels
	var direct_degats_avec := 200 - direct_avec.pv_actuels
	_egal(direct_degats_sans, 20, "Sans posture, l'effet direct d100 inflige ses dégâts pleins")
	_egal(direct_degats_avec, floori(20.0 * ReglesD100.DEFENSE_FACTOR),
		"⭐⭐ Avec la posture, l'effet direct d100 suit le facteur de défense du système")

	GameState.systeme_de_regles = systeme_avant
	_vider_le_dossier_de_test()
	_fin(titre)

# ==============================================================================
# 4. UN PIÈGE QUI VIENT DE PARLER NE REDONNE PLUS SON INDICE PASSIF
# ==============================================================================

func test_un_piege_qui_se_declenche_ne_redonne_pas_son_indice_passif() -> void:
	var titre := "Après avoir marché sur un piège, le check passif ne redonne pas son indice"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var membre := equipe.membres[0] as FicheEntite
	# Perception 100 + seuil passif 1 : si le check passif était rejoué sur la case du piège, il réussirait
	# à coup sûr. C'est justement ce que le correctif interdit.
	membre.perception = 100
	membre.investigation = 100
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var case_dalle := Vector2i(2, 1)
	var cle_dalle: String = str(donjon.call("_cle_de_case", case_dalle))
	var evt_dalle: Dictionary = source.evenements_cases.get(case_dalle, {})
	var dalle := CaseDonjon.get_placeable(evt_dalle) as FichePlaceable
	var piege := dalle.trap if dalle != null else null
	if piege != null:
		piege.seuil_passif = 1
		piege.indice = "Une dalle sonne creux sous la botte."
		piege.text_message = "Un déclic, puis une lame jaillit !"
		donjon.call("_deplacer", 1)
		_egal(donjon.get("pos_joueur"), case_dalle, "Le pas mène sur la dalle piégée")
		_verifier(cle_dalle in GameState.pieges_declenches, "Le piège se déclenche au pas")
		_verifier(_journal_contient(donjon, piege.text_message), "…et son texte s'affiche")
		_verifier(not _journal_contient(donjon, piege.indice),
			"⭐⭐⭐ Le check passif n'est pas rejoué sur le pas du déclenchement : l'indice n'apparaît pas après coup")
		_egal(str(donjon.call("_check_passif")), "",
			"⭐⭐ Une fois le piège déclenché, sa case ne donne plus d'indice passif (même avec Perception 100)")
		_repartir(donjon, source, Vector2i(1, 1))
		_egal(str(donjon.call("_check_passif")), "",
			"…y compris depuis la case voisine qui le regarde")

		# Un piège DÉSAMORCÉ non plus : il est mort pour le check passif comme pour le pas.
		var case_desamorcee := Vector2i(2, 3)
		var cle_desamorcee: String = str(donjon.call("_cle_de_case", case_desamorcee))
		var dalle_desamorcee := CaseDonjon.get_placeable(
			source.evenements_cases.get(case_desamorcee, {})) as FichePlaceable
		if dalle_desamorcee != null and dalle_desamorcee.trap != null:
			dalle_desamorcee.trap.seuil_passif = 1
			dalle_desamorcee.trap.indice = "Un mécanisme désarmé."
			GameState.pieges_desamorces.append(cle_desamorcee)
			_repartir(donjon, source, Vector2i(1, 3))
			_egal(str(donjon.call("_check_passif")), "",
				"⭐ Un piège désamorcé ne redonne pas non plus d'indice passif")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 5. LE JOURNAL D'EXPÉDITION SURVIT AU CHANGEMENT DE SCÈNE D'UN COMBAT
# ==============================================================================

func test_le_journal_d_un_donjon_survit_au_retour_de_combat() -> void:
	var titre := "Le journal du donjon garde l'indice passif quand la scène est reconstruite après un combat"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var membre := equipe.membres[0] as FicheEntite
	membre.perception = 100

	# Un étage d'essai avec un placeable CACHÉ et non bloquant sur la case du pas : le check passif y parle.
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_journal_essai"
	etage.nom_affiche = "Étage du journal"
	etage.carte_grille = EditeurDeCarte.grille_neuve(7, 5)
	for y in range(1, 4):
		for x in range(1, 6):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0
	var cache := _un_placeable("cache_indice_journal_essai", CodesDonjon.SOL)
	cache.is_hidden = true
	cache.seuil_detection = 15
	cache.seuil_passif = 1
	cache.indice = "Un souffle froid glisse sous la pierre."
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": cache }
	var chemin := DOSSIER_ESSAI.path_join("etage_journal.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage du journal s'écrit")
	var source := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage

	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(2, 1), "Le pas mène sur la case cachée")
	_verifier(_journal_contient(donjon, cache.indice),
		"Le check passif a bien écrit son indice dans le journal avant tout combat")

	# SIMULER LE COMBAT : la scène du donjon est libérée, puis reconstruite au retour avec le MÊME GameState
	# (aucun nouvel appel à teleporter_equipe, comme le fait le retour de combat).
	var journal_avant: Array = (donjon.get("journal_donjon") as Array).duplicate()
	_lacher(donjon)
	var journal_survit := false
	for ligne in GameState.journal_donjon:
		if str(ligne).contains(cache.indice):
			journal_survit = true
	_verifier(journal_survit,
		"Le journal de l'expédition vit dans GameState, hors de la scène détruite")
	var donjon_retour: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon_retour)
	var journal_apres: Array = donjon_retour.get("journal_donjon") as Array
	var retrouve := false
	for ligne in journal_apres:
		if str(ligne).contains(cache.indice):
			retrouve = true
	_verifier(retrouve,
		"⭐⭐ Au retour du combat, la nouvelle scène du donjon retrouve l'indice passif dans son journal")
	var meme_debut := journal_apres.size() > journal_avant.size()
	if meme_debut:
		for i in range(journal_avant.size()):
			if journal_apres[i] != journal_avant[i]:
				meme_debut = false
	_verifier(meme_debut,
		"…le journal précédent est repris dans l'ordre, avant le message d'arrivée")
	var label := donjon_retour.get("journal") as RichTextLabel
	_verifier(label != null and label.text.contains(cache.indice),
		"…et le panneau visible à l'écran l'affiche toujours")
	_egal(donjon_retour.get("pos_joueur"), Vector2i(2, 1),
		"…en reprenant sur la case où le combat avait éclaté")

	_lacher(donjon_retour)
	# Une NOUVELLE entrée dans le donjon repart avec un journal vide.
	GameState.teleporter_equipe(equipe, GameState.site_actuel)
	var journal_neuf := false
	for ligne in GameState.journal_donjon:
		if str(ligne).contains(cache.indice):
			journal_neuf = true
	_verifier(not journal_neuf,
		"Une nouvelle entrée dans le donjon ne montre pas le journal de l'expédition précédente")
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 6. UN COFFRE CACHÉ, VERROUILLÉ ET PIÉGÉ NE SE TRAHIT PAS
# ==============================================================================

## Un étage d'essai avec un coffre à la fois CACHÉ (is_hidden), BLOQUANT (bloque_le_passage),
## VERROUILLÉ (serrure + solidité) et PIÉGÉ (dard à texte propre) — la configuration signalée par l'auteur.
func _ecrire_un_etage_du_coffre_cache() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_coffre_cache_essai"
	etage.nom_affiche = "Étage du coffre caché"
	etage.carte_grille = EditeurDeCarte.grille_neuve(7, 5)
	for y in range(1, 4):
		for x in range(1, 6):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0
	var coffre := _un_placeable("coffre_cache_piege_essai", CodesDonjon.COFFRE)
	coffre.is_hidden = true
	coffre.bloque_le_passage = true
	coffre.serrure_difficulte = 12
	coffre.dd_solidite_d20 = 15
	coffre.dd_fouille = 15
	coffre.goldvalue_cache = "12"
	coffre.description_cachee = "Un double fond sous le couvercle."
	var piege := _un_piege("Dard de coffre d'essai", 15)
	piege.text_message = "Un dard d'essai jaillit de la serrure !"
	piege.indice = "La serrure semble suspecte."
	coffre.trap = piege
	etage.set_code_case(Vector2i(2, 1), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": coffre }
	var chemin := DOSSIER_ESSAI.path_join("etage_coffre_cache.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage du coffre caché s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func test_un_coffre_cache_verrouille_et_piege_ne_parle_pas_avant_d_etre_trouve() -> void:
	var titre := "Un coffre caché, verrouillé et piégé barre le passage sans déclencher ni révéler son piège"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var membre := equipe.membres[0] as FicheEntite
	var source := _ecrire_un_etage_du_coffre_cache()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var case_coffre := Vector2i(2, 1)
	var cle_coffre: String = str(donjon.call("_cle_de_case", case_coffre))
	var evt_coffre: Dictionary = source.evenements_cases.get(case_coffre, {})
	var coffre := CaseDonjon.get_placeable(evt_coffre) as FichePlaceable
	var piege := coffre.trap if coffre != null else null
	if coffre != null and piege != null:
		_verifier(CaseDonjon.get_message(evt_coffre) == piege.text_message,
			"Le message du PIÈGE reste disponible pour le jour où il se déclenche (Piege.declencher)")
		_egal(CaseDonjon.get_message_de_la_case(evt_coffre), "",
			"…mais le message propre à la CASE ne prend pas celui du piège")
		var pv_avant := membre.pv_actuels

		# 1. CACHÉ et non révélé : il barre, sans se trahir.
		donjon.call("_deplacer", 1)
		_egal(donjon.get("pos_joueur"), Vector2i(1, 1),
			"Un coffre caché qui bloque retient l'équipe sur sa case")
		_verifier(not cle_coffre in GameState.pieges_declenches,
			"⭐ Avancer sur le coffre caché ne déclenche pas son piège")
		_egal(membre.pv_actuels, pv_avant, "…et ne blesse personne")
		_egal(_derniere_ligne(donjon), Traduction.texte("DONJON_DEPLACER_TEXT_OBSTACLE_CACHE"),
			"⭐⭐ Le blocage d'un placeable caché non révélé reste neutre")
		_verifier(not _journal_contient(donjon, piege.text_message),
			"⭐⭐⭐ Le texte du piège ne s'affiche pas en boucle pendant qu'on tente d'avancer")
		donjon.call("_deplacer", 1)
		_verifier(not _journal_contient(donjon, piege.text_message),
			"…même en insistant")
		_egal(donjon.call("_coffre_a_ouvrir"), Vector2i(-1, -1),
			"Avant la Fouille, le coffre caché n'est pas proposé au geste Activer/Ouvrir")
		_egal(donjon.call("_serrure_a_portee"), Vector2i(-1, -1),
			"…ni sa serrure au crochetage")
		_egal(donjon.call("_chose_a_enfoncer"), Vector2i(-1, -1),
			"…ni sa solidité à l'enfoncement")
		donjon.call("_on_bouton_activer_pressed")
		_egal(_derniere_ligne(donjon), Traduction.texte("DONJON_BOUTON_ACTIVER_TEXT_RIEN_ACTIVER"),
			"…et E ne trahit pas sa présence")

		# 2. RÉVÉLÉ par la Fouille : il apparaît, dit qu'il est fermé, et garde son piège pour l'ouverture.
		GameState.cases_revelees.append(cle_coffre)
		donjon.call("_actualiser_vue")
		_verifier(not bool(donjon.call("_placeable_cache_non_revele", case_coffre)),
			"La case révélée n'est plus cachée")
		_egal(donjon.call("_coffre_a_ouvrir"), case_coffre, "Une fois trouvé, le coffre s'offre au geste")
		_egal(donjon.call("_serrure_a_portee"), case_coffre, "…et sa serrure au crochetage")
		_egal(donjon.call("_chose_a_enfoncer"), case_coffre, "…et sa solidité à l'enfoncement")
		donjon.call("_deplacer", 1)
		_egal(donjon.get("pos_joueur"), Vector2i(1, 1), "Le coffre fermé bloque toujours le passage")
		_egal(_derniere_ligne(donjon),
			Traduction.texte("DONJON_EVENEMENT_CASE_TEXT_COFFRE_FERME") % Touches.nom_de_touche(Touches.touche_de(Touches.ENTRER)),
			"Le blocage d'un coffre visible dit qu'il est fermé, pas qu'un piège se déclenche")
		_verifier(not cle_coffre in GameState.pieges_declenches and membre.pv_actuels == pv_avant,
			"Toujours aucun piège déclenché ni PV perdu")
		donjon.call("_on_bouton_activer_pressed")
		_egal(_derniere_ligne(donjon), Traduction.texte("DONJON_PEUT_OUVRIR_LE_COFFRE_TEXT_SERRURE"),
			"Verrouillé, le coffre refuse le geste et le dit")
		_verifier(not cle_coffre in GameState.pieges_declenches and membre.pv_actuels == pv_avant,
			"Le verrou passe avant le piège : rien ne part")

		# 3. SERRURE CÉDÉE : l'ouverture déclenche pour de bon le piège, une seule fois.
		GameState.serrures_ouvertes.append(cle_coffre)
		donjon.call("_on_bouton_activer_pressed")
		_verifier(cle_coffre in GameState.pieges_declenches,
			"⭐⭐ Serrure cédée : ouvrir le coffre déclenche ENFIN son piège")
		_verifier(membre.pv_actuels < pv_avant,
			"…et le piège blesse vraiment (%d → %d PV)" % [pv_avant, membre.pv_actuels])
		_egal(_journal_compte(donjon, piege.text_message), 1,
			"…son texte s'affiche une seule fois, au vrai déclenchement")
		_verifier(cle_coffre in GameState.coffres_ouverts, "Le coffre est ouvert")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 7. UN PIÈGE DÉCLENCHÉ NE SE RÉVÈLE PLUS À LA FOUILLE
# ==============================================================================

## Le scénario signalé : le piège a PARLÉ (il est dans `pieges_declenches`), puis on fouille —
## la fouille ne doit plus « repérer » un piège qui n'existe plus, ni le peindre sur la minimap
## comme s'il était encore armé. Un piège désamorcé est dans le même cas.
func test_un_piege_rearmable_repart_a_chaque_pas() -> void:
	var titre := "Un piège réarmable repart à chaque pas ; un piège ordinaire reste déclenché une fois pour toutes"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()

	# L'étage d'essai : une dalle RÉARMABLE sur (2, 1), une dalle ORDINAIRE sur (2, 2).
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_piege_rearmable"
	etage.nom_affiche = "Étage du piège réarmable"
	etage.carte_grille = EditeurDeCarte.grille_neuve(9, 7)
	for y in range(1, 4):
		for x in range(1, 6):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	var dalle_rearmable := _un_placeable("dalle_rearmable_essai", CodesDonjon.SOL)
	var piege_rearmable := _un_piege("Dalle qui se réarme", 15)
	piege_rearmable.reutilisable = true
	dalle_rearmable.trap = piege_rearmable
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": dalle_rearmable }

	var dalle_ordinaire := _un_placeable("dalle_ordinaire_essai", CodesDonjon.SOL)
	dalle_ordinaire.trap = _un_piege("Dalle ordinaire", 15)
	etage.evenements_cases[Vector2i(2, 2)] = { "type": "PLACEABLE", "placeable": dalle_ordinaire }

	var chemin := DOSSIER_ESSAI.path_join("etage_piege_rearmable.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	var etage_lu := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	var donjon := _ouvrir_le_donjon(etage_lu, equipe, Vector2i(1, 1), 1)
	var membre := equipe.membres[0] as FicheEntite
	var cle_rearmable: String = str(donjon.call("_cle_de_case", Vector2i(2, 1)))
	var cle_ordinaire: String = str(donjon.call("_cle_de_case", Vector2i(2, 2)))

	# 1er pas sur la dalle réarmable : elle parle, et ne s'inscrit PAS dans la mémoire des déclenchés.
	var pv_avant := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(2, 1), "On marche sur la dalle réarmable")
	_verifier(membre.pv_actuels < pv_avant, "Le piège réarmable blesse au premier pas")
	_verifier(not cle_rearmable in GameState.pieges_declenches,
		"Un piège réarmable ne s'inscrit pas dans les pièges déclenchés : il reste armé")

	# 2e pas sur la MÊME dalle : elle repart (c'est ce qui manquait).
	var pv_apres_premier := membre.pv_actuels
	_repartir(donjon, etage_lu, Vector2i(1, 1))
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(2, 1), "On revient sur la dalle réarmable")
	_verifier(membre.pv_actuels < pv_apres_premier,
		"⭐⭐⭐ Le piège réarmable repart au pas suivant (%d → %d PV)" % [pv_apres_premier, membre.pv_actuels])

	# La dalle ORDINAIRE, elle, s'inscrit et ne repart pas.
	_repartir(donjon, etage_lu, Vector2i(1, 2))
	var pv_avant_ordinaire := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(2, 2), "On marche sur la dalle ordinaire")
	_verifier(membre.pv_actuels < pv_avant_ordinaire, "Le piège ordinaire blesse")
	_verifier(cle_ordinaire in GameState.pieges_declenches,
		"Un piège ordinaire reste à usage unique : il s'inscrit dans les déclenchés")
	var pv_apres_ordinaire := membre.pv_actuels
	_repartir(donjon, etage_lu, Vector2i(1, 2))
	donjon.call("_deplacer", 1)
	_egal(membre.pv_actuels, pv_apres_ordinaire,
		"…et repasser dessus ne fait plus rien")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


func test_un_piege_declenche_ne_se_redecouvre_plus_a_la_fouille() -> void:
	var titre := "Un piège déclenché ou désamorcé ne se révèle plus à la Fouille, et n'est plus peint sur la minimap"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var membre := equipe.membres[0] as FicheEntite
	# Un fouilleur qui réussit à coup sûr : sans le correctif, la Fouille repérerait le piège déclenché.
	membre.perception = 100
	membre.investigation = 100
	membre.intelligence = 100
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var case_dalle := Vector2i(2, 1)
	var cle_dalle: String = str(donjon.call("_cle_de_case", case_dalle))
	var evt_dalle: Dictionary = source.evenements_cases.get(case_dalle, {})
	var dalle := CaseDonjon.get_placeable(evt_dalle) as FichePlaceable
	var piege := dalle.trap if dalle != null else null
	if piege == null:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	piege.nom = "Dard d'essai"
	piege.text_message = "Un dard jaillit de la serrure d'essai !"
	piege.seuil_detection = 1

	# 1. Le pas déclenche le piège : il existe encore au moment où il parle…
	var pv_avant := membre.pv_actuels
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_dalle, "Le pas mène sur la dalle piégée")
	_verifier(cle_dalle in GameState.pieges_declenches, "Le piège se déclenche au pas")
	_verifier(membre.pv_actuels < pv_avant, "…et blesse vraiment l'équipe")
	_verifier(not cle_dalle in GameState.pieges_reveles, "Le piège n'avait pas été repéré avant de partir")

	# 2. …mais une FOUILLE ensuite ne le repère plus : il n'existe plus.
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(not cle_dalle in GameState.pieges_reveles,
		"⭐⭐⭐ Après son déclenchement, la Fouille ne repère plus le piège disparu")
	_verifier(not _journal_contient(donjon, piege.nom),
		"…et le journal ne raconte plus « repère Dard d'essai »")

	# 3. Même s'il avait été repéré avant de partir, un piège déclenché ne se peint plus en couleur de
	#    piège sur la minimap (comme un piège désamorcé).
	var couleur_piege: Variant = Fouille.get_couleur_carte(evt_dalle)
	_verifier(couleur_piege != null, "La case du piège a une couleur de piège")
	GameState.pieges_reveles.append(cle_dalle)
	var couleur_apres: Color = donjon.call("_couleur_case_carte", case_dalle, cle_dalle) as Color
	if couleur_piege != null:
		var couleur_piege_color: Color = couleur_piege as Color
		_verifier(couleur_apres != couleur_piege_color,
			"⭐⭐ Un piège déclenché n'est plus peint en couleur de piège sur la minimap")
	var case_sol := Vector2i(5, 1)
	var cle_sol: String = str(donjon.call("_cle_de_case", case_sol))
	var couleur_sol: Color = donjon.call("_couleur_case_carte", case_sol, cle_sol) as Color
	_egal(couleur_apres, couleur_sol, "…la case reprend la couleur ordinaire de son sol")

	# 4. Un piège DÉSAMORCÉ non plus : la Fouille active l'ignore lui aussi.
	var case_desamorcee := Vector2i(2, 3)
	var cle_desamorcee: String = str(donjon.call("_cle_de_case", case_desamorcee))
	GameState.pieges_desamorces.append(cle_desamorcee)
	donjon.set("pos_joueur", Vector2i(1, 3))
	donjon.call("_actualiser_vue")
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(not cle_desamorcee in GameState.pieges_reveles,
		"⭐ Un piège désamorcé ne se révèle pas non plus à la Fouille")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)

