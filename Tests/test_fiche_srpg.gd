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
## les sigles dans GameConstants.ABREVIATIONS_STATS_PAR_SYSTEME, ceux des quatre dérivées dans
## GameConstants.ABREVIATIONS_STATS_DERIVEES_D100 / _SRPG et ceux des six valeurs de combat dans
## GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG (25 déc. 2026 : ces deux-là sont nées pour que l'auteur puisse
## changer ses sigles sans toucher ni l'affichage ni ce fichier), les caractéristiques dans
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
## Les sauvegardes de l'auteur, mises de côté le temps de l'essai (voir _debut) : ce fichier n'écrit rien, mais la
## porte du sac qu'il éprouve en est capable quand elle accepte.
var _dossier_sauvegardes_du_depart: String = ""
var _slot_du_depart: int = 0


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	Options.chemin = CHEMIN_OPTIONS_DU_TEST
	# ⚠️⚠️ ON REDIRIGE AUSSI LES SAUVEGARDES, même si ce fichier ne sauvegarde pas : la porte du sac qu'on éprouve
	# (PopupFichePerso._prendre_de_la_bourse) appelle GameState.sauvegarder_partie() quand elle ACCEPTE, et une
	# erreur de montage ne doit jamais pouvoir toucher la partie de l'auteur. C'est la convention du projet.
	_dossier_sauvegardes_du_depart = GameState.dossier_sauvegardes
	_slot_du_depart = GameState.slot_actuel
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	_systeme_du_depart = GameState.get_systeme_de_regles()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	GameState.systeme_de_regles = _systeme_du_depart
	GameState.dossier_sauvegardes = _dossier_sauvegardes_du_depart
	GameState.slot_actuel = _slot_du_depart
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

	# ⭐ L'ARME TENUE : c'est ELLE qui porte le bonus de toucher de ce système (voir FicheItem.bonus_toucher), et
	# c'est le « + arme » de la formule de l'auteur. Une fiche qui l'oublierait annoncerait un PRE trop bas.
	var arme := FicheItem.new()
	arme.nom = "Hache de fer"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.poids = 3.0
	arme.bonus_toucher = 5
	# ⭐⭐⭐ L'ARME PORTE AUSSI SON CRITIQUE ET SA PRÉCISION MAGIQUE (21 déc. 2026, demande de l'auteur : « on ajoute
	# la valeur bonus_toucher ou bonus_critique de l'arme aux calculs PRE/CRT, il nous faudra ces variables pour
	# bonus_power sur les items »). Les trois sont donc exercés d'un coup, et la fiche doit les compter.
	arme.bonus_critique = 1
	arme.bonus_power = 3
	perso.equiper_item(arme)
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
	# ⚠️…ET LA RM, LA DIS ET LES SIX VALEURS DU SRPG N'Y SONT PAS : le d100 ne les a pas plus que l'inverse.
	_verifier(texte_d100.contains("RM :"), "En d100, la RM est là (témoin)")
	_verifier(texte_d100.contains("DIS :"), "En d100, la DIS est là (témoin)")
	# ⚠️⚠️ LES SIGLES SE LISENT DANS LE CATALOGUE, ils ne se recopient pas ici : c'est le MÉCANISME qu'on garde,
	# jamais les mots (l'en-tête de ce fichier le dit depuis sa première ligne). Changer un sigle dans
	# GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG suit donc ici, et inversement pour les caractéristiques.
	_verifier(
		not texte_d100.contains(
			"%s :" % GameConstants.get_sigle_valeur_de_combat("precision")
		),
		"En d100, pas de PRE"
	)
	_verifier(
		not texte_d100.contains(
			"%s :" % GameConstants.get_abrege_stat("chance", GameConstants.SystemeRegles.SRPG)
		),
		"En d100, pas de LCK (il n'a pas de Chance)"
	)
	_lacher(en_d100)

	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	var en_srpg := _une_fiche(perso)
	var texte := en_srpg._texte_onglet_caracteristiques()

	# 1. « enlever "attaque" (le nombre d'attaques) »
	_verifier(not texte.contains("Attaques :"), "Le nombre d'attaques a disparu")
	# ⚠️ LA DISPARITION NE DOIT PAS EMPORTER CE QUI TOUCHE : « Att : 9 » — les quatre valeurs dérivées —
	# reste là, comme en d100, puisque l'auteur demande les deux dans la même phrase.
	# ⚠️⚠️ ET LEURS SIGLES SE LISENT DANS LE CATALOGUE, comme les six valeurs plus bas : le SRPG a les SIENS
	# (l'auteur les a changés — ATT, PUI, PRT, RMP, voir ABREVIATIONS_STATS_DERIVEES_SRPG), et c'est la table qui
	# les dit, jamais ce fichier.
	_verifier(
		texte.contains("%s :" % GameConstants.get_abrege_stat_derivee("attaque")),
		"Mais les quatre valeurs dérivées restent (Att…)"
	)
	_verifier(
		texte.contains("%s :" % GameConstants.get_abrege_stat_derivee("mdf")),
		"…jusqu'à Mdf"
	)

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

	# 5. Les sept caractéristiques, sous les sigles de son jeu (« FOR : 9 » … « LCK : 5 »).
	for entree in PopupFichePerso.get_caracteristiques_affichees():
		_verifier(texte.contains("%s :" % entree[0]), "La ligne « %s » est là" % entree[0])
	# ⚠️ LA CHANCE EST LÀ, SOUS « LCK » (sa liste : FOR, DEF, SKL, SPD, MAG, RES, LCK) — et c'est le SYSTÈME qui
	# donne la liste et les sigles (voir GameConstants.STATS_SYSTEME_SRPG), pas cet écran.
	# ⚠️ ET SOUS SON SIGLE, qui se lit dans la table du système (ABREVIATIONS_STATS_PAR_SYSTEME), jamais recopié.
	_verifier(
		texte.contains("%s :" % GameConstants.get_abrege_stat("chance", GameConstants.SystemeRegles.SRPG)),
		"La Chance est là, sous son sigle SRPG"
	)

	# 6. Les six valeurs de combat, juste sous les caractéristiques (elles remplacent la RM et la DIS).
	# ⚠️⚠️ LEURS SIGLES SE LISENT DANS LE CATALOGUE, jamais recopiés ici : c'est le mécanisme qu'on garde, et
	# changer un sigle dans GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG doit suivre ici sans que ce fichier bouge.
	for cle in GameConstants.SIGLES_VALEURS_DE_COMBAT_SRPG:
		var sigle: String = "%s :" % GameConstants.get_sigle_valeur_de_combat(cle)
		_verifier(texte.contains(sigle), "La ligne « %s » est là" % sigle)

	# 7. ⚠️ LA RM, LA RM ÉTATS ET LA DIS SONT MASQUÉES (demande de l'auteur) : ce système juge la magie sur la
	# Résistance, pas sur un pourcentage de résistance.
	_verifier(not texte.contains("RM :"), "Plus de RM en SRPG")
	_verifier(not texte.contains("RM états :"), "Ni de RM états (même famille)")
	_verifier(not texte.contains("DIS :"), "Ni de DIS")

	_lacher(en_srpg)
	_fin("La feuille du SRPG : plus d'attaques, un inventaire, les dérivées du d100")


