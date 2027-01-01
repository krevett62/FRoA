extends Node
## L'écran de mise au point des combats (Scenes/Debug/combat_debug.tscn) : il doit proposer les
## deux systèmes, les ressources jouables, les rencontres du classeur, et savoir préparer un essai
## sans jamais toucher à la partie en cours (ni au slot de sauvegarde).

const CHEMIN := "res://Scenes/Debug/combat_debug.tscn"


func test_l_ecran_se_construit() -> void:
	_debut("L'écran propose les règles, les personnages, les monstres et les rencontres")
	var ecran := _ecran()

	_verifier(ecran._choix_systeme.item_count >= 2, "Les deux systèmes de règles sont proposés")
	_egal(ecran._choix_joueur.size(), 6, "Six emplacements d'équipe")
	_egal(ecran._choix_monstre.size(), 5, "Cinq emplacements de monstres")

	var joueurs := 0
	for liste in ecran._choix_joueur:
		joueurs = maxi(joueurs, liste.item_count - 1)
	_verifier(joueurs > 0, "Au moins un personnage jouable est proposé")
	_verifier(
		ecran._choix_monstre[0].item_count > 1,
		"Des monstres sont proposés pour le système de la partie"
	)
	_verifier(ecran._choix_table.item_count > 1, "Les tables de rencontres sont proposées")
	_verifier(ecran._choix_entree.item_count > 1, "Les rencontres de la table choisie sont listées")

	ecran.queue_free()
	_fin("L'écran se construit et se garnit tout seul")


func test_une_rencontre_garnit_les_emplacements() -> void:
	_debut("Choisir une rencontre du classeur garnit les cinq emplacements et suit son système")
	var ecran := _ecran()

	# ⭐⭐⭐ LE SYSTÈME SE CHOISIT, IL NE SE DEVINE PLUS (21 déc. 2026) : l'arène ouvre désormais sur la configuration DU
	# JEU (demande de l'auteur : « c'est la configuration que l'arène devrait charger en défaut vu que c'est celle par
	# défaut du jeu actuel ») — et celle du jeu n'est pas forcément celle du classeur. La table éprouvée ici vit avec le
	# d100, donc on sélectionne ce système-là : PAR SA VALEUR, jamais par un nom de fichier.
	for i in range(ecran._choix_systeme.item_count):
		if int(ecran._choix_systeme.get_item_metadata(i)) == GameConstants.SystemeRegles.D100:
			ecran._choix_systeme.selected = i
			ecran._sur_systeme_change(i)
			break

	var index := -1
	for i in range(ecran._choix_table.item_count):
		if ecran._choix_table.get_item_text(i).contains("rencontres_classeur"):
			index = i
	_verifier(index >= 0, "La table de rencontres du classeur est proposée")

	ecran._choix_table.selected = index
	ecran._remplir_entrees()
	_verifier(ecran._choix_entree.item_count > 2, "Ses rencontres sont listées")

	ecran._sur_entree_choisie(1) # la première rencontre de la table
	var garnis := 0
	for liste in ecran._choix_monstre:
		if not str(liste.get_item_metadata(liste.selected)).is_empty():
			garnis += 1
	_verifier(garnis > 0, "Au moins un emplacement est garni (chaque groupe a sa quantité)")
	_egal(
		int(ecran._choix_systeme.get_item_metadata(ecran._choix_systeme.selected)),
		GameConstants.SystemeRegles.D100,
		"Charger une rencontre du classeur bascule sur le d100"
	)
	_verifier(ecran._message.text.contains("Rencontre chargée"), "L'écran le dit")

	ecran.queue_free()
	_fin("Une rencontre garnit les emplacements, avec son système")


func test_l_arene_se_rappelle_ses_choix() -> void:
	_debut("L'arène se rappelle ses choix quand on revient d'un essai")
	var arene: GDScript = load("res://Scenes/Debug/combat_debug.gd")
	# On part d'une ardoise vierge : la mémoire est PARTAGÉE et survit aux scènes — c'est tout son
	# intérêt — mais les autres essais de ce fichier l'ont remplie.
	arene.oublier_les_choix()

	var premier := _ecran()
	premier._choix_joueur[0].selected = 1
	premier._niveaux_joueur[0].value = 5
	premier._choix_monstre[0].selected = 1
	premier._quantites[0].value = 4
	premier._niveaux_monstre[0].value = 7
	var chemin_joueur: String = str(premier._choix_joueur[0].get_item_metadata(1))
	var chemin_monstre: String = str(premier._choix_monstre[0].get_item_metadata(1))
	_verifier(
		not chemin_joueur.is_empty() and not chemin_monstre.is_empty(),
		"Les deux fiches choisies ont bien un chemin"
	)

	# On range en quittant l'écran : c'est exactement ce que fait l'arène pour lancer un essai.
	premier.memoriser_les_choix()
	remove_child(premier)
	premier.free()

	# Un écran tout neuf, c'est ce qui se passe au retour du combat.
	var second := _ecran()
	var joueur_repris := ""
	if second._choix_joueur[0].selected >= 0:
		joueur_repris = str(second._choix_joueur[0].get_item_metadata(second._choix_joueur[0].selected))
	var monstre_repris := ""
	if second._choix_monstre[0].selected >= 0:
		monstre_repris = str(second._choix_monstre[0].get_item_metadata(second._choix_monstre[0].selected))
	_egal(joueur_repris, chemin_joueur, "Le héros du premier emplacement est repris")
	_egal(int(second._niveaux_joueur[0].value), 5, "Son niveau aussi")
	_egal(monstre_repris, chemin_monstre, "Le monstre du premier emplacement est repris")
	_egal(int(second._quantites[0].value), 4, "Sa quantité aussi")
	_egal(int(second._niveaux_monstre[0].value), 7, "Et son niveau")

	arene.oublier_les_choix()
	remove_child(second)
	second.free()
	_fin("L'arène garde ses choix d'un passage à l'autre")


