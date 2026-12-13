extends Node

## ⭐⭐⭐ L'ÉCRAN DE COMBAT TACTIQUE, ÉPROUVÉ LÀ OÙ LE JOUEUR PASSE : LE CLIC (13 déc. 2026).
##
## Les règles du plateau, du déploiement, de l'initiative et de l'IA ont leurs propres suites ; ici on éprouve
## ce que l'ÉCRAN en fait — poser les deux camps, obéir à un clic, dépenser une action, et annoncer la fin.
##
## ⭐⭐ LE TEST PASSE PAR LE MÊME GUICHET QUE LA SOURIS : il fabrique un vrai `InputEventMouseButton` et
## l'envoie à `_unhandled_input`, exactement comme le fait Godot. La conversion pixels → case est donc
## éprouvée elle aussi — un clic qui tomberait à côté ne déplacerait personne, et le test le verrait.
##
## ⚠️ IL MONTE SES PROPRES COMBATTANTS : aucun fichier du catalogue de l'auteur n'est ouvert. L'auteur
## réorganise son bestiaire tant qu'il veut, cette suite continue de passer.
## ⚠️ AUCUNE VALEUR DU JEU N'EST RECOPIÉE : le nombre de cases atteignables, la portée, la taille et les PV de
## départ sont lus sur les objets de l'essai ou sur le plateau, jamais écrits en dur comme s'ils étaient la
## règle.
## ⚠️ RIEN N'EST SAUVEGARDÉ, et le combat tactique n'écrit nulle part : il ne touche ni les slots ni les
## options du joueur.

const COMBAT_TACTICAL: String = "res://Scenes/Battle/Tactical/combat_tactical.tscn"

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


## ==============================================================================
## LA PARTIE D'ESSAI
## ==============================================================================

## ⚠️ On rend le Control en `Variant` : la scène n'a pas de `class_name`, et c'est le seul moyen d'appeler ses
## méthodes et de lire ses membres sans transformer ce fichier en catalogue de `get()` et de `call()`.
func _une_partie() -> Variant:
	var equipe := PartyData.new()
	equipe.nom_equipe = "Les deux de l'essai"
	var membres: Array[FicheEntite] = [_un_heros("Alpha"), _un_heros("Beta")]
	equipe.membres = membres
	GameState.equipe_active = equipe

	var etage := DonjonEtage.new()
	etage.id_etage = "essai_tactique_du_test"
	# ⚠️ AUCUN TERRAIN DÉCLARÉ : la règle retombe alors sur l'arène du jeu. C'est justement ce qu'on veut voir
	# ici, et cela évite d'ouvrir une ressource de l'auteur.
	GameState.etage_combat = etage
	GameState.fonds_combat_niveau = [] as Array[Texture2D]

	var rencontre: Array[Dictionary] = [
		{ "fiche": _un_monstre("Griffu"), "quantite": 1, "distance": GameConstants.Distance.CLOSE },
		{ "fiche": _un_monstre("Sournois"), "quantite": 1, "distance": GameConstants.Distance.LONG },
	]
	GameState.rencontre_en_cours = rencontre

	var ecran: Variant = (load(COMBAT_TACTICAL) as PackedScene).instantiate()
	add_child(ecran)
	return ecran


func _un_heros(nom: String) -> FicheEntite:
	var heros := FicheEntite.new()
	heros.nom = nom
	heros.pv_max = 20
	heros.pv_actuels = 20
	heros.portee = 1
	return heros


func _un_monstre(nom: String) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = nom
	monstre.pv_max = 12
	monstre.pv_actuels = 12
	monstre.portee = 1
	return monstre


## ⭐ ON FORCE LE TOUR D'UN HÉROS : l'initiative est un vrai jet, donc le test ne parie pas sur un ordre — il
## met l'index du tour là où il veut regarder.
func _au_tour_de(ecran: Variant, combattant: FicheEntite) -> void:
	var index: int = ecran.ordre.find(combattant)
	_verifier(index >= 0, "%s est bien dans l'ordre du tour" % combattant.nom)
	if index < 0:
		return
	ecran.index_du_tour = index
	ecran._commencer_le_tour()


## Un vrai événement de souris, à l'endroit du plateau où se trouve cette case.
func _un_clic_a(ecran: Variant, ou: Vector2i) -> InputEventMouseButton:
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = ecran.carte.position + ecran.plateau.centre_du_corps_en_pixels(ou, Vector2i(1, 1))
	return clic


