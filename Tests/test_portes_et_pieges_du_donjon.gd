extends Node

## ⭐⭐⭐ LES PORTES, LES VERROUS ET LES PIÈGES DU DONJON (Scenes/Dungeon/dungeon.gd).
##
## Demandes de l'auteur (31 déc. 2026) :
##   • « je voudrais que les portes passent par la commande E (utiliser/ouvrir) même lorsqu'elles sont
##     déverrouillées (le déplacement ne nous fait plus "traverser" une porte. Le bouton utiliser nous fait
##     "avancer à travers" la porte si elle est déverrouillée) » ;
##   • « quand un plaçable a les deux propriétés, verrouillé et piégé, le piège ne se déclenche que lorsqu'on
##     l'utilise APRÈS qu'il a été déverrouillé » ;
##   • les sons : son du placeable verrouillé / piégé, et leurs replis génériques de la configuration.
##
## Ce que ce fichier verrouille, c'est la MÉCANIQUE :
##   • `_deplacer` REFUSE toute case de porte (verrouillée ou non) et ne change ni la position ni le temps ;
##   • le geste E (`_on_bouton_activer_pressed`) FRANCHIT la porte déverrouillée — il avance sur sa case et
##     joue le son de la porte (placeable, sinon étage, sinon générique) — et refuse la porte verrouillée en
##     jouant son son de verrou ;
##   • un placeable VERROUILLÉ ET PIÉGÉ refuse le geste sans déclencher son piège ; déverrouillé, l'usage
##     suivant déclenche le piège (une seule fois) PUIS applique l'usage ;
##   • un coffre piégé déclenche son piège à l'ouverture.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE NI COORDONNÉE D'UN NIVEAU DE L'AUTEUR N'EST RECOPIÉE : l'étage et les
## fiches d'essai sont fabriqués ici, et l'étage est écrit dans `user://test_tmp/portes_et_pieges/`.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde à chaque
## pas et à l'ouverture d'un coffre, un essai ne doit jamais écrire dans la partie de l'auteur.

const DOSSIER_ESSAI: String = "user://test_tmp/portes_et_pieges"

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
	GameState.nom_sauvegarde_actuelle = "Test portes et pièges"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


## Une équipe d'essai : UN membre fabriqué ici, aux PV confortables pour que le piège d'essai ne le tue pas.
func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Franchisseurs")
	var fiche := FicheEntite.new()
	fiche.nom = "Torpierre"
	fiche.pv_max = 20
	fiche.pv_actuels = 20
	fiche.force = 12
	fiche.dexterite = 12
	fiche.constitution = 12
	fiche.intelligence = 12
	fiche.sagesse = 12
	fiche.chance = 12
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_ESSAI)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_ESSAI.path_join(sous_dossier))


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


## Un piège d'essai : des dégâts fixes, sans sauvegarde (déterministe).
func _un_piege_d_essai(son: AudioStream = null) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = "Piège d'essai"
	piege.son = son
	piege.effets_piege.append(_un_effet(GameConstants.Effect.DAMAGE, "4"))
	return piege


