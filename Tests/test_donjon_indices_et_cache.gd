extends Node

## LES INDICES PASSIFS ET LE BUTIN CACHÉ DANS LE DONJON (Scenes/Dungeon/dungeon.gd).
##
## Ce qui est verrouillé ici — le MÉCANISME, avec des fiches d'essai montées sur place :
##  • le CHECK PASSIF automatique (aucun bouton) : l'indice du PIÈGE d'abord (sur sa FichePiege), puis
##    celui du PLACEABLE CACHÉ (`is_hidden`, sur sa FichePlaceable) — les deux sont indépendants — et
##    celui du BUTIN CACHÉ, avec SON propre `seuil_passif_cache` / `texte_indice`, seulement quand le
##    placeable a été UTILISÉ ou OUVERT ;
##  • un placeable CACHÉ (`is_hidden`) donne son indice passif avant d'être révélé, et la Fouille active le
##    révèle ; sa section « Chose cachée » ne sert qu'à ça ;
##  • la recherche ACTIVE du BUTIN CACHÉ n'a lieu qu'après usage / ouverture (et piège neutralisé), et le
##    récit porte son `texte_decouvert` ;
##  • un désamorçage raté de plus de cinq points qui déclenche un piège PREMIER prend CELUI QUI DÉSAMORÇAIT,
##    pas la tête de troupe ; un piège ÉQUIPE prend tout le monde.
##
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde à
## l'ouverture d'un coffre et à chaque pas.

const DOSSIER_ESSAI: String = "user://test_tmp/indices_et_cache"

var echecs: Array[String] = []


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
	# ⚠️ Les écritures d'abord : le donjon sauvegarde à chaque pas et à l'ouverture d'un coffre.
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test indices et cache"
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


## Un membre d'essai : caractéristiques à 10 (modificateurs 0), 60 PV (le piège d'essai ne le tue pas).
func _un_membre(nom: String, investigation: int = 0, desamorcage: int = 0, perception: int = 0) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 60
	fiche.pv_actuels = 60
	fiche.force = 10
	fiche.dexterite = 10
	fiche.constitution = 10
	fiche.intelligence = 10
	fiche.sagesse = 10
	fiche.chance = 10
	fiche.investigation = investigation
	fiche.desamorcage = desamorcage
	fiche.perception = perception
	return fiche


func _une_equipe(membres: Array[FicheEntite]) -> PartyData:
	var equipe := GameState.creer_equipe("Les Chercheurs")
	for membre in membres:
		GameState.guilde_personnages.append(membre)
		GameState.ajouter_membre(equipe, membre)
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


## Un piège d'essai : des dégâts fixes de 4, sans sauvegarde (déterministe).
func _un_piege(nom: String, detection: int, desamorcage: int, cible: GameConstants.CiblagePiege) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = nom
	piege.seuil_detection = detection
	piege.seuil_desamorcage = desamorcage
	piege.cible = cible
	piege.seuil_passif = 99
	piege.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))
	return piege