func test_l_essai_ne_touche_pas_a_la_partie() -> void:
	_debut("Préparer un essai donne une équipe et une rencontre, sans toucher à la partie")
	var ecran := _ecran()

	var systeme_du_projet: int = GameState.systeme_de_regles
	var slot_du_projet: int = GameState.slot_actuel
	GameState.slot_actuel = 3 # une partie « en cours » à ne pas abîmer

	# Un personnage, un monstre.
	ecran._choix_joueur[0].selected = 1
	ecran._choix_monstre[0].selected = 1
	ecran._quantites[0].value = 3

	_verifier(ecran.preparer_l_essai(), "L'essai se prépare")
	_egal(GameState.slot_actuel, GameState.SLOT_AUCUN, "L'essai ne vise aucun slot de sauvegarde")
	_egal(GameState.equipe_active.membres.size(), 1, "L'équipe d'essai a son personnage")
	_egal(GameState.rencontre_en_cours.size(), 1, "La rencontre d'essai a son groupe")
	_egal(
		int(GameState.rencontre_en_cours[0]["quantite"]), 3,
		"La quantité choisie est conservée"
	)
	_verifier(
		GameState.rencontre_en_cours[0]["fiche"] is FicheEntite,
		"Le groupe porte bien une fiche de monstre"
	)

	# Le retour de combat rend à la partie ce que l'essai lui avait emprunté.
	ecran._restituer()
	_egal(GameState.slot_actuel, 3, "Le slot de la partie est rendu")
	GameState.slot_actuel = slot_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles

	ecran.queue_free()
	_fin("L'essai se prépare et se range")


func test_un_essai_ne_laisse_pas_son_systeme_a_la_partie() -> void:
	_debut("Le système de règles de la partie survit à un essai fait dans l'autre système")
	var depart: int = GameState.systeme_de_regles
	var autre: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D100
	if depart == autre:
		autre = GameConstants.SystemeRegles.D20

	# 1. Le sélecteur ÉCRIT le système de la partie : c'est ainsi que la fiche d'entité, les
	#    monstres proposés et les règles basculent d'un coup.
	var ecran := _ecran()
	var index := -1
	for i in range(ecran._choix_systeme.item_count):
		if int(ecran._choix_systeme.get_item_metadata(i)) == autre:
			index = i
	_verifier(index >= 0, "L'autre système est proposé par le sélecteur")
	ecran._sur_systeme_change(index)
	_egal(GameState.systeme_de_regles, autre, "Le sélecteur change bien le système de la partie")

	# 2. On quitte l'arène pour de bon (retour au hub) : la partie retrouve le sien, même sans
	#    avoir lancé d'essai — sinon le prochain enregistrement le figerait dans la sauvegarde.
	remove_child(ecran)
	ecran.free()
	_egal(GameState.systeme_de_regles, depart, "En quittant l'arène, la partie a retrouvé son système")

	# 3. Le chemin normal : le sélecteur a changé le système, on lance l'essai, et le retour de
	#    combat rend à la partie ce que l'essai lui avait emprunté.
	var retour := _ecran()
	# Comme le fait le widget : il met `selected` à jour AVANT d'émettre son signal, et
	# preparer_l_essai relit la valeur de l'option sélectionnée.
	retour._choix_systeme.selected = index
	retour._sur_systeme_change(index)
	GameState.slot_actuel = 3 # une partie « en cours » à ne pas abîmer
	retour._choix_joueur[0].selected = 1
	retour._choix_monstre[0].selected = 1
	_verifier(retour.preparer_l_essai(), "L'essai se prépare dans l'autre système")
	_egal(GameState.systeme_de_regles, autre, "L'essai tourne bien dans l'autre système")
	retour._restituer()
	_egal(GameState.systeme_de_regles, depart, "Le retour d'essai rend son système à la partie")
	_egal(GameState.slot_actuel, 3, "Et le slot de la partie aussi")
	GameState.slot_actuel = GameState.SLOT_AUCUN
	remove_child(retour)
	retour.free()
	_fin("Un essai ne laisse pas son système à la partie")


