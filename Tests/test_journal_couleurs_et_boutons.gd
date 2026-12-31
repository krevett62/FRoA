extends Node

## LE JOURNAL EN COULEUR, L'INDICE PASSIF ANNONCÉ, ET LES BOUTONS QUI SUIVENT L'ÉTAT RÉEL.
##
## Ce qui est verrouillé ici — le MÉCANISME, avec un étage d'essai monté sur place :
##  • le journal du donjon est un RichTextLabel BBCode : les balises de couleur des effets s'AFFICHENT au lieu
##    d'être écrites en clair, et le texte copié ressort sans balises ;
##  • un check passif RÉUSSI joue le son générique de la configuration (son_indice_generique), écrit son
##    indice en JAUNE dans le journal, et l'affiche brièvement au centre de l'écran (3-4 s) ;
##  • les boutons d'action ne s'allument que pour un cas présent : un piège DÉJÀ DÉCLENCHÉ n'a plus de bouton
##    « Désamorcer », et la serrure reste proposée tant qu'elle n'est pas ouverte.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : l'étage, les fiches et les flux audio sont fabriqués ici.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers user://sauvegardes_test (slot 8) : le donjon sauvegarde.

const DOSSIER_ESSAI: String = "user://test_tmp/journal_couleurs_et_boutons"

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
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	SocleDuProjet.rendre()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test journal couleurs et boutons"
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


func _un_flux(duree: float = 0.2) -> AudioStreamWAV:
	var flux := AudioStreamWAV.new()
	flux.format = AudioStreamWAV.FORMAT_16_BITS
	flux.mix_rate = 22050
	flux.stereo = false
	var nb := maxi(1, int(duree * float(flux.mix_rate)))
	var octets := PackedByteArray()
	octets.resize(nb * 2)
	flux.data = octets
	return flux


func _un_membre(nom: String, investigation: int = 0, perception: int = 0) -> FicheEntite:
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
	fiche.perception = perception
	return fiche


func _une_equipe(membres: Array[FicheEntite]) -> PartyData:
	var equipe := GameState.creer_equipe("Les Témoins")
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


func _un_piege_reperable(nom: String) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = nom
	piege.seuil_detection = 1
	piege.seuil_desamorcage = 1000
	piege.seuil_passif = 99
	piege.cible = GameConstants.CiblagePiege.PREMIER
	piege.indice = "Un déclic suspect."
	piege.text_message = "Le mécanisme se déclenche !"
	piege.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))
	return piege


func _ecrire_un_etage(indice_a_entendre: bool) -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_journal_couleurs"
	etage.nom_affiche = "Étage du journal"
	etage.carte_grille = EditeurDeCarte.grille_neuve(6, 5)
	for y in range(5):
		for x in range(1, 5):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	if indice_a_entendre:
		# (2,1) — un placeable caché dont le check passif réussit (Perception 30 contre 10) : son indice
		# doit s'entendre, s'afficher en jaune au centre, et se colorer dans le journal.
		var cache := _un_placeable("dalle_qui_grince", CodesDonjon.SOL)
		cache.is_hidden = true
		cache.seuil_detection = 1
		cache.seuil_passif = 10
		cache.indice = "Un grincement sous la dalle."
		etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": cache }
	else:
		# (2,1) — un coffre VERROUILLÉ et PIÉGÉ : on repère le piège, on tente de crocheter (le piège part et
		# arrête la tentative), puis on réessaie (la serrure cède) ; les boutons doivent suivre à chaque étape.
		var coffre := _un_placeable("coffre_verrouille_piege", CodesDonjon.COFFRE)
		coffre.serrure_difficulte = 1
		coffre.trap = _un_piege_reperable("Dard du coffre")
		etage.set_code_case(Vector2i(2, 1), CodesDonjon.COFFRE)
		etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": coffre }

	var chemin := DOSSIER_ESSAI.path_join(
		"etage_indice.tres" if indice_a_entendre else "etage_boutons.tres"
	)
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _ouvrir_le_donjon(etage: DonjonEtage, equipe: PartyData) -> Node:
	var site := FicheSite.new()
	site.id = "donjon_journal_couleurs_essai"
	site.nom = "Donjon du journal"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [etage]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	donjon.call("charger_etage", etage, true, Vector2i(1, 1))
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


# ==============================================================================
# 1. LE JOURNAL REND LE BBCODE, ET L'INDICE PASSIF S'ENTEND, SE VOIT ET SE DISTINGUE
# ==============================================================================

