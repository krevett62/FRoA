extends Node

## LES NOMS DES QUATRE STATISTIQUES DÉRIVÉES, SYSTÈME PAR SYSTÈME.
##
## Demande de l'auteur (24 déc. 2026) : « tu peux les séparer pour le d100 et le SRPG ? » — les mêmes quatre
## dérivées (attaque, magie, defense, mdf) ne se lisent pas pareil selon le jeu qu'on joue :
##
##   • le d100 dit « Défense magique » ;
##   • le SRPG dit « Résistance », et « Defense » pour ce qui vient de la Constitution — les mots de son jeu
##     (voir NOMS_DE_CARACTERISTIQUE_PAR_SYSTEME, où vivent les mêmes décisions).
##
## ⚠️⚠️ CE FICHIER NE RECOPIE AUCUN LIBELLÉ. Il demande à la table du système ce qu'elle dit, puis vérifie que
## c'est bien ELLE qu'on lit : c'est le MÉCANISME qu'on garde ici, pas les mots — l'auteur les change quand il
## veut (« les data sont amenées à évoluer »), et ce fichier ne doit pas tomber pour autant. Les libellés
## eux-mêmes se lisent dans Engine/utils/constants.gd.
##
## ⚠️ Le système est celui de la PARTIE (`GameState.systeme_de_regles`, comme le lit `get_nom_defense`) : ces
## essais le posent donc l'un après l'autre ET LE RENDENT en sortant — les fichiers d'essai partagent leur
## processus, laisser le SRPG derrière ferait relire les suivants dans ce système-là.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST (mêmes noms que les autres fichiers d'essai du projet)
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


## La table de mots d'un système — c'est elle qu'on interroge, jamais un libellé écrit ici.
func _table_de_mots(systeme: GameConstants.SystemeRegles) -> Dictionary:
	if systeme == GameConstants.SystemeRegles.SRPG:
		return GameConstants.NOMS_STATS_DERIVEES_SRPG
	return GameConstants.NOMS_STATS_DERIVEES_D100


## ==============================================================================
## 1. CHAQUE SYSTÈME LIT SES PROPRES MOTS
## ==============================================================================

func test_chaque_systeme_lit_ses_propres_mots() -> void:
	_debut("Le d100 et le SRPG disent les quatre dérivées, chacun à sa façon")

	var systeme_du_projet: GameConstants.SystemeRegles = GameState.systeme_de_regles

	for systeme: GameConstants.SystemeRegles in [
		GameConstants.SystemeRegles.D100, GameConstants.SystemeRegles.SRPG
	]:
		GameState.systeme_de_regles = systeme
		var mots: Dictionary = _table_de_mots(systeme)
		_verifier(not mots.is_empty(), "Le système %d a bien des mots" % systeme)
		for cle: String in mots:
			_egal(
				GameConstants.get_nom_stat_derivee(cle), str(mots[cle]),
				"« %s » se lit avec les mots du système %d" % [cle, systeme]
			)

		# Et l'autre table ne dit pas exactement la même chose, sinon la séparation ne servirait à rien.
		var autre: Dictionary = _table_de_mots(
			GameConstants.SystemeRegles.SRPG
			if systeme == GameConstants.SystemeRegles.D100
			else GameConstants.SystemeRegles.D100
		)
		var different_quelque_part: bool = false
		for cle: String in mots:
			if autre.get(cle, "") != mots[cle]:
				different_quelque_part = true
		_verifier(
			different_quelque_part,
			"Le système %d nomme au moins une dérivée autrement que l'autre système" % systeme
		)

	GameState.systeme_de_regles = systeme_du_projet
	_fin("Le d100 et le SRPG disent les quatre dérivées, chacun à sa façon")


## ==============================================================================
## 2. LES DEUX TABLES PARLENT DES MÊMES DÉRIVÉES
## ==============================================================================

