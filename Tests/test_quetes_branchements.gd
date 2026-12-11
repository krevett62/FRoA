extends Node

## LES BRANCHEMENTS DES QUÊTES — chaque guichet du jeu vers `Quetes.signaler`.
##
## ⭐⭐⭐ CE QU'ON MESURE ICI : qu'une quête à peine acceptée s'avance TOUTE SEULE quand le jeu vit. Chaque
## test fait donc jouer un VRAI guichet — une créature qui tombe, l'horloge, une vente, l'atelier, un lieu
## qui sert, une case de donjon explorée — et regarde le compteur bouger. C'est la seule façon de savoir
## qu'un branchement existe : un `signaler` oublié ne se voit ni à l'écran, ni ailleurs.
##
## ⚠️ IL MÈNE SES PROPRES QUÊTES, SES PROPRES CRÉATURES ET SES PROPRES OBJETS (règle du projet : l'auteur
## renomme, rééquilibre et supprime — un test ne recopie donc rien de ses données), et il ne touche jamais
## `Resources/Quetes`.
##
## ⚠️⚠️ IL REDIRIGE LES SAUVEGARDES (dossier de test, slot 8, options et régions de test) : plusieurs de ces
## gestes sauvegardent en passant, et ce ne doit pas être la partie de l'auteur.

var echecs: Array[String] = []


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


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test quetes branchements"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test/regions")
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## ⚠️ UNE QUÊTE MONTÉE PAR LE TEST : identifiant d'essai, aucune donnée de l'auteur recopiée.
func _quete_d_essai(id: String, type: GameConstants.TypeObjectif, cle: String = "", quantite: int = 1) -> FicheQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = "Essai %s" % id
	quete.objectifs.append(objectif)
	return quete


## Une CRÉATURE de test : elle porte le modèle qu'on lui donne, comme celles du classeur des monstres
## (c'est `modele_source` qui l'identifie, voir FicheEntite).
func _creature(nom: String, modele: String) -> FicheEntite:
	var bete := FicheEntite.new()
	bete.nom = nom
	bete.modele_source = modele
	bete.pv_max = 9
	bete.pv_actuels = 9
	return bete


## Un PERSONNAGE de test, avec une classe du projet : `DefinitionsPersonnage` sait laquelle existe dans le
## système de la partie, le test ne suppose donc pas lequel on joue.
func _heros(nom: String) -> FicheEntite:
	var heros := FicheEntite.new()
	heros.nom = nom
	heros.classe = GameConstants.Classes.GUERRIER
	heros.race = GameConstants.Races.NAIN
	heros.appliquer_race()
	heros.appliquer_definition_classe()
	heros.pv_max = 30
	heros.pv_actuels = 30
	return heros


## Un objet qui se revend, monté par le test : le marchand ne connaît que `sellable` et `valeur_or`.
func _objet_a_vendre() -> FicheItem:
	var objet := FicheItem.new()
	objet.nom = "Bibelot d'essai"
	objet.sellable = true
	objet.valeur_or = 10
	return objet


## Une recette d'essai à DD NUL (elle réussit toujours) : ce qu'on mesure est le GUICHET, pas le dé.
func _recette_reussie(ressource: String) -> Dictionary:
	var tous := CatalogueObjets.get_tous()
	var modele: FicheItem = tous[0] if not tous.is_empty() else null
	return {
		"id": "recette_d_essai",
		"nom": "Essai",
		"competence": str(GameConstants.COMPETENCES[0]["id"]),
		"niveau_requis": 0,
		"dd": 0,
		"heures": 0.0,
		"ressources": [{"ressource": ressource, "quantite": 2}],
		"resultat": {"objet": str(modele.id) if modele != null else "", "quantite": 1},
	}


func _le_journal_raconte(morceau: String) -> bool:
	for ligne in GameState.journal_des_quetes:
		if ligne.contains(morceau):
			return true
	return false


## ==============================================================================
## 1. TUER — LA MORT D'UNE CRÉATURE, ET SEULEMENT LA SIENNE
## ==============================================================================