func test_le_journal_rend_les_couleurs_et_l_indice_passif_s_annonce() -> void:
	var titre := "Le journal rend le BBCode ; un indice passif réussi sonne, s'affiche au centre en jaune et se colore"
	_debut(titre)
	_isoler()
	var configuration := ConfigurationPartie.get_active()
	var son_indice_avant: AudioStream = configuration.son_indice_generique
	var flux_essai := _un_flux()
	configuration.son_indice_generique = flux_essai

	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage(true)
	if source == null:
		configuration.son_indice_generique = son_indice_avant
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe)
	var journal := donjon.get("journal") as RichTextLabel
	var centre := donjon.get("message_centre") as Label
	var minuterie := donjon.get("minuterie_message_centre") as Timer
	_verifier(journal != null, "Le journal du donjon est un RichTextLabel")
	_verifier(centre != null, "Le message central est posé dans la scène (MessageCentre)")
	_verifier(minuterie != null, "Sa minuterie d'effacement est posée dans la scène")
	if journal == null or centre == null or minuterie == null:
		configuration.son_indice_generique = son_indice_avant
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(journal.bbcode_enabled, "Le journal a le BBCode activé : les balises de couleur s'affichent")

	# On repart d'un journal vide et d'aucun dernier indice, puis on joue le check passif.
	GameState.journal_donjon.clear()
	donjon.set("dernier_indice", "")
	donjon.call("_afficher_journal")
	Son.oublier_le_dernier_son()
	donjon.call("_actualiser_indice")
	await get_tree().process_frame

	var cache := CaseDonjon.get_placeable(source.evenements_cases.get(Vector2i(2, 1), {})) as FichePlaceable
	var indice: String = cache.indice if cache != null else ""
	_verifier(not indice.is_empty(), "L'étage porte un indice à entendre")
	_egal(Son.get_dernier_son_joue(), flux_essai,
		"Le check passif réussi joue le son générique son_indice_generique")
	_verifier(centre.visible, "Le message d'indice est affiché au centre de l'écran")
	_verifier(centre.text.contains(indice),
		"…avec le texte de l'indice (lu : « %s »)" % centre.text)
	var couleur := centre.get_theme_color("font_color")
	_verifier(couleur.r > 0.8 and couleur.g > 0.6 and couleur.b < 0.4,
		"…en JAUNE (couleur lue : %s)" % str(couleur))
	_verifier(minuterie.wait_time >= 3.0 and minuterie.wait_time <= 4.0,
		"Le message reste 3-4 secondes (wait_time=%.1f)" % minuterie.wait_time)
	_verifier(not minuterie.is_stopped(), "La minuterie tourne pour l'effacer")
	minuterie.emit_signal("timeout")
	_verifier(not centre.visible, "À la fin de la minuterie, le message central s'efface")

	var ligne := ""
	for entree in GameState.journal_donjon:
		if str(entree).contains(indice):
			ligne = str(entree)
			break
	_verifier(not ligne.is_empty(), "L'indice passif est aussi ajouté au journal")
	_verifier(ligne.contains("[color=#"), "…dans une ligne COLORÉE (balise BBCode jaune) : « %s »" % ligne)
	_verifier(journal.get_parsed_text().contains(indice),
		"Le rendu du journal affiche l'indice sans écrire la balise")
	_verifier(not journal.get_parsed_text().contains("[color="),
		"…aucune balise de couleur n'apparaît en clair dans le rendu")
	_verifier(str(donjon.call("texte_du_journal")).contains(indice)
		and not str(donjon.call("texte_du_journal")).contains("[color="),
		"Le texte COPIÉ est lisible : indice présent, balises retirées")

	# Une ligne déjà colorée par un effet (le « réussi » vert d'une sauvegarde) s'affiche de même, balise retirée
	# au rendu et à la copie.
	donjon.call("_message", "[color=#32cd32]réussi[/color]")
	await get_tree().process_frame
	_verifier(journal.text.contains("[color=#32cd32]"),
		"Le journal conserve la ligne colorée telle quelle pour son rendu")
	_verifier(journal.get_parsed_text().contains("réussi")
		and not journal.get_parsed_text().contains("[color="),
		"Le rendu montre « réussi » en couleur, pas la balise")
	_verifier(str(donjon.call("texte_du_journal")).contains("réussi")
		and not str(donjon.call("texte_du_journal")).contains("[color="),
		"La copie du journal retire aussi les balises")

	configuration.son_indice_generique = son_indice_avant
	Son.tout_arreter()
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 2. LES BOUTONS SUIVENT LE CAS PRÉSENT (PIÈGE DÉCLENCHÉ, SERRURE ENCORE FERMÉE)
# ==============================================================================

