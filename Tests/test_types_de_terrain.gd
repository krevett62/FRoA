extends Node

## ⭐⭐⭐⭐⭐ LES TYPES DE TERRAIN (23 déc. 2026) : ce qu'une case peut dire d'ELLE-MÊME — son prix, ce qu'elle
## refuse, et la couleur sous laquelle on la peint.
##
## Demande de l'auteur : « l'effet doit pouvoir influencer : (1) l'attaque/défense des créatures, (2) le coût de
## déplacement, (3) les classes/races autorisées à le franchir, (4) potentiellement un effet répétable ou non ».
##
## ⚠️⚠️ CETTE SUITE ÉPROUVE CE QU'UNE CASE DIT D'ELLE-MÊME ET RIEN D'AUTRE : son PRIX (un flottant, demi-cases
## comprises), ce qu'elle REFUSE (infranchissable, classes, races), la COULEUR sous laquelle on la peint — et,
## depuis le 23 déc. 2026, ses TROIS MOMENTS d'effet (voir la section 4 ter). ⭐ Ce que l'ÉCRAN en fait (poser
## l'effet, le reprendre, déclencher l'événement) s'éprouve là où l'écran vit : `test_combat_tactical` fait
## marcher un héros sur une case peinte et regarde ce que le sol lui a fait.
##
## ⚠️⚠️ ELLE FABRIQUE SON PROPRE CATALOGUE (voir `TypesDeTerrain.dossier`, redirectible comme celui des terrains
## de combat, des affixes et des régions) : elle n'a besoin d'aucun type du jeu, elle n'en modifie aucun, et tout
## ce qu'elle écrit va dans `user://sauvegardes_test` — jamais dans le projet.
## ⚠️ AUCUN TYPE DU CATALOGUE N'EST RECOPIÉ : les siens sont montés ici, en code, pour ce qu'ils ont de
## particulier. ⚠️ ET AUCUNE VALEUR DE GameConstants N'EST RECOPIÉE : le prix d'une case ordinaire se LIT
## (`PlateauTactique.COUT_PAR_DEFAUT`), et les attentes s'en déduisent.

const DOSSIER_DU_TEST: String = "user://sauvegardes_test/types_de_terrain_du_test"

## ⭐⭐⭐⭐⭐ LA DEMI-CASE VIENT DE L'AUTEUR, mot pour mot : « juste le coût en float pas en int (ex cout de 1.5
## cases) ». C'est la SEULE valeur écrite en dur de ce fichier, et ce n'est PAS une donnée du jeu recopiée : c'est
## l'exemple de sa demande, celui sur lequel la règle des flottants a été écrite et vérifiée.
const UNE_CASE_ET_DEMIE: float = 1.5

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	_ecrire_le_catalogue()
	TypesDeTerrain.dossier = DOSSIER_DU_TEST
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	TypesDeTerrain.dossier = TypesDeTerrain.DOSSIER_TYPES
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


## UN TYPE DE TERRAIN MONTÉ ICI, pour ce qu'il a de particulier — jamais lu dans le catalogue du jeu.
func _un_type(id_type: String, prix: float = 0.0) -> FicheTypeDeTerrain:
	var type_du_sol := FicheTypeDeTerrain.new()
	type_du_sol.id = id_type
	type_du_sol.nom = id_type
	type_du_sol.prix_d_entree = prix
	return type_du_sol


## Un type qui se barre tout seul, sans aucun mur posé à côté : c'est ce qui prouve que le plateau n'a pas deux
## sortes d'obstacles.
func _une_falaise() -> FicheTypeDeTerrain:
	var falaise := _un_type("falaise")
	falaise.infranchissable = true
	return falaise


## Un bois que seuls les elfes franchissent — aucune classe n'y est nommée, donc c'est bien la RACE qu'on éprouve.
func _un_bois_elfique() -> FicheTypeDeTerrain:
	var bois := _un_type("bois_elfique")
	bois.races_autorisees = [GameConstants.Races.ELFE] as Array[GameConstants.Races]
	return bois


## Le catalogue du test : un type, et un fichier qui n'en est pas un.
func _ecrire_le_catalogue() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_DU_TEST)

	var marais := _un_type("marais", UNE_CASE_ET_DEMIE)
	marais.nom = "Marais"
	_egal(
		ResourceSaver.save(marais, DOSSIER_DU_TEST.path_join("marais.tres")),
		OK,
		"Le type du test s'écrit dans le dossier du test"
	)

	# ⚠️ UN FICHIER QUI N'EST PAS UN TYPE DE TERRAIN, POSÉ LÀ : le catalogue doit l'ignorer sans crier — c'est la
	# convention de tous les catalogues du projet, et c'est ce qui permet de poser un essai dans un dossier.
	var intrus := FicheTerrainCombat.new()
	intrus.id = "pas_un_type_de_terrain"
	_egal(
		ResourceSaver.save(intrus, DOSSIER_DU_TEST.path_join("intrus.tres")),
		OK,
		"Un fichier étranger au catalogue s'écrit sans erreur"
	)


## ==============================================================================
## 1. LE PRIX : UN TYPE LE FIXE, ET CE PEUT ÊTRE UNE DEMI-CASE
## ==============================================================================

func test_le_prix_dune_case_est_un_flottant() -> void:
	_debut("Un type de terrain fixe le prix de sa case — et il peut valoir une demi-case")

	var plateau := PlateauTactique.new(5, 3)
	var ordinaire := Vector2i(0, 0)
	var bourbier := Vector2i(1, 1)
	var muet := Vector2i(2, 2)

	# ⚠️⚠️ LES PRIX SONT POSÉS DANS `types` ET NULLE PART AILLEURS, et c'est LA propriété qui compte : une case
	# peinte n'a pas à recopier son prix dans `couts` — deux dictionnaires à tenir d'accord finiraient par se
	# contredire. Un appelant qui peint une carte n'a donc qu'une écriture à faire par case.
	plateau.types[bourbier] = _un_type("marais", UNE_CASE_ET_DEMIE)
	plateau.types[muet] = _un_type("colline")

	_egal(
		plateau.cout_de(ordinaire), PlateauTactique.COUT_PAR_DEFAUT,
		"Une case sans type se traverse au prix ordinaire"
	)
	_egal(plateau.cout_de(bourbier), UNE_CASE_ET_DEMIE, "…une case de marais vaut une case et demie")
	_verifier(
		plateau.cout_de(bourbier) > PlateauTactique.COUT_PAR_DEFAUT,
		"…donc STRICTEMENT plus cher qu'un sol ordinaire : la demi-case n'a pas été perdue en route"
	)
	_egal(
		plateau.cout_de(muet), PlateauTactique.COUT_PAR_DEFAUT,
		"Un type qui ne dit rien de son prix (0) laisse la case au prix normal"
	)
	_egal(plateau.terrain_de(bourbier).id, "marais", "Le plateau sait quel type est posé où")
	_egal(plateau.terrain_de(ordinaire), null, "…et une case sans type n'en porte aucun")

	_fin("Un type de terrain fixe le prix de sa case — et il peut valoir une demi-case")


