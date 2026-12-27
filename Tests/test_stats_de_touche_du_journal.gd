extends Node

## ⭐⭐⭐⭐⭐ LA TOUCHE NOMME LA STATISTIQUE QU'ELLE A JUGÉE (5 janv. 2027).
##
## Retour de l'auteur : « Regarde le journal dans le log en d100 j'ai encore des affichages buggés pour les
## personnages (pas les monstres) il indique att def pour la touche alors que c'est dextérité agilité mais les
## valeurs en revanche semblent bonnes juste les labels des stats ».
##
## ⚠️⚠️ LA CAUSE, ET ELLE EXPLIQUE POURQUOI LES VALEURS ÉTAIENT JUSTES : la règle d100 lisait bien la colonne que le
## pouvoir déclare (`ParametresD100.stat_attaque` / `.stat_defense`) — la Dextérité contre l'Agilité pour une attaque
## de base, donc pour TOUS LES PERSONNAGES (voir `ReglesD100.parametres_de_l_attaque_de_base`) —, mais le journal
## écrivait les deux mots fixes de `GameConstants.get_nom_attaque`/`get_nom_defense` (« Att »/« Déf » en d100). Ces
## mots ne disent la vérité que des DÉRIVÉES du classeur : c'est pourquoi les monstres, dont les pouvoirs déclarent
## « attaque » contre « defense », affichaient juste.
##
## ⭐⭐⭐ LA CORRECTION VIT DANS LA COUCHE, comme les dégâts : le résultat du coup porte désormais les deux clés que
## la règle a lues (`ResultatAttaque.stat_attaque` / `stat_defense`), et le journal les NOMME — il ne devine rien.
## Une seule porte traduit une clé en mot : `GameConstants.get_nom_de_la_stat_de_touche`.
##
## ⚠️⚠️ AUCUN DÉ N'EST LANCÉ ICI QUAND CELA N'EST PAS NÉCESSAIRE, et l'essai ne recopie AUCUN mot : il lit le
## vocabulaire du catalogue (`NOMS_CARACTERISTIQUES`, `STATS_DERIVEES_D100`, `get_nom_attaque`/`get_nom_defense`),
## comme le font les écrans. Changer un mot dans GameConstants suit donc ici sans que ce fichier bouge.
## ⚠️ Rien n'est sauvé, et rien n'est ouvert du catalogue : les fiches sont montées ici.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (leçon du fichier voisin) : un essai qui pose un autre système
	# et se fait interrompre ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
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


func _une_fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Un coup déjà résolu, pour éprouver le VOCABULAIRE sans lancer un seul dé : c'est la présentation seule qu'on
## mesure ici (la règle a la sienne, `test_le_coup_nomme_les_stats_qu_il_a_lues` plus bas).
func _un_coup(jouee: GameConstants.SystemeRegles, jet: int, attaque: int, defense: int) -> ResultatAttaque:
	GameState.systeme_de_regles = jouee
	var coup := ResultatAttaque.new()
	coup.jet = jet
	coup.attaque = attaque
	coup.defense = defense
	coup.issue = ResultatAttaque.Issue.TOUCHE
	return coup


## ==============================================================================
## 1. LE MOT D'UNE STATISTIQUE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA PORTE UNIQUE de ce mot, éprouvée par ses DEUX familles : une CARACTÉRISTIQUE se dit en toutes lettres
## (c'est ce que l'auteur veut lire, « dextérité agilité »), une DÉRIVÉE du classeur garde son abrégé (et donc la
## ligne d'hier pour les monstres).
##
## ⚠️⚠️ LES DEUX BOUCLES PARCOURENT LES TABLES DU CATALOGUE : ajouter une caractéristique ou changer un abrégé suit
## ici tout seul. Recopier « Dextérité » aurait figé l'essai sur une donnée que l'auteur édite.
func test_le_mot_d_une_statistique() -> void:
	_debut("Une caractéristique se dit en toutes lettres, une dérivée garde son abrégé")

	for cle in GameConstants.NOMS_CARACTERISTIQUES:
		_egal(
			GameConstants.get_nom_de_la_stat_de_touche(cle),
			GameConstants.get_nom_caracteristique(cle),
			"La caractéristique « %s » se dit en toutes lettres" % cle
		)
	_verifier(
		GameConstants.get_nom_de_la_stat_de_touche("dexterite")
			== GameConstants.get_nom_caracteristique("dexterite"),
		"…la Dextérité d'une attaque de personnage comprise"
	)

	for cle in GameConstants.STATS_DERIVEES_D100:
		_egal(
			GameConstants.get_nom_de_la_stat_de_touche(cle),
			GameConstants.get_abrege_stat_derivee(cle),
			"La dérivée « %s » garde l'abrégé du classeur" % cle
		)

	# ⚠️ CE QUI NE DIT RIEN : l'appelant garde alors ses mots de toujours, jamais un mot vide à l'écran.
	_egal(GameConstants.get_nom_de_la_stat_de_touche(""), "", "Une clé vide ne dit rien")
	_egal(GameConstants.get_nom_de_la_stat_de_touche("   "), "", "…pas plus qu'une clé blanche")
	_egal(GameConstants.get_nom_de_la_stat_de_touche("aucun"), "", "…ni le « Nul » du classeur")

	_fin("Une caractéristique se dit en toutes lettres, une dérivée garde son abrégé")


