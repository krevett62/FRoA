extends Node

## ⭐⭐⭐ LES RÉGIONS : LEURS LIEUX ET LEURS PORTES (voir FicheRegion, FicheSite type LIAISON et DefinitionsRegions).
##
## Demande de l'auteur (7 déc. 2026) : « qu'elle puisse contenir ses "sites" directement avec leur
## coordonnées, les boutons permettant d'y voyager seraient alors créés dynamiquement depuis la fiche » et
## « de la même façon qu'elle puisse contenir une liste de "liaisons" et leur point d'arrivée vers d'autres
## ficheMonde — on peut ainsi imaginer représenter des "zones" différentes avec des combats/événements et
## sites à visiter différents ».
##
## ⚠️⚠️ CE QUE CE FICHIER GARDE, ce sont les RÈGLES, pas les données de l'auteur : une région qui déclare ses
## lieux montre EXACTEMENT ceux-là ; une région qui n'en déclare aucun retombe sur tout le catalogue (le repli
## qui évite de vider les cartes existantes) ; une porte dont la zone n'existe pas ne se dessine pas ;
## franchir une porte pose l'équipe au lieu d'arrivée et efface le trajet en cours.
##
## ⚠️⚠️ TROIS CHEMINS SONT ISOLÉS, comme partout dans ce projet : les sauvegardes, les options, et le
## DOSSIER DES RÉGIONS (DefinitionsRegions.dossier_regions) — sans quoi ce test fabriquerait ses zones dans le
## catalogue du joueur.

const DOSSIER_SAUVEGARDES := "user://sauvegardes_test"
const DOSSIER_REGIONS := "user://regions_test"
const ROSTER := "res://Resources/Characters/Roster_d20/fighter1.tres"

## Deux zones fabriquées par le test : A porte une porte vers B.
const ID_A := "region_a_essai"
const ID_B := "region_b_essai"
const SITE_A := "ville_a_essai"
const SITE_B := "donjon_b_essai"
## ⭐⭐⭐ LA PORTE DE A VERS B PORTE UN IDENTIFIANT, et c'est ce qui permet à une équipe de SE TENIR DESSUS
## (voir PartyData.porte_id). ⚠️ La région B n'a pas de porte de retour dans cette fixture : le test éprouve
## donc aussi le REPLI — sans route d'arrivée, l'équipe arrive au LIEU déclaré par la fiche (`site_arrivee`).
## Les deux chemins comptent.
const PORTE_AB := "le_grand_passage"

var etat: Node = null
var echecs: Array[String] = []
var _dossier_regions_du_jeu: String = ""


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
	print("--- %s ---" % nom_test)
	if _dossier_regions_du_jeu.is_empty():
		_dossier_regions_du_jeu = DefinitionsRegions.dossier_regions
	GameState.dossier_sauvegardes = DOSSIER_SAUVEGARDES
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(DOSSIER_SAUVEGARDES)
	Options.chemin = DOSSIER_SAUVEGARDES + "/options_test.cfg"


func _fin(nom_test: String) -> void:
	DefinitionsRegions.dossier_regions = _dossier_regions_du_jeu
	_nettoyer(DOSSIER_REGIONS)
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


## Fait marcher l'équipe EN TEMPS RÉEL SIMULÉ jusqu'à l'arrivée ou au premier combat : le déplacement de la carte
## est fluide (worldmap.avancer_le_deplacement), il s'agit donc d'avancer l'horloge de l'écran par petits pas au
## lieu de presser un bouton d'étape. Rend le nombre d'appels faits ; la cadence réelle vient de la constante
## GameConstants.SECONDES_PAR_HEURE_DE_MARCHE (aucun essai n'attend vraiment des secondes).
func _faire_marcher_jusqu_au_bout(carte: Control, equipe: PartyData, plafond: int = 4000) -> int:
	var appels := 0
	var secondes := maxf(0.05, GameConstants.SECONDES_PAR_HEURE_DE_MARCHE / 4.0)
	while equipe.est_en_chemin() and carte.get("_combat_en_attente") == null and appels < plafond:
		carte.call("avancer_le_deplacement", secondes)
		appels += 1
	return appels


func _nettoyer(dossier_chemin: String) -> void:
	var dossier := DirAccess.open(dossier_chemin)
	if dossier == null:
		return
	for fichier in dossier.get_files():
		dossier.remove(fichier)


func _etat_jeu() -> Node:
	if etat != null:
		return etat
	var arbre := Engine.get_main_loop() as SceneTree
	if arbre != null and arbre.root != null:
		etat = arbre.root.get_node_or_null("GameState")
	if etat == null:
		etat = load("res://Engine/jeu/game_state.gd").new()
	return etat


## Un lieu d'essai, posé sur une CASE de la carte.
func _un_lieu(id: String, nom: String, case_visee: Vector2i, depart: bool = false) -> FicheSite:
	var site := FicheSite.new()
	site.id = id
	site.nom = nom
	site.case_carte = case_visee
	site.site_de_depart = depart
	return site


## DEUX ZONES ÉCRITES DANS LE DOSSIER DE TEST : A (un lieu, une porte) mène à B (un lieu).
## Elles sont ÉCRITES SUR LE DISQUE et non construites en mémoire, parce que c'est ainsi que le moteur les
## trouve (DefinitionsRegions.get_region) — et c'est aussi ce qui éprouve le chargement.
func _fabriquer_les_zones() -> Array[FicheRegion]:
	_nettoyer(DOSSIER_REGIONS)
	DirAccess.make_dir_recursive_absolute(DOSSIER_REGIONS)
	DefinitionsRegions.dossier_regions = DOSSIER_REGIONS

	# Les cases des zones d'essai : la ville A est à l'ouest, la porte à PORTEE DE PLUSIEURS ÉTAPES (le coût
	# d'entrée d'une case non peinte est `cout_heures_par_case`, et une étape vaut la cadence de la région,
	# `heures_entre_evenements`) — les recettes de marche vers une porte supposent un trajet de plus d'une étape.
	var region_a := FicheRegion.new()
	region_a.id = ID_A
	region_a.nom = "Région A"
	region_a.sites = [_un_lieu(SITE_A, "Ville A", Vector2i(1, 1), true)] as Array[FicheSite]

	var region_b := FicheRegion.new()
	region_b.id = ID_B
	region_b.nom = "Région B"
	region_b.sites = [_un_lieu(SITE_B, "Donjon B", Vector2i(20, 1))] as Array[FicheSite]

	var porte := FicheSite.nouvelle_liaison()
	porte.id = PORTE_AB
	porte.nom = "Le grand passage"
	porte.case_carte = Vector2i(10, 1)
	porte.region_cible = ID_B
	porte.site_arrivee = SITE_B
	region_a.liaisons = [porte] as Array[FicheSite]

	ResourceSaver.save(region_a, DOSSIER_REGIONS + "/region_a.tres")
	ResourceSaver.save(region_b, DOSSIER_REGIONS + "/region_b.tres")
	var relues: Array[FicheRegion] = [region_a, region_b]
	return relues


