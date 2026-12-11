extends Node

## LES QUÊTES — ce que le guichet fait avancer, ce qu'un abandon annule, ce qu'une échéance fait échouer,
## et ce qu'une remise rend.
##
## ⭐⭐⭐ CE QUE CE TEST GARDE (demande de l'auteur, 10 déc. 2026 : « il nous manque un système de quête ») :
## une quête est de la DONNÉE qui se décrit (un type d'objectif, une cible, un nombre) ; le progrès
## appartient à la PARTIE et non à l'équipe ; un abandon ANNULE ; une échéance FAIT ÉCHOUER ; et une remise
## ne paie qu'une fois.
##
## ⚠️ IL MÈNE SES PROPRES QUÊTES : il n'en recopie aucune de l'auteur (règle du projet — il renomme, il
## rééquilibre, il supprime), et il n'écrit donc jamais dans `Resources/Quetes`. Le seul moment où il lit
## le dossier, c'est pour vérifier que ce qui y est écrit EXISTE vraiment.
##
## ⚠️⚠️ IL REDIRIGE LES SAUVEGARDES (dossier de test, slot 8, options et régions de test) : un de ses tests
## écrit une partie, et ce ne doit pas être celle de l'auteur.

var echecs: Array[String] = []
## Les créatures connues (nom de fichier sans extension → chemin), tous systèmes confondus.
var _creatures: Dictionary = {}
## Les étages de donjon connus (`id_etage` → vrai), rempli à la première demande.
var _etages: Dictionary = {}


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
	GameState.nom_sauvegarde_actuelle = "Test quetes"
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	# ⚠️ LE DOSSIER DES RÉGIONS DE TEST DOIT EXISTER : `charger_partie` relit la région de la partie par
	# son dossier, et un dossier absent n'est pas un dossier vide (voir FileUtils).
	DirAccess.make_dir_recursive_absolute("user://sauvegardes_test/regions")
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()


## ⚠️ UNE QUÊTE MONTÉE PAR LE TEST : identifiant d'essai, et rien de recopié de l'auteur. Ses récompenses
## sont volontairement modestes (une formule de dés, sept XP) : ce qu'on mesure, c'est le MÉCANISME.
func _quete_d_essai(id: String, type: GameConstants.TypeObjectif, cle: String = "", quantite: int = 1) -> FicheQuete:
	var objectif := ObjectifQuete.new()
	objectif.type = type
	objectif.cle = cle
	objectif.quantite = quantite
	var quete := FicheQuete.new()
	quete.id = id
	quete.nom = "Essai %s" % id
	quete.or_gain = "2d6"
	quete.xp = 7
	quete.objectifs.append(objectif)
	return quete


func _perso(nom: String, niveau: int = 1) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.level = niveau
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## LES CRÉATURES CONNUES, tous dossiers confondus : nom du fichier sans extension → son chemin. Un système
## au moins porte « goblin », et le test ne suppose donc pas lequel l'auteur joue.
func _creatures_connues() -> Dictionary:
	if _creatures.is_empty():
		for chemin in GameConstants.fichiers_de("res://Resources/Monsters"):
			_creatures[chemin.get_file().get_basename()] = chemin
	return _creatures


func _chemin_d_une_creature(nom: String) -> String:
	return str(_creatures_connues().get(nom, ""))


## LES ÉTAGES CONNUS du projet : c'est la RESSOURCE qui dit son identifiant (`id_etage`) — le dossier des
## niveaux mêle les tables de rencontres aux étages, et le nom du fichier ne suffit donc pas.
func _etages_connus() -> Dictionary:
	if _etages.is_empty():
		for chemin in GameConstants.fichiers_de("res://Resources/Levels"):
			var ressource: Resource = load(chemin)
			if ressource is DonjonEtage:
				_etages[(ressource as DonjonEtage).id_etage] = true
	return _etages


## ==============================================================================
## 1. LE CATALOGUE — CE QUI EST ÉCRIT EXISTE
## ==============================================================================

