extends Node

## ⭐⭐ LES OUTILS DE DEBUG : le menu caché du jeu (GameConstants.DEBUG_ENABLED, touche F10) et la
## section des caractéristiques de l'Atelier de l'arène.
##
## ⚠️ Ce sont des OUTILS : ils ne touchent à rien d'une partie. Ces tests le vérifient aussi — le menu
## ne fait rien tant qu'on ne l'ouvre pas, et l'Atelier n'écrit que sur la fiche qu'on lui donne,
## jamais dans les ressources du projet.
##
## ⚠️ Aucune scène n'est changée : on appelle l'état (`GameState.teleporter_equipe`) et on lit ce qu'il
## laisse. Les boutons de téléport du menu font exactement cet appel, plus le changement de scène.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


func _isoler() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test outils"
	GameState.site_actuel = DefinitionsSites.get_site("cendregarde")
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _une_equipe() -> PartyData:
	var equipe := GameState.creer_equipe("Les Cobayes")
	var fiche: FicheEntite = (
		load("res://Resources/Characters/Roster_d20/fighter1.tres") as FicheEntite
	).duplicate()
	fiche.nom = "Cobaye"
	GameState.guilde_personnages.append(fiche)
	GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.definir_site_equipe(equipe, DefinitionsSites.get_site("cendregarde"))
	return equipe


## Un bouton du menu, par le texte qu'il affiche : le panneau se construit à la volée.
func _bouton_du_menu(noeud: Node, texte: String) -> Button:
	for enfant in noeud.find_children("*", "Button", true, false):
		var bouton := enfant as Button
		if bouton != null and bouton.text == texte:
			return bouton
	return null


## ==============================================================================
## 1. LE MENU DE DEBUG
## ==============================================================================

func test_le_menu_de_debug() -> void:
	_debut("Le menu de debug propose l'atelier et le téléport")

	_verifier(
		GameConstants.DEBUG_ENABLED,
		"Le menu est activé par la constante (GameConstants.DEBUG_ENABLED)"
	)

	_isoler()
	var equipe := _une_equipe()
	var menu: Node = (load("res://Scenes/Debug/menu_debug.gd") as GDScript).new()
	add_child(menu)

	var panneau: Control = menu.get("_panneau")
	_verifier(panneau != null, "Le menu se construit quand la constante l'autorise")
	if panneau == null:
		remove_child(menu)
		menu.free()
		_fin("Le menu de debug propose l'atelier et le téléport")
		return

	_verifier(not panneau.visible, "…et il reste CACHÉ : il n'occupe pas l'écran tant qu'on n'y va pas")

	menu.call("_basculer", true)
	_verifier(panneau.visible, "F10 (ou le même appel) l'ouvre")
	# ⭐ PLUS DE BOUTONS « FICHE » (demande de l'auteur, 7 déc. 2026) : « j'ai déjà accès aux fiches de
	# personnage de façon standard », le menu ne garde que ce que le jeu ne donne pas — pour l'alléger.
	_verifier(
		_bouton_du_menu(menu, "Fiche de Cobaye") == null,
		"…et il ne propose PAS la fiche du personnage : elle s'ouvre normalement dans le jeu"
	)
	# ⭐⭐ ET L'ATELIER DU COMBATTANT, SUR LA VRAIE FICHE — demande de l'auteur : « dans le menu debug en
	# jeu (F10) il me donne les fiches de personnage et pas l'éditeur de combattant, je ne peux donc rien
	# modifier si nécessaire en test ». C'est l'outil qui règle ce qu'aucun écran de jeu ne règle (RM,
	# dissimulation, IA, poids des pouvoirs) — il doit donc être là, et il doit porter la fiche DU JEU.
	_verifier(
		_bouton_du_menu(menu, "Atelier — régler Cobaye") != null,
		"…et l'Atelier du combattant, à côté de la fiche"
	)
	menu.call("_ouvrir_l_atelier", equipe.membres[0])
	var atelier: EditeurCombattant = menu.get("_atelier_ouvert") as EditeurCombattant
	_verifier(atelier != null, "L'Atelier s'ouvre depuis le menu")
	if atelier != null:
		_verifier(atelier.visible, "…et il est visible, prêt à régler")
		_verifier(
			atelier.get("_fiche") == equipe.membres[0],
			"…sur la fiche DE LA PARTIE, pas sur une copie : le prochain combat partira avec le réglage"
		)
		_verifier(
			atelier.get_parent() == menu,
			"…posée sur le menu, donc par-dessus la scène en cours (combat compris)"
		)
		# ⚠️ Le panneau se referme en l'ouvrant (l'atelier est large et centré) : c'est voulu, et c'est
		# mesuré ici pour que la raison ne se perde pas.
		_verifier(not panneau.visible, "…et le panneau se referme, pour ne pas se superposer à lui")
	# ⭐⭐ CHAQUE LIEU A SA PORTE, MAIS PAS DE LA MÊME FAÇON (demande de l'auteur : « le top serait même
	# de pouvoir choisir entre "entrée" ou alors des coordonnées (x, y, étage) ») : une ville se
	# téléporte telle quelle, un DONJON demande par où l'on entre — et c'est tout l'intérêt, puisque
	# c'est ce qui ouvre vraiment un niveau au lieu de poser l'équipe devant.
	for site in DefinitionsSites.get_tous():
		if site.est_un_donjon():
			var etages := site.get_etages()
			_verifier(
				_bouton_du_menu(menu, "  Entrée — %s" % etages[0].nom_affiche) != null,
				"Il propose l'ENTRÉE de %s" % site.nom
			)
			_verifier(
				_bouton_du_menu(menu, "  Aller à (x, y, étage)") != null,
				"…ou des COORDONNÉES (x, y, étage) chez %s" % site.nom
			)
		else:
			_verifier(
				_bouton_du_menu(menu, "%s (%s)" % [site.nom, site.get_type_texte()]) != null,
				"Il propose d'aller à %s" % site.nom
			)
	_verifier(_bouton_du_menu(menu, "Carte du monde") != null, "…et la carte du monde")

	# ⚠️ `_ouvrir_la_fiche` ET LA FICHE DE PERSONNAGE DU MENU ONT ÉTÉ RETIRÉS (nettoyage du 10 déc. 2026) :
	# l'auteur a fait enlever les boutons « Fiche » (voir _rafraichir : « j'ai déjà accès aux fiches de
	# personnage de façon standard »), et plus rien — ni le jeu, ni ce test — n'appelait cette fonction.
	# Ce qui compte aujourd'hui est vérifié juste au-dessus : l'ATELIER, posé sur le menu et sur la fiche
	# de la PARTIE.

	menu.call("_basculer", false)
	_verifier(not panneau.visible, "Et il se referme")
	remove_child(menu)
	menu.free()

	_fin("Le menu de debug propose l'atelier et le téléport")