func test_les_boutons_suivent_le_piege_et_la_serrure() -> void:
	var titre := "Après un piège déclenché, « Désamorcer » s'éteint ; « Crocheter » reste allumé tant que la serrure tient"
	_debut(titre)
	_isoler()
	GameState.ajouter_ressource(GameConstants.RESSOURCE_BRICOLAGE, 10)
	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage(false)
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe)
	var btn_desamorcer := donjon.get("btn_desamorcer") as Button
	var btn_crocheter := donjon.get("btn_crocheter") as Button
	var btn_autres := donjon.get("btn_autres_actions") as Button
	_verifier(btn_desamorcer != null and btn_crocheter != null and btn_autres != null,
		"Les boutons Désamorcer, Crocheter et Autres actions sont dans la scène")
	if btn_desamorcer == null or btn_crocheter == null or btn_autres == null:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var case_coffre := Vector2i(2, 1)
	var cle := str(donjon.call("_cle_de_case", case_coffre))

	# 1. Piège non repéré : pas de désamorçage ; la serrure, elle, est bien là.
	donjon.call("_actualiser_vue")
	_egal(donjon.call("_piege_a_desamorcer_a_portee"), Vector2i(-1, -1),
		"Piège non repéré : rien à désamorcer")
	_verifier(btn_desamorcer.disabled, "…et le bouton « Désamorcer » est grisé")
	_egal(donjon.call("_serrure_a_portee"), case_coffre, "La serrure du coffre est à portée")
	_verifier(not btn_crocheter.disabled, "…et « Crocheter » s'allume")

	# 2. Fouiller repère le piège : le désamorçage s'allume à son tour.
	donjon.call("_on_bouton_fouiller_pressed")
	donjon.call("_actualiser_vue")
	_verifier(cle in GameState.pieges_reveles, "La Fouille active repère le piège du coffre")
	_egal(donjon.call("_piege_a_desamorcer_a_portee"), case_coffre,
		"Piège repéré et armé : il est proposé au désamorçage")
	_verifier(not btn_desamorcer.disabled, "…et le bouton « Désamorcer » s'allume")

	# 3. Crocheter déclenche le piège : la tentative s'arrête (serrure intacte) et Désamorcer s'éteint.
	donjon.call("_on_bouton_crocheter_pressed")
	_verifier(cle in GameState.pieges_declenches, "La tentative de crocheter déclenche le piège")
	_verifier(not cle in GameState.serrures_ouvertes,
		"…et s'arrête là : la serrure n'est pas crochetée")
	donjon.call("_actualiser_vue")
	_egal(donjon.call("_piege_a_desamorcer_a_portee"), Vector2i(-1, -1),
		"Piège DÉJÀ DÉCLENCHÉ : plus rien à désamorcer")
	_verifier(btn_desamorcer.disabled, "…le bouton « Désamorcer » est de nouveau grisé")
	_egal(donjon.call("_serrure_a_portee"), case_coffre,
		"La serrure tient toujours : elle reste proposée")
	_verifier(not btn_crocheter.disabled, "…et « Crocheter » reste allumé pour une nouvelle tentative")
	_verifier(not btn_autres.disabled, "« Autres actions » reste allumé grâce à ce crochetage possible")

	# 4. Deuxième tentative (piège neutralisé par son déclenchement) : la serrure cède, le coffre s'ouvre.
	donjon.call("_on_bouton_crocheter_pressed")
	_verifier(cle in GameState.serrures_ouvertes, "Piège déjà déclenché : la serrure est crochetée")
	_verifier(cle in GameState.coffres_ouverts, "…et le coffre s'ouvre")
	donjon.call("_actualiser_vue")
	_egal(donjon.call("_serrure_a_portee"), Vector2i(-1, -1),
		"Serrure ouverte : plus rien à crocheter ni à enfoncer")
	_verifier(btn_crocheter.disabled, "…et le bouton « Crocheter » s'éteint")
	_verifier(btn_autres.disabled, "…ainsi que « Autres actions » (aucun de ses trois gestes)")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)



# ==============================================================================
# 3. LES DÉCOUVERTES (CHOSE CACHÉE, PIÈGE REPÉRÉ, BUTIN CACHÉ) SONT EN COULEUR
# ==============================================================================

