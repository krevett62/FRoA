extends Node

## LES INFO-BULLES DES COMPÉTENCES : à quoi sert chacune, et où ce texte est écrit.
##
## ⭐⭐⭐ CE QUE CE TEST GARDE (demande de l'auteur, 8 déc. 2026 : « il faudra leur rajouter un tooltip en
## jeu pour préciser leurs différentes utilisations ») : le texte de chaque compétence est écrit UNE
## FOIS — dans le catalogue (`GameConstants.COMPETENCES`) — et les écrans le lisent par
## `get_utilisation_competence`. Ce test vérifie que le catalogue est COMPLET et que l'utilitaire rend
## bien ce qu'il déclare.
##
## ⚠️ IL NE JUGE PAS LA RÉDACTION : les mots sont ceux de l'auteur, il les réécrit quand il veut (règle
## du projet : un test n'affirme jamais le contenu des données). Il vérifie seulement qu'aucune
## compétence ne reste MUETTE — c'est-à-dire sans info-bulle.

var echecs: Array[String] = []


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


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


## ==============================================================================
## 1. LE CATALOGUE DIT À QUOI SERT CHAQUE COMPÉTENCE
## ==============================================================================

func test_chaque_competence_s_explique() -> void:
	_debut("Chaque compétence du catalogue dit à quoi elle sert")
	var vues := {}
	for fiche in Competences.get_toutes():
		var id := fiche.id
		var usages := fiche.get_usages_affiches()
		_verifier(
			not usages.strip_edges().is_empty(),
			"« %s » dit à quoi elle sert (sinon son info-bulle est muette)" % fiche.get_nom_affiche()
		)
		# ⭐ L'UTILITAIRE REND LE TEXTE DE LA FICHE TRADUIT : le texte français vit dans le `.tres`, et un
		# seul point (Traduction) le traduit pour tous les écrans.
		_egal(
			GameConstants.get_utilisation_competence(id), usages,
			"…et l'utilitaire rend ce texte (%s)" % id
		)
		_verifier(not vues.has(id), "L'identifiant « %s » n'apparaît qu'une fois" % id)
		vues[id] = true

	# Un identifiant qui n'existe pas ne fait pas planter l'info-bulle : elle est simplement vide.
	_egal(
		GameConstants.get_utilisation_competence("competence_qui_n_existe_pas"), "",
		"Un identifiant inconnu rend une chaîne vide"
	)
	_fin("Chaque compétence du catalogue dit à quoi elle sert")


## ==============================================================================
## 2. CHAQUE CARACTÉRISTIQUE DÉCLARÉE EST CONNUE DU MOTEUR
## ==============================================================================

## ⭐⭐⭐ LE MOTEUR TRADUIT LE MOT DU CATALOGUE EN CARACTÉRISTIQUE (défaut corrigé le 10 déc. 2026) :
## `ReglesD20.caracteristique_de_competence` fait correspondre les mots du catalogue (`force`, `dexterite`,
## `intelligence`, `sagesse`, `agilite`, `mental`…) aux caractéristiques du moteur — et il lui manquait la
## **CHANCE**, alors qu'une compétence du catalogue la déclare : elle rendait donc NONE, c'est-à-dire plus
## aucune caractéristique du tout (un test de cette compétence partait sans son modificateur).
## ⚠️ L'attendu se LIT : le mot vient du catalogue (`get_stat_caracteristique_competence`), et le test
## balaie TOUTES les compétences — une caractéristique ajoutée demain est éprouvée toute seule.
## ⚠️ DEUX REPLIS À NE PAS CONFONDRE : un MOT que ce `match` ne connaît pas rend NONE (c'est le défaut
## corrigé ici) ; un NOM DE COMPÉTENCE inconnu, lui, rend la Sagesse, parce que c'est le CATALOGUE qui
## répond alors sa valeur par défaut. Les deux sont vérifiés ci-dessous.
func test_chaque_caracteristique_de_competence_est_connue() -> void:
	_debut("Chaque caractéristique déclarée par le catalogue est connue du moteur")
	var regles: ReglesD20 = ReglesD20.new()
	var mots := {}

	for fiche in Competences.get_toutes():
		var id := fiche.id
		var mot := GameConstants.get_stat_caracteristique_competence(id)
		mots[mot] = true
		_egal(
			mot, fiche.caracteristique,
			"La caractéristique de « %s » vient de sa fiche" % fiche.get_nom_affiche()
		)
		_verifier(
			regles.caracteristique_de_competence(id) != GameConstants.Abilities.NONE,
			"« %s » (%s) a une caractéristique connue du moteur" % [fiche.get_nom_affiche(), mot]
		)
	print("  mots du catalogue : %s" % [mots.keys()])

	# ⭐ Et le mot de la Chance rend bien la CHANCE du moteur — pas NONE, et pas une autre.
	var mot_chance := FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.CHANCE)
	if mots.has(mot_chance):
		for fiche in Competences.get_toutes():
			if fiche.caracteristique == mot_chance:
				_egal(
					regles.caracteristique_de_competence(fiche.id), GameConstants.Abilities.CHANCE,
					"« %s » se joue sur la Chance" % fiche.get_nom_affiche()
				)

	# ⚠️ ET UN NOM DE COMPÉTENCE INCONNU, LUI, REND LA CARACTÉRISTIQUE PAR DÉFAUT — et c'est normal, ce
	# n'est pas ce `match` qui parle : le catalogue répond sa valeur par défaut quand il ne connaît pas le
	# nom (`get_stat_caracteristique_competence`). Les deux replis ne veulent donc PAS dire la même chose, et
	# c'est écrit dans `ReglesD20.caracteristique_de_competence`.
	_egal(
		regles.caracteristique_de_competence("competence_qui_n_existe_pas"),
		regles.caracteristique_de_competence(Competences.CARACTERISTIQUE_PAR_DEFAUT),
		"Un nom inconnu retombe sur la caractéristique par défaut du catalogue"
	)

	_fin("Chaque caractéristique déclarée par le catalogue est connue du moteur")