func test_la_mort_d_une_creature_compte() -> void:
	_debut("Une créature qui tombe compte pour la quête, un héros non")
	_isoler_sauvegardes()
	var quete := _quete_d_essai("essai_mort", GameConstants.TypeObjectif.TUER, "essai_creature", 2)
	Quetes.accepter(quete)

	# ⭐ LA MORT PASSE PAR `subir_degats` → `tomber_si_mort`, le seul endroit où elle s'inscrit dans une
	# fiche : c'est donc là que la quête la voit, et tout ce qui tue la compte (un coup, un piège, un poison).
	var bete := _creature("Bête", "essai_creature")
	bete.subir_degats(99)
	_verifier(not bete.est_vivant(), "La créature est bien morte")
	_egal(Quetes.get_progres(quete.id), [1], "La quête a compté cette créature")

	# ⚠️⚠️ UN HÉROS N'EST PAS UNE CRÉATURE, MÊME S'IL PORTE UN MODÈLE : il appartient à une équipe.
	var equipe := GameState.creer_equipe("Les Témoins")
	var heros := _heros("Témoin")
	heros.modele_source = "essai_creature"
	GameState.ajouter_membre(equipe, heros)
	heros.subir_degats(999)
	_verifier(not heros.est_vivant(), "Le héros est bien tombé")
	_egal(Quetes.get_progres(quete.id), [1], "…et la quête ne l'a pas compté")

	var seconde := _creature("Seconde", "essai_creature")
	seconde.subir_degats(99)
	_egal(Quetes.get_progres(quete.id), [2], "La deuxième créature accomplit l'objectif")
	_verifier(_le_journal_raconte("Objectif accompli"), "…et le journal des quêtes le raconte")
	_rendre_les_sauvegardes()
	_fin("Une créature qui tombe compte pour la quête, un héros non")


func test_une_creature_d_une_autre_espece_ne_compte_pas() -> void:
	_debut("Tuer autre chose que la créature demandée ne compte pas")
	_isoler_sauvegardes()
	var quete := _quete_d_essai("essai_espece", GameConstants.TypeObjectif.TUER, "essai_creature", 1)
	Quetes.accepter(quete)
	var autre := _creature("Autre chose", "essai_autre_creature")
	autre.subir_degats(99)
	_egal(Quetes.get_progres(quete.id), [0], "L'objectif n'avance pas")
	_fin("Tuer autre chose que la créature demandée ne compte pas")


## ==============================================================================
## 2. EXPLORER — LA VRAIE LIGNE DU DONJON
## ==============================================================================

func test_une_case_de_donjon_compte_dans_son_etage() -> void:
	_debut("Une case explorée compte, dans son étage et pas dans un autre")
	_isoler_sauvegardes()
	var etage := DonjonEtage.new()
	etage.id_etage = "etage_d_essai"

	var ici := _quete_d_essai("essai_ici", GameConstants.TypeObjectif.EXPLORER, "", 2)
	ici.objectifs[0].lieu = "etage_d_essai"
	var ailleurs := _quete_d_essai("essai_ailleurs", GameConstants.TypeObjectif.EXPLORER, "", 2)
	ailleurs.objectifs[0].lieu = "un_autre_etage"
	Quetes.accepter(ici)
	Quetes.accepter(ailleurs)

	# ⭐ L'ÉCRAN DU DONJON LUI-MÊME, monté sans entrer dans l'arbre : ce qu'on mesure est SA ligne, pas la
	# mienne. `_reveler_autour_joueur` ne se sert que de l'étage et de la position, donc rien d'autre à
	# préparer — ni équipe, ni scène, ni sauvegarde.
	var donjon: Control = load("res://Scenes/Dungeon/dungeon.tscn").instantiate()
	donjon.etage_actuel = etage
	donjon.pos_joueur = Vector2i(1, 1)
	donjon._reveler_autour_joueur()
	_egal(Quetes.get_progres(ici.id), [9], "Les neuf cases autour du joueur")
	_egal(Quetes.get_progres(ailleurs.id), [0], "…et rien dans un autre étage")

	# ⚠️ REVENIR SUR SES PAS NE RECOMPTE PAS : la case est déjà connue de la partie (c'est ce qui empêche
	# une quête de s'accomplir en tournant en rond).
	donjon._reveler_autour_joueur()
	_egal(Quetes.get_progres(ici.id), [9], "Repasser sur une case connue ne recompte pas")
	donjon.free()
	_rendre_les_sauvegardes()
	_fin("Une case explorée compte, dans son étage et pas dans un autre")