## Une équipe active posée au lieu donné, avec la région donné.
func _equipe_sur(region: FicheRegion, site: FicheSite) -> PartyData:
	var jeu := _etat_jeu()
	jeu.reinitialiser_partie()
	Options.set_mode_par_defaut(GameConstants.ModeSauvegarde.HARDCORE)
	var equipe: PartyData = jeu.creer_equipe("Les Routards")
	var fiche: FicheEntite = (load(ROSTER) as FicheEntite).duplicate()
	jeu.ajouter_membre(equipe, fiche)
	jeu.region = region
	jeu.equipe_active = equipe
	jeu.definir_site_equipe(equipe, site)
	jeu.site_actuel = site
	return equipe


## ==============================================================================
## 1. UNE RÉGION DÉCLARE SES LIEUX — OU RETOMBE SUR LE CATALOGUE
## ==============================================================================

func test_une_region_declare_ses_lieux() -> void:
	_debut("Une région déclare ses lieux, et rien d'autre")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]

	# ⭐⭐⭐ UNE RÉGION QUI DÉCLARE SES LIEUX MONTRE EXACTEMENT CEUX-LÀ : c'est ce qui fait qu'ajouter une ville
	# à une zone, c'est l'ajouter à sa fiche, et nulle part ailleurs.
	_egal(region_a.get_sites().size(), 1, "Un monde rempli ne montre que ses lieux")
	_egal(region_a.get_sites()[0].id, SITE_A, "…et ce sont bien les siens")
	_verifier(region_a.get_site(SITE_A) != null, "On retrouve un lieu de ce monde par son identifiant")
	_verifier(region_a.get_site(SITE_B) == null, "…et pas celui d'une autre zone")
	_egal(
		region_a.get_site_de_depart().id, SITE_A,
		"Le lieu de départ est celui qui le déclare, sinon le premier"
	)

	# ⚠️⚠️ ET UNE RÉGION QUI N'EN DÉCLARE AUCUN N'EN MONTRE AUCUN (décision de l'auteur, 7 déc. 2026 :
	# « on peut faire que liste vide = pas de site »). Le repli sur le catalogue global a été retiré : il
	# faisait apparaître des lieux qui ne venaient pas de la fiche — on croyait la fiche vide alors que la
	# carte se remplissait toute seule.
	var vide := FicheRegion.new()
	_egal(vide.get_sites().size(), 0, "Une région sans lieu déclaré n'en montre aucun")
	_fin("Une région déclare ses lieux, ou retombe sur le catalogue")


## ==============================================================================
## 2. LA CARTE FAIT SES BOUTONS DEPUIS LA FICHE
## ==============================================================================

func test_la_carte_fait_ses_boutons_depuis_la_fiche() -> void:
	_debut("La carte fait ses boutons depuis la fiche de la région")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var equipe := _equipe_sur(region_a, region_a.get_site(SITE_A))

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	var marqueurs: Control = carte.get("marqueurs")
	_verifier(marqueurs != null, "La carte a sa couche de marqueurs")
	if marqueurs != null:
		var lieux := _boutons(marqueurs, "Marqueur_")
		var portes := _boutons(marqueurs, "Liaison_")
		_egal(lieux, region_a.get_sites().size(), "Un bouton par lieu déclaré par la région")
		_egal(portes, DefinitionsRegions.get_liaisons_utilisables(region_a).size(), "…et un bouton par porte utilisable")

	# ⭐⭐⭐ ON SÉLECTIONNE, ON MARCHE, PUIS ON FRANCHIT — demande de l'auteur, 7 déc. 2026 : « on voyage
	# directement en cliquant sur le bouton, mais on devrait plutôt avoir, comme vers les cryptes, un bouton
	# Voyager ». Cliquer une porte ne change donc PLUS de région : elle se choisit, la marche la rejoint, et
	# le passage n'est franchi qu'une fois arrivé — sur un oui.
	var porte := _bouton_nomme(marqueurs, "Liaison_%s" % ID_B)
	_verifier(porte != null, "La porte est cliquable")
	if porte != null:
		porte.pressed.emit()
		_egal((carte.get("region") as FicheRegion).id, ID_A, "Cliquer la porte ne change PAS de région")
		# ⭐⭐⭐ Depuis le 7 jan. 2027, cliquer la porte met l'équipe EN ROUTE vers elle (le geste de la carte) :
		# elle ne se franchit qu'à l'arrivée, sur un oui. Le trajet la vise par son identifiant.
		_verifier(
			equipe.voyage_porte_id == PORTE_AB or equipe.porte_id == PORTE_AB,
			"Cliquer la porte met l'équipe en route vers elle (le trajet la vise par son identifiant)"
		)
		# ⭐ LA MARCHE JUSQU'À ELLE : le même voyage que vers un lieu, en temps réel simulé jusqu'à l'arrivée.
		var tours := _faire_marcher_jusqu_au_bout(carte, equipe)
		_verifier(not equipe.est_en_chemin(), "…et l'on finit par y arriver")
		_egal(equipe.porte_id, PORTE_AB, "L'équipe se tient SUR la porte")
		_verifier(_etat_jeu().get("site_actuel") == null, "…et elle n'est à AUCUN lieu (aucun service ne s'ouvre)")
		# ⭐⭐⭐ ET LA CARTE LE DIT, COMME POUR UN LIEU — demande de l'auteur : « quand je suis sur la route du
		# nord après avoir annulé une demande de voyage la carte indique "vous êtes nulle part", elle pourrait
		# indiquer "vous êtes à porte du nord" comme si c'était un lieu ». C'est vrai : l'équipe n'est à aucun
		# lieu, mais elle est quelque part, et une carte qui dit « nulle part » a l'air perdue.
		var label_lieu: Label = carte.find_child("LabelLieu", true, false)
		_verifier(label_lieu != null, "La carte affiche le lieu où l'on se tient")
		if label_lieu != null:
			_verifier(
				label_lieu.text.contains("porte"),
				"Sur une porte, la carte dit où l'on est (elle dit : « %s »)" % label_lieu.text
			)
		_egal(
			(carte.get("region") as FicheRegion).id, ID_A,
			"…et la région n'a pas encore changé : le passage est une QUESTION, posée à l'arrivée"
		)
		# ⭐⭐⭐ SI L'ON REFUSE, LA CARTE RESTE UTILISABLE — défaut signalé par l'auteur : « si je refuse de
		# voyager, je ne peux plus choisir de destination ni même recliquer sur la route du col pour finalement
		# y voyager ». Le voyage vers la porte est BEL ET BIEN FINI à l'arrivée : l'écran ne doit plus croire
		# qu'une route est en cours, sinon le panneau reste sur « En route » et les clics ne changent plus rien.
		(carte.get("dialogue_passage") as ConfirmationDialog).hide() # « Rester ici »
		_verifier(carte.get("_voyage_porte") == null, "Le voyage vers la porte est FINI : l'écran ne croit plus être en route")
		# …et cliquer un lieu le sélectionne de nouveau : « Voyager » reprend son sens, et il est actif.
		# ⭐ LE LIEU DE CETTE RÉGION-LÀ (celui d'où l'on vient) : c'est le seul que la carte affiche encore.
		var lieu := _bouton_nomme(marqueurs, "Marqueur_%s" % SITE_A)
		_verifier(lieu != null, "Le lieu de la région est cliquable après un refus")
		if lieu != null:
			# ⭐⭐⭐ Depuis le 7 jan. 2027, cliquer un lieu le met EN ROUTE (le geste de la carte) : le bouton
			# d'action ne dit plus « Voyager vers » mais porte l'étape suivante — ou l'entrée, si l'on est arrivé.
			lieu.pressed.emit()
			var bouton := carte.find_child("BtnAction", true, false) as Button
			var parti := equipe.est_en_chemin()
			_verifier(
				bouton != null and (
					bouton.text.begins_with("S'arrêter ici")
					or bouton.text.begins_with("Entrer dans")
				),
				"Après un refus, cliquer un lieu remet en route, et le bouton d'action le dit (« %s »)"
					% (bouton.text if bouton != null else "-")
			)
			_verifier(
				bouton != null and (not bouton.disabled or carte.get("_combat_en_attente") != null),
				"…et il est de nouveau actif (on est sur la porte, on peut repartir)"
			)
			_verifier(
				parti or (GameState.site_actuel != null and GameState.site_actuel.id == SITE_A)
					or carte.get("_combat_en_attente") != null,
				"…et l'équipe est de nouveau en chemin vers le lieu (ou arrivée, ou un combat l'attend)"
			)
		# ⭐ PUIS ON FRANCHIT, sur un oui (voir _demander_le_passage et _on_passage_confirme).
		carte.call("_on_passage_confirme")
		_egal((carte.get("region") as FicheRegion).id, ID_B, "Sur un oui, la carte est celle de l'autre région")
		_egal(
			_boutons(marqueurs, "Liaison_"), 0,
			"…et ses propres portes sont là (aucune, dans cette zone)"
		)
		_egal(
			_boutons(marqueurs, "Marqueur_"), 1,
			"…avec les lieux de la NOUVELLE région"
		)
		_egal(equipe.site_id, SITE_B, "L'équipe reste ancrée au lieu d'arrivée de la porte")
		_verifier(not equipe.est_en_chemin(), "…et son trajet en cours est effacé : elle est arrivée, pas en route")
		# ⚠️ LA PORTE DE RETOUR DE LA ZONE B N'A PAS D'IDENTIFIANT (voir la fixture) : l'équipe arrive donc au
		# LIEU déclaré, et non sur une porte. C'est le repli, et il compte.
		_egal(
			(_etat_jeu().get("site_actuel") as FicheSite).id, SITE_B,
			"Sans porte de retour identifiée, l'équipe arrive au lieu déclaré"
		)

	remove_child(carte)
	carte.free()
	_fin("La carte fait ses boutons depuis la fiche de la région")


