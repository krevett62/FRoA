extends Node

## Les écrans du hub : le menu principal est-il vraiment branché, l'auberge et la boutique
## existent-elles, et la carte de héros tient-elle dans son cadre ?
##
## Ces vérifications portent sur le BRANCHEMENT (les signaux) et la MISE EN PAGE, pas sur
## les règles : chaque écran délègue à Repos, Marche, CreationPersonnage ou FicheEntite.

var echecs: Array[String] = []

## ⭐ LES COLONNES QUE L'AUTEUR A DEMANDÉES pour le tableau des personnages, en d20 : la classe et le
## niveau en abrégé (« Gue N1 ») d'abord, puis ce dont ses combats se servent, et la FATIGUE pour
## finir — le même tableau sert à l'auberge, à la taverne et au temple (voir TableauPersonnages).
const TITRES_ATTENDUS_D20: Array = ["Nom", "Classe", "att", "dmg", "CA", "PV", "Fatigue"]


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


## Les textes des cellules d'une ligne du tableau, dans l'ordre des colonnes.
func _cellules(ligne: Control) -> PackedStringArray:
	var textes := PackedStringArray()
	if ligne == null:
		return textes
	for enfant in ligne.get_children():
		if enfant is Button:
			textes.append((enfant as Button).text)
		elif enfant is Label:
			textes.append((enfant as Label).text)
	return textes


## La valeur d'une colonne, LUE PAR SON TITRE : le test suit le tableau au lieu de compter les
## colonnes, donc réordonner des colonnes ne rend pas ces vérifications fausses.
func _valeur_de_colonne(
	titres: PackedStringArray, valeurs: PackedStringArray, titre: String
) -> String:
	var index := titres.find(titre)
	if index < 0 or index >= valeurs.size():
		return "<colonne « %s » absente>" % titre
	return valeurs[index]


## Un GameState neutre qui n'écrit pas dans les sauvegardes du joueur : le hub en écrit
## une dès qu'une partie est en cours, un test ne doit pas écraser une vraie partie.
##
## ⚠️⚠️ LES TROIS CHEMINS D'ÉCRITURE, PAS SEULEMENT LES SAUVEGARDES : le MODE de sauvegarde vit dans le
## fichier d'options (en mode manuel, l'écriture automatique ne touche pas au slot — une suite qui lit les
## options du joueur échoue donc selon ses réglages, ce qui est arrivé à quatorze suites le 7 déc. 2026), et
## le dossier des régions est celui où un test fabrique les siennes. Un chemin oublié, et le test écrit chez
## le joueur.
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test écrans"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. TOUS LES BOUTONS DU HUB SONT BRANCHÉS
## ==============================================================================

func test_menu_du_hub() -> void:
	_debut("Chaque bouton du hub appelle un gestionnaire")
	_isoler_sauvegardes()

	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)

	var attendus := {
		"GestionEquipe": "_on_bouton_GestionEquipe_pressed",
		"Auberge": "_on_bouton_Auberge_pressed",
		"Marchand": "_on_bouton_Marchand_pressed",
		"TrainingGrounds": "_on_bouton_TrainingGrounds_pressed",
		# ⭐ Les deux portes des quêtes, ajoutées le 11 déc. 2026 (voir test_quetes_ui.gd pour ce qu'elles
		# FONT : ici, on vérifie seulement que la scène les branche).
		"Contrats": "_on_bouton_Contrats_pressed",
		"JournalQuetes": "_on_bouton_JournalQuetes_pressed",
		"BtnExploreStart": "_on_bouton_Explorer_pressed",
		"BtnExploreResume": "_on_bouton_EquipeOut_pressed",
		"SaveQuit": "_on_bouton_SaveQuit_pressed",
	}
	# ⭐⭐ IL N'Y A PLUS DE BOUTON « Carte du monde » : il faisait exactement la même chose que
	# « Commencer l'exploration » (l'auteur : « inutile d'en avoir deux »), et le second partait même
	# sans équipe active — c'est ce qui laissait croire que le voyage ne marchait pas. L'endroit où
	# l'on part se règle dans le code (GameConstants.LIEU_DE_DEPART), plus à l'écran.
	_verifier(
		hub.find_child("CarteDuMonde", true, false) == null,
		"Le bouton « Carte du monde » a bien été retiré de la scène"
	)

	for nom_bouton in attendus:
		var bouton: Button = hub.find_child(nom_bouton, true, false)
		_verifier(bouton != null, "Le bouton %s est dans la scène" % nom_bouton)
		if bouton == null:
			continue
		var methodes: Array[String] = []
		for connexion in bouton.pressed.get_connections():
			# Godot 4 range l'appelable sous la clé "callable" (l'ancienne forme "method"
			# est tolérée ici pour ne pas casser si la clé change encore)
			var appelable: Callable = connexion.get("callable", Callable())
			if not appelable.is_valid():
				var secours: Variant = connexion.get("method")
				if secours is Callable:
					appelable = secours
			if appelable.is_valid():
				methodes.append(appelable.get_method())
		_verifier(
			methodes.has(attendus[nom_bouton]),
			"%s appelle %s (branché sur : %s)" % [nom_bouton, attendus[nom_bouton], str(methodes)]
		)

	# Les scènes des bâtiments existent vraiment : un bouton branché sur un fichier
	# manquant serait un cul-de-sac
	_verifier(ResourceLoader.exists(GameConstants.INN_HUB), "La scène de l'auberge existe : %s" % GameConstants.INN_HUB)
	_verifier(ResourceLoader.exists(GameConstants.MARKET_HUB), "La scène du marchand existe : %s" % GameConstants.MARKET_HUB)
	_verifier(ResourceLoader.exists(GameConstants.TAVERN_HUB), "La scène de la gestion d'équipe existe")
	_verifier(ResourceLoader.exists(GameConstants.TRAINING_GROUNDS), "La scène du centre d'entraînement existe")
	_verifier(ResourceLoader.exists(GameConstants.WORLDMAP), "La scène de la carte du monde existe")

	remove_child(hub)
	hub.free()
	_rendre_les_sauvegardes()

	_fin("Chaque bouton du hub appelle un gestionnaire")


## ==============================================================================
## 2. L'AUBERGE ET LA BOUTIQUE ONT DE QUOI TRAVAILLER
## ==============================================================================

func test_ecrans_branches() -> void:
	_debut("L'auberge et la boutique sont utilisables")

	var auberge := (load(GameConstants.INN_HUB) as PackedScene).instantiate()
	for nom in ["OptionEquipe", "ListeMembres", "ListeQualites", "BtnDormir", "PopupFichePerso", "BtnRetour"]:
		_verifier(auberge.find_child(nom, true, false) != null, "L'auberge a bien %s" % nom)
	auberge.free()

	var boutique := (load(GameConstants.MARKET_HUB) as PackedScene).instantiate()
	for nom in ["ListeBoutique", "ListeBourse", "LabelDetail", "BtnRetour", "LabelOr"]:
		_verifier(boutique.find_child(nom, true, false) != null, "La boutique a bien %s" % nom)
	boutique.free()

	_fin("L'auberge et la boutique sont utilisables")


