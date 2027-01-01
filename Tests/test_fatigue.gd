extends Node

## LA FATIGUE : marcher use, se reposer répare.
##
## C'est un COMPTEUR par personnage (`FicheEntite.fatigue`) et des PALIERS déclarés en
## données (`Fatigue` / `PalierFatigue`). Leurs malus sont des états actifs (CURSE), donc
## ils se retrouvent dans `get_stat_totale()` : la fatigue mord vraiment sur le jet
## d'attaque, les dégâts et la défense sans qu'une ligne de combat ait été touchée.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : c'est CE fichier qui l'a révélé — il passe
	# 8/8 tout seul et tombait 7 fois dans la suite, parce qu'un fichier précédent avait laissé la partie en d100.
	# Ce n'est pas un masque : les essais qui veulent un autre système le posent APRÈS cette ligne.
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


## Un GameState neutre : ces tests sauvegardent, ils ne doivent pas écraser une vraie partie
func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test fatigue"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## Un personnage de laboratoire : Force 16 et Constitution 15 — la RÉFÉRENCE du rythme de fatigue
## (voir GameConstants.FATIGUE_CONSTITUTION_REFERENCE), pour que les marches de ces tests coûtent
## exactement le rythme des constantes. Les personnages frêles ou colosses se fabriquent à part.
func _guerrier(nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.force = 16
	perso.constitution = GameConstants.FATIGUE_CONSTITUTION_REFERENCE
	perso.dexterite = 14
	perso.bonus_attaque = 3
	perso.classe_armure = 12
	return perso


## ==============================================================================
## 1. LES PALIERS
## ==============================================================================

func test_paliers() -> void:
	_debut("Les paliers de fatigue sont des données ordonnées")

	var paliers := Fatigue.get_paliers()
	_egal(paliers.size(), 4, "Quatre paliers")
	_egal(Fatigue.get_nom(0), "Frais", "À zéro, on est frais")
	_egal(Fatigue.get_nom(Fatigue.SEUIL_FATIGUE - 1), "Frais", "Juste avant le premier seuil")
	_egal(Fatigue.get_nom(Fatigue.SEUIL_FATIGUE), "Fatigué", "Au seuil, le palier change")
	_egal(Fatigue.get_nom(Fatigue.SEUIL_EPUISE), "Épuisé", "…puis épuisé")
	_egal(Fatigue.get_nom(Fatigue.FATIGUE_MAX), "Rompu", "…et à bout")
	_verifier(Fatigue.get_texte(42).contains("42/100"), "Le texte donne la valeur : %s" % Fatigue.get_texte(42))
	_verifier(Fatigue.get_texte(Fatigue.FATIGUE_MAX + 50).contains("100/100"), "…et plafonne")

	var precedent := -1
	for palier in paliers:
		_verifier(palier != null, "Le palier existe")
		if palier == null:
			continue
		_verifier(palier.seuil > precedent, "Les seuils montent (%d)" % palier.seuil)
		precedent = palier.seuil
		_verifier(not palier.nom.is_empty(), "Chaque palier a un nom")
		_verifier(not palier.description.is_empty(), "…et une phrase à montrer")
	_egal(paliers[0].effets.size(), 0, "Le premier palier ne coûte rien")
	_verifier(paliers[3].effets.size() > paliers[1].effets.size(), "Le dernier palier coûte plus cher que le premier")
	# Le dernier palier porte la VULNÉRABILITÉ : une malédiction de résistance, que le facteur des
	# dégâts traduit en « double dégâts ».
	var vulnerabilite := false
	for effet in paliers[3].effets:
		if effet != null and effet.cible_stat == GameConstants.EffectTarget.ALL_RESISTANCES:
			vulnerabilite = true
	_verifier(vulnerabilite, "Le dernier palier rend vulnérable : %s" % paliers[3].get_resume())
	# ⚠️⭐⭐ LES SEUILS SE LISENT DANS LE RÉGLAGE (GameConstants), JAMAIS EN CLAIR : l'auteur les ajuste
	# entre deux essais — ils sont passés de 50/75 à 60/80. Les constantes de Fatigue ne font que
	# NOMMER les siennes, et c'est cela, le contrôle.
	_egal(Fatigue.SEUIL_FATIGUE, GameConstants.FATIGUE_SEUIL_FATIGUE, "Le premier seuil est celui du réglage")
	_egal(Fatigue.SEUIL_EPUISE, GameConstants.FATIGUE_SEUIL_EPUISE, "…le deuxième aussi")
	_egal(Fatigue.SEUIL_ROMPU, GameConstants.FATIGUE_SEUIL_ROMPU, "…et le dernier est celui du réglage")
	_egal(Fatigue.SEUIL_ROMPU, Fatigue.FATIGUE_MAX, "…qui est le bout du rouleau (le maximum)")
	# ⭐⭐ LES PALIERS VISENT « TOUS LES JETS », JAMAIS LES CARACTÉRISTIQUES : la fatigue gêne les
	# gestes — attaques, sorts, compétences, défenses —, elle n'affaiblit pas le corps. C'est la
	# règle de l'auteur, et c'est aussi ce qui empêche le rythme d'usure de s'emballer sur sa propre
	# Constitution (voir test_la_constitution_regle_le_rythme).
	var cibles: Array[int] = []
	for effet in paliers[1].effets:
		cibles.append(int(effet.cible_stat))
	_egal(cibles.size(), 1, "Le premier palier ne porte qu'un malus : %s" % paliers[1].get_resume())
	_verifier(cibles.has(int(GameConstants.EffectTarget.TOUS_JETS)),
		"…et il vise « tous les jets » : %s" % paliers[1].get_resume())
	_verifier(not cibles.has(int(GameConstants.EffectTarget.ALL_STATS)),
		"⚠️ jamais « toutes les caractéristiques » : on est gêné, pas affaibli")
	_verifier(paliers[1].get_resume().contains("jets"), "Le résumé le dit : %s" % paliers[1].get_resume())

	# Le palier du groupe est celui du membre le plus atteint
	var frais: Array[FicheEntite] = [_guerrier("Frais")]
	var epuise := _guerrier("Épuisé")
	epuise.fatigue = Fatigue.SEUIL_EPUISE
	var groupe: Array[FicheEntite] = [frais[0], epuise]
	# ⚠️ Les NOMS des paliers sont des DONNÉES : on les compare à ceux que rend le catalogue, jamais à
	# une étiquette écrite ici.
	_egal(
		Fatigue.get_palier_le_plus_haut(groupe).nom,
		Fatigue.get_palier(Fatigue.SEUIL_EPUISE).nom,
		"Le groupe suit son membre le plus fatigué"
	)
	_egal(Fatigue.get_nom_le_plus_haut(frais), Fatigue.get_palier(0).nom, "Un groupe frais reste frais")

	_fin("Les paliers de fatigue sont des données ordonnées")


## ==============================================================================
## 2. LA FATIGUE MORD (ET NE SE CUMULE PAS)
## ==============================================================================

func test_fatigue_et_malus() -> void:
	_debut("La fatigue gêne les jets sans affaiblir le personnage")

	var perso := _guerrier("Testard")
	var attaque_avant := perso.get_bonus_attaque_arme()
	var ca_avant := perso.get_stat_totale("classe_armure")
	var vigueur_avant := perso.get_stat_totale("vigueur")
	var crochetage_avant := perso.get_bonus_competence("crochetage")
	var initiative_avant := perso.get_stat_totale("initiative")
	var force_avant := perso.get_stat_totale("force")
	var constitution_avant := perso.get_stat_totale("constitution")
	_egal(perso.etats_actifs.size(), 0, "Un personnage frais n'a aucun état")

	perso.ajouter_fatigue(Fatigue.SEUIL_FATIGUE)
	_egal(perso.fatigue, Fatigue.SEUIL_FATIGUE, "La fatigue monte")
	_verifier(perso.etats_actifs.size() >= 1, "Un état de fatigue a été posé")
	_verifier(str(perso.etats_actifs[0].get("nom", "")) == Fatigue.SOURCE, "…et il vient bien de la fatigue")

	# ⭐⭐ « −2 À TOUS LES JETS » — ET JAMAIS AUX CARACTÉRISTIQUES. C'est LA distinction de l'auteur :
	# un modificateur d'ACTION gêne les gestes (attaques, sorts, compétences, défenses, DD), il
	# n'affaiblit pas le corps. Un état qui, lui, AFFAIBLIT (un poison, une malédiction) vise
	# ALL_STATS. C'est aussi ce qui permet au rythme d'usure de lire la Constitution sans s'emballer.
	_egal(perso.get_stat_totale("force"), force_avant, "Fatigué, la Force ne bouge pas : on est gêné, pas affaibli")
	_egal(perso.get_stat_totale("constitution"), constitution_avant,
		"…ni la Constitution, que le rythme de fatigue lit pourtant en total")
	# ⚠️⭐⭐ LE MALUS SE LIT DANS LE RÉGLAGE, il ne s'écrit pas ici : celui du premier palier est passé
	# de −2 à −1. Le test suit les constantes de l'auteur au lieu de les contredire.
	var malus := GameConstants.FATIGUE_EFFET_SEUIL_1
	_verifier(
		perso.get_bonus_attaque_arme() == attaque_avant - malus,
		"…mais on touche moins bien (%d -> %d)" % [attaque_avant, perso.get_bonus_attaque_arme()]
	)
	_egal(perso.get_stat_totale("classe_armure"), ca_avant - malus, "…et la CA baisse : c'est une défense")
	_egal(perso.get_stat_totale("vigueur"), vigueur_avant - malus, "…comme les jets de sauvegarde")
	_egal(perso.get_bonus_competence("crochetage"), crochetage_avant - malus, "…et les compétences")
	_egal(perso.get_stat_totale("initiative"), initiative_avant - malus, "…et l'initiative")

	# Un palier plus haut REMPLACE le précédent : jamais deux paliers à la fois
	perso.ajouter_fatigue(Fatigue.SEUIL_EPUISE - Fatigue.SEUIL_FATIGUE)
	_egal(perso.fatigue, Fatigue.SEUIL_EPUISE, "La fatigue continue de monter")
	var etats_fatigue := 0
	for etat in perso.etats_actifs:
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			etats_fatigue += 1
	_egal(
		etats_fatigue,
		Fatigue.get_palier(Fatigue.SEUIL_EPUISE).effets.size(),
		"Les états sont ceux du palier courant, et rien d'autre"
	)
	# ⚠️ Chaque palier a SON malus, lu dans le réglage : il REMPLACE le précédent, il ne s'y ajoute pas.
	_egal(
		perso.get_bonus_attaque_arme(),
		attaque_avant - GameConstants.FATIGUE_EFFET_SEUIL_2,
		"Le palier suivant a le sien (%d) : les jets baissent d'autant" % GameConstants.FATIGUE_EFFET_SEUIL_2
	)
	_egal(perso.get_stat_totale("force"), force_avant, "…et la Force n'a toujours pas bougé")
	# Le palier ROMPU : les jets restent à −5, mais la VULNÉRABILITÉ s'ajoute — une résistance de
	# −100, que le facteur des dégâts traduit en « double dégâts ».
	perso.ajouter_fatigue(Fatigue.SEUIL_ROMPU - perso.fatigue)
	_egal(
		Fatigue.get_nom(perso.fatigue),
		Fatigue.get_palier(Fatigue.FATIGUE_MAX).nom,
		"Au maximum, on est au dernier palier"
	)
	_egal(
		perso.get_bonus_attaque_arme(),
		attaque_avant - GameConstants.FATIGUE_EFFET_SEUIL_3,
		"Le dernier palier a le sien (%d), et il remplace le précédent" % GameConstants.FATIGUE_EFFET_SEUIL_3
	)
	_egal(
		perso.get_resistance_totale(GameConstants.TypeDegats.TRANCHANT),
		-100,
		"Rompu, une résistance de −100 double les dégâts subis"
	)
	# Le rafraîchissement est idempotent : le rappeler ne cumule rien
	Fatigue.rafraichir(perso)
	var apres := 0
	for etat in perso.etats_actifs:
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			apres += 1
	_egal(apres, Fatigue.get_palier(perso.fatigue).effets.size(), "Rafraîchir deux fois ne double pas les malus")

	# Les bornes
	perso.ajouter_fatigue(500)
	_egal(perso.fatigue, Fatigue.FATIGUE_MAX, "La fatigue plafonne")
	perso.ajouter_fatigue(-500)
	_egal(perso.fatigue, 0, "…et ne passe jamais sous zéro")
	_egal(Fatigue.get_nom(perso.fatigue), Fatigue.get_palier(0).nom, "Reposé, le palier est celui du repos")
	_egal(perso.etats_actifs.size(), 0, "Et les malus ont disparu avec lui")

	_fin("La fatigue gêne les jets sans affaiblir le personnage")


## ==============================================================================
## 3. LE REPOS EFFACE LA FATIGUE (PAR RATIO DE QUALITÉ)
## ==============================================================================

func test_repos_et_fatigue() -> void:
	_debut("Le repos efface une part de la fatigue, comme pour les PV")

	var perso := _guerrier("Testard")
	perso.fatigue = 100

	var dortoir := Repos.get_qualite("dortoir")
	_verifier(dortoir != null, "Le dortoir existe")
	if dortoir != null:
		var logs := perso.se_reposer_selon(dortoir)
		_egal(perso.fatigue, 50, "Une nuit au dortoir efface la moitié de la fatigue (100 -> 50)")
		# ⚠️ LE NOM DU PALIER EST UNE DONNÉE : à 50, le premier seuil (60 aujourd'hui) n'est pas encore
		# franchi. Le test vérifie donc le MÉCANISME — le palier suit la valeur — au lieu d'écrire
		# « Fatigué », qui rougissait à chaque réglage de l'auteur.
		_verifier(
			Fatigue.get_palier(perso.fatigue).seuil < Fatigue.SEUIL_FATIGUE,
			"…et 50 ne franchit pas le premier seuil (%d) : le palier est celui du repos" % Fatigue.SEUIL_FATIGUE
		)
		var en_parle := false
		for ligne in logs:
			if ligne.contains("fatigue"):
				en_parle = true
		_verifier(en_parle, "Le compte rendu du repos parle de la fatigue : %s" % str(logs))
		# Les malus sont bien ceux du NOUVEAU palier, pas de l'ancien
		var etats_fatigue := 0
		for etat in perso.etats_actifs:
			if str(etat.get("nom", "")) == Fatigue.SOURCE:
				etats_fatigue += 1
		_egal(etats_fatigue, Fatigue.get_palier(perso.fatigue).effets.size(), "Les malus correspondent au palier d'après le repos")

	var suite := Repos.get_qualite("suite")
	if suite != null:
		perso.se_reposer_selon(suite)
		_egal(perso.fatigue, 0, "La suite seigneuriale efface toute la fatigue")
		_egal(Fatigue.get_nom(perso.fatigue), Fatigue.get_palier(0).nom, "Le personnage est reposé")
	var restants := 0
	for etat in perso.etats_actifs:
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			restants += 1
	_egal(restants, 0, "Plus aucun malus de fatigue après un repos complet")

	# Le camp de fortune soulage, sans tout effacer
	var campeur := _guerrier("Campeur")
	campeur.fatigue = Fatigue.FATIGUE_MAX
	campeur.se_reposer_selon(QualiteRepos.camp())
	_verifier(campeur.fatigue > 0 and campeur.fatigue < Fatigue.FATIGUE_MAX, "Un camp de fortune soulage sans tout effacer (%d)" % campeur.fatigue)

	# Et la fatigue voyage avec la sauvegarde
	_isoler_sauvegardes()
	var sauve := _guerrier("Sauvé")
	sauve.fatigue = 40
	var equipe := GameState.creer_equipe("Les Fatigués")
	GameState.ajouter_membre(equipe, sauve)
	GameState.definir_equipe_active(equipe)
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "La partie se recharge")
	var retrouve := 0
	for membre in GameState.equipe_active.membres if GameState.equipe_active != null else []:
		if membre != null and membre.nom == "Sauvé":
			retrouve += 1
			_egal(membre.fatigue, 40, "La fatigue est sauvegardée")
			var malus := 0
			for etat in membre.etats_actifs:
				if str(etat.get("nom", "")) == Fatigue.SOURCE:
					malus += 1
			_egal(malus, Fatigue.get_palier(40).effets.size(), "…et les malus sont reposés au chargement")
	_egal(retrouve, 1, "Le personnage est bien revenu")
	_rendre_les_sauvegardes()

	_fin("Le repos efface une part de la fatigue, comme pour les PV")