## ⚠️ LE LANCEMENT LUI-MÊME, et pas seulement _restituer : en partant vers le combat, l'arène est
## libérée, et _exit_tree doit LAISSER le système choisi à la partie. Le témoin est `_essai_en_cours`
## et non « l'équipe mise de côté n'est pas nulle » : une partie SANS équipe active (on ouvre l'arène
## depuis le menu, sans avoir chargé de partie) en met une nulle de côté, et le combat s'ouvrait
## alors en d20 quel que soit le mode choisi — impossible de tester le d100.
func test_un_essai_part_avec_le_systeme_choisi() -> void:
	_debut("Lancer un essai garde le système choisi, même sans équipe active")
	# ⚠️ L'arène peut se rappeler les choix d'un essai précédent (voir
	# test_l_arene_se_rappelle_ses_choix) : ici on interroge le SYSTÈME DE LA PARTIE, pas la mémoire
	# de l'outil. On part donc d'une ardoise vierge, sinon le sélecteur reviendrait sur le système
	# retenu au lieu de celui que la partie vient de retrouver.
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()

	var depart: int = GameState.systeme_de_regles
	var equipe_avant: PartyData = GameState.equipe_active
	var autre: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D100
	if depart == autre:
		autre = GameConstants.SystemeRegles.D20
	GameState.equipe_active = null # la partie n'est pas chargée : c'est le cas qui échouait

	var ecran := _ecran()
	var index := -1
	for i in range(ecran._choix_systeme.item_count):
		if int(ecran._choix_systeme.get_item_metadata(i)) == autre:
			index = i
	_verifier(index >= 0, "L'autre système est proposé par le sélecteur")
	ecran._choix_systeme.selected = index
	ecran._sur_systeme_change(index)
	ecran._choix_joueur[0].selected = 1
	ecran._choix_monstre[0].selected = 1
	_verifier(ecran.preparer_l_essai(), "L'essai se prépare")
	_egal(GameState.systeme_de_regles, autre, "Le mode choisi est écrit avant de partir")

	# LE CHANGEMENT DE SCÈNE : l'arène est libérée (son _exit_tree s'exécute), puis l'écran de
	# combat lit la partie. C'est ici que le système choisi se perdait.
	remove_child(ecran)
	ecran.free()
	_egal(GameState.systeme_de_regles, autre, "Le combat démarre dans le système CHOISI")
	var combat: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var regles: ReglesCombat = combat.call("_regles_de_la_partie")
	_verifier(
		(regles is ReglesD100) == (autre == GameConstants.SystemeRegles.D100),
		"…et ce sont ses règles qui décideront les jets (%s)" % regles.nom_du_systeme()
	)
	combat.free()

	# LE RETOUR DU COMBAT : l'arène relit dans le système de l'essai (c'est elle qui affiche les
	# fiches — voir _ecrire_le_systeme_de_l_ecran), la PARTIE garde le sien (c'est en SORTANT de
	# l'arène qu'elle le reprend, vérifié plus bas), et rien de l'essai ne traîne : la partie n'avait
	# aucune équipe active, elle n'en a toujours pas.
	var retour := _ecran()
	_egal(
		GameState.systeme_de_regles, autre,
		"L'arène relit dans le système du dernier essai tant qu'elle est ouverte"
	)
	_egal(GameState.equipe_active, null, "…et l'équipe d'essai ne reste pas active")
	_verifier(
		retour._choix_systeme.item_count >= 2,
		"L'arène se rebâtit au retour (%d système(s) proposé(s))" % retour._choix_systeme.item_count
	)
	# Le SÉLECTEUR, lui, revient sur ce que l'arène avait : c'est sa mémoire d'essai (voir
	# test_l_arene_se_rappelle_ses_choix), et c'est ce qui évite de tout resélectionner à chaque retour
	# de combat. Deux choses distinctes : la PARTIE garde son système (vérifié juste au-dessus), et
	# l'OUTIL se rappelle le sien.
	_egal(
		int(retour._choix_systeme.get_item_metadata(retour._choix_systeme.selected)), autre,
		"Le sélecteur reprend le système du dernier essai, pas celui de la partie"
	)

	GameState.equipe_active = equipe_avant
	remove_child(retour)
	retour.free()
	# ⭐ C'EST EN SORTANT DE L'ARÈNE que la partie reprend son système (voir _exit_tree) : l'essai ne
	# lui en laisse aucun.
	_egal(
		GameState.systeme_de_regles, depart,
		"En sortant de l'arène, la partie a retrouvé son système"
	)
	# ⚠️ ET LA MÉMOIRE EST EFFACÉE : elle est PARTAGÉE et survit aux scènes, et celle-ci retient un
	# essai en d100. Un test rend ce qu'il a emprunté — sinon les arènes des fichiers suivants
	# relisent dans CE système-là (l'arène lit le système qu'elle montre, voir
	# _ecrire_le_systeme_de_l_ecran).
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	_fin("Lancer un essai garde le système choisi, même sans équipe active")


## ==============================================================================