## ==============================================================================
## 2. LA LIGNE DU JOURNAL
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE CŒUR DU DÉFAUT RAPPORTÉ : une attaque de personnage (Dextérité contre Agilité) doit NOMMER ses deux
## statistiques, là où le journal écrivait « Att » et « Déf ».
##
## ⚠️⚠️ ET LES TROIS CAS QUI NE DOIVENT PAS BOUGER SONT ÉPROUVÉS ENSEMBLE : une clé muette (un rapport d'hier, un
## système qui ne se prononce pas), une dérivée du classeur (les monstres) et le d20 entier gardent la ligne exacte
## d'avant. Un essai qui n'éprouverait que le cas corrigé laisserait passer une régression sur les trois autres.
func test_la_ligne_du_journal_suit_la_statistique() -> void:
	_debut("La ligne du journal nomme la statistique qui a jugé le coup")

	# --- 1. LE DÉFAUT : un résultat sans clé garde les mots du système ------------------------------------------
	var muet := _un_coup(GameConstants.SystemeRegles.D100, 43, 42, 30)
	var ligne_muette := JournalDeCombat.chiffres_du_coup(muet, "42")
	_verifier(
		ligne_muette.contains(GameConstants.get_nom_attaque()),
		"Un résultat sans clé garde l'étiquette du système (« %s »)" % ligne_muette
	)
	_verifier(
		ligne_muette.contains(GameConstants.get_nom_defense()),
		"…sa défense aussi (« %s »)" % ligne_muette
	)

	# --- 2. UNE ATTAQUE DE PERSONNAGE : ce sont les deux caractéristiques qui se lisent -------------------------
	var de_personnage := _un_coup(GameConstants.SystemeRegles.D100, 43, 42, 30)
	de_personnage.stat_attaque = "dexterite"
	de_personnage.stat_defense = "agilite"
	var ligne := JournalDeCombat.chiffres_du_coup(de_personnage, "42")
	_verifier(
		ligne.contains(GameConstants.get_nom_caracteristique("dexterite")),
		"Une attaque de personnage nomme sa statistique d'attaque (« %s »)" % ligne
	)
	_verifier(
		ligne.contains(GameConstants.get_nom_caracteristique("agilite")),
		"…et celle qui la défend (« %s »)" % ligne
	)

	# --- 3. UNE DÉRIVÉE DU CLASSEUR (les monstres) : la ligne ne bouge pas d'un caractère -----------------------
	var une_derivee := ""
	for cle in GameConstants.STATS_DERIVEES_D100:
		une_derivee = cle
		break
	var de_derivee := _un_coup(GameConstants.SystemeRegles.D100, 43, 42, 30)
	de_derivee.stat_attaque = une_derivee
	de_derivee.stat_defense = une_derivee
	var ligne_derivee := JournalDeCombat.chiffres_du_coup(de_derivee, "42")
	_verifier(
		ligne_derivee.contains(GameConstants.get_abrege_stat_derivee(une_derivee)),
		"Une dérivée garde l'abrégé du classeur (« %s »)" % ligne_derivee
	)

	# --- 4. LE d20 : ses résultats ne portent aucune clé, sa ligne est celle d'hier ------------------------------
	var en_d20 := _un_coup(GameConstants.SystemeRegles.D20, 16, 8, 14)
	var ligne_d20 := JournalDeCombat.chiffres_du_coup(en_d20, "+8")
	_verifier(
		ligne_d20.contains(GameConstants.get_nom_attaque()),
		"Le d20 garde son étiquette d'attaque (« %s »)" % ligne_d20
	)
	_verifier(
		ligne_d20.contains(GameConstants.get_nom_defense()),
		"…et sa classe d'armure (« %s »)" % ligne_d20
	)

	_fin("La ligne du journal nomme la statistique qui a jugé le coup")


## ==============================================================================
## 3. LA RÈGLE DIT ELLE-MÊME CE QU'ELLE A LU
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MAILLON QUI POURRAIT CASSER EN SILENCE : le journal sait nommer une statistique, mais si la RÈGLE
## oubliait de la lui donner, la ligne retomberait sur « Att »/« Déf » sans que personne ne le voie — c'est
## exactement le défaut rapporté, remis en place par une autre porte.
##
## ⚠️⚠️ ON N'ÉPROUVE AUCUN RÉSULTAT DE COUP (le dé est un vrai dé, non semé) : seulement les DEUX NOMS, qui sont
## vrais à tous les coups. Et l'attendu se LIT dans la règle (`parametres_de_l_attaque_de_base`), jamais recopié :
## c'est l'auteur qui décide sur quelles caractéristiques une attaque de personnage se joue.
func test_le_coup_nomme_les_stats_qu_il_a_lues() -> void:
	_debut("Le coup d100 nomme les deux statistiques qu'il a réellement lues")

	var regles := ReglesD100.new()
	var attaquant := _une_fiche("L'attaquant", 30)
	var cible := _une_fiche("La cible", 30)
	var coup := regles.resoudre_attaque(attaquant, cible)

	var params := ReglesD100.parametres_de_l_attaque_de_base()
	_egal(
		coup.stat_attaque, params.stat_attaque,
		"L'attaque de base (donc celle de tous les personnages) nomme sa statistique"
	)
	_egal(coup.stat_defense, params.stat_defense, "…et celle de la défense")
	_verifier(
		not coup.stat_attaque.is_empty() and not coup.stat_defense.is_empty(),
		"…sans jamais les laisser vides : c'est ce vide qui faisait réécrire « Att » au journal"
	)

	# ET LA LIGNE QUI EN SORT dit bien ces deux-là : c'est le défaut rapporté, bout à bout.
	var ligne := JournalDeCombat.chiffres_du_coup(coup, regles.texte_attaque(attaquant))
	_verifier(
		ligne.contains(GameConstants.get_nom_caracteristique(params.stat_attaque)),
		"La ligne du journal les nomme (« %s »)" % ligne
	)

	_fin("Le coup d100 nomme les deux statistiques qu'il a réellement lues")
