extends Node

## LES COMPÉTENCES DANS LES TROIS ÉDITIONS DU d20.
##
## La LISTE est commune aux trois éditions (FicheCompetence / Competences : chaque compétence, chacune
## avec sa caractéristique) — c'est ce qui évite trois jeux de règles à apprendre au joueur.
## Ce qui change d'une édition à l'autre, c'est la PROGRESSION :
##   • 3e : des POINTS à chaque niveau, investis dans les compétences de la classe ;
##   • 4e : la moitié du niveau PARTOUT, plus un ENTRAÎNEMENT fixe (+5) sur ce qu'on a choisi ;
##   • 5e : la maîtrise de l'édition, multipliée par le DEGRÉ (à demi, maîtrise, expertise).
##
## Ce que ces tests protègent : la même échelle de bout en bout (un test se joue toujours
## « d20 + caractéristique + bonus »), le fait que la CLASSE décide de ce qu'on peut monter, et
## la séparation nette des deux progressions (les points d'une 3e ne comptent jamais en 5e).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

var _avant_classes: String = ""
var _avant_races: String = ""


func _debut(nom_test: String) -> void:
	echecs.clear()
	_avant_classes = DefinitionsPersonnage.dossier_du_jeu_classes
	_avant_races = DefinitionsPersonnage.dossier_du_jeu_races
	# ⚠️ SANS REPLI FABRIQUÉ PAR LE CODE : ce fichier éprouve le BARDE et le VOLEUR, qui vivent dans les
	# ressources du projet ; on déclare les dossiers de tout le projet pour la durée de l'essai.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	DefinitionsPersonnage.definir_dossiers_du_jeu(_avant_classes, _avant_races)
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


## Une fiche de test : la classe et l'édition suffisent (la définition est lue à la demande).
func _perso(
	id_classe: GameConstants.Classes, edition: GameConstants.EditionD20, niveau: int = 1
) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Cobaye"
	perso.classe = id_classe
	perso.race = GameConstants.Races.HUMAIN
	perso.edition = edition
	perso.level = niveau
	return perso


## ⚠️⚠️ LA DOTATION DE LA 3e SE MONTE, ELLE NE SE LIT PAS DANS LE CATALOGUE (24 déc. 2026) : ces essais
## réclamaient « le Voleur reçoit des points de compétence » au fichier du PROJET, qui ne déclare pas
## `points_competences_par_niveau` (les classes de `d20_custom` ne s'en servent pas) — ils tombaient donc
## pour une DONNÉE, alors que leur sujet est le MÉCANISME des points. On COPIE la classe du projet (ses
## compétences restent les siennes, l'essai ne change que ce qu'il éprouve) et on la rend ensuite : le
## moteur autorise explicitement cette pose (« des static var … pour qu'un test puisse en poser une »).
func _poser_la_dotation(points: int) -> DefinitionClasse:
	var ancienne: DefinitionClasse = DefinitionsPersonnage.get_classe(GameConstants.Classes.VOLEUR)
	if ancienne == null:
		return null
	var dotation: DefinitionClasse = ancienne.duplicate()
	dotation.points_competences_par_niveau = points
	DefinitionsPersonnage._classes[GameConstants.Classes.VOLEUR] = dotation
	return ancienne


func _rendre_la_classe(ancienne: DefinitionClasse) -> void:
	if ancienne != null:
		DefinitionsPersonnage._classes[GameConstants.Classes.VOLEUR] = ancienne


## La première compétence de la classe qui ne fait pas partie d'une paire (« crochetage » et
## « désamorçage » étant la même).
func _une_competence_de_classe(def_classe: DefinitionClasse, rang: int = 0) -> String:
	if def_classe.competences_de_classe.size() > rang:
		return def_classe.competences_de_classe[rang]
	return ""


## Une compétence que la classe N'enseigne PAS (pour vérifier les refus).
func _une_competence_hors_classe(def_classe: DefinitionClasse) -> String:
	for fiche_competence in Competences.get_toutes(int(GameState.systeme_de_regles)):
		if not def_classe.competences_de_classe.has(fiche_competence.id):
			return fiche_competence.id
	return ""


func _d20() -> GameConstants.SystemeRegles:
	var avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	return avant


## ==============================================================================
## 1. LE CATALOGUE COMMUN
## ==============================================================================

