extends Node

## ⭐⭐⭐ `FichePlaceable.bloque_le_passage` : la case d'un placeable fermé ne se traverse pas.
##
## Demande de l'auteur (31 déc. 2026) : « bloque_le_passage : ne semble pas fonctionner, je passe simplement
## à travers même quand il n'est pas ouvert ».
##
## Ce que ce fichier verrouille, c'est la MÉCANIQUE de Scenes/Dungeon/dungeon.gd :
##   • un placeable qui déclare `bloque_le_passage` ferme sa case : le pas est refusé, le journal le dit,
##     ni la position ni le temps de jeu ne changent, et aucune animation de pas ne démarre ;
##   • un coffre s'ouvre DEVANT soi (geste Activer / Ouvrir) : une fois ouvert, sa case se traverse ;
##   • un placeable qui ne bloque pas se traverse tout de suite, sans l'ouvrir ;
##   • le champ est relu à chaque pas : dès qu'il passe à faux, ou que la case est dans les coffres /
##     serrures ouverts, le passage se rouvre.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE NI COORDONNÉE D'UN NIVEAU DE L'AUTEUR N'EST RECOPIÉE : l'étage d'essai est
## fabriqué ici et écrit dans `user://test_tmp/blocage_le_passage/`.
## ⚠️ SAUVEGARDES ET OPTIONS DÉTOURNÉES vers `user://sauvegardes_test` (slot 8) : le donjon sauvegarde à chaque
## pas, un essai ne doit jamais écrire dans la partie de l'auteur.

const DOSSIER_ESSAI: String = "user://test_tmp/blocage_le_passage"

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
	GameState.nom_sauvegarde_actuelle = "Test blocage le passage"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Portiers")
	var fiche: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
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


## Un placeable d'essai, avec ou sans blocage du passage.
func _un_placeable(id: String, code: String, bloque: bool) -> FichePlaceable:
	var fiche := FichePlaceable.new()
	fiche.id = id
	fiche.nom = id
	fiche.code = code
	fiche.bloque_le_passage = bloque
	return fiche


func _ecrire_un_etage_source() -> DonjonEtage:
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_du_blocage"
	etage.nom_affiche = "Étage du blocage"
	etage.carte_grille = EditeurDeCarte.grille_neuve(9, 7)
	# Le coin d'entrée de `grille_neuve` porte une SORTIE : on le repasse en SOL pour que marcher dessus
	# n'ouvre pas la question de sortie automatique pendant l'essai.
	etage.set_code_case(Vector2i(1, 1), CodesDonjon.SOL)
	etage.taux_rencontre_par_pas = 0

	# 1. Un COFFRE qui bloque le passage, avec son mot propre pour lire le refus.
	var coffre_bloquant := _un_placeable("coffre_bloquant_essai", CodesDonjon.COFFRE, true)
	coffre_bloquant.text_message = "Le coffre de pierre barre le passage."
	etage.set_code_case(Vector2i(3, 2), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(3, 2)] = { "type": "PLACEABLE", "placeable": coffre_bloquant }

	# 2. Un COFFRE qui ne bloque pas : on passe dessus sans l'ouvrir.
	etage.set_code_case(Vector2i(2, 4), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(2, 4)] = {
		"type": "PLACEABLE",
		"placeable": _un_placeable("coffre_passant_essai", CodesDonjon.COFFRE, false),
	}

	# 3. Un placeable SANS ouverture déclarée qui bloque (une herse, une grille) : il ferme tant que son
	#    champ dit vrai ; passé à faux, la case se rouvre.
	etage.evenements_cases[Vector2i(5, 4)] = {
		"type": "PLACEABLE",
		"placeable": _un_placeable("herse_essai", CodesDonjon.SOL, true),
	}

	# 4. Une PORTE VERROUILLÉE (`PV`) déclarée par un placeable bloquant : fermée, elle bloque ; sa clé de
	#    serrure dans `serrures_ouvertes` (crochetée ou enfoncée) rouvre la case.
	var porte := _un_placeable("porte_bloquante_essai", CodesDonjon.PORTE_VERROUILLEE, true)
	porte.serrure_difficulte = 15
	etage.set_code_case(Vector2i(6, 2), CodesDonjon.PORTE_VERROUILLEE)
	etage.evenements_cases[Vector2i(6, 2)] = { "type": "PLACEABLE", "placeable": porte }

	# 5. Un coffre FERMÉ À CLÉ qui bloque : on peut le crocheter DEPUIS LA CASE DEVANT (sans se tenir dessus).
	var coffre_verrouille := _un_placeable("coffre_verrouille_essai", CodesDonjon.COFFRE, true)
	coffre_verrouille.serrure_difficulte = 15
	etage.set_code_case(Vector2i(3, 5), CodesDonjon.COFFRE)
	etage.evenements_cases[Vector2i(3, 5)] = {
		"type": "PLACEABLE",
		"placeable": coffre_verrouille,
	}

	var chemin := DOSSIER_ESSAI.path_join("etage_du_blocage.tres")
	_egal(ResourceSaver.save(etage, chemin), OK, "L'étage d'essai s'écrit")
	return ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage


func _un_donjon() -> Node:
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	return donjon


func _lacher(noeud: Node) -> void:
	remove_child(noeud)
	noeud.free()


# ==============================================================================
# LE BLOCAGE DU PASSAGE
# ==============================================================================

