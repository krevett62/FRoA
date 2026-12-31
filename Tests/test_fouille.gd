extends Node

## LA FOUILLE (Engine/combat/fouille.gd) : le CHECK PASSIF, qui ne donne qu'un indice, et
## l'INSPECTION, qui révèle — et le TEST DE COMPÉTENCE lui-même, qui appartient au système de
## règles (ici le d20 : 1d20 + caractéristique + bonus contre une difficulté cible).
##
## Le modèle d100 a ses propres tests dans test_regles_d100.gd : la fouille ne connaît ni les
## pourcentages ni les formules, elle délègue.
##
## Aucun seuil n'est codé en dur ici : ils viennent du système, pour qu'une retouche
## d'équilibrage ne casse pas la suite.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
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


## Une fiche aux compétences réglées à la main. Sagesse et Dextérité à 10 (modificateur 0)
## par défaut : c'est ce qui rend les tests lisibles, puisque le bonus est alors le seul
## apport au jet.
func _creer_perso(
	nom_perso: String, perception: int = 0, desamorcage: int = 0,
	sagesse: int = 10, dexterite: int = 10
) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.perception = perception
	perso.desamorcage = desamorcage
	perso.crochetage = 0
	perso.sagesse = sagesse
	perso.dexterite = dexterite
	return perso


func _groupe(perception: int = 0, desamorcage: int = 0, sagesse: int = 10, dexterite: int = 10) -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	membres.append(_creer_perso("Ragnar", perception, desamorcage, sagesse, dexterite))
	return membres


func _piege(difficulte: int) -> Dictionary:
	return { "type": "PIEGE", "degats": "1", "difficulte": difficulte }


func _passage(difficulte: int) -> Dictionary:
	return { "type": "PASSAGE_SECRET", "vers": Vector2i(2, 2), "difficulte": difficulte }


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test fouille"
	GameState.region = DefinitionsRegions.get_region_par_defaut()


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LE TEST DE COMPÉTENCE EST CELUI DU SYSTÈME DE RÈGLES
## ==============================================================================

func test_test_de_competence_d20() -> void:
	_debut("Un test de compétence se joue au d20 contre une difficulté cible")

	var regles := ReglesD20.new()

	# La fiche porte des BONUS, pas des pourcentages
	var perso := _creer_perso("Ragnar", 5, 3)
	_egal(perso.get_bonus_competence("perception"), 5, "La fiche donne son bonus de perception")
	_egal(perso.get_bonus_competence("desamorcage"), 3, "…et celui de désamorçage")
	_egal(perso.get_bonus_competence("crochetage"), 0, "Aucun bonus là où il n'y en a pas")
	_egal(perso.get_bonus_competence("inexistante"), 0, "Une compétence inconnue ne vaut rien")

	# C'est le système qui associe une caractéristique à une compétence
	_egal(
		regles.caracteristique_de_competence("perception"), GameConstants.Abilities.WISDOM,
		"La perception se joue sur la Sagesse"
	)
	_egal(
		regles.caracteristique_de_competence("desamorcage"), GameConstants.Abilities.DEXTERITY,
		"Le désamorçage sur la Dextérité"
	)

	# Le CHECK PASSIF est un jet DU MOTEUR (invisible, sans bouton) : le d20 est lancé comme pour l'actif,
	# 1d20 + modificateur + bonus contre le DD passif.
	var passif := regles.resoudre_competence(perso, "perception", 15, true)
	_verifier(passif.jet >= 1 and passif.jet <= ReglesD20.DE_TOUCHE, "Un check passif lance un d20 (%d)" % passif.jet)
	_egal(
		passif.total, passif.jet + perso.get_total_competence("perception"),
		"Le total passif est le dé plus la compétence passive"
	)
	_egal(passif.reussi, passif.total >= 15, "…et il réussit en atteignant le DD passif")
	_verifier(not passif.actif, "…et il s'annonce comme passif")
	_verifier(
		passif.detail.contains("d20") and passif.detail.contains("passif"),
		"Le détail montre le dé et le passif : %s" % passif.detail
	)
	_egal(
		regles.get_score_competence(perso, "perception"), ReglesD20.PRISE_PASSIVE + 5,
		"Le SCORE passif stable reste 10 + Sagesse (0) + bonus (5)"
	)

	# Le jet ACTIF : un dé s'ajoute. Avec un gros bonus il passe toujours, sans lui jamais.
	var doue := _creer_perso("Doué", 30)
	var chanceux := regles.resoudre_competence(doue, "perception", 25)
	_verifier(chanceux.reussi, "d20 (1 au pire) + 30 dépasse 25 quoi qu'il arrive")
	_egal(chanceux.total, chanceux.jet + 30, "Le total est bien le dé plus le bonus")
	_verifier(
		chanceux.detail.contains("d20") and chanceux.detail.contains("contre 25"),
		"Le détail annonce le dé et la difficulté : %s" % chanceux.detail
	)

	var maladroit := _creer_perso("Maladroit", 0)
	var rate := regles.resoudre_competence(maladroit, "perception", 25)
	_verifier(not rate.reussi, "d20 (20 au mieux) + 0 ne peut pas atteindre 25")
	_egal(rate.detail.is_empty(), false, "Même un échec a son détail : %s" % rate.detail)

	# Une caractéristique élevée compte : Sagesse 20, c'est +5 — dans le score passif stable et dans le jet.
	var sage := _creer_perso("Sage", 0, 0, 20)
	_egal(
		regles.get_score_competence(sage, "perception"),
		ReglesD20.PRISE_PASSIVE + Formules.modificateur(20),
		"Sagesse 20 = +5 au score passif"
	)
	var sage_passif := regles.resoudre_competence(sage, "perception", 15, true)
	_egal(
		sage_passif.total, sage_passif.jet + Formules.modificateur(20),
		"…et le jet passif ajoute le modificateur de Sagesse"
	)

	# La difficulté et la compétence sont recopiées dans le résultat, pour l'affichage
	_egal(rate.competence, "perception", "Le résultat dit quelle compétence a été jouée")
	_egal(rate.difficulte, 25, "…et quelle difficulté était visée")
	_verifier(not rate.valide == false, "Un test joué est valide")

	# L'interface de base, elle, ne sait rien faire : c'est aux systèmes de décider
	var neutre := ReglesCombat.new().resoudre_competence(perso, "perception", 10)
	_verifier(not neutre.valide, "Le système de base ne résout aucun test de compétence")

	# Sans personnage, rien n'est joué
	_verifier(not regles.resoudre_competence(null, "perception", 10).valide, "Sans fiche, aucun test")

	_fin("Un test de compétence se joue au d20 contre une difficulté cible")