func test_le_catalogue_commun() -> void:
	_debut("Le catalogue des compétences, et ses alias")

	var fiches := Competences.get_toutes(int(GameState.systeme_de_regles))
	_verifier(not fiches.is_empty(), "Le catalogue des compétences porte des entrées")

	var ids := PackedStringArray()
	var alias_vu := false
	for fiche_competence in fiches:
		var id := fiche_competence.id
		_verifier(not ids.has(id), "Compétence en double : %s" % id)
		ids.append(id)
		_verifier(not fiche_competence.get_nom_affiche().is_empty(), "%s n'a pas de nom lisible" % id)
		_verifier(
			GameConstants.CARACTERISTIQUES.has(fiche_competence.caracteristique),
			"%s se joue sur une statistique inconnue du moteur (%s)" % [id, fiche_competence.caracteristique]
		)
		_egal(
			GameConstants.get_stat_caracteristique_competence(id), fiche_competence.caracteristique,
			"La caractéristique de %s est lue dans sa fiche" % id
		)
		for nom in fiche_competence.get_tous_les_ids():
			_egal(Competences.competence_principale(nom), id, "…et %s est bien %s" % [nom, id])
			_verifier(
				FicheEntite.COMPETENCES_CONNUES.has(nom), "La fiche ne connaît pas %s" % nom
			)
			if nom != id:
				alias_vu = true
				_egal(
					GameConstants.get_nom_competence(nom), fiche_competence.get_nom_affiche(),
					"…et l'alias %s porte le nom de son savoir" % nom
				)

	# Les deux listes ne doivent pas diverger en silence : tout ce que la fiche connaît est au
	# catalogue, et tout le catalogue est connu de la fiche.
	for nom_connu in FicheEntite.COMPETENCES_CONNUES:
		_verifier(
			Competences.existe(nom_connu),
			"La fiche connaît %s, le catalogue non" % nom_connu
		)
	_verifier(alias_vu, "Le catalogue porte au moins un savoir à plusieurs noms")

	# Un identifiant inconnu retombe sur le nom qu'il porte et la caractéristique par défaut.
	_egal(
		GameConstants.get_stat_caracteristique_competence("competence_qui_n_existe_pas"),
		Competences.CARACTERISTIQUE_PAR_DEFAUT,
		"Une compétence inconnue retombe sur la caractéristique par défaut"
	)

	_fin("Le catalogue des compétences, et ses alias")


## ==============================================================================
## 2. LA 3e ÉDITION : LES POINTS
## ==============================================================================

func test_les_points_de_la_troisieme() -> void:
	_debut("3e : les compétences se paient en points")
	var avant := _d20()

	var perso := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_3)
	var ancienne := _poser_la_dotation(2)
	var def_classe := perso.get_definition_classe()
	_verifier(
		def_classe.points_competences_par_niveau > 0, "Un voleur reçoit des points de compétence"
	)
	_verifier(
		not def_classe.competences_de_classe.is_empty(),
		"…et il a une liste de compétences de classe"
	)

	# Le premier niveau vaut MULTIPLICATEUR_PREMIER_NIVEAU fois la dotation : c'est la règle de la 3e,
	# et elle se lit dans le moteur — pas dans un « 4 » recopié.
	_egal(
		perso.get_points_competences_totaux(),
		def_classe.points_competences_par_niveau * FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU,
		"Niveau 1 : la dotation multipliée par le premier niveau"
	)
	_egal(
		perso.get_points_competences_disponibles(), perso.get_points_competences_totaux(),
		"Rien n'est dépensé au départ"
	)

	var competence := _une_competence_de_classe(def_classe, 0)
	_egal(perso.get_rang_competence(competence), 0, "Aucun rang au départ")
	_verifier(perso.depenser_points_competence(competence, 2), "On peut investir deux points")
	_egal(perso.get_rang_competence(competence), 2, "Le rang suit")
	_egal(
		perso.get_points_competences_disponibles(),
		def_classe.points_competences_par_niveau * FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU - 2,
		"…et ce qu'il reste à distribuer diminue d'autant"
	)
	_egal(perso.get_bonus_competence(competence), 2, "Le test de compétence lit le RANG")

	# Un point de plus qu'il n'en reste : refusé, la fiche ne se met pas dans le rouge.
	_verifier(
		not perso.depenser_points_competence(
			competence, perso.get_points_competences_disponibles() + 1
		),
		"On ne dépense pas plus de points qu'on n'en a"
	)
	# Le plafond de rang de la 3e : niveau + 3.
	_egal(perso.get_rang_maximum(), 4, "Niveau 1 : on ne dépasse pas le rang 4")
	_verifier(
		not perso.depenser_points_competence(competence, 4),
		"Le rang reste plafonné au niveau + 3"
	)

	# ⚠️ La classe décide : une compétence qu'elle n'enseigne pas ne se monte pas.
	var hors_liste := _une_competence_hors_classe(def_classe)
	_verifier(not hors_liste.is_empty(), "On a trouvé une compétence que le voleur n'enseigne pas")
	_verifier(
		not perso.depenser_points_competence(hors_liste),
		"Un voleur ne monte pas une compétence qu'il n'enseigne pas (%s)" % hors_liste
	)
	_egal(
		perso.get_rang_competence(hors_liste), 0, "…et rien n'a été écrit sur la fiche"
	)

	# ⚠️ Le savoir commun : le rang du crochetage est aussi celui du désamorçage.
	if def_classe.competences_de_classe.has("crochetage"):
		_verifier(
			perso.depenser_points_competence("crochetage", 3), "On peut investir dans le crochetage"
		)
		_egal(
			perso.get_rang_competence("desamorcage"), 3,
			"Le désamorçage lit le rang du crochetage"
		)
		_egal(
			perso.get_bonus_competence("desamorcage"), 3,
			"…et le test de désamorçage en profite"
		)
		_egal(
			perso.get_points_competences_depenses(), 5,
			"Les deux gestes ne coûtent qu'une seule fois"
		)

	# Deux niveaux plus haut, la dotation grandit d'autant (et pas du premier niveau).
	var aguerri := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_3, 3)
	_egal(
		aguerri.get_points_competences_totaux(),
		def_classe.points_competences_par_niveau * (FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU + 2),
		"Niveau 3 : la dotation de départ, plus deux niveaux"
	)
	# …et le plafond de rang suit le niveau.
	_egal(aguerri.get_rang_maximum(), 6, "Niveau 3 : le plafond devient 6")

	_rendre_la_classe(ancienne)
	GameState.systeme_de_regles = avant
	_fin("3e : les compétences se paient en points")


