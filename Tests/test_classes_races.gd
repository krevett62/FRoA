extends Node

## Définitions de classe / de race et montée de niveau.
##
## ⭐ LA CLASSE DÉCIDE DE CE QU'ELLE FAIT (sa magie, sa mémorisation, ses réserves, son plafond), la
## RACE décide de ce qu'elle accepte — et AUCUN réglage de style ne s'interpose. La seule règle de
## partie est la montée de niveau (ConfigurationPartie.mode_montee). C'est ce que vérifie ce fichier,
## avec l'intégrité des tables.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⭐ La seule règle de PARTIE que ces tests touchent : le mode de montée. On repart toujours de
	# REPOS (celui du d20), et chaque test qui le change le dit.
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	# On ne laisse jamais un mode de test en place : les autres fichiers en dépendent.
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.REPOS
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


func _creer_perso(classe: GameConstants.Classes, race: GameConstants.Races) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Testeur"
	perso.classe = classe
	perso.race = race
	return perso


func _croissante(table: Array) -> bool:
	for i in range(1, table.size()):
		if int(table[i]) < int(table[i - 1]):
			return false
	return true


## ==============================================================================
## 1. INTÉGRITÉ : CHAQUE CLASSE ET CHAQUE RACE EXISTE
## ==============================================================================

func test_definitions_completes() -> void:
	_debut("Chaque classe et chaque race a une définition")

	# ⚠️ LE DOSSIER DU JEU NE LIT QU'UN SYSTÈME : pendant une partie en d20, les races du d100 n'ont
	# pas de définition ACTIVE — c'est normal. Ce que ce test exige, c'est qu'elles EXISTENT quelque
	# part dans Resources/Races (idem pour les classes) : un identifiant NOMMÉ sans aucun fichier est
	# un trou à combler. On relit donc l'arbre entier, tous systèmes confondus.
	var classes_ecrites := DefinitionsPersonnage.charger_classes_du_dossier(
		DefinitionsPersonnage.DOSSIER_CLASSES
	)
	var races_ecrites := DefinitionsPersonnage.charger_races_du_dossier(
		DefinitionsPersonnage.DOSSIER_RACES
	)

	var reservees := 0
	for id_classe in GameConstants.Classes.values():
		# `Classes.ALL` est le passe-partout des restrictions, pas une classe de contenu : il n'a pas de fiche.
		if id_classe == GameConstants.Classes.ALL:
			continue
		var def_classe := DefinitionsPersonnage.get_classe(id_classe)
		var nom_classe := GameConstants.get_nom_classe(id_classe)
		# Une PLACE GARDÉE : l'identifiant est dans l'énuméré, mais il n'a ni nom lisible ni
		# définition — l'auteur s'en réserve à la fin de l'énuméré pour la suite. On la COMPTE
		# au lieu d'en faire un échec ; une classe NOMMÉE sans définition reste une erreur.
		if DefinitionsPersonnage.classe_est_reservee(id_classe):
			reservees += 1
			continue
		_verifier(
			def_classe != null or classes_ecrites.has(id_classe),
			"Classe sans définition nulle part : %s" % nom_classe
		)
		if def_classe != null:
			_egal(def_classe.id, id_classe, "La définition connaît son identifiant (%s)" % nom_classe)
			_verifier(not def_classe.de_vie.is_empty(), "Dé de vie manquant pour %s" % nom_classe)
			_verifier(def_classe.nom != "Inconnu", "Nom manquant pour %s" % nom_classe)

	for id_race in GameConstants.Races.values():
		var def_race := DefinitionsPersonnage.get_race(id_race)
		if DefinitionsPersonnage.race_est_reservee(id_race):
			reservees += 1
			continue
		# ⚠️ LES PASSE-PARTOUT NE SONT PAS DU CONTENU ET N'ONT PAS À AVOIR DE FICHE :
		# `Races.ALL` dit « n'importe laquelle » dans une restriction (il est nommé, donc
		# `race_est_reservee` ne le compte pas), et `Races.MONSTRE` est la race du bestiaire —
		# le code la construit, une fiche n'est qu'un moyen de lui donner des traits. L'auteur
		# a justement retiré « Toutes les races » de son dossier : c'est le CODE qui les tient.
		if id_race in [GameConstants.Races.ALL, GameConstants.Races.MONSTRE]:
			continue
		_verifier(
			def_race != null or races_ecrites.has(id_race),
			"Race sans définition nulle part : %s" % GameConstants.get_nom_race(id_race)
		)
		if def_race != null:
			_egal(def_race.id, id_race, "La définition connaît son identifiant de race")

	if reservees > 0:
		print("  %d identifiant(s) réservé(s) (ni nom ni définition, c'est voulu)" % reservees)

	_verifier(GameConstants.get_nom_classe(GameConstants.Classes.CLERC) == "Clerc", "Toutes les classes ont un nom lisible")

	_fin("Chaque classe et chaque race a une définition")