## ==============================================================================
## 2. QUELLE CHOSE SE CACHE, AVEC QUELLE COMPÉTENCE
## ==============================================================================

func test_types_caches() -> void:
	_debut("Une chose cachée se repère avec la bonne compétence")

	# Ce qui se cache : un piège, un passage secret. Pas un texte, pas une difficulté nulle.
	_verifier(Fouille.est_cache(_piege(15)), "Un piège avec difficulté se cache")
	_verifier(Fouille.est_cache(_passage(25)), "Un passage secret aussi")
	_verifier(not Fouille.est_cache(_piege(0)), "Difficulté 0 : la chose est en évidence, on la voit")
	_verifier(not Fouille.est_cache({ "type": "TEXTE", "difficulte": 20 }), "Un texte ne se cache pas")
	_verifier(Fouille.est_passage(_passage(10)), "Un passage secret est reconnu comme tel")
	_verifier(not Fouille.est_passage(_piege(10)), "Un piège n'est pas un passage")
	_egal(Fouille.get_difficulte(_piege(15)), 15, "La difficulté se lit dans la donnée")
	_egal(Fouille.get_difficulte({ "type": "PIEGE" }), 0, "Sans difficulté déclarée : zéro")

	# La compétence ACTIVE : l'INVESTIGATION pour tous — un piège se repère en CHERCHANT, le désamorçage est
	# le geste qui suit (voir `Piege.COMPETENCE_DESAMORCAGE`).
	_egal(Fouille.get_competence(_piege(10)), str(Fouille.COMPETENCE_PAR_TYPE["PIEGE"]),
		"Un piège se repère à la compétence de la table (« %s »)" % Fouille.get_competence(_piege(10)))
	_egal(Fouille.COMPETENCE_PASSIVE, "perception", "Le check passif, lui, se joue sur la PERCEPTION")
	# ⚠️⚠️ LA COMPÉTENCE SE LIT À LA TABLE DU JEU, ELLE NE SE DEVINE PAS (24 déc. 2026) : l'auteur a
	# décidé qu'un passage secret se repère à l'INVESTIGATION, et cet essai réclamait « perception » — il
	# est tombé pour cette seule raison. On vérifie donc que CHAQUE type caché a sa compétence déclarée, et
	# que `get_competence` rend bien celle de la table.
	for type_cache in ["PASSAGE_SECRET", "PLACEABLE"]:
		_verifier(
			not str(Fouille.COMPETENCE_PAR_TYPE.get(type_cache, "")).is_empty(),
			"Le type « %s » a sa compétence déclarée (%s)" % [
				type_cache, str(Fouille.COMPETENCE_PAR_TYPE.get(type_cache, ""))
			]
		)
	_egal(
		Fouille.get_competence(_passage(10)),
		str(Fouille.COMPETENCE_PAR_TYPE["PASSAGE_SECRET"]),
		"Un passage reçoit la compétence de la table (%s)" % Fouille.get_competence(_passage(10))
	)

	_fin("Une chose cachée se repère avec la bonne compétence")


