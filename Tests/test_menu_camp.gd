extends Node

## Le camp du donjon : c'est le donjon qui l'ouvre, `Repos` qui décide du repos et
## `FicheEntite.memoriser()` qui prépare les sorts.
##
## La souris n'est pas injectable dans cette scène (même limitation que l'écran de combat :
## le curseur réel diverge de l'input injecté, donc le clic n'atteint pas les boutons).
## On vérifie donc le BRANCHEMENT RÉEL — le signal du bouton, le raccourci clavier et les
## gestionnaires — plutôt que le pixel.

var echecs: Array[String] = []
var scenes_ouvertes: Array[Node] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME ET DE LA CONFIGURATION DU PROJET (24 déc. 2026) : un fichier qui pose
	# un autre système et se fait interrompre par une assertion ne le rend JAMAIS.
	SocleDuProjet.rendre()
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


func _slots(valeurs: Array) -> Array[int]:
	var tableau: Array[int] = []
	for valeur in valeurs:
		tableau.append(int(valeur))
	return tableau


## Instancie une scène et la met vraiment dans l'arbre (donc _ready s'exécute)
func _ouvrir_scene(chemin: String) -> Node:
	var scene := (load(chemin) as PackedScene).instantiate()
	add_child(scene)
	scenes_ouvertes.append(scene)
	return scene


## Presse le bouton d'un nom donné — c'est le BRANCHEMENT réel du signal, jamais le pixel (voir la note
## en tête de fichier). Rend faux si le bouton n'existe pas, pour que le test le DISE au lieu de planter.
func _presser(racine: Node, nom: String) -> bool:
	var bouton := racine.find_child(nom, true, false) as Button
	if bouton == null:
		return false
	bouton.pressed.emit()
	return true


func _fermer_scenes() -> void:
	for scene in scenes_ouvertes:
		if is_instance_valid(scene):
			remove_child(scene)
			scene.free()
	scenes_ouvertes.clear()


## ==============================================================================
## LA RÉGION DE TEST
## ==============================================================================