## Vrai si la progression rendue par `lecteur` ne redescend JAMAIS, du niveau 1 au plafond du jeu.
## ⚠️⭐⭐ C'EST LA PROGRESSION QU'ON JUGE, JAMAIS LA FAÇON DONT ELLE EST ÉCRITE (8 déc. 2026) : une
## progression peut être une TABLE ou une FORMULE citant `niveau` (voir DefinitionClasse._valeur et
## Formules.valeur_de_progression). On lit donc ce que le MOTEUR lit — `get_attaque`, `get_mana`… —
## au lieu de parcourir un tableau : le test devient juste pour les deux écritures, et il ne casse
## plus la première classe que l'auteur écrira en formule.
func _croissante_suivant(lecteur: Callable) -> bool:
	var avant: int = lecteur.call(1)
	for niveau in range(2, DefinitionClasse.NIVEAUX_MAX + 1):
		var valeur: int = lecteur.call(niveau)
		if valeur < avant:
			return false
		avant = valeur
	return true


func test_progressions_coherentes() -> void:
	_debut("Tables cohérentes (progressions croissantes)")

	for id_classe in GameConstants.Classes.values():
		var def_classe := DefinitionsPersonnage.get_classe(id_classe)
		if def_classe == null:
			continue

		_verifier(
			_croissante_suivant(func(n: int) -> int: return def_classe.get_attaque(n)),
			"%s : attaque qui redescend" % def_classe.nom
		)
		_verifier(
			_croissante_suivant(func(n: int) -> int: return def_classe.get_mana(n)),
			"%s : mana qui redescend" % def_classe.nom
		)
		_verifier(
			_croissante_suivant(func(n: int) -> int: return def_classe.get_sp(n)),
			"%s : SP qui redescendent" % def_classe.nom
		)
		_verifier(_croissante(def_classe.get_table_xp()), "%s : paliers d'XP qui redescendent" % def_classe.nom)
		for nom_stat in def_classe.sauvegardes:
			_verifier(
				_croissante_suivant(func(n: int) -> int: return def_classe.get_sauvegarde(nom_stat, n)),
				"%s : sauvegarde %s qui redescend" % [def_classe.nom, nom_stat]
			)

		# Les emplacements de sorts ne doivent jamais diminuer en montant de niveau
		for niveau in range(1, DefinitionClasse.NIVEAUX_MAX):
			var avant := def_classe.get_emplacements(niveau)
			var apres := def_classe.get_emplacements(niveau + 1)
			for i in range(DefinitionClasse.NIVEAUX_SORTS):
				_verifier(apres[i] >= avant[i], "%s : emplacements de niveau %d qui diminuent" % [def_classe.nom, i + 1])

	_fin("Tables cohérentes (progressions croissantes)")


## ==============================================================================
## 2. LA CLASSE DÉCIDE DE SA MAGIE (aucun réglage de partie ne la réécrit)
## ==============================================================================