func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_des_portes"
	etage.nom_affiche = "Étage des portes"
	etage.carte_grille = EditeurDeCarte.grille_neuve(11, 7)
	etage.set_code_case(Vector2i(1, 1), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# 1. Une PORTE simple (`P`) déverrouillée, sans placeable : (2, 1), devant le départ.
	etage.set_code_case(Vector2i(2, 1), CodesDonjon.PORTE)

	# 2. Une PORTE VERROUILLÉE (`PV`) à placeable, avec serrure, son de verrou et son d'usage : (4, 1).
	var porte_verrouillee := _un_placeable("porte_verrouillee_essai", CodesDonjon.PORTE_VERROUILLEE)
	porte_verrouillee.bloque_le_passage = true
	porte_verrouillee.serrure_difficulte = 15
	etage.set_code_case(Vector2i(4, 1), CodesDonjon.PORTE_VERROUILLEE)
	etage.evenements_cases[Vector2i(4, 1)] = { "type": "PLACEABLE", "placeable": porte_verrouillee }

	# 3. Une PORTE simple avec placeable (son d'usage propre) : (8, 1).
	var porte_sonore := _un_placeable("porte_sonore_essai", CodesDonjon.PORTE)
	porte_sonore.bloque_le_passage = true
	etage.set_code_case(Vector2i(8, 1), CodesDonjon.PORTE)
	etage.evenements_cases[Vector2i(8, 1)] = { "type": "PLACEABLE", "placeable": porte_sonore }

	# 4. Un placeable VERROUILLÉ ET PIÉGÉ, avec un usage de soin : (2, 3), devant (1, 3).
	var verrouille_piege := _un_placeable("verrouille_piege_essai", CodesDonjon.SOL)
	verrouille_piege.serrure_difficulte = 15
	verrouille_piege.trap = _un_piege_d_essai()
	verrouille_piege.effets_utilisation.append(_un_effet(GameConstants.Effect.HEAL, "2"))
	etage.evenements_cases[Vector2i(2, 3)] = { "type": "PLACEABLE", "placeable": verrouille_piege }

	# 5. Un COFFRE PIÉGÉ dont la fiche de piège porte un son : (2, 5), devant (1, 5).
	var coffre_piege := _un_placeable("coffre_piege_essai", CodesDonjon.COFFRE)
	var piege_du_coffre := _un_piege_d_essai()
	piege_du_coffre.son = AudioStreamWAV.new()
	coffre_piege.trap = piege_du_coffre
	etage.set_code_case(Vector2i(2, 5), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 5)] = { "type": "PLACEABLE", "placeable": coffre_piege }

	# 6. Un COFFRE PIÉGÉ dont NI la fiche de piège NI le placeable ne portent de son : (4, 5).
	var coffre_muet := _un_placeable("coffre_piege_muet_essai", CodesDonjon.COFFRE)
	coffre_muet.trap = _un_piege_d_essai()
	etage.set_code_case(Vector2i(4, 5), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(4, 5)] = { "type": "PLACEABLE", "placeable": coffre_muet }

	var chemin := DOSSIER_ESSAI.path_join("etage_des_portes.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _un_donjon() -> Node:
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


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


## Le journal du donjon, pour lire ce qui a été raconté.
func _derniere_ligne(donjon: Node) -> String:
	var journal := donjon.get("journal_donjon") as Array
	return str(journal[journal.size() - 1]) if not journal.is_empty() else ""


# ==============================================================================
# 1. LES PORTES PASSENT PAR LE GESTE E, PLUS PAR LA MARCHE
# ==============================================================================

func test_les_portes_se_franchissent_par_le_geste_e() -> void:
	var titre := "Les portes se franchissent par le geste E (même déverrouillées), plus en marchant"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	_verifier(source != null, "L'étage d'essai se relit sur le disque")
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var site := FicheSite.new()
	site.id = "donjon_portes_essai"
	site.nom = "Donjon des portes"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source]
	site.levels = niveaux
	GameState.site_actuel = site
	_egal(GameState.teleporter_equipe(equipe, site), GameConstants.DUNGEON_SCENE, "Le site d'essai ouvre le donjon")
	var donjon := _un_donjon()
	var etage := donjon.get("etage_actuel") as DonjonEtage
	_verifier(etage == source, "Le donjon ouvre l'étage source du site")
	if etage != source:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	# ⚠️ SONS D'ESSAI POSÉS SUR LA CONFIGURATION ACTIVE, RESTAURÉS À LA FIN.
	var configuration := ConfigurationPartie.get_active()
	var porte_avant: AudioStream = configuration.son_porte_generique
	var verrou_avant: AudioStream = configuration.son_verrouille_generique
	var son_generique := _un_flux()
	configuration.son_porte_generique = son_generique
	configuration.son_verrouille_generique = null

	# --- 1. UNE PORTE SIMPLE : le bouton s'allume, la marche la refuse, le geste la franchit --------------
	var case_porte := Vector2i(2, 1)
	var bouton := donjon.find_child("BtnActiver", true, false) as Button
	_verifier(bouton != null, "Le bouton « Activer / Ouvrir » est dans la scène")
	donjon.call("charger_etage", source, true, Vector2i(1, 1))
	donjon.set("dir_joueur", 1) # Est : regarde la porte en (2, 1)
	donjon.call("_actualiser_vue")
	if bouton != null:
		_verifier(not bouton.disabled, "⭐ Devant une porte déverrouillée, le bouton E s'ALLUME")
	var minutes_avant := GameState.get_minutes_de_jeu()
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(1, 1),
		"⭐⭐⭐ La MARCHE ne traverse plus une porte, même déverrouillée")
	_egal(GameState.get_minutes_de_jeu(), minutes_avant,
		"…et la porte refusée ne coûte pas de temps de jeu")
	_verifier(
		_derniere_ligne(donjon).contains(Touches.rappel(Touches.ENTRER)),
		"…le journal rappelle le geste et sa touche : « %s »" % _derniere_ligne(donjon)
	)
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(donjon.get("pos_joueur"), case_porte,
		"⭐⭐⭐ Le geste E (Activer / Ouvrir) fait AVANCER À TRAVERS la porte déverrouillée")
	# Le son de la porte : celui de l'étage ici (la porte n'a pas de placeable), le générique à défaut.
	var son_etage := _un_flux()
	etage.son_porte = son_etage
	donjon.call("charger_etage", source, true, Vector2i(1, 1))
	donjon.set("dir_joueur", 1)
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(Son.get_dernier_son_joue(), son_etage,
		"⭐ Franchir une porte joue le son de l'étage (`DonjonEtage.son_porte`)")
	etage.son_porte = null
	donjon.call("charger_etage", source, true, Vector2i(1, 1))
	donjon.set("dir_joueur", 1)
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(Son.get_dernier_son_joue(), son_generique,
		"⭐ …et `son_porte_generique` quand l'étage n'en déclare pas")

	# --- 2. UNE PORTE AVEC PLACEABLE : son d'usage de la fiche PRIORITAIRE sur celui de l'étage ----------
	var case_porte_sonore := Vector2i(8, 1)
	etage.son_porte = son_etage
	donjon.call("charger_etage", source, true, Vector2i(7, 1))
	donjon.set("dir_joueur", 1) # Est : regarde la porte sonore en (8, 1)
	var porte_sonore := CaseDonjon.get_placeable(
		etage.evenements_cases.get(case_porte_sonore, {})
	) as FichePlaceable
	var son_de_la_porte := _un_flux()
	if porte_sonore != null:
		porte_sonore.son_usage = son_de_la_porte
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(donjon.get("pos_joueur"), case_porte_sonore, "La porte à placeable se franchit par E")
	_egal(Son.get_dernier_son_joue(), son_de_la_porte,
		"⭐ Le son propre de la porte (`FichePlaceable.son_usage`) l'emporte sur celui de l'étage")
	etage.son_porte = null

	# --- 3. UNE PORTE VERROUILLÉE : refusée, avec le son du verrou ; la serrure cédée la laisse franchir ---
	var case_verrouillee := Vector2i(4, 1)
	var cle_verrouillee: String = str(donjon.call("_cle_de_case", case_verrouillee))
	donjon.call("charger_etage", source, true, Vector2i(3, 1))
	donjon.set("dir_joueur", 1)
	donjon.call("_actualiser_vue")
	var porte_verrouillee := CaseDonjon.get_placeable(
		etage.evenements_cases.get(case_verrouillee, {})
	) as FichePlaceable
	var son_du_verrou := _un_flux()
	if porte_verrouillee != null:
		porte_verrouillee.son_verrouille = son_du_verrou
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(donjon.get("pos_joueur"), Vector2i(3, 1),
		"⭐⭐ Une porte verrouillée n'est pas franchie par E")
	_verifier(not cle_verrouillee in GameState.serrures_ouvertes,
		"…et elle reste verrouillée")
	_egal(Son.get_dernier_son_joue(), son_du_verrou,
		"⭐⭐ Essayer d'ouvrir une porte verrouillée joue le son de verrou de la fiche (`son_verrouille`)")
	# Sans son de fiche, le générique prend le relais.
	var son_verrou_generique := _un_flux()
	configuration.son_verrouille_generique = son_verrou_generique
	if porte_verrouillee != null:
		porte_verrouillee.son_verrouille = null
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(Son.get_dernier_son_joue(), son_verrou_generique,
		"…sinon le repli générique `son_verrouille_generique`")
	# La serrure cède (crochetée ou enfoncée) : E franchit.
	GameState.serrures_ouvertes.append(cle_verrouillee)
	donjon.call("_on_bouton_activer_pressed")
	_egal(donjon.get("pos_joueur"), case_verrouillee,
		"⭐⭐ Serrure cédée : le geste E fait avancer à travers la porte verrouillée déverrouillée")

	configuration.son_porte_generique = porte_avant
	configuration.son_verrouille_generique = verrou_avant
	Son.tout_arreter()
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 2. VERROUILLÉ PUIS PIÉGÉ : LE PIÈGE NE PART QU'APRÈS LE VERROU
# ==============================================================================