## ⭐ LE CLIC PAR LE GUICHET DIRECT (la plupart des tests de ce fichier) : pratique pour éprouver le raisonnement
## de l'écran — où l'on va, qui l'on frappe, ce qui est dépensé.
##
## ⚠️⚠️ MAIS IL NE TRAVERSE AUCUN Control : il ne peut donc PAS voir qu'un Control avale les clics. C'est le
## test 8 qui s'en charge, en poussant le même événement dans le viewport. Ne jamais se contenter de celui-ci.
func _clic(ecran: Variant, ou: Vector2i) -> void:
	ecran._unhandled_input(_un_clic_a(ecran, ou))


## Une case libre collée à cette créature, pour mettre un ennemi au contact. Rend (-1, -1) s'il n'y en a pas.
func _case_libre_voisine(ecran: Variant, creature: FicheEntite) -> Vector2i:
	var ou: Vector2i = ecran.plateau.origine_de(creature)
	for direction in PlateauTactique.DIRECTIONS:
		var visee: Vector2i = ou + direction
		if ecran.plateau.est_libre_pour(visee, Vector2i(1, 1), creature):
			return visee
	return Vector2i(-1, -1)


## ==============================================================================
## 1. LE PLATEAU SE MONTE AVEC SES DEUX CAMPS
## ==============================================================================

func test_l_ecran_pose_les_deux_camps() -> void:
	_debut("L'écran monte le plateau, y pose les deux camps, et range tout le monde dans l'ordre du tour")

	var ecran: Variant = _une_partie()
	var plateau: PlateauTactique = ecran.plateau
	_verifier(plateau != null, "Le plateau existe")
	_verifier(ecran.label_tour != null, "L'écran a de quoi dire à qui c'est le tour")

	var combattants: Array[FicheEntite] = ecran._tous_les_combattants()
	_verifier(combattants.size() > 1, "Il y a du monde des deux côtés (%d combattant(s))" % combattants.size())
	for combattant in combattants:
		_verifier(plateau.est_posee(combattant), "%s est posé sur le plateau" % combattant.nom)
	_egal(
		ecran.plateaux_occupants().size(), combattants.size(),
		"Le plateau ne porte qu'eux — personne d'autre, personne deux fois"
	)
	for heros in ecran.equipe:
		_egal(plateau.camp_de(heros), GameConstants.CampTactique.HEROS, "%s est du côté des héros" % heros.nom)
	for groupe in ecran.groupes:
		for monstre in groupe.membres:
			_egal(
				plateau.camp_de(monstre), GameConstants.CampTactique.ENNEMIS,
				"%s est du côté des ennemis" % monstre.nom
			)
	_egal(ecran.ordre.size(), combattants.size(), "L'ordre du tour contient tout le monde")
	_verifier(ecran.unite_active != null, "Quelqu'un est en train de jouer")

	ecran.queue_free()
	_fin("L'écran monte le plateau, y pose les deux camps, et range tout le monde dans l'ordre du tour")


## ==============================================================================
## 2. UN CLIC SUR UNE CASE BLEUE DÉPLACE
## ==============================================================================

func test_un_clic_sur_une_case_bleue_deplace_le_heros() -> void:
	_debut("Un clic sur une case bleue déplace le héros, et son image suit")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var arrivee: Vector2i = Vector2i(-1, -1)
	for cle in ecran.positions_atteignables.keys():
		if cle != depart:
			arrivee = cle
			break
	_verifier(arrivee != Vector2i(-1, -1), "Le héros a une case bleue où aller, autre que la sienne")
	if arrivee == Vector2i(-1, -1):
		ecran.queue_free()
		_fin("Un clic sur une case bleue déplace le héros, et son image suit")
		return

	_clic(ecran, arrivee)

	_egal(ecran.plateau.origine_de(heros), arrivee, "Le héros est bien allé là où on a cliqué")
	_verifier(
		ecran.dernier_chemin.size() >= 2,
		"L'image a un trajet à parcourir (le départ, et au moins une case)"
	)
	if ecran.dernier_chemin.size() >= 2:
		_egal(ecran.dernier_chemin[0], depart, "…qui part de la case où le héros était")
		_egal(
			ecran.dernier_chemin[ecran.dernier_chemin.size() - 1], arrivee,
			"…et qui arrive à la case cliquée"
		)
		_verifier(
			ecran.mouvement_en_cours,
			"…et la présentation annonce qu'elle est en train de le montrer"
		)
	_verifier(ecran.positions_atteignables.is_empty(), "Le mouvement est dépensé : il ne peut plus avancer ce tour-ci")

	ecran.queue_free()
	_fin("Un clic sur une case bleue déplace le héros, et son image suit")