## ==============================================================================
## 1bis. LES RESSOURCES DE LA PARTIE SE RÈGLENT DEPUIS LE MENU
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur (8 déc. 2026) : « avec le debug tu pourrais faire en sorte que je puisse régler
## les "ressources" à ma disposition pour tester le crafting ? ».
##
## ⚠️⚠️ CE TEST MESURE PAR LE CONTRÔLE, PAS PAR UNE FONCTION — la règle de ce fichier (voir le test de la
## RM) : c'est le compteur que l'auteur tourne, et c'est lui qui doit écrire la partie.
## ⭐ ET IL LIT LE CATALOGUE : un compteur par fiche de `Ressources`, jamais une liste
## écrite ici — l'auteur ajoute une ressource, ce test suit tout seul.
func test_les_ressources_se_reglent_dans_le_menu() -> void:
	_debut("Le menu de debug règle les ressources de la partie")

	if not GameConstants.DEBUG_ENABLED:
		_fin("Le menu de debug règle les ressources de la partie")
		return

	_isoler()
	var menu: Node = (load("res://Scenes/Debug/menu_debug.gd") as GDScript).new()
	add_child(menu)
	menu.call("_basculer", true)

	var catalogue := Ressources.get_toutes()
	var regles := 0
	for fiche in catalogue:
		var cle := fiche.id
		var compte: SpinBox = menu.find_child("Ressource_%s" % cle, true, false)
		_verifier(compte != null, "Le menu propose un compteur pour « %s »" % cle)
		if compte == null:
			continue

		# ⭐⭐ ON TOURNE LE COMPTEUR, ET LA PARTIE DOIT SUIVRE : c'est l'outil, et c'est tout l'outil.
		var avant := GameState.get_ressource(cle)
		compte.value = float(avant) + 25.0
		_egal(
			GameState.get_ressource(cle), avant + 25,
			"Tourner le compteur de « %s » écrit dans la partie" % Ressources.get_nom(cle)
		)

		# ⚠️ ET IL NE PEUT PAS PASSER SOUS ZÉRO : le compteur l'interdit, donc une situation impossible
		# n'est pas atteignable depuis cet outil.
		compte.value = 0.0
		_egal(GameState.get_ressource(cle), 0, "…et remettre à zéro vide la réserve")
		_verifier(compte.min_value >= 0.0, "…sans pouvoir descendre plus bas")
		regles += 1

	_egal(regles, catalogue.size(), "Chaque ressource du catalogue a son compteur")

	menu.call("_basculer", false)
	remove_child(menu)
	menu.free()
	_fin("Le menu de debug règle les ressources de la partie")