## ==============================================================================
## 4. MARCHER USE (ET SEULEMENT CEUX QUI MARCHENT)
## ==============================================================================

func test_marche_et_fatigue() -> void:
	_debut("Marcher fatigue l'équipe active, et personne d'autre")
	_isoler_sauvegardes()

	var marcheur := _guerrier("Marcheur")
	var equipe := GameState.creer_equipe("Les Marcheurs")
	GameState.ajouter_membre(equipe, marcheur)

	var repose := _guerrier("Reposé")
	var autre_equipe := GameState.creer_equipe("Les Reposés")
	GameState.ajouter_membre(autre_equipe, repose)

	GameState.definir_equipe_active(equipe)

	# ⭐⭐⭐ LES VALEURS SE LISENT, ELLES NE SE RECOPIENT PAS. L'auteur règle ses constantes entre deux
	# essais — le rythme du donjon est ainsi passé de 5 à 3 par heure — et un test qui écrit « 5 » en dur
	# échoue alors pour une raison qui n'a rien à voir avec le code. On DÉDUIT donc les heures à marcher
	# du seuil et du rythme du moment : le test suit les réglages au lieu de les contredire.
	var rythme := Fatigue.PAR_HEURE_DONJON
	_verifier(rythme > 0.0, "Le rythme du donjon est positif (%.3f/h)" % rythme)
	if rythme <= 0.0:
		_fin("Marcher fatigue l'équipe active, et personne d'autre")
		return

	# Une heure sous terre : une heure vaut le rythme, quel qu'il soit.
	_egal(GameState.avancer_de_minutes(60.0, rythme), 0, "Une heure sous terre ne franchit pas l'aube")
	_verifier(
		absf(marcheur.fatigue - rythme) < 0.01,
		"Le marcheur encaisse le rythme du donjon (%.3f/h) : obtenu %.3f" % [rythme, marcheur.fatigue]
	)
	_egal(repose.fatigue, 0, "L'équipe restée en ville ne se fatigue pas")

	# Jusqu'au premier palier : les heures se déduisent du SEUIL, jamais d'un « dix heures » écrit ici.
	var seuil := float(Fatigue.SEUIL_FATIGUE)
	var heures_pour_le_palier := seuil / rythme
	GameState.avancer_le_temps(maxf(0.0, heures_pour_le_palier * 1.02 - 1.0), rythme)
	_verifier(
		marcheur.fatigue >= seuil,
		"%.2f h à %.3f/h amènent au premier palier (fatigue %.2f, seuil %d)" % [
			heures_pour_le_palier * 1.02, rythme, marcheur.fatigue, Fatigue.SEUIL_FATIGUE
		]
	)
	_egal(
		GameState.get_nom_fatigue_equipe(),
		Fatigue.get_nom(Fatigue.SEUIL_FATIGUE),
		"…et le groupe est au premier palier"
	)
	_egal(
		GameState.get_palier_fatigue_equipe().nom,
		Fatigue.get_nom(Fatigue.SEUIL_FATIGUE),
		"Le palier du groupe est accessible"
	)

	# La grande traversée de la carte : ce que la route coûte EN PLUS de ce qu'on a déjà marché.
	var avant_la_route := marcheur.fatigue
	var heures := Voyage.duree_heures(
		GameState.region,
		DefinitionsSites.get_site("cendregarde").case_carte,
		DefinitionsSites.get_site("cryptes_cendregarde").case_carte
	)
	GameState.avancer_le_temps(heures, Fatigue.PAR_HEURE_ROUTE)
	# ⭐ La fatigue ne s'arrondit pas : le rythme de la route s'ajoute au point près (voir
	# test_un_pas_ne_perd_rien), donc l'attendu se calcule SANS roundi — et depuis la fatigue D'AVANT.
	_verifier(absf(marcheur.fatigue - (avant_la_route + heures * Fatigue.PAR_HEURE_ROUTE)) < 0.001,
		"La route coûte son propre rythme (%.3f/h) : %.2f attendu, obtenu %.2f" % [
			Fatigue.PAR_HEURE_ROUTE, avant_la_route + heures * Fatigue.PAR_HEURE_ROUTE, marcheur.fatigue])
	_verifier(GameState.get_nom_fatigue_equipe() != "Frais", "Après une telle marche, le groupe est marqué")

	# Un temps qui passe sans marcher ne fatigue pas (une nuit à l'auberge)
	var avant := marcheur.fatigue
	GameState.avancer_le_temps(3.0)
	_egal(marcheur.fatigue, avant, "Le temps qui passe sans marcher ne fatigue pas")

	# Douze heures de marche à partir de 8 h : on finit le soir, le même jour
	GameState.temps = TempsJeu.new(1, 8.0)
	GameState.avancer_le_temps(12.0, Fatigue.PAR_HEURE_ROUTE)
	_egal(GameState.temps.jour, 1, "Douze heures depuis 8 h ne changent pas de jour")
	_egal(GameState.temps.heure, 20.0, "…et on est au soir (8 h + 12 h)")

	# La ligne du donjon dit aussi où en est l'équipe
	GameState.temps = TempsJeu.new(1, 15.0)
	var donjon := (load(GameConstants.DUNGEON_SCENE) as PackedScene).instantiate()
	add_child(donjon)
	var label: Label = donjon.find_child("LabelTemps", true, false)
	var palier_attendu := GameState.get_nom_fatigue_equipe()
	_verifier(
		label != null and label.text.contains(palier_attendu),
		"Le donjon annonce l'état de l'équipe : %s" % (label.text if label != null else "-")
	)
	remove_child(donjon)
	donjon.free()

	_rendre_les_sauvegardes()
	_fin("Marcher fatigue l'équipe active, et personne d'autre")