func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_indices_et_cache"
	etage.nom_affiche = "Étage des indices"
	etage.carte_grille = EditeurDeCarte.grille_neuve(11, 13)
	for y in range(13):
		etage.set_code_case(Vector2i(1, y), CodesDonjon.SOL)
		etage.set_code_case(Vector2i(2, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# 1. (2,1) — un placeable CACHÉ et PIÉGÉ : le piège a son indice à lui, le placeable le sien.
	var autel := _un_placeable("autel_piege_essai", CodesDonjon.SOL)
	autel.is_hidden = true
	autel.seuil_detection = 20
	autel.seuil_passif = 10
	autel.indice = "Un autel sous la poussière."
	var piege_de_l_autel := _un_piege("Dalle de l'autel", 15, 15, GameConstants.CiblagePiege.EQUIPE)
	piege_de_l_autel.seuil_passif = 10
	piege_de_l_autel.indice = "Un déclic sous la dalle."
	autel.trap = piege_de_l_autel
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": autel }

	# 2. (2,5) — un coffre CACHÉ : son indice passif et sa révélation sont la section « Chose cachée ».
	var coffre_cache := _un_placeable("coffre_cache_essai", CodesDonjon.COFFRE)
	coffre_cache.is_hidden = true
	coffre_cache.seuil_detection = 20
	coffre_cache.seuil_passif = 10
	coffre_cache.indice = "Une porte de coffre sous la poussière."
	coffre_cache.description_cachee = "Un coffre de pierre dissimulé sous la toile."
	etage.set_code_case(Vector2i(2, 5), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 5)] = { "type": "PLACEABLE", "placeable": coffre_cache }

	# 2 bis. (2,3) — un coffre VISIBLE avec un BUTIN CACHÉ et SON PROPRE indice passif : rien n'est emprunté
	# aux champs `seuil_passif` / `indice` de la chose cachée.
	var coffre_indice_cache := _un_placeable("coffre_indice_cache_essai", CodesDonjon.COFFRE)
	coffre_indice_cache.dd_fouille = 1
	coffre_indice_cache.goldvalue_cache = "5"
	coffre_indice_cache.seuil_passif_cache = 10
	coffre_indice_cache.texte_indice = "Le fond du coffre semble trop haut."
	coffre_indice_cache.texte_decouvert = "Un double fond sous la paille."
	# Les champs de la CHOSE CACHÉE restent vides et ne servent jamais au butin.
	coffre_indice_cache.indice = "Ce texte appartient à la chose cachée."
	coffre_indice_cache.description_cachee = "Ce texte appartient à la chose cachée."
	etage.set_code_case(Vector2i(2, 3), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 3)] = { "type": "PLACEABLE", "placeable": coffre_indice_cache }

	# 3. (2,7) — un coffre VISIBLE avec un BUTIN CACHÉ : la cache ne se cherche qu'une fois OUVERT.
	var coffre_cache_butin := _un_placeable("coffre_butin_cache_essai", CodesDonjon.COFFRE)
	coffre_cache_butin.dd_fouille = 1
	coffre_cache_butin.goldvalue_cache = "40"
	coffre_cache_butin.seuil_passif_cache = 99
	coffre_cache_butin.texte_indice = "Le fond sonne creux."
	coffre_cache_butin.texte_decouvert = "Un double fond sous la paille."
	etage.set_code_case(Vector2i(2, 7), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 7)] = { "type": "PLACEABLE", "placeable": coffre_cache_butin }

	# 4. (2,9) — un placeable à USAGE et à butin caché que son PIÈGE ARMÉ protège encore.
	var protege := _un_placeable("autel_protege_essai", CodesDonjon.SOL)
	protege.dd_fouille = 1
	protege.goldvalue_cache = "9"
	protege.texte_decouvert = "Une bourse sous la pierre."
	protege.effets_utilisation.append(_un_effet(GameConstants.Effect.HEAL, "1"))
	protege.trap = _un_piege("Piège de l'autel protégé", 15, 15, GameConstants.CiblagePiege.EQUIPE)
	etage.evenements_cases[Vector2i(2, 9)] = { "type": "PLACEABLE", "placeable": protege }

	# 5. (2,11) et (2,12) — deux pièges à désamorcer : PREMIER (cible le désamorceur) et ÉQUIPE.
	var dalle_premier := _un_placeable("dalle_premier_essai", CodesDonjon.SOL)
	dalle_premier.trap = _un_piege("Dalle première", 5, 1000, GameConstants.CiblagePiege.PREMIER)
	etage.evenements_cases[Vector2i(2, 11)] = { "type": "PLACEABLE", "placeable": dalle_premier }
	var dalle_equipe := _un_placeable("dalle_equipe_essai", CodesDonjon.SOL)
	dalle_equipe.trap = _un_piege("Dalle d'équipe", 5, 1000, GameConstants.CiblagePiege.EQUIPE)
	etage.evenements_cases[Vector2i(2, 12)] = { "type": "PLACEABLE", "placeable": dalle_equipe }

	var chemin := DOSSIER_ESSAI.path_join("etage_indices.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


## Un donjon d'essai monté sur un site de passage : `charger_etage` l'ouvre directement sur l'étage source.
func _ouvrir_le_donjon(etage: DonjonEtage, equipe: PartyData, depart: Vector2i, direction: int) -> Node:
	var site := FicheSite.new()
	site.id = "donjon_indices_essai"
	site.nom = "Donjon des indices"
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


## ==============================================================================
## 1. LE CHECK PASSIF : LE PIÈGE D'ABORD, PUIS LE PLACEABLE CACHÉ
## ==============================================================================

func test_l_indice_passif_du_piege_puis_du_placeable() -> void:
	var titre := "Check passif : l'indice du piège d'abord, celui du placeable caché ensuite"
	_debut(titre)
	_isoler()
	# Perception 30 : le check passif (1d20 min 1 + 30) passe toujours un seuil de 10, et jamais un
	# seuil de 99 (d20 max 20 + 30 = 50) — les issues sont donc certaines malgré le dé du moteur.
	var equipe := _une_equipe([_un_membre("Torpierre", 0, 0, 30)])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 1), 1)
	var case_autel := Vector2i(2, 1)
	var autel := CaseDonjon.get_placeable(source.evenements_cases.get(case_autel, {})) as FichePlaceable
	var piege := autel.trap if autel != null else null
	_verifier(autel != null and piege != null, "L'autel piégé et caché est bien posé devant le départ")
	if autel != null and piege != null:
		var phrase: String = str(donjon.call("_check_passif"))
		_verifier(phrase.contains(piege.indice),
			"Le check passif automatique donne l'indice du PIÈGE en premier : « %s »" % phrase)
		_verifier(not phrase.contains(autel.indice), "…et pas celui du placeable")

		# Le piège devient trop fin pour la perception passive : c'est l'indice du PLACEABLE qui sort.
		piege.seuil_passif = 99
		phrase = str(donjon.call("_check_passif"))
		_verifier(phrase.contains(autel.indice),
			"Le piège hors d'atteinte, l'indice du PLACEABLE caché prend le relais : « %s »" % phrase)
		_verifier(not phrase.contains(piege.indice), "…le sien seulement")

		# Plus rien à portée de perception : aucun indice.
		autel.seuil_passif = 99
		_egal(str(donjon.call("_check_passif")), "", "Deux seuils passifs hors de portée : aucun indice")

		# Une fois les DEUX choses révélées (placeable et piège, chacun son état), le check passif se tait.
		piege.seuil_passif = 10
		autel.seuil_passif = 10
		var cle_autel := str(donjon.call("_cle_de_case", case_autel))
		GameState.cases_revelees.append(cle_autel)
		_verifier(str(donjon.call("_check_passif")).contains(piege.indice),
			"Un placeable révélé ne fait pas taire le piège qui n'a pas encore été repéré")
		GameState.pieges_reveles.append(cle_autel)
		_egal(str(donjon.call("_check_passif")), "", "Les deux choses révélées : plus d'indice")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## 2. UN PLACEABLE CACHÉ DONNE SON INDICE AVANT D'ÊTRE RÉVÉLÉ, PUIS LA FOUILLE LE RÉVÈLE