func test_une_demi_case_se_paie_en_plus() -> void:
	_debut("Un pas dans une case à 1,5 coûte un demi-pas de plus qu'un pas ordinaire")

	var plateau := PlateauTactique.new(4, 2)
	var depart := Vector2i(0, 0)
	var pas_vers_la_droite: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]

	# ⚠️ ON MESURE LE MÊME PAS DEUX FOIS, AVEC ET SANS LE TYPE : l'écart EST la demi-case, et il se déduit du prix
	# d'un pas ordinaire au lieu d'être écrit ici. L'essai reste donc juste si l'auteur retouche ses prix.
	var pas_ordinaire := plateau.prix_du_chemin(pas_vers_la_droite)
	plateau.types[Vector2i(1, 0)] = _un_type("marais", UNE_CASE_ET_DEMIE)
	var pas_dans_le_marais := plateau.prix_du_chemin(pas_vers_la_droite)

	_egal(
		pas_dans_le_marais, pas_ordinaire + pas_ordinaire / 2.0,
		"Le pas dans le marais vaut le pas ordinaire plus la moitié d'un pas"
	)

	# ⭐⭐ ET LE BUDGET SUIT LA MÊME RÈGLE QUE LES DIAGONALES : le total est arrondi vers le bas, donc on ENTRE
	# dans une case à 1,5 avec un seul point — mais on ne la traverse pas pour aller plus loin sans payer.
	var un_point := plateau.cases_accessibles(depart, 1)
	_verifier(un_point.has(Vector2i(1, 0)), "Avec un point de mouvement, on entre dans le marais")
	_verifier(
		not un_point.has(Vector2i(2, 0)),
		"…mais pas au-delà : traverser le marais et sortir coûte plus d'un point"
	)
	var deux_points := plateau.cases_accessibles(depart, 2)
	_verifier(deux_points.has(Vector2i(2, 0)), "Avec deux points, la case d'au-delà du marais est atteignable")

	_fin("Un pas dans une case à 1,5 coûte un demi-pas de plus qu'un pas ordinaire")


## ==============================================================================
## 2. LE FRANCHISSEMENT : UN TYPE QUI SE BARRE, ET UN TYPE QUI SÉLECTIONNE
## ==============================================================================

func test_un_terrain_infranchissable_barre_le_passage() -> void:
	_debut("Un terrain infranchissable se contourne — sans être inscrit comme mur")

	var plateau := PlateauTactique.new(3, 3)
	var falaise := Vector2i(1, 1)

	# ⚠️⚠️ LE TYPE EST POSÉ SANS AUCUN MUR, ET C'EST TOUT LE POINT DE CET ESSAI : le plateau n'a pas deux sortes
	# d'obstacles. Un type qui se barre lui-même doit suffire à faire refuser le passage comme à le dessiner.
	plateau.types[falaise] = _une_falaise()

	_verifier(
		not plateau.est_obstacle(falaise),
		"Le plateau n'a AUCUN mur déclaré sur cette case — c'est le type qui parle"
	)
	_verifier(
		not plateau.terrain_laisse_passer(falaise, null),
		"…et pourtant il refuse le passage"
	)
	_verifier(
		not plateau.chemin_vers(Vector2i(0, 1), Vector2i(2, 1)).has(falaise),
		"Le chemin la contourne au lieu de la traverser"
	)
	_verifier(
		not plateau.est_libre_pour(falaise),
		"…et on ne s'y arrête pas non plus (c'est la même porte)"
	)

	# ⚠️ ET DANS UN COULOIR D'UNE CASE, ELLE FERME LE PASSAGE POUR DE BON : c'est la mesure qu'avait value la règle
	# des gisants, et elle vaut ici pour la même raison — un type qui barre barre.
	var couloir := PlateauTactique.new(3, 1)
	couloir.types[Vector2i(1, 0)] = _une_falaise()
	_verifier(
		couloir.chemin_vers(Vector2i(0, 0), Vector2i(2, 0)).is_empty(),
		"Dans un couloir d'une case, un terrain infranchissable ferme le passage"
	)

	# ⭐ ET UNE FICHE DE TERRAIN LA POSE COMME UN MUR (voir `FicheTerrainCombat.creer_plateau`) : la case devient
	# alors un obstacle ordinaire, ce qui la fait dessiner comme un mur par l'écran qui n'a pas de carte à peindre.
	var fiche := FicheTerrainCombat.new()
	fiche.largeur = 3
	fiche.hauteur = 3
	fiche.cases[falaise] = _une_falaise()
	_verifier(
		fiche.creer_plateau().est_obstacle(falaise),
		"Un type infranchissable déclaré sur une fiche devient un obstacle du plateau"
	)

	_fin("Un terrain infranchissable se contourne — sans être inscrit comme mur")


func test_un_bois_ne_souvre_qu_a_sa_race() -> void:
	_debut("Un terrain réservé à une race ne se franchit pas par les autres")

	var plateau := PlateauTactique.new(3, 3)
	var bois := Vector2i(1, 1)
	plateau.types[bois] = _un_bois_elfique()

	var elfe := "l'elfe"
	var humain := "l'humain"
	var inconnu := "personne"

	_verifier(
		plateau.poser(
			elfe, Vector2i(0, 1), 0, Vector2i.ONE,
			GameConstants.Classes.RODEUR, GameConstants.Races.ELFE
		),
		"L'elfe se pose sur le plateau"
	)
	_verifier(
		plateau.poser(
			humain, Vector2i(0, 0), 0, Vector2i.ONE,
			GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN
		),
		"L'humain s'y pose aussi"
	)
	_verifier(
		plateau.poser(inconnu, Vector2i(0, 2), 0),
		"Et un corps dont on ne déclare RIEN se pose également — le plateau ne refuse pas une pose"
	)

	_verifier(plateau.terrain_laisse_passer(bois, elfe), "Le bois s'ouvre à l'elfe")
	_verifier(not plateau.terrain_laisse_passer(bois, humain), "…et il se refuse à l'humain")
	_verifier(
		not plateau.terrain_laisse_passer(bois, inconnu),
		"…ainsi qu'à qui n'a rien déclaré : le silence ne vaut pas permission"
	)

	# ⭐⭐ ET LA ZONE BLEUE SUIT LA MÊME RÈGLE QUE LE CHEMIN, parce que c'est la même porte : le bois entre dans les
	# cases atteignables de l'elfe et dans aucune des siennes à l'humain.
	var chez_l_elfe := plateau.cases_accessibles(
		Vector2i(0, 1), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], elfe
	)
	var chez_l_humain := plateau.cases_accessibles(
		Vector2i(0, 0), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], humain
	)
	_verifier(chez_l_elfe.has(bois), "Le bois est dans les cases atteignables de l'elfe")
	_verifier(not chez_l_humain.has(bois), "…et dans aucune de celles de l'humain")

	# ⚠️ Sans le bois, ce chemin passerait par la case du milieu (c'est la diagonale la moins chère) : s'il l'évite,
	# c'est bien le terrain qui l'a décidé.
	var son_chemin := plateau.chemin_vers(
		Vector2i(0, 0), Vector2i(2, 2), PlateauTactique.SANS_LIMITE, [] as Array[Vector2i], humain
	)
	_verifier(not son_chemin.is_empty(), "L'humain atteint quand même l'autre coin")
	_verifier(not son_chemin.has(bois), "…en contournant le bois, jamais en le traversant")

	_fin("Un terrain réservé à une race ne se franchit pas par les autres")