func test_la_classe_choisit_sa_magie() -> void:
	_debut("Ce que la classe déclare est ce que la fiche applique, et rien ne le réécrit")

	var def_mage := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	_verifier(def_mage != null, "Le mage a une définition")
	if def_mage == null:
		_fin("Ce que la classe déclare est ce que la fiche applique, et rien ne le réécrit")
		return

	# ⚠️ L'INVARIANT QUI A ÉTÉ BRISÉ, et la raison de tout ce chantier : une classe qui porte des
	# emplacements de sorts ne peut PAS s'annoncer en magie à MANA. C'était le cas du mage — le kit
	# LIBRE lui forçait « mana » et VIDAIT sa table d'emplacements, d'où un mage sans mana ET sans
	# sorts. On le vérifie pour TOUTES les classes, d'où qu'elles viennent.
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		if def_classe.a_des_emplacements():
			_verifier(
				def_classe.style_magie != GameConstants.StyleMagie.MANA,
				"%s porte des emplacements de sorts mais se dit en magie à MANA" % def_classe.nom
			)

	# Ce que la FICHE en reçoit, à la lettre.
	var mage := _creer_perso(GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN)
	mage.intelligence = 16
	mage.appliquer_definition_classe()
	_egal(
		mage.memorisation_requise, def_mage.memorisation_requise,
		"La fiche suit ce que la classe déclare (mémorisation)"
	)
	_egal(
		mage.spell_slots_max[0], def_mage.get_emplacements(1)[0],
		"Les emplacements du niveau 1 sont ceux de la classe"
	)

	# Et RECHARGER les définitions — ce que faisait un changement de style de jeu — ne change rien.
	var avant_style := def_mage.style_magie
	var avant_emplacements := def_mage.emplacements.size()
	var avant_memorisation := def_mage.memorisation_requise
	DefinitionsPersonnage.recharger()
	var apres := DefinitionsPersonnage.get_classe(GameConstants.Classes.MAGE)
	_egal(apres.style_magie, avant_style, "Le style de magie survit au rechargement")
	_egal(apres.emplacements.size(), avant_emplacements, "…et les emplacements aussi")
	_egal(apres.memorisation_requise, avant_memorisation, "…et la mémorisation")

	_fin("Ce que la classe déclare est ce que la fiche applique, et rien ne le réécrit")


func test_aucune_restriction_imposee() -> void:
	_debut("Aucune restriction entre races et classes n'est imposée de l'extérieur")

	# ⭐ Ce que l'auteur veut : un halfelin peut être mage, un nain aussi, et personne n'en plafonne
	# un autre. ⚠️ Le test est RELATIF aux données : il vérifie que la SEULE restriction qui compte
	# est celle écrite dans le fichier de la race (`classes_autorisees`) — et que les races qui n'en
	# déclarent aucune, toutes celles du projet, n'interdisent rien.
	var ouvertes := 0
	for def_race in DefinitionsPersonnage.get_toutes_races():
		if def_race.degree_restriction():
			continue # cette race ferme elle-même : c'est SA règle, on n'y touche pas
		ouvertes += 1
		for id_classe in GameConstants.Classes.values():
			_verifier(
				DefinitionsPersonnage.peut_embrasser(def_race.id, id_classe),
				"%s ne peut pas embrasser %s" % [def_race.nom, GameConstants.get_nom_classe(id_classe)]
			)
	_verifier(ouvertes > 0, "Aucune race ouverte : le test ne mesurerait rien")

	# Et les cas nommés par l'auteur, en clair.
	for cas in [
		[GameConstants.Races.HALFELIN, GameConstants.Classes.MAGE],
		[GameConstants.Races.NAIN, GameConstants.Classes.MAGE],
		[GameConstants.Races.ELFE, GameConstants.Classes.GUERRIER]
	]:
		var id_race: GameConstants.Races = cas[0]
		var id_classe: GameConstants.Classes = cas[1]
		_verifier(
			DefinitionsPersonnage.peut_embrasser(id_race, id_classe),
			"%s peut être %s" % [
				GameConstants.get_nom_race(id_race), GameConstants.get_nom_classe(id_classe)
			]
		)
		_verifier(_creer_perso(id_classe, id_race).classe_autorisee(), "…et la fiche le sait aussi")

	_fin("Aucune restriction entre races et classes n'est imposée de l'extérieur")


## ==============================================================================
## 3. CRÉATION : CLASSE PUIS RACE
## ==============================================================================

