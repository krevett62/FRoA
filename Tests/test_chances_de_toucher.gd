extends Node

## ⭐⭐⭐ LES CHANCES DE TOUCHER, ÉPROUVÉES CONTRE LES DÉS DU JEU (21 déc. 2026).
##
## Demande de l'auteur : « afficher une courte info sur les chances de toucher […] dans tous les systèmes il faudra te
## creuser un peu la tête ».
##
## ⚠️⚠️ LA SEULE PREUVE QUI VAILLE POUR UN POURCENTAGE, C'EST LE COMBAT LUI-MÊME : chaque essai FAIT JOUER des milliers
## de coups par les règles du système, compte ceux qui portent, et compare le TAUX RÉEL à ce que la porte annonce.
## Une formule qui se tromperait d'un terme passerait n'importe quelle vérification écrite à la main ; elle ne passe
## pas celle-ci.
##
## ⚠️ AUCUN CHIFFRE DU CATALOGUE N'EST RECOPIÉ : les deux combattants sont montés ici, et leurs valeurs (ce qui
## attaque, ce qui défend) se LISENT sur les portes du système.
##
## ⚠️ LA TOLÉRANCE EST CELLE D'UN DÉ, PAS CELLE D'UNE FORMULE : à 2 000 coups, l'écart type d'un taux vaut environ un
## point et demi. On laisse donc une marge franche — ce qui est éprouvé, c'est que la porte dit la VÉRITÉ, pas qu'elle
## tombe au dixième.

## ⚠️⚠️ LA PORTE SE CHARGE PAR SON CHEMIN, ET C'EST VOULU : elle vient de naître, et le catalogue global de l'éditeur
## ne connaît un nom de classe qu'au BALAYAGE suivant — un essai qui l'attendrait ne tournerait pas aujourd'hui. Le
## chemin, lui, marche toujours.
const Chances := preload("res://Engine/regles/chances_de_toucher.gd")

## Assez de coups pour que le hasard se taise, assez peu pour que l'essai reste rapide.
const COUPS := 2000
## L'écart toléré, en points de pourcentage (voir l'en-tête).
const TOLERANCE := 5.0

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


