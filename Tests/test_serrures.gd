extends Node

## LES SERRURES ET LE DÉSAMORÇAGE (Engine/combat/serrure.gd, Engine/combat/piege.gd) : les deux gestes qui
## suivent la fouille.
##
##   - DÉSAMORCER un piège DÉJÀ REPÉRÉ : un test de désamorçage, plus dur que de le repérer
##     (Piege.MALUS_DESAMORCAGE) ;
##   - CROCHETER une porte verrouillée ou un coffre fermé à clé : un test de crochetage.
##
## Comme la fouille, le JET appartient au système de règles (ReglesCombat.resoudre_competence) :
## ces modules choisissent qui s'y colle et racontent ce qui arrive, ils ne calculent rien.
## Les tests sont déterministes : +30 réussit toujours une difficulté de 20 (un d20 fait au
## moins 1), +0 échoue toujours une difficulté de 25 (au plus 20).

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


## Une fiche aux compétences réglées à la main. Dextérité 10 (modificateur 0) : le bonus de
## compétence est alors le seul apport au jet.
## ORDRE DES PARAMÈTRES : (nom, desamorcage, crochetage, dexterite)
func _creer_perso(nom_perso: String, desamorcage: int = 0, crochetage: int = 0, dexterite: int = 10) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.desamorcage = desamorcage
	perso.crochetage = crochetage
	perso.perception = 0
	perso.dexterite = dexterite
	return perso


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test serrures"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. DÉSAMORCER UN PIÈGE REPÉRÉ
## ==============================================================================

func test_desamorcer_un_piege() -> void:
	_debut("Un spécialiste désamorce ce qu'il a repéré, et c'est plus dur que de le repérer")

	var specialiste: Array[FicheEntite] = [_creer_perso("Ragnar", 30)]
	var piege := { "type": "PIEGE", "degats": "1", "difficulte": 15 }
	var tentative := Piege.desamorcer(piege, specialiste, ReglesD20.new())

	_verifier(bool(tentative["reussi"]), "Avec +30, un piège de difficulté 15 est désamorcé (d20 min 1 : 31 >= 20)")
	var verdict: ResultatCompetence = tentative["resultat"]
	_egal(verdict.difficulte, 15 + Piege.MALUS_DESAMORCAGE, "La difficulté inclut le malus de désamorçage")
	_egal(verdict.competence, "desamorcage", "C'est le désamorçage qui est testé")
	_verifier(str(tentative["phrases"]).contains("Ragnar"), "Le récit nomme celui qui s'y colle")

	_fin("Un spécialiste désamorce ce qu'il a repéré, et c'est plus dur que de le repérer")


func test_desamorcer_rate() -> void:
	_debut("Un profane peut échouer — et l'échec ne déclenche rien tout seul")

	var profane: Array[FicheEntite] = [_creer_perso("Gaston", 0)]
	var piege := { "type": "PIEGE", "degats": "1", "difficulte": 25 }
	var tentative := Piege.desamorcer(piege, profane, ReglesD20.new())

	_verifier(not bool(tentative["reussi"]), "Sans bonus, une difficulté de 25 est hors de portée (d20 max 20)")
	var verdict: ResultatCompetence = tentative["resultat"]
	_egal(verdict.difficulte, 30, "Le malus s'applique aussi à l'échec")
	_verifier(str(tentative["phrases"]).contains("Gaston"), "Le récit dit qui a échoué")

	# CONTRAT du module : c'est l'ÉCRAN qui décide de déclencher le piège après un échec.
	_egal(profane[0].pv_actuels, profane[0].pv_max, "L'échec du désamorçage ne blesse personne ici")

	# Sans personne, il ne se passe rien du tout (pas de jet, pas de récit).
	var vide := Piege.desamorcer(piege, [], ReglesD20.new())
	_verifier(not bool(vide["reussi"]), "Sans équipe, rien n'est tenté")
	_egal(vide["resultat"], null, "…et aucun jet n'est joué")

	_fin("Un profane peut échouer — et l'échec ne déclenche rien tout seul")


## ==============================================================================
## 2. LIRE UNE SERRURE
## ==============================================================================