## ==============================================================================
## 2 bis. LE MARCHAND NE DÉBORDE PAS DE L'ÉCRAN, MÊME AVEC DES NOMS DE BOUTIQUES LONGS
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA RANGÉE DU SÉLECTEUR DE VITRINE SE REPLIE (demande de l'auteur, 24 déc. 2026 : « la fenêtre du
## marchand n'est pas figée et déborde en dehors de l'écran tu peux regarder? »).
##
## MESURÉ, à quatre boutiques : quatre `Button` posés sur une seule ligne demandaient **1085 px** pour une
## colonne de 608 px, et comme le `ScrollContainer` de la vitrine a son défilement horizontal DÉSACTIVÉ, ce
## minimum remontait toute la chaîne — colonne de gauche 536 → 1121, **ligne des colonnes 2065 px** pour une
## largeur de conception de 1920 ⇒ l'écran sortait de la fenêtre de 145 px, des deux côtés. Une
## `HFlowContainer` replie au lieu d'élargir : sa largeur minimale est celle de son PLUS LARGE bouton (302 px
## dans le même cas), et la ligne des colonnes retombe à 1284 px.
##
## ⚠️⚠️ LES NOMS DE BOUTIQUES VIENNENT DES DONNÉES : la scène ne peut donc pas compter sur leur longueur. Ce
## contrôle-ci monte ses propres boutiques, longues exprès, et **ne recopie aucun nom du catalogue** — il
## vérifie le MÉCANISME, comme il se doit.
func test_les_colonnes_du_marche_tiennent_dans_l_ecran() -> void:
	_debut("Les colonnes du marchand tiennent dans l'écran")
	_isoler_sauvegardes()

	# ⚠️ LE LIEU EST RENDU COMME ON L'A TROUVÉ : les essais partagent la même partie en mémoire, et le marché
	# de l'essai suivant doit pouvoir choisir SA ville.
	var ville_precedente := GameState.site_actuel
	var ville := FicheSite.new()
	ville.nom = "Cité d'essai"
	var marchandise := FicheItem.new()
	marchandise.nom = "Marchandise d'essai"
	var boutiques: Array[FicheBoutique] = []
	for suffixe in ["des marchands de passage", "de la guilde des forgerons", "des herbes et des onguents",
			"de l'orfèvre et du prêteur"]:
		var boutique := FicheBoutique.new()
		# ⚠️ UN IDENTIFIANT À ELLE : c'est lui qui relie une définition à son état gardé (GameState.get_boutique),
		# et quatre boutiques sans identifiant se partageraient le même rayon.
		boutique.id = "boutique_d_essai_%d" % boutiques.size()
		boutique.nom = "Bazar %s" % suffixe
		boutique.stock_initial = [{"item": marchandise, "quantite": -1}]
		boutiques.append(boutique)
	ville.boutiques = boutiques
	GameState.site_actuel = ville

	var marche := (load(GameConstants.MARKET_HUB) as PackedScene).instantiate()
	add_child(marche)

	# ⚠️⚠️ ON VÉRIFIE D'ABORD QU'IL Y A DE QUOI REGARDER, et pas seulement que ça tient : la mesure qui suit
	# passerait à vide sur une ligne sans sélecteur (une seule boutique n'en crée aucun) — c'est l'erreur que
	# le test de la taverne raconte, et elle se répète si facilement qu'elle mérite d'être redite ici.
	var rangee := marche.find_child("Boutiques", true, false) as Control
	_verifier(rangee != null, "Le sélecteur de boutiques est là")
	if rangee != null:
		_egal(rangee.get_child_count(), 4, "…avec ses quatre boutiques")

	# ⭐⭐⭐ ET LA LIGNE DES COLONNES ENTIÈRE, lue dans le PROJET et jamais recopiée (voir le test de la taverne).
	# ⚠️⚠️ C'EST ELLE, LA MESURE QUI COMPTE, ET ELLE SEULE : comparer la rangée à sa colonne ne voudrait rien
	# dire — la colonne n'a pas encore été mise en page (aucune image n'est passée) et son
	# `custom_minimum_size` (340 px) n'est pas sa largeur réelle (608 px, répartie par cette ligne même).
	# C'est la ligne qui a attrapé le défaut : 2065 px mesurés avant le correctif, pour 1920 de conception.
	var largeur_conception := float(ProjectSettings.get_setting("display/window/size/viewport_width", 1920))
	var ligne_des_colonnes := marche.find_child("Corps", true, false) as Control
	_verifier(ligne_des_colonnes != null, "Le marchand a sa ligne de colonnes")
	if ligne_des_colonnes != null:
		var minimum_ecran: float = ligne_des_colonnes.get_combined_minimum_size().x
		_verifier(
			minimum_ecran <= largeur_conception,
			"Les colonnes du marchand tiennent dans l'écran (%d px de minimum pour %d px de large)" % [
				roundi(minimum_ecran), roundi(largeur_conception)
			]
		)

	remove_child(marche)
	marche.free()
	GameState.site_actuel = ville_precedente
	_rendre_les_sauvegardes()
	_fin("Les colonnes du marchand tiennent dans l'écran")


## ==============================================================================
## 3. L'AUBERGE OUVRE LA FICHE D'UN MEMBRE
## ==============================================================================

func test_fiche_depuis_l_auberge() -> void:
	_debut("L'auberge ouvre la fiche de ses membres")
	_isoler_sauvegardes()

	# Une équipe hébergeable, avec un blessé : c'est le cas où l'on veut voir la fiche
	var guerrier := FicheEntite.new()
	guerrier.nom = "Testard"
	# ⚠️ Sa CLASSE compte : c'est elle qui donne l'abréviation de la colonne, et le défaut du champ
	# est MONSTRE (une fiche sans classe s'afficherait « Mns »).
	guerrier.classe = GameConstants.Classes.GUERRIER
	guerrier.pv_max = 20
	guerrier.pv_actuels = 7
	GameState.guilde_personnages.append(guerrier)
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, guerrier)
	GameState.definir_equipe_active(equipe)

	var auberge := (load(GameConstants.INN_HUB) as PackedScene).instantiate()
	add_child(auberge)

	var popup: PopupFichePerso = auberge.find_child("PopupFichePerso", true, false)
	_verifier(popup != null, "L'auberge contient la fiche de personnage")
	_verifier(popup != null and not popup.visible, "La fiche est fermée au départ")

	# ⭐ LES MEMBRES SONT UN TABLEAU : une ligne d'EN-TÊTE, puis une ligne par membre, chacune en
	# colonnes à largeurs fixes. Le NOM de chaque ligne est un bouton plat — depuis l'auberge, c'est
	# le seul chemin vers la fiche.
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var maliste: VBoxContainer = auberge.find_child("ListeMembres", true, false)
	_egal(maliste.get_child_count() if maliste != null else -1, 2,
		"L'en-tête et le membre hébergé sont listés")
	var entete: Control = maliste.get_child(0) if maliste != null else null
	var ligne: Control = maliste.get_child(1) if maliste != null and maliste.get_child_count() > 1 else null
	var bouton: Button = ligne.find_child("Membre_0", true, false) if ligne != null else null
	_verifier(bouton is Button, "La ligne d'un membre est cliquable (le nom, au moins)")

	# L'en-tête annonce les colonnes du d20 — celles que l'auteur a demandées.
	var titres := _cellules(entete)
	_egal(titres, PackedStringArray(TITRES_ATTENDUS_D20),
		"L'en-tête annonce les colonnes du d20 (Nom, Classe, att, dmg, CA, PV)")

	if bouton != null:
		_verifier(not str(bouton.name).is_empty(), "La ligne du membre est nommée (%s)" % bouton.name)
		_egal(bouton.text, "Testard", "La première colonne est le nom du membre")
		# ⭐ On lit les colonnes PAR LEUR TITRE : chaque valeur est vérifiée là où le joueur la lit.
		var valeurs := _cellules(ligne)
		_egal(valeurs.size(), TITRES_ATTENDUS_D20.size(), "…autant de colonnes que l'en-tête")
		_egal(_valeur_de_colonne(titres, valeurs, "Classe"), "Gue N1",
			"La colonne Classe : l'abrégé de la classe et le niveau")
		_egal(_valeur_de_colonne(titres, valeurs, "PV"), "7/20", "La colonne PV : actuels/maximum")
		# ⭐ LA FATIGUE EST LÀ AUSSI : le nombre vient de la fiche, comme les autres colonnes.
		_egal(_valeur_de_colonne(titres, valeurs, "Fatigue"), Fatigue.get_texte_valeur(guerrier.fatigue),
			"La colonne Fatigue suit la valeur de la fiche (%s)"
				% _valeur_de_colonne(titres, valeurs, "Fatigue"))
		# ⭐ ET L'INFO-BULLE DIT LE PALIER en clair : le tableau ne peut montrer que le nombre, mais
		# le sens — « Fatigué », « Épuisé », « Rompu » — se lit en survolant le nom (voir
		# TableauPersonnages.resume, partagé avec la taverne et le temple).
		_verifier(bouton.tooltip_text.contains(Fatigue.get_texte(guerrier.fatigue)),
			"L'info-bulle du nom porte la fatigue et son palier : %s" % bouton.tooltip_text)
		# ⚠️ Sans arme, la colonne montre les DÉGÂTS NATURELS de la fiche — on les lit sur le
		# personnage plutôt que de figer un dé ici (une fiche qui change de dégâts reste valide).
		_verifier(
			_valeur_de_colonne(titres, valeurs, "dmg").begins_with(guerrier.degats),
			"La colonne dmg est la ligne de dégâts du personnage : %s"
				% _valeur_de_colonne(titres, valeurs, "dmg")
		)
		bouton.pressed.emit()
		_verifier(popup.visible, "Cliquer un membre ouvre sa fiche")

	GameState.systeme_de_regles = systeme_avant

	remove_child(auberge)
	auberge.free()
	_rendre_les_sauvegardes()

	_fin("L'auberge ouvre la fiche de ses membres")


## ==============================================================================
## 4. LA TAVERNE MONTRE LE MÊME TABLEAU QUE L'AUBERGE
## ==============================================================================