## L'ARÈNE AMÈNE CHAQUE EMPLACEMENT À SON NIVEAU : c'est ainsi qu'on regarde la variante « niveau
## 12 » du même monstre ou du même héros. Les classes de monstres (Minion, Élite, Champion, Boss)
## servent alors de vraies variations de puissance, sans écrire une seconde fiche.
func test_l_arene_a_des_niveaux() -> void:
	_debut("L'arène amène chaque emplacement au niveau demandé")

	var systeme_du_projet: int = GameState.systeme_de_regles
	var ecran := _ecran()
	_egal(ecran._niveaux_joueur.size(), 6, "Six sélecteurs de niveau côté héros")
	_egal(ecran._niveaux_monstre.size(), 5, "Cinq côté monstres")

	# Un héros : la fiche d'essai arrive au niveau demandé — et c'est une COPIE, la ressource du
	# projet ne bouge pas.
	ecran._choix_joueur[0].selected = 1
	ecran._niveaux_joueur[0].value = 4
	var joueurs: Array[FicheEntite] = ecran._joueurs_choisis()
	_egal(joueurs.size(), 1, "Un héros choisi")
	if not joueurs.is_empty():
		_egal(joueurs[0].level, 4, "…amené au niveau demandé")

	# ⚠️ …et c'est bien CE niveau que la FICHE de l'arène montre : le bouton « Fiche » ouvre la
	# même copie montée, jamais la ressource du roster (qui, elle, reste au niveau 1). Sans ça, le
	# sélecteur de niveau ne se voyait nulle part dans la fiche.
	var ressource: FicheEntite = load(str(
		ecran._choix_joueur[0].get_item_metadata(ecran._choix_joueur[0].selected)
	)) as FicheEntite
	ecran._sur_bouton_fiche(ecran._choix_joueur[0])
	var montree: FicheEntite = ecran.popup_fiche_perso.perso_actuel
	_verifier(montree != null, "Le bouton « Fiche » ouvre bien une fiche")
	if montree != null:
		_egal(montree.level, 4, "La fiche ouverte est au niveau demandé, elle aussi")
		_verifier(montree != ressource, "…et c'est une COPIE : le fichier du roster n'est pas touché")
	_egal(ressource.level, 1, "Le fichier du roster, lui, est resté au niveau 1")

	# Un monstre : pareil, sur sa copie.
	ecran._choix_monstre[0].selected = 1
	ecran._niveaux_monstre[0].value = 7
	var rencontre: Array[Dictionary] = ecran._rencontre_choisie()
	_egal(rencontre.size(), 1, "Un groupe de monstres choisi")
	if not rencontre.is_empty():
		var fiche: FicheEntite = rencontre[0].get("fiche")
		_verifier(fiche != null, "La rencontre porte bien sa fiche")
		if fiche != null:
			_egal(fiche.level, 7, "…amenée au niveau demandé")

	ecran._vider_monstres()
	_egal(int(ecran._niveaux_monstre[0].value), 1, "Vider les emplacements remet les niveaux à 1")

	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	remove_child(ecran)
	ecran.free()
	_fin("L'arène amène chaque emplacement au niveau demandé")


## ⭐⭐⭐ LE MODE DE L'ESSAI VIENT DE LA CONFIGURATION (21 déc. 2026, décision de l'auteur : « on élimine la case à
## cocher ; dans le fichier de configuration on lit à la place d'un bool un enum »).
##
## ⚠️⚠️ CE QUI COMPTE N'EST PAS QUE L'ARÈNE MONTRE LE MODE, MAIS QUE LE CHOIX ARRIVE JUSQU'À L'ÉCRAN DE COMBAT :
## l'essai interroge donc la question que `GameState.lancer_combat` posera vraiment,
## `ConfigurationPartie.ecran_de_combat()`, et jamais un drapeau interne. ⭐ Et il vérifie la promesse inverse : en
## quittant, la PARTIE retrouve ce que l'essai avait mis de côté — un essai ne laisse pas le joueur ailleurs.
##
## ⚠️ On demande le CONTRAIRE de ce que la configuration porte : si le mode ne faisait rien, l'écran ne changerait pas.
## ⚠️⚠️ ET ON PASSE PAR `get(...)` plutôt que par les membres : sur un écran d'une autre version, l'essai rougit sur
## une VÉRIFICATION (ce qu'on veut lire) au lieu de mourir sur un « Invalid access » (ce qui ne dit rien).
func test_le_mode_de_l_essai_vient_de_la_configuration() -> void:
	var titre := "Le mode de l'essai vient de la configuration, et la partie retrouve le sien en quittant"
	_debut(titre)
	var ecran := _ecran()

	_verifier(ecran.get("_case_plateau") == null, "L'arène n'a plus de case à cocher")
	_verifier(ecran.get("_etiquette_mode") != null, "…elle ANNONCE le mode, à la place")

	var configuration := ConfigurationPartie.get_active()
	_verifier(configuration != null, "Une configuration est active")
	if configuration != null:
		# 1. LE MODE DE LA CONFIGURATION : l'essai le pose, et le rend.
		var avant: int = configuration.mode_de_combat
		var autre: int = (
			GameConstants.ModeDeCombat.CLASSIQUE
			if configuration.mode_effectif() != GameConstants.ModeDeCombat.CLASSIQUE
			else GameConstants.ModeDeCombat.TACTIQUE
		)
		configuration.mode_de_combat = autre
		ecran._mettre_de_cote()
		_egal(
			configuration.ecran_de_combat(),
			GameConstants.ecran_de_combat(autre),
			"Le combat de l'essai s'ouvre sur l'écran du mode de la configuration"
		)
		ecran._restituer()
		_egal(
			configuration.mode_de_combat, autre,
			"…et la partie retrouve ce que l'essai avait mis de côté"
		)

		# 2. ⭐⭐ ET UNE MISSION IMPOSE LE STRATÉGIQUE (21 déc. 2026) : elle EST stratégique, donc l'essai qui en joue
		# une la joue dans ce mode-là, quelle que soit la configuration. ⚠️ L'essai se contente d'une entrée de plus
		# dans le sélecteur : la RÈGLE du mode ne lit pas le fichier de la mission, elle lit le CHOIX.
		var choix_mission: Variant = ecran.get("_choix_mission")
		if choix_mission != null:
			choix_mission.add_item("(mission d'essai)")
			choix_mission.set_item_metadata(
				choix_mission.item_count - 1, "res://Resources/Missions/essai.tres"
			)
			choix_mission.selected = choix_mission.item_count - 1
			configuration.mode_de_combat = GameConstants.ModeDeCombat.CLASSIQUE
			ecran._mettre_de_cote()
			_egal(
				configuration.ecran_de_combat(), GameConstants.BATTLE_SCREEN_TACTIQUE,
				"…et une mission impose le stratégique, même sur une configuration classique"
			)
			ecran._restituer()
			choix_mission.selected = 0

		configuration.mode_de_combat = avant

	ecran.queue_free()
	_fin(titre)