func test_les_deux_tables_parlent_des_memes_derivees() -> void:
	_debut("Séparer les mots n'a pas changé LESQUELLES on nomme")

	var cles_du_d100: Array = GameConstants.NOMS_STATS_DERIVEES_D100.keys()
	cles_du_d100.sort()
	var cles_du_srpg: Array = GameConstants.NOMS_STATS_DERIVEES_SRPG.keys()
	cles_du_srpg.sort()
	var cles_derivees: Array = GameConstants.STATS_DERIVEES_D100.keys()
	cles_derivees.sort()

	_egal(cles_du_srpg, cles_du_d100, "Le SRPG parle des mêmes quatre dérivées que le d100")
	_egal(cles_du_d100, cles_derivees, "… et ce sont exactement celles que le d100 dérive")

	# Un mot par clé, et il n'est jamais vide : une table à trous afficherait « mdf » à l'écran.
	for systeme: GameConstants.SystemeRegles in [
		GameConstants.SystemeRegles.D100, GameConstants.SystemeRegles.SRPG
	]:
		for cle: String in _table_de_mots(systeme):
			_verifier(
				not str(_table_de_mots(systeme)[cle]).is_empty(),
				"Le système %d nomme « %s » (jamais un mot vide)" % [systeme, cle]
			)

	_fin("Séparer les mots n'a pas changé LESQUELLES on nomme")


## ==============================================================================
## 3. UNE CLÉ INCONNUE SE REND TELLE QUELLE, DANS LES DEUX SYSTÈMES
## ==============================================================================

func test_une_cle_inconnue_se_rend_telle_quelle() -> void:
	_debut("Un nom qu'on ne connaît pas s'affiche quand même")

	var systeme_du_projet: GameConstants.SystemeRegles = GameState.systeme_de_regles

	for systeme: GameConstants.SystemeRegles in [
		GameConstants.SystemeRegles.D100, GameConstants.SystemeRegles.SRPG
	]:
		GameState.systeme_de_regles = systeme
		_egal(
			GameConstants.get_nom_stat_derivee("inconnu"), "inconnu",
			"Un nom inconnu se rend tel quel en système %d" % systeme
		)
		_egal(
			GameConstants.get_abrege_stat_derivee("inconnu"), "inconnu",
			"…et son abrégé aussi"
		)

	GameState.systeme_de_regles = systeme_du_projet
	_fin("Un nom qu'on ne connaît pas s'affiche quand même")


## ==============================================================================
## 4. LES ABRÉGÉS SUIVENT LA MÊME ROUTE QUE LES NOMS
## ==============================================================================

func test_les_abreges_suivent_leur_systeme() -> void:
	_debut("Chaque système a ses abrégés, et c'est bien les siens qu'on lit")

	var systeme_du_projet: GameConstants.SystemeRegles = GameState.systeme_de_regles

	for systeme: GameConstants.SystemeRegles in [
		GameConstants.SystemeRegles.D100, GameConstants.SystemeRegles.SRPG
	]:
		GameState.systeme_de_regles = systeme
		var abreges: Dictionary = _abreges_de(systeme)
		_verifier(not abreges.is_empty(), "Le système %d a bien ses abrégés" % systeme)
		for cle: String in abreges:
			_egal(
				GameConstants.get_abrege_stat_derivee(cle), str(abreges[cle]),
				"L'abrégé de « %s » en système %d" % [cle, systeme]
			)
			_verifier(
				not str(abreges[cle]).is_empty(), "« %s » a un abrégé (jamais un mot vide)" % cle
			)

	# Les abrégés parlent des MÊMES quatre dérivées que les noms : ranger les uns n'a pas dû déplacer les autres.
	var cles_des_abreges: Array = GameConstants.ABREVIATIONS_STATS_DERIVEES_D100.keys()
	cles_des_abreges.sort()
	var cles_des_noms: Array = GameConstants.NOMS_STATS_DERIVEES_D100.keys()
	cles_des_noms.sort()
	_egal(cles_des_abreges, cles_des_noms, "Les abrégés couvrent exactement les mêmes dérivées que les noms")

	GameState.systeme_de_regles = systeme_du_projet
	_fin("Chaque système a ses abrégés, et c'est bien les siens qu'on lit")


## La table d'abrégés d'un système — c'est elle qu'on interroge, jamais un sigle écrit ici.
func _abreges_de(systeme: GameConstants.SystemeRegles) -> Dictionary:
	if systeme == GameConstants.SystemeRegles.SRPG:
		return GameConstants.ABREVIATIONS_STATS_DERIVEES_SRPG
	return GameConstants.ABREVIATIONS_STATS_DERIVEES_D100