## ==============================================================================
## 2. LE TÉLÉPORT DE L'ÉQUIPE (ce que font les boutons du menu)
## ==============================================================================

func test_le_teleport_de_l_equipe() -> void:
	_debut("Téléporter une équipe la pose vraiment quelque part")

	_isoler()
	var equipe := _une_equipe()
	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	var ville := DefinitionsSites.get_site("cendregarde")

	# Vers un DONJON : elle est « dedans », et c'est le donjon qui s'ouvre.
	_egal(
		GameState.teleporter_equipe(equipe, donjon),
		GameConstants.DUNGEON_SCENE,
		"Vers un donjon, on ouvre le donjon"
	)
	_egal(GameState.get_site_equipe(equipe).id, "cryptes_cendregarde", "…et l'équipe y est")
	_verifier(equipe.dans_donjon, "…marquée « dedans »")
	_verifier(not GameState.equipe_active_est_en_ville(), "…donc sans les services de la ville")

	# Vers une VILLE : elle RENTRE — c'est le geste qui la sort d'expédition.
	_egal(
		GameState.teleporter_equipe(equipe, ville),
		GameConstants.TOWN_HUB,
		"Vers une ville, on ouvre le hub"
	)
	_egal(equipe.dans_donjon, false, "…elle n'est plus « dedans »")
	_egal(equipe.statut, PartyData.Status.AUBERGE, "…et la voici à l'auberge : l'expédition est finie")
	# ⭐⭐ RENTRER DANS LA VILLE DE LA GUILDE LA DISBAND (l'auteur) : plus personne n'est joué, et ses
	# membres redeviennent des personnages de la guilde — c'est ainsi qu'ils retrouvent la ville.
	_egal(GameState.equipe_active, null, "…et elle n'est plus l'équipe jouée")
	_verifier(
		GameState.equipe_est_a_l_auberge(equipe),
		"…donc ses membres ont de nouveau droit aux services de la ville"
	)
	_verifier(
		GameState.get_equipes_a_l_auberge().has(equipe),
		"…et l'auberge les compte parmi les siens"
	)

	# ⭐⭐ DANS UN DONJON, À L'ÉTAGE ET À LA CASE VOULUS. C'est le défaut que l'auteur a signalé : le
	# téléport posait l'équipe devant le lieu SANS ouvrir le niveau. Ce que le donjon lit pour ouvrir
	# son étage, c'est `PartyData.map` — et le lieu affiché, `GameState.site_actuel`.
	var etages := donjon.get_etages()
	_verifier(not etages.is_empty(), "Le donjon de test déclare bien un étage")
	if not etages.is_empty():
		_egal(
			GameState.placer_equipe_dans_le_donjon(equipe, donjon, etages[0], Vector2i(3, 7)),
			GameConstants.DUNGEON_SCENE,
			"Le placement dans le donjon ouvre le donjon"
		)
		_egal(
			GameState.site_actuel.id,
			"cryptes_cendregarde",
			"…le lieu affiché suit, car le donjon y lit ses étages"
		)
		_egal(equipe.map, etages[0].resource_path, "…et l'ÉTAGE est rempli : c'est lui qui s'ouvre")
		_egal(equipe.position_donjon, Vector2i(3, 7), "…la case est celle demandée")
		_verifier(equipe.dans_donjon, "…et l'équipe est bien « dedans »")

		# L'ENTRÉE, elle, ne force aucune case : le donjon choisit son arrivée (Vector2i.ZERO).
		GameState.placer_equipe_dans_le_donjon(equipe, donjon, etages[0])
		_egal(equipe.position_donjon, Vector2i.ZERO, "L'entrée laisse le donjon choisir sa case d'arrivée")

	# Sans équipe ni lieu, rien ne se passe : pas de scène à ouvrir.
	_egal(GameState.teleporter_equipe(null, ville), "", "Sans équipe, on n'ouvre rien")
	_egal(GameState.teleporter_equipe(equipe, null), "", "Sans lieu, on n'ouvre rien")

	_fin("Téléporter une équipe la pose vraiment quelque part")