func test_le_catalogue_est_complet() -> void:
	_debut("Chaque quête du dossier nomme des choses qui existent")
	var vues := {}
	for quete in Quetes.get_toutes():
		_verifier(not quete.id.is_empty(), "Chaque quête a un identifiant")
		_verifier(not vues.has(quete.id), "L'identifiant « %s » n'apparaît qu'une fois" % quete.id)
		vues[quete.id] = true
		_verifier(not quete.nom.is_empty(), "« %s » a un nom à montrer" % quete.id)
		_verifier(quete.get_nombre_d_objectifs() > 0, "« %s » a au moins un objectif" % quete.id)
		_verifier(quete.niveau_requis >= 0, "« %s » demande un niveau sensé" % quete.id)
		_verifier(quete.duree_heures >= 0.0, "« %s » a un délai sensé" % quete.id)
		_verifier(not quete.id.contains(" "), "L'identifiant de « %s » s'écrit sans espace" % quete.id)
		if not quete.donneur.is_empty():
			_verifier(
				DefinitionsSites.get_site(quete.donneur) != null,
				"Le donneur « %s » de « %s » existe" % [quete.donneur, quete.id]
			)
		if not quete.prerequis_quete.is_empty():
			_verifier(
				Quetes.existe(quete.prerequis_quete),
				"La quête préalable « %s » de « %s » existe" % [quete.prerequis_quete, quete.id]
			)
		for objectif in quete.objectifs:
			if objectif == null:
				echecs.append("Un objectif vide dans « %s »" % quete.id)
				continue
			_verifier(
				objectif.get_quantite_voulue() >= 1,
				"Un objectif de « %s » demande au moins une chose" % quete.id
			)
			_verifier(
				not objectif.get_phrase().strip_edges().is_empty(),
				"Un objectif de « %s » sait se dire" % quete.id
			)
			_verifier_cible(objectif, quete.id)

	# ⭐ LE CONTRÔLE QUI COMPTE VRAIMENT : s'il y a des quêtes, elles doivent être PRENABLES. C'est ainsi
	# qu'une quête écrite « à la main » ne reste pas des mois dans un coin sans que personne le voie.
	for quete in Quetes.get_toutes():
		var raison := Quetes.raison_de_ne_pas_accepter(quete)
		if not raison.is_empty() and not quete.obligatoire:
			# Une raison est légitime (niveau requis, quête préalable) : ce qui ne l'est pas, c'est un
			# refus qu'aucune condition n'explique.
			var explique := raison.contains("niveau") or raison.contains("venir à bout")
			_verifier(explique, "« %s » se refuse pour une raison qu'on peut lever : %s" % [quete.id, raison])

	# ⚠️ LA QUÊTE D'EXEMPLE N'EST PAS OBLIGATOIRE : elle ne doit pas s'inviter dans le journal du joueur.
	for quete in Quetes.get_obligatoires():
		_verifier(
			quete.obligatoire,
			"« %s » est annoncée obligatoire, et elle l'est" % quete.id
		)
	_fin("Chaque quête du dossier nomme des choses qui existent")


## Ce qu'un objectif désigne doit exister : une créature du dossier des monstres, un objet du catalogue,
## un LIEU du catalogue des sites. ⚠️ Ce qu'on ne peut PAS résoudre sans supposer un système (un objet
## posé, dont on ne sait pas dans quel donjon il vit) n'est pas vérifié ici — mieux vaut se taire que
## d'écrire une règle fausse.
func _verifier_cible(objectif: ObjectifQuete, id_quete: String) -> void:
	if not objectif.lieu.is_empty():
		_verifier(
			DefinitionsSites.get_site(objectif.lieu) != null or _etages_connus().has(objectif.lieu),
			"Le lieu « %s » de « %s » existe (un site de la carte ou un étage de donjon)" % [
				objectif.lieu, id_quete
			]
		)
	if not objectif.cle.is_empty():
		match objectif.type:
			GameConstants.TypeObjectif.TUER:
				_verifier(
					_creatures_connues().has(objectif.cle),
					"La créature « %s » de « %s » existe au dossier des monstres" % [objectif.cle, id_quete]
				)
			GameConstants.TypeObjectif.FABRIQUER, GameConstants.TypeObjectif.RAMENER:
				_verifier(
					CatalogueObjets.trouver(objectif.cle) != null,
					"L'objet « %s » de « %s » existe au catalogue" % [objectif.cle, id_quete]
				)
			_:
				pass
	if int(objectif.type) == int(GameConstants.TypeObjectif.ATTEINDRE):
		_verifier(
			not objectif.lieu.is_empty(),
			"Un objectif « atteindre » de « %s » dit OÙ aller" % id_quete
		)