## ==============================================================================

func test_un_placeable_cache_donne_son_indice_avant_d_etre_revele() -> void:
	var titre := "Un placeable caché donne son indice passif avant d'être révélé, et la Fouille active le révèle"
	_debut(titre)
	_isoler()
	# Perception 30 (indice passif toujours réussi) et Investigation 30 (révélation active toujours réussie).
	var equipe := _une_equipe([_un_membre("Torpierre", 30, 0, 30)])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 5), 1)
	var case_coffre := Vector2i(2, 5)
	var cle := str(donjon.call("_cle_de_case", case_coffre))
	var coffre := CaseDonjon.get_placeable(source.evenements_cases.get(case_coffre, {})) as FichePlaceable
	_verifier(coffre != null, "Le coffre caché est posé devant le départ")
	if coffre != null:
		_verifier(str(donjon.call("_check_passif")).contains(coffre.indice),
			"Coffre caché non révélé : le check passif donne déjà son indice")
		_egal(donjon.call("_coffre_a_ouvrir"), Vector2i(-1, -1),
			"…mais il ne s'offre pas encore au geste E")
		donjon.call("_on_bouton_fouiller_pressed")
		_verifier(cle in GameState.cases_revelees, "La Fouille active réussie révèle le placeable caché")
		_verifier(not cle in GameState.coffres_ouverts,
			"…sans l'ouvrir pour autant : la révélation le montre, rien de plus")
		_verifier(_journal_contient(donjon, coffre.description_cachee),
			"Le journal raconte la révélation avec `description_cachee` : « %s »" % coffre.description_cachee)
		_verifier(not cle in GameState.pieges_declenches, "Aucun piège n'est déclenché par la simple fouille")
		_egal(donjon.call("_coffre_a_ouvrir"), case_coffre,
			"Le coffre révélé s'offre maintenant au geste E")
		donjon.call("_on_bouton_activer_pressed")
		_verifier(cle in GameState.coffres_ouverts, "…et le geste E l'ouvre ensuite")
		_egal(str(donjon.call("_check_passif")), "",
			"Une fois révélé, le placeable caché ne redonne plus d'indice")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## 2 bis. L'INDICE PASSIF DU BUTIN CACHÉ (SON PROPRE SEUIL ET SON PROPRE TEXTE)
