extends Node

## LA MONTÉE DE NIVEAU DU d100 : des POURCENTAGES, pas des tables.
##
## Une classe d100 porte une `CroissanceD100` (chances de +1 / +2 par caractéristique et par
## niveau, dé de PV, dé de TP), tirée par ProgressionD100 — les formules du classeur d'origine.
## Les valeurs viennent de la feuille « XP table », la courbe d'XP de sa colonne « Total XP ».
##
## Le d20 n'est pas touché : une classe sans croissance lit ses tables, exactement comme avant.

var echecs: Array[String] = []
var _avant_classes: String = ""
var _avant_races: String = ""


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	_avant_classes = DefinitionsPersonnage.dossier_du_jeu_classes
	_avant_races = DefinitionsPersonnage.dossier_du_jeu_races
	# ⚠️ LES DOSSIERS DU PROJET SE DÉCLARENT : il n'y a plus de repli en code. Ces tests comptent les 15 classes
	# du d100 et une classe du d20 mise indisponible ; un dossier de partie nommé ne contiendrait qu'un système.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	DefinitionsPersonnage.definir_dossiers_du_jeu(_avant_classes, _avant_races)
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


## ==============================================================================
## 1. LES DONNÉES DE LA FEUILLE
## ==============================================================================

func test_les_croissances_des_classes() -> void:
	_debut("Les 15 classes du d100 portent la croissance de la feuille")

	var d100 := DefinitionsPersonnage.get_classes_du_systeme(GameConstants.SystemeRegles.D100)
	_egal(d100.size(), 15, "Quinze classes : les dix héros et cinq archétypes de monstres")
	_verifier(
		DefinitionsPersonnage.get_classes_du_systeme(GameConstants.SystemeRegles.D20).size() >= 14,
		"Le catalogue d20 n'a pas perdu de classes"
	)

	for def_classe in d100:
		_verifier(def_classe.croissance != null, "%s a une croissance" % def_classe.nom)
		var croissance := def_classe.croissance as CroissanceD100
		if croissance == null:
			continue
		# Les six caractéristiques du d100, et rien d'autre
		for cle in GameConstants.STATS_SYSTEME_D100:
			_verifier(croissance.stats.has(cle), "%s : la croissance couvre %s" % [def_classe.nom, cle])
		_verifier(not def_classe.de_vie.is_empty(), "%s a son dé de vie" % def_classe.nom)
		# Les chances tiennent dans 0..100
		for cle in croissance.stats:
			var chances := croissance.get_chances(str(cle))
			_verifier(
				chances[0] >= 0 and chances[1] >= 0 and chances[0] + chances[1] <= 100,
				"%s : %s hors bornes (%d/%d)" % [def_classe.nom, cle, chances[0], chances[1]]
			)
		# Et l'XP ne passe PAS par une table commune : chaque classe porte sa propre échelle,
		# que la formule du classeur transforme en paliers (voir test_la_courbe_d_xp).
		_egal(def_classe.xp_par_niveau.size(), 0, "%s n'a aucune table d'XP" % def_classe.nom)

	# Cas connus de la feuille : Chaz 1d8+2 / 1d6+1 avec l'échelle 21, Wren 1d12+4 sans TP
	var chaz := DefinitionsPersonnage.get_classe(GameConstants.Classes.CHAZ)
	_egal(chaz.de_vie, "1d8+2", "Chaz : 1d8+2 (colonnes HP dice / HP bonus de la feuille)")
	_egal(chaz.de_mp, "1d6+1", "…et 1d6+1 de TP (le MP du moteur)")
	_egal(chaz.xp_courbe_d2, 21, "…avec SON échelle d'XP : 21")
	var chaz_croissance := chaz.croissance as CroissanceD100
	if chaz_croissance != null:
		_egal(chaz_croissance.get_chances("force"), [85, 15], "Chaz : Force 85/15")
	var wren := DefinitionsPersonnage.get_classe(GameConstants.Classes.WREN)
	_egal(wren.de_vie, "1d12+4", "Wren : 1d12+4")
	_egal(wren.de_mp, "", "Wren n'a pas de TP (androïde)")
	var wren_croissance := wren.croissance as CroissanceD100
	if wren_croissance != null:
		_egal(wren_croissance.get_chances("intelligence"), [0, 0], "…et ne gagne jamais d'Intelligence")

	_fin("Les 15 classes du d100 portent la croissance de la feuille")