## ==============================================================================
## 3. UN CLIC HORS DES CASES BLEUES NE FAIT RIEN
## ==============================================================================

func test_un_clic_hors_des_cases_bleues_ne_deplace_personne() -> void:
	_debut("Un clic sur une case que le héros ne peut pas atteindre ne le déplace pas")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var loin := Vector2i(ecran.plateau.largeur - 1, ecran.plateau.hauteur - 1)
	_verifier(
		not ecran.positions_atteignables.has(loin),
		"Le coin opposé du plateau n'est pas atteignable d'un tour (sinon ce test ne prouve rien)"
	)

	_clic(ecran, loin)

	_egal(ecran.plateau.origine_de(heros), depart, "Le héros n'a pas bougé")
	_verifier(not ecran.positions_atteignables.is_empty(), "…et ses cases bleues sont toujours là")

	ecran.queue_free()
	_fin("Un clic sur une case que le héros ne peut pas atteindre ne le déplace pas")


## ==============================================================================
## 4. ON NE FRAPPE QU'UNE FOIS PAR TOUR
## ==============================================================================

func test_on_ne_frappe_qu_une_fois_par_tour() -> void:
	_debut("Un clic sur un ennemi à portée frappe — une fois, et pas deux")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var monstre: FicheEntite = ecran.groupes[0].membres[0]

	# On colle l'ennemi au héros : c'est la situation qu'on veut éprouver, pas le déploiement (déjà éprouvé).
	var voisine := _case_libre_voisine(ecran, heros)
	_verifier(voisine != Vector2i(-1, -1), "Il y a une case libre à côté du héros")
	if voisine == Vector2i(-1, -1):
		ecran.queue_free()
		_fin("Un clic sur un ennemi à portée frappe — une fois, et pas deux")
		return
	ecran._deplacer(monstre, voisine)
	# ⚠️ Le test ne fait pas défiler d'images : l'animation d'un déplacement ne se terminerait donc jamais, et le
	# clic suivant serait refusé. On la déclare finie à la main — c'est le seul endroit du fichier où un test
	# parle de la présentation plutôt que des règles.
	ecran._on_mouvement_termine()

	_au_tour_de(ecran, heros)
	_verifier(ecran.cibles_possibles.has(monstre), "L'ennemi au contact est bien une cible à portée")

	var journal_avant: String = ecran.label_journal.text
	_clic(ecran, ecran.plateau.origine_de(monstre))

	_verifier(ecran.label_journal.text != journal_avant, "L'écran annonce quelque chose après le coup")
	# ⚠️ ON N'EXIGE PAS QUE LE JOURNAL NOMME LA CIBLE : selon le jet, nos règles disent « touche »,
	# « rate », « se dérobé » ou même « manque son coup de loin (échec critique) » — et ce dernier message
	# ne nomme que l'attaquant. Exiger un mot précis ferait tomber le test pour un jet malheureux, pas pour
	# un défaut de l'écran : c'est la leçon des données de l'auteur, appliquée au texte d'un écran.
	_verifier(ecran.cibles_possibles.is_empty(), "Le tour est dépensé : plus aucune cible cliquable")
	_verifier(ecran.positions_atteignables.is_empty(), "…ni aucune case bleue")

	var pv_apres_le_coup: int = monstre.pv_actuels
	_clic(ecran, ecran.plateau.origine_de(monstre))
	_egal(
		monstre.pv_actuels, pv_apres_le_coup,
		"Un second clic sur le même ennemi ne le frappe pas une deuxième fois"
	)

	ecran.queue_free()
	_fin("Un clic sur un ennemi à portée frappe — une fois, et pas deux")


## ==============================================================================
## 5. LE DERNIER ENNEMI TOMBE
## ==============================================================================

func test_le_dernier_ennemi_tombe_et_l_ecran_annonce_la_victoire() -> void:
	_debut("Quand le dernier ennemi tombe, l'écran annonce la victoire")

	var ecran: Variant = _une_partie()
	_verifier(not ecran.combat_fini, "Le combat n'est pas fini au départ")

	for groupe in ecran.groupes:
		for monstre in groupe.membres:
			monstre.subir_degats(monstre.pv_actuels + monstre.pv_max)

	_verifier(ecran._verifier_la_fin(), "L'écran voit que c'est fini")
	_verifier(ecran.combat_fini, "…et le combat est bel et bien fini")
	_egal(ecran.label_tour.text, "Victoire", "…et il l'annonce")
	_verifier(ecran.positions_atteignables.is_empty(), "Plus aucune case n'est cliquable")

	ecran.queue_free()
	_fin("Quand le dernier ennemi tombe, l'écran annonce la victoire")