## ⭐⭐⭐ LES DEUX MODES À PLATEAU ONT LEURS DEUX LISTES (9 jan. 2027, demande de l'auteur : « dans l'arène de debug,
## maintenant plutôt que de lister mission/carte, on liste mission/ficheTerrainsCombat pour les deux modes
## (tactique/stratégique) »). Seul le CLASSIQUE, qui ne connaît ni plateau peint ni objectif, masque les deux listes.
## ⭐ ET LE MODE D'UNE FICHE TERRAIN S'IMPOSE : une fiche TACTIQUE joue sur la grille hexagonale, une fiche
## STRATÉGIQUE sur la grille carrée — dans les deux sens. Choisir un mode à la main écarte une fiche dont le mode
## diffère.
func test_les_menus_suivent_les_deux_modes_et_le_mode_des_fiches() -> void:
	var titre := "Les menus mission et fiche terrain suivent les deux modes, et la fiche impose son mode"
	_debut(titre)
	var arene: GDScript = load("res://Scenes/Debug/combat_debug.gd")
	arene.oublier_les_choix()

	# Deux fiches d'essai dans un dossier temporaire : l'une TACTIQUE, l'autre STRATÉGIQUE, la même taille muette
	# pour ne rien recopier du catalogue. `TerrainsDeCombat.dossier` est redirigé le temps de l'essai.
	var dossier := "user://test_tmp/arene_fiches_terrains"
	DirAccess.make_dir_recursive_absolute(dossier)
	var tactic := FicheTerrainCombat.new()
	tactic.id = "fiche_tactique_d_essai"
	tactic.nom = "Fiche tactique d'essai"
	tactic.mode = FicheTerrainCombat.Mode.TACTIQUE
	var chemin_tactic := dossier.path_join("tactique.tres")
	_egal(ResourceSaver.save(tactic, chemin_tactic), OK, "La fiche tactique d'essai s'écrit")
	var strategique := FicheTerrainCombat.new()
	strategique.id = "fiche_strategique_d_essai"
	strategique.nom = "Fiche strategique d'essai"
	strategique.mode = FicheTerrainCombat.Mode.STRATEGIQUE
	var chemin_strategique := dossier.path_join("strategique.tres")
	_egal(ResourceSaver.save(strategique, chemin_strategique), OK, "La fiche strategique d'essai s'écrit")
	var dossier_avant := TerrainsDeCombat.dossier
	TerrainsDeCombat.dossier = dossier

	var ecran := _ecran()
	_verifier(ecran._choix_terrain.item_count >= 3,
		"La liste des fiches terrain propose les deux fiches d'essai, en plus de « — aucune — »")
	_verifier(ecran._choix_terrain.item_count == 3, "…et rien d'autre : le dossier lu est bien celui de l'essai")

	# 1. En STRATÉGIQUE et en TACTIQUE, les deux listes sont là et ne montrent QUE leur mode.
	var ligne_avant: Variant = null
	for mode in [GameConstants.ModeDeCombat.STRATEGIQUE, GameConstants.ModeDeCombat.TACTIQUE]:
		arene.oublier_les_choix()
		TerrainsDeCombat.dossier = dossier
		if ecran.get_parent() != null:
			remove_child(ecran)
			ecran.free()
		ecran = _ecran()
		ecran._selectionner_valeur(ecran._choix_mode, mode)
		ecran._sur_mode_change(ecran._choix_mode.selected)
		_verifier(ecran._titre_mission.visible and ecran._choix_mission.visible,
			"Le menu MISSION se montre en mode %s" % GameConstants.nom_du_mode(mode))
		_verifier(ecran._titre_terrain.visible and ecran._choix_terrain.visible,
			"Le menu FICHE TERRAIN se montre en mode %s" % GameConstants.nom_du_mode(mode))
		# ⭐ LE FILTRE PAR MODE : chaque mode ne montre que sa fiche + « aucune » (soit 2 items), et la liste des
		# missions ne garde que les missions de ce mode (une mission sans terrain compte en stratégique).
		_egal(ecran._choix_terrain.item_count, 2,
			"En mode %s, la liste FICHE TERRAIN ne montre que les fiches de ce mode (+ « aucune »)"
			% GameConstants.nom_du_mode(mode))
		var trouvee := ""
		var autre := ""
		for i in range(1, ecran._choix_terrain.item_count):
			var chemin := str(ecran._choix_terrain.get_item_metadata(i))
			if chemin == chemin_tactic or chemin == chemin_strategique:
				trouvee = chemin
		if mode == GameConstants.ModeDeCombat.TACTIQUE:
			autre = chemin_strategique
		else:
			autre = chemin_tactic
		_egal(trouvee,
			chemin_tactic if mode == GameConstants.ModeDeCombat.TACTIQUE else chemin_strategique,
			"En mode %s, la liste FICHE TERRAIN montre la fiche de ce mode-là"
			% GameConstants.nom_du_mode(mode))
		_verifier(not autre.is_empty(), "La fiche de l'autre mode existe bien")
		for i in range(1, ecran._choix_terrain.item_count):
			_verifier(str(ecran._choix_terrain.get_item_metadata(i)) != autre,
				"…et pas celle de l'autre mode")
		for i in range(1, ecran._choix_mission.item_count):
			var mission_lue: FicheMission = ecran._charger_mission(
				str(ecran._choix_mission.get_item_metadata(i)))
			_verifier(mission_lue != null and ecran._mode_d_une_mission(mission_lue) == mode,
				"En mode %s, la liste MISSION ne montre que des missions de ce mode"
				% GameConstants.nom_du_mode(mode))

	# 2. Une fiche TACTIQUE choisie impose le mode TACTIQUE, et une fiche STRATÉGIQUE le mode STRATÉGIQUE.
	# On est resté en TACTIQUE après la boucle : la fiche tactique est dans la liste filtrée.
	var indice_tactic := -1
	for i in range(ecran._choix_terrain.item_count):
		if str(ecran._choix_terrain.get_item_metadata(i)) == chemin_tactic:
			indice_tactic = i
	_verifier(indice_tactic > 0, "La fiche tactique est dans la liste filtrée du mode TACTIQUE")
	if indice_tactic > 0:
		ecran._choix_terrain.selected = indice_tactic
		ecran._sur_terrain_change(indice_tactic)
		_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.TACTIQUE,
			"Une fiche TACTIQUE impose le mode TACTIQUE (grille hexagonale)")
		_egal(ecran._terrain_choisi, chemin_tactic, "…et elle reste la fiche choisie après le rebâtiment")
		_verifier(ecran._terrain_choisi.is_empty() == false, "La fiche terrain est retenue")
		_egal(ecran._choix_mission.selected, 0, "Une fiche seule est un combat de test : aucune mission")
		ecran.memoriser_les_choix()
		_egal(str(arene._memoire.get("terrain", "")), chemin_tactic,
			"La mémoire de l'arène retient la fiche terrain par son chemin")

		# 3. Choisir un mode à la main écarte la fiche dont le mode diffère — SANS rebâtir l'écran : la rangée
		# reste le même nœud, et la liste filtrée ne montre plus que les fiches du nouveau mode.
		ligne_avant = ecran._choix_joueur[0]
		ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
		ecran._sur_mode_change(ecran._choix_mode.selected)
		_verifier(not ecran._un_terrain_est_choisi(),
			"Changer de mode à la main écarte la fiche terrain qui imposait l'autre mode")
		_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.STRATEGIQUE,
			"…et le mode choisi s'applique")
		_verifier(ecran._choix_joueur[0] == ligne_avant and is_instance_valid(ligne_avant),
			"Changer de mode ne rebâtit pas l'écran : la rangée de l'équipe reste le même nœud")

		var indice_strategique := -1
		for i in range(ecran._choix_terrain.item_count):
			if str(ecran._choix_terrain.get_item_metadata(i)) == chemin_strategique:
				indice_strategique = i
		_verifier(indice_strategique > 0,
			"La fiche stratégique est dans la liste filtrée du mode STRATÉGIQUE")
		if indice_strategique > 0:
			ecran._choix_terrain.selected = indice_strategique
			ecran._sur_terrain_change(indice_strategique)
			_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.STRATEGIQUE,
				"Une fiche STRATÉGIQUE impose le mode STRATÉGIQUE (grille carrée)")

		# 4. Une mission qui porte une fiche TACTIQUE impose le mode de cette fiche : on repasse en TACTIQUE pour
		# que sa fiche soit dans la liste filtrée, puis on choisit la mission.
		ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.TACTIQUE)
		ecran._sur_mode_change(ecran._choix_mode.selected)
		var mission := FicheMission.new()
		mission.id = "mission_liee_d_essai"
		mission.terrain = load(chemin_tactic) as FicheTerrainCombat
		var chemin_mission := dossier.path_join("mission_liee.tres")
		_egal(ResourceSaver.save(mission, chemin_mission), OK, "La mission liée d'essai s'écrit")
		ecran._choix_mission.add_item("(mission liée d'essai)")
		ecran._choix_mission.set_item_metadata(ecran._choix_mission.item_count - 1, chemin_mission)
		ecran._choix_mission.selected = ecran._choix_mission.item_count - 1
		ecran._sur_mission_change(ecran._choix_mission.selected)
		_egal(ecran._terrain_choisi, chemin_tactic, "Choisir une mission pose sa fiche de terrain")
		_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.TACTIQUE,
			"Une mission imposée par sa fiche TACTIQUE joue en TACTIQUE")

		# Revenir en STRATÉGIQUE à la main écarte de nouveau la mission et la fiche tactiques.
		ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
		ecran._sur_mode_change(ecran._choix_mode.selected)
		_verifier(not ecran._un_terrain_est_choisi(), "…et la fiche tactique est écartée")
		_egal(ecran._le_mode_de_l_essai(), GameConstants.ModeDeCombat.STRATEGIQUE,
			"Le mode stratégique choisi à la main s'applique")

	# 5. En CLASSIQUE seulement, les deux listes s'effacent.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.CLASSIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	_verifier(not ecran._titre_mission.visible and not ecran._choix_mission.visible,
		"Le menu MISSION est masqué en classique")
	_verifier(not ecran._titre_terrain.visible and not ecran._choix_terrain.visible,
		"Le menu FICHE TERRAIN est masqué en classique")

	TerrainsDeCombat.dossier = dossier_avant
	arene.oublier_les_choix()
	remove_child(ecran)
	ecran.free()
	_fin(titre)