func test_la_courbe_d_xp() -> void:
	_debut("Chaque héros du d100 a SA courbe, et la formule la fait monter de niveau en niveau")

	# ⚠️ La colonne « Total XP » de la feuille n'est pas une table commune : chaque héros a SA courbe,
	# et la classe le dit par son échelle et ses coefficients.
	var rune := DefinitionsPersonnage.get_classe(GameConstants.Classes.RUNE)
	_egal(rune.xp_par_niveau.size(), 0, "Rune n'a aucune table d'XP")
	_egal(rune.xp_courbe_d2, 29, "Son échelle est 29 (colonne « XP scale » de sa ligne)")
	_egal(rune.xp_courbe_d3, 0.50258, "Coefficient A de la feuille")
	_egal(rune.xp_courbe_d4, 0.3, "Coefficient B de la feuille")
	_egal(rune.get_xp_requis(1), 0, "Le niveau 1 ne demande rien")
	_egal(rune.get_xp_requis(2), 29, "Le niveau 2, c'est l'échelle : 29")

	# Le MÉCANISME de la courbe : les 100 paliers existent et montent strictement, sans recopier la feuille.
	var precedent := rune.get_xp_requis(1)
	var strictement_croissant := true
	for niveau in range(2, 101):
		var courant := rune.get_xp_requis(niveau)
		if courant <= precedent:
			strictement_croissant = false
		precedent = courant
	_verifier(
		strictement_croissant,
		"La courbe de Rune donne 100 paliers strictement croissants"
	)

	# Alys a la sienne, et elle est bien DIFFÉRENTE : 27 et non 29.
	var alys := DefinitionsPersonnage.get_classe(GameConstants.Classes.ALYS)
	_egal(alys.xp_courbe_d2, 27, "Alys a la sienne : 27")
	_egal(alys.get_xp_requis(2), 27, "…donc son niveau 2 coûte 27 XP, pas 29")
	_verifier(
		alys.get_xp_requis(50) != rune.get_xp_requis(50),
		"Au niveau 50, les deux courbes ont divergé (%d contre %d)" % [alys.get_xp_requis(50), rune.get_xp_requis(50)]
	)
	_verifier(
		DefinitionsPersonnage.get_classe(GameConstants.Classes.CHAZ).get_xp_requis(100) < rune.get_xp_requis(100),
		"Chaz (échelle 21) atteint le niveau 100 pour moins cher que Rune (29) : c'est tout le principe"
	)

	# Les cinq archétypes de monstres n'ont ni table ni courbe : le MJ les pose au niveau qu'il veut.
	for id_classe in [
		GameConstants.Classes.MINION, GameConstants.Classes.ELITE, GameConstants.Classes.CHAMPION,
		GameConstants.Classes.CASTER, GameConstants.Classes.BOSS
	]:
		var monstre := DefinitionsPersonnage.get_classe(id_classe)
		_egal(monstre.a_une_courbe_xp(), false, "%s n'a pas de courbe" % monstre.nom)
		_egal(monstre.xp_par_niveau.size(), 0, "…ni de table")

	var perso := FicheEntite.new()
	perso.classe = GameConstants.Classes.CHAZ
	_verifier(perso.xp_requis_prochain_niveau() > 0, "Un personnage de niveau 1 a un palier à atteindre")

	_fin("Chaque héros du d100 a SA courbe, et la formule la fait monter de niveau en niveau")


## ==============================================================================
## 2. LE TIRAGE
## ==============================================================================