## ==============================================================================
## 3. L'ATELIER DE L'ARÈNE RÈGLE LES CARACTÉRISTIQUES
## ==============================================================================

func test_l_atelier_regle_les_caracteristiques() -> void:
	_debut("L'Atelier de l'arène règle les caractéristiques de base")

	_verifier(
		CreationPersonnage.get_stats_cles().size() >= 6,
		"Le jeu a ses six caractéristiques (%d)" % CreationPersonnage.get_stats_cles().size()
	)

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.force = 10
	perso.constitution = 12

	var atelier: EditeurCombattant = (
		load("res://Scenes/Debug/editeur_combattant.tscn") as PackedScene
	).instantiate() as EditeurCombattant
	add_child(atelier)
	atelier.ouvrir(perso, "Essai")

	# ⭐ La section existe, et elle vient EN TÊTE : c'est ce qui décide de tout le reste.
	var corps: VBoxContainer = atelier.get("_corps")
	_verifier(
		corps != null and _a_le_titre(corps, "CARACTÉRISTIQUES"),
		"L'Atelier a sa section CARACTÉRISTIQUES"
	)
	if corps != null:
		_verifier(
			_rang_du_titre(corps, "CARACTÉRISTIQUES") < _rang_du_titre(corps, "ÉQUIPEMENT"),
			"…et elle vient AVANT l'équipement : ce qui décide de tout se règle d'abord"
		)

	# Les six caractéristiques ont leurs deux boutons, et ils écrivent la BASE.
	var force_avant := perso.force
	atelier.call("_regler_caracteristique", "force", 1)
	_egal(perso.force, force_avant + 1, "Le « + » monte la base de force")
	atelier.call("_regler_caracteristique", "force", -1)
	_egal(perso.force, force_avant, "Le « − » la redescend")
	_verifier(
		_bouton_du_menu(atelier, "+") != null and _bouton_du_menu(atelier, "−") != null,
		"…et les deux boutons sont bien à l'écran"
	)

	# ⚠️ Le total suit la base : ce sont bien les caractéristiques de la fiche qu'on règle, pas un
	# nombre d'atelier à côté d'elle.
	atelier.call("_regler_caracteristique", "constitution", 4)
	_egal(perso.constitution, 16, "Régler la Constitution écrit sur la fiche")
	_egal(
		perso.get_modificateur("constitution"),
		3,
		"…et son modificateur suit (16 → +3)"
	)

	remove_child(atelier)
	atelier.free()
	_fin("L'Atelier de l'arène règle les caractéristiques de base")


## ==============================================================================
## 4. LA RÉSISTANCE MAGIQUE SE RÈGLE COMME LA DISSIMULATION
## ==============================================================================