## ==============================================================================
## 6. « FIN DU TOUR » PASSE LA MAIN
## ==============================================================================

func test_le_bouton_fin_du_tour_passe_la_main() -> void:
	_debut("« Fin du tour » fait jouer quelqu'un d'autre")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	_egal(ecran.unite_active, heros, "C'est bien au héros de jouer")

	ecran._on_fin_de_tour()

	_verifier(ecran.unite_active != heros, "La main a passé à un autre combattant")

	ecran.queue_free()
	_fin("« Fin du tour » fait jouer quelqu'un d'autre")


## ==============================================================================
## 7. LA PORTE D'ENTRÉE MÈNE QUELQUE PART
## ============================================================================== : c'est son réglage (GameConstants.COMBAT_SUR_LE_PLATEAU),
## ⚠️ CE TEST NE DIT PAS QUEL ÉCRAN L'AUTEUR DOIT OUVRIR : c'est son réglage (GameConstants.COMBAT_SUR_LE_PLATEAU),
## et il a le droit d'en changer. Il vérifie qu'il existe vraiment une scène derrière chaque chemin annoncé —
## donc qu'un chemin mal recopié ne passera pas inaperçu.
func test_la_porte_mene_a_une_scene_qui_existe() -> void:
	_debut("La porte du combat mène à une scène qui existe")

	_verifier(
		ResourceLoader.exists(GameConstants.BATTLE_SCREEN),
		"L'écran de combat d'origine existe (%s)" % GameConstants.BATTLE_SCREEN
	)
	_verifier(
		ResourceLoader.exists(GameConstants.BATTLE_SCREEN_TACTIQUE),
		"La scène tactique existe (%s)" % GameConstants.BATTLE_SCREEN_TACTIQUE
	)
	_verifier(
		ResourceLoader.exists(GameConstants.ecran_de_combat()),
		"…et celle que la partie choisit existe aussi (%s)" % GameConstants.ecran_de_combat()
	)

	_fin("La porte du combat mène à une scène qui existe")


## ==============================================================================
## 8. LE CLIC PASSE PAR LA VRAIE ROUTE DE LA SOURIS
## ==============================================================================

## ⭐⭐⭐ CELUI-CI EST LE PLUS IMPORTANT DES HUIT. Il ne parle pas au guichet de l'écran : il pousse un VRAI
## événement de souris dans le viewport, comme le fait la souris du joueur. C'est ce qui éprouve le FILTRE DE
## SOURIS des Controls — et un Control plein écran avale les clics par défaut (`MOUSE_FILTER_STOP`), si bien que
## l'écran ne les reçoit jamais.
##
## ⚠️ LA LEÇON DU 13 DÉCEMBRE 2026 : les autres tests appelaient `_unhandled_input` directement et passaient
## tous au vert pendant que l'auteur, lui, ne pouvait pas bouger ses héros. Un test qui contourne la route du
## joueur ne prouve rien de la route du joueur.
func test_le_clic_arrive_par_la_route_de_la_souris() -> void:
	_debut("Un clic poussé dans le viewport déplace bien le héros")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var arrivee: Vector2i = Vector2i(-1, -1)
	for cle in ecran.positions_atteignables.keys():
		if cle != depart:
			arrivee = cle
			break
	_verifier(arrivee != Vector2i(-1, -1), "Le héros a une case bleue où aller, autre que la sienne")
	if arrivee == Vector2i(-1, -1):
		ecran.queue_free()
		_fin("Un clic poussé dans le viewport déplace bien le héros")
		return

	# ⚠️ LE SECOND ARGUMENT COMPTE : `push_input(event, in_local_coords)` vaut FAUX par défaut, et l'événement
	# est alors lu en coordonnées d'écran — un clic qui ne remplit que `position` atterrit au coin (0, 0) et le
	# test échoue pour une raison qui n'a rien à voir avec l'écran. On dit donc que le clic est déjà dans les
	# coordonnées de ce viewport, puisque c'est ainsi qu'on l'a calculé.
	get_viewport().push_input(_un_clic_a(ecran, arrivee), true)

	_egal(
		ecran.plateau.origine_de(heros), arrivee,
		"Le héros a bougé : le clic a traversé les Controls de l'écran"
	)

	ecran.queue_free()
	_fin("Un clic poussé dans le viewport déplace bien le héros")