## ==============================================================================
## 6. LA FATIGUE NE S'ARRONDIT PAS
## ==============================================================================

## ⭐⭐ LA RÈGLE DE L'AUTEUR : ni le CALCUL ni la VALEUR portée par un personnage ne s'arrondissent —
## seule l'ÉCRITURE pour le joueur le fait (Fatigue.get_texte). C'est ce qui donne son sens au
## rythme : un pas de donjon vaut 0,17 point, et c'est leur somme qui fait une heure. Avant cette
## règle, chaque pas était arrondi à zéro et l'on pouvait arpenter un donjon entier sans jamais se
## fatiguer : ce test garde la règle.
func test_un_pas_ne_perd_rien() -> void:
	_debut("Une heure de marche laisse une trace exacte, pas à pas")

	_isoler_sauvegardes()
	var marcheur := _guerrier("Pas à pas")
	var equipe := GameState.creer_equipe("Les Pas")
	GameState.ajouter_membre(equipe, marcheur)
	GameState.definir_equipe_active(equipe)

	# ⚠️ LA DURÉE D'UN PAS SE LIT DANS LE RÉGLAGE (elle est passée de 2 à 1 minute) : ce que ce test
	# vérifie, c'est qu'elle est POSITIVE et que c'est bien elle qui compte — jamais sa valeur.
	var minutes_par_pas := GameConstants.MINUTES_PAR_PAS
	_verifier(minutes_par_pas > 0.0, "Un pas dure un temps positif (%.1f minute)" % minutes_par_pas)

	GameState.avancer_de_minutes(minutes_par_pas, Fatigue.PAR_HEURE_DONJON)
	var un_pas := minutes_par_pas / 60.0 * Fatigue.PAR_HEURE_DONJON
	_verifier(absf(marcheur.fatigue - un_pas) < 0.001,
		"Un seul pas laisse sa trace (%.4f, attendu %.4f) au lieu de tomber à zéro" % [marcheur.fatigue, un_pas])

	# « Une heure de marche » se DÉDUIT du réglage : c'est le nombre de pas qu'il faut pour la faire
	# (soixante avec une minute par pas, trente avec deux). Le test suit donc le réglage de l'auteur au
	# lieu de l'écrire — et il vérifie toujours la même chose : la somme des pas ne perd RIEN.
	var pas_dans_une_heure := int(round(60.0 / minutes_par_pas))
	for index in range(pas_dans_une_heure - 1):
		GameState.avancer_de_minutes(minutes_par_pas, Fatigue.PAR_HEURE_DONJON)
	_verifier(
		absf(marcheur.fatigue - Fatigue.PAR_HEURE_DONJON) < 0.001,
		"%d pas valent une heure, soit %s points de fatigue (obtenu %.4f)" % [
			pas_dans_une_heure, Fatigue.PAR_HEURE_DONJON, marcheur.fatigue
		]
	)

	# Le palier se juge sur la valeur EXACTE, l'affichage sur l'arrondi.
	marcheur.fatigue = 0.0
	marcheur.ajouter_fatigue(Fatigue.SEUIL_FATIGUE - 0.5)
	# ⚠️ LE CHIFFRE AFFICHÉ SE DÉDUIT DU RÉGLAGE : « 59/100 » aujourd'hui, « 49/100 » hier — un test qui
	# écrit le nombre en clair rougit à chaque réglage de l'auteur, pour rien.
	var juste_en_dessous := floori(Fatigue.SEUIL_FATIGUE - 0.5)
	_egal(
		Fatigue.get_nom(marcheur.fatigue),
		Fatigue.get_palier(Fatigue.SEUIL_FATIGUE - 1).nom,
		"Juste sous le seuil, le palier n'est pas franchi"
	)
	_egal(Fatigue.get_texte(marcheur.fatigue), "%d/%d — %s" % [
		juste_en_dessous, Fatigue.FATIGUE_MAX, Fatigue.get_nom(marcheur.fatigue)
	], "…et la fiche montre la valeur TRONQUÉE, qui ne contredit jamais le palier")
	_egal(
		Fatigue.get_texte_valeur(marcheur.fatigue),
		"%d/%d" % [juste_en_dessous, Fatigue.FATIGUE_MAX],
		"Le nombre seul — celui d'une colonne de tableau — est tronqué de la même façon"
	)
	marcheur.ajouter_fatigue(0.5)
	_egal(
		Fatigue.get_nom(marcheur.fatigue),
		Fatigue.get_nom(Fatigue.SEUIL_FATIGUE),
		"Au seuil pile, le palier bascule"
	)

	# ⭐ Et la nuit rend une part FINE elle aussi : la moitié du dortoir sur un compte impair ne perd rien.
	marcheur.fatigue = 25.0
	var dortoir := Repos.get_qualite("dortoir")
	if dortoir != null:
		marcheur.se_reposer_selon(dortoir)
		_verifier(absf(marcheur.fatigue - 12.5) < 0.001,
			"Le dortoir efface la moitié exacte (25 -> 12,5 ; obtenu %.4f)" % marcheur.fatigue)

	_rendre_les_sauvegardes()
	_fin("Une heure de marche laisse une trace exacte, pas à pas")