## Demande de l'auteur : « peux-tu ajouter au même endroit que la dissimulation le réglage de la MR ? »
## C'est le même genre de valeur — un POURCENTAGE de chances de résister entièrement à un pouvoir — donc
## le même genre d'outil, posé à côté. Ce test le mesure PAR LE CONTRÔLE, pas par une fonction : c'est le
## compteur que l'auteur tourne, et c'est lui qui doit écrire la fiche.
func test_la_rm_se_regle_comme_la_dissimulation() -> void:
	_debut("L'Atelier règle la RM à côté de la dissimulation")

	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.mr = 20

	var atelier: EditeurCombattant = (
		load("res://Scenes/Debug/editeur_combattant.tscn") as PackedScene
	).instantiate() as EditeurCombattant
	add_child(atelier)
	atelier.ouvrir(perso, "Essai")

	var corps: VBoxContainer = atelier.get("_corps")
	_verifier(_a_le_titre(corps, "RÉSISTANCE MAGIQUE"), "L'Atelier a sa section RÉSISTANCE MAGIQUE")
	# ⭐ LES TROIS SE TOUCHENT, ET DANS L'ORDRE DES CHAMPS DE LA FICHE (17 déc. 2026 : la résistance aux
	# états est venue s'asseoir « juste après la mr, avant dissimulation »). La RM est la référence —
	# elle annule un SORT avant qu'il parte —, la résistance aux états annule un ÉTAT, et la
	# dissimulation est le pendant offensif : elle fait rater un COUP avant son jet.
	var rang_rm := _rang_du_titre(corps, "RÉSISTANCE MAGIQUE")
	var rang_etats := _rang_du_titre(corps, "RÉSISTANCE AUX ÉTATS")
	var rang_dis := _rang_du_titre(corps, "DISSIMULATION")
	_verifier(rang_rm >= 0 and rang_etats >= 0 and rang_dis >= 0,
		"…et les sections RÉSISTANCE AUX ÉTATS et DISSIMULATION sont là aussi")
	_verifier(rang_rm < rang_etats and rang_etats < rang_dis,
		"L'ordre est celui des champs de la fiche : RM, RM des états, dissimulation (%d → %d → %d)" % [
			rang_rm, rang_etats, rang_dis])
	_verifier(
		rang_dis - rang_rm <= 6,
		"…et les trois se touchent : c'est bien « le même endroit » (%d → %d)" % [rang_rm, rang_dis]
	)

	# ⭐ LE COMPTEUR ÉCRIT LA FICHE : on tourne le contrôle, comme l'auteur le fera.
	var boite := atelier.find_child("Mr", true, false) as SpinBox
	_verifier(boite != null, "Le compteur de RM est à l'écran")
	if boite != null:
		_egal(boite.value, 20.0, "…il part de la valeur de la fiche")
		boite.value = 45
		_egal(perso.mr, 45, "…et le tourner écrit la RM de la fiche")
	# ⭐ LA RÉSISTANCE AUX ÉTATS A LE SIEN, juste entre la RM et la dissimulation : même contrat, même
	# genre de valeur (un pourcentage), et le total qui se jette s'affiche à côté.
	var etats := atelier.find_child("StatutsResistance", true, false) as SpinBox
	_verifier(etats != null, "…et la résistance aux états a son compteur, entre les deux")
	if etats != null:
		etats.value = 35
		_egal(perso.statuts_resistance, 35, "…qui écrit la résistance aux états de la fiche")
		var amulette := FicheItem.new()
		amulette.nom = "Amulette d'essai"
		amulette.emplacement = GameConstants.SlotType.AMULETTE
		amulette.bonus_statuts_resistance = 25
		perso.equiper_item(amulette)
		_verifier(
			str(atelier.call("_texte_statuts_resistance")).contains("60"),
			"…et sa note annonce le TOTAL qui se jette : « %s »" % atelier.call("_texte_statuts_resistance")
		)
		perso.desequiper_slot(GameConstants.SlotType.AMULETTE)
	# La dissimulation suit le même contrat juste en dessous : c'est cette symétrie qui était demandée.
	var dis := atelier.find_child("Dissimulation", true, false) as SpinBox
	_verifier(dis != null, "…et la dissimulation a le sien, tout près")
	if dis != null:
		dis.value = 30
		_egal(perso.dissimulation, 30, "…qui écrit la dissimulation de la même façon")

	# ⭐⭐ CE QUI SE JETTE, C'EST LE TOTAL — la base, plus les objets, les états et les dons (c'est lui que
	# lit ReglesCombat.resister_par_rm). La note doit donc le suivre, comme celle de la dissimulation :
	# sans cela l'écran mentirait sur le chiffre qui compte vraiment.
	_verifier(
		str(atelier.call("_texte_mr")).contains("ne résiste jamais"),
		"Seule, la note explique le réglage : « %s »" % atelier.call("_texte_mr")
	)
	var talisman := FicheItem.new()
	talisman.nom = "Talisman d'essai"
	talisman.bonus_mr = 25
	perso.equipement[GameConstants.SlotType.TORSE] = talisman
	_egal(perso.get_stat_totale("mr"), 70, "Un objet équipé s'ajoute au total (45 + 25)")
	_verifier(
		str(atelier.call("_texte_mr")).contains("70"),
		"…et la note annonce le TOTAL qui se jette : « %s »" % atelier.call("_texte_mr")
	)

	remove_child(atelier)
	atelier.free()
	_fin("L'Atelier règle la RM à côté de la dissimulation")