## ⭐⭐⭐ LE DÉFAUT QUE L'AUTEUR A VU (21 déc. 2026) : « après un combat en arène tout ne revient pas exactement comme
## c'était réglé : la liste des rencontres chargées est retournée sur celle du d100 alors que j'avais une config d20
## de chargée, et les monstres sélectionnés avaient changé dans la liste (comme décalés) ».
##
## ⚠️⚠️ LA CAUSE N'ÉTAIT PAS LA MÉMOIRE DE L'ARÈNE, QUI RETENAIT TOUT : c'est qu'en la reposant, on posait
## `_choix_systeme.selected` sans passer par la porte du changement de système. Or Godot n'émet PAS `item_selected`
## quand on écrit `selected` : la configuration de la PARTIE restait celle qu'un écran frais venait d'appliquer (le
## d100 du défaut), et les listes se garnissaient pour ELLE.
##
## ⭐ CE QUE L'ESSAI REGARDE, c'est donc la CONSÉQUENCE, et non un drapeau interne : la configuration active est
## celle qu'on avait, la table retenue est toujours proposée, et les fiches des emplacements sont retrouvées.
func test_le_retour_d_un_essai_rend_la_configuration_et_ses_listes() -> void:
	var titre := "Le retour d'un essai rend la configuration, ses rencontres et ses monstres"
	_debut(titre)
	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()

	# 1. Une arène, et l'on choisit une configuration EXPRÈS — celle du d20 si elle existe, c'est le cas de l'auteur.
	var premier := _ecran()
	var rang := -1
	for i in range(premier._choix_systeme.item_count):
		if int(premier._choix_systeme.get_item_metadata(i)) == GameConstants.SystemeRegles.D20:
			rang = i
			break
	_verifier(rang >= 0, "Une configuration d20 est proposée (celle de l'auteur)")
	if rang < 0:
		premier.queue_free()
		_fin(titre)
		return
	premier._sur_systeme_change(rang)
	var configuration_choisie := str(premier._chemin_de_la_configuration(rang))
	_verifier(not configuration_choisie.is_empty(), "La configuration choisie a un chemin")

	# ⭐ ET SA PREMIÈRE RENCONTRE, que l'on retiendra par son chemin : c'est elle qui revenait fausse.
	var table_choisie := ""
	if premier._choix_table.selected >= 0 and premier._choix_table.selected < premier._tables.size():
		table_choisie = premier._tables[premier._choix_table.selected].resource_path
	var monstre_choisi := ""
	if premier._choix_monstre[0].item_count > 1:
		premier._choix_monstre[0].selected = 1
		monstre_choisi = str(premier._choix_monstre[0].get_item_metadata(1))
	_verifier(not monstre_choisi.is_empty(), "Un monstre du d20 est proposé et choisi")

	# On quitte l'écran comme on le fait pour partir au combat (voir _exit_tree).
	premier.memoriser_les_choix()
	remove_child(premier)
	premier.free()

	# 2. LE RETOUR DU COMBAT : un écran tout neuf.
	var second := _ecran()
	_egal(
		str(second._chemin_de_la_configuration(second._choix_systeme.selected)), configuration_choisie,
		"La configuration de l'auteur est revenue dans le sélecteur"
	)
	# ⚠️⚠️ LA VRAIE MESURE : c'est la configuration ACTIVE qui décide quelles listes se garnissent. Sans la porte du
	# changement de système, elle restait celle d'un écran frais et tout ce qui suit était faux.
	var active := ConfigurationPartie.get_active()
	_verifier(active != null, "Une configuration est active au retour")
	if active != null:
		_egal(
			active.resource_path, configuration_choisie,
			"…et c'est CELLE DE L'AUTEUR qui est active : ses listes se garnissent pour elle"
		)
	var table_revenue := ""
	if second._choix_table.selected >= 0 and second._choix_table.selected < second._tables.size():
		table_revenue = second._tables[second._choix_table.selected].resource_path
	_egal(table_revenue, table_choisie, "Sa table de rencontres est toujours proposée")
	var monstre_revenu := ""
	if second._choix_monstre[0].selected >= 0:
		monstre_revenu = str(second._choix_monstre[0].get_item_metadata(second._choix_monstre[0].selected))
	_egal(monstre_revenu, monstre_choisi, "…et son monstre est retrouvé, pas décalé")

	(load("res://Scenes/Debug/combat_debug.gd") as GDScript).oublier_les_choix()
	remove_child(second)
	second.free()
	_fin(titre)


