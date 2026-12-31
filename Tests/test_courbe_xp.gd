extends Node

## La COURBE D'XP des classes : ce qui prend le relais quand la table `xp_par_niveau` s'arrête.
##
## C'est la formule de la feuille de l'auteur (les cellules D2/D3/D4), qui calcule chaque palier
## à partir du précédent — sa colonne B est récursive, la nôtre aussi. Elle permet au d20 de
## continuer après son niveau 20 sans écrire une table de 10 km, et au d100 d'avoir une courbe
## PAR PERSONNAGE au lieu d'une courbe commune.
##
## Règle d'emploi, et c'est tout l'intérêt : la TABLE d'abord (jusqu'à son dernier palier), la
## COURBE ensuite — et la courbe seule si la table est vide. Sans coefficients, rien ne change.

var echecs: Array[String] = []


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
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Une classe réduite à sa courbe : des coefficients, et rien d'autre.
func _classe(d2: int, d3: float, d4: float) -> DefinitionClasse:
	var def_classe := DefinitionClasse.new()
	def_classe.nom = "Cobaye"
	def_classe.xp_courbe_d2 = d2
	def_classe.xp_courbe_d3 = d3
	def_classe.xp_courbe_d4 = d4
	return def_classe


## ==============================================================================
## 1. SANS TABLE, LA COURBE SUFFIT
## ==============================================================================

func test_la_courbe_seule() -> void:
	_debut("Sans table du tout, la courbe donne tous les paliers depuis D2")

	var courbe := _classe(29, 1.0, 1.0)
	courbe.xp_par_niveau.clear()

	_egal(courbe.a_une_courbe_xp(), true, "La classe déclare une courbe")
	_egal(courbe.get_xp_requis(1), 0, "Le niveau 1 ne demande rien")
	_egal(courbe.get_xp_requis(2), 29, "Le niveau 2, c'est D2")

	# Niveau 3 : ARRONDI(29 × (2 × (3/2)^(3 − 1) − 1)) = ARRONDI(29 × 3,5) = ARRONDI(101,5).
	# ⚠️ 101,5 tombant pile sur le demi, c'est le test de l'arrondi : Excel monte (102), et
	# `roundi` fait pareil — `arrondi_banquier`, lui, aurait rendu 102 ici aussi mais 2 pour 2,5.
	_egal(courbe.get_xp_requis(3), 102, "Le demi monte, comme l'ARRONDI de la feuille")

	# Niveau 4 : ARRONDI(102 × (2 × (4/3)^(8/3 − 1) − 1)) = ARRONDI(102 × 2,2304347…) = 228
	# (le facteur vaut 2 × 1,6152173… − 1. C'est bien 228 : 227,5043 monte au-dessus du demi.)
	_egal(courbe.get_xp_requis(4), 228, "…et le palier suivant suit la même formule")

	var monte := true
	var precedent := 0
	for niveau in range(2, 40):
		var palier := courbe.get_xp_requis(niveau)
		if palier <= precedent:
			monte = false
		precedent = palier
	_verifier(monte, "Les paliers montent strictement, jusqu'au niveau 39 comme après")

	_fin("Sans table du tout, la courbe donne tous les paliers depuis D2")


## ==============================================================================
## 2. LA TABLE D'ABORD, LA COURBE ENSUITE — ET ELLE PROLONGE, ELLE NE REMPLACE PAS
## ==============================================================================

func test_table_puis_courbe() -> void:
	_debut("La table parle jusqu'à son bout, la courbe prend le relais après")

	var def_classe := _classe(5000, 1.0, 1.0)
	def_classe.xp_par_niveau = [0, 300, 900] as Array[int]

	_egal(def_classe.get_xp_requis(2), 300, "Dans la table, c'est la TABLE qui parle")
	_egal(def_classe.get_xp_requis(3), 900, "…jusqu'à son dernier palier")

	# Au-delà, la courbe part du DERNIER PALIER DE LA TABLE (900), pas de D2 (5000) :
	# 900 × 2,2302… = 2007,2 → 2007. Une courbe qui repartirait de D2 donnerait ~11151, et
	# c'est ce que ce chiffre interdit.
	_egal(def_classe.get_xp_requis(4), 2007, "La courbe PROLONGE la table, elle ne la remplace pas")
	_verifier(
		def_classe.get_xp_requis(10) > def_classe.get_xp_requis(4),
		"…et le palier continue de monter"
	)
	_egal(def_classe.xp_de_la_courbe(3), 900, "Demander un niveau DANS la table ne calcule rien")

	_fin("La table parle jusqu'à son bout, la courbe prend le relais après")