## ==============================================================================
## 3. UNE PORTE VERS UNE ZONE QUI N'EXISTE PAS NE SE DESSINE PAS
## ==============================================================================

func test_une_porte_vers_l_inconnu_ne_se_dessine_pas() -> void:
	_debut("Une porte vers une région inconnue ne se dessine pas")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]

	var orpheline := FicheSite.nouvelle_liaison()
	orpheline.nom = "Vers nulle part"
	orpheline.region_cible = "region_qui_n_existe_pas"
	region_a.liaisons.append(orpheline)

	var utilisables := DefinitionsRegions.get_liaisons_utilisables(region_a)
	_egal(utilisables.size(), 1, "Seules les portes dont la zone existe sont utilisables")
	_egal(utilisables[0].region_cible, ID_B, "…celle qui mène quelque part")

	# ⚠️ Et la franchir ne fait rien du tout : on ne change pas de région pour rien. Le compte rendu VIDIET
	# est la réponse du moteur (« je ne suis pas passé »).
	_verifier(_etat_jeu().changer_de_region(orpheline).is_empty(), "On ne franchit pas une porte morte")
	_fin("Une porte vers une région inconnue ne se dessine pas")


## ==============================================================================
## 4. LA RÉGION PART AVEC LA SAUVEGARDE
## ==============================================================================

func test_la_region_part_avec_la_sauvegarde() -> void:
	_debut("La région de la partie part avec sa sauvegarde")
	var zones := _fabriquer_les_zones()
	var jeu := _etat_jeu()
	_equipe_sur(zones[0], zones[0].get_site(SITE_A))

	_verifier(not jeu.changer_de_region(zones[0].liaisons[0]).is_empty(), "On passe dans la région B")
	var ecrit: SaveData = ResourceLoader.load(jeu.chemin_slot(8), "", ResourceLoader.CACHE_MODE_IGNORE)
	_verifier(ecrit != null, "La partie s'est écrite au passage de la porte")
	if ecrit != null:
		_egal(ecrit.region_id, ID_B, "…et le monde est dedans")

	jeu.region = null
	jeu.charger_partie(8)
	_verifier(jeu.region != null, "Le monde se relit au chargement")
	if jeu.region != null:
		_egal(jeu.region.id, ID_B, "…et c'est celui de la partie, pas le monde par défaut")
	_fin("La région de la partie part avec sa sauvegarde")


## ==============================================================================
## 4 bis. L'ARRIVÉE D'UNE PORTE DÉSIGNE UN SEUL POINT : UN LIEU OU UNE ROUTE DE LA RÉGION VISÉE
## ==============================================================================

