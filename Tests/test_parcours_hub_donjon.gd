extends Node

## ⭐⭐ LE PARCOURS COMPLET : LE HUB → LA CARTE → LE DONJON → LE HUB → LA CARTE → LA VILLE.
##
## C'est le trajet que l'auteur n'arrivait pas à faire : « on doit pouvoir effectuer un aller, entrer
## dans le donjon et un retour vers la ville ». Les morceaux sont gardés ailleurs (`test_voyage` pour
## la carte et les voyages, `test_equipes_et_lieux` pour les équipes) ; ce que ce fichier suit, c'est
## la CHAÎNE — ce que chaque écran laisse au suivant, parce que c'est là que ça décroche.
##
## ⚠️ AUCUNE SCÈNE N'EST CHANGÉE : les écrans séparent l'ÉTAT de la NAVIGATION — c'est la convention du
## projet, et elle est faite pour ça. On appelle donc l'état (`preparer_le_depart`,
## `entrer_dans_le_lieu`, `sortir_du_donjon`) et on lit ce qu'il laisse derrière lui. Le donjon, lui,
## est vraiment instancié : c'est le seul moyen de vérifier qu'il ouvre l'étage que son site déclare.
##
## ⚠️ GameState bien ISOLÉ : le hub sauvegarde en s'ouvrant, un test ne doit pas écraser une partie.
## Les sauvegardes de test vont donc dans user://sauvegardes_test (la convention des tests du projet).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️⚠️ MÊME RÈGLE POUR LES DOSSIERS DE DÉFINITIONS (24 déc. 2026) : d'autres suites pointent les dossiers
	# du projet sur un dossier à elles (voir test_animations_du_combat) et, interrompues par une assertion, ne
	# les rendent JAMAIS. Mesuré : plus aucune région (`get_region_par_defaut()` rend null) et le catalogue
	# retombe sur les 16 classes du moteur au lieu des 5 du jeu, races comprises. On repart donc du socle du
	# ⚠️ LE SOCLE DU PROJET EN UN APPEL (voir Tests/socle_du_projet.gd) : la configuration que le jeu charge
	# lui-même (`GameState.CONFIGURATION_DEFAUT`), ses dossiers de classes et de races, la région du CATALOGUE.
	SocleDuProjet.rendre()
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
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## ==============================================================================
## LA MISE EN PLACE
## ==============================================================================

## Un GameState neutre, sauvegardé à part, posé en ville — et une région SANS événement de route : ce
## test suit un parcours, pas les hasards du chemin (et une embuscade changerait la scène sous ses
## pieds, ce qui n'est pas ce qu'on mesure).
func _isoler() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test parcours"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut().duplicate()
	GameState.region.chance_evenement_par_heure = 0


## Une équipe de deux guerriers, montée ici : les tests n'écrivent JAMAIS dans les fiches du projet.
func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Éclaireurs")
	for chemin in [
		"res://Resources/Characters/Roster_d20/fighter1.tres",
		"res://Resources/Characters/Roster_d20/fighter2.tres"
	]:
		var fiche: FicheEntite = (load(chemin) as FicheEntite).duplicate()
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	return equipe


func _un_hub() -> Control:
	var hub: Control = (load(GameConstants.TOWN_HUB) as PackedScene).instantiate()
	add_child(hub)
	return hub


func _une_carte() -> Control:
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	return carte


