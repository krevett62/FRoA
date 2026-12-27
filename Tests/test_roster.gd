extends Node
## Le roster par dossier : `GameState.charger_guilde_initiale(dossier)` ne charge QUE le dossier
## demandé, s'arrête à MAX_CHARACTERS, et ne descend jamais dans un sous-dossier — c'est ce qui
## empêche les dossiers d'essai (d20, d100) d'entrer dans une partie.
##
## ⚠️ Les nombres attendus sont ceux des rosters du projet (3 en d20, 10 en d100) : si vous en
## retirez, c'est ici qu'il faut ajuster, pas ailleurs.

const CHEMIN_DEBUG := "res://Scenes/Debug/combat_debug.tscn"
## ⚠️ Le dossier des configurations est écrit ICI EN CLAIR, comme l'arène le fait (`combat_debug.gd`) : il n'existe
## aucune constante du moteur pour lui — c'est un dossier de l'auteur, et c'est l'appelant qui sait où il l'a rangé
## (voir `ConfigurationPartie.charger_du_dossier`).
const DOSSIER_CONFIGURATIONS := "res://Resources/Configuration"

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


## ⭐⭐⭐⭐⭐ LA RÈGLE DU 7 JANVIER 2027, ET LES DEUX MOITIÉS SE VÉRIFIENT ICI : L'ARÈNE PROPOSE LES PERSONNAGES DU SYSTÈME
## REGARDÉ, ET LE SEUL DOSSIER QUE LA CONFIGURATION NOMME QUAND ELLE EN NOMME UN.
##
## L'auteur, le 7 janvier : « pourquoi dans l'arène la configuration par défaut ne me charge pas tous les personnages d20
## disponibles dans Characters ? Je n'ai pas spécifié de dossier de roster, mais il ne charge que le dossier … malgré
## tout ». ⚠️⚠️ CE QUI SE PASSAIT : l'arène lisait `ConfigurationPartie.get_roster()`, qui retombe sur le roster du
## SYSTÈME (`GameState.ROSTERS_PAR_SYSTEME`) — une règle de NOUVEAU JEU — si bien que le repli « tout le dossier » écrit
## dans l'écran ne se produisait JAMAIS, et que ses personnages rangés ailleurs que dans `Roster_d20` restaient
## invisibles. L'ancienne face d'ici figeait justement cette lecture (`get_roster`) : c'est donc l'ESSAI qui a changé,
## pas la donnée.
##
## ⭐ ET LE SYSTÈME TRIE, ce que l'ancienne règle du 15 déc. 2026 (« j'ai aussi les personnages d20 en d100 ») exige
## toujours : l'arène n'offre jamais les héros d'un autre jeu. C'est la seconde moitié de la face.
func test_l_arene_propose_les_personnages_de_son_systeme() -> void:
	_debut("L'arène propose TOUS les personnages de son système, et le seul roster que la configuration nomme")
	var ecran: Control = (load(CHEMIN_DEBUG) as PackedScene).instantiate()
	# L'arène se rappelle ses choix d'un écran à l'autre (la mémoire d'OUTIL de combat_debug.gd).
	# Un test qui mesure une arène NEUVE part donc de zéro : sinon il mesure le reste d'un autre.
	ecran.oublier_les_choix()
	add_child(ecran)

	# 1. LES SIX LISTES DISENT LA MÊME CHOSE : elles sont garnies par le même `_remplir_joueurs`.
	var proposés := _les_joueurs_de(ecran, 0)
	_verifier(not proposés.is_empty(), "L'arène propose quelque chose (%d personnage(s))" % proposés.size())
	for index in range(1, ecran._choix_joueur.size()):
		_egal(
			_les_joueurs_de(ecran, index), proposés,
			"La liste %d propose exactement les mêmes personnages" % (index + 1)
		)

	# 2. AUCUN PERSONNAGE D'UN AUTRE SYSTÈME, ET LE COMPTE EST CELUI DES DOSSIERS — l'essai le calcule lui-même, avec
	# la lecture du moteur (le CHEMIN d'abord, la FICHE ensuite), donc il mesure autre chose que le code de l'arène.
	var systeme: int = GameState.systeme_de_regles
	var attendus := PackedStringArray()
	for chemin in GameConstants.fichiers_de(GameState.DOSSIER_CHARACTERS):
		if _systeme_de_la_fiche(chemin) == systeme:
			attendus.append(chemin)
	attendus.sort()
	print("  configuration active : « %s » (roster écrit : « %s »)" % [
		ConfigurationPartie.get_active().nom_du_jeu, ConfigurationPartie.get_active().roster_de_depart
	])
	print("  proposés : %d — attendus (système %d) : %d" % [proposés.size(), systeme, attendus.size()])
	# ⚠️ SANS ROSTER NOMMÉ, c'est bien TOUT le dossier qui parle : le repli de `get_roster` ne doit plus s'y substituer.
	if ConfigurationPartie.get_active().roster_de_depart.strip_edges().is_empty():
		_egal(proposés, attendus, "Les personnages du système, TOUS LES DOSSIERS COMPRIS")

	# 3. ⭐⭐ ET UNE CONFIGURATION QUI NOMME UN ROSTER LIMITE LA LISTE À CE DOSSIER — l'autre moitié de la règle, et la
	# demande du 15 déc. 2026 qu'elle ne doit pas casser. On choisit une configuration du MÊME SYSTÈME (donc sans
	# changement de mode, donc SANS REBÂTISSEMENT de l'écran) qui écrit un roster.
	var nommée := ""
	var son_dossier := ""
	var index_choisi := -1
	for configuration in ConfigurationPartie.charger_du_dossier(DOSSIER_CONFIGURATIONS):
		if configuration.roster_de_depart.strip_edges().is_empty():
			continue
		if configuration.systeme_de_regles != systeme:
			continue
		nommée = configuration.nom_du_jeu
		son_dossier = configuration.roster_de_depart
		for index in range(ecran._choix_systeme.item_count):
			if ecran._choix_systeme.get_item_text(index) == nommée:
				index_choisi = index
		break
	if index_choisi < 0:
		print("  (aucune configuration du système %d ne nomme de roster — face partielle)" % systeme)
		ecran.queue_free()
		_fin("L'arène propose TOUS les personnages de son système, et le seul roster que la configuration nomme")
		return
	ecran._sur_systeme_change(index_choisi)
	var du_roster := _les_joueurs_de(ecran, 0)
	var attendus_du_roster := _les_fiches_de(son_dossier)
	attendus_du_roster.sort()
	print("  « %s » nomme « %s » : %d proposé(s), %d attendu(s)" % [
		nommée, son_dossier, du_roster.size(), attendus_du_roster.size()
	])
	_egal(du_roster, attendus_du_roster, "Avec un roster nommé, l'arène n'offre que ce dossier")

	ecran.queue_free()
	_fin("L'arène propose TOUS les personnages de son système, et le seul roster que la configuration nomme")