func test_le_tirage() -> void:
	_debut("Le tirage de croissance : +2, puis +1, sinon rien")

	var croissance := CroissanceD100.new()

	# 100 % de chances de +1 : le gain est certain, quel que soit le tirage
	croissance.stats = { "force": [100, 0] }
	_egal(croissance.tirer_gains(5).get("force", 0), 1, "100 % de +1 donne toujours +1")

	# 100 % de chances de +2 : la première chance est testée en premier
	croissance.stats = { "force": [0, 100] }
	_egal(croissance.tirer_gains(5).get("force", 0), 2, "100 % de +2 donne toujours +2")

	# Aucune chance : la caractéristique ne bouge jamais (Wren et son Intelligence)
	croissance.stats = { "intelligence": [0, 0] }
	for i in range(30):
		_egal(croissance.tirer_gains(3).get("intelligence", 0), 0, "0/0 ne donne jamais rien")

	# Les RÉSERVES ne passent jamais par le tirage : elles appartiennent à la CLASSE (`de_vie`,
	# `de_mp`, `de_sp`). Une croissance qui les redirait ferait deux maisons pour la même chose.
	croissance.stats = { "force": [100, 0] }
	var gains := croissance.tirer_gains(1)
	_egal(gains.size(), 1, "Le tirage ne rend que des caractéristiques")
	_verifier(
		not gains.has("pv") and not gains.has("mp") and not gains.has("sp"),
		"Aucune réserve dans le tirage : elles sont sur la classe"
	)

	_fin("Le tirage de croissance : +2, puis +1, sinon rien")


## ==============================================================================
## 3. LA MONTÉE DE NIVEAU BRANCHÉE
## ==============================================================================

func _perso(id_classe: GameConstants.Classes, nom: String) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.classe = id_classe
	perso.race = GameConstants.Races.HUMAIN
	perso.appliquer_race()
	perso.appliquer_definition_classe()
	perso.pv_actuels = perso.pv_max
	return perso


func test_la_montee_d100() -> void:
	_debut("Une classe d100 monte par sa croissance, une classe d20 par ses tables")

	# --- d100 : Wren est l'androïde (Int 0/0, pas de TP) : c'est déterministe ---
	var wren := _perso(GameConstants.Classes.WREN, "Wren")
	var pv_avant := wren.pv_max
	var intelligence_avant := wren.intelligence
	var tp_avant := wren.mp_max
	_egal(wren.get_definition_classe().croissance != null, true, "Wren a une croissance")

	for i in range(5):
		wren.augmenter_niveau()
	_egal(wren.level, 6, "Cinq montées plus le niveau 1")
	_verifier(wren.pv_max > pv_avant, "Les PV ont monté (%d -> %d)" % [pv_avant, wren.pv_max])
	_verifier(
		wren.pv_max - pv_avant >= 25,
		"Au moins 5 PV par niveau (1d12+4) : +%d en cinq niveaux" % (wren.pv_max - pv_avant)
	)
	_egal(wren.intelligence, intelligence_avant, "L'Intelligence de Wren ne bouge pas (0/0)")
	_egal(wren.mp_max, tp_avant, "…et il ne gagne jamais de TP")

	# --- d100 : Rune gagne de l'Intelligence (75/25) et du TP (1d10+3) ---
	var rune := _perso(GameConstants.Classes.RUNE, "Rune")
	var tp_rune := rune.mp_max
	for i in range(5):
		rune.augmenter_niveau()
	_egal(rune.level, 6, "Rune monte aussi")
	_verifier(rune.mp_max > tp_rune, "Rune gagne du TP (%d -> %d)" % [tp_rune, rune.mp_max])
	_verifier(rune.intelligence >= 12, "…et pas d'Intelligence en moins (%d)" % rune.intelligence)
	_verifier(rune.bonus_attaque == 0, "Le d100 ne donne aucune attaque de classe : elle vient de la Force")

	# --- d20 : inchangé, la table décide ---
	var guerrier := _perso(GameConstants.Classes.GUERRIER, "Ragnar")
	_egal(
		guerrier.get_definition_classe().systeme, GameConstants.SystemeRegles.D20,
		"Un guerrier est une classe du d20"
	)
	var attaque_avant := guerrier.bonus_attaque
	var pv_guerrier := guerrier.pv_max
	guerrier.augmenter_niveau()
	_egal(guerrier.level, 2, "Le guerrier monte à l'ancienne")
	_verifier(guerrier.pv_max > pv_guerrier, "Il gagne ses PV par le dé de vie")
	_verifier(guerrier.bonus_attaque >= attaque_avant, "…et son attaque par sa table")

	_fin("Une classe d100 monte par sa croissance, une classe d20 par ses tables")


