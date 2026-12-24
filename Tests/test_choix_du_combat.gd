extends Node

## ⭐⭐⭐ LE CHOIX CLASSIQUE / TACTIQUE EST DANS LA CONFIGURATION DU JEU (demande de l'auteur, 16 déc. 2026 :
## « mettre le choix classique/tactique dans la configuration pour ne pas avoir à éditer constants à chaque
## test »).
##
## ⚠️⚠️ CE QU'IL FAUT PROUVER, ET RIEN DE PLUS : une configuration qui ne dit RIEN de ce champ joue
## EXACTEMENT comme avant — donc le champ répond la CONSTANTE de l'auteur, qui est LUE ici et jamais recopiée
## (elle est amenée à changer) ; et une configuration qui dit le contraire ouvre l'AUTRE écran. L'essai
## n'écrit donc jamais « tactique » ni « classique » : il dit « l'inverse de ce que dit la constante ».
##
## ⚠️ ET IL MONTE SA PROPRE CONFIGURATION (`ConfigurationPartie.new()`), il ne lit aucun .tres : les fichiers
## de l'auteur (Resources/Configuration) ne sont pas des données de test, et ils ne bougent pas d'un octet.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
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


## ==============================================================================
## LES ESSAIS
## ==============================================================================

## ⭐⭐⭐ UNE CONFIGURATION QUI NE DIT RIEN DU CHAMP : c'est la constante de l'auteur qui décide, et l'écran
## ouvert est celui qu'elle annonce. C'est l'invariant du chantier : aucun .tres n'a eu à être réenregistré
## pour que rien ne change — un champ absent d'un .tres prend le défaut de la CLASSE.
func test_sans_le_champ_le_defaut_est_la_constante() -> void:
	_debut("sans le champ, le défaut est la constante de l'auteur")
	var configuration := ConfigurationPartie.new()
	_egal(configuration.combat_sur_le_plateau, GameConstants.COMBAT_SUR_LE_PLATEAU,
		"le champ neuf répond la constante de l'auteur")
	_egal(configuration.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"l'écran de combat est celui de la constante")
	# ⭐ Et la configuration de repli du code (`defaut()`) suit la même constante : sans fichier non plus,
	# rien ne change pour qui n'a rien coché.
	var repli := ConfigurationPartie.defaut()
	_egal(repli.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"la configuration de repli suit la constante")
	_fin("sans le champ, le défaut est la constante de l'auteur")


## ⭐⭐⭐ LE TROISIÈME MODE : LE STRATÉGIQUE (21 déc. 2026) — le style « Fire Emblem / Shining Force », qui se joue
## sur l'écran du PLATEAU (ses données et ses déblocages font la différence, pas une scène de plus).
##
## ⚠️⚠️ LA QUESTION QU'IL POSE EST CELLE DE L'AUTEUR : « vérifie surtout que rien ne bouge dans ce qu'on a déjà ».
## Une configuration MUETTE doit donc se comporter EXACTEMENT comme avant ; le mode ne parle que quand on le nomme,
## et la porte sans argument répond la constante de l'auteur — au mot près.
func test_le_mode_de_combat_ne_parle_que_quand_on_le_nomme() -> void:
	_debut("le mode de combat : muet, il ne change rien ; nommé, il décide")

	var configuration := ConfigurationPartie.new()
	_egal(configuration.mode_de_combat, -1, "un champ absent d'un .tres ne se prononce pas")
	_egal(configuration.mode_effectif(), GameConstants.mode_de_combat_par_defaut(),
		"…et le mode effectif est alors celui de la constante de l'auteur")
	_egal(configuration.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"…donc l'écran ouvert est celui d'hier, au mot près")

	# ⚠️⚠️ ET MÊME MUETTE, ELLE RESTE SENSIBLE À L'ANCIEN DRAPEAU (21 déc. 2026) : les `.tres` de l'auteur portent
	# `combat_sur_le_plateau`, et ce drapeau parle donc ENCORE — c'est lui qui garantit qu'AUCUNE de ses
	# configurations ne change de sens le jour où la case à cocher de l'arène disparaît.
	var autrefois: bool = GameConstants.COMBAT_SUR_LE_PLATEAU
	configuration.combat_sur_le_plateau = not autrefois
	_egal(configuration.ecran_de_combat(),
		GameConstants.BATTLE_SCREEN if autrefois else GameConstants.BATTLE_SCREEN_TACTIQUE,
		"une configuration muette suit encore son ancien drapeau classique/tactique")
	configuration.combat_sur_le_plateau = autrefois

	# 2. NOMMÉ : c'est lui qui décide, et lui seul.
	configuration.mode_de_combat = GameConstants.ModeDeCombat.STRATEGIQUE
	_egal(configuration.ecran_de_combat(), GameConstants.BATTLE_SCREEN_TACTIQUE,
		"le STRATÉGIQUE se joue sur le MÊME écran que la tactique")
	configuration.mode_de_combat = GameConstants.ModeDeCombat.CLASSIQUE
	_egal(configuration.ecran_de_combat(), GameConstants.BATTLE_SCREEN,
		"…et le mode classique ouvre l'écran d'origine")
	configuration.mode_de_combat = GameConstants.ModeDeCombat.TACTIQUE
	_egal(configuration.ecran_de_combat(), GameConstants.BATTLE_SCREEN_TACTIQUE,
		"…la tactique ouvre le plateau")

	# 3. ⚠️⚠️ LA PORTE SANS ARGUMENT N'A PAS BOUGÉ D'UN POIL : c'est elle que lisent les essais, le repli du code,
	# et le test qui vérifie que la scène annoncée EXISTE (voir test_combat_tactical).
	_egal(GameConstants.ecran_de_combat(), GameConstants.ecran_de_combat(-1),
		"sans argument, la porte répond la constante de l'auteur")
	_verifier(
		GameConstants.ModeDeCombat.CLASSIQUE != GameConstants.ModeDeCombat.TACTIQUE
		and GameConstants.ModeDeCombat.TACTIQUE != GameConstants.ModeDeCombat.STRATEGIQUE,
		"les trois modes sont bien trois valeurs, ajoutées en fin d'énuméré"
	)
	_fin("le mode de combat : muet, il ne change rien ; nommé, il décide")