## ==============================================================================
## 2. LE GUICHET — UN FAIT, UN OBJECTIF
## ==============================================================================

func test_un_fait_fait_avancer_l_objectif_qui_l_attend() -> void:
	_debut("Un fait signalé fait avancer l'objectif qui l'attend")
	GameState.reinitialiser_partie()
	var quete := _quete_d_essai("essai_guichet", GameConstants.TypeObjectif.TUER, "goblin", 2)
	_verifier(Quetes.accepter(quete).size() > 0, "La quête s'accepte")
	_verifier(Quetes.est_acceptee(quete.id), "…et elle est en cours")
	_egal(Quetes.get_en_cours().size(), 1, "…et c'est la seule")

	var chemin := _chemin_d_une_creature("goblin")
	_verifier(not chemin.is_empty(), "Un gobelin existe dans le dossier des créatures")
	if chemin.is_empty():
		_fin("Un fait signalé fait avancer l'objectif qui l'attend")
		return

	# ⚠️ ON SIGNALE LE CHEMIN DU MODÈLE, pas un identifiant inventé : c'est exactement ce que fera le
	# combat (voir Identification.get_cle — la clé du bestiaire, et donc le même monstre pour tout le jeu).
	_verifier(
		Quetes.signaler(GameConstants.TypeObjectif.TUER, chemin).is_empty(),
		"Le premier gobelin ne suffit pas, et ne dit rien"
	)
	_egal(Quetes.get_progres(quete.id), [1], "…mais il compte pour un")
	# ⚠️ DEUX PHRASES, ET C'EST JUSTE : le second gobelin accomplit l'unique objectif, ce qui rend du même
	# coup la quête prête à être rendue. Le guichet dit les deux, dans cet ordre.
	var phrases := Quetes.signaler(GameConstants.TypeObjectif.TUER, chemin)
	_egal(phrases.size(), 2, "Le second accomplit l'objectif et annonce la quête prête : %s" % str(phrases))
	_verifier(
		phrases[0].begins_with("Objectif accompli") and phrases[1].begins_with("Quête prête"),
		"…dans cet ordre : %s" % str(phrases)
	)
	_egal(Quetes.get_objectifs_en_clair(quete), ["Tuer 2 goblin — fait"], "L'objectif se lit comme fait")

	# UN AUTRE MONSTRE NE COMPTE PAS : l'objectif attend CETTE créature-là.
	var autre := _chemin_d_une_creature("hobgoblin")
	if not autre.is_empty():
		var seconde := _quete_d_essai("essai_autre", GameConstants.TypeObjectif.TUER, "goblin", 1)
		Quetes.accepter(seconde)
		_verifier(
			Quetes.signaler(GameConstants.TypeObjectif.TUER, autre).is_empty(),
			"Un hobgobelin n'est pas un gobelin"
		)
		_egal(Quetes.get_progres(seconde.id), [0], "…et son objectif n'avance pas")
	_fin("Un fait signalé fait avancer l'objectif qui l'attend")


