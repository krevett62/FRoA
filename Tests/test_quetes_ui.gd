extends Node

## LES BOUTONS DES QUÊTES DANS L'INTERFACE — demande de l'auteur, 11 déc. 2026 : « on peut brancher un
## bouton au hub (grisé si aucune quête disponible sur ce site). Pour le journal on peut ajouter un bouton
## au niveau de la guilde/taverne et un bouton au niveau de l'UI en jeu (voyage/donjon) ».
##
## ⭐⭐ CE QU'ON MESURE ICI : le BRANCHEMENT, et lui seul — le bouton existe dans la VRAIE scène, il ouvre
## VRAIMENT l'écran, et son grisé suit ce qu'il y a à faire. Les règles, elles, sont mesurées ailleurs :
## test_quetes.gd (le moteur) et test_quetes_ecrans.gd (les deux écrans eux-mêmes).
##
## ⚠️ IL MONTE DE VRAIS ÉCRANS : il prête donc l'état global (sauvegardes, options, régions) et le REND.
## ⚠️ IL MÈNE SES PROPRES QUÊTES, ET SE POSE DANS SES PROPRES LIEUX : l'auteur écrit son catalogue — un
## test qui supposerait « le premier lieu n'offre rien » ou « ce donjon-ci a un étage » casserait au
## premier ajout de données. `Resources/Quetes` n'est jamais touché.

var echecs: Array[String] = []
## Le lieu d'essai où le test offre ses quêtes, et le lieu d'essai où il fait jouer leurs objectifs.
const ID_SITE_D_ESSAI := "un_site_d_essai"
const LIEU_D_ESSAI := "un_lieu_d_essai"


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE, PAS SEULEMENT LES SAUVEGARDES (convention du projet) : ces écrans
## écrivent la partie en s'ouvrant, et le MODE de sauvegarde vit dans le fichier d'options.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test quetes ui"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test/regions")


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## Un écran MONTÉ POUR DE VRAI (il entre dans l'arbre : son `_ready` a donc tourné, et ses boutons
## existent). C'est la seule façon de vérifier qu'un branchement vit bien dans la scène.
func _monter(chemin: String) -> Control:
	var ecran := (load(chemin) as PackedScene).instantiate() as Control
	add_child(ecran)
	return ecran


func _liberer(ecran: Control) -> void:
	if ecran == null:
		return
	remove_child(ecran)
	ecran.free()


## ⚠️ UNE QUÊTE MONTÉE PAR LE TEST : identifiant et lieu d'essai, rien de recopié de l'auteur. Son
## objectif se joue dans SON lieu, ce qui rend le test déterministe.
func _quete_d_essai(id: String) -> FicheQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = GameConstants.TypeObjectif.EXPLORER
	objectif.quantite = 1
	objectif.lieu = LIEU_D_ESSAI
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = "Essai %s" % id
	quete.donneur = ID_SITE_D_ESSAI
	quete.objectifs.append(objectif)
	return quete


## Le lieu d'essai du test : un identifiant que le catalogue de l'auteur ne peut pas porter, donc un lieu
## dont on SAIT qu'il n'offre aucun contrat.
func _site_d_essai() -> FicheSite:
	var site := FicheSite.new()
	site.id = ID_SITE_D_ESSAI
	site.nom = "Le site d'essai"
	return site


## UN DONJON DU CATALOGUE — n'importe lequel qui déclare un étage : le test ne suppose pas lequel.
func _un_donjon() -> FicheSite:
	for site in DefinitionsSites.get_donjons():
		if not site.get_etages().is_empty():
			return site
	return null


## Le bouton du journal d'un écran monté, quel qu'il soit (même libellé partout).
func _bouton_journal(ecran: Control) -> Button:
	if ecran == null:
		return null
	return ecran.find_child("BtnJournalQuetes", true, false) as Button


## ⭐ VRAIMENT : on clique, et l'écran s'ouvre. Il est CACHÉ avant le clic, pour que « visible » veuille
## dire quelque chose — c'est le clic qui l'ouvre, pas le fait d'exister.
func _le_clic_ouvre_le_journal(ecran: Control, bouton: Button) -> bool:
	if ecran == null or bouton == null:
		return false
	var journal: Control = ecran.find_child("JournalDesQuetes", true, false)
	if journal == null:
		return false
	journal.hide()
	bouton.pressed.emit()
	return journal.visible