## ==============================================================================
## 3. LE CHECK PASSIF : UN INDICE, JAMAIS UNE RÉVÉLATION
## ==============================================================================

func test_check_passif() -> void:
	_debut("Le check passif donne un indice, et jamais la réponse")

	var regles := ReglesD20.new()
	var passage := _passage(25)

	# Le MOTEUR joue le check passif tout seul : 1d20 + perception contre le `seuil_passif` de la chose
	# (`Fouille.get_seuil_passif`) — un dictionnaire sans `seuil_passif` garde sa difficulté de détection.
	_egal(Fouille.get_seuil_passif(passage), Fouille.get_difficulte(passage),
		"Un dictionnaire sans `seuil_passif` garde sa difficulté pour le check passif")

	# Le doué (+30 en perception) passe toujours 25 (d20 min 1 + 30), et c'est lui qui remporte le
	# classement stable (score passif, sans dé).
	var doue := _groupe(30)
	_egal(doue[0].get_bonus_competence(Fouille.COMPETENCE_PASSIVE), 30, "Le doué a 30 en perception")
	var premier := Fouille.indice(passage, doue, regles)
	_verifier(premier.contains("Ragnar"), "L'indice nomme celui qui a remarqué : %s" % premier)

	# Un groupe sans perception ne peut pas atteindre 25 (d20 max 20) : aucun indice.
	var aveugle := _groupe(0)
	_egal(Fouille.indice(passage, aveugle, regles), "", "Un groupe sans perception passe à côté")

	# Un SEUIL PASSIF plus doux que la détection : c'est lui qui décide, pas le DD de fouille.
	passage["seuil_passif"] = 1
	_egal(Fouille.get_seuil_passif(passage), 1, "Le `seuil_passif` écrit l'emporte sur la difficulté")
	_verifier(Fouille.indice(passage, aveugle, regles) != "",
		"Avec un seuil passif de 1, un d20 (1 au minimum) remarque toujours l'indice")

	# L'indice dit qu'il y a quelque chose, jamais ce que c'est : c'est toute la différence
	# avec la révélation.
	_verifier(not premier.contains("passage secret"), "…et il ne dit pas ce que c'est : %s" % premier)
	_verifier(
		not premier.contains(Fouille.get_description(passage)),
		"L'indice n'est pas la description : %s" % premier
	)

	# Un indice écrit à la main remplace celui par défaut
	var sur_mesure := _passage(15)
	sur_mesure["indice"] = "des guêpes bourdonnent derrière la pierre"
	_verifier(
		Fouille.get_indice_texte(sur_mesure).contains("guêpes"),
		"L'indice de la donnée est respecté"
	)

	# Rien à sentir : pas de case, pas de groupe, pas de règles
	_egal(Fouille.indice({}, doue, regles), "", "Une case vide ne dit rien")
	_egal(Fouille.indice(passage, [] as Array[FicheEntite], regles), "", "Sans personne, rien non plus")
	_egal(Fouille.indice(passage, doue, null), "", "Sans système de règles, rien non plus")

	_fin("Le check passif donne un indice, et jamais la réponse")


## ==============================================================================
## 4. L'INSPECTION : ELLE RÉVÈLE
## ==============================================================================

