extends Node

## LA FEUILLE DE PERSONNAGE EN SRPG (21 déc. 2026).
##
## Ce que l'auteur a demandé, et que ce fichier vérifie : « enlever "attaque" » (le nombre d'attaques),
## « renommer charge en "inventaire" et mettre une valeur maxi d'inventaire à 6 », « pas de système de
## fatigue ni de charge, juste une limite d'objets », les réserves si > 0, l'XP, « les 4 valeurs dérivées
## comme elles sont écrites déjà pour le d100 », et les caractéristiques sous les sigles FOR, DEF, SKL,
## SPD, MAG, RES.
##
## ⚠️⚠️ AUCUNE DONNÉE N'EST RECOPIÉE ICI : la limite du sac se lit dans GameConstants.INVENTAIRE_MAX_SRPG,
## les sigles dans GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME, les caractéristiques dans
## get_stats_du_systeme. Ce fichier vérifie le MÉCANISME — le SRPG prend la branche du d100, sauf là où
## l'auteur a dit non — jamais les valeurs : elles sont amenées à changer.
##
## ⚠️ LE SYSTÈME EST POSÉ POUR LE TEST (GameState.systeme_de_regles) et REMIS après : une partie ne change
## pas de système en cours de route, mais un test, si — c'est exactement ce que les tables par système
## doivent supporter (voir Charge, qui reconstruit ses paliers quand le système change).

## ⚠️⚠️ LE FICHIER D'OPTIONS EST REDIRIGÉ : la méthode de création est un réglage du JOUEUR, et il passe
## avant ce que la configuration annonce. Même précaution que les autres suites — sans elle, ce fichier
## dépendrait de ce que l'auteur a choisi dans son menu.
const CHEMIN_OPTIONS_DU_TEST: String = "user://sauvegardes_test/options_creation.cfg"

var echecs: Array[String] = []
var _systeme_du_depart: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	_systeme_du_depart = GameState.get_systeme_de_regles()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	GameState.systeme_de_regles = _systeme_du_depart
	Options.chemin = Options.CHEMIN_DEFAUT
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


## ⭐⭐⭐ LE SAC EST PLUS PLEIN QUE LA LIMITE, À DESSEIN : c'est ce qui prouve que le SRPG ne cloue personne
## sur place. Le nombre d'objets vient de la constante, jamais d'un « 6 » écrit ici.
func _un_heros() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Héros du SRPG"
	perso.pv_max = 24
	perso.pv_actuels = 24
	perso.force = 9
	perso.constitution = 8
	perso.agilite = 7
	perso.dexterite = 6
	perso.intelligence = 3
	perso.mental = 4
	perso.chance = 5
	for i in GameConstants.INVENTAIRE_MAX_SRPG + 3:
		var item := FicheItem.new()
		item.nom = "Objet %d" % i
		item.poids = 1.0
		perso.inventaire.append(item)
	return perso