## ==============================================================================
## 3. SANS COEFFICIENTS, RIEN NE CHANGE
## ==============================================================================

func test_sans_courbe_rien_ne_change() -> void:
	_debut("Sans coefficients, le dernier palier de la table tient — comme avant")

	var def_classe := DefinitionClasse.new()
	# ⚠️ On met D2 à zéro EXPLICITEMENT : le défaut du projet, lui, porte une courbe (52/0,225/0),
	# ce que ce test-ci ne veut pas mesurer.
	def_classe.xp_courbe_d2 = 0
	def_classe.xp_par_niveau = [0, 300, 900] as Array[int]

	_egal(def_classe.a_une_courbe_xp(), false, "Aucune courbe déclarée")
	_egal(def_classe.xp_de_la_courbe(4), 0, "…donc la courbe ne rend rien")
	_egal(def_classe.get_xp_requis(4), 900, "Le dernier palier ne bouge pas")
	_egal(def_classe.get_xp_requis(99), 900, "…même très loin de la table")

	# ⚠️ Le cas qui a motivé tout ça : une classe SANS plafond (niveau_max = 0) dont la table
	# s'arrête. Sans courbe, son dernier palier est atteint pour toujours — le personnage monte
	# de niveau à chaque gain d'XP. C'est à la DONNÉE de déclarer une courbe (ou un plafond).
	_egal(def_classe.niveau_max, 0, "La classe de ce test n'a pas de plafond")

	var avec_courbe := _classe(900, 1.0, 1.0)
	avec_courbe.xp_par_niveau = [0, 300, 900] as Array[int]
	_verifier(
		avec_courbe.get_xp_requis(4) > 900,
		"Avec une courbe, le palier du niveau 4 existe enfin (%d)" % avec_courbe.get_xp_requis(4)
	)

	_fin("Sans coefficients, le dernier palier de la table tient — comme avant")


## ==============================================================================
## 4. LE PALIER NE REDESCEND JAMAIS
## ==============================================================================

## Une courbe mal réglée (un D4 énorme, par exemple) donnerait un facteur négatif : le palier
## baisserait, et un palier plus bas que l'XP déjà acquise veut dire « monte de niveau » — en
## boucle. Le moteur ne le permet pas.
func test_le_palier_ne_redescend_jamais() -> void:
	_debut("Une courbe absurde ne fait pas redescendre un palier")

	var folle := _classe(100, 0.0, 999.0)
	folle.xp_par_niveau.clear()

	_egal(folle.get_xp_requis(2), 100, "Le niveau 2 reste D2")
	var precedent := folle.get_xp_requis(2)
	var stable := true
	for niveau in range(3, 25):
		var palier := folle.get_xp_requis(niveau)
		if palier < precedent:
			stable = false
		precedent = palier
	_verifier(stable, "Les paliers ne redescendent jamais, même avec D4 = 999")

	_fin("Une courbe absurde ne fait pas redescendre un palier")


## ==============================================================================
## 5. LES TABLES PRÉRÉGLÉES : UNE SEULE SOURCE, CHOISIE PAR SON NOM
## ==============================================================================