## ==============================================================================
## 7. LA CONSTITUTION RÈGLE LE RYTHME (d20)
## ==============================================================================

## ⭐⭐ « 15 / Constitution », sur la VALEUR de la caractéristique et non son modificateur : 15 = le
## rythme nominal, 10 = une fois et demie plus vite, 20 = 0,75 fois. Et c'est la valeur PORTÉE PAR LA
## FICHE qui se lit, jamais son total : la fatigue abaisse les caractéristiques, donc lire le total
## ferait s'emballer le rythme — le personnage s'userait de plus en plus vite à mesure qu'il s'use.
## C'est le même piège que le seuil de charge, qui ne doit jamais toucher la Force (voir Charge).
func test_la_constitution_regle_le_rythme() -> void:
	_debut("La Constitution règle le rythme de fatigue (15 / Constitution)")

	_isoler_sauvegardes()
	_egal(GameConstants.FATIGUE_CONSTITUTION_REFERENCE, 15, "La référence de Constitution est dans GameConstants")

	var robuste := _guerrier("Robuste")
	robuste.constitution = GameConstants.FATIGUE_CONSTITUTION_REFERENCE
	var frele := _guerrier("Frêle")
	frele.constitution = 10
	var colosse := _guerrier("Colosse")
	colosse.constitution = 20

	_verifier(absf(Fatigue.get_ratio_constitution(robuste) - 1.0) < 0.001,
		"Constitution 15 : le rythme nominal (%s)" % Fatigue.get_ratio_constitution(robuste))
	_verifier(absf(Fatigue.get_ratio_constitution(frele) - 1.5) < 0.001,
		"Constitution 10 : une fois et demie plus vite (%s)" % Fatigue.get_ratio_constitution(frele))
	_verifier(absf(Fatigue.get_ratio_constitution(colosse) - 0.75) < 0.001,
		"Constitution 20 : 0,75 fois, soit un quart plus lentement (%s)" % Fatigue.get_ratio_constitution(colosse))

	# ⭐⭐ LE RYTHME SE LIT SUR LA CONSTITUTION **TOTALE** (décision de l'auteur) : un renfort de
	# Constitution RALENTIT donc vraiment l'usure. C'est sans danger, et c'est même la raison pour
	# laquelle la fatigue ne touche jamais une caractéristique : son malus vise « tous les jets », il
	# gêne les gestes sans affaiblir le corps. Un palier qui baisserait la Constitution ferait au
	# contraire s'emballer le rythme — plus le personnage s'use, plus il s'userait vite.
	var renfort := EffetCapacite.new()
	renfort.type = GameConstants.Effect.BOOST
	renfort.cible_stat = GameConstants.EffectTarget.CON
	renfort.formule = "5"
	# ⭐⭐⭐ UN RENFORT DIT SA DURÉE (doctrine des durées, 21 déc. 2026) : un effet INSTANT ne tient rien du
	# tout, ni en combat ni au camp — c'est la règle de l'auteur, « un effet de boost en instant ne feraient
	# rien et c'est logique ». Ce renfort-ci est une bénédiction qui tient la sortie : PERMANENT.
	renfort.duree_type = GameConstants.EffectDuration.PERMANENT
	frele.appliquer_effet_hors_combat(renfort, "Essai")
	_egal(frele.constitution, 10, "Le champ de la fiche, lui, ne bouge pas")
	_egal(frele.get_stat_totale("constitution"), 15, "…mais son TOTAL monte à 15 (10 + 5)")
	_verifier(absf(Fatigue.get_ratio_constitution(frele) - 1.0) < 0.001,
		"Constitution totale 15 : le rythme redevient nominal (%s)" % Fatigue.get_ratio_constitution(frele))

	# ⚠️ ET LE PALIER DE FATIGUE, LUI, NE LA TOUCHE PAS : on peut donc le poser sans emballement.
	frele.ajouter_fatigue(Fatigue.SEUIL_FATIGUE)
	_egal(frele.get_stat_totale("constitution"), 15, "Fatigué, la Constitution totale ne bouge pas")
	_verifier(absf(Fatigue.get_ratio_constitution(frele) - 1.0) < 0.001,
		"…et le rythme reste le sien : aucun emballement possible")
	frele.retirer_etats_de_source("Essai")

	# Et à la marche, les trois ne repartent pas avec le même compteur.
	var equipe := GameState.creer_equipe("Les Constitutions")
	for perso in [robuste, frele, colosse]:
		GameState.ajouter_membre(equipe, perso)
	GameState.definir_equipe_active(equipe)
	for perso in [robuste, frele, colosse]:
		perso.fatigue = 0.0
		Fatigue.rafraichir(perso)
	GameState.avancer_le_temps(1.0, Fatigue.PAR_HEURE_ROUTE)

	_verifier(absf(robuste.fatigue - Fatigue.PAR_HEURE_ROUTE) < 0.001,
		"Une heure de route, Constitution 15 : %s" % robuste.fatigue)
	_verifier(absf(frele.fatigue - Fatigue.PAR_HEURE_ROUTE * 1.5) < 0.001,
		"…et une fois et demie pour le Constitution 10 : %s" % frele.fatigue)
	_verifier(absf(colosse.fatigue - Fatigue.PAR_HEURE_ROUTE * 0.75) < 0.001,
		"…et 0,75 fois pour le Constitution 20 : %s" % colosse.fatigue)

	_rendre_les_sauvegardes()
	_fin("La Constitution règle le rythme de fatigue (15 / Constitution)")