func test_un_objectif_de_lieu_ne_compte_qu_a_sa_place() -> void:
	_debut("Un objectif qui nomme un lieu ne compte que là")
	GameState.reinitialiser_partie()
	var quete := _quete_d_essai("essai_lieu", GameConstants.TypeObjectif.ATTEINDRE, "", 1)
	quete.objectifs[0].lieu = "cryptes_cendregarde"
	Quetes.accepter(quete)

	_verifier(
		Quetes.signaler(GameConstants.TypeObjectif.ATTEINDRE, "", 1.0, "cendregarde").is_empty(),
		"Arriver ailleurs ne compte pas"
	)
	_egal(Quetes.get_progres(quete.id), [0], "…et l'objectif reste à zéro")
	_egal(
		Quetes.signaler(GameConstants.TypeObjectif.ATTEINDRE, "", 1.0, "cryptes_cendregarde").size(), 2,
		"Arriver là l'accomplit — et la quête est prête à être rendue (deux phrases)"
	)
	_egal(Quetes.get_objectifs_en_clair(quete), ["Se rendre cryptes_cendregarde — fait"], "L'objectif se lit")
	_fin("Un objectif qui nomme un lieu ne compte que là")


## ==============================================================================
## 3. LA REMISE — CE QU'ELLE REND, ET UNE SEULE FOIS
## ==============================================================================

func test_la_remise_ne_paie_qu_une_fois() -> void:
	_debut("Une quête remplie se rend une fois, et pas deux")
	GameState.reinitialiser_partie()
	var ressource := str(GameConstants.RESSOURCES.keys()[0])
	var quete := _quete_d_essai("essai_remise", GameConstants.TypeObjectif.NIVEAU, "", 2)
	quete.ressources = {ressource: 1}
	Quetes.accepter(quete)

	# TANT QUE L'OBJECTIF N'EST PAS REMPLI, ON NE REND RIEN.
	var trop_tot := Quetes.remettre(quete)
	_verifier(not bool(trop_tot["reussi"]), "On ne rend pas une quête inachevée")
	_verifier(
		str(trop_tot["raison"]).contains("objectif"),
		"…et la raison le dit : %s" % str(trop_tot["raison"])
	)

	# ⭐ NIVEAU EST UN PALIER, PAS UN COMPTE : un premier signal trop bas ne l'accomplit pas.
	Quetes.signaler(GameConstants.TypeObjectif.NIVEAU, "", 1.0)
	_egal(Quetes.get_progres(quete.id), [1], "Le niveau atteint se retient")
	Quetes.signaler(GameConstants.TypeObjectif.NIVEAU, "", 2.0)

	var remise := Quetes.remettre(quete)
	_verifier(bool(remise["reussi"]), "Elle se rend une fois remplie")
	_verifier(int(remise["or"]) > 0, "Elle rend de l'or (2d6, tiré)")
	_egal(int(remise["xp"]), quete.xp, "…et l'XP qu'elle annonce")
	_egal((remise["ressources"] as Dictionary).get(ressource, 0), 1, "…et ses ressources")
	_egal(str(remise["raison"]), "", "…et elle n'a plus de raison de refuser")
	_verifier(Quetes.est_terminee(quete.id), "L'état passe à accomplie")
	_egal(Quetes.get_en_cours().size(), 0, "Elle n'est plus en cours")

	# ⚠️⚠️ LA SECONDE REMISE EST REFUSÉE : c'est ce qui garantit qu'une récompense ne tombe pas deux fois
	# sur un clic de trop (ou sur un écran rouvert).
	var seconde := Quetes.remettre(quete)
	_verifier(not bool(seconde["reussi"]), "On ne la rend pas deux fois")
	_egal(int(seconde["or"]), 0, "…et la seconde ne rend rien")
	_fin("Une quête remplie se rend une fois, et pas deux")


## ==============================================================================
## 4. L'ABANDON — IL ANNULE TOUT
## ==============================================================================

