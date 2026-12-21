extends Node

## ⭐⭐⭐ LES CLASSES DU MODE STRATÉGIQUE (21 déc. 2026) : leurs VALEURS DE DÉPART et la croissance de leurs réserves.
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER ICI : une classe qui N'ÉCRIT RIEN — la totalité du catalogue d'aujourd'hui — se
## construit exactement comme avant, et une classe qui écrit quelque chose est lue. L'essai monte donc ses PROPRES
## classes pour les données, et pour la montée de niveau il prend une classe du d100 DU CATALOGUE — trouvée par sa
## PROPRIÉTÉ (son système), jamais par son nom ni par ses chiffres, qui ne sont pas des données de test.
##
## ⚠️ ET IL PROUVE LA SUBSTITUTION, PAS LE HASARD : les réserves qu'il prête à la classe sont réglées sur 100 % ou
## 0 % (le moteur du d100 donne alors toujours la même chose, quel que soit le dé de la classe), donc « +1 PV » et
## « 0 MP » sont des faits, pas des tirages.

var echecs: Array[String] = []


## ⚠️⚠️ AUCUNE ÉCRITURE DANS LES FICHIERS DE L'AUTEUR (convention du projet, 7 déc. 2026) : une montée de niveau
## traverse les quêtes (`Quetes.signaler`), et tout ce petit monde écrit dans `user://` quand la partie se sauvegarde.
## On redirige donc les chemins avant de monter quoi que ce soit : la partie, les options, les régions.
func _rediriger_les_ecritures() -> void:
	DirAccess.make_dir_recursive_absolute("user://test_tmp")
	GameState.dossier_sauvegardes = "user://test_tmp/sauvegardes"
	GameState.slot_actuel = 8
	DirAccess.make_dir_recursive_absolute(GameState.dossier_sauvegardes)
	Options.chemin = "user://test_tmp/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://test_tmp/regions"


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
		echecs.append("%s (attendu %s, obtenu %s)" % [message, str(attendu), str(valeur)])


## Une classe montée à la main, pour les DONNÉES : c'est une classe du jeu SRPG — le socle du d100 PLUS la Chance —
## et ses dés de réserves sont ÉNORMES : si un dé reprenait la main à la place des pourcentages, ça se verrait tout de
## suite.
##
## ⚠️⚠️ SON SYSTÈME EST ÉCRIT ICI, ET IL LE FAUT (21 déc. 2026) : une classe VALIDE ses valeurs de départ contre la
## liste de SON système (`est_une_caracteristique_de_classe`, qui demande désormais le système), et la Chance n'existe
## ni en d20 ni en d100. Cet essai nommait la Chance sur une classe d100 — il passait du temps où la liste venait du
## MODE ; il ne passe plus, et c'est la bonne réponse : une classe d100 qui nomme la Chance écrirait dans le vide.
func _classe_a_moi() -> DefinitionClasse:
	var classe := DefinitionClasse.new()
	classe.nom = "ClasseTémoin"
	classe.systeme = GameConstants.SystemeRegles.SRPG
	classe.de_vie = "1d8+90"
	classe.de_mp = "1d4+50"
	return classe


## ⭐ UNE CLASSE DU d100 DU CATALOGUE, trouvée par sa SEULE propriété (son système) : l'essai ne connaît ni son nom
## ni ses chiffres, et il n'en attend rien. Rend null si le catalogue n'en a aucune — l'essai le dit alors, plutôt
## que d'inventer.
func _une_classe_du_catalogue() -> DefinitionClasse:
	for def_classe in CreationPersonnage.get_classes_jouables():
		if def_classe.systeme == GameConstants.SystemeRegles.D100:
			return def_classe
	return null


## Une fiche prête à monter de niveau, sur une VRAIE classe : ses réserves sont posées à la main, donc l'écart
## après la montée EST le gain de ce niveau, sans qu'aucun chiffre du catalogue n'entre dans l'essai.
func _fiche(classe_id: GameConstants.Classes) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin"
	fiche.classe = classe_id
	fiche.pv_max = 100
	fiche.pv_actuels = 100
	fiche.mp_max = 100
	fiche.mp_actuels = 100
	return fiche


