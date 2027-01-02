extends Node
## ⭐⭐⭐⭐⭐ L'ÉDITEUR DE CARTES DE DONJON (28 déc. 2026, demande de l'auteur : « Dans les scènes tu
## trouveras une scène appelée map creator. Tu penses que ce serait possible d'en faire un éditeur
## fonctionnel visuel et pratique pour créer des niveaux de donjon avec table de placeables ? »).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE : qu'une case peinte
## soit écrite dans la grille QUE LE JEU LIT (`DonjonEtage.get_code_case`), qu'une brosse PLACEABLE
## pose la fiche sur la case par l'événement que le donjon lit (`CaseDonjon.get_placeable`), que la
## gomme et le redimensionnement fassent ce qu'ils promettent, que l'arrivée se pose, que les
## reproches se lèvent sur un cas fautif, et que « Enregistrer » écrive vraiment le fichier.
##
## ⚠️⚠️⚠️ RIEN D'ICI NE DOIT ÉCRIRE UN OCTET DANS `res://Resources/` — C'EST LA RÈGLE LA PLUS IMPORTANTE
## DU FICHIER : les niveaux et les placeables d'essai naissent dans `user://test_tmp/editeur_de_carte/`,
## et l'essai de l'enregistrement compare le TEXTE des vrais fichiers avant et après, pour le prouver.
##
## ⚠️ AUCUN ESSAI NE RECOPIE UNE VALEUR DU CATALOGUE : les codes se lisent sur `CodesDonjon`, les
## dimensions d'un niveau réel sur `DonjonEtage.get_largeur/get_hauteur`, la palette sur le niveau
## lui-même. Les seuls mots écrits ici sont ceux que l'essai invente pour ses propres fiches.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const CHEMIN_MENU: String = "res://Scenes/Debug/menu_debug.gd"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/editeur_de_carte"
## Des dimensions plus GRANDES que le niveau neuf, pour l'essai du redimensionnement — l'essai les
## compare à `LARGEUR_NEUVE`/`HAUTEUR_NEUVE` lus sur l'éditeur, jamais à un nombre écrit en dur.
const LARGEUR_AGRANDIE: int = 40
const HAUTEUR_AGRANDIE: int = 30

var echecs: Array[String] = []


func _init() -> void:
	# ⚠️ CET ESSAI N'APPELLE JAMAIS `GameState.sauvegarder_partie`, NE TOUCHE NI AUX OPTIONS NI AUX
	# RÉGIONS : il n'a donc rien à rediriger. Tout ce qu'il écrit va dans `DOSSIER_DES_ESSAIS`, par des
	# chemins qu'il donne lui-même.
	pass


## ==============================================================================
## LE CANEVAS — ce qu'il lit et ce qu'il annonce
## ==============================================================================

func test_le_canevas_lit_la_grille_du_niveau_ouvert() -> void:
	var titre := "Le canevas montre la grille du niveau ouvert, à la taille du zoom"
	_debut(titre)
	var ecran := _monter_l_ecran()
	_verifier(ecran.etage() is DonjonEtage, "⭐⭐ L'éditeur s'ouvre sur un niveau du projet")
	var canevas := ecran.grille()
	_verifier(canevas != null, "⭐⭐ Le canevas de la grille est monté")
	if ecran.etage() == null or canevas == null:
		ecran.free()
		_fin(titre)
		return
	_verifier(canevas.etage == ecran.etage(), "⭐⭐⭐ Le canevas dessine l'étage ouvert par l'éditeur")
	var attendu := Vector2(
		maxi(1, ecran.etage().get_largeur()), maxi(1, ecran.etage().get_hauteur())
	) * canevas.taille_case
	_egal(canevas.taille_du_dessin(), attendu, "⭐⭐ La grille entière tient dans la taille demandée")
	_egal(
		canevas.position_vers_coord(Vector2(canevas.taille_case * 2.5, canevas.taille_case * 1.5)),
		Vector2i(2, 1),
		"⭐⭐ Un point de la case (2, 1) tombe sur la case (2, 1)"
	)
	var rect := canevas.rect_de(Vector2i(2, 1))
	_egal(rect.position, Vector2(canevas.taille_case * 2, canevas.taille_case), "…et son rectangle est à sa place")
	# ⚠️ ON NE MODIFIE JAMAIS LE NIVEAU RÉEL OUVERT PAR L'ÉDITEUR (il est en lecture seule pour l'essai) :
	# la grille d'essai de couleur se fabrique à part, avec `grille_neuve()`.
	ecran.free()

	var essai := DonjonEtage.new()
	essai.carte_grille = EditeurDeCarte.grille_neuve()
	_verifier(
		GrilleDeCarte.couleur_d_une_case(essai, Vector2i(0, 0))
			!= GrilleDeCarte.couleur_d_une_case(essai, Vector2i(2, 2)),
		"⭐⭐ Un mur et du sol ne se dessinent pas de la même couleur"
	)
	var fiche := FichePlaceable.new()
	fiche.nom = "Fiche d'essai de couleur"
	fiche.code = "ESSAI_COULEUR"
	fiche.couleur_carte = Color(0.12, 0.34, 0.56, 1.0)
	essai.evenements_cases[Vector2i(2, 2)] = {"type": "PLACEABLE", "placeable": fiche}
	_egal(
		GrilleDeCarte.couleur_d_une_case(essai, Vector2i(2, 2)), fiche.couleur_carte,
		"⭐⭐⭐ La couleur d'un placeable repose sur sa fiche, pas sur son code"
	)
	_fin(titre)


## ==============================================================================
## PEINDRE, GOMMER — dans la grille, dans les événements, et sur le disque
## ==============================================================================