func test_un_abandon_annule_tout() -> void:
	_debut("Un abandon annule la quête, progression comprise")
	GameState.reinitialiser_partie()
	var quete := _quete_d_essai("essai_abandon", GameConstants.TypeObjectif.EXPLORER, "", 5)
	Quetes.accepter(quete)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 3.0)
	_egal(Quetes.get_progres(quete.id), [3], "Trois sur cinq avant l'abandon")

	var phrases := Quetes.abandonner(quete)
	_verifier(phrases.size() == 1 and phrases[0].contains(quete.nom), "L'abandon se raconte : %s" % str(phrases))
	_egal(Quetes.get_etat(quete.id), Quetes.JAMAIS_VUE, "L'état est effacé : elle n'a jamais été prise")
	_egal(Quetes.get_progres(quete.id), [], "…et la progression avec")
	_egal(Quetes.raison_de_ne_pas_accepter(quete), "", "…elle se repropose donc, sans condition")
	_egal(Quetes.get_en_cours().size(), 0, "Plus rien en cours")

	# ⚠️ CE QUI NE S'ABANDONNE PAS : une quête obligatoire, et celle qui l'interdit.
	var principale := _quete_d_essai("essai_obligatoire", GameConstants.TypeObjectif.TENIR, "", 1)
	principale.obligatoire = true
	Quetes.accepter(principale)
	_verifier(
		not Quetes.raison_de_ne_pas_abandonner(principale).is_empty(),
		"Une quête obligatoire ne s'abandonne pas"
	)
	var tenace := _quete_d_essai("essai_tenace", GameConstants.TypeObjectif.TENIR, "", 1)
	tenace.abandonnable = false
	Quetes.accepter(tenace)
	_verifier(not Quetes.raison_de_ne_pas_abandonner(tenace).is_empty(), "Ni une quête marquée sans abandon")
	_fin("Un abandon annule la quête, progression comprise")


## ==============================================================================
## 5. L'ÉCHÉANCE — LE TEMPS QU'ON A, ET CE QU'IL FAIT
## ==============================================================================

func test_une_echeance_fait_echouer_la_quete() -> void:
	_debut("Passé le délai, la quête échoue — et elle ne se reprend pas")
	GameState.reinitialiser_partie()
	var pressee := _quete_d_essai("essai_echeance", GameConstants.TypeObjectif.TENIR, "", 10)
	pressee.duree_heures = 24.0
	Quetes.accepter(pressee)
	# UNE QUÊTE SANS DÉLAI NE S'USE PAS : le même temps passe, et il ne lui arrive rien.
	var tranquille := _quete_d_essai("essai_tranquille", GameConstants.TypeObjectif.TENIR, "", 10)
	Quetes.accepter(tranquille)

	var minutes: float = GameState.get_minutes_de_jeu()
	_verifier(Quetes.verifier_les_echeances().is_empty(), "Tant que le délai court, rien n'échoue")
	GameState.temps.avancer(25.0)
	_verifier(GameState.get_minutes_de_jeu() > minutes, "L'horloge a bien avancé")
	_egal(Quetes.verifier_les_echeances().size(), 1, "Seule l'échéance de la pressée tombe")
	_verifier(Quetes.a_echoue(pressee.id), "La pressée a échoué")
	_egal(Quetes.get_etat(tranquille.id), int(GameConstants.EtatQuete.ACCEPTEE), "L'autre continue")
	_egal(Quetes.get_en_cours().size(), 1, "…et elle est la seule en cours")
	_verifier(
		not Quetes.raison_de_ne_pas_accepter(pressee).is_empty(),
		"Une quête échouée ne se reprend pas"
	)
	_fin("Passé le délai, la quête échoue — et elle ne se reprend pas")


## ==============================================================================
## 6. LES CONDITIONS — ELLES SE DISENT, ELLES NE BLOQUENT PAS EN SILENCE
## ==============================================================================