func _une_fiche(perso: FicheEntite) -> PopupFichePerso:
	var fiche: PopupFichePerso = (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	return fiche


func _lacher(fiche: PopupFichePerso) -> void:
	remove_child(fiche)
	fiche.free()


## ==============================================================================
## 1. LES SIGLES
## ==============================================================================

func test_les_sigles_du_srpg() -> void:
	_debut("Le SRPG écrit les mêmes clés avec les sigles de son jeu")

	var srpg: Dictionary = GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME.get(
		GameConstants.SystemeRegles.SRPG, {}
	)
	for cle in GameConstants.get_stats_du_systeme(GameConstants.SystemeRegles.SRPG):
		_verifier(srpg.has(cle), "Le SRPG donne un sigle à « %s »" % cle)
		_egal(
			GameConstants.get_abrege_stat(cle, GameConstants.SystemeRegles.SRPG),
			str(srpg.get(cle, "")),
			"Le sigle SRPG de « %s »" % cle
		)

	# ⚠️⚠️ LES DEUX AUTRES SYSTÈMES NE BOUGENT PAS, ET C'EST TOUT L'INTÉRÊT D'UNE TABLE PAR SYSTÈME : un
	# système muet (-1, « je ne me prononce pas ») rend exactement ce qu'il rendait avant.
	for cle in GameConstants.CARACTERISTIQUES:
		_egal(
			GameConstants.get_abrege_stat(cle),
			str(GameConstants.ABREVIATIONS_STATS.get(cle, cle)),
			"Sans système, « %s » garde son sigle" % cle
		)
	_egal(
		GameConstants.get_abrege_stat("constitution", GameConstants.SystemeRegles.D100),
		GameConstants.get_abrege_stat("constitution"),
		"Le d100 garde les sigles du moteur"
	)

	_fin("Le SRPG écrit les mêmes clés avec les sigles de son jeu")


## ==============================================================================
## 2. NI FATIGUE NI CHARGE
## ==============================================================================

func test_le_srpg_ignore_fatigue_et_charge() -> void:
	_debut("Le SRPG n'a ni fatigue ni charge — il compte ses objets")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_verifier(Fatigue.est_geree(), "La fatigue est gérée en d20")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_verifier(not Fatigue.est_geree(), "Le d100 l'ignore (inchangé)")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	_verifier(not Fatigue.est_geree(), "Le SRPG l'ignore aussi")

	var perso := _un_heros()
	_egal(Charge.get_seuil(perso), 0.0, "Aucune limite d'encombrement en SRPG")
	_egal(Charge.get_seuil_surcharge(perso), 0.0, "Aucune surcharge en SRPG")
	_egal(Charge.get_paliers().size(), 1, "Un seul palier : aucun malus ne peut en sortir")
	var palier := Charge.get_palier(perso)
	_verifier(palier.effets.is_empty(), "Aucun malus, même le sac plein au-delà de la limite")
	_verifier(not palier.bloque_le_pas, "Et il ne cloue personne sur place")

	# ⭐ LE COMPTE, LUI, RESTE : c'est ce que la fiche affiche, et c'est à lui que la limite d'objets
	# s'accroche (voir GameConstants.INVENTAIRE_MAX_SRPG).
	_egal(int(Charge.get_charge(perso)), perso.inventaire.size(), "On compte les objets du sac")
	_verifier(
		Charge.get_texte(perso).contains("%d / %d" % [
			perso.inventaire.size(), GameConstants.INVENTAIRE_MAX_SRPG
		]),
		"Le texte du sac dit « portés / limite »"
	)

	_fin("Le SRPG n'a ni fatigue ni charge — il compte ses objets")


## ==============================================================================
## 3. LA FEUILLE ELLE-MÊME
## ==============================================================================

func test_la_feuille_srpg() -> void:
	_debut("La feuille du SRPG : plus d'attaques, un inventaire, les dérivées du d100")

	var perso := _un_heros()

	# ⭐⭐⭐ LE TÉMOIN D'ABORD : la fiche du d100, celle d'AVANT. « Une ligne a disparu » ne veut rien dire
	# sans elle — et c'est aussi ce qui prouve que le SRPG prend la même branche, moins ce qu'il refuse.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var en_d100 := _une_fiche(perso)
	var texte_d100 := en_d100._texte_onglet_caracteristiques()
	_verifier(texte_d100.contains("Charge :"), "En d100, la charge est là (témoin)")
	_verifier(texte_d100.contains("Attaques :"), "En d100, le nombre d'attaques est là (témoin)")
	_lacher(en_d100)

	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	var en_srpg := _une_fiche(perso)
	var texte := en_srpg._texte_onglet_caracteristiques()

	# 1. « enlever "attaque" (le nombre d'attaques) »
	_verifier(not texte.contains("Attaques :"), "Le nombre d'attaques a disparu")
	# ⚠️ LA DISPARITION NE DOIT PAS EMPORTER CE QUI TOUCHE : « Att : 9 » — les quatre valeurs dérivées —
	# reste là, comme en d100, puisque l'auteur demande les deux dans la même phrase.
	_verifier(texte.contains("Att :"), "Mais les quatre valeurs dérivées restent (Att…)")
	_verifier(texte.contains("Mdf :"), "…jusqu'à Mdf")

	# 2. « renommer charge en "inventaire" et mettre une valeur maxi d'inventaire à 6 »
	_verifier(not texte.contains("Charge :"), "Plus de charge en SRPG")
	_verifier(texte.contains("Inventaire : "), "L'inventaire a remplacé la charge")
	# ⚠️ LES DEUX ENSEMBLES SE VÉRIFIENT SÉPARÉMENT : au-delà de la limite, la ligne est ENCADRÉE de
	# balises de couleur (rouge), et « 9 / 6 » n'est alors plus collé au mot — un `contains` sur la phrase
	# entière dirait « disparu » là où la ligne est justement celle qu'on veut lire.
	_verifier(
		texte.contains("%d / %d" % [perso.inventaire.size(), GameConstants.INVENTAIRE_MAX_SRPG]),
		"…et elle dit ce qu'il porte et ce qu'il peut porter"
	)
	# ⭐ LE SAC EST AU-DESSUS DE LA LIMITE, À DESSEIN (voir _un_heros) : c'est le seul cas qui demande un
	# geste, et c'est donc le seul qui se colore.
	_verifier(texte.contains("[color=#"), "Un sac au-delà de la limite se signale en couleur")

	# 3. « pas de système de fatigue » : la ligne s'en va d'elle-même (voir Fatigue.est_geree).
	_verifier(not texte.contains("Fatigue :"), "Plus de fatigue non plus")
	# 4. ⚠️ SR / PEN / DR / ER sont des défenses du d20 : le SRPG, qui descend du d100, n'en a pas — les
	# afficher donnerait quatre lignes à zéro.
	_verifier(not texte.contains("SR :"), "Ni les résistances de sorts du d20")

	# 5. Les caractéristiques, sous les sigles de son jeu (« FOR : 9 »).
	for entree in PopupFichePerso.get_caracteristiques_affichees():
		_verifier(texte.contains("%s :" % entree[0]), "La ligne « %s » est là" % entree[0])
	# ⚠️ LA CHANCE EST ÉCARTÉE, SUR SA LISTE À LUI (FOR, DEF, SKL, SPD, MAG, RES). Le test le dit pour que
	# la décision reste visible : elle EXISTE dans le système, ses règles s'en servent (voir
	# ReglesStrategiques) — c'est un affichage, pas une caractéristique en trop.
	_verifier(not texte.contains("CHA :"), "Et la Chance n'y est pas (la liste s'arrête à RES)")

	_lacher(en_srpg)
	_fin("La feuille du SRPG : plus d'attaques, un inventaire, les dérivées du d100")