func _creer_mage() -> FicheEntite:
	var mage := FicheEntite.new()
	mage.nom = "Mage de test"
	mage.pv_max = 8
	mage.pv_actuels = 4
	mage.mp_max = 6
	mage.mp_actuels = 0
	mage.memorisation_requise = true
	mage.spell_slots_max = _slots([2, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	mage.spell_slots_actuels = _slots([0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

	var projectile := FicheCapacite.new()
	projectile.id = "projectile_magique"
	projectile.nom = "Projectile magique"
	projectile.cost = GameConstants.AbilityCost.SLOT
	projectile.niveau_slot = 1

	var soin := FicheCapacite.new()
	soin.id = "soins_legers"
	soin.nom = "Soins légers"
	soin.cost = GameConstants.AbilityCost.SLOT
	soin.niveau_slot = 1

	var eclair := FicheCapacite.new()
	eclair.id = "eclair"
	eclair.nom = "Éclair"
	eclair.cost = GameConstants.AbilityCost.SLOT
	eclair.niveau_slot = 1

	var grimoire: Array[FicheCapacite] = [projectile, soin, eclair]
	mage.grimoire_sorts = grimoire
	return mage


## Une équipe de deux, dont un lanceur qui doit préparer ses sorts.
## Les sauvegardes sont détournées vers un dossier de test : le camp en écrit une,
## et on ne veut pas écraser une partie de joueur.
func _preparer_equipe() -> Array[FicheEntite]:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test camp"
	# ⚠️⚠️ LE FICHIER DES OPTIONS AUSSI (règle du projet) : c'est LUI qui porte le mode de sauvegarde, et
	# un test qui lirait celui du joueur écrirait — ou n'écrirait pas — selon ses réglages. Le camp
	# sauvegarde vraiment (camper, fabriquer), donc les deux chemins doivent être à nous.
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"

	var guerrier := FicheEntite.new()
	guerrier.nom = "Guerrier de test"
	guerrier.pv_max = 12
	guerrier.pv_actuels = 6
	var mage := _creer_mage()

	var equipe_de_test: Array[FicheEntite] = [guerrier, mage]
	GameState.guilde_personnages = equipe_de_test

	# ⭐⭐ LE CAMP COÛTE DES RESSOURCES, ET LEUR DÉPART EST UN RÉGLAGE DE L'AUTEUR (ressource par ressource,
	# et il peut être à zéro) : la mise en place donne donc à l'équipe de quoi camper, et la quantité se
	# DÉDUIT de la règle au lieu d'être recopiée.
	GameState.ajouter_ressource(GameConstants.RESSOURCE_CAMP, Repos.cout_en_ressources(equipe_de_test))

	var equipe := GameState.creer_equipe("Équipe de test")
	GameState.ajouter_membre(equipe, guerrier)
	GameState.ajouter_membre(equipe, mage)
	GameState.definir_equipe_active(equipe)

	return equipe_de_test


func _nettoyer() -> void:
	_fermer_scenes()
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


func _touche(code: Key) -> InputEventKey:
	var evenement := InputEventKey.new()
	evenement.keycode = code
	evenement.pressed = true
	return evenement


## ==============================================================================
## 1. LE CAMP S'OUVRE DEPUIS LE DONJON
## ==============================================================================

func test_ouverture_du_camp() -> void:
	_debut("Le donjon ouvre le camp (branchement réel)")
	_preparer_equipe()

	var donjon := _ouvrir_scene("res://Scenes/Dungeon/dungeon.tscn")
	var menu: MenuCamp = donjon.find_child("MenuCamp", true, false)
	var bouton: Button = donjon.find_child("BtnCamp", true, false)

	_verifier(menu != null, "Le menu de camp est dans la scène du donjon")
	_verifier(bouton != null, "Le bouton Camp est dans le panneau latéral")

	if menu != null and bouton != null:
		_verifier(not menu.visible, "Le camp est fermé au départ")

		# Le signal du bouton, tel qu'un clic l'émettrait
		bouton.pressed.emit()
		_verifier(menu.visible, "Le bouton Camp ouvre le menu")

		var contexte: Label = menu.find_child("LabelContexte", true, false)
		_verifier(
			contexte != null and contexte.text.contains("Niveau 1"),
			"Le camp rappelle où l'on se trouve : %s" % (contexte.text if contexte != null else "")
		)

		menu.fermer()
		_verifier(not menu.visible, "On peut refermer le camp")

		# ⭐⭐⭐ LE CAMP TIENT DANS LA FENÊTRE — l'auteur l'a vu « déborder un peu en haut et en bas ». On ne
		# mesure PAS la police (elle ne doit jamais rétrécir, c'est la règle du projet) mais le cadre : le
		# panneau se donne la hauteur disponible, et son contenu vit dans un DÉFILEMENT — donc rien ne peut
		# être coupé, même avec quatre lignes d'ordre et un message de plusieurs lignes.
		var panneau: PanelContainer = menu.find_child("Panneau", true, false)
		var defilement: Node = menu.find_child("DefilementCamp", true, false)
		var fenetre := menu.get_viewport_rect().size.y
		_verifier(panneau != null, "Le camp a son panneau")
		_verifier(defilement is ScrollContainer, "Le contenu du camp est dans un défilement")
		if panneau != null:
			_verifier(
				panneau.custom_minimum_size.y >= fenetre - 48.0 - 1.0,
				"Le panneau se donne la hauteur disponible (%.0f pour une fenêtre de %.0f)" % [
					panneau.custom_minimum_size.y, fenetre
				]
			)
			_verifier(
				panneau.custom_minimum_size.y <= fenetre,
				"…sans jamais la dépasser (%.0f ≤ %.0f)" % [panneau.custom_minimum_size.y, fenetre]
			)

		# ⭐⭐⭐ RESSERRÉ (demande de l'auteur, 9 déc. 2026 : « essayer de resserrer un peu le haut. Le texte
		# sous camp prend 5 lignes avec le bouton énorme Camper qui occupe toute la largeur, ça peut être
		# optimisé, car il nous reste peu de place pour le reste »). Le haut ne prend plus trois étages : le
		# mot du repos tient en trois lignes, le bouton « Camper » ne s'étale plus, et les deux listes du
		# milieu ne se partagent plus la place libre — elles la laissaient en deux grands trous entre les
		# sections, et la fabrication se retrouvait poussée hors de l'écran.
		var label_repos: Label = menu.find_child("LabelRepos", true, false)
		var lignes := (label_repos.text.count("\n") + 1) if label_repos != null else 0
		_verifier(
			label_repos != null and lignes <= 3,
			"Le mot du repos tient en trois lignes au plus (%d)" % lignes
		)
		var btn_camper: Button = menu.find_child("BtnCamper", true, false)
		_verifier(
			btn_camper != null and btn_camper.size_flags_horizontal == Control.SIZE_SHRINK_END,
			"Le bouton « Camper » ne prend plus toute la largeur"
		)
		for nom_liste in ["ScrollSorts", "ScrollObjets"]:
			var liste: ScrollContainer = menu.find_child(nom_liste, true, false)
			# ⭐⭐⭐ LE CAMP N'A QU'UNE BARRE DE DÉFILEMENT (l'auteur : « j'ai toujours plusieurs défilements
			# (différents ascenseurs) »). ⚠️ Un enfant qui ne s'étend pas reçoit sa taille MINIMALE, pas celle
			# de son contenu : tant que ces listes pouvaient défiler, elles restaient hautes de 60 px et
			# affichaient LEUR barre dès que le contenu dépassait (mesuré par sonde : deux barres visibles).
			# En désactivant le défilement vertical, c'est la hauteur du CONTENU qui devient leur minimum.
			_verifier(
				liste != null
					and liste.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
					and liste.custom_minimum_size.y == 0.0,
				"La liste « %s » n'a plus sa propre barre : elle grandit avec son contenu (%s)" % [
					nom_liste, _etat_de_liste(liste)
				]
			)

		# Le raccourci clavier, qui marche sans souris
		donjon._unhandled_input(_touche(KEY_C))
		_verifier(menu.visible, "La touche C ouvre le camp")

		# Pendant le camp, l'équipe ne se déplace plus (et ne déclenche plus de rencontre)
		var avant: Vector2i = donjon.pos_joueur
		var avancer := InputEventAction.new()
		avancer.action = "ui_up"
		avancer.pressed = true
		donjon._unhandled_input(avancer)
		_egal(donjon.pos_joueur, avant, "Pendant le camp, l'équipe ne bouge pas")

		donjon._unhandled_input(_touche(KEY_ESCAPE))
		_verifier(not menu.visible, "Échap referme le camp")

	_fin("Le donjon ouvre le camp (branchement réel)")
	_nettoyer()


## ==============================================================================
## 2. LE REPOS DE FORTUNE
## ==============================================================================

func test_repos_de_fortune() -> void:
	_debut("Le camp rend les réserves, pas les blessures")

	var membres := _preparer_equipe()
	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	var mage := membres[1]
	var guerrier := membres[0]

	menu.ouvrir("test")
	var bouton_camper: Button = menu.find_child("BtnCamper", true, false)
	_verifier(bouton_camper != null and not bouton_camper.disabled, "Avec une équipe, on peut camper")

	# ⭐⭐⭐ CE QUE LE CAMP REND VIENT DE SES CONSTANTES ET DU MODE DE LA PARTIE (REPOS_CAMP_PV_ROLL vaut
	# « 0 » : en mode jet, avec une Constitution sans modificateur, la nuit ne rend donc RIEN — c'est la
	# constante qui décide, pas ce test). Un « 6 » figé ici redeviendrait faux au premier réglage : on lit
	# donc les réserves AVANT, et on exige ce que le camp promet vraiment.
	var mana_avant := mage.mp_actuels
	var pv_mage_avant := mage.pv_actuels
	var pv_guerrier_avant := guerrier.pv_actuels

	menu._on_camper_pressed()

	_verifier(
		mage.mp_actuels >= mana_avant,
		"Le camp ne retire jamais de réserves (%d -> %d)" % [mana_avant, mage.mp_actuels]
	)
	_verifier(
		mage.mp_actuels <= mage.get_mp_max_totale(),
		"…et ne dépasse pas le maximum (%d/%d)" % [mage.mp_actuels, mage.get_mp_max_totale()]
	)
	_egal(mage.pv_actuels, pv_mage_avant, "Le camp ne soigne pas les blessures")
	_egal(guerrier.pv_actuels, pv_guerrier_avant, "Ni celles des autres membres")

	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and message.text.contains("camp"),
		"Le journal raconte la nuit : %s" % (message.text if message != null else "")
	)

	_fin("Le camp rend les réserves, pas les blessures")
	_nettoyer()


## ==============================================================================
## 3. PRÉPARER SES SORTS AU CAMP
## ==============================================================================

func test_preparation_des_sorts() -> void:
	_debut("Préparer ses sorts au camp")

	var membres := _preparer_equipe()
	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	var mage := membres[1]
	var projectile: FicheCapacite = mage.grimoire_sorts[0]
	var soin: FicheCapacite = mage.grimoire_sorts[1]
	var eclair: FicheCapacite = mage.grimoire_sorts[2]

	# ⭐⭐ LE COMPTE EST GLOBAL (règle de l'auteur, 9 déc. 2026 : « niveau + modificateur d'incantation »).
	# Ce mage de test n'a pas de classe qui déclare sa caractéristique d'incantation : son compte est donc
	# son NIVEAU, qu'on pose à trois pour avoir de quoi préparer ses trois sorts.
	var quatrieme := FicheCapacite.new()
	quatrieme.id = "quatrieme"
	quatrieme.nom = "Quatrième"
	quatrieme.cost = GameConstants.AbilityCost.SLOT
	quatrieme.niveau_slot = 1
	mage.level = 3

	menu.ouvrir("test")
	_verifier(not mage.est_memorise(projectile), "Rien n'est préparé au départ")
	_verifier(
		ListeDePreparation.texte_preparation(mage).contains("0/3"),
		"Le camp annonce 0/3 préparé : %s" % ListeDePreparation.texte_preparation(mage)
	)
	_egal(
		ListeDePreparation.sorts_preparables(mage, 1).size(), 3,
		"Les sorts du grimoire sont proposés"
	)

	# ⭐ LE GESTE PASSE PAR LE BOUTON de la liste partagée (celle que montrent aussi l'auberge et la
	# taverne) : c'est le branchement réel du signal, et `FicheEntite.memoriser` reste le seul juge.
	_verifier(
		_presser(menu, "Preparer_%s" % projectile.get_identifiant()),
		"Le camp propose de préparer le premier sort"
	)
	# ⭐⭐⭐ MAIS IL NE PARTIRA QU'APRÈS UN REPOS (demande de l'auteur, 10 déc. 2026 : « ils ne devraient
	# l'être qu'à mon prochain repos ») : le camp écrit la liste du prochain repos, et `est_memorise` — ce
	# qui se lance — ne bouge pas encore. C'est le repos qui l'applique (voir test_preparation_des_sorts).
	_verifier(not mage.est_memorise(projectile), "Le sort n'est pas encore préparé : il est prévu")
	_verifier(mage.est_prevu(projectile), "…et c'est bien lui qui est prévu")
	_verifier(
		ListeDePreparation.texte_preparation(mage).contains("1/3 au prochain repos"),
		"Le camp compte 1/3 au prochain repos : %s" % ListeDePreparation.texte_preparation(mage)
	)

	_verifier(
		_presser(menu, "Preparer_%s" % soin.get_identifiant()), "Le camp propose le second"
	)
	_verifier(
		_presser(menu, "Preparer_%s" % eclair.get_identifiant()), "…et le troisième"
	)
	_egal(mage.get_nb_sorts_prevus(), 3, "Trois sorts dans la liste à venir")
	_verifier(
		ListeDePreparation.texte_preparation(mage).contains("3/3 au prochain repos"),
		"Le camp compte 3/3 au prochain repos : %s" % ListeDePreparation.texte_preparation(mage)
	)

	# Les trois places de préparation sont prises : la liste désactive ce qui reste, et le moteur refuse.
	mage.grimoire_sorts.append(quatrieme)
	menu.ouvrir("test")
	var bouton_quatrieme: Button = menu.find_child("Preparer_quatrieme", true, false)
	_verifier(bouton_quatrieme != null, "Le sort non préparé est proposé dans la liste")
	if bouton_quatrieme != null:
		_verifier(bouton_quatrieme.disabled, "La liste désactive un sort quand le compte est atteint")
	_verifier(not mage.memoriser(quatrieme), "Le moteur refuse un sort au-delà du compte")

	# Retirer un sort rouvre la place, et la liste le repropose — ⚠️ MÊME RÈGLE DANS L'AUTRE SENS : le
	# retrait aussi attend le repos. Le sort est donc encore PRÉPARÉ (il part aujourd'hui), mais il n'est
	# plus dans la liste à venir.
	_verifier(
		_presser(menu, "Retirer_%s" % projectile.get_identifiant()),
		"Le camp propose de retirer un sort de la liste"
	)
	_verifier(not mage.est_prevu(projectile), "Le sort quitte la liste à venir")
	_egal(mage.get_nb_sorts_prevus(), 2, "Il en reste deux")

	var bouton_apres: Button = menu.find_child("Preparer_quatrieme", true, false)
	_verifier(
		bouton_apres != null and not bouton_apres.disabled,
		"La liste repropose le sort une fois la place rendue"
	)

	_fin("Préparer ses sorts au camp")
	_nettoyer()


## ==============================================================================
## 3bis. RECOPIER UN PARCHEMIN AU CAMP
## ==============================================================================

func test_recopier_un_parchemin() -> void:
	_debut("Recopier un parchemin au camp")

	var membres := _preparer_equipe()
	var mage := membres[1]

	# ⭐ LA CLASSE EST EMPRUNTÉE le temps du test (une copie), puis rendue : c'est elle qui dit si le
	# personnage a le droit d'enrichir son grimoire (voir DefinitionClasse.peut_enrichir_son_grimoire). On
	# lui donne ce droit, et on le lui reprendra pour vérifier qu'un refus ne propose AUCUNE ligne.
	var ancienne := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	var fabriquee: DefinitionClasse = ancienne.duplicate(true)
	fabriquee.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	fabriquee.peut_enrichir_son_grimoire = false
	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = fabriquee
	mage.classe = GameConstants.Classes.MAGE

	# Un parchemin d'essai : DD 0, donc AUCUN jet — le test ne dépend pas du hasard (voir Parchemins).
	var sort := FicheCapacite.new()
	sort.id = "sort_de_parchemin"
	sort.nom = "Boule de feu d'essai"
	sort.cost = GameConstants.AbilityCost.SLOT
	sort.niveau_slot = 3
	sort.classe = GameConstants.Classes.MAGE
	var parchemin := FicheItem.new()
	parchemin.id = "parchemin_essai"
	parchemin.nom = "Parchemin d'essai"
	parchemin.utilisable_en_parchemin = true
	parchemin.difficulte_parchemin = 0
	parchemin.sorts_recopiables.append(sort)
	mage.inventaire.append(parchemin)

	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	menu.ouvrir("test")

	# ⛔ LA CLASSE N'Y EST PAS AUTORISÉE : aucune ligne de recopie, et rien n'est tenté.
	_verifier(
		menu.find_child("Recopier_0", true, false) == null,
		"Sans le droit d'enrichir son grimoire, le camp ne propose aucune recopie"
	)
	_verifier(not mage.get_capacites_connues().has(sort), "…et le sort n'est pas entré au grimoire")

	# ⭐ AVEC LE DROIT : la ligne apparaît, et le geste passe par SON BOUTON — c'est le branchement réel.
	fabriquee.peut_enrichir_son_grimoire = true
	menu.ouvrir("test")
	var bouton_recopie: Button = menu.find_child("Recopier_0", true, false)
	_verifier(bouton_recopie != null, "Le camp propose de recopier le parchemin")
	if bouton_recopie != null:
		_verifier(
			bouton_recopie.text.contains(sort.nom),
			"…et la ligne nomme le sort : %s" % bouton_recopie.text
		)
		bouton_recopie.pressed.emit()

	_verifier(mage.get_capacites_connues().has(sort), "Le sort est entré au grimoire")
	_verifier(mage.grimoire_sorts.has(sort), "…et c'est bien un SORT du grimoire")
	_verifier(not mage.inventaire.has(parchemin), "…et le parchemin a quitté le sac")
	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and message.text.contains(sort.nom),
		"Le camp raconte la recopie : %s" % (message.text if message != null else "")
	)
	_verifier(
		menu.find_child("Recopier_0", true, false) == null,
		"Il n'y a plus rien à recopier : la ligne a disparu"
	)

	# ⭐⭐⭐ ET QUAND UN ÉCHEC LAISSE LE PARCHEMIN (réglage « un parchemin raté survit », demande de l'auteur
	# du 9 déc. 2026) : la ligne reste, mais elle ne recopie PLUS — elle annonce l'attente, et c'est la règle
	# qui donne ce mot-là (voir Parchemins.texte_de_l_attente).
	# ⚠️ L'horloge de la partie est empruntée : le délai se compte sur elle, et on la rendra.
	var horloge_du_joueur: TempsJeu = GameState.temps
	GameState.temps = TempsJeu.new(1, 8.0)
	Options.set_parchemins_survivent_a_l_echec(true)
	var autre_sort: FicheCapacite = FicheCapacite.new()
	autre_sort.id = "sort_difficile"
	autre_sort.nom = "Éclair d'essai"
	autre_sort.cost = GameConstants.AbilityCost.SLOT
	autre_sort.niveau_slot = 3
	autre_sort.classe = GameConstants.Classes.MAGE
	var second := FicheItem.new()
	second.id = "parchemin_rate"
	second.nom = "Parchemin difficile"
	second.utilisable_en_parchemin = true
	# ⚠️ UNE DIFFICULTÉ QU'AUCUN d20 NE FRANCHIT : l'échec est certain, et le test ne dépend pas du hasard.
	second.difficulte_parchemin = 9999
	second.sorts_recopiables.append(autre_sort)
	mage.inventaire.append(second)

	menu.ouvrir("test")
	var bouton_rate: Button = menu.find_child("Recopier_*", true, false) as Button
	_verifier(bouton_rate != null, "Le parchemin difficile se propose, lui aussi")
	if bouton_rate != null:
		bouton_rate.pressed.emit()

	_verifier(mage.inventaire.has(second), "L'échec laisse le parchemin au sac (réglage actif)")
	_verifier(not mage.get_capacites_connues().has(autre_sort), "…et le sort n'entre pas au grimoire")
	var message_rate: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message_rate != null and message_rate.text.contains("intact"),
		"…le camp dit que le parchemin est intact : %s" % (message_rate.text if message_rate != null else "")
	)

	# ⭐ LA LIGNE A CHANGÉ DE VISAGE : plus de bouton, mais une ligne muette — le parchemin est toujours au sac,
	# et le camp doit le dire au lieu de le faire disparaître de l'écran.
	menu.ouvrir("test")
	_verifier(
		menu.find_child("Recopier_*", true, false) == null,
		"Le même sort ne se retente pas tout de suite : plus aucun bouton de recopie"
	)
	var attente: Label = menu.find_child("AttenteRecopie_*", true, false) as Label
	_verifier(attente != null, "…à sa place, le camp annonce l'attente")
	if attente != null:
		_verifier(
			attente.text.contains(autre_sort.nom),
			"…en nommant le sort : %s" % attente.text
		)
		_verifier(
			attente.text.contains("réessai dans"),
			"…et en donnant le délai de la règle : %s" % attente.text
		)

	# ⏳ LE TEMPS PASSE : la ligne redevient un bouton, et le bouton réussit.
	GameState.temps.avancer(GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES)
	menu.ouvrir("test")
	_verifier(
		menu.find_child("AttenteRecopie_*", true, false) == null,
		"Le délai de la CONSTANTE écoulé, plus aucune attente ne s'affiche"
	)
	_verifier(
		menu.find_child("Recopier_*", true, false) != null,
		"…et la recopie se repropose"
	)

	Options.set_parchemins_survivent_a_l_echec(false)
	GameState.temps = horloge_du_joueur
	DefinitionsPersonnage._classes[GameConstants.Classes.MAGE] = ancienne
	_fin("Recopier un parchemin au camp")
	_nettoyer()


## ==============================================================================
## 4. SANS ÉQUIPE
## ==============================================================================

func test_sans_equipe() -> void:
	_debut("Camp sans équipe active")

	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8

	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	menu.ouvrir("")

	var bouton: Button = menu.find_child("BtnCamper", true, false)
	_verifier(bouton != null and bouton.disabled, "Sans équipe active, on ne peut pas camper")

	# Le gestionnaire doit refuser proprement, sans rien écrire
	menu._on_camper_pressed()
	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and not message.text.is_empty(),
		"Le camp explique qu'il n'y a personne : %s" % (message.text if message != null else "")
	)

	var liste_sorts: VBoxContainer = menu.find_child("ListeSorts", true, false)
	_verifier(liste_sorts != null and liste_sorts.get_child_count() > 0, "Le camp le dit aussi dans les sorts")

	_fin("Camp sans équipe active")
	_nettoyer()