## ==============================================================================
## 1. LES VALEURS DE DÉPART (DefinitionClasse.points_de_depart)
## ==============================================================================

## Un champ muet ne doit RIEN changer : c'est la promesse faite au catalogue d'aujourd'hui.
func test_une_classe_muette_ne_donne_rien() -> void:
	_debut("une classe sans points de départ ne donne rien")
	var classe := _classe_a_moi()
	_egal(classe.a_des_points_de_depart(), false, "Sans rien d'écrit, la classe se tait")
	_egal(classe.rouler_les_points_de_depart(), {}, "…et elle ne tire aucune valeur de départ")
	_fin("une classe sans points de départ ne donne rien")


## Une classe qui écrit ses formules est lue, et chaque valeur reste dans les bornes de SA formule — l'essai ne
## recopie donc aucun chiffre du catalogue : il déduit ses bornes de ce qu'il vient d'écrire.
func test_les_formules_sont_tirees() -> void:
	_debut("les formules de départ se tirent")
	var classe := _classe_a_moi()
	classe.points_de_depart = {
		"force": "1d4+8",
		"agilite": "10",
		"chance": "1d2+3",
	}
	_egal(classe.a_des_points_de_depart(), true, "La classe annonce ses valeurs de départ")
	for essai in 30:
		var valeurs: Dictionary = classe.rouler_les_points_de_depart()
		_verifier(valeurs.has("force") and valeurs.has("agilite") and valeurs.has("chance"),
			"Les trois caractéristiques annoncées sont rendues (essai %d)" % essai)
		_verifier(int(valeurs.get("force", 0)) >= 9 and int(valeurs.get("force", 0)) <= 12,
			"1d4+8 reste entre 9 et 12 : %s" % str(valeurs.get("force")))
		_egal(int(valeurs.get("agilite", 0)), 10, "Un nombre fixe reste ce nombre")
		_verifier(int(valeurs.get("chance", 0)) >= 4 and int(valeurs.get("chance", 0)) <= 5,
			"1d2+3 reste entre 4 et 5 : %s" % str(valeurs.get("chance")))
		_egal(valeurs.size(), 3, "Rien de plus que les trois annoncées")
	_fin("les formules de départ se tirent")


## Une clé que le moteur ne connaît pas — ou une formule vide — s'ignore, elle ne fabrique pas une caractéristique
## que personne ne lira jamais.
func test_une_cle_inconnue_est_ignoree() -> void:
	_debut("une clé inconnue s'ignore")
	var classe := _classe_a_moi()
	classe.points_de_depart = {
		"force": "1d4+8",
		"vigueur": "1d6",
		"agilite": "",
		"magie": "12",
	}
	var valeurs: Dictionary = classe.rouler_les_points_de_depart()
	_egal(valeurs.size(), 1, "Seule la caractéristique connue est rendue")
	_verifier(valeurs.has("force"), "C'est bien elle")
	_verifier(not valeurs.has("vigueur"), "Une clé inventée n'entre pas dans la fiche")
	_verifier(not valeurs.has("magie"), "Le nom AFFICHÉ n'est pas une clé : le code garde « intelligence »")
	_verifier(not valeurs.has("agilite"), "Une formule vide ne vaut pas 0 : elle ne dit rien")
	_fin("une clé inconnue s'ignore")


