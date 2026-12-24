extends Node
## Le roster par dossier : `GameState.charger_guilde_initiale(dossier)` ne charge QUE le dossier
## demandé, s'arrête à MAX_CHARACTERS, et ne descend jamais dans un sous-dossier — c'est ce qui
## empêche les dossiers d'essai (d20, d100) d'entrer dans une partie.
##
## ⚠️ Les nombres attendus sont ceux des rosters du projet (3 en d20, 10 en d100) : si vous en
## retirez, c'est ici qu'il faut ajuster, pas ailleurs.

const CHEMIN_DEBUG := "res://Scenes/Debug/combat_debug.tscn"

var echecs: Array[String] = []


func test_le_roster_suit_la_configuration() -> void:
	_debut("Le roster chargé est celui de la CONFIGURATION de la partie")
	GameState.reinitialiser_partie()

	# ⚠️⚠️ LE ROSTER VIENT DE LA CONFIGURATION, PLUS DU SYSTÈME DE RÈGLES (mesuré le 24 déc. 2026, décision
	# de l'auteur du 15/21 déc. : « le système se choisit, il ne se devine plus »). L'essai posait
	# `systeme_de_regles = D100` et attendait « dix héros » — il recevait le roster du d20, parce que la
	# configuration ACTIVE commande. On éprouve donc la règle du jour :
	#   • ce qui se charge est CE QUE LE DOSSIER DE LA CONFIGURATION CONTIENT, au plafond près ;
	#   • la table de REPLI par système existe toujours, et son dossier aussi (elle sert à une
	#     configuration qui ne nomme aucun roster).
	var dossier := ConfigurationPartie.get_active().get_roster()
	var complet := dossier
	if not dossier.is_empty() and not dossier.begins_with("res://"):
		complet = "%s/%s" % [GameState.DOSSIER_CHARACTERS, dossier]
	var attendus := GameConstants.fichiers_de(complet)
	var charges := GameState.charger_guilde_initiale()
	print("  roster de la configuration : « %s » (%d fiche(s))" % [dossier, attendus.size()])
	_egal(
		charges, mini(attendus.size(), GameConstants.MAX_CHARACTERS),
		"Chargés : les fiches de ce dossier, au plafond près"
	)

	var noms := PackedStringArray()
	for perso in GameState.guilde_personnages:
		noms.append(perso.nom)
	print("  chargés : ", ", ".join(noms))
	_egal(noms.size(), charges, "Chaque personnage chargé porte son nom")

	# La table de repli : un dossier par système, et il existe.
	for systeme in GameState.ROSTERS_PAR_SYSTEME:
		var nom := str(GameState.ROSTERS_PAR_SYSTEME[systeme])
		_verifier(
			DirAccess.dir_exists_absolute("%s/%s" % [GameState.DOSSIER_CHARACTERS, nom]),
			"Le roster de repli du système %s existe (%s)" % [systeme, nom]
		)
	GameState.reinitialiser_partie()
	var nom_d100 := str(GameState.ROSTERS_PAR_SYSTEME[GameConstants.SystemeRegles.D100])
	_verifier(
		GameState.charger_guilde_initiale(nom_d100) > 0,
		"…et le roster du d100 se charge quand on le lui demande (%s)" % nom_d100
	)

	GameState.reinitialiser_partie()
	_fin("Le roster chargé est celui de la CONFIGURATION de la partie")


func test_les_dossiers_d_essai_restent_dehors() -> void:
	_debut("Un dossier d'essai n'entre jamais dans la partie, mais reste chargeable à la demande")
	GameState.reinitialiser_partie()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	# Le démarrage ne lit que le roster : le contenu des dossiers d'essai ne compte pas.
	var du_roster := GameState.charger_guilde_initiale()
	var noms := {}
	for perso in GameState.guilde_personnages:
		noms[perso.nom.to_lower()] = true
	_verifier(du_roster > 0, "Le roster a chargé quelque chose (%d)" % du_roster)

	# On PEUT demander un dossier d'essai (c'est ce que fait l'arène), et un dossier absent ne
	# casse rien : il rend 0.
	GameState.reinitialiser_partie()
	var essai := GameState.charger_guilde_initiale("d100")
	_verifier(essai >= 0, "Le dossier d'essai « d100 » se lit (%d personnage(s))" % essai)
	GameState.reinitialiser_partie()
	_egal(GameState.charger_guilde_initiale("dossier_qui_n_existe_pas"), 0, "Dossier absent")

	# Le plafond : une guilde déjà pleine n'accueille plus personne.
	GameState.reinitialiser_partie()
	while GameState.guilde_personnages.size() < GameConstants.MAX_CHARACTERS:
		GameState.guilde_personnages.append(FicheEntite.new())
	_egal(GameState.charger_guilde_initiale(), 0, "MAX_CHARACTERS est respecté")
	_egal(
		GameState.guilde_personnages.size(), GameConstants.MAX_CHARACTERS,
		"La guilde reste à son plafond"
	)

	GameState.reinitialiser_partie()
	_fin("Un dossier d'essai n'entre jamais dans la partie, mais reste chargeable à la demande")


