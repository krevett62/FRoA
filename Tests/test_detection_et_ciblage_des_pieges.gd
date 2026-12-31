extends Node

## LA DÉTECTION ET LE CIBLAGE D'UN PIÈGE (et d'un placeable caché).
##
## Ce qui est verrouillé ici — le MÉCANISME, jamais une valeur du catalogue :
##  • CIBLAGE : un piège prend l'ÉQUIPE, le PREMIER de l'ordre de marche, ou un membre AU HASARD PONDÉRÉ ;
##    sur un échec cuisant de désamorçage (plus de cinq points), PREMIER et AU_HASARD prennent CELUI QUI
##    DÉSAMORÇAIT, et ÉQUIPE prend toujours tout le monde ;
##  • COMPÉTENCES : la fouille ACTIVE (le bouton Fouiller) se joue sur l'INVESTIGATION, pour un piège comme
##    pour un placeable caché ; le DÉSAMORÇAGE sur « crochetage / désamorçage » ; le CHECK PASSIF sur la
##    PERCEPTION contre le `seuil_passif` de la chose ;
##  • INDÉPENDANCE : l'indice du piège (sur sa FichePiege) et l'indice du placeable caché (sur sa
##    FichePlaceable) sont deux choses distinctes ; le piège parle en premier ;
##  • Le tout marche aussi bien sur une FichePiege seule que portée par un placeable ou dans une case.

var echecs: Array[String] = []


func _init() -> void:
	print("--- Détection et ciblage des pièges ---")
	test_le_piege_se_desamorce_au_crochetage_desamorcage()
	test_la_fouille_active_est_l_investigation()
	test_le_check_passif_se_joue_sur_la_perception_et_le_seuil_passif()
	test_l_indice_du_piege_et_celui_du_placeable_sont_independants()
	test_le_declencheur_est_celui_que_le_piege_prend()
	test_la_fiche_d_un_piege_se_fouille_sans_dictionnaire()
	print("--- fin ---")