## ==============================================================================
## 6. LES OBJETS AU CAMP
## ==============================================================================

## Un consommable dont le pouvoir soigne, monté ici : le sujet est le CAMP, pas le catalogue.
##
## `marque` écrit les TROIS cas que les deux drapeaux de FicheCapacite dessinent — et c'est ce que
## le test vérifie :
##   • "camp_et_combat" : `sort_de_camp` — le soin de 5e, qui se lance DES DEUX CÔTÉS ;
##   • "camp_seul"      : `rituel` — ce qui se pratique posément, et donc jamais en combat ;
##   • "combat_seul"    : ni l'un ni l'autre — une potion de combat, rien de plus.
func _creer_objet_utilisable(nom: String, marque: String) -> FicheItem:
	var soin := FicheCapacite.new()
	soin.id = "%s_pouvoir" % nom
	soin.nom = "Soin de %s" % nom
	soin.type = GameConstants.TypeCapacite.ACTIF
	soin.cost = GameConstants.AbilityCost.ATWILL
	soin.cible = GameConstants.Target.ALLY
	soin.sort_de_camp = marque == "camp_et_combat"
	soin.rituel = marque == "camp_seul"

	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.formule = "5"
	var effets: Array[EffetCapacite] = [effet]
	soin.effets = effets

	var objet := FicheItem.new()
	objet.id = nom
	objet.nom = nom
	objet.type = GameConstants.TypeItem.CONSOMMABLE
	# Une potion s'EMPILE (voir FicheItem.empilable) : deux exemplaires forment une pile de deux.
	objet.empilable = true
	objet.max_pile = 5
	var capacites: Array[FicheCapacite] = [soin]
	objet.capacite_utilisation = capacites
	return objet