func test_une_classe_interdite_ne_franchit_pas() -> void:
	_debut("Un terrain réservé à une classe ne s'ouvre pas aux autres")

	var plateau := PlateauTactique.new(3, 3)
	var escalier := Vector2i(1, 1)
	var type_du_sol := _un_type("escalier_du_voleur")
	type_du_sol.classes_autorisees = [GameConstants.Classes.VOLEUR] as Array[GameConstants.Classes]
	plateau.types[escalier] = type_du_sol

	var voleur := "le voleur"
	var guerrier := "le guerrier"
	_verifier(
		plateau.poser(
			voleur, Vector2i(0, 1), 0, Vector2i.ONE,
			GameConstants.Classes.VOLEUR, GameConstants.Races.HUMAIN
		),
		"Le voleur se pose"
	)
	_verifier(
		plateau.poser(
			guerrier, Vector2i(0, 0), 0, Vector2i.ONE,
			GameConstants.Classes.GUERRIER, GameConstants.Races.HUMAIN
		),
		"Le guerrier se pose aussi"
	)

	_verifier(plateau.terrain_laisse_passer(escalier, voleur), "L'escalier s'ouvre au voleur")
	_verifier(
		not plateau.terrain_laisse_passer(escalier, guerrier),
		"…et se refuse au guerrier, qui a pourtant la même RACE"
	)
	_verifier(
		not plateau.terrain_laisse_passer(escalier, "personne"),
		"…et à qui n'a rien déclaré"
	)

	_fin("Un terrain réservé à une classe ne s'ouvre pas aux autres")


## ==============================================================================
## 3. LA RÈGLE DU ZÉRO : UN TYPE MUET NE CHANGE RIEN
## ==============================================================================

func test_un_type_muet_ne_change_rien() -> void:
	_debut("Un type de terrain qui ne dit rien ne change absolument rien")

	var plateau := PlateauTactique.new(4, 4)
	var depart := Vector2i(0, 0)
	var case_visee := Vector2i(2, 1)
	var pm := 4

	# ⭐⭐⭐⭐ C'EST LE TEST DE L'ADDITIVITÉ, et c'est celui qui compte le plus : tout le jeu d'hier doit se jouer
	# exactement pareil. On mesure la zone AVANT, on pose un type MUET, et on remesure : si une seule case bougeait,
	# l'ouverture ne serait pas additive — elle aurait changé des parties existantes.
	var avant := plateau.cases_accessibles(depart, pm)
	plateau.types[case_visee] = FicheTypeDeTerrain.new()
	var apres := plateau.cases_accessibles(depart, pm)

	_egal(
		plateau.cout_de(case_visee), PlateauTactique.COUT_PAR_DEFAUT,
		"Une case au type muet garde le prix du sol ordinaire"
	)
	_verifier(plateau.terrain_laisse_passer(case_visee, null), "…et elle se franchit par tout le monde")
	_egal(apres.size(), avant.size(), "Le type muet n'enlève ni n'ajoute UNE SEULE case à la zone")
	for arret in avant:
		_egal(apres.get(arret, null), avant[arret], "Chaque case atteinte coûte le même prix qu'avant : %s" % str(arret))

	_fin("Un type de terrain qui ne dit rien ne change absolument rien")


## ==============================================================================
## 4. LE PLAISIR DES YEUX : QUELLES CASES UN DESSIN DOIT MONTRER
## ==============================================================================

func test_le_plateau_dit_quelles_cases_montrer() -> void:
	_debut("Le plateau dit quelles cases un dessin doit montrer")

	var plateau := PlateauTactique.new(4, 3)
	var peinte := Vector2i(1, 1)
	var couteuse := Vector2i(2, 1)
	var ordinaire := Vector2i(3, 2)

	plateau.types[peinte] = _un_type("marais", UNE_CASE_ET_DEMIE)
	plateau.couts[couteuse] = 2.0

	# ⚠️⚠️ LE POINT DE CETTE FONCTION, ET LA RAISON DE SON EXISTENCE : l'écran parcourait `couts`, donc une case
	# peinte par son TYPE lui aurait échappé — le marais serait resté invisible alors que le joueur y paie.
	var montrees := plateau.cases_de_terrain()
	_verifier(montrees.has(peinte), "Une case peinte par son TYPE est montrée")
	_verifier(montrees.has(couteuse), "…et une case au prix écrit à la main l'est aussi")
	_verifier(not montrees.has(ordinaire), "…et une case ordinaire n'est pas montrée")
	_egal(montrees.size(), 2, "Le plateau ne montre donc que ces deux-là")
	_egal(plateau.terrain_de(peinte).nom, "marais", "Un dessin peut lire le nom et la couleur du type de la case")

	_fin("Le plateau dit quelles cases un dessin doit montrer")


## ==============================================================================
## 4 bis. LE CHEMIN PAR LA FICHE : CELUI QUE L'AUTEUR ÉCRIRA DANS L'INSPECTEUR
## ==============================================================================

func test_une_fiche_de_terrain_pose_ses_types() -> void:
	_debut("Une fiche de terrain pose ses types sur le plateau, prix compris")

	var fiche := FicheTerrainCombat.new()
	fiche.largeur = 4
	fiche.hauteur = 3
	var marais := Vector2i(1, 1)
	var type_marais := _un_type("marais", UNE_CASE_ET_DEMIE)
	fiche.cases[marais] = type_marais

	var plateau := fiche.creer_plateau()
	_egal(
		plateau.cout_de(marais), UNE_CASE_ET_DEMIE,
		"Le marais déclaré sur la fiche arrive sur le plateau AVEC son prix"
	)
	_egal(plateau.terrain_de(marais), type_marais, "…et avec son type, tel quel")
	_egal(
		plateau.terrain_de(Vector2i(0, 0)), null,
		"…et le reste du plateau ne porte aucun type"
	)

	# ⚠️ UNE CASE AU TYPE MANQUANT NE CASSE RIEN : c'est le silence du projet, et il compte ici — un `.tres`
	# effacé du dossier laisserait sinon un combat entier en erreur.
	fiche.cases[Vector2i(0, 2)] = null
	_egal(
		fiche.creer_plateau().terrain_de(Vector2i(0, 2)), null,
		"Un type manquant sur une case ne casse pas le plateau"
	)

	_fin("Une fiche de terrain pose ses types sur le plateau, prix compris")