func _ecrire_un_etage_decouvertes() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_decouvertes_en_couleur"
	etage.nom_affiche = "Étage des découvertes"
	etage.carte_grille = EditeurDeCarte.grille_neuve(6, 5)
	for y in range(5):
		for x in range(1, 5):
			etage.set_code_case(Vector2i(x, y), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# (1,1) — sous les pieds : une chose cachée qui livre aussi son BUTIN CACHÉ sur le même jet.
	var cache := _un_placeable("cache_sous_les_pieds", CodesDonjon.SOL)
	cache.is_hidden = true
	cache.seuil_detection = 1
	cache.seuil_passif = 99
	cache.description_cachee = "Une dalle se soulève sous la poussière."
	cache.decouvre_le_butin_cache_aussi = true
	cache.dd_fouille = 0
	cache.goldvalue_cache = "17"
	cache.seuil_passif_cache = 99
	cache.texte_indice = "Un trésor dort sous la pierre."
	cache.texte_decouvert = "Sous la dalle, une bourse oubliée."
	etage.evenements_cases[Vector2i(1, 1)] = { "type": "PLACEABLE", "placeable": cache }

	# (2,1) — devant : un coffre piégé dont la Fouille active repère le PIÈGE.
	var coffre := _un_placeable("coffre_piege_decouverte", CodesDonjon.COFFRE)
	coffre.trap = _un_piege_reperable("Dard du coffre")
	etage.set_code_case(Vector2i(2, 1), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 1)] = { "type": "PLACEABLE", "placeable": coffre }

	var chemin := DOSSIER_ESSAI.path_join("etage_decouvertes.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _ligne_du_journal(donjon: Node, texte: String) -> String:
	for entree in GameState.journal_donjon:
		if str(entree).contains(texte):
			return str(entree)
	return ""


func test_les_decouvertes_sont_en_couleur_dans_le_journal() -> void:
	var titre := "Les découvertes (chose cachée, butin caché, piège repéré) s'écrivent en couleur dans le journal"
	_debut(titre)
	_isoler()
	var membre := _un_membre("Torpierre", 30, 30)
	var equipe := _une_equipe([membre])
	var source := _ecrire_un_etage_decouvertes()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var donjon := _ouvrir_le_donjon(source, equipe)
	var cache := CaseDonjon.get_placeable(source.evenements_cases.get(Vector2i(1, 1), {})) as FichePlaceable
	var coffre := CaseDonjon.get_placeable(source.evenements_cases.get(Vector2i(2, 1), {})) as FichePlaceable
	var piege := coffre.trap if coffre != null else null
	if cache == null or piege == null:
		_vider_le_dossier_de_test()
		_lacher(donjon)
		_fin(titre)
		return

	GameState.journal_donjon.clear()
	donjon.call("_on_bouton_fouiller_pressed")

	var constantes: Dictionary = (donjon.get_script() as GDScript).get_script_constant_map()
	var balise_couleur := "[color=#%s]" % (constantes["COULEUR_DECOUVERTE"] as Color).to_html(false)
	var ligne_chose := _ligne_du_journal(donjon, cache.description_cachee)
	_verifier(ligne_chose.contains(cache.description_cachee),
		"La découverte de la chose cachée est au journal")
	_verifier(ligne_chose.contains(balise_couleur) and ligne_chose.contains("[/color]"),
		"…dans la couleur des découvertes : « %s »" % ligne_chose)

	var ligne_butin := _ligne_du_journal(donjon, cache.texte_decouvert)
	_verifier(ligne_butin.contains(balise_couleur),
		"Le texte du butin caché est en couleur : « %s »" % ligne_butin)
	var ligne_gain := _ligne_du_journal(donjon, str(int(cache.goldvalue_cache)))
	_verifier(not ligne_gain.is_empty() and ligne_gain.contains(balise_couleur),
		"La ligne du butin gagné est en couleur : « %s »" % ligne_gain)

	var ligne_piege := _ligne_du_journal(
		donjon, Traduction.texte("PIEGE_REPERE_TEXT") % [membre.nom, piege.nom]
	)
	_verifier(ligne_piege.contains(balise_couleur),
		"Le piège repéré est en couleur : « %s »" % ligne_piege)

	var copie := str(donjon.call("texte_du_journal"))
	_verifier(copie.contains(cache.description_cachee) and copie.contains(cache.texte_decouvert)
		and copie.contains(piege.nom) and not copie.contains("[color="),
		"La copie du journal reste lisible, sans balises de couleur")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