## ⭐ LA TAVERNE AUSSI : c'est l'écran que l'auteur voulait au départ (« tu peux mettre la même chose
## au niveau de la taverne, on a de la place »), et sa colonne de membres fait 1000 px — la place y
## est. On vérifie que le tableau y est VRAIMENT, avec les mêmes colonnes que l'auberge.
func test_la_taverne_montre_le_meme_tableau() -> void:
	_debut("La taverne montre le même tableau que l'auberge")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var guerrier := FicheEntite.new()
	guerrier.nom = "Testard"
	guerrier.classe = GameConstants.Classes.GUERRIER
	guerrier.pv_max = 20
	guerrier.pv_actuels = 7
	GameState.guilde_personnages.append(guerrier)
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, guerrier)

	# Un SECOND aventurier, laissé libre : c'est la colonne des libres, celle qui n'a pas la place
	# du tableau — elle doit tout de même porter la classe et le niveau en abrégé.
	var libre := FicheEntite.new()
	libre.nom = "Sanséquipe"
	libre.classe = GameConstants.Classes.MAGE
	GameState.guilde_personnages.append(libre)

	# ⚠️⚠️ ET UN NOM TRÈS LONG, LAISSÉ LIBRE LUI AUSSI — c'est le cas que l'auteur a vu : « quand on débute,
	# la première fois qu'on entre dans la taverne, les boutons ajouter à côté des personnages sortent
	# légèrement de l'écran en fonction des personnages libres ». La cause : un Button réclame TOUTE LA
	# LARGEUR DE SON TEXTE comme taille MINIMUM, si bien que la colonne des libres (280 px) s'élargissait avec
	# les noms longs et poussait les « + Ajouter » hors de l'écran. `clip_text` est le remède (voir
	# tavern_screen.rafraichir_aventuriers_libres), et ce personnage-ci est là pour l'exiger.
	var au_nom_interminable := FicheEntite.new()
	au_nom_interminable.nom = "Unaventuriersansaucunequipe"
	au_nom_interminable.classe = GameConstants.Classes.CLERC
	GameState.guilde_personnages.append(au_nom_interminable)

	var taverne := (load(GameConstants.TAVERN_HUB) as PackedScene).instantiate()
	add_child(taverne)

	# ⭐⭐⭐ LA COLONNE DES LIBRES EST BORNÉE PAR LA SCÈNE (280 px de minimum, 420 de maximum) : chaque LIGNE
	# doit donc tenir dans ce minimum, sans quoi elle déborde de sa colonne et les « + Ajouter » sortent de
	# l'écran — c'est exactement ce que l'auteur a vu, et c'est la taille MINIMUM d'un Button qui en était la
	# cause (il réclamait toute la largeur de son texte). ⚠️⚠️ LA LARGEUR EST LUE DANS LA SCÈNE, jamais
	# recopiée ici : c'est la scène qui décide de sa colonne, et le test la suit.
	var colonne := taverne.find_child("ColLibres", true, false) as Control
	var liste_libres := taverne.find_child("ListeLibres", true, false) as Control
	_verifier(colonne != null and liste_libres != null, "La colonne des libres et sa liste sont là")
	if colonne != null and liste_libres != null:
		# ⚠️⚠️ ON VÉRIFIE D'ABORD QU'IL Y A DE QUOI REGARDER : sans cette prémisse, la boucle ci-dessous ne
		# fait rien et le test passe en ne mesurant RIEN (c'est exactement l'erreur que j'ai commise en
		# écrivant cette vérification — elle passait même sans le correctif).
		_egal(liste_libres.get_child_count(), 2, "Les deux aventuriers libres sont listés (dont le nom très long)")
		var largeur_colonne: float = colonne.custom_minimum_size.x
		_verifier(largeur_colonne > 0.0, "La scène donne une largeur à la colonne des libres")
		for ligne_libre in liste_libres.get_children():
			var minimum_ligne: float = (ligne_libre as Control).get_combined_minimum_size().x
			_verifier(
				minimum_ligne <= largeur_colonne,
				"Une ligne de libres tient dans sa colonne (%d px de minimum pour %d px de colonne)" % [
					roundi(minimum_ligne), roundi(largeur_colonne)
				]
			)
	# ⭐⭐⭐ ET L'ÉCRAN ENTIER DOIT TENIR DANS LA RÉSOLUTION DE CONCEPTION — demande de l'auteur : « on a de la
	# place sur la gauche, tu peux élargir légèrement la colonne des noms en laissant les boutons fixes et
	# alignés sur la droite ». C'est la LIGNE des colonnes qui doit passer, et elle seule le dit : elle en
	# porte trois (les équipes, les membres, les libres) séparées par un espace qui compte aussi.
	# ⚠️⚠️ MESURER LE MINIMUM DE L'ÉCRAN NE VAUT RIEN : sa racine est ancrée sur la fenêtre, donc son
	# minimum vaut ZÉRO et le contrôle passe à vide. C'est le fait d'avoir mesuré ici la MAUVAISE chose
	# qui a laissé passer une régression de 50 px (colonne des libres à 380 : 500+45+1000+45+380 = 1970).
	# La largeur de conception vient du PROJET, jamais d'un nombre recopié ici.
	var largeur_conception := float(ProjectSettings.get_setting("display/window/size/viewport_width", 1920))
	var ligne_des_colonnes := taverne.find_child("MainHBox", true, false) as Control
	_verifier(ligne_des_colonnes != null, "La taverne a sa ligne de colonnes")
	if ligne_des_colonnes != null:
		var minimum_ecran: float = ligne_des_colonnes.get_combined_minimum_size().x
		_verifier(
			minimum_ecran <= largeur_conception,
			"Les colonnes de la taverne tiennent dans l'écran (%d px de minimum pour %d px de large)" % [
				roundi(minimum_ecran), roundi(largeur_conception)
			]
		)

	var liste: VBoxContainer = taverne.find_child("ListeMembres", true, false)
	_egal(liste.get_child_count() if liste != null else -1, 2,
		"L'en-tête et le membre de l'équipe sont listés")
	var entete: Control = liste.get_child(0) if liste != null else null
	var ligne: Control = liste.get_child(1) if liste != null and liste.get_child_count() > 1 else null
	var titres := _cellules(entete)
	_egal(titres, PackedStringArray(TITRES_ATTENDUS_D20), "…avec les colonnes du d20")
	var valeurs := _cellules(ligne)
	_egal(_valeur_de_colonne(titres, valeurs, "Nom"), "Testard", "La ligne porte le nom")
	_egal(_valeur_de_colonne(titres, valeurs, "Classe"), "Gue N1",
		"…et la classe et le niveau en abrégé")

	# ⭐⭐ LES GESTES DE LA TAVERNE SURVIVENT AU TABLEAU : le nom reste un bouton qui ouvre la fiche, et
	# la RÉORGANISATION tient dans un seul bouton « Gérer… ». ⚠️ Elle tenait avant dans trois boutons,
	# qui s'écrasaient au bout de la ligne — au point que « Retirer » ne s'affichait plus du tout (vu à
	# l'écran sur le harnais Tests/vue_taverne.tscn).
	var nom_bouton := ligne.get_child(0) as Button if ligne != null else null
	var popup: PopupFichePerso = taverne.find_child("PopupFichePerso", true, false)
	_verifier(nom_bouton != null and popup != null, "Le nom est un bouton, et la fiche est là")
	if nom_bouton != null and popup != null:
		nom_bouton.pressed.emit()
		_verifier(popup.visible, "Cliquer le nom ouvre sa fiche")
	var gerer: Button = null
	if ligne != null:
		for enfant in ligne.get_children():
			if enfant is Button and (enfant as Button).text == "Gérer…":
				gerer = enfant
	_verifier(gerer != null, "La réorganisation tient dans un seul bouton « Gérer… »")
	if gerer != null:
		taverne.call("_demander_gestion", guerrier)
		var menu: PopupMenu = taverne.get("_menu_gestion")
		_verifier(menu != null and menu.item_count >= 3, "…et son menu porte les trois gestes")
		if menu != null:
			var textes := ""
			for i in range(menu.item_count):
				textes += menu.get_item_text(i) + " | "
			_verifier(textes.contains("Séparer"), "…dont SÉPARER : « %s »" % textes)
			_verifier(textes.contains("Retirer"), "…et REMETTRE à la guilde")
			_verifier(textes.contains("Transférer"), "…et TRANSFÉRER (vers une équipe du même endroit)")

	# ⭐ La colonne des LIBRES est étroite : elle n'a pas le tableau, mais elle porte bien la classe
	# et le niveau en abrégé — c'est la même information, sous une autre forme.
	var libres: VBoxContainer = taverne.find_child("ListeLibres", true, false)
	var bouton_libre: Button = null
	if libres != null and libres.get_child_count() > 0:
		bouton_libre = libres.get_child(0).get_child(0) as Button
	_egal(bouton_libre.text if bouton_libre != null else "",
		"%s · %s" % [libre.nom, libre.get_classe_et_niveau()],
		"La liste des libres nomme l'aventurier, sa classe et son niveau")

	# ⭐⭐ ET POUR UNE ÉQUIPE GARÉE SUR LE TERRAIN AUSSI (défaut signalé par l'auteur : « je n'ai aucun
	# bouton pour gérer l'équipe en exploration, et donc je ne peux gérer le regroupement des deux
	# équipes que j'ai créées pour tester »). Le bouton est là pour TOUTE équipe ; c'est le MENU qui
	# décide geste par geste, et il dit pourquoi.
	var absente := FicheEntite.new()
	absente.nom = "Absente"
	absente.classe = GameConstants.Classes.VOLEUR
	GameState.guilde_personnages.append(absente)
	var couchee := GameState.creer_equipe("Les Couchés")
	GameState.ajouter_membre(couchee, absente)
	GameState.definir_site_equipe(couchee, DefinitionsSites.get_site("cryptes_cendregarde"))
	GameState.parker_equipe(couchee)
	taverne.call("rafraichir_interface")

	var liste_equipes: VBoxContainer = taverne.find_child("ListeEquipes", true, false)
	_verifier(
		liste_equipes != null and liste_equipes.get_child_count() >= 2,
		"La taverne liste les deux équipes"
	)
	var bouton_couchee: Button = null
	if liste_equipes != null:
		for enfant in liste_equipes.get_children():
			if enfant is Button and (enfant as Button).text.contains("Les Couchés"):
				bouton_couchee = enfant
	_verifier(bouton_couchee != null, "…dont celle du terrain")
	if bouton_couchee != null:
		bouton_couchee.pressed.emit()

	var ligne_couchee: Control = liste.get_child(1) if liste != null and liste.get_child_count() > 1 else null
	var gerer_couchee: Button = null
	if ligne_couchee != null:
		for enfant in ligne_couchee.get_children():
			if enfant is Button and (enfant as Button).text == "Gérer…":
				gerer_couchee = enfant
	_verifier(gerer_couchee != null, "Une équipe EN EXPLORATION a elle aussi son bouton « Gérer… »")
	if gerer_couchee != null:
		gerer_couchee.pressed.emit()
		var menu_couchee: PopupMenu = taverne.get("_menu_gestion")
		var textes_couchee := ""
		if menu_couchee != null:
			for i in range(menu_couchee.item_count):
				textes_couchee += menu_couchee.get_item_text(i) + " | "
		_verifier(
			textes_couchee.contains("Retirer"),
			"Son menu propose bien « Retirer » : « %s »" % textes_couchee
		)
		_verifier(
			textes_couchee.contains("Retirer — seulement à la taverne"),
			"…et dit OÙ il s'applique (la taverne), pas seulement qu'il ne s'applique pas ici : « %s »"
				% textes_couchee
		)

	remove_child(taverne)
	taverne.free()
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("La taverne montre le même tableau que l'auberge")