## ==============================================================================
## 3. LA 4e ÉDITION : LA MOITIÉ DU NIVEAU + L'ENTRAÎNEMENT
## ==============================================================================

func test_l_entrainement_de_la_quatrieme() -> void:
	_debut("4e : la moitié du niveau partout, un entraînement fixe sur ce qu'on choisit")
	var avant := _d20()

	var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.EditionD20.EDITION_4, 6)
	var def_classe := perso.get_definition_classe()
	_verifier(def_classe.competences_maitrisables > 0, "Un guerrier choisit des compétences")
	var choisie := _une_competence_de_classe(def_classe, 0)
	var autre := _une_competence_de_classe(def_classe, 1)

	# La 4e ajoute la moitié du niveau à TOUT ce qui se compare : une compétence que personne
	# n'a choisie en profite déjà. C'est ce qui la rend plus généreuse que la 5e.
	_egal(perso.get_terme_edition(choisie), 3, "Niveau 6 : la moitié du niveau s'applique déjà")
	_verifier(
		perso.definir_degre_competence(choisie, 1.0), "On peut entraîner une compétence de la classe"
	)
	_egal(
		perso.get_terme_edition(choisie), 3 + FicheEntite.BONUS_ENTRAINEMENT_EDITION_4,
		"…et l'entraînement ajoute son bonus FIXE"
	)
	_egal(
		perso.get_terme_edition(autre), 3,
		"Une compétence non entraînée n'a que la moitié du niveau"
	)

	# Au niveau 1, la moitié du niveau vaut 0 : l'entraînement est alors tout ce qui distingue.
	var debutant := _perso(GameConstants.Classes.GUERRIER, GameConstants.EditionD20.EDITION_4, 1)
	_verifier(
		debutant.definir_degre_competence(choisie, 1.0), "Un débutant peut s'entraîner"
	)
	_egal(
		debutant.get_terme_edition(choisie), FicheEntite.BONUS_ENTRAINEMENT_EDITION_4,
		"Niveau 1 : l'entraînement est tout"
	)

	# ⚠️ Le nombre de choix est borné par la classe, et remettre à zéro rend le choix.
	_verifier(
		debutant.definir_degre_competence(choisie, 0.0), "On peut se raviser et retirer un choix"
	)
	_egal(
		debutant.get_terme_edition(choisie), 0,
		"…et le bonus part avec (au niveau 1, il ne reste rien)"
	)
	var choisis := 0
	for id in def_classe.competences_de_classe:
		if debutant.definir_degre_competence(id, 1.0):
			choisis += 1
	_egal(
		choisis,
		mini(def_classe.competences_maitrisables, def_classe.competences_de_classe.size()),
		"On ne choisit pas plus de compétences que la classe n'en laisse"
	)
	_verifier(
		debutant.definir_degre_competence(choisie, 0.0), "…et on peut de nouveau se raviser"
	)
	_verifier(
		debutant.get_competences_maitrisables_restantes() > 0,
		"Le choix retiré revient dans la réserve"
	)

	GameState.systeme_de_regles = avant
	_fin("4e : la moitié du niveau partout, un entraînement fixe sur ce qu'on choisit")


## ==============================================================================
## 4. LA 5e ÉDITION : LA MAÎTRISE MULTIPLIÉE PAR LE DEGRÉ
## ==============================================================================