func test_creation_du_personnage() -> void:
	_debut("Création : classe et race appliquées")

	var mage := _creer_perso(GameConstants.Classes.MAGE, GameConstants.Races.HUMAIN)
	mage.intelligence = 16
	var logs := mage.appliquer_definition_classe()
	var def_mage := mage.get_definition_classe()

	_verifier(logs.size() > 0, "La création explique ce qu'elle applique")
	_egal(mage.level, 1, "Le personnage part au niveau 1")
	_egal(mage.bonus_attaque, def_mage.get_attaque(1), "L'attaque vient de la table")
	_egal(
		mage.spell_slots_max[0], def_mage.get_emplacements(1)[0],
		"Les emplacements du niveau 1 viennent de la classe"
	)
	_egal(
		mage.spell_slots_actuels[0], mage.spell_slots_max[0],
		"… et ils sont tous disponibles à la création"
	)
	_egal(
		mage.memorisation_requise, def_mage.memorisation_requise,
		"… comme la préparation, que la classe déclare"
	)
	_verifier(mage.get_progression_texte().contains("Mage"), "Le résumé nomme la classe")

	var nain := _creer_perso(GameConstants.Classes.GUERRIER, GameConstants.Races.NAIN)
	var constitution_avant := nain.constitution
	var force_avant := nain.force
	nain.appliquer_race()
	_egal(nain.constitution, constitution_avant + 2, "Le nain gagne 2 en constitution")
	_egal(nain.force, force_avant + 1, "… et 1 en force")

	_fin("Création : classe et race appliquées")


## ==============================================================================
## 4. MONTÉE DE NIVEAU : XP, ENTRAÎNEMENT, PLAFOND DE RACE
## ==============================================================================

func test_montee_de_niveau_par_xp() -> void:
	_debut("Montée de niveau par l'XP")

	var guerrier := _creer_perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN)
	guerrier.force = 16
	guerrier.appliquer_definition_classe()

	var pv_avant := guerrier.pv_max
	var attaque_avant := guerrier.bonus_attaque
	var vigueur_avant := guerrier.sp_max

	guerrier.gagner_xp(10)
	_egal(guerrier.level, 1, "Pas encore assez d'XP")
	_verifier(not guerrier.peut_monter_niveau(), "… et le personnage le sait")
	_verifier(guerrier.xp_requis_prochain_niveau() > 10, "Le palier suivant est annoncé")

	# ⚠️ RELATIF AUX DONNÉES : on demande le palier de SA classe, jamais « 200 » en dur — la table de
	# progression est à l'auteur, et ce test doit suivre quand il la retouche.
	guerrier.gagner_xp(guerrier.xp_requis_prochain_niveau())
	# ⚠️ C'EST LE MODE DE LA PARTIE (GameConstants.ModeMontee) : en REPOS, l'XP ne suffit pas, il faut
	# avoir REPOSÉ. L'XP s'accumule donc, et c'est le bouton de la fiche qui s'ouvrira au retour à
	# l'auberge.
	_egal(
		DefinitionsPersonnage.get_mode_montee(), GameConstants.ModeMontee.REPOS,
		"Ce test décrit le mode REPOS : la montée passe par le repos"
	)
	_egal(guerrier.level, 1, "L'XP seule n'ouvre pas le niveau")
	_verifier(guerrier.a_de_l_xp_en_attente(), "…mais l'XP est là, en attente")
	_verifier(not guerrier.peut_monter_maintenant(), "…et la fiche ne propose encore rien")

	guerrier.se_reposer_selon(Repos.get_qualite("ecurie"))
	_verifier(guerrier.peut_monter_maintenant(), "Après le repos, la montée est ouverte")
	guerrier.augmenter_niveau()
	_egal(guerrier.level, 2, "Le palier atteint fait monter de niveau")
	var def_classe := guerrier.get_definition_classe()
	_verifier(guerrier.pv_max > pv_avant, "Des PV ont été gagnés")
	# ⚠️ RELATIF AUX DONNÉES : c'est l'ÉCART DE LA TABLE qui est attendu, jamais un « +1 » recopié.
	# Une classe qui ne déclare aucune table (le cas des classes écrites à la main) ne gagne donc
	# rien, et le test le dit sans se tromper d'attendu.
	_egal(
		guerrier.bonus_attaque, def_classe.get_attaque(2),
		"L'attaque de la fiche est celle de la table au niveau 2"
	)
	_egal(
		guerrier.bonus_attaque, attaque_avant + def_classe.get_attaque(2) - def_classe.get_attaque(1),
		"…soit l'écart de la table, appliqué à l'attaque d'avant"
	)
	_egal(
		guerrier.sp_max, vigueur_avant + def_classe.get_sp(2) - def_classe.get_sp(1),
		"Les SP suivent l'écart de la table"
	)
	_verifier(guerrier.get_progression_texte().contains("niveau 2"), "Le résumé suit la montée")
	_verifier(not guerrier.montee_autorisee, "Un repos, UN niveau : la montée a consommé l'autorisation")

	_fin("Montée de niveau par l'XP")