## ⭐⭐ UN SEUL CHAMP (`FicheSite.site_arrivee`) POUR L'ARRIVÉE : les lieux et les routes sont tous deux des
## FicheSite, donc `FicheRegion.get_point` les cherche dans la même liste. Sur une route désignée l'équipe se
## tient sur la route ; sur un lieu désigné elle s'arrête au lieu (même si la région a une porte de retour
## automatique) ; sans désignation, la porte de retour automatique reprend la main, sinon le lieu de départ.
func test_l_arrivee_d_une_porte_designe_un_lieu_ou_une_route() -> void:
	_debut("L'arrivée d'une porte désigne un lieu ou une route de la région visée")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var region_b := zones[1]
	# Deux portes dans B : la première est la porte de retour automatique (le repli quand rien n'est désigné) ;
	# la seconde est celle que la porte de A désigne explicitement par `site_arrivee`.
	var retour := FicheSite.nouvelle_liaison()
	retour.id = "retour_auto"
	retour.nom = "Retour automatique"
	retour.region_cible = ID_A
	retour.site_arrivee = SITE_A
	var visee := FicheSite.nouvelle_liaison()
	visee.id = "porte_visee"
	visee.nom = "Porte visée"
	visee.region_cible = ID_A
	visee.site_arrivee = SITE_A
	var portes_b: Array[FicheSite] = [retour, visee]
	region_b.liaisons = portes_b
	_egal(ResourceSaver.save(region_b, DOSSIER_REGIONS + "/region_b.tres"), OK,
		"La région B d'essai s'écrit avec ses deux portes")
	var porte_a := region_a.liaisons[0]
	var jeu := _etat_jeu()
	_verifier(region_b.get_point("porte_visee") == visee,
		"get_point trouve une ROUTE de la carte par son identifiant, comme un lieu")

	# 1. `site_arrivee` cite une ROUTE de la région visée : on se tient sur elle.
	porte_a.site_arrivee = "porte_visee"
	var equipe := _equipe_sur(region_a, region_a.get_site(SITE_A))
	var compte_rendu: Dictionary = jeu.changer_de_region(porte_a)
	_verifier(not compte_rendu.is_empty(), "On franchit la porte vers la région B")
	_egal(jeu.region.id if jeu.region != null else "", ID_B, "…et l'on est bien dans la région B")
	_egal(equipe.porte_id, "porte_visee", "L'équipe se pose sur la ROUTE désignée par site_arrivee")
	_verifier(jeu.site_actuel == null, "…et non à un lieu")

	# 2. `site_arrivee` cite un LIEU de la région visée : on s'y arrête, même avec une porte de retour
	#    automatique dans la région.
	porte_a.site_arrivee = SITE_B
	equipe = _equipe_sur(region_a, region_a.get_site(SITE_A))
	compte_rendu = jeu.changer_de_region(porte_a)
	_verifier(not compte_rendu.is_empty(), "On franchit la porte vers la région B (arrivée à un lieu)")
	_egal(equipe.porte_id, "", "Arrivée à un LIEU : l'équipe ne se tient pas sur une route")
	_verifier(jeu.site_actuel != null and jeu.site_actuel.id == SITE_B,
		"…et elle s'arrête au lieu désigné par site_arrivee")

	# 3. `site_arrivee` vide : la porte de retour automatique reprend la main (la première déclarée).
	porte_a.site_arrivee = ""
	equipe = _equipe_sur(region_a, region_a.get_site(SITE_A))
	compte_rendu = jeu.changer_de_region(porte_a)
	_verifier(not compte_rendu.is_empty(), "On franchit la porte vers la région B (sans arrivée désignée)")
	_egal(equipe.porte_id, "retour_auto", "Sans arrivée désignée, on se pose sur la porte de retour automatique")
	_verifier(jeu.site_actuel == null, "…et non à un lieu")
	_fin("L'arrivée d'une porte désigne un lieu ou une route de la région visée")


## ==============================================================================
## 5. LA TRAVERSÉE D'UNE PORTE : SON TEMPS, ET CE QUI Y ARRIVE
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur (7 déc. 2026) : « on peut aussi ajouter un mini détail je pense dans l'array
## liaisons vers les autres régions c'est un temps de route en heures (qui ajoutera uniquement à la fatigue
## mais ça compte) ».
##
## ⚠️ LE TEMPS DE LA TRAVERSÉE EST LA DONNÉE DU TEST (c'est lui qui choisit), mais l'horloge doit avancer
## EXACTEMENT de ça : c'est ce que la règle promet, et c'est ce qu'on mesure, en minutes, au lieu de croire
## un texte.
func test_la_traversee_prend_son_temps_et_fatigue() -> void:
	_debut("Traverser une porte prend du temps, et fatigue")
	var zones := _fabriquer_les_zones()
	var jeu := _etat_jeu()
	var equipe := _equipe_sur(zones[0], zones[0].get_site(SITE_A))

	var porte: FicheSite = zones[0].liaisons[0]
	porte.heures = 6.0
	var minutes_avant: float = jeu.temps.get_minutes_totales()
	var fatigue_avant: float = equipe.membres[0].fatigue

	var compte_rendu: Dictionary = jeu.changer_de_region(porte)
	_verifier(not compte_rendu.is_empty(), "On est passé")
	_egal(
		jeu.temps.get_minutes_totales() - minutes_avant,
		porte.heures * 60.0,
		"L'horloge avance exactement du temps de la traversée"
	)
	# ⚠️ LA FATIGUE N'EXISTE PAS DANS TOUS LES SYSTÈMES DE RÈGLES (voir Fatigue.est_geree) : on ne l'exige
	# donc que là où elle a un sens. Et on ne recopie pas son rythme : c'est la règle du projet qui le donne.
	if Fatigue.est_geree():
		_verifier(equipe.membres[0].fatigue > fatigue_avant, "…et traverser fatigue l'équipe")
	_verifier(not (compte_rendu["logs"] as Array).is_empty(), "…et la traversée se lit dans le journal")
	_fin("Traverser une porte prend du temps, et fatigue")


## ⭐⭐⭐ Et ce qui arrive PENDANT la traversée : une porte porte ses propres événements
## (`FicheSite.evenements`), du MÊME type que ceux d'une route (`EvenementVoyage`).
##
## C'est la réponse à sa question — « potentiellement une ficheÉvénement, tu en penses quoi ? » — RÉUTILISER
## plutôt que recopier : `EvenementVoyage` sait déjà tout faire (or, objets, effets, états, combat).
##
## ⚠️ LE TEST MONTE SON PROPRE ÉVÉNEMENT, et ne va rien chercher dans le catalogue de l'auteur (dont les
## entrées changent entre deux essais) : c'est la règle de ce projet.
func test_la_traversee_a_ses_propres_evenements() -> void:
	_debut("Une porte peut porter ses propres événements")
	var zones := _fabriquer_les_zones()
	var jeu := _etat_jeu()
	_equipe_sur(zones[0], zones[0].get_site(SITE_A))

	var trouvaille := EvenementVoyage.new()
	trouvaille.nom = "Une bourse sur la passerelle"
	trouvaille.or_gain = "2d6"
	var porte: FicheSite = zones[0].liaisons[0]
	porte.evenements = [trouvaille] as Array[EvenementVoyage]

	var or_avant: int = jeu.gold
	var compte_rendu: Dictionary = jeu.changer_de_region(porte)
	_verifier(not compte_rendu.is_empty(), "On est passé")
	_verifier(
		jeu.gold > or_avant,
		"Ce que la porte porte arrive pendant la traversée (%d → %d po)" % [or_avant, jeu.gold]
	)
	_fin("Une porte peut porter ses propres événements")