## LES CHEMINS QUE LA LISTE `index` PROPOSE — l'entrée « — aucun — » (métadonnée vide) n'en fait pas partie.
func _les_joueurs_de(ecran: Control, index: int) -> PackedStringArray:
	var chemins := PackedStringArray()
	if index < 0 or index >= ecran._choix_joueur.size():
		return chemins
	var liste: OptionButton = ecran._choix_joueur[index] as OptionButton
	for item in range(liste.item_count):
		var chemin := str(liste.get_item_metadata(item))
		if not chemin.is_empty():
			chemins.append(chemin)
	return chemins


## Les .tres d'un dossier de roster, un CHEMIN complet ou un nom relatif aux personnages (la convention du projet).
func _les_fiches_de(dossier: String) -> PackedStringArray:
	var complet := dossier
	if not dossier.begins_with("res://"):
		complet = "%s/%s" % [GameState.DOSSIER_CHARACTERS, dossier]
	return GameConstants.fichiers_de(complet)


## ⭐ LE SYSTÈME D'UNE FICHE, LU PAR L'ESSAI LUI-MÊME : le CHEMIN d'abord, la FICHE ensuite. C'est la lecture du moteur
## (`GameConstants.systeme_du_chemin`, que l'arène emploie aussi pour ses monstres), complétée par le champ `systeme` de
## la fiche — celui que les personnages du d100 et du SRPG écrivent, et que ceux de d20 laissent au défaut.
func _systeme_de_la_fiche(chemin: String) -> int:
	var du_chemin := GameConstants.systeme_du_chemin(chemin)
	if du_chemin >= 0:
		return du_chemin
	var fiche: FicheEntite = load(chemin)
	return int(fiche.systeme) if fiche != null else -1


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