## ==============================================================================
## 1. LE BOUTON DU HUB SUIT CE QU'IL Y A À FAIRE
## ==============================================================================

func test_le_bouton_des_contrats_suit_ce_qu_il_y_a_a_faire() -> void:
	_debut("Le bouton « Contrats » du hub s'allume quand il y a quelque chose à y faire")
	_isoler_sauvegardes()

	var hub := _monter(GameConstants.TOWN_HUB)
	var bouton: Button = hub.find_child("Contrats", true, false)
	_verifier(bouton != null, "Le hub a un bouton « Contrats »")
	if bouton == null:
		_liberer(hub)
		_rendre_les_sauvegardes()
		_fin("Le bouton « Contrats » du hub s'allume quand il y a quelque chose à y faire")
		return

	# ⚠️ ON SE POSE DANS UN LIEU À NOUS : l'auteur écrit ses quêtes, un test ne suppose donc jamais qu'un
	# lieu réel n'en offre aucune.
	GameState.site_actuel = _site_d_essai()
	hub.call("_actualiser_le_bouton_des_contrats")

	# 1. RIEN À Y FAIRE : le bouton s'éteint, et il DIT pourquoi (un bouton grisé qui ne dit rien laisse
	# le joueur chercher).
	_verifier(bouton.disabled, "Dans un lieu qui n'offre rien, le bouton est grisé")
	_verifier(
		bouton.tooltip_text.contains("Aucun contrat"),
		"…et l'info-bulle explique pourquoi : « %s »" % bouton.tooltip_text
	)

	# 2. UNE QUÊTE OFFERTE ICI : le bouton s'allume.
	var quete := _quete_d_essai("essai_ui")
	Quetes.enregistrer(quete)
	hub.call("_actualiser_le_bouton_des_contrats")
	_verifier(not bouton.disabled, "Une quête offerte ici allume le bouton")
	_verifier(
		bouton.tooltip_text.contains("1"),
		"…et l'info-bulle annonce le compte : « %s »" % bouton.tooltip_text
	)

	# 3. ⭐⭐⭐ PLUS RIEN À PRENDRE, MAIS QUELQUE CHOSE À RENDRE : le bouton doit RESTER allumé. C'est le cas
	# qu'on casserait sans le voir — le hub est la SEULE porte du tableau, donc un bouton qui ne s'allume
	# que pour PRENDRE empêcherait de RENDRE une quête finie.
	Quetes.accepter(quete)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 1.0, LIEU_D_ESSAI)
	_verifier(Quetes.raison_de_ne_pas_rendre(quete).is_empty(), "La quête d'essai est prête à être rendue")
	_egal(Quetes.get_propositions(ID_SITE_D_ESSAI).size(), 0, "…et elle n'est plus une proposition")
	hub.call("_actualiser_le_bouton_des_contrats")
	_verifier(
		not bouton.disabled,
		"Rien à prendre mais une quête à rendre : le bouton reste allumé"
	)

	_liberer(hub)
	_rendre_les_sauvegardes()
	_fin("Le bouton « Contrats » du hub s'allume quand il y a quelque chose à y faire")


## ==============================================================================
## 2. LES DEUX PORTES DU HUB OUVRENT VRAIMENT LEURS ÉCRANS
## ==============================================================================