## ==============================================================================
## 8. LE d100 IGNORE LA FATIGUE
## ==============================================================================

## ⭐⭐ DÉCISION DE L'AUTEUR : le d100 est un jeu d'un autre genre, sans usure — « on l'ignore
## complètement ». Rien ne s'accumule, aucun palier ne s'applique, et RIEN ne s'affiche : ni la fiche
## du héros, ni la colonne des tableaux du hub, ni la ligne du donjon.
func test_le_d100_ignore_la_fatigue() -> void:
	_debut("En d100, la fatigue n'existe pas")

	_isoler_sauvegardes()
	var avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_verifier(not Fatigue.est_geree(), "Le système d100 ne gère pas la fatigue")

	# 1. RIEN NE S'ACCUMULE, même en marchant des heures.
	var marcheur := _guerrier("Marcheur d100")
	var equipe := GameState.creer_equipe("Les Insouciants")
	GameState.ajouter_membre(equipe, marcheur)
	GameState.definir_equipe_active(equipe)
	GameState.avancer_le_temps(10.0, Fatigue.PAR_HEURE_DONJON)
	_egal(marcheur.fatigue, 0.0, "Dix heures sous terre ne laissent aucune trace")
	_egal(marcheur.ajouter_fatigue(50.0), 0.0, "Et une fatigue demandée de force ne prend pas non plus")

	# 2. AUCUN PALIER NE S'APPLIQUE, même sur une valeur héritée d'une partie en d20.
	marcheur.fatigue = 120.0
	Fatigue.rafraichir(marcheur)
	_egal(marcheur.fatigue, 120.0, "La valeur héritée reste telle quelle (on ne touche pas aux données)")
	_egal(marcheur.etats_actifs.size(), 0, "…mais aucun malus de fatigue n'est posé")
	_egal(GameState.get_nom_fatigue_equipe(), "", "…et le groupe n'annonce aucun palier")

	# 3. RIEN NE S'AFFICHE : ni colonne dans les tableaux du hub, ni ligne sur la fiche du héros.
	var titres := PackedStringArray()
	for colonne in TableauPersonnages.colonnes():
		titres.append(str(colonne[0]))
	_verifier(not titres.has("Fatigue"), "Le tableau du d100 n'a pas de colonne Fatigue : %s" % titres)
	_verifier(not TableauPersonnages.resume(marcheur).to_lower().contains("fatigue"),
		"…et son info-bulle n'en parle pas : %s" % TableauPersonnages.resume(marcheur))

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(marcheur)
	var label: RichTextLabel = fiche.find_child("LabelStats", true, false)
	_verifier(label != null and not label.text.contains("Fatigue"),
		"La fiche du héros n'affiche aucune ligne de fatigue : %s" % (label.text if label != null else "-"))
	remove_child(fiche)
	fiche.free()

	# 4. ET LE d20, LUI, LA GARDE ENTIÈRE : on repose le système pour finir.
	GameState.systeme_de_regles = avant
	_verifier(Fatigue.est_geree(), "En d20, la fatigue est de nouveau gérée")
	_egal(GameState.get_nom_fatigue_equipe(), "Rompu", "…et le palier du groupe se lit de nouveau")

	_rendre_les_sauvegardes()
	_fin("En d100, la fatigue n'existe pas")