func test_les_conditions_ne_bloquent_pas_en_silence() -> void:
	_debut("Une quête dit POURQUOI on ne peut pas la prendre")
	GameState.reinitialiser_partie()
	# ⚠️ LE NIVEAU SE LIT DANS LA DONNÉE (la quête), il n'est pas recopié ici.
	var exigeante := _quete_d_essai("essai_niveau", GameConstants.TypeObjectif.ATTEINDRE, "", 1)
	exigeante.objectifs[0].lieu = "cendregarde"
	exigeante.niveau_requis = 5
	var raison := Quetes.raison_de_ne_pas_accepter(exigeante)
	_verifier(not raison.is_empty(), "Sans le niveau, la raison est dite : %s" % raison)
	_verifier(Quetes.accepter(exigeante).size() > 0, "…et l'acceptation la refuse")
	_egal(Quetes.get_etat(exigeante.id), Quetes.JAMAIS_VUE, "…sans rien accepter du tout")

	# LA GUILDE MONTE : le meilleur personnage ouvre la quête.
	GameState.guilde_personnages.append(_perso("Vétéran", exigeante.niveau_requis))
	_egal(
		Quetes.niveau_de_la_guilde(), exigeante.niveau_requis,
		"Le niveau de la guilde est celui de son meilleur personnage"
	)
	_egal(Quetes.raison_de_ne_pas_accepter(exigeante), "", "Avec le niveau, plus rien ne s'y oppose")

	# LA QUÊTE PRÉALABLE : tant qu'elle n'est pas ACCOMPLIE, l'autre ne s'ouvre pas.
	var prealable := _quete_d_essai("essai_prealable", GameConstants.TypeObjectif.ATTEINDRE, "", 1)
	prealable.objectifs[0].lieu = "cendregarde"
	Quetes.accepter(prealable)
	var suivante := _quete_d_essai("essai_suivante", GameConstants.TypeObjectif.ATTEINDRE, "", 1)
	suivante.objectifs[0].lieu = "cendregarde"
	suivante.prerequis_quete = prealable.id
	_verifier(
		Quetes.raison_de_ne_pas_accepter(suivante).contains(prealable.nom),
		"La raison nomme la quête qu'il faut finir"
	)
	Quetes.signaler(GameConstants.TypeObjectif.ATTEINDRE, "", 1.0, "cendregarde")
	Quetes.remettre(prealable)
	_egal(Quetes.raison_de_ne_pas_accepter(suivante), "", "Elle s'ouvre une fois l'autre rendue")

	# ⚠️⚠️ UNE QUÊTE OBLIGATOIRE IGNORE CES CONDITIONS : « il faut le niveau 5 » sert à PROPOSER un contrat,
	# pas à empêcher l'histoire de commencer (elle est acceptée d'office par une partie neuve).
	var principale := _quete_d_essai("essai_principale", GameConstants.TypeObjectif.TENIR, "", 1)
	principale.obligatoire = true
	principale.niveau_requis = 9999
	principale.prerequis_quete = "quete_qui_n_existe_pas"
	_egal(Quetes.raison_de_ne_pas_accepter(principale), "", "Une obligatoire ne se refuse pas")
	_verifier(Quetes.accepter(principale).size() > 0, "…et elle s'accepte")
	_fin("Une quête dit POURQUOI on ne peut pas la prendre")


## ==============================================================================
## 7. LE PROGRÈS EST CELUI DE LA PARTIE
## ==============================================================================

func test_le_progres_appartient_a_la_partie() -> void:
	_debut("Le progrès d'une quête est celui de la partie, pas d'une équipe")
	GameState.reinitialiser_partie()
	var quete := _quete_d_essai("essai_partie", GameConstants.TypeObjectif.EXPLORER, "", 4)
	Quetes.accepter(quete)
	# ⭐⭐⭐ DEUX ÉQUIPES, UNE SEULE PARTIE (décision de l'auteur : « les équipes sont indépendantes mais
	# appartiennent à la même partie/guilde ») : le moteur ne regarde même pas quelle équipe est active.
	var premiere := GameState.creer_equipe("Les premiers")
	var seconde := GameState.creer_equipe("Les seconds")
	_verifier(premiere != null and seconde != null and premiere != seconde, "Deux équipes distinctes")
	GameState.equipe_active = premiere
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 2.0, "cryptes_cendregarde")
	_egal(Quetes.get_progres(quete.id), [2], "Le fait compte pour la partie")
	GameState.equipe_active = seconde
	_egal(Quetes.get_progres(quete.id), [2], "…et il compte encore en changeant d'équipe active")
	_egal(Quetes.get_en_cours().size(), 1, "La quête est en cours pour toutes les équipes")
	_fin("Le progrès d'une quête est celui de la partie, pas d'une équipe")


