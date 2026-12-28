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

const CHEMIN_ECRAN: String = "res://Scenes/Maps/map_creator.tscn"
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


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

## L'ÉCRAN, MONTÉ POUR DE VRAI : son `_ready` construit l'interface et ouvre le premier étage du
## projet — en lecture seule. L'essai ne peint jamais dedans tant qu'il n'a pas créé son propre niveau.
func _monter_l_ecran() -> EditeurDeCarte:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	return ecran


func _famille_de_la_classe(classe: String) -> Dictionary:
	for famille in CatalogueDeDonnees.familles():
		if str(famille["classe"]) == classe:
			return famille
	return {}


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
	for dossier in [EditeurDeCarte.DOSSIER_DES_ETAGES, EditeurDeCarte.DOSSIER_DES_PLACEABLES]:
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