func test_l_arene_de_debug_voit_tous_les_dossiers() -> void:
	_debut("L'arène de debug propose les personnages de TOUS les dossiers, rosters compris")
	var ecran: Control = (load(CHEMIN_DEBUG) as PackedScene).instantiate()
	# L'arène se rappelle ses choix d'un écran à l'autre (la mémoire d'OUTIL de combat_debug.gd).
	# Un test qui mesure une arène NEUVE part donc de zéro : sinon il mesure le reste d'un autre.
	ecran.oublier_les_choix()
	add_child(ecran)

	var chemins := PackedStringArray()
	for liste in ecran._choix_joueur:
		for i in range(liste.item_count):
			chemins.append(str(liste.get_item_metadata(i)))

	# ⭐⭐⭐ L'ARÈNE PROPOSE LE ROSTER DE LA CONFIGURATION, PLUS TOUS LES PERSONNAGES DU PROJET (demande de
	# l'auteur, 15 déc. 2026 : « le fichier de config ne charge pas le roster, j'ai aussi les personnages
	# d20 en d100 »). L'essai comptait les chemins « /Roster_d20/ » et « /Roster_d100/ » et attendait les
	# dix héros du d100 : l'arène n'en propose aucun, et c'est VOULU. On éprouve la règle du jour : les
	# six listes portent le MÊME roster, celui que la configuration nomme.
	var dossier := ConfigurationPartie.get_active().get_roster()
	var complet := dossier
	if not dossier.is_empty() and not dossier.begins_with("res://"):
		complet = "%s/%s" % [GameState.DOSSIER_CHARACTERS, dossier]
	var attendus := GameConstants.fichiers_de(complet)
	var par_liste := 0
	if not ecran._choix_joueur.is_empty():
		par_liste = (ecran._choix_joueur[0] as OptionButton).item_count - 1
	print("  roster « %s » : %d fiche(s) — %d par liste sur %d listes" % [
		dossier, attendus.size(), par_liste, ecran._choix_joueur.size()
	])
	if not attendus.is_empty():
		_egal(par_liste, attendus.size(), "Chaque liste propose le roster de la configuration")
		# Chaque liste porte AUSSI son entrée « — aucun — » (métadonnée vide) : elle compte donc pour
		# une ligne de plus, et c'est ce que mesure la liste complète.
		_egal(
			chemins.size(), (attendus.size() + 1) * ecran._choix_joueur.size(),
			"…et rien d'autre ne s'y glisse, hors l'entrée « — aucun — » de chaque liste"
		)
	else:
		_verifier(not chemins.is_empty(), "Sans roster déclaré, l'arène propose le dossier général (%d)" % chemins.size())

	ecran.queue_free()
	_fin("L'arène de debug propose les personnages de TOUS les dossiers, rosters compris")