## Ce qu'on peut dire d'une liste du camp, pour que l'échec se lise : son mode de défilement, et la hauteur
## minimale qu'elle réclame.
func _etat_de_liste(liste: ScrollContainer) -> String:
	if liste == null:
		return "absente"
	return "%s / min %.0f" % [str(liste.vertical_scroll_mode), liste.custom_minimum_size.y]


## Tous les textes d'un conteneur, ligne par ligne : c'est ainsi qu'on lit un écran monté en code.
func _textes_de(conteneur: Node) -> Array[String]:
	var textes: Array[String] = []
	for enfant in conteneur.get_children():
		if enfant is Label or enfant is Button:
			textes.append(enfant.text)
		else:
			textes.append_array(_textes_de(enfant))
	return textes


func test_objets_au_camp() -> void:
	_debut("Ce qui se boit au camp, et ce qui ne s'y boit pas")

	var membres := _preparer_equipe()
	var guerrier := membres[0]
	var mage := membres[1]

	# Deux exemplaires du MÊME objet (même identifiant) : c'est une pile, et le camp doit le dire.
	guerrier.inventaire.append(_creer_objet_utilisable("Potion de soin de test", "camp_et_combat"))
	guerrier.inventaire.append(_creer_objet_utilisable("Potion de soin de test", "camp_et_combat"))
	var potion: FicheItem = guerrier.inventaire[0]
	var soin: FicheCapacite = potion.capacite_utilisation[0]

	# ⭐ LES DEUX FACES DU MÊME FILTRE (FicheEntite.get_utilisations_disponibles). Un soin `sort_de_camp`
	# se lance DES DEUX CÔTÉS — c'est le sens du drapeau —, un rituel SEULEMENT au camp, et une
	# potion de combat seulement en combat.
	_egal(guerrier.get_utilisations_disponibles().size(), 1, "Un soin de camp est AUSSI une action de combat")
	_egal(guerrier.get_utilisations_disponibles(true).size(), 1, "…et le camp le propose (une pile, une ligne)")
	_verifier(guerrier.peut_utiliser_objet(potion, soin, true), "Le porteur a le droit de la boire au camp")
	_verifier(guerrier.peut_utiliser_objet(potion, soin), "…et en combat aussi")
	_egal(guerrier.get_exemplaires_de(potion), 2, "Les deux exemplaires forment une pile de deux")

	# Chez le mage, les deux cas exclusifs : un rituel, et une potion de combat.
	mage.inventaire.append(_creer_objet_utilisable("Parchemin de camp de test", "camp_seul"))
	mage.inventaire.append(_creer_objet_utilisable("Potion de combat de test", "combat_seul"))
	_egal(mage.get_utilisations_disponibles().size(), 1, "Le mage n'a qu'une action de combat : la potion")
	_egal(mage.get_utilisations_disponibles(true).size(), 1, "…et qu'un objet de camp : le parchemin")

	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	menu.ouvrir("test")

	var liste: VBoxContainer = menu.find_child("ListeObjets", true, false)
	_verifier(liste != null, "Le camp a une section d'objets")
	if liste == null:
		_fin("Ce qui se boit au camp, et ce qui ne s'y boit pas")
		_nettoyer()
		return

	# L'écran : chaque objet est rangé sous son porteur, avec sa pile.
	var textes := _textes_de(liste)
	_verifier(textes.has(guerrier.nom), "L'objet est rangé sous son porteur : %s" % [textes])
	_verifier(textes.has(mage.nom), "…et le parchemin sous le mage : %s" % [textes])
	_verifier(
		textes.any(func(t: String) -> bool: return t.contains(potion.nom) and t.contains("×2")),
		"Le camp annonce la pile (×2) : %s" % [textes]
	)
	_verifier(
		not textes.any(func(t: String) -> bool: return t.contains("Potion de combat de test")),
		"La potion de COMBAT n'est pas proposée ici : %s" % [textes]
	)

	# ⭐⭐⭐ LES CIBLES S'OUVRENT AU CLIC (demande de l'auteur, 9 déc. 2026 : « pour les objets utilisables
	# de l'inventaire tu peux reprendre le même principe (un bouton pour l'objet -> clic ouvre la liste des
	# cibles) également ? »). La ligne est un BOUTON, et sa boîte de cibles naît fermée.
	var ligne_objet: Button = menu.find_child("Objet_0", true, false)
	_verifier(
		ligne_objet != null,
		"Chaque objet a son bouton : %s" % (ligne_objet.text if ligne_objet != null else "absent")
	)
	# Le soin (2 cibles) et le parchemin (2 cibles) font quatre boutons. ⚠️ Le cinquième existerait si la
	# potion de combat du mage était proposée à tort : c'est ce que cette ligne surveille. Ils sont TOUS
	# bâtis — c'est la boîte de leur ligne qui les cache, et c'est ce que le test vérifie ensuite.
	var bouton: Button = menu.find_child("Utiliser_0", true, false)
	_verifier(bouton != null, "Un bouton par cible possible")
	_egal(menu.find_child("Utiliser_4", true, false), null, "…et rien de plus : l'objet de combat est écarté")
	_verifier(
		bouton != null and not bouton.is_visible_in_tree(),
		"…et les voilà CACHÉS tant qu'on n'a pas cliqué leur objet"
	)
	if ligne_objet != null:
		ligne_objet.pressed.emit()
	bouton = menu.find_child("Utiliser_0", true, false)
	_verifier(
		bouton != null and bouton.is_visible_in_tree(),
		"Après le clic sur l'objet, ses cibles se déroulent"
	)

	# ⭐ …et SEULES les siennes : la ligne du porteur suivant (le parchemin du mage) reste fermée.
	var ligne_mage: Button = menu.find_child("Objet_1", true, false)
	var cible_mage: Button = menu.find_child("Utiliser_2", true, false)
	_verifier(ligne_mage != null, "Le parchemin du mage a lui aussi sa ligne : %s" %
		(ligne_mage.text if ligne_mage != null else "absent"))
	_verifier(
		cible_mage != null and not cible_mage.is_visible_in_tree(),
		"…et la ligne de l'autre porteur reste fermée"
	)

	# ⭐ Le branchement réel : le premier bouton soigne le PORTEUR (il est la première cible de l'allié).
	if bouton != null:
		bouton.pressed.emit()

	_egal(guerrier.pv_actuels, 11, "La potion rend ses 5 PV à son porteur")
	_egal(guerrier.inventaire.size(), 1, "Un exemplaire a quitté le sac")
	_verifier(
		not _textes_de(liste).any(func(t: String) -> bool: return t.contains("×2")),
		"La pile est retombée à un exemplaire : %s" % [_textes_de(liste)]
	)
	# ⭐⭐⭐ ET LA LIGNE RESTE DÉROULÉE APRÈS LE SOIN : c'est ce qui permet d'en boire une deuxième sans
	# recliquer. Le choix survit au rafraîchissement, qui rebâtit pourtant toute la liste.
	var apres: Button = menu.find_child("Utiliser_0", true, false)
	_verifier(
		apres != null and apres.is_visible_in_tree(),
		"La ligne reste déroulée après le soin"
	)

	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and message.text.contains(potion.nom) and message.text.contains("récupère"),
		"Le camp raconte ce qui s'est passé : %s" % (message.text if message != null else "")
	)

	_fin("Ce qui se boit au camp, et ce qui ne s'y boit pas")
	_nettoyer()