func test_les_degres_de_la_cinquieme() -> void:
	_debut("5e : la maîtrise de l'édition, multipliée par le degré")
	var avant := _d20()

	var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.EditionD20.EDITION_5, 5)
	_egal(perso.get_bonus_edition(), 3, "Niveau 5 : la maîtrise vaut 3")
	var choisie := _une_competence_de_classe(perso.get_definition_classe(), 0)

	_egal(perso.get_terme_edition(choisie), 0, "Sans degré, la 5e n'ajoute rien")
	_verifier(perso.definir_degre_competence(choisie, 0.5), "On peut n'être qu'à demi formé")
	_egal(perso.get_terme_edition(choisie), 1, "À demi : la moitié de la maîtrise")
	_verifier(perso.definir_degre_competence(choisie, 1.0), "…puis maîtriser vraiment")
	_egal(perso.get_terme_edition(choisie), 3, "Maîtrisé : la maîtrise entière")
	_verifier(perso.definir_degre_competence(choisie, 2.0), "…puis devenir expert")
	_egal(perso.get_terme_edition(choisie), 6, "Expertise : le double de la maîtrise")

	# Un degré au-delà de l'expertise n'existe pas, et on ne choisit pas hors de sa classe.
	_verifier(
		not perso.definir_degre_competence(choisie, 3.0), "Au-delà de l'expertise, c'est refusé"
	)
	var hors_liste := _une_competence_hors_classe(perso.get_definition_classe())
	_verifier(
		not perso.definir_degre_competence(hors_liste, 1.0),
		"On ne maîtrise pas une compétence que la classe n'enseigne pas"
	)

	# ⚠️ Les deux progressions ne se mélangent jamais : un rang de 3e laissé sur la fiche ne
	# compte pas en 5e, qui ne lit que le degré.
	var voleur := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_5, 5)
	voleur.rangs_competences["crochetage"] = 4
	_egal(
		voleur.get_terme_edition("crochetage"), 0, "Un rang de 3e ne compte pas en 5e"
	)
	_verifier(
		voleur.definir_degre_competence("desamorcage", 1.0),
		"Le désamorçage est de la classe dès que le crochetage l'est"
	)
	_egal(
		voleur.get_terme_edition("crochetage"), 3,
		"Le degré du désamorçage est celui du crochetage"
	)

	GameState.systeme_de_regles = avant
	_fin("5e : la maîtrise de l'édition, multipliée par le degré")


## ==============================================================================
## 5. LE TERME NE SORT PAS DU d20
## ==============================================================================

func test_hors_du_d20_rien_ne_bouge() -> void:
	_debut("Aucun terme d'édition ne s'applique hors du d20")
	var avant := GameState.systeme_de_regles

	# Une fiche du d100 porte elle aussi une édition (sa valeur par défaut) : le terme d'édition d20 ne
	# s'applique pas. En d100, les compétences se paient en POINTS (rangs_competences), sans maîtrise.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var perso := _perso(GameConstants.Classes.WREN, GameConstants.EditionD20.EDITION_5, 5)
	perso.degres_competences["perception"] = 2.0
	_egal(perso.get_bonus_competence("perception"), 0, "En d100, un degré de maîtrise ne s'ajoute pas")
	perso.rangs_competences["perception"] = 3
	_egal(perso.get_bonus_competence("perception"), 3, "…mais les POINTS investis comptent")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(perso.get_bonus_competence("perception"), 6, "En d20, le degré d'expertise compte")

	GameState.systeme_de_regles = avant
	_fin("Aucun terme d'édition ne s'applique hors du d20")


## ==============================================================================
## 6. LES CLASSES N'ENSEIGNENT QUE CE QUI EXISTE
## ==============================================================================

func test_les_classes_enseignent_ce_qui_existe() -> void:
	_debut("Aucune classe n'enseigne une compétence hors catalogue")

	var enseignantes := 0
	for def_classe in DefinitionsPersonnage.get_toutes_classes():
		for id_competence in def_classe.competences_de_classe:
			_verifier(
				Competences.existe(id_competence),
				"%s enseigne une compétence inconnue (%s)" % [def_classe.nom, id_competence]
			)
			_verifier(
				FicheEntite.COMPETENCES_CONNUES.has(id_competence),
				"%s enseigne une compétence que la fiche ne sait pas lire (%s)" % [
					def_classe.nom, id_competence
				]
			)
		if not def_classe.competences_de_classe.is_empty():
			enseignantes += 1
		# On ne peut pas laisser CHOISIR plus de compétences qu'on n'en enseigne, et une classe
		# qui n'enseigne rien ne peut rien faire choisir.
		_verifier(
			def_classe.competences_maitrisables <= def_classe.competences_de_classe.size(),
			"%s laisse choisir plus de compétences qu'elle n'en enseigne" % def_classe.nom
		)
		_verifier(
			def_classe.points_competences_par_niveau >= 0,
			"%s annonce un nombre de points négatif" % def_classe.nom
		)

	_verifier(enseignantes > 0, "Au moins une classe enseigne quelque chose")
	_fin("Aucune classe n'enseigne une compétence hors catalogue")


## ==============================================================================
## 7. LE PETIT MOT DE LA FICHE
## ==============================================================================
## Un bonus de compétence ne dit pas POURQUOI il vaut ce qu'il vaut : la fiche pose donc un SIGLE à
## côté (FicheEntite.get_marque_competence). Ce sigle n'est pas le même d'une édition à l'autre —
## c'est justement ce qui rend les trois lisibles.