func test_peindre_ecrit_dans_la_grille_puis_dans_le_fichier() -> void:
	var titre := "Peindre écrit le code dans la grille, et « Enregistrer » dans le fichier"
	_debut(titre)
	var avant := _empreinte_des_donnees_du_projet()
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(
		ecran.nouveau("niveau d'essai", DOSSIER_DES_ESSAIS), OK,
		"⭐⭐⭐ Un niveau neuf s'écrit dans le dossier d'essai"
	)
	var chemin := ecran.chemin_courant()
	_egal(chemin, DOSSIER_DES_ESSAIS.path_join("niveau_d_essai.tres"), "…au nom de son slug")
	_verifier(FileAccess.file_exists(chemin), "…le fichier existe")
	_verifier(ecran.etage() != null, "…et l'éditeur l'a ouvert")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	_verifier(not ecran.est_modifie(), "Ouvrir un niveau n'est pas le modifier")
	_egal(ecran.etage().get_largeur(), EditeurDeCarte.LARGEUR_NEUVE, "La grille neuve a la largeur annoncée")
	_egal(ecran.etage().get_hauteur(), EditeurDeCarte.HAUTEUR_NEUVE, "…et sa hauteur")
	# ⚠️⚠️ ON NE PEINT PAS DANS UN MUR DE BORD NI SUR L'ARRIVÉE : l'essai choisit une case intérieure.
	var case_libre := Vector2i(3, 3)
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.SOL, "La case d'essai est du sol au départ")

	# 1. Une brosse de base : le CODE arrive dans la grille que le jeu lit.
	if ecran.grille() != null:
		ecran.grille().coord_survolee = case_libre
	ecran.choisir_brosse(CodesDonjon.COFFRE)
	_verifier(ecran.peindre(case_libre), "⭐⭐ Peindre une case change quelque chose")
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.COFFRE, "⭐⭐⭐ La case porte le code de la brosse")
	_verifier(ecran.est_modifie(), "⭐⭐ Peindre marque le niveau MODIFIÉ (rien n'est encore écrit)")
	# ⭐ LA LIGNE DE SURVOL RELIT LA CASE APRÈS LE GESTE : elle disait l'ancien code sous le curseur.
	_verifier(
		_texte_du_survol(ecran).contains(CodesDonjon.COFFRE),
		"⭐ Le survol annonce le code que la case porte MAINTENANT"
	)
	_verifier(not ecran.peindre(case_libre), "…et repeindre la même chose ne change rien")
	# 2. Une case hors de la grille ne s'écrit pas.
	_verifier(not ecran.peindre(Vector2i(-1, 0)), "⚠️ Hors de la grille, la brosse ne peint rien")
	_verifier(not ecran.peindre(Vector2i(ecran.etage().get_largeur(), 0)), "…ni au-delà du bord droit")

	# 3. « Enregistrer » écrit, et le fichier relu SUR LE DISQUE porte bien la case.
	_egal(ecran.enregistrer(), OK, "⭐⭐⭐ « Enregistrer » écrit le fichier")
	_verifier(not ecran.est_modifie(), "…et le niveau n'est plus en attente")
	var relu := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(relu != null, "Le fichier se relit comme un DonjonEtage")
	if relu != null:
		_egal(
			relu.get_code_case(case_libre), CodesDonjon.COFFRE,
			"⭐⭐⭐ La case peinte est dans le FICHIER (relu sur le disque, pas dans la mémoire)"
		)
		_egal(
			relu.position_arrivee_defaut, ecran.etage().position_arrivee_defaut,
			"…et le point d'arrivée aussi"
		)

	# 4. La gomme : la case redevient du sol.
	_verifier(ecran.effacer_case(case_libre), "⭐⭐ Le clic droit (la gomme) efface la case")
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.SOL, "…elle redevient du sol")
	_verifier(
		_texte_du_survol(ecran).contains(CodesDonjon.SOL),
		"⭐ …et le survol, relu après la gomme, ne dit plus l'ancien code"
	)

	# 5. Le MODE SÉLECTION : plus aucune brosse active, un clic choisit la case SANS la repeindre ni l'effacer.
	ecran.choisir_brosse(CodesDonjon.MUR)
	ecran.peindre(case_libre)
	ecran.choisir_selection()
	_verifier(ecran.en_selection(), "⭐⭐ Le mode Sélection désactive la brosse")
	_egal(ecran.brosse(), "", "…aucun code de brosse actif")
	if ecran.grille() != null:
		ecran.grille().case_cliquee.emit(case_libre, MOUSE_BUTTON_LEFT)
	_egal(ecran.case_selectionnee(), case_libre, "⭐⭐ Un clic gauche en mode Sélection choisit la case")
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.MUR,
		"⭐⭐⭐ …SANS la repeindre (la brosse n'est plus active)")
	if ecran.grille() != null:
		ecran.grille().case_cliquee.emit(case_libre, MOUSE_BUTTON_RIGHT)
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.MUR,
		"…et le clic droit ne l'efface pas non plus en mode Sélection")
	ecran.choisir_brosse(CodesDonjon.COFFRE)
	_verifier(not ecran.en_selection(), "Choisir une brosse quitte le mode Sélection")
	_verifier(ecran.peindre(case_libre), "…et la peinture reprend")
	_egal(ecran.etage().get_code_case(case_libre), CodesDonjon.COFFRE, "…avec le code de la nouvelle brosse")

	# ⚠️⚠️⚠️ LA PREUVE QUI COMPTE : aucun fichier de `res://Resources/` n'a bougé d'un octet.
	_egal(_empreinte_des_donnees_du_projet(), avant, "⚠️⚠️⚠️ LES DONNÉES DU PROJET N'ONT PAS BOUGÉ")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func test_une_brosse_placeable_pose_la_fiche_et_son_code() -> void:
	var titre := "Une brosse placeable pose le code ET la fiche sur la case, et la gomme enlève les deux"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau placeable", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return

	# ⭐⭐⭐ ON CRÉE LE PLACEABLE PAR LA PORTE DE L'ÉDITEUR, DANS LE DOSSIER D'ESSAI.
	var fiche := ecran.creer_placeable("Autel d'essai", "AUTEL_ESSAI", DOSSIER_DES_ESSAIS)
	_verifier(fiche != null, "⭐⭐ « Créer un placeable » fabrique une FichePlaceable")
	if fiche == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var chemin_fiche := DOSSIER_DES_ESSAIS.path_join("autel_d_essai.tres")
	_verifier(FileAccess.file_exists(chemin_fiche), "⭐⭐ …et l'écrit dans le dossier donné")
	_egal(fiche.nom, "Autel d'essai", "…avec son nom")
	_egal(fiche.code, "AUTEL_ESSAI", "…et son code")
	_verifier(
		ecran.palette_effective().has(fiche),
		"⭐⭐⭐ Le placeable neuf entre tout seul dans la palette de l'étage"
	)
	# Un second placeable du même nom ne s'écrase pas dessus, et un code avec espace est refusé.
	_verifier(ecran.creer_placeable("Autel d'essai", "AUTRE", DOSSIER_DES_ESSAIS) == null,
		"⚠️ Deux fichiers du même nom : le second est refusé")
	_verifier(ecran.creer_placeable("Fiche refusée", "DEUX MOTS", DOSSIER_DES_ESSAIS) == null,
		"⚠️ Un code avec espace est refusé")

	# ⭐⭐⭐ LE GESTE : la brosse du placeable, un clic sur une case.
	ecran.choisir_brosse(fiche.code, fiche)
	_verifier(ecran.brosse_placeable() == fiche, "Choisir une brosse de placeable la retient")
	var case_posee := Vector2i(2, 2)
	_verifier(ecran.peindre(case_posee), "⭐⭐ Peindre une case avec un placeable change quelque chose")
	_egal(
		ecran.etage().get_code_case(case_posee), fiche.code,
		"⭐⭐⭐ La grille porte le code de la fiche"
	)
	var evenement: Dictionary = ecran.etage().evenements_cases.get(case_posee, {})
	_verifier(
		CaseDonjon.get_placeable(evenement) == fiche,
		"⭐⭐⭐⭐ La case porte AUSSI la fiche, par l'événement que le donjon lit (CaseDonjon.get_placeable)"
	)

	# Le disque : l'événement et sa fiche survivent à l'enregistrement.
	_egal(ecran.enregistrer(), OK, "⭐⭐ L'étage s'enregistre")
	var relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(relu != null, "…et se relit sur le disque")
	if relu != null:
		var fiche_relue := CaseDonjon.get_placeable(relu.evenements_cases.get(case_posee, {}))
		_verifier(fiche_relue != null, "⭐⭐⭐ La fiche posée est dans le FICHIER relu")
		if fiche_relue != null:
			_egal(fiche_relue.code, fiche.code, "…avec son code")

	# ⭐⭐ REPEINDRE AUTRE CHOSE RETIRE LA FICHE : sinon un placeable invisible resterait dans la partie.
	ecran.choisir_brosse(CodesDonjon.SOL)
	_verifier(ecran.peindre(case_posee), "Repeindre du sol par-dessus change la case")
	_verifier(
		not ecran.etage().evenements_cases.has(case_posee),
		"⭐⭐⭐ Repeindre une case qui portait un placeable retire son événement"
	)
	_verifier(not ecran.peindre(case_posee), "…et la même brosse sur la même case ne change plus rien")
	ecran.choisir_brosse(CodesDonjon.COFFRE)
	_verifier(ecran.peindre(case_posee), "…mais une autre brosse la repeint")
	ecran.choisir_brosse(fiche.code, fiche)
	_verifier(ecran.peindre(case_posee), "Le placeable se repose")
	# ⭐ LA GOMME EFFACE LE CODE ET L'ÉVÉNEMENT — les deux, pas seulement l'un.
	_verifier(ecran.effacer_case(case_posee), "⭐⭐ La gomme efface une case de placeable")
	_egal(ecran.etage().get_code_case(case_posee), CodesDonjon.SOL, "…du sol dans la grille")
	_verifier(not ecran.etage().evenements_cases.has(case_posee), "…et l'événement est retiré")

	# ⭐ RETIRER DE LA PALETTE, et effacer le seul événement d'une case sans toucher au code.
	_verifier(ecran.retirer_placeable_de_la_palette(fiche), "Retirer un placeable de la palette marche")
	_verifier(not ecran.palette_effective().has(fiche), "…et il n'y figure plus")
	ecran.etage().evenements_cases[case_posee] = {"type": "PLACEABLE", "placeable": fiche}
	_verifier(ecran.effacer_evenement(case_posee), "Effacer l'événement d'une case marche")
	_verifier(not ecran.etage().evenements_cases.has(case_posee), "…et l'événement est parti")
	_verifier(not ecran.effacer_evenement(case_posee), "…sans événement, il n'y a plus rien à effacer")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## REDIMENSIONNER, POSE DE L'ARRIVÉE, RATTACHEMENT
## ==============================================================================

func test_redimensionner_garde_ce_qui_rentre_et_abandonne_le_reste() -> void:
	var titre := "Redimensionner garde les cases qui rentrent et abandonne celles qui sortent"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau redimensionne", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	var gardee := Vector2i(2, 2)
	_verifier(ecran.peindre(gardee, CodesDonjon.COFFRE), "Une case marquée avant de rapetisser")
	var largeur_avant := ecran.etage().get_largeur()
	var hauteur_avant := ecran.etage().get_hauteur()
	_verifier(not ecran.redimensionner(largeur_avant, hauteur_avant), "Redimensionner à la même taille ne change rien")

	# On rapetisse : la case (2, 2) reste, si la nouvelle taille la contient (y compris après le second
	# rapetissement de l'essai, qui descend jusqu'à 3 × 3).
	var nouvelle_largeur := 4
	var nouvelle_hauteur := 4
	_verifier(ecran.redimensionner(nouvelle_largeur, nouvelle_hauteur), "⭐⭐ Rapetisser la grille marche")
	_egal(ecran.etage().get_largeur(), nouvelle_largeur, "…la largeur est la nouvelle")
	_egal(ecran.etage().get_hauteur(), nouvelle_hauteur, "…la hauteur aussi")
	_egal(
		ecran.etage().get_code_case(gardee), CodesDonjon.COFFRE,
		"⭐⭐⭐ Le contenu qui rentre est gardé"
	)

	# On marque le coin, on rapetisse encore : lui sort de la grille, il est abandonné — case ET événement.
	var coin := Vector2i(nouvelle_largeur - 1, nouvelle_hauteur - 1)
	ecran.etage().evenements_cases[coin] = {"type": "ESSAI", "message": "Événement du coin"}
	_verifier(ecran.redimensionner(nouvelle_largeur - 1, nouvelle_hauteur - 1), "Rapetisser encore marche")
	_verifier(
		not ecran.etage().evenements_cases.has(coin),
		"⭐⭐ Un événement dont la case sort de la grille est abandonné avec elle"
	)

	# On agrandit : les cases neuves naissent en mur, le reste est là.
	_verifier(
		ecran.redimensionner(LARGEUR_AGRANDIE, HAUTEUR_AGRANDIE), "Agrandir la grille marche"
	)
	_egal(ecran.etage().get_largeur(), LARGEUR_AGRANDIE, "La grille grandit en largeur")
	_egal(
		ecran.etage().get_code_case(Vector2i(LARGEUR_AGRANDIE - 1, HAUTEUR_AGRANDIE - 1)),
		CodesDonjon.MUR,
		"⭐ Les cases neuves naissent murées"
	)
	_egal(ecran.etage().get_code_case(gardee), CodesDonjon.COFFRE, "…et le contenu gardé est toujours là")
	_verifier(not ecran.redimensionner(0, 5), "⚠️ Une grille de zéro case ne s'accepte pas")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func test_l_arrivee_se_pose_et_tourne_sur_les_quatre_sens() -> void:
	var titre := "Le point d'arrivée se pose sur une case, et son regard tourne sur les quatre sens"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau arrivee", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	var cible := Vector2i(2, 2)
	var direction_lue := ecran.etage().direction_arrivee_defaut
	_verifier(ecran.definir_arrivee(cible), "⭐⭐ Poser l'arrivée sur une case marche")
	_egal(ecran.etage().position_arrivee_defaut, cible, "⭐⭐⭐ La case d'arrivée est celle demandée")
	_egal(ecran.etage().direction_arrivee_defaut, direction_lue, "…et le sens n'a pas bougé")
	for pas in range(1, 5):
		_verifier(ecran.definir_arrivee(cible, direction_lue + pas), "Tourner le sens marche")
		_egal(
			ecran.etage().direction_arrivee_defaut, posmod(direction_lue + pas, 4),
			"⭐⭐ Le sens reste dans les quatre directions (pas %d)" % pas
		)
	# ⚠️ Une case hors de la grille ne pose pas l'arrivée — et ne touche à rien.
	var position_gardee := ecran.etage().position_arrivee_defaut
	_verifier(not ecran.definir_arrivee(Vector2i(-1, 0)), "⚠️ Une arrivée hors grille est refusée")
	_egal(ecran.etage().position_arrivee_defaut, position_gardee, "…et l'ancienne arrivée reste en place")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ⭐⭐⭐ ⭐ « C'est possible d'avoir cette section éditable dans le map creator ? Comme on visualise les