## ==============================================================================
## 6. UN PALIER NE SE DISSIPE PAS
## ==============================================================================

## ⭐⭐ DÉFAUT MESURÉ, signalé par l'auteur (« la fatigue semble toujours affecter les stats ») : l'état
## de fatigue était posé pour UN SEUL TOUR. La cause : un effet qui ne déclare aucune durée
## (`duree_tours = 0`, le défaut du champ) tombait sur `maxi(duree, 1)` dans
## FicheEntite.appliquer_effet_hors_combat. Le malus s'évaporait donc dès le premier tour de combat — et
## la fiche annonçait « États : Fatigue (1 tours) ».
##
## ⚠️ ET LA MESURE QUI COMPTE, celle qui répond à l'auteur : la fatigue ne touche QUE les jets. Elle
## n'affaiblit aucune caractéristique — c'est ce que vérifie le point 3 ci-dessous, Force comprise.
func test_un_palier_ne_se_dissipe_pas() -> void:
	_debut("Un palier de fatigue est une condition : il ne se dissipe pas")

	var perso := _guerrier("Endurant")

	# 1. LA DONNÉE : chaque malus d'un palier se déclare PERMANENT (c'est elle qui décide de tout).
	for palier in Fatigue.get_paliers():
		for effet in palier.effets:
			_egal(
				effet.duree_type,
				GameConstants.EffectDuration.PERMANENT,
				"%s : le malus est permanent" % palier.nom
			)

	# 2. L'ÉTAT POSÉ porte la sentinelle PERMANENT — celle que traiter_debut_tour ne décompte jamais.
	# ⚠️ LES TOTAUX SE COMPARENT AU RÉGLAGE, jamais au nombre absolu : une fiche d20 reçoit en plus le
	# terme d'édition du système (+2 à l'attaque), donc « bonus_attaque − 2 » ne veut rien dire ici.
	perso.fatigue = 0.0
	Fatigue.rafraichir(perso)
	var attaque_repos := perso.get_stat_totale("attaque")
	var ca_repos := perso.get_stat_totale("classe_armure")
	var initiative_repos := perso.get_stat_totale("initiative")

	perso.fatigue = 60.0
	Fatigue.rafraichir(perso)
	var duree := 0
	for etat in perso.etats_actifs:
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			duree = int(etat.get("tours_restants", 0))
	_egal(duree, FicheEntite.PERMANENT, "L'état de fatigue ne se décompte pas (%d)" % duree)
	# ⚠️ Le malus du palier en cours se LIT dans le réglage : celui du premier palier est passé de −2 à −1.
	var malus := GameConstants.FATIGUE_EFFET_SEUIL_1
	_egal(
		perso.get_stat_totale("attaque"),
		attaque_repos - malus,
		"Le malus est celui du palier en cours (%d), lu dans le réglage" % malus
	)

	# 3. IL SURVIT À UN TOUR DE COMBAT — c'est là que le malus disparaissait. Et l'on vérifie du même
	# coup la règle de fond : les JETS baissent, les CARACTÉRISTIQUES ne bougent pas.
	perso.traiter_debut_tour()
	_egal(perso.get_stat_totale("attaque"), attaque_repos - malus, "Après un tour, le malus est toujours là")
	_egal(perso.get_stat_totale("classe_armure"), ca_repos - malus, "…défense comprise")
	_egal(perso.get_stat_totale("initiative"), initiative_repos - malus, "…et l'initiative aussi")
	_egal(
		perso.get_stat_totale("force"),
		perso.force,
		"⚠️ La Force n'est PAS touchée : la fatigue gêne les gestes, elle n'affaiblit pas le corps"
	)
	_egal(perso.get_stat_totale("dexterite"), perso.dexterite, "…ni la Dextérité")

	# 4. LA FICHE ne l'annonce plus comme un sort qui expire.
	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	var label: RichTextLabel = fiche.find_child("LabelStats", true, false)
	_verifier(label != null, "La fiche du héros est là")
	if label != null:
		_verifier(label.text.contains("Fatigue"), "La fiche annonce l'état de fatigue")
		_verifier(
			not label.text.contains("1 tours"),
			"…sans lui donner une durée de sort : %s" % label.text.split("\n")[0]
		)
	remove_child(fiche)
	fiche.free()

	# 5. ET LE PALIER SE REMPLACE QUAND LA FATIGUE CHANGE : un seul état, jamais deux.
	perso.fatigue = 20.0
	Fatigue.rafraichir(perso)
	_egal(perso.etats_actifs.size(), 0, "Redescendu sous le seuil, le malus n'est plus posé")
	perso.fatigue = 90.0
	Fatigue.rafraichir(perso)
	_egal(perso.etats_actifs.size(), 1, "Un palier plus haut le repose, une seule fois (Épuisé : un malus)")
	_egal(
		perso.get_stat_totale("attaque"),
		attaque_repos - GameConstants.FATIGUE_EFFET_SEUIL_2,
		"…et le malus est celui du NOUVEAU palier (%d), jamais l'ancien" % GameConstants.FATIGUE_EFFET_SEUIL_2
	)

	_fin("Un palier de fatigue est une condition : il ne se dissipe pas")