## ==============================================================================
## 9. LE TRAJET MONTRE CONTOURNE LES MURS
## ==============================================================================

## ⭐⭐ C'EST CE QUI SÉPARE UN DÉPLACEMENT LISIBLE D'UN SAUT : l'image marche le long du chemin que le plateau a
## calculé, case par case. Le cas le prouve — un mur juste devant le combattant et une arrivée à trois cases sur
## la même ligne : le trajet doit le CONTOURNER, donc compter plus de deux cases.
func test_l_image_contourne_les_murs() -> void:
	_debut("Le trajet montré à l'écran contourne les murs")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var mur := depart + Vector2i(1, 0)
	var arrivee := depart + Vector2i(3, 0)
	ecran.plateau.obstacles[mur] = true
	_verifier(
		not ecran.plateau.obstacles.has(arrivee),
		"La case d'arrivée n'est pas un mur (sinon ce test ne prouve rien)"
	)
	_verifier(
		ecran.plateau.est_libre_pour(arrivee, Vector2i(1, 1), heros),
		"…ni occupée par quelqu'un"
	)

	ecran._deplacer(heros, arrivee)

	_egal(ecran.plateau.origine_de(heros), arrivee, "La règle a bien déplacé le combattant")
	_verifier(
		ecran.dernier_chemin.size() > 2,
		"Le trajet compte plus de deux cases : il a dû contourner le mur (obtenu : %d case(s))" % ecran.dernier_chemin.size()
	)
	_verifier(not ecran.dernier_chemin.has(mur), "…et il ne traverse à aucun moment le mur")
	for i in range(1, ecran.dernier_chemin.size()):
		var avant: Vector2i = ecran.dernier_chemin[i - 1]
		var apres: Vector2i = ecran.dernier_chemin[i]
		_egal(
			absi(apres.x - avant.x) + absi(apres.y - avant.y), 1,
			"Le pas %d va d'une case à une case VOISINE, jamais d'un bond" % i
		)

	ecran.queue_free()
	_fin("Le trajet montré à l'écran contourne les murs")


## ==============================================================================
## 11. LES ACTIONS DU TOUR SE PAIENT
## ==============================================================================

## ⭐⭐ LA POSTURE DÉFENSIVE EST UNE ACTION, et une action se paie : l'état est posé sur la fiche (les règles le
## liront à leur tour), et ensuite plus rien n'est cliquable — une case bleue non plus.
func test_la_defense_se_paie_et_ferme_le_tour() -> void:
	_debut("La défense pose un état, et dépense l'action du tour")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var etats_avant: int = heros.etats_actifs.size()
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var une_case_bleue: Vector2i = Vector2i(-1, -1)
	for cle in ecran.positions_atteignables.keys():
		if cle != depart:
			une_case_bleue = cle
			break
	_verifier(une_case_bleue != Vector2i(-1, -1), "Le héros avait une case bleue avant de se défendre")

	ecran._on_defense()

	_egal(heros.etats_actifs.size(), etats_avant + 1, "L'état de défense est posé sur la fiche")
	_verifier(ecran.action_prise, "…et l'action du tour est dépensée")
	_verifier(ecran.positions_atteignables.is_empty(), "…les cases bleues sont éteintes")

	# ⭐⭐ LA VÉRIFICATION QUI COMPTE : les boutons du tour s'ÉTEIGNENT — c'est ce que le joueur voit, et c'est ce
	# qui l'empêche de rejouer une action dans le même tour. (Un clic sur une case ne prouverait rien : l'action a
	# déjà vidé les cases bleues, donc le clic ne ferait rien de toute façon.)
	_verifier(ecran.bouton_defense.disabled, "Le bouton Défense s'éteint une fois l'action prise")
	_verifier(ecran.bouton_cacher.disabled, "…et celui de la cachette aussi")

	ecran.queue_free()
	_fin("La défense pose un état, et dépense l'action du tour")