func test_lecture_d_une_serrure() -> void:
	_debut("Une serrure se lit dans la donnée de la case")

	var porte := { "type": "PORTE_VERROUILLEE" }
	_verifier(Serrure.est_serrure(porte), "Une porte verrouillée est une serrure")
	_egal(Serrure.get_difficulte(porte), Serrure.DIFFICULTE_DEFAUT, "Sans difficulté déclarée, il y a un défaut")
	_egal(Serrure.get_competence(porte), "crochetage", "Et c'est le crochetage qui l'ouvre")

	var coffre := { "type": "COFFRE_VERROUILLE", "difficulte": 30, "competence": "desamorcage" }
	_verifier(Serrure.est_serrure(coffre), "Un coffre verrouillé aussi")
	_egal(Serrure.get_difficulte(coffre), 30, "Sa difficulté est celle de la donnée")
	_egal(Serrure.get_competence(coffre), "desamorcage", "…et sa compétence peut être imposée")

	_verifier(not Serrure.est_serrure({ "type": "TEXTE" }), "Un texte n'est pas une serrure")
	_verifier(not Serrure.est_serrure({}), "Une case vide non plus")

	_fin("Une serrure se lit dans la donnée de la case")


## ==============================================================================
## 3. CROCHETER
## ==============================================================================

func test_crochetage() -> void:
	_debut("Le meilleur crocheteur s'y colle, et son échec ne casse rien")

	var bande: Array[FicheEntite] = [_creer_perso("Gaston", 0, 0), _creer_perso("Filou", 0, 30)]
	var porte := { "type": "PORTE_VERROUILLEE", "difficulte": 15 }
	var tentative := Serrure.crocheter(porte, bande, ReglesD20.new())

	_verifier(bool(tentative["reussi"]), "Avec +30, une serrure de difficulté 15 cède (d20 min 1 : 31 >= 15)")
	var verdict: ResultatCompetence = tentative["resultat"]
	_egal(verdict.difficulte, 15, "Le jet affronte la difficulté de la serrure, sans malus")
	_egal(verdict.competence, "crochetage", "C'est le crochetage qui est testé")
	_egal((tentative["qui"] as FicheEntite).nom, "Filou", "C'est le meilleur crocheteur qui s'y colle")

	var profane: Array[FicheEntite] = [_creer_perso("Gaston", 0, 0)]
	var difficile := { "type": "PORTE_VERROUILLEE", "difficulte": 25 }
	var rate := Serrure.crocheter(difficile, profane, ReglesD20.new())
	_verifier(not bool(rate["reussi"]), "Sans bonus, une difficulté de 25 reste fermée")
	_egal((rate["qui"] as FicheEntite).nom, "Gaston", "Le récit dit qui a échoué")

	var vide := Serrure.crocheter(porte, [], ReglesD20.new())
	_verifier(not bool(vide["reussi"]), "Sans équipe, rien n'est tenté")
	_egal(vide["resultat"], null, "…et aucun jet n'est joué")

	_fin("Le meilleur crocheteur s'y colle, et son échec ne casse rien")


## ==============================================================================
## 4. LA MÉMOIRE DES GESTES
## ==============================================================================

func test_memoire_des_gestes() -> void:
	_debut("Les pièges désamorcés et les serrures ouvertes vivent dans la partie")

	_isoler_sauvegardes()
	_verifier(GameState.pieges_desamorces.is_empty(), "Une partie neuve n'a rien désamorcé")
	_verifier(GameState.serrures_ouvertes.is_empty(), "…ni rien crocheté")

	GameState.pieges_desamorces.append("swords_serpents_lv1:1,23")
	GameState.serrures_ouvertes.append("swords_serpents_lv1:1,34")
	var equipe := GameState.creer_equipe("Les Bricoleurs")
	GameState.ajouter_membre(equipe, _creer_perso("Filou", 5, 5))
	GameState.definir_equipe_active(equipe)

	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et se recharge")
	_verifier(
		"swords_serpents_lv1:1,23" in GameState.pieges_desamorces,
		"Le piège désamorcé reste désamorcé"
	)
	_verifier(
		"swords_serpents_lv1:1,34" in GameState.serrures_ouvertes,
		"La porte crochetée reste ouverte"
	)

	_rendre_les_sauvegardes()
	_fin("Les pièges désamorcés et les serrures ouvertes vivent dans la partie")