## ==============================================================================

func test_l_indice_passif_du_butin_cache() -> void:
	var titre := "L'indice passif du butin caché : son texte à lui, après l'ouverture, puis plus rien"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe([_un_membre("Torpierre", 0, 0, 30)])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 3), 1)
	var case_coffre := Vector2i(2, 3)
	var cle := str(donjon.call("_cle_de_case", case_coffre))
	var coffre := CaseDonjon.get_placeable(source.evenements_cases.get(case_coffre, {})) as FichePlaceable
	_verifier(coffre != null and coffre.a_un_butin_cache(),
		"Le coffre à indice porte un butin caché")
	if coffre != null:
		_egal(str(donjon.call("_check_passif")), "",
			"Coffre FERMÉ : l'indice de son butin caché n'est pas encore joué")
		donjon.call("_ouvrir_coffre", case_coffre)
		_verifier(str(donjon.get("dernier_indice")).contains(coffre.texte_indice),
			"À l'OUVERTURE, le check passif donne le `texte_indice` du butin caché : « %s »" % str(donjon.get("dernier_indice")))
		_verifier(not str(donjon.get("dernier_indice")).contains(coffre.indice),
			"…et jamais l'`indice` de la chose cachée")
		_verifier(str(donjon.call("_check_passif")).contains(coffre.texte_indice),
			"…tant que la cache n'est pas trouvée, le check passif de proximité le redonne")
		donjon.call("_on_bouton_fouiller_pressed")
		_verifier(cle in GameState.butins_caches_trouves,
			"La fouille active trouve le butin caché")
		_verifier(_journal_contient(donjon, coffre.texte_decouvert),
			"Le récit porte le `texte_decouvert` du butin caché : « %s »" % coffre.texte_decouvert)
		_verifier(not _journal_contient(donjon, coffre.description_cachee),
			"…et pas la `description_cachee` de la chose cachée")
		_egal(str(donjon.call("_check_passif")), "",
			"La cache trouvée, le check passif n'a plus de butin caché à signaler")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## 3. LE BUTIN CACHÉ : SEULEMENT UTILISÉ OU OUVERT, ET PIÈGE NEUTRALISÉ
## ==============================================================================