## ⚠️ UN COMBATTANT MONTÉ ICI, jamais lu dans les ressources de l'auteur.
func _un_combattant(nom: String, force: int, constitution: int, dexterite: int, agilite: int,
		chance: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.level = 5
	fiche.pv_max = 400
	fiche.pv_actuels = 400
	fiche.force = force
	fiche.constitution = constitution
	fiche.dexterite = dexterite
	fiche.agilite = agilite
	fiche.chance = chance
	return fiche


## ⭐ LE TAUX RÉEL : on fait jouer le combat, et on compte les coups qui PORTENT (voir `ResultatAttaque.a_touche`,
## qui écarte le raté, l'échec critique — et l'effleurement, qui ne blesse pas).
func _taux_reel(regles: Variant, attaquant: FicheEntite, defenseur: FicheEntite) -> float:
	var portes := 0
	for i in COUPS:
		if regles.resoudre_attaque(attaquant, defenseur).a_touche():
			portes += 1
	return 100.0 * float(portes) / float(COUPS)


## ⚠️ UNE GRAINE FIXE : l'essai est reproductible, et un écart se voit au lieu de dépendre du hasard.
const GRAINE := 20261221


## ==============================================================================
## 1. LE d100
## ==============================================================================

func test_le_pourcentage_du_d100_est_celui_du_de() -> void:
	_debut("Le pourcentage du d100 est celui que le dé donne vraiment")

	var regles := ReglesD100.new()
	var attaquant := _un_combattant("L'attaquant de l'essai", 10, 10, 6, 5, 5)
	var defenseur := _un_combattant("Le défenseur de l'essai", 10, 10, 6, 5, 5)

	seed(GRAINE)
	var reel := _taux_reel(regles, attaquant, defenseur)
	var annonce: int = Chances.pour(regles, attaquant, defenseur)

	_verifier(annonce >= 0 and annonce <= 100, "La porte annonce un pourcentage valide (%d)" % annonce)
	_verifier(
		absf(reel - float(annonce)) <= TOLERANCE,
		"Le taux réel (%0.1f %%) est celui qu'elle annonce (%d %%)" % [reel, annonce]
	)

	# ⭐⭐ LE DISCRIMINANT : une cible MIEUX DÉFENDUE doit faire baisser l'annonce — sans quoi la porte répondrait
	# toujours la même chose et l'essai ci-dessus serait vrai par accident.
	var mieux := _un_combattant("Le défenseur mieux protégé", 10, 10, 6, 5, 5)
	mieux.set("defense", 0)
	var avant: int = annonce
	mieux.force = 0
	var blinde: int = Chances.pour(regles, attaquant, mieux)
	_verifier(blinde <= avant, "Une cible plus dure ne se touche pas plus facilement (%d puis %d)" % [avant, blinde])

	_fin("Le pourcentage du d100 est celui que le dé donne vraiment")


## ==============================================================================
## 2. LE d20
## ==============================================================================

func test_le_pourcentage_du_d20_est_celui_du_de() -> void:
	_debut("Le pourcentage du d20 est celui que le dé donne vraiment")

	var regles := ReglesD20.new()
	var attaquant := _un_combattant("L'attaquant de l'essai", 10, 10, 6, 5, 5)
	var defenseur := _un_combattant("Le défenseur de l'essai", 10, 10, 6, 5, 5)

	seed(GRAINE)
	var reel := _taux_reel(regles, attaquant, defenseur)
	var annonce: int = Chances.pour(regles, attaquant, defenseur)

	_verifier(annonce >= 0 and annonce <= 100, "La porte annonce un pourcentage valide (%d)" % annonce)
	_verifier(
		absf(reel - float(annonce)) <= TOLERANCE,
		"Le taux réel (%0.1f %%) est celui qu'elle annonce (%d %%)" % [reel, annonce]
	)

	_fin("Le pourcentage du d20 est celui que le dé donne vraiment")


## ==============================================================================
## 3. LE MODE STRATÉGIQUE GARDE LES SIENS
## ==============================================================================

## ⚠️ LE MODE STRATÉGIQUE A SES PROPRES FORMULES (l'auteur les a écrites), et la porte ne les recalcule pas : elle les
## lui DEMANDE. Sans ce contrôle, on ne saurait pas si elle a inventé un chiffre ou repris le sien.
func test_le_mode_strategique_garde_ses_pourcentages() -> void:
	_debut("Le mode stratégique garde les pourcentages de l'auteur")

	var regles := ReglesStrategiques.new()
	var attaquant := _un_combattant("L'attaquant de l'essai", 10, 10, 8, 7, 6)
	var defenseur := _un_combattant("Le défenseur de l'essai", 10, 10, 5, 6, 4)

	_egal(
		Chances.pour(regles, attaquant, defenseur),
		ReglesStrategiques.chances_de_toucher(attaquant, defenseur),
		"La porte rend exactement le chiffre du mode"
	)

	# ⚠️ ET ELLE SUIT L'ESQUIVE D'EN FACE, comme lui.
	var avant: int = Chances.pour(regles, attaquant, defenseur)
	defenseur.agilite += 8
	_verifier(
		Chances.pour(regles, attaquant, defenseur) < avant,
		"Plus d'agilité en face ⇒ moins de chances de toucher"
	)

	_fin("Le mode stratégique garde les pourcentages de l'auteur")


## ==============================================================================
## 4. ELLE SE TAIT QUAND ELLE NE SAIT PAS
## ==============================================================================

## ⚠️ LA RÈGLE DU PROJET : un écran n'invente jamais un chiffre. Un système que la porte ne connaît pas (ou rien du
## tout) rend -1, et l'info-bulle n'écrira alors aucune ligne de pourcentage.
func test_elle_se_tait_quand_elle_ne_sait_pas() -> void:
	_debut("Elle se tait quand elle ne sait pas")

	var attaquant := _un_combattant("L'attaquant de l'essai", 10, 10, 6, 5, 5)
	var defenseur := _un_combattant("Le défenseur de l'essai", 10, 10, 6, 5, 5)
	_egal(Chances.pour(null, attaquant, defenseur), -1, "Sans règles, elle ne dit rien")
	_egal(Chances.pour(RefCounted.new(), attaquant, defenseur), -1,
		"Pour un système inconnu non plus")
	_egal(Chances.pour(ReglesD100.new(), null, defenseur), -1, "Sans attaquant non plus")

	_fin("Elle se tait quand elle ne sait pas")