## ⭐ LA LISTE DU SYSTÈME : la chance en plus des six du d100 — et chacune doit être une clé que la fiche connaît
## vraiment, sinon la classe écrirait dans le vide.
## ⚠️ ELLE SE DEMANDE AU SYSTÈME (21 déc. 2026) : elle était rangée sous le mode, à côté d'une liste rangée par
## système — deux endroits pour une seule vérité.
func test_les_sept_caracteristiques_du_systeme() -> void:
	_debut("les sept caractéristiques du système SRPG")
	var liste := GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG)
	_egal(liste.size(), 7, "Six du d100, plus la chance")
	_verifier(liste.has("chance"), "…et c'est bien la chance")
	for cle in liste:
		_verifier(GameConstants.CARACTERISTIQUES.has(cle) or cle == "chance",
			"« %s » est une caractéristique que le moteur connaît vraiment" % cle)
		_verifier(GameConstants.est_une_caracteristique_de_classe(cle, GameConstants.SystemeRegles.SRPG),
			"…et une classe peut la nommer (%s)" % cle)
	_verifier(not GameConstants.est_une_caracteristique_de_classe("vigueur", GameConstants.SystemeRegles.SRPG),
		"Une clé inventée reste dehors")
	_verifier(not GameConstants.est_une_caracteristique_de_classe("", GameConstants.SystemeRegles.SRPG),
		"…même vide")
	# ⭐⭐ ET LA MÊME QUESTION, POSÉE AU d100, RÉPOND NON POUR LA CHANCE : c'est ce qui prouve que la liste appartient
	# bien à UN système, et non qu'elle est une liste unique déguisée en liste de système.
	_verifier(not GameConstants.est_une_caracteristique_de_classe("chance", GameConstants.SystemeRegles.D100),
		"La chance n'est pas une caractéristique de classe du d100")
	_fin("les sept caractéristiques du système SRPG")


## ⭐⭐ LA NOMENCLATURE : elle change la LECTURE, jamais les clés — et un système muet ne change rien du tout.
func test_la_nomenclature_est_un_affichage() -> void:
	_debut("la nomenclature est un affichage")
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		var nom := GameConstants.get_nom_de_caracteristique(cle, GameConstants.SystemeRegles.SRPG)
		_verifier(nom != "" and not nom.contains("_"), "Un nom lisible est donné pour « %s » (%s)" % [cle, nom])
	# Le système qui ne se prononce pas lit ce que les écrans lisent aujourd'hui : rien ne bouge pour eux.
	_egal(GameConstants.get_nom_de_caracteristique("force"),
		GameConstants.get_nom_de_caracteristique("force", GameConstants.SystemeRegles.D20),
		"Sans système déclaré, la lecture est celle d'hier")
	_fin("la nomenclature est un affichage")


## ==============================================================================
## 2. LA CROISSANCE DES RÉSERVES (CroissanceD100.reserves)
## ==============================================================================

## La base ne dit jamais rien des réserves : c'est la porte que la montée de niveau interroge AVANT de lire un gain.
func test_une_croissance_muette_ne_parle_pas_des_reserves() -> void:
	_debut("une croissance muette ne parle pas des réserves")
	var croissance := Croissance.new()
	_egal(croissance.donne_la_reserve("pv"), false, "La base ne parle pas des PV")
	_egal(croissance.donne_la_reserve("mp"), false, "…ni de la réserve magique")
	_egal(croissance.tirer_gains_de_reserves(5), {}, "…et elle ne donne aucun gain")
	_fin("une croissance muette ne parle pas des réserves")


## ⭐⭐ SANS `reserves`, la croissance du d100 est celle d'aujourd'hui : les dés de la classe décident.
func test_sans_reserves_la_classe_decide() -> void:
	_debut("sans réserves, la classe décide")
	var croissance := CroissanceD100.new()
	croissance.stats = { "force": [85, 10] }
	_egal(croissance.donne_la_reserve("pv"), false, "Les PV ne sont pas de son ressort")
	_egal(croissance.tirer_gains_de_reserves(3), {}, "…et elle n'en donne aucun")
	_fin("sans réserves, la classe décide")


## ⭐⭐ AVEC `reserves` : les pourcentages du classeur, et un gain de zéro qui n'écrit rien du tout.
func test_les_reserves_se_gagnent_au_pourcentage() -> void:
	_debut("les réserves se gagnent au pourcentage")
	var croissance := CroissanceD100.new()
	croissance.reserves = { "pv": [100, 0], "mp": [0, 0] }
	_egal(croissance.donne_la_reserve("pv"), true, "Elle parle des PV")
	_egal(croissance.donne_la_reserve("mp"), true, "…et de la réserve magique")
	_egal(croissance.donne_la_reserve("sp"), false, "…mais pas de la seconde réserve, qu'elle n'a pas écrite")
	for niveau in [2, 5, 9]:
		var gains: Dictionary = croissance.tirer_gains_de_reserves(niveau)
		_egal(int(gains.get("pv", 0)), 1, "Cent pour cent de +1 : toujours 1 PV au niveau %d" % niveau)
		# ⚠️ « 0 % de +1, 0 % de +2 » n'écrit AUCUNE clé : c'est le vrai « rien ce niveau », et c'est pour ça que
		# l'appelant demande d'abord à donne_la_reserve s'il doit ou non retomber sur les dés de sa classe.
		_verifier(not gains.has("mp"), "Zéro pour cent n'écrit rien du tout, pas même un zéro (niveau %d)" % niveau)
	_fin("les réserves se gagnent au pourcentage")