## ==============================================================================
## 4 ter. LES TROIS MOMENTS D'UNE CASE : STATIQUE, À CHAQUE TOUR, ÉVÉNEMENT
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES TROIS MOMENTS D'UN TERRAIN (23 déc. 2026, ses mots) : « effet statique » — celui de l'unité qui
## se tient sur la case —, « à chaque tour » (des dégâts, des soins), et « evenement pour un effet unique
## (première unité arrivée) ».
##
## ⚠️⚠️ CE QUI EST ÉPROUVÉ ICI EST LA LECTURE, ET LA MÉMOIRE : ce qu'une case DÉCLARE, comment elle NOMME ce
## qu'elle pose, et ce dont un combat se SOUVIENT. Ce que l'écran en fait est éprouvé dans
## `test_combat_tactical`, qui fait marcher un héros sur une case peinte.
##
## ⚠️ AUCUN TYPE DU CATALOGUE N'EST OUVERT, aucune formule du jeu n'est recopiée : les trois effets sont montés
## ici. ⭐⭐ ET LA RÉPÉTITION N'EST PAS UN CHAMP : c'est la LISTE où l'effet est rangé — un statique dure tant
## qu'on est là, un effet de tour revient chaque tour, et l'événement n'arrive qu'une fois.
func test_une_case_dit_ses_trois_moments() -> void:
	_debut("Une case dit ses trois moments — et son événement ne se déclenche qu'une fois par combat")

	var plateau := PlateauTactique.new(3, 3)
	var marais := Vector2i(1, 1)
	var ordinaire := Vector2i(0, 0)

	var type_du_sol := _un_type("marais")
	type_du_sol.nom = "Marais"
	type_du_sol.effet_statique = [
		_un_effet(GameConstants.Effect.BOOST, GameConstants.EffectDuration.PERMANENT)
	] as Array[EffetCapacite]
	type_du_sol.a_chaque_tour = [_un_effet(GameConstants.Effect.DAMAGE)] as Array[EffetCapacite]
	type_du_sol.evenement = [_un_effet(GameConstants.Effect.HEAL)] as Array[EffetCapacite]
	plateau.types[marais] = type_du_sol

	# ⭐⭐⭐⭐⭐ LES TROIS LISTES SE LISENT DE LA MÊME FAÇON, ET C'EST TOUT L'INTÉRÊT : un appelant n'a pas à savoir
	# sur quelle case il pose la question — il demande « statique », « du tour » ou « événement », et la case répond.
	_egal(EffetsDuTerrain.effet_statique_de(plateau, marais).size(), 1, "La case dit ce qu'elle fait à qui s'y tient")
	_egal(EffetsDuTerrain.effet_du_tour_de(plateau, marais).size(), 1, "…et ce qui revient à chaque début de tour")
	_egal(EffetsDuTerrain.evenement_de(plateau, marais).size(), 1, "…et son événement, celui d'une seule fois")
	_egal(
		EffetsDuTerrain.type_de(plateau, marais), type_du_sol,
		"…et c'est bien SON type qui répond, avec ses effets à lui"
	)

	# ⚠️ LA RÈGLE DU SILENCE VAUT POUR LES TROIS : une case sans type ne fait rien, ne dit rien, et ne se nomme pas.
	# C'est ce qui garde toutes les cartes d'hier absolument inchangées.
	_egal(EffetsDuTerrain.effet_statique_de(plateau, ordinaire).size(), 0, "Une case sans type ne fait rien à qui s'y tient")
	_egal(EffetsDuTerrain.effet_du_tour_de(plateau, ordinaire).size(), 0, "…ni rien à chaque tour")
	_egal(EffetsDuTerrain.evenement_de(plateau, ordinaire).size(), 0, "…et n'a aucun événement")
	_egal(EffetsDuTerrain.type_de(plateau, ordinaire), null, "…et elle n'a aucun type du tout")
	_egal(EffetsDuTerrain.effet_statique_de(null, marais).size(), 0, "Un plateau absent ne fait rien non plus")

	# ⭐⭐⭐⭐⭐ LE NOM DE LA SOURCE, ET SON PRÉFIXE QUI N'EST PAS UNE COQUETTERIE : c'est par ce nom que le sol
	# REPREND ce qu'il a posé (`FicheEntite.retirer_etats_de_source`, le mécanisme de la charge et de la fatigue),
	# donc un terrain nommé « Poison » retirerait les poisons du jeu en emmenant son unité ailleurs.
	var prefixe := Traduction.texte(EffetsDuTerrain.PREFIXE_DE_LA_SOURCE)
	var source := EffetsDuTerrain.source_de(plateau, marais)
	_egal(source, prefixe + "Marais", "Une case nomme ce qu'elle pose, et ce nom est préfixé")
	_verifier(source.begins_with(prefixe), "…le préfixe est bien là, devant le nom de son type")
	_egal(EffetsDuTerrain.source_de(plateau, ordinaire), "", "Une case sans type ne se nomme pas : elle ne posera rien")

	# ⚠️ ET UN TYPE SANS NOM SE RABAT SUR SON IDENTIFIANT : un `.tres` fraîchement créé n'a pas encore de nom, et
	# une case qui poserait un effet sans pouvoir le reprendre serait un bonus éternel.
	var anonyme := _un_type("colline")
	plateau.types[Vector2i(2, 2)] = anonyme
	_egal(
		EffetsDuTerrain.source_de(plateau, Vector2i(2, 2)), prefixe + "colline",
		"Un type sans nom se nomme par son identifiant"
	)

	# ⭐⭐⭐⭐⭐ LA MÉMOIRE EST CELLE DU COMBAT, ET ELLE N'EN SORT PAS : « la première unité arrivée », et ensuite
	# plus personne. Deux combats sur la même carte donnent donc bien deux événements.
	var memoire := EffetsDuTerrain.new()
	_verifier(not memoire.a_deja_declenche(marais), "Un combat neuf n'a rien déclenché")
	memoire.marquer_declenchee(marais)
	_verifier(memoire.a_deja_declenche(marais), "…une case marquée s'en souvient")
	_verifier(not memoire.a_deja_declenche(ordinaire), "…et chaque case a sa propre mémoire")
	_verifier(
		not EffetsDuTerrain.new().a_deja_declenche(marais),
		"…et le combat suivant repart à neuf : la mémoire ne survit pas à la partie"
	)

	_fin("Une case dit ses trois moments — et son événement ne se déclenche qu'une fois par combat")