func _verifier(condition: bool, message: String) -> void:
	if condition:
		print("  ✓ ", message)
		return
	echecs.append(message)
	push_error("  ✗ " + message)
	assert(condition, message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	_verifier(valeur == attendu, "%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Un personnage d'essai : caractéristiques à 10 (modificateur 0), pour que seul le bonus de compétence
## compte dans les jets.
func _creer_perso(nom_perso: String, pv: int = 60) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom_perso
	perso.pv_max = pv
	perso.pv_actuels = pv
	perso.force = 10
	perso.dexterite = 10
	perso.constitution = 10
	perso.intelligence = 10
	perso.sagesse = 10
	perso.chance = 10
	return perso


func _un_piege(difficulte_detection: int = 0, difficulte_desamorcage: int = 0) -> FichePiege:
	var piege := FichePiege.new()
	piege.nom = "Piège d'essai"
	piege.seuil_detection = difficulte_detection
	piege.seuil_desamorcage = difficulte_desamorcage
	return piege


## Un effet de dégâts fixes, sans sauvegarde : le déclenchement est déterministe.
func _degats_fixes(formule: String = "4") -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.formule = formule
	return effet


func _un_groupe(noms: Array[String]) -> Array[FicheEntite]:
	var membres: Array[FicheEntite] = []
	for nom in noms:
		membres.append(_creer_perso(nom))
	return membres


## ==============================================================================
## 1. DÉSAMORCER = CROCHETAGE / DÉSAMORÇAGE, PAS L'INVESTIGATION
## ==============================================================================

func test_le_piege_se_desamorce_au_crochetage_desamorcage() -> void:
	var regles := ReglesD20.new()
	var piege := _un_piege(0, 25)
	_verifier(piege.get("competence") == null, "La FichePiege n'a plus de champ « competence »")
	_egal(Piege.COMPETENCE_DESAMORCAGE, "desamorcage",
		"Le désamorçage se joue sur la compétence crochetage / désamorçage")

	# Deux membres : l'ENQUÊTEUR (investigation 30, désamorçage 0) et le BRICOLEUR (désamorçage 30, le reste 0).
	var enqueteur := _creer_perso("Enquêteur")
	enqueteur.investigation = 30
	var bricoleur := _creer_perso("Bricoleur")
	bricoleur.desamorcage = 30
	var equipe: Array[FicheEntite] = [enqueteur, bricoleur]

	_egal(Fouille.get_meilleur(equipe, piege, regles).nom, "Enquêteur",
		"Repérer le piège (fouille active) revient au meilleur enquêteur")
	var tentative := Piege.desamorcer(piege, equipe, regles)
	_egal(tentative["qui"].nom, "Bricoleur",
		"Désamorcer revient au meilleur en crochetage / désamorçage, même s'il n'a rien trouvé")
	_verifier(bool(tentative["reussi"]),
		"De 30 en désamorçage, le d20 (1 au pire) + 30 dépasse 25 quoi qu'il arrive")
	_verifier(not bool(tentative["echoue_de_loin"]), "…et l'échec cuisant ne se déclare pas sur une réussite")


## ==============================================================================
## 2. LA FOUILLE ACTIVE EST L'INVESTIGATION
## ==============================================================================

func test_la_fouille_active_est_l_investigation() -> void:
	var regles := ReglesD20.new()
	var piege := _un_piege(15)
	var placeable := FichePlaceable.new()
	placeable.is_hidden = true
	placeable.seuil_detection = 15

	_egal(Fouille.get_competence(piege), "investigation", "Un piège se repère à l'INVESTIGATION")
	_egal(Fouille.get_competence(placeable), "investigation",
		"Un placeable caché aussi (fini la perception pour la fouille active)")
	_egal(Fouille.get_competence({ "type": "PASSAGE_SECRET", "difficulte": 15 }), "investigation",
		"Un passage secret également")
	for type_cache in Fouille.COMPETENCE_PAR_TYPE.keys():
		_egal(str(Fouille.COMPETENCE_PAR_TYPE[type_cache]), "investigation",
			"Le type « %s » se repère à l'investigation" % type_cache)

	# L'ENQUÊTEUR trouve le piège ; le BRICOLEUR, pourtant meilleur en désamorçage, ne le repère pas.
	var enqueteur := _creer_perso("Enquêteur")
	enqueteur.investigation = 30
	var bricoleur := _creer_perso("Bricoleur")
	bricoleur.desamorcage = 30
	var equipe: Array[FicheEntite] = [bricoleur, enqueteur]
	var inspection := Fouille.inspecter(piege, equipe, regles)
	_verifier(bool(inspection["trouve"]), "L'inspection réussit par l'investigation")
	_egal((inspection["qui"] as FicheEntite).nom, "Enquêteur", "…et c'est l'enquêteur qui fouille")

	# Le savoir-faire en désamorçage ne sert pas à REPÉRER : une difficulté hors de portée d'un d20 reste
	# hors de portée, même avec 500 en désamorçage et 0 en investigation.
	var seulement_bricoleur: Array[FicheEntite] = [bricoleur]
	var dur := _un_piege(1000)
	bricoleur.desamorcage = 500
	for i in range(5):
		_verifier(not bool(Fouille.inspecter(dur, seulement_bricoleur, regles)["trouve"]),
			"Même avec 500 en désamorçage, le bricoleur ne repère pas un piège à 1000 d'investigation")

	# Le même piège dans une case : même compétence, même résultat.
	var case_piegee := { "type": "PIEGE", "piege": piege }
	_egal(Fouille.get_competence(case_piegee), "investigation", "La case se lit de la même façon")
	_verifier(bool(Fouille.inspecter(case_piegee, equipe, regles)["trouve"]),
		"La fouille active de la case passe par l'investigation")


## ==============================================================================
## 3. LE CHECK PASSIF : PERCEPTION CONTRE `seuil_passif`
## ==============================================================================

func test_le_check_passif_se_joue_sur_la_perception_et_le_seuil_passif() -> void:
	var regles := ReglesD20.new()
	var piege := _un_piege(25)
	piege.indice = "Un souffle froid près du sol."
	_egal(piege.seuil_passif, 10, "Le seuil passif d'un piège est 10 par défaut")
	_egal(Fouille.get_seuil_passif(piege), piege.seuil_passif, "Fouille lit le seuil passif de la fiche")
	_egal(Fouille.get_indice_texte(piege), "Un souffle froid près du sol.",
		"L'indice du piège vient de sa fiche")

	# Le check passif est un jet DU MOTEUR : 1d20 + perception contre `seuil_passif`. On force donc les
	# issues (un bonus hors d'atteinte ou un seuil impossible) au lieu de parier sur le dé.
	var sourd := _creer_perso("Sourd")
	var equipe_sourde: Array[FicheEntite] = [sourd]
	# Perception 0 : d20 max 20. Un seuil à 25 est hors de portée, un seuil à 1 passe toujours (d20 min 1).
	piege.seuil_passif = 25
	_egal(Fouille.indice(piege, equipe_sourde, regles), "",
		"Perception 0 + d20 max 20 < seuil passif 25 : aucun indice")
	piege.seuil_passif = 1
	var texte := Fouille.indice(piege, equipe_sourde, regles)
	_verifier(texte.contains("Sourd") and texte.contains(piege.indice),
		"Seuil passif 1 : le d20 (1 au minimum) passe et nomme celui qui a remarqué (%s)" % texte)

	# Le check passif prend le meilleur en PERCEPTION, pas le meilleur en investigation.
	var enqueteur := _creer_perso("Enquêteur")
	enqueteur.investigation = 30
	var vigilant := _creer_perso("Vigilant")
	vigilant.perception = 30
	var equipe: Array[FicheEntite] = [enqueteur, vigilant]
	_egal(Fouille.get_meilleur(equipe, piege, regles).nom, "Enquêteur",
		"Pour la fouille active, l'enquêteur est le meilleur")
	# Seuil 25 : le vigilant (d20 min 1 + 30 = 31) passe toujours, l'enquêteur (perception 0, max 20) jamais.
	piege.seuil_passif = 25
	_verifier(Fouille.indice(piege, equipe, regles).contains("Vigilant"),
		"Pour le check passif, c'est le meilleur PERCEVEUR qui remarque")
	piege.seuil_passif = 100
	_egal(Fouille.indice(piege, equipe, regles), "", "Un seuil passif hors d'atteinte ne remarque rien")

	# La même chose sur un PLACEABLE CACHÉ : son propre seuil, son propre indice.
	var trappe := FichePlaceable.new()
	trappe.nom = "Trappe"
	trappe.is_hidden = true
	trappe.seuil_detection = 25
	trappe.seuil_passif = 10
	trappe.indice = "La poussière est dérangée."
	_egal(trappe.seuil_passif, 10, "Le seuil passif d'un placeable est 10 par défaut")
	_egal(Fouille.get_seuil_passif(trappe), 10, "Fouille lit le seuil passif du placeable")
	_egal(Fouille.get_indice_texte(trappe), "La poussière est dérangée.", "…et son indice")
	trappe.seuil_passif = 1
	_verifier(Fouille.indice(trappe, equipe_sourde, regles).contains("La poussière est dérangée."),
		"Le check passif d'un placeable caché donne son indice")
	trappe.seuil_passif = 25
	_egal(Fouille.indice(trappe, equipe_sourde, regles), "",
		"Un seuil passif de placeable à 25 échappe à une perception de 0 (d20 max 20)")

	# L'ancienne forme (dictionnaire) : `seuil_passif` s'il est écrit, sinon la difficulté de détection.
	var ancien := { "type": "PIEGE", "difficulte": 25 }
	_egal(Fouille.get_seuil_passif(ancien), 25, "Un dictionnaire sans seuil passif garde sa difficulté")
	ancien["seuil_passif"] = 10
	_egal(Fouille.get_seuil_passif(ancien), 10, "…et un dictionnaire qui l'écrit est respecté")


## ==============================================================================
## 4. L'INDICE DU PIÈGE ET CELUI DU PLACEABLE SONT INDÉPENDANTS
## ==============================================================================

func test_l_indice_du_piege_et_celui_du_placeable_sont_independants() -> void:
	var regles := ReglesD20.new()
	var membre := _creer_perso("Ragnar")
	# Perception 30 : le jet passif (d20 min 1 + 30) passe toujours le seuil 10 de ses indices.
	membre.perception = 30
	var equipe: Array[FicheEntite] = [membre]

	var piege := _un_piege(20)
	piege.seuil_passif = 10
	piege.indice = "Un cliquetis métallique."
	var placeable := FichePlaceable.new()
	placeable.nom = "Coffre"
	placeable.code = "C"
	placeable.is_hidden = true
	placeable.seuil_detection = 20
	placeable.seuil_passif = 10
	placeable.indice = "Un coffre sous la toile."
	placeable.description_cachee = "Un coffre de bois renforcé."
	placeable.trap = piege

	# 1) La CASE (le placeable et son piège) : le PIÈGE parle d'abord.
	var case_coffre := { "type": "PLACEABLE", "placeable": placeable }
	_egal(Fouille.get_seuil_passif(case_coffre), piege.seuil_passif,
		"Sur une case piégée, le check passif lit d'abord le piège")
	_egal(Fouille.get_indice_texte(case_coffre), "Un cliquetis métallique.",
		"…et son indice est celui du piège")
	_verifier(Fouille.indice(case_coffre, equipe, regles).contains("Un cliquetis métallique."),
		"L'indice affiché est celui du piège")

	# 2) Le PLACEABLE lui-même (passé directement) : son propre indice, jamais celui du piège qu'il porte.
	_egal(Fouille.get_seuil_passif(placeable), 10, "Le placeable garde son propre seuil passif")
	_egal(Fouille.get_indice_texte(placeable), "Un coffre sous la toile.",
		"Le placeable garde son propre indice")
	_verifier(Fouille.indice(placeable, equipe, regles).contains("Un coffre sous la toile."),
		"Mis à part son piège, le placeable donne SON indice")

	# 3) Le piège seul (une FichePiege) : son indice, sans rapport avec le placeable.
	_egal(Fouille.get_indice_texte(piege), "Un cliquetis métallique.", "Le piège seul dit son indice")
	# 4) La fouille ACTIVE révèle le piège (sa description) avant le placeable.
	piege.description = "Des dards sont logés dans le couvercle."
	_egal(Fouille.get_description(case_coffre), "Des dards sont logés dans le couvercle.",
		"La fouille active d'une case piégée révèle le PIÈGE (sa description)")
	_egal(Fouille.get_description(placeable), "Un coffre de bois renforcé.",
		"La fouille active du placeable révèle SA description cachée")


## ==============================================================================
## 5. LE DÉCLENCHEUR : CELUI QUI DÉSAMORÇAIT PREND LE PIÈGE
## ==============================================================================

func test_le_declencheur_est_celui_que_le_piege_prend() -> void:
	var regles := ReglesD20.new()
	var equipe := _un_groupe(["Ragnar", "Vesper"])

	# Un piège PREMIER : sans déclencheur, c'est la tête de troupe (Ragnar) qui le prend.
	var piege := _un_piege(1, 1)
	piege.cible = GameConstants.CiblagePiege.PREMIER
	piege.effets_piege.append(_degats_fixes("4"))
	var equipe_sans := _un_groupe(["Ragnar", "Vesper"])
	Piege.declencher(piege, equipe_sans, regles)
	_egal(equipe_sans[0].pv_actuels, 56, "Sans déclencheur, PREMIER prend le premier de l'ordre de marche")
	_egal(equipe_sans[1].pv_actuels, 60, "…et le second est épargné")

	# Avec Vesper comme déclencheur (échec cuisant de désamorçage), c'est ELLE qui prend, pas Ragnar.
	Piege.declencher(piege, equipe, regles, equipe[1])
	_egal(equipe[0].pv_actuels, 60, "Avec un déclencheur, PREMIER ne prend pas la tête de troupe")
	_egal(equipe[1].pv_actuels, 56, "…il prend celui qui désamorçait")

	# Un piège ÉQUIPE prend tout le monde, déclencheur ou pas.
	var equipe_entiere := _un_groupe(["Ragnar", "Vesper"])
	var piege_equipe := _un_piege(1, 1)
	piege_equipe.cible = GameConstants.CiblagePiege.EQUIPE
	piege_equipe.effets_piege.append(_degats_fixes("4"))
	Piege.declencher(piege_equipe, equipe_entiere, regles, equipe_entiere[1])
	_egal(equipe_entiere[0].pv_actuels, 56, "Un piège ÉQUIPE prend la tête de troupe aussi")
	_egal(equipe_entiere[1].pv_actuels, 56, "…et le déclencheur")

	# Le chemin complet du désamorçage raté : `Piege.desamorcer` désigne le meilleur en désamorçage, qui
	# n'est PAS forcément le premier de l'ordre de marche.
	var piege_du_bricoleur := _un_piege(1, 1000)
	piege_du_bricoleur.cible = GameConstants.CiblagePiege.PREMIER
	piege_du_bricoleur.effets_piege.append(_degats_fixes("4"))
	var enqueteur := _creer_perso("Enquêteur")
	enqueteur.investigation = 30
	var bricoleur := _creer_perso("Bricoleur")
	bricoleur.desamorcage = 30
	var equipe_du_groupe: Array[FicheEntite] = [enqueteur, bricoleur]
	var tentative := Piege.desamorcer(piege_du_bricoleur, equipe_du_groupe, regles)
	_verifier(bool(tentative["echoue_de_loin"]), "Contre 1000, l'échec de désamorçage est cuisant")
	_egal((tentative["qui"] as FicheEntite).nom, "Bricoleur", "…et c'est le bricoleur qui a tenté")
	Piege.declencher(piege_du_bricoleur, equipe_du_groupe, regles, tentative["qui"])
	_egal(enqueteur.pv_actuels, 60, "Le piège PREMIER ne prend pas l'enquêteur, pourtant en tête")
	_egal(bricoleur.pv_actuels, 56, "…il prend le bricoleur, celui qui désamorçait")


## ==============================================================================
## 6. UNE FICHE SE FOUILLE SANS DICTIONNAIRE
## ==============================================================================

func test_la_fiche_d_un_piege_se_fouille_sans_dictionnaire() -> void:
	var regles := ReglesD20.new()
	var enqueteur := _creer_perso("Enquêteur")
	enqueteur.investigation = 30
	enqueteur.perception = 30
	var equipe: Array[FicheEntite] = [enqueteur]

	# `Fouille.inspecter` et `Fouille.indice` acceptent une FICHE directement (pas seulement un dictionnaire).
	var piege := _un_piege(15)
	piege.indice = "Un grésillement."
	piege.description = "Une dalle à pointes, mal jointive."
	var inspection := Fouille.inspecter(piege, equipe, regles)
	_verifier(bool(inspection["trouve"]), "Une FichePiege seule se fouille (elle n'a pas d'`is_empty()`)")
	_egal((inspection["phrases"] as Array[String])[0], "Une dalle à pointes, mal jointive.",
		"…et l'inspection révèle sa description")
	_verifier(Fouille.indice(piege, equipe, regles).contains("Un grésillement."),
		"Et son check passif donne son indice")

	# Le même piège porté par un placeable : la compétence de fouille reste l'investigation, et le texte
	# par défaut du piège reste celui des règles quand la fiche n'écrit pas d'indice.
	var coffre := FichePlaceable.new()
	coffre.nom = "Coffre"
	coffre.code = "C"
	coffre.trap = piege
	var case_coffre := { "type": "PLACEABLE", "placeable": coffre }
	_egal(Fouille.get_competence(case_coffre), "investigation", "Un placeable piégé se repère à l'investigation")