## ==============================================================================
## LE BANDEAU DE LA TAVERNE VIT AU-DESSUS DU TABLEAU (défaut signalé par l'auteur, 10 déc. 2026 : « sur la
## capture l'écriture avec le nom de l'équipe et les ressources se chevauchent, baisser légèrement la box de la
## liste d'équipe »).
##
## ⚠️⚠️ ON MESURE LA STRUCTURE, PAS UN PIXEL : le défaut venait d'un nœud rangé dans la MAUVAISE COLONNE, et
## c'est cela qu'on vérifie — un bandeau d'écran ne vit pas dans une colonne du tableau. Le chevauchement
## n'était que la conséquence visible.
func test_le_bandeau_de_la_taverne_est_au_dessus_du_tableau() -> void:
	_debut("Le bandeau de la taverne vit AU-DESSUS du tableau, pas dans une colonne")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var meneur := FicheEntite.new()
	meneur.nom = "Meneur"
	meneur.classe = GameConstants.Classes.GUERRIER
	GameState.guilde_personnages.append(meneur)
	var equipe := GameState.creer_equipe("Les Bandeaux")
	GameState.ajouter_membre(equipe, meneur)

	var taverne := (load(GameConstants.TAVERN_HUB) as PackedScene).instantiate()
	add_child(taverne)

	var bandeau := taverne.find_child("LabelOr", true, false) as Label
	_verifier(bandeau != null, "La taverne a son bandeau d'or et de ressources")
	if bandeau != null:
		# ⚠️ LA PHRASE EST CELLE DE TOUT LE MONDE (voir GameState.get_texte_bourse) : c'est ce qui permet de
		# la préciser en un seul endroit.
		_verifier(
			bandeau.text.begins_with("Or de l'équipe"),
			"…et il dit la même phrase que les autres écrans : « %s »" % bandeau.text
		)
		var colonne := taverne.find_child("ColEquipes", true, false) as Control
		_verifier(colonne != null, "La colonne des équipes est là")
		if colonne != null:
			_verifier(
				not colonne.is_ancestor_of(bandeau),
				"…et il n'est PAS rangé dedans : c'est ce qui le faisait déborder sur les autres colonnes"
			)
		# ⭐⭐ LE TABLEAU COMMENCE SOUS LUI : c'est la marge du haut qui le fait, et elle doit couvrir la
		# hauteur du bandeau — sinon les colonnes repasseraient dessous, et le nom de l'équipe avec elles.
		var ligne_des_colonnes := taverne.find_child("MainHBox", true, false) as Control
		var marge: MarginContainer = null
		if ligne_des_colonnes != null:
			marge = ligne_des_colonnes.get_parent() as MarginContainer
		_verifier(marge != null, "…et le tableau a bien sa marge")
		if marge != null:
			var hauteur := bandeau.get_minimum_size().y
			_verifier(
				float(marge.get_theme_constant("margin_top")) >= hauteur,
				"…et elle réserve la place du bandeau (%d px de marge pour un bandeau de %d px)" % [
					marge.get_theme_constant("margin_top"), int(hauteur)
				]
			)

	remove_child(taverne)
	taverne.free()
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Le bandeau de la taverne vit AU-DESSUS du tableau, pas dans une colonne")


## ⭐⭐ LE MARCHÉ VIT SUR LA BOUTIQUE DE SON LIEU : son rayon s'épuise, il encaisse ce qu'on lui achète,
## et il ne rachète que ce que sa bourse permet. C'est le branchement demandé par l'auteur — avant,
## l'écran lisait un catalogue anonyme, sans quantités ni mémoire (voir Marche.get_boutiques).
func test_le_marche_vit_sur_sa_boutique() -> void:
	_debut("Le marché lit le rayon et la bourse de sa boutique")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var epee := FicheItem.new()
	epee.id = "epee_essai"
	epee.nom = "Épée d'essai"
	epee.valeur_or = 30
	var modeste := FicheItem.new()
	modeste.id = "dague_essai"
	modeste.nom = "Dague d'essai"
	modeste.valeur_or = 40

	var fiche := FicheBoutique.new()
	# ⚠️ L'IDENTITÉ D'UNE BOUTIQUE EST LE COUPLE (LIEU, DÉFINITION) (voir Boutique.cle) : un essai qui
	# compte son rayon prend donc des identifiants qui n'appartiennent qu'à lui — ceux d'un voisin lui
	# rendraient LEUR état, avec leur rayon à eux.
	fiche.id = "boutique_du_marche_d_essai"
	fiche.nom = "Le forgeron"
	fiche.or_boutique = 20
	fiche.stock_initial = [{ "item": epee, "quantite": 2 }]

	var ville := FicheSite.new()
	ville.id = "bourgade_du_marche_d_essai"
	ville.nom = "Bourgade d'essai"
	ville.has_merchant = true
	ville.boutiques = [fiche]
	GameState.site_actuel = ville
	GameState.gold = 1000
	# Ce que la guilde a à revendre : de quoi voir le prix DU MARCHAND et sa bourse.
	GameState.ajouter_item_guilde(modeste)

	var marche := (load(GameConstants.MARKET_HUB) as PackedScene).instantiate()
	add_child(marche)

	# 1. LA VITRINE EST CELLE DE L'ÉTAT : la marchandise, et ce qu'il en reste.
	#
	# ⭐⭐⭐ ON CHERCHE LA MARCHANDISE, ON NE COMPTE PAS LES RANGÉES (24 déc. 2026, retour de l'auteur : « le
	# marché qui attend 1 ligne, c'est quoi ce bordel, et si je veux éditer le magasin et ajouter des objets à
	# vendre ? »). La vitrine porte EN TÊTE les ressources que TOUS les marchands vendent — une rangée par
	# entrée de `GameConstants.RESSOURCES`, derrière leur titre (voir `_ajouter_les_ressources`) : le NOMBRE de
	# rangées n'est donc pas un fait du jeu, et un essai qui le fige tombe dès qu'une marchandise ou une
	# ressource de plus arrive — sans qu'aucun code soit en tort. Ce qu'on lit, c'est le RAYON DE LA
	# BOUTIQUE, sa donnée, et on prend la rangée de L'OBJET (nommée « Acheter_0 », voir `_creer_ligne_objet`).
	var vitrine: VBoxContainer = marche.find_child("ListeBoutique", true, false)
	var etat := GameState.get_boutique(fiche)
	var rayon: Array[Dictionary] = etat.lignes(fiche)
	var rangees := vitrine.find_children("Acheter_*", "Button", true, false)
	_egal(rangees.size(), rayon.size(), "La vitrine porte le rayon de la boutique (%d marchandise(s))" % rayon.size())
	_verifier(not rayon.is_empty(), "…et il y a de quoi l'éprouver")
	_egal(
		vitrine.find_children("AcheterRessource_*", "Button", true, false).size(),
		GameConstants.RESSOURCES.size(),
		"…avec, en tête, la rangée de chacune des ressources vendues par tous les marchands"
	)
	var acheter: Button = rangees[0] if not rangees.is_empty() else null
	var declaree := int(rayon[0]["quantite"]) if not rayon.is_empty() else 0
	var ligne_objet: Button = acheter.get_parent().find_child("Objet", true, false) if acheter != null else null
	_verifier(ligne_objet != null and ligne_objet.text.contains("×%d" % declaree),
		"…et la ligne dit ce qu'il en reste : %s" % (ligne_objet.text if ligne_objet != null else ""))

	# 2. L'OR DU MARCHAND EST AFFICHÉ : sans lui, un refus de rachat serait incompréhensible.
	var label_or: Label = marche.find_child("LabelOr", true, false)
	_verifier(label_or != null and label_or.text.contains("Le forgeron : 20 po"),
		"Son or est affiché à côté du nôtre : %s" % (label_or.text if label_or != null else ""))

	# 3. ACHETER décrémente le RAYON, et le marchand ENCAISSE.
	#
	# ⚠️⚠️ ON MESURE LA RELATION, JAMAIS LES PRIX : le marchand gagne EXACTEMENT ce que la guilde a payé, et
	# le rayon perd exactement une pièce. Les prix eux-mêmes sont de la DONNÉE — celle de l'objet que cet
	# essai monte, comme les taux du marchand — et ils bougent (l'auteur les règle).
	_verifier(acheter != null and not acheter.disabled, "La marchandise a son bouton d'achat")
	var or_avant: int = GameState.gold
	var bourse_avant: int = etat.or_restant
	var bourse_de_guilde_avant: int = GameState.inventaire_guilde.size()
	if acheter != null and not acheter.disabled:
		acheter.pressed.emit()
	_egal(etat.quantite_restante(epee), declaree - 1, "Acheter décrémente le rayon")
	_egal(
		etat.or_restant, bourse_avant + (or_avant - GameState.gold),
		"…et le marchand encaisse exactement ce que la guilde a payé"
	)
	_egal(
		GameState.inventaire_guilde.size(), bourse_de_guilde_avant + 1,
		"L'objet acheté entre dans sa bourse"
	)

	# 4. VENDRE : il paie avec SA bourse (le taux du MARCHAND, pas celui du marchand anonyme), et
	# l'objet entre dans son rayon — c'est ainsi qu'on lui prend son or et qu'on le lui reprend.
	# ⚠️ Là encore la RELATION : sa bourse baisse exactement de ce que la guilde a encaissé.
	var bourse: VBoxContainer = marche.find_child("ListeBourse", true, false)
	var ligne_dague: Button = bourse.find_child("Vendre_0", true, false)
	_verifier(ligne_dague != null, "La bourse de la guilde a son bouton de vente")

	var or_avant_vente: int = GameState.gold
	var bourse_avant_vente: int = etat.or_restant
	if ligne_dague != null and not ligne_dague.disabled:
		ligne_dague.pressed.emit()
	_verifier(etat.rachetes.size() == 1, "Le marchand garde l'objet en mémoire")
	_verifier(etat.a_en_rayon(modeste), "…et le remet en rayon")
	_egal(
		etat.or_restant, bourse_avant_vente - (GameState.gold - or_avant_vente),
		"…et sa bourse baisse exactement de ce qu'il a payé"
	)

	# 5. UN LIEU QUI NE DÉCLARE AUCUNE BOUTIQUE reçoit un ÉTAL : son rayon est VIDE (il ne vend rien),
	# et c'est là qu'on peut tout de même vendre son butin.
	var bourgade := FicheSite.new()
	bourgade.id = "bourgade_seche_essai"
	bourgade.nom = "Bourgade sèche"
	bourgade.has_merchant = true
	var etal := Marche.get_boutiques(bourgade)
	_egal(etal.size(), 1, "Un lieu sans boutique en reçoit une")
	_egal(etal[0].stock_initial.size(), 0, "…dont le rayon est vide : un point de vente")

	remove_child(marche)
	marche.free()
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Le marché lit le rayon et la bourse de sa boutique")