## ⭐⭐⭐⭐⭐ UN ÉVÉNEMENT PEUT AUSSI ÊTRE UN SCRIPT (23 déc. 2026, ses mots : « un script d'évenement (autre
## variable du coup) qui peut permettre par exemple un texte, l'arrivée d'unités sur la carte […] juste besoin de
## brancher le "si l'unité rentre dans cette case je lance la fonction SC_nomduscript du fichier" »).
##
## ⚠️ Ce que cette suite éprouve est la LECTURE de ce nom, et la question « y a-t-il quelque chose à déclencher ? ».
## Le script qui parle vraiment est joué par l'ÉCRAN (voir `test_combat_tactical`) : il lui faut des phrases, des
## unités qui naissent et parfois une question au joueur — rien de tout cela n'existe dans une règle.
func test_un_evenement_peut_etre_un_script() -> void:
	_debut("Un événement de case peut être un script — et une case qui n'a qu'un script se déclenche quand même")

	var plateau := PlateauTactique.new(3, 3)
	var la_case := Vector2i(1, 1)
	var muette := Vector2i(0, 0)

	var type_du_sol := _un_type("porte_du_donjon")
	type_du_sol.nom = "La porte"
	plateau.types[la_case] = type_du_sol

	_egal(EffetsDuTerrain.script_de(plateau, la_case), "", "Une case neuve ne nomme aucun script")
	_verifier(
		not EffetsDuTerrain.a_quelque_chose_a_declencher(plateau, la_case),
		"…donc une case qui ne dit rien n'a rien à déclencher du tout"
	)

	# ⭐⭐ LE SCRIPT EST UN NOM, JAMAIS UN CHEMIN DE FICHIER : c'est le même choix que `FicheMission.script_de_mission`
	# et que `FicheEntite.script_ia` — un `.tres` ne porte pas l'adresse d'un fichier qu'on peut déplacer. ⚠️ Les
	# espaces autour sont ignorés, comme partout ailleurs.
	type_du_sol.script_d_evenement = "  SC_porte_du_donjon  "
	_egal(
		EffetsDuTerrain.script_de(plateau, la_case), "SC_porte_du_donjon",
		"La case annonce le nom de son script, espaces compris"
	)
	_verifier(
		EffetsDuTerrain.a_quelque_chose_a_declencher(plateau, la_case),
		"…et une case qui n'a QU'un script a bien quelque chose à déclencher"
	)

	# ⚠️⚠️ LE MOTEUR NE CONNAÎT ENCORE AUCUN PATRON D'ÉVÉNEMENT, ET CETTE SUITE LE DIT : c'est l'état du projet,
	# pas un défaut. L'écran, lui, l'annonce au journal au lieu de ne rien faire — jamais le silence.
	_verifier(
		not PatronsDeMission.est_connu("SC_porte_du_donjon"),
		"Le carrefour des patrons ne connaît encore aucun nom — c'est la vérité d'aujourd'hui"
	)
	_verifier(
		not PatronsDeMission.jouer(GameConstants.DeclencheurDeMission.UNE_CREATURE_ARRIVE, "SC_porte_du_donjon", {}),
		"…et un nom inconnu ne joue rien, sans lever d'erreur"
	)

	# ⭐⭐ LES DEUX SUR LA MÊME CASE, ET C'EST L'ÉCRAN QUI MET LE SCRIPT EN PREMIER (sa consigne). Ici on constate
	# seulement que les deux sont bien là : l'ordre, lui, s'éprouve au journal de l'écran.
	type_du_sol.evenement = [_un_effet(GameConstants.Effect.HEAL)] as Array[EffetCapacite]
	_egal(EffetsDuTerrain.evenement_de(plateau, la_case).size(), 1, "…et ses effets sont là aussi")
	_verifier(
		not EffetsDuTerrain.a_quelque_chose_a_declencher(plateau, muette),
		"Une case sans type n'a rien à déclencher, ni script ni effet"
	)

	_fin("Un événement de case peut être un script — et une case qui n'a qu'un script se déclenche quand même")