## ==============================================================================
## 7. ON NE RENTRE CHEZ SOI QUE SUR LE LIEU DE DÉPART
## ==============================================================================

## ⭐⭐⭐ LE DÉFAUT PAYÉ LE 7 DÉC. 2026 : entrer dans le premier lieu d'une région NEUVE dissolvait l'équipe.
##
## `teleporter_equipe` dissout l'équipe qui rentre à la MAISON — et `get_ville_guilde()`, lui, RETOMBE sur le
## lieu de départ de la région quand la guilde n'est pas nommée. Entrer au « Haut-Col » (le seul lieu de la
## région du nord, qui n'a pas de ville de guilde) était donc pris pour « je rentre chez moi » : l'équipe
## était dissoute, mise à l'auberge, `equipe_active` libéré — et le joueur n'avait plus personne à jouer, ni
## aucun moyen de récupérer son groupe (l'auteur : « j'ai perdu mon équipe et je ne pouvais plus rien faire à
## part quitter »).
##
## ⭐ LA RÈGLE, DITE PAR L'AUTEUR : « l'équipe active ne devrait être dissoute que quand on entre sur le site
## marqué comme "site de départ" ». C'est ce que la question `GameState.est_la_ville_guilde` pose — STRICTEMENT,
## sans repli : un lieu qui ne déclare pas `site_de_depart` n'est jamais la maison.
##
## ⚠️⚠️ LE TEST FABRIQUE SES RÉGIONS ET SES LIEUX : c'est la RÈGLE qu'il éprouve, pas le catalogue de
## l'auteur (dont les entrées changent entre deux essais).
func test_on_ne_rentre_chez_soi_que_sur_le_lieu_de_depart() -> void:
	_debut("On ne rentre chez soi que sur le lieu de départ")
	var jeu := _etat_jeu()
	var region_a := _fabriquer_les_zones()[0]
	# ⭐ LA MAISON EST NOMMÉE, et son lieu est marqué « site de départ » : c'est la ville de la guilde.
	var maison := region_a.get_site(SITE_A)
	jeu.definir_ville_guilde(maison)
	_verifier(jeu.est_la_ville_guilde(maison), "La ville de la guilde est bien la maison")

	# Un lieu d'AILLEURS : ni la maison, ni marqué « départ » — c'est le Haut-Col de l'histoire.
	var ailleurs := _un_lieu("un_village_du_nord", "Un village du nord", Vector2i(3, 3))
	_verifier(not jeu.est_la_ville_guilde(ailleurs), "Un lieu ordinaire n'est PAS la maison")

	var equipe := _equipe_sur(region_a, maison)
	# ⚠️⚠️ ON LA MET VRAIMENT SUR LE TERRAIN : sans cela son statut vaut déjà AUBERGE, et le test ne dirait
	# rien — il passerait même si l'entrée la renvoyait à l'auberge. C'est l'état que l'on veut éprouver.
	equipe.statut = PartyData.Status.EXPLORATION
	jeu.teleporter_equipe(equipe, ailleurs)
	_verifier(jeu.equipe_active == equipe, "Entrer ailleurs NE dissout PAS l'équipe active")
	_egal(equipe.statut, PartyData.Status.EXPLORATION, "…et elle reste l'équipe que l'on joue, sur le terrain")

	# Et rentrer chez soi, si : c'est la règle, et elle n'a pas bougé.
	jeu.equipe_active = equipe
	jeu.teleporter_equipe(equipe, maison)
	_verifier(jeu.equipe_active == null, "Rentrer CHEZ SOI dissout l'équipe")
	_egal(equipe.statut, PartyData.Status.AUBERGE, "…et elle retourne à l'auberge")
	_fin("On ne rentre chez soi que sur le lieu de départ")


## ==============================================================================
## 8. ON NE COURT-CIRCUITE PAS LE CHEMIN D'UNE PORTE
## ==============================================================================