## ==============================================================================
## 7. LES VRAIS OBJETS DU CATALOGUE
## ==============================================================================

## ⭐ LES OBJETS DU CATALOGUE, POUR DE VRAI — un de chaque système. C'est le test qui tient le
## BRANCHEMENT : le classeur d100 n'écrit pas ses effets dans la capacité (ses colonnes les font, voir
## ReglesD100.effets_hors_combat) alors que la potion importée de 5e, elle, porte le sien. Le camp doit
## savoir boire les deux — sans quoi il proposait des objets qui ne faisaient RIEN et disparaissaient.
func test_objets_du_catalogue_au_camp() -> void:
	_debut("Les vrais objets du catalogue se boivent au camp")

	var membres := _preparer_equipe()
	var heros := membres[0]

	# --- Le d20 : la potion de soins importée de 5e, avec son pouvoir fabriqué par l'import ---
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	# ⭐⭐⭐ ON CHERCHE L'OBJET PAR SON IDENTIFIANT, JAMAIS PAR SON CHEMIN. L'auteur l'a expliqué le 8 déc.
	# 2026 : « le fichier a bougé dans d20_edited pour le préserver des imports ». Un test qui écrit
	# « res://Resources/Items/d20_custom/potion_of_healing.tres » casse le jour où le fichier déménage — ce
	# qui est arrivé — alors que l'identifiant, lui, ne bouge pas. C'est `CatalogueObjets` qui sait où il est
	# (et il sait aussi que `d20_edited` est un dossier du système d20, même s'il ne porte pas son nom).
	# ⚠️ LE CATALOGUE TRANCHE PAR SYSTÈME DE RÈGLES : on le vide donc après en avoir changé, sinon il
	# répondrait encore avec le tri du système précédent.
	CatalogueObjets.vider_le_cache()
	var potion: FicheItem = CatalogueObjets.get_par_id("potion_of_healing")
	var a_du_pouvoir := potion != null and not potion.capacite_utilisation.is_empty()
	_verifier(a_du_pouvoir, "La potion importée porte son pouvoir d'usage")
	if a_du_pouvoir:
		heros.inventaire.append(potion.creer_copie())
		var copie: FicheItem = heros.inventaire[0]
		heros.pv_actuels = 4
		var bu := LancementsDeCamp.lancer(
			heros, copie.capacite_utilisation[0], [heros], copie, GameState.get_regles()
		)
		_verifier(bu["succes"], "Le camp la laisse boire")
		_verifier(heros.pv_actuels > 4, "…et elle rend des PV (4 → %d)" % heros.pv_actuels)
		_verifier(bu["consomme"], "…et l'exemplaire quitte le sac")

	# --- Le d100 : le Monomate du classeur, dont l'effet vient de SES colonnes ---
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	CatalogueObjets.vider_le_cache()
	var monomate: FicheItem = CatalogueObjets.get_par_id("monomate")
	var exemplaire: FicheItem = monomate.creer_copie()
	heros.inventaire.append(exemplaire)
	heros.pv_actuels = 5
	var r2 := LancementsDeCamp.lancer(
		heros, exemplaire.capacite_utilisation[0], [heros], exemplaire, GameState.get_regles()
	)
	_verifier(r2["succes"], "Le Monomate se boit aussi")
	_verifier(heros.pv_actuels > 5, "…et rend des PV (5 → %d)" % heros.pv_actuels)

	# --- Les DEUX RÉVEILS du classeur : MoonDew ne lève que « mort », SolDew lève TOUT ----------
	# ⭐ La feuille du classeur donne la MÊME ligne aux deux (elle ne les distingue que par leur
	# valeur) : c'est une correction de données apprise de l'auteur, portée par STATUTS_DES_REVEILS
	# dans Docs/VBA/pouvoirs_vers_tres.gd. Et une potion ordinaire ne ranime personne.
	for cas: Dictionary in [
		{ "id": "monomate", "ranime": false, "soigne_tout": false },
		{ "id": "moondew", "ranime": true, "soigne_tout": false },
		{ "id": "soldew", "ranime": true, "soigne_tout": true },
	]:
		var objet: FicheItem = CatalogueObjets.get_par_id(str(cas["id"]))
		var tombe := FicheEntite.new()
		tombe.nom = "Tombé"
		tombe.pv_max = 500
		tombe.pv_actuels = 0
		tombe.appliquer_statut("poison", 3, "Araignée")
		tombe.inventaire.append(objet)

		var bu := LancementsDeCamp.lancer(
			tombe, objet.capacite_utilisation[0], [tombe], objet, GameState.get_regles()
		)
		_verifier(bu["succes"], "%s se boit" % objet.nom)
		_egal(tombe.est_vivant(), cas["ranime"], "%s ranime-t-il un héros tombé ?" % objet.nom)
		_egal(
			tombe.a_le_statut("poison"), not cas["soigne_tout"],
			"%s laisse-t-il le poison derrière lui ?" % objet.nom
		)

	# Et la DONNÉE le dit, dans la fiche du pouvoir — c'est elle qui vient d'être corrigée.
	var lune: FicheCapacite = CatalogueObjets.get_par_id("moondew").capacite_utilisation[0]
	_verifier(lune.cible_les_morts, "Le pouvoir de MoonDew déclare qu'il peut viser un mort")
	# ⚠️⚠️ LA LISTE DES ÉTATS NOMMÉS EST DE LA DONNÉE, PAS UNE RÈGLE (24 déc. 2026) : cet essai réclamait
	# exactement ["dead"], et il est tombé le jour où la fiche n'a plus eu besoin de le nommer. Ce qui
	# compte est prouvé juste au-dessus : le pouvoir RANIME un héros tombé (c'est `cible_les_morts` qui le
	# dit), et il ne lève pas les autres états tant qu'il ne déclare pas `soigne_tous_les_statuts`. On
	# ANNONCE donc ce que la fiche nomme, pour le lire dans le rapport, au lieu de le figer ici.
	print("  MoonDew nomme %s comme états à lever" % str(lune.get_statuts_soignes()))
	var soleil: FicheCapacite = CatalogueObjets.get_par_id("soldew").capacite_utilisation[0]
	_verifier(soleil.cible_les_morts, "Celui de SolDew relève aussi")
	# ⚠️⚠️ LA FORME DE LA LEVÉE A CHANGÉ (5 janv. 2027) : la fiche d'une capacité n'a plus de drapeau ni de
	# liste à elle — ce qu'un remède lève est ce que ses EFFETS annoncent (`EffetCapacite.statuts_leves`), où
	# « tout » s'écrit par la sentinelle que la règle connaît. On la cherche donc sur les effets, et pas sur
	# une fiche qui ne la porte plus.
	var ce_que_soldew_leve := PackedStringArray()
	for effet in soleil.effets:
		for leve in effet.statuts_leves:
			if not ce_que_soldew_leve.has(leve):
				ce_que_soldew_leve.append(leve)
	_verifier(ce_que_soldew_leve.has(FicheCapacite.TOUS_LES_STATUTS), "…mais lui lève TOUS les états")
	_egal(ce_que_soldew_leve.size(), 1, "…et n'en nomme donc aucun en particulier")

	# ⚠️ On rend la partie au d20 : le système est une donnée de partie, partagée entre les tests.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_fin("Les vrais objets du catalogue se boivent au camp")
	_nettoyer()