func test_montee_par_entrainement() -> void:
	_debut("Montée par entraînement payant (style Wizardry)")

	# C'est LA RÈGLE DE LA PARTIE qui fait payer la montée : ConfigurationPartie.mode_montee.
	ConfigurationPartie.get_active().mode_montee = GameConstants.ModeMontee.ENTRAINEMENT
	var guerrier := _creer_perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN)
	guerrier.appliquer_definition_classe()

	guerrier.gagner_xp(100000)
	_egal(guerrier.level, 1, "Sans entraînement, l'XP ne fait pas monter")

	# ⚠️ LE COÛT VIENT DE LA CLASSE (`cout_entrainement`) : une classe qui ne déclare aucune table
	# fait payer 0 — la montée est alors gratuite, et c'est ce que dit SA ressource, pas le test. On
	# mesure donc les deux cas au lieu de supposer qu'il y a un prix.
	var cout := guerrier.cout_entrainement()
	if cout > 0:
		_verifier(not guerrier.peut_monter_niveau(0), "Sans or, on ne peut pas s'entraîner")
		_verifier(not guerrier.peut_monter_niveau(cout - 1), "Un po de moins ne suffit pas")
		_verifier(guerrier.peut_monter_niveau(cout), "Avec l'or demandé, oui")
	else:
		print("  (%s ne déclare aucun coût d'entraînement : la montée est gratuite)" % guerrier.nom)
		_verifier(guerrier.peut_monter_niveau(0), "Gratuite, elle ne réclame donc aucun or")

	guerrier.augmenter_niveau()
	_egal(guerrier.level, 2, "L'entraînement fait monter de niveau")

	_fin("Montée par entraînement payant (style Wizardry)")


func test_le_plafond_vient_de_la_classe() -> void:
	_debut("Le plafond de niveau vient de la classe, jamais d'un réglage de jeu")

	# ⭐ Aucune limite n'est imposée de l'extérieur : une race qui ne dit rien — c'est le cas de
	# toutes celles du projet — ne plafonne RIEN. ⚠️ Le test est RELATIF : il lit ce que la classe
	# et la race déclarent, au lieu de recopier 12 ou 0 en dur.
	for def_race in DefinitionsPersonnage.get_toutes_races():
		var perso := _creer_perso(GameConstants.Classes.GUERRIER, def_race.id)
		var def_classe := perso.get_definition_classe()
		var attendu := def_classe.niveau_max if def_classe != null else 0
		if def_race.niveau_max > 0 and (attendu <= 0 or def_race.niveau_max < attendu):
			attendu = def_race.niveau_max
		_egal(
			perso.niveau_maximum(), attendu,
			"%s : le plafond se lit dans la classe et dans la race" % def_race.nom
		)

	# Le cas que l'auteur a nommé, en clair : un ELFE au niveau 40 n'est pas plafonné.
	var elfe := _creer_perso(GameConstants.Classes.GUERRIER, GameConstants.Races.ELFE)
	elfe.level = 40
	var def_elfe := DefinitionsPersonnage.get_race(GameConstants.Races.ELFE)
	if def_elfe != null and def_elfe.niveau_max == 0:
		_egal(elfe.niveau_maximum(), 0, "Un elfe n'impose aucun plafond")
		_verifier(not elfe.plafond_atteint(), "… et au niveau 40 il peut encore monter")

	_fin("Le plafond de niveau vient de la classe, jamais d'un réglage de jeu")