## ⭐⭐⭐ L'ARÈNE EST UN OUTIL DE MISE AU POINT : les fiches de MONSTRES sont proposées dans les
## emplacements de gauche dans TOUS les modes de combat, pas seulement en TACTIQUE — on peut ainsi
## essayer un monstre côté joueur en stratégique ou en classique aussi. Une rangée garnie d'un monstre
## l'engage réellement, et le choix est retrouvé en mémoire même hors TACTIQUE.
func test_les_monstres_sont_proposes_et_engageables_dans_les_emplacements_joueurs_dans_tous_les_modes() -> void:
	var titre := "Les monstres sont proposés et engageables dans les emplacements des joueurs, dans tous les modes"
	_debut(titre)
	var arene: GDScript = load("res://Scenes/Debug/combat_debug.gd")
	arene.oublier_les_choix()
	var ecran := _ecran()
	_verifier(ecran._choix_monstre[0].item_count > 1,
		"Le catalogue de monstres du système propose au moins un monstre")
	var chemins_monstres: Array[String] = []
	for i in range(1, ecran._choix_monstre[0].item_count):
		chemins_monstres.append(str(ecran._choix_monstre[0].get_item_metadata(i)))
	if chemins_monstres.is_empty():
		remove_child(ecran)
		ecran.free()
		_fin(titre)
		return

	# 1. En STRATÉGIQUE déjà, les monstres sont dans les listes de gauche.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	var trouves_strategique := 0
	for chemin in chemins_monstres:
		for i in range(1, ecran._choix_joueur[0].item_count):
			if str(ecran._choix_joueur[0].get_item_metadata(i)) == chemin:
				trouves_strategique += 1
				break
	_egal(trouves_strategique, chemins_monstres.size(),
		"En stratégique, toutes les fiches de monstres du système sont proposées dans la colonne des joueurs")

	# 2. On choisit un monstre dans le premier emplacement de gauche et on l'engage en stratégique.
	var liste_joueur: OptionButton = ecran._choix_joueur[0] as OptionButton
	var index_monstre := -1
	for i in range(1, liste_joueur.item_count):
		if chemins_monstres.has(str(liste_joueur.get_item_metadata(i))):
			index_monstre = i
			break
	_verifier(index_monstre > 0, "Un monstre est sélectionnable dans l'emplacement du joueur en stratégique")
	if index_monstre <= 0:
		arene.oublier_les_choix()
		remove_child(ecran)
		ecran.free()
		_fin(titre)
		return
	var chemin_du_monstre := str(liste_joueur.get_item_metadata(index_monstre))
	liste_joueur.selected = index_monstre
	ecran._nombres_joueur[0].value = 1
	var choisis: Array[FicheEntite] = ecran._joueurs_choisis()
	_egal(choisis.size(), 1, "La rangée garnie donne une fiche")
	if not choisis.is_empty():
		_egal(choisis[0].nom, (load(chemin_du_monstre) as FicheEntite).nom,
			"Le monstre choisi est bien la fiche de la rangée")
	if ecran._choix_monstre[0].selected <= 0 and ecran._choix_monstre[0].item_count > 1:
		ecran._choix_monstre[0].selected = 1
	_verifier(not str(ecran._choix_monstre[0].get_item_metadata(
		ecran._choix_monstre[0].selected)).is_empty(), "Un monstre d'en face est choisi")
	var systeme_du_projet: int = GameState.systeme_de_regles
	var equipe_du_projet: PartyData = GameState.equipe_active
	var slot_du_projet: int = GameState.slot_actuel
	_verifier(ecran.preparer_l_essai(),
		"L'essai stratégique se prépare avec un monstre dans la colonne des joueurs")
	if GameState.equipe_active != null and not GameState.equipe_active.membres.is_empty() and not choisis.is_empty():
		var engage: FicheEntite = GameState.equipe_active.membres[0]
		_egal(engage.nom, choisis[0].nom, "Le combattant engagé est bien le monstre choisi")
	ecran._restituer()
	GameState.slot_actuel = slot_du_projet
	GameState.systeme_de_regles = systeme_du_projet as GameConstants.SystemeRegles
	GameState.equipe_active = equipe_du_projet

	# 3. En TACTIQUE, les monstres restent proposés et le choix du monstre est conservé ; le nombre
	# d'unité de la rangée suit la fiche.
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.TACTIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	_egal(str(ecran._choix_joueur[0].get_item_metadata(ecran._choix_joueur[0].selected)),
		chemin_du_monstre, "Le monstre choisi reste sélectionné après le passage en tactique")
	var nombre_voulu := 4
	ecran._nombres_joueur[0].value = nombre_voulu
	var choisis_tactique: Array[FicheEntite] = ecran._joueurs_choisis()
	_egal(choisis_tactique.size(), 1, "La rangée garnie donne une fiche en tactique")
	if not choisis_tactique.is_empty():
		_egal(choisis_tactique[0].nombre_dans_l_unite, nombre_voulu,
			"Le nombre d'unité de la rangée arrive sur la fiche du monstre en tactique")

	# 4. Retour en stratégique : les monstres restent dans la colonne des joueurs, et le choix est
	# retrouvé après un rebâtiment (la mémoire ne filtre plus selon le mode).
	ecran._selectionner_valeur(ecran._choix_mode, GameConstants.ModeDeCombat.STRATEGIQUE)
	ecran._sur_mode_change(ecran._choix_mode.selected)
	var restes := 0
	for i in range(1, ecran._choix_joueur[0].item_count):
		if chemins_monstres.has(str(ecran._choix_joueur[0].get_item_metadata(i))):
			restes += 1
	_egal(restes, chemins_monstres.size(),
		"En repassant en stratégique, les monstres restent dans les emplacements des joueurs")
	_egal(str(ecran._choix_joueur[0].get_item_metadata(ecran._choix_joueur[0].selected)),
		chemin_du_monstre, "Le monstre choisi reste sélectionné après le retour en stratégique")
	ecran.memoriser_les_choix()
	remove_child(ecran)
	ecran.free()
	var second := _ecran()
	_egal(str(second._choix_joueur[0].get_item_metadata(second._choix_joueur[0].selected)),
		chemin_du_monstre, "Le monstre de la colonne des joueurs est retrouvé en stratégique, pas effacé")

	arene.oublier_les_choix()
	remove_child(second)
	second.free()
	_fin(titre)


func _ecran() -> Control:
	var ecran: Control = (load(CHEMIN) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()


var echecs: Array[String] = []