## ==============================================================================
## 4. LES SIX VALEURS DE COMBAT (PRE, ESQ, CRT, EVI, PWR, RFL)
## ==============================================================================

func test_les_six_valeurs_de_combat() -> void:
	_debut("Les six valeurs du SRPG sont les deux moitiés de ses formules de toucher")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	var attaquant := _un_heros()
	var cible := _un_heros()

	# ⚠️⚠️ LES FORMULES DE L'AUTEUR NE SONT PAS RECOPIÉES ICI COMME DES VALEURS : on vérifie qu'elles se
	# COMPOSENT bien comme il les a écrites, à partir de SES morceaux (skill, speed, magie, resistance, luck).
	# C'est le lien entre les six chiffres de la fiche et les deux formules du combat : c'est lui qui doit durer.
	_egal(ReglesStrategiques.precision(attaquant),
		2 * ReglesStrategiques.skill(attaquant) + ReglesStrategiques.luck(attaquant)
			+ ReglesStrategiques.bonus_de_toucher(attaquant),
		"PRE = 2·SKL + LCK + l'arme tenue")
	_egal(ReglesStrategiques.esquive(attaquant),
		2 * ReglesStrategiques.speed(attaquant) + ReglesStrategiques.luck(attaquant),
		"ESQ = 2·SPD + LCK")
	_egal(ReglesStrategiques.critique(attaquant),
		int(floor(float(ReglesStrategiques.skill(attaquant)) / 2.0)) + ReglesStrategiques.luck(attaquant)
			+ ReglesStrategiques.bonus_de_critique(attaquant),
		"CRT = 0,5·SKL + LCK + le critique de l'arme (demi arrondie vers le bas)")
	_egal(ReglesStrategiques.evitement(attaquant),
		int(floor(float(ReglesStrategiques.speed(attaquant)) / 2.0)) + ReglesStrategiques.luck(attaquant),
		"EVI = 0,5·SPD + LCK")
	_egal(ReglesStrategiques.puissance_magique(attaquant),
		2 * ReglesStrategiques.magie(attaquant) + ReglesStrategiques.luck(attaquant)
			+ ReglesStrategiques.bonus_de_puissance(attaquant),
		"PWR = 2·MAG + LCK + la précision magique de l'arme")
	_egal(ReglesStrategiques.reflet_magique(attaquant),
		2 * ReglesStrategiques.resistance(attaquant) + ReglesStrategiques.luck(attaquant),
		"RFL = 2·RES + LCK")

	# ⭐⭐⭐ ET LA PREUVE QUI COMPTE VRAIMENT : les six se recollent EXACTEMENT sur les formules du combat, avec
	# la base du jeu et le bonus de l'arme. C'est ce qui garantit qu'une fiche et un dé ne peuvent pas annoncer
	# deux choses différentes — le seul risque réel de tout cet affichage.
	_egal(ReglesStrategiques.chances_de_toucher(attaquant, cible,
			ReglesStrategiques.bonus_de_toucher(attaquant)),
		clampi(ReglesStrategiques.BASE_DE_TOUCHE + ReglesStrategiques.precision(attaquant)
			- ReglesStrategiques.esquive(cible), 0, 100),
		"PRE − ESQ recompose le toucher de l'arme")
	_egal(ReglesStrategiques.chances_de_toucher_du_pouvoir(attaquant, cible,
			ReglesStrategiques.bonus_de_puissance(attaquant)),
		clampi(ReglesStrategiques.BASE_DE_TOUCHE + ReglesStrategiques.puissance_magique(attaquant)
			- ReglesStrategiques.reflet_magique(cible), 0, 100),
		"PWR − RFL recompose le toucher d'un pouvoir")
	_egal(ReglesStrategiques.chances_de_critique(attaquant, cible,
			ReglesStrategiques.bonus_de_critique(attaquant)),
		clampi(ReglesStrategiques.critique(attaquant) - ReglesStrategiques.evitement(cible), 0, 100),
		"CRT − EVI recompose le critique")

	# ⚠️ ET LES CHIFFRES NE SONT PAS TOUS NULS, SANS QUOI LES TROIS ÉGALITÉS CI-DESSUS SERAIENT VIDES : le héros
	# porte une arme à bonus de toucher, justement pour que la part « + arme » de PRE soit exercée.
	_verifier(ReglesStrategiques.bonus_de_toucher(attaquant) > 0, "Le héros tient une arme qui touche mieux")
	_verifier(ReglesStrategiques.bonus_de_critique(attaquant) > 0, "…qui critique mieux…")
	_verifier(ReglesStrategiques.bonus_de_puissance(attaquant) > 0, "…et qui aide aussi ses sorts")
	_verifier(ReglesStrategiques.precision(attaquant) > ReglesStrategiques.esquive(cible) - 1,
		"PRE et ESQ valent quelque chose : %d et %d" % [
			ReglesStrategiques.precision(attaquant), ReglesStrategiques.esquive(cible)
		])

	_fin("Les six valeurs du SRPG sont les deux moitiés de ses formules de toucher")