func test_les_marques_de_la_fiche() -> void:
	_debut("Chaque édition a SON mot pour expliquer un bonus")
	var avant := _d20()

	# 3e : le RANG, et rien d'autre. (La dotation se monte : voir `_poser_la_dotation`.)
	var ancienne := _poser_la_dotation(2)
	var trois := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_3)
	_egal(
		trois.get_marque_competence("crochetage"), "",
		"3e : rien à dire tant qu'aucun point n'est mis"
	)
	_verifier(trois.depenser_points_competence("crochetage", 3), "…on investit trois points")
	_egal(trois.get_marque_competence("crochetage"), "R3", "3e : le sigle est le RANG")
	_verifier(trois.retirer_points_competence("crochetage", 3), "…et on peut tout reprendre")
	_egal(trois.get_marque_competence("crochetage"), "", "Le rang parti, le mot part avec")
	_verifier(
		not trois.retirer_points_competence("crochetage"), "On ne retire pas ce qu'on n'a pas"
	)

	# 4e : un seul état, « entraînée ».
	var quatre := _perso(GameConstants.Classes.GUERRIER, GameConstants.EditionD20.EDITION_4)
	_egal(quatre.get_marque_competence("athletisme"), "", "4e : rien tant qu'on n'a rien choisi")
	_verifier(quatre.definir_degre_competence("athletisme", 1.0), "…on entraîne")
	_egal(quatre.get_marque_competence("athletisme"), "M", "4e : entraînée se dit M (un seul degré)")

	# 5e : les trois degrés, chacun son mot (le voleur, qui enseigne les deux compétences testées).
	var cinq := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_5)
	_egal(cinq.get_marque_competence("acrobaties"), "", "5e : rien sans degré")
	_verifier(cinq.definir_degre_competence("acrobaties", 0.5), "…à demi")
	_egal(cinq.get_marque_competence("acrobaties"), "D", "5e : la demi-maîtrise se dit D")
	_verifier(cinq.definir_degre_competence("acrobaties", 2.0), "…puis expert")
	_egal(
		cinq.get_marque_competence("acrobaties"), "E",
		"5e : l'expertise se dit E (le degré le plus haut)"
	)

	# Les deux gestes d'un même savoir portent le même mot, comme ils portent le même rang.
	_verifier(cinq.definir_degre_competence("crochetage", 1.0), "Le crochetage se maîtrise")
	_egal(
		cinq.get_marque_competence("desamorcage"), "M",
		"…et le désamorçage dit la même chose"
	)

	_rendre_la_classe(ancienne)
	GameState.systeme_de_regles = avant
	_fin("Chaque édition a SON mot pour expliquer un bonus")


## ==============================================================================
## 8. LE SÉLECTEUR DE COMPÉTENCES (l'écran)
## ==============================================================================
## Il est construit SUR le catalogue et n'écrit rien lui-même : chaque geste passe par l'API de la
## fiche. Ce test vérifie donc les deux choses qui peuvent casser sans bruit : qu'il liste bien
## toutes les compétences, et que ses boutons écrivent vraiment sur la fiche.

func test_le_selecteur_de_competences() -> void:
	_debut("Le sélecteur liste le catalogue et paie par l'API de la fiche")
	var avant := _d20()

	# La dotation se monte : c'est le sujet de l'écran (le « + » paie par l'API de la fiche).
	var ancienne := _poser_la_dotation(2)
	var perso := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_3)
	var selecteur := SelecteurCompetences.new()
	add_child(selecteur)
	selecteur.ouvrir(perso, "Test")

	_egal(
		selecteur._lignes.size(), Competences.get_toutes(int(GameState.systeme_de_regles)).size(),
		"Une ligne par compétence du catalogue"
	)
	# Le geste du « + » est celui d'un clic : il passe par depenser_points_competence.
	selecteur._on_point("perception", 1)
	_egal(perso.get_rang_competence("perception"), 1, "Le « + » investit un point")
	selecteur._on_point("perception", -1)
	_egal(perso.get_rang_competence("perception"), 0, "Le « − » le reprend")

	# Et sur une compétence que la classe n'enseigne pas, le geste ne fait rien : c'est la FICHE
	# qui refuse, pas l'écran qui se protège.
	var hors_liste := _une_competence_hors_classe(perso.get_definition_classe())
	selecteur._on_point(hors_liste, 1)
	_egal(
		perso.get_rang_competence(hors_liste), 0,
		"Le sélecteur ne peut pas monter ce que la classe n'enseigne pas"
	)

	# ⚠️ On libère TOUT DE SUITE : le sélecteur est une fenêtre EXCLUSIVE, et une seule peut
	# l'être à la fois. `queue_free()` attendrait la fin de l'image — or un test ne joue aucune
	# image, et le sélecteur resterait alors exclusif pour le fichier de tests suivant (qui n'a
	# rien à voir avec les compétences et verrait sa propre fenêtre refusée).
	selecteur.hide()
	selecteur.free()
	_rendre_la_classe(ancienne)
	GameState.systeme_de_regles = avant
	_fin("Le sélecteur liste le catalogue et paie par l'API de la fiche")