func test_un_placeable_ferme_bloque_le_pas_et_ouvert_il_laisse_passer() -> void:
	var titre := "Un placeable bloque_le_passage ferme sa case ; ouvert, ou sans blocage, on passe"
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
	site.id = "donjon_blocage_essai"
	site.nom = "Donjon du blocage"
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
	var vue := donjon.get("vue_couloir") as VueCouloir3D

	# --- 1. LE COFFRE BLOQUANT : devant lui, fermé, le pas est refusé. ---
	var case_coffre := Vector2i(3, 2)
	var cle_coffre: String = str(donjon.call("_cle_de_case", case_coffre))
	var depart := Vector2i(2, 2)
	donjon.call("charger_etage", source, true, depart)
	donjon.set("dir_joueur", 1) # Est : regarde le coffre en (3, 2)
	donjon.call("_actualiser_vue")
	var minutes_avant := GameState.get_minutes_de_jeu()
	var journal_avant: int = (donjon.get("journal_donjon") as Array).size()
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), depart,
		"⭐⭐ Devant un coffre `bloque_le_passage` fermé, l'équipe ne fait PAS un pas")
	_egal(GameState.get_minutes_de_jeu(), minutes_avant,
		"…et le pas refusé ne coûte pas de temps de jeu")
	if vue != null:
		_verifier(vue.get("_tween_pas") == null,
			"⭐ Un pas refusé ne démarre aucune animation de marche")
	var journal := donjon.get("journal_donjon") as Array
	_verifier(journal.size() > journal_avant and str(journal[journal.size() - 1]) == "Le coffre de pierre barre le passage.",
		"⭐⭐ Le refus est raconté au journal, avec le mot du placeable (text_message)")

	# Le coffre s'ouvre DEPUIS LA CASE DEVANT, avec le geste « Activer / Ouvrir » (pas en marchant dessus).
	donjon.call("_on_bouton_activer_pressed")
	_verifier(cle_coffre in GameState.coffres_ouverts,
		"⭐⭐ Le coffre fermé devant soi s'ouvre par le geste Activer / Ouvrir")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_coffre,
		"⭐⭐ Une fois OUVERT, le placeable `bloque_le_passage` laisse traverser sa case")

	# --- 2. UN PLACEABLE SANS BLOCAGE : on le traverse tout de suite, fermé. ---
	var case_passante := Vector2i(2, 4)
	donjon.call("charger_etage", source, true, Vector2i(2, 3))
	donjon.set("dir_joueur", 2) # Sud : regarde la case (2, 4)
	donjon.call("_actualiser_vue")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), case_passante,
		"⭐⭐ Sans `bloque_le_passage`, on marche sur la case du coffre même fermé")
	_verifier(
		not str(donjon.call("_cle_de_case", case_passante)) in GameState.coffres_ouverts,
		"…sans que marcher dessus l'ouvre"
	)

	# --- 3. LE CHAMP EST RELU À CHAQUE PAS : une herse qui bloque, puis ne bloque plus. ---
	var case_herse := Vector2i(5, 4)
	donjon.call("charger_etage", source, true, Vector2i(4, 4))
	donjon.set("dir_joueur", 1) # Est : regarde la herse en (5, 4)
	donjon.call("_actualiser_vue")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(4, 4),
		"⭐⭐ Un placeable `bloque_le_passage` sans ouverture ferme sa case")
	var herse := CaseDonjon.get_placeable(etage.evenements_cases.get(case_herse, {})) as FichePlaceable
	_verifier(herse != null, "La herse d'essai est bien portée par sa case")
	if herse != null:
		herse.bloque_le_passage = false
		donjon.call("_deplacer", 1)
		_egal(donjon.get("pos_joueur"), case_herse,
			"⭐ Le champ relu au pas suivant : `bloque_le_passage` faux rouvre la case")

	# --- 4. UNE PORTE VERROUILLÉE `PV` BLOQUANTE : fermée ; sa serrure cédée la rouvre — mais une PORTE ne se
	# traverse plus en marchant : c'est le geste E (Activer / Ouvrir) qui la franchit (auteur, 31 déc. 2026). ---
	var case_porte := Vector2i(6, 2)
	var cle_porte: String = str(donjon.call("_cle_de_case", case_porte))
	donjon.call("charger_etage", source, true, Vector2i(5, 2))
	donjon.set("dir_joueur", 1) # Est : regarde la porte en (6, 2)
	donjon.call("_actualiser_vue")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(5, 2),
		"⚠ Une porte verrouillée `PV` à placeable bloquant reste infranchissable fermée")
	GameState.serrures_ouvertes.append(cle_porte)
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(5, 2),
		"⭐⭐ Serrure cédée (crochetée ou enfoncée) : la porte ne se traverse plus en marchant")
	donjon.call("_on_bouton_activer_pressed")
	_egal(donjon.get("pos_joueur"), case_porte,
		"⭐⭐ …c'est le geste E (Activer / Ouvrir) qui fait avancer à travers la porte déverrouillée")

	# --- 5. UN COFFRE VERROUILLÉ ET BLOQUANT SE CROCHETTE DEPUIS LA CASE DEVANT. ---
	var case_verrouillee := Vector2i(3, 5)
	donjon.call("charger_etage", source, true, Vector2i(3, 4))
	donjon.set("dir_joueur", 2) # Sud : regarde le coffre en (3, 5)
	donjon.call("_actualiser_vue")
	_egal(donjon.call("_serrure_a_portee"), case_verrouillee,
		"⭐⭐ Un coffre verrouillé et bloquant s'atteint au crochetage depuis la case devant")
	donjon.call("_deplacer", 1)
	_egal(donjon.get("pos_joueur"), Vector2i(3, 4),
		"…et tant qu'il est fermé, on ne marche pas dessus pour aller le crocheter")

	_lacher(donjon)
	_vider_le_dossier_de_test()
	_fin(titre)