func test_le_butin_cache_se_cherche_apres_ouverture_et_desamorcage() -> void:
	var titre := "La fouille active ne cherche le butin caché qu'après usage ou ouverture, et piège neutralisé"
	_debut(titre)
	_isoler()
	var membre_essai := _un_membre("Torpierre", 0, 0)
	# Blessé d'un point : le soin de l'autel produit alors un récit (un soin sur des PV pleins ne dit rien).
	membre_essai.pv_actuels = membre_essai.pv_max - 1
	var equipe := _une_equipe([membre_essai])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# --- A. Un coffre visible : fermé, la cache reste introuvable ; ouvert, elle tombe et se raconte ------
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 7), 1)
	var case_coffre := Vector2i(2, 7)
	var cle_coffre := str(donjon.call("_cle_de_case", case_coffre))
	var coffre := CaseDonjon.get_placeable(source.evenements_cases.get(case_coffre, {})) as FichePlaceable
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(not cle_coffre in GameState.butins_caches_trouves,
		"Coffre fermé : la fouille active ne trouve pas le butin caché")

	donjon.call("_ouvrir_coffre", case_coffre)
	_verifier(cle_coffre in GameState.coffres_ouverts, "Le coffre est ouvert")
	var or_avant := GameState.gold
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(cle_coffre in GameState.butins_caches_trouves,
		"Coffre OUVERT : la fouille active (investigation) révèle le butin caché")
	if coffre != null:
		_egal(GameState.gold, or_avant + int(coffre.goldvalue_cache),
			"…et l'or caché tombe dans la bourse")
		_verifier(_journal_contient(donjon, coffre.texte_decouvert),
			"Le récit porte le `texte_decouvert` du butin caché : « %s »" % coffre.texte_decouvert)
	else:
		_verifier(false, "Le coffre à butin caché est introuvable dans l'étage d'essai")

	# Une cache ne se trouve qu'UNE fois.
	var or_apres := GameState.gold
	donjon.call("_on_bouton_fouiller_pressed")
	_egal(GameState.gold, or_apres, "Fouiller encore ne redonne pas la cache")
	_lacher(donjon)

	# --- B. Un placeable à USAGE et PIÈGE ARMÉ : ni neutralisé seul, ni utilisé sans usage ------------------
	donjon = _ouvrir_le_donjon(source, equipe, Vector2i(1, 9), 1)
	var case_autel := Vector2i(2, 9)
	var cle_autel := str(donjon.call("_cle_de_case", case_autel))
	var autel := CaseDonjon.get_placeable(source.evenements_cases.get(case_autel, {})) as FichePlaceable
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(not cle_autel in GameState.butins_caches_trouves,
		"Piège armé : la fouille active ne cherche pas encore le butin caché")
	GameState.pieges_desamorces.append(cle_autel)
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(not cle_autel in GameState.butins_caches_trouves,
		"Piège neutralisé mais placeable NON UTILISÉ : le butin caché reste introuvable")
	donjon.call("_on_bouton_activer_pressed")
	_verifier(GameState.usages_placeables.has(cle_autel), "Le placeable à usage a été activé")
	var or_avant_autel := GameState.gold
	donjon.call("_on_bouton_fouiller_pressed")
	_verifier(cle_autel in GameState.butins_caches_trouves,
		"Placeable UTILISÉ (et piège neutralisé) : la fouille active révèle alors le butin caché")
	if autel != null:
		_egal(GameState.gold, or_avant_autel + int(autel.goldvalue_cache), "…et son or tombe")
		_verifier(_journal_contient(donjon, autel.texte_decouvert), "…avec son `texte_decouvert`")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## 4. L'ÉCHEC CUISANT DE DÉSAMORÇAGE : LE DÉSAMORCEUR PREND LE PIÈGE
## ==============================================================================

func test_l_echec_cuisant_de_desamorcage_prend_le_desamorceur() -> void:
	var titre := "Échec cuisant de désamorçage : un piège PREMIER prend le désamorceur, un piège ÉQUIPE tout le monde"
	_debut(titre)
	_isoler()
	# Ragnar est en TÊTE de l'ordre de marche et meilleur enquêteur ; Vesper, en second, est la meilleure
	# en crochetage / désamorçage : c'est donc elle que `Piege.desamorcer` désigne.
	var ragnar := _un_membre("Ragnar", 30, 0)
	var vesper := _un_membre("Vesper", 0, 30)
	var equipe := _une_equipe([ragnar, vesper])
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe, Vector2i(1, 11), 1)
	var case_premier := Vector2i(2, 11)
	var cle_premier := str(donjon.call("_cle_de_case", case_premier))
	GameState.pieges_reveles.append(cle_premier)
	donjon.call("_on_bouton_desamorcer_pressed")
	_verifier(cle_premier in GameState.pieges_declenches,
		"Contre 1000, le désamorçage échoue de loin et DÉCLENCHE le piège")
	_verifier(vesper.pv_actuels < vesper.pv_max,
		"Le piège PREMIER prend Vesper, celle qui désamorçait (%d PV)" % vesper.pv_actuels)
	_egal(ragnar.pv_actuels, ragnar.pv_max,
		"…et pas Ragnar, la tête de troupe, qui n'a rien tenté")
	_lacher(donjon)

	# Le même échec cuisant sur un piège ÉQUIPE : tout le monde encaisse.
	var ragnar_avant := ragnar.pv_actuels
	var vesper_avant := vesper.pv_actuels
	donjon = _ouvrir_le_donjon(source, equipe, Vector2i(1, 12), 1)
	var case_equipe := Vector2i(2, 12)
	var cle_equipe := str(donjon.call("_cle_de_case", case_equipe))
	GameState.pieges_reveles.append(cle_equipe)
	donjon.call("_on_bouton_desamorcer_pressed")
	_verifier(cle_equipe in GameState.pieges_declenches, "Le piège ÉQUIPE se déclenche aussi")
	_verifier(ragnar.pv_actuels < ragnar_avant, "Le piège ÉQUIPE prend la tête de troupe")
	_verifier(vesper.pv_actuels < vesper_avant, "…et la désamorceuse")
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