## ⭐ L'ABRÉVIATION DE CLASSE (trois lettres) : les tableaux d'écran en ont besoin — l'auberge, la
## taverne et le temple affichent « Gue N1 ». Le CODE en fournit une pour chaque classe
## (GameConstants.ABREGES_CLASSES) et une DefinitionClasse peut écrire la sienne.
##
## ⚠️ Le test est RELATIF : il parcourt l'énuméré et les tables de l'auteur, il ne recopie aucune
## liste — une classe ajoutée demain est couverte sans qu'on touche à ce fichier.
func test_les_abreges_de_classe() -> void:
	_debut("Chaque classe a son abréviation (trois lettres), et celle du fichier gagne")

	for id in GameConstants.ABREGES_CLASSES:
		var nom := GameConstants.get_nom_classe(id)
		var abrege := GameConstants.get_abrege_classe(id)
		_egal(abrege.length(), 3, "%s : trois lettres" % nom)
		_verifier(abrege == str(GameConstants.ABREGES_CLASSES[id]).substr(0, 3),
			"%s : l'abréviation est bien celle de la table (%s)" % [nom, abrege])

	# Toutes les classes y ont droit : on le demande à l'énuméré, jamais à une liste écrite.
	for id in GameConstants.Classes.values():
		var classe := id as GameConstants.Classes
		_verifier(not GameConstants.get_abrege_classe(classe).is_empty(),
			"%s : une abréviation existe (celle du code, sinon les trois lettres du nom)"
				% GameConstants.get_nom_classe(classe))

	# ⭐ Une fiche l'affiche avec son niveau, et une définition qui écrit la sienne l'emporte.
	var guerrier := _creer_perso(GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN)
	var def_guerrier := guerrier.get_definition_classe()
	if def_guerrier != null:
		_egal(def_guerrier.get_abrege(),
			GameConstants.get_abrege_classe(GameConstants.Classes.GUERRIER),
			"Une classe qui n'écrit rien garde celle du code")
		_egal(guerrier.get_classe_et_niveau(),
			"%s N%d" % [def_guerrier.get_abrege(), guerrier.level],
			"…et la fiche affiche « abrégé + niveau »")
		# ⚠️ On demande la sienne à une COPIE de la définition : les données de l'auteur ne sont pas
		# touchées (le .tres reste tel quel).
		var copie: DefinitionClasse = def_guerrier.duplicate()
		copie.abrege = "Grr"
		_egal(copie.get_abrege(), "Grr", "Une abréviation écrite dans la définition gagne")

	_fin("Chaque classe a son abréviation (trois lettres), et celle du fichier gagne")


## ==============================================================================
## 5. LES RÉSISTANCES D'UNE RACE — LISES EN DIRECT
## ==============================================================================