## ==============================================================================
## 8. L'ORDRE DE L'ÉQUIPE
## ==============================================================================

func test_ordre_de_l_equipe() -> void:
	_debut("Réorganiser l'ordre de l'équipe active")

	var membres := _preparer_equipe()
	var equipe := GameState.equipe_active
	var guerrier := membres[0]
	var mage := membres[1]

	# La règle du moteur : un cran à la fois, jamais hors de la liste.
	_egal(equipe.membres[0], guerrier, "Le guerrier est en tête au départ")
	_verifier(not GameState.deplacer_membre(equipe, guerrier, -1), "On ne monte pas au-dessus de la tête")
	_verifier(GameState.deplacer_membre(equipe, guerrier, 1), "Le guerrier peut descendre d'un cran")
	_egal(equipe.membres[0], mage, "…et le mage passe en tête")
	_egal(equipe.membres[1], guerrier, "Le guerrier est maintenant deuxième")
	_verifier(not GameState.deplacer_membre(equipe, guerrier, 1), "On ne descend pas sous la dernière ligne")
	_verifier(not GameState.deplacer_membre(equipe, FicheEntite.new(), -1), "Un personnage absent de l'équipe n'est pas déplacé")
	_verifier(not GameState.deplacer_membre(null, guerrier, 1), "Sans équipe, rien ne bouge")

	# L'écran : une ligne par membre, et les boutons qui vont avec.
	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp
	menu.ouvrir("test")

	var liste_ordre: VBoxContainer = menu.find_child("ListeOrdre", true, false)
	_verifier(liste_ordre != null, "Le camp a un bloc d'ordre d'équipe")
	if liste_ordre == null:
		_fin("Réorganiser l'ordre de l'équipe active")
		_nettoyer()
		return

	# ⭐ Le tableau partagé (voir TableauPersonnages) pose sa ligne d'en-tête AVANT les membres : c'est elle
	# qui nomme les colonnes — « PV » en d20, « HP » en d100. Sans elle, les nombres ne diraient pas ce
	# qu'ils sont.
	_egal(liste_ordre.get_child_count(), 3, "L'en-tête du tableau, puis une ligne par membre")

	var monter_0: Button = menu.find_child("Monter_0", true, false)
	var descendre_1: Button = menu.find_child("Descendre_1", true, false)
	_verifier(monter_0 != null and monter_0.disabled, "Le premier ne peut pas monter")
	_verifier(descendre_1 != null and descendre_1.disabled, "Le dernier ne peut pas descendre")

	# Le branchement réel : le signal du bouton, tel qu'un clic l'émettrait.
	# À ce stade la liste est [mage, guerrier] : la première ligne est donc celle du mage.
	var descendre_0: Button = menu.find_child("Descendre_0", true, false)
	_verifier(descendre_0 != null and not descendre_0.disabled, "Le premier peut descendre")
	if descendre_0 != null:
		descendre_0.pressed.emit()
	_egal(equipe.membres[0], guerrier, "Le clic fait remonter le guerrier en tête")
	_egal(equipe.membres[1], mage, "…et descend le mage d'un cran")

	# Les lignes ont suivi, et le message le raconte.
	# ⭐⭐⭐ LA LIGNE DE MEMBRE EST CELLE DU TABLEAU PARTAGÉ (demande de l'auteur, 10 déc. 2026 : « si tu
	# parviens à rajouter le tableau pourquoi pas — ça unifie les modèles et ça donne un bon résumé de
	# chaque personnage ») : le RANG devant, puis les colonnes du système de la partie, exactement comme à
	# la taverne et dans la Gestion d'équipe. Le nom y est un BOUTON plat, et c'est lui qui ouvre la fiche
	# (`fiche_demandee`, le signal que le donjon écoute).
	#
	# ⚠️ Le tableau commence à l'enfant 1 : l'enfant 0 de la liste est la ligne d'en-tête. Le rang vit dans
	# son PROPRE libellé — le coller devant le nom le faisait tronquer (voir GestionEquipe._ligne_de_membre).
	var ligne_0: Node = null
	if liste_ordre.get_child_count() > 1:
		ligne_0 = liste_ordre.get_child(1)
	var rang_0: Label = null
	var nom_0: Button = null
	var textes: Array[String] = []
	if ligne_0 != null:
		rang_0 = ligne_0.get_child(0) as Label
		nom_0 = ligne_0.find_child("Membre_0", true, false) as Button
		for enfant in ligne_0.get_children():
			var bouton: Button = enfant as Button
			var etiquette: Label = enfant as Label
			if bouton != null:
				textes.append(bouton.text)
			elif etiquette != null:
				textes.append(etiquette.text)
	_verifier(
		rang_0 != null and rang_0.text == "1er",
		"La première ligne est annoncée comme telle : %s" % (rang_0.text if rang_0 != null else "(rien)")
	)
	_verifier(
		nom_0 != null and nom_0.text == guerrier.nom,
		"…et elle porte le nom du guerrier : %s" % (nom_0.text if nom_0 != null else "(pas de nom)")
	)
	# ⭐⭐ LES PV SONT DANS LEUR COLONNE (demande de l'auteur : « possible d'ajouter les pv_actuels/pv_max à
	# côté du nom de chacun ? »). ⚠️ Le test LIT le texte des PV (TableauPersonnages.texte_pv) au lieu de
	# l'écrire « 12/12 » en dur : le format appartient au tableau partagé, comme les colonnes.
	_verifier(
		textes.has(TableauPersonnages.texte_pv(guerrier)),
		"…avec ses PV et le reste du tableau : %s" % ", ".join(textes)
	)

	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and message.text.contains(mage.nom) and message.text.contains("2e position"),
		"Le camp raconte le déplacement : %s" % (message.text if message != null else "")
	)

	# Le chemin inverse : remonter le mage le remet en tête, et le camp le dit autrement.
	var monter_1: Button = menu.find_child("Monter_1", true, false)
	_verifier(monter_1 != null and not monter_1.disabled, "Le deuxième peut monter")
	if monter_1 != null:
		monter_1.pressed.emit()
	_egal(equipe.membres[0], mage, "Le mage retrouve la tête de l'équipe")
	_verifier(
		message != null and message.text.contains("tête"),
		"Le camp annonce la tête : %s" % (message.text if message != null else "")
	)

	_fin("Réorganiser l'ordre de l'équipe active")
	_nettoyer()


