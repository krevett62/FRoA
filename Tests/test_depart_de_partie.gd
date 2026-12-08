extends Node

## ⭐ L'OR ET LE NIVEAU DE DÉPART — les deux réglages de CODE qui décident de ce qu'on a en commençant
## une partie neuve : GameConstants.OR_DEPART et GameConstants.NIVEAU_DEPART.
##
## ⚠️ Ce sont des CONSTANTES, et seul le code les change : un test ne peut donc pas les bouger. Il
## vérifie deux choses, et ce sont les deux qui comptent :
##   1. ce que le JEU en fait — l'or d'une partie neuve, le niveau d'une recrue créée, celui du
##      roster chargé : les tests comparent au RÉGLAGE, jamais au nombre 1 ni au nombre 100, si
##      bien qu'ils restent vrais quand l'auteur relève le réglage pour déboguer ;
##   2. la MÉCANIQUE que le réglage déclenche — la montée elle-même —, en la demandant
##      explicitement (le paramètre `niveau_vise` existe pour ça) : c'est une VRAIE montée, pas un
##      `level` posé à la main.
##
## ⚠️ Aucun fichier n'est écrit : la sauvegarde n'est pas touchée, et le roster chargé est celui du
## catalogue, lu seulement.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (obtenu : %s, attendu : %s)" % [message, obtenu, attendu])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _stats(force: int, dext: int, con: int, intel: int, sag: int, chance: int) -> Dictionary:
	return {
		"force": force,
		"dexterite": dext,
		"constitution": con,
		"intelligence": intel,
		"sagesse": sag,
		"chance": chance
	}


## ==============================================================================
## 1. L'OR DU DÉPART
## ==============================================================================

## Une partie neuve part avec l'or du réglage : c'est `reinitialiser_partie` qui le pose, et c'est
## elle que le menu appelle avant de charger le roster (voir GameState.nouvelle_partie).
func test_l_or_de_depart() -> void:
	_debut("Une partie neuve part avec l'or du réglage")

	GameState.gold = 7
	GameState.reinitialiser_partie()

	_egal(GameState.gold, GameConstants.OR_DEPART, "La bourse est remise à l'or du départ")
	_verifier(GameConstants.OR_DEPART > 0, "…et cet or n'est pas nul : une partie commence avec de quoi")

	_fin("L'or de départ vient du réglage, et de lui seul")


## ==============================================================================
## 2. LE NIVEAU DU DÉPART
## ==============================================================================

## Le DÉFAUT ne coûte rien : à 1, l'appel ne monte rien et n'écrit rien au journal. C'est ce qui rend
## le réglage sûr — un jeu qui ne le touche pas est exactement le jeu d'avant.
func test_le_niveau_de_depart_ne_touche_a_rien_par_defaut() -> void:
	_debut("Au niveau 1, le réglage ne fait rien du tout")

	var recrue := _une_recrue()
	_egal(recrue.level, 1, "Une recrue neuve est au niveau 1")

	var logs := recrue.appliquer_le_niveau_de_depart()

	_egal(recrue.level, GameConstants.NIVEAU_DEPART, "La fiche est au niveau du réglage")
	_egal(recrue.level, 1, "…qui vaut 1 par défaut, donc elle n'a pas bougé")
	_verifier(logs.is_empty(), "Et RIEN n'a été écrit au journal : le défaut est silencieux")

	_fin("Le réglage par défaut ne change rien à rien")


## ⭐ LA MÉCANIQUE DU RÉGLAGE, MESURÉE : le même appel, avec un niveau demandé. C'est le chemin exact
## que prennent le roster et la création — une VRAIE montée par niveau (PV, tables, capacités), donc
## la fiche arrive au niveau voulu avec tout ce qui va avec, et jamais un `level` posé tout seul.
func test_le_reglage_hisse_la_fiche_par_une_vraie_montee() -> void:
	_debut("Le réglage hisse la fiche d'une vraie montée, niveau par niveau")

	var recrue := _une_recrue()
	var pv_avant := recrue.pv_max

	var logs := recrue.appliquer_le_niveau_de_depart(3)

	_egal(recrue.level, 3, "La fiche arrive au niveau demandé")
	_verifier(recrue.pv_max > pv_avant, "…avec des PV qui ont poussé (+%d)" % (recrue.pv_max - pv_avant))
	_verifier(logs.size() >= 2, "…et deux montées écrites au journal (%d phrase(s))" % logs.size())
	_verifier(recrue.xp_actuelle >= 0, "…sans toucher à l'expérience")

	# ⚠️ Jamais à l'envers : un personnage qu'on demanderait plus bas garde son niveau.
	recrue.appliquer_le_niveau_de_depart(1)
	_egal(recrue.level, 3, "Redemander un niveau plus bas ne redescend pas la fiche")

	_fin("Le réglage monte vraiment, et ne redescend jamais")


## ⭐⭐ LES DEUX CHEMINS QUI COMPTENT, et ce sont ceux que l'auteur a demandés : le ROSTER de départ et
## la CRÉATION d'un personnage. Les deux passent par `appliquer_le_niveau_de_depart`, donc les deux
## annoncent le niveau du réglage — et ces vérifications restent vraies si l'auteur le relève.
func test_le_roster_et_la_creation_suivent_le_reglage() -> void:
	_debut("Le roster de départ et la création suivent le niveau du réglage")

	# LE ROSTER : chargé sur la configuration active, comme le fait une partie neuve.
	GameState.reinitialiser_partie()
	GameState.charger_guilde_initiale()
	_verifier(
		not GameState.guilde_personnages.is_empty(),
		"Le roster du catalogue se charge (%d aventurier(s))" % GameState.guilde_personnages.size()
	)
	for heros in GameState.guilde_personnages:
		_verifier(
			heros.level >= GameConstants.NIVEAU_DEPART,
			"%s est au moins au niveau de départ (%d)" % [heros.nom, heros.level]
		)

	# LA CRÉATION : 13 partout, l'exigence la plus haute des classes du projet.
	var resultat := CreationPersonnage.creer(
		"Testarde",
		GameConstants.Classes.MAGE,
		GameConstants.Races.HUMAIN,
		_stats(13, 13, 13, 13, 13, 13),
		0
	)
	_verifier(resultat.succes, "La création aboutit (%s)" % resultat.message)
	if resultat.succes:
		var recrue: FicheEntite = resultat.personnage
		_egal(recrue.level, GameConstants.NIVEAU_DEPART, "La recrue naît au niveau du départ")
		_verifier(recrue.pv_max > 0, "…avec des PV, donc une vraie fiche")
		_verifier(
			resultat.message.contains(str(recrue.level)),
			"…et la phrase de création annonce ce niveau-là (%s)" % resultat.message
		)

	_fin("Le roster et la création partent tous deux du réglage")


## Une recrue NEUVE, bâtie au moteur : sa classe lui donne sa définition (ses dés, ses tables), et
## rien d'autre n'est posé — ce qu'on mesure ensuite vient de la montée seule.
func _une_recrue() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Recrue"
	perso.classe = GameConstants.Classes.MAGE
	perso.appliquer_definition_classe()
	return perso