## ⭐⭐⭐ UNE RACE PORTE SES RÉSISTANCES, ET LA FICHE LES LIT AU MOMENT DU COUP (16 déc. 2026, décision de l'auteur :
## « à mettre sur les races » — Parmanien, Motavien, Dezolisien, Cyborg, Esper).
##
## ⚠️⚠️ CE QUE CET ESSAI TIENt, ET QUI ÉTAIT LE DÉFAUT : les résistances de la race étaient RECOPIÉES dans la fiche à
## la CRÉATION, et plus rien ne les relisait ensuite. Un personnage CHARGÉ — le roster d'une partie, une sauvegarde —
## n'en avait donc AUCUNE, alors que le même personnage créé à la main les avait : deux comportements pour un héros.
## ⭐ La race est maintenant la SEULE source, et l'essai la prend par ses deux bouts.
##
## ⚠️ IL SE DONNE SA PROPRE RACE (une valeur à lui, 42, sur un type de son choix) : aucune donnée de l'auteur n'est ni
## lue ni recopiée ici, et le mécanisme doit marcher pour n'importe quelle race et n'importe quel élément.
func test_les_resistances_d_une_race_se_lisent_en_direct() -> void:
	var nom := "Une résistance portée par la race se lit sur la fiche, sans être recopiée"
	_debut(nom)

	var type_temoin: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var valeur_temoin := 42

	var sa_race := DefinitionRace.new()
	sa_race.id = GameConstants.Races.MOTAVIAN
	sa_race.nom = "Race de l'essai"
	sa_race.resistances = { type_temoin: valeur_temoin }

	var fiche := FicheEntite.new()
	fiche.race = sa_race.id

	# ⚠️⚠️ ON POSE LA DÉFINITION DANS LE CACHE DE LA FICHE, PAR SON NOM — et SEULEMENT s'il existe : sur le code
	# d'AVANT ce changement, ce champ n'existe pas. Un `set` sur un nom inconnu imprimerait une erreur, et l'essai
	# ne rendrait pas le rouge qu'on veut lire (« attendu 42, obtenu 0 » : le défaut signalé par l'auteur).
	var a_le_cache := false
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) == "_race_du_jeu":
			a_le_cache = true
			break
	if a_le_cache:
		fiche.set("_race_du_jeu", sa_race)
		fiche.set("_race_du_jeu_id", int(sa_race.id))

	_egal(fiche.get_resistance_totale(type_temoin), valeur_temoin, "La fiche lit la résistance de sa race")
	_verifier(
		not fiche.resistances.has(type_temoin),
		"…sans la recopier dans ses propres défenses (une seule source, l'espèce)"
	)

	# ⚠️⚠️ LE PIÈGE DE CE CHANGEMENT : la recopier la COMPTERAIT DEUX FOIS, et la fiche d'un personnage créé en
	# porterait donc le double de celle d'un personnage chargé. On applique la race, et rien ne doit bouger.
	fiche.appliquer_race()
	_egal(
		fiche.get_resistance_totale(type_temoin), valeur_temoin,
		"…et appliquer_race() ne la compte pas une seconde fois"
	)

	# ⭐ SANS RACE, RIEN : une fiche neuve n'invente aucune résistance, et « ALL » ne veut pas dire « la première
	# race venue » — c'est la valeur « aucune » de l'énuméré.
	var vierge := FicheEntite.new()
	_egal(vierge.get_resistance_totale(type_temoin), 0, "Une fiche sans race n'a aucune résistance")
	vierge.race = GameConstants.Races.ALL
	_egal(vierge.get_resistance_totale(type_temoin), 0, "…et « ALL » n'en donne aucune non plus")

	# ⭐⭐ ET LE CHEMIN RÉEL, CELUI D'UNE PARTIE : la fiche va CHERCHER sa race dans les tables du jeu
	# (DefinitionsPersonnage, dont le dossier vient de la configuration — voir ConfigurationPartie.dossier_races).
	# ⚠️ On éprouve le RAPPORT, jamais une valeur : la définition rendue doit être celle de SON identifiant, et rien
	# ne doit être chargé d'avance (c'est le défaut : la fiche n'allait jamais la chercher).
	var offertes := DefinitionsPersonnage.get_toutes_races()
	if offertes.is_empty():
		_verifier(false, "Aucune race dans les tables du jeu : le chemin réel n'a pas pu être éprouvé")
	else:
		var temoin: DefinitionRace = offertes[0]
		_verifier(temoin != null, "Les tables du jeu offrent au moins une race")
		var autre := FicheEntite.new()
		autre.race = temoin.id
		_egal(autre.get("_race_du_jeu"), null, "La définition n'est pas chargée d'avance : elle se lit à la demande")
		# ⚠️ APPELÉ PAR SON NOM (comme plus haut, et pour la même raison) : sur l'ancien code cette fonction
		# n'existe pas, et un appel direct ferait mourir la face AVANT qu'elle ne rende ses rouges.
		var chercher := Callable(autre, "_definition_de_race")
		if chercher.is_valid():
			_egal(chercher.call(), temoin, "La fiche va chercher SA race dans les tables du jeu")
		else:
			_verifier(false, "La fiche ne sait pas chercher sa race dans les tables du jeu")

	_fin(nom)