## ⭐⭐⭐ SE CACHER PASSE PAR LA MÊME COUCHE QUE L'ÉCRAN D'ORIGINE (ActionsDeCombat), et le plateau n'y ajoute
## que le ciblage : ce sont les adversaires POSÉS SUR LE PLATEAU qui peuvent le repérer.
func test_se_cacher_paie_l_action_et_le_dit() -> void:
	_debut("Se cacher paie l'action, et le verdict correspond à l'état de la fiche")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)
	var journal_avant: String = ecran.label_journal.text

	ecran._on_cacher()

	_verifier(ecran.label_journal.text != journal_avant, "L'écran raconte la tentative")
	_verifier(ecran.action_prise, "…et l'action est dépensée, réussie ou non")
	# ⚠️ ON NE REDIT PAS ICI CE QUE LA RÈGLE DE LA CACHETTE VAUT : elle a sa propre suite
	# (Tests/test_actions_de_combat.gd, « le verdict correspond à l'état réellement posé »). Ce que CE test
	# défend, c'est que le plateau passe bien par elle — l'action se paie, et l'écran en dit quelque chose.

	ecran.queue_free()
	_fin("Se cacher paie l'action, et le verdict correspond à l'état de la fiche")


## ==============================================================================
## 13. UN REFUS S'EXPLIQUE
## ==============================================================================

## ⭐⭐⭐ L'AUTEUR : « l'action bloque sur le premier adversaire ». Les autres étaient HORS D'ALLONGE, et l'écran
## ne disait rien du tout : un refus muet, qu'on prend pour un blocage. Ce test défend qu'un clic sur un
## adversaire qu'on ne peut pas frapper DIT pourquoi — et ne fait rien au passage : pas de coup, pas de
## déplacement, pas d'action dépensée.
func test_un_clic_sur_un_adversaire_hors_d_allonge_s_explique() -> void:
	_debut("Cliquer un adversaire hors d'allonge ne frappe pas, mais ne reste pas muet")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_au_tour_de(ecran, heros)

	# Le second groupe de la table d'essai est celui du FOND (distance longue) : il est posé tout au bout du
	# plateau, donc hors d'allonge d'un héros resté dans sa bande de départ.
	var loin: FicheEntite = ecran.groupes[1].membres[0]
	_verifier(ecran.plateau.est_posee(loin), "L'adversaire du fond est bien posé sur le plateau")
	_verifier(
		not ecran.cibles_possibles.has(loin),
		"Il n'est PAS à portée (sinon ce test ne prouve rien)"
	)
	var depart: Vector2i = ecran.plateau.origine_de(heros)
	var journal_avant: String = ecran.label_journal.text

	_clic(ecran, ecran.plateau.origine_de(loin))

	_verifier(ecran.label_journal.text != journal_avant, "L'écran dit quelque chose au lieu de rester muet")
	_verifier(
		ecran.label_journal.text.contains("allonge"),
		"…et il dit que c'est une question d'allonge (obtenu : « %s »)" % ecran.label_journal.text
	)
	_egal(ecran.plateau.origine_de(heros), depart, "…et personne n'a bougé")
	_egal(ecran.action_prise, false, "…et l'action n'est pas dépensée : le joueur n'a rien fait")

	ecran.queue_free()
	_fin("Cliquer un adversaire hors d'allonge ne frappe pas, mais ne reste pas muet")


## ==============================================================================
## 10. LA PORTÉE VIENT DE L'ARME TENUE
## ==============================================================================

## ⭐⭐⭐ C'EST LA RÈGLE DE NOTRE ÉCRAN DE COMBAT, à la lettre : l'ALLONGE vient de l'arme tenue, et la portée
## naturelle de la créature ne sert qu'à défaut (voir combat.gd). Un archer à l'arc frappe de loin ; le même sans
## arc frappe au contact.
##
## ⚠️ On pose l'arme dans la main droite SANS passer par les règles d'équipement : celles-ci ont leurs propres
## suites, et ce test ne parle que de la portée qui en découle.
func test_la_portee_est_celle_de_l_arme_tenue() -> void:
	_debut("La portée de l'attaque vient de l'arme tenue, celle de la créature à défaut")

	var ecran: Variant = _une_partie()
	var heros: FicheEntite = ecran.equipe[0]
	_egal(
		ecran._portee_de(heros), maxi(1, heros.portee),
		"Sans arme, c'est la portée naturelle de la créature"
	)

	var arme := FicheItem.new()
	arme.portee = 3
	heros.equipement[GameConstants.SlotType.MAIN_D] = arme

	_egal(ecran._portee_de(heros), 3, "Avec une arme d'allonge 3, la portée est celle de l'ARME")

	ecran.queue_free()
	_fin("La portée de l'attaque vient de l'arme tenue, celle de la créature à défaut")