## ==============================================================================
## 5. LA CARTE DE HÉROS TIENT DANS SON CADRE
## ==============================================================================

func test_carte_de_heros() -> void:
	_debut("La carte de héros ne rogne plus ses barres")

	# Régression : des « offset transform » visuels déplaçaient le portrait et les barres
	# de PV et de MP hors de la carte, et leur texte était coupé en bas de l'écran.
	var fichier := FileAccess.open("res://Scenes/Hub/herobattlecard.tscn", FileAccess.READ)
	_verifier(fichier != null, "La carte de héros est lisible")
	if fichier != null:
		var contenu := fichier.get_as_text()
		fichier.close()
		_verifier(
			not contenu.contains("offset_transform_"),
			"Plus aucun déplacement d'offset transform dans la carte (c'est ce qui rognait les barres)"
		)
		_verifier(contenu.contains("custom_minimum_size = Vector2(200, 200)"), "La carte garde sa taille minimale")

	var carte := (load("res://Scenes/Hub/herobattlecard.tscn") as PackedScene).instantiate()
	_verifier(carte.find_child("BarPV", true, false) != null, "La barre de PV est toujours là")
	_verifier(carte.find_child("BarMP", true, false) != null, "La barre de MP est toujours là")
	_verifier(carte.find_child("ValeurPV", true, false) != null, "Le texte des PV est toujours là")
	_verifier(carte.find_child("ValeurMP", true, false) != null, "Le texte des MP est toujours là")

	# Et la carte se remplit sans erreur avec une fiche
	carte.call("actualiser", FicheEntite.new(), 1)
	carte.free()

	_fin("La carte de héros ne rogne plus ses barres")


## ==============================================================================
## 6. LA FICHE PLEIN ÉCRAN N'EST PAS RECADRÉE PAR SES HÔTES
## ==============================================================================

func test_la_fiche_n_est_pas_recadree_par_ses_hotes() -> void:
	_debut("La fiche plein écran traverse les écrans qui l'accueillent")

	# ⚠️ RÉGRESSION (signalée par l'auteur : « je ne vois plus rien dans le jeu », capture à
	# l'appui) : les scènes d'accueil portaient de VIEUX offsets centrés — auberge :
	# -540/-330/540/330, taverne et combat : ±304,5, donjon : 202 × 133 en haut à gauche. Une
	# instance hérite de sa scène SAUF ce que l'hôte redéclare : ces valeurs écrasaient donc
	# celles de la fiche, qui partait hors de la fenêtre (on n'en voyait plus que la moitié
	# droite). Une scène qui l'accueille ne règle que sa VISIBILITÉ : la place, c'est la fiche
	# qui la décide.
	var hotes := {
		"res://Scenes/Hub/inn_screen.tscn": "L'auberge",
		"res://Scenes/Hub/tavern_screen.tscn": "La taverne",
		"res://Scenes/Battle/combat.tscn": "Le combat",
		"res://Scenes/Dungeon/dungeon.tscn": "Le donjon",
		"res://Scenes/World/worldmap.tscn": "La carte du monde",
	}

	for chemin in hotes:
		var hote := (load(chemin) as PackedScene).instantiate()
		var fiche: Control = hote.find_child("PopupFichePerso", true, false)
		_verifier(fiche != null, "%s contient la fiche" % hotes[chemin])
		if fiche != null:
			_verifier(
				fiche.anchor_right >= 1.0 and fiche.anchor_bottom >= 1.0,
				"%s lui laisse toute la fenêtre (ancres %.1f × %.1f)" % [
					hotes[chemin], fiche.anchor_right, fiche.anchor_bottom
				]
			)
			_verifier(
				absf(fiche.offset_left) <= 40.0 and absf(fiche.offset_top) <= 40.0
					and absf(fiche.offset_right) <= 40.0 and absf(fiche.offset_bottom) <= 40.0,
				"%s ne la recadre pas (offsets %.0f/%.0f/%.0f/%.0f)" % [
					hotes[chemin], fiche.offset_left, fiche.offset_top,
					fiche.offset_right, fiche.offset_bottom
				]
			)
		hote.free()

	_fin("La fiche plein écran traverse les écrans qui l'accueillent")


## ==============================================================================
## 7. LA GESTION DE L'ÉQUIPE, PARTOUT OÙ L'ON SE TROUVE
## ==============================================================================