## ==============================================================================
## 3. LE TEMPS — TENIR, ET L'ÉCHÉANCE QUI TOMBE
## ==============================================================================

func test_l_horloge_fait_tenir_et_fait_echouer() -> void:
	_debut("Le temps qui passe compte les jours, et fait tomber les échéances")
	_isoler_sauvegardes()
	var tenace := _quete_d_essai("essai_tenir", GameConstants.TypeObjectif.TENIR, "", 3)
	tenace.duree_heures = 0.0
	Quetes.accepter(tenace)
	var pressee := _quete_d_essai("essai_pressee", GameConstants.TypeObjectif.EXPLORER, "", 5)
	pressee.duree_heures = 24.0
	Quetes.accepter(pressee)

	# ⭐ LE PASSAGE DU TEMPS DU JEU : la route, la nuit, l'atelier — tout passe par `avancer_le_temps`,
	# qui est donc le seul endroit à porter la ligne (voir GameState.avancer_le_temps).
	var aubes := GameState.avancer_le_temps(25.0, 0.0)
	_verifier(aubes > 0, "L'horloge a franchi au moins une aube (%d)" % aubes)
	_egal(Quetes.get_progres(tenace.id), [aubes], "Chaque aube franchie est un jour de tenu")
	_verifier(Quetes.a_echoue(pressee.id), "…et l'échéance de 24 h est tombée")

	# ⚠️ LA PHRASE DOIT ARRIVER JUSQU'À L'ÉCRAN qui regarde l'horloge : c'est le journal du temps, celui que
	# lisent le voyage et la nuit (voir GameState.journal_du_temps).
	_verifier(
		_l_une_contient(GameState.journal_du_temps, "Quête échouée"),
		"Le journal du temps raconte l'échec : %s" % str(GameState.journal_du_temps)
	)
	_verifier(_le_journal_raconte("Quête échouée"), "…et le journal des quêtes aussi")

	var suivantes := GameState.avancer_le_temps(24.0, 0.0)
	_egal(Quetes.get_progres(tenace.id), [aubes + suivantes], "Les aubes suivantes comptent encore")
	_rendre_les_sauvegardes()
	_fin("Le temps qui passe compte les jours, et fait tomber les échéances")


func _l_une_contient(phrases: Array[String], morceau: String) -> bool:
	for phrase in phrases:
		if phrase.contains(morceau):
			return true
	return false


## ==============================================================================
## 4. LE COMMERCE — LA VENTE AU MARCHÉ
## ==============================================================================

func test_une_vente_compte_pour_le_commerce() -> void:
	_debut("Vendre compte pour le commerce, au prix de la vente")
	_isoler_sauvegardes()
	var objet := _objet_a_vendre()
	var prix := Marche.prix_vente(objet)
	_verifier(prix > 0, "L'objet d'essai se revend (%d po)" % prix)
	var quete := _quete_d_essai("essai_commerce", GameConstants.TypeObjectif.COMMERCE, "", prix * 2)
	Quetes.accepter(quete)

	var vente := Marche.vendre(objet)
	_verifier(bool(vente["succes"]), "Le marchand reprend l'objet")
	_egal(Quetes.get_progres(quete.id), [prix], "La quête a compté les pièces de la vente")

	# ⚠️ RIEN À VOIR, RIEN À COMPTER : un objet non vendable ne passe même pas par la ligne.
	var rebut := _objet_a_vendre()
	rebut.sellable = false
	var refus := Marche.vendre(rebut)
	_verifier(not bool(refus["succes"]), "Le marchand refuse ce qui ne se revend pas")
	_egal(Quetes.get_progres(quete.id), [prix], "…et la quête n'a pas bougé")
	_rendre_les_sauvegardes()
	_fin("Vendre compte pour le commerce, au prix de la vente")