func test_les_tables_preregles() -> void:
	_debut("Chaque table pré-réglée monte, et une classe qui la nomme la lit à la place de son tableau")

	var noms := GameConstants.get_noms_des_tables_xp()
	_verifier(not noms.is_empty(), "Le catalogue propose au moins une table pré-réglée")
	for nom in noms:
		var table := GameConstants.get_table_xp_prereglee(nom)
		_egal(table.is_empty(), false, "La table « %s » existe" % nom)
		if table.is_empty():
			continue
		_egal(table[0], 0, "« %s » : le niveau 1 ne demande rien" % nom)
		var monte := true
		for i in range(2, table.size()):
			if table[i] <= table[i - 1]:
				monte = false
		_verifier(monte, "« %s » : les paliers montent strictement" % nom)

	_egal(
		GameConstants.get_table_xp_prereglee("nom_qui_n_existe_pas").is_empty(),
		true,
		"Un nom inconnu ne donne rien"
	)

	# Une classe cobaye dont le tableau à elle est volontairement faux : si la classe lit la table
	# pré-réglée, c'est bien ELLE qui répond.
	var nom_essai: String = noms[0]
	var attendue := GameConstants.get_table_xp_prereglee(nom_essai)
	var def_classe := DefinitionClasse.new()
	def_classe.xp_par_niveau = [0, 1] as Array[int]
	def_classe.xp_table_prereglee = nom_essai
	_egal(def_classe.get_table_xp(), attendue, "La table pré-réglée nommée est celle que la classe emploie")
	_egal(def_classe.get_xp_requis(2), attendue[1], "…et le palier du niveau 2 est le sien")
	for niveau in range(2, attendue.size() + 1):
		_egal(
			def_classe.get_xp_requis(niveau),
			attendue[niveau - 1],
			"…niveau %d : le chiffre de la table pré-réglée" % niveau
		)

	# La courbe PROLONGE la table pré-réglée depuis son dernier palier (et non depuis D2).
	def_classe.xp_courbe_d2 = 100000
	def_classe.xp_courbe_d3 = 1.0
	def_classe.xp_courbe_d4 = 0.0
	def_classe.xp_courbe_style = GameConstants.XpCourbeStyle.LINEAIRE
	var dernier := attendue[attendue.size() - 1]
	_egal(def_classe.xp_de_la_courbe(attendue.size()), dernier, "Le dernier palier de la table est l'ancre")
	_verifier(
		def_classe.get_xp_requis(attendue.size() + 1) > dernier,
		"Au-delà de la table, la courbe continue depuis son dernier palier"
	)

	# Nom inconnu ou vide : la classe retombe sur SON tableau, sans rien perdre.
	def_classe.xp_table_prereglee = "nom_qui_n_existe_pas"
	_egal(def_classe.get_table_xp(), def_classe.xp_par_niveau, "Nom inconnu : le tableau de la classe reprend la main")
	def_classe.xp_table_prereglee = ""
	_egal(def_classe.get_table_xp(), def_classe.xp_par_niveau, "Vide : le tableau de la classe est la table")

	_fin("Chaque table pré-réglée monte, et une classe qui la nomme la lit à la place de son tableau")


## ==============================================================================
## 6. LES STYLES DE COURBE : LE MÊME TRIO D2/D3/D4, LU DE PLUSIEURS FAÇONS
## ==============================================================================

func _classe_du_style(style: GameConstants.XpCourbeStyle, d2: int, d3: float, d4: float) -> DefinitionClasse:
	var def_classe := _classe(d2, d3, d4)
	def_classe.xp_courbe_style = style
	def_classe.xp_par_niveau.clear()
	return def_classe