## ==============================================================================
## 9. UN EFFET PEUT FAIRE MONTER OU BAISSER LA FATIGUE
## ==============================================================================

## Le ciblage `EffectTarget.FATIGUE` : la fatigue est un COMPTEUR, pas une réserve. Un effet DAMAGE
## l'AUGMENTE de sa formule, un HEAL la fait redescendre — en combat par `ApplicationEffets`, hors
## combat par `FicheEntite.appliquer_effet_hors_combat` — et les bornes de `Fatigue` s'appliquent
## toujours (0..FATIGUE_MAX). En d100, le système ignore la fatigue : rien ne bouge.
func _effet_fatigue(type: GameConstants.Effect, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = GameConstants.EffectTarget.FATIGUE
	effet.formule = formule
	return effet


func test_un_effet_fait_monter_et_baisser_la_fatigue() -> void:
	_debut("Un effet peut faire monter ou baisser la fatigue")

	var perso := _guerrier("Usé")
	var cibles: Array[FicheEntite] = [perso]
	var regles := GameState.get_regles()

	# 1. EN COMBAT : un DAMAGE qui vise la fatigue l'augmente du montant de sa formule.
	var monter := _effet_fatigue(GameConstants.Effect.DAMAGE, "12")
	var effets_monter: Array[EffetCapacite] = [monter]
	var phrases := ApplicationEffets.appliquer(
		effets_monter, cibles, regles, false, 0, "", "Essai", GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE, 0, null, 0, [], null
	)
	_egal(perso.fatigue, 12.0, "Un DAMAGE sur la fatigue l'augmente de sa formule")
	_verifier(not phrases.is_empty(), "Le journal annonce le gain de fatigue")

	# 2. Un HEAL la fait redescendre, et ne descend jamais sous zéro.
	var baisser := _effet_fatigue(GameConstants.Effect.HEAL, "5")
	var effets_baisser: Array[EffetCapacite] = [baisser]
	ApplicationEffets.appliquer(
		effets_baisser, cibles, regles, false, 0, "", "Essai", GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE, 0, null, 0, [], null
	)
	_egal(perso.fatigue, 7.0, "Un HEAL sur la fatigue la fait redescendre")
	var gros_soin := _effet_fatigue(GameConstants.Effect.HEAL, "500")
	var effets_gros_soin: Array[EffetCapacite] = [gros_soin]
	ApplicationEffets.appliquer(
		effets_gros_soin, cibles, regles, false, 0, "", "Essai", GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE, 0, null, 0, [], null
	)
	_egal(perso.fatigue, 0.0, "Un soin trop grand s'arrête à zéro, jamais en négatif")

	# 3. La borne haute est celle du réglage, et le palier correspondant se pose.
	var enorme := _effet_fatigue(GameConstants.Effect.DAMAGE, str(Fatigue.FATIGUE_MAX + 50))
	var effets_enorme: Array[EffetCapacite] = [enorme]
	ApplicationEffets.appliquer(
		effets_enorme, cibles, regles, false, 0, "", "Essai", GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE, 0, null, 0, [], null
	)
	_egal(perso.fatigue, float(Fatigue.FATIGUE_MAX), "La fatigue plafonne au maximum du réglage")
	_verifier(perso.etats_actifs.size() > 0, "Le palier de fatigue correspondant a été posé")

	# 4. HORS COMBAT : la même règle par la porte du camp.
	perso.fatigue = 0.0
	Fatigue.rafraichir(perso)
	var hors_combat := _effet_fatigue(GameConstants.Effect.DAMAGE, "7")
	var phrase := perso.appliquer_effet_hors_combat(hors_combat, "Essai")
	_egal(perso.fatigue, 7.0, "Hors combat, un DAMAGE sur la fatigue l'augmente")
	_verifier(not phrase.is_empty(), "…et le camp dit ce qui s'est passé")
	var repos := _effet_fatigue(GameConstants.Effect.HEAL, "4")
	perso.appliquer_effet_hors_combat(repos, "Essai")
	_egal(perso.fatigue, 3.0, "Hors combat, un HEAL la fait redescendre")

	# 5. En d100, le système ignore la fatigue : rien ne bouge, rien ne se dit.
	var avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var d100 := _effet_fatigue(GameConstants.Effect.DAMAGE, "20")
	var effets_d100: Array[EffetCapacite] = [d100]
	ApplicationEffets.appliquer(
		effets_d100, cibles, regles, false, 0, "", "Essai", GameConstants.TypeSauvegarde.AUCUNE,
		GameConstants.Abilities.NONE, 0, null, 0, [], null
	)
	_egal(perso.fatigue, 3.0, "En d100, un effet de fatigue ne touche à rien")
	GameState.systeme_de_regles = avant

	_fin("Un effet peut faire monter ou baisser la fatigue")