## ==============================================================================
## 9. LE BONUS AFFICHÉ EST CELUI QU'ON JETTE
## ==============================================================================
## ⚠️ La fiche sépare deux choses, et c'est voulu :
##   • get_bonus_competence() est la PART DE LA COMPÉTENCE — le rang de la 3e, le degré de la 4e/5e,
##     un don, la race, le bonus de naissance de l'archétype. C'est ce que les règles additionnent à
##     la caractéristique ;
##   • get_total_competence() est la SOMME, celle qu'un joueur lit sur sa feuille (« Athlétisme +4 »)
##     et celle qu'il jette : « d20 + modificateur de la caractéristique + bonus ».
## Les confondre compterait la caractéristique DEUX FOIS (ReglesD20.resoudre_competence l'ajoute
## déjà) ; n'afficher que la première faisait lire « Athlétisme +0 » à un personnage de Force 18.

func test_le_bonus_affiche_est_celui_qu_on_jette() -> void:
	_debut("Le bonus de compétence affiché comprend la caractéristique, et se jette tel quel")
	var avant := _d20()

	# Force 18 (+4), Dextérité 10 (0), Sagesse 10 (0), Intelligence 8 (−1) : les quatre cas.
	var perso := _perso(GameConstants.Classes.GUERRIER, GameConstants.EditionD20.EDITION_5)
	perso.force = 18
	perso.dexterite = 10
	perso.sagesse = 10
	perso.intelligence = 8
	perso.appliquer_definition_classe()

	_egal(perso.get_modificateur("force"), 4, "Force 18 vaut +4")
	_egal(perso.get_bonus_competence("athletisme"), 0, "Le champ seul ne porte PAS la caractéristique")
	_egal(perso.get_total_competence("athletisme"), 4, "L'Athlétisme s'affiche à +4, la Force comprise")
	_egal(perso.get_total_competence("acrobaties"), 0, "Une Dextérité de 10 n'apporte rien")
	_egal(perso.get_total_competence("investigation"), -1, "L'Investigation sur une Intelligence de 8 vaut −1")
	_egal(perso.get_explication_competence("athletisme"), "FOR +4", "L'infobulle nomme la caractéristique")
	_egal(perso.get_explication_competence("acrobaties"), "", "…et se tait quand elle n'apporte rien")

	# ⭐ LE CONTRAT QUI COMPTE : ce nombre EST le SCORE passif stable (« 10 + caractéristique +
	# bonus ») qui classe les membres du groupe ; le check passif du moteur y ajoute son d20.
	var regles := ReglesD20.new()
	for id in FicheEntite.COMPETENCES_CONNUES:
		_egal(
			regles.get_score_competence(perso, id), ReglesD20.PRISE_PASSIVE + perso.get_total_competence(id),
			"Le score passif de « %s » vaut 10 + ce que la fiche affiche" % id
		)
		var resultat := regles.resoudre_competence(perso, id, 15, true)
		_verifier(
			resultat.jet >= 1 and resultat.jet <= ReglesD20.DE_TOUCHE,
			"Le check passif de « %s » lance un d20 (%d)" % [id, resultat.jet]
		)
		_egal(
			resultat.total, resultat.jet + perso.get_total_competence(id),
			"Le jet passif de « %s » ajoute le d20 à ce que la fiche affiche" % id
		)

	# Un degré s'AJOUTE à la caractéristique, sans jamais la remplacer. On le pose sur une
	# compétence que la classe enseigne vraiment — c'est elle qui autorise le degré.
	var voleur := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_5)
	voleur.dexterite = 16
	voleur.appliquer_definition_classe()
	var la_competence := _une_competence_de_classe(voleur.get_definition_classe())
	_verifier(not la_competence.is_empty(), "Le voleur enseigne au moins une compétence")
	if not la_competence.is_empty():
		voleur.definir_degre_competence(la_competence, 1.0)
		_verifier(
			voleur.get_bonus_competence(la_competence) > 0,
			"Le degré a bien ajouté sa part (%s)" % la_competence
		)
		_egal(
			voleur.get_total_competence(la_competence),
			voleur.get_modificateur(GameConstants.get_stat_caracteristique_competence(la_competence))
				+ voleur.get_bonus_competence(la_competence),
			"Le total additionne la caractéristique ET la part de la compétence, jamais l'une OU l'autre"
		)

	# En d100, le total est « stat base + compétence + bonus » : la caractéristique est prise comme un
	# TOUT (valeur brute, sans le modificateur d20) et les points investis comptent dans la compétence.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	perso.perception = 5
	var stat_perception := GameConstants.get_stat_caracteristique_competence("perception")
	var valeur_stat := perso.get_stat_totale(stat_perception)
	_egal(
		perso.get_total_competence("perception"), valeur_stat + 5,
		"En d100, le total additionne la caractéristique (valeur brute) et la compétence"
	)
	perso.rangs_competences["perception"] = 2
	_egal(
		perso.get_total_competence("perception"), valeur_stat + 5 + 2,
		"…et les points investis s'y ajoutent"
	)
	perso.degres_competences["perception"] = 2.0
	_egal(
		perso.get_total_competence("perception"), valeur_stat + 5 + 2,
		"…mais pas un degré de maîtrise : il n'y a pas de maîtrise en d100"
	)
	_egal(
		perso.get_total_competence("athletisme"),
		perso.get_stat_totale(GameConstants.get_stat_caracteristique_competence("athletisme")),
		"Sans champ ni point, une compétence d100 vaut la valeur brute de sa caractéristique"
	)
	_egal(
		perso.get_explication_competence("perception"),
		"%s %d" % [GameConstants.get_abrege_stat(stat_perception), valeur_stat],
		"…et l'infobulle nomme la caractéristique et sa valeur brute"
	)

	GameState.systeme_de_regles = avant
	_fin("Le bonus de compétence affiché comprend la caractéristique, et se jette tel quel")