## ⭐⭐⭐ LE RACCOURCI DE LA PORTE — défaut trouvé par l'auteur en jouant : « j'ai réussi à créer un bug
## intéressant en commençant une étape de voyage vers porte du nord puis en cliquant sur Cendregarde et de
## nouveau vers la porte du nord j'ai court-circuité tout le chemin et me suis retrouvé directement sur la
## porte du nord ».
##
## ⚠️⚠️ LA CAUSE SE LIT DANS LES NOMBRES : la marche vers une porte part de L'ANCRE de l'équipe — qui est LA
## PORTE ELLE-MÊME quand elle se tient dessus. La distance valait donc ZÉRO, la route s'achevait dans la
## foulée, et l'équipe se retrouvait « arrivée » sans avoir fait un pas.
##
## ⭐ Le geste juste, quand on est déjà sur la porte, n'est pas de marcher : c'est de FRANCHIR — et cela se
## demande (voir _demander_le_passage). C'est le second défaut de cette famille dans la même journée : une
## seconde source de vérité pour le même trajet.
func test_on_ne_court_circuite_pas_le_chemin_d_une_porte() -> void:
	_debut("On ne court-circuite pas le chemin d'une porte")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var porte := region_a.liaisons[0]
	var equipe := _equipe_sur(region_a, region_a.get_site(SITE_A))

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var marqueurs: Control = carte.get("marqueurs")

	# 1. On marche jusqu'à la porte — par étapes, comme le joueur.
	carte.call("commencer_le_voyage_vers_la_porte", porte)
	var tours := _faire_marcher_jusqu_au_bout(carte, equipe)
	_verifier(not equipe.est_en_chemin(), "On arrive au bout du chemin (%d étape·s)" % tours)
	_egal(equipe.porte_id, PORTE_AB, "L'équipe se tient sur la porte")
	(carte.get("dialogue_passage") as ConfirmationDialog).hide() # « Rester ici »

	# 2. LE GESTE DE L'AUTEUR : on clique la porte sur laquelle on se tient, et l'on appuie sur « Voyager ».
	# ⚠️⚠️ LA MARCHE NE DOIT PAS DÉMARRER, ET LE JOURNAL EST LE TÉMOIN QUI LE DIT VRAIMENT : avec le défaut,
	# la marche de zéro pas DÉMARRAIT puis s'achevait dans la même foulée, si bien que `est_en_chemin()` était
	# faux des deux côtés (tout le monde croit être arrivé). Ce qui trahit le raccourci, c'est ce qu'un joueur
	# lit — et c'est exactement ce que l'auteur a vécu : il était ailleurs, et s'est retrouvé sur la porte.
	var journal_avant: Array = (carte.get("journal_voyage") as Array).duplicate()
	var bouton_porte := _bouton_nomme(marqueurs, "Liaison_%s" % ID_B)
	_verifier(bouton_porte != null, "La porte est cliquable")
	if bouton_porte != null:
		bouton_porte.pressed.emit()
		carte.call("_on_bouton_voyager_presse")
		_verifier(
			(carte.get("dialogue_passage") as ConfirmationDialog).visible,
			"Cliquer la porte où l'on se tient puis « Voyager » propose le PASSAGE"
		)
		(carte.get("dialogue_passage") as ConfirmationDialog).hide() # « Rester ici »

	# 2 bis. ET PAR LE CHEMIN DIRECT (c'est le geste de l'écran, sans le bouton) : la marche vers la porte où
	# l'on se tient déjà ne doit pas commencer non plus — une route de ZÉRO PIXEL n'est pas une route (voir
	# Voyage.commencer_vers_porte). C'est l'invariant, et il vaut pour toutes les façons d'y arriver.
	carte.call("commencer_le_voyage_vers_la_porte", porte)
	_verifier(not equipe.est_en_chemin(), "On ne se met PAS en route vers l'endroit où l'on est déjà")
	_egal(
		(carte.get("journal_voyage") as Array), journal_avant,
		"…et la route n'a rien raconté : ni arrivée, ni marche « sur place »"
	)
	_egal(equipe.porte_id, PORTE_AB, "Et l'on est toujours sur la porte, pas ailleurs")

	# 3. Et « Voyager » sans avoir rien choisi fait la même chose : sur une porte, ce bouton PROPOSE le passage
	# (sans cette branche, il ne faisait rien du tout — ni lieu ni porte sélectionnés).
	(carte.get("dialogue_passage") as ConfirmationDialog).hide()
	carte.call("_on_marqueur_presse", null)
	carte.call("_on_bouton_voyager_presse")
	_verifier(
		(carte.get("dialogue_passage") as ConfirmationDialog).visible,
		"Sur une porte, « Voyager » sans sélection propose aussi le passage"
	)

	remove_child(carte)
	carte.free()
	_fin("On ne court-circuite pas le chemin d'une porte")


## ==============================================================================
## 9. CHANGER DE DESTINATION PENDANT UNE MARCHE VERS UNE PORTE
## ==============================================================================

## ⭐⭐⭐ LA RECETTE DE L'AUTEUR, mot pour mot (7 déc. 2026) : « tu cliques sur route du nord -> voyager (arrive à
## la première étape) -> clique sur Cendregarde -> changer de destination vers cendregarde (l'équipe revient sur
## ses pas mais le bouton entrer est grisé, il n'y a que le bouton continuer) -> clic sur continue -> se
## retrouve instantanément à la route du nord ».
##
## ⚠️⚠️ LES DEUX CAUSES SONT DANS LE MOTEUR, PAS DANS L'ÉCRAN :
##   1. `Voyage.viser_un_lieu` calculait la position avec la règle des trajets vers un LIEU — or pendant une
##      marche vers une porte, `voyage_arrivee` est VIDE : elle rendait donc le lieu de départ, et la nouvelle
##      route naissait de longueur nulle ;
##   2. il ne touchait pas à `voyage_porte_id`, si bien que l'ARRIVÉE croyait encore marcher vers une porte
##      (voir worldmap._arriver_a_la_porte, qui lit l'ÉQUIPE et non l'écran) : la première étape écourtée
##      posait l'équipe SUR la porte.
##
## ⭐ LE TÉMOIN EST OÙ L'ON SE RÉVEILLE : avec le défaut, l'équipe finissait avec `porte_id` sur la porte et
## `site_actuel` vidé — « directement sur la porte du nord » ; avec la correction, elle marche vraiment
## jusqu'au lieu visé.
func test_changer_de_destination_pendant_une_marche_vers_une_porte() -> void:
	_debut("Changer de destination pendant une marche vers une porte")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var porte := region_a.liaisons[0]
	var lieu := region_a.get_site(SITE_A)
	var equipe := _equipe_sur(region_a, lieu)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# 1. « VOYAGER » VERS LA PORTE : la marche commence, et sa première étape passe.
	carte.call("commencer_le_voyage_vers_la_porte", porte)
	_egal(equipe.voyage_porte_id, PORTE_AB, "La marche vers la porte a commencé")
	# ⚠️ VÉRIFIER LA PRÉMISSE : la recette suppose une route de PLUSIEURS étapes. Si la porte était à portée
	# d'une seule, l'équipe serait déjà dessus et le geste n'aurait plus le même sens — le test le DIT au lieu
	# de mesurer autre chose.
	_verifier(equipe.est_en_chemin(), "La porte est à plus d'une étape (sinon la recette ne s'applique pas)")
	if not equipe.est_en_chemin():
		remove_child(carte)
		carte.free()
		_fin("Changer de destination pendant une marche vers une porte")
		return

	# Le déplacement est fluide : la marche ne consomme plus d'étape au départ, c'est l'horloge réelle de
	# l'écran qui la fait avancer (voir worldmap.avancer_le_deplacement). On avance donc UNE HEURE de jeu.
	carte.call("avancer_le_deplacement", GameConstants.SECONDES_PAR_HEURE_DE_MARCHE)
	var faite := equipe.voyage_distance_parcourue
	var ici := carte.call("_position_de_l_equipe") as Vector2
	_verifier(faite > 0.0, "Un premier temps de marche a été fait (%.1f h)" % faite)

	# 2. ON CLIQUE LE LIEU VISÉ — c'est LE geste de l'auteur : « on clique sur le bouton d'un lieu ->
	# destination enregistrée devient CE lieu (on ne voyage pas encore) ». Le bouton « changer de destination »
	# n'existe plus (voir worldmap._reviser_la_route_si_l_on_marche) : le CLIC fait le changement.
	carte.call("_on_marqueur_presse", lieu)
	_egal(equipe.voyage_porte_id, "", "La porte visée est OUBLIÉE : le but a changé")
	_verifier(carte.get("_voyage_porte") == null, "…et l'écran ne croit plus marcher vers une porte")
	_egal(
		(carte.get("_voyage_destination") as FicheSite).id, SITE_A,
		"…la nouvelle destination est bien le lieu choisi"
	)
	# ⭐⭐ LE CŒUR : la nouvelle route repart de LÀ OÙ L'ON EST, donc elle fait exactement ce qu'on a déjà
	# marché — c'est rebrousser chemin. Sans la correction de la position, elle faisait ZÉRO pixel et
	# l'étape suivante « arrivait » aussitôt.
	# La route repart de la CASE où l'équipe se tient : son coût est celui du chemin depuis cette case jusqu'au
	# lieu visé (aucune valeur recopiée : on le demande au moteur).
	var depuis_la_case := Voyage.get_case_du_trajet(equipe, region_a, lieu.case_carte)
	var attendu := Voyage.duree_heures(region_a, depuis_la_case, lieu.case_carte)
	_verifier(
		absf(equipe.voyage_distance_totale - attendu) < 0.01,
		"La route repart de la case de l'équipe : %.2f h restantes (attendu %.2f h) pour %.2f h faites" % [
			equipe.voyage_distance_totale, attendu, faite
		]
	)
	_verifier(
		(carte.call("_position_de_l_equipe") as Vector2).distance_to(ici) < 1.0,
		"…et le PION ne saute pas : il est resté là où l'étape l'avait laissé"
	)

	# 3. « CONTINUER » JUSQU'AU BOUT : on doit arriver AU LIEU, jamais sur la porte.
	var tours := _faire_marcher_jusqu_au_bout(carte, equipe)
	_verifier(not equipe.est_en_chemin(), "On finit par arriver (%d étape·s)" % tours)
	_egal(equipe.porte_id, "", "⚠️ On n'est PAS sur la porte : c'est tout le défaut de l'auteur")
	# ⚠️ ON LIT LE LIEU SANS SUPPOSER QU'IL EXISTE : avec le défaut, l'équipe « arrive » SUR la porte et
	# `site_actuel` est vidé (on n'est nulle part) — le test doit le DIRE, pas tomber sur un nul.
	var arrivee := _etat_jeu().get("site_actuel") as FicheSite
	_verifier(arrivee != null, "On arrive à un LIEU (sur une porte, on ne serait nulle part)")
	if arrivee != null:
		_egal(arrivee.id, SITE_A, "…et c'est bien le lieu visé")

	remove_child(carte)
	carte.free()
	_fin("Changer de destination pendant une marche vers une porte")