## ==============================================================================
## 5. LE LECTEUR DE COORDONNÉES DE LA CARTE
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur (7 déc. 2026) : « je n'ai pas d'outil pour mesurer les coordonnées en pixel »,
## alors qu'il place ses villes et ses portes sur sa carte. L'outil est un RÉGLAGE du menu de debug
## (MenuDebug.montrer_les_coordonnees) et un LECTEUR sur la carte (worldmap).
##
## ⚠️ Ce qui compte ici, c'est la CONVERSION : le lecteur affiche la CASE hexagonale sous la souris (le même
## espace que `FicheSite.case_carte`, pour un lieu comme pour une route), et la conversion écran → carte →
## écran fait l'aller-retour. On le vérifie sur des points pris dans toute l'image, sans recopier aucune
## coordonnée du jeu.
func test_le_lecteur_de_coordonnees_de_la_carte() -> void:
	_debut("Le menu de debug donne les coordonnées de la carte")

	_isoler()
	_une_equipe()

	# 1. Le RÉGLAGE est dans le menu, et il vaut faux au départ : le jeu reste celui d'avant.
	var menu: Node = (load("res://Scenes/Debug/menu_debug.gd") as GDScript).new()
	add_child(menu)
	_verifier(
		menu.get("montrer_les_coordonnees") == false,
		"Le lecteur est FERMÉ au départ : la carte ne change pas tant qu'on ne l'ouvre pas"
	)
	menu.call("_basculer", true)
	var bascule := _bouton_du_menu(menu, "Afficher sous la souris")
	_verifier(bascule != null, "Le menu propose le lecteur de coordonnées")
	if bascule != null:
		bascule.button_pressed = true
		_verifier(
			menu.get("montrer_les_coordonnees") == true,
			"…et l'ouvrir allume le réglage que la carte lit"
		)
	menu.call("_basculer", false)
	remove_child(menu)
	menu.free()

	# 2. Le LECTEUR, sur la vraie carte.
	var carte: Control = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	var lecteur: Label = carte.get("lecteur") as Label
	_verifier(lecteur != null, "La carte a son lecteur de coordonnées")
	if lecteur != null:
		carte.call("_rafraichir_le_lecteur")
		_verifier(
			not lecteur.visible,
			"…qui reste caché tant que le réglage est fermé"
		)
		MenuDebug.montrer_les_coordonnees = true
		carte.call("_rafraichir_le_lecteur")
		_verifier(lecteur.visible, "…et qui s'affiche dès qu'on l'ouvre")
		MenuDebug.montrer_les_coordonnees = false

	# 3. LA CONVERSION : c'est elle qui fait que le nombre est le bon.
	var region: FicheRegion = carte.get("region") as FicheRegion
	_verifier(region != null, "La carte a sa région")
	if region != null:
		var taille := region.get_taille_carte()
		var zone := Vector2(1600, 900)
		for point in [Vector2.ZERO, taille, taille * 0.5, Vector2(taille.x, 0.0), Vector2(0.0, taille.y)]:
			var a_l_ecran: Vector2 = carte.call("get_position_ecran", point, zone)
			var retour: Vector2 = carte.call("get_position_sur_carte", a_l_ecran, zone)
			_verifier(
				retour.distance_to(point) < 0.01,
				"Le nombre affiché est celui du même espace que la fiche : %s → %s" % [point, retour]
			)
		# ⚠️ Hors de la carte (sous le panneau, par exemple), il n'y a pas de point à donner : on ne rend
		# pas un nombre faux pour autant — le lecteur reste dans les bornes de l'image.
		var dehors: Vector2 = carte.call("get_position_sur_carte", Vector2(-500, -500), zone)
		_verifier(
			dehors.x < 0.0 or dehors.y < 0.0,
			"Un point hors de la carte se lit hors de la carte, sans être ramené de force"
		)

	remove_child(carte)
	carte.free()
	_fin("Le menu de debug donne les coordonnées de la carte")


func _a_le_titre(corps: VBoxContainer, titre: String) -> bool:
	return _rang_du_titre(corps, titre) >= 0


## Le RANG du premier titre qui contient ce texte (dans l'ordre du corps), ou -1 : c'est ce qui permet
## de dire qu'une section vient AVANT une autre, au lieu de la chercher seulement.
func _rang_du_titre(corps: VBoxContainer, titre: String) -> int:
	var rang := 0
	for enfant in corps.get_children():
		var label := enfant as Label
		if label != null and label.text.contains(titre):
			return rang
		rang += 1
	return -1