## ==============================================================================
## 3. LA MONTÉE DE NIVEAU (le câblage, dans FicheEntite)
## ==============================================================================

## Le chemin d'hier, intact : sans `reserves`, les réserves de la montée viennent toujours des dés et des tables.
## ⚠️ L'essai n'affirme PAS combien : ce serait affirmer un dé de la classe. Il affirme que la porte s'ouvre.
func test_sans_reserves_la_montee_lit_la_classe() -> void:
	_debut("sans réserves, la montée lit la classe")
	_rediriger_les_ecritures()
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai de la montée ignoré)")
		return
	var fiche := _fiche(def_classe.id)
	var pv_avant := fiche.pv_max
	fiche.augmenter_niveau()
	_verifier(fiche.pv_max - pv_avant >= 1, "La montée donne toujours au moins 1 PV : +%d" % (fiche.pv_max - pv_avant))
	_fin("sans réserves, la montée lit la classe")


## ⭐⭐⭐ ET LE CŒUR DE LA DEMANDE : quand la croissance écrit les pourcentages, c'est ELLE qui donne les réserves —
## le dé de la classe ne doit plus s'en mêler, et « 0 » doit rester zéro.
func test_les_reserves_remplacent_les_des() -> void:
	_debut("les réserves remplacent les dés")
	_rediriger_les_ecritures()
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai de la montée ignoré)")
		return
	var croissance := CroissanceD100.new()
	croissance.reserves = { "pv": [100, 0], "mp": [0, 0] }
	var avant := def_classe.croissance
	def_classe.croissance = croissance
	var fiche := _fiche(def_classe.id)
	var pv_avant := fiche.pv_max
	var mp_avant := fiche.mp_max
	fiche.augmenter_niveau()
	def_classe.croissance = avant   # ⚠️ rendu AVANT toute vérification : le catalogue ne doit pas rester modifié
	_egal(fiche.pv_max - pv_avant, 1, "Cent pour cent de +1 : +1 PV exactement, et le dé de la classe n'a pas parlé")
	_egal(fiche.mp_max - mp_avant, 0, "Zéro pour cent : la réserve magique ne bouge pas d'un point")
	_fin("les réserves remplacent les dés")


## Les deux règles vivent CÔTÉ À CÔTE : une croissance qui n'écrit que la réserve magique laisse les PV au dé de
## la classe. C'est la promesse « vide = rien de changé », appliquée réserve par réserve.
func test_une_seule_reserve_peut_etre_ecrite() -> void:
	_debut("une seule réserve peut être écrite")
	_rediriger_les_ecritures()
	var def_classe := _une_classe_du_catalogue()
	if def_classe == null:
		print("(aucune classe du d100 dans le catalogue — essai de la montée ignoré)")
		return
	var croissance := CroissanceD100.new()
	croissance.reserves = { "mp": [0, 0] }
	var avant := def_classe.croissance
	def_classe.croissance = croissance
	var fiche := _fiche(def_classe.id)
	var pv_avant := fiche.pv_max
	var mp_avant := fiche.mp_max
	fiche.augmenter_niveau()
	def_classe.croissance = avant
	_egal(fiche.mp_max - mp_avant, 0, "La réserve écrite obéit au pourcentage : zéro, et le dé de la classe n'a pas parlé")
	_verifier(fiche.pv_max - pv_avant >= 1, "…et les PV, qu'elle n'a pas écrits, gardent le chemin d'hier : +%d"
		% (fiche.pv_max - pv_avant))
	_fin("une seule réserve peut être écrite")