## UN EFFET MONTÉ ICI : son type, sa cible, et sa durée quand elle compte. ⚠️ Aucune valeur d'équilibrage n'est
## recopiée : ce que cette suite éprouve est la LECTURE des listes et la MÉMOIRE du combat, pas le contenu des
## effets — c'est `ApplicationEffets` qui les juge, et il a ses propres suites.
func _un_effet(
	type_effet: GameConstants.Effect,
	duree: int = GameConstants.EffectDuration.INSTANT
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = "1"
	effet.duree_type = duree
	return effet


## ==============================================================================
## 5. LE CATALOGUE : LE DOSSIER, ET LA RÈGLE DU SILENCE
## ==============================================================================

## ⚠️⚠️⚠️ CE TEST DÉCRIT L'ÉTAT RÉEL DU PROJET LE JOUR OÙ CETTE SUITE EST NÉE (23 déc. 2026) : le dossier
## `res://Resources/Terrains` N'EXISTE PAS ENCORE, et le catalogue ne doit donc rien rendre — sans crier.
## C'est la règle du projet pour un lister de fichiers (voir `FileUtils.get_files_in_dir`), et elle compte ici
## plus qu'ailleurs : un catalogue qui pousserait une erreur sur un dossier absent ferait échouer un COMBAT, alors
## que le joueur n'a rien demandé de particulier.
func test_un_dossier_absent_ne_rend_rien_et_ne_crie_pas() -> void:
	_debut("Un dossier de types absent ne rend rien et ne crie pas")

	TypesDeTerrain.dossier = "user://sauvegardes_test/dossier_qui_n_existe_pas"
	_egal(TypesDeTerrain.get_tous().size(), 0, "Un dossier absent ne rend aucun type")
	_egal(TypesDeTerrain.get_par_id("marais"), null, "…et donc aucun identifiant ne nomme quoi que ce soit")
	_egal(TypesDeTerrain.get_par_nom("Marais"), null, "…ni aucun nom")

	_fin("Un dossier de types absent ne rend rien et ne crie pas")


## ==============================================================================
## 6. LA PEINTURE : LE NŒUD DE ZONE, ET LE PONT QUI LE LIT
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE PINCEAU (23 déc. 2026) : le choix de l'auteur entre une couche de tuiles et un nœud — « avec un noeud
## de zone c'est plus parlant pour moi je pense ». Ce nœud ne contient aucune règle : il dit QUI (un type) et OÙ
## (un rectangle de cases), et rien de plus.
func test_une_zone_de_terrain_rend_ses_cases() -> void:
	_debut("Une zone de terrain rend son rectangle, et se peint de la couleur de son type")

	var zone := ZoneDeTerrain.new()
	zone.taille_en_cases = Vector2i(3, 2)
	zone.type_de_terrain = _un_type("marais", UNE_CASE_ET_DEMIE)

	# ⚠️ ON LIT LA ZONE SANS ARBRE (`cases_depuis`) : c'est la porte qu'emprunte le pont d'une carte, et elle ne
	# dépend d'aucune position globale — une carte se lit HORS de l'arbre, l'auteur ne l'a jamais ouverte pour ça.
	var depuis := zone.cases_depuis(Vector2i(4, 2))
	_egal(depuis.size(), 3 * 2, "Une zone de 3 sur 2 rend six cases")
	_verifier(depuis.has(Vector2i(4, 2)), "…dont son coin haut-gauche")
	_verifier(depuis.has(Vector2i(6, 3)), "…et son coin bas-droit")
	_egal(zone.couleur(), zone.type_de_terrain.couleur, "La zone se peint de la couleur de son type")
	_egal(zone.nom_affiche(), "marais", "…et montre son nom pour l'éditeur")

	# ⚠️⚠️ ET UNE ZONE SANS TYPE NE PEINT RIEN — c'est la règle du silence, et l'éditeur la signale par un
	# avertissement de configuration plutôt que de laisser croire qu'elle est finie.
	var muette := ZoneDeTerrain.new()
	_egal(muette.type_de_terrain, null, "Une zone neuve n'a aucun type")
	_egal(muette.nom_affiche(), "", "…elle n'affiche donc aucun nom")
	_egal(
		muette.couleur(), GameConstants.COULEUR_DU_TERRAIN_DIFFICILE,
		"…et prend la couleur des terrains difficiles, celle d'hier"
	)
	_verifier(
		not muette._get_configuration_warnings().is_empty(),
		"…et l'éditeur prévient que cette zone ne peindra rien"
	)

	zone.free()
	muette.free()

	_fin("Une zone de terrain rend son rectangle, et se peint de la couleur de son type")


## ⭐⭐⭐⭐⭐ LE PONT (23 déc. 2026 ; INVERSÉ le 9 jan. 2027) : une carte stratégique devient le terrain d'une mission,
## exactement comme une fiche écrite à la main — c'est la même donnée (`FicheTerrainCombat.cases`), écrite autrement.
##
## ⭐⭐ C'EST LA FICHE QUI DÉSIGNE SA SCÈNE (`FicheTerrainCombat.carte_strategique`), comme `FicheRegion.carte_peinte`
## désigne la carte peinte d'une région : la scène stratégique ne porte AUCUN script et ne connaît pas sa fiche.
## `CarteStrategique` retrouve la fiche par le chemin de la scène (`TerrainsDeCombat.pour_une_scene`) et lui prend ses
## `cases`, `couts` et `murs`. Les tuiles de la scène donnent les dimensions, les murs des tuiles et le décalage ;
## sans aucune tuile, la fiche est toute la carte (dimensions comprises).
##
## ⚠️ UN NŒUD `ZoneDeTerrain` POSÉ DANS LA SCÈNE N'EST PLUS LU PAR LE JEU : il n'ajoute et n'efface rien.
func test_le_pont_dune_carte_peint_ses_zones() -> void:
	_debut("Le pont d'une carte stratégique retrouve sa fiche et lui prend ses cases")

	var dossier_carte := DOSSIER_DU_TEST.path_join("carte_strategique")
	var dossier_terrains := dossier_carte.path_join("terrains")
	DirAccess.make_dir_recursive_absolute(dossier_carte)
	DirAccess.make_dir_recursive_absolute(dossier_terrains)

	# ---- LA CARTE SANS AUCUNE TUILE : la fiche est toute la carte, dimensions comprises ----
	var chemin_sans_tuile := dossier_carte.path_join("carte_sans_tuile.tscn")
	var fiche_sans_tuile := FicheTerrainCombat.new()
	fiche_sans_tuile.id = "carte_sans_tuile"
	fiche_sans_tuile.nom = "Carte sans tuile"
	fiche_sans_tuile.cases[Vector2i(2, 1)] = _un_type("marais", UNE_CASE_ET_DEMIE)
	fiche_sans_tuile.murs.append(Vector2i(0, 0))
	fiche_sans_tuile.couts[Vector2i(1, 1)] = 3
	fiche_sans_tuile.carte_strategique = _une_scene_strategique(chemin_sans_tuile, false)
	_egal(
		ResourceSaver.save(fiche_sans_tuile, dossier_terrains.path_join("carte_sans_tuile.tres")),
		OK, "La fiche de la carte sans tuile s'écrit dans le dossier d'essai"
	)

	# ---- LA CARTE PEINTE EN TUILES : trois cases (0, 0) → (2, 0), un mur de fiche, un coût, un type ----
	var chemin_avec_tuiles := dossier_carte.path_join("carte_avec_tuiles.tscn")
	var fiche_avec_tuiles := FicheTerrainCombat.new()
	fiche_avec_tuiles.id = "carte_avec_tuiles"
	fiche_avec_tuiles.cases[Vector2i(1, 0)] = _un_type("marais", UNE_CASE_ET_DEMIE)
	fiche_avec_tuiles.murs.append(Vector2i(0, 0))
	fiche_avec_tuiles.couts[Vector2i(2, 0)] = 3
	fiche_avec_tuiles.carte_strategique = _une_scene_strategique(chemin_avec_tuiles, true)
	_egal(
		ResourceSaver.save(fiche_avec_tuiles, dossier_terrains.path_join("carte_avec_tuiles.tres")),
		OK, "La fiche de la carte en tuiles s'écrit dans le dossier d'essai"
	)

	# ---- Une scène stratégique qui n'est désignée par AUCUNE fiche ----
	var chemin_orpheline := dossier_carte.path_join("carte_orpheline.tscn")
	_une_scene_strategique(chemin_orpheline, true)

	# Le catalogue des terrains d'essai, le temps de l'essai : deux fiches, chacune désignant SA scène.
	var dossier_avant := TerrainsDeCombat.dossier
	TerrainsDeCombat.dossier = dossier_terrains

	# ⭐ La fiche désigne la scène, et le catalogue les retrouve par le chemin — dans les deux sens.
	var trouvee := TerrainsDeCombat.pour_une_scene(chemin_sans_tuile)
	_verifier(trouvee != null, "Le catalogue retrouve la fiche qui désigne cette scène")
	_egal(trouvee.id if trouvee != null else "", "carte_sans_tuile", "…et c'est bien la sienne")
	_egal(TerrainsDeCombat.pour_une_scene(chemin_orpheline), null,
		"Une scène qu'aucune fiche ne désigne n'a pas de fiche")
	_egal(TerrainsDeCombat.pour_une_scene(""), null, "Un chemin vide ne nomme aucune fiche")

	# ---- 1. CARTE SANS TUILE ----
	var mission := CarteStrategique.charger(chemin_sans_tuile)
	_verifier(mission != null and mission.terrain != null,
		"La carte rend un terrain — c'est ce pont qui le fabrique")
	if mission != null and mission.terrain != null:
		var le_terrain := mission.terrain
		_egal(le_terrain.id, fiche_sans_tuile.id, "…et il porte l'identité de sa fiche")
		_egal(le_terrain.cases.size(), 1, "…qui porte la seule case peinte dans la fiche, et rien de plus")
		var type_peint: Variant = le_terrain.cases.get(Vector2i(2, 1), null)
		_verifier(type_peint is FicheTypeDeTerrain, "…à la case où l'auteur l'a posée, avec son type")
		if type_peint is FicheTypeDeTerrain:
			_egal((type_peint as FicheTypeDeTerrain).id, "marais", "…et c'est bien le marais")
		_egal(le_terrain.murs.has(Vector2i(0, 0)), true, "…le mur déclaré par la fiche arrive au terrain")
		_egal(le_terrain.couts.get(Vector2i(1, 1), 0), 3, "…et son coût aussi")
		_egal(le_terrain.get_largeur(), fiche_sans_tuile.get_largeur(),
			"…une carte sans tuile prend la largeur de sa fiche")
		_egal(le_terrain.get_hauteur(), fiche_sans_tuile.get_hauteur(), "…et sa hauteur")

		# ⭐⭐⭐⭐ ET LE RESTE DU CHEMIN SUIT TOUT SEUL : le plateau paie le prix du type, bloque ses murs.
		var plateau := le_terrain.creer_plateau()
		_egal(plateau.cout_de(Vector2i(2, 1)), UNE_CASE_ET_DEMIE, "Le plateau paie le prix du type peint")
		_egal(plateau.terrain_de(Vector2i(2, 1)).id, "marais", "…et il sait quel type est posé là")
		_egal(plateau.est_obstacle(Vector2i(0, 0)), true, "…le mur de la fiche bloque sa case")
		_egal(plateau.cout_de(Vector2i(1, 1)), 3, "…et le coût de la fiche se paie")
		_egal(
			plateau.cout_de(Vector2i(0, 1)), PlateauTactique.COUT_PAR_DEFAUT,
			"…sans toucher au reste de la carte"
		)

	# ⚠️ La scène stratégique ne porte AUCUN script et ne référence AUCUNE fiche : c'est la fiche qui la désigne.
	var nue := (load(chemin_sans_tuile) as PackedScene).instantiate()
	_egal(nue.get_script(), null, "La scène stratégique ne porte aucun script : c'est la fiche qui la désigne")
	nue.free()

	# ---- 2. CARTE PEINTE EN TUILES : les tuiles donnent les dimensions, la fiche ajoute types, coûts et murs ----
	var mission_tuiles := CarteStrategique.charger(chemin_avec_tuiles)
	_verifier(mission_tuiles != null and mission_tuiles.terrain != null,
		"La carte en tuiles rend aussi un terrain")
	if mission_tuiles != null and mission_tuiles.terrain != null:
		var terrain_tuiles := mission_tuiles.terrain
		_egal(Vector2i(terrain_tuiles.get_largeur(), terrain_tuiles.get_hauteur()), Vector2i(3, 1),
			"Sur une carte peinte en tuiles, les dimensions sont celles du dessin")
		var type_de_tuiles: Variant = terrain_tuiles.cases.get(Vector2i(1, 0), null)
		_verifier(type_de_tuiles is FicheTypeDeTerrain, "Le type de la fiche arrive sur la case de la carte en tuiles")
		if type_de_tuiles is FicheTypeDeTerrain:
			_egal((type_de_tuiles as FicheTypeDeTerrain).id, "marais", "…avec son identité")
		_egal(terrain_tuiles.murs.has(Vector2i(0, 0)), true, "Le mur de la fiche s'ajoute à ceux des tuiles")
		_egal(terrain_tuiles.couts.get(Vector2i(2, 0), 0), 3, "Le coût de la fiche arrive aussi")
		var plateau_tuiles := terrain_tuiles.creer_plateau()
		_egal(plateau_tuiles.terrain_de(Vector2i(1, 0)).id, "marais",
			"Le plateau de la carte en tuiles connaît le type peint")
		_egal(plateau_tuiles.cout_de(Vector2i(1, 0)), UNE_CASE_ET_DEMIE, "…et en paie le prix")
		_egal(plateau_tuiles.est_obstacle(Vector2i(0, 0)), true, "…et il bloque le mur de la fiche")
		_egal(plateau_tuiles.cout_de(Vector2i(2, 0)), 3, "…et paie le coût de la fiche")

	# ⚠️⚠️ UN NŒUD `ZoneDeTerrain` POSÉ DANS LA SCÈNE N'AJOUTÉ RIEN : les scènes d'essai en portent un exprès, avec un
	# type que le pont ne doit jamais voir — le type est cherché par son identifiant dans tout le plateau.
	if mission != null and mission.terrain != null:
		for type_du_sol_variant in mission.terrain.cases.values():
			if type_du_sol_variant is FicheTypeDeTerrain:
				_verifier((type_du_sol_variant as FicheTypeDeTerrain).id != "zone_ignoree",
					"Le nœud ZoneDeTerrain de la scène n'ajoute rien")
	if mission_tuiles != null and mission_tuiles.terrain != null:
		for type_du_sol_variant in mission_tuiles.terrain.cases.values():
			if type_du_sol_variant is FicheTypeDeTerrain:
				_verifier((type_du_sol_variant as FicheTypeDeTerrain).id != "zone_ignoree",
					"Le nœud ZoneDeTerrain de la scène en tuiles n'ajoute rien non plus")

	# ---- 3. UNE CARTE SANS FICHE, ET UNE CARTE NUE ----
	var orpheline := CarteStrategique.charger(chemin_orpheline)
	_verifier(orpheline != null and orpheline.terrain != null,
		"Une carte en tuiles qu'aucune fiche ne désigne se lit quand même")
	if orpheline != null and orpheline.terrain != null:
		_egal(Vector2i(orpheline.terrain.get_largeur(), orpheline.terrain.get_hauteur()), Vector2i(3, 1),
			"…avec les dimensions de son dessin")
		_egal(orpheline.terrain.cases.size(), 0, "…et aucun type de terrain : elle n'a pas de fiche")
	var nue_sans_chemin := Node2D.new()
	_egal(
		CarteStrategique._lire(nue_sans_chemin).terrain, null,
		"Une carte sans tuiles ni fiche ne déclare aucun terrain"
	)
	nue_sans_chemin.free()

	TerrainsDeCombat.dossier = dossier_avant

	_fin("Le pont d'une carte stratégique retrouve sa fiche et lui prend ses cases")


## Une scène stratégique d'essai, écrite dans le dossier d'essai : une couche de tuiles (facultative), et un nœud
## `ZoneDeTerrain` intrus qui ne doit jamais être lu. Aucun script, aucune référence à une fiche : c'est la fiche
## qui désigne sa scène (`FicheTerrainCombat.carte_strategique`).
func _une_scene_strategique(chemin: String, avec_tuiles: bool) -> PackedScene:
	var racine := Node2D.new()
	racine.name = "CarteDEssai"
	if avec_tuiles:
		var texture := GradientTexture2D.new()
		texture.width = 16
		texture.height = 16
		var source := TileSetAtlasSource.new()
		source.texture = texture
		source.texture_region_size = Vector2i(16, 16)
		source.create_tile(Vector2i.ZERO)
		var tuiles := TileSet.new()
		tuiles.tile_size = Vector2i(16, 16)
		tuiles.add_source(source, 0)
		var couche := TileMapLayer.new()
		couche.name = "Sol"
		couche.tile_set = tuiles
		for colonne in range(3):
			couche.set_cell(Vector2i(colonne, 0), 0, Vector2i.ZERO)
		racine.add_child(couche)
		couche.owner = racine
	var intrus := ZoneDeTerrain.new()
	intrus.name = "Le marais d'hier"
	intrus.taille_en_cases = Vector2i(2, 2)
	intrus.position = Vector2(32, 16)
	intrus.type_de_terrain = _un_type("zone_ignoree")
	racine.add_child(intrus)
	intrus.owner = racine
	var scene := PackedScene.new()
	_egal(scene.pack(racine), OK, "La scène stratégique d'essai se packe")
	racine.free()
	_egal(ResourceSaver.save(scene, chemin), OK, "La scène stratégique d'essai s'écrit dans le dossier d'essai")
	return load(chemin) as PackedScene

func test_le_catalogue_lit_le_dossier() -> void:
	_debut("Le catalogue des types de terrain lit son dossier")

	var relu := TypesDeTerrain.get_par_id("marais")
	_verifier(relu != null, "Le catalogue retrouve le type écrit dans le dossier")
	_egal(relu.nom if relu != null else "", "Marais", "…et c'est bien lui")
	_egal(
		TypesDeTerrain.get_par_nom("marais").id if relu != null else "", "marais",
		"…et on le retrouve aussi par son nom"
	)
	_egal(TypesDeTerrain.get_par_id("rien_du_tout"), null, "Un identifiant qui ne nomme rien ne rend rien")
	_egal(TypesDeTerrain.get_par_id(""), null, "…et un identifiant vide non plus (la règle du silence)")

	# ⚠️ LE FICHIER ÉTRANGER POSÉ DANS LE DOSSIER NE DOIT PAS EMPOISONNER LE CATALOGUE : on ne regarde que ce qui
	# est un type de terrain, et tout le reste est ignoré SANS ERREUR (une affectation typée emporterait la liste).
	var tous := TypesDeTerrain.get_tous()
	_egal(tous.size(), 1, "Le catalogue ne rend que le type de terrain du dossier, et rien d'autre")
	for type_du_sol in tous:
		_verifier(type_du_sol is FicheTypeDeTerrain, "…et ce qu'il rend est bien un type de terrain")
		_verifier(
			not type_du_sol.id.is_empty(),
			"…dont l'identifiant est écrit"
		)

	_fin("Le catalogue des types de terrain lit son dossier")


## ⭐⭐⭐ LA SECTION HEXCRAWL (8 jan. 2027, demande de l'auteur) : le MÊME type de terrain sert au plateau
## tactique ET à la carte de région. Ses réglages de voyage sont INDÉPENDANTS des réglages tactiques : un
## terrain infranchissable au combat peut laisser passer sur la carte, et un terrain à 0 h en hexcrawl reste
## jouable au plateau.
func test_la_section_hexcrawl_est_independante_du_tactique() -> void:
	_debut("La section Hexcrawl d'un terrain est indépendante du tactique")

	var terrain := _un_type("essai_hexcrawl", PlateauTactique.COUT_PAR_DEFAUT)
	var cout_ordinaire := terrain.cout_heures
	_verifier(terrain.est_franchissable_en_hexcrawl(), "Un terrain neuf laisse passer en hexcrawl")
	_egal(terrain.est_franchissable_en_hexcrawl(), terrain.cout_heures > 0.0,
		"La franchise hexcrawl suit le coût en heures")

	# Fermé au COMBAT (falaise tactique) mais ouvert en HEXCRAWL : la carte de région ne lit pas `infranchissable`.
	terrain.infranchissable = true
	terrain.cout_heures = cout_ordinaire
	_verifier(terrain.est_franchissable_en_hexcrawl(),
		"Infranchissable au plateau ne dit rien de la carte de région")

	# Inversement : fermé en HEXCRAWL (coût 0) mais jouable au plateau s'il n'est pas tactiquement barré.
	terrain.infranchissable = false
	terrain.prix_d_entree = PlateauTactique.COUT_PAR_DEFAUT
	terrain.cout_heures = 0.0
	_verifier(not terrain.est_franchissable_en_hexcrawl(), "Un coût d'heures nul ferme l'hexagone")
	_egal(terrain.prix(), PlateauTactique.COUT_PAR_DEFAUT, "…sans changer le prix tactique")

	# L'habillage : la couleur commune aux deux cartes. Le terrain ne porte plus de tuiles : le dessin de la carte
	# de région se peint à la main dans sa scène peinte (voir CarteRegionale et test_regions_peintes).
	terrain.couleur = Color(0.1, 0.2, 0.3, 1.0)
	_egal(terrain.couleur, Color(0.1, 0.2, 0.3, 1.0), "La couleur d'habillage est commune aux deux cartes")

	_fin("La section Hexcrawl d'un terrain est indépendante du tactique")


## ⭐⭐⭐ LES DÉCORS DE COMBAT HEXCRAWL (8 jan. 2027, demande de l'auteur : « Dans tactique on a "décor" pour le
## fond d'écran de combat (sur le popup animation). On peut ajouter le même pour le hexcrawl en 2 arrays de
## texture2D ... plusieurs fonds jour/nuit en fonction du biome ») : même mécanisme que le `fond` tactique —
## liste vide = le terrain ne se prononce pas, la nuit vide retombe sur le jour du MÊME terrain.
func test_les_decors_de_combat_hexcrawl_jour_et_nuit() -> void:
	_debut("Les décors de combat hexcrawl se déclinent jour et nuit")
	var terrain := _un_type("essai_decors")
	_verifier(terrain.fonds_combat_jour.is_empty() and terrain.fonds_combat_nuit.is_empty(),
		"Par défaut, un terrain ne déclare aucun décor hexcrawl")
	_verifier(terrain.get_fonds_combat_hexcrawl(false).is_empty(), "Sans décor, le jour ne se prononce pas")
	_verifier(terrain.get_fonds_combat_hexcrawl(true).is_empty(), "Sans décor, la nuit ne se prononce pas")

	# Des textures factices suffisent : on éprouve le choix et la retombée, pas le contenu des images.
	var jour: Array[Texture2D] = [GradientTexture2D.new()]
	var nuit: Array[Texture2D] = [GradientTexture2D.new(), GradientTexture2D.new()]
	terrain.fonds_combat_jour = jour
	_verifier(terrain.get_fonds_combat_hexcrawl(false) == jour, "Le jour rend ses décors de jour")
	_verifier(terrain.get_fonds_combat_hexcrawl(true) == jour,
		"Une nuit sans décor propre retombe sur les décors de JOUR du même terrain")
	terrain.fonds_combat_nuit = nuit
	_verifier(terrain.get_fonds_combat_hexcrawl(true) == nuit, "La nuit, ses décors de nuit parlent")
	_verifier(terrain.get_fonds_combat_hexcrawl(false) == jour, "…et le jour garde les siens")

	_fin("Les décors de combat hexcrawl se déclinent jour et nuit")