## Le donjon, vraiment instancié : son `_ready` charge l'étage de son site.
func _un_donjon() -> Node:
	var donjon: Node = (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	return donjon


func _bouton(ecran: Control, nom: String) -> Button:
	return ecran.find_child(nom, true, false) as Button


func _lacher(ecran: Node) -> void:
	remove_child(ecran)
	ecran.free()


## ==============================================================================
## 1. LA PORTE DE L'EXPLORATION
## ==============================================================================

## ⭐⭐ Une seule porte, et elle dit pourquoi elle est fermée. Le second bouton — « Carte du monde » —
## faisait exactement la même chose et partait sans rien vérifier : l'auteur l'a fait retirer, et ce
## test garde sa disparition (le remettre par distraction rendrait de nouveau la carte accessible sans
## équipe, avec un voyage qui ne déplace personne).
func test_la_porte_de_l_exploration() -> void:
	_debut("La porte de l'exploration est unique, et elle dit pourquoi elle est fermée")

	_isoler()
	GameState.equipe_active = null
	var hub := _un_hub()
	var bouton_depart := _bouton(hub, "BtnExploreStart")
	_verifier(bouton_depart != null, "Le hub a son bouton « Commencer l'exploration »")
	_verifier(
		_bouton(hub, "CarteDuMonde") == null,
		"…et plus de bouton « Carte du monde » : c'était la même porte"
	)
	if bouton_depart != null:
		_verifier(bouton_depart.disabled, "Sans équipe active, la porte est fermée")
		# ⭐ Un bouton grisé ne dit pas POURQUOI : le survol donne la marche à suivre, comme pour un
		# service absent du lieu. C'est ce qui manquait à l'auteur devant sa propre capture.
		_verifier(
			bouton_depart.tooltip_text.contains("Gestion de l'équipe"),
			"Le survol dit quoi faire : « %s »" % bouton_depart.tooltip_text
		)
	_egal(hub.call("preparer_le_depart"), "", "Et le départ lui-même ne mène nulle part, sans équipe")
	_lacher(hub)

	# Avec une équipe, la porte s'ouvre — et mène à la carte du région par défaut.
	var equipe := _une_equipe()
	hub = _un_hub()
	bouton_depart = _bouton(hub, "BtnExploreStart")
	if bouton_depart != null:
		_verifier(not bouton_depart.disabled, "Avec une équipe, on peut partir")
		_egal(bouton_depart.tooltip_text, "", "…et le bouton n'a plus rien à expliquer")
	_egal(
		hub.call("preparer_le_depart"),
		GameConstants.WORLDMAP,
		"Le départ mène à la carte du monde (GameConstants.LIEU_DE_DEPART)"
	)
	_egal(
		GameState.get_site_equipe(equipe).id,
		GameState.site_actuel.id,
		"…en notant d'où part l'équipe"
	)

	# ⭐⭐ ET L'ON PEUT PARTIR AILLEURS QU'À LA CARTE : avec l'IDENTIFIANT D'UN LIEU
	# (GameConstants.LIEU_DE_DEPART), l'équipe y est téléportée d'un coup — c'est l'outil de debug qui
	# permet d'éprouver une zone sans y marcher. Le paramètre existe pour pouvoir le vérifier : le
	# réglage, lui, est une constante que seul le code change.
	_egal(
		hub.call("preparer_le_depart", "cryptes_cendregarde"),
		GameConstants.DUNGEON_SCENE,
		"Un lieu déclaré comme départ ouvre l'écran de ce lieu"
	)
	_egal(
		GameState.get_site_equipe(equipe).id,
		"cryptes_cendregarde",
		"…et l'équipe y est vraiment"
	)
	_verifier(equipe.dans_donjon, "…marquée « dedans », comme si elle y était entrée à pied")
	_verifier(
		not GameState.equipe_active_est_en_ville(),
		"…donc sans les services de la ville : le debug passe par le même chemin que le jeu"
	)
	_lacher(hub)

	_fin("Une seule porte, et elle parle")


## ==============================================================================
## 2. LE PARCOURS : ALLER, ENTRER, SORTIR, RENTRER
## ==============================================================================

func test_le_parcours_aller_donjon_et_retour() -> void:
	_debut("Aller au donjon, y entrer, en sortir, et rentrer en ville")

	_isoler()
	var equipe := _une_equipe()

	# --- 1. LE HUB : on part. ---
	var hub := _un_hub()
	_egal(hub.call("preparer_le_depart"), GameConstants.WORLDMAP, "Le hub laisse partir l'équipe")
	_egal(GameState.get_site_equipe(equipe).id, "cendregarde", "Elle part de Cendregarde")
	_verifier(GameState.equipe_active_est_en_ville(), "En ville, l'équipe a droit aux services")
	_lacher(hub)

	# --- 2. LA CARTE : on voyage vers le donjon, puis on y entre. ---
	var carte := _une_carte()
	_verifier(carte.call("lieu_entrable") != null, "Devant la ville, la porte d'entrée existe déjà")
	# ⚠️ On ne l'emprunte pas TOUT DE SUITE : entrer dans Cendregarde, qui est la ville de la guilde,
	# c'est RENTRER CHEZ SOI — l'expédition s'arrête là (voir la fin du test). On vérifie seulement que
	# la ville est un lieu entrable comme un autre, ce que le bouton annonce déjà.
	_verifier(carte.call("peut_entrer_dans_le_lieu"), "…et elle propose d'y entrer")
	var donjon_site := DefinitionsSites.get_site("cryptes_cendregarde")
	var compte_rendu: Dictionary = carte.call("voyager_vers", donjon_site)
	_egal(GameState.site_actuel.id, "cryptes_cendregarde", "Le voyage amène au donjon")
	_egal(GameState.get_site_equipe(equipe).id, "cryptes_cendregarde", "…et l'équipe suit")
	_verifier(compte_rendu.get("logs", []).size() >= 2, "Le journal raconte le voyage")
	_verifier(carte.call("peut_entrer_dans_le_donjon"), "Devant un donjon, on peut descendre")
	_egal(
		carte.call("entrer_dans_le_lieu"),
		GameConstants.DUNGEON_SCENE,
		"Entrer dans le lieu ouvre le donjon"
	)
	_verifier(equipe.dans_donjon, "…et l'équipe est marquée « dedans » : elle reprendra ici")
	# ⭐⭐ LA GARDE DE LA VILLE : sur le terrain, plus d'auberge, de temple ni de coffre — et c'est
	# l'ÉQUIPE qu'on interroge, pas l'écran (le hub, lui, EST une ville).
	_verifier(not GameState.equipe_active_est_en_ville(), "Dehors, l'équipe n'a plus les services de la ville")
	_lacher(carte)

	# --- 3. LE DONJON : il ouvre l'étage que son SITE déclare, et pas un message d'excuse. ---
	var donjon := _un_donjon()
	var etage: DonjonEtage = donjon.get("etage_actuel")
	_verifier(etage != null, "Le donjon charge un étage (sinon il n'y a rien à explorer)")
	if etage != null:
		var etages_du_site := donjon_site.get_etages()
		_verifier(etages_du_site.size() > 0, "Le site déclare ses étages")
		if etages_du_site.size() > 0:
			_egal(etage.id_etage, etages_du_site[0].id_etage, "…et c'est le premier qu'il déclare")

	# --- 4. LA SORTIE : l'équipe reste DEVANT le donjon, et le hub reprend la main. ---
	donjon.call("sortir_du_donjon")
	_verifier(not equipe.dans_donjon, "En sortant, l'équipe n'est plus « dedans »")
	_egal(
		GameState.get_site_equipe(equipe).id,
		"cryptes_cendregarde",
		"Elle campe devant le donjon, où on pourra la reprendre"
	)
	_egal(
		equipe.statut,
		PartyData.Status.EXPLORATION,
		"…en exploration : c'est ce que le hub appelle « sur le terrain »"
	)
	_verifier(GameState.equipe_active == null, "Et le slot actif est libéré, pour jouer une autre équipe")
	_lacher(donjon)

	# --- 5. LE HUB, DE NOUVEAU : il propose de la reprendre, et sait où la retrouver. ---
	hub = _un_hub()
	var bouton_reprise := _bouton(hub, "BtnExploreResume")
	_verifier(bouton_reprise != null, "Le hub a son bouton de reprise")
	if bouton_reprise != null:
		_verifier(not bouton_reprise.disabled, "Il propose l'équipe restée sur le terrain")
		_verifier(
			bouton_reprise.text.contains("(1)"),
			"…en disant combien : « %s »" % bouton_reprise.text
		)
	# ⭐⭐ LA PORTE NE SE FERME PLUS, C'EST LA LISTE QUI FILTRE (demande de l'auteur : « il ne faut pas
	# verrouiller le centre d'entraînement ») : le hub n'a personne à héberger, mais on peut toujours y
	# entrer — c'est ainsi qu'on engage une recrue après un massacre.
	var auberge := _bouton(hub, "Auberge")
	_verifier(auberge != null and not auberge.disabled, "L'auberge reste ouverte même quand l'équipe campe dehors")
	_verifier(
		not GameState.get_equipes_a_l_auberge().has(equipe),
		"…mais l'équipe garée n'est pas dans la liste des hébergeables"
	)
	_verifier(
		not GameState.personnage_est_a_l_auberge(equipe.membres[0]),
		"…ni ses membres dans celle du temple"
	)
	_verifier(GameState.reprendre_equipe(equipe), "On la reprend")
	_egal(GameState.equipe_active, equipe, "…elle redevient l'équipe que l'on joue")
	_egal(
		hub.call("scene_pour_equipe", equipe),
		GameConstants.DUNGEON_SCENE,
		"…et on repart dans le DONJON, là où elle est"
	)
	_lacher(hub)

	# --- 6. LA CARTE, ENFIN : le retour en ville. ---
	carte = _une_carte()
	_egal(GameState.site_actuel.id, "cryptes_cendregarde", "La carte s'ouvre là où l'équipe campe")
	var retour: Dictionary = carte.call("voyager_vers", DefinitionsSites.get_site("cendregarde"))
	_egal(GameState.site_actuel.id, "cendregarde", "Le retour en ville se fait")
	_egal(GameState.get_site_equipe(equipe).id, "cendregarde", "…et l'équipe est rentrée avec nous")
	_verifier(retour.get("logs", []).size() >= 2, "Le trajet de retour est raconté")
	_verifier(GameState.equipe_active_est_en_ville(), "Rentrée en ville, elle a de nouveau ses services")

	# ⭐⭐ ENTRER DANS LA VILLE, c'est aussi SORTIR de l'expédition : c'est ainsi que l'équipe cesse
	# d'être « bloquée en exploration » (le défaut signalé par l'auteur). La voici à l'auberge.
	_egal(
		carte.call("entrer_dans_le_lieu"),
		GameConstants.TOWN_HUB,
		"Entrer dans Cendregarde ramène au hub"
	)
	_egal(equipe.dans_donjon, false, "…sans être « dedans »")
	_egal(equipe.statut, PartyData.Status.AUBERGE, "…et à l'auberge : l'expédition est terminée")
	_egal(GameState.equipe_active, null, "…et l'équipe n'est plus jouée : elle est disband")
	_verifier(
		GameState.equipe_est_a_l_auberge(equipe),
		"Ses membres sont maintenant à la guilde, comme tout le monde"
	)
	_lacher(carte)

	# ⭐ ET IL FAUT DONC LA REPRENDRE POUR REPARTIR : c'est le geste de la Gestion d'équipe, et le hub
	# le DIT au lieu de laisser cliquer dans le vide.
	var hub_final := _un_hub()
	var depart := _bouton(hub_final, "BtnExploreStart")
	_verifier(depart != null and depart.disabled, "Rentrée chez elle, l'équipe doit être reprise avant de repartir")
	_verifier(
		depart != null and depart.tooltip_text == "Choisissez d'abord une équipe dans Gestion de l'équipe.",
		"…et le bouton dit quoi faire : « %s »" % (depart.tooltip_text if depart != null else "-")
	)
	_verifier(GameState.definir_equipe_active(equipe), "On la reprend, comme le fait la Gestion d'équipe")
	hub_final.call("_actualiser_etat_hub")
	_verifier(depart != null and not depart.disabled, "…et la porte se rouvre")
	_lacher(hub_final)

	# ⭐⭐ ET UNE AUTRE VILLE N'EST PAS LA MAISON : l'équipe qui y entre RESTE celle que l'on joue
	# (l'auteur : « elles se présenteront comme le hub, mais ne seront pas considérées comme
	# principale »). C'est pour cela que la ville de la guilde est NOMMÉE — elle ne se devine pas.
	var autre_ville := FicheSite.new()
	autre_ville.id = "port_oublie"
	autre_ville.nom = "Port Oublié"
	autre_ville.type = GameConstants.TYPE_SITE.TOWN
	_egal(
		GameState.teleporter_equipe(equipe, autre_ville),
		GameConstants.TOWN_HUB,
		"Entrer dans une autre ville montre bien le hub"
	)
	_egal(equipe.statut, PartyData.Status.ACTIVE, "…mais on y reste l'équipe que l'on joue")
	_egal(GameState.equipe_active, equipe, "…et le slot actif n'est pas libéré")

	# ⭐⭐ ET LE « DISBAND » DOIT SURVIVRE À LA SAUVEGARDE : sans cela, on rouvrirait sa partie avec une
	# équipe fantôme dans le slot actif — le défaut d'origine, mais à chaque chargement.
	_egal(
		GameState.teleporter_equipe(equipe, DefinitionsSites.get_site("cendregarde")),
		GameConstants.TOWN_HUB,
		"On rentre de nouveau à Cendregarde, dans le marbre (la sauvegarde est automatique)"
	)
	GameState.reinitialiser_partie()
	_egal(GameState.charger_partie(8), true, "La partie se recharge")
	var rechargee: PartyData = GameState.equipes[0] if not GameState.equipes.is_empty() else null
	_verifier(rechargee != null, "L'équipe est bien dans la sauvegarde")
	if rechargee != null:
		_egal(rechargee.statut, PartyData.Status.AUBERGE, "Rechargée, elle est toujours à l'auberge")
	_egal(GameState.equipe_active, null, "…et personne n'est joué : le disband a été sauvegardé")

	_fin("Le parcours fait le tour : ville → donjon → ville")


## ==============================================================================
## 3. LE SIGNALEMENT : « UNE ÉQUIPE EST ICI »
## ==============================================================================

## ⭐⭐ Demande de l'auteur : « si une équipe est présente aux coordonnées où on se trouve on l'indique
## dans le log comme ça le joueur est informé, il n'a pas besoin de tâtonner s'il a oublié l'endroit
## exact ». C'est la même règle du même endroit que la Gestion de l'équipe (voir test_equipes_et_lieux) :
## ce que le journal annonce est exactement ce que le bouton « Transférer » proposera ensuite.
func test_on_annonce_les_equipes_ici() -> void:
	_debut("Le jeu dit quand une autre équipe est au même endroit")
	_isoler()

	var equipe := _une_equipe()

	# --- SUR LA CARTE : on voyage là où une autre équipe est garée. ---
	var couches := GameState.creer_equipe("Les Couchés")
	var absent: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
	absent.nom = "Absent"
	GameState.guilde_personnages.append(absent)
	GameState.ajouter_membre(couches, absent)
	GameState.definir_site_equipe(couches, DefinitionsSites.get_site("cryptes_cendregarde"))
	GameState.parker_equipe(couches)

	var carte := _une_carte()
	var compte_rendu: Dictionary = carte.call(
		"voyager_vers", DefinitionsSites.get_site("cryptes_cendregarde")
	)
	var journal: Array = compte_rendu.get("logs", [])
	var dit := false
	for ligne in journal:
		if str(ligne).contains("Les Couchés"):
			dit = true
	_verifier(dit, "En arrivant sur une équipe, le journal la nomme : « %s »" % " | ".join(journal))
	_lacher(carte)

	# --- DANS LE DONJON : la même chose, mais sur la CASE. ---
	var donjon := _un_donjon()
	couches.dans_donjon = true
	couches.map = equipe.map
	couches.position_donjon = equipe.position_donjon
	donjon.call("_annoncer_les_equipes_ici")
	# ⭐ L'ANNONCE VA AU JOURNAL DU DONJON (voir dungeon.gd : le bas de l'écran n'a plus que les portraits,
	# et le journal du panneau garde l'historique — même geste que le journal de la route).
	var journal_ecran: RichTextLabel = donjon.find_child("JournalDonjon", true, false)
	_verifier(
		journal_ecran != null and journal_ecran.text.contains("Les Couchés"),
		"Sur la même case, le donjon l'annonce : « %s »" % (journal_ecran.text if journal_ecran != null else "-")
	)
	_lacher(donjon)

	_fin("Le jeu dit quand une autre équipe est au même endroit")


## ==============================================================================
## 4. LA SORTIE PAR L'ENTRÉE : LE HUB, OU LA ROUTE
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur, en réponse à la question laissée ouverte : « quand tu arrives au niveau de la
## case "Entrée" d'un donjon et que tu cliques sur "retour au hub" renvoie un choix entre [retour au hub]
## ou [sortir l'équipe du donjon]. Le choix retour au hub ne change pas de mécanique, le choix sortir du
## donjon place l'équipe active sur la carte du monde au niveau du donjon (et envoie sur la carte du monde
## donc...). L'option ne s'active que si on est sur l'entrée du donjon (peu importe le niveau de cette case
## entrée on pourrait imaginer un raccourci au niveau X par la suite). »
##
## Les deux mécaniques sont éprouvées ailleurs (`test_equipes_et_lieux` pour le parking, `test_voyage`
## pour la route) ; ce que ce test-ci suit, c'est le CHEMIN : la case entrée ouvre le choix, l'équipe qui
## sort sur la carte reste celle que l'on joue, et de là elle peut repartir ET redescendre.
func test_sortir_par_l_entree() -> void:
	_debut("À l'entrée, on choisit entre le hub et la carte — et la route part de là")
	_isoler()

	var equipe := _une_equipe()
	var donjon_site := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.teleporter_equipe(equipe, donjon_site)
	var donjon := _un_donjon()
	var etage: DonjonEtage = donjon.get("etage_actuel")
	_verifier(etage != null, "Le donjon a chargé son étage")
	var sortie := _bouton(donjon, "BtnSortir")
	_verifier(sortie != null, "Le donjon a son bouton de sortie")

	# --- 1. LA CASE ENTRÉE SE TROUVE PAR SON CODE, PAS PAR UNE COORDONNÉE. C'est ce qui fera marcher un
	# raccourci posé au niveau 3 sans toucher au moteur : il n'y aura qu'un 'E' à écrire dans la grille. ---
	var entree := _case_de_code(etage, CodesDonjon.SORTIE)
	_verifier(
		entree != Vector2i(-1, -1),
		"L'étage déclare une case d'entrée (code « %s »)" % CodesDonjon.SORTIE
	)
	donjon.set("pos_joueur", entree)
	_verifier(donjon.call("est_a_l_entree"), "Sur la case entrée, le donjon le sait")

	# --- 2. ET UNE CASE PLUS LOIN, NON : le choix ne s'active QUE là (l'auteur). ---
	donjon.set("pos_joueur", _case_de_code(etage, CodesDonjon.SOL))
	_verifier(not donjon.call("est_a_l_entree"), "Une case plus loin, la sortie ne se demande plus")

	# --- 2bis. MARCHER SUR LA CASE ENTRÉE OUVRE LA QUESTION AUTOMATIQUE OUI/NON ---
	# Demande de l'auteur : plus besoin de cliquer « Sortir du donjon » pour quitter vers la carte de la région —
	# poser le pied sur l'entrée suffit. Oui sort sur la carte, Non referme et laisse l'équipe dans le donjon.
	var pos_hors_entree: Vector2i = donjon.get("pos_joueur")
	var popup := donjon.get("popup_quitter_carte") as ConfirmationDialog
	_verifier(popup != null, "⭐⭐ Le donjon a sa question de sortie automatique")
	if popup != null:
		var pas: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		var voisin := Vector2i(-1, -1)
		var sens_vers_entree := -1
		for d in range(pas.size()):
			var candidat: Vector2i = entree - pas[d]
			if candidat.x < 0 or candidat.y < 0 \
					or candidat.x >= etage.get_largeur() or candidat.y >= etage.get_hauteur():
				continue
			if not etage.est_mur(candidat) \
					and not CodesDonjon.bouche_la_vue(etage.get_code_case(candidat)):
				voisin = candidat
				sens_vers_entree = d
				break
		_verifier(voisin != Vector2i(-1, -1), "On trouve une case ouverte devant l'entrée")
		if voisin != Vector2i(-1, -1):
			donjon.set("pos_joueur", voisin)
			donjon.set("dir_joueur", sens_vers_entree)
			donjon.call("_deplacer", 1)
			_egal(donjon.get("pos_joueur"), entree, "En marchant sur l'entrée, on y arrive")
			_verifier(popup.visible, "⭐⭐⭐ Entrer sur la case d'entrée ouvre la question SANS cliquer le bouton")
			_verifier(popup.dialog_text.to_lower().contains("carte de la région"),
				"…elle demande « Voulez-vous quitter vers la carte de la région ? » — « %s »" % popup.dialog_text)
			# Tant que la question est ouverte, on ne bouge plus.
			donjon.call("_deplacer", -1)
			_egal(donjon.get("pos_joueur"), entree, "Tant que la question est ouverte, on ne fait pas un pas")
			popup.hide()
			_verifier(not popup.visible, "Répondre Non referme la question")
			_verifier(
				GameState.equipe_active != null and GameState.equipe_active.dans_donjon,
				"…et l'équipe reste bien dans le donjon"
			)
			# Le OUI est branché sur la sortie vers la carte : on le vérifie sans changer de scène dans l'essai.
			var oui_connecte := false
			for lien: Dictionary in popup.confirmed.get_connections():
				if lien.get("callable") == Callable(donjon, "_on_sortir_sur_la_carte"):
					oui_connecte = true
			_verifier(oui_connecte, "⭐⭐ Répondre Oui sort vers la carte de la région")
		donjon.set("pos_joueur", pos_hors_entree)

	# --- 3. LE BOUTON LE DIT, LUI AUSSI : sur l'entrée il annonce une question, ailleurs il ne promet
	# rien — avec la raison au survol plutôt qu'un bouton muet.
	# ⚠️ ON RAFRAÎCHIT COMME LE FAIT CHAQUE PAS : c'est `_actualiser_vue` qui repose le libellé, et le
	# déplacement l'appelle toujours (pos_joueur écrit à la main ne fait pas le travail à sa place). ---
	donjon.call("_actualiser_vue")
	_egal(sortie.text, "Retourner au Hub", "Loin de l'entrée, le bouton garde son nom")
	_verifier(
		sortie.tooltip_text.contains("case d'entrée"),
		"…et il dit où aller pour avoir le choix : « %s »" % sortie.tooltip_text
	)
	donjon.set("pos_joueur", entree)
	donjon.call("_actualiser_vue")
	_egal(sortie.text, "Sortir du donjon…", "Sur l'entrée, le bouton annonce la question")

	# --- 4. « RETOURNER AU HUB » — LA MÉCANIQUE D'ORIGINE, INCHANGÉE. ---
	donjon.call("sortir_du_donjon")
	_egal(
		equipe.statut,
		PartyData.Status.EXPLORATION,
		"Retour au hub : l'équipe est garée devant le donjon"
	)
	_verifier(GameState.equipe_active == null, "…et le hub redevient libre pour une autre équipe")
	_verifier(not equipe.dans_donjon, "…devant, pas dedans")

	# --- 5. « SORTIR L'ÉQUIPE DU DONJON » : elle reste celle que l'on JOUE, devant le donjon, sur la
	# carte du monde. C'est toute la différence avec le parking. ---
	_verifier(GameState.reprendre_equipe(equipe), "On la reprend")
	_egal(GameState.teleporter_equipe(equipe, donjon_site), GameConstants.DUNGEON_SCENE, "On redescend")
	_egal(
		GameState.sortir_sur_la_carte(),
		GameConstants.WORLDMAP,
		"Sortir l'équipe du donjon envoie sur la carte du monde"
	)
	_egal(GameState.equipe_active, equipe, "…avec l'équipe que l'on joue toujours en main")
	_egal(equipe.statut, PartyData.Status.ACTIVE, "…elle n'est pas garée")
	_egal(equipe.dans_donjon, false, "…elle est devant le donjon")
	_egal(GameState.get_site_equipe(equipe).id, donjon_site.id, "…au niveau du donjon, sur la carte")
	_egal(GameState.site_actuel.id, donjon_site.id, "…et c'est là que la carte s'ouvre")
	_lacher(donjon)

	# --- 6. ET DE LÀ, LE CHEMIN QUI MANQUAIT : la route repart, et l'entrée reste ouverte. ---
	var carte := _une_carte()
	_verifier(carte.call("peut_entrer_dans_le_donjon"), "Devant l'entrée, on peut encore redescendre")
	var retour: Dictionary = carte.call("voyager_vers", DefinitionsSites.get_site("cendregarde"))
	_egal(
		GameState.get_site_equipe(equipe).id,
		"cendregarde",
		"Et la route part du donjon : on rentre en ville"
	)
	_verifier(retour.get("logs", []).size() >= 2, "Le trajet est raconté")
	_lacher(carte)

	_fin("À l'entrée, on choisit entre le hub et la carte — et la route part de là")


## ==============================================================================
## 5. UN GESTE REFUSÉ NE SE PAIE PAS
## ==============================================================================

## ⭐⭐⭐ CROCHETER SANS MATÉRIEL : le contrôle du matériel passe AVANT le coût du geste (demande de
## l'auteur, 10 déc. 2026). ⚠️ Il venait après, et le geste avait déjà prélevé ses minutes et sa fatigue
## avant de refuser : un joueur sans matériel payait pour un crochetage qui n'avait pas lieu.
## ⚠️ Le test ne recopie NI la durée d'un geste NI la quantité de matériel : il lit l'horloge et la
## ressource avant et après le clic, et il ne nomme aucune coordonnée (l'auteur retaille ses niveaux).
func test_un_geste_refuse_ne_se_paie_pas() -> void:
	_debut("Un crochetage refusé faute de matériel ne coûte ni temps ni matériel")
	_isoler()
	var equipe: PartyData = _une_equipe()
	# ⚠️ ON DESCEND VRAIMENT : c'est le SITE ACTUEL qui dit au donjon quel étage ouvrir (voir
	# `_charger_l_etage_du_site`) — sans ça, la scène s'ouvre sur rien du tout.
	var donjon_site := DefinitionsSites.get_site("cryptes_cendregarde")
	_egal(
		GameState.teleporter_equipe(equipe, donjon_site), GameConstants.DUNGEON_SCENE,
		"L'équipe descend dans les cryptes"
	)

	var donjon := _un_donjon()
	var etage: DonjonEtage = donjon.get("etage_actuel")
	_verifier(etage != null, "Le donjon a chargé l'étage de son site")
	if etage == null:
		_lacher(donjon)
		_fin("Un crochetage refusé faute de matériel ne coûte ni temps ni matériel")
		return

	# ⭐ LA PORTE SE TROUVE PAR SON CODE, ET ON SE PLACE DEVANT : la convention des quatre sens n'est pas
	# recopiée ici — c'est `_serrure_a_portee` (le lecteur de la scène, celui qui allume le bouton) qui dit
	# quand on est bien placé. S'il ne le dit pas, on essaie un autre côté.
	var porte := _case_de_code(etage, CodesDonjon.PORTE_VERROUILLEE)
	_verifier(
		porte != Vector2i(-1, -1),
		"L'étage déclare une porte verrouillée (code « %s »)" % CodesDonjon.PORTE_VERROUILLEE
	)
	var place := false
	if porte != Vector2i(-1, -1):
		var decalages: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for sens in range(decalages.size()):
			var devant := porte - decalages[sens]
			if devant.x < 0 or devant.y < 0 \
					or devant.x >= etage.get_largeur() or devant.y >= etage.get_hauteur():
				continue
			donjon.set("pos_joueur", devant)
			donjon.set("dir_joueur", sens)
			if donjon.call("_serrure_a_portee") == porte:
				place = true
				break
	_verifier(place, "On a trouvé où se tenir devant la porte verrouillée")
	donjon.call("_actualiser_vue")

	# ⭐ SANS MATÉRIEL : le test le met à zéro LUI-MÊME — le départ est un réglage de l'auteur, ressource par
	# ressource, et il a le droit d'être à zéro. On ne parie jamais dessus.
	GameState.ajouter_ressource(
		GameConstants.RESSOURCE_BRICOLAGE, -GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE)
	)
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE), 0,
		"Sans matériel de bricolage, on ne peut pas s'attaquer à une serrure"
	)

	var minutes_avant := GameState.get_minutes_de_jeu()
	var bouton := _bouton(donjon, "BtnCrocheter")
	_verifier(bouton != null, "Le bouton de crochetage est dans la scène")
	if bouton != null and place:
		bouton.pressed.emit()
		var avance := GameState.get_minutes_de_jeu() - minutes_avant
		_egal(
			avance, 0.0,
			"Le geste refusé n'avance PAS l'horloge (il a avancé de %.1f minutes)" % avance
		)
	_egal(
		GameState.get_ressource(GameConstants.RESSOURCE_BRICOLAGE), 0,
		"…et il n'a rien consommé"
	)
	if place:
		_verifier(
			not GameState.serrures_ouvertes.has(str(donjon.call("_cle_de_case", porte))),
			"…et la porte est toujours verrouillée : rien n'a été tenté"
		)
	_lacher(donjon)

	_fin("Un crochetage refusé faute de matériel ne coûte ni temps ni matériel")