## ⭐⭐⭐ CE QUE LE MODE DÉBLOQUE, ET RIEN DE PLUS (21 déc. 2026, l'auteur : « le mode stratégique vient en supplément
## juste débloquer les limitations du nombre d'unités et ajouter le système d'animations »).
##
## ⚠️⚠️ LES DEUX QUESTIONS SONT POSÉES ICI, ET NULLE PART AILLEURS : ce mode joue-t-il sur le plateau ? les plafonds
## tombent-ils ? Le jour où un quatrième mode arrive, c'est cette porte-là qu'on relit — et elle doit dire d'un coup
## d'œil ce que chaque mode ajoute au précédent.
func test_le_strategique_debloque_les_plafonds_et_rien_d_autre() -> void:
	_debut("le stratégique débloque les plafonds, et rien d'autre")
	var classique: int = GameConstants.ModeDeCombat.CLASSIQUE
	var tactique: int = GameConstants.ModeDeCombat.TACTIQUE
	var strategique: int = GameConstants.ModeDeCombat.STRATEGIQUE

	# 1. LE PLATEAU : deux modes y jouent, l'écran d'origine non.
	_verifier(not GameConstants.joue_sur_le_plateau(classique), "le classique ne joue pas sur le plateau")
	_verifier(GameConstants.joue_sur_le_plateau(tactique), "…la tactique, oui")
	_verifier(GameConstants.joue_sur_le_plateau(strategique), "…et le stratégique aussi")
	_egal(GameConstants.ecran_de_combat(strategique), GameConstants.ecran_de_combat(tactique),
		"…donc les deux ouvrent le MÊME écran : celui du plateau")

	# 2. ⭐⭐⭐ LES PLAFONDS : LES DEUX MODES À PLATEAU LES LÈVENT (règle de l'auteur, 21 déc. 2026 : « mode
	# tactique : défaut à 6/6 […] réglage possible (pas de maxi) ; mode stratégique : idem » — et c'est
	# `GameConstants.les_plafonds_tombent` qui la porte, avec `joue_sur_le_plateau`).
	#
	# ⚠️⚠️ L'ESSAI DIT LA RELATION, IL N'ÉCRIT PAS LES VALEURS (24 déc. 2026) : il affirmait « seul le
	# stratégique les lève » et il est tombé le jour où la tactique les a levés aussi. Ce qui doit être
	# vrai, c'est que les plafonds tombent EXACTEMENT pour les modes qui se jouent sur le plateau.
	_egal(GameConstants.les_plafonds_tombent(classique), false, "le classique garde les plafonds du jeu")
	for mode in [tactique, strategique]:
		_egal(
			GameConstants.les_plafonds_tombent(mode), GameConstants.joue_sur_le_plateau(mode),
			"les plafonds tombent pour le mode « %s », comme pour tout mode à plateau"
			% GameConstants.nom_du_mode(mode)
		)

	# 3. ⭐ LES NOMS, POUR L'ÉCRAN : trois mots distincts, et un mode inconnu qui ne fait pas tomber l'affichage.
	var noms: Array[String] = [
		GameConstants.nom_du_mode(classique),
		GameConstants.nom_du_mode(tactique),
		GameConstants.nom_du_mode(strategique),
	]
	for nom in noms:
		_verifier(not nom.is_empty(), "chaque mode a un nom à montrer")
	_verifier(noms[0] != noms[1] and noms[1] != noms[2], "…et les trois noms se distinguent")
	_verifier(not GameConstants.nom_du_mode(-1).is_empty(), "un mode inconnu se dit quand même")
	_fin("le stratégique débloque les plafonds, et rien d'autre")