## coordonnées c'est plus facile ;) » (capture de l'inspecteur : Connexions (Escaliers) — chemin vers l'étage
## supérieur/inférieur et case d'arrivée chez lui). La MÉCANIQUE verrouillée : on branche/débranche un
## escalier, on règle sa case d'arrivée au clavier OU en cliquant sur la grille de l'étage cible, et tout
## part dans le fichier enregistré.
func test_les_connexions_d_escalier_se_reglent_et_s_enregistrent() -> void:
	var titre := "Les connexions d'escalier (chemins + cases d'arrivée) s'éditent dans le map creator"
	_debut(titre)
	var avant := _empreinte_des_donnees_du_projet()
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau source connexions", DOSSIER_DES_ESSAIS), OK, "Le niveau source se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var etage := ecran.etage()
	_verifier(etage.chemin_etage_superieur.is_empty(), "Un niveau neuf n'a pas de connexion supérieure")
	_verifier(etage.chemin_etage_inferieur.is_empty(), "…ni d'inférieure")

	# Un étage cible d'essai, écrit dans le dossier d'essai (jamais dans res://Resources/).
	var cible := DonjonEtage.new()
	cible.id_etage = "niveau_cible_connexions"
	cible.nom_affiche = "Niveau cible d'essai"
	cible.carte_grille = EditeurDeCarte.grille_neuve(6, 5)
	var chemin_cible := DOSSIER_DES_ESSAIS.path_join("niveau_cible_connexions.tres")
	_egal(ResourceSaver.save(cible, chemin_cible), OK, "L'étage cible d'essai s'écrit")
	var non_etage := FicheRencontre.new()
	var chemin_non_etage := DOSSIER_DES_ESSAIS.path_join("pas_un_etage.tres")
	_egal(ResourceSaver.save(non_etage, chemin_non_etage), OK, "Un fichier qui n'est pas un étage s'écrit")

	# 1. Les chemins : brancher, refuser ce qui n'est pas un étage, débrancher.
	_verifier(
		ecran.definir_chemin_de_connexion(true, chemin_cible),
		"⭐⭐ Brancher l'escalier montant vers un vrai étage marche"
	)
	_egal(etage.chemin_etage_superieur, chemin_cible, "⭐⭐⭐ Le chemin supérieur est écrit sur l'étage")
	_verifier(ecran.est_modifie(), "…et le niveau est marqué modifié")
	_verifier(
		not ecran.definir_chemin_de_connexion(true, chemin_cible),
		"…le rebrancher au même endroit ne change plus rien"
	)
	_verifier(
		not ecran.definir_chemin_de_connexion(true, chemin_non_etage),
		"⚠️ Un fichier qui n'est pas un DonjonEtage est refusé"
	)
	_egal(etage.chemin_etage_superieur, chemin_cible, "…et l'ancien chemin reste en place")
	_verifier(
		not ecran.definir_chemin_de_connexion(true, DOSSIER_DES_ESSAIS.path_join("absent.tres")),
		"⚠️ Un fichier absent est refusé"
	)
	_verifier(
		ecran.definir_chemin_de_connexion(false, chemin_cible),
		"Brancher l'escalier descendant marche aussi"
	)
	_egal(etage.chemin_etage_inferieur, chemin_cible, "…dans son champ à lui")
	_verifier(ecran.definir_chemin_de_connexion(true, ""), "Débrancher l'escalier montant marche")
	_verifier(etage.chemin_etage_superieur.is_empty(), "…son chemin repart vide")
	_verifier(not ecran.definir_chemin_de_connexion(true, ""), "…et débrancher un chemin déjà vide ne change rien")
	ecran.definir_chemin_de_connexion(true, chemin_cible)

	# 2. Les cases d'arrivée au clavier.
	_verifier(
		ecran.definir_arrivee_de_connexion(true, Vector2i(3, 4)),
		"⭐⭐ La case d'arrivée supérieure se règle"
	)
	_egal(etage.pos_arrivee_superieur, Vector2i(3, 4), "⭐⭐⭐ …dans pos_arrivee_superieur")
	_verifier(
		not ecran.definir_arrivee_de_connexion(true, Vector2i(3, 4)),
		"…la même case ne change plus rien"
	)
	_verifier(
		not ecran.definir_arrivee_de_connexion(true, Vector2i(-1, 2)),
		"⚠️ Une case négative est refusée"
	)
	_verifier(
		ecran.definir_arrivee_de_connexion(false, Vector2i(2, 2)),
		"La case d'arrivée inférieure se règle"
	)
	_egal(etage.pos_arrivee_inferieur, Vector2i(2, 2), "…dans pos_arrivee_inferieur")

	# 3. Les contrôles de l'écran montrent ces valeurs, et « Choisir sur la grille… » est actif.
	var champ_sup := ecran.get("_champ_connexion_superieure") as LineEdit
	var spin_sup_x := ecran.get("_spin_arrivee_superieure_x") as SpinBox
	var spin_sup_y := ecran.get("_spin_arrivee_superieure_y") as SpinBox
	var bouton_grille := ecran.get("_bouton_grille_connexion_superieure") as Button
	_verifier(
		champ_sup != null and champ_sup.text == cible.nom_affiche,
		"Le champ affiche le nom de l'étage cible (le chemin complet est en infobulle)"
	)
	_verifier(
		champ_sup != null and champ_sup.tooltip_text == chemin_cible,
		"…et son infobulle porte le chemin complet"
	)
	_verifier(
		spin_sup_x != null and int(spin_sup_x.value) == 3 and spin_sup_y != null and int(spin_sup_y.value) == 4,
		"Les boîtes x/y affichent la case d'arrivée"
	)
	_verifier(bouton_grille != null and not bouton_grille.disabled, "Le bouton de grille est actif quand une cible est branchée")
	# ⚠️ MODIFIER UNE BOÎTE X/Y MARQUE LE NIVEAU MODIFIÉ ET ÉCRIT LA COORDONNÉE.
	_egal(ecran.enregistrer(), OK, "On enregistre avant de continuer")
	_verifier(spin_sup_x != null, "La boîte x existe toujours")
	if spin_sup_x != null:
		spin_sup_x.value = 4.0
		_egal(etage.pos_arrivee_superieur, Vector2i(4, 4), "Changer x par la boîte met la case à jour")
		_verifier(ecran.est_modifie(), "…et marque le niveau modifié")

	# 4. CLIC SUR LA GRILLE DE L'ÉTAGE CIBLE : on visualise ses coordonnées, un clic choisit la case.
	ecran.call("_choisir_l_arrivee_sur_la_grille", true)
	var dialogue: AcceptDialog = null
	for enfant in ecran.get_children():
		if enfant is AcceptDialog and enfant.name == "ChoixArriveeConnexion":
			dialogue = enfant as AcceptDialog
			break
	_verifier(dialogue != null, "⭐⭐ « Choisir sur la grille… » ouvre une fenêtre")
	if dialogue != null:
		var grille_cible := _grille_dans(dialogue)
		_verifier(grille_cible != null, "…avec la grille de l'étage cible")
		if grille_cible != null:
			_verifier(
				grille_cible.etage != null and grille_cible.etage.id_etage == cible.id_etage,
				"⭐⭐⭐ C'est bien la grille de l'étage CIBLE, pas celle du niveau ouvert"
			)
			grille_cible.case_cliquee.emit(Vector2i(1, 2), MOUSE_BUTTON_RIGHT)
			_egal(
				etage.pos_arrivee_superieur, Vector2i(4, 4),
				"…et un clic droit ne choisit rien"
			)
			grille_cible.case_cliquee.emit(Vector2i(1, 2), MOUSE_BUTTON_LEFT)
			_egal(
				etage.pos_arrivee_superieur, Vector2i(1, 2),
				"⭐⭐⭐ Un clic gauche sur la grille cible pose la case d'arrivée"
			)
			_verifier(ecran.est_modifie(), "…et le niveau est marqué modifié")

	# 5. Le menu « Choisir… » : « aucun » débranche le bon côté (le lambda garde SON booléen).
	_egal(ecran.enregistrer(), OK, "On enregistre avant le menu de choix")
	ecran.call("_demander_le_chemin_de_connexion", false)
	var menu := ecran.find_child("MenuConnexion", true, false) as PopupMenu
	_verifier(menu != null, "⭐⭐ « Choisir… » ouvre le menu des étages du projet")
	if menu != null:
		menu.id_pressed.emit(0)
		_verifier(etage.chemin_etage_inferieur.is_empty(), "⭐⭐⭐ « aucun » débranche l'escalier descendant")
		_egal(etage.chemin_etage_superieur, chemin_cible, "…sans toucher à la connexion supérieure")
	# On rebranche l'inférieur pour la relecture du fichier.
	ecran.definir_chemin_de_connexion(false, chemin_cible)

	# 6. Tout cela survit à l'enregistrement et se relit SUR LE DISQUE.
	_egal(ecran.enregistrer(), OK, "Le niveau source s'enregistre")
	var relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(relu != null, "Le fichier se relit comme un DonjonEtage")
	if relu != null:
		_egal(relu.chemin_etage_superieur, chemin_cible, "⭐⭐⭐ Le chemin supérieur est dans le FICHIER")
		_egal(relu.pos_arrivee_superieur, Vector2i(1, 2), "…avec la case choisie sur la grille")
		_egal(relu.chemin_etage_inferieur, chemin_cible, "…le chemin inférieur aussi")
		_egal(relu.pos_arrivee_inferieur, Vector2i(2, 2), "…et la sienne")
	# En débranchant, le bouton de grille redevient inactif : pas de cible, pas de grille à montrer.
	ecran.definir_chemin_de_connexion(true, "")
	_verifier(bouton_grille != null and bouton_grille.disabled, "Sans étage cible, le bouton de grille se désactive")
	_egal(_empreinte_des_donnees_du_projet(), avant, "⚠️⚠️⚠️ LES DONNÉES DU PROJET N'ONT PAS BOUGÉ")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ⭐⭐⭐ « pouvoir faire des liaisons différentes » et « proposer plusieurs destinations (je pense à un
## monte-charge) » : une case porte SA liste de destinations (étage cible + case d'arrivée), prioritaire sur
## les Connexions (Escaliers) globales. L'essai verrouille la mécanique du map creator : ajouter, choisir la
## cible, régler x/y au clavier ou sur la grille cible, retirer, sauvegarder et relire.
func test_les_liaisons_propres_a_une_case_et_le_monte_charge() -> void:
	var titre := "Une case porte ses propres destinations (escalier à débouchés multiples / monte-charge)"
	_debut(titre)
	var avant := _empreinte_des_donnees_du_projet()
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau liaisons par case", DOSSIER_DES_ESSAIS), OK, "Le niveau source se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var etage := ecran.etage()
	var cible_a := DonjonEtage.new()
	cible_a.id_etage = "cible_monte_charge_a"
	cible_a.nom_affiche = "Cible A"
	cible_a.carte_grille = EditeurDeCarte.grille_neuve(7, 5)
	var chemin_a := DOSSIER_DES_ESSAIS.path_join("cible_monte_charge_a.tres")
	_egal(ResourceSaver.save(cible_a, chemin_a), OK, "La première cible d'essai s'écrit")
	var cible_b := DonjonEtage.new()
	cible_b.id_etage = "cible_monte_charge_b"
	cible_b.nom_affiche = "Cible B"
	cible_b.carte_grille = EditeurDeCarte.grille_neuve(6, 6)
	var chemin_b := DOSSIER_DES_ESSAIS.path_join("cible_monte_charge_b.tres")
	_egal(ResourceSaver.save(cible_b, chemin_b), OK, "La seconde cible d'essai s'écrit")
	var non_etage := FicheRencontre.new()
	var chemin_non_etage := DOSSIER_DES_ESSAIS.path_join("pas_un_etage_case.tres")
	_egal(ResourceSaver.save(non_etage, chemin_non_etage), OK, "Un fichier qui n'est pas un étage s'écrit")

	# On sélectionne une case d'escalier (outil Sélection : le clic ne repeint pas).
	var case_escalier := Vector2i(3, 3)
	ecran.peindre(case_escalier, CodesDonjon.ESCALIER_BAS)
	ecran.choisir_selection()
	if ecran.grille() != null:
		ecran.grille().case_cliquee.emit(case_escalier, MOUSE_BUTTON_LEFT)
	_egal(ecran.case_selectionnee(), case_escalier, "La case de l'escalier est sélectionnée")

	# 1. Ajouter une première destination : elle naît sans cible (reprochée), puis se remplit.
	var index_a := ecran.ajouter_destination_de_case(case_escalier)
	_egal(index_a, 0, "⭐⭐ « ＋ Destination » ajoute une destination à la case")
	_verifier(etage.connexions_cases.has(case_escalier), "⭐ …et la case porte désormais une liaison propre")
	_verifier(
		_a_un_reproche(ecran.avertissements(), "étage cible"),
		"⚠️ Une destination encore sans cible est signalée"
	)
	_verifier(
		not ecran.regler_chemin_de_destination(case_escalier, index_a, chemin_non_etage),
		"⚠️ Une cible qui n'est pas un DonjonEtage est refusée"
	)
	_verifier(
		ecran.regler_chemin_de_destination(case_escalier, index_a, chemin_a),
		"⭐⭐ Choisir l'étage cible de la destination marche"
	)
	_verifier(
		not ecran.regler_chemin_de_destination(case_escalier, index_a, chemin_a),
		"…la même cible ne change plus rien"
	)
	_egal(etage.destinations_de_case(case_escalier).size(), 1, "L'étage relit une destination…")
	var lue_a: Dictionary = etage.destinations_de_case(case_escalier)[0]
	_egal(lue_a.get("chemin"), chemin_a, "⭐⭐⭐ …avec le bon chemin")
	_verifier(
		ecran.definir_arrivee_de_destination(case_escalier, index_a, Vector2i(2, 3)),
		"⭐ Sa case d'arrivée se règle"
	)
	_egal(
		etage.destinations_de_case(case_escalier)[0].get("arrivee"), Vector2i(2, 3),
		"…et s'écrit dans la destination"
	)
	# Une arrivée dans un mur de l'étage cible est reprochée.
	ecran.definir_arrivee_de_destination(case_escalier, index_a, Vector2i(0, 0))
	_verifier(
		_a_un_reproche(ecran.avertissements(), "MUR"),
		"⚠️ Une arrivée dans un mur de l'étage cible est signalée"
	)
	ecran.definir_arrivee_de_destination(case_escalier, index_a, Vector2i(2, 3))

	# 2. Une DEUXIÈME destination sur la même case : le monte-charge.
	var index_b := ecran.ajouter_destination_de_case(case_escalier, chemin_b, Vector2i(2, 2))
	_egal(index_b, 1, "⭐⭐ Une seconde destination s'ajoute à la même case")
	_egal(
		etage.destinations_de_case(case_escalier).size(), 2,
		"⭐⭐⭐ La case propose maintenant deux destinations (monte-charge)"
	)
	var resume := ecran.get("_resume_connexions_case") as Label
	var liste := ecran.get("_liste_connexions_case") as VBoxContainer
	_verifier(
		resume != null and resume.text.contains("2 destination"),
		"Le résumé de la case annonce les deux destinations"
	)
	_verifier(
		liste != null and liste.get_child_count() == 2,
		"⭐⭐ Une ligne éditable par destination est affichée"
	)

	# 3. Les boîtes x/y modifient la destination sans casser la liste.
	if liste != null:
		var spins := liste.find_children("*", "SpinBox", true, false)
		_verifier(spins.size() == 4, "Chaque destination a ses deux boîtes x/y")
		if spins.size() >= 2:
			(spins[0] as SpinBox).value = 4.0
			_egal(
				etage.destinations_de_case(case_escalier)[0].get("arrivee"), Vector2i(4, 3),
				"⭐⭐ Changer x par la boîte met la destination à jour"
			)
			_egal(liste.get_child_count(), 2, "…sans reconstruire la liste sous le curseur")

	# 4. « Grille… » sur la seconde destination ouvre la grille de SON étage cible et y choisit la case.
	ecran.call("_choisir_l_arrivee_d_une_destination_sur_la_grille", case_escalier, index_b)
	var dialogue: AcceptDialog = null
	for enfant in ecran.get_children():
		if enfant is AcceptDialog and enfant.name == "ChoixArriveeConnexion":
			dialogue = enfant as AcceptDialog
			break
	_verifier(dialogue != null, "⭐⭐ « Grille… » ouvre la grille de l'étage cible de cette destination")
	if dialogue != null:
		var grille_cible := _grille_dans(dialogue)
		_verifier(grille_cible != null, "…avec sa grille")
		if grille_cible != null:
			_verifier(
				grille_cible.etage != null and grille_cible.etage.id_etage == cible_b.id_etage,
				"⭐⭐⭐ C'est la grille de la SECONDE cible (Cible B)"
			)
			grille_cible.case_cliquee.emit(Vector2i(3, 1), MOUSE_BUTTON_LEFT)
			_egal(
				etage.destinations_de_case(case_escalier)[1].get("arrivee"), Vector2i(3, 1),
				"⭐⭐ Le clic sur la grille pose la case d'arrivée de cette destination"
			)

	# 5. Enregistrer puis relire SUR LE DISQUE : les deux destinations sont dans le fichier.
	_egal(ecran.enregistrer(), OK, "Le niveau s'enregistre")
	var relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(relu != null, "Le fichier se relit comme un DonjonEtage")
	if relu != null:
		var relues := relu.destinations_de_case(case_escalier)
		_egal(relues.size(), 2, "⭐⭐⭐ Le fichier relu porte les deux destinations de la case")
		if relues.size() == 2:
			_egal(relues[0].get("chemin"), chemin_a, "…la première vers Cible A")
			_egal(relues[0].get("arrivee"), Vector2i(4, 3), "…à sa case d'arrivée")
			_egal(relues[1].get("chemin"), chemin_b, "…la seconde vers Cible B")
			_egal(relues[1].get("arrivee"), Vector2i(3, 1), "…à la case choisie sur sa grille")

	# 6. Retirer une destination garde l'autre ; la gomme efface la liaison avec la case.
	_verifier(ecran.retirer_destination_de_case(case_escalier, 0), "⭐⭐ Le ✕ retire une destination")
	_egal(etage.destinations_de_case(case_escalier).size(), 1, "…une seule reste")
	_egal(
		etage.destinations_de_case(case_escalier)[0].get("chemin"), chemin_b,
		"…et c'est la seconde qui est restée"
	)
	_verifier(ecran.effacer_case(case_escalier), "La gomme efface la case")
	_verifier(
		etage.connexions_cases.get(case_escalier, []).is_empty(),
		"⭐⭐ Gommer une case emporte aussi sa liaison propre"
	)
	_egal(_empreinte_des_donnees_du_projet(), avant, "⚠️⚠️⚠️ LES DONNÉES DU PROJET N'ONT PAS BOUGÉ")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func test_un_niveau_neuf_peut_se_rattacher_a_un_donjon() -> void:
	var titre := "Un niveau neuf s'ajoute aux étages du donjon qu'on lui donne"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	# ⚠️⚠️ UN SITE FABRIQUÉ ICI, SANS CHEMIN DE RESSOURCE : `nouveau` ne l'écrit donc nulle part —
	# l'essai prouve le rattachement sans toucher aux donjons du projet (`res://Resources/Sites`).
	var site := FicheSite.new()
	site.id = "donjon_d_essai"
	site.nom = "Donjon d'essai"
	var etages_avant := site.levels.size()
	_egal(
		ecran.nouveau("niveau rattache", DOSSIER_DES_ESSAIS, site), OK,
		"⭐⭐ Le niveau neuf se crée avec son donjon"
	)
	_verifier(
		site.levels.has(ecran.etage()),
		"⭐⭐⭐ Le niveau neuf est ajouté aux étages du donjon (FicheSite.levels)"
	)
	_egal(site.levels.size(), etages_avant + 1, "…une seule fois, pour un seul niveau")
	_verifier(
		not ecran.charger(DOSSIER_DES_ESSAIS.path_join("jamais_ecrit.tres")),
		"⚠️ Un chemin qui n'existe pas ne s'ouvre pas, et l'éditeur garde le sien"
	)
	_verifier(ecran.etage() != null, "L'étage ouvert est resté en place")
	# ⚠️ UN FICHIER DU DOSSIER DES ÉTAGES QUI N'EST PAS UN ÉTAGE (une table de rencontres, par
	# exemple) ne s'ouvre pas non plus — on le cherche dans le dossier au lieu de le nommer, le
	# catalogue de l'auteur pouvant changer.
	for chemin in CatalogueDeDonnees.fichiers([EditeurDeCarte.DOSSIER_DES_ETAGES]):
		if load(chemin) is DonjonEtage:
			continue
		_verifier(not ecran.charger(chemin), "⚠️ Un fichier du dossier qui n'est pas un DonjonEtage ne s'ouvre pas")
		_verifier(ecran.etage() != null, "…et l'étage ouvert d'avant est resté en place")
		break
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LES REPROCHES — ce qui coince doit se dire avant la partie
## ==============================================================================

func test_les_reproches_se_levent_sur_les_cas_fautifs() -> void:
	var titre := "L'éditeur signale un code inconnu, un code déjà pris, un doublon, une arrivée dans un mur"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau reproches", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	# ⚠️ UN NIVEAU NEUF PROPRE N'A AUCUN REPROCHE — sinon un avertissement qui crie toujours ne dirait rien.
	_egal(ecran.avertissements(), [] as Array[String], "⭐⭐ Un niveau neuf sans placeable n'a rien à se reprocher")

	# 1. Un code posé à la main qui n'est ni de base ni dans la palette.
	var code_inconnu := "CODE_INCONNU_ESSAI"
	ecran.peindre(Vector2i(2, 2), code_inconnu)
	_verifier(
		_a_un_reproche(ecran.avertissements(), code_inconnu),
		"⭐⭐ Une case au code inconnu est signalée"
	)
	ecran.peindre(Vector2i(2, 2), CodesDonjon.SOL)

	# 2. Un placeable dont le code est déjà un code de base, et un placeable sans code.
	var fiche_base := FichePlaceable.new()
	fiche_base.id = "essai_code_de_base"
	fiche_base.nom = "Fiche au code de base"
	fiche_base.code = CodesDonjon.PORTE
	ecran.ajouter_placeable_a_la_palette(fiche_base)
	_verifier(
		_a_un_reproche(ecran.avertissements(), "déjà un code de base"),
		"⭐⭐ Un placeable dont le code est déjà un code de base est signalé"
	)
	var fiche_sans_code := FichePlaceable.new()
	fiche_sans_code.id = "essai_sans_code"
	fiche_sans_code.nom = "Fiche sans code"
	ecran.ajouter_placeable_a_la_palette(fiche_sans_code)
	_verifier(
		_a_un_reproche(ecran.avertissements(), "pas de code"),
		"⭐⭐ Un placeable sans code est signalé (impossible à peindre)"
	)
	ecran.retirer_placeable_de_la_palette(fiche_sans_code)

	# 3. Deux placeables qui partagent le même code.
	var jumeau := FichePlaceable.new()
	jumeau.id = "essai_jumeau"
	jumeau.nom = "Fiche jumelle"
	jumeau.code = CodesDonjon.PORTE
	ecran.ajouter_placeable_a_la_palette(jumeau)
	_verifier(
		_a_un_reproche(ecran.avertissements(), "partagent"),
		"⭐⭐ Deux placeables au même code sont signalés tous les deux"
	)
	ecran.retirer_placeable_de_la_palette(jumeau)
	ecran.retirer_placeable_de_la_palette(fiche_base)

	# 4. L'arrivée dans un mur : le bord de la grille neuve est muré.
	var coin_mure := Vector2i(0, 0)
	_verifier(ecran.etage().est_mur(coin_mure), "Le coin du niveau neuf est bien un mur")
	ecran.definir_arrivee(coin_mure)
	_verifier(
		_a_un_reproche(ecran.avertissements(), "MUR"),
		"⭐⭐⭐ Un point d'arrivée dans un mur est signalé"
	)
	# 5. Plus aucune case d'entrée : on efface celle du niveau neuf.
	for y in range(ecran.etage().get_hauteur()):
		for x in range(ecran.etage().get_largeur()):
			if CodesDonjon.est_de_famille(ecran.etage().get_code_case(Vector2i(x, y)), CodesDonjon.SORTIE):
				ecran.peindre(Vector2i(x, y), CodesDonjon.SOL)
	_verifier(
		_a_un_reproche(ecran.avertissements(), CodesDonjon.SORTIE),
		"⭐⭐ Sans case d'entrée, l'éditeur le dit"
	)
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LA TABLE DE PLACEABLES — la palette du projet, quand il y en a une
## ==============================================================================

func test_la_palette_du_projet_s_affiche_et_se_peint() -> void:
	var titre := "Si le projet a une palette de placeables, l'éditeur la lit et sait la peindre"
	_debut(titre)
	# ⚠️ AUCUNE VALEUR N'EST CITÉE : on regarde si les fichiers du projet portent une palette. Si le
	# projet n'en a pas encore (ou plus), l'essai le dit et ne vérifie rien — la mécanique de palette
	# est éprouvée plus haut avec des fiches montées par l'essai.
	var famille := _famille_de_la_classe("FichePlaceable")
	_verifier(not famille.is_empty(), "⭐⭐ La table des familles connaît les placeables")
	if famille.is_empty():
		_fin(titre)
		return
	var chemins := CatalogueDeDonnees.fichiers(famille["dossiers"])
	if chemins.is_empty():
		print("  (aucun placeable dans le projet pour l'instant : rien à peindre ici)")
		_fin(titre)
		return
	var fiche := load(chemins[0]) as FichePlaceable
	_verifier(fiche != null, "Le premier fichier de la famille est une FichePlaceable")
	if fiche == null:
		_fin(titre)
		return
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau palette du projet", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(ecran.ajouter_placeable_a_la_palette(fiche), "Un placeable du projet entre dans la palette")
	_verifier(ecran.palette_effective().has(fiche), "…et s'y lit")
	ecran.choisir_brosse(fiche.code, fiche)
	if fiche.code.strip_edges().is_empty():
		print("  (le placeable du projet n'a pas de code : il ne se peint pas, l'éditeur le reproche)")
	else:
		_verifier(ecran.peindre(Vector2i(2, 2)), "⭐⭐ Une brosse du projet peint sa case")
		_egal(ecran.etage().get_code_case(Vector2i(2, 2)), fiche.code, "…avec son code")
		_verifier(
			CaseDonjon.get_placeable(ecran.etage().evenements_cases.get(Vector2i(2, 2), {})) == fiche,
			"…et sa fiche sur la case"
		)
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LA TABLE DE RENCONTRES & TRÉSORS DE L'ÉTAGE (`FicheRencontre`)
## ==============================================================================

func test_la_table_de_l_etage_se_cree_s_edite_et_s_enregistre() -> void:
	var titre := "La table de rencontres & trésors de l'étage se crée, s'édite par lignes et s'enregistre"
	_debut(titre)
	var avant := _empreinte_des_donnees_du_projet()
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau table d_essai", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	_verifier(ecran.etage().table_rencontre == null, "Un niveau neuf n'a pas encore de table")
	_verifier(ecran.ouvrir_l_editeur_de_table() == null, "⚠️ Sans table, l'éditeur de table ne s'ouvre pas")

	var table := ecran.creer_une_table()
	_verifier(table != null, "⭐⭐ « ＋ Nouvelle » fabrique une FicheRencontre pour l'étage")
	if table == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(
		not table.resource_path.is_empty() and FileAccess.file_exists(table.resource_path),
		"⭐⭐ …et l'écrit dans le dossier des fiches de rencontre"
	)
	_egal(
		table.resource_path.get_base_dir(), DOSSIER_DES_ESSAIS,
		"…dans le dossier des fiches (redirigé vers le dossier d'essai ; le jeu écrit dans res://Resources/Encounters)"
	)
	_verifier(ecran.creer_une_table() == null, "⚠️ Une seconde table du même nom ne s'écrase pas")
	_egal(ecran.etage().table_rencontre, table, "⭐⭐ Le niveau porte la table neuve")
	_verifier(ecran.est_modifie(), "…et le niveau est marqué modifié (sa référence a changé)")

	var editeur := ecran.ouvrir_l_editeur_de_table()
	_verifier(editeur != null, "⭐⭐ « Modifier la table… » ouvre l'éditeur de table")
	if editeur == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_egal(editeur.table(), table, "…sur la fiche de rencontre de l'étage")
	_egal(editeur.etage_edite(), ecran.etage(), "⭐⭐ …et sur l'étage qui porte son trésor de repli")
	_verifier(not editeur.est_modifie(), "L'ouvrir ne la marque pas modifiée")

	# --- LES RENCONTRES ALÉATOIRES ---
	_verifier(editeur.regler_groupes_monstres("1d2"), "Le nombre de tirages se règle")
	_egal(table.groupes_monstres, "1d2", "…et s'écrit dans la table")
	var monstre := FicheEntite.new()
	monstre.nom = "Créature d'essai"
	_egal(editeur.ajouter_rencontre(25), 0, "⭐⭐ « ＋ Rencontre » ajoute une entrée et rend son rang")
	_egal(table.rencontres_possibles.size(), 1, "…la table porte une rencontre")
	_verifier(editeur.est_modifie(), "…et l'éditeur de table se dit modifié")
	_verifier(ecran.est_modifie(), "…et le map creator aussi (la table est la sienne)")
	_verifier(_a_un_reproche(editeur.problemes(), "créature"), "⚠️ Une rencontre sans créature est reprochée")
	_verifier(editeur.ajouter_groupe(0, monstre), "⭐⭐ Un groupe de créatures s'ajoute à la rencontre")
	var groupes := _groupes_de_la_table(table, 0)
	_egal(groupes.size(), 1, "…la rencontre porte un groupe")
	if groupes.is_empty():
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(groupes[0].get("fiche") == monstre, "…la créature choisie est dans le groupe")
	_egal(int(groupes[0].get("min", 0)), 1, "…pour une fois minimum")
	_egal(int(groupes[0].get("max", 0)), 1, "…et une fois maximum")
	_egal(
		int(groupes[0].get("distance", 0)), GameConstants.Distance.CLOSE,
		"…au corps à corps par défaut"
	)
	_verifier(editeur.problemes().is_empty(), "…et la rencontre n'a plus rien à se reprocher")
	_verifier(editeur.regler_groupe(0, 0, "min", 3), "⭐ Le minimum se règle")
	_egal(int(_groupes_de_la_table(table, 0)[0].get("min", 0)), 3, "…dans la table")
	_egal(
		int(_groupes_de_la_table(table, 0)[0].get("max", 0)), 3,
		"⭐⭐ …et le maximum suit : les bornes restent dans le bon sens"
	)
	_verifier(editeur.regler_groupe(0, 0, "max", 2), "Le maximum se règle")
	_egal(
		int(_groupes_de_la_table(table, 0)[0].get("min", 0)), 2,
		"⭐⭐ …redescendre sous le minimum ramène le minimum avec lui"
	)
	var distances := EditeurDeTable.distances_de_combat()
	_verifier(not distances.is_empty(), "Les distances de combat se lisent sur l'énuméré du moteur")
	if not distances.is_empty():
		var premiere: int = int(distances[0]["valeur"])
		var derniere: int = int(distances[distances.size() - 1]["valeur"])
		if premiere != derniere:
			_verifier(editeur.regler_groupe(0, 0, "distance", derniere), "La distance se règle")
			_egal(int(_groupes_de_la_table(table, 0)[0].get("distance", 0)), derniere, "…dans la table")
			_verifier(editeur.regler_groupe(0, 0, "distance", premiere), "…et se change à nouveau")
			_egal(int(_groupes_de_la_table(table, 0)[0].get("distance", 0)), premiere, "…vers la première")
			_verifier(
				editeur.regler_groupe(0, 0, "distance", 999999),
				"⚠️ Une distance hors énuméré est ramenée dans l'énuméré"
			)
			_egal(
				int(_groupes_de_la_table(table, 0)[0].get("distance", 0)), derniere,
				"…à la dernière distance connue"
			)
			_verifier(
				not editeur.regler_groupe(0, 0, "distance", 999999),
				"…et une distance déjà à cette borne ne change plus rien"
			)
	_verifier(not editeur.regler_groupe(0, 0, "fiche", null), "⚠️ Un groupe refuse une créature vide")
	_verifier(not editeur.regler_groupe(0, 0, "inconnue", 1), "⚠️ Une clé inconnue ne s'écrit pas")
	_verifier(editeur.regler_poids(0, 0), "Le poids d'une rencontre se règle")
	_egal(int(table.rencontres_possibles[0].get("poids", 0)), 1, "⚠️ …jamais zéro : un poids nul vaut 1")
	# Jusqu'au maximum de groupes, puis refus : la zone de combat n'en montre que cinq.
	for _i in range(1, EditeurDeTable.GROUPES_MAX):
		_verifier(editeur.ajouter_groupe(0, monstre), "Un groupe de plus rentre encore")
	_egal(
		_groupes_de_la_table(table, 0).size(), EditeurDeTable.GROUPES_MAX,
		"…la rencontre monte jusqu'au maximum de groupes"
	)
	_verifier(
		not editeur.ajouter_groupe(0, monstre),
		"⚠️ Au-delà, le groupe est refusé (la zone de combat n'en montre que cinq)"
	)
	_verifier(editeur.retirer_groupe(0, EditeurDeTable.GROUPES_MAX - 1), "Le ✕ retire un groupe")
	_egal(_groupes_de_la_table(table, 0).size(), EditeurDeTable.GROUPES_MAX - 1, "…un seul")

	# --- LE TRÉSOR DE LA FICHE DE RENCONTRE (celui des rencontres aléatoires) ---
	var objet := FicheItem.new()
	objet.id = "essai_objet"
	objet.nom = "Objet d'essai"
	var rang_objet := editeur.ajouter_objet(objet, 30)
	_egal(rang_objet, 0, "⭐⭐ « ＋ Objet » ajoute un objet possible et rend son rang")
	_egal(table.table_de_tresor.size(), 1, "…la fiche de rencontre porte un objet")
	_verifier(editeur.regler_objet(0, "poids", 0), "⭐ Le poids zéro s'accepte côté trésor (0 = jamais)")
	_egal(int(table.table_de_tresor[0].get("poids", -1)), 0, "…et s'écrit tel quel")
	_verifier(editeur.regler_objet(0, "poids", 30), "…puis se remet")
	_verifier(editeur.regler_objet(0, "qte", "2d4"), "La quantité se règle (expression de dés)")
	_egal(str(table.table_de_tresor[0].get("qte", "")), "2d4", "…dans la fiche")
	_verifier(editeur.regler_objet(0, "qte", ""), "⚠️ Une quantité vide se remplace")
	_egal(str(table.table_de_tresor[0].get("qte", "")), "1", "…par un exemplaire")
	_verifier(editeur.regler_objet(0, "toujours", true), "⭐ « Toujours » marque la récompense fixe")
	_egal(bool(table.table_de_tresor[0].get("toujours", false)), true, "…dans la fiche")
	_verifier(editeur.regler_objet(0, "toujours", false), "…et se décoche")
	_verifier(not table.table_de_tresor[0].has("toujours"), "…ce qui retire la clé")
	_verifier(not editeur.regler_objet(0, "item", null), "⚠️ Un objet vide est refusé")
	_verifier(editeur.regler_goldvalue("2d6"), "⭐⭐ L'or de la fiche se règle (dés ou nombre)")
	_egal(table.goldvalue, "2d6", "…dans la fiche")
	_verifier(not editeur.regler_goldvalue("2d6"), "…et la même formule ne change plus rien")
	_verifier(editeur.regler_chance_de_tresor(40), "⭐⭐ La chance des objets se règle (0–100)")
	_egal(table.chance_de_tresor, 40, "…dans la fiche")
	_verifier(editeur.regler_chance_de_tresor(999), "⚠️ Au-delà de 100, la chance est ramenée à 100")
	_egal(table.chance_de_tresor, 100, "…la valeur borne")
	var tirages_avant := table.tirages_de_tresor
	var tirages_neufs := "2d1" if tirages_avant != "2d1" else "3d1"
	_verifier(editeur.regler_tirages_de_tresor(tirages_neufs), "Le nombre d'objets tirés se règle")
	_egal(table.tirages_de_tresor, tirages_neufs, "…dans la fiche")
	_verifier(
		EditeurDeTable.resume(table).contains("2d6") and EditeurDeTable.resume(table).contains("objet"),
		"Le résumé de la fiche dit ce qu'elle porte (« %s »)" % EditeurDeTable.resume(table)
	)

	# --- LE TRÉSOR DE L'ÉTAGE (le repli des coffres, événements et boss) — MÊMES GESTES, AUTRE CIBLE ---
	var etage := ecran.etage() as DonjonEtage
	var objet_etage := FicheItem.new()
	objet_etage.id = "essai_objet_etage"
	objet_etage.nom = "Objet d'étage d'essai"
	_egal(editeur.ajouter_objet(objet_etage, 20, true), 0, "⭐⭐ Le même geste, avec sur_l_etage, écrit le trésor de l'ÉTAGE")
	_egal(etage.table_de_tresor.size(), 1, "…l'étage porte son objet")
	_egal(table.table_de_tresor.size(), 1, "⭐⭐ …et la fiche de rencontre n'a pas bougé")
	_verifier(editeur.regler_goldvalue("3d4", true), "…son or à elle")
	_egal(etage.goldvalue, "3d4", "…dans l'étage")
	_egal(table.goldvalue, "2d6", "…la fiche garde le sien")
	_verifier(editeur.regler_chance_de_tresor(50, true), "…sa chance à elle")
	_egal(etage.chance_de_tresor, 50, "…dans l'étage")
	_egal(table.chance_de_tresor, 100, "…la fiche garde la sienne")
	_verifier(editeur.regler_objet(0, "toujours", true, true), "…et ses objets se règlent aussi")
	_egal(bool(etage.table_de_tresor[0].get("toujours", false)), true, "…dans l'étage")
	_verifier(editeur.regler_tirages_de_tresor("2d1", true), "…comme ses tirages")
	_egal(etage.tirages_de_tresor, "2d1", "…dans l'étage")
	_verifier(
		EditeurDeTable.resume_du_tresor_de_l_etage(etage).contains("3d4"),
		"Le résumé du trésor de l'étage dit ce qu'il porte (« %s »)" % EditeurDeTable.resume_du_tresor_de_l_etage(etage)
	)

	# --- L'ENREGISTREMENT, ET LA PREUVE PAR LES RÈGLES DU JEU ---
	_egal(ecran.enregistrer(), OK, "⭐⭐⭐ « Enregistrer » du map creator écrit le niveau ET sa fiche de rencontre")
	_verifier(not ecran.est_modifie(), "…le niveau n'est plus en attente")
	_verifier(not editeur.est_modifie(), "…ni la fiche")
	var table_relue := ResourceLoader.load(table.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheRencontre
	_verifier(table_relue != null, "La fiche relue sur le disque est une FicheRencontre")
	if table_relue != null:
		_egal(table_relue.groupes_monstres, "1d2", "…avec sa formule de tirages")
		_egal(table_relue.rencontres_possibles.size(), 1, "…sa rencontre")
		_egal(table_relue.table_de_tresor.size(), 1, "…son objet")
		_egal(table_relue.goldvalue, "2d6", "…son or")
		_egal(table_relue.chance_de_tresor, 100, "…sa chance")
		# ⭐⭐⭐ LA FICHE RELUE SE TIRE AVEC LES RÈGLES DU JEU : c'est ce qui compte vraiment.
		var tirage := table_relue.tirer_rencontre(0)
		_verifier(not tirage.is_empty(), "⭐⭐⭐ La fiche relue donne une rencontre au tirage du jeu")
		for groupe_tire in tirage:
			_verifier(groupe_tire.get("fiche") is FicheEntite, "…avec une créature")
		var butin := table_relue.tirer_butin()
		_verifier(int(butin.get("gold", 0)) > 0, "⭐⭐⭐ …et du butin (l'or se tire)")
		_verifier(not (butin.get("items", []) as Array).is_empty(), "…avec au moins un objet (chance à 100)")
	var niveau_relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(
		niveau_relu != null and niveau_relu.table_rencontre != null,
		"⭐⭐⭐ Le niveau relu du disque cite bien sa fiche de rencontre"
	)
	if niveau_relu != null:
		_egal(niveau_relu.goldvalue, "3d4", "⭐⭐ Le trésor de l'ÉTAGE est écrit sur le niveau")
		_egal(niveau_relu.table_de_tresor.size(), 1, "…avec son objet")
		_verifier(niveau_relu.a_un_tresor(), "…et il compte comme un trésor déclaré")
	_egal(_empreinte_des_donnees_du_projet(), avant, "⚠️⚠️⚠️ LES DONNÉES DU PROJET N'ONT PAS BOUGÉ")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


func test_la_table_garde_les_cles_qu_elle_ne_regle_pas() -> void:
	var titre := "L'éditeur de table garde les clés qu'il ne règle pas (nom, niveau, plage, vieilles clés)"
	_debut(titre)
	var monstre := FicheEntite.new()
	monstre.nom = "Créature d'essai"
	var objet := FicheItem.new()
	objet.id = "essai_objet_cle"
	objet.nom = "Objet d'essai"
	var table := FicheRencontre.new()
	# ⚠️ UNE ENTRÉE « DU CLASSEUR » : elle porte nom, niveau et plage de niveaux, et sa vieille clé
	# « weight » au lieu de « poids ». Rien de tout cela ne doit disparaître quand on règle le poids.
	table.rencontres_possibles.append({
		"nom": "Patrouille d'essai",
		"niveau": 3,
		"minlvl": 2,
		"maxlvl": 4,
		"weight": 55,
		"groupes": [{
			"fiche": monstre,
			"min": 1,
			"max": 2,
			"distance": GameConstants.Distance.MEDIUM,
			"note": "clé inconnue du groupe",
		}],
	})
	# Une rencontre sans créature (groupe sans fiche) : l'éditeur doit la reprocher.
	table.rencontres_possibles.append({"poids": 5, "groupes": [{"min": 1, "max": 1}]})
	# Un objet avec les vieilles clés « chance » et « qté », plus une clé inconnue.
	table.table_de_tresor.append({"item": objet, "chance": 12, "qté": "1d3", "note": "à garder"})

	var editeur := EditeurDeTable.new()
	add_child(editeur)
	editeur.poser(table)
	_verifier(editeur.regler_poids(0, 80), "Le poids se règle sur une entrée du classeur")
	var entree: Dictionary = table.rencontres_possibles[0]
	_egal(int(entree.get("poids", 0)), 80, "…le poids canonique est écrit")
	_verifier(not entree.has("weight"), "…et la vieille clé est retirée (poids l'emporte)")
	_egal(str(entree.get("nom", "")), "Patrouille d'essai", "⭐⭐ Le nom de l'entrée est intact")
	_egal(int(entree.get("niveau", 0)), 3, "…son niveau aussi")
	_egal(int(entree.get("minlvl", 0)), 2, "…et sa plage basse")
	_egal(int(entree.get("maxlvl", 0)), 4, "…et sa plage haute")
	_verifier(editeur.regler_groupe(0, 0, "min", 4), "Une borne se règle")
	var groupe: Dictionary = (table.rencontres_possibles[0]["groupes"] as Array)[0]
	_egal(int(groupe.get("max", 0)), 4, "…et le maximum suit")
	_egal(str(groupe.get("note", "")), "clé inconnue du groupe", "⭐⭐ Une clé inconnue du groupe survit")
	var secondes: Variant = (table.rencontres_possibles[1] as Dictionary).get("groupes", [])
	_verifier(secondes is Array and (secondes as Array).size() == 1, "La seconde rencontre est toujours là")
	var problemes := editeur.problemes()
	_verifier(_a_un_reproche(problemes, "créature"), "⚠️ Le groupe sans fiche est reproché")
	_verifier(editeur.regler_objet(0, "poids", 40), "Le poids de l'objet se règle")
	# ⚠️ ON RELIT L'ENTRÉE SUR LA TABLE APRÈS CHAQUE GESTE : l'éditeur REPOSE une copie modifiée à
	# l'index, la variable d'avant pointerait donc encore sur l'ancien dictionnaire.
	var entree_objet: Dictionary = table.table_de_tresor[0]
	_egal(int(entree_objet.get("poids", 0)), 40, "…et s'écrit en clair")
	_verifier(not entree_objet.has("chance"), "…la vieille clé « chance » est retirée")
	_egal(str(entree_objet.get("note", "")), "à garder", "⭐⭐ Une clé inconnue de l'objet survit")
	_verifier(editeur.regler_objet(0, "qte", "2"), "La quantité se règle")
	entree_objet = table.table_de_tresor[0]
	_egal(str(entree_objet.get("qte", "")), "2", "…dans la clé canonique")
	_verifier(not entree_objet.has("qté"), "…et la vieille clé « qté » est retirée")
	_egal(str(entree_objet.get("note", "")), "à garder", "…la clé inconnue est toujours là")
	_verifier(editeur.retirer_rencontre(1), "Une rencontre se retire")
	_egal(table.rencontres_possibles.size(), 1, "…une seule")
	_egal(
		editeur.enregistrer(), ERR_UNCONFIGURED,
		"⚠️ Une table sans fichier ne s'enregistre pas (et ne planterait pas)"
	)
	editeur.free()
	_fin(titre)


func test_le_map_creator_choisit_et_detache_la_table() -> void:
	var titre := "Le map creator rattache, détache et choisit la table de rencontres & trésors d'un étage"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau table choisie", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_fin(titre)
		return
	var table := FicheRencontre.new()
	_verifier(ecran.choisir_une_table(table), "⭐⭐ Choisir une table la rattache à l'étage")
	_egal(ecran.etage().table_rencontre, table, "…c'est bien elle que le niveau porte")
	_verifier(ecran.est_modifie(), "…et le niveau est marqué modifié")
	_verifier(not ecran.choisir_une_table(table), "Choisir la même table deux fois ne change rien")
	var editeur := ecran.ouvrir_l_editeur_de_table()
	_verifier(editeur != null and editeur.table() == table, "⭐⭐ L'éditeur de table s'ouvre sur celle de l'étage")
	ecran.fermer_l_editeur_de_table()
	_verifier(editeur != null and ecran.editeur_de_table() == editeur, "Fermer garde l'écran de table pour la prochaine fois")
	# ⚠️ UNE AUTRE TABLE NE FAIT PARTIR QUE SON PROPRE ÉTAT « MODIFIÉ » — celle d'avant n'est plus là.
	editeur.ajouter_rencontre()
	_verifier(editeur.est_modifie(), "Une rencontre ajoutée marque la table modifiée")
	var autre := FicheRencontre.new()
	_verifier(ecran.choisir_une_table(autre), "Choisir une autre table remplace la première")
	_verifier(not editeur.est_modifie(), "…et l'écran repart propre sur la nouvelle")
	_verifier(ecran.choisir_une_table(null), "⭐⭐ On peut DÉTACHER la table (null)")
	_verifier(ecran.etage().table_rencontre == null, "…l'étage n'en porte plus")
	_verifier(ecran.ouvrir_l_editeur_de_table() == null, "…et l'éditeur de table n'a plus rien à ouvrir")
	ecran.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LA LISTE DE CHOIX D'UNE RESSOURCE — le nom ET le sous-dossier (28 déc. 2026)
## ==============================================================================

func test_la_liste_de_choix_montre_le_sous_dossier_des_ressources() -> void:
	var titre := "La liste de choix d'une ressource montre son nom ET le nom de son sous-dossier"
	_debut(titre)
	# ⚠️ LE LIBELLÉ SE LIT SUR DES CHEMINS FABRIQUÉS PAR L'ESSAI — aucun nom du catalogue n'est cité.
	_egal(
		EditeurDeTable.libelle_de_candidat("res://Resources/Items/dossier_alpha/objet_alpha.tres"),
		"objet_alpha  [dossier_alpha]",
		"⭐⭐ Le libellé porte le nom du fichier puis son sous-dossier entre crochets"
	)
	_egal(
		EditeurDeTable.libelle_de_candidat("res://Resources/Monsters/objet_racine.tres"),
		"objet_racine  [Monsters]",
		"…et un fichier rangé à la racine montre le nom de son dossier"
	)

	# ⭐ LA FENÊTRE ELLE-MÊME : deux fiches dans deux sous-dossiers du dossier d'essai, on ouvre le
	# choix, on lit les lignes, on filtre par dossier, puis on choisit.
	_preparer_le_dossier_de_test()
	var a_creer := [
		{"dossier": "dossier_alpha", "fichier": "objet_alpha", "nom": "Objet alpha"},
		{"dossier": "dossier_beta", "fichier": "objet_beta", "nom": "Objet beta"},
	]
	for fiche_a_creer in a_creer:
		var sous_dossier := DOSSIER_DES_ESSAIS.path_join(str(fiche_a_creer["dossier"]))
		DirAccess.make_dir_recursive_absolute(sous_dossier)
		var fiche := FicheItem.new()
		fiche.id = str(fiche_a_creer["fichier"])
		fiche.nom = str(fiche_a_creer["nom"])
		ResourceSaver.save(fiche, sous_dossier.path_join(str(fiche_a_creer["fichier"]) + ".tres"))
	var editeur := EditeurDeTable.new()
	add_child(editeur)
	editeur.poser(FicheRencontre.new())
	var reception := {"fiche": null}
	editeur._choisir_une_ressource(
		"Essai de choix", "FicheItem", DOSSIER_DES_ESSAIS,
		func(ressource: Resource) -> void: reception["fiche"] = ressource
	)
	var fenetre := _fenetre_de_choix(editeur)
	_verifier(fenetre != null, "⭐⭐ La fenêtre de choix s'ouvre dans l'éditeur de table")
	if fenetre == null:
		editeur.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	var liste := _item_list_de(fenetre)
	_verifier(liste != null, "…avec sa liste de fichiers")
	if liste == null:
		editeur.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_egal(liste.item_count, 2, "Les deux fiches du dossier d'essai sont proposées")
	var textes: Array[String] = []
	for rang in range(liste.item_count):
		textes.append(liste.get_item_text(rang))
	_verifier(
		textes.has("objet_alpha  [dossier_alpha]"),
		"⭐⭐⭐ La ligne porte le nom ET le sous-dossier (« %s »)" % ", ".join(PackedStringArray(textes))
	)
	_verifier(textes.has("objet_beta  [dossier_beta]"), "…pour chaque fichier, son propre dossier")
	var filtre := _champ_de_filtre_de(fenetre)
	_verifier(filtre != null, "La fenêtre porte son champ de filtre")
	if filtre != null:
		# ⚠️ POSER LE TEXTE PAR CODE N'ÉMET PAS `text_changed` : l'essai émet le signal lui-même.
		filtre.text_changed.emit("dossier_beta")
		_egal(liste.item_count, 1, "⭐⭐ Le filtre cherche aussi dans le dossier (« dossier_beta »)")
		if liste.item_count == 1:
			_verifier(
				liste.get_item_text(0).contains("dossier_beta"),
				"…et ne garde que le fichier de ce dossier"
			)
	fenetre.confirmed.emit()
	var choisie: Variant = reception.get("fiche", null)
	_verifier(choisie is FicheItem, "⭐⭐ Confirmer rend la fiche choisie")
	if choisie is FicheItem:
		_egal((choisie as FicheItem).nom, "Objet beta", "…celle du dossier filtré, avec son nom")
	editeur.free()
	_vider_le_dossier_de_test()
	_fin(titre)


## ==============================================================================
## LA PORTE DU F10 — l'éditeur doit s'ouvrir depuis le jeu
## ==============================================================================

func test_le_menu_f10_ouvre_l_editeur_de_cartes() -> void:
	var titre := "Le menu de debug propose l'éditeur de cartes et l'ouvre"
	_debut(titre)
	if not GameConstants.DEBUG_ENABLED:
		print("  (debug éteint : le menu ne se construit pas, l'écran n'est pas atteignable — rien à vérifier)")
		_fin(titre)
		return
	var menu := (load(CHEMIN_MENU) as GDScript).new() as CanvasLayer
	add_child(menu)
	_verifier(menu != null, "⭐⭐ Le menu de debug se monte")
	if menu == null:
		_fin(titre)
		return
	menu._rafraichir()
	var bouton := _trouver_un_bouton(menu, "Éditeur de cartes")
	_verifier(bouton != null, "⭐⭐ Le menu propose « Éditeur de cartes »")
	if bouton != null:
		bouton.pressed.emit()
		var ouvert: Variant = menu.get("_editeur_de_cartes_ouvert")
		_verifier(ouvert is EditeurDeCarte, "⭐⭐⭐ Le bouton ouvre l'éditeur de cartes, et c'est bien lui")
		_verifier(ouvert is Control, "…devant tout (c'est un Control plein écran)")
	menu.free()
	_fin(titre)


func test_deplacer_la_grille_au_bouton_du_milieu() -> void:
	var titre := "Déplacer la grille agrandie au bouton du milieu"
	_debut(titre)
	_preparer_le_dossier_de_test()
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau a deplacer", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai s'ouvre")
	_verifier(ecran.redimensionner(30, 40), "Le niveau d'essai s'agrandit")
	ecran.regler_le_zoom(EditeurDeCarte.ZOOM_MAX)
	var canevas := ecran.grille()
	var defilement := ecran.get("_defilement_grille") as ScrollContainer
	_verifier(canevas != null and defilement != null, "La grille vit dans un conteneur à défilement")
	if canevas == null or defilement == null:
		ecran.free()
		_fin(titre)
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_verifier(
		canevas.size.x > defilement.size.x or canevas.size.y > defilement.size.y,
		"Au zoom maximal, la grille déborde de la fenêtre"
	)
	var avant_h := defilement.scroll_horizontal
	var avant_v := defilement.scroll_vertical
	var appui := InputEventMouseButton.new()
	appui.button_index = MOUSE_BUTTON_MIDDLE
	appui.pressed = true
	appui.position = Vector2(120, 120)
	canevas._gui_input(appui)
	var glisser := InputEventMouseMotion.new()
	glisser.position = Vector2(55, 70)
	glisser.relative = Vector2(-65, -50)
	canevas._gui_input(glisser)
	_egal(defilement.scroll_horizontal, avant_h + 65, "Glisser vers la gauche fait défiler vers la droite")
	_egal(defilement.scroll_vertical, avant_v + 50, "Glisser vers le haut fait défiler vers le bas")
	var relache := InputEventMouseButton.new()
	relache.button_index = MOUSE_BUTTON_MIDDLE
	relache.pressed = false
	relache.position = Vector2(55, 70)
	canevas._gui_input(relache)
	var apres_h := defilement.scroll_horizontal
	var apres_v := defilement.scroll_vertical
	var apres := InputEventMouseMotion.new()
	apres.position = Vector2(15, 25)
	apres.relative = Vector2(-40, -45)
	canevas._gui_input(apres)
	_egal(defilement.scroll_horizontal, apres_h, "Bouton relâché, la grille ne glisse plus (horizontal)")
	_egal(defilement.scroll_vertical, apres_v, "Bouton relâché, la grille ne glisse plus (vertical)")
	ecran.free()
	_fin(titre)


## LE DIALOGUE « GÉNÉRER » : ses notes à retour à la ligne ne doivent pas étirer la fenêtre hors écran (un Label
## autowrap sans largeur minimale demande des milliers de pixels de haut et pousse les boutons hors de vue), et
## « Annuler » doit vraiment fermer le dialogue.
func test_le_dialogue_generer_montre_ses_boutons_et_se_ferme() -> void:
	var titre := "Le dialogue « Générer » tient ses boutons à l'écran et se ferme"
	_debut(titre)
	var ecran := _monter_l_ecran()
	ecran.call("_demander_une_generation")
	await get_tree().process_frame
	await get_tree().process_frame
	var fenetre: ConfirmationDialog = null
	for enfant in ecran.get_children():
		if enfant is ConfirmationDialog:
			fenetre = enfant as ConfirmationDialog
			break
	_verifier(fenetre != null and fenetre.visible, "Le dialogue de génération s'ouvre")
	if fenetre == null:
		ecran.free()
		_fin(titre)
		return
	var contenu := fenetre.get_contents_minimum_size()
	_verifier(
		absf(float(fenetre.size.y) - contenu.y) <= 4.0,
		"Le dialogue prend la hauteur de son contenu (fenêtre %s, contenu %s)" % [fenetre.size, contenu]
	)
	_verifier(fenetre.size.y < 700, "…et ne s'étire pas hors de l'écran (hauteur %d)" % fenetre.size.y)
	var ok := fenetre.get_ok_button()
	var annuler := fenetre.get_cancel_button()
	_verifier(ok != null and ok.is_visible_in_tree(), "Le bouton Générer est visible")
	_verifier(annuler != null and annuler.is_visible_in_tree(), "Le bouton Annuler est visible")
	# Les réglages propres à l'algorithme choisi sont montrés, et changent avec lui.
	var choix := fenetre.find_child("ChoixAlgorithme", true, false) as OptionButton
	var section := fenetre.find_child("ParametresGeneration", true, false) as VBoxContainer
	_verifier(choix != null and section != null, "Le dialogue montre l'algorithme et ses réglages")
	if choix != null and section != null and not GenerateurDeDonjon.ALGORITHMES.is_empty():
		var defs_premier := GenerateurDeDonjon.parametres_de(int(GenerateurDeDonjon.ALGORITHMES[0]["id"]))
		_egal(section.get_child_count(), defs_premier.size(), "Un réglage par paramètre de l'algorithme")
		for definition in defs_premier:
			_verifier(
				fenetre.find_child("Param_%s" % str(definition["cle"]), true, false) is SpinBox,
				"Le réglage %s a son SpinBox" % str(definition["cle"])
			)
		if GenerateurDeDonjon.ALGORITHMES.size() > 1:
			choix.select(1)
			choix.item_selected.emit(1)
			await get_tree().process_frame
			var defs_second := GenerateurDeDonjon.parametres_de(int(GenerateurDeDonjon.ALGORITHMES[1]["id"]))
			_egal(section.get_child_count(), defs_second.size(), "Changer d'algorithme change les réglages montrés")
			for definition in defs_second:
				_verifier(
					fenetre.find_child("Param_%s" % str(definition["cle"]), true, false) is SpinBox,
					"Le réglage %s du second algorithme a son SpinBox" % str(definition["cle"])
				)
			_verifier(fenetre.size.y < 700, "Le dialogue reste compact après changement d'algorithme")
	if annuler != null:
		annuler.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		_verifier(not is_instance_valid(fenetre), "Annuler ferme et libère le dialogue")
	ecran.free()
	_fin(titre)


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

## L'ÉCRAN, MONTÉ POUR DE VRAI : son `_ready` construit l'interface et ouvre le premier étage du
## projet — en lecture seule. L'essai ne peint jamais dedans tant qu'il n'a pas créé son propre niveau.
func _monter_l_ecran() -> EditeurDeCarte:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	# ⚠️⚠️ « ＋ Nouvelle » ÉCRIT UN FICHIER : il doit tomber dans le dossier d'essai, jamais dans
	# `res://Resources/Encounters` (l'empreinte des données du projet le prouverait).
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	return ecran


## LA PREMIÈRE GRILLE DE CARTE SOUS UN NŒUD (celle de la fenêtre de choix de case d'arrivée).
func _grille_dans(noeud: Node) -> GrilleDeCarte:
	for enfant in noeud.find_children("*", "GrilleDeCarte", true, false):
		if enfant is GrilleDeCarte:
			return enfant as GrilleDeCarte
	return null


func _famille_de_la_classe(classe: String) -> Dictionary:
	for famille in CatalogueDeDonnees.familles():
		if str(famille["classe"]) == classe:
			return famille
	return {}


## LA FENÊTRE DE CHOIX D'UNE RESSOURCE OUVRERTE PAR L'ÉDITEUR DE TABLE (une ConfirmationDialog
## ajoutée à ses enfants), et ses deux contrôles : la liste des fichiers et le champ de filtre.
func _fenetre_de_choix(editeur: Node) -> ConfirmationDialog:
	for enfant in editeur.get_children():
		if enfant is ConfirmationDialog:
			return enfant as ConfirmationDialog
	return null


func _item_list_de(noeud: Node) -> ItemList:
	if noeud is ItemList:
		return noeud as ItemList
	for enfant in noeud.get_children():
		var trouve := _item_list_de(enfant)
		if trouve != null:
			return trouve
	return null


func _champ_de_filtre_de(noeud: Node) -> LineEdit:
	if noeud is LineEdit:
		return noeud as LineEdit
	for enfant in noeud.get_children():
		var trouve := _champ_de_filtre_de(enfant)
		if trouve != null:
			return trouve
	return null


## LES GROUPES D'UNE RENCONTRE TELS QUE LA TABLE LES PORTE — relus à chaque fois sur la table (une
## copie de la donnée n'apprendrait rien des écritures de l'éditeur).
func _groupes_de_la_table(table_donjon: FicheRencontre, index: int) -> Array:
	if index < 0 or index >= table_donjon.rencontres_possibles.size():
		return []
	var entree: Variant = table_donjon.rencontres_possibles[index]
	if entree is Dictionary and (entree as Dictionary).get("groupes", null) is Array:
		return (entree as Dictionary)["groupes"] as Array
	return []


## Y A-T-IL, PARMI LES REPROCHES, UNE PHRASE QUI PARLE DE ÇA ? ⚠️ On ne cherche pas la phrase exacte :
## elle peut être reformulée, seul le SUJET du reproche compte.
func _a_un_reproche(liste: Array[String], sujet: String) -> bool:
	for phrase in liste:
		if phrase.contains(sujet):
			return true
	return false


## L'EMPREINTE DES DONNÉES DU PROJET : le texte de tous les fichiers des dossiers que l'éditeur peut
## écrire (les étages, les placeables) — pour prouver qu'un essai n'y a pas touché.
func _empreinte_des_donnees_du_projet() -> String:
	var empreintes: Array[String] = []
	for dossier in [
		EditeurDeCarte.DOSSIER_DES_ETAGES, EditeurDeCarte.DOSSIER_DES_PLACEABLES,
		EditeurDeCarte.DOSSIER_DES_RENCONTRES,
	]:
		for chemin in CatalogueDeDonnees.fichiers([dossier]):
			empreintes.append(chemin + ":" + str(_texte_du_fichier(chemin).hash()))
	return "\n".join(PackedStringArray(empreintes))


func _preparer_le_dossier_de_test() -> void:
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)