func test_un_placeable_verrouille_et_piege_ne_piege_qu_apres_le_verrou() -> void:
	var titre := "Un placeable verrouillé ET piégé ne déclenche son piège qu'à l'usage APRÈS déverrouillage"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var site := FicheSite.new()
	site.id = "donjon_pieges_essai"
	site.nom = "Donjon des pièges"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source]
	site.levels = niveaux
	GameState.site_actuel = site
	GameState.teleporter_equipe(equipe, site)
	var donjon := _un_donjon()
	var etage := donjon.get("etage_actuel") as DonjonEtage
	if etage != source:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	var case_du_placeable := Vector2i(2, 3)
	var cle: String = str(donjon.call("_cle_de_case", case_du_placeable))
	var placeable := CaseDonjon.get_placeable(
		etage.evenements_cases.get(case_du_placeable, {})
	) as FichePlaceable
	_verifier(placeable != null, "Le placeable verrouillé et piégé est porté par sa case")
	if placeable == null:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var configuration := ConfigurationPartie.get_active()
	var verrou_avant: AudioStream = configuration.son_verrouille_generique
	var piege_avant: AudioStream = configuration.son_piege_generique
	var son_du_verrou := _un_flux()
	var son_du_piege := _un_flux()
	placeable.son_verrouille = son_du_verrou
	placeable.son_piege = son_du_piege
	configuration.son_piege_generique = null

	donjon.call("charger_etage", source, true, Vector2i(1, 3))
	donjon.set("dir_joueur", 1) # Est : regarde le placeable en (2, 3)
	donjon.call("_actualiser_vue")
	var membre := equipe.membres[0] as FicheEntite
	var pv_avant := membre.pv_actuels

	# --- 1. VERROUILLÉ : le geste est REFUSÉ, le son du verrou joue, le piège NE PART PAS ---------------
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_egal(membre.pv_actuels, pv_avant,
		"⭐⭐⭐ Verrouillé et piégé, l'usage refusé ne déclenche PAS le piège (PV intacts)")
	_verifier(not cle in GameState.pieges_declenches,
		"…et le piège n'est pas marqué comme déclenché")
	_verifier(not GameState.usages_placeables.has(cle),
		"…l'usage n'a pas eu lieu non plus")
	_egal(Son.get_dernier_son_joue(), son_du_verrou,
		"⭐ Le refus joue le son de verrou de la fiche")

	# --- 2. DÉVERROUILLÉ : l'usage suivant déclenche le piège (une fois) PUIS l'usage (soin) ------------
	GameState.serrures_ouvertes.append(cle)
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_verifier(cle in GameState.pieges_declenches,
		"⭐⭐⭐ Dès que le placeable est déverrouillé, l'usage déclenche le piège")
	_verifier(membre.pv_actuels < pv_avant,
		"…le piège blesse vraiment (%d → %d PV)" % [pv_avant, membre.pv_actuels])
	_verifier(GameState.usages_placeables.has(cle),
		"…et l'usage du placeable a bien eu lieu après le piège")
	_egal(Son.get_dernier_son_joue(), son_du_piege,
		"⭐ Le piège du placeable joue son son (`FichePlaceable.son_piege`)")

	# --- 3. DEUXIÈME USAGE : le soin seul, plus de piège (le piège ne repart qu'une fois) ---------------
	var pv_apres_le_piege := membre.pv_actuels
	donjon.call("_on_bouton_activer_pressed")
	_verifier(membre.pv_actuels > pv_apres_le_piege,
		"⭐⭐ Le deuxième usage ne repiège pas : seul le soin de l'usage s'applique (%d → %d PV)" % [
			pv_apres_le_piege, membre.pv_actuels,
		])

	configuration.son_verrouille_generique = verrou_avant
	configuration.son_piege_generique = piege_avant
	Son.tout_arreter()
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# 3. LE COFFRE PIÉGÉ DÉCLENCHE SON PIÈGE À L'OUVERTURE
# ==============================================================================