func test_les_deux_portes_du_hub_ouvrent_leurs_ecrans() -> void:
	_debut("Le hub ouvre le tableau des contrats et le journal des quêtes")
	_isoler_sauvegardes()

	var hub := _monter(GameConstants.TOWN_HUB)
	GameState.site_actuel = _site_d_essai()

	var tableau: Control = hub.find_child("TableauDesContrats", true, false)
	_verifier(tableau != null, "Le tableau des contrats est posé sur l'écran du hub")
	var journal: Control = hub.find_child("JournalDesQuetes", true, false)
	_verifier(journal != null, "Le journal des quêtes aussi")

	var btn_contrats: Button = hub.find_child("Contrats", true, false)
	_verifier(btn_contrats != null, "Le hub a son bouton « Contrats »")
	if tableau != null and btn_contrats != null:
		tableau.hide()
		btn_contrats.pressed.emit()
		_verifier(tableau.visible, "Le bouton « Contrats » ouvre le tableau")
		_egal(
			tableau.get("donneur"), ID_SITE_D_ESSAI,
			"…et il montre les contrats du lieu où l'on se trouve"
		)
		tableau.hide()

	var btn_journal: Button = hub.find_child("JournalQuetes", true, false)
	_verifier(btn_journal != null, "Le hub a son bouton « Journal des quêtes »")
	if journal != null and btn_journal != null:
		journal.hide()
		btn_journal.pressed.emit()
		_verifier(journal.visible, "Le bouton « Journal des quêtes » ouvre le journal")

	_liberer(hub)
	_rendre_les_sauvegardes()
	_fin("Le hub ouvre le tableau des contrats et le journal des quêtes")


## ==============================================================================
## 3. LE JOURNAL EST DANS L'UI DE JEU — LA TAVERNE, LA ROUTE, LE DONJON
## ==============================================================================

func test_le_journal_est_dans_les_ecrans_en_jeu() -> void:
	_debut("La taverne, la carte et le donjon ouvrent le journal des quêtes")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# LA TAVERNE — la « guilde/taverne » de la demande : c'est l'écran de la guilde.
	var taverne := _monter(GameConstants.TAVERN_HUB)
	var bouton_taverne := _bouton_journal(taverne)
	_verifier(bouton_taverne != null, "La taverne a son bouton « Journal des quêtes »")
	_verifier(
		_le_clic_ouvre_le_journal(taverne, bouton_taverne),
		"…et le clic ouvre le journal"
	)
	_liberer(taverne)

	# LA CARTE DU MONDE — le « voyage » de la demande.
	var carte := _monter(GameConstants.WORLDMAP)
	var bouton_carte := _bouton_journal(carte)
	_verifier(bouton_carte != null, "La carte du monde a son bouton « Journal des quêtes »")
	_verifier(
		_le_clic_ouvre_le_journal(carte, bouton_carte),
		"…et le clic ouvre le journal"
	)
	_liberer(carte)

	# LE DONJON — l'UI de jeu, montée comme le jeu la monte : une équipe dedans.
	var donjon_site := _un_donjon()
	if donjon_site == null:
		_verifier(false, "Le projet a un donjon qui déclare un étage à explorer")
	else:
		GameState.site_actuel = donjon_site
		var equipe := GameState.creer_equipe("Les Essais")
		var membre := FicheEntite.new()
		membre.nom = "Essai 1"
		membre.classe = GameConstants.Classes.GUERRIER
		GameState.guilde_personnages.append(membre)
		GameState.ajouter_membre(equipe, membre)
		GameState.definir_equipe_active(equipe)
		equipe.site_id = donjon_site.id
		equipe.dans_donjon = true

		var donjon := _monter(GameConstants.DUNGEON_SCENE)
		var bouton_donjon := _bouton_journal(donjon)
		_verifier(bouton_donjon != null, "Le donjon a son bouton « Journal des quêtes »")
		_verifier(
			_le_clic_ouvre_le_journal(donjon, bouton_donjon),
			"…et le clic ouvre le journal"
		)
		# ⭐ ET IL SE POSE APRÈS LE BOUTON DU CAMP (qui est le premier de la colonne), pour que la colonne reste
		# lisible : c'est l'ordre qu'un ajout de bouton casse sans qu'on le voie.
		# ⚠️ DEPUIS LE 24 DÉC. 2026 IL N'Y A PLUS DE BOUTON « GÉRER L'ÉQUIPE… » DANS LE DONJON : l'auteur a
		# demandé que « camp » et « gérer l'équipe » forment un seul menu, et le camp porte le geste sur chaque
		# ligne de son ordre (voir MenuCamp). Le journal se pose donc JUSTE APRÈS LE CAMP.
		var btn_camp: Button = donjon.find_child("BtnCamp", true, false)
		if bouton_donjon != null and btn_camp != null:
			_egal(
				bouton_donjon.get_index(), btn_camp.get_index() + 1,
				"Le journal est posé juste après le camp"
			)
		_liberer(donjon)

	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("La taverne, la carte et le donjon ouvrent le journal des quêtes")