## ==============================================================================
## 6. LE BOUTON « ENFONCER » S'ALLUME, ET LE JOURNAL GARDE L'HISTORIQUE
## ==============================================================================

## ⭐⭐⭐ DEUX DEMANDES DE L'AUTEUR (28 déc. 2026) DANS LA MÊME VISITE :
##   • « au niveau de la vue donjon le bouton "enfoncer" reste grisé » — le bouton interroge
##     Serrure.est_forcable, et la porte verrouillée des Cryptes, écrite à l'ancienne (un dictionnaire),
##     ne déclarait aucune solidité : il ne s'allumait donc jamais devant elle. La porte se trouve ici
##     PAR SON CODE dans l'étage du projet — aucune coordonnée écrite en dur, et sa difficulté reste
##     celle de la donnée ;
##   • « faire le journal de la même façon que sur la vue worldmap : défilement + historique sous les
##     boutons à droite » — chaque message s'AJOUTE au journal au lieu d'effacer le précédent, et la
##     zone qui le porte est un défilement.
func test_le_bouton_enfoncer_et_le_journal_du_donjon() -> void:
	_debut("Devant la porte verrouillée, « Enfoncer » s'allume — et le journal garde l'historique")
	_isoler()
	var equipe: PartyData = _une_equipe()
	var donjon_site := DefinitionsSites.get_site("cryptes_cendregarde")
	GameState.teleporter_equipe(equipe, donjon_site)
	var donjon := _un_donjon()
	var etage: DonjonEtage = donjon.get("etage_actuel")
	_verifier(etage != null, "Le donjon a chargé l'étage de son site")
	if etage == null:
		_lacher(donjon)
		_fin("Devant la porte verrouillée, « Enfoncer » s'allume — et le journal garde l'historique")
		return

	# --- 1. LE JOURNAL : un défilement, et l'historique qui s'ajoute ---
	var journal: RichTextLabel = donjon.find_child("JournalDonjon", true, false)
	var defilement: ScrollContainer = donjon.find_child("DefilementJournal", true, false)
	_verifier(
		journal != null and defilement != null and defilement.is_ancestor_of(journal),
		"Le journal du donjon est dans une zone qui défile (comme le journal de la route)"
	)
	var deja_ecrit := journal.text if journal != null else ""
	_verifier(not deja_ecrit.strip_edges().is_empty(), "Le donjon a déjà écrit l'entrée dans l'étage")
	donjon.call("_message", "Premier message d'essai")
	donjon.call("_message", "Second message d'essai")
	if journal != null:
		_verifier(
			journal.text.contains("Premier message d'essai")
				and journal.text.contains("Second message d'essai"),
			"Deux messages successifs restent TOUS LES DEUX au journal (le précédent n'est plus effacé)"
		)
		_verifier(
			journal.text.begins_with(deja_ecrit),
			"…et ce qui était déjà raconté (l'entrée dans l'étage) est resté en tête"
		)

	# --- 2. LE BOUTON « ENFONCER » : grisé loin de tout, allumé devant la porte verrouillée ---
	var bouton := _bouton(donjon, "BtnEnfoncer")
	_verifier(bouton != null, "Le bouton « Enfoncer » est dans la scène")
	var porte := _case_de_code(etage, CodesDonjon.PORTE_VERROUILLEE)
	if porte == Vector2i(-1, -1):
		print("  · aucune porte verrouillée dans l'étage du projet — rien à mesurer pour le bouton")
	else:
		# On se place DEVANT la porte, dans le sens où la scène le voit (le même lecteur que le bouton).
		var place := false
		var decalages: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for sens in range(decalages.size()):
			var devant := porte - decalages[sens]
			if devant.x < 0 or devant.y < 0 \
					or devant.x >= etage.get_largeur() or devant.y >= etage.get_hauteur():
				continue
			donjon.set("pos_joueur", devant)
			donjon.set("dir_joueur", sens)
			if donjon.call("_chose_a_enfoncer") == porte:
				place = true
				break
		_verifier(place, "On a trouvé où se tenir devant la porte verrouillée")
		if place and bouton != null:
			donjon.call("_actualiser_vue")
			_verifier(
				not bouton.disabled,
				"Devant la porte verrouillée, le bouton « Enfoncer » s'ALLUME"
			)
			# Et le geste a bien une phrase à dire : c'est la même règle que le bouton interroge.
			_verifier(
				Serrure.est_forcable(etage.evenements_cases.get(porte, {})),
				"…parce que la porte de l'étage est bien une chose que l'épaule peut forcer"
			)
	_lacher(donjon)

	_fin("Devant la porte verrouillée, « Enfoncer » s'allume — et le journal garde l'historique")


## La première case de l'étage qui porte ce code. C'est ainsi que l'entrée se trouve : PAR SON CODE, jamais
## par une coordonnée écrite en dur (voir Dungeon.est_a_l_entree).
func _case_de_code(etage: DonjonEtage, code: String) -> Vector2i:
	for y in range(etage.get_hauteur()):
		for x in range(etage.get_largeur()):
			var coord := Vector2i(x, y)
			if CodesDonjon.est_de_famille(etage.get_code_case(coord), code):
				return coord
	return Vector2i(-1, -1)