## ==============================================================================
## 8. LA SAUVEGARDE — UNE PARTIE RECHARGÉE RETROUVE SES QUÊTES
## ==============================================================================

func test_l_etat_survit_a_la_sauvegarde() -> void:
	_debut("Une partie rechargée retrouve ses quêtes au même point")
	_isoler_sauvegardes()
	var quete := _quete_d_essai("essai_sauvegarde", GameConstants.TypeObjectif.EXPLORER, "", 4)
	quete.duree_heures = 48.0
	Quetes.accepter(quete)
	Quetes.signaler(GameConstants.TypeObjectif.EXPLORER, "", 3.0, "cryptes_cendregarde")
	_egal(Quetes.get_progres(quete.id), [3], "Trois cases avant de sauvegarder")
	var etat_avant := Quetes.get_etat(quete.id)

	_verifier(GameState.sauvegarder_manuellement(8), "La partie s'écrit dans le slot de test")
	GameState.quetes.clear()
	_egal(Quetes.get_etat(quete.id), Quetes.JAMAIS_VUE, "On a vidé la mémoire de la partie")

	_verifier(GameState.charger_partie(8), "…et elle se recharge")
	_egal(Quetes.get_progres(quete.id), [3], "Le compte est revenu")
	_egal(Quetes.get_etat(quete.id), etat_avant, "…avec son état")
	_verifier(Quetes.est_acceptee(quete.id), "…et elle est toujours en cours")
	_rendre_les_sauvegardes()
	_fin("Une partie rechargée retrouve ses quêtes au même point")


## ==============================================================================
## 9. UNE PARTIE NEUVE N'HÉRITE PAS DES QUÊTES DE LA PRÉCÉDENTE
## ==============================================================================

## ⭐⭐⭐ « LES QUÊTES APPARTIENNENT À LA PARTIE » (décision de l'auteur) — y compris celles qu'un événement
## scénarisé monte à la volée : elles vivent dans la SESSION (voir Quetes._de_la_session), pas au dossier.
##
## ⚠️⚠️ SANS ÊTRE OUBLIÉES AU RESET, ELLES RESTENT PROPOSÉES PARTOUT DANS LA PARTIE SUIVANTE : `get_propositions`
## offre toute quête jamais prise, et une quête SANS DONNEUR s'offre à TOUS les lieux. C'est un vrai défaut de
## jeu — la partie neuve se retrouve avec le contrat de l'histoire d'avant, à prendre dans n'importe quelle
## ville — et c'est ce qu'un test voisin a mis au jour (voir test_quetes_ui.gd).
func test_une_partie_neuve_oublie_les_quetes_de_la_session() -> void:
	_debut("Une partie neuve oublie les quêtes montées à la volée")
	_isoler_sauvegardes()

	# Une quête d'essai SANS DONNEUR : la règle de `get_propositions` veut alors qu'elle s'offre partout.
	var quete := _quete_d_essai("essai_session", GameConstants.TypeObjectif.EXPLORER)
	Quetes.enregistrer(quete)
	_egal(Quetes.get_propositions("n_importe_ou").size(), 1, "Une quête sans donneur s'offre à tout lieu")
	_verifier(Quetes.get_par_id("essai_session") != null, "…et la partie sait la retrouver")

	# ON REPART D'UNE PARTIE NEUVE : elle ne doit plus rien en savoir.
	GameState.reinitialiser_partie()
	_egal(Quetes.get_propositions("n_importe_ou").size(), 0, "Une partie neuve ne la propose plus nulle part")
	_verifier(Quetes.get_par_id("essai_session") == null, "…et elle ne répond même plus à son identifiant")

	_rendre_les_sauvegardes()
	_fin("Une partie neuve oublie les quêtes montées à la volée")