## ⭐⭐ Demande de l'auteur : « Mes deux équipes sont au même endroit dans le donjon, je n'ai pas de
## bouton "gérer l'équipe" sur la vue donjon (ou même en exploration, le bouton peut toujours servir que
## ce soit pour séparer l'équipe active ou la regrouper avec une équipe sur le lieu) ».
##
## Le menu des gestes n'existe donc plus qu'à UN endroit (`GestionEquipe`, dans Scenes/Commun), et les
## trois écrans le partagent : la taverne l'affiche, le donjon et la carte l'ouvrent. Ce test vérifie
## les deux moitiés de la promesse — le bouton est bien à l'écran dans le donjon, et le menu est le même
## que celui de la taverne.
func test_la_gestion_d_equipe_partout() -> void:
	_debut("Le donjon et la carte savent gérer l'équipe, avec le menu de la taverne")
	_isoler_sauvegardes()
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var donjon := DefinitionsSites.get_site("cryptes_cendregarde")
	_verifier(donjon != null, "Le projet a un donjon à visiter")
	if donjon == null:
		_rendre_les_sauvegardes()
		_fin("Le donjon et la carte savent gérer l'équipe, avec le menu de la taverne")
		return

	# DEUX ÉQUIPES DANS LE MÊME COULOIR, sur la même case : le cas exact de l'auteur.
	# ⚠️ L'ORDRE COMPTE : on active la première AVANT de la marquer dans le donjon, parce que le moteur
	# refuse de rendre « active » une équipe déjà en exploration (c'est la règle qui oblige à passer par
	# la taverne pour la gérer depuis le hub).
	GameState.site_actuel = donjon
	var case_donjon := Vector2i(2, 1)
	var premiers := _equipe_du_donjon("Les Premiers", donjon, 2, case_donjon)
	GameState.definir_equipe_active(premiers)
	var seconds := _equipe_du_donjon("Les Seconds", donjon, 1, case_donjon)

	# 1. LE MENU SE CONSTRUIT PARTOUT DE LA MÊME FAÇON : c'est le même appel, donc les mêmes mots.
	var menu := PopupMenu.new()
	add_child(menu)
	var guerrier: FicheEntite = premiers.membres[0]
	GestionEquipe.remplir_menu(menu, premiers, guerrier)
	var textes := _textes_du_menu(menu)
	_verifier(
		textes.contains("Transférer vers Les Seconds"),
		"Le transfert propose l'équipe de la même case : %s" % textes
	)
	_verifier(textes.contains("Séparer"), "…et la séparation : %s" % textes)
	# ⭐⭐ « Retirer » n'est PAS proposé sous terre, et le menu dit désormais OÙ c'est possible : à la taverne
	# (l'auteur : « on doit pouvoir faire ça uniquement à la taverne »). La règle est dans le moteur, pas ici
	# (voir GameState.raison_de_ne_pas_retirer et Tests/test_morts_et_retrait.gd).
	_verifier(
		textes.contains("Retirer — seulement à la taverne"),
		"…et dit où « Retirer » est possible, pas seulement qu'il ne l'est pas ici : %s" % textes
	)

	# 2. ET LE GESTE PASSE PAR LE MOTEUR, qui redit la règle avant d'agir.
	var index_transfert := -1
	for i in range(menu.item_count):
		var donnees: Dictionary = menu.get_item_metadata(i)
		if not donnees.is_empty() and str(donnees.get("geste", "")) == GestionEquipe.GESTE_TRANSFERER:
			index_transfert = i
	_verifier(index_transfert >= 0, "Le transfert a son entrée dans le menu")
	if index_transfert >= 0:
		var phrase := GestionEquipe.appliquer(menu.get_item_metadata(index_transfert), premiers, guerrier)
		_verifier(phrase.contains("Les Seconds"), "Le geste se raconte : %s" % phrase)
	_egal(premiers.membres.size(), 1, "Le membre a quitté la première équipe")
	_egal(seconds.membres.size(), 2, "…et a rejoint la seconde, au même endroit")

	# 3. LA TAVERNE AFFICHE EXACTEMENT CE MENU-LÀ : deux écrans, une seule source.
	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)
	taverne.set("equipe_selectionnee", premiers)
	taverne.call("_demander_gestion", premiers.membres[0])
	var menu_taverne: PopupMenu = taverne.get("_menu_gestion")
	_verifier(menu_taverne != null, "La taverne a son menu de gestion")
	if menu_taverne != null:
		GestionEquipe.remplir_menu(menu, premiers, premiers.membres[0])
		_egal(
			_textes_du_menu(menu_taverne),
			_textes_du_menu(menu),
			"Le menu de la taverne est celui de GestionEquipe, mot pour mot"
		)
	remove_child(taverne)
	taverne.free()

	# 4. LE DONJON AUSSI N'A PLUS QU'UN MENU (24 déc. 2026). L'auteur, devant le bouton du donjon :
	# « Dans le donjon pareil, "camp" et "gérer l'équipe" peuvent former un seul bouton (c'est vrai que je
	# n'avais pas pensé à celui là). Tout ce qui est en rapport avec l'ancien bouton "Gestion d'équipe" et qui
	# ne sert plus peut être supprimé ». ⚠️ L'écran de gestion d'équipe du donjon ET son bouton ont donc
	# disparu : c'est LE CAMP qui porte le geste, sur chaque ligne de son ordre — le même menu, mot pour mot,
	# que la taverne et la route.
	var vue_donjon := (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(vue_donjon)
	_verifier(
		vue_donjon.find_child("BtnGererEquipe", true, false) == null,
		"Le donjon n'a plus de bouton « Gérer l'équipe… » : c'est le camp qui porte le geste"
	)
	_verifier(vue_donjon.get("gestion_equipe") == null, "…et plus d'écran de gestion d'équipe à ouvrir")
	var camp_donjon: MenuCamp = vue_donjon.find_child("MenuCamp", true, false)
	_verifier(camp_donjon != null, "Le donjon a son camp")
	var menu_du_donjon: PopupMenu = null
	var bouton_gerer_donjon: Button = null
	var ligne_nom: Button = null
	if camp_donjon != null:
		# ⚠️ IL FAUT L'OUVRIR POUR QU'IL BÂTISSE SES LIGNES : elles n'existent qu'avec une équipe à ordonner,
		# et c'est `ouvrir` qui rafraîchit l'écran (la même porte que la carte utilise).
		camp_donjon.ouvrir("Essai de la fusion des deux menus.")
		var liste_ordre_donjon: VBoxContainer = camp_donjon.find_child("ListeOrdre", true, false)
		_verifier(
			liste_ordre_donjon != null and liste_ordre_donjon.get_child_count() > 1,
			"Le camp du donjon a bâti son ordre (son en-tête et ses membres)"
		)
		if liste_ordre_donjon != null:
			bouton_gerer_donjon = liste_ordre_donjon.find_child("Gerer_0", true, false)
			ligne_nom = liste_ordre_donjon.find_child("Membre_0", true, false)
		_verifier(bouton_gerer_donjon != null, "…et chaque ligne porte « Gérer… »")
		if bouton_gerer_donjon != null:
			_egal(bouton_gerer_donjon.text, "Gérer…", "…au libellé des autres écrans")
			menu_du_donjon = camp_donjon.find_child("MenuGestion", true, false)
			_verifier(menu_du_donjon != null, "Le camp du donjon a le menu des gestes")
			bouton_gerer_donjon.pressed.emit()
		# ⭐⭐⭐ ET LE NOM D'UN MEMBRE OUVRE SA FICHE — le geste que l'ancien écran rendait (demande de
		# l'auteur : « Est-il possible d'afficher la fiche de personnage en cliquant sur le nom de celui-ci
		# dans la page de gestion d'équipe? ») : c'est le CAMP qui le rend désormais, par le même signal
		# `fiche_demandee`, et c'est le donjon qui ouvre SA fiche (voir dungeon.gd::_on_fiche_demandee).
		var fiche_donjon: Control = vue_donjon.find_child("PopupFichePerso", true, false)
		_verifier(fiche_donjon != null, "Le donjon a sa fiche de personnage")
		_verifier(ligne_nom != null, "Le nom du premier membre est cliquable")
		if ligne_nom != null:
			_verifier(
				ligne_nom.text.contains(GameState.equipe_active.membres[0].nom),
				"…et il porte bien son nom : « %s »" % ligne_nom.text
			)
			ligne_nom.pressed.emit()
			_verifier(
				fiche_donjon != null and fiche_donjon.visible,
				"…et cliquer dessus ouvre la fiche du donjon (l'hôte, pas un écran de gestion)"
			)
			if fiche_donjon != null:
				fiche_donjon.hide()
		camp_donjon.fermer()
	# ET CE MENU EST CELUI DE `GestionEquipe`, MOT POUR MOT : c'est le geste partagé qui décide de son contenu.
	if menu_du_donjon != null and GameState.equipe_active != null:
		var attendu_donjon := PopupMenu.new()
		add_child(attendu_donjon)
		GestionEquipe.remplir_menu(attendu_donjon, GameState.equipe_active, GameState.equipe_active.membres[0])
		_egal(
			_textes_du_menu(menu_du_donjon), _textes_du_menu(attendu_donjon),
			"Le menu du camp du donjon est celui de GestionEquipe, mot pour mot"
		)
		remove_child(attendu_donjon)
		attendu_donjon.free()
	remove_child(vue_donjon)
	vue_donjon.free()

	# 5. LA CARTE, ELLE, N'A PLUS QU'UN SEUL MENU (24 déc. 2026). L'auteur, devant les deux menus de la route :
	# « le menu camp et gestion d'équipe peuvent être combinés dans le même menu (Camp) — le menu gestion
	# d'équipe n'apporte que le bouton Gérer qui pourrait être transféré sur le menu camp (en élargissant un peu
	# la fenêtre) ». Ce n'est donc plus l'écran de gestion qui se pose à côté du camp : c'est LE CAMP qui porte
	# le geste, sur chaque ligne de son ordre. ⚠️ LE DONJON AUSSI, depuis la même demande du 24 déc. 2026
	# (« Dans le donjon pareil ») — c'est vérifié juste au-dessus.
	var carte := (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	_verifier(
		carte.find_child("BtnGererEquipe", true, false) == null,
		"La carte du monde n'a plus de bouton « Gérer l'équipe… » : c'est le camp qui porte le geste"
	)
	var camp_carte: MenuCamp = carte.find_child("MenuCamp", true, false)
	_verifier(camp_carte != null, "La carte a son camp")
	var menu_du_camp: PopupMenu = null
	var bouton_gerer: Button = null
	if camp_carte != null:
		# ⚠️ IL FAUT L'OUVRIR POUR QU'IL BÂTISSE SES LIGNES : elles n'existent qu'avec une équipe à ordonner,
		# et c'est `ouvrir` qui rafraîchit l'écran (la même porte que la carte utilise).
		camp_carte.ouvrir("Essai de la fusion des deux menus.")
		var liste_ordre: VBoxContainer = camp_carte.find_child("ListeOrdre", true, false)
		_verifier(
			liste_ordre != null and liste_ordre.get_child_count() > 1,
			"Le camp a bâti son ordre (son en-tête et ses membres)"
		)
		if liste_ordre != null:
			bouton_gerer = liste_ordre.find_child("Gerer_0", true, false)
		_verifier(bouton_gerer != null, "…et chaque ligne porte « Gérer… »")
		if bouton_gerer != null:
			_egal(bouton_gerer.text, "Gérer…", "…au libellé des autres écrans")
			menu_du_camp = camp_carte.find_child("MenuGestion", true, false)
			_verifier(menu_du_camp != null, "Le camp a le menu des gestes")
			bouton_gerer.pressed.emit()
	# ET CE MENU EST CELUI DE `GestionEquipe`, MOT POUR MOT : c'est le geste partagé qui décide de son contenu.
	if menu_du_camp != null and GameState.equipe_active != null:
		var attendu := PopupMenu.new()
		add_child(attendu)
		GestionEquipe.remplir_menu(attendu, GameState.equipe_active, GameState.equipe_active.membres[0])
		_egal(
			_textes_du_menu(menu_du_camp), _textes_du_menu(attendu),
			"Le menu du camp est celui de GestionEquipe, mot pour mot"
		)
		remove_child(attendu)
		attendu.free()
	remove_child(carte)
	carte.free()

	remove_child(menu)
	menu.free()
	GameState.systeme_de_regles = systeme_avant
	_rendre_les_sauvegardes()
	_fin("Le donjon et la carte savent gérer l'équipe, avec le menu de la taverne")


## Une équipe posée DANS un donjon, à une case donnée : c'est ce qui la rend « au même endroit » qu'une
## autre (GameState.equipes_au_meme_endroit compare le lieu, l'étage ET la case).
func _equipe_du_donjon(nom: String, donjon: FicheSite, combien: int, case_donjon: Vector2i) -> PartyData:
	var equipe := GameState.creer_equipe(nom)
	for i in range(combien):
		var fiche := FicheEntite.new()
		fiche.nom = "%s %d" % [nom, i + 1]
		fiche.classe = GameConstants.Classes.GUERRIER
		fiche.force = 14
		fiche.constitution = 14
		GameState.guilde_personnages.append(fiche)
		GameState.ajouter_membre(equipe, fiche)
	equipe.site_id = donjon.id
	equipe.dans_donjon = true
	equipe.map = "res://Resources/Levels/cryptes_cendregarde_N1.tres"
	equipe.position_donjon = case_donjon
	return equipe


## Les libellés d'un menu, dans l'ordre : c'est ce qu'on lit à l'écran.
func _textes_du_menu(menu: PopupMenu) -> String:
	var textes := ""
	if menu == null:
		return textes
	for i in range(menu.item_count):
		textes += menu.get_item_text(i) + " | "
	return textes


## ==============================================================================
## 9. LA TAVERNE DIT CE QU'ELLE VIENT DE FAIRE
## ==============================================================================

## ⭐⭐⭐ LE BOUTON « SAUVEGARDER » ANNONCE QUE LA PARTIE EST ÉCRITE — demande de l'auteur, 7 déc. 2026 :
## « peux-tu ajouter un message comme quoi la partie a bien été sauvegardée quand on clique sur le bouton de
## la taverne ? ». Un geste qui écrit la partie sans rien dire laisse le joueur dans le doute, et c'est le
## seul bouton par lequel il peut la garder lui-même en mode manuel.
##
## ⚠️⚠️ CE TEST ÉCRIT UNE VRAIE SAUVEGARDE : les trois chemins d'écriture sont redirigés (les sauvegardes,
## le fichier d'options et le dossier des régions — voir _isoler_sauvegardes), sans quoi l'écriture irait
## dans le slot de la partie de l'auteur.
func test_la_taverne_annonce_sa_sauvegarde() -> void:
	_debut("Le bouton « Sauvegarder » de la taverne annonce que la partie est écrite")
	_isoler_sauvegardes()

	# ⚠️ LE MODE SE POSE AVANT LA SCÈNE : le bouton n'est montré qu'en mode MANUEL, et c'est `_ready` qui le
	# décide (voir tavern_screen). Le poser après ne montrerait rien, et le test mesurerait un bouton caché.
	var mode_avant: GameConstants.ModeSauvegarde = GameState.mode_sauvegarde
	GameState.mode_sauvegarde = GameConstants.ModeSauvegarde.MANUEL

	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)

	var bouton: Button = taverne.find_child("BtnSauvegarder", true, false)
	var message: Label = taverne.find_child("LabelMessageEquipe", true, false)
	# ⚠️ VÉRIFIER LA PRÉMISSE : sans ces deux nœuds, la suite ne mesurerait rien du tout.
	_verifier(bouton != null, "La taverne a son bouton « Sauvegarder »")
	_verifier(message != null, "…et la ligne où elle écrit ce qu'elle vient de faire")
	if bouton != null and message != null:
		_verifier(bouton.visible, "Le bouton est là : c'est ainsi qu'on garde sa partie en mode manuel")
		message.text = ""
		bouton.pressed.emit()
		_verifier(not message.text.is_empty(), "Le clic écrit un message : « %s »" % message.text)
		_verifier(
			message.text.contains("sauvegardée"),
			"…qui dit que la partie EST sauvegardée : « %s »" % message.text
		)
		# ⭐ ET LA PREUVE QUE L'ÉCRITURE A EU LIEU, plutôt qu'un message poli : le fichier du slot est là.
		var fichier := GameState.chemin_slot(GameState.slot_actuel)
		_verifier(
			FileAccess.file_exists(fichier),
			"…et la partie est vraiment écrite sur le disque (%s)" % fichier
		)

	remove_child(taverne)
	taverne.free()
	GameState.mode_sauvegarde = mode_avant
	_rendre_les_sauvegardes()
	_fin("Le bouton « Sauvegarder » de la taverne annonce que la partie est écrite")


## ⭐⭐ LE DIALOGUE DE RÉINITIALISATION NE SE BRANCHE QU'UNE FOIS (défaut corrigé le 10 déc. 2026).
## Ses deux issues étaient branchées en `CONNECT_ONE_SHOT` **avec un lambda neuf à chaque ouverture** :
## seul celui qui se déclenche se débranche, donc ANNULER laissait le lambda de `confirmed` en place — et
## valider à la deuxième ouverture émettait `_choix_reset_effectue` DEUX fois (deux réinitialisations
## enchaînées, et l'`await` de la première réveillé par la seconde).
func test_le_reset_de_la_taverne_ne_s_accumule_pas() -> void:
	_debut("Le dialogue de réinitialisation ne se branche qu'une fois")
	_isoler_sauvegardes()

	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)

	var dialogue: ConfirmationDialog = taverne.find_child("ConfirmReinitialiser", true, false)
	var bouton: Button = taverne.find_child("BtnReinitialiser", true, false)
	_verifier(dialogue != null, "La taverne a sa question de réinitialisation")
	_verifier(bouton != null, "…et son bouton")
	if dialogue != null and bouton != null:
		# 1. UNE OUVERTURE, PUIS UNE ANNULATION : c'est le geste qui laissait la connexion en place.
		bouton.pressed.emit()
		_egal(
			dialogue.confirmed.get_connections().size(), 1,
			"À l'ouverture, « confirmer » est branché une fois"
		)
		dialogue.canceled.emit()

		# 2. DEUXIÈME OUVERTURE : une seule paire de branchements, jamais deux.
		bouton.pressed.emit()
		_egal(
			dialogue.confirmed.get_connections().size(), 1,
			"Après une annulation, « confirmer » n'est PAS branché deux fois"
		)
		_egal(
			dialogue.canceled.get_connections().size(), 1,
			"…et « annuler » non plus"
		)
		# ⚠️ C'est une FENÊTRE : on ne la laisse pas ouverte derrière soi.
		dialogue.hide()

	remove_child(taverne)
	taverne.free()
	_rendre_les_sauvegardes()
	_fin("Le dialogue de réinitialisation ne se branche qu'une fois")