## ==============================================================================
## 4. RETIRER UNE CLASSE SANS TOUCHER À L'ÉNUMÉRÉ
## ==============================================================================

func test_retirer_une_classe() -> void:
	_debut("Une classe mise indisponible sort des listes sans perdre son identifiant")

	# Une classe du MÊME système que la partie (le d100 a ses propres classes, hors sujet ici)
	var classe := GameConstants.Classes.DRUIDE
	var disponibles_avant := DefinitionsPersonnage.get_classes_du_systeme().size()
	var toutes_avant := DefinitionsPersonnage.get_toutes_classes().size()
	var id_avant := int(classe)

	# On la retire, on REGARDE, on range, et on conclut après
	DefinitionsPersonnage.CLASSES_INDISPONIBLES[classe] = true
	DefinitionsPersonnage.recharger()
	var def_classe := DefinitionsPersonnage.get_classe(classe)
	var disponible := def_classe.disponible if def_classe != null else true
	var proposees := DefinitionsPersonnage.get_classes_du_systeme().size() if def_classe != null else -1
	var totales := DefinitionsPersonnage.get_toutes_classes().size()

	DefinitionsPersonnage.CLASSES_INDISPONIBLES.erase(classe)
	DefinitionsPersonnage.recharger()

	_verifier(not disponible, "La classe se déclare indisponible")
	_egal(totales, toutes_avant, "Elle reste dans les définitions : rien n'est perdu")
	_egal(proposees, disponibles_avant - 1, "…mais elle sort des listes proposées")
	_egal(int(classe), id_avant, "Et son identifiant n'a pas bougé d'un pouce")
	_verifier(
		DefinitionsPersonnage.get_classe(classe).disponible,
		"L'état est revenu après le test"
	)
	_egal(
		DefinitionsPersonnage.get_classes_du_systeme().size(), disponibles_avant,
		"…et la liste est de nouveau complète"
	)

	_fin("Une classe mise indisponible sort des listes sans perdre son identifiant")


## ==============================================================================
## 5. LES ARCHÉTYPES DE MONSTRES NE SONT PAS DES CLASSES DE HÉROS
## ==============================================================================

func test_les_archetypes_de_monstres() -> void:
	_debut("Un archétype de monstre n'est jamais proposé à la création")

	var proposees := {}
	for def_classe in CreationPersonnage.get_classes_jouables():
		proposees[def_classe.id] = true

	for id_classe in [
		GameConstants.Classes.MINION, GameConstants.Classes.ELITE,
		GameConstants.Classes.CHAMPION, GameConstants.Classes.CASTER,
		GameConstants.Classes.BOSS
	]:
		_verifier(not proposees.has(id_classe), "%s n'est pas jouable" % GameConstants.get_nom_classe(id_classe))
		# Mais sa définition existe : elle sert aux monstres
		_verifier(
			DefinitionsPersonnage.get_classe(id_classe) != null,
			"%s reste défini pour les monstres" % GameConstants.get_nom_classe(id_classe)
		)

	# Et les héros du d100 ne sont pas proposés tant que la partie est en d20
	for id_classe in [GameConstants.Classes.CHAZ, GameConstants.Classes.RUNE, GameConstants.Classes.WREN]:
		_verifier(
			not proposees.has(id_classe),
			"%s appartient à l'autre système" % GameConstants.get_nom_classe(id_classe)
		)

	_fin("Un archétype de monstre n'est jamais proposé à la création")