## ==============================================================================
## 5. L'ATELIER — CE QU'IL FABRIQUE
## ==============================================================================

func test_l_atelier_compte_ce_qu_il_fabrique() -> void:
	_debut("Un objet sorti de l'atelier compte pour la quête qui l'attend")
	_isoler_sauvegardes()
	var ressource := str(GameConstants.RESSOURCES.keys()[0])
	GameState.ajouter_ressource(ressource, 5)
	var recette := _recette_reussie(ressource)
	var objet := CatalogueObjets.trouver(str((recette["resultat"] as Dictionary).get("objet", "")))
	_verifier(objet != null, "La recette d'essai nomme un objet du catalogue")
	if objet == null:
		_rendre_les_sauvegardes()
		_fin("Un objet sorti de l'atelier compte pour la quête qui l'attend")
		return

	var quete := _quete_d_essai("essai_atelier", GameConstants.TypeObjectif.FABRIQUER, str(objet.id), 1)
	Quetes.accepter(quete)
	var artisan := _heros("Artisan")
	var fabrication := Artisanat.tenter(artisan, recette, [artisan])
	_verifier(
		bool(fabrication["reussi"]),
		"La fabrication réussit (elle est à DD nul) : %s" % str(fabrication["texte"])
	)
	_egal(Quetes.get_progres(quete.id), [1], "La quête a compté l'objet fabriqué")
	_rendre_les_sauvegardes()
	_fin("Un objet sorti de l'atelier compte pour la quête qui l'attend")


## ==============================================================================
## 6. LES LIEUX — SERVIR UN SITE
## ==============================================================================

func test_un_lieu_qui_sert_compte() -> void:
	_debut("Servir un lieu compte pour la quête qui l'attend")
	_isoler_sauvegardes()
	var lieu := FicheSite.new()
	lieu.id = "lieu_d_essai"
	var quete := _quete_d_essai("essai_lieu_servi", GameConstants.TypeObjectif.UTILISER, "lieu_d_essai", 2)
	Quetes.accepter(quete)

	PointInteret.marquer_usage(lieu)
	_egal(Quetes.get_progres(quete.id), [1], "Le lieu a servi une fois")
	PointInteret.marquer_usage(lieu)
	_egal(Quetes.get_progres(quete.id), [2], "…puis deux : l'objectif est accompli")
	_rendre_les_sauvegardes()
	_fin("Servir un lieu compte pour la quête qui l'attend")


## ==============================================================================
## 7. LE NIVEAU — LE PALIER ATTEINT
## ==============================================================================

func test_une_montee_de_niveau_compte() -> void:
	_debut("Atteindre un niveau compte pour la quête qui l'attend")
	_isoler_sauvegardes()
	var heros := _heros("Vétéran")
	_verifier(heros.get_definition_classe() != null, "Le héros d'essai a bien une classe")
	if heros.get_definition_classe() == null:
		_rendre_les_sauvegardes()
		_fin("Atteindre un niveau compte pour la quête qui l'attend")
		return
	var quete := _quete_d_essai("essai_niveau_branche", GameConstants.TypeObjectif.NIVEAU, "", heros.level + 1)
	Quetes.accepter(quete)

	var avant := heros.level
	heros.augmenter_niveau()
	_egal(heros.level, avant + 1, "Le héros a bien pris un niveau")
	_egal(Quetes.get_progres(quete.id), [heros.level], "…et la quête a retenu le niveau ATTEINT")
	_verifier(_le_journal_raconte("Objectif accompli"), "…et le journal des quêtes le raconte")
	_rendre_les_sauvegardes()
	_fin("Atteindre un niveau compte pour la quête qui l'attend")