func test_chaque_style_donne_sa_courbe() -> void:
	_debut("Chaque style de courbe calcule ses paliers avec le même trio D2/D3/D4")

	# Le style par défaut est la formule du classeur : les tests 1 à 4 ci-dessus le prouvent.
	_egal(
		DefinitionClasse.new().xp_courbe_style,
		GameConstants.XpCourbeStyle.FEUILLE,
		"La feuille reste le style par défaut"
	)

	for style in GameConstants.XpCourbeStyle.values():
		var courbe := _classe_du_style(style, 100, 1.0, 0.0)
		_egal(courbe.get_xp_requis(2), 100, "Style %d : sans table, le niveau 2 reste D2" % style)
		var precedent := courbe.get_xp_requis(2)
		var monte := true
		for niveau in range(3, 41):
			var palier := courbe.get_xp_requis(niveau)
			if palier <= precedent:
				monte = false
			precedent = palier
		_verifier(monte, "Style %d : les paliers montent strictement" % style)

		# D2 = 0 : pas de courbe, quel que soit le style.
		var eteinte := _classe_du_style(style, 0, 1.0, 0.0)
		eteinte.xp_par_niveau = [0, 300, 900] as Array[int]
		_egal(eteinte.a_une_courbe_xp(), false, "Style %d : D2 = 0 éteint la courbe" % style)
		_egal(eteinte.get_xp_requis(9), 900, "Style %d : sans courbe, le dernier palier de la table tient" % style)

		# La courbe prolonge la table : son ancre est le dernier palier ÉCRIT.
		var prolongee := _classe_du_style(style, 100, 1.0, 0.0)
		prolongee.xp_par_niveau = [0, 300, 900] as Array[int]
		_egal(prolongee.xp_de_la_courbe(3), 900, "Style %d : le dernier palier de la table est l'ancre" % style)
		_verifier(prolongee.get_xp_requis(4) > 900, "Style %d : la courbe prolonge la table" % style)

		# Un réglage absurde ne fait jamais redescendre un palier.
		var folle := _classe_du_style(style, 100, -1.0, -1.0)
		var avant := folle.get_xp_requis(2)
		var stable := true
		for niveau in range(3, 30):
			var palier := folle.get_xp_requis(niveau)
			if palier < avant:
				stable = false
			avant = palier
		_verifier(stable, "Style %d : un réglage absurde ne fait pas redescendre un palier" % style)

	# Les styles ne lisent pas D3/D4 de la même façon : chacun a SA formule, vérifiée ici sur des
	# réglages choisis (les chiffres suivent la formule documentée dans GameConstants.XpCourbeStyle).
	var lineaire := _classe_du_style(GameConstants.XpCourbeStyle.LINEAIRE, 100, 1.0, 25.0)
	# pas = ARRONDI(100 × 1 + 25) = 125 : 100, 225, 350
	_egal(lineaire.get_xp_requis(3), 225, "LINEAIRE : un pas constant s'ajoute à chaque niveau")
	_egal(lineaire.get_xp_requis(4), 350, "…autant par niveau")

	var quadratique := _classe_du_style(GameConstants.XpCourbeStyle.POLYNOMIALE, 100, 2.0, 0.0)
	# forme(n) = (n−1)² : 1, 4, 9 → 100, 400, 900
	_egal(quadratique.get_xp_requis(3), 400, "POLYNOMIALE : le palier suit la puissance D3")
	_egal(quadratique.get_xp_requis(4), 900, "…du carré des niveaux")

	var geometrique := _classe_du_style(GameConstants.XpCourbeStyle.GEOMETRIQUE, 100, 0.5, 0.0)
	# forme(n) = 1,5^(n−2) : 100, 150, 225, 337,5 → 338
	_egal(geometrique.get_xp_requis(3), 150, "GEOMETRIQUE : le palier suit le taux D3")
	_egal(geometrique.get_xp_requis(4), 225, "…un pourcentage par niveau")
	_egal(geometrique.get_xp_requis(5), 338, "…arrondi comme le reste (337,5 monte)")

	# Un D4 d'accélération creuse l'écart entre les paliers GEOMETRIQUE sans changer le premier pas.
	var accelere := _classe_du_style(GameConstants.XpCourbeStyle.GEOMETRIQUE, 100, 0.5, 0.25)
	_egal(accelere.get_xp_requis(3), 150, "GEOMETRIQUE : D4 ne joue pas avant le niveau 4")
	_egal(accelere.get_xp_requis(4), 263, "…puis accélère le taux (100 × 1,5 × 1,75 = 262,5 → 263)")

	_fin("Chaque style de courbe calcule ses paliers avec le même trio D2/D3/D4")