## Combien de MENUS DÉROULANTS vivent dans la fenêtre du sélecteur (les enfants du conteneur et
## ceux des lignes). Le joueur en voyait un par compétence — « maîtrise ▾ » : il ne doit plus en
## rester un seul, quelle que soit l'édition.
func _compter_les_menus(noeud: Node) -> int:
	var total := 0
	for enfant in noeud.get_children():
		if enfant is OptionButton:
			total += 1
		total += _compter_les_menus(enfant)
	return total


## ==============================================================================
## 10. LE DEGRÉ NE SE CHOISIT PAS : DEMI-MAÎTRISE ET EXPERTISE SONT DES TRAITS DE CLASSE
## ==============================================================================
## ⚠️ L'écran n'offre AUCUN menu de degrés, et c'est une règle, pas un oubli : à la création on
## coche des compétences, qui sont MAÎTRISÉES, un point c'est tout. La demi-maîtrise est un trait de
## classe (le barde en a partout, même hors de sa liste) et l'expertise un second choix, limité à
## ce que la classe accorde par niveau (le voleur : une à la création, une seconde au niveau 6).

func test_la_demi_maitrise_et_l_expertise_viennent_de_la_classe() -> void:
	_debut("Le degré ne se choisit pas : demi-maîtrise et expertise viennent de la classe")
	var avant := _d20()

	# --- LE BARDE : la moitié de la maîtrise sur TOUT ce qu'il ne maîtrise pas ------------------
	var barde := _perso(GameConstants.Classes.BARDE, GameConstants.EditionD20.EDITION_5)
	barde.appliquer_definition_classe()
	_verifier(barde.get_definition_classe().demi_maitrise, "Le barde porte la demi-maîtrise (trait de classe)")
	_egal(
		barde.get_degre_competence("athletisme"), FicheEntite.DEMI_MAITRISE,
		"…y compris HORS de sa liste de classe"
	)
	_verifier(not barde.competence_est_maitrisee("athletisme"), "Une demi-maîtrise n'est PAS une maîtrise")
	_egal(barde.get_marque_competence("athletisme"), "D", "…et la fiche le dit")
	_egal(barde.get_bonus_competence("athletisme"), 1, "Niveau 1 en 5e : la demi-maîtrise vaut +1 (la moitié de 2)")

	# Un degré CHOISI prend le pas sur la demi-maîtrise : les deux ne s'additionnent jamais.
	var dans_liste := _une_competence_de_classe(barde.get_definition_classe())
	_verifier(not dans_liste.is_empty(), "Le barde enseigne au moins une compétence")
	if not dans_liste.is_empty():
		_verifier(
			barde.definir_degre_competence(dans_liste, FicheEntite.MAITRISE),
			"On maîtrise ce que la classe enseigne (%s)" % dans_liste
		)
		_egal(barde.get_degre_competence(dans_liste), FicheEntite.MAITRISE, "…et la maîtrise prend le pas")
		_egal(barde.get_marque_competence(dans_liste), "M", "…le sigle change aussi")
		_verifier(not barde.competence_est_maitrisee("athletisme"), "Les autres restent à demi")

	# --- LE VOLEUR : une expertise à la création, une seconde au niveau 6 ----------------------
	var voleur := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_5)
	voleur.appliquer_definition_classe()
	_egal(voleur.get_expertises_accordees(), 1, "Le voleur a une expertise au niveau 1")
	_verifier(
		not voleur.definir_expertise_competence("perception", true),
		"Une compétence NON maîtrisée ne peut pas être expertisée"
	)
	var premiere := _une_competence_de_classe(voleur.get_definition_classe())
	var seconde := _une_competence_de_classe(voleur.get_definition_classe(), 1)
	_verifier(not premiere.is_empty() and not seconde.is_empty(), "Le voleur enseigne au moins deux compétences")
	voleur.definir_degre_competence(premiere, FicheEntite.MAITRISE)
	_verifier(voleur.definir_expertise_competence(premiere, true), "…mais une fois maîtrisée, oui")
	_egal(voleur.get_degre_competence(premiere), FicheEntite.EXPERTISE, "L'expertise double la maîtrise")
	_egal(voleur.get_marque_competence(premiere), "E", "…et la fiche le dit : expertise = E")
	_egal(voleur.get_expertises_restantes(), 0, "Le voleur a donné son expertise de niveau 1")

	voleur.definir_degre_competence(seconde, FicheEntite.MAITRISE)
	_verifier(
		not voleur.definir_expertise_competence(seconde, true),
		"…et n'en a plus pour une seconde au niveau 1"
	)
	# Se raviser : décocher ramène à la MAÎTRISE et rend le choix (l'expertise se perd, le savoir non).
	_verifier(voleur.definir_expertise_competence(premiere, false), "On peut décocher son expertise")
	_egal(voleur.get_degre_competence(premiere), FicheEntite.MAITRISE, "…la compétence reste maîtrisée")
	_egal(voleur.get_expertises_restantes(), 1, "…et l'expertise est de nouveau à donner")

	# ⚠️ Le NIVEAU se pose APRÈS l'application de la classe : c'est elle qui remet le personnage au
	# niveau 1 quand on lui donne ses tables de départ (voir appliquer_definition_classe).
	voleur.level = 6
	_egal(voleur.get_expertises_accordees(), 2, "Au niveau 6, le voleur en reçoit une seconde")

	# --- LE SÉLECTEUR : aucun menu de degré, une case d'expertise SEULEMENT où elle sert --------
	var selecteur := SelecteurCompetences.new()
	add_child(selecteur)
	selecteur.ouvrir(voleur, "Test")
	var avec_case := 0
	for id in selecteur._lignes:
		var ligne: Dictionary = selecteur._lignes[id]
		_verifier(not ligne.has("degre"), "Aucun menu de degré ne doit exister (ligne « %s »)" % id)
		if ligne.has("expertise"):
			avec_case += 1
	_egal(
		avec_case, Competences.get_toutes(int(GameState.systeme_de_regles)).size(),
		"Un voleur voit la case d'expertise sur chacune des compétences du système"
	)
	# ⭐ LA PREUVE STRUCTURELLE : on compte les VRAIS widgets du menu — il ne doit rester AUCUN
	# OptionButton dans la fenêtre. C'est ce que le joueur voyait (« maîtrise ▾ ») sur les lignes.
	_egal(_compter_les_menus(selecteur), 0, "La fenêtre ne contient plus aucun menu déroulant")
	# ⚠️ On libère TOUT DE SUITE : le sélecteur est une fenêtre EXCLUSIVE, et une seule peut l'être.
	selecteur.hide()
	selecteur.free()

	var mage := _perso(GameConstants.Classes.MAGE, GameConstants.EditionD20.EDITION_5)
	mage.appliquer_definition_classe()
	_egal(mage.get_expertises_accordees(), 0, "Un mage n'a aucune expertise")
	_egal(mage.get_degre_competence("athletisme"), 0.0, "…ni de demi-maîtrise : son degré part de zéro")
	var sans_case := SelecteurCompetences.new()
	add_child(sans_case)
	sans_case.ouvrir(mage, "Test")
	for id in sans_case._lignes:
		_verifier(
			not (sans_case._lignes[id] as Dictionary).has("expertise"),
			"Un mage ne voit aucune case d'expertise (ligne « %s »)" % id
		)
	sans_case.hide()
	sans_case.free()

	# Et une édition qui paie autrement n'en a jamais eu : la 4e entraîne, elle ne gradue pas.
	# ⚠️ Comme le niveau, l'ÉDITION se pose APRÈS la classe : appliquer_definition_classe recopie
	# celle de la classe sur la fiche, et un voleur est conçu pour la 5e.
	var ancien := _perso(GameConstants.Classes.VOLEUR, GameConstants.EditionD20.EDITION_4)
	ancien.appliquer_definition_classe()
	ancien.edition = GameConstants.EditionD20.EDITION_4
	var selecteur_vieux := SelecteurCompetences.new()
	add_child(selecteur_vieux)
	selecteur_vieux.ouvrir(ancien, "Test")
	for id in selecteur_vieux._lignes:
		var ligne: Dictionary = selecteur_vieux._lignes[id]
		_verifier(not ligne.has("degre"), "Aucun menu de degré en 4e (ligne « %s »)" % id)
		_verifier(not ligne.has("expertise"), "Aucune expertise en 4e (ligne « %s »)" % id)
	selecteur_vieux.hide()
	selecteur_vieux.free()

	GameState.systeme_de_regles = avant
	_fin("Le degré ne se choisit pas : demi-maîtrise et expertise viennent de la classe")