## ==============================================================================
## 10. ON PEUT VISER UNE PORTE EN COURS DE ROUTE
## ==============================================================================

## ⭐⭐⭐ « JE NE PEUX PAS CHANGER DE DESTINATION VERS LA ROUTE DU NORD » — l'auteur, 7 déc. 2026, juste après
## avoir vu le raccourci réparé. C'était exact : le bouton « changer de destination » ne travaillait que sur un
## LIEU choisi (`site_selectionne`), jamais sur une porte. Depuis, le CLIC fait le changement (voir
## worldmap._reviser_la_route_si_l_on_marche) et une porte est une destination comme une autre.
##
## ⚠️⚠️ CE QUI PART SUR L'ÉQUIPE N'EST PAS LA MÊME CHOSE : vers un lieu, c'est son IDENTIFIANT
## (`voyage_arrivee`) ; vers une porte, le sien (`voyage_porte_id`) — et l'autre se VIDE, sinon l'arrivée ne
## saurait plus où elle va (c'est le raccourci, mot pour mot).
func test_on_peut_viser_une_porte_en_cours_de_route() -> void:
	_debut("On peut viser une PORTE en cours de route")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var porte := region_a.liaisons[0]
	var lieu := region_a.get_site(SITE_A)
	var equipe := _equipe_sur(region_a, lieu)

	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)

	# Un trajet qui mène à un LIEU, monté par le moteur, et une étape de faite : c'est « je marche vers le
	# village, puis je me ravise ». (L'écran n'a pas à le savoir : le geste éprouvé ici est celui du CLIC.)
	Voyage.commencer_depuis_un_point(equipe, region_a, porte.case_carte, lieu)
	Voyage.avancer(equipe, region_a.get_heures_par_creneau(false), region_a)
	_egal(equipe.voyage_arrivee, SITE_A, "On marche vers un LIEU (prémisse)")
	_verifier(equipe.est_en_chemin(), "…et le trajet est en cours (prémisse)")
	_verifier(
		equipe.voyage_distance_parcourue > 0.0,
		"…avec au moins une étape faite, donc PAS sur la porte (prémisse)"
	)

	# LE GESTE : on clique la PORTE.
	carte.call("_on_porte_pressee", porte)
	_egal(equipe.voyage_porte_id, PORTE_AB, "Cliquer la porte la vise, elle")
	_egal(equipe.voyage_arrivee, "", "…et le LIEU visé s'efface : les deux ne vont jamais ensemble")
	_verifier(carte.get("_voyage_porte") == porte, "L'écran a suivi : la route en cours mène à la porte")
	_verifier(carte.get("_voyage_destination") == null, "…et plus à un lieu")

	# Et l'on y arrive vraiment, par le même chemin qu'un trajet né d'un clic sur la porte.
	var tours := _faire_marcher_jusqu_au_bout(carte, equipe)
	_verifier(not equipe.est_en_chemin(), "On finit par arriver à la porte (%d étape·s)" % tours)
	_egal(equipe.porte_id, PORTE_AB, "…où l'on se tient, prêt à la franchir")

	remove_child(carte)
	carte.free()
	_fin("On peut viser une PORTE en cours de route")


## ==============================================================================
## 11. UNE ÉQUIPE ARRÊTÉE SUR UNE PORTE SE REPREND SUR LA CARTE
## ==============================================================================