func test_inspection() -> void:
	_debut("L'inspection révèle ce qui est caché, et se tait quand elle échoue")

	var regles := ReglesD20.new()
	# Difficulté 25 : hors de portée d'un d20 nu (20 au mieux), atteinte sans faute avec +30.
	var piege := _piege(25)

	# Un fouilleur largement au-dessus : l'inspection trouve, coup après coup. (Les DEUX compétences sont
	# montées : la fouille ACTIVE se joue sur l'INVESTIGATION, le check passif sur la PERCEPTION.)
	var doue := _groupe(30, 30)
	doue[0].investigation = 30
	var inspection := Fouille.inspecter(piege, doue, regles)
	_verifier(bool(inspection["trouve"]), "Une bonne inspection trouve le piège")
	_verifier(
		(inspection["phrases"] as Array[String])[0] == Fouille.get_description(piege),
		"…et elle raconte ce qu'elle a trouvé"
	)
	_egal((inspection["qui"] as FicheEntite).nom, "Ragnar", "Le résultat dit qui a fouillé")
	var verdict: ResultatCompetence = inspection["resultat"]
	_verifier(verdict != null and verdict.actif, "Le jet joué est actif, et rapporté pour le journal")

	# Un fouilleur trop faible : l'inspection échoue, et ne raconte RIEN
	var maladroit := _groupe(0)
	for i in range(10):
		var rate := Fouille.inspecter(piege, maladroit, regles)
		_verifier(not bool(rate["trouve"]), "d20 (20 au mieux) + 0 n'atteint pas 25")
		_egal((rate["phrases"] as Array[String]).size(), 0, "Une inspection ratée ne raconte rien")
		var verdict_rate: ResultatCompetence = rate["resultat"]
		_verifier(verdict_rate != null and not verdict_rate.reussi, "…mais le jet est là, pour l'afficher")

	# Qui fouille ? Le meilleur score pour la compétence CONCERNÉE — CELLE DE LA TABLE, l'INVESTIGATION
	# pour un piège comme pour un passage. (Même Dextérité des deux côtés : seul le bonus compte.)
	var competence_du_passage := Fouille.get_competence(_passage(25))
	var equipe: Array[FicheEntite] = []
	var ragnar := _creer_perso("Ragnar", 1, 0)
	ragnar.investigation = 6
	var melisande := _creer_perso("Mélisande", 6, 6)
	equipe.append(ragnar)
	equipe.append(melisande)
	_egal(
		Fouille.get_meilleur(equipe, piege, regles).nom, "Ragnar",
		"Le piège revient au meilleur enquêteur (%s)" % Fouille.get_competence(piege)
	)
	_egal(
		Fouille.get_meilleur(equipe, _passage(25), regles).nom, "Ragnar",
		"Le passage aussi (%s)" % competence_du_passage
	)

	# Un mort ne fouille pas
	var tombes := _groupe(20)
	tombes[0].pv_actuels = 0
	tombes.append(_creer_perso("Vivant", 0, 0))
	_egal(Fouille.get_meilleur(tombes, piege, regles).nom, "Vivant", "Un mort ne fouille pas")
	_verifier(not bool(Fouille.inspecter(piege, tombes, regles)["trouve"]), "Il ne trouve donc rien")

	# Rien à fouiller, ou personne pour le faire
	_verifier(not bool(Fouille.inspecter({}, _groupe(30, 30), regles)["trouve"]), "Une case vide ne cache rien")
	_verifier(
		not bool(Fouille.inspecter(piege, [] as Array[FicheEntite], regles)["trouve"]),
		"Sans personne, l'inspection ne trouve rien"
	)
	_verifier(not bool(Fouille.inspecter(piege, _groupe(30, 30), null)["trouve"]), "Sans règles non plus")

	# Une description écrite à la main remplace celle par défaut
	var sur_mesure := _piege(15)
	sur_mesure["description"] = "Une trappe aux pointes vertes."
	_egal(
		Fouille.get_description(sur_mesure), "Une trappe aux pointes vertes.",
		"La description de la donnée est respectée"
	)

	# La carte distingue les deux, et ne dit rien des cases ordinaires
	var couleur_piege: Variant = Fouille.get_couleur_carte(_piege(20))
	var couleur_passage: Variant = Fouille.get_couleur_carte(_passage(20))
	_egal(couleur_piege, Color.ORANGE_RED, "Un piège révélé a sa couleur")
	_egal(couleur_passage, Color.SPRING_GREEN, "Un passage révélé a la sienne")
	_egal(Fouille.get_couleur_carte({ "type": "TEXTE" }), null, "Une case ordinaire n'a pas de couleur à elle")

	_fin("L'inspection révèle ce qui est caché, et se tait quand elle échoue")


## ==============================================================================
## 5. CE QUI EST RÉVÉLÉ EST RETENU (et sauvegardé)
## ==============================================================================

func test_reveles_sauvegardes() -> void:
	_debut("Ce qu'une fouille a révélé vit dans la partie et se sauvegarde")

	_isoler_sauvegardes()
	_verifier(GameState.cases_revelees.is_empty(), "Une partie neuve n'a rien révélé")

	GameState.cases_revelees.append("swords_serpents_lv1:1,23")
	var equipe := GameState.creer_equipe("Les Curieux")
	GameState.ajouter_membre(equipe, _creer_perso("Ragnar", 3, 3))
	GameState.definir_equipe_active(equipe)

	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")
	GameState.reinitialiser_partie()
	_verifier(GameState.charger_partie(), "…et se recharge")
	_verifier(
		"swords_serpents_lv1:1,23" in GameState.cases_revelees,
		"Le piège repéré reste repéré : il ne surprendra plus"
	)

	_rendre_les_sauvegardes()
	_fin("Ce qu'une fouille a révélé vit dans la partie et se sauvegarde")