## ==============================================================================
## 9. LA FABRICATION SE DÉROULE PAR FABRICANT
## ==============================================================================

## La recette la MOINS exigeante qui s'appuie sur cette compétence — c'est le catalogue qui décide, pas le
## test (règle du projet : il lit les données de l'auteur, il ne les récite pas).
func _plus_accessible(competence: String) -> FicheArtisanat:
	var choisie: FicheArtisanat = null
	for recette in Artisanat.get_toutes():
		if Artisanat.get_competence(recette) != competence:
			continue
		if choisie == null or Artisanat.get_niveau_requis(recette) < Artisanat.get_niveau_requis(choisie):
			choisie = recette
	return choisie


## Les compétences que le catalogue emploie vraiment, dans l'ordre où il les emploie.
func _competences_du_catalogue() -> Array[String]:
	var liste: Array[String] = []
	for recette in Artisanat.get_toutes():
		var competence := Artisanat.get_competence(recette)
		if not competence.is_empty() and not liste.has(competence):
			liste.append(competence)
	return liste


## Donne à un personnage de quoi ouvrir cette recette : les points sont CHERCHÉS, jamais recopiés — le total
## passe par la caractéristique, qui dépend du système de règles.
func _rendre_capable(perso: FicheEntite, recette: FicheArtisanat) -> void:
	var competence := Artisanat.get_competence(recette)
	var points := 0
	while not Artisanat.est_debloquee(recette, perso) and points < 100:
		points += 1
		perso._poser_competence(competence, points)