## ⭐⭐⭐ RÉINITIALISER, C'EST REPARTIR DE ZÉRO — RESSOURCES COMPRISES (défaut corrigé le 10 déc. 2026) : la
## fonction remettait l'or et les équipes, mais LAISSAIT les ressources (camp, bricolage, composantes) à
## ce qu'elles étaient. `GameState.reinitialiser_les_ressources()` existe pourtant — c'est elle que
## `reinitialiser_partie` appelle — et elle l'est maintenant ici aussi.
## ⚠️ Les valeurs de départ se LISENT (`get_ressources_depart`, `OR_DEPART`) : le test ne parie pas sur
## ce que l'auteur a réglé.
func test_le_reset_de_la_taverne_remet_les_ressources() -> void:
	_debut("Réinitialiser la partie remet aussi les ressources")
	_isoler_sauvegardes()

	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)
	var dialogue: ConfirmationDialog = taverne.find_child("ConfirmReinitialiser", true, false)
	_verifier(dialogue != null, "La taverne a sa question de réinitialisation")

	if dialogue != null:
		# De quoi voir la différence : de l'or et de CHAQUE ressource en plus de leur départ.
		GameState.gold = GameConstants.OR_DEPART + 500
		var depart := GameConstants.get_ressources_depart()
		for cle in depart:
			GameState.ajouter_ressource(str(cle), 7)

		# On confirme comme un joueur : le bouton ouvre la question, puis on valide.
		taverne.call("_on_reinitialiser_pressed")
		dialogue.confirmed.emit()
		await get_tree().process_frame
		dialogue.hide()

		_egal(
			GameState.gold, GameConstants.OR_DEPART,
			"L'or repart de son départ (le réglage, pas un 100 écrit en dur)"
		)
		for cle in depart:
			_egal(
				GameState.get_ressource(str(cle)), int(depart[cle]),
				"La ressource « %s » repart de son départ" % str(cle)
			)

	remove_child(taverne)
	taverne.free()
	_rendre_les_sauvegardes()
	_fin("Réinitialiser la partie remet aussi les ressources")


## ⭐⭐ LA TAVERNE COMPTE LES MEMBRES AVEC LE RÉGLAGE (nettoyage du 10 déc. 2026) : son libellé écrivait
## « /6 » en clair. Il lit maintenant `GameState.MAX_MEMBRES_PAR_EQUIPE` — le chiffre-là même qui refuse
## un membre de trop (`ajouter_membre`). ⚠️ Le test ne peut pas être rouge sur ce seul point (le réglage
## vaut 6 aujourd'hui) : il garde le LIEN, c'est-à-dire qu'il rougira le jour où le réglage bougera.
func test_la_taverne_compte_avec_le_reglage() -> void:
	_debut("Le compte des membres suit le réglage de l'équipe")
	_isoler_sauvegardes()

	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)

	var equipe := GameState.creer_equipe("Les Comptés")
	for nom in ["Premier", "Second"]:
		var membre := FicheEntite.new()
		membre.nom = nom
		membre.pv_max = 10
		membre.pv_actuels = 10
		GameState.ajouter_membre(equipe, membre)
	taverne.set("equipe_selectionnee", equipe)
	taverne.call("rafraichir_interface")

	var liste: VBoxContainer = taverne.find_child("ListeEquipes", true, false)
	_verifier(liste != null, "La taverne a sa liste d'équipes")
	var dit := ""
	if liste != null:
		for enfant in liste.get_children():
			if enfant is Button and (enfant as Button).text.contains("Les Comptés"):
				dit = (enfant as Button).text
	_verifier(
		dit.contains("/%d" % GameState.MAX_MEMBRES_PAR_EQUIPE),
		"Le libellé dit « /%d », comme le réglage : « %s »" % [GameState.MAX_MEMBRES_PAR_EQUIPE, dit]
	)

	remove_child(taverne)
	taverne.free()
	_rendre_les_sauvegardes()
	_fin("Le compte des membres suit le réglage de l'équipe")