## ⚠️ ON NE VIDE QUE LE DOSSIER DE CET ESSAI (`user://test_tmp/editeur_de_carte`), jamais
## `user://test_tmp/` en entier : d'autres suites s'y rangent aussi.
func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_DES_ESSAIS)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(sous_dossier))


func _texte_du_fichier(chemin: String) -> String:
	var acces := FileAccess.open(chemin, FileAccess.READ)
	return "" if acces == null else acces.get_as_text()


## LA LIGNE DE SURVOL DE L'ÉDITEUR, retrouvée par son texte (elle commence par « Survol ») — sans
## se poser sur son chemin de nœud, que l'interface peut changer.
func _texte_du_survol(noeud: Node) -> String:
	if noeud is Label and (noeud as Label).text.begins_with("Survol"):
		return (noeud as Label).text
	for enfant in noeud.get_children():
		var texte := _texte_du_survol(enfant)
		if not texte.is_empty():
			return texte
	return ""


func _trouver_un_bouton(noeud: Node, texte: String) -> Button:
	if noeud is Button and (noeud as Button).text == texte:
		return noeud as Button
	for enfant in noeud.get_children():
		var trouve := _trouver_un_bouton(enfant, texte)
		if trouve != null:
			return trouve
	return null


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	for echec in echecs:
		print("    ✗ %s" % echec)
	push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