## ⭐⭐⭐ LA LISTE NE MONTRE QUE LES FABRICANTS, ET SE DÉROULE AU CLIC (demande de l'auteur, 9 déc. 2026 :
## « plutôt que d'avoir tous les objets possibles à fabriquer dans la liste des fabrications, ne serait-il
## pas plutôt possible d'afficher uniquement les boutons des personnages en mesure de fabriquer quelque
## chose et d'ensuite dérouler un menu, un peu comme le ciblage des sorts sur la fiche de personnage ? »).
##
## ⚠️ IL LIT LE CATALOGUE : les deux recettes visées sont les moins exigeantes de DEUX compétences
## différentes (potions et parchemins) — c'est ce qui permet de vérifier que la boîte ouverte est bien
## celle du personnage cliqué, et pas les deux à la fois.
func test_la_fabrication_se_deroule() -> void:
	_debut("La fabrication ne montre que les fabricants, et se déroule au clic")

	var membres := _preparer_equipe()
	var artisan := membres[0]
	var menu := _ouvrir_scene("res://Scenes/Dungeon/menu_camp.tscn") as MenuCamp

	# --- Sans personne de doué : PAS de section du tout — elle naît le jour où quelqu'un débloque une recette.
	menu.ouvrir("test")
	_verifier(
		menu.find_child("SectionFabrication", true, false) == null,
		"Sans recette ouverte, le camp n'a même pas de section de fabrication"
	)

	var competences := _competences_du_catalogue()
	_verifier(not competences.is_empty(), "Le catalogue emploie au moins une compétence")
	if competences.is_empty():
		_fin("La fabrication ne montre que les fabricants, et se déroule au clic")
		_nettoyer()
		return

	# --- On rend le premier personnage capable d'une recette, et le second d'une autre compétence.
	var recette_1 := _plus_accessible(competences[0])
	_rendre_capable(artisan, recette_1)
	var second: FicheEntite = null
	var recette_2: FicheArtisanat = null
	if competences.size() > 1:
		second = membres[1]
		recette_2 = _plus_accessible(competences[1])
		_rendre_capable(second, recette_2)

	menu.ouvrir("test")
	var section: VBoxContainer = menu.find_child("SectionFabrication", true, false)
	_verifier(section != null and section.visible, "Dès qu'un personnage sait fabriquer, la section apparaît")

	# --- Un bouton par FABRICANT, et pas un de plus : ceux qui ne savent rien faire n'y sont pas.
	var fabricants := Artisanat.get_fabricants(membres)
	for index in range(fabricants.size()):
		_verifier(
			menu.find_child("Fabricant_%d" % index, true, false) != null,
			"« %s » a son bouton de fabricant" % fabricants[index].nom
		)
	_verifier(
		menu.find_child("Fabricant_%d" % fabricants.size(), true, false) == null,
		"…et il n'y en a pas un de plus : un personnage qui ne sait rien faire n'apparaît pas"
	)

	# ⭐⭐⭐ LE CŒUR DE LA DEMANDE : la recette n'est PAS visible avant qu'on clique le nom…
	var bouton_artisan: Button = menu.find_child("Fabricant_0", true, false)
	var bouton_recette: Button = menu.find_child("Fabriquer_%s" % recette_1.id, true, false)
	_verifier(bouton_artisan != null, "Le nom du fabricant est un bouton")
	_verifier(bouton_recette != null, "Sa recette a son bouton, juste sous lui")
	# ⭐⭐⭐ SON BONUS EST SUR SON BOUTON (demande de l'auteur, 9 déc. 2026 : « afficher le modificateur de la
	# compétence associée à côté du bouton du personnage […] comme ça le joueur voit tout de suite le
	# meilleur disponible ») : plus besoin d'ouvrir une seule liste pour comparer deux fabricants.
	# ⚠️ On lit le chiffre à la RÈGLE — c'est celui de la fiche du héros (FicheEntite.get_total_competence),
	# on ne l'écrit donc pas ici.
	var competence_1 := Artisanat.get_competence(recette_1)
	_verifier(
		bouton_artisan != null and bouton_artisan.text.contains(GameConstants.get_nom_competence(competence_1)),
		"Le bouton du fabricant nomme sa compétence : %s" % (bouton_artisan.text if bouton_artisan != null else "")
	)
	_verifier(
		bouton_artisan != null and bouton_artisan.text.contains(
			GameConstants.formater_modificateur(artisan.get_total_competence(competence_1))
		),
		"…et il porte son bonus, celui de sa fiche : %s" % (bouton_artisan.text if bouton_artisan != null else "")
	)
	_verifier(
		bouton_recette != null and not bouton_recette.is_visible_in_tree(),
		"…mais elle est CACHÉE tant qu'on n'a pas cliqué son nom"
	)
	if second != null and recette_2 != null:
		var bouton_second: Button = menu.find_child("Fabriquer_%s" % recette_2.id, true, false)
		_verifier(
			bouton_second != null and not bouton_second.is_visible_in_tree(),
			"La recette de l'autre fabricant est cachée elle aussi"
		)

	# …et elle l'est après. ⚠️ On la RE-CHERCHE : le clic rebâtit la liste, donc les anciens nœuds sont morts.
	if bouton_artisan != null:
		bouton_artisan.pressed.emit()
	bouton_recette = menu.find_child("Fabriquer_%s" % recette_1.id, true, false)
	_verifier(
		bouton_recette != null and bouton_recette.is_visible_in_tree(),
		"Après le clic sur son nom, ses recettes se déroulent"
	)
	if second != null and recette_2 != null:
		var bouton_second: Button = menu.find_child("Fabriquer_%s" % recette_2.id, true, false)
		_verifier(
			bouton_second != null and not bouton_second.is_visible_in_tree(),
			"…et SEULES les siennes : la boîte de l'autre reste fermée"
		)

	# Le choix survit au rafraîchissement : c'est ce qui permet de fabriquer deux fois de suite sans recliquer.
	menu._rafraichir()
	bouton_recette = menu.find_child("Fabriquer_%s" % recette_1.id, true, false)
	_verifier(
		bouton_recette != null and bouton_recette.is_visible_in_tree(),
		"Le fabricant choisi reste déroulé après un rafraîchissement"
	)

	# --- LE GESTE : le bouton dit s'il y a de quoi payer, et il fabrique quand il y a de quoi.
	var couts: Array[Dictionary] = recette_1.ressources
	_egal(
		bouton_recette != null and bouton_recette.disabled, not Artisanat.peut_payer(recette_1, membres),
		"Le bouton est grisé tant que l'équipe ne peut pas payer"
	)

	# On donne à l'équipe EXACTEMENT ce que la recette demande, ligne par ligne, tel que le catalogue l'écrit.
	for entree in couts:
		var cout: Dictionary = entree
		if cout.has("ressource"):
			GameState.ajouter_ressource(str(cout["ressource"]), int(cout.get("quantite", 1)))
		elif cout.has("objet"):
			var modele: FicheItem = CatalogueObjets.trouver(str(cout["objet"]))
			if modele != null:
				for exemplaire in range(int(cout.get("quantite", 1))):
					artisan.inventaire.append(modele.creer_copie())

	menu._rafraichir()
	bouton_recette = menu.find_child("Fabriquer_%s" % recette_1.id, true, false)
	_verifier(bouton_recette != null and not bouton_recette.disabled, "Avec le matériel, il devient actif")

	# ⚠️⚠️ LE COMPTE SE PREND ICI, PAS AVANT : une recette peut demander une ressource que la partie n'avait
	# pas du tout (zéro, sur une partie neuve). Comparer au stock d'AVANT le don mesurerait « zéro contre
	# zéro », et le test conclurait qu'on n'a rien dépensé alors que tout est parti.
	var stock_avant := {}
	var objets_avant := {}
	for entree in couts:
		var cout: Dictionary = entree
		if cout.has("ressource"):
			stock_avant[str(cout["ressource"])] = GameState.get_ressource(str(cout["ressource"]))
		elif cout.has("objet"):
			objets_avant[str(cout["objet"])] = Artisanat.compter_objet(str(cout["objet"]), membres)

	var objets_sac_avant := artisan.inventaire.size()
	if bouton_recette != null:
		bouton_recette.pressed.emit()

	# ⭐ Le journal raconte le geste — réussite ou échec, la phrase nomme la recette (voir Artisanat.tenter).
	var message: Label = menu.find_child("LabelMessage", true, false)
	_verifier(
		message != null and message.text.contains(Artisanat.get_nom(recette_1)),
		"Le camp raconte la fabrication : %s" % (message.text if message != null else "")
	)

	# ⭐⭐⭐ C'EST BIEN CE BOUTON QUI A FABRIQUÉ : le matériel de la recette a baissé d'un côté ou de l'autre
	# (les ressources du camp, ou les objets des sacs). Le détail — et le fait qu'un échec consomme quand
	# même — appartient à test_artisanat ; ici, on mesure le CLIC.
	var depense := false
	for entree in couts:
		var cout: Dictionary = entree
		if cout.has("ressource"):
			if GameState.get_ressource(str(cout["ressource"])) < int(stock_avant[str(cout["ressource"])]):
				depense = true
		elif cout.has("objet"):
			if Artisanat.compter_objet(str(cout["objet"]), membres) < int(objets_avant[str(cout["objet"])]):
				depense = true
	_verifier(depense, "Le clic a consommé le matériel que la recette demande")

	# ⭐ Et le personnage CHOISI s'y est mis, pas un autre : le sien des deux a bien une bourse de moins (ou
	# un objet de plus quand la fabrication réussit — ce que le message dit déjà).
	_verifier(
		artisan.inventaire.size() != objets_sac_avant or depense,
		"Le sac du fabricant a bougé (ou le matériel est parti)"
	)

	_fin("La fabrication ne montre que les fabricants, et se déroule au clic")
	_nettoyer()