## ⭐⭐⭐ LES DEUX LISTES DE NOMS DE MODES DOIVENT RESTER D'ACCORD (21 déc. 2026).
##
## L'inspecteur de Godot reçoit ses libellés d'une ANNOTATION (`@export_enum`), et l'arène affiche les siens par
## `GameConstants.nom_du_mode`. Ce sont donc deux listes écrites à deux endroits — exactement le genre de doublon qui
## se met à mentir six mois plus tard (« le menu dit Tactique, l'écran joue autre chose »).
##
## ⚠️⚠️ ET C'EST VÉRIFIABLE DEPUIS UN ESSAI, SANS REGARDER L'ÉCRAN : `get_property_list` rend le texte de l'annotation
## tel que l'éditeur le reçoit (voir `hint_string`) et son `hint` — `PROPERTY_HINT_ENUM`, c'est-à-dire une LISTE
## DÉROULANTE et pas un champ libre. L'essai prouve donc du même coup que le mode se CHOISIT dans l'inspecteur.
func test_les_deux_listes_de_noms_de_modes_s_accorder() -> void:
	_debut("l'inspecteur propose les modes, et les nomme comme l'arène")
	var annonce := ""
	var est_une_liste := false
	for propriete in ConfigurationPartie.new().get_property_list():
		if str(propriete.name) != "mode_de_combat":
			continue
		est_une_liste = int(propriete.hint) == PROPERTY_HINT_ENUM
		annonce = str(propriete.hint_string)
	_verifier(est_une_liste, "le mode se choisit dans une liste déroulante, jamais au clavier")
	_verifier(not annonce.is_empty(), "…et cette liste porte des libellés")

	var proposes := annonce.split(",")
	_egal(proposes.size(), 3, "trois modes proposés, un par valeur de l'énuméré")
	var attendus: Array[String] = []
	for mode in [
		GameConstants.ModeDeCombat.CLASSIQUE,
		GameConstants.ModeDeCombat.TACTIQUE,
		GameConstants.ModeDeCombat.STRATEGIQUE,
	]:
		attendus.append(GameConstants.nom_du_mode(mode))
	for i in range(mini(proposes.size(), attendus.size())):
		_egal(str(proposes[i]), attendus[i], "le libellé n°%d est celui que l'arène affiche" % (i + 1))
	_fin("l'inspecteur propose les modes, et les nomme comme l'arène")


## ⭐⭐⭐ L'ANCIEN DRAPEAU COCHÉ À L'INVERSE : c'est lui qui décide — l'autre écran s'ouvre, et l'auteur n'a plus à
## éditer ses constantes ni pour voir le plateau, ni pour revenir à l'écran d'origine.
func test_le_champ_coche_ouvre_l_autre_ecran() -> void:
	_debut("le champ coché, l'autre écran s'ouvre")
	var configuration := ConfigurationPartie.new()
	var autrefois: bool = GameConstants.COMBAT_SUR_LE_PLATEAU
	configuration.combat_sur_le_plateau = not autrefois
	_egal(configuration.ecran_de_combat(),
		GameConstants.BATTLE_SCREEN if autrefois else GameConstants.BATTLE_SCREEN_TACTIQUE,
		"l'écran est l'AUTRE : celui que la constante n'annonce pas")
	# ⚠️ Et on remet le champ à ce que dit la constante : son écran revient. C'est le geste de l'auteur qui
	# décoche la case.
	configuration.combat_sur_le_plateau = autrefois
	_egal(configuration.ecran_de_combat(), GameConstants.ecran_de_combat(),
		"champ remis, la constante reprend la main")
	_fin("le champ coché, l'autre écran s'ouvre")