## ⭐⭐⭐ L'auteur, 7 déc. 2026 : « 1 équipe en exploration -> je clique le bouton, il se grise et l'équipe
## disparaît ». Une équipe qui vient de FRANCHIR une porte ne marche plus (`est_en_chemin` est donc FAUX) mais
## elle n'est à AUCUN lieu : elle se tient sur la porte, et son `site_id` garde encore le lieu d'où elle vient
## — souvent une ville, parfois d'une AUTRE région.
##
## ⚠️⚠️ LA QUESTION POSÉE ÉTAIT LA MAUVAISE : `scene_pour_equipe` ne demandait que « est-elle en chemin ? » ;
## une équipe posée sur une porte tombait donc dans la question suivante — « où est-elle ? » — dont la réponse
## était la ville qu'elle avait quittée. On la reprenait DANS LE HUB, à des lieues d'elle, et le joueur n'avait
## plus aucun moyen de la retrouver : elle n'est plus « en exploration » (elle est ACTIVE), donc plus dans la
## liste des équipes sur le terrain — « l'équipe disparaît ».
##
## ⭐ LA RÈGLE EST MAINTENANT DITE UNE FOIS (PartyData.est_sur_la_route, GameState.get_lieu_de_jeu) et lue par
## le hub comme par la carte.
func test_une_equipe_sur_une_porte_se_reprend_sur_la_carte() -> void:
	_debut("Une équipe arrêtée sur une porte se reprend sur la carte, et non en ville")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var equipe := _equipe_sur(region_a, region_a.get_site(SITE_A))
	var jeu := _etat_jeu()

	# On la met vraiment sur le terrain, puis sur la porte — c'est l'état où le passage l'a laissée.
	equipe.statut = PartyData.Status.EXPLORATION
	equipe.porte_id = PORTE_AB
	Voyage.terminer(equipe)
	jeu.site_actuel = null
	# ⚠️ VÉRIFIER LA PRÉMISSE : son lieu reste celui d'avant, et c'est une VILLE — c'est exactement ce qui
	# trompait tout le monde.
	_egal(equipe.site_id, SITE_A, "L'équipe garde le lieu d'où elle vient (prémisse)")
	_verifier(not equipe.est_en_chemin(), "…elle ne marche plus : elle est ARRÊTÉE sur la porte (prémisse)")
	_verifier(equipe.est_sur_la_route(), "…mais elle est SUR LA ROUTE : c'est la question qui manquait")

	_egal(
		jeu.scene_pour_equipe(equipe), GameConstants.WORLDMAP,
		"On la reprend SUR LA CARTE, là où elle se tient"
	)
	_verifier(
		jeu.get_lieu_de_jeu(equipe) == null,
		"…et elle n'est à AUCUN lieu : aucun service ne doit s'ouvrir autour d'elle"
	)

	# Et l'autre bout, pour que la règle ne soit pas une simple interdiction : une équipe EN VILLE se reprend
	# bien en ville, avec son lieu.
	var citadine := _equipe_sur(region_a, region_a.get_site(SITE_A))
	_egal(jeu.scene_pour_equipe(citadine), GameConstants.TOWN_HUB, "Une équipe en ville garde sa ville")
	var son_lieu := jeu.get_lieu_de_jeu(citadine) as FicheSite
	_verifier(son_lieu != null, "…et son lieu se lit")
	if son_lieu != null:
		_egal(son_lieu.id, SITE_A, "…c'est bien le sien")
	_fin("Une équipe arrêtée sur une porte se reprend sur la carte, et non en ville")


## ==============================================================================
## 5. UNE ROUTE SE DÉFINIT COMME UN LIEU — MÊME POINT DE CARTE, MÊME ICÔNE
## ==============================================================================

## ⭐ HARMONISATION (demande de l'auteur) : une route de voyage entre deux régions n'est plus une classe à part
## sur la carte — c'est un `FicheSite` de type LIAISON, comme un lieu est un `FicheSite` de type TOWN / DONJON
## / SITE (même `id`, `nom`, `description`, `icone`, `case_carte`). La carte la pose avec le MÊME marqueur
## qu'un lieu : son icône, son nom au survol, jamais un gros bouton texte.
func test_une_route_se_definit_comme_un_lieu_et_porte_son_icone() -> void:
	_debut("Une route se définit comme un lieu et se pose avec son icône")
	var zones := _fabriquer_les_zones()
	var region_a := zones[0]
	var site_a := region_a.get_site(SITE_A)
	var porte := DefinitionsRegions.get_liaison(region_a, PORTE_AB)
	_verifier(site_a is FicheSite and porte is FicheSite,
		"Un lieu et une route sont tous deux des FicheSite (une seule classe de définition)")
	if porte == null or site_a == null:
		_fin("Une route se définit comme un lieu et se pose avec son icône")
		return
	_egal(porte.type, GameConstants.TYPE_SITE.LIAISON, "La route se reconnaît à son type LIAISON")
	_verifier(porte.est_une_liaison(), "…est_une_liaison() le dit")
	_verifier(not site_a.est_une_liaison(), "…et un lieu ne l'est pas")
	_egal(porte.get_case_carte(), Vector2i(10, 1), "La route donne sa case par get_case_carte()")
	_egal(porte.get_titre(), "Le grand passage", "…et son titre par get_titre(), comme un lieu")
	_egal(porte.get_icone_carte(), porte.icone, "…et son icône par get_icone_carte()")

	# L'icône vient du dossier des icônes de carte, la même réserve que celle des lieux.
	var icone: Texture2D = load("%sroute.png" % GameConstants.DOSSIER_ICONES_CARTE)
	_verifier(icone != null, "L'icône de route du projet existe dans le dossier des icônes de carte")
	porte.icone = icone

	_equipe_sur(region_a, site_a)
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var marqueurs: Control = carte.get("marqueurs")
	var marqueur_porte := _bouton_nomme(marqueurs, "Liaison_%s" % ID_B)
	_verifier(marqueur_porte != null, "La route a son marqueur sur la carte")
	if marqueur_porte != null:
		_verifier(marqueur_porte.text.is_empty(),
			"Le marqueur d'une route n'est plus un gros bouton texte (il dit : « %s »)" % marqueur_porte.text)
		var image: TextureRect = marqueur_porte.find_child("Image", true, false) as TextureRect
		_verifier(image != null and image.texture == icone,
			"…il porte l'icône déclarée par la fiche de la route, comme un lieu")
		_egal(marqueur_porte.get_meta("case_carte"), porte.case_carte,
			"…et sa case voyage avec lui pour se poser sur le bon hexagone")

	# Sans icône déclarée, une route devient une ZONE CLIQUABLE invisible — comme un lieu sans icône —, pas un
	# bouton texte : la règle « aucun repli par type » vaut pour les deux sortes de point de carte.
	porte.icone = null
	carte.call("_creer_marqueurs")
	marqueurs = carte.get("marqueurs")
	marqueur_porte = _bouton_nomme(marqueurs, "Liaison_%s" % ID_B)
	_verifier(marqueur_porte != null, "La route sans icône garde son marqueur cliquable")
	if marqueur_porte != null:
		_verifier(marqueur_porte.text.is_empty(), "…sans texte : le nom se lit au survol")
		_verifier(marqueur_porte.find_child("Image", true, false) == null, "…et sans icône inventée")

	carte.queue_free()
	_fin("Une route se définit comme un lieu et se pose avec son icône")


## ==============================================================================
## OUTILS D'INSPECTION DES MARQUEURS
## ==============================================================================

func _boutons(marqueurs: Control, prefixe: String) -> int:
	var nombre := 0
	for enfant in marqueurs.get_children():
		if enfant is Button and enfant.name.begins_with(prefixe):
			nombre += 1
	return nombre


func _bouton_nomme(marqueurs: Control, nom: String) -> Button:
	for enfant in marqueurs.get_children():
		if enfant is Button and enfant.name == nom:
			return enfant
	return null