func test_un_coffre_piege_declenche_son_piege_a_l_ouverture() -> void:
	var titre := "Un coffre piégé déclenche son piège à l'ouverture, et son son suit la fiche puis le générique"
	_debut(titre)
	_isoler()
	var equipe := _une_equipe()
	var source := _ecrire_un_etage_source()
	if source == null:
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var site := FicheSite.new()
	site.id = "donjon_coffres_pieges_essai"
	site.nom = "Donjon des coffres piégés"
	site.type = GameConstants.TYPE_SITE.DONJON
	var niveaux: Array[DonjonEtage] = [source]
	site.levels = niveaux
	GameState.site_actuel = site
	GameState.teleporter_equipe(equipe, site)
	var donjon := _un_donjon()
	var etage := donjon.get("etage_actuel") as DonjonEtage
	if etage != source:
		_lacher(donjon)
		_vider_le_dossier_de_test()
		_fin(titre)
		return

	var configuration := ConfigurationPartie.get_active()
	var piege_avant: AudioStream = configuration.son_piege_generique
	var son_generique := _un_flux()
	configuration.son_piege_generique = son_generique
	var membre := equipe.membres[0] as FicheEntite

	# --- 1. LE COFFRE PIÉGÉ DONT LA FICHE PORTE UN SON -----------------------------------------------
	var case_coffre := Vector2i(2, 5)
	var cle_coffre: String = str(donjon.call("_cle_de_case", case_coffre))
	var coffre := CaseDonjon.get_placeable(
		etage.evenements_cases.get(case_coffre, {})
	) as FichePlaceable
	var son_de_la_fiche: AudioStream = coffre.trap.son if coffre != null and coffre.trap != null else null
	_verifier(son_de_la_fiche != null, "La fiche de piège du coffre d'essai porte un son")
	donjon.call("charger_etage", source, true, Vector2i(1, 5))
	donjon.set("dir_joueur", 1) # Est : regarde le coffre en (2, 5)
	donjon.call("_actualiser_vue")
	var pv_avant := membre.pv_actuels
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_verifier(cle_coffre in GameState.coffres_ouverts, "Le coffre piégé s'ouvre par le geste E")
	_verifier(cle_coffre in GameState.pieges_declenches,
		"⭐⭐ Ouvrir un coffre piégé déclenche son piège")
	_verifier(membre.pv_actuels < pv_avant,
		"…qui blesse vraiment (%d → %d PV)" % [pv_avant, membre.pv_actuels])
	_egal(Son.get_dernier_son_joue(), son_de_la_fiche,
		"⭐⭐ Le piège du coffre joue le son de sa fiche (`FichePiege.son`)")

	# --- 2. LE COFFRE PIÉGÉ MUET : le repli générique `son_piege_generique` prend le relais -----------
	var case_muet := Vector2i(4, 5)
	var cle_muet: String = str(donjon.call("_cle_de_case", case_muet))
	donjon.call("charger_etage", source, true, Vector2i(3, 5))
	donjon.set("dir_joueur", 1) # Est : regarde le coffre muet en (4, 5)
	donjon.call("_actualiser_vue")
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_verifier(cle_muet in GameState.pieges_declenches,
		"Le coffre piégé sans son de fiche déclenche bien son piège")
	_egal(Son.get_dernier_son_joue(), son_generique,
		"⭐⭐ …et joue le repli générique `son_piege_generique`")

	# --- 3. SANS GÉNÉRIQUE NON PLUS : le piège part, mais rien ne sonne --------------------------------
	configuration.son_piege_generique = null
	# Un coffre piégé sans aucun son (ni placeable, ni fiche, ni générique) : les deux coffres d'essai sont déjà
	# ouverts, on en pose un troisième sur une case libre.
	var coffre_silencieux := _un_placeable("coffre_silencieux_essai", CodesDonjon.COFFRE)
	coffre_silencieux.trap = _un_piege_d_essai()
	var case_silencieuse := Vector2i(6, 5)
	etage.set_code_case(case_silencieuse, CodesDonjon.COFFRE)
	etage.evenements_cases[case_silencieuse] = { "type": "PLACEABLE", "placeable": coffre_silencieux }
	donjon.call("charger_etage", etage, true, Vector2i(5, 5))
	donjon.set("dir_joueur", 1) # Est : regarde le coffre silencieux en (6, 5)
	donjon.call("_actualiser_vue")
	var pv_avant_muet := membre.pv_actuels
	Son.oublier_le_dernier_son()
	donjon.call("_on_bouton_activer_pressed")
	_verifier(str(donjon.call("_cle_de_case", case_silencieuse)) in GameState.pieges_declenches,
		"Sans aucun son configuré, le piège se déclenche quand même")
	_verifier(membre.pv_actuels < pv_avant_muet, "…et ses effets s'appliquent")
	_egal(Son.get_dernier_son_joue(), null, "…mais rien n'est joué (sans donnée, rien)")

	configuration.son_piege_generique = piege_avant
	Son.tout_arreter()
	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