## ⭐⭐ LE DÉPLACEMENT D'UN MEMBRE PASSE PAR LA RÈGLE DU MOTEUR (nettoyage du 10 déc. 2026) : la taverne
## échangeait ses membres à la main (`remove_at` + `insert`) alors que `GameState.deplacer_membre` existe.
## ⚠️ Les deux gestes étaient ÉQUIVALENTS pour un pas de ±1 (ce que les flèches envoient) : ce test ne
## prouve donc pas une correction, il GARDE l'accord — et il ajoute ce que la copie laissait passer, le
## refus aux extrémités.
func test_le_deplacement_d_un_membre_est_celui_du_moteur() -> void:
	_debut("Monter ou descendre un membre, c'est la règle du moteur")
	_isoler_sauvegardes()

	var taverne := (load("res://Scenes/Hub/tavern_screen.tscn") as PackedScene).instantiate()
	add_child(taverne)

	var equipe := GameState.creer_equipe("Les Ordonnés")
	for nom in ["Alpha", "Beta", "Gamma"]:
		var membre := FicheEntite.new()
		membre.nom = nom
		membre.pv_max = 10
		membre.pv_actuels = 10
		GameState.ajouter_membre(equipe, membre)
	taverne.set("equipe_selectionnee", equipe)

	# La référence : ce que le MOTEUR fait de la même équipe (un témoin à part, mêmes membres).
	var temoin := GameState.creer_equipe("Témoin")
	for membre in equipe.membres:
		temoin.membres.append(membre)

	taverne.call("_deplacer_membre", equipe.membres[0], 1)
	GameState.deplacer_membre(temoin, temoin.membres[0], 1)
	_egal(_ordre(equipe), _ordre(temoin), "La taverne range les membres comme le moteur")

	# ⚠️ AUX EXTRÉMITÉS, RIEN NE BOUGE : le premier ne monte pas plus haut, le dernier ne descend pas
	# plus bas (c'est le refus du moteur, que la copie faisait aussi — on le garde).
	var avant := _ordre(equipe)
	taverne.call("_deplacer_membre", equipe.membres[0], -1)
	_egal(_ordre(equipe), avant, "Monter le premier membre ne change rien (il est déjà en tête)")
	taverne.call("_deplacer_membre", equipe.membres[equipe.membres.size() - 1], 1)
	_egal(_ordre(equipe), avant, "Descendre le dernier non plus")

	remove_child(taverne)
	taverne.free()
	_rendre_les_sauvegardes()
	_fin("Monter ou descendre un membre, c'est la règle du moteur")


## Les noms des membres, dans l'ordre de l'équipe : c'est l'ORDRE qui est la règle ici.
func _ordre(equipe: PartyData) -> PackedStringArray:
	var noms := PackedStringArray()
	for membre in equipe.membres:
		noms.append(membre.nom)
	return noms


## ==============================================================================
## LE FOND DU HUB SUIT LA FICHE DU LIEU
## ==============================================================================

## ⭐⭐⭐ Défaut signalé par l'auteur, 7 déc. 2026 : « arrivé au Haut-Col j'ai bien les menus avec les réglages de
## la ficheSite, mais pas le background (j'ai la même image que Cendregarde) ».
##
## L'image de fond était écrite EN DUR dans la scène : tout le reste du hub suivait la fiche (les services, le
## nom), mais le décor, lui, restait celui de Cendregarde — quel que soit le lieu où l'on entrait.
##
## ⚠️ LA PRÉMISSE EST VÉRIFIÉE : les deux lieux doivent non seulement avoir un fond, mais deux fonds DIFFÉRENTS —
## sans quoi ce test passerait même avec l'image codée en dur, c'est-à-dire avec le défaut.
func test_le_fond_suit_la_fiche_du_lieu() -> void:
	_debut("Le fond du hub est celui de la fiche du lieu")
	_isoler_sauvegardes()

	var cendregarde := DefinitionsSites.get_site("cendregarde")
	var haut_col := DefinitionsSites.get_site("le_haut_col")
	_verifier(cendregarde != null and cendregarde.background != null, "Cendregarde a son fond")
	_verifier(haut_col != null and haut_col.background != null, "Le Haut-Col a le sien")
	if cendregarde == null or haut_col == null:
		_rendre_les_sauvegardes()
		_fin("Le fond du hub est celui de la fiche du lieu")
		return
	_verifier(cendregarde.background != haut_col.background, "…et ce ne sont pas les mêmes images")

	# 1. ON ARRIVE AU HAUT-COL : c'est SON image qui s'affiche.
	GameState.site_actuel = haut_col
	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	var fond: TextureRect = hub.find_child("ArrierePlan", true, false)
	_verifier(fond != null, "Le hub a bien son image de fond")
	if fond != null:
		_egal(fond.texture, haut_col.background, "Au Haut-Col, le fond est celui du Haut-Col")
		_verifier(fond.texture != cendregarde.background, "…et surtout pas celui de Cendregarde")
	remove_child(hub)
	hub.free()

	# 2. ET À CENDREGARDE, L'INVERSE : le fond suit vraiment le lieu, dans les deux sens (un fond figé au
	# premier passage serait un autre défaut, plus discret).
	GameState.site_actuel = cendregarde
	var hub2 := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub2)
	var fond2: TextureRect = hub2.find_child("ArrierePlan", true, false)
	if fond2 != null:
		_egal(fond2.texture, cendregarde.background, "À Cendregarde, le fond est celui de Cendregarde")
	remove_child(hub2)
	hub2.free()

	_rendre_les_sauvegardes()
	_fin("Le fond du hub est celui de la fiche du lieu")


## ==============================================================================
## 10. LE MENU DU HUB NE MORD PAS L'ENCART D'INFOS
## ==============================================================================

## ⭐⭐⭐ DÉFAUT DE DESIGN SIGNALÉ PAR L'AUTEUR, 11 déc. 2026 : « descendre un tout petit peu le menu dans le
## hub sinon le premier bouton mord sur l'encart des ressources ».
##
## ⚠️⚠️ UN DÉCALAGE FIGÉ NE PEUT PAS LE PROMETTRE : l'encart n'a pas de hauteur fixe — la ligne « MANUEL —
## pense à sauvegarder » et un nom d'équipe un peu long font s'enrouler ses libellés, et il grandit. C'est
## donc au hub de poser son menu SOUS ce qu'il occupe vraiment (voir
## town_hub.gd::_descendre_la_colonne_sous_l_encart), et c'est ce qu'on mesure ici.
##
## ⚠️ SUR DE VRAIES POSITIONS, APRÈS UNE IMAGE : les conteneurs répartissent leurs enfants à la fin de la
## première, donc mesurer avant ne dirait rien.
func test_le_menu_ne_mord_pas_l_encart() -> void:
	_debut("Le menu du hub se pose sous l'encart des ressources")
	_isoler_sauvegardes()
	# LE CAS LE PLUS CHARGÉ : mode manuel (l'encart gagne la ligne « MANUEL … »), un nom d'équipe à rallonge,
	# et un nom de sauvegarde long — les trois allongent l'encart, dont les libellés s'ENROULENT.
	GameState.mode_sauvegarde = GameConstants.ModeSauvegarde.MANUEL
	GameState.nom_sauvegarde_actuelle = "Cendregarde, la ville libre — la longue route du nord"
	var equipe := GameState.creer_equipe("Les Compagnons du Corbeau Blanc de la Tour")
	for i in range(3):
		var membre := FicheEntite.new()
		membre.nom = "Un nom de personnage assez long %d" % (i + 1)
		membre.classe = GameConstants.Classes.GUERRIER
		GameState.guilde_personnages.append(membre)
		GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)

	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	# ⚠️⚠️ ON DONNE À L'ÉCRAN LA TAILLE DU JEU (1920 × 1080, voir project.godot) : en test, la fenêtre n'a pas
	# cette taille, et c'est justement dans un écran de 1080 de haut que le défaut apparaît — celui que
	# l'auteur a vu. Mesurer dans une autre taille ne dirait rien du tout.
	hub.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hub.size = Vector2(1920.0, 1080.0)
	await get_tree().process_frame

	var panneau: Control = hub.find_child("PanneauInfo", true, false)
	var colonne: Control = hub.find_child("VBoxContainer", true, false)
	_verifier(panneau != null and colonne != null, "Le hub a son encart d'infos et sa colonne de menus")
	if panneau != null and colonne != null:
		var bas_encart := panneau.position.y + panneau.size.y
		# ⭐⭐⭐ LA PROMESSE, MESURÉE EN VRAI : le premier bouton commence SOUS l'encart. C'est le défaut exact
		# que l'auteur a vu — mesuré ici dans le cas le plus chargé de tous.
		_verifier(
			colonne.position.y >= bas_encart,
			"Le premier bouton passe SOUS l'encart (il commence à %.0f, l'encart descend jusqu'à %.0f)" % [
				colonne.position.y, bas_encart
			]
		)

	remove_child(hub)
	hub.free()
	_rendre_les_sauvegardes()
	_fin("Le menu du hub se pose sous l'encart des ressources")