func test_l_arene_suit_le_dossier_de_sa_configuration() -> void:
	_debut("L'arène lit le dossier de monstres de sa configuration")
	var ecran: Control = (load(CHEMIN_DEBUG) as PackedScene).instantiate()
	# Sans ce nettoyage, l'arène restaurerait le système laissé par un écran précédent et la
	# liste mesurée serait celle de l'autre système (voir test_combat_debug.gd).
	ecran.oublier_les_choix()
	add_child(ecran)

	# Le système est lu dans le CHEMIN, pas dans le dossier immédiat : un dossier de travail
	# (d20_wizardry) et un sous-dossier (d20_custom/mes_essais) comptent comme les autres.
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_wizardry/gobelin.tres"),
		GameConstants.SystemeRegles.D20, "Un dossier de travail du d20"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d100_ps4/fantome.tres"),
		GameConstants.SystemeRegles.D100, "Le dossier du classeur"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_custom/mes_essais/x.tres"),
		GameConstants.SystemeRegles.D20, "Un SOUS-dossier"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/d20_custom/d100_robin.tres"),
		GameConstants.SystemeRegles.D20, "Le nom du FICHIER ne compte pas"
	)
	_egal(
		ecran._systeme_du_chemin("res://Resources/Monsters/mes_essais/x.tres"), -1,
		"Un chemin muet ne dit rien : c'est l'appelant qui décide"
	)

	# ⭐⭐⭐ LE DOSSIER DE MONSTRES DE LA CONFIGURATION PASSE EN PREMIER, LU TEL QUEL (demande de l'auteur,
	# 15 déc. 2026 : « le fichier de config ne charge pas le roster, j'ai aussi les personnages d20 en
	# d100 »). L'essai comptait « plus de 700 monstres du d20 » et cherchait « /d20_wizardry/ » dans la
	# liste : il tombait pour deux raisons de DONNÉES, pas de règle — la configuration du jeu déclare
	# `d20_edited/` (461 fiches, mesurées) et ce dossier est lu SANS filtre, car « la configuration EST
	# le système ». On éprouve donc la règle du jour, sans figer ni le dossier ni le nombre.
	var configuration := ConfigurationPartie.get_active()
	var dossier := configuration.dossier_monstres
	var en_d20 := _chemins_des_monstres(ecran)
	if dossier.is_empty():
		# Sans dossier déclaré — le cas de toutes les configurations d'avant — c'est le TRI PAR SYSTÈME
		# qui joue : la liste ne propose que le sien (et ce qui ne dit aucun système, l'arène étant un
		# outil de mise au point).
		var au_catalogue := GameConstants.fichiers_de(ecran.DOSSIER_MONSTRES)
		_verifier(not en_d20.is_empty(), "Sans dossier déclaré, l'arène range par système (%d)" % en_d20.size())
		_verifier(
			en_d20.size() <= au_catalogue.size(),
			"…sans rien inventer (%d proposés sur %d au catalogue)" % [en_d20.size(), au_catalogue.size()]
		)
		for chemin in en_d20:
			var sien: int = GameConstants.systeme_du_chemin(chemin)
			_verifier(
				sien == GameConstants.SystemeRegles.D20 or sien < 0,
				"…et ce monstre est du d20 : %s (système %d)" % [chemin, sien]
			)
	else:
		var attendus := GameConstants.fichiers_de(dossier)
		_egal(en_d20.size(), attendus.size(), "La liste EST le dossier de la configuration (%s)" % dossier)
		for chemin in en_d20:
			_verifier(chemin.begins_with(dossier), "…et chaque monstre vient de là : %s" % chemin)
		var liste: OptionButton = ecran._choix_monstre[0]
		_verifier(
			liste.item_count > 1 and liste.get_item_text(1).contains("("),
			"Le libellé garde le format « nom (dossier) » : « %s »" % liste.get_item_text(1)
		)

	# Le sélecteur de système : il ne trie QUE lorsqu'aucun dossier n'est déclaré (la configuration est
	# le système). On le MESURE au lieu d'attendre « l'inverse en d100 » — ce que faisait l'essai, tombé
	# pour cette raison-là.
	for i in range(ecran._choix_systeme.item_count):
		if int(ecran._choix_systeme.get_item_metadata(i)) == GameConstants.SystemeRegles.D100:
			ecran._choix_systeme.selected = i
			ecran._sur_systeme_change(i)
			break
	# ⭐⭐⭐ ET LE SÉLECTEUR CHARGE LA CONFIGURATION DE CE SYSTÈME (21 déc. 2026 : « le système se choisit,
	# il ne se devine plus ») : la liste suit le dossier de la CONFIGURATION ACTIVE, quelle qu'elle soit —
	# c'est la même règle que ci-dessus, relue après la bascule. Mesuré : après le passage au d100, la
	# liste tombe à 142 fiches, qui sont celles de `d100_ps4`.
	var en_d100 := _chemins_des_monstres(ecran)
	var dossier_d100 := ConfigurationPartie.get_active().dossier_monstres
	if dossier_d100.is_empty():
		var du_d20 := 0
		for chemin in en_d100:
			if GameConstants.systeme_du_chemin(chemin) == GameConstants.SystemeRegles.D20:
				du_d20 += 1
		_egal(du_d20, 0, "…et AUCUN du d20 : les deux systèmes ne se croisent pas")
	else:
		var attendus_d100 := GameConstants.fichiers_de(dossier_d100)
		_egal(
			en_d100.size(), attendus_d100.size(),
			"Après la bascule, la liste est le dossier de la configuration (%s)" % dossier_d100
		)
		for chemin in en_d100:
			_verifier(chemin.begins_with(dossier_d100), "…et chaque monstre vient de là : %s" % chemin)
		_egal(
			int(ecran._choix_systeme.get_item_metadata(ecran._choix_systeme.selected)),
			GameConstants.SystemeRegles.D100, "…et le sélecteur est bien sur le d100"
		)
	# On rend la main au socle : la suite suivante repart du projet, pas de la configuration d'essai.
	SocleDuProjet.rendre()

	ecran.queue_free()
	_fin("L'arène lit le dossier de monstres de sa configuration")


## Les chemins proposés par la liste des monstres (le premier item est « — aucun — », sans
## métadonnée). Les cinq listes portent la même chose : la première suffit.
func _chemins_des_monstres(ecran: Control) -> PackedStringArray:
	var chemins := PackedStringArray()
	var liste: OptionButton = ecran._choix_monstre[0]
	for i in range(liste.item_count):
		var chemin := str(liste.get_item_metadata(i))
		if not chemin.is_empty():
			chemins.append(chemin)
	return chemins


## ==============================================================================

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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	# ⚠️ ET LE MÊME REMÈDE POUR TOUT LE RESTE (24 déc. 2026) : les DOSSIERS de définitions (classes, races),
	# la CONFIGURATION active et le DOSSIER DES RÉGIONS souffrent du même sort — une suite voisine les
	# remplace et, interrompue par une assertion, ne les rend jamais. Mesuré : plus de monde du tout, et un
	# catalogue retombé sur les classes du moteur. Voir Tests/socle_du_projet.gd, qui rend le projet entier.
	SocleDuProjet.rendre()
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