## ==============================================================================
## 5. LA LIMITE DU SAC — ELLE NE REFUSE QUE LÀ OÙ L'AUTEUR L'A DEMANDÉE
## ==============================================================================

## Demande de l'auteur : « pas de transfert/achat dans un inventaire plein ». ⚠️⚠️ C'est la MÊME limite que la ligne
## « Inventaire : X / 6 » de la feuille, et elle ne refuse que dans le système qui la porte : le d20 pèse, le d100
## s'encombre — ni l'un ni l'autre n'a de plafond, et leurs parties ne doivent pas changer d'un objet.
func test_la_limite_du_sac_ne_refuse_qu_en_srpg() -> void:
	_debut("La limite du sac ne refuse qu'en SRPG, et l'objet reste dans la réserve")

	# ⚠️ LE HÉROS DE L'ESSAI A DÉJÀ PLUS D'OBJETS QUE LA LIMITE (voir _un_heros) : c'est ce qui rend la question
	# intéressante dans les trois systèmes, sans rien monter de plus.
	var perso := _un_heros()

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_verifier(Charge.a_de_la_place_pour(perso), "En d20, un sac plein répond encore oui : il pèse, il n'interdit pas")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_verifier(Charge.a_de_la_place_pour(perso), "En d100, il s'encombre mais ne refuse rien")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.SRPG
	_verifier(not Charge.a_de_la_place_pour(perso), "En SRPG, au-delà de la limite, c'est non")

	# ⭐⭐ ET LA PORTE DU SAC LE DEMANDE À LA RÈGLE : on prend la VRAIE — celle du bouton « Prendre » de la bourse
	# d'équipe — et l'objet doit RESTER dans la réserve, sans que le sac ait bougé d'un objet.
	var modele := FicheItem.new()
	modele.nom = "Une épée de trop"
	GameState.ajouter_item_guilde(modele)
	# ⚠️ La réserve garde une COPIE (voir GameState.ajouter_item_guilde) : c'est ELLE que le bouton « Prendre »
	# reçoit, pas le modèle qu'on vient de déposer.
	var dans_la_reserve: FicheItem = GameState.inventaire_guilde.back()
	var avant := perso.inventaire.size()

	var fiche := _une_fiche(perso)
	fiche._prendre_de_la_bourse(dans_la_reserve)

	_egal(perso.inventaire.size(), avant, "Le sac n'a pas pris un objet de plus")
	_verifier(
		GameState.inventaire_guilde.has(dans_la_reserve),
		"…et l'objet est toujours dans la réserve (un refus ne prend rien)"
	)
	_lacher(fiche)
	GameState.retirer_item_guilde(dans_la_reserve)

	_fin("La limite du sac ne refuse qu'en SRPG, et l'objet reste dans la réserve")
